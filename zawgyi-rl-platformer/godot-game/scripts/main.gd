extends Node2D

signal relic_discovery_finished(id: String)

const RelicUI = preload("res://scripts/relic_acquisition.gd")
var deaths := 0
var chapter_done := false
var ending_requested := false
enum DebugStart { SHRINE_1, SHRINE_2, SHRINE_3, COURAGE, TRUST, DETERMINATION, SANCTUARY, TAY, GUARDIAN, RELIC, RESULT, ENDING }
var debug_run := false
var preview_start := ""
var journey_ticks := 0
const Discovery = preload("res://scripts/relic_discovery.gd")
const Sim = preload("res://scripts/environment.gd")
const Forest = preload("res://scenes/forest.tscn")
const Policy = preload("res://scripts/policy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const TITLE := "Zawgyi: Quest for the Philosopher's Stone"
const Fantasy = preload("res://scripts/fantasy.gd")
const TouchPad = preload("res://scripts/touch_pad.gd")
const Menu = preload("res://scripts/menu.gd")
const FONT = Fantasy.FONT
const LEVEL_CONTENT_OFFSET := Vector2(20, 20) - Fantasy.SAFE_MARGIN
const ChapterIntro = preload("res://scripts/chapter_intro.gd")
var story: Control
const Tay = preload("res://scripts/tay_encounter.gd")
const TrialBanner = preload("res://scripts/trial_banner.gd")
var visits_finished := 0
var trials_enabled := false
var banner_active: TrialBanner
var encounter: Node
var dialogue_touches := {}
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
var notice: Guide
var slider_preview: AudioStreamPlayer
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
const FOREST_AUDIO := ["BoltCast", "BoltImpact", "EnemyDefeat", "Pickup", "VictorySparkle", "VictoryFanfare", "Jump", "Land", "Footstep", "Skid", "Fall", "Timeout", "FallingWhistle", "GapCleared", "EpisodeStart", "WaterfallLoop", "BirdsLoop", "StoneHumLoop"]
var intro: ChapterIntro
var intro_done := true
var intro_skip_requested := false
enum Device { KEYS, PAD, TOUCH }
var hint_device := -1
var hint_pad := -1
const Guide = preload("res://scripts/field_guide.gd")
const Atmosphere = preload("res://scripts/forest_atmosphere.gd")
const MENU_TRACK = preload("res://assets/audio/zawgyi_himavanta_background_loop.mp3")
const SCORE := [
	preload("res://assets/audio/music/music-forest-entrance.ogg"),
	preload("res://assets/audio/music/music-trial-courage.mp3"),
	preload("res://assets/audio/music/music-trial-trust.mp3"),
	preload("res://assets/audio/music/music-trial-determination.mp3"),
	preload("res://assets/audio/music/music-sacred-sanctuary.mp3"),
]
var mix := preload("res://scripts/audio_mix.gd").new()
# Seconds below -48 dB at the end of each score asset.
const SCORE_TAIL := [0.0, 2.25, 1.08, 2.75, 1.87]
var section_index := -1
var chime_tween: Tween

var _input_hold := false
var _hold_index := -1
var _hold_key := -1
var rotate_hint: Control
var rotate_icon: Control
var rotate_motion: Tween


func _ready() -> void:
	preload("res://scripts/locales.gd").install()
	get_tree().quit_on_go_back = false
	settings.load(settings_path)
	TranslationServer.set_locale(settings.get_value("game", "language", "en"))
	_sync_web_loading_preferences()
	add_child(mix)
	if DisplayServer.get_name() != "headless":
		mix.setup($Music)
	else:
		mix.set_process(false)
	$Music.stream.loop = true
	menu()


func _save(key: String, value: Variant) -> void:
	settings.set_value("game", key, value)
	if settings.save(settings_path) != OK:
		push_warning("Cannot save settings")
	if key == "language" or key == "reduced":
		_sync_web_loading_preferences()


func _sync_web_loading_preferences() -> void:
	if not OS.has_feature("web"):
		return
	var browser := JavaScriptBridge.get_interface("window")
	if browser and browser.zawgyiDisplayPreferences != null:
		browser.zawgyiDisplayPreferences(TranslationServer.get_locale(), bool(settings.get_value("game", "reduced", false)))


func _audio() -> void:
	if suspended and is_instance_valid(slider_preview):
		slider_preview.stop()
	if chime_tween and chime_tween.is_valid():
		if suspended:
			chime_tween.pause()
		else:
			chime_tween.play()
	if is_instance_valid(intro):
		intro.process_mode = PROCESS_MODE_DISABLED if suspended else PROCESS_MODE_INHERIT
	if modal and dialog_name in ["Relic", "ChapterResult"]:
		modal.process_mode = PROCESS_MODE_DISABLED if suspended else PROCESS_MODE_INHERIT
	if is_instance_valid(banner_active):
		banner_active.visible = not modal
		banner_active.process_mode = PROCESS_MODE_DISABLED if suspended or modal else PROCESS_MODE_INHERIT
	mix.configure(settings, suspended, forest != null and not running and not story and not env.is_terminal())
	if story:
		story.process_mode = PROCESS_MODE_DISABLED if suspended else PROCESS_MODE_INHERIT
	if encounter:
		encounter.dialogue.cue.stream_paused = suspended
		encounter.dialogue.vocal.stream_paused = suspended
		encounter.dialogue.process_mode = PROCESS_MODE_DISABLED if suspended else PROCESS_MODE_INHERIT
	if encounter is Discovery:
		encounter.hum.stream_paused = suspended
		encounter.cue.stream_paused = suspended
	if not forest and is_instance_valid(music):
		var on: bool = settings.get_value("game", "music", true)
		music.set_symbol("Music" if on else "Muted")
		music.tooltip_text = tr("Music") + " · " + tr("Yes" if on else "No")
		music.accessibility_name = music.tooltip_text
	if forest:
		for name_id in FOREST_AUDIO:
			forest.get_node(name_id).stream_paused = mix.paused
		forest.process_mode = (
			PROCESS_MODE_DISABLED
			if suspended or (not running and not env.is_terminal())
			else PROCESS_MODE_INHERIT
		)


func _clear_screen() -> void:
	mix.clear_events()
	section_index = -1
	debug_run = false
	_cancel_intro()
	if web_reader:
		web_reader.onloadend = null
		web_reader = null
	if web_input:
		web_input.onchange = null
		web_input = null
	running = false
	_clear_inputs()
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
	screen.effects_tier = _effects_tier()
	screen.reduced = settings.get_value("game", "reduced", false)
	$UI.add_child(screen)
	hud = Control.new()
	# The HUD root spans the screen but must never consume taps itself,
	# or buttons beneath it (Pause) starve. Children keep STOP.
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(screen.safe, hud, Control.PRESET_FULL_RECT)
	screen.safe.resized.connect(_resize_modal)
	if rotate_motion:
		rotate_motion.kill()
		rotate_motion = null
	rotate_hint = null
	rotate_icon = null
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		_make_rotate_hint()
	modal = null
	dialog_name = ""
	tab = ""
	toggle = null
	level_group = null
	level_backdrop_node = null
	level_divider = null
	level_emblem_node = null
	tabs.clear()
	collapsed = false
	screen.appear(screen, 0.0, 0.28)


func _make_rotate_hint() -> void:
	var dim := ColorRect.new()
	dim.name = "RotateHint"
	dim.color = Color("0c211bf2")
	dim.z_index = 100
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(screen, dim, Control.PRESET_FULL_RECT)
	rotate_hint = dim

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)
	var column := screen.stack(center, false, 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_slot := CenterContainer.new()
	icon_slot.custom_minimum_size.y = 76
	icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon_slot)
	rotate_icon = Control.new()
	rotate_icon.custom_minimum_size = Vector2(64, 64)
	rotate_icon.pivot_offset = Vector2(32, 32)
	rotate_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_slot.add_child(rotate_icon)
	var icon := rotate_icon
	icon.draw.connect(func() -> void:
		icon.draw_rect(Rect2(23, 14, 18, 36), Fantasy.IVORY, false, 2.0)
		icon.draw_line(Vector2(29, 45), Vector2(35, 45), Fantasy.IVORY, 1.5, true)
		icon.draw_arc(Vector2(32, 32), 29, PI, TAU - 0.22, 32, Fantasy.GOLD, 2.0, true)
		icon.draw_polyline(PackedVector2Array([
			Vector2(55, 21), Vector2(60, 26), Vector2(63, 19),
		]), Fantasy.GOLD, 2.0, true)
	)
	screen.label(column, "Rotate your device", 25, Fantasy.GOLD, true)
	screen.label(column, "Please rotate your device to landscape to play.", 17, Fantasy.IVORY, true)
	var fit := func() -> void:
		center.position = screen.safe.position
		center.size = screen.safe.size
		column.custom_minimum_size.x = minf(400, screen.safe.size.x)
		_update_rotate_hint()
	screen.safe.item_rect_changed.connect(fit)
	fit.call()


