extends Node2D

const Patrol = preload("res://scripts/forest_patrol.gd")
const Actor = preload("res://scripts/forest_actor.gd")
@onready var sprite: Actor = $Actor
var phase := 0.0
var sparkle := false

func sync(enemy: Patrol, left: float, right: float, reduced: bool) -> void:
	visible = left <= enemy.at.x and enemy.at.x <= right
	if not visible:
		return
	position = enemy.at
	sprite.flip_h = enemy.direction < 0
	var pose := &"idle"
	var age := enemy.tick
	if enemy.state == Patrol.State.ALERT:
		pose = &"alert"
		age = enemy.warning - enemy.remaining
	elif enemy.state == Patrol.State.PATROL:
		pose = &"fly" if enemy.flying else &"slither"
	sprite.animation = pose
	var frames := sprite.sprite_frames
	var index := floori(age * frames.get_animation_speed(pose) / 60.0)
	var count := frames.get_frame_count(pose)
	sprite.frame = index % count if frames.get_animation_loop(pose) else mini(index, count - 1)
	if enemy.flying:
		sparkle = not reduced
		phase = TAU * (age % 120) / 120.0
		queue_redraw()

func _draw() -> void:
	if sprite.kind == Actor.Kind.NAGA:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.16))
		draw_circle(Vector2.ZERO, 21, Color(0, 0.08, 0.04, 0.38))
	elif sparkle:
		for i in 4:
			var angle := phase + i * PI / 2
			draw_circle(Vector2(18 * cos(angle), 21 * sin(angle)), 1.2, Color("ceffe197"))
