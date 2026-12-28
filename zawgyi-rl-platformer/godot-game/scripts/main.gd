extends Node2D

const Sim = preload("res://scripts/environment.gd")
const Forest = preload("res://scenes/forest.tscn")
const Policy = preload("res://scripts/policy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const TITLE := "Zawgyi: Quest for the Philosopher's Stone"
const Fantasy = preload("res://scripts/fantasy.gd")
const TouchPad = preload("res://scripts/touch_pad.gd")
const Menu = preload("res://scripts/menu.gd")
const FONT = Fantasy.FONT
var settings_path := "user://settings.cfg"
var settings := ConfigFile.new()
var controls := preload("res://scripts/controls.gd").new()
var dashboard := preload("res://scripts/dashboard.gd").new()
var env := Sim.new()
var policy := Policy.new()
var catalog := Catalog.new()
var forest: Node2D
var screen: Fantasy
var hud: Control
var modal: ColorRect
var dialog_name := ""
var resume_after_picker := false
var from_pause := false
var music: Menu.Choice
var meter: Control
var percent: Label
var journey: Control
var level_group: Control
var level_backdrop_node: Control
var level_divider: Control
var level_emblem_node: Control
var level_enter_tween: Tween
var identity: Label
var steps: Label
var reward: Label
var action_name: Label
var dock: PanelContainer
var inspector: PanelContainer
var inspector_close: Button
var graph: Control
var selected := 0
var collapsed := false
var notice: Label
var restore: Button
var tabs := {}
var last_total := 0.0
var toggle: Button
var speed_button: Button
var status: Label
var result: Label
var result_window: ColorRect
var footer: BoxContainer
var readings: BoxContainer
var overview: BoxContainer
var metrics: Array[Label]
var live: Array[Label]
var panel: ScrollContainer
var detail: Label
var tab := ""
var watching := false
var running := false
var started := false
var speed := 1
var suspended := false
var last_refresh := 0
var web_input: JavaScriptObject
var web_selected: JavaScriptObject
var web_loaded: JavaScriptObject
var web_reader: JavaScriptObject
const FOREST_SFX := ["Pickup", "VictorySparkle", "VictoryFanfare", "Jump", "Land", "Footstep", "Skid", "Fall", "Timeout", "FallingWhistle", "GapCleared", "EpisodeStart"]
const FOREST_AUDIO := ["Pickup", "VictorySparkle", "VictoryFanfare", "Jump", "Land", "Footstep", "Skid", "Fall", "Timeout", "FallingWhistle", "GapCleared", "EpisodeStart", "WaterfallLoop", "BirdsLoop", "StoneHumLoop"]
var intro: Control
var intro_done := true
var intro_tween: Tween
var rotate_hint: Control


func _ready() -> void:
	preload("res://scripts/locales.gd").install()
	get_tree().quit_on_go_back = false
	settings.load(settings_path)
	TranslationServer.set_locale(settings.get_value("game", "language", "en"))
	$Music.stream.loop = true
	if DisplayServer.get_name() != "headless":
		$Music.play()
	menu()


func _save(key: String, value: Variant) -> void:
	settings.set_value("game", key, value)
	if settings.save(settings_path) != OK:
		push_warning("Cannot save settings")


func _audio() -> void:
	$Music.volume_db = -12 + linear_to_db(maxf(0.0001, settings.get_value("game", "volume", 1.0)))
	if not forest and is_instance_valid(music):
		var on: bool = settings.get_value("game", "music", true)
		music.set_symbol("Music" if on else "Muted")
		music.tooltip_text = tr("Music") + " · " + tr("Yes" if on else "No")
		music.accessibility_name = music.tooltip_text
	if forest:
		var effects_db := linear_to_db(maxf(0.0001, settings.get_value("game", "effects", 1.0)))
		for name_id in FOREST_SFX:
			forest.get_node(name_id).volume_db = effects_db
		if forest.has_method("set_effects_volume"):
			forest.call("set_effects_volume", effects_db)
	$Music.stream_paused = (
		suspended
		or not settings.get_value("game", "music", true)
		or (forest != null and not running)
	)
	if forest:
		for name_id in FOREST_AUDIO:
			forest.get_node(name_id).stream_paused = suspended
		forest.process_mode = (
			PROCESS_MODE_DISABLED
			if suspended or (not running and not env.is_terminal())
			else PROCESS_MODE_INHERIT
		)


func _clear_screen() -> void:
	if web_reader:
		web_reader.onloadend = null
		web_reader = null
	if web_input:
		web_input.onchange = null
		web_input = null
	running = false
	controls.clear()
	controls.regions.clear()
	if forest:
		for name_id in FOREST_AUDIO:
			forest.get_node(name_id).stop()
		forest.queue_free()
		forest = null
	if screen:
		screen.hide()
		screen.queue_free()
	screen = Fantasy.new()
	screen.reduced = settings.get_value("game", "reduced", false)
	$UI.add_child(screen)
	hud = Control.new()
	# The HUD root spans the screen but must never consume taps itself,
	# or buttons beneath it (Pause/Restart) starve. Children keep STOP.
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(screen.safe, hud, Control.PRESET_FULL_RECT)
	screen.safe.resized.connect(_resize_modal)
	if not get_viewport().size_changed.is_connected(_update_rotate_hint):
		get_viewport().size_changed.connect(_update_rotate_hint)
	rotate_hint = _make_rotate_hint()
	modal = null
	dialog_name = ""
	tab = ""
	toggle = null
	rotate_hint = null
	tabs.clear()
	collapsed = false
	screen.appear(screen, 0.0, 0.28)


func _make_rotate_hint() -> Control:
	var root := Control.new()
	root.name = "RotateHint"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	var dim := ColorRect.new()
	dim.color = Fantasy.DARK
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var column := screen.stack(root, false, 10)
	screen.pin(root, column, Control.PRESET_CENTER)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.label(column, tr("Rotate your device"), 24, Fantasy.GOLD)
	screen.label(column, tr("Please rotate your device to landscape to play."), 15, Fantasy.IVORY, true)
	hud.add_child(root)
	root.move_to_front()
	_update_rotate_hint()
	return root


func _update_rotate_hint() -> void:
	if not rotate_hint:
		return
	var size := get_viewport_rect().size
	var portrait := size.x > 0.0 and size.y > size.x
	rotate_hint.visible = bool(rotate_hint.get_meta("active", false)) and portrait and forest != null and not watching


func _group(preset: Control.LayoutPreset, horizontal := true, gap := Fantasy.GAP) -> BoxContainer:
	var group := screen.stack(hud, horizontal, gap)
	screen.pin(hud, group, preset)
	return group


func menu() -> void:
	if rotate_hint:
		rotate_hint.set_meta("active", false)
	_clear_screen()
	watching = false
	catalog = Catalog.new()
	policy = Policy.new()
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var landing := Menu.new()
	landing.build(screen, hud, play, _music, language, _language_name(), _settings)
	music = landing.music
	_audio()


func _language_name() -> String:
	return "မြန်မာ" if TranslationServer.get_locale() == "en" else "English"


func language() -> void:
	var locale := "my" if TranslationServer.get_locale() == "en" else "en"
	TranslationServer.set_locale(locale)
	_save("language", locale)
	var reopen := dialog_name == "Settings"
	screen.translate_icons()
	if not forest:
		menu()
	else:
		screen.theme.default_font.spacing_top = 1 if locale == "my" else 0
		_refresh()
	if watching:
		speed_button.tooltip_text = tr("Playback speed")
		if tab == "History":
			_history()
	if reopen:
		_settings()


func _music() -> void:
	_save("music", not settings.get_value("game", "music", true))
	_audio()
	if dialog_name == "Settings":
		_settings()


func play(ai: bool) -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_clear_screen()
	watching = ai
	if rotate_hint:
		rotate_hint.set_meta("active", not ai)
	_update_rotate_hint()
	env.timed = ai
	forest = Forest.instantiate()
	add_child(forest)
	if ai:
		_spectator()
	else:
		level_backdrop_node = screen.level_backdrop(hud, Vector2(300, 84))
		level_backdrop_node.position = Vector2(-12, -8)
		var banner := _group(Control.PRESET_TOP_LEFT, true, 12)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_group = banner
		level_emblem_node = screen.level_emblem(banner)
		var level_col := screen.stack(banner, false, 1)
		level_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var level_kicker := screen.hud_text(level_col, "LEVEL 01", 11, Fantasy.GOLD_ANTIQUE, true, HORIZONTAL_ALIGNMENT_LEFT)
		var level_name := screen.hud_text(level_col, "Himavanta Forest", 22, Fantasy.IVORY_WARM, true, HORIZONTAL_ALIGNMENT_LEFT)
		for item: Label in [level_kicker, level_name]:
			item.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.size_flags_horizontal = Control.SIZE_FILL
		level_divider = screen.ornamental_divider(level_col, 150)
		var journey_width := clampf(hud.size.x * 0.22 if hud.size.x > 0 else 208.0, 168.0, 248.0)
		_progress(_group(Control.PRESET_CENTER_TOP, false, 2), journey_width, true)
		_begin_level_enter()
		var tools := _group(Control.PRESET_TOP_RIGHT)
		screen.button(tools, "", restart, "Restart")
		toggle = screen.button(tools, "", pause, "Pause")
		notice = screen.label(_group(Control.PRESET_CENTER_BOTTOM), "", 15)
		_touch()
		restart()


func _progress(row: Control, width: float, vertical := false) -> void:
	if vertical:
		var caption := screen.hud_text(row, "JOURNEY PROGRESS", 11, Fantasy.GOLD_ANTIQUE, true)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.size_flags_horizontal = Control.SIZE_FILL
	meter = screen.journey_track(row, width)
	journey = meter
	if vertical:
		percent = screen.hud_text(row, "", 15, Fantasy.IVORY_WARM, true)
		percent.custom_minimum_size = Vector2(width, 18)
		percent.size_flags_horizontal = Control.SIZE_FILL
	else:
		percent = screen.label(row, "", 15, Fantasy.IVORY_WARM)
		percent.custom_minimum_size.x = 48
	percent.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _begin_level_enter() -> void:
	if not level_group:
		return
	if level_enter_tween and level_enter_tween.is_valid():
		level_enter_tween.kill()
	level_group.position.x = 0.0
	if level_divider:
		level_divider.call("reveal_anim", screen.reduced)
	if screen.reduced:
		level_group.modulate.a = 1.0
		if level_backdrop_node:
			level_backdrop_node.modulate.a = 1.0
		return
	var home_x := level_group.position.x
	level_group.modulate.a = 0.0
	level_group.position.x = home_x - 8.0
	if level_backdrop_node:
		level_backdrop_node.modulate.a = 0.0
	level_enter_tween = level_group.create_tween()
	level_enter_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	level_enter_tween.parallel().tween_property(level_group, "modulate:a", 1.0, 0.5)
	level_enter_tween.parallel().tween_property(level_group, "position:x", home_x, 0.5)
	if level_backdrop_node:
		level_enter_tween.parallel().tween_property(level_backdrop_node, "modulate:a", 1.0, 0.5)


func _touch() -> void:
	controls.regions.clear()
	if hud.has_node("Pads"):
		var old := hud.get_node("Pads")
		hud.remove_child(old)
		old.queue_free()
	var mobile := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	if not settings.get_value("game", "touch", mobile):
		return
	# Visible discs stay in the 102/126 design range (1.5x), scaled gently
	# with safe-area height; the hit rect is a separate, larger target centred
	# on each disc (see TouchPad.setup) so thumbs have room to land.
	var scale := clampf(screen.safe.size.y / 540.0, 1.0, 1.35)
	var pad_px := 102.0 * scale
	var jump_px := 126.0 * scale
	var hit_px := pad_px + 12.0 * scale
	var jump_hit_px := jump_px + 12.0 * scale
	var pads := Control.new()
	pads.name = "Pads"
	# Full-screen overlay added after the toolbar: keep it click-through so
	# Pause/Restart stay reachable. Movement is tracked via _input instead.
	pads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(hud, pads, Control.PRESET_FULL_RECT)
	var left := HBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hit rect grows 6px per side beyond each disc, so a 2px hit gap
	# leaves a 14px gap between the visible discs.
	left.add_theme_constant_override("separation", 2.0 * scale)
	# hud already sits inside screen.safe; bottom/edge margins come from there.
	screen.pin(pads, left, Control.PRESET_BOTTOM_LEFT)
	for key: String in ["move_left", "move_right", "leap"]:
		var pad := TouchPad.new()
		var visible := jump_px if key == "leap" else pad_px
		var hit := jump_hit_px if key == "leap" else hit_px
		pad.setup(key, visible, hit)
		pad.reduced_motion = screen.reduced
		if key == "leap":
			pad.breathe_on = not screen.reduced
			screen.pin(pads, pad, Control.PRESET_BOTTOM_RIGHT)
			pad.start_breathe()
		else:
			left.add_child(pad)
		controls.regions[key] = pad


func _spectator() -> void:
	var header := _group(Control.PRESET_TOP_LEFT)
	screen.button(header, "", _policies, "Policies")
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", screen.box(Color("081c17ad"), Color.TRANSPARENT, 4))
	header.add_child(plaque)
	var info := screen.stack(plaque, false, -3)
	status = screen.label(info, "", 16, Fantasy.GOLD)
	identity = screen.label(info, "", 14)
	identity.custom_minimum_size.x = 226
	identity.clip_text = true
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for line: Label in [status, identity]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tools := _group(Control.PRESET_TOP_RIGHT)
	var options := screen.button(tools, "", _pause_menu, "Settings")
	screen.icon(options, "Settings", "Game menu")
	restore = screen.button(tools, "", _collapse, "Hide")
	dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel", screen.box(Fantasy.FOREST, Color("48543d"), 3))
	screen.pin(hud, dock, Control.PRESET_CENTER_BOTTOM)
	var layout := BoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	dock.add_child(layout)
	var arrange := func() -> void: layout.vertical = hud.size.x < 760 or DisplayServer.is_touchscreen_available()
	hud.resized.connect(arrange)
	arrange.call()
	var stats := screen.stack(layout, true, 6)
	_progress(stats, 104)
	steps = screen.label(stats, "", 14)
	reward = screen.label(stats, "", 14)
	action_name = screen.label(stats, "", 14, Fantasy.GOLD)
	for item: Label in [steps, reward, action_name]:
		item.custom_minimum_size.x = 100
	var buttons := screen.stack(layout, true, 6)
	screen.button(buttons, "", restart, "Restart")
	toggle = screen.button(buttons, "", pause, "Start")
	speed_button = screen.button(buttons, "", _cycle)
	speed_button.tooltip_text = tr("Playback speed")
	screen.button(buttons, "", show_tab.bind("Details"), "Details")
	_build_inspector()
	speed = settings.get_value("game", "speed", 1)
	if speed not in [1, 2, 4]:
		speed = 1
	speed_button.text = "%d×" % speed
	catalog.scan()
	select(catalog.preferred)


func _collapse() -> void:
	collapsed = not collapsed
	for child: Control in hud.get_children():
		if child != restore.get_parent():
			child.visible = not collapsed and child != inspector
	tab = ""
	inspector.hide()
	restore.get_parent().get_child(0).visible = not collapsed
	screen.icon(restore, "Show" if collapsed else "Hide")


func _build_inspector() -> void:
	live.clear()
	inspector = PanelContainer.new()
	inspector.add_theme_stylebox_override("panel", screen.box(Fantasy.DARK))
	var bounds := Control.new()
	bounds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(hud, bounds, Control.PRESET_FULL_RECT)
	bounds.clip_contents = true
	bounds.name = "InspectorArea"
	bounds.add_child(inspector)
	inspector.minimum_size_changed.connect(_fit_inspector)
	hud.resized.connect(_fit_inspector)
	_fit_inspector()
	var column := screen.stack(inspector, false, 4)
	var header := _row(column, "AI Inspector")
	inspector_close = screen.light(screen.button(header, "", _close_inspector, "Close"))
	var row := screen.stack(column, true, 4)
	for key: String in ["Details", "Decision", "History"]:
		var item := screen.button(row, "Overview" if key == "Details" else key, show_tab.bind(key))
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_font_size_override("font_size", 14)
		item.add_theme_color_override("font_disabled_color", Fantasy.GOLD)
		item.add_theme_stylebox_override("disabled", screen.box(Fantasy.FOREST, Fantasy.EDGE, 2))
		tabs[key] = item
	panel = _scroll(column)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content := screen.stack(panel, false)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview = screen.stack(content, false, 4)
	metrics = screen.metric_grid(overview, ["Time", "Steps", "Total reward", "Furthest", "Gaps crossed", "Goal distance"], ["", "", "", "", "", ""])
	for key: String in ["Progress", "Current reward"]:
		live.append(screen.label(_row(overview, key), "", 14, Fantasy.GOLD))
	_section(overview, "Recorded best")
	for key: String in ["Completion time", "Steps", "Total reward"]:
		live.append(screen.label(_row(overview, key), "", 14))
	graph = preload("res://scripts/plot.gd").new()
	content.add_child(graph)
	detail = screen.label(content, "", 15, Fantasy.IVORY, true)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	readings = screen.stack(content, false, 1)
	content.move_child(detail, 0)
	inspector.hide()


func _fit_inspector() -> void:
	var area := screen.safe.size
	var width := minf(area.x, 408)
	if dialog_name == "Details":
		inspector.size = Vector2(width, area.y * 0.80)
		inspector.position = (area - inspector.size) / 2
	else:
		var compact := DisplayServer.is_touchscreen_available() or area.x < 760
		var margin := 110 if compact else 64
		inspector.size = Vector2(width, area.y - 64 - margin)
		inspector.position = Vector2((area.x - width) / 2 if compact else area.x - width, 64)


func _close_inspector() -> void:
	if dialog_name == "Details":
		_back()
	else:
		show_tab("")


func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)
	return scroll