func _update_rotate_hint() -> void:
	if not is_instance_valid(rotate_hint):
		return
	var viewport_size := get_viewport_rect().size
	rotate_hint.visible = viewport_size.y > viewport_size.x
	if rotate_motion:
		rotate_motion.kill()
		rotate_motion = null
	rotate_icon.rotation = 0
	if rotate_hint.visible and not screen.reduced:
		rotate_motion = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		rotate_motion.tween_property(rotate_icon, "rotation", PI / 2.0, 0.55).set_delay(0.45)
		rotate_motion.tween_property(rotate_icon, "rotation", 0.0, 0.55).set_delay(0.7)


func _group(preset: Control.LayoutPreset, horizontal := true, gap := Fantasy.GAP) -> BoxContainer:
	var group := screen.stack(hud, horizontal, gap)
	screen.pin(hud, group, preset)
	return group


func menu() -> void:
	_clear_screen()
	mix.track(MENU_TRACK, -12)
	watching = false
	catalog = Catalog.new()
	policy = Policy.new()
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var landing := Menu.new()
	landing.build(screen, hud, _menu_play, _music, language, _language_name(), _settings)
	music = landing.music
	if OS.is_debug_build():
		screen.button(_group(Control.PRESET_TOP_LEFT), "Debug Tools", _debug_menu)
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


# Explicit preview only. Existing story debug starts and AI always win.
func _expanded_start() -> String:
	if OS.is_debug_build():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--expanded="):
				return arg.trim_prefix("--expanded=").to_upper()
	return ""


func _menu_play(ai: bool) -> void:
	# Temporarily ignore opening_seen on every human menu launch.
	if ai or _expanded_start() != "" or DisplayServer.get_name() == "headless":
		play(ai)
	else:
		_show_story()


func _show_story() -> void:
	_clear_screen()
	mix.track(SCORE[0], -9)
	story = load("res://scripts/story_player.gd").new()
	story.start(screen, load("res://scripts/opening_story.gd").SHOTS, 1.0)
	if screen.reduced:
		story.closing.connect(_restore_music.bind(true))
	story.finished.connect(_story_finished, CONNECT_ONE_SHOT)
	_dip_music()


func _story_finished() -> void:
	_save("opening_seen", true)
	play(false)
	story.reveal($UI)
	story = null
	_input_hold = not _inputs_released()


