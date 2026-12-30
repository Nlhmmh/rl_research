extends Control

signal closing
signal dialogue_started
signal speaker_changed(id: StringName)
signal line_started(entry: Dictionary)
signal line_completed
signal dialogue_completed
signal dialogue_skipped
signal cinematic_event(id: StringName)

const Fantasy = preload("res://scripts/fantasy.gd")
var panel := PanelContainer.new()
var portrait := TextureRect.new()
var speaker: Label
var body: Label
var indicator: Label
var skip: Button
const VOICES := {
	&"hero": preload("res://assets/audio/dialogue/dialogue-zawgyi.wav"),
	&"tay": preload("res://assets/audio/dialogue/dialogue-tay-yi.wav"),
	&"guardian": preload("res://assets/audio/dialogue/dialogue-guardian.wav"),
}
var next_voice := 0.0
var vocal := AudioStreamPlayer.new()
var cue := AudioStreamPlayer.new()
var lines: Array[Dictionary]
var index := -1
var breaks := PackedInt32Array()
var elapsed := 0.0
var cooldown := 0.0
var reduced := false
var active := false
var transition: Tween
var portrait_fade: Tween

func setup(ui: Fantasy, gain: float) -> void:
	reduced = ui.reduced
	ui.pin(ui.safe, self, PRESET_FULL_RECT)
	cue.bus = &"Sound Effects"
	add_child(cue)
	vocal.bus = &"Dialogue"
	vocal.volume_db = -14
	add_child(vocal)
	cue.volume_linear = gain
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	var fit := func() -> void:
		panel.anchor_left = clampf(1.0 - 540.0 / maxf(size.x, 1), 0.0, 0.45)
		portrait.custom_minimum_size = Vector2.ONE * (58 if size.x < 760 else 78)
	resized.connect(fit)
	fit.call()
	# Reserve three English or four Burmese lines to keep the portrait steady.
	panel.custom_minimum_size.y = 177 if TranslationServer.get_locale().begins_with("my") else 162
	panel.grow_vertical = GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", ui.box(Color("071f1bf2"), Color("caa560bb"), 14, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", ui.box(Color("133930"), Color("b99455"), 3, 42))
	row.add_child(frame)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(portrait)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	speaker = ui.label(header, "", 19, Fantasy.GOLD)
	speaker.add_theme_font_override("font", ui.display_font(19, 600))
	header.add_spacer(false)
	indicator = ui.label(header, tr("Continue") + "  ›", 14, Fantasy.GOLD)
	body = ui.label(column, "", 17, Fantasy.IVORY, true)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	panel.hide()
	skip = Button.new()
	skip.text = tr("Skip Story")
	skip.focus_mode = FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 15)
	skip.pressed.connect(close.bind(true))
	add_child(skip)
	skip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	skip.offset_left = -204
	skip.offset_bottom = 48
	skip.add_theme_stylebox_override("normal", ui.box(Color("061e19bc"), Color("caa56066"), 5, 18))
	set_process(false)

func start(sequence: Array[Dictionary]) -> void:
	skip.text = tr("Skip Dialogue")
	lines = sequence
	active = true
	index = -1
	panel.show()
	panel.modulate.a = 0
	var rise := 0.0 if reduced else 10.0
	panel.offset_bottom = rise
	transition = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	transition.tween_property(panel, "modulate:a", 1.0, 0.24)
	transition.tween_property(panel, "offset_bottom", 0.0, 0.24)
	dialogue_started.emit()
	_next()
	set_process(true)

func _next() -> void:
	index += 1
	var entry := lines[index]
	if index == 0 or entry.id != lines[index - 1].id:
		speaker_changed.emit(entry.id)
		if portrait_fade:
			portrait_fade.kill()
		speaker.add_theme_color_override("font_color", {&"hero": Fantasy.GOLD, &"tay": Color("95f3cf"), &"guardian": Color("ffd3ad")}.get(entry.id, Fantasy.GOLD))
		portrait.modulate.a = 1.0 if reduced else 0.35
		portrait_fade = create_tween()
		portrait_fade.tween_property(portrait, "modulate:a", 1.0, 0.16)
	portrait.texture = entry.portrait
	speaker.text = "◇  " + tr(entry.name)
	body.text = tr(entry.text)
	# Shape the full paragraph once so line breaks stay fixed during reveal.
	breaks = TextServerManager.get_primary_interface().string_get_character_breaks(body.text, TranslationServer.get_locale())
	body.visible_characters = 0
	indicator.modulate.a = 0
	elapsed = 0
	next_voice = 0
	vocal.stop()
	vocal.stream = VOICES.get(entry.id)
	cue.stop()
	if entry.has("sound") and cue.volume_linear > 0:
		cue.stream = entry.sound
		cue.play()
	if entry.has("event"):
		cinematic_event.emit(entry.event)
	line_started.emit(entry)

func _process(delta: float) -> void:
	elapsed += delta
	cooldown = maxf(0, cooldown - delta)
	if body.visible_characters == -1:
		indicator.modulate.a = 1.0 if reduced else 0.8 + 0.2 * sin(elapsed * 4)
		return
	var count := int(elapsed * 34)
	if reduced or count >= breaks.size():
		_reveal()
	elif count > 0:
		body.visible_characters = breaks[count - 1]
		if vocal.stream and elapsed >= next_voice and not vocal.playing and DisplayServer.get_name() != "headless":
			vocal.pitch_scale = randf_range(0.96, 1.04)
			vocal.play()
			next_voice = elapsed + randf_range(0.25, 0.36)

func _reveal() -> void:
	vocal.stop()
	body.visible_characters = -1
	indicator.modulate.a = 1
	line_completed.emit()

func handle(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		if event.keycode == KEY_ESCAPE:
			close(true)
			return
		if event.keycode not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]:
			return
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		if event.button_index == JOY_BUTTON_B:
			close(true)
			return
		if event.button_index != JOY_BUTTON_A:
			return
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed or (event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT):
			return
		if skip.get_global_rect().has_point(event.position):
			close(true)
			return
	else:
		return
	if not active or cooldown > 0:
		return
	cooldown = 0.16
	if body.visible_characters != -1:
		_reveal()
	elif index + 1 == lines.size():
		close(false)
	else:
		_next()

func dispose() -> void:
	active = false
	set_process(false)
	vocal.stop()
	cue.stop()
	if portrait_fade:
		portrait_fade.kill()
	if transition:
		transition.kill()
	hide()
	queue_free()

func close(skipped: bool) -> void:
	if not skip.visible:
		return
	if portrait_fade:
		portrait_fade.kill()
	active = false
	skip.hide()
	closing.emit()
	set_process(false)
	vocal.stop()
	cue.stop()
	if transition:
		transition.kill()
	transition = create_tween().set_trans(Tween.TRANS_SINE)
	transition.tween_property(panel, "modulate:a", 0.0, 0.09 if skipped else 0.16)
	if not reduced and not skipped:
		transition.parallel().tween_property(panel, "offset_bottom", 6.0, 0.16)
	transition.tween_callback(dialogue_skipped.emit if skipped else dialogue_completed.emit)
