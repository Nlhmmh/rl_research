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
	check_bolt()
	check_human_motion()
	check_story(game)
	check_trials(game)
	check_guardian(game, false)
	check_guardian(game, true)
	if OS.is_debug_build():
		check_debug_checkpoints(game)
		await check_debug_events(game)
	await check_discovery(game, false)
	await check_discovery(game, true)
	game.restart()
	assert(game.forest.checkpoints.reached == 0)
	for action in [1, 0, 3]:
		game.env.step(action)
		game.forest.render(game.env)
		assert(game.forest.hero.flip_h)
	game.restart()
	assert(not game.forest.hero.flip_h)
	Input.action_press("move_right")
	game._physics_process(0)
	assert(game.env.x == 81)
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
	assert(sliders.size() == 5)
	for i in sliders.size():
		sliders[i].value = 72 + i
	game._music()
	var saved := ConfigFile.new()
	assert(saved.load(game.settings_path) == OK)
	assert(not saved.get_value("game", "music"))
	var channels := ["master", "volume", "ambience", "effects", "dialogue"]
	for i in channels.size():
		assert(is_equal_approx(saved.get_value("game", channels[i]), (72 + i) / 100.0))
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
	assert(game.env.x == 81 and game.env.vy < 0)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not game.running and game.controls.touches.is_empty())
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game.menu()
	await process_frame
	game.play(true)
	assert(game.env.level == "forest_classic" and game.forest.checkpoints == null)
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
	if game.forest.fall_death_in_progress():
		game.forest._process(0.95)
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
	var butterfly := forest.get_node("Ambience/Butterfly1") as Node2D
	var home := butterfly.global_position
	forest.ambience.position.x += 600
	assert(butterfly.global_position == home)
	forest.ambience.position.x -= 600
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


const Sim = preload("res://scripts/environment.gd")
const H = Sim.Hazards


func check_human_motion() -> void:
	var env := Sim.new(Sim.STORY, Sim.HUMAN_V2)
	env.x = 560
	for i in 7:
		env.step(2)
	env.step(5)
	assert(env.vy == -390)
	env.step(2)
	assert(env.vy == -165)
	env.reset()
	for i in 60:
		env.step(3)
	assert(env.grounded)
	env.step(0)
	env.step(3)
	for i in 49:
		env.step(0 if i >= 26 else 3)
	for i in 5:
		env.step(3)
	assert(env.vy < 0)
	env.reset()
	env.x = 3440
	env.y = env.surface(6)
	var bolt := env.hazards.bolt
	bolt.unlocked = true
	env.step(11)
	for i in 9:
		env.step(5)
	assert(bolt.released and bolt.frame() == 3)
	for i in 27:
		env.step(6 if i == 21 else 0)
	assert(env.hazards.enemies[2].hp == 1 and bolt.cooldown == 36)


func check_bolt() -> void:
	var env := Sim.new(Sim.STORY)
	var bolt := env.hazards.bolt
	env.step(6)
	assert(bolt.cooldown == 0)
	env.reset()
	bolt.unlocked = true
	var control := Sim.new(Sim.STORY)
	for tick in 68:
		env.step(11 if tick == 0 else 0)
		control.step(5 if tick == 0 else 0)
		assert(env.observe() == control.observe() and env.total == control.total)
		assert(bolt.released == (tick == 12))
		if tick == 12:
			assert(bolt.frame() == 3 and bolt.shots.size() == 1)
		if tick == 13:
			assert(bolt.shots[0].distance == 7.5)
	assert(bolt.shots.is_empty())
	# Facing is captured at activation, even if the player turns during windup.
	env.step(7)
	for tick in 12:
		env.step(2)
	assert(bolt.shots[0].direction == -1 and bolt.facing == 1)
	var shot := bolt.shots[0]
	shot.at = Vector2(582, 430)
	env.step(0)
	env.step(0)
	assert(bolt.shots.is_empty() and bolt.impacts.size() == 1)
	for i in 2:
		env.reset()
		bolt.unlocked = true
		var enemy := env.hazards.enemies[i]
		var hp := 2 + i
		var spawn := Vector2(enemy.left - 85, env.surface(H.Patrol.ROUTES[i][0]))
		env.x = spawn.x
		env.y = spawn.y
		for cast in hp:
			for tick in 36:
				env.step(6)
				assert(bolt.released == (tick == 12))
			assert(enemy.hp == hp - cast - 1)
		env.x = enemy.at.x
		env.step(0)
		assert(not env.hazard_hit)
		env.reason = "Fall"
		env.respawn(spawn)
		assert(bolt.unlocked and bolt.cooldown == 0 and enemy.hp == hp)
		env.x = enemy.at.x
		env.step(0)
		assert(env.hazard_hit)
	env.reset()
	assert(not bolt.unlocked)


