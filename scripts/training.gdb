extends HtmlView

//Vortex trains the new hires!

//The first thing anyone ever makes
const meal := preload("res://resources/meals/apple-juice.tres")

const intro := "Oink. You the new hire? Well look sharp, someone wants an Apple Juice!"
const lines := {
    "cookbook": "Don't stress, everything's in the Cookbook.",
    "buy": "Water's free, but the apple's a buck.",
    "close": "That's the lot. Close the cookbook now and we'll make this juice.",
    "load": "Now drag them both into the microwave. Just trust me.",
    "cook": "Now click it to start it cooking.",
    "wait": "Now we wait... I'm good at waiting...",
    "collect": "Ding! Go on, grab it.",
    "serve": "Stick it on the counter over there... No, not in me haha... Unless?",
    "pay": "Here comes the customer, quick, act natural.",
}
const outro := "Nice! Now you're a bona fide microwave chef! Make sure to serve the customers, and don't forget to try mixing other stuff."

//How long they have to be broke for before getting any help, and between each bit of it, in ms
const brokeTime := 2000.0
const helpGap := 10000.0

var isTraining := false

var step := ""

//Something to say before getting back to the training
var aside := ""
var asideLeft := 0.0

//The bouncing !
var marker := HtmlView.new()

@onready var shop: Node2D = get_parent()
@onready var cookbook: HtmlView = shop.owner.get_node("scene/cookbook")
@onready var bookButton: HtmlView = shop.owner.get_node("cookbook-button")
@onready var bar: HtmlView = shop.owner.get_node("scene/inventory-bar")
@onready var pig: AnimatedSprite2D = shop.owner.get_node("scene/Pig")

signal trained

func _ready() -> void {
    document = preload("res://html/training.html")
    model = self
    size = Vector2(400, 300)
    visible = false
    z_index = 2

    //The game's scaled up, but the text shouldn't be
    top_level = true

    marker.document = preload("res://html/exclamation.html")
    marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    marker.size = Vector2(60, 70)
    marker.top_level = true
    marker.z_index = 2
    marker.visible = false
    shop.add_child.call_deferred(marker)

    shop.paid.connect(finish.bind(outro, 12000.0))
    pig.fed.connect(burp)
    lookAfterThem()
}

func _process(delta: float) -> void {
    asideLeft -= delta * 1000

    //Already onto the next thing? Then don't keep them waiting
    if (isTraining && currentStep() != step) {
        step = currentStep()
        asideLeft = 0
    }

    say(aside if asideLeft > 0 else lines.get(step, ""))

    //Vortex sits on top of the cookbook while talking
    pig.z_index = 1 if visible && cookbook.visible else 0

    moveMarker()
}

/*Talking*/
func say(text: String) {
    var line := query_selector(".training-line")
    if (line.text_content == text) {
        return
    }

    line.text_content = text
    visible = text != ""
    position = pig.global_position + Vector2(0, -36) - size * Vector2(0.5, 1)
    ForkFeatures.play_effect(self, "bounce")
}

func interrupt(text: String, time: float) {
    aside = text
    asideLeft = time
}

/*Training*/
//Waits until they've served their first customer (or skipped it)
func run() {
    isTraining = true
    notify_changed("isTraining")

    //Somebody might still be waiting from before they saved
    var waiting: Array = shop.boards.filter(func(board) { return board.order == meal })
    var board: Node2D = waiting[0] if waiting else shop.boards[0]
    if (!waiting) {
        board.setOrder(meal)
    }
    shop.sendCustomers()
    if (!board.sitter && !board.customer) {
        shop.seatCustomer(board)
    }

    step = currentStep()
    interrupt(intro, 5000)
    pig.oink()
    await trained
}

func skip() {
    gm.playPop()
    finish("Suit yourself. Oink.", 2500)
}

func finish(line: String, time: float) {
    if (!isTraining) {
        return
    }

    isTraining = false
    notify_changed("isTraining")
    step = ""
    gm.isTrained = true
    interrupt(line, time)
    pig.oink()
    trained.emit()
}

//Works it out from what's actually going on, so they can do things in any order
func currentStep() -> String {
    var next := nextStep()

    if (cookbook.visible && ["load", "cook", "collect", "serve"].has(next)) {
        return "close"
    }
    return next
}

func nextStep() -> String {
    if (shop.owed || shop.slots.any(func(slot) { return slot.food == meal && !slot.isHeld })) {
        return "pay"
    }
    if (gm.playerInventory.has(meal) || shop.slots.any(func(slot) { return slot.food == meal })) {
        return "serve"
    }
    if (microwaves().any(func(microwave) { return microwave.isFoodReady })) {
        return "collect"
    }
    if (microwaves().any(func(microwave) { return microwave.isCooking })) {
        return "wait"
    }
    if (missing(meal)) {
        return "buy" if cookbook.visible else "cookbook"
    }
    if (microwaves().any(isLoaded)) {
        return "cook"
    }
    return "load"
}

func isLoaded(microwave: Node2D) -> bool {
    return gm.findRecipe(microwave.slotFoods()) == meal
}

