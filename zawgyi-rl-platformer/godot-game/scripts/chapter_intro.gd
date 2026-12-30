extends Control
## Cinematic chapter reveal (presentation only; never advances simulation).
## Full-rect overlay: dim + vignette, letterbox bars, a golden diamond emblem
## with the chapter number, chapter label, serif title, centre-expanding
## ornamental divider, subtitle, drifting golden particles and a skip hint.
## Add to the tree, call setup() with the Fantasy UI helper, then play().
## Emits `finished` when the timeline (or a skip fade) completes; cancel()
## tears down instantly without emitting. The host owns skip input.

signal finished
signal entrance(progress: float)

const Fantasy = preload("res://scripts/fantasy.gd")
const IVORY_WARM := Color("f5ebd5")
const GOLD_ANTIQUE := Color("d9bc80")
const BAR_COLOR := Color("020806", 0.96)
const BASE_DURATION := 4.2

var accent := GOLD_ANTIQUE
var reduced_motion := false
var skippable := true

var _playing := false
var _skipping := false
var _done := false
var _tween: Tween
var _ui: Fantasy
var _dim: ColorRect
var _vignette: TextureRect
var _particles: Particles
var _center: CenterContainer
var _column: BoxContainer
var _emblem: Emblem
var _divider: Divider
var _chapter_slot: Control
var _title_slot: Control
var _subtitle_slot: Control
var _chapter: Label
var _title: Label
var _subtitle: Label
var _skip: Label
var _scale := 1.0
var _bar_reveal := 0.0:
	set(value):
		_bar_reveal = value
		queue_redraw()


class Emblem:
	extends Control
	var number_text := "I"
	var font: Font
	var number_size := 20
	var number_offset := Vector2.ZERO
	var accent := Color("d9bc80")
	var sweep := -1.0:
		set(value):
			sweep = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(72, 72)

	func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])

	func _draw() -> void:
		if size.x < 6.0 or size.y < 6.0:
			return
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 3.0
		for i in range(3, 0, -1):
			draw_circle(center, radius + 2.0 + float(i) * 3.0, Color(accent, 0.02 + 0.012 * float(i)))
		draw_colored_polygon(_diamond(center, radius), Color("0a211b", 0.78))
		draw_polyline(_diamond(center, radius) + PackedVector2Array([center + Vector2(0, -radius)]), accent, 1.8, true)
		draw_polyline(_diamond(center, radius * 0.72) + PackedVector2Array([center + Vector2(0, -radius * 0.72)]), Color(accent, 0.55), 1.0, true)
		for vertex: Vector2 in _diamond(center, radius * 0.86):
			var tick := PackedVector2Array([vertex + Vector2(0, -2.5), vertex + Vector2(2.5, 0), vertex + Vector2(0, 2.5), vertex + Vector2(-2.5, 0)])
			draw_colored_polygon(tick, Color(accent, 0.85))
		if font:
			draw_string(font, center + number_offset, number_text, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size, Color("f5ebd5"))
		if sweep >= 0.0 and sweep <= 1.05:
			var sx := lerpf(-radius * 1.25, radius * 1.25, clampf(sweep, 0.0, 1.0))
			for k in range(-14, 15, 3):
				var xoff := sx + float(k)
				if absf(xoff) >= radius:
					continue
				var half := radius - absf(xoff)
				var a := (1.0 - absf(float(k)) / 15.0) * 0.45
				draw_line(center + Vector2(xoff, -half), center + Vector2(xoff, half), Color(1.0, 0.95, 0.8, a), 2.0, true)


