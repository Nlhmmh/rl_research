extends "res://scripts/sacred_altar.gd"

signal finished
signal acquired(id: String)
signal revealed
signal reward_requested

const Dialogue = preload("res://scripts/dialogue.gd")
const Fantasy = preload("res://scripts/fantasy.gd")
const Awakening = preload("res://scripts/awakening.gd")
@export var relic_id := "forest_heart"
@export var title := "Heart of the Forest"
@export var description := "The wisdom of nature resides within you."
@export var base: Texture2D = preload("res://assets/relics/heart-of-forest/heart-of-forest-base.png")
@export var slots: Array[String] = ["Forest", "River", "Mountain"]
@export var count := "1 of 3 Sacred Relics Discovered"
@export var resonance: AudioStream = preload("res://assets/audio/effects/zawgyi_stone_hum_loop.mp3")
@export var sparkle: AudioStream = preload("res://assets/audio/sfx/progression/relic-reveal.wav")
@export var pickup: AudioStream = preload("res://assets/audio/sfx/progression/relic-acquired.wav")
@export var reveal_seconds := 3.0
@export var flight_seconds := 2.0
@export var framing := Vector2(-42, -72)
@export var standing := Vector2(-112, 0)
var ceremony: Marker2D
var focus: Marker2D
var lines: Array[Dictionary] = Awakening.wisdom()
var completed := false
var registered := false
var awaiting_continue := false
var dialogue: Dialogue
var camera: Camera2D
var hero: AnimatedSprite2D
var origin: Vector2
var start_x: float
var sequence: Tween
var shake: Tween
var gain: float
var hum := AudioStreamPlayer.new()
var cue := AudioStreamPlayer.new()

func _ready() -> void:
	super()
	ceremony = marker("Ceremony", standing)
	focus = marker("Framing", framing)
	hum.bus = &"Sound Effects"
	add_child(hum)
	cue.bus = &"Sound Effects"
	add_child(cue)
	hum.stream = resonance

func start(forest: Node, screen: Fantasy, effects: float) -> void:
	gain = effects
	reduced = screen.reduced
	forest.set_camera_frozen(true)
	camera = forest.get_node("Camera")
	hero = forest.get_node("Zawgyi")
	origin = camera.position
	start_x = hero.position.x
	hero.flip_h = false
	dialogue = Dialogue.new()
	dialogue.setup(screen, gain)
	dialogue.skip.offset_left = -144
	dialogue.skip.offset_bottom = 38
	dialogue.skip.add_theme_font_size_override("font_size", 14)
	dialogue.closing.connect(_stop_sequence)
	dialogue.dialogue_skipped.connect(_finish)
	dialogue.dialogue_completed.connect(_finish)
	dialogue.line_started.connect(_speak)
	dialogue.line_completed.connect(bird.pose.bind(&"idle"))
	sequence = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hero.play(&"walk")
	forest.hero_fx.present(hero.position, 1.0, true, false, false, false, 0.0)
	sequence.tween_property(hero, "position", ceremony.global_position, 2.0)
	sequence.parallel().tween_property(forest.hero_fx, "position", ceremony.global_position, 2.0)

	sequence.parallel().tween_property(camera, "position", focus.global_position, 2.0)
	if not reduced:
		sequence.parallel().tween_property(camera, "discovery_zoom", 1.04, 2.0)
	sequence.tween_callback(hero.play.bind(&"idle"))
	if gain > 0:
		hum.volume_linear = gain * 0.13
		hum.play()
	for i in SEALS.size():
		sequence.tween_callback(_seal.bind(i))
		sequence.tween_method(illuminate, float(i), float(i + 1), 1.0)
	sequence.tween_callback(_reveal)
	sequence.tween_method(rise, 0.0, 1.0, reveal_seconds)
	sequence.tween_method(acquire, 0.0, 1.0, flight_seconds).set_trans(Tween.TRANS_LINEAR)
	sequence.parallel().tween_callback(_arrival).set_delay(flight_seconds * 0.8)
	sequence.tween_callback(_present)

func _sound(stream: AudioStream, volume: float, pitch := 1.0) -> void:
	if gain > 0 and stream:
		cue.stream = stream
		cue.volume_linear = gain * volume
		cue.pitch_scale = pitch
		cue.play()

func _pulse(ms: int, twice := false) -> void:
	var impact: Node = get_parent().impact
	if impact and not reduced:
		impact.pulse(ms, twice, true)

func _seal(index: int) -> void:
	hum.pitch_scale = 0.85 + index * 0.14
	hum.volume_linear = gain * (0.22 + index * 0.07)
	_pulse(16)

func _reveal() -> void:
	hum.stop()
	revealed.emit()
	target = ceremony.position + Vector2(23, -42)
	held.texture = base
	heart.play()
	if reduced:
		heart.pause()
	_sound(sparkle, 0.65)
	_pulse(34)

func _register() -> void:
	if not registered:
		registered = true
		acquired.emit(relic_id)

func _arrival() -> void:
	_register()
	_sound(pickup, 0.58)
	_pulse(26, true)
	if not reduced:
		camera.offset.y = -1.6
		shake = create_tween()
		shake.tween_property(camera, "offset:y", 0.0, 0.22).set_trans(Tween.TRANS_SINE)

func _present() -> void:
	if not dialogue.skip.visible:
		return
	settle()
	dialogue.hide()
	awaiting_continue = true
	# Keep the acquisition cue playing through the reward panel.
	reward_requested.emit()

func wisdom() -> void:
	if not awaiting_continue:
		return
	awaiting_continue = false
	cue.stop()
	dialogue.show()
	dialogue.skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dialogue.skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dialogue.skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.skip.offset_left = -204
	dialogue.skip.offset_top = -48
	dialogue.panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	dialogue.panel.anchor_right = 0.72
	dialogue.panel.grow_vertical = Control.GROW_DIRECTION_END
	dialogue.start(lines)

func _speak(entry: Dictionary) -> void:
	bird.pose(&"talk" if entry.id == &"tay" else &"idle")

func handle(event: InputEvent) -> void:
	if not awaiting_continue:
		dialogue.handle(event)

func skip() -> void:
	if dialogue and not awaiting_continue:
		dialogue.close(true)

func _stop_sequence() -> void:
	sequence.kill()
	if shake:
		shake.kill()
	camera.offset = Vector2.ZERO
	hum.stop()
	cue.stop()

func _finish() -> void:
	if completed:
		return
	completed = true
	hero.position = ceremony.global_position
	get_parent().hero_fx.position = hero.position
	camera.position = focus.global_position
	_stop_sequence()
	_register()
	settle()
	bird.pose(&"idle")
	hero.play(&"idle")
	dialogue.dispose()
	dialogue = null
	finished.emit()

func cancel() -> void:
	_stop_sequence()
	camera.position = origin
	camera.offset = Vector2.ZERO
	camera.set("discovery_zoom", 1.0)
	hero.position.x = start_x
	get_parent().hero_fx.position = hero.position
	hero.flip_h = false
	hero.play(&"idle")
	get_parent().set_camera_frozen(false)
	dialogue.dispose()
	dialogue = null
