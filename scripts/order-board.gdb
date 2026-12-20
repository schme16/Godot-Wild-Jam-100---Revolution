extends Node2D

var order: Food

//Who's coming to collect it (or null)
var customer: Node2D

//Who's waiting for it at a table (or null)
var sitter: Node2D

func setOrder(newOrder: Food) {
	order = newOrder
	customer = null
	sitter = null
	queue_redraw()

	if (order) {
		scale = Vector2.ZERO
		G.scale(self, Vector2.ONE, 300, "", Tween.EASE_OUT)
	}
}

//Spins the order away, GET IT OUTTA 'EEEERRRR!
func cancelOrder() {
	var ghost := duplicate()
	ghost.order = order
	get_parent().add_child(ghost)
	setOrder(null)

	G.rotate(ghost, TAU * 2, 900, "", Tween.EASE_IN, Tween.TRANS_QUAD)
	await G.tweener("modulate:a", ghost, 0.0, 900, "", Tween.EASE_IN, Tween.TRANS_QUAD)
	ghost.queue_free()
}

func _draw() {
	if (!order) {
		return
	}

	var corner := -order.texture.get_size() / 2

	//Draw the dark outline (--palette-1 in theme.css)
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN] {
		draw_texture(order.texture, corner + side, Color("10121c"))
	}

	draw_texture(order.texture, corner)
}