func _debug_menu() -> void:
	if not OS.is_debug_build() or watching or encounter or story or (forest and dialog_name != "Paused"):
		return
	var body := _dialog("Debug Tools", 464, Color("082820fa"))
	screen.label(body, "Campaign progress will not be saved.", 14, Fantasy.MUTED, true)
	screen.label(body, "Jump to Section", 16, Fantasy.GOLD)
	var titles := ["Trial of Courage", "Trial of Trust", "Trial of Determination", "Sacred Sanctuary"]
	var notes := ["Early forest challenges.", "Unstable platforms and enemies.", "Final platforming challenges.", "Guardian encounter and relic discovery."]
	for i in titles.size():
		var item := screen.button(body, "", play.bind(false, i + DebugStart.COURAGE))
		item.accessibility_name = tr(titles[i])
		var row := screen.stack(item, true, 10)
		screen.pin(item, row, Control.PRESET_FULL_RECT)
		row.offset_left = 12
		row.offset_right = -12
		row.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/icons/%s.svg" % ["Jump", "Start", "History", "Show"][i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.x = 18
		row.add_child(icon)
		var copy := screen.stack(row, false, 0)
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		screen.label(copy, titles[i], 15, Fantasy.IVORY, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		screen.label(copy, notes[i], 13, Fantasy.MUTED, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		screen.label(row, "›", 18, Fantasy.GOLD)
		row.minimum_size_changed.connect(func() -> void: item.custom_minimum_size.y = maxf(48, row.get_combined_minimum_size().y + 6))
		if i == 0:
			item.grab_focus()
	screen.label(body, "Test Specific Events", 16, Fantasy.GOLD)
	var grid := GridContainer.new()
	body.add_child(grid)
	var events := ["Tay Yi Dialogue", "Guardian Encounter", "Relic Discovery", "Chapter Completion", "Replay Ending Cinematic"]
	for i in events.size():
		var event := screen.button(grid, events[i], play.bind(false, i + DebugStart.TAY))
		event.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		event.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.resized.connect(func() -> void: grid.columns = 2 if grid.size.x >= 360 else 1)
	var jumps := screen.stack(body, true, 6)
	screen.label(jumps, "Checkpoints", 14, Fantasy.MUTED)
	for i in 3:
		screen.button(jumps, ["I", "II", "III"][i], play.bind(false, i))
	screen.label(body, "Expanded terrain", 16, Fantasy.GOLD)
	var routes := GridContainer.new()
	routes.columns = 3
	body.add_child(routes)
	for id: String in ["A1", "C9", "T12", "D22", "D29", "J37"]:
		var route := screen.button(routes, id, play.bind(false, -1, id))
		route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.button(footer, "Back to Pause Menu" if forest else "Main Menu", _back)


func play(ai: bool, checkpoint := -1, route := "") -> void:
	if checkpoint != -1 and (not OS.is_debug_build() or ai or checkpoint < 0 or checkpoint > DebugStart.ENDING):
		return
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_clear_screen()
	watching = ai
	debug_run = checkpoint >= 0
	journey_ticks = 0
	deaths = 0
	chapter_done = false
	ending_requested = checkpoint == DebugStart.ENDING
	env = Sim.new() if ai else Sim.new(Sim.STORY, Sim.HUMAN_V2)
	preview_start = ""
	if OS.is_debug_build() and not ai and checkpoint == -1:
		preview_start = route if route != "" else _expanded_start()
	if preview_start != "":
		env = Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)
		debug_run = true
	forest = Forest.instantiate()
	forest.layout = env
	add_child(forest)
	if ai:
		mix.track(MENU_TRACK, -12)
		_spectator()
	else:
		var backdrop := screen.level_backdrop(hud)
		level_backdrop_node = backdrop
		var banner := _group(Control.PRESET_TOP_LEFT, true, 12)
		banner.position = LEVEL_CONTENT_OFFSET
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_group = banner
		level_emblem_node = screen.level_emblem(banner)
		var level_col := screen.stack(banner, false, 3)
		level_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var level_kicker := screen.hud_text(level_col, "LEVEL 01", 11, Fantasy.GOLD_ANTIQUE, true, HORIZONTAL_ALIGNMENT_LEFT)
		var level_name := screen.hud_text(level_col, "Himavanta Forest", 16, Fantasy.IVORY_WARM, true, HORIZONTAL_ALIGNMENT_LEFT)
		level_name.add_theme_constant_override("line_spacing", 4 if TranslationServer.get_locale().begins_with("my") else 2)
		for item: Label in [level_kicker, level_name]:
			item.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.size_flags_horizontal = Control.SIZE_FILL
		level_divider = screen.ornamental_divider(level_col, 150)
		var safe := screen.safe
		var layout_backdrop := func() -> void:
			# Keep the HUD's visibility and fade while placing the texture at the viewport origin.
			backdrop.position = -safe.position
			backdrop.size = safe.position + LEVEL_CONTENT_OFFSET + banner.get_combined_minimum_size() + Vector2(96, 56)
		safe.item_rect_changed.connect(layout_backdrop)
		banner.minimum_size_changed.connect(layout_backdrop)
		layout_backdrop.call()
		var journey_width := clampf(hud.size.x * 0.22 if hud.size.x > 0 else 208.0, 168.0, 248.0)
		var track := _group(Control.PRESET_CENTER_TOP, false, 4)
		_progress(track, journey_width, true)
		var owner_hud := hud
		var emblem := level_emblem_node
		var fit_hud := func() -> void:
			var clearance := (owner_hud.size.x - track.size.x) * 0.5 - LEVEL_CONTENT_OFFSET.x
			level_col.visible = clearance >= level_col.get_combined_minimum_size().x + emblem.size.x + 24
		hud.resized.connect(fit_hud)
		track.resized.connect(fit_hud)
		fit_hud.call()
		_begin_level_enter()
		var tools := _group(Control.PRESET_TOP_RIGHT)
		if debug_run:
			screen.label(tools, "DEBUG", 15, Fantasy.GOLD)
		toggle = screen.button(tools, "", pause, "Pause")
		notice = Guide.new()
		notice.setup(screen, hud, track)
		_touch()
		_reset_episode(true, checkpoint)


func _progress(row: Control, width: float, vertical := false) -> void:
	if vertical:
		var caption := screen.hud_text(row, "JOURNEY PROGRESS", 11, Fantasy.GOLD_ANTIQUE, true)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.size_flags_horizontal = Control.SIZE_FILL
	meter = screen.journey_track(row, width)
	journey = meter
	if vertical:
		percent = screen.hud_text(row, "", 15, Fantasy.IVORY_WARM, true)
		percent.add_theme_constant_override("outline_size", 3)
		percent.custom_minimum_size = Vector2(width, 21)
		percent.size_flags_horizontal = Control.SIZE_FILL
	else:
		percent = screen.label(row, "", 15, Fantasy.IVORY_WARM)
		percent.custom_minimum_size.x = 48
	percent.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _begin_level_enter() -> void:
	if not is_instance_valid(level_group):
		return
	if level_enter_tween and level_enter_tween.is_valid():
		level_enter_tween.kill()
	level_group.position.x = LEVEL_CONTENT_OFFSET.x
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
	if is_instance_valid(notice):
		notice.device = -1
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
	# Full-screen overlay added after the toolbar: keep it click-through so
	# Pause stays reachable. Movement is tracked via _input instead.
	pads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.pin(hud, pads, Control.PRESET_FULL_RECT)
	var left := HBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hud already sits inside screen.safe; bottom/edge margins come from there.
	screen.pin(pads, left, Control.PRESET_BOTTOM_LEFT)
	var touch_pads: Array[TouchPad] = []
	for key: String in ["move_left", "move_right", "attack", "leap"]:
		if key == "attack" and not env.hazards:
			continue
		var pad := TouchPad.new()
		var diameter := 126.0 if key == "leap" else 102.0
		pad.setup(key, diameter, diameter + 12.0)
		pad.reduced_motion = screen.reduced
		if key == "attack":
			screen.pin(pads, pad, Control.PRESET_BOTTOM_RIGHT)
			pad.visible = env.hazards.bolt.unlocked
			pad.cooldown = float(env.hazards.bolt.cooldown) / env.hazards.bolt.COOLDOWN
		elif key == "leap":
			pad.breathe_on = not screen.reduced
			screen.pin(pads, pad, Control.PRESET_BOTTOM_RIGHT)
			pad.start_breathe()
		else:
			left.add_child(pad)
		controls.regions[key] = pad
		touch_pads.append(pad)
	var arrange := func() -> void:
		var scale := clampf(pads.size.y / 540.0, 1.0, 1.35)
		if pads.size.x > 0:
			scale = minf(scale, pads.size.x / 530.0)
		# The hit rectangle extends six design pixels past each side of the disc.
		left.add_theme_constant_override("separation", roundi(2.0 * scale))
		for pad: TouchPad in touch_pads:
			var diameter := 126.0 if pad.glyph == "leap" else 102.0
			pad.set_diameters(diameter * scale, (diameter + 12.0) * scale)
			if pad.glyph in ["leap", "attack"]:
				pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
				if pad.glyph == "attack":
					pad.position -= Vector2(142, 12) * scale
	pads.resized.connect(arrange)
	arrange.call()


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
	if watching:
		# Keep the selected policy instead of loading the catalog default.
		_reset_episode(true)
	else:
		play(false, -1, preview_start)


func _reset_episode(start: bool, checkpoint := -1) -> void:
	mix.clear_events()
	section_index = -1
	_dismiss()
	_cancel_intro()
	if forest:
		forest.set("playback_speed", speed if watching else 1)
		forest.call("apply_effects", _effects_tier(), screen.reduced)
	if forest and forest.has_method("cancel_fall_death"):
		forest.call("cancel_fall_death")
	if collapsed:
		_collapse()
	_clear_inputs()
	_reset_pads()
	env.reset()
	var chapter_start := start and DisplayServer.get_name() != "headless"
	var want_intro := chapter_start and not watching and not screen.reduced and not debug_run
	trials_enabled = chapter_start and env.level == Sim.STORY
	visits_finished = 0
	if env.level == Sim.EXPANDED:
		var feet := Sim.Atlas.start(preview_start)
		env.x = feet.x
		env.y = feet.y
		env.furthest = feet.x
	elif debug_run:
		if checkpoint < DebugStart.COURAGE:
			forest.checkpoints.prepare_checkpoint(env, checkpoint)
			visits_finished = checkpoint + 2
		else:
			var section := mini(checkpoint, DebugStart.RESULT) - DebugStart.COURAGE
			forest.checkpoints.prepare_section(env, section)
			visits_finished = [1, 2, 3, 5, 4, 5, 5, 5][section]
		_input_hold = not _inputs_released()
	if env.level == Sim.STORY:
		env.hazards.bolt.unlocked = debug_run
		_sync_attack()
		notice.reset()
	last_total = 0.0
	policy.action = -1
	policy.observation = []
	policy.values = []
	started = start
	running = start
	_update_score()
	tab = ""
	if watching:
		inspector.hide()
	if meter:
		meter.call("reset_journey")
	forest.render(env)
	_refresh()
	_audio()
	if debug_run and trials_enabled:
		_start_debug_visit(checkpoint)
	elif want_intro and forest:
		_begin_intro()

func _start_debug_visit(checkpoint: int) -> void:
	if checkpoint >= DebugStart.RELIC:
		forest.guardian.state = forest.guardian.State.COMPLETED
		forest.guardian.actor.play(&"idle")
		forest.guardian.actor.modulate = Color.WHITE
	_dispatch_story()
	if checkpoint >= DebugStart.RESULT:
		forest.discovery.skip()


func pause() -> void:
	if encounter or chapter_done or not intro_done or env.is_terminal():
		return
	if running:
		_pause_menu()
	else:
		if forest and forest.has_method("set_camera_frozen"):
			forest.call("set_camera_frozen", false)
		_dismiss(not watching)
		_clear_inputs()
		started = true
		running = true
		_audio()
		_refresh()


func _pause_menu() -> void:
	if not intro_done:
		_skip_intro()
		return
	_stop()
	if forest and forest.has_method("set_camera_frozen"):
		forest.clear_impact()
		forest.call("set_camera_frozen", true)
	var body := _dialog("Paused", 326 if DisplayServer.is_touchscreen_available() else 306)
	screen.label(body, "Himavanta Forest", 14, Fantasy.MUTED)
	var divider := ColorRect.new()
	divider.color = Color("b58c4688")
	divider.custom_minimum_size.y = 1
	body.add_child(divider)
	screen.button(body, "Resume" if started else "Start", pause, "", "primary").grab_focus()
	screen.light(screen.button(body, "Restart", restart, "Restart"), true)
	if watching:
		screen.light(screen.button(body, "Policies", _policies, "Policies"), true)
	screen.light(screen.button(body, "Settings", _settings, "Settings"), true)
	if OS.is_debug_build() and not watching:
		screen.light(screen.button(body, "Debug Tools", _debug_menu, "Bug"), true)
	screen.light(screen.button(body, "Main Menu", _leave_game, "Menu"), true)
	if started and not Input.get_connected_joypads().is_empty():
		screen.label(body, "D-pad to navigate", 13, Fantasy.MUTED)
	elif started and not DisplayServer.is_touchscreen_available() and not OS.has_feature("mobile"):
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
	_clear_inputs()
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
	if not watching and is_ravine_death() and not dialog_name and not _fall_death_pending():
		_respawn()
	last_refresh = env.steps
	var state := "Running" if running else ("Paused" if started else "Ready")
	if env.is_terminal():
		state = env.reason
	var hint := "Pause" if running else ("Resume" if started else "Start")
	if toggle.get_meta("hint_key") != hint:
		screen.icon(toggle, "Pause" if running else "Start", hint)
	var destination: float = Sim.CLEARING if trials_enabled else env.goal
	var progress := clampf((env.x - Sim.SPAWN) / (destination - Sim.SPAWN), 0, 1)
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
			scores.append_array(["%.1f" % env.furthest, "%d / %d" % [env.gaps, env.ground.size() - 1], "%.1f" % maxf(0, env.goal - env.x)])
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


func _respawn() -> void:
	deaths += 1
	env.respawn(Sim.Atlas.start(preview_start) if env.level == Sim.EXPANDED else forest.checkpoints.spawn)
	_clear_inputs()
	_reset_pads()
	_input_hold = false
	_hold_index = -1
	_hold_key = -1
	_sync_attack()
	forest.restore_story(env)
	running = true
	_audio()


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


func _update_score() -> void:
	if watching or not mix.enabled:
		return
	# Hysteresis keeps short backtracks inside the current musical phrase.
	var starts := Sim.Atlas.STARTS if env.level == Sim.EXPANDED else Atmosphere.STARTS
	var next := maxi(0, section_index)
	while next + 1 < SCORE.size() and env.x >= starts[next + 1]:
		next += 1
	while next > 0 and env.x < starts[next] - 120:
		next -= 1
	if next != section_index:
		section_index = next
		mix.track(SCORE[next], -9 if next == 0 else -17, SCORE_TAIL[next])


func _physics_process(_delta: float) -> void:
	if running and not suspended:
		_update_score()
	if running and not watching and not suspended and not chapter_done:
		journey_ticks += 1
	# The cinematic intro is presentation only: no simulation steps run during it.
	if not running or suspended or not intro_done or encounter:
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
	# Hold at the visit boundary until the actual banner exits, including reduced motion.
	if _dispatch_story():
		return
	if _input_hold and _hold_index < 0 and _inputs_released():
		_input_hold = false
		_hold_key = -1
	for i in range(speed if watching else 1):
		var action: int = policy.choose(env.observe()) if watching else (0 if _input_hold else controls.action())
		env.step(action % Sim.ACTIONS.size() if env.level == Sim.EXPANDED else action)
		if not watching:
			_sync_attack()
		if forest.checkpoints and forest.checkpoints.advance(env):
			mix.accent(preload("res://assets/audio/sfx/progression/checkpoint-activate.wav"))
			if forest.impact and not screen.reduced and not env.is_terminal():
				forest.impact.pulse(18, true, true)
			if trials_enabled:
				_show_trial(forest.checkpoints.reached - 1, true)
				mix.accent(preload("res://assets/audio/sfx/progression/trial-complete.wav"), -10)
		if not watching:
			_tutorial()
		if env.is_terminal():
			running = false
			tab = ""
			if watching:
				inspector.hide()
			_clear_inputs()
			_reset_pads()
			_audio()
			break
	forest.render(env)
	_dispatch_story()
	if not running or env.steps - last_refresh >= 12 or last_refresh == 0:
		_refresh()


func _input(event: InputEvent) -> void:
	if mix.waiting_for_gesture and event.is_pressed() and not suspended:
		mix.waiting_for_gesture = false
		_audio()
	if event is InputEventJoypadButton and event.pressed:
		hint_device = Device.PAD
		hint_pad = event.device
	elif event is InputEventKey and event.pressed:
		hint_device = Device.KEYS
	elif event is InputEventScreenTouch and event.pressed:
		hint_device = Device.TOUCH
	if suspended:
		return
	if story:
		story.handle(event)
		get_viewport().set_input_as_handled()
		return
	if encounter is Discovery and encounter.awaiting_continue:
		# Let the modal receive pointer events and focus navigation.
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
				_continue_relic()
				get_viewport().set_input_as_handled()
		return
	# Ignore drags from fingers still down when the cinematic ends.
	if event is InputEventScreenTouch:
		if event.pressed and (encounter or not intro_done):
			dialogue_touches[event.index] = true
		else:
			dialogue_touches.erase(event.index)
	elif event is InputEventScreenDrag and dialogue_touches.has(event.index):
		get_viewport().set_input_as_handled()
		return
	if encounter:
		encounter.handle(event)
		get_viewport().set_input_as_handled()
		return
	if _input_hold and _swallow_held_input(event):
		get_viewport().set_input_as_handled()
		return
	if not intro_done:
		if not intro_skip_requested and is_instance_valid(intro) and intro.matches_skip(event):
			_skip_intro_from_input(event)
		get_viewport().set_input_as_handled()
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
	var start_button: bool = not watching and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if dialog_name:
		if dialog_name == "Paused" and (event.is_action_pressed("pause_game") or start_button):
			pause()
		return
	if not forest:
		return
	# (Intro input is fully handled at the top of _input.)
	# A released touch must clear its pad even when the game is no longer
	# running (pause/restart already cleared state via _reset_pads).
	if event is InputEventScreenTouch and not event.pressed:
		controls.touch(event)
		_pad_state()
		return
	if event.is_action_pressed("pause_game") or start_button:
		pause()
	elif event.is_action_pressed("restart"):
		restart()
	elif not watching and running and not _input_hold:
		controls.touch(event)
		_pad_state()
		if event is InputEventJoypadButton or event is InputEventKey and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_SPACE]:
			get_viewport().set_input_as_handled()


