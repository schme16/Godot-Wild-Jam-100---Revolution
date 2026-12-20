extends HtmlView

signal landed

//What's flying (it's money if there's no food)
var food: Food
var money := 0

//Is it being dragged around instead of flying?
var isHeld := false

func _init() {
	document = preload("res://html/ghost.html")
	model = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(100, 45)
}

func fly(from: Vector2, target: Object) {
	await ForkFeatures.translate_to(self, target, {"from": from, "duration": 700, "easing": "ease-in-quad"}).finished
	landed.emit()
	queue_free()
}
