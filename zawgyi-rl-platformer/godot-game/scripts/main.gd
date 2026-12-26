extends Node2D

const Sim = preload("res://scripts/environment.gd")
const Forest = preload("res://scenes/forest.tscn")
const Policy = preload("res://scripts/policy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const TITLE := "Zawgyi: Quest for the Philosopher's Stone"
const Fantasy = preload("res://scripts/fantasy.gd")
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
var music: Button
var meter: ProgressBar
var percent: Label
var identity: Label
var steps: Label
var reward: Label
var action_name: Label
var dock: PanelContainer
var inspector: PanelContainer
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
		screen.icon(music, "Music" if on else "Muted", "Music")
		music.tooltip_text = tr("Music") + " · " + tr("Yes" if on else "No")
	if forest:
		forest.get_node("Pickup").volume_db = linear_to_db(maxf(0.0001, settings.get_value("game", "effects", 1.0)))
	$Music.stream_paused = (
		suspended
		or not settings.get_value("game", "music", true)
		or (forest != null and not running)
	)
	if forest:
		forest.get_node("Pickup").stream_paused = suspended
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
		forest.queue_free()
		forest = null
	if screen:
		screen.hide()
		screen.queue_free()
	screen = Fantasy.new()
	screen.reduced = settings.get_value("game", "reduced", false)
	$UI.add_child(screen)
	hud = Control.new()
	screen.pin(screen.safe, hud, Control.PRESET_FULL_RECT)
	screen.safe.resized.connect(_resize_modal)
	modal = null
	dialog_name = ""
	tab = ""
	tabs.clear()
	collapsed = false
	screen.appear(screen)


func _group(preset: Control.LayoutPreset, horizontal := true, gap := Fantasy.GAP) -> BoxContainer:
	var group := screen.stack(hud, horizontal, gap)
	screen.pin(hud, group, preset)
	return group


func menu() -> void:
	_clear_screen()
	watching = false
	catalog = Catalog.new()
	policy = Policy.new()
	var background := TextureRect.new()
	background.texture = preload("res://assets/backgrounds/menu-background-1920x1080.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen.pin(screen, background, Control.PRESET_FULL_RECT)
	screen.move_child(background, 0)
	var center := _group(Control.PRESET_CENTER, false, 5)
	screen.jewel(center, preload("res://assets/branding/alchemist-emblem.png"), 164, true)
	var title := screen.label(center, "ZAWGYI", 43, Fantasy.GOLD)
	title.add_theme_constant_override("outline_size", 7)
	if TranslationServer.get_locale() == "en":
		var display := SystemFont.new()
		display.font_names = PackedStringArray(["Baskerville", "Georgia", "Times New Roman", "serif"])
		display.font_weight = 700
		display.fallbacks = [Fantasy.FONT]
		title.add_theme_font_override("font", display)
	screen.label(center, "Quest for the Philosopher's Stone", 20)
	screen.button(center, "Play Game", play.bind(false), "", "primary")
	screen.button(center, "Watch AI", play.bind(true), "", "secondary")
	var options := screen.button(center, "Settings", _settings, "Settings")
	options.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for child: Control in center.get_children():
		screen.appear(child, child.get_index() * 0.055)
	music = screen.button(_group(Control.PRESET_TOP_LEFT), "", _music, "Music")
	screen.button(_group(Control.PRESET_TOP_RIGHT), _language_name(), language, "Language")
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
		_refresh()
	if watching:
		speed_button.tooltip_text = tr("Playback speed")
		if tab == "History":
			detail.text = dashboard.history(policy.data)
	if reopen:
		_settings()


func _music() -> void:
	_save("music", not settings.get_value("game", "music", true))
	_audio()
	if dialog_name == "Settings":
		_settings()


func play(ai: bool) -> void:
	_clear_screen()
	watching = ai
	env.timed = ai
	forest = Forest.instantiate()
	add_child(forest)
	if ai:
		_spectator()
	else:
		var level := _group(Control.PRESET_TOP_LEFT, false, 0)
		screen.label(level, "LEVEL 01", 17, Fantasy.GOLD)
		screen.label(level, "Himavanta Forest", 15)
		_progress(_group(Control.PRESET_CENTER_TOP), 184)
		var tools := _group(Control.PRESET_TOP_RIGHT)
		screen.button(tools, "", restart, "Restart")
		toggle = screen.button(tools, "", pause, "Pause")
		notice = screen.label(_group(Control.PRESET_CENTER_BOTTOM), "", 15)
		_touch()
		restart()


func _progress(row: Control, width: float) -> void:
	meter = screen.meter(row, width)
	percent = screen.label(row, "", 16, Fantasy.GOLD)
	percent.custom_minimum_size.x = 52


func _touch() -> void:
	controls.regions.clear()
	if hud.has_node("Pads"):
		var old := hud.get_node("Pads")
		hud.remove_child(old)
		old.queue_free()
	var mobile := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	if not settings.get_value("game", "touch", mobile):
		return
	var pads := Control.new()
	pads.name = "Pads"
	screen.pin(hud, pads, Control.PRESET_FULL_RECT)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	screen.pin(pads, left, Control.PRESET_BOTTOM_LEFT)
	for key: String in ["move_left", "move_right", "leap"]:
		var pad := Button.new()
		pad.focus_mode = Control.FOCUS_NONE
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.custom_minimum_size = Vector2(78, 78)
		screen.icon(pad, {"move_left":"Left", "move_right":"Right", "leap":"Jump"}[key])
		pad.toggle_mode = true
		pad.add_theme_stylebox_override("normal", screen.box(Color("081c1799"), Fantasy.EDGE, 4, 39))
		pad.add_theme_stylebox_override("pressed", screen.box(Color("8e242bda"), Fantasy.GOLD, 4, 39))
		if key == "leap":
			screen.pin(pads, pad, Control.PRESET_BOTTOM_RIGHT)
		else:
			left.add_child(pad)
		controls.regions[key] = pad


func _spectator() -> void:
	var header := _group(Control.PRESET_TOP_LEFT)
	screen.button(header, "", _policies, "Policies")
	var info := screen.stack(header, false, 0)
	status = screen.label(info, "", 16, Fantasy.GOLD)
	identity = screen.label(info, "", 14)
	identity.custom_minimum_size.x = 320
	identity.clip_text = true
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for line: Label in [status, identity]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tools := _group(Control.PRESET_TOP_RIGHT)
	var options := screen.button(tools, "", _pause_menu, "Settings")
	screen.icon(options, "Settings", "Game menu")
	restore = screen.button(tools, "", _collapse, "Hide")
	dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel", screen.box(Fantasy.FOREST, Fantasy.EDGE, 5))
	screen.pin(hud, dock, Control.PRESET_CENTER_BOTTOM)
	var layout := screen.stack(dock, false, 1)
	var stats := screen.stack(layout, true, 6)
	_progress(stats, 70)
	steps = screen.label(stats, "", 14)
	reward = screen.label(stats, "", 14)
	action_name = screen.label(stats, "", 14, Fantasy.GOLD)
	for item: Label in [steps, reward, action_name]:
		item.custom_minimum_size.x = 100
	var buttons := screen.stack(layout, true, 12)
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
	restore.get_parent().get_child(0).visible = not collapsed
	screen.icon(restore, "Show" if collapsed else "Hide")


func _build_inspector() -> void:
	inspector = PanelContainer.new()
	inspector.add_theme_stylebox_override("panel", screen.box(Fantasy.DARK))
	screen.pin(hud, inspector, Control.PRESET_FULL_RECT)
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
		inspector.anchor_left = 0.12
		inspector.anchor_right = 0.88
		inspector.anchor_top = 0.12
	else:
		inspector.anchor_left = 0.56
	inspector.offset_top = 58
	inspector.offset_bottom = -108
	var column := screen.stack(inspector, false)
	var row := screen.stack(column, true, 4)
	for key: String in ["Details", "Decision", "History"]:
		var item := screen.button(row, key, show_tab.bind(key), key)
		item.add_theme_font_size_override("font_size", 14)
		tabs[key] = item
	screen.button(row, "", show_tab.bind(""), "Close")
	panel = _scroll(column)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content := screen.stack(panel, false)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph = preload("res://scripts/plot.gd").new()
	content.add_child(graph)
	detail = screen.label(content, "", 15, Fantasy.IVORY, true)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	inspector.hide()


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
	if collapsed:
		_collapse()
	controls.clear()
	env.reset()
	if not watching:
		notice.text = "Journey begins" if controls.regions else "Move with A/D or arrows. Jump with Space, W or Up."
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
	forest.render(env)
	_refresh()
	_audio()


func pause() -> void:
	if env.is_terminal():
		return
	if running:
		_pause_menu()
	else:
		_dismiss()
		controls.clear()
		started = true
		running = true
		_audio()
		_refresh()


func _pause_menu() -> void:
	_stop()
	var body := _dialog("Paused", 360)
	screen.button(body, "Resume" if started else "Start", pause, "Start", "primary").grab_focus()
	screen.button(body, "Restart", restart, "Restart")
	if watching:
		screen.button(body, "Policies", _policies, "Policies")
	screen.button(body, "Settings", _settings, "Settings")
	screen.button(body, "Menu", _leave_game, "Menu")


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
	_audio()
	_refresh()


func _cycle() -> void:
	speed = 1 if speed == 4 else speed * 2
	speed_button.text = "%d×" % speed
	_save("speed", speed)


func show_tab(key: String) -> void:
	tab = "" if key == tab else key
	panel.scroll_vertical = 0
	if tab:
		inspector.show()
		inspector.offset_left = 42
		screen.motion(inspector, "slide", "offset_left", 0.0)
		screen.appear(inspector)
		if tab == "History":
			detail.text = dashboard.history(policy.data)
			graph.history(policy.data.get("rewards"))
	else:
		screen.motion(inspector, "slide", "offset_left", 42.0)
		screen.motion(inspector, "fade", "modulate:a", 0.0)
		if screen.reduced:
			inspector.hide()
		else:
			inspector.get_meta("fade").finished.connect(inspector.hide)
	_refresh()


func _identity(data: Dictionary) -> String:
	if not data:
		return tr("Random baseline")
	return "%s · %s · %s" % [data.algorithm.to_upper(), tr(data.kind), data.name.get_slice(" · run-", 0)]


func _refresh() -> void:
	last_refresh = env.steps
	var state := "Running" if running else ("Paused" if started else "Ready")
	if env.is_terminal():
		state = env.reason
	var hint := "Pause" if running else ("Resume" if started else "Start")
	if toggle.get_meta("hint_key") != hint:
		screen.icon(toggle, "Pause" if running else "Start", hint)
	var progress := clampf((env.x - Sim.SPAWN) / (Sim.GOAL - Sim.SPAWN), 0, 1)
	percent.text = "%d%%" % (progress * 100)
	screen.motion(meter, "progress", "value", progress * 100, Fantasy.QUICK if running and env.steps else 0.0)
	if watching:
		status.text = "%s   ·   %s" % [tr("AI Spectator"), tr(state)]
		identity.text = _identity(policy.data)
		action_name.text = tr(Sim.ACTIONS[policy.action]) if policy.action >= 0 else "–"
		steps.text = dashboard.metric("Step", env.steps)
		reward.text = dashboard.metric("Total", "%.2f" % env.total)
		if env.total != last_total:
			reward.self_modulate = Fantasy.SUCCESS if env.total > last_total else Fantasy.LOSS
			screen.motion(reward, "reward", "self_modulate", Color.WHITE, 0.18)
			last_total = env.total
		for key: String in tabs:
			tabs[key].disabled = key == tab
		if tab == "Decision":
			detail.text = dashboard.decision(policy)
			graph.decision(policy.values, policy.action)
		elif tab == "Details":
			graph.hide()
			detail.text = "
".join([status.text, percent.text, dashboard.summary(env, policy.data),
				dashboard.metric("Reward", "%.2f" % env.reward)])
	if env.is_terminal() and not dialog_name:
		_result()


