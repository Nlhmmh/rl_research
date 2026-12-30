extends Control

signal closing
signal finished

const Fantasy = preload("res://scripts/fantasy.gd")
const EXIT_TIME := 0.45

var curtain: ColorRect
var shots: Array
var index := -1
var elapsed := 0.0
var advance_time := -1.0
var exit_time := -1.0
var reduced := false
var current: Texture2D
var previous: Texture2D
var previous_time: float
var caption: Label
var title: Label
var skip: Button
var safe: Control
var glow := GradientTexture2D.new()
var shade := GradientTexture2D.new()
var cue := AudioStreamPlayer.new()
var gain: float


func start(ui: Fantasy, sequence: Array, effects: float) -> void:
	shots = sequence
	reduced = ui.reduced
	safe = ui.safe
	ui.pin(ui, self, PRESET_FULL_RECT)
	ui.move_child(self, 0)
	texture_filter = TEXTURE_FILTER_LINEAR
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0)])
	glow.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	shade.fill_to = Vector2.DOWN
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("03100f00"), Color("03100ff5")])
	skip = ui.button(safe, "Skip Story", finish)
	skip.custom_minimum_size = Vector2(130, 52)
	ui.pin(safe, skip, PRESET_TOP_RIGHT)
	caption = ui.label(safe, "", 24, Fantasy.IVORY_WARM, true)
	if TranslationServer.get_locale().begins_with("my"):
		caption.add_theme_font_size_override("font_size", 19)
		caption.add_theme_constant_override("line_spacing", 5)
	else:
		caption.add_theme_font_override("font", load("res://assets/fonts/Cormorant.ttf"))
	caption.set_anchors_preset(PRESET_CENTER_BOTTOM)
	caption.grow_vertical = GROW_DIRECTION_BEGIN
	if shots.back().has("title"):
		title = ui.label(safe, tr(shots.back().title), 30, Fantasy.GOLD, true)
		title.add_theme_font_override("font", ui.display_font(30, 700))
		title.add_theme_constant_override("outline_size", 4)
		title.modulate.a = 0
	safe.resized.connect(_layout)
	_layout()
	cue.bus = &"Sound Effects"
	add_child(cue)
	gain = effects * 0.24
	_next()


func _layout() -> void:
	var width := minf(780, safe.size.x * 0.86)
	# Shape wrapped text at its final width before measuring its height.
	caption.size.x = width
	caption.size.y = caption.get_minimum_size().y
	caption.position = Vector2((safe.size.x - width) / 2, safe.size.y - 34 - caption.size.y)
	if title:
		var pts := clampi(int(width / 18), 18, 36)
		title.add_theme_font_size_override("font_size", pts)
		title.size.x = width
		title.size.y = title.get_minimum_size().y
		title.position = Vector2(caption.position.x, caption.position.y - title.size.y - 10)


func _next() -> void:
	if index + 1 == shots.size():
		finish()
		return
	advance_time = -1.0
	cue.stop()
	previous = current
	previous_time = elapsed
	index += 1
	elapsed = 0
	var shot: Dictionary = shots[index]
	current = load(shot.image)
	caption.text = tr(shot.text)
	caption.modulate.a = 0
	_layout()
	if shot.has("sound") and gain > 0:
		cue.stream = load(shot.sound)
		cue.volume_linear = 0
		cue.play()
	queue_redraw()


func finish() -> void:
	if exit_time >= 0:
		return
	curtain = ColorRect.new()
	curtain.color = Color("081412")
	curtain.modulate.a = 0
	get_parent().add_child(curtain)
	curtain.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	exit_time = 0
	closing.emit()


# The screen is replaced on completion. Keep the opaque cover above both
# screens until the chapter presentation is ready to reveal.
func reveal(layer: CanvasLayer) -> void:
	curtain.reparent(layer, false)
	var fade := curtain.create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 0.35)
	fade.tween_callback(curtain.queue_free)


