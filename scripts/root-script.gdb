extends Node2D

@export var scenes: Dictionary[String, PackedScene]

# Called when the node enters the scene tree for the first time.
func _ready() -> void {
	gm.scenes = scenes
	await gm.LoadScene(scenes.get('main-menu'), 0)
}


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void {
	pass
}
