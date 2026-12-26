extends Button

const Fantasy = preload("res://scripts/fantasy.gd")
const Type = preload("res://scripts/menu_type.gd")
var ui: Fantasy
var caption: Type
var symbol: Texture2D
const Magic = preload("res://scripts/menu_magic.gd")
var magic: Magic
var selection: Tween
var surface := StyleBoxFlat.new()
var icon_size := 18.0
const ICON_GAP := 6.0
var light := 0.0:
	set(value):
		light = value
		queue_redraw()


func _init(screen: Fantasy, parent: BoxContainer, key: String, callback: Callable,
		glyph := "", indicator := "") -> void:
	ui = screen
	parent.add_child(self)
	accessibility_name = tr(key)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var utility := not glyph.is_empty()
	custom_minimum_size = Vector2(52, 52) if utility else Vector2(360, 48)
	if utility:
		tooltip_text = tr(key)
		set_symbol(glyph)
		if indicator:
			caption = Type.new(indicator, 14, ThemeDB.fallback_font, 500)
		surface.anti_aliasing = true
	else:
		magic = Magic.new(ui, key)
		# Keep fractional translation outside the pixel-snapped Control layout.
		var carrier := Node2D.new()
		add_child(carrier)
		carrier.add_child(magic)
		magic.size = size
		resized.connect(func() -> void: magic.size = size)
		size_flags_vertical = SIZE_EXPAND_FILL
		pressed.connect(_activate)
	if caption:
		ui.pin(self, caption, PRESET_FULL_RECT)
	button_down.connect(_press.bind(true))
	button_up.connect(_press.bind(false))
	pressed.connect(callback)


func set_symbol(key: String) -> void:
	symbol = load("res://assets/ui/icons/%s.svg" % key)
	queue_redraw()


func fit_utility(hit: float) -> void:
	icon_size = clampf(hit * 0.58, 24, 44)
	surface.shadow_size = ceili(hit * 0.10)
	surface.shadow_offset = Vector2(0, hit * 0.06)
	surface.shadow_color = Color(0.02, 0.08, 0.05, 0.45)
	var width := hit
	if caption:
		var padding := maxf(10, hit * 0.25)
		width = icon_size + ICON_GAP + caption.custom_minimum_size.x + padding * 2
		caption.offset_left = icon_size + ICON_GAP
	custom_minimum_size = Vector2(width, hit)
	surface.set_corner_radius_all(ceili(hit * 0.5))


func highlight(on: bool) -> void:
	var target := 1.0 if on else 0.0
	if not magic:
		ui.motion(self, "highlight", "light", target, 0.22 if on else 0.18)
		return
	if selection and selection.is_valid():
		selection.kill()
	if ui.reduced:
		magic.light = target
		return
	selection = magic.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	selection.tween_property(magic, "light", target, 0.25)


func _press(down: bool) -> void:
	if magic:
		ui.motion(magic, "response", "flash", 1.0 if down else 0.0, 0.1 if down else 0.16)
		ui.motion(magic, "press", "compression", 0.98 if down else 1.0, 0.1 if down else 0.14)
		return
	pivot_offset = size * 0.5
	ui.motion(self, "press", "scale", Vector2.ONE * (0.93 if down else 1.0), 0.1 if down else 0.14)


func _activate() -> void:
	if not ui.reduced:
		magic.flash = 1.0
		ui.motion(magic, "response", "flash", 0.0, 0.15)


func _utility(active: float) -> void:
	var fill := Type.SURFACE.lerp(Type.SURFACE.lightened(0.14), active)
	var base_fill := fill.lerp(Color("8e242b"), 0.55) if button_pressed else fill
	surface.bg_color = Color(base_fill.darkened(0.2) if button_pressed else base_fill, 0.45 if disabled else 0.88)
	surface.set_border_width_all(0 if disabled else 1)
	surface.border_color = Color(Type.GOLD if button_pressed else Type.IVORY, 0.9 if button_pressed else 0.35 + active * 0.65)
	draw_style_box(surface, Rect2(Vector2.ZERO, size))
	var tint := Type.IVORY.lerp(Type.LIGHT, active)
	tint.a = 0.55 if disabled else 1.0
	var center := size * 0.5
	if caption:
		caption.modulate = tint
		center.x -= (caption.custom_minimum_size.x + ICON_GAP) * 0.5
	var dimensions := Vector2.ONE * icon_size
	# Compensate for the gold stroke baked into the shared SVGs.
	draw_texture_rect(symbol, Rect2(center - dimensions / 2, dimensions), false, tint / Color("f5d38a"))


func _draw() -> void:
	if symbol:
		_utility(0.0 if disabled else light)
	elif magic:
		magic.modulate.a = 0.55 if disabled else 1.0
