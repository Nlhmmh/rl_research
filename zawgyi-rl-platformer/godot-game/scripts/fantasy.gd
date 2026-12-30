extends Control

const FONT = preload("res://assets/fonts/Myanmar.ttf")
const GOLD := Color("e8c987")
const IVORY := Color("f2e5cc")
const MUTED := Color("bdb69d")
const DARK := Color("0c211bfa")
const FOREST := Color("17332aed")
const EDGE := Color("b58c46")
const SUCCESS := Color("85c9a1")
const LOSS := Color("d66b60")
const GAP := 8
const QUICK := 0.11
const FADE := 0.22
var reduced := false
var effects_tier := 1
const SAFE_MARGIN := Vector2(14, 10)

var safe := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	# Keep the full shaped line, balancing the extra descent of Myanmar.ttf.
	var face := FontVariation.new()
	face.base_font = FONT
	face.spacing_top = 1 if TranslationServer.get_locale() == "my" else 0
	face.spacing_bottom = -4
	theme.default_font = face
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", IVORY)
	theme.set_constant("line_spacing", "Label", 0)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fill := FOREST
		var edge := Color("48543d")
		match state:
			"hover":
				fill = Color("415337")
				edge = GOLD
			"pressed":
				fill = Color("8b2029")
			"disabled":
				fill = Color("211a14")
				edge = MUTED
			"focus":
				fill = Color.TRANSPARENT
				edge = GOLD
		var style := box(fill, edge, 3, 3)
		if state == "focus":
			style.set_border_width_all(2)
		theme.set_stylebox(state, "Button", style)
	theme.set_color("font_color", "Button", IVORY)
	theme.set_color("font_hover_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_stylebox("panel", "TooltipPanel", box(DARK, EDGE, 6))
	theme.set_color("font_color", "TooltipLabel", IVORY)
	theme.set_stylebox("slider", "HSlider", box(Color("061611"), Color("48543d"), 2))
	for state: String in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(state, "HSlider", box(EDGE, GOLD, 2))
	var knob := GradientTexture2D.new()
	knob.width = 18
	knob.height = 18
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1, 0.5)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0, 0.65, 0.84, 1])
	knob.gradient.colors = PackedColorArray([IVORY, GOLD, EDGE, Color.TRANSPARENT])
	for state: String in ["grabber", "grabber_highlight"]:
		theme.set_icon(state, "HSlider", knob)
	theme.set_stylebox("scroll", "VScrollBar", box(DARK, DARK, 4))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", box(EDGE, EDGE, 3))
	add_child(safe)
	resized.connect(layout)
	get_viewport().size_changed.connect(layout)
	layout()


func layout() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser and browser.zawgyiSafeInsets != null:
			var insets: JavaScriptObject = browser.zawgyiSafeInsets()
			# Browser insets are CSS pixels. Map them to the stretched UI size.
			var scale_to_ui := size / Vector2(maxf(1, insets.width), maxf(1, insets.height))
			area.position = Vector2(insets.left, insets.top) * scale_to_ui
			area.size -= area.position + Vector2(insets.right, insets.bottom) * scale_to_ui
	elif DisplayServer.is_touchscreen_available():
		var bounds := Rect2(DisplayServer.get_display_safe_area())
		if bounds.has_area():
			var intersection := area.intersection(get_viewport().get_screen_transform().affine_inverse() * bounds)
			if intersection.has_area():
				area = intersection
	safe.position = area.position + SAFE_MARGIN
	safe.size = (area.size - SAFE_MARGIN * 2.0).max(Vector2.ZERO)


func box(fill: Color, edge := EDGE, pad := GAP, radius := 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1)
	style.border_color = edge
	style.set_content_margin_all(pad)
	style.set_corner_radius_all(radius)
	if fill.a > 0.8:
		style.shadow_size = 2
		style.shadow_offset = Vector2(0, 2)
		style.shadow_color = Color("050e0b66")
	return style