func select(index: int) -> void:
	policy = Policy.new()
	selected = index
	policy.data = catalog.entries[index]
	_reset_episode(false)


func restart() -> void:
	_reset_episode(true)


func _reset_episode(start: bool) -> void:
	_dismiss()
	_skip_intro()
	if forest:
		forest.set("playback_speed", speed if watching else 1)
		forest.call("apply_effects", _effects_tier(), screen.reduced)
		if start and not screen.reduced and DisplayServer.get_name() != "headless":
			_begin_intro()
	if forest and forest.has_method("cancel_fall_death"):
		forest.call("cancel_fall_death")
	if collapsed:
		_collapse()
	controls.clear()
	_reset_pads()
	env.reset()
	if not watching:
		notice.text = "Journey begins" if controls.regions or DisplayServer.is_touchscreen_available() else "Move with A/D or arrows. Jump with Space, W or Up."
		if notice.has_meta("hint"):
			notice.get_meta("hint").kill()
		notice.modulate.a = 1.0
		var hint := notice.create_tween()
		hint.tween_interval(2.6)
		hint.tween_property(notice, "modulate:a", 0.0, 0.0 if screen.reduced else 0.4)
		notice.set_meta("hint", hint)
	last_total = 0.0
	policy.action = -1
	policy.observation = []
	policy.values = []
	started = start
	running = start
	tab = ""
	if watching:
		inspector.hide()
	if meter:
		meter.call("reset_journey")
	forest.render(env)
	_refresh()
	_audio()


