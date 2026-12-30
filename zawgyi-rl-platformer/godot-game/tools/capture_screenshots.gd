extends SceneTree
## Automated screenshot sweep for Chapter I (dev tool, excluded from exports).
## Boots the real game through loading -> menu, drives it via the public
## play()/debug-jump entry points plus Input actions, saves viewport PNGs
## (max width 1920) into ../screenshots/, then restores user://settings.cfg.
##
## Run (windowed; loading screen goes fullscreen briefly):
##   godot --path godot-game --resolution 1920x1080 \
##     --script res://tools/capture_screenshots.gd
##   godot --path godot-game --resolution 1920x1080 \
##     --script res://tools/capture_screenshots.gd -- --group=gameplay,watch
## Groups: menu, gameplay, events, watch, variants (default: all).
## NOTE: temporarily replaces the window content while running.

const SETTINGS_PATH := "user://settings.cfg"
const DEBUG_COURAGE := 3
const DEBUG_TRUST := 4
const DEBUG_DETERMINATION := 5
const DEBUG_TAY := 7
const DEBUG_GUARDIAN := 8
const DEBUG_RELIC := 9
const DEBUG_RESULT := 10

var m = null # Himavanta (main.gd) instance, untyped for dynamic access
var out_dir := ""
var groups: Array = []
var _backup := PackedByteArray()
var _had_settings := false

