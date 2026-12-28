extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.settings_path = "user://ui-test-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	if TranslationServer.get_locale() != "my":
		game.language()
	await process_frame
	var focus := InputEventKey.new()
	focus.keycode = KEY_TAB
	focus.pressed = true
	game._input(focus)
	assert(root.gui_get_focus_owner() != null)
	assert(game.tr("Play Game") == "ဂိမ်းကစားရန်")
	var text := TextLine.new()
	var title: String = game.tr(game.TITLE)
	assert(text.add_string(title, game.FONT, 29, "my"))
	assert(text.get_line_width() < 730)
	for ch in title:
		assert(game.FONT.has_char(ch.unicode_at(0)))
	game.play(false)
	await process_frame
	check_background(game.forest)
	Input.action_press("move_right")
	game._physics_process(0)
	assert(game.env.x == 83)
	game.pause()
	game._leave_game()
	assert(game.dialog_name == "Leave this episode?")
	game._back()
	assert(game.dialog_name == "Paused")
	game._settings()
	assert(game.dialog_name == "Settings")
	await process_frame
	await process_frame
	check_dialog(game, 0.80)
	var sliders: Array[Node] = game.modal.find_children("*", "HSlider", true, false)
	assert(sliders.size() == 2)
	sliders[0].value = 73
	game._music()
	var saved := ConfigFile.new()
	assert(saved.load(game.settings_path) == OK)
	assert(not saved.get_value("game", "music"))
	assert(is_equal_approx(saved.get_value("game", "volume"), 0.73))
	game._back()
	assert(game.dialog_name == "Paused" and not game.running)
	game._back()
	assert(game.running)
	game.pause()
	game._physics_process(0)
	assert(game.env.steps == 1)
	game.restart()
	assert(game.env.steps == 0)
	for i in range(1201):
		game._physics_process(0)
	assert(not game.env.is_terminal())
	game.restart()
	var pads := [Control.new(), Control.new()]
	for i in range(2):
		var pad: Control = pads[i]
		game.screen.add_child(pad)
		pad.position = Vector2(20 + i * 100, 440)
		pad.size = Vector2(90, 80)
		game.controls.regions[["move_right", "leap"][i]] = pad
		var event := InputEventScreenTouch.new()
		event.index = i
		event.pressed = true
		event.position = pad.position + Vector2(30, 20)
		game._input(event)
	game._physics_process(0)
	assert(game.env.x == 83 and game.env.vy < 0)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not game.running and game.controls.touches.is_empty())
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game.menu()
	await process_frame
	game.play(true)
	await process_frame
	assert(game.toggle.get_parent().size.x <= 941)
	game.select(0)
	game.pause()
	game._collapse()
	assert(not game.dock.visible)
	game._physics_process(0)
	assert(game.env.steps == 1)
	game._collapse()
	game._policies()
	assert(not game.running)
	await process_frame
	await process_frame
	check_dialog(game, 0.85)
	game._paste()
	game._import_text("{}")
	assert(game.dialog_name == "Error")
	game._back()
	game._back()
	assert(game.running and game.env.steps == 1)
	game._cycle()
	assert(game.speed == 2)
	game._cycle()
	assert(game.speed == 4)
	game._cycle()
	assert(game.speed == 1)
	for speed in [1, 2, 4]:
		game.speed = speed
		var before: int = game.env.steps
		game._physics_process(0)
		assert(game.env.steps == before + speed)
	for tab in ["Decision", "History", "Details"]:
		game.show_tab(tab)
		assert(game.detail.text.length() > 0)
		await process_frame
		assert(not game.inspector.get_global_rect().intersects(game.dock.get_global_rect()))
		assert(game.inspector.get_global_rect().encloses(game.panel.get_global_rect()))
	assert(game.metrics[1].text == str(game.env.steps))
	for i in range(301):
		game._physics_process(0)
	assert(game.result.visible)
	var final_steps: int = game.env.steps
	var window: Node = game.modal
	game._final_details()
	assert(game.metrics[1].text == str(final_steps))
	assert(game.metrics[2].text == "%.2f" % game.env.total)
	game.show_tab("Decision")
	game.show_tab("History")
	game._back()
	game._physics_process(0)
	assert(game.modal == window and game.env.steps == final_steps)
	playback(game)
	check_import(game)
	game.language()
	await process_frame
	DirAccess.remove_absolute(game.settings_path)
	game.queue_free()
	await process_frame
	print("Game checks passed")
	quit()


func playback(game: Node) -> void:
	for index in range(1, game.catalog.entries.size()):
		var data: Dictionary = game.catalog.entries[index]
		if not data or not data.get("evaluation"):
			continue
		game.select(index)
		for speed in [1, 2, 4]:
			game.speed = speed
			game.restart()
			for i in range(game.env.LIMIT):
				game._physics_process(0)
				if game.env.is_terminal():
					break
			assert(game.env.steps == data.evaluation.steps)
			assert(absf(game.env.total - data.evaluation.reward) < 0.00001)
			assert((game.env.reason == "Goal") == data.evaluation.success)
			assert(game.result.visible)
		print(data.name, " ", game.env.reason, " ", game.env.steps)


func check_import(game: Node) -> void:
	var path := "user://ui-import-%d" % Time.get_ticks_usec()
	assert(not DirAccess.dir_exists_absolute(path))
	game.select(0)
	game.catalog.folder_path = path
	game._policies()
	game._paste()
	var source := "res://policies/dqn.json"
	if not FileAccess.file_exists(source):
		return
	game._import_text(FileAccess.get_file_as_string(source))
	assert(game.dialog_name == "Imported")
	assert(game.policy.data.algorithm == "dqn")
	var files := DirAccess.get_files_at(path)
	assert(files.size() == 1)
	DirAccess.remove_absolute(path.path_join(files[0]))
	DirAccess.remove_absolute(path)


func check_dialog(game: Node, fraction: float) -> void:
	var frame: Control = game.modal.get_child(0).get_child(0)
	assert(frame.size.y <= ceil(game.screen.safe.size.y * fraction))
	assert(game.screen.safe.get_global_rect().encloses(frame.get_global_rect()))
	var scroll: ScrollContainer = frame.find_children("*", "ScrollContainer", true, false)[0]
	assert(frame.get_global_rect().encloses(scroll.get_global_rect()))
	assert(not scroll.is_ancestor_of(game.footer))


func check_background(forest: Node2D) -> void:
	var camera: Camera2D = forest.get_node("Camera")
	var controller := forest.get_node("ParallaxController")
	var far: Node2D = forest.get_node("DistantBackground/MountainsFar")
	var near: Node2D = forest.get_node("MidgroundBackground/ForestNear")
	assert(far.has_node("FlockLayer/Flock0"))
	assert(near.has_node("WaterfallLayer/Waterfall0"))
	var initial := camera.zoom
	controller.call("_apply")
	var peaks := far.get_global_transform_with_canvas().get_scale()
	var trees := near.get_global_transform_with_canvas().get_scale()
	camera.zoom = initial * 1.5
	controller.call("_apply")
	assert(far.get_global_transform_with_canvas().get_scale().is_equal_approx(peaks))
	var enlarged := near.get_global_transform_with_canvas().get_scale()
	assert(enlarged.x > trees.x and enlarged.x < trees.x * 1.5)
	camera.zoom = initial
	controller.call("_apply")
	assert(near.get_global_transform_with_canvas().get_scale().is_equal_approx(trees))