func _physics_process(_delta: float) -> void:
	if not running or suspended:
		return
	for i in range(speed if watching else 1):
		env.step(policy.choose(env.observe()) if watching else controls.action())
		if env.is_terminal():
			running = false
			tab = ""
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
	if event.is_action_pressed("pause_game"):
		pause()
	elif event.is_action_pressed("restart"):
		restart()
	elif not watching and running:
		controls.touch(event)
		_pad_state()
		if event is InputEventKey and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_SPACE]:
			get_viewport().set_input_as_handled()


func _pad_state() -> void:
	for key: String in controls.regions:
		var pad: Control = controls.regions[key]
		if pad is Button:
			pad.set_pressed_no_signal(controls.held(key))


func _back() -> void:
	if dialog_name == "Details":
		modal.hide()
		modal.queue_free()
		modal = result_window
		modal.show()
		dialog_name = "Result"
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
	screen.button(body, "Import", func() -> void: _import_text(field.text), "Import")
	screen.button(body, "Close", _back, "Close")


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
	_pad_state()
	hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	hud.hide()
	modal = ColorRect.new()
	modal.color = Color("030e0b99")
	screen.pin(screen, modal, Control.PRESET_FULL_RECT)
	var scroll := _scroll(modal)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit_dialog(scroll)
	return _frame(scroll, width, fill, key)


