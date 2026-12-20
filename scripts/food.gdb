class_name Food
extends Resource


@export var foodName: String
@export var texture: Texture2D
@export var advancedIngredient: bool = false

//Keep it out of the cookbook? (it can still be cooked)
@export var isHidden := false

@export var requiredIngredients: Array[Food]

@export var isCooked := false

//Cook time in ms
@export var cookTime := 0

@export var cost: int = 1