func _clear_inputs() -> void:
	controls.clear()
	env.clear_inputs()


func _sync_attack() -> void:
	if not env.hazards:
		return
	var bolt := env.hazards.bolt
	var pad: TouchPad = controls.regions.get("attack")
	if pad:
		pad.visible = bolt.unlocked
		pad.cooldown = float(bolt.cooldown) / bolt.COOLDOWN
		if bolt.cooldown == bolt.COOLDOWN:
			pad.activate()
	if bolt.cooldown == bolt.COOLDOWN and not env.is_terminal() and forest.impact and not screen.reduced:
		forest.impact.pulse(35, false, true)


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
			if key.begins_with("move_") and held and not was and not screen.reduced:
				if forest and forest.impact:
					forest.impact.pulse(28)
				else:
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
		"Debug Tools":
			if forest:
				_pause_menu()
			else:
				_dismiss()
		"Leave this episode?":
			_pause_menu()
		"Result", "ChapterResult":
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
	if suspended and what == NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and encounter:
		if encounter is Discovery and encounter.awaiting_continue:
			_continue_relic()
		else:
			encounter.skip()
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and story:
		story.finish()
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		suspended = true
		if forest:
			forest.clear_impact()
		dialogue_touches.clear()
		_input_hold = false
		_hold_index = -1
		_hold_key = -1
		_clear_inputs()
		_reset_pads()
		if running and not encounter:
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
	mix.stop_all()
	if is_instance_valid(forest):
		for name_id in FOREST_AUDIO:
			forest.get_node(name_id).stop()