func check_trials(game: Node) -> void:
	game.restart()
	assert(not game.trials_enabled and game.visits_finished == 0)
	# Explicitly opt into presentation in this headless fixture only.
	game.forest.build_guardian()
	game.trials_enabled = true
	var guide: Control = game.notice
	game._tutorial()
	assert(guide.current == game.Guide.MOVE)
	game.env.vx = 60
	game.env.x = 350
	game._tutorial()
	assert(guide.current == game.Guide.JUMP)
	game.env.vy = -100
	game.env.x = 740
	game._tutorial()
	assert(guide.current == game.Guide.HEIGHT)
	game.env.vy = 0
	assert(not game.env.hazards.bolt.unlocked and not game._dispatch_story())
	game.env.x = game.Sim.STORY_GROUND[2][0]
	assert(game._dispatch_story() and not game.env.hazards.bolt.unlocked)
	for stage in 5:
		if stage == 1:
			game.env.x = 1356
			game._physics_process(0)
			assert(game.encounter == null)
			game.env.x = 1359
			game._physics_process(0)
		elif stage > 1:
			var shrine: Node2D = game.forest.checkpoints.shrines[stage - 2]
			game.env.x = shrine.position.x - 20
			game.env.y = shrine.position.y
			game._physics_process(0)
			assert(game.encounter == null and game.forest.checkpoints.reached == stage - 1)
			assert(game.banner_active.get_child(0).text == game.tr(game.TrialBanner.TRIALS[stage - 2][2]))
			game.env.x = shrine.position.x + game.Tay.VISITS[stage].trigger
			game.forest.hero.play(&"walk")
			game.forest.hero_fx.present(game.forest.hero.position, 1.0, true, true, false, false, 1.0)
			var held_step: int = game.env.steps
			game._physics_process(0)
			assert(not game.encounter and game.env.steps == held_step)
			assert(game.forest.hero.animation == &"idle")
			assert(not game.forest.hero_fx._run_dust.emitting)
			game.banner_active.free()
			game._physics_process(0)
		var visit: Node = game.encounter
		assert(is_instance_of(visit, game.Tay) and visit.stage == stage)
		var tick: int = game.env.steps
		game._physics_process(0)
		assert(game.env.steps == tick)
		assert(visit.dialogue.skip.text == game.tr("Skip Story"))
		visit.sequence.custom_step(4)
		assert(visit.dialogue.skip.text == game.tr("Skip Dialogue"))
		assert(visit.bird.animation == &"talk" and visit.dialogue.lines.size() == [6, 2, 2, 3, 3][stage])
		for entry: Dictionary in visit.dialogue.lines:
			assert(game.tr(entry.text) != entry.text)
		if stage == 1:
			visit.dialogue.close(false)
		else:
			visit.skip()
		visit.dialogue.transition.custom_step(1)
		visit.sequence.custom_step(2)
		assert(game.encounter == null and game.hud.visible and not game.forest.camera._frozen)
		assert(game.env.hazards.bolt.unlocked)
		if stage == 0:
			assert(guide.current == game.Guide.UNLOCK)
			guide.reveal_ticks = 0
			game._tutorial()
			assert(guide.current == game.Guide.CAST)
			guide._present()
			assert(guide.caption.text == game.tr("Press %s to cast") % "F")
			game.env.step(6)
			game._tutorial()
			assert(guide.done.has(game.Guide.CAST))
			game.env.reason = "Fall"
			game._respawn()
			game._tutorial()
			assert(guide.current == -1 and guide.done.has(game.Guide.CAST))
		if stage in [1, 2, 3]:
			assert(game.banner_active.get_child(0).text == game.tr(game.TrialBanner.TRIALS[stage - 1][0]))
			game.env.reason = "Fall"
			game._respawn()
			game._physics_process(0)
			assert(game.visits_finished == stage + 1 and not game.encounter)
	game._physics_process(0)
	assert(not game.encounter)
	game.env.x = game.Sim.GUARDIAN_ENTRY
	game._physics_process(0)
	assert(game.encounter == game.forest.guardian)