func _resize_modal() -> void:
	if modal and modal.get_child_count():
		_fit_dialog(modal.get_child(0))


func _fit_dialog(scroll: ScrollContainer) -> void:
	scroll.offset_left = screen.safe.position.x
	scroll.offset_top = screen.safe.position.y
	scroll.offset_right = screen.safe.get_rect().end.x - screen.size.x
	scroll.offset_bottom = screen.safe.get_rect().end.y - screen.size.y


func _frame(scroll: ScrollContainer, width: float, fill: Color, key: String) -> BoxContainer:
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = minf(width + 36, screen.safe.size.x - 20)
	frame.add_theme_stylebox_override("panel", screen.box(fill, Fantasy.EDGE, 16))
	center.add_child(frame)
	frame.draw.connect(screen.ornament.bind(frame))
	var body := screen.stack(frame, false, 3 if key == "Result" else Fantasy.GAP)
	if key != "Result":
		screen.label(body, key, 23, Fantasy.GOLD, true)
	screen.appear(modal)
	if not screen.reduced:
		frame.scale = Vector2.ONE * 0.97
		screen.motion(frame, "enter", "scale", Vector2.ONE)
	return body


func _settings() -> void:
	var body := _dialog("Settings", 448)
	screen.label(body, "Audio", 16, Fantasy.GOLD)
	var audio := screen.stack(body, true)
	var on: bool = settings.get_value("game", "music", true)
	screen.button(audio, tr("Music") + " · " + tr("Yes" if on else "No"), _music, "Music")
	_slider(audio, "volume", "Music volume")
	screen.label(audio, "Sound", 14)
	_slider(audio, "effects", "Sound")
	var language_row := screen.stack(body, true)
	screen.label(language_row, "Language", 16, Fantasy.GOLD)
	screen.button(language_row, _language_name(), language, "Language")
	screen.label(body, "Display", 16, Fantasy.GOLD)
	var display := screen.stack(body, true)
	var mobile := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_switch(display, "touch", "Touch controls", mobile)
	_switch(display, "reduced", "Reduced motion", false)
	if not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		screen.button(body, "Fullscreen", _fullscreen)
	screen.button(body, "Close", _back, "Close").grab_focus()