func pause() -> void:
	if env.is_terminal():
		return
	if running:
		_pause_menu()
	else:
		if forest and forest.has_method("set_camera_frozen"):
			forest.call("set_camera_frozen", false)
		_dismiss()
		controls.clear()
		started = true
		running = true
		_audio()
		_refresh()


func _pause_menu() -> void:
	_stop()
	if forest and forest.has_method("set_camera_frozen"):
		forest.call("set_camera_frozen", true)
	var body := _dialog("Paused", 326 if DisplayServer.is_touchscreen_available() else 306)
	screen.label(body, "Himavanta Forest", 14, Fantasy.MUTED)
	var divider := ColorRect.new()
	divider.color = Color("48543d")
	divider.custom_minimum_size.y = 1
	body.add_child(divider)
	screen.button(body, "Resume" if started else "Start", pause, "", "primary").grab_focus()
	screen.light(screen.button(body, "Restart", restart, "Restart"), true)
	if watching:
		screen.light(screen.button(body, "Policies", _policies, "Policies"), true)
	screen.light(screen.button(body, "Settings", _settings, "Settings"), true)
	screen.light(screen.button(body, "Menu", _leave_game, "Menu"), true)
	if started and not DisplayServer.is_touchscreen_available() and not OS.has_feature("mobile"):
		screen.label(body, "ESC to resume", 13, Fantasy.MUTED)


