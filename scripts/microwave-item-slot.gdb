extends ForkSprite2D

@export var animationPlayer: AnimationPlayer

//Food width in px
@export var foodSize := 13.0

var food: Food
var foodSprite := Sprite2D.new()

//Is it out of the slot, either being dragged or on its way back? (it still counts as this slot's food until it lands elsewhere)
var isHeld := false

//The ghost that's bringing it back (or null)
var ghost: Control

# Called when the node enters the scene tree for the first time.
func _ready() -> void {
	animationPlayer.play("microwave-arrow-bounce")
	foodSprite.position = Vector2(0, -4)
	add_child(foodSprite)
	setFood(food)
}

//Only show the spot (and its arrow) while something that fits is being dragged
func showSpot(showing: bool) {
	self_modulate.a = 1.0 if showing else 0.0
	$"slot-triangle".visible = showing && (!food || isHeld)
}

func _notification(what: int) -> void {

	//They let go and nothing took it? Then it comes back here
	if (what == NOTIFICATION_DRAG_END && isHeld && !ghost) {
		flyBack(get_global_mouse_position())
	}
}

//Returns what's being dragged, or null if there's nothing to pick up
func pickUp() -> HtmlDataTransfer {
	if (!food || isHeld) {
		return null
	}

	isHeld = true
	foodSprite.visible = false
	set_drag_preview(gm.dragPicture(food))
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	var data := HtmlDataTransfer.new()
	data.set_data("meal" if gm.meals.has(food) else "food", food)
	data.set_data("slot", self)
	return data
}

func flyBack(from: Vector2) {
	isHeld = true
	foodSprite.visible = false
	ghost = gm.launchGhost(food, from, foodSprite)
	await ghost.landed
	setFood(food)
	ForkFeatures.play_effect(foodSprite, "bounce")
	foodReturned()
}

func foodReturned() {
}

//Puts the dragged food in, whatever was in here goes back to where that came from
func swapFood(data: HtmlDataTransfer) {
	var newFood := gm.draggedFood(data)
	var oldFood := food
	var lastSlot := gm.draggedFrom(data)

	//Dropped right back where it was?
	if (lastSlot == self) {
		setFood(food)
		return
	}

	//Nothing to swap if it's the same thing
	if (newFood == oldFood) {
		return
	}

	gm.takeDragged(data)
	setFood(newFood)

	if (!oldFood) {
		return
	}

	if (lastSlot) {
		lastSlot.setFood(oldFood)
		lastSlot.flyBack(foodSprite.global_position)
	} else {
		gm.addToInventory(oldFood)
		gm.flyToInventory(oldFood, foodSprite.global_position)
	}
}

func setFood(newFood: Food) {

	//Anything still on its way here is too late
	if (ghost) {
		ghost.queue_free()
		ghost = null
	}
	isHeld = false

	food = newFood
	foodSprite.visible = food != null

	if (food) {
		foodSprite.texture = food.texture
		foodSprite.scale = Vector2.ONE * foodSize / food.texture.get_width()
	}
}
