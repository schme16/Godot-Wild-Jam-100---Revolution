extends HtmlView

var startles := 0

func _init() {
    document = preload("res://html/exclamation.html")
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(60, 70)
    z_index = 1
    visible = false

    process_mode = Node.PROCESS_MODE_PAUSABLE
}

func pop(spot: Vector2, time: float) -> bool {
    startles += 1

    scale = Vector2.ONE / get_parent().global_scale
    position = spot - size * scale * Vector2(0.5, 1)
    visible = true
    ForkFeatures.play_effect(self, "bounce")
    await G.wait(time, true)

    startles -= 1
    visible = startles > 0
    return !startles
}
