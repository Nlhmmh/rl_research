extends Node2D

signal finished

const Dialogue = preload("res://scripts/dialogue.gd")
const Fantasy = preload("res://scripts/fantasy.gd")
const Intro = preload("res://scripts/awakening.gd")
const Actor = preload("res://scripts/forest_actor.gd")
const PORTRAIT := preload("res://assets/characters/stone-guardian/stone-guardian-base.png")
const HUM := preload("res://assets/audio/sfx/progression/guardian-awaken.wav")
enum State { DORMANT, AWAKENING, IDLE, DIALOGUE, COMPLETED }
@export var approach := 220.0
@export var shake := 1.4
@export var chips := 7
@onready var actor: Actor = $Actor
var state := State.DORMANT
var dialogue: Dialogue
var sequence: Tween
var camera: Camera2D
var origin: Vector2
var reduced: bool
var dust := 0.0
var hum := AudioStreamPlayer.new()

func _ready() -> void:
	actor.modulate = Color("88877d")
	hum.stream = HUM
	hum.bus = &"Sound Effects"
	add_child(hum)

func ready_for(x: float) -> bool:
	return state == State.DORMANT and x >= position.x - approach

func start(forest: Node, ui: Fantasy, gain: float) -> void:
	state = State.AWAKENING
	reduced = ui.reduced
	camera = forest.get_node("Camera")
	origin = camera.position
	forest.set_camera_frozen(true)
	var hero: AnimatedSprite2D = forest.get_node("Zawgyi")
	hero.play(&"idle")
	hero.flip_h = false
	dialogue = Dialogue.new()
	dialogue.setup(ui, gain)
	# Keep both faces clear below the panel.
	dialogue.panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	dialogue.panel.anchor_right = 0.73
	dialogue.panel.grow_vertical = Control.GROW_DIRECTION_END
	# Keep Skip clear of the growing header in either language.
	dialogue.skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dialogue.skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dialogue.skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.skip.offset_left = -204
	dialogue.skip.offset_top = -48
	dialogue.closing.connect(_stop_wake)
	dialogue.line_started.connect(_speak)
	dialogue.line_completed.connect(_idle)
	dialogue.dialogue_completed.connect(_finish)
	dialogue.dialogue_skipped.connect(_finish)
	sequence = create_tween()
	if not reduced:
		var centre := (hero.position.x + position.x) * 0.5
		var width := camera.get_viewport_rect().size.x / camera.zoom.x
		# Leave space to the left under the dialogue panel.
		centre -= minf(width * 0.12, 92)
		var limit := camera.limit_right - width * 0.5
		sequence.tween_property(camera, "position:x", minf(centre, limit), 0.55).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(_wake.bind(gain))
	var duration := actor.sprite_frames.get_frame_count(&"awaken") / actor.sprite_frames.get_animation_speed(&"awaken")
	sequence.tween_property(actor, "modulate", Color.WHITE, duration)
	if not reduced:
		sequence.parallel().tween_method(_rumble, 0.0, 1.0, duration)
	sequence.tween_callback(_idle)
	sequence.tween_interval(0.32)
	sequence.tween_callback(_talk)

func _wake(gain: float) -> void:
	actor.play(&"awaken")
	if gain > 0:
		hum.volume_linear = gain * 0.45
		hum.play()

func _rumble(t: float) -> void:
	camera.offset.x = shake * sin(TAU * 6 * t) * sin(PI * t)
	dust = t
	queue_redraw()

func _draw() -> void:
	if dust <= 0 or dust >= 1:
		return
	for i in chips:
		var side := -1 if i % 2 else 1
		var point := Vector2(side * (10 + dust * (12 + i * 3)), -sin(dust * PI) * (7 + i * 2))
		draw_rect(Rect2(point, Vector2(3, 2)), Color(0.8, 0.72, 0.53, 1 - dust))

func _idle() -> void:
	actor.play(&"idle")
	if state == State.AWAKENING:
		state = State.IDLE
		hum.stop()

func _talk() -> void:
	if not dialogue.skip.visible:
		return
	state = State.DIALOGUE
	var guardian := {"id": &"guardian", "name": "Ancient Stone Guardian", "portrait": PORTRAIT}
	var hero := Intro.hero_entry()
	dialogue.start([
		guardian.merged({"text": "Who dares disturb the silence of this ancient forest?"}),
		hero.merged({"text": "I am an alchemist seeking the Philosopher's Stone."}),
		guardian.merged({"text": "Many have sought its power. Few have understood its purpose."}),
		hero.merged({"text": "I seek wisdom, not power."}),
		guardian.merged({"text": "You have shown courage, trust and determination."}),
		guardian.merged({"text": "Proceed, young alchemist. The Heart of the Forest awaits you."}),
	])

func _speak(entry: Dictionary) -> void:
	actor.play(&"talk" if entry.id == &"guardian" else &"idle")

func handle(event: InputEvent) -> void:
	dialogue.handle(event)

func skip() -> void:
	dialogue.close(true)

func _stop_wake() -> void:
	sequence.kill()
	hum.stop()
	dust = 0
	queue_redraw()
	camera.offset = Vector2.ZERO

func _finish() -> void:
	actor.modulate = Color.WHITE
	actor.play(&"idle")
	state = State.COMPLETED
	sequence = create_tween()
	sequence.tween_property(camera, "position", origin, 0.15 if reduced else 0.45).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(finished.emit)

func cancel() -> void:
	sequence.kill()
	hum.stop()
	camera.position = origin
	camera.offset = Vector2.ZERO
	get_parent().set_camera_frozen(false)
	dialogue.dispose()
	dialogue = null