func _slider(row: Control, key: String, hint: String) -> void:
	var slider := HSlider.new()
	slider.tooltip_text = tr(hint)
	slider.accessibility_name = tr(hint)
	slider.custom_minimum_size = Vector2(86, 44)
	slider.value = settings.get_value("game", key, 1.0) * 100
	slider.value_changed.connect(func(value: float) -> void:
		_save(key, value / 100)
		_audio()
	)
	row.add_child(slider)


func _switch(row: Control, key: String, title: String, fallback: bool) -> void:
	var on: bool = settings.get_value("game", key, fallback)
	var toggle_setting := func() -> void:
		_save(key, not on)
		if key == "reduced":
			screen.reduced = not on
			if not forest:
				menu()
		elif forest and not watching:
			_touch()
		_settings()
	screen.button(row, tr(title) + " · " + tr("Yes" if on else "No"), toggle_setting)


func _fullscreen() -> void:
	var active := get_window().mode == Window.MODE_FULLSCREEN
	get_window().mode = Window.MODE_WINDOWED if active else Window.MODE_FULLSCREEN


func _policies() -> void:
	if dialog_name in ["", "Paused"]:
		from_pause = dialog_name == "Paused"
		resume_after_picker = running
		_stop()
	var body := _dialog("Policies", 568)
	var tools := screen.stack(body, true)
	screen.button(tools, "Import", _open_file, "Import")
	screen.button(tools, "Paste JSON", _paste)
	screen.button(tools, "Close", _back, "Close").grab_focus()
	var trained := false
	for index in catalog.entries.size():
		var data: Dictionary = catalog.entries[index]
		if catalog.issues[index]:
			var invalid := screen.button(body, "Incompatible", _back)
			invalid.disabled = true
			screen.label(body, catalog.issues[index], 14, Fantasy.LOSS, true)
			continue
		var row := screen.stack(body, true)
		var nameplate := _identity(data)
		if index == selected:
			nameplate = tr("Selected") + " · " + nameplate
		var choose := screen.button(row, nameplate, _choose.bind(index))
		choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choose.clip_text = true
		choose.tooltip_text = nameplate
		if not data:
			continue
		trained = true
		var details := screen.label(body, "", 14, Fantasy.MUTED, true)
		details.hide()
		var expand := screen.button(row, "", Callable(), "Show")
		expand.toggle_mode = true
		expand.toggled.connect(_expand_policy.bind(details, data, expand))
		var caption := dashboard.metric("Agent", data.agent)
		if data.kind == "best" and data.evaluation.success:
			caption = tr("Recommended") + " · " + caption
		var evaluation := dashboard.result(data.get("evaluation"))
		screen.label(body, caption + " · " + evaluation, 14, Fantasy.GOLD, true)
	if not trained:
		screen.label(body, "No policies", 16, Fantasy.MUTED, true)


