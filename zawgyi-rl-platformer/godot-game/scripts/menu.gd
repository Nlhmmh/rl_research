extends Control

const Fantasy = preload("res://scripts/fantasy.gd")
const Type = preload("res://scripts/menu_type.gd")
const Choice = preload("res://scripts/menu_button.gd")
var ui: Fantasy
var music: Choice
const Forest = preload("res://scripts/menu_forest.gd")
var leaving := false
var selected: Choice
var default_action: Choice


func build(screen: Fantasy, hud: Control, play: Callable, sound: Callable,
		language: Callable, next_language: String, settings: Callable) -> void:
	ui = screen
	ui.pin(hud, self, PRESET_FULL_RECT)
	Forest.new().build(ui)
	var my := TranslationServer.get_locale() == "my"
	var slots: Array[Control] = []
	var center := ui.stack(self, false, 0)
	ui.pin(self, center, PRESET_CENTER)
	var crest := Control.new()
	crest.custom_minimum_size.y = 114
	center.add_child(crest)
	var glow := ui.aura(crest, Color("ffce6570"), Vector2.ONE * 158)
	if not ui.reduced:
		var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(glow, "modulate:a", 0.56, 2.15)
		pulse.tween_property(glow, "modulate:a", 1.0, 2.15)
	var emblem := TextureRect.new()
	emblem.texture = preload("res://assets/branding/alchemist-emblem.png")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emblem.mouse_filter = MOUSE_FILTER_IGNORE
	_float(crest, emblem, 3.3, 5.2, 8)
	ui.appear(crest, 0.2, 0.55)
	if not ui.reduced:
		_sparks(crest)

	if my:
		_space(center, 7)
	var title := Type.new("ZAWGYI", 40 if my else 53, Type.DISPLAY, 700 if my else 600)
	title.custom_minimum_size.y = maxf(title.custom_minimum_size.y, 51)
	title.modulate = Type.TITLE
	_brand(center, title, 1.3, 7.1)
	ui.appear(title, 0.35, 0.5)
	if not ui.reduced:
		var sheen := ShaderMaterial.new()
		sheen.shader = preload("res://scripts/menu_gold.gdshader")
		title.material = sheen
		var sweep := title.create_tween().set_loops()
		sweep.tween_interval(7.4)
		var travel := func(fraction: float) -> void:
			var reach := title.ink.size.x * 0.5 + 18
			sheen.set_shader_parameter("sweep_x", title.size.x * 0.5 + lerpf(-reach, reach, fraction))
		sweep.tween_method(travel, 0.0, 1.0, 1.0)
	var ornament := Control.new()
	ornament.custom_minimum_size.y = 21
	ornament.mouse_filter = MOUSE_FILTER_IGNORE
	center.add_child(ornament)
	ornament.draw.connect(_lotus.bind(ornament))
	ui.appear(ornament, 0.4, 0.45)
	if not ui.reduced:
		var glint := ornament.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		glint.tween_property(ornament, "self_modulate", Color(1.36, 1.32, 1.2), 2.35)
		glint.tween_property(ornament, "self_modulate", Color.WHITE, 2.35)
	var subtitle := Type.new("Quest for the Philosopher's Stone", 16 if my else 20, Type.SERIF, 400 if my else 500)
	subtitle.modulate = Type.MUTED
	_brand(center, subtitle, 0.85, 6.2)
	ui.appear(subtitle, 0.45, 0.45)
	_space(center, 17)
	for ai in [false, true]:
		var slot := Control.new()
		center.add_child(slot)
		slots.append(slot)
		var row := ui.stack(slot)
		ui.pin(slot, row, PRESET_FULL_RECT)
		var action := Choice.new(ui, row, "Watch AI" if ai else "Play Game", _go.bind(play, ai))
		if not ai:
			default_action = action
			_select(action)
		_track(action)
		slot.custom_minimum_size = action.custom_minimum_size
		var delay := 0.65 if ai else 0.55
		ui.appear(row, delay, 0.45)
		if not ui.reduced:
			action.magic.entrance = 7.0
			ui.motion(action.magic, "rise", "entrance", 0.0, 0.45, delay)
		if not ai:
			_space(center, 10)
	var tools := ui.stack(self, true, 12)
	ui.pin(self, tools, PRESET_TOP_RIGHT)
	music = Choice.new(ui, tools, "Music", sound, "Music")
	var globe := Choice.new(ui, tools, "Language", language, "Language", "မြန်မာ" if my else "EN")
	globe.tooltip_text = tr("Language") + " → " + next_language
	globe.accessibility_name = globe.tooltip_text
	Choice.new(ui, tools, "Settings", settings, "MenuGear")
	tools.offset_top = 10
	tools.offset_right = -10
	for button: Choice in tools.get_children():
		button.mouse_entered.connect(button.highlight.bind(true))
		button.focus_entered.connect(button.highlight.bind(true))
		var restore := func() -> void:
			button.highlight(button.has_focus() or button.is_hovered())
		button.mouse_exited.connect(restore)
		button.focus_exited.connect(restore)
	ui.appear(tools, 0.3, 0.45)
	var fit := func() -> void:
		var scale_factor := get_viewport().get_screen_transform().get_scale().x
		# At least 56 physical px on Android: dividing by the content scale
		# keeps the target tappable on high-DPI phones (was 34 design px).
		var hit := clampf(maxf(64.0 / maxf(scale_factor, 0.1), size.y * 0.11), 64, 110)
		for button: Choice in tools.get_children():
			button.fit_utility(hit)
		tools.reset_size()
		for slot in slots:
			slot.custom_minimum_size.y = clampf(48.0 / maxf(scale_factor, 0.1), 48, 72)
		center.reset_size()
	get_viewport().size_changed.connect(fit)
	fit.call()