# --- cinematic chapter intro + effects quality -----------------------
# Presentation only (ChapterIntro): no simulation steps run while it is up
# (see _physics_process) and the gameplay HUD is hidden, then restored with
# a fade. The 4.2 s reveal plays on Human Play entry and restarts.

func _effects_tier() -> int:
	return preload("res://scripts/fx_config.gd").from_setting(
		settings.get_value("game", "effects_quality", "Medium"))

func _tutorial() -> void:
	if watching or debug_run or not trials_enabled:
		return
	var device := hint_device
	if device < 0:
		device = Device.TOUCH if controls.regions else Device.KEYS
	notice.update_hint(env, forest.checkpoints.shrines, device, controls.regions,
		is_instance_valid(banner_active), hint_pad)

func _dip_music() -> void:
	mix.ducked = true

func _restore_music(fade: bool) -> void:
	mix.ducked = false
	if not fade:
		mix.duck = 1.0

func _play_chime() -> void:
	if forest and is_instance_valid(forest) and forest.has_node("VictorySparkle") and not suspended:
		var player := forest.get_node("VictorySparkle") as AudioStreamPlayer
		if player and mix.enabled and not player.playing:
			player.bus = &"UI"
			player.volume_db = -10
			player.play()

func _begin_intro() -> void:
	intro_done = false
	intro_skip_requested = false
	if forest:
		forest.call("set_intro_active", true)
	var node := ChapterIntro.new()
	var numeral := "၁" if TranslationServer.get_locale().begins_with("my") else "I"
	node.setup(screen, numeral, tr("CHAPTER I"), tr("Himavanta Forest"), tr("The Awakening"), tr("Skip Story"))
	node.reduced_motion = screen.reduced
	intro = node
	node.entrance.connect(forest.walk_in)
	node.finished.connect(_finish_intro, CONNECT_ONE_SHOT)
	screen.pin(screen, node, Control.PRESET_FULL_RECT)
	hud.visible = false
	node.play()
	_dip_music()
	if chime_tween and chime_tween.is_valid():
		chime_tween.kill()
	chime_tween = node.create_tween()
	chime_tween.tween_interval(0.45)
	chime_tween.tween_callback(_play_chime)

