extends Node2D

const Sim = preload("res://scripts/environment.gd")
const Forest = preload("res://scenes/forest.tscn")
const Policy = preload("res://scripts/policy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const TITLE := "Zawgyi: Quest for the Philosopher's Stone"
const SETTINGS := "user://settings.cfg"
const FONT = preload("res://assets/fonts/Myanmar.ttf")
var settings := ConfigFile.new()
var controls := preload("res://scripts/controls.gd").new()
var dashboard := preload("res://scripts/dashboard.gd").new()
var env := Sim.new()
var policy := Policy.new()
var catalog := Catalog.new()
var forest: Node2D
var screen: Control
var picker: OptionButton
var toggle: Button
var speed_button: Button
var status: Label
var result: Label
var panel: ScrollContainer
var detail: Label
var tab := ""
var watching := false
var running := false
var started := false
var speed := 1
var inset := 0.0
var bottom := 0.0
var suspended := false
var last_refresh := 0
var web_input: JavaScriptObject
var web_selected: JavaScriptObject
var web_loaded: JavaScriptObject
var web_reader: JavaScriptObject


func _ready() -> void:
	preload("res://scripts/locales.gd").install()
	settings.load(SETTINGS)
	TranslationServer.set_locale(settings.get_value("game", "language", "en"))
	$Music.stream.loop = true
	if DisplayServer.get_name() != "headless":
		$Music.play()
	menu()


func _save(key: String, value: Variant) -> void:
	settings.set_value("game", key, value)
	if settings.save(SETTINGS) != OK:
		push_warning("Cannot save settings")


func _audio() -> void:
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
	running = false
	controls.clear()
	controls.regions.clear()
	if forest:
		forest.queue_free()
		forest = null
	if screen:
		screen.hide()
		screen.queue_free()
	screen = Control.new()
	screen.size = Vector2(960, 540)
	screen.theme = Theme.new()
	screen.theme.default_font = FONT
	screen.theme.default_font_size = 16
	$UI.add_child(screen)
	inset = 0
	bottom = 0
	if DisplayServer.is_touchscreen_available():
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var local := get_viewport().get_screen_transform().affine_inverse() * safe
		inset = clampf(maxf(local.position.x, 960 - local.end.x), 0, 64)
		bottom = clampf(540 - local.end.y, 0, 40)


func _box(color: Color, radius := 9) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(6)
	return style


func _place(node: Control, rect: Rect2) -> void:
	screen.add_child(node)
	node.position = rect.position
	node.size = rect.size


func _label(content: String, rect: Rect2, size := 16) -> Label:
	var node := Label.new()
	node.text = content
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", Color("fff1bd"))
	node.add_theme_stylebox_override("normal", _box(Color("102823e8")))
	_place(node, rect)
	return node


func _button(content: String, rect: Rect2, callback: Callable, art := "") -> Button:
	var node := Button.new()
	node.text = content
	node.focus_mode = Control.FOCUS_NONE
	node.pressed.connect(callback)
	for state: String in ["normal", "hover", "pressed"]:
		if art:
			var style := StyleBoxTexture.new()
			style.texture = load("res://assets/ui/buttons/button-%s-%s.png" % [art, state])
			node.add_theme_stylebox_override(state, style)
			node.add_theme_font_size_override("font_size", 21)
			node.add_theme_constant_override("outline_size", 5)
			node.add_theme_color_override("font_outline_color", Color("331804"))
		else:
			node.add_theme_stylebox_override(
				state, _box(Color("15332eef") if state == "normal" else Color("785329"))
			)
	_place(node, rect)
	return node


func menu() -> void:
	_clear_screen()
	catalog = Catalog.new()
	policy = Policy.new()
	var background := TextureRect.new()
	background.texture = preload("res://assets/backgrounds/menu-background-1920x1080.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(background, Rect2(0, 0, 960, 540))
	var crest := TextureRect.new()
	crest.texture = preload("res://assets/branding/alchemist-emblem.png")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(crest, Rect2(395, 18, 170, 160))
	_label(TITLE, Rect2(110, 175, 740, 68), 29)
	_label("A journey through Himavanta Forest", Rect2(245, 246, 470, 46), 18)
	_button("Play Game", Rect2(275, 310, 410, 68), play.bind(false), "primary")
	_button("Watch AI", Rect2(275, 390, 410, 68), play.bind(true), "secondary")
	_button(
		"မြန်မာ" if TranslationServer.get_locale() == "en" else "English",
		Rect2(815 - inset, 16, 125, 50),
		language
	)
	_button(
		tr("Music") + " " + tr("Yes" if settings.get_value("game", "music", true) else "No"),
		Rect2(20 + inset, 16, 160, 50),
		_music
	)
	_audio()


func language() -> void:
	var locale := "my" if TranslationServer.get_locale() == "en" else "en"
	TranslationServer.set_locale(locale)
	_save("language", locale)
	menu()


func _music() -> void:
	_save("music", not settings.get_value("game", "music", true))
	menu()


func play(ai: bool) -> void:
	_clear_screen()
	watching = ai
	env.timed = ai
	forest = Forest.instantiate()
	add_child(forest)
	var bar := HBoxContainer.new()
	_place(bar, Rect2(10 + inset, 8, 940 - 2 * inset, 48))
	var items := {"Menu": menu, "Pause": pause, "Restart": restart}
	if ai:
		items.merge(
			{
				"1×": _cycle,
				"Details": show_tab.bind("Details"),
				"Decision": show_tab.bind("Decision"),
				"History": show_tab.bind("History")
			}
		)
	for key: String in items:
		var b := _button(key, Rect2(), items[key])
		b.reparent(bar, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		if key == "Pause":
			toggle = b
		if key == "1×":
			speed_button = b
	status = _label("", Rect2(10 + inset, 64, 940 - 2 * inset, 46), 15)
	result = _label("", Rect2(135, 148, 690, 145), 17)
	if ai:
		picker = OptionButton.new()
		picker.fit_to_longest_item = false
		picker.clip_text = true
		picker.focus_mode = Control.FOCUS_NONE
		_place(picker, Rect2(12 + inset, 476 - bottom, 636 - 2 * inset, 52))
		catalog.scan(picker)
		picker.item_selected.connect(select)
		_button("Import", Rect2(655 - inset, 476 - bottom, 130, 52), _open_file)
		_button("Paste JSON", Rect2(790 - inset, 476 - bottom, 158, 52), _paste)
		panel = ScrollContainer.new()
		_place(panel, Rect2(500 - inset, 115, 445, 310))
		panel.add_theme_stylebox_override("panel", _box(Color("0c2421f5")))
		detail = Label.new()
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		panel.add_child(detail)
		speed = settings.get_value("game", "speed", 1)
		if speed not in [1, 2, 4]:
			speed = 1
		speed_button.text = "%d×" % speed
		select(picker.selected)
	else:
		if (
			DisplayServer.is_touchscreen_available()
			or OS.has_feature("mobile")
			or OS.has_feature("web")
		):
			for entry: Array in [
				["move_left", "◀", 20 + inset],
				["move_right", "▶", 132 + inset],
				["leap", "Jump", 828 - inset]
			]:
				var pad := _label(entry[1], Rect2(entry[2], 438 - bottom, 102, 86), 21)
				controls.regions[entry[0]] = pad
		else:
			_label("Move with A/D or arrows. Jump with Space, W or Up.", Rect2(175, 478, 610, 50))
		restart()


func select(index: int) -> void:
	policy = Policy.new()
	policy.data = catalog.entries[index]
	_reset_episode(false)


func restart() -> void:
	_reset_episode(true)


func _reset_episode(start: bool) -> void:
	controls.clear()
	env.reset()
	policy.action = -1
	policy.observation = []
	policy.values = []
	started = start
	running = start
	tab = ""
	forest.render(env)
	_refresh()
	_audio()


func pause() -> void:
	if env.is_terminal():
		return
	controls.clear()
	started = true
	running = not running
	_audio()
	_refresh()


func _cycle() -> void:
	speed = 1 if speed == 4 else speed * 2
	speed_button.text = "%d×" % speed
	_save("speed", speed)


func show_tab(key: String) -> void:
	tab = "" if key == tab else key
	panel.scroll_vertical = 0
	_refresh()


func _refresh() -> void:
	last_refresh = env.steps
	var state := "Running" if running else ("Paused" if started else "Ready")
	if env.is_terminal():
		state = env.reason
	toggle.disabled = env.is_terminal()
	toggle.text = "Pause" if running else ("Resume" if started else "Start")
	var progress := clampf((env.x - Sim.SPAWN) / (Sim.GOAL - Sim.SPAWN), 0, 1)
	status.text = "%s   ·   %s %d%%" % [tr(state), tr("Progress"), progress * 100]
	result.visible = env.is_terminal() and not tab
	result.text = tr(env.reason) if env.is_terminal() else ""
	if watching:
		var action := tr(Sim.ACTIONS[policy.action]) if policy.action >= 0 else "–"
		status.text += (
			"   ·   %s   ·   %s %d   ·   %s %.2f"
			% [action, tr("Step"), env.steps, tr("Total"), env.total]
		)
		if env.is_terminal():
			result.text = tr("Success" if env.reason == "Goal" else "Failure") + " · " + result.text
			result.text += "\n" + dashboard.summary(env, policy.data)
		panel.visible = not tab.is_empty()
		match tab:
			"History":
				detail.text = dashboard.history(policy.data)
			"Decision":
				detail.text = dashboard.decision(policy)
			"Details":
				detail.text = (
					dashboard.summary(env, policy.data)
					+ "\n"
					+ dashboard.metric("Reward", "%.2f" % env.reward)
				)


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
	if not forest or suspended:
		return
	if event.is_action_pressed("pause_game"):
		pause()
	elif event.is_action_pressed("restart"):
		restart()
	elif not watching and running:
		controls.touch(event)


func _notification(what: int) -> void:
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
	if running:
		pause()
	var dialog := ConfirmationDialog.new()
	dialog.title = tr("Paste JSON")
	var field := TextEdit.new()
	dialog.add_child(field)
	screen.add_child(dialog)
	dialog.confirmed.connect(func() -> void: _import_text(field.text))
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.7)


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
	if forest and watching:
		_import_text(web_reader.result if web_reader.result is String else "")


func _import_text(content: String) -> void:
	if content.to_utf8_buffer().size() > Policy.MAX_BYTES:
		_import_result("Invalid file")
		return
	_import_result(catalog.store_data(JSON.parse_string(content)))


func _import_result(issue: String) -> void:
	if issue.is_empty():
		catalog.scan(picker)
		select(picker.selected)
	var message := AcceptDialog.new()
	message.dialog_text = tr(issue if issue else "Imported")
	message.confirmed.connect(message.queue_free)
	message.canceled.connect(message.queue_free)
	screen.add_child(message)
	message.popup_centered.call_deferred()


func _exit_tree() -> void:
	$Music.stop()
