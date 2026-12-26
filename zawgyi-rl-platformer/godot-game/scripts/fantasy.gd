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
	if DisplayServer.is_touchscreen_available():
		var bounds := Rect2(DisplayServer.get_display_safe_area())
		if bounds.has_area():
			area = area.intersection(get_viewport().get_screen_transform().affine_inverse() * bounds)
	safe.position = area.position + Vector2(14, 10)
	safe.size = area.size - Vector2(28, 20)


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
		if not reduced:
			var dust := CPUParticles2D.new()
			dust.amount = 9
			dust.lifetime = 1.5
			dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			dust.emission_rect_extents = Vector2(height * 0.65, height * 0.3)
			dust.gravity = Vector2(0, -10)
			dust.color = GOLD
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
