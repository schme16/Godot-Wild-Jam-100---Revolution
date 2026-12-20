extends ForkNode2D

@export var speed := 50.0

//How big are they compared to the drawing
@export var size := 1.25

@export var looks: Array[Texture2D] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var standing := sprite.position * size
var isWalking := false
var isSitting := false
var isTalking := false
var isEating := false
var isBegging := false

var meal: Food

//Everyone they've already had a conversation with
var talkedTo: Array[int] = []

//Same again, but for people they bothered while they were eating
var bothered: Array[int] = []

var walked := 0.0
var mealSprite := Sprite2D.new()
var exclamation := preload("res://scripts/exclamation.gdb").new()

func _ready() -> void {
    if (looks) {
        sprite.texture = looks.pick_random()
    }

    sprite.scale = Vector2.ONE * size

    mealSprite.position = Vector2(0, -28 * size - 8)
    add_child(mealSprite)
    add_child(exclamation)
}

func _process(delta: float) -> void {

    //Bob up and down while walking (and a bit less while talking)
    walked = walked + delta if isWalking || isTalking else 0.0
    sprite.position = standing + Vector2(0, -absf(sin(walked * 10)) * (2 if isWalking else 1))
}

func face(left: bool) {
    sprite.flip_h = left

    standing.x = -absf(standing.x) if left else absf(standing.x)
}

func walkTo(point: Vector2, route: Variant="straight") {
    var walk := walk_to(point, {"speed": speed * global_scale.x, "route": route, "partial": true})
    walk.direction_changed.connect(turn)
    await walk.finished
}

func turn(direction: Vector2) {
    isWalking = direction != Vector2.ZERO
    if (direction.x) {
        face(direction.x < 0)
    }
}

func startle(time: float) {
    process_mode = Node.PROCESS_MODE_DISABLED

    var top := standing.y - 15 * size - (16 if meal && !isEating else 0)
    if (await exclamation.pop(Vector2(standing.x, top), time)) {
        process_mode = Node.PROCESS_MODE_INHERIT
    }
}

//Waits until they've calmed down
func calmDown() {
    while (exclamation.startles) {
        await G.wait_frame()
    }
}

func sit(left: bool) {
    face(left)

    standing.y += 5 * size
    isSitting = true
}

func standUp() {
    standing.y -= 5 * size
    isSitting = false
    isEating = false
}

func carry(newMeal: Food) {
    meal = newMeal
    mealSprite.texture = meal.texture
}

//Like carry, but in their hand
func hold(food: Food) {
    mealSprite.texture = food.texture
    mealSprite.scale = Vector2.ONE * 14 / food.texture.get_width()
    mealSprite.position = standing + Vector2(8, -9)
    mealSprite.visible = true
}

func eat(spot: Vector2, time: float) {
    isEating = true

    await G.translate(mealSprite, spot - position, 300, "", Tween.EASE_OUT, Tween.TRANS_QUAD)

    var size := mealSprite.texture.get_size()
    var bites := 6
    mealSprite.region_enabled = true
    mealSprite.region_rect = Rect2(Vector2.ZERO, size)

    for bite in range(1, bites + 1) {

        await G.wait(time / bites - 200, true)
        await calmDown()
        await G.tweener("standing:y", self, standing.y + 1, 100, "", Tween.EASE_OUT, Tween.TRANS_LINEAR)

        var eaten := roundf(size.y * bite / bites)
        mealSprite.region_rect = Rect2(0, eaten, size.x, size.y - eaten)
        mealSprite.offset.y = eaten / 2

        await G.tweener("standing:y", self, standing.y - 1, 100, "", Tween.EASE_OUT, Tween.TRANS_LINEAR)
    }

    mealSprite.visible = false
}