func pin(parent: Control, node: Control, preset: LayoutPreset) -> void:
	if not node.get_parent():
		parent.add_child(node)
	node.set_anchors_and_offsets_preset(preset)
	if preset in [PRESET_CENTER, PRESET_CENTER_TOP, PRESET_CENTER_BOTTOM]:
		node.grow_horizontal = GROW_DIRECTION_BOTH
	if preset in [PRESET_TOP_RIGHT, PRESET_BOTTOM_RIGHT, PRESET_CENTER_RIGHT]:
		node.grow_horizontal = GROW_DIRECTION_BEGIN
	if preset in [PRESET_BOTTOM_LEFT, PRESET_BOTTOM_RIGHT, PRESET_CENTER_BOTTOM]:
		node.grow_vertical = GROW_DIRECTION_BEGIN
	if preset in [PRESET_CENTER, PRESET_CENTER_RIGHT]:
		node.grow_vertical = GROW_DIRECTION_BOTH


func stack(parent: Control, horizontal := false, gap := GAP) -> BoxContainer:
	var group: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.add_theme_constant_override("separation", gap)
	parent.add_child(group)
	return group


func label(parent: Control, content: String, pts := 16, color := IVORY, wrap := false) -> Label:
	var item := Label.new()
	item.text = content
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size", pts)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_shadow_color", Color("030e0b"))
	item.add_theme_constant_override("shadow_offset_y", 1)
	item.add_theme_constant_override("outline_size", 0)
	item.add_theme_color_override("font_outline_color", Color("081c17cf"))
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(item)
	return item


func icon(item: Button, key: String, hint := "") -> void:
	item.set_meta("glyph", key)
	item.set_meta("hint_key", hint if hint else key)
	item.add_theme_constant_override("icon_max_width", 30 if DisplayServer.is_touchscreen_available() else 20)
	item.icon = load("res://assets/ui/icons/%s.svg" % key)
	item.tooltip_text = tr(hint if hint else key)
	item.accessibility_name = item.tooltip_text
	if item.text.is_empty():
		item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


func translate_icons() -> void:
	for item: Node in find_children("*", "Button", true, false):
		if item.has_meta("glyph"):
			icon(item, item.get_meta("glyph"), item.get_meta("hint_key"))


func bug(parent: Control) -> void:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(18, 18)
	mark.size_flags_vertical = SIZE_SHRINK_CENTER
	mark.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(mark)
	mark.draw.connect(func() -> void:
		mark.draw_circle(Vector2(9, 5), 3, GOLD, true, -1, true)
		mark.draw_circle(Vector2(9, 11), 5, GOLD, true, -1, true)
		mark.draw_line(Vector2(9, 8), Vector2(9, 16), DARK, 1)
		for side in [-1, 1]:
			for y in [-1, 0, 1]:
				mark.draw_line(Vector2(9 + side * 3, 11 + y * 2), Vector2(9 + side * 8, 11 + y * 5), GOLD, 1.4, true)
	)

func button(parent: Control, title: String, callback: Callable, glyph := "", art := "") -> Button:
	var item := Button.new()
	item.size_flags_vertical = SIZE_SHRINK_CENTER
	item.custom_minimum_size = Vector2(40, 40)
	if DisplayServer.is_touchscreen_available():
		# Icon-only toolbar buttons (Pause/Restart, dialog utilities) get a
		# full 52px target on touch screens instead of shrinking to fit.
		item.custom_minimum_size = Vector2(58, 58) if glyph and title.is_empty() else Vector2(50, 50)
	if glyph and title:
		# One measured group, so the icon cannot drift to the edge of a wide button.
		var group := stack(item, true, 6)
		group.mouse_filter = MOUSE_FILTER_IGNORE
		pin(item, group, PRESET_FULL_RECT)
		if glyph == "Bug":
			bug(group)
		else:
			var symbol := TextureRect.new()
			symbol.texture = load("res://assets/ui/icons/%s.svg" % glyph)
			symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			symbol.custom_minimum_size.x = 18
			symbol.mouse_filter = MOUSE_FILTER_IGNORE
			group.add_child(symbol)
		label(group, title, 15)
		item.accessibility_name = tr(title)
		var measure := func() -> void:
			item.custom_minimum_size.x = group.get_combined_minimum_size().x + 24
		group.minimum_size_changed.connect(measure)
		measure.call()
	else:
		item.text = title
		if glyph:
			icon(item, glyph)
	if art:
		# All six images share an 816 x 126 canvas and a centered face.
		item.custom_minimum_size = Vector2(272, 42) if not DisplayServer.is_touchscreen_available() else Vector2(298, 46)
		item.size_flags_horizontal = SIZE_SHRINK_CENTER
		for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			var style := StyleBoxTexture.new()
			var variant := "pressed" if state == "hover_pressed" else ("normal" if state == "disabled" else state)
			style.texture = load("res://assets/ui/buttons/button-%s-%s.png" % [art, variant])
			style.set_content_margin_all(0)
			style.content_margin_top = 2
			if state == "disabled":
				style.modulate_color = MUTED
			item.add_theme_stylebox_override(state, style)
		item.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		item.focus_entered.connect(func() -> void: item.self_modulate = Color(1.22, 1.18, 1.08))
		item.focus_exited.connect(func() -> void: item.self_modulate = Color.WHITE)
		if art == "secondary":
			for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
				item.add_theme_color_override(state, Color("381909"))
		item.add_theme_font_size_override("font_size", 16 if TranslationServer.get_locale() == "my" else 17)
	if callback.is_valid():
		item.pressed.connect(callback)
	item.button_down.connect(feedback.bind(item, 0.97))
	item.button_up.connect(feedback.bind(item, 1.0))
	item.mouse_entered.connect(feedback.bind(item, 1.01))
	item.mouse_exited.connect(feedback.bind(item, 1.0))
	parent.add_child(item)
	return item


