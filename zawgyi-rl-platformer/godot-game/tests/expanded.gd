extends SceneTree

const Sim = preload("res://scripts/environment.gd")
const Atlas = Sim.Atlas


func _initialize() -> void:
	run.call_deferred()


func jump(from: Array, to: Array, launch: float, speed: float) -> void:
	var env := Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)
	env.x = launch
	env.y = from[2]
	env.vx = speed
	for tick in 90:
		env.step(5)
		if env.grounded or env.is_terminal():
			break
	env.step(0)
	assert(env.grounded and env.y == to[2] and env.x >= to[0] and env.x <= to[1],
		"%s -> %s landed %s" % [from[3], to[3], Vector2(env.x, env.y)])


func check_tracking(camera: Camera2D) -> void:
	var scale_at_start := camera.zoom
	# A rightward run must never pull the view backwards at a landing.
	for bank: int in [8, 10, 12, 21, 28]:
		var sim := Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)
		var row: Array = Atlas.BANKS[bank]
		sim.x = row[1] - 240
		sim.y = row[2]
		camera.set_follow_target(Vector2(sim.x, sim.y), 0, true, 1, true)
		for tick in 165:
			sim.step(5 if sim.x >= row[1] - 30 and sim.x < row[1] + 90 else 2)
			var before := camera.position
			camera.set_follow_target(Vector2(sim.x, sim.y), sim.vx, sim.grounded, 1)
			camera._process(Sim.DT)
			assert(camera.zoom.is_equal_approx(scale_at_start))
			assert(camera.position.x >= before.x)
			assert(absf(camera.position.y - before.y) <= 6.01)
			assert(not sim.is_terminal())


func run() -> void:
	# A short tap cannot accidentally select a high route. A fresh press
	# immediately after leaving a bank still uses the existing grace window.
	var trial := Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)
	trial.x = 2090
	trial.y = 355
	trial.step(3)
	for tick in 30:
		trial.step(0)
	assert(trial.grounded and trial.y == 355)
	trial.reset()
	trial.x = 560
	trial.step(2)
	assert(not trial.grounded)
	trial.step(5)
	assert(trial.vy == -390)
	for i in range(35, 40):
		trial.reset()
		trial.x = Atlas.BANKS[i][0] - 6
		trial.y = 405
		trial.gaps = 34
		for tick in 8:
			trial.step(2)
			assert(trial.grounded and trial.y == 405 and trial.gaps == 34)
	for i in range(1, 35):
		var bank: Array = Atlas.BANKS[i - 1]
		for speed: float in [0.0, 180.0]:
			jump(bank, Atlas.BANKS[i], bank[1] - 30, speed)
	for i in Atlas.TOPS.size():
		var row: Array = Atlas.TOPS[i]
		var bank: Array = Atlas.BANKS[row[4] - 1]
		if i in [0, 1, 2, 6, 13, 14, 19, 24]:
			jump(bank, row, row[0] - 84, 180)
		else:
			var prev: Array = Atlas.TOPS[i - 1]
			jump(prev, row, prev[1] - (42 if i == 26 else 30), 180)
		if i in [0, 1, 5, 12, 13, 18, 23, 26]:
			var env := Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)
			env.x = row[1]
			env.y = row[2]
			for tick in 55:
				env.step(2 if tick < 8 else 0)
			assert(env.grounded and env.y == bank[2], row[3])
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.settings_path = "user://expanded-test-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.play(false, -1, "D25")
	await process_frame
	assert(game.env.level == Sim.EXPANDED and game.running)
	assert(game.forest.hero.position.y == 555)
	check_tracking(game.forest.camera)
	var landmarks: Node = game.forest.get_node("Platforms/Landmarks")
	for row: Array in Atlas.TOPS:
		assert(landmarks.get_node(row[3]).position == Vector2(row[0], row[2]))
	for id: String in Atlas.SAVES:
		assert(landmarks.get_node(id).position == Atlas.SAVES[id][0])
	game.env.x = 14530
	game.env.y = 741
	game.env.grounded = false
	game.forest.apply_effects(1, true)
	game._physics_process(Sim.DT)
	assert(game.env.grounded and game.running and game.env.y == 555)
	game.env.x = Atlas.GOAL
	game.env.y = 405
	game._physics_process(Sim.DT)
	assert(game.env.reason == "Goal")
	print("Expanded routes and preview passed")
	quit()
