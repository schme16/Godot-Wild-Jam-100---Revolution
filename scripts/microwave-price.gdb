extends HtmlView

var microwave: Node2D

func _init() {
	document = preload("res://html/microwave-price.html")
	model = self

	//Same size as the button, any empty space around it would count as still hovering
	size = Vector2(76, 46)
}

func centreOn(point: Vector2) {

	//Ttext should stay clear regardless of scale
	scale = Vector2.ONE / get_parent().global_scale
	position = point - size * scale / 2
}