func light(item: Button, menu_row := false) -> Button:
	item.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	item.add_theme_stylebox_override("hover", box(Color("38533d99"), Color.TRANSPARENT, 0))
	if menu_row:
		var group: HBoxContainer = item.get_child(0)
		group.alignment = BoxContainer.ALIGNMENT_BEGIN
		group.offset_left = 12
		group.offset_right = -12
		var spacer := Control.new()
		spacer.mouse_filter = MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = SIZE_EXPAND_FILL
		group.add_child(spacer)
		label(group, "›", 16, EDGE)
	return item


func metric_grid(parent: Control, keys: Array, values: Array) -> Array[Label]:
	var grid := GridContainer.new()
	grid.columns = mini(keys.size(), 3)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	grid.resized.connect(func() -> void: grid.columns = mini(keys.size(), 2 if grid.size.x < 310 else 3))
	var numbers: Array[Label] = []
	for i in keys.size():
		var cell := stack(grid, false, -4)
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		numbers.append(label(cell, str(values[i]), 19, GOLD))
		label(cell, keys[i], 13, MUTED, true)
	return numbers


func motion(node: Control, key: String, property: String, target: Variant, duration := FADE, delay := 0.0) -> void:
	var old: Tween = node.get_meta(key) if node.has_meta(key) else null
	if old and old.is_valid():
		old.kill()
	if reduced:
		node.set_indexed(NodePath(property), target)
		return
	var tween := node.create_tween()
	node.set_meta(key, tween)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, property, target, duration).set_delay(delay)


func feedback(item: Button, factor: float) -> void:
	item.pivot_offset = item.size / 2
	motion(item, "press", "scale", Vector2.ONE * factor, QUICK)


func appear(item: Control, delay := 0.0, duration := FADE) -> void:
	item.modulate.a = 0
	motion(item, "fade", "modulate:a", 1.0, duration, delay)


func float_in(item: Control, top: float) -> void:
	appear(item, 0, 0.18)
	item.offset_top = top + 6
	motion(item, "slide", "offset_top", top, FADE)


func gild(item: Control, delay := 0.0) -> void:
	appear(item, delay)
	item.self_modulate = Color("ffdd93")
	motion(item, "gold", "self_modulate", Color.WHITE, 0.48, delay)


func meter(parent: Control, width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, 5)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.step = 0.01
	bar.add_theme_stylebox_override("background", box(DARK, Color("48543d"), 0))
	bar.add_theme_stylebox_override("fill", box(EDGE, GOLD, 0))
	parent.add_child(bar)
	return bar


func aura(parent: Control, tint: Color, dimensions: Vector2) -> TextureRect:
	var glow := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1, 0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([tint, Color(tint, 0)])
	glow.texture = gradient
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.custom_minimum_size = dimensions
	pin(parent, glow, PRESET_CENTER)
	return glow