func _leave_game() -> void:
	if not started or env.steps == 0:
		menu()
		return
	var body := _dialog("Leave this episode?", 400)
	screen.label(body, "Current progress will be lost.", 16, Fantasy.IVORY, true)
	screen.button(body, "Cancel", _pause_menu, "Close").grab_focus()
	screen.button(body, "Menu", menu, "Menu")


func _stop() -> void:
	running = false
	controls.clear()
	_reset_pads()
	_audio()
	_refresh()


func _cycle() -> void:
	speed = 1 if speed == 4 else speed * 2
	speed_button.text = "%d×" % speed
	_save("speed", speed)


func show_tab(key: String) -> void:
	if key and key == tab:
		return
	var opening := tab.is_empty()
	tab = key
	panel.scroll_vertical = 0
	if tab:
		_fit_inspector()
		inspector.show()
		overview.visible = tab == "Details"
		readings.visible = not overview.visible
		if opening:
			screen.appear(inspector)
		screen.appear(panel, 0.0, 0.14)
		if tab == "History":
			_history()
	else:
		screen.motion(inspector, "fade", "modulate:a", 0.0, Fantasy.QUICK)
		if screen.reduced:
			inspector.hide()
		else:
			inspector.get_meta("fade").finished.connect(inspector.hide)
	_refresh()


func _history() -> void:
	var data := policy.data
	graph.history(data.get("rewards"))
	detail.text = tr("Training history") + " · " + _identity(data) if data else tr("No history")
	var rows := dashboard.history(data)
	if data and not graph.visible:
		rows.append([tr("Recent rewards"), tr("Unavailable")])
	_readings(rows)


func _readings(rows: Array) -> void:
	# Reuse the same rows across tabs and live decision refreshes.
	for i in maxi(readings.get_child_count(), rows.size()):
		if i >= readings.get_child_count():
			var line := _row(readings, "")
			var value := screen.label(line, "", 14, Fantasy.IVORY, true)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.size_flags_stretch_ratio = 1.4
			value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var row: BoxContainer = readings.get_child(i)
		row.visible = i < rows.size()
		if row.visible:
			row.get_child(0).text = rows[i][0]
			row.get_child(1).text = rows[i][1]
			row.get_child(1).self_modulate = Fantasy.GOLD if tab == "Decision" and i == 0 else Color.WHITE


func _identity(data: Dictionary) -> String:
	if not data:
		return tr("Random baseline")
	return "%s · %s · %s" % [("DQN" if data.algorithm == "dqn" else "Q-Learning"), tr(data.kind), data.name.get_slice(" · run-", 0)]