class Divider:
	extends Control
	var reveal := 0.0:
		set(value):
			reveal = value
			queue_redraw()
	var accent := Color("d9bc80")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(180, 11)

	func _draw() -> void:
		if size.x < 6.0 or reveal <= 0.01:
			return
		var center := size * 0.5
		var half := size.x * 0.5 * reveal
		var dark := Color("8d8058")
		var segments := 22
		for side in [-1.0, 1.0]:
			for i in segments:
				var t0 := float(i) / segments
				var t1 := float(i + 1) / segments
				var col := accent.lerp(dark, t0) * Color(1, 1, 1, 1.0 - t0 * 0.45)
				draw_line(center + Vector2(side * half * t0, 0), center + Vector2(side * half * t1, 0), col, 1.4, true)
			var tip: Vector2 = center + Vector2(side * half, 0)
			var tip_a := clampf((reveal - 0.75) * 4.0, 0.0, 1.0)
			if tip_a > 0.0:
				var pts := PackedVector2Array([tip + Vector2(0, -3), tip + Vector2(3, 0), tip + Vector2(0, 3), tip + Vector2(-3, 0)])
				draw_colored_polygon(pts, Color("fff0b3", tip_a))
		var r := 4.2 * clampf(reveal * 1.6, 0.0, 1.0)
		if r > 0.5:
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)]), accent)
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r * 0.45), center + Vector2(r * 0.45, 0), center + Vector2(0, r * 0.45), center + Vector2(-r * 0.45, 0)]), Color("f5ebd5"))


class Particles:
	extends Control
	var accent := Color("d9bc80")
	var points: Array[Dictionary] = []
	var alpha := 0.0:
		set(value):
			alpha = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if alpha <= 0.01 or points.is_empty():
			return
		for p: Dictionary in points:
			p["ny"] = float(p["ny"]) - float(p["sp"]) * delta
			if float(p["ny"]) < -1.0:
				p["ny"] = 1.0
			p["ph"] = float(p["ph"]) + delta * 1.4
		queue_redraw()

	func _draw() -> void:
		if alpha <= 0.01 or size.x < 10.0:
			return
		var spread := Vector2(minf(size.x * 0.44, 360.0), minf(size.y * 0.32, 150.0))
		var center := size * 0.5 + Vector2(0, -size.y * 0.02)
		for p: Dictionary in points:
			var pos := center + Vector2(float(p["nx"]) * spread.x, float(p["ny"]) * spread.y)
			var tw := 0.5 + 0.5 * sin(float(p["ph"]))
			var a := alpha * (0.22 + 0.55 * tw)
			var r := float(p["sz"])
			draw_circle(pos, r * 2.4, Color(accent, a * 0.16))
			draw_circle(pos, r, Color(accent, a))


func setup(ui: Fantasy, number: String, chapter_text: String, title_text: String, subtitle_text: String, skip_text: String, accent_color := GOLD_ANTIQUE) -> void:
	_ui = ui
	accent = accent_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.04, 0.03, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette = TextureRect.new()
	_vignette.texture = _vignette_texture()
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.modulate.a = 0.0
	add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_particles = Particles.new()
	_particles.accent = accent
	_particles.points = _make_particles()
	add_child(_particles)
	_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center = CenterContainer.new()
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.pin(self, _center, Control.PRESET_FULL_RECT)
	_column = _ui.stack(_center, false, 10)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem = Emblem.new()
	_emblem.number_text = number
	_emblem.accent = accent
	_emblem.font = _ui.display_font(20, 700)
	_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_column.add_child(_emblem)
	_chapter_slot = _make_slot()
	_chapter = _ui.label(_chapter_slot, chapter_text, 15, accent, true)
	_ui.pin(_chapter_slot, _chapter, Control.PRESET_FULL_RECT)
	_title_slot = _make_slot()
	_title = _ui.label(_title_slot, title_text, 40, IVORY_WARM, true)
	_ui.pin(_title_slot, _title, Control.PRESET_FULL_RECT)
	_divider = Divider.new()
	_divider.accent = accent
	_divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_column.add_child(_divider)
	_subtitle_slot = _make_slot()
	_subtitle = _ui.label(_subtitle_slot, subtitle_text, 16, Color(IVORY_WARM, 0.82), true)
	_ui.pin(_subtitle_slot, _subtitle, Control.PRESET_FULL_RECT)
	for item: Label in [_chapter, _title, _subtitle]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.modulate.a = 0.0
	_soft_shadow(_title, 2)
	_skip = _ui.label(self, skip_text, 12, Color(IVORY_WARM, 0.8), true)
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip.modulate.a = 0.0
	_skip.anchor_left = 0.0
	_skip.anchor_right = 1.0
	_skip.anchor_top = 1.0
	_skip.anchor_bottom = 1.0
	resized.connect(_layout)
	_ui.safe.item_rect_changed.connect(_layout)
	_layout()