func jewel(parent: Control, texture: Texture2D, height: float, shine: bool) -> void:
	var slot := Control.new()
	slot.custom_minimum_size.y = height
	parent.add_child(slot)
	if shine:
		var halo := aura(slot, Color("ffc44e99"), Vector2.ONE * height * 1.28)
		if not reduced:
			var pulse := halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			pulse.tween_property(halo, "modulate:a", 0.55, 1.6)
			pulse.tween_property(halo, "modulate:a", 1.0, 1.6)
		if not reduced and effects_tier > 0 and DisplayServer.get_name() != "headless":
			var dust := CPUParticles2D.new()
			dust.amount = 9
			dust.lifetime = 1.5
			dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			dust.emission_rect_extents = Vector2(height * 0.65, height * 0.3)
			dust.gravity = Vector2(0, -10)
			dust.color_initial_ramp = Gradient.new()
			dust.color_initial_ramp.colors = PackedColorArray([SUCCESS, GOLD])
			dust.scale_amount_min = 1
			dust.scale_amount_max = 3
			slot.add_child(dust)
			slot.resized.connect(func() -> void: dust.position = slot.size * 0.5)
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pin(slot, art, PRESET_FULL_RECT)
	if shine and not reduced:
		gild(art, 0.08)
		var drift := art.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		drift.tween_property(art, "position:y", -4.0, 1.9)
		drift.tween_property(art, "position:y", 0.0, 1.9)


func ornament(frame: Control) -> void:
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := Vector2(0 if x == 1 else frame.size.x, 0 if y == 1 else frame.size.y)
			var points := PackedVector2Array()
			for point: Vector2 in [Vector2(23, 5), Vector2(12, 5), Vector2(5, 12), Vector2(5, 5), Vector2(12, 12), Vector2(5, 12), Vector2(5, 23)]:
				points.append(corner + point * Vector2(x, y))
			frame.draw_polyline(points, EDGE, 1.0)


# --- Level indicator + journey progress (presentation only) ---

const IVORY_WARM := Color("f5e8c8")
const GOLD_ANTIQUE := Color("d6b875")
const GOLD_LUMINOUS := Color("fff0b3")
const BRONZE_MUTED := Color("8d8058")
const FOREST_DEEP := Color("142c27")
const TRACK_DARK := Color("081b16")
const HIGHLIGHT := Color("fff5d6")


static func numeral_offset(font: Font, numeral: String, points: int) -> Vector2:
	var line := TextLine.new()
	line.add_string(numeral, font, points)
	var text_server := TextServerManager.get_primary_interface()
	var pen_x := 0.0
	var top_left := Vector2(INF, INF)
	var bottom_right := Vector2(-INF, -INF)
	for glyph: Dictionary in text_server.shaped_text_get_glyphs(line.get_rid()):
		if glyph.font_rid.is_valid():
			var outline := text_server.font_get_glyph_contours(glyph.font_rid, glyph.font_size, glyph.index)
			var vertices: PackedVector3Array = outline.get("points", PackedVector3Array())
			var origin: Vector2 = Vector2(pen_x, 0) + glyph.offset
			for vertex: Vector3 in vertices:
				var point := origin + Vector2(vertex.x, vertex.y)
				top_left = top_left.min(point)
				bottom_right = bottom_right.max(point)
		pen_x += glyph.advance * glyph.repeat
	if top_left.is_finite():
		return -(top_left + bottom_right) * 0.5
	return Vector2(-line.get_line_width(), line.get_line_ascent() - line.get_line_descent()) * 0.5


class LevelEmblem:
	extends Control
	const NUMBER_SIZE := 15
	var number_text := "01"
	var font: Font
	var number_offset := Vector2.ZERO
	var glow := 0.0:
		set(value):
			glow = value
			queue_redraw()
	var _breathe: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(44, 44)

	func begin_breathe(reduced_motion: bool) -> void:
		if _breathe and _breathe.is_valid():
			_breathe.kill()
		if reduced_motion:
			glow = 0.5
			return
		_breathe = create_tween().set_loops()
		_breathe.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_breathe.tween_property(self, "glow", 1.0, 1.5)
		_breathe.tween_property(self, "glow", 0.0, 1.5)

	func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 2.0
		# Soft breathing halo, drawn behind the emblem body.
		for i in range(3, 0, -1):
			var halo_r := radius + 2.0 + float(i) * 2.0 + glow * 1.5
			draw_circle(center, halo_r, Color(1.0, 0.94, 0.70, 0.03 + 0.015 * glow))
		draw_colored_polygon(_diamond(center, radius), Color(0.078, 0.173, 0.153, 0.92))
		draw_polyline(_diamond(center, radius) + PackedVector2Array([center + Vector2(0, -radius)]), Color("d6b875"), 1.5, true)
		draw_polyline(_diamond(center, radius * 0.74) + PackedVector2Array([center + Vector2(0, -radius * 0.74)]), Color(0.553, 0.502, 0.345, 0.75), 1.0, true)
		# Burmese-pattern corner ticks at each vertex.
		for vertex: Vector2 in _diamond(center, radius * 0.87):
			var tick := PackedVector2Array([vertex + Vector2(0, -2.5), vertex + Vector2(2.5, 0), vertex + Vector2(0, 2.5), vertex + Vector2(-2.5, 0)])
			draw_colored_polygon(tick, Color("d6b875", 0.85))
		if font:
			draw_string(font, center + number_offset, number_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, Color("fff0b3"))