func _refresh() -> void:
	# The HUD nodes used below (toggle, percent, meter, ...) only
	# exist during play. After _clear_screen() (Menu) they are freed
	# or nulled, so never touch them without a live toggle button.
	if not is_instance_valid(toggle):
		return
	last_refresh = env.steps
	var state := "Running" if running else ("Paused" if started else "Ready")
	if env.is_terminal():
		state = env.reason
	var hint := "Pause" if running else ("Resume" if started else "Start")
	if toggle.get_meta("hint_key") != hint:
		screen.icon(toggle, "Pause" if running else "Start", hint)
	var progress := clampf((env.x - Sim.SPAWN) / (Sim.GOAL - Sim.SPAWN), 0, 1)
	percent.text = "%d%%" % (progress * 100)
	var journey_secs := 0.0
	if running and env.steps:
		journey_secs = 0.08 if (watching and speed == 1) else (0.0 if watching else 0.25)
	if meter:
		meter.call("set_target", progress, journey_secs, screen.reduced)
	if watching:
		status.text = "%s   ·   %s" % [tr("AI Spectator"), tr(state)]
		identity.text = _identity(policy.data)
		action_name.text = tr(Sim.ACTIONS[policy.action]) if policy.action >= 0 else "–"
		steps.text = dashboard.metric("Steps", env.steps)
		reward.text = dashboard.metric("Reward", "%.2f" % env.total)
		if env.total != last_total:
			reward.self_modulate = Fantasy.SUCCESS if env.total > last_total else Fantasy.LOSS
			screen.motion(reward, "reward", "self_modulate", Color.WHITE, 0.18)
			last_total = env.total
		for key: String in tabs:
			tabs[key].disabled = key == tab
		if tab == "Decision":
			detail.text = tr("Observation" if policy.observation else "Unavailable")
			_readings(dashboard.decision(policy))
			graph.decision(policy.values, policy.action)
		elif tab == "Details":
			graph.hide()
			detail.text = tr(state) + " · " + identity.text
			var scores := _scores(env.steps, env.total)
			scores.append_array(["%.1f" % env.furthest, "%d / %d" % [env.gaps, Sim.GROUND.size() - 1], "%.1f" % maxf(0, Sim.GOAL - env.x)])
			for i in metrics.size():
				metrics[i].text = scores[i]
			live[0].text = percent.text
			live[1].text = "%.2f" % env.reward
			var best: Variant = policy.data.get("best")
			var recorded := _scores(int(best.steps), best.reward) if best else []
			for i in 3:
				live[i + 2].text = recorded[i] if best else tr("Unavailable")
	if env.is_terminal() and not dialog_name and not _fall_death_pending():
		_result()


func is_ravine_death() -> bool:
	# Mirrors the presentation-level death-cause mapping in forest.gd.
	return env.is_terminal() and env.reason == "Fall"

func _fall_death_pending() -> bool:
	# True while the ravine death presentation is still running.
	# The result dialog must wait for it to finish (or be skipped).
	if not is_ravine_death():
		return false
	if not forest or not forest.has_method("fall_death_in_progress"):
		return false
	return forest.call("fall_death_in_progress")


func _physics_process(_delta: float) -> void:
	# Human play keeps simulating under the chapter intro (movement,
	# leap and touch pads all work while it is showing); only AI
	# watching waits for it to finish.
	if not running or suspended or (not intro_done and watching):
		# After a terminal episode the simulation stops, but the
		# ravine-death presentation may still be running. Keep the
		# refresh loop alive so the result dialog waits for the
		# presentation to finish (or is safely skipped). Requires a
		# live forest: in Menu state (forest freed, env still
		# terminal-Fall) there is nothing to poll and the HUD is gone.
		if suspended or not forest or not is_ravine_death():
			return
		if not dialog_name:
			if not _fall_death_pending():
				# Presentation finished (or was safely skipped).
				_refresh()
			elif env.steps - last_refresh >= 12 or last_refresh == 0:
				_refresh()
		return
	for i in range(speed if watching else 1):
		env.step(policy.choose(env.observe()) if watching else controls.action())
		if env.is_terminal():
			running = false
			tab = ""
			if watching:
				inspector.hide()
			controls.clear()
			_reset_pads()
			_audio()
			break
	forest.render(env)
	if not running or env.steps - last_refresh >= 12 or last_refresh == 0:
		_refresh()


func _input(event: InputEvent) -> void:
	if suspended:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		if not get_viewport().gui_get_focus_owner():
			var target := modal.find_next_valid_focus() if modal else hud.find_next_valid_focus()
			if target:
				target.grab_focus()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
		return
	if dialog_name:
		if dialog_name == "Paused" and event.is_action_pressed("pause_game"):
			pause()
		return
	if not forest:
		return
	# While the intro is up, nothing dismisses it: every input falls
	# through to the normal handling below, so movement/leap register
	# and play underneath while the timed fade runs out. (No skip path
	# here at all: a pad click arrives as a mouse button, not a touch,
	# and used to slip past the movement exemption and hide the intro.)
	# A released touch must clear its pad even when the game is no longer
	# running (pause/restart already cleared state via _reset_pads).
	if event is InputEventScreenTouch and not event.pressed:
		controls.touch(event)
		_pad_state()
		return
	if event.is_action_pressed("pause_game"):
		pause()
	elif event.is_action_pressed("restart"):
		restart()
	elif not watching and running:
		controls.touch(event)
		_pad_state()
		if event is InputEventKey and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_SPACE]:
			get_viewport().set_input_as_handled()


func _reset_pads() -> void:
	for key: String in controls.regions:
		var pad: Control = controls.regions[key]
		if "reset_visual" in pad:
			pad.call("reset_visual")


func _pad_state() -> void:
	for key: String in controls.regions:
		var pad: Control = controls.regions[key]
		if pad is Button:
			pad.set_pressed_no_signal(controls.held(key))
		if "set_held" in pad:
			var held := controls.held(key)
			var was: bool = pad.get("pad_pressed")
			pad.call("set_held", held)
			if held and not was and not screen.reduced:
				Input.vibrate_handheld(28)


func _back() -> void:
	if dialog_name == "Details":
		tab = ""
		inspector.hide()
		inspector.reparent(hud.get_node("InspectorArea"), false)
		modal.hide()
		modal.queue_free()
		modal = result_window
		modal.show()
		dialog_name = "Result"
		_resize_modal()
		var first := modal.find_next_valid_focus()
		if first:
			first.grab_focus()
		return
	match dialog_name:
		"Leave this episode?":
			_pause_menu()
		"Result":
			return
		"Settings":
			if forest:
				_pause_menu()
			else:
				menu()
		"Policies":
			if from_pause:
				_pause_menu()
			elif resume_after_picker:
				pause()
			else:
				_dismiss()
		"Paste JSON", "Imported", "Error":
			_policies()
		"Paused":
			if started:
				pause()
			else:
				_dismiss()
		_:
			if tab:
				show_tab("")
			elif collapsed:
				_collapse()
			elif forest:
				_pause_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		suspended = true
		controls.clear()
		_reset_pads()
		if running:
			pause()
		if is_node_ready():
			_audio()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		suspended = false
		if is_node_ready():
			_audio()