func check_guardian(game: Node, skip: bool) -> void:
	game.restart()
	assert(game.forest.guardian == null)
	game.forest.build_guardian()
	var guardian: Node = game.forest.guardian
	game.env.x = game.Sim.GUARDIAN_ENTRY
	game.env.y = 405
	game._physics_process(0)
	assert(game.encounter == guardian and not game.hud.visible)
	var steps: int = game.env.steps
	game._physics_process(0)
	assert(game.env.steps == steps)
	if skip:
		guardian.skip()
	else:
		guardian.sequence.custom_step(3)
		assert(not guardian.dialogue.panel.get_global_rect().intersects(guardian.dialogue.skip.get_global_rect()))
		assert(guardian.dialogue.lines.size() == 6 and guardian.actor.animation == &"talk")
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_ENTER
		for i in 6:
			assert(guardian.dialogue.index == i)
			guardian.dialogue._process(4.0)
			guardian.handle(key)
			if i == 0:
				assert(guardian.actor.animation == &"idle")
	guardian.dialogue.transition.custom_step(1)
	guardian.sequence.custom_step(1)
	assert(game.encounter == null and game.hud.visible and not guardian.ready_for(game.Sim.GUARDIAN_ENTRY))
	assert(guardian.actor.animation == &"idle" and not game.forest.camera._frozen)
	game._physics_process(0)
	assert(game.env.steps == steps + 1)


func check_hazards() -> void:
	assert(Sim.new().hazards == null)
	var env := Sim.new(Sim.STORY)
	var initial := env.observe_enemies_v1()
	var snapshot := env.observe_enemies_v2()
	assert(snapshot.size() == 8 and snapshot[0].size() == 17)
	assert(initial.size() == 8)
	for enemy in env.hazards.enemies:
		for tick in 260:
			enemy.advance(Vector2.ZERO, Sim.DT)
			assert(enemy.at.x >= enemy.left and enemy.at.x <= enemy.right)
		enemy.advance(enemy.at, Sim.DT)
		assert(enemy.state == H.Patrol.State.DETECT)
		for tick in enemy.detect_ticks + 1:
			enemy.advance(enemy.at, Sim.DT)
		assert(enemy.state == H.Patrol.State.THREATEN)
		for tick in enemy.warning_left:
			enemy.advance(enemy.at, Sim.DT)
		assert(enemy.warning_left == H.Patrol.WARNING_PERIOD)
		var origin := enemy.at.x
		var side := 1 if enemy.right - origin > origin - enemy.left else -1
		enemy.advance(enemy.at + Vector2(side * 100, 0), Sim.DT)
		if enemy.flying:
			assert(enemy.state == H.Patrol.State.INVESTIGATE and enemy.at.x != origin)
		else:
			assert(enemy.at.x == origin and enemy.direction == side)
			enemy.advance(enemy.at + Vector2(-side * 150, -80), Sim.DT)
			assert(enemy.direction == -side and enemy.state == H.Patrol.State.THREATEN)
		enemy.advance(Vector2.ZERO, Sim.DT)
		assert(enemy.state == H.Patrol.State.RECOVER)
		enemy.advance(enemy.at, Sim.DT)
		assert(enemy.state == H.Patrol.State.THREATEN)
		enemy.advance(Vector2.ZERO, Sim.DT)
		for tick in enemy.remaining + 2:
			enemy.advance(Vector2.ZERO, Sim.DT)
		assert(enemy.state == H.Patrol.State.PATROL)
	env.reset()
	assert(initial == env.observe_enemies_v1())
	assert(snapshot == env.observe_enemies_v2())
	var slab := env.hazards.fragile[7]
	var rock := env.hazards.rocks[0]
	var death_step := 0
	for attempt in 2:
		env.reset()
		assert(slab.phase == H.Phase.STABLE and rock.phase == H.Phase.WAITING)
		env.x = rock.at.x
		env.y = rock.at.y
		env.step(0)
		assert(rock.phase == H.Phase.WARNING)
		for tick in rock.warning:
			env.step(0)
		assert(rock.phase == H.Phase.FALLING and not env.is_terminal())
		for tick in 60:
			env.step(0)
		assert(env.reason == "Fall" and (attempt == 0 or death_step == env.steps))
		death_step = env.steps
	env.reset()
	env.x = slab.at.x
	env.y = slab.at.y
	env.step(0)
	for tick in slab.warning - 1:
		env.step(0)
	assert(env.grounded and slab.phase == H.Phase.WARNING)
	env.step(0)
	assert(not env.grounded and slab.phase == H.Phase.COLLAPSING)
	var safe := Vector2(slab.at.x - H.SPAN, slab.at.y)
	for tick in H.BREAK:
		env.hazards.advance(safe, safe, Sim.DT)
	assert(slab.phase == H.Phase.INACTIVE and not env.hazards.supports(7, slab.at.x))
	var overlap := slab.at + Vector2.DOWN * 10
	for tick in H.REBUILD + H.FADE:
		env.hazards.advance(overlap, overlap, Sim.DT)
	assert(slab.phase == H.Phase.REGENERATING and not env.hazards.supports(7, slab.at.x))
	env.hazards.advance(safe, safe, Sim.DT)
	assert(slab.phase == H.Phase.STABLE and env.hazards.supports(7, slab.at.x))
	env.reset()
	env.x = rock.at.x - rock.trigger + 5
	env.y = rock.at.y
	for tick in 120:
		env.step(0)
	assert(rock.phase == H.Phase.IMPACT and rock.drop == H.DROP)
	for tick in H.FADE:
		env.step(0)
	assert(rock.phase == H.Phase.COOLDOWN)
	for tick in H.COOLDOWN:
		env.step(0)
	assert(rock.phase == H.Phase.WAITING and not env.is_terminal())
	env.step(1)
	env.step(1)
	env.step(2)
	assert(rock.phase == H.Phase.WARNING)


