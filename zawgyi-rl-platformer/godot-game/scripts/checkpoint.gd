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
	if reduced or not animate:
		return
	if motes.visible:
		motes.color = Color("ffe38a")
		motes.restart()
	var pulse := create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "scale", Vector2.ONE * 2.7, 0.24).set_ease(Tween.EASE_OUT)
	pulse.tween_property(glow, "scale", Vector2.ONE * 1.35, 0.55).set_ease(Tween.EASE_IN_OUT)
