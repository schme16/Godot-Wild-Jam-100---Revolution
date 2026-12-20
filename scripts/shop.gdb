extends Node2D

var customerScene := preload("res://prefabs/customer.tscn")
var door := Vector2(130, 278)
var register := Vector2(71, 228)
var till := Vector2(47, 190)
var front := Vector2(24, 28)
var waitTime := 400
var floor := Rect2i(0, 140, 448, 152)
var step := 2
var cafeSize := Vector2(1195, 720)

@export var firstOrder := 2000.0
@export var minOrderGap := 8000.0
@export var maxOrderGap := 15000.0
@export var sitChance := 0.5
//How often do they stay to eat (0 to 1)
@export var eatChance := 0.5

@export var eatTime := 6000.0

//How long between conversations in ms
@export var minChatGap := 5000.0
@export var maxChatGap := 12000.0

@onready var boards: Array[Node] = $boards.get_children()
@onready var slots: Array[Node] = $"counter-slots".get_children()

var conversations: Array = preload("res://scripts/conversations.gdb").all
var eatingConversations: Array = preload("res://scripts/conversations.gdb").toEating
var eatingReplies: Array = preload("res://scripts/conversations.gdb").eatingReplies
var lastConversation: Variant
var bubble := preload("res://scripts/speech-bubble.gdb").new()
var training := preload("res://scripts/training.gdb").new()

//Somebody desperate enough to pay for tap water (or null), and where they do their begging
var thirsty: Node2D
var plea := preload("res://scripts/speech-bubble.gdb").new()
var begSpot := Vector2(125, 224)
const water := preload("res://resources/ingredients/water.tres")
const waterPrice := 1
const thirstyLook := preload("res://textures/customer/customer-thirsty.tres")

//Who's being talked to (or null)
var listener: Node2D

var paying: Node2D

//Money from meals that were picked up, but not paid for yet
var owed := 0

var seats: Dictionary[Node2D, Node2D] = {}

//The area each table and its chairs take up
var tables: Dictionary[Node, Rect2] = {}
var grid := AStarGrid2D.new()

signal paid

func _ready() -> void {
	centreView()
	get_viewport().size_changed.connect(centreView)

	for slot in slots {
		slot.mealPlaced.connect(sendCustomers)
	}
	findSeats()
	gm.eggExploded.connect(startleEveryone)

	add_to_group("saved")
	if (gm.sceneState.has(String(name))) {
		loadState(gm.sceneState[String(name)])
	}
	takeOrders()

	add_child(bubble)
	add_child(plea)
	add_child(training)
	makeSmallTalk()
}

//The café stays the same size, at the bottom middle of the window
func centreView() {
	owner.layout_mode = 0
	owner.position = Vector2.ZERO
	owner.scale = Vector2.ONE
	owner.layout_box_size = cafeSize

	var spare := get_viewport_rect().size - cafeSize
	get_viewport().canvas_transform.origin = Vector2(spare.x / 2, spare.y).floor()
}

func _exit_tree() -> void {
	get_viewport().canvas_transform = Transform2D()
}

/*Orders*/
func takeOrders() {
	await G.wait(firstOrder, true)

	//First shift? Then nobody else gets to order until they're trained
	if (!gm.isTrained) {
		await training.run()
		await G.wait(firstOrder, true)
	}

	while (true) {
		addOrder()
		await G.wait(randf_range(minOrderGap, maxOrderGap), true)
	}
}

func addOrder() {
	var possible := gm.orderableMeals()

	//Nothing up there they can make? Then make sure this one is, or the boards could fill up and block them
	if (!boards.any(func(board) { return board.order && !board.customer && training.canMake(board.order) })) {
		var makeable := possible.filter(training.canMake)
		possible = makeable if makeable else possible
	}

	for board in boards {
		if (!board.order && !possible.is_empty()) {
			board.setOrder(possible.pick_random())
			sendCustomers()
			maybeSeat(board)
			return
		}
	}
}

func maybeSeat(board: Node2D) {
	if (!board.customer && randf() < sitChance) {
		seatCustomer(board)
	}
}

func saveState() -> Dictionary {
	return {
		"orders": gm.foodPaths(boards.map(func(board) { return board.order })),
		"counter": gm.foodPaths(slots.map(func(slot) { return slot.food })),
		"owed": owed,
	}
}

func loadState(state: Dictionary) {

	//Anyone who was about to pay is gone now, so just hand over the money
	gm.playerMoney += state["owed"]

	for i in slots.size() {
		slots[i].setFood(gm.foodAt(state["counter"][i]))
	}
	for i in boards.size() {
		boards[i].setOrder(gm.foodAt(state["orders"][i]))
	}

	sendCustomers()
	for board in boards {
		if (board.order) {
			maybeSeat(board)
		}
	}
}

/*Customers*/
func sendCustomers() {
	for slot in slots {

		//Nothing here, being dragged around, or someone's already coming for it?
		if (!slot.food || slot.isHeld || slot.customer) {
			continue
		}

		for board in boards {
			if (board.order == slot.food && !board.customer) {
				serve(slot, board)
				break
			}
		}
	}
}