func _track(button: Choice) -> void:
	button.mouse_entered.connect(_select.bind(button))
	button.focus_entered.connect(_select.bind(button))
	button.mouse_exited.connect(_restore_focus.bind(button))
	button.focus_exited.connect(_clear_selection.bind(button))


func _select(button: Choice) -> void:
	if leaving or button == selected or button.disabled:
		return
	if selected:
		selected.highlight(false)
	selected = button
	selected.highlight(true)


func _clear_selection(button: Choice) -> void:
	if selected == button and not button.is_hovered():
		_select(default_action)


func _restore_focus(button: Choice) -> void:
	if selected != button:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Choice and focused.magic and is_ancestor_of(focused):
		_select(focused)
	else:
		_select(default_action)


func _space(parent: Control, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(gap)


func _brand(parent: Control, label: Type, lift: float, period: float) -> void:
	var slot := Control.new()
	slot.mouse_filter = MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = label.custom_minimum_size
	parent.add_child(slot)
	label.texture_filter = TEXTURE_FILTER_LINEAR
	_float(slot, label, lift, period)


func _float(slot: Control, item: Control, lift: float, period: float, bottom_gap := 0.0) -> void:
	# Keep layout pixel-aligned and translate the artwork at subpixel precision.
	var carrier := Node2D.new()
	slot.add_child(carrier)
	carrier.add_child(item)
	var fit := func() -> void:
		item.size = Vector2(slot.size.x, maxf(0.0, slot.size.y - bottom_gap))
	slot.resized.connect(fit)
	fit.call()
	if ui.reduced:
		return
	var wave := carrier.create_tween().set_loops()
	wave.tween_method(func(phase: float) -> void:
		carrier.position.y = -lift * sin(phase)
	, 0.0, TAU, period)


func _sparks(crest: Control) -> void:
	var ring := Node2D.new()
	crest.add_child(ring)
	ring.texture_filter = TEXTURE_FILTER_LINEAR
	var center := func() -> void: ring.position = crest.size * 0.5
	crest.resized.connect(center)
	center.call()
	for i in 4:
		var carrier := Node2D.new()
		ring.add_child(carrier)
		var spark := ui.aura(crest, Type.SPARK, Vector2.ONE * 6)
		spark.reparent(carrier, false)
		spark.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
		spark.position = -spark.size * 0.5
		var phase := i * TAU / 4.0
		var orbit := carrier.create_tween().set_loops()
		orbit.tween_method(func(angle: float) -> void:
			carrier.position = Vector2.from_angle(angle) * 56
			spark.modulate.a = 0.46 + 0.38 * sin(3 * angle + phase)
		, phase, phase + TAU, 21.0 + i * 2.7)


func _go(play: Callable, ai: bool) -> void:
	if leaving:
		return
	leaving = true
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	if not ui.reduced:
		ui.motion(ui, "fade", "modulate:a", 0.0, 0.15)
		await ui.get_meta("fade").finished
	play.call(ai)


func _lotus(item: Control) -> void:
	var mid := item.size * 0.5
	for side: int in [-1, 1]:
		var dx := Vector2.RIGHT * side
		item.draw_line(mid + dx * 17, mid + dx * 87, Color(Type.GOLD, 0.86), 1, true)
		item.draw_polyline(PackedVector2Array([mid + Vector2.DOWN * 4, mid + dx * 8 + Vector2.DOWN * 3,
			mid + dx * 13 - Vector2.DOWN * 3, mid + dx * 6]), Type.GOLD, 1, true)
	item.draw_colored_polygon(PackedVector2Array([mid + Vector2.UP * 7, mid + Vector2.RIGHT * 4,
		mid + Vector2.DOWN * 5, mid + Vector2.LEFT * 4]), Type.GOLD)