func _open_file() -> void:
	if running:
		pause()
	if OS.has_feature("web"):
		web_input = JavaScriptBridge.get_interface("document").createElement("input")
		web_input.type = "file"
		web_input.accept = ".json"
		web_selected = JavaScriptBridge.create_callback(_read_upload)
		web_input.onchange = web_selected
		web_input.click()
		return
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.json"])
	dialog.file_selected.connect(
		func(path: String) -> void: _import_result(catalog.store_policy(path))
	)
	dialog.visibility_changed.connect(
		func() -> void:
			if not dialog.visible:
				dialog.queue_free()
	)
	screen.add_child(dialog)
	dialog.popup_centered_ratio(0.8)


func _paste() -> void:
	var body := _dialog("Paste JSON", 570)
	var field := TextEdit.new()
	field.custom_minimum_size.y = 195
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.add_child(field)
	field.grab_focus()
	screen.button(footer, "Import", func() -> void: _import_text(field.text), "Import")


func _read_upload(_args: Array) -> void:
	var file: JavaScriptObject = web_input.files.item(0)
	if not file or file.size > Policy.MAX_BYTES:
		_import_result("Invalid file")
		return
	web_reader = JavaScriptBridge.create_object("FileReader")
	web_loaded = JavaScriptBridge.create_callback(_upload_finished)
	web_reader.onloadend = web_loaded
	web_reader.readAsText(file)


func _upload_finished(_args: Array) -> void:
	if forest and watching and dialog_name == "Policies":
		_import_text(web_reader.result if web_reader.result is String else "")


func _import_text(content: String) -> void:
	if content.to_utf8_buffer().size() > Policy.MAX_BYTES:
		_import_result("Invalid file")
		return
	_import_result(catalog.store_data(JSON.parse_string(content)))


func _import_result(issue: String) -> void:
	if not watching or dialog_name not in ["Paste JSON", "Policies"]:
		return
	if issue.is_empty():
		catalog.scan()
		select(catalog.preferred)
		from_pause = false
		resume_after_picker = false
	var body := _dialog("Error" if issue else "Imported", 388)
	if issue:
		screen.label(body, issue, 17, Fantasy.LOSS, true)
	screen.button(body, "Close", _back, "Close").grab_focus()


func _exit_tree() -> void:
	$Music.stop()
	if is_instance_valid(forest):
		for name_id in FOREST_AUDIO:
			forest.get_node(name_id).stop()



# --- visual overhaul: chapter intro + effects quality -----------------------
# The intro is presentation only: _physics_process returns early while it is
# up; human play simulates normally underneath it (see _physics_process),
# so the player can already move. It plays on every episode start
# (Play Game entry and each Restart), runs its full ~3 s fade, and is
# disabled entirely under Reduced motion. It is never dismissed by
# input: _input falls through to normal handling while it is up, and
# only the timed tween (or an episode reset) ends it.

func _effects_tier() -> int:
	return preload("res://scripts/fx_config.gd").from_setting(
		settings.get_value("game", "effects_quality", "Medium"))

func _begin_intro() -> void:
	intro_done = false
	if forest:
		forest.call("set_intro_active", true)
	var root := Control.new()
	root.name = "Intro"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(hud, root, Control.PRESET_FULL_RECT)
	intro = root
	var column := screen.stack(root, false, 2)
	screen.pin(root, column, Control.PRESET_CENTER)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chapter := screen.label(column, "CHAPTER I", 15, Fantasy.GOLD)
	var title := screen.label(column, "Himavanta Forest", 34, Fantasy.IVORY)
	var sub := screen.label(column, "The beginning of an ancient journey", 15, Fantasy.GOLD)
	for item: Label in [chapter, title, sub]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.modulate.a = 0.0
	root.modulate.a = 1.0
	if intro_tween and intro_tween.is_valid():
		intro_tween.kill()
	intro_tween = root.create_tween()
	intro_tween.set_parallel(true)
	intro_tween.tween_property(chapter, "modulate:a", 1.0, 0.5).set_delay(0.5)
	intro_tween.tween_property(title, "modulate:a", 1.0, 0.6).set_delay(0.65)
	intro_tween.tween_property(sub, "modulate:a", 1.0, 0.5).set_delay(0.9)
	intro_tween.set_parallel(false)
	intro_tween.tween_interval(2.1)  # total intro: 1.4s in + 2.1s hold + 0.5s out = 4.0s
	intro_tween.tween_property(root, "modulate:a", 0.0, 0.5)
	intro_tween.tween_callback(_finish_intro)

func _finish_intro() -> void:
	if intro_done:
		return
	intro_done = true
	if intro_tween and intro_tween.is_valid():
		intro_tween.kill()
	if is_instance_valid(intro):
		intro.queue_free()
	intro = null
	if forest:
		forest.call("set_intro_active", false)

func _skip_intro() -> void:
	if intro_done:
		return
	_finish_intro()

func _quality_row(body: Control) -> void:
	var row := _row(body, "Effects quality")
	var current := _effects_tier()
	for tier_name in ["Low", "Medium", "High"]:
		var item := screen.button(row, tier_name, Callable())
		item.custom_minimum_size.x = 76
		item.toggle_mode = true
		item.button_pressed = tier_name == ["Low", "Medium", "High"][current]
		item.accessibility_name = tr("Effects quality") + " · " + tr(tier_name)
		var picked_name: String = tier_name
		item.toggled.connect(func(on: bool) -> void:
			if not on:
				return
			_save("effects_quality", picked_name)
			if forest:
				forest.call("apply_effects", _effects_tier(), screen.reduced)
			_settings()
		)