func check_route(env: Sim, checkpoints: Node) -> void:
	# Run continuously, launching 18–20 pixels before each lip.
	for i in range(16):
		var edge: int = env.ground[i][1]
		while env.x < edge - 20 and not env.is_terminal():
			var action := 2
			for enemy: H.Patrol in env.hazards.enemies:
				if env.grounded and enemy.baseline > env.y - 60 and enemy.at.x - env.x <= 76 and enemy.at.x > env.x:
					action = 5
			for bush: Rect2 in env.hazards.thorns:
				if env.grounded and absf(bush.get_center().x - env.x - 80) <= 1:
					action = 5
			if not env.grounded and env.vy < 0:
				action = 5
			env.step(action)
			if checkpoints:
				checkpoints.advance(env)
		assert(env.grounded and not env.is_terminal())
		env.step(5)
		while not env.grounded and not env.is_terminal():
			env.step(5 if env.vy < 0 else 2)
		assert(env.grounded and env.y == env.surface(i + 1))
		assert(env.x >= env.ground[i + 1][0] + 18)
	while not env.is_terminal():
		env.step(2)
		if checkpoints:
			checkpoints.advance(env)
	assert(env.reason == "Goal" and env.gaps == 16)
	if checkpoints:
		assert(checkpoints.reached == 3 and not checkpoints.advance(env))
	print("Story goal at step ", env.steps)


