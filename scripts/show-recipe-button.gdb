extends HtmlView
@onready var cookbook: HtmlView = $"../scene/cookbook"


func _ready() -> void {
	model = self

	cookbook.visibility_changed.connect(func() {
		notify_changed("cookbook")
	})
}

func toggleCookbook() {
	ForkFeatures.play_audio_one_shot(self, preload("uid://dyigu76n04fpa"), "sfx")
	cookbook.visible = !cookbook.visible
}