func play() -> void:
	if _playing or _done:
		return
	_playing = true
	_reset_state()
	if reduced_motion:
		_show_static()
		_tween = create_tween()
		_tween.tween_interval(0.5)
		_tween.tween_callback(_finish)
		return
	call_deferred("_begin_timeline")


func skip() -> void:
	if _done or not _playing or _skipping or not skippable or not is_inside_tree():
		return
	_skipping = true
	if _tween and _tween.is_valid():
		_tween.kill()
	entrance.emit(1.0)
	_fade_out(0.28)

func cancel() -> void:
	_done = true
	_playing = false
	_skipping = false
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func matches_skip(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B]
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	return false


func _draw() -> void:
	var bar_height := _bar_height() * _bar_reveal
	if bar_height <= 0.5 or size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(0, 0, size.x, bar_height), BAR_COLOR)
	draw_rect(Rect2(0, size.y - bar_height, size.x, bar_height), BAR_COLOR)
	draw_line(Vector2(0, bar_height), Vector2(size.x, bar_height), Color(accent, 0.16), 1.0, true)
	draw_line(Vector2(0, size.y - bar_height), Vector2(size.x, size.y - bar_height), Color(accent, 0.16), 1.0, true)


func _make_slot() -> Control:
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(slot)
	return slot


func _vignette_texture() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	texture.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.42)])
	return texture


func _make_particles() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	var points: Array[Dictionary] = []
	for i in 26:
		points.append({
			"nx": rng.randf_range(-1.0, 1.0),
			"ny": rng.randf_range(-1.0, 1.0),
			"sp": rng.randf_range(0.008, 0.028),
			"ph": rng.randf_range(0.0, TAU),
			"sz": rng.randf_range(1.1, 2.3),
		})
	return points


func _is_burmese() -> bool:
	return TranslationServer.get_locale().begins_with("my")


func _style_label(item: Label, pts: int, weight: int, spacing: int) -> void:
	item.add_theme_font_override("font", _ui.display_font(pts, weight, spacing))
	item.add_theme_font_size_override("font_size", pts)


func _soft_shadow(item: Label, offset_y: int) -> void:
	item.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	item.add_theme_constant_override("shadow_offset_y", offset_y)
	item.add_theme_constant_override("shadow_offset_x", 0)


func _bar_height() -> float:
	return size.y * 0.045


func _layout() -> void:
	if _ui == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var safe := _ui.safe.get_rect()
	_scale = clampf(safe.size.y / 540.0, 0.7, 1.25)
	if safe.size.x < 700.0:
		_scale = minf(_scale, clampf(safe.size.x / 800.0, 0.62, 1.0))
	var narrow := safe.size.x < 600.0
	var title_pts := clampi(int(round(46.0 * _scale)), 26, 54)
	var chapter_pts := maxi(11, int(round(15.0 * _scale)))
	var subtitle_pts := maxi(12, int(round(16.0 * _scale)))
	var skip_pts := maxi(11, int(round(12.0 * _scale)))
	var chapter_spacing := 0 if _is_burmese() else maxi(2, int(round(4.0 * _scale)))
	_style_label(_chapter, chapter_pts, 600, chapter_spacing)
	_style_label(_title, title_pts, 700, 0)
	_style_label(_subtitle, subtitle_pts, 400, 0)
	_style_label(_skip, skip_pts, 400, 0)
	var title_w := minf(safe.size.x * 0.9, 760.0)
	_title_slot.custom_minimum_size = Vector2(title_w, title_pts * (2.9 if narrow else 1.55))
	_chapter_slot.custom_minimum_size = Vector2(minf(title_w, 420.0), chapter_pts * 1.6)
	_subtitle_slot.custom_minimum_size = Vector2(minf(title_w * 0.85, 640.0), subtitle_pts * 1.7)
	var emblem_px := clampf(74.0 * _scale, 52.0, 92.0)
	_emblem.custom_minimum_size = Vector2(emblem_px, emblem_px)
	_emblem.pivot_offset = Vector2(emblem_px, emblem_px) * 0.5
	_emblem.number_size = clampi(int(round((emblem_px * 0.5 - 3.0) * 0.78)), 12, 28)
	_emblem.number_offset = Fantasy.numeral_offset(_emblem.font, _emblem.number_text, _emblem.number_size)
	_divider.custom_minimum_size = Vector2(clampf(title_w * 0.42, 120.0, 260.0), 11.0)
	_column.add_theme_constant_override("separation", maxi(4, int(round(9.0 * _scale))))
	_center.offset_left = safe.position.x
	_center.offset_top = safe.position.y
	_center.offset_right = safe.end.x - size.x
	_center.offset_bottom = safe.end.y - size.y - safe.size.y * 0.07
	queue_redraw()
	var skip_h := _skip.get_combined_minimum_size().y
	var skip_bottom := maxf(size.y - safe.end.y, _bar_height()) + 14.0 * _scale
	_skip.offset_left = _center.offset_left
	_skip.offset_right = _center.offset_right
	_skip.offset_top = -skip_bottom - skip_h
	_skip.offset_bottom = -skip_bottom


