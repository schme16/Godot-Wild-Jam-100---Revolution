extends ForkNode2D

@export var selectedRecipe: Food
@export var cookTime: float = 0
@export var isOpen: bool = true
@export var isFoodReady: bool = false
@export var isCooking: bool = false
@export var isHovered: bool = false
@export var sprites: Dictionary[String, Sprite2D] = {}
@export var sfx: Dictionary[String, Resource] = {
	"running": preload("uid://nrb2l4kxiej4"),
	"done-beep": preload("uid://bdobfckr1kxfn"),
	"button-beep": preload("uid://dlpxbu0ncmbo"),
	"door-close": preload("uid://lgcrrmliee5m"),
	"door-open": preload("uid://bff40fdueyifx"),
	"egg-splode": preload("res://sfx/egg-splode-big.ogg"),
}

const PriceButton := preload("res://scripts/microwave-price.gdb")
const explodedEgg := preload("res://resources/meals/exploded-egg.tres")
const placeholder := preload("res://textures/scene_main/mw-placeholder.png")
const foodSpawnPoint := Vector2(51, 25)
const sfxFadeAcceleration := 100

@onready var slots: Array[Node] = $"item-slots".get_children()
@onready var dropZone: DropZone2D = $"drop-zone"
var runningSound := AudioStreamPlayer2D.new()
var doneSound: AudioStreamPlayer2D

//For buying this one, only there while it's hovered (or null)
var priceButton: HtmlView
@onready var closedTexture := sprites["closed"].texture

//The number in the node's name is which microwave it is
@onready var index := maxi(name.to_int(), 1) - 1

func _ready() -> void {
	dropZone.accept_check = canDrop
	dropZone.dropped.connect(drop)
	dropZone.drag_started.connect(updateSpots.unbind(1))
	dropZone.drag_ended.connect(updateSpots)
	updateSpots()

	runningSound.stream = sfx["running"]
	runningSound.bus = "sfx"
	add_child(runningSound)
	updateSprite()

	gm.changed.connect(updatePurchased)
	updatePurchased()

	add_to_group("saved")
	if (gm.sceneState.has(String(name))) {
		loadState(gm.sceneState[String(name)])
	}
}

func saveState() -> Dictionary {
	return {
		"foods": gm.foodPaths(slots.map(func(slot) { return slot.food })),
		"recipe": gm.foodPath(selectedRecipe),
		"cookTime": cookTime,
		"isOpen": isOpen,
		"isCooking": isCooking,
		"isFoodReady": isFoodReady,
	}
}

func loadState(state: Dictionary) {
	for i in slots.size() {
		slots[i].setFood(gm.foodAt(state["foods"][i]))
	}
	selectedRecipe = gm.foodAt(state["recipe"])
	cookTime = state["cookTime"]
	isOpen = state["isOpen"]
	isCooking = state["isCooking"]
	isFoodReady = state["isFoodReady"]

	if (isCooking) {
		runningSound.play()
	}
	updateSprite()
}

func isPurchased() -> bool {
	return gm.purchasedMicrowaves[index]
}

func updatePurchased() {

	//Not theirs yet? Then there's only an outline of where it'd go
	sprites["closed"].texture = closedTexture if isPurchased() else placeholder
	pointer_cursor_shape = Control.CURSOR_POINTING_HAND if isPurchased() else Control.CURSOR_ARROW
	updateSprite()
}

func buy() {

	//Too poor? (HtmlView still runs on:click on disabled buttons)
	if (gm.purchaseMicrowave(index)) {
		play_audio_one_shot(sfx["door-open"], "sfx")
		updatePriceButton()
	}
}

func updatePriceButton() {

	//Moving onto the button counts as leaving the microwave, so check both
	var isOver := isHovered || (priceButton && priceButton.get_global_rect().has_point(get_global_mouse_position()))

	//Not while they're carrying food, it just gets in the way
    var isNeeded := isOver && !isPurchased() && !get_viewport().gui_is_dragging()

    if (isNeeded && !priceButton) {
        priceButton = PriceButton.new()
        priceButton.microwave = self
        priceButton.mouse_exited.connect(updatePriceButton, CONNECT_DEFERRED)

        //Goes next to the microwaves, so none of them cover it
        get_parent().add_child(priceButton)
        priceButton.centreOn(position + foodSpawnPoint)
    } else if (!isNeeded && priceButton) {
        priceButton.queue_free()
        priceButton = null
    }
}