class OrnamentalDivider:
	extends Control
	var reveal := 1.0:
		set(value):
			reveal = value
			queue_redraw()
	var shimmer := -1.0:
		set(value):
			shimmer = value
			queue_redraw()
	var _tween: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(120, 9)

	func reveal_anim(reduced_motion: bool) -> void:
		if _tween and _tween.is_valid():
			_tween.kill()
		if reduced_motion:
			reveal = 1.0
			shimmer = -1.0
			return
		reveal = 0.0
		shimmer = -0.2
		_tween = create_tween()
		_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(self, "reveal", 1.0, 0.55).set_delay(0.08)
		_tween.parallel().tween_property(self, "shimmer", 1.2, 0.85).set_delay(0.2).set_ease(Tween.EASE_IN_OUT)

	func _draw() -> void:
		var w := size.x * reveal
		if w <= 1.0:
			return
		var y := size.y * 0.5
		var segments := 28
		for i in segments:
			var t0 := float(i) / segments
			var t1 := float(i + 1) / segments
			var fade := 1.0 - t0 * 0.55
			var col := Color("8d8058").lerp(Color("d6b875"), t0) * Color(1, 1, 1, fade)
			draw_line(Vector2(w * t0, y), Vector2(w * t1 + 1.0, y), col, 1.4, true)
		if shimmer >= 0.0 and shimmer <= 1.0:
			var sx := w * shimmer
			for k in range(-8, 9, 2):
				var a := (1.0 - absf(k) / 9.0) * 0.55
				draw_line(Vector2(sx + k, y - 1.5), Vector2(sx + k, y + 1.5), Color("fff5d6", a), 1.2, true)
		var tip := Vector2(w, y)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -3), tip + Vector2(3, 0), tip + Vector2(0, 3), tip + Vector2(-3, 0)]), Color("fff0b3"))


