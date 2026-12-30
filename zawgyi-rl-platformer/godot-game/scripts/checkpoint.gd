extends "res://scripts/forest_prop.gd"

const SHRINE := preload("res://assets/interactive/checkpoints/checkpoint-shrine.png")


func _ready() -> void:
	place(SHRINE, 164, 1203.0 / 1248, false)
	illuminate(62, Color("7ef2db"), 30, 14, true)


func activate(animate := true) -> void:
	if active:
		return
	active = true
	glow.modulate = Color("cdff83")
	if reduced or not animate or DisplayServer.get_name() == "headless":
		return
	if motes.visible:
		motes.spread = 56
		motes.color = Color.WHITE
		motes.color_initial_ramp = Gradient.new()
		motes.color_initial_ramp.colors = PackedColorArray([Color("60ffd3"), Color("ffe38a")])
		motes.restart()
	var ring := Node2D.new()
	ring.position = glow.position
	add_child(ring)
	ring.draw.connect(func() -> void:
		ring.draw_arc(Vector2.ZERO, 48, 0, TAU, 56, Color("94ffdb"), 1.5, true)
	)
	ring.scale = Vector2.ONE * 0.25
	var wave := ring.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wave.tween_property(ring, "scale", Vector2.ONE * 1.4, 0.68)
	wave.parallel().tween_property(ring, "modulate:a", 0.0, 0.68)
	wave.tween_callback(ring.queue_free)
	var pulse := create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "scale", Vector2.ONE * 2.7, 0.24).set_ease(Tween.EASE_OUT)
	pulse.tween_property(glow, "scale", Vector2.ONE * 1.35, 0.55).set_ease(Tween.EASE_IN_OUT)