func _show_trial(stage: int, completed: bool) -> void:
	if is_instance_valid(banner_active):
		banner_active.hide()
		banner_active.queue_free()
		banner_active = null
	banner_active = TrialBanner.new()
	banner_active.present(screen, stage, completed)

# A true result reserves input and simulation until the presentation exits.
func _dispatch_story() -> bool:
	if not running or watching or not forest.guardian or not env.grounded:
		return false
	if encounter or story or modal or not intro_done or suspended:
		return true
	if trials_enabled and visits_finished < Tay.VISITS.size():
		if not _visit_due():
			return false
		if is_instance_valid(banner_active):
			# Physics stops here, before the banner has finished fading.
			if forest.hero.animation != &"idle":
				forest.prepare_encounter()
		else:
			_begin_tay()
	elif forest.guardian.ready_for(env.x):
		_begin_guardian()
	elif trials_enabled and forest.discovery and env.x >= Sim.CLEARING and forest.guardian.state == forest.guardian.State.COMPLETED:
		_begin_discovery(forest.discovery)
	else:
		return false
	return true


func _visit_due() -> bool:
	var trigger: float = Tay.VISITS[visits_finished].trigger
	if visits_finished <= 1:
		return env.x >= trigger
	var checkpoint := visits_finished - 2
	if checkpoint < 0 or forest.checkpoints.reached <= checkpoint:
		return false
	var shrine: Node2D = forest.checkpoints.shrines[checkpoint]
	return env.x >= shrine.position.x + trigger

func _begin_tay() -> void:
	_clear_inputs()
	_reset_pads()
	hud.hide()
	forest.set_camera_frozen(true)
	forest.prepare_encounter()
	encounter = Tay.new()
	forest.add_child(encounter)
	encounter.finished.connect(_conversation_finished, CONNECT_ONE_SHOT)
	_dip_music()
	if visits_finished == 0:
		_play_chime()
	encounter.start(forest, screen, 1.0, visits_finished)

func _begin_guardian() -> void:
	if is_instance_valid(banner_active):
		banner_active.hide()
		banner_active.queue_free()
		banner_active = null
	_clear_inputs()
	_reset_pads()
	hud.hide()
	forest.prepare_encounter()
	encounter = forest.guardian
	encounter.finished.connect(_conversation_finished, CONNECT_ONE_SHOT)
	_dip_music()
	if visits_finished == 0:
		_play_chime()
	encounter.start(forest, screen, 1.0)

func _begin_discovery(altar: Discovery) -> void:
	_input_hold = false
	_hold_index = -1
	_hold_key = -1
	_clear_inputs()
	_reset_pads()
	hud.hide()
	forest.prepare_encounter()
	encounter = altar
	altar.acquired.connect(_save_relic, CONNECT_ONE_SHOT)
	altar.reward_requested.connect(_show_relic, CONNECT_ONE_SHOT)
	altar.finished.connect(_finish_discovery, CONNECT_ONE_SHOT)
	_dip_music()
	altar.start(forest, screen, 1.0)