func check_story(game: Node) -> void:
	check_hazards()
	var env: RefCounted = game.env
	var checkpoints: Node = game.forest.checkpoints
	assert(env.level == "forest_story" and not env.timed)
	assert(env.ground.size() == 17 and game.forest.terrain._anchors.size() == 17)
	assert(game.forest.camera.limit_right == env.world_width)
	for view: Node in game.forest.traps.enemies:
		var frames: SpriteFrames = view.sprite.sprite_frames
		var flying := frames.has_animation(&"fly")
		assert(frames.get_frame_count(&"fly" if flying else &"slither") == 8)
		assert(frames.get_frame_count(&"alert") == (4 if flying else 6))
		assert(frames.get_frame_count(&"idle") == 6 and not frames.get_animation_loop(&"alert"))
	var tree: Sprite2D = game.forest.get_node("Platforms/AncientTree")
	assert(tree.texture.get_size() == Vector2(1024, 1024))
	assert(not tree.region_enabled and not tree.texture is AtlasTexture)
	assert(tree.hframes == 1 and tree.vframes == 1 and not tree.centered)
	assert(tree.scale.x == tree.scale.y)
	var roots := tree.transform * Vector2(134, 970)
	assert(roots.x >= env.ground[10][0] + 30)
	assert((tree.transform * Vector2(500, 650)).is_equal_approx(Sim.LOOKOUT.position))
	assert((tree.transform * Vector2(852, 650)).is_equal_approx(Sim.LOOKOUT.end))
	assert(is_equal_approx((tree.transform * Vector2(450, 970)).y, env.surface(10)))
	check_route(env, checkpoints)
	var combat := Sim.new(Sim.STORY)
	combat.combat_bridge = true
	combat.reset()
	check_route(combat, null)
	for shrine: Node2D in checkpoints.shrines:
		combat.reset()
		combat.x = shrine.position.x
		combat.y = shrine.position.y
		for tick in 180:
			combat.step(0)
		assert(combat.grounded and not combat.is_terminal())
	var lookout := Sim.new(Sim.STORY, Sim.HUMAN_V2)
	lookout.x = 5150
	lookout.y = lookout.surface(10)
	for landing in [Sim.LOOKOUT.position.y, float(lookout.surface(10))]:
		lookout.step(5)
		while not lookout.grounded and not lookout.is_terminal():
			lookout.step(5 if landing == Sim.LOOKOUT.position.y and lookout.vy < 0 else 2)
		assert(lookout.grounded and lookout.y == landing)
	assert(lookout.x > 5359 and lookout.x <= lookout.ground[10][1] - 20)
	# Force a fall after backtracking, exercising the real human retry path.
	game.restart()
	env = game.env
	game.forest.apply_effects(1, false)
	env.x = 584
	env.y = 589
	env.vy = 300
	env.grounded = false
	game._physics_process(0)
	assert(game.forest.fall_death_in_progress())
	game.forest._process(0.95)
	game._physics_process(0)
	assert(game.running and env.x == 80 and game.forest.hero.visible)
	game.forest.apply_effects(0, true)
	for i in [6, 11, 16]:
		env.x = env.ground[i][0] + 180
		env.y = env.surface(i)
		game._physics_process(0)
		var spawn := Vector2(env.x, env.y)
		assert(game.forest.checkpoints.spawn == spawn)
		if i == 6:
			env.x = env.hazards.enemies[1].at.x
			env.y = env.surface(5)
			game._physics_process(0)
			assert(game.running and Vector2(env.x, env.y) == spawn)
			assert(env.hazards.enemies[1].tick == 0)
			env.x = env.hazards.thorns[1].get_center().x
			env.y = env.surface(10)
			game._physics_process(0)
			assert(game.running and Vector2(env.x, env.y) == spawn)
		env.x = env.ground[i][0] - 40
		env.y = 589
		env.vy = 300
		env.grounded = false
		game._physics_process(0)
		assert(game.running and not env.is_terminal() and env.grounded)
		assert(Vector2(env.x, env.y) == spawn and env.vx == 0 and env.vy == 0)
		assert(game.intro_done and not game.forest.checkpoints.advance(env))