class JourneyTrack:
	extends Control
	const THRESHOLDS := [0.25, 0.5, 0.75]
	var shown := 0.0:
		set(value):
			shown = value
			queue_redraw()
	var target_frac := 0.0
	var pulse := 0.0:
		set(value):
			pulse = value
			queue_redraw()
	var shimmer := -1.0:
		set(value):
			shimmer = value
			queue_redraw()
	var flash := 0.0:
		set(value):
			flash = value
			queue_redraw()
	var completion := 0.0:
		set(value):
			completion = value
			queue_redraw()
	var stone_texture: Texture2D
	var stone_region := Rect2()
	var celebrations: Array[bool] = [false, false, false]
	var completed := false
	var _move: Tween
	var _flash_tween: Tween
	var _done_tween: Tween
	var _idle: Array[Tween] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(180, 24)

	func begin_idle(reduced_motion: bool) -> void:
		for tween: Tween in _idle:
			if tween and tween.is_valid():
				tween.kill()
		_idle.clear()
		if reduced_motion:
			pulse = 0.5
			shimmer = -1.0
			return
		var breathe := create_tween().set_loops()
		breathe.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		breathe.tween_property(self, "pulse", 1.0, 1.35)
		breathe.tween_property(self, "pulse", 0.0, 1.35)
		_idle.append(breathe)
		shimmer = -0.25
		var sweep := create_tween().set_loops()
		sweep.tween_property(self, "shimmer", 1.25, 3.2).set_trans(Tween.TRANS_LINEAR)
		sweep.tween_interval(0.9)
		_idle.append(sweep)

	func _kill(tween: Tween) -> void:
		if tween and tween.is_valid():
			tween.kill()

	func set_target(frac: float, duration: float, reduced_motion: bool) -> void:
		frac = clampf(frac, 0.0, 1.0)
		if is_equal_approx(frac, target_frac) and not (duration > 0.0 and not reduced_motion):
			if is_equal_approx(shown, frac):
				return
		var previous := target_frac
		target_frac = frac
		_kill(_move)
		if previous < 1.0 and frac < 0.98:
			completed = false
		if reduced_motion or duration <= 0.0:
			shown = frac
			_check_crossings(previous, frac)
			return
		_move = create_tween()
		_move.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move.tween_method(_apply_shown, shown, frac, duration)

	func _apply_shown(value: float) -> void:
		var previous := shown
		shown = value
		_check_crossings(previous, value)

	func _check_crossings(from_v: float, to_v: float) -> void:
		for i in THRESHOLDS.size():
			var mark: float = THRESHOLDS[i]
			if not celebrations[i] and from_v < mark and to_v >= mark:
				celebrations[i] = true
				_kill(_flash_tween)
				flash = 1.0
				_flash_tween = create_tween()
				_flash_tween.tween_property(self, "flash", 0.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			elif celebrations[i] and to_v < mark - 0.03:
				celebrations[i] = false
		if not completed and from_v < 1.0 and to_v >= 1.0:
			completed = true
			_kill(_done_tween)
			completion = 0.0
			_done_tween = create_tween()
			_done_tween.tween_property(self, "completion", 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func reset_journey() -> void:
		_kill(_move)
		_kill(_flash_tween)
		_kill(_done_tween)
		target_frac = 0.0
		shown = 0.0
		flash = 0.0
		completion = 0.0
		completed = false
		celebrations = [false, false, false]
		queue_redraw()

	func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])

	func _draw() -> void:
		var cy := size.y * 0.5
		var x0 := 15.0
		var x1 := size.x - 25.0
		if x1 - x0 < 24.0:
			x1 = x0 + 24.0
		# Starting ornament.
		var start := Vector2(7.0, cy)
		draw_polyline(_diamond(start, 3.5) + PackedVector2Array([start + Vector2(0, -3.5)]), Color("d6b875"), 1.2, true)
		if shown <= 0.001:
			draw_colored_polygon(_diamond(start, 2.2), Color("fff0b3"))
		# Track body and muted antique outline.
		var track := Rect2(x0, cy - 3.0, x1 - x0, 6.0)
		draw_rect(track, Color("081b16"), true)
		draw_rect(track, Color("8d8058", 0.9), false, 1.0, true)
		# Milestone ticks (under the fill edge where reached).
		for i in THRESHOLDS.size():
			var mark_x: float = x0 + THRESHOLDS[i] * (x1 - x0)
			var tick_c := Vector2(mark_x, cy)
			if celebrations[i]:
				draw_colored_polygon(_diamond(tick_c, 3.0), Color("fff0b3"))
			else:
				draw_polyline(_diamond(tick_c, 3.0) + PackedVector2Array([tick_c + Vector2(0, -3.0)]), Color("d6b875", 0.8), 1.0, true)
		# Golden gradient fill.
		var fill_w := (x1 - x0) * shown
		if fill_w > 1.0:
			var segments := maxi(2, int(fill_w / 6.0))
			for i in segments:
				var fx0 := x0 + fill_w * float(i) / segments
				var fx1 := x0 + fill_w * float(i + 1) / segments
				var t := (fx0 - x0) / maxf(1.0, x1 - x0)
				var col := Color("8d8058").lerp(Color("d6b875"), clampf(t * 1.6, 0.0, 1.0)).lerp(Color("fff0b3"), clampf((t - 0.55) * 1.4, 0.0, 1.0))
				draw_rect(Rect2(fx0, cy - 2.0, fx1 - fx0 + 1.0, 4.0), col, true)
			# Shimmer, clipped to the filled portion.
			if shimmer >= 0.0 and shimmer <= 1.0:
				var sx := x0 + shimmer * (fill_w + 24.0) - 12.0
				for k in range(-12, 13, 3):
					var bx := sx + float(k)
					if bx < x0 + 1.0 or bx > x0 + fill_w - 1.0:
						continue
					var a := (1.0 - absf(k) / 13.0) * 0.38
					draw_rect(Rect2(bx, cy - 2.0, 2.0, 4.0), Color("fff5d6", a), true)
		# Completion pulse across the track.
		if completion > 0.0:
			var pa := 1.0 - completion
			draw_line(Vector2(x0, cy), Vector2(x1, cy), Color("fff5d6", pa * 0.55), 3.0, true)
			draw_circle(Vector2(x1 + 9.0, cy), 4.0 + completion * 13.0, Color("fff0b3", pa * 0.22))
		# Destination Philosopher's Stone.
		var stone_rect := Rect2(x1 + 1.0, cy - 9.0, 18.0, 18.0)
		if stone_texture and stone_region.has_area():
			if completed:
				draw_circle(stone_rect.get_center(), 11.0 + pulse * 1.5, Color("fff0b3", 0.18 + 0.08 * pulse))
			draw_texture_rect_region(stone_texture, stone_region, stone_rect, Color.WHITE)
		else:
			draw_colored_polygon(_diamond(stone_rect.get_center(), 6.0), Color("fff0b3"))
		# Milestone sparkle burst at the crossed tick.
		if flash > 0.0:
			var hit := Vector2(x0 + shown * (x1 - x0), cy)
			# Brighten the tick nearest the current position.
			for i in THRESHOLDS.size():
				if celebrations[i]:
					var mx: float = x0 + THRESHOLDS[i] * (x1 - x0)
					if absf(mx - hit.x) < 3.0:
						hit.x = mx
			for j in 6:
				var angle := TAU * float(j) / 6.0 + 0.4
				var dist := 3.0 + (1.0 - flash) * 9.0
				var pos := hit + Vector2(cos(angle) * dist, sin(angle) * dist * 0.55)
				draw_circle(pos, 1.3, Color("fff5d6", flash * 0.9))
		# Luminous diamond indicator (centre clamped inside the track).
		var cx := clampf(x0 + shown * (x1 - x0), x0 + 2.0, x1 - 2.0)
		var center := Vector2(cx, cy)
		var grow := sin(pulse * PI) * 0.8
		for i in range(3, 0, -1):
			draw_circle(center, 7.0 + float(i) * 2.5 + grow, Color("fff0b3", 0.05 + 0.02 * pulse))
		draw_colored_polygon(_diamond(center, 5.5 + grow * 0.4), Color("fff0b3"))
		draw_polyline(_diamond(center, 5.5 + grow * 0.4) + PackedVector2Array([center + Vector2(0, -5.5 - grow * 0.4)]), Color("fff5d6"), 1.0, true)
		draw_colored_polygon(_diamond(center, 2.0), Color("fff5d6"))


