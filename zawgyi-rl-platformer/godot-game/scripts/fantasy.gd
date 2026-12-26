extends Control

const FONT = preload("res://assets/fonts/Myanmar.ttf")
const GOLD := Color("f5d38a")
const IVORY := Color("f5e5bd")
const MUTED := Color("bdb69d")
const DARK := Color("081c17f7")
const FOREST := Color("102b23e6")
const EDGE := Color("d9ad56")
const SUCCESS := Color("75b798")
const LOSS := Color("d66b60")
const GAP := 8
const QUICK := 0.11
const FADE := 0.22
var reduced := false
var safe := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", IVORY)
	theme.set_constant("line_spacing", "Label", 3)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fill := FOREST
		var edge := Color("ac8447")
		match state:
			"hover":
				fill = Color("415337")
				edge = GOLD
			"pressed":
				fill = Color("8e242b")
			"disabled":
				fill = Color("211a14")
				edge = MUTED
			"focus":
				fill = Color.TRANSPARENT
				edge = GOLD
		var style := box(fill, edge, 5)
		if state == "focus":
			style.set_border_width_all(2)
		theme.set_stylebox(state, "Button", style)
	theme.set_color("font_color", "Button", IVORY)
	theme.set_color("font_hover_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", MUTED)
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
		style.shadow_size = 4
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
	item.add_theme_constant_override("shadow_offset_y", 2)
	item.add_theme_constant_override("outline_size", 4)
	item.add_theme_color_override("font_outline_color", Color("081c17cf"))
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(item)
	return item


func icon(item: Button, key: String, hint := "") -> void:
	item.set_meta("glyph", key)
	item.set_meta("hint_key", hint if hint else key)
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
	item.text = title
	item.custom_minimum_size = Vector2(48, 46)
	if glyph:
		icon(item, glyph, title)
	if art:
		item.custom_minimum_size = Vector2(350, 54)
		item.size_flags_horizontal = SIZE_SHRINK_CENTER
		for state: String in ["normal", "hover", "pressed"]:
			var style := StyleBoxTexture.new()
			style.texture = load("res://assets/ui/buttons/button-%s-%s.png" % [art, state])
			style.set_content_margin_all(0)
			item.add_theme_stylebox_override(state, style)
		if art == "secondary":
			for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
				item.add_theme_color_override(state, Color("381909"))
		item.add_theme_font_size_override("font_size", 19)
		item.add_theme_constant_override("outline_size", 5)
		item.add_theme_color_override("font_outline_color", Color("331804") if art == "primary" else Color("f5d38a"))
	if callback.is_valid():
		item.pressed.connect(callback)
	item.button_down.connect(feedback.bind(item, 0.94))
	item.button_up.connect(feedback.bind(item, 1.0))
	item.mouse_entered.connect(feedback.bind(item, 1.025))
	item.mouse_exited.connect(feedback.bind(item, 1.0))
	parent.add_child(item)
	return item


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


func appear(item: Control, delay := 0.0) -> void:
	item.modulate.a = 0
	motion(item, "fade", "modulate:a", 1.0, FADE, delay)


func meter(parent: Control, width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, 8)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.step = 0.01
	bar.add_theme_stylebox_override("background", box(DARK, EDGE, 0))
	bar.add_theme_stylebox_override("fill", box(EDGE, GOLD, 0))
	parent.add_child(bar)
	return bar


func jewel(parent: Control, texture: Texture2D, height: float, shine: bool) -> void:
	var slot := Control.new()
	slot.custom_minimum_size.y = height
	parent.add_child(slot)
	if shine:
		var halo := TextureRect.new()
		var gradient := GradientTexture2D.new()
		gradient.fill = GradientTexture2D.FILL_RADIAL
		gradient.fill_from = Vector2(0.5, 0.5)
		gradient.fill_to = Vector2(1, 0.5)
		gradient.gradient = Gradient.new()
		gradient.gradient.colors = PackedColorArray([Color("ffc44e99"), Color("ffc44e00")])
		halo.texture = gradient
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pin(slot, halo, PRESET_FULL_RECT)
		if not reduced:
			var dust := CPUParticles2D.new()
			dust.amount = 14
			dust.lifetime = 2.4
			dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			dust.emission_rect_extents = Vector2(height, height * 0.3)
			dust.gravity = Vector2(0, -18)
			dust.color = GOLD
			dust.scale_amount_min = 1
			dust.scale_amount_max = 3
			slot.add_child(dust)
			slot.resized.connect(func() -> void: dust.position = slot.size * 0.55)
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
			for point: Vector2 in [Vector2(32, 5), Vector2(12, 5), Vector2(5, 12), Vector2(5, 5), Vector2(12, 12), Vector2(5, 12), Vector2(5, 32)]:
				points.append(corner + point * Vector2(x, y))
			frame.draw_polyline(points, GOLD, 1.5)