func newCustomer() -> Node2D {
	var customer := customerScene.instantiate()
	customer.position = door
	$customers.add_child(customer)
	return customer
}

func serve(slot: Node2D, board: Node2D) {
	var customer: Node2D = board.sitter if board.sitter else newCustomer()
	board.customer = customer
	slot.setCustomer(customer)

	//Were they waiting at a table?
	var lastSeat: Node2D
	if (board.sitter) {
		lastSeat = await leaveSeat(customer)
	}

	await customer.walkTo(to_global(slot.position + front), grid)
	customer.face(true)
	await G.wait(waitTime, true)
	await customer.calmDown()

	var meal: Food = slot.food
	customer.carry(meal)
	owed += meal.cost
	slot.setFood(null)
	board.setOrder(null)

	while (paying) {
		await G.wait_frame()
	}
	paying = customer
	slot.setCustomer(null)

	await customer.walkTo(to_global(register), grid)
	await G.wait(waitTime, true)
	await customer.calmDown()
	owed -= meal.cost
	gm.earnMoney(meal.cost, to_global(till))
	paid.emit()
	await G.wait(waitTime, true)
	paying = null

	if (randf() < eatChance) {
		await eatAtTable(customer, lastSeat)
	}

	await customer.walkTo(to_global(door), grid)
	customer.queue_free()
}

//Nobody's getting fed if there's no money for ingredients
func cancelOrders() {
	for board in boards {

		//Nothing to cancel, or it's already on its way?
		if (!board.order || board.customer) {
			continue
		}

		if (board.sitter) {
			sendHome(board.sitter)
		}
		board.cancelOrder()
		await G.wait(120, true)
	}
}

func sendHome(customer: Node2D) {
	await leaveSeat(customer)
	await customer.walkTo(to_global(door), grid)
	customer.queue_free()
}

//Only happens when they're broke, see training.gdb
func begForWater() {
	thirsty = newCustomer()
	thirsty.sprite.texture = thirstyLook
	thirsty.speed *= 2.5
	await thirsty.walkTo(to_global(begSpot), grid)
	thirsty.face(false)
	thirsty.isBegging = true
	plea.say(thirsty, "WATER! Please! I'll pay you!")

	//Nobody else can be handed anything, so this only exists while they're begging
	var dropZone := DropZone2D.new()
	dropZone.shape = RectangleShape2D.new()
	dropZone.shape.size = Vector2(30, 46)
	dropZone.position = Vector2(0, -18)
	dropZone.accept_check = func(data) { return data is HtmlDataTransfer && gm.draggedFood(data) == water }
	thirsty.add_child(dropZone)
	var dropped: Array = await dropZone.dropped
	gm.takeDragged(dropped[0])
	dropZone.queue_free()

	//Down in one
	thirsty.hold(water)
	plea.say(thirsty, "*glug glug glug*")
	await G.wait(1500, true)
	await thirsty.calmDown()
	thirsty.mealSprite.visible = false
	gm.earnMoney(waterPrice, thirsty.global_position)
	plea.say(thirsty, "You saved my life!")
	await G.wait(2000, true)
	await thirsty.calmDown()

	plea.hush()
	thirsty.isBegging = false
	await thirsty.walkTo(to_global(door), grid)
	thirsty.queue_free()
	thirsty = null
}

//Everyone stops what they're doing, even if they're halfway through a sentence
func startleEveryone() {
	bubble.hush()
	for customer in $customers.get_children() {
		customer.startle(gm.startleTime)
	}
}

/*Tables*/
func findSeats() {
	for seat: Node2D in get_tree().get_nodes_in_group("seats") {
		if (get_parent().is_ancestor_of(seat)) {
			seats[seat] = null
		}
	}

	//Set up the grid used to walk around things
	grid.region = Rect2i(floor.position / step, floor.size / step)
	grid.cell_size = Vector2(step, step) * global_scale
	grid.offset = global_position
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

	//Block off the counter, and everything behind it
	for x in range(grid.region.position.x, grid.region.end.x) {
		var front := int(162 + absf(x * step - 192) / 2) / step
		grid.fill_solid_region(Rect2i(x, grid.region.position.y, 1, front - grid.region.position.y))
	}

	for seat in seats {
		var spot := Rect2(seatPosition(seat), Vector2.ZERO)
		tables[seat.get_parent()] = tables.get(seat.get_parent(), spot).merge(spot)
	}

	for table in tables.values() {
		var area: Rect2 = table.grow_individual(8, 5, 8, 14)
		grid.fill_solid_region(Rect2i(area.position / step, area.size / step))
	}
}

func seatPosition(seat: Node2D) -> Vector2 {
	return to_local(seat.global_position)
}

//The spot next to the chair, for getting on and off it
func besideSeat(seat: Node2D) -> Vector2 {
	return seatPosition(seat) + Vector2(-12 * signf(seat.scale.x), 2)
}