# ---------------------------------------------------------------- boot/misc

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	groups = ["menu", "gameplay", "events", "watch", "variants"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--group="):
			groups = a.trim_prefix("--group=").split(",")
	out_dir = ProjectSettings.globalize_path("res://../screenshots")
	if FileAccess.file_exists(SETTINGS_PATH):
		_had_settings = true
		_backup = FileAccess.get_file_as_bytes(SETTINGS_PATH)
	# Main sweep in English (restored at exit); Burmese shots are explicit.
	var cfg := ConfigFile.new()
	if _had_settings:
		cfg.load(SETTINGS_PATH)
	cfg.set_value("game", "language", "en")
	cfg.save(SETTINGS_PATH)
	create_timer(900.0).timeout.connect(func() -> void: quit(3)) # watchdog
	await _boot()
	if m == null:
		printerr("CAPTURE FAIL: main scene never appeared")
		await _finish()
		return
	if "menu" in groups:
		await _group_menu()
	if "gameplay" in groups:
		await _group_gameplay()
	if "events" in groups:
		await _group_events()
	if "watch" in groups:
		await _group_watch()
	if "variants" in groups:
		await _group_variants()
	await _finish()

func _finish() -> void:
	# Restore the player's real settings file untouched.
	if _had_settings:
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if f:
			f.store_buffer(_backup)
			f.close()
	elif FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	TranslationServer.set_locale("en")
	print("CAPTURE DONE")
	await create_timer(0.2).timeout
	quit()

func _boot() -> void:
	var inst = load("res://scenes/loading.tscn").instantiate()
	root.add_child(inst)
	root.grab_focus()
	if "menu" in groups or "loading" in groups:
		for i in 3:
			await process_frame
		await _snap("01_loading_screen")
	var t := 0.0
	while t < 30.0:
		if current_scene != null and current_scene.name == "Himavanta":
			m = current_scene
			break
		await create_timer(0.1).timeout
		t += 0.1
	if m == null:
		return
	# Leave the fullscreen loading mode for the remaining captures.
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.grab_focus()
	await _wait(1.2)

func _fix_focus() -> void:
	if m != null and m.get("suspended") == true:
		m.set("suspended", false)
	root.grab_focus()

func _wait(s: float) -> void:
	await create_timer(s).timeout
	_fix_focus()

func _poll(cond: Callable, timeout: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(timeout * 1000.0):
		if cond.call():
			return true
		await process_frame
	return cond.call()

func _snap(name: String) -> void:
	_fix_focus()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("CAPTURE FAIL: empty image for ", name)
		return
	if img.get_width() > 1920:
		img.resize(1920, int(1920.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	var path := out_dir.path_join(name + ".png")
	var err := img.save_png(path)
	print("SNAP ", name, " err=", err, " ", img.get_width(), "x", img.get_height())

# ---------------------------------------------------------------- game drive

func _release_all() -> void:
	if m != null and m.get("controls") != null:
		m.controls.clear()

func _place(x: float, plat: int) -> void:
	_release_all()
	var env = m.env
	env.x = x
	env.y = env.surface(plat)
	env.vx = 0.0
	env.vy = 0.0
	env.grounded = true
	m.forest.call("_fog_reset")
	m.forest.render(env)
	await _wait(0.5)

func _dialogue_ready() -> bool:
	if m == null or m.get("encounter") == null:
		return false
	var d = m.encounter.get("dialogue")
	if d == null or d.get("active") != true:
		return false
	return d.body.visible_characters == -1

func _capture_dialogue(name: String, timeout := 25.0) -> bool:
	var ok := await _poll(func() -> bool: return _dialogue_ready(), timeout)
	await _wait(0.25)
	await _snap(name)
	return ok

func _skip_encounter() -> void:
	if m.get("encounter") != null and m.encounter.has_method("skip"):
		m.encounter.skip()
	await _poll(func() -> bool: return m.get("encounter") == null, 8.0)
	await _wait(0.3)

func _wait_banner_gone() -> void:
	await _poll(func() -> bool: return m.get("banner_active") == null, 8.0)
	await _wait(0.3)

func _jump_capture(name: String, takeoff_x: float) -> void:
	Input.action_press("move_right")
	await _poll(func() -> bool: return m.env.x >= takeoff_x or not m.env.grounded, 10.0)
	Input.action_press("leap")
	await _poll(func() -> bool: return not m.env.grounded, 2.0)
	Input.action_release("leap")
	await _wait(0.14)
	await _snap(name)
	_release_all()

# ---------------------------------------------------------------- groups

func _group_menu() -> void:
	await _wait(0.6)
	await _snap("02_menu_main")
	m._settings()
	await _wait(0.8)
	await _snap("03_menu_settings")
	m._back() # Settings (no forest) -> menu() rebuilt
	await _wait(1.0)
	m._menu_play(false) # opening story
	for i in 4:
		await _poll(func() -> bool:
			return m.get("story") != null and m.story.get("index") >= i, 40.0)
		await _wait(2.2)
		await _snap("04_opening_story_0%d" % (i + 1))
	await _poll(func() -> bool: return m.get("intro") != null and m.get("intro_done") == false, 40.0)
	await _wait(1.0)
	await _snap("05_chapter_intro_title")
	await _wait(1.7)
	await _snap("06_chapter_intro_walkin")
	await _capture_dialogue("07_tay_dialogue_opening")
	await _skip_encounter()
	await _wait(0.6)
	await _snap("08_gameplay_entrance_after_tay")

func _group_gameplay() -> void:
	m.play(false, DEBUG_COURAGE) # starts at x=1357; Tay visit 1 auto-triggers
	await _capture_dialogue("10_tay_courage_dialogue")
	await _skip_encounter()
	await _wait(0.5)
	await _snap("11_trial_banner_courage_intro")
	await _wait_banner_gone()
	m.set("visits_finished", 5) # no more Tay interruptions for free shots
	await _place(1220.0, 2)
	await _snap("12_courage_entrance_arch")
	await _place(1500.0, 2)
	await _jump_capture("13_courage_gap_jump", 1622.0)
	await _place(1840.0, 3)
	await _snap("14_courage_thorn_small")
	await _place(2210.0, 4)
	await _poll(func() -> bool:
		var e = m.env.hazards.enemies[0]
		return e.state >= 2 or absf(e.at.x - m.env.x) < 170.0, 8.0)
	await _snap("15_courage_spirit_alert")
	m.controls.attack_pending = true
	await _poll(func() -> bool: return m.env.hazards.bolt.shots.size() > 0, 2.0)
	await _wait(0.08)
	await _snap("16_combat_bolt_cast")
	_release_all()
	# Fall-death cinematic: walk off P02's east lip.
	await _place(1010.0, 1)
	Input.action_press("move_right")
	await _poll(func() -> bool: return m.env.reason == "Fall", 10.0)
	_release_all()
	await _wait(0.32)
	await _snap("17_fall_death")
	await _poll(func() -> bool: return m.env.reason == "", 10.0)
	m.set("visits_finished", 5)
	await _wait(0.4)
	# Shrine 1 activation banner.
	await _place(3280.0, 6)
	await _poll(func() -> bool: return m.get("banner_active") != null, 6.0)
	await _wait(0.5)
	await _snap("18_shrine_courage_activation")
	await _wait_banner_gone()
	# Naga alert on P07.
	await _place(3435.0, 6)
	await _poll(func() -> bool:
		var e2 = m.env.hazards.enemies[1]
		return e2.state >= 2 or absf(e2.at.x - m.env.x) < 150.0, 8.0)
	await _snap("19_trust_naga_alert")
	# Fragile ledge: walk on, capture WARNING cracks, retreat, capture COLLAPSING.
	await _place(3940.0, 7)
	Input.action_press("move_right")
	await _poll(func() -> bool:
		var slab = m.env.hazards.fragile.get(7)
		return slab != null and slab.phase == 1 and slab.age > 18, 10.0)
	await _snap("20_trust_fragile_warning")
	Input.action_release("move_right")
	Input.action_press("move_left")
	await _poll(func() -> bool:
		var slab2 = m.env.hazards.fragile.get(7)
		return slab2 != null and slab2.phase == 2, 4.0)
	_release_all()
	await _wait(0.1)
	await _snap("21_trust_fragile_collapsing")
	await _wait(0.6)
	# Boulder warning on P12.
	await _place(5880.0, 11)
	Input.action_press("move_right")
	await _poll(func() -> bool:
		var r = m.env.hazards.rocks[0]
		return r.phase == 1 and r.age > 34, 10.0)
	await _snap("22_trust_boulder_warning")
	_release_all()
	# Determination Naga on narrow P13.
	await _place(6245.0, 12)
	await _poll(func() -> bool:
		var e4 = m.env.hazards.enemies[5]
		return e4.state >= 2 or absf(e4.at.x - m.env.x) < 140.0, 8.0)
	await _snap("23_determination_naga")
	# Boulder + Spirit combo on P14.
	await _place(6545.0, 13)
	Input.action_press("move_right")
	await _poll(func() -> bool:
		var r2 = m.env.hazards.rocks[1]
		return r2.phase == 1 and r2.age > 22, 10.0)
	await _snap("24_determination_boulder_spirit")
	_release_all()
	# Wide thorn on P16, then the quiet clearing on P17.
	await _place(7455.0, 15)
	await _snap("25_determination_thorn_wide")
	await _place(8400.0, 16)
	await _snap("26_heart_of_forest_clearing")

func _group_events() -> void:
	m.play(false, DEBUG_TRUST)
	await _capture_dialogue("27_tay_trust_dialogue")
	await _skip_encounter()
	m.play(false, DEBUG_DETERMINATION)
	await _capture_dialogue("28_tay_determination_dialogue")
	await _skip_encounter()
	m.play(false, DEBUG_TAY)
	await _capture_dialogue("29_tay_farewell_dialogue")
	await _skip_encounter()
	# Stone Guardian.
	m.play(false, DEBUG_GUARDIAN)
	await _poll(func() -> bool:
		return m.forest.guardian != null and m.forest.guardian.get("state") == 1, 15.0)
	await _wait(0.45)
	await _snap("30_guardian_awakening")
	await _capture_dialogue("31_guardian_dialogue")
	await _skip_encounter()
	# Relic discovery ceremony -> panel -> wisdom -> ending -> result.
	m.play(false, DEBUG_RELIC)
	await _poll(func() -> bool: return m.get("encounter") != null, 15.0)
	await _wait(3.4)
	await _snap("32_relic_seals_illuminating")
	await _wait(3.0)
	await _snap("33_relic_heart_rise")
	await _poll(func() -> bool:
		return m.get("encounter") != null and m.encounter.get("awaiting_continue") == true, 25.0)
	await _wait(0.4)
	await _snap("34_relic_acquired_panel")
	m._continue_relic()
	await _capture_dialogue("35_tay_wisdom_dialogue")
	if m.get("encounter") != null and m.encounter.has_method("skip"):
		m.encounter.skip()
	await _poll(func() -> bool: return m.get("story") != null and m.story.get("index") >= 1, 20.0)
	await _wait(2.0)
	await _snap("36_ending_cinematic_departure")
	await _poll(func() -> bool: return m.get("story") != null and m.story.get("index") >= 2, 20.0)
	await _wait(5.0)
	await _snap("37_ending_sacred_river_title")
	await _poll(func() -> bool: return m.get("dialog_name") == "ChapterResult", 25.0)
	await _wait(0.6)
	await _snap("38_chapter_result_panel")
	# Debug-variant result panel (extra "Debug run statistics" line).
	m.play(false, DEBUG_RESULT)
	await _poll(func() -> bool: return m.get("dialog_name") == "ChapterResult", 20.0)
	await _wait(0.6)
	await _snap("39_chapter_result_debug_panel")

func _group_watch() -> void:
	m.play(true)
	await _wait(1.2)
	await _snap("40_watch_dock_idle")
	m._policies()
	await _wait(0.8)
	await _snap("41_watch_policy_picker")
	m._back()
	await _wait(0.6)
	m.pause() # Start the policy run
	await _wait(1.4)
	await _snap("42_watch_running")
	m.show_tab("Decision")
	await _wait(0.6)
	await _snap("43_watch_inspector_decision")
	m.show_tab("History")
	await _wait(0.6)
	await _snap("44_watch_inspector_history")
	m.show_tab("Details")
	await _wait(0.6)
	await _snap("45_watch_inspector_details")
	m.show_tab("")
	m.pause() # Pause menu while running
	await _wait(0.7)
	await _snap("46_watch_pause_menu")
	m._back() # Back from Paused (started) resumes
	await _wait(0.4)
	m._cycle()
	m._cycle() # 1x -> 4x so the episode finishes quickly
	await _poll(func() -> bool: return m.get("dialog_name") == "Result", 45.0)
	await _wait(0.6)
	await _snap("47_watch_result_dialog")

func _group_variants() -> void:
	# Human pause menu, settings-in-pause, debug tools.
	m.play(false, DEBUG_COURAGE)
	await _skip_encounter()
	await _wait_banner_gone()
	m.set("visits_finished", 5)
	await _place(800.0, 1)
	m.pause()
	await _wait(0.7)
	await _snap("50_human_pause_menu")
	m._settings()
	await _wait(0.7)
	await _snap("51_human_settings_dialog")
	m._back() # -> pause menu again
	await _wait(0.5)
	m._debug_menu()
	await _wait(0.7)
	await _snap("52_debug_tools_menu")
	m._back() # -> pause menu
	await _wait(0.5)
	m.pause() # resume
	# Touch controls overlay.
	m.settings.set_value("game", "touch", true)
	m._touch()
	await _wait(0.7)
	await _snap("53_touch_controls")
	m.settings.set_value("game", "touch", false)
	m._touch()
	# Reduced motion.
	m.settings.set_value("game", "reduced", true)
	m.play(false, DEBUG_COURAGE)
	await _capture_dialogue("54_reduced_motion_dialogue")
	await _skip_encounter()
	await _wait_banner_gone()
	m.set("visits_finished", 5)
	await _place(1220.0, 2)
	await _snap("55_reduced_motion_gameplay")
	m.settings.set_value("game", "reduced", false)
	# Burmese locale (last: changes every later label).
	TranslationServer.set_locale("my")
	m.menu()
	await _wait(1.2)
	await _snap("56_menu_burmese")
	m.play(false, DEBUG_COURAGE)
	await _capture_dialogue("57_tay_dialogue_burmese")
	await _skip_encounter()
	await _wait_banner_gone()
	m.set("visits_finished", 5)
	await _place(800.0, 1)
	await _snap("58_gameplay_hud_burmese")
	TranslationServer.set_locale("en")
