extends ForkAnimatedSprite2D

#Where the food ends up
const mouth := Vector2(0, -3)
const foodSize := 12.0

#How high the food gets tossed, and how long it's in the air for
const tossHeight := 24.0
const tossTime := 0.85

#Which frames of the eating animation are the widest mouth, and the first chew
const openFrame := 2
const chewFrame := 3

var falling := 0

#The hearts that bubble up after a feed
const hearts: Array[Texture2D] = [
preload("res://textures/heart/heart-medium.tres"),
preload("res://textures/heart/heart-small.tres"),
]
const minHearts := 3
const maxHearts := 8

#How far they need to be rubbed before they react, and the least time between reactions
const minRub := 40.0
const maxRub := 90.0
const petRest := 900

var rubLeft := maxRub
var lastReaction := 0
var exclamation := preload("res://scripts/exclamation.gd").new()

@onready var dropZone: DropZone2D = $"drop-zone"

signal fed(food: Food)

func _ready() -> void:
	dropZone.accept_check = canDrop
	dropZone.drag_entered.connect(startBegging.unbind(1))
	dropZone.drag_exited.connect(stopBegging)
	dropZone.dropped.connect(eat)
	animation_looped.connect(finishEating)
	pointer_input.connect(pet)
	add_child(exclamation)
	gm.eggExploded.connect(startle)

	#The grabbing hand (set here, as the scene kept saving over it)
	pointer_cursor_shape = Control.CURSOR_CAN_DROP


#Rubbing the mouse over them, or giving them a pat
func pet(event: InputEvent):
	if (event is InputEventMouseMotion):
		rubLeft -= event.relative.length()
	elif (event.is_action_pressed("mouse_down")):
		rubLeft -= minRub


	#Not enough yet? Or too busy eating?
	if (rubLeft > 0 || animation == "eating"):
		return


	#Only just reacted? Then don't let them get spammed
	if (Time.get_ticks_msec() - lastReaction < petRest):
		return


	lastReaction = Time.get_ticks_msec()
	rubLeft = randf_range(minRub, maxRub)

	#Could be hearts, an oink, or both
	var mood := randf()
	if (mood < 0.7):
		bubbleHearts(randi_range(1, 3))

	if (mood > 0.2):
		oink()



#Jumps, then freezes on the spot for a moment
func startle():
	speed_scale = 0
	play_effect("bounce")
	if (await exclamation.pop(Vector2(0, -13), gm.startleTime)):
		speed_scale = 1



func oink():
	var sound := play_audio_one_shot(preload("res://sfx/oink.ogg"), "sfx")

	#A bit different every time
	sound.pitch_scale = randf_range(0.85, 1.2)


func startBegging():

	#Already busy catching something?
	if (!falling):
		play("hover")



func stopBegging():

	#Don't interrupt them if they're eating
	if (animation == "hover"):
		play("idle")



#They'll eat anything
func canDrop(data: Variant) -> bool:
	return data is HtmlDataTransfer && (data.has_data("food") || data.has_data("meal"))


func eat(data: Variant, at: Vector2):
	var food := gm.draggedFood(data)
	gm.takeDragged(data)

	stop()
	play("eating")
	falling += 1
	await toss(food, at + dropZone.position)
	falling -= 1

	#Nothing else on its way? Then start chewing
	if (!falling):
		play("eating")
		frame = chewFrame

	gm.playPop()
	bubbleHearts(randi_range(minHearts, maxHearts))
	fed.emit(food)

	#Water's free, so there's nothing to give back
	var refund := gm.materialCost(food)
	if (refund):
		gm.earnMoney(refund, global_position)



#Tosses the food up in the air, then it tumbles down into their mouth
func toss(food: Food, from: Vector2):
	var sprite := Sprite2D.new()
	sprite.texture = food.texture
	var size := Vector2.ONE * foodSize / food.texture.get_width()
	add_child(sprite)

	#It slows down on the way up, and speeds up on the way down
	var top := minf(from.y, mouth.y) - tossHeight
	var rise := sqrt(from.y - top)
	var fall := sqrt(mouth.y - top)
	var spin := TAU if from.x <= mouth.x else -TAU

	var fly := func(t: float):
		var height := lerpf(-rise, fall, t)
		sprite.position = Vector2(lerpf(from.x, mouth.x, t), top + height * height)
		sprite.rotation = spin * t

		#Gets swallowed right at the end
		var swallowed := smoothstep(0.94, 1.0, t)
		sprite.scale = size * lerpf(1, 0.3, swallowed)
		sprite.modulate.a = 1 - swallowed * 0.8

		#Keep their mouth open until it lands
		if (frame >= openFrame):
			frame = openFrame
			pause()



	fly.call(0.0)
	var tween := sprite.create_tween()
	tween.tween_method(fly, 0.0, 1.0, tossTime)
	await tween.finished
	sprite.queue_free()


#A handful of hearts drift up from their head, never quite the same way twice
func bubbleHearts(amount: int):
	for i in amount:
		var heart := Sprite2D.new()
		heart.texture = hearts.pick_random()
		heart.z_index = 1
		heart.modulate.a = 0.0
		add_child(heart)

		var from := Vector2(randf_range(-9, 9), randf_range(-12, -6))
		var rise := randf_range(18, 34)
		var sway := randf_range(1.5, 4) * (1 if randf() < 0.5 else -1)
		var duration := randf_range(0.9, 1.5)

		#Float up, wobbling side to side, and fade out near the top
		var floatUp := func(t: float):
			heart.position = from + Vector2(sin(t * TAU) * sway, -rise * t)
			heart.modulate.a = minf(t * 8, 1) * minf((1 - t) * 3, 1)


		var tween := heart.create_tween()
		tween.tween_interval(i * 0.09)
		tween.tween_method(floatUp, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_callback(heart.queue_free)



func finishEating():
	if (animation == "eating"):
		play("idle")

# Generated by Braced GDScript from res://scripts/pig.gdb (generator 1). Edit that file: this one is overwritten.
