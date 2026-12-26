extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	if TranslationServer.get_locale() != "my":
		game.language()
	await process_frame
	assert(game.tr("Play Game") == "ဂိမ်းကစားရန်")
	var text := TextLine.new()
	var title: String = game.tr(game.TITLE)
	assert(text.add_string(title, game.FONT, 29, "my"))
	assert(text.get_line_width() < 730)
	for ch in title:
		assert(game.FONT.has_char(ch.unicode_at(0)))
	game.play(false)
	await process_frame
	Input.action_press("move_right")
	game._physics_process(0)
	assert(game.env.x == 83)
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
	for speed in [1, 2, 4]:
		game.speed = speed
		var before: int = game.env.steps
		game._physics_process(0)
		assert(game.env.steps == before + speed)
	for tab in ["Decision", "History", "Details"]:
		game.show_tab(tab)
		assert(game.detail.text.length() > 0)
	for i in range(301):
		game._physics_process(0)
	assert(game.result.visible)
	playback(game)
	game.language()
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