func _dismiss(animate := true) -> void:
	if modal:
		if animate and not screen.reduced:
			modal.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
			modal.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
			screen.motion(modal, "fade", "modulate:a", 0.0, Fantasy.QUICK)
			modal.get_meta("fade").finished.connect(modal.queue_free)
		else:
			modal.hide()
			modal.queue_free()
		modal = null
		dialog_name = ""
		hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		hud.show()
		if animate:
			screen.appear(hud)


func _dialog(key: String, width: float, fill := Fantasy.DARK) -> BoxContainer:
	_dismiss(false)
	dialog_name = key
	controls.clear()
	_reset_pads()
	_pad_state()
	hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	hud.hide()
	modal = ColorRect.new()
	modal.color = Color("030e0b99")
	screen.pin(screen, modal, Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	modal.add_child(center)
	_resize_modal()
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", screen.box(fill, Fantasy.EDGE, 12, 3))
	center.add_child(frame)
	frame.draw.connect(screen.ornament.bind(frame))
	var column := screen.stack(frame, false, 4)
	if key != "Result":
		var header := screen.stack(column, true, 4)
		var heading := screen.label(header, "Select AI Agent" if key == "Policies" else key, 19, Fantasy.GOLD, true)
		if key in ["Settings", "Policies", "Paste JSON"]:
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			screen.light(screen.button(header, "", _back, "Close")).grab_focus()
	var scroll := _scroll(column)
	var body := screen.stack(scroll, false, 2 if key in ["Paused", "Result"] else 4)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer = screen.stack(column, true, 8)
	var actions := footer
	var fraction := 0.85 if key == "Policies" else 0.80
	if key == "Paused" or (key == "Result" and not watching):
		fraction = 0.68 if watching else 0.65
	var fit := func() -> void:
		frame.custom_minimum_size.x = minf(width, center.size.x)
		var chrome := 24.0 + actions.get_combined_minimum_size().y + 8
		if key != "Result":
			chrome += column.get_child(0).get_combined_minimum_size().y
		scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, maxf(0, center.size.y * fraction - chrome))
		center.pivot_offset = center.size / 2
	for part: Control in [body, actions, column.get_child(0)]:
		part.minimum_size_changed.connect(fit)
	center.resized.connect(fit)
	fit.call()
	screen.appear(modal)
	if not screen.reduced:
		center.scale = Vector2.ONE * 0.96
		screen.motion(center, "enter", "scale", Vector2.ONE)
	return body


func _resize_modal() -> void:
	if modal and modal.get_child_count():
		var center: Control = modal.get_child(0)
		center.position = screen.safe.position
		center.size = screen.safe.size


func _settings() -> void:
	var body := _dialog("Settings", 406)
	_section(body, "Audio")
	_slider(body, "volume", "Music")
	_slider(body, "effects", "Sound")
	var languages := _row(body, "Language")
	for locale: String in ["en", "my"]:
		var item := screen.button(languages, "English" if locale == "en" else "မြန်မာ", language)
		item.custom_minimum_size.x = 80
		item.toggle_mode = true
		item.button_pressed = TranslationServer.get_locale() == locale
		item.disabled = item.button_pressed
		if item.disabled:
			item.add_theme_stylebox_override("disabled", screen.box(Fantasy.FOREST, Fantasy.GOLD, 2))
			item.add_theme_color_override("font_disabled_color", Fantasy.GOLD)
	_section(body, "Display")
	_quality_row(body)
	_switch(body, "touch", "Touch controls", DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"))
	_switch(body, "reduced", "Reduced motion", false)
	if not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		_switch(body, "fullscreen", "Fullscreen", get_window().mode == Window.MODE_FULLSCREEN)


func _section(parent: Control, title: String) -> void:
	var line := screen.stack(parent, true)
	screen.label(line, title, 15, Fantasy.GOLD)
	var rule := ColorRect.new()
	rule.color = Color("48543d")
	rule.custom_minimum_size.y = 1
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rule)


func _row(parent: Control, title: String) -> BoxContainer:
	var row := screen.stack(parent, true, 6)
	var caption := screen.label(row, title, 14, Fantasy.IVORY, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return row


func _slider(parent: Control, key: String, hint: String) -> void:
	var row := _row(parent, hint)
	if key == "volume":
		var mute := screen.light(screen.button(row, "", Callable(), "Music"))
		var update := func() -> void:
			screen.icon(mute, "Music" if settings.get_value("game", "music", true) else "Muted", "Music")
		mute.pressed.connect(func() -> void:
			_save("music", not settings.get_value("game", "music", true))
			_audio()
			update.call()
		)
		update.call()
	var slider := HSlider.new()
	slider.tooltip_text = tr(hint)
	slider.accessibility_name = tr(hint)
	slider.custom_minimum_size = Vector2(146, 40)
	slider.value = settings.get_value("game", key, 1.0) * 100
	row.add_child(slider)
	var value_label := screen.label(row, "%d%%" % slider.value, 14, Fantasy.GOLD)
	value_label.custom_minimum_size.x = 46
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % value
		_save(key, value / 100)
		_audio()
	)


func _switch(parent: Control, key: String, title: String, fallback: bool) -> void:
	var item := screen.light(screen.button(_row(parent, title), "", Callable()))
	item.toggle_mode = true
	item.accessibility_name = tr(title)
	item.custom_minimum_size.x = 56
	item.button_pressed = fallback if key == "fullscreen" else settings.get_value("game", key, fallback)
	item.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	var track := Panel.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.custom_minimum_size = Vector2(48, 22)
	screen.pin(item, track, Control.PRESET_CENTER)
	var thumb := Panel.new()
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.size = Vector2(16, 16)
	thumb.position.y = 3
	thumb.add_theme_stylebox_override("panel", screen.box(Fantasy.IVORY, Fantasy.EDGE, 0, 8))
	track.add_child(thumb)
	var paint := func(on: bool) -> void:
		track.add_theme_stylebox_override("panel", screen.box(Color("38644d") if on else Fantasy.DARK, Fantasy.EDGE, 0, 11))
		screen.motion(thumb, "switch", "position:x", 29.0 if on else 3.0, Fantasy.QUICK)
	thumb.position.x = 29 if item.button_pressed else 3
	paint.call(item.button_pressed)
	item.toggled.connect(func(on: bool) -> void:
		if key == "fullscreen":
			_fullscreen()
		else:
			_save(key, on)
			if key == "reduced":
				screen.reduced = on
				if meter:
					meter.call("begin_idle", on)
				if level_emblem_node:
					level_emblem_node.call("begin_breathe", on)
				if level_divider:
					level_divider.call("reveal_anim", on)
				if forest:
					forest.call("apply_effects", _effects_tier(), on)
				if not forest:
					menu()
					_settings()
					return
			elif forest and not watching:
				_touch()
		paint.call(on)
	)