func seatCustomer(board: Node2D) {
	var seat := freeSeat()

	if (!seat) {
		return
	}

	var customer := newCustomer()
	board.sitter = customer
	await takeSeat(customer, seat)
}

//Gets a free seat, returns null if there aren't any
func freeSeat(preferred: Node2D=null) -> Node2D {
	if (preferred && !seats[preferred]) {
		return preferred
	}

	var free := seats.keys().filter(func(seat) { return !seats[seat] })
	return null if free.is_empty() else free.pick_random()
}

func takeSeat(customer: Node2D, seat: Node2D) {
	seats[seat] = customer
	await customer.walkTo(to_global(besideSeat(seat)), grid)
	await customer.walkTo(seat.global_position)
	customer.sit(seat.scale.x < 0)
}

func eatAtTable(customer: Node2D, lastSeat: Node2D) {
	var seat := freeSeat(lastSeat)

	//No seats left? Guess it's takeaway
	if (!seat) {
		return
	}

	await takeSeat(customer, seat)

	//Put the meal on their side of the table
	var table := tables[seat.get_parent()].get_center()
	await customer.eat(seatPosition(seat).lerp(table, 0.7) + Vector2(0, -7), eatTime)

	//It'd be rude to leave without answering
    while (listener == customer) {
        await G.wait_frame()
    }
    await leaveSeat(customer)
}

func leaveSeat(customer: Node2D) -> Node2D {

    //They might still be walking to it
    while (!customer.isSitting) {
        await G.wait_frame()
    }
    customer.standUp()
    var seat: Node2D = seats.find_key(customer)
    await customer.walkTo(to_global(besideSeat(seat)))
    seats[seat] = null
    return seat
}

/*Small talk*/
func makeSmallTalk() {
	while (true) {
		await G.wait(randf_range(minChatGap, maxChatGap), true)
		var pairs := possiblePairs()

		if (pairs) {
			await chat(pairs.pick_random())
		}
	}
}

//Everyone who could start talking, and who at their table to. Each couple only gets
//one conversation, plus one more if somebody's eating
func possiblePairs() -> Array {
	var pairs := []
	for first in waitingCustomers() {
		for second in waitingCustomers() + eatingCustomers() {
			if (second == first || tableOf(second) != tableOf(first)) {
				continue
			}

			var alreadyHad: Array = first.bothered if second.isEating else first.talkedTo
			if (!alreadyHad.has(second.get_instance_id())) {
				pairs.append([first, second])
			}
		}
	}
	return pairs
}

func chat(pair: Array) {
	var isEating: bool = pair[1].isEating
	var possible := (eatingConversations if isEating else conversations).filter(canHave.bind(pair))

	//Anything but the last one again
	if (possible.size() > 1) {
		possible.erase(lastConversation)
	}

	if (possible.is_empty()) {
		return
	}

	var conversation: Variant = possible.pick_random()
	lastConversation = conversation
	var lines: Array = conversation.lines if conversation is Dictionary else conversation
	if (isEating) {
		pair[0].bothered.append(pair[1].get_instance_id())
		lines = withReplies(lines)
	} else {
		pair[0].talkedTo.append(pair[1].get_instance_id())
		pair[1].talkedTo.append(pair[0].get_instance_id())
	}

	listener = pair[1]
	for i in lines.size() {

		//Not while they're staring at the microwave
		while ($customers.get_children().any(func(customer) { return customer.exclamation.startles })) {
			await G.wait_frame()
		}
		var here := waitingCustomers() + eatingCustomers()

		if (!pair.all(func(customer) { return here.has(customer) })) {
			break
		}

		var speaker: Node2D = pair[i % 2]
		var line: String = lines[i].format({"order": orderOf(speaker).foodName})
		bubble.say(speaker, line)

		//Longer lines stay up for longer
		await G.wait(1200 + line.length() * 45, true)
	}
	bubble.hush()
	listener = null
}

//Adds a mouthful of something after every line
func withReplies(lines: Array) -> Array {
	var all := []
	for line in lines {
		all.append(line)
		all.append(eatingReplies.pick_random())
	}
	return all
}

//Some conversations need one of them to have ordered a certain meal
func canHave(conversation: Variant, pair: Array) -> bool {
	if (conversation is Array) {
		return true
	}
	return (
		(!conversation.has("first") || conversation.first == orderOf(pair[0]))
		&& (!conversation.has("second") || conversation.second == orderOf(pair[1]))
	)
}

//Everyone sitting down who hasn't got their food yet
func waitingCustomers() -> Array {
	return boards.filter(
		func(board) { return board.sitter && !board.customer && board.sitter.isSitting }
	).map(func(board) { return board.sitter })
}

func eatingCustomers() -> Array {
	return seats.values().filter(func(customer) { return customer && customer.isEating })
}

func orderOf(customer: Node2D) -> Food {
	if (customer.meal) {
		return customer.meal
	}

	for board in boards {
		if (board.sitter == customer) {
			return board.order
		}
	}
	return null
}

func tableOf(customer: Node2D) -> Node {
	return seats.find_key(customer).get_parent()
}