func _save_relic(id: String) -> void:
	var key := "relic_" + id
	if not debug_run and not watching and trials_enabled and not settings.get_value("game", key, false):
		_save(key, true)

func _show_relic() -> void:
	var body := _dialog("Relic", 456, Color("082820fa"))
	RelicUI.acquisition(screen, body, encounter)
	var button := screen.button(footer, "Continue", _continue_relic, "", "primary")
	button.custom_minimum_size = Vector2(272, 46)
	screen.appear(button, 0.24)
	button.grab_focus()

func _continue_relic() -> void:
	if not suspended and encounter is Discovery and encounter.awaiting_continue:
		_dismiss(false)
		hud.hide()
		ending_requested = true
		encounter.wisdom()

func _finish_discovery() -> void:
	if chapter_done or not encounter is Discovery:
		return
	var altar: Discovery = encounter
	encounter = null
	running = false
	chapter_done = true
	if not debug_run and not watching and trials_enabled and not settings.get_value("game", "chapter_1_complete", false):
		_save("chapter_1_complete", true)
	relic_discovery_finished.emit(altar.relic_id)
	if is_instance_valid(forest) and forest.discovery == altar:
		if ending_requested and not watching and DisplayServer.get_name() != "headless":
			_begin_ending(altar)
		else:
			_restore_music(false)
			_audio()
			_chapter_result(altar)

func _begin_ending(altar: Discovery) -> void:
	# Keep the run intact underneath the player's safe-area controls.
	var overlay := Fantasy.new()
	overlay.reduced = screen.reduced
	$UI.add_child(overlay)
	story = preload("res://scripts/story_player.gd").new()
	story.start(overlay, preload("res://scripts/ending_story.gd").SHOTS, 1.0)
	story.closing.connect(_fade_ending_music, CONNECT_ONE_SHOT)
	story.finished.connect(_ending_finished.bind(overlay, altar), CONNECT_ONE_SHOT)
	_audio()
	_dip_music()

func _fade_ending_music() -> void:
	mix.exit_seconds = story.EXIT_TIME

func _ending_finished(overlay: Fantasy, altar: Discovery) -> void:
	story.reveal($UI)
	story = null
	overlay.queue_free()
	_restore_music(false)
	_audio()
	_chapter_result(altar)

func _chapter_result(altar: Discovery) -> void:
	var body := _dialog("ChapterResult", 456, Color("082820fa"))
	RelicUI.completion(screen, body, altar, floori(journey_ticks * Sim.DT), deaths,
		forest.checkpoints.reached, forest.checkpoints.shrines.size(), debug_run)
	var replay := screen.button(footer, "Replay Chapter", restart)
	replay.add_theme_stylebox_override("normal", screen.box(Color("235443"), Fantasy.GOLD, 8, 8))
	replay.grab_focus()
	screen.button(footer, "Main Menu", menu)
	for action: Button in footer.get_children():
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.custom_minimum_size.y = 46
		action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.appear(footer, 0.24)
	mix.accent(preload("res://assets/audio/sfx/progression/chapter-complete.wav"), -7, true)

func _conversation_finished() -> void:
	if not encounter:
		return
	_restore_music(true)
	if encounter is Tay:
		forest.set_camera_frozen(false)
		if visits_finished in [1, 2, 3]:
			_show_trial(visits_finished - 1, false)
			forest.get_node("EpisodeStart").play()
		if visits_finished == 0:
			mix.accent(preload("res://assets/audio/sfx/progression/ability-unlock.wav"))
			notice.reveal_ticks = 60
			forest.hero_fx.awaken_staff()
			env.hazards.bolt.unlocked = true
			_sync_attack()
			_tutorial()
		visits_finished += 1
	encounter.cancel()
	encounter = null
	_clear_inputs()
	_reset_pads()
	_hold_index = -1
	_hold_key = -1
	_input_hold = not _inputs_released()
	hud.show()

func _finish_intro() -> void:
	if intro_done:
		return
	intro_done = true
	if chime_tween and chime_tween.is_valid():
		chime_tween.kill()
	chime_tween = null
	if is_instance_valid(intro):
		intro.queue_free()
	intro = null
	if forest and is_instance_valid(forest):
		forest.call("set_intro_active", false)
	_restore_music(true)
	if is_instance_valid(hud):
		hud.visible = true
		screen.appear(hud, 0.0, 0.45)
	_begin_level_enter()

func _skip_intro() -> void:
	# Animated skip: ChapterIntro fades itself out, then emits finished.
	if intro_done or intro_skip_requested:
		return
	intro_skip_requested = true
	if chime_tween and chime_tween.is_valid():
		chime_tween.kill()
	chime_tween = null
	if is_instance_valid(intro):
		intro.skip()

func _cancel_intro() -> void:
	if is_instance_valid(banner_active):
		banner_active.hide()
		banner_active.queue_free()
		banner_active = null
	if encounter:
		encounter.cancel()
		encounter = null
	# Instant teardown for resets, restarts and leaving the level.
	if chime_tween and chime_tween.is_valid():
		chime_tween.kill()
	chime_tween = null
	if not story or screen.reduced:
		_restore_music(false)
	if is_instance_valid(intro):
		intro.cancel()
		intro.queue_free()
	intro = null
	intro_done = true
	_input_hold = false
	_hold_index = -1
	_hold_key = -1
	if forest and is_instance_valid(forest):
		forest.call("set_intro_active", false)
	if is_instance_valid(hud):
		hud.visible = true

func _skip_intro_from_input(event: InputEvent) -> void:
	_skip_intro()
	if watching:
		return
	_clear_inputs()
	_reset_pads()
	# Keep swallowing input until the very press that skipped is released,
	# so a held key/touch cannot jump or move right after the reveal.
	_input_hold = true
	if event is InputEventScreenTouch:
		_hold_index = (event as InputEventScreenTouch).index
		_hold_key = -1
	elif event is InputEventKey:
		_hold_key = (event as InputEventKey).keycode
		_hold_index = -1
	else:
		_hold_index = -1
		_hold_key = -1

