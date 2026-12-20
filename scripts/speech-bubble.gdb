extends HtmlView

//How far above them it floats
const height := 29.0

var speaker: Node2D

func _init() {
	document = preload("res://html/speech-bubble.html")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(320, 110)
	visible = false
}

func _process(_delta: float) -> void {

	//Did they get up halfway through?
	if (visible && (!is_instance_valid(speaker) || !(speaker.isSitting || speaker.isBegging))) {
		hush()
	}
}

func say(who: Node2D, text: String) {
	hush()
	speaker = who
	speaker.isTalking = true
	query_selector(".speech-text").text_content = text

	//The game's scaled up, but the text shouldn't be
	scale = Vector2.ONE / get_parent().global_scale
	position = speaker.position + Vector2(speaker.standing.x, -height * speaker.size) - size * scale * Vector2(0.5, 1)
	visible = true
}

func hush() {
	if (is_instance_valid(speaker)) {
		speaker.isTalking = false
	}
	speaker = null
	visible = false
}