func _process(delta: float) -> void {
    if (!isCooking) {
        return
    }

    cookTime += delta * 1000

    if (cookTime >= selectedRecipe.cookTime) {
        finishCooking()
    }
}

func updateSprite() {
    sprites["open"].visible = isOpen && isPurchased()
    sprites["cooking"].visible = isCooking
    sprites["done"].visible = isFoodReady
    sprites["closed"].visible = !sprites["open"].visible && !isCooking && !isFoodReady
    $"item-slots".visible = isPurchased() && !isCooking && !isFoodReady
}

func pointer_entered() {
    isHovered = true
    updateSprite()
    updatePriceButton.call_deferred()
}

func pointer_exited() {
    isHovered = false
    updateSprite()
    updatePriceButton.call_deferred()
}

func pointer_input(event: InputEvent) {
	if (!event.is_action_pressed('mouse_down') || isCooking || !isPurchased()) {
        return
    }

    if (isFoodReady) {
        collectFood()
    } else if (!isOpen) {
        openDoor()
    } else if (slotWithFoodAt(event.position)) {
		//They're picking it up, see _get_drag_data
		return
	} else if (gm.findRecipe(slotFoods())) {
		startCooking()
	} else {
		//Those ingredients don't make anything, so the door stays open
        play_audio_one_shot(sfx["button-beep"], "sfx")
    }
}

/*Ingredients*/
func updateSpots() {
    for slot in slots {
        slot.showSpot(dropZone.is_drag_possible())
    }
}

func canDrop(data: Variant) -> bool {
    return data is HtmlDataTransfer && data.has_data("food") && isPurchased() && !isCooking && !isFoodReady
}

func drop(data: Variant, at: Vector2) {
    slotToDropOn(at + dropZone.position).swapFood(data)

    if (!isOpen) {
        openDoor()
    }
}

func _get_drag_data(at: Vector2) -> Variant {
    if (!isPurchased() || isCooking || isFoodReady) {
        return null
    }

    var slot := slotWithFoodAt(at)
    return slot.pickUp() if slot else null
}

func slotToDropOn(point: Vector2) -> Node2D {

    //Right on top of some food? Swap that one
    if (slotWithFoodAt(point)) {
        return slotWithFoodAt(point)
    }

	//Otherwise the nearest empty slot, or just the nearest if they're all full
	var emptySlots := slots.filter(func(slot) { return !slot.food || slot.isHeld })
	var nearest: Node2D = null
	for slot in (emptySlots if emptySlots else slots) {
		if (!nearest || slot.position.distance_to(point) < nearest.position.distance_to(point)) {
			nearest = slot
		}
	}
	return nearest
}

func slotWithFoodAt(point: Vector2) -> Node2D {
	for slot in slots {

		//The food sits a little higher than its slot
		if (slot.food && point.distance_to(slot.position + Vector2(0, -4)) < 8) {
			return slot
		}
	}
	return null
}

func slotFoods() -> Array[Food] {
	var foods: Array[Food] = []
	for slot in slots {
		if (slot.food) {
			foods.append(slot.food)
		}
	}
	return foods
}

/*Cooking*/
func openDoor() {
	isOpen = true
	play_audio_one_shot(sfx["door-open"], "sfx")
	updateSprite()
}

func startCooking() {
	selectedRecipe = gm.findRecipe(slotFoods())

	for slot in slots {
		slot.setFood(null)
	}

	isOpen = false
	isCooking = true
	cookTime = 0
	play_audio_one_shot(sfx["door-close"], "sfx")
	runningSound.volume_db = 0
	runningSound.play()
	updateSprite()
}

func finishCooking() {
	isCooking = false
	isFoodReady = true
	doneSound = play_audio_one_shot(sfx["done-beep"], "sfx")
	updateSprite()

	//Who microwaves an egg?
	if (selectedRecipe == explodedEgg) {
		play_audio_one_shot(sfx["egg-splode"], "sfx").volume_db = 5
		gm.eggExploded.emit()
	}

	await G.tweener("volume_db", runningSound, -60.0, sfxFadeAcceleration, "", Tween.EASE_IN, Tween.TRANS_LINEAR)
	runningSound.stop()
}

func collectFood() {
	var food := selectedRecipe
	selectedRecipe = null
	isFoodReady = false

	//Opening the door stops the beeps early - too annoying otherwise
	if (is_instance_valid(doneSound)) {
		doneSound.queue_free()
	}
	openDoor()
	gm.unlock(food)
	gm.addToInventory(food)
	gm.flyToInventory(food, to_global(foodSpawnPoint))
}