func handle(event: InputEvent) -> void:
	if exit_time >= 0:
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		if event.keycode == KEY_ESCAPE:
			finish()
			return
		if event.keycode not in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
			return
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		if event.button_index == JOY_BUTTON_B:
			finish()
			return
		if event.button_index != JOY_BUTTON_A:
			return
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed or (event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT):
			return
		if skip.get_global_rect().has_point(event.position):
			finish()
			return
	else:
		return
	if elapsed >= 0.55 and previous == null and advance_time < 0:
		advance_time = elapsed + 0.22


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	if exit_time >= 0:
		exit_time += dt
		var opacity := 1.0 - smoothstep(0, EXIT_TIME, exit_time)
		curtain.modulate.a = 1.0 - opacity
		cue.volume_linear = minf(cue.volume_linear, gain * opacity)
		if exit_time >= EXIT_TIME:
			set_process(false)
			finished.emit()
		return
	elapsed += dt
	var shot: Dictionary = shots[index]
	if elapsed >= shot.seconds or (advance_time >= 0 and elapsed >= advance_time):
		_next()
		return
	if elapsed >= shot.fade and previous:
		previous = null
	var remaining: float = shot.seconds - elapsed
	caption.modulate.a = smoothstep(0.3, 1.1, elapsed) * smoothstep(0, 0.55, remaining)
	if advance_time >= 0:
		caption.modulate.a *= smoothstep(0, 0.22, advance_time - elapsed)
		remaining = minf(remaining, (advance_time - elapsed) * 3)
	if shot.has("title"):
		title.modulate.a = smoothstep(3.4, 5.3, elapsed)
	if cue.playing:
		cue.volume_linear = gain * smoothstep(0, 0.18, elapsed) * smoothstep(0, 0.6, remaining)
	if not reduced or elapsed <= shot.fade + dt:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("081412"))
	if previous:
		_picture(previous, shots[index - 1], previous_time, 1.0)
	var alpha := smoothstep(0, shots[index].fade, elapsed)
	_picture(current, shots[index], elapsed, alpha)
	var height := maxf(size.y * 0.38, caption.size.y + 108)
	draw_texture_rect(shade, Rect2(0, size.y - height, size.x, height), false)
	for i in shots.size():
		var point := safe.position + Vector2(safe.size.x / 2 + (i - (shots.size() - 1) * 0.5) * 21, safe.size.y - 14)
		draw_set_transform(point, PI / 4)
		draw_rect(Rect2(-4, -4, 8, 8), Fantasy.GOLD if index == i else Color("fff1ceaa"), index == i, -1.0 if index == i else 1.2, true)


func _picture(image: Texture2D, shot: Dictionary, time: float, alpha: float) -> void:
	var t := 0.5 if reduced else smoothstep(0, shot.seconds, time)
	var zoom: Vector2 = shot.zoom
	var pan: Vector2 = shot.get("pan", Vector2.ZERO)
	var dimensions := image.get_size()
	var extent := dimensions * maxf(size.x / dimensions.x, size.y / dimensions.y) * lerpf(zoom.x, zoom.y, t)
	var spare := (extent - size).max(Vector2.ZERO)
	var origin := -spare * 0.5
	origin.x += clampf(size.x * lerpf(pan.x, pan.y, t), -spare.x / 2, spare.x / 2)
	draw_texture_rect(image, Rect2(origin, extent), false, Color(Color.WHITE, alpha))
	if reduced or not shot.has("effect"):
		return
	var center: Vector2 = origin + extent * shot.light
	var magic: bool = shot.effect == "magic"
	var sun: bool = shot.effect == "sun"
	var pulse := sin(time * (8.2 if shot.effect == "candle" else 2.4))
	var radius := extent.y * (0.33 if sun or shot.effect == "gold" else 0.14)
	var halo := Vector2.ONE * radius
	draw_texture_rect(glow, Rect2(center - halo, halo * 2), false, Color(1, 0.78, 0.29, alpha * (0.16 + pulse * 0.04)))
	if sun:
		for i in 3:
			var drift := Vector2(size.x * (i * 0.35 - 0.2 + time * 0.012), size.y * (0.36 + i * 0.07))
			draw_texture_rect(glow, Rect2(drift, size * Vector2(0.73, 0.26)), false, Color(1, 1, 0.92, alpha * 0.13))
	elif magic or shot.effect == "candle":
		for i in 18:
			var phase := fposmod(i * 0.618 + time * (0.22 if magic else 0.09), 1.0)
			var p := Vector2(sin(i * 41.0 + time * 0.32), 0.5 - phase)
			var pos := center + p * (extent.y * 0.16 if magic else extent.y * 0.65)
			draw_circle(pos, 1.5, Color(1, 0.85, 0.47, alpha * sin(phase * PI) * 0.65), true, -1, true)
