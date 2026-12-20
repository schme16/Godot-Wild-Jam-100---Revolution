extends TextureRect

@export var ingredient: Food
@export var ingredientImage: TextureRect

func _ready() -> void {
	ingredientImage.texture = ingredient.texture
}