func _inputs_released() -> bool:
	if not controls.touches.is_empty():
		return false
	for id in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(id, JOY_BUTTON_A) or Input.is_joy_button_pressed(id, JOY_BUTTON_X):
			return false
	for code in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_UP, KEY_SPACE]:
		if Input.is_physical_key_pressed(code):
			return false
	return true

func _swallow_held_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			controls.touch(event)
			if _hold_index >= 0 and touch.index == _hold_index:
				_input_hold = false
				_hold_index = -1
		return true
	if event is InputEventScreenDrag or event is InputEventMouseButton:
		return true
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed and _hold_key >= 0 and key.keycode == _hold_key:
			_input_hold = false
			_hold_key = -1
		return true
	return false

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
			screen.effects_tier = _effects_tier()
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
	if is_instance_valid(banner_active):
		banner_active.hide()
		banner_active.process_mode = PROCESS_MODE_DISABLED
	dialog_name = key
	_clear_inputs()
	_reset_pads()
	_pad_state()
	hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	hud.hide()
	modal = ColorRect.new()
	modal.color = Color("030e0b78") if key in ["Relic", "ChapterResult"] else Color("030e0b99")
	screen.pin(screen, modal, Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	modal.add_child(center)
	_resize_modal()
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", screen.box(fill, Fantasy.EDGE, 12, 8 if key in ["Settings", "Paused"] else 3))
	center.add_child(frame)
	frame.draw.connect(screen.ornament.bind(frame))
	var column := screen.stack(frame, false, 4)
	if key not in ["Result", "Relic", "ChapterResult"]:
		var header := screen.stack(column, true, 4)
		if key == "Debug Tools":
			screen.bug(header)
		var heading := screen.label(header, "Select AI Agent" if key == "Policies" else key, 19, Fantasy.GOLD, true)
		if key in ["Settings", "Policies", "Paste JSON", "Debug Tools"]:
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			screen.light(screen.button(header, "", _back, "Close")).grab_focus()
	var scroll := _scroll(column)
	var body := screen.stack(scroll, false, 2 if key in ["Paused", "Result"] else 4)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer = screen.stack(column, true, 8)
	var actions := footer
	var fraction := 0.85 if key == "Policies" else 0.80
	if key in ["Relic", "ChapterResult", "Debug Tools"]:
		fraction = 0.92
	if key == "Paused" or (key == "Result" and not watching):
		fraction = 0.68 if watching else (0.94 if key == "Paused" else 0.65)
	var fit_safe := key in ["Settings", "Relic", "ChapterResult", "Debug Tools", "Paused"]
	var safe := screen.safe
	var fit := func() -> void:
		# A CenterContainer cannot shrink below its previous panel minimum.
		var available := safe.size if fit_safe else center.size
		frame.custom_minimum_size.x = minf(width, available.x)
		var chrome := 24.0 + actions.get_combined_minimum_size().y + 8
		if key not in ["Result", "Relic", "ChapterResult"]:
			chrome += column.get_child(0).get_combined_minimum_size().y
		scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, maxf(0, available.y * fraction - chrome))
		center.pivot_offset = center.size / 2
	for part: Control in [body, actions, column.get_child(0)]:
		part.minimum_size_changed.connect(fit)
	center.resized.connect(fit)
	if fit_safe:
		center.minimum_size_changed.connect(_resize_modal)
		safe.resized.connect(fit)
		center.tree_exiting.connect(safe.resized.disconnect.bind(fit))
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
	slider_preview = AudioStreamPlayer.new()
	slider_preview.stream = preload("res://assets/audio/effects/zawgyi_stone_pickup.mp3")
	slider_preview.volume_db = -18
	body.add_child(slider_preview)
	if not forest and DisplayServer.get_name() != "headless":
		screen.button(body, "Replay Story", _show_story)
	_section(body, "Audio")
	_slider(body, "master", "Master volume")
	_slider(body, "volume", "Music")
	_slider(body, "ambience", "Ambience")
	_slider(body, "effects", "Sound effects")
	_slider(body, "dialogue", "Dialogue")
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
	if OS.has_feature("web") or (not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"):
		_switch(body, "fullscreen", "Fullscreen", _fullscreen_active())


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
	slider.custom_minimum_size = Vector2(146, 46)
	slider.value = settings.get_value("game", key, 1.0) * 100
	row.add_child(slider)
	var value_label := screen.label(row, "%d%%" % slider.value, 14, Fantasy.GOLD)
	value_label.custom_minimum_size.x = 46
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % value
		_save(key, value / 100)
		_audio()
		if not suspended and mix.enabled and not mix.waiting_for_gesture and not slider_preview.playing:
			slider_preview.bus = mix.CHANNELS.find_key(key)
			slider_preview.play()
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
	if key == "fullscreen":
		_bind_fullscreen_switch(item, paint)
		return
	item.toggled.connect(func(on: bool) -> void:
		_save(key, on)
		if key == "reduced":
			screen.reduced = on
			if forest and not watching:
				_touch()
			_update_rotate_hint()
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


func _fullscreen_active() -> bool:
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		return browser != null and browser.zawgyiFullscreenActive != null and bool(browser.zawgyiFullscreenActive())
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _bind_fullscreen_switch(item: Button, paint: Callable) -> void:
	var sync := func() -> void:
		var active := _fullscreen_active()
		item.set_pressed_no_signal(active)
		paint.call(active)
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser == null or browser.zawgyiCanFullscreen == null or not browser.zawgyiCanFullscreen():
			item.disabled = true
			return
		var callback := JavaScriptBridge.create_callback(func(_args: Array) -> void: sync.call())
		browser.addEventListener("zawgyi-fullscreen", callback)
		item.tree_exiting.connect(func() -> void:
			browser.removeEventListener("zawgyi-fullscreen", callback)
		)
		item.toggled.connect(func(on: bool) -> void:
			sync.call()
			browser.zawgyiSetFullscreen(on)
		)
	else:
		var viewport := get_viewport()
		viewport.size_changed.connect(sync)
		item.tree_exiting.connect(func() -> void: viewport.size_changed.disconnect(sync))
		item.toggled.connect(func(on: bool) -> void:
			get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
			sync.call()
		)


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
	if env.level == Sim.STORY and env.reason == "Goal":
		return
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