func check_discovery(game: Node, skip: bool) -> void:
	game.restart()
	assert(game.forest.discovery == null)
	game.forest.build_guardian()
	var guardian: Node = game.forest.guardian
	assert(not game.forest.hero.sprite_frames.has_animation(&"win"))
	var altar := preload("res://scripts/relic_discovery.gd").new()
	game.forest.discovery = altar
	altar.position = TerrainRenderer.altar_anchor(game.env)
	game.forest.add_child(altar)
	game.trials_enabled = true
	game.visits_finished = game.Tay.VISITS.size()
	game.forest.checkpoints.reached = 3
	game.forest.checkpoints.spawn = game.forest.checkpoints.shrines[2].position
	game.env.x = game.Sim.GUARDIAN_ENTRY
	game.env.y = 405
	game._physics_process(0)
	assert(game.encounter == guardian)
	guardian.skip()
	guardian.dialogue.transition.custom_step(1)
	guardian.sequence.custom_step(1)
	assert(not game.encounter and game.hud.visible and not game.forest.camera._frozen)
	game.env.x = game.Sim.CLEARING
	game._physics_process(0)
	assert(game.encounter == altar and not altar.heart.visible)
	var steps: int = game.env.steps
	if not skip:
		altar.sequence.custom_step(2.5)
		assert(altar.light > 0 and altar.light < 1)
		assert(game.forest.hero_fx.position == game.forest.hero.position)
		assert(game.forest.hero.position.x + 27 < altar.position.x - 64)
		for i in [1, 2]:
			altar.sequence.custom_step(1)
			assert(altar.light > i and altar.light < i + 1)
		altar.sequence.custom_step(2)
		assert(altar.heart.visible and altar.heart.sprite_frames.get_frame_count(&"default") == 8)
		altar.sequence.custom_step(4)
		await process_frame
		await process_frame
		assert(game.dialog_name == "Relic" and altar.held.visible)
		assert(altar.held.texture == altar.base and altar.held.position == altar.target)
		assert(game.forest.hero.position == altar.position + altar.standing)
		var frame: Control = game.modal.get_child(0).get_child(0)
		check_dialog(game, 0.92)
		assert(frame.size.x == 456 and frame.size.y <= 478)
		var safe: Control = game.screen.safe
		var original := safe.size
		safe.size = Vector2(568, 320)
		await process_frame
		await process_frame
		check_dialog(game, 0.92)
		assert(frame.size.x == 456 and game.footer.get_child(0).size.y >= 40)
		safe.size = original
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = true
		game._input(key)
		assert(not game.modal and not game.hud.visible)
		for entry: Dictionary in altar.dialogue.lines:
			assert(game.tr(entry.text) != entry.text)
		assert(altar.dialogue.lines.size() == 5 and altar.bird.animation == &"talk")
	game._physics_process(0)
	assert(game.env.steps == steps)
	if skip:
		altar.skip()
		altar.skip()
	else:
		altar.dialogue.close(false)
	altar.dialogue.transition.custom_step(1)
	assert(altar.completed and altar.registered and not game.encounter)
	assert(game.chapter_done and not game.running and not game.hud.visible)
	assert(game.dialog_name == "ChapterResult" and game.forest.hero.animation == &"idle")
	var result: Control = game.modal
	game._physics_process(0)
	game._refresh()
	assert(game.modal == result and game.env.steps == steps)
	var saved := ConfigFile.new()
	assert(saved.load(game.settings_path) == OK and saved.get_value("game", "relic_forest_heart"))
	assert(saved.get_value("game", "chapter_1_complete"))
	await process_frame
	await process_frame
	check_dialog(game, 0.92)
	game.footer.get_child(1 if skip else 0).pressed.emit()
	assert(not game.modal and not game.encounter)
	if skip:
		assert(not game.forest)
	else:
		assert(game.running and not game.chapter_done and game.deaths == 0)