//They fed it to the pig, didn't they
func burp(food: Food) {
    if (isTraining && food == meal) {
        interrupt("*burp* ...Worth it. Make another one.", 3500)
    }
}

/*Pointing at things*/
func moveMarker() {
    var spot: Variant = markerSpot()
    marker.visible = spot != null
    if (marker.visible) {
        var bounce := absf(sin(Time.get_ticks_msec() / 200.0)) * 10
        marker.position = spot - marker.size * Vector2(0.5, 1) - Vector2(0, bounce)
    }
}

//The bottom of the !, or null if there's nothing to point at
func markerSpot() -> Variant {

    //The slots have their own arrows while something's being dragged
    if (!isTraining || get_viewport().gui_is_dragging()) {
        return null
    }

    match step {
        "cookbook", "close" {
            //No room above this one, so it goes underneath
            var button := bookButton.get_global_rect()
            return Vector2(button.get_center().x, button.end.y + marker.size.y + 14)
        }
        "buy" {
            return topOf(cookbook, cookbook.query_selector('.basic-ingredients [data-food="%s"]' % missing(meal)[0].resource_path))
        }
        "load" {
            for food in meal.requiredIngredients {
                if (gm.leftInBar(food) > 0) {
                    return topOf(bar, gm.inventoryItem(bar, food))
                }
            }
        }
        "serve" {
            return topOf(bar, gm.inventoryItem(bar, meal)) if gm.leftInBar(meal) > 0 else null
        }
        "cook", "collect" {
            for microwave in microwaves() {
                if (microwave.isFoodReady || isLoaded(microwave)) {
                    return microwave.to_global(Vector2(51, 2))
                }
            }
        }
    }
    return null
}

func topOf(view: HtmlView, element: HtmlElement) -> Variant {
    if (!element) {
        return null
    }
    var rect := element.get_bounding_rect()
    return view.get_global_transform() * Vector2(rect.get_center().x, rect.position.y)
}

/*Running out of money*/
func lookAfterThem() {
    var wasBroke := false
    while (true) {
        await G.wait(brokeTime, true)
        var stillBroke := isBroke()
        if (stillBroke && wasBroke) {
            help()
            await G.wait(helpGap, true)
            stillBroke = false
        }
        wasBroke = stillBroke
    }
}

func help() {
    pig.oink()
    shop.begForWater()

    //They still need the juice order if they're being trained
    if (!isTraining) {
        shop.cancelOrders()
    }

    //Would feeding Vortex get them back on their feet?
    if (worth() && gm.playerMoney + worth() >= cheapestOrder()) {
        interrupt("Broke? Feed me. I'll cover the ingredients.", 7000)
    } else {
        interrupt("Broke? Water's free, you know. Go on, give them some.", 7000)
    }
}

//Can't afford anything anyone wants, and there's no money on the way
func isBroke() -> bool {
    if (
        shop.owed
        || shop.thirsty
        || shop.slots.any(func(slot) { return slot.customer })
        || microwaves().any(func(microwave) { return microwave.isCooking || microwave.isFoodReady })
    ) {
        return false
    }
    return !orders().any(canMake)
}

//What everyone's waiting for, or anything they could ask for if nobody's ordered yet
func orders() -> Array {
    var ordered: Array = shop.boards.filter(func(board) { return board.order }).map(func(board) { return board.order })
    return ordered if ordered else gm.orderableMeals()
}

func canMake(order: Food) -> bool {
    return costToMake(order, everythingTheyHave()) <= gm.playerMoney
}

//What they'd still have to buy, everything that gets used comes out of the pantry so it can't be counted twice
func costToMake(food: Food, pantry: Array) -> int {
    if (pantry.has(food)) {
        pantry.erase(food)
        return 0
    }

    if (food.requiredIngredients.is_empty()) {
        return food.cost
    }

    var total := 0
    for part in food.requiredIngredients {
        total += costToMake(part, pantry)
    }
    return total
}

func everythingTheyHave() -> Array {
    var pantry := []
    for food in gm.playerInventory {
        for i in gm.playerInventory[food] {
            pantry.append(food)
        }
    }

    //Anything on the counter that nobody's coming for is still theirs
    for slot in shop.slots {
        if (slot.food && !slot.customer) {
            pantry.append(slot.food)
        }
    }
    for microwave in microwaves() {
        pantry.append_array(microwave.slotFoods())
        if (microwave.isCooking || microwave.isFoodReady) {
            pantry.append(microwave.selectedRecipe)
        }
    }
    return pantry
}

func cheapestOrder() -> int {
    return orders().map(gm.materialCost).min()
}

//How much Vortex would give them for everything they've got
func worth() -> int {
    var total := 0
    for food in everythingTheyHave() {
        total += gm.materialCost(food)
    }
    return total
}

/*What they've got*/
func microwaves() -> Array {
    return shop.owner.get_node("scene/microwaves").get_children().filter(
        func(node) { return node.has_method("isPurchased") && node.isPurchased() })
}

//The ingredients they still need to get (the ones in a microwave count too)
func missing(order: Food) -> Array {
    return order.requiredIngredients.filter(
        func(food) {
            return !gm.playerInventory.has(food) && !microwaves().any(
                func(microwave) { return microwave.slotFoods().has(food) })
        })
}