func _choose(index: int) -> void:
	if index == selected:
		_back()
	else:
		select(index)


func _expand_policy(open: bool, details: Label, data: Dictionary, expand: Button) -> void:
	details.visible = open
	details.text = "%s\n%s · %s" % [data.name, dashboard.metric("Run", data.run), data.created]
	screen.icon(expand, "Hide" if open else "Show")


func _result() -> void:
	var won := env.reason == "Goal"
	var body := _dialog("Result", 548 if watching else 372, Fantasy.DARK if won else Color("211a14fa"))
	var sprite: AnimatedSprite2D = forest.get_node("Stone" if won else "Zawgyi")
	var image := sprite.sprite_frames.get_frame_texture("shine" if won else "lose", 4 if won else 7)
	screen.jewel(body, image, 68, won)
	result = screen.label(body, "Quest complete!" if won else "Journey interrupted", 26, Fantasy.GOLD)
	var message := "Stone found" if won else ("You fell into a gap." if env.reason == "Fall" else "Time ran out.")
	screen.label(body, message, 16, Fantasy.IVORY, true)
	var elapsed := "%.2f s" % (env.steps * Sim.DT)
	screen.label(body, dashboard.metric("Time", elapsed) if won else dashboard.metric("Progress", percent.text), 21, Fantasy.GOLD)
	if watching:
		screen.label(body, _identity(policy.data), 16, Fantasy.GOLD, true)
		var totals := [
			dashboard.metric("Step", env.steps),
			dashboard.metric("Total", "%.2f" % env.total),
			dashboard.metric("Gaps", env.gaps)
		]
		if not won:
			totals.append(dashboard.metric("Time", elapsed))
		screen.label(body, "    ·    ".join(totals), 15, Fantasy.IVORY, true)
		if policy.data.get("best"):
			var best: Dictionary = policy.data.best
			var comparison := "%s   %.2f s    ·    %s    ·    %s" % [
				tr("Recorded best"), best.steps * Sim.DT, dashboard.metric("Step", int(best.steps)),
				dashboard.metric("Total", "%.2f" % best.reward)]
			screen.label(body, comparison, 14, Fantasy.MUTED, true)
	screen.button(body, "Play again" if won else "Try again", restart, "", "primary").grab_focus()
	var row := screen.stack(body, true)
	screen.button(row, "Menu", menu, "Menu")
	if watching:
		screen.button(row, "Details", _final_details, "Details")


func _final_details() -> void:
	result_window = modal
	modal.hide()
	modal = null
	var body := _dialog("Details", 548)
	screen.button(body, "Close", _back, "Close").grab_focus()
	screen.label(body, dashboard.summary(env, policy.data), 15, Fantasy.IVORY, true)
	screen.label(body, dashboard.metric("Reward", "%.2f" % env.reward), 15)
	screen.label(body, "Decision", 18, Fantasy.GOLD)
	screen.label(body, dashboard.decision(policy), 15, Fantasy.IVORY, true)
	screen.label(body, "History", 18, Fantasy.GOLD)
	screen.label(body, dashboard.history(policy.data), 15, Fantasy.IVORY, true)