func check_debug_events(game: Node) -> void:
	for index in 9:
		game._debug_menu()
		if index == 0:
			await process_frame
			await process_frame
			check_dialog(game, 0.92)
		var buttons: Array[Node] = game.modal.find_children("*", "Button", true, false)
		buttons[index + 1].pressed.emit()
		assert(game.debug_run and game.env.steps == 0 and game.env.grounded)
		assert(game.forest.checkpoints.reached == mini(index, 3))
		# Explicit opt-in because the headless scene never mounts story actors.
		game.forest.build_sanctuary()
		game.trials_enabled = true
		game._start_debug_visit(index + game.DebugStart.COURAGE)
		if index == 3:
			assert(not game.encounter and game.env.x < game.Sim.GUARDIAN_ENTRY)
			game.pause()
			game._physics_process(0)
			assert(game.journey_ticks == 0)
			game.pause()
		elif index < 5:
			assert(game.encounter.stage == [1, 2, 3, -1, 4][index])
		elif index == 5:
			assert(game.encounter == game.forest.guardian)
		else:
			assert(game.encounter == game.forest.discovery)
			game._physics_process(0)
			assert(game.env.steps == 0 and game.journey_ticks == 1)
			if index >= 7:
				game.encounter.dialogue.transition.custom_step(1)
				assert(game.chapter_done and game.dialog_name == "ChapterResult")
				assert(game.ending_requested == (index == 8))
				if index == 8:
					# Explicitly exercise playback despite the headless bypass.
					for skip in [false, true]:
						game._dismiss(false)
						game._begin_ending(game.forest.discovery)
						var player: Control = game.story
						if skip:
							player.skip.pressed.emit()
						else:
							for i in 3:
								assert(player.index == i and player.current != null)
								if i == 2:
									player.elapsed = 5.5
									player._process(0)
									assert(player.title.modulate.a == 1)
								player.elapsed = [5.0, 6.0, 7.0][i]
								player._process(0)
						game._physics_process(0)
						for frame in 5:
							player._process(0.1)
						assert(not game.story and game.dialog_name == "ChapterResult")
						assert(game.env.steps == 0 and game.journey_ticks == 1)
				assert(not game.settings.has_section_key("game", "chapter_1_complete"))
				assert(not game.settings.has_section_key("game", "relic_forest_heart"))
		game.menu()
		await process_frame

func check_debug_checkpoints(game: Node) -> void:
	game.menu()
	for i in 3:
		if i > 0:
			game.pause()
		var host: Control = game.modal if i > 0 else game.hud
		for button: Button in host.find_children("*", "Button", true, false):
			if button.text == "Debug Tools" or button.accessibility_name == game.tr("Debug Tools"):
				button.pressed.emit()
				break
		assert(game.dialog_name == "Debug Tools")
		var choices: Array[Node] = game.modal.find_children("*", "Button", true, false)
		choices[10 + i].pressed.emit()
		var checkpoints: Node = game.forest.checkpoints
		var shrine: Node2D = checkpoints.shrines[i]
		assert(game.debug_run and game.running and game.intro_done and not game.encounter)
		assert(game.env.steps == 0 and game.deaths == 0 and game.env.total == 0)
		assert(game.env.grounded and game.env.vx == 0 and game.env.vy == 0)
		assert(game.forest.hero.position == shrine.position - Vector2(60, 0))
		assert(checkpoints.reached == i and not shrine.active and game.visits_finished == i + 2)
		if i > 0:
			assert(checkpoints.spawn == checkpoints.shrines[i - 1].position)
			assert(checkpoints.shrines[i - 1].active)
		# Headless runs omit story actors. Opt in only for this fixture.
		game.forest.build_guardian()
		game.trials_enabled = true
		Input.action_press("move_right")
		for tick in 30:
			game._physics_process(0)
			if game.encounter:
				break
		Input.action_release("move_right")
		assert(shrine.active and checkpoints.spawn == shrine.position)
		assert(not game.encounter)
		game.banner_active.free()
		if i == 2:
			game.env.x = game.Sim.FAREWELL
		game._physics_process(0)
		assert(game.encounter.stage == i + 2 and game.env.total < 10)
		var visit: Node = game.encounter
		visit.skip()
		visit.dialogue.transition.custom_step(1)
		visit.sequence.custom_step(2)
		game.env.reason = "Fall"
		game._respawn()
		assert(game.deaths == 1 and game.forest.hero.position == shrine.position)
	var altar := preload("res://scripts/relic_discovery.gd").new()
	game.forest.discovery = altar
	altar.position = TerrainRenderer.altar_anchor(game.env)
	game.forest.add_child(altar)
	game.env.x = game.Sim.GUARDIAN_ENTRY
	game._physics_process(0)
	var guardian: Node = game.encounter
	guardian.skip()
	guardian.dialogue.transition.custom_step(1)
	guardian.sequence.custom_step(1)
	game.env.x = game.Sim.CLEARING
	game._physics_process(0)
	altar.skip()
	altar.dialogue.transition.custom_step(1)
	assert(game.chapter_done and game.dialog_name == "ChapterResult" and altar.registered)
	assert(not game.settings.has_section_key("game", "relic_forest_heart"))
	assert(not game.settings.has_section_key("game", "chapter_1_complete"))
	game.menu()
	assert(not game.debug_run)
	print("Debug checkpoint checks passed")