func _fullscreen() -> void:
	var active := get_window().mode == Window.MODE_FULLSCREEN
	get_window().mode = Window.MODE_WINDOWED if active else Window.MODE_FULLSCREEN


func _policies() -> void:
	if dialog_name in ["", "Paused"]:
		from_pause = dialog_name == "Paused"
		resume_after_picker = running
		_stop()
	var body := _dialog("Policies", 496)
	screen.light(screen.button(footer, "Import", _open_file, "Import"))
	screen.light(screen.button(footer, "Paste JSON", _paste))
	var trained := false
	for offset in catalog.entries.size():
		var index := (offset + 1) % catalog.entries.size()
		var data: Dictionary = catalog.entries[index]
		if catalog.issues[index]:
			screen.label(body, tr("Incompatible") + " · " + catalog.issues[index], 14, Fantasy.LOSS, true)
			continue
		var active := index == selected
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", screen.box(Fantasy.FOREST if active else Color("102921"), Fantasy.GOLD if active else Color("48543d"), 6, 3))
		body.add_child(card)
		var block := screen.stack(card, false, 0)
		var row := screen.stack(block, true, 4)
		var nameplate := _identity(data)
		var choose := screen.light(screen.button(row, nameplate, _choose.bind(index)))
		choose.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choose.clip_text = true
		choose.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		choose.tooltip_text = nameplate
		if active:
			screen.label(row, "Selected", 13, Fantasy.GOLD)
			screen.appear(card)
		if not data:
			continue
		trained = true
		var expand := screen.light(screen.button(row, "", Callable(), "Show"))
		expand.toggle_mode = true
		var caption := tr("Compatible")
		if data.kind == "best" and data.evaluation.success:
			caption += " · " + tr("Recommended")
		var evaluation: Dictionary = data.get("evaluation") if data.get("evaluation") else {}
		caption += " · " + (tr("Success" if evaluation.success else "Failure") if evaluation else dashboard.metric("Evaluation", null))
		screen.label(block, caption, 13, Fantasy.MUTED, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if evaluation:
			screen.metric_grid(block, ["Time", "Steps", "Reward"], _scores(int(evaluation.steps), evaluation.reward))
		var details := screen.label(block, "", 13, Fantasy.MUTED, true)
		details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		details.hide()
		expand.toggled.connect(_expand_policy.bind(details, data, expand))
	if not trained:
		screen.label(body, "No policies", 16, Fantasy.MUTED, true)


func _choose(index: int) -> void:
	if index == selected:
		_back()
	else:
		select(index)


func _expand_policy(open: bool, details: Label, data: Dictionary, expand: Button) -> void:
	details.visible = open
	details.text = "%s\n%s · %s" % [data.name, dashboard.metric("Agent", data.agent) + " · " + dashboard.metric("Run", data.run), data.created]
	screen.icon(expand, "Hide" if open else "Show")


func _scores(count: int, total: float) -> Array:
	return ["%.2f s" % (count * Sim.DT), str(count), "%.2f" % total]


func _result() -> void:
	var won := env.reason == "Goal"
	var body := _dialog("Result", 414 if watching else 328, Fantasy.DARK if won else Color("211a14fa"))
	if won:
		var sprite: AnimatedSprite2D = forest.get_node("Stone")
		var image := sprite.sprite_frames.get_frame_texture("shine", 4)
		screen.jewel(body, image, 58, true)
	else:
		# Death (ravine fall or timeout): Zawgyi's died animation
		# frame in the dialog, as before.
		var sprite: AnimatedSprite2D = forest.get_node("Zawgyi")
		var image := sprite.sprite_frames.get_frame_texture("lose", 7)
		screen.jewel(body, image, 58, false)
	result = screen.label(body, "Quest complete!" if won else "Journey interrupted", 21, Fantasy.GOLD if won else Fantasy.LOSS)
	if not won or not watching:
		var message := "Stone found" if won else ("You fell into a gap." if env.reason == "Fall" else "Time ran out.")
		screen.label(body, message, 14, Fantasy.IVORY, true)
	var scores := _scores(env.steps, env.total)
	if watching:
		screen.metric_grid(body, ["Time", "Steps", "Reward"], scores)
		screen.label(body, _identity(policy.data), 14, Fantasy.MUTED, true)
		if not won:
			screen.label(body, dashboard.metric("Progress", percent.text), 14)
	elif won:
		screen.metric_grid(body, ["Completion time"], [scores[0]])
	else:
		screen.metric_grid(body, ["Progress", "Time"], [percent.text, scores[0]])
	var actions := screen.stack(footer, false, 2)
	screen.button(actions, "Play again" if won else "Try again", restart, "", "primary").grab_focus()
	var row := screen.stack(actions, true)
	screen.light(screen.button(row, "Menu", menu, "Menu"))
	if watching:
		screen.light(screen.button(row, "Details", _final_details, "Details"))


func _final_details() -> void:
	result_window = modal
	modal.hide()
	dialog_name = "Details"
	modal = ColorRect.new()
	modal.color = Color("030e0b99")
	screen.pin(screen, modal, Control.PRESET_FULL_RECT)
	var area := Control.new()
	modal.add_child(area)
	_resize_modal()
	inspector.reparent(area, false)
	show_tab("Details")
	inspector_close.grab_focus()