func _reset_state() -> void:
	_dim.color = Color(0.01, 0.04, 0.03, 0.0)
	_bar_reveal = 0.0
	_vignette.modulate.a = 0.0
	_column.modulate.a = 1.0
	_emblem.modulate.a = 0.0
	_emblem.scale = Vector2.ONE * 0.88
	_emblem.sweep = -0.1
	_divider.reveal = 0.0
	_particles.alpha = 0.0
	for item: Label in [_chapter, _title, _subtitle, _skip]:
		item.modulate.a = 0.0


func _show_static() -> void:
	_dim.color = Color(0.01, 0.04, 0.03, 0.16)
	_bar_reveal = 1.0
	_vignette.modulate.a = 0.5
	_emblem.modulate.a = 1.0
	_emblem.scale = Vector2.ONE
	_emblem.sweep = -1.0
	_divider.reveal = 1.0
	for item: Label in [_chapter, _title, _subtitle]:
		item.modulate.a = 1.0
	_skip.modulate.a = 0.8


func _begin_timeline() -> void:
	if _done or _skipping or not _playing or not is_inside_tree():
		return
	_layout()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_dim, "color:a", 0.38, 0.45)
	_tween.tween_property(self, "_bar_reveal", 1.0, 0.45)
	_tween.tween_property(_vignette, "modulate:a", 1.0, 0.65)
	_tween.tween_property(_emblem, "modulate:a", 1.0, 0.4).set_delay(0.2)
	_tween.tween_property(_emblem, "scale", Vector2.ONE, 0.5).set_delay(0.2)
	_tween.tween_property(_emblem, "sweep", 1.15, 0.7).set_delay(0.55)
	_tween.tween_property(_chapter, "modulate:a", 1.0, 0.35).set_delay(0.45)
	_tween.tween_property(_title, "modulate:a", 1.0, 0.55).set_delay(0.6)
	_tween.tween_property(_divider, "reveal", 1.0, 0.4).set_delay(0.9)
	_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.45).set_delay(1.15)
	_tween.tween_property(_particles, "alpha", 0.7, 0.8).set_delay(0.65)
	_tween.tween_property(_skip, "modulate:a", 1.0, 0.3).set_delay(0.55)
	_tween.chain().tween_method(entrance.emit, 0.0, 1.0, BASE_DURATION - 1.6 - 0.55).set_trans(Tween.TRANS_LINEAR)
	_tween.chain().tween_callback(_fade_out.bind(0.55))


func _fade_out(seconds: float) -> void:
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_column, "modulate:a", 0.0, seconds)
	_tween.tween_property(_skip, "modulate:a", 0.0, seconds)
	_tween.tween_property(_particles, "alpha", 0.0, seconds)
	_tween.tween_property(self, "_bar_reveal", 0.0, seconds)
	_tween.tween_property(_dim, "color:a", 0.0, seconds)
	_tween.tween_property(_vignette, "modulate:a", 0.0, seconds)
	_tween.chain().tween_callback(_finish)


func _finish() -> void:
	if _done:
		return
	_done = true
	_playing = false
	finished.emit()
