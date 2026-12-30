extends Node

signal finished

const Sim = preload("res://scripts/environment.gd")
const Fantasy = preload("res://scripts/fantasy.gd")
const Bird = preload("res://scenes/songbird.tscn")
const Songbird = preload("res://scripts/songbird.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Awakening = preload("res://scripts/awakening.gd")
# Opening and entrance arch use world x. Later triggers are offsets from shrine centres.
const VISITS := [
	{"trigger": Sim.STORY_GROUND[2][0], "perch": 94, "from": 1, "rise": 188, "left": true, "exit": 1},
	{"trigger": 1357, "perch": 88, "from": 1, "rise": 164, "left": true, "exit": 1},
	{"trigger": 25, "perch": 91, "from": 1, "rise": 152, "left": true, "exit": 1},
	{"trigger": 10, "perch": 88, "from": -1, "rise": 204, "left": true, "exit": 1},
	{"trigger": Sim.FAREWELL - Sim.FINAL_CHECKPOINT - 20, "perch": 106, "from": 1, "rise": 174, "left": true, "exit": 1},
]

var stage: int
var perch: Vector2
var departure: Vector2
var bird: Songbird
var dialogue := Dialogue.new()
var camera: Camera2D
var hero: AnimatedSprite2D
var original_offset: Vector2
var reduced: bool
var sequence: Tween

func start(forest: Node, ui: Fantasy, gain: float, index: int) -> void:
	stage = index
	var visit: Dictionary = VISITS[stage]
	camera = forest.get_node("Camera")
	hero = forest.get_node("Zawgyi")
	original_offset = camera.offset
	reduced = ui.reduced
	bird = Bird.instantiate()
	forest.add_child(bird)
	hero.play(&"idle")
	hero.flip_h = false
	perch = hero.position + Vector2(visit.perch, 0)
	departure = Vector2(visit.exit, 1)
	bird.flip_h = visit.left
	bird.position = perch
	dialogue.setup(ui, gain)
	dialogue.line_started.connect(_speaking)
	dialogue.line_completed.connect(bird.pose.bind(&"idle"))
	dialogue.dialogue_completed.connect(_leave.bind(false))
	dialogue.dialogue_skipped.connect(_leave.bind(true))
	sequence = create_tween()
	dialogue.closing.connect(sequence.kill)
	if not reduced:
		var half_view := camera.get_viewport_rect().size / camera.zoom * 0.5
		var side := Vector2(visit.from, 1)
		var edge := camera.position.x + side.x * (half_view.x + 32)
		bird.flip_h = side.x > 0
		var pan := clampf(Sim.HEIGHT - camera.position.y - half_view.y, 0.0, 18.0)
		var path := PackedVector2Array([
			Vector2(edge, perch.y - 120),
			Vector2(lerpf(edge, perch.x, 0.48), perch.y - visit.rise),
			perch + side * Vector2(100, -64),
			perch + side * Vector2(12, -29),
		])
		bird.pose(&"fly")
		bird.position = path[0]
		sequence.tween_method(func(t: float) -> void: bird.fly(path, t), 0.0, 1.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(hero, "rotation", -0.08, 0.32).set_delay(0.52)
		sequence.tween_callback(bird.pose.bind(&"land"))
		sequence.tween_property(bird, "position", perch, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(hero, "rotation", 0.0, 0.36)
		sequence.parallel().tween_property(camera, "offset", original_offset + Vector2(0, pan), 0.65).set_trans(Tween.TRANS_SINE)
		sequence.tween_callback(bird.pose.bind(&"idle"))
		if stage == 2:
			sequence.tween_callback(_face.bind(false))
			sequence.tween_interval(0.38)
		sequence.tween_callback(_face.bind(visit.left))
		bird.create_tween().set_loops().tween_method(_shimmer, 0.0, TAU, 3.2)
	else:
		bird.pose(&"idle")
		bird.modulate.a = 0
		sequence.tween_property(bird, "modulate:a", 1.0, 0.25)
	sequence.tween_callback(_open_dialogue)

func _face(left: bool) -> void:
	bird.flip_h = left
	bird.pose(&"idle")

func _open_dialogue() -> void:
	if dialogue.skip.visible:
		dialogue.start(Awakening.lines(stage))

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
		bird.flip_h = departure.x < 0
		var exit_path := PackedVector2Array()
		for point: Vector2 in [Vector2(12, -33), Vector2(68, -110), Vector2(128, -35), Vector2(216, -122)]:
			exit_path.append(perch + departure * point)
		bird.pose(&"takeoff")
		sequence.tween_property(bird, "position", exit_path[0], 0.35).set_delay(0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		sequence.tween_callback(bird.pose.bind(&"fly"))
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
	dialogue.dispose()
	queue_free()
