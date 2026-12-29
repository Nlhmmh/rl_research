extends Node

signal finished

const Fantasy = preload("res://scripts/fantasy.gd")
const Bird = preload("res://scenes/songbird.tscn")
const Songbird = preload("res://scripts/songbird.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Awakening = preload("res://scripts/awakening.gd")
const Sim = preload("res://scripts/environment.gd")
const PERCH := Vector2(174, Sim.FLOOR_Y)
const EXIT := [Vector2(186, 387), Vector2(242, 310), Vector2(302, 385), Vector2(390, 298)]

var bird: Songbird
var dialogue := Dialogue.new()
var camera: Camera2D
var hero: AnimatedSprite2D
var original_offset: Vector2
var reduced: bool
var sequence: Tween

func start(forest: Node, ui: Fantasy, gain: float) -> void:
	camera = forest.get_node("Camera")
	hero = forest.get_node("Zawgyi")
	original_offset = camera.offset
	reduced = ui.reduced
	bird = Bird.instantiate()
	forest.add_child(bird)
	bird.flip_h = true
	bird.position = PERCH
	dialogue.setup(ui, gain)
	dialogue.line_started.connect(_speaking)
	dialogue.line_completed.connect(bird.pose.bind(&"idle"))
	dialogue.dialogue_completed.connect(_leave.bind(false))
	dialogue.dialogue_skipped.connect(_leave.bind(true))
	sequence = create_tween()
	if not reduced:
		var half_view := camera.get_viewport_rect().size / camera.zoom * 0.5
		var edge := camera.position.x + half_view.x
		var pan := clampf(Sim.HEIGHT - camera.position.y - half_view.y, 0.0, 18.0)
		var path := PackedVector2Array([Vector2(edge + 32, 300), Vector2(edge * 0.68, 232), Vector2(274, 356), Vector2(186, 391)])
		bird.pose(&"fly")
		bird.position = path[0]
		sequence.tween_method(func(t: float) -> void: bird.fly(path, t), 0.0, 1.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(hero, "rotation", -0.08, 0.32).set_delay(0.52)
		sequence.tween_callback(bird.pose.bind(&"land"))
		sequence.tween_property(bird, "position", PERCH, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(hero, "rotation", 0.0, 0.36)
		sequence.parallel().tween_property(camera, "offset", original_offset + Vector2(0, pan), 0.65).set_trans(Tween.TRANS_SINE)
		sequence.tween_callback(bird.pose.bind(&"idle"))
		bird.create_tween().set_loops().tween_method(_shimmer, 0.0, TAU, 3.2)
	else:
		bird.pose(&"idle")
		bird.modulate.a = 0
		sequence.tween_property(bird, "modulate:a", 1.0, 0.25)
	sequence.tween_callback(_open_dialogue)

func _open_dialogue() -> void:
	if dialogue.skip.visible:
		dialogue.start(Awakening.lines())

func _shimmer(phase: float) -> void:
	bird.self_modulate = Color.WHITE.lerp(Color(1.2, 1.1, 1), 0.5 + 0.5 * sin(phase))

func _speaking(entry: Dictionary) -> void:
	bird.pose(entry.get("animation", &"idle") if entry.id == &"tay" else &"idle")

func handle(event: InputEvent) -> void:
	dialogue.handle(event)

func skip() -> void:
	dialogue.close(true)

func _leave(skipped: bool) -> void:
	sequence.kill()
	sequence = create_tween()
	if not skipped and not reduced:
		bird.flip_h = false
		bird.pose(&"takeoff")
		sequence.tween_property(bird, "position", EXIT[0], 0.35).set_delay(0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		sequence.tween_callback(bird.pose.bind(&"fly"))
		var exit_path := PackedVector2Array(EXIT)
		sequence.tween_method(func(t: float) -> void: bird.fly(exit_path, t), 0.0, 1.0, 1.1)
		sequence.parallel().tween_property(bird, "modulate:a", 0.0, 0.36).set_delay(0.74)
		sequence.parallel().tween_property(camera, "offset", original_offset, 0.85).set_delay(0.25).set_trans(Tween.TRANS_SINE)
	else:
		sequence.tween_property(bird, "modulate:a", 0.0, 0.18)
		sequence.parallel().tween_property(camera, "offset", original_offset, 0.18)
		sequence.parallel().tween_property(hero, "rotation", 0.0, 0.18)
	sequence.tween_callback(finished.emit)

func cancel() -> void:
	sequence.kill()
	camera.offset = original_offset
	hero.rotation = 0
	bird.queue_free()
	dialogue.queue_free()
	queue_free()