func display_font(pts: int, weight: int = 600, spacing: int = 0) -> Font:
	var face := FontVariation.new()
	if TranslationServer.get_locale() == "my":
		face.base_font = FONT
	else:
		face.base_font = preload("res://assets/fonts/Cinzel.ttf")
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	face.spacing_glyph = spacing
	return face


func hud_text(parent: Control, content: String, pts: int, color: Color, serif := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var item := label(parent, content, pts, color)
	item.horizontal_alignment = align
	if serif:
		item.add_theme_font_override("font", display_font(pts, 600, 2 if pts <= 12 else 0))
	return item


func level_emblem(parent: Control) -> Control:
	var emblem := LevelEmblem.new()
	emblem.font = display_font(emblem.NUMBER_SIZE, 600)
	emblem.number_offset = numeral_offset(emblem.font, emblem.number_text, emblem.NUMBER_SIZE)
	parent.add_child(emblem)
	emblem.begin_breathe(reduced)
	return emblem


func ornamental_divider(parent: Control, width: float) -> Control:
	var divider := OrnamentalDivider.new()
	divider.custom_minimum_size = Vector2(width, 9)
	parent.add_child(divider)
	return divider


func level_backdrop(parent: Control) -> TextureRect:
	var plate := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.width = 256
	gradient.height = 64
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2.ZERO
	gradient.fill_to = Vector2.RIGHT
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.8, 1.0])
	gradient.gradient.colors = PackedColorArray([
		Color("142c27", 0.55),
		Color("142c27", 0.5),
		Color("142c27", 0.3),
		Color("142c27", 0.08),
		Color("142c27", 0.0),
	])
	plate.texture = gradient
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	pin(parent, plate, Control.PRESET_TOP_LEFT)
	return plate


func journey_track(parent: Control, width: float) -> Control:
	var track := JourneyTrack.new()
	track.custom_minimum_size = Vector2(width, 24)
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/objects/philosopher-stone.png")
	atlas.region = Rect2(0, 210, 249, 272)
	track.stone_texture = atlas
	track.stone_region = atlas.region
	parent.add_child(track)
	track.begin_idle(reduced)
	return track