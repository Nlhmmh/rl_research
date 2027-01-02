extends Node2D
## Presentation layer for the deterministic simulator. forest.gd renders snapshots, owns the camera presentation,
## and drives the visual-overhaul components from real state transitions:
## grounded/airborne edges, direction changes, run start, and terminal
## outcomes. Nothing here writes simulation state, and all decorative
## randomness lives in the fx_* components with their own RNGs.

const Sim = preload("res://scripts/environment.gd")
const Fx = preload("res://scripts/fx_config.gd")
const BoltView = preload("res://scripts/bolt_view.gd")
var magic: BoltView
const HERO = preload("res://assets/characters/zawgyi/spritesheet.png")
const VICTORY = preload("res://assets/characters/zawgyi/zawgyi_victory.png")
const DEFEAT = preload("res://assets/characters/zawgyi/defeat_nimation.png")
const FALL_DEATH := preload("res://assets/characters/zawgyi/fall_death.png")
const TerrainRendererC = preload("res://scripts/terrain/terrain_renderer.gd")
const Tx = preload("res://scripts/fx_textures.gd")
const STONE = preload("res://assets/objects/philosopher-stone.png")
const EDGES := [0, 249, 497, 743, 989, 1238, 1478, 1715, 1950, 2172]
const FEET := [476, 477, 478, 478, 450, 441, 439, 440]

# Camera tuning lives in camera_controller.gd (ResponsiveCamera): responsive
# zoom, look-ahead, dead zones, world clamping. Presentation only.
const CAMERA_Y := 270.0
const LAND_SHAKE_VY := 300.0
const FOOTSTEP_STEPS := 14
const OFF_GROUND_STEPS := 10
const STONE_HUM_RANGE := 260.0
const FALLS_X := [148.0, 1290.0]
const FALLS_RANGE := 420.0
const SFX_PLAYERS := ["BoltCast", "BoltImpact", "EnemyDefeat", "Pickup", "VictorySparkle", "VictoryFanfare", "Jump", "Land", "Footstep", "Skid", "Fall", "Timeout", "FallingWhistle", "GapCleared", "EpisodeStart"]
const LOOP_PLAYERS := ["WaterfallLoop", "BirdsLoop", "StoneHumLoop"]
# Dedicated falling-death presentation timings (presentation only).
# Phase A: intro (frames 01-02) for 0..0.2 s.
# Phase B: loop (frames 03-06) for 0.2..0.5 s.
# Phase C: fade out for 0.5..0.7 s.
# Phase D: game-over staging for 0.7..0.9 s (dialog follows).
# Total is 0.9 s so the result dialog is not held up by the sequence.
# The background itself is never faded/dimmed; only the camera
# shake below affects the view.
const FALL_INTRO_END := 0.2
const FALL_LOOP_END := 0.5
const FALL_HIDE_END := 0.7
const FALL_TOTAL := 0.9
# Background shake synced with the start of the fall: a decaying
# camera-offset oscillation over the first part of the descent.
const FALL_SHAKE_DURATION := 0.45
const FALL_SHAKE_AMP := 3.0
# Small body tilt applied from phase B (degrees).
const FALL_TILT := 8.0
const MAGIC := Color("FFD98A")

@onready var hero: AnimatedSprite2D = $Zawgyi
@onready var stone: AnimatedSprite2D = $Stone
@onready var camera: Camera2D = $Camera
@onready var ambience: Node2D = $Ambience
@onready var hero_fx: Node2D = $HeroFx
@onready var stone_fx: Node2D = $StoneFx
@onready var decor: Node2D = $Decor
@onready var foreground: Node2D = $Foreground
var view := Vector2(960, Sim.HEIGHT)

var effects_tier := Fx.MEDIUM
var reduced_motion := false
var playback_speed := 1

var _prev := {"grounded": true, "vy": 0.0, "vx": 0.0, "steps": -1, "reason": ""}
var _was_running := false
var _camera_snap_pending := true
var _camera_frozen := false
var _landing_step := -100
var _landing_strength := 0.0
var _land_offset := 0.0
var _stone_base_y := 0.0
var _celebrated := false
var _intro_active := false
var _spawn_x := 0.0
var _prev_gaps := 0
var _steps_since_grounded := 0
var _steps_since_footstep := 0
var _whistled := false
var _episode_started := false
var terrain: TerrainRenderer

# Ravine falling-death presentation state (presentation only).
var _fall_death_active := false
var _fall_death_time := 0.0
var _fall_death_y := 0.0
var _fall_death_vy := 0.0
var _fall_death_tilt := 0.0
var _fall_death_trail: CPUParticles2D
var _fall_death_backup := {}
var _fall_death_sfx_played := false

func clip(sprite: AnimatedSprite2D, name_id: String, image: Texture2D, first: int, count: int, fps: float, loop := true) -> void:
	var frames := sprite.sprite_frames
	frames.add_animation(name_id)
	frames.set_animation_speed(name_id, fps)
	frames.set_animation_loop(name_id, loop)
	var size := image.get_size() / Vector2(4, 2)
	for i in range(first, first + count):
		var part := AtlasTexture.new()
		part.atlas = image
		if image == STONE:
			part.region = Rect2(EDGES[i], 210, EDGES[i + 1] - EDGES[i], 272)
		else:
			var corner := Vector2(i % 4, floori(i / 4.0)) * size
			part.region = Rect2(corner.round(), (corner + size).round() - corner.round())
		frames.add_frame(name_id, part)

func clip_fall_death_row(sprite: AnimatedSprite2D) -> void:
	# fall_death.png is one horizontal row of six equal frames.
	# "fall_death_intro" takes frames 01-02 (loop off, 10 FPS).
	# "fall_death_loop" takes frames 03-06 (loop on, 10 FPS).
	_register_death_frames(sprite.sprite_frames, "fall_death_intro", 0, 2, 10.0, false)
	_register_death_frames(sprite.sprite_frames, "fall_death_loop", 2, 4, 10.0, true)

func _register_death_frames(frames: SpriteFrames, name_id: String, first: int, count: int, fps: float, loop: bool) -> void:
	var tex_size: Vector2 = FALL_DEATH.get_size()
	var cell_w: float = tex_size.x / 6.0
	var cell_h: float = tex_size.y
	frames.add_animation(name_id)
	frames.set_animation_speed(name_id, fps)
	frames.set_animation_loop(name_id, loop)
	for i in range(count):
		var part := AtlasTexture.new()
		part.atlas = FALL_DEATH
		part.region = Rect2((first + i) * cell_w, 0.0, cell_w, cell_h)
		frames.add_frame(name_id, part)

const StoryForest = preload("res://scripts/story_forest.gd")
var layout := Sim.new()
const HazardView = preload("res://scripts/hazard_view.gd")
const Discovery = preload("res://scripts/relic_discovery.gd")
var discovery: Discovery
var guardian: Node2D
var traps: HazardView
const Atmosphere = preload("res://scripts/forest_atmosphere.gd")
var atmosphere: Atmosphere
var wind: AudioStreamPlayer
var falls: AudioStreamPlayer2D
var mix_rng := RandomNumberGenerator.new()
var checkpoints: StoryForest
var veil: ColorRect
var return_fade: Tween
const ImpactFeedbackController = preload("res://scripts/impact_feedback_controller.gd")
var impact: ImpactFeedbackController
var contact_delay := 0.0
var airborne := false
var reacting := false


func _ready() -> void:
	camera.set("world_width", layout.world_width)
	camera.limit_right = int(layout.world_width)
	if layout.level != Sim.CLASSIC:
		$ParallaxController.extend_sheets()
		$Zawgyi.z_index = 4
		$HeroFx.z_index = 5
	if layout.level == Sim.EXPANDED:
		camera.set("expanded", true)
		camera.limit_top = -360
		camera.limit_bottom = 900
	if layout.level == Sim.STORY:
		checkpoints = StoryForest.new()
		add_child(checkpoints)
		checkpoints.z_index = 1
		checkpoints.build(layout)
		if DisplayServer.get_name() != "headless":
			build_sanctuary()
		traps = HazardView.new(layout.hazards)
		add_child(traps)
		var overlay := CanvasLayer.new()
		add_child(overlay)
		if DisplayServer.get_name() != "headless":
			impact = ImpactFeedbackController.new()
			add_child(impact)
			impact.setup(hero, camera, overlay)
			traps.slab_event.connect(_slab_event)
			traps.rock_landed.connect(_rock_landed)
		veil = ColorRect.new()
		overlay.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.color = Color("081f26", 0)
		$Stone.z_index = 3
		$StoneFx.z_index = 3
	# Foreground remains in camera space with automatic horizontal scroll.
	var frame: Sprite2D = $FoliageFrame/Art
	frame.scale = Vector2.ONE * Sim.HEIGHT / frame.texture.get_height()
	var continuation := frame.duplicate() as Sprite2D
	if layout.level != Sim.CLASSIC:
		# 1991 source pixels at the existing scale give an exact 1485 px repeat.
		const OVERLAP := 181
		frame.region_enabled = true
		frame.region_rect = Rect2(0, 0, frame.texture.get_width() - OVERLAP, 434)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/forest_join.gdshader")
		mat.set_shader_parameter("foliage", true)
		mat.set_shader_parameter("overlap_px", float(OVERLAP))
		frame.material = mat
		continuation.region_enabled = true
		continuation.region_rect = frame.region_rect
		continuation.material = mat
		continuation.position.x = frame.region_rect.size.x * frame.scale.x
		$FoliageFrame.repeat_size.x = continuation.position.x * 2.0
	else:
		continuation.flip_h = true
		continuation.position.x = frame.texture.get_width() * frame.scale.x
	$FoliageFrame.add_child(continuation)
	get_viewport().size_changed.connect(fit)
	fit()
	camera.set_reduced_motion(reduced_motion)
	# Grounded terrain (presentation only): complete platform artwork per
	# segment, surface line aligned to layout.surface(i) from measured anchors; see terrain/.
	terrain = TerrainRendererC.build($Platforms, $Decor, layout)
	if layout.level == Sim.STORY:
		if DisplayServer.get_name() != "headless":
			atmosphere = Atmosphere.new()
			add_child(atmosphere)
			move_child(atmosphere, $Platforms.get_index())
			atmosphere.setup(layout, checkpoints, discovery.position)
			_setup_story_audio()
		stone.hide()
		stone_fx.hide()
		stone_fx.process_mode = PROCESS_MODE_DISABLED
	else:
		if layout.level == Sim.EXPANDED and DisplayServer.get_name() != "headless":
			atmosphere = Atmosphere.new()
			add_child(atmosphere)
			move_child(atmosphere, $Platforms.get_index())
			atmosphere.setup(layout, null, Vector2.ZERO)
		stone.sprite_frames = SpriteFrames.new()
		clip(stone, "shine", STONE, 0, 9, 8)
		_stone_base_y = layout.surface(layout.ground.size() - 1) - 17
		stone.position = Vector2(layout.goal, _stone_base_y)
		stone.scale = Vector2.ONE * 36 / 272
		stone.play("shine")
		stone_fx.position = Vector2(layout.goal, _stone_base_y)
	hero.sprite_frames = SpriteFrames.new()
	clip(hero, "idle", HERO, 0, 2, 2)
	clip(hero, "walk", HERO, 2, 4, 1 / 0.14)
	clip(hero, "rise", HERO, 6, 1, 6)
	clip(hero, "fall", HERO, 7, 1, 6)
	if layout.level != Sim.STORY:
		clip(hero, "win", VICTORY, 0, 8, 6, false)
	clip(hero, "lose", DEFEAT, 0, 8, 8, false)
	# Dedicated falling-death animations: intro plays frames 01-02
	# once (2 frames at 10 FPS = 200 ms); the loop plays frames
	# 03-06 and repeats continuously.
	clip_fall_death_row(hero)
	if impact:
		magic = BoltView.new()
		add_child(magic)
		magic.setup(hero, layout.hazards.bolt)
	hero.frame_changed.connect(align_feet)
	_build_fall_death_fx()
	for name_id in SFX_PLAYERS:
		_sfx(name_id).bus = &"Sound Effects"
	for name_id in LOOP_PLAYERS:
		var player := _sfx(name_id)
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.bus = &"Ambience"
		if player.stream is AudioStreamMP3:
			player.stream.loop = true
	apply_effects(effects_tier, reduced_motion)

## Quality + accessibility entry point. main.gd calls this whenever the
## effects-quality or reduced-motion settings change.
func apply_effects(tier: int, is_reduced: bool) -> void:
	effects_tier = tier
	reduced_motion = is_reduced
	if is_node_ready() and camera and camera.has_method("set_reduced_motion"):
		camera.call("set_reduced_motion", is_reduced)
	if not is_node_ready():
		return
	if atmosphere:
		atmosphere.apply_quality(tier, is_reduced)
	if discovery:
		discovery.reduced = is_reduced
		discovery.mote_count = mini(20, Fx.ambient_particles(tier))
	if checkpoints:
		checkpoints.apply_quality(tier, is_reduced)
	if terrain != null and terrain.has_method("apply_quality"):
		terrain.apply_quality(tier, is_reduced)
	for node in [ambience, hero_fx, stone_fx, decor]:
		if node.has_method("apply_quality"):
			node.call("apply_quality", tier, is_reduced)
	if foreground.has_method("set_reduced"):
		foreground.call("set_reduced", is_reduced)
	_celebrated = false

func fit(vp := Vector2.ZERO) -> void:
	if vp.x <= 0.0:
		vp = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	# Responsive zoom is owned by camera_controller.gd (recomputed from
	# the effective viewport on size_changed; no double stretch here).
	if camera and camera.has_method("refresh_zoom_target"):
		camera.call("refresh_zoom_target", false)
	view = vp / camera.zoom.x if camera and camera.zoom.x > 0.0 else Vector2(Sim.WIDTH, Sim.HEIGHT)


func build_sanctuary() -> void:
	build_guardian()
	discovery = Discovery.new()
	discovery.position = TerrainRendererC.altar_anchor(layout)
	discovery.z_index = 2
	add_child(discovery)


func build_guardian() -> void:
	guardian = load("res://scenes/stone_guardian.tscn").instantiate()
	guardian.position = Vector2(Sim.GUARDIAN_ENTRY + guardian.approach, layout.surface(16))
	guardian.z_index = 2
	add_child(guardian)


func set_camera_frozen(on: bool) -> void:
	_camera_frozen = on
	if camera and camera.has_method("set_frozen"):
		camera.call("set_frozen", on)


func camera_visible_size() -> Vector2:
	if camera and camera.has_method("visible_size"):
		return camera.call("visible_size")
	return view

func align_feet() -> void:
	if _intro_active and hero.animation == &"walk" and hero.frame in [1, 3]:
		var step := _sfx("Footstep")
		step.volume_db = -12.0
		step.play()
	elif magic and hero.animation == &"walk" and hero.frame in [1, 3]:
		_play_sfx("Footstep")
	if hero.animation == &"lose":
		hero.offset.y = 256 - FEET[hero.frame]

func _sfx(name_id: String) -> AudioStreamPlayer:
	return get_node(name_id) as AudioStreamPlayer

func _can_play() -> bool:
	return DisplayServer.get_name() != "headless" and playback_speed == 1 and not _intro_active

func _play_sfx(name_id: String) -> void:
	if _can_play():
		var player := _sfx(name_id)
		if name_id in ["Jump", "Land", "BoltCast", "BoltImpact"]:
			player.pitch_scale = mix_rng.randf_range(0.96, 1.04)
		player.play()

func _setup_story_audio() -> void:
	$BirdsLoop.stream = preload("res://assets/audio/ambience/ambience-forest.ogg")
	$BoltCast.stream = preload("res://assets/audio/sfx/combat/arcane-bolt-cast.wav")
	$BoltCast.volume_db = -4
	$BoltImpact.stream = preload("res://assets/audio/sfx/combat/arcane-bolt-impact.wav")
	$BoltImpact.volume_db = -9
	$EnemyDefeat.stream = preload("res://assets/audio/sfx/enemies/enemy-defeat.wav")
	wind = AudioStreamPlayer.new()
	falls = AudioStreamPlayer2D.new()
	wind.stream = preload("res://assets/audio/ambience/ambience-wind.ogg")
	wind.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	wind.bus = &"Ambience"
	wind.volume_linear = 0
	add_child(wind)
	wind.play()
	falls.stream = preload("res://assets/audio/ambience/ambience-waterfall.ogg")
	falls.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	falls.bus = &"Ambience"
	falls.max_distance = 1200
	falls.volume_linear = 0
	add_child(falls)
	falls.play()

func _update_ambience(delta: float) -> void:
	if not falls:
		return
	var blend := 1.0 - exp(-delta * 2.5)
	wind.volume_linear = lerpf(wind.volume_linear, Atmosphere.profile(hero.position.x).x * 0.13, blend)
	# Project the actual parallax ribbons into the hero's world, including mirrored sheets.
	var inverse := get_canvas_transform().affine_inverse()
	var nearest := FALLS_RANGE
	var source := falls.position
	for puff in atmosphere.splashes:
		var point := inverse * puff.get_global_transform_with_canvas().origin
		var distance := absf(point.x - hero.position.x)
		if distance < nearest:
			nearest = distance
			source = point
	falls.position = falls.position.lerp(source, blend)
	var level := 0.45 * (1.0 - smoothstep(0, FALLS_RANGE, nearest))
	falls.volume_linear = lerpf(falls.volume_linear, level, blend)

func _set_loop_volumes(hero_x: float) -> void:
	_sfx("BirdsLoop").volume_db = -15.0 if atmosphere else -24.0
	if not atmosphere:
		var falls_near := 0.0
		for fall_x in FALLS_X:
			falls_near = maxf(falls_near, clampf(1.0 - absf(hero_x - fall_x) / FALLS_RANGE, 0.0, 1.0))
		_sfx("WaterfallLoop").volume_db = lerpf(-30.0, -10.0, falls_near)
	var stone_near := clampf(1.0 - absf(hero_x - layout.goal) / STONE_HUM_RANGE, 0.0, 1.0)
	if checkpoints:
		stone_near = maxf(stone_near, 0.45 * smoothstep(5705, 7848, hero_x))
	_sfx("StoneHumLoop").volume_db = lerpf(-30.0, -12.0, stone_near)

func _start_loops(hero_x: float) -> void:
	_set_loop_volumes(hero_x)
	for name_id in LOOP_PLAYERS:
		if atmosphere and name_id == "WaterfallLoop":
			continue
		if not _sfx(name_id).playing and DisplayServer.get_name() != "headless":
			_sfx(name_id).play()

func set_intro_active(on: bool) -> void:
	if on == _intro_active:
		return
	_intro_active = on
	set_camera_frozen(on)
	if on:
		_spawn_x = hero.position.x
		hero_fx.call("reset_effects")
		walk_in(0.0)
	else:
		walk_in(1.0)
		_sfx("Footstep").stop()
		_sfx("Footstep").volume_db = 0.0

func walk_in(progress: float) -> void:
	# Recompute the visible edge on resize. Brake over the final fifth.
	var left := camera.position.x - camera_visible_size().x * 0.5
	var half_width := hero.sprite_frames.get_frame_texture(&"walk", 0).get_width() * hero.scale.x * 0.5
	var distance := progress if progress < 0.8 else 0.9 - 2.5 * (1.0 - progress) ** 2
	hero.position.x = lerpf(left - half_width, _spawn_x, distance / 0.9)
	# Match stride to the braking curve and plant the feet for the last pixel.
	var pace := minf(1.0, 5.0 * (1.0 - progress))
	var walking := progress > 0.0 and _spawn_x - hero.position.x > 1.0
	if walking:
		hero.play(&"walk", pace)
	else:
		hero.position.x = _spawn_x if progress > 0.0 else hero.position.x
		hero.play(&"idle")
		_sfx("Footstep").stop()
	hero_fx.call("present", hero.position, 1.0, true, walking, false, false, 1.0)

func _fog_reset() -> void:
	set_camera_frozen(false)
	_prev = {"grounded": true, "vy": 0.0, "vx": 0.0, "steps": -1, "reason": ""}
	_was_running = false
	_landing_step = -100
	_camera_snap_pending = true
	_land_offset = 0.0
	_celebrated = false
	_prev_gaps = 0
	_steps_since_grounded = 0
	_steps_since_footstep = 0
	_whistled = false
	hero_fx.call("reset_effects")
	if camera and camera.has_method("reset_smoothing_state"):
		camera.call("reset_smoothing_state")

# --- dedicated ravine falling-death presentation -------------------------
# Presentation-only state. The simulator has already terminated at the
# same step as before; this timeline never touches simulation state.
# Camera note: the camera keeps its current position during the
# sequence. The terrain artwork already extends below the visible
# range, so a downward camera move would expose empty space below
# the terrain instead of the falling character.

func _build_fall_death_fx() -> void:
	# Golden magical trail that trails behind Zawgyi while he descends.
	# Modeled on the existing hero_fx/ambience particle systems.
	var trail := CPUParticles2D.new()
	trail.name = "FallDeathTrail"
	trail.amount = 6
	trail.lifetime = 0.5
	trail.direction = Vector2(0.0, -1.0)
	trail.spread = 10.0
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 6.0
	trail.scale_amount_min = 0.05
	trail.scale_amount_max = 0.10
	trail.texture = Tx.glow()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	# Golden warm highlights with occasional tiny amber particles.
	var c0 := MAGIC
	c0.a = 0.0
	var c1 := MAGIC
	c1.a = 0.72
	var c2 := Color("FFB35C66")
	var c3 := MAGIC
	c3.a = 0.0
	ramp.colors = PackedColorArray([c0, c1, c2, c3])
	trail.color_ramp = ramp
	trail.color = MAGIC
	trail.emitting = false
	add_child(trail)
	_fall_death_trail = trail

func death_cause(reason: String) -> String:
	# Presentation-level death-cause mapping. The simulator decides
	# the cause; this mapping only selects the visual presentation.
	if reason == "Fall":
		return "ravine"
	if reason == "Goal":
		return "success"
	return "ground"

func _rock_landed() -> void:
	_land_offset = 0
	impact.rock_landed(0.0, reduced_motion)


func _slab_event(collapse: bool) -> void:
	if collapse:
		_land_offset = 0
	impact.slab(collapse, 0.0, reduced_motion)


func clear_impact() -> void:
	if impact:
		_land_offset = 0
		traps.voice.stop()
		if _fall_death_active:
			cancel_fall_death()
			veil.color.a = 0
		else:
			impact.clear()


func fall_death_in_progress() -> bool:
	return _fall_death_active

func _begin_fall_death(env: Sim) -> void:
	if _fall_death_active or (impact and _prev.get("reason") == "Fall"):
		# Repeated death events must not restart the cinematic.
		return
	if return_fade and return_fade.is_valid():
		return_fade.kill()
		veil.color.a = 0
	# Reduced motion keeps a single restrained contact cue.
	if playback_speed != 1:
		return
	if impact:
		_land_offset = 0
		hero_fx.reset_effects()
		impact.begin(traps, reduced_motion, 0.0)
	if reduced_motion and (not impact or not env.hazard_hit):
		return
	# Backup the hero transform so restart/cancel can restore it.
	_fall_death_backup = {
		"position": hero.position,
		"rotation": hero.rotation,
		"scale": hero.scale,
		"offset": hero.offset,
		"flip_h": hero.flip_h,
		"visible": hero.visible,
		"modulate": Color(hero.modulate.r, hero.modulate.g, hero.modulate.b, hero.modulate.a),
		"node_position": position,
	}
	_fall_death_trail.visible = not env.hazard_hit
	_fall_death_active = true
	_fall_death_time = 0.0
	_fall_death_sfx_played = false
	_fall_death_tilt = 0.0
	reacting = env.hazard_hit and impact != null
	if reacting:
		airborne = not env.grounded
		_fall_death_vy = env.vy
		contact_delay = 0.0 if reduced_motion else impact.hold + 0.105
		if reduced_motion:
			_play_sfx("Fall")
		return
	if env.hazard_hit:
		_play_defeat()
		_play_sfx("Fall")
		return
	# Continue the fall from the current visual position with the last
	# simulation vertical velocity (presentation only).
	_fall_death_y = hero.position.y
	_fall_death_vy = env.vy
	# The fall-death frames match the upright character scale/offset.
	hero.scale = Vector2.ONE * 82 / 444
	hero.offset = Vector2(0, -196)
	hero.rotation = 0.0
	hero.modulate.a = 1.0
	hero.visible = true
	hero.play("fall_death_intro")
	if _can_play():
		_play_sfx("FallingWhistle")
		# zawgyi_fall.mp3 (the "Fall" player): the ravine-death sound.
		_play_sfx("Fall")

func cancel_fall_death() -> void:
	if traps:
		traps.advance_rock(0.0)
	# Safe to call at any time (also after the sequence completed):
	# clears the shake/trail/sounds and restores the hero if needed.
	reacting = false
	if impact:
		impact.clear()
	var was_active := _fall_death_active
	_fall_death_active = false
	if _fall_death_trail:
		_fall_death_trail.emitting = false
		if _fall_death_trail.has_method("stop_emitting"):
			_fall_death_trail.stop_emitting()
	if camera:
		camera.offset = Vector2.ZERO
	for name_id in ["FallingWhistle", "VictorySparkle", "Fall"]:
		if has_node(name_id):
			_sfx(name_id).stop()
	if was_active and is_instance_valid(hero) and not _fall_death_backup.is_empty():
		hero.visible = _fall_death_backup.visible
		hero.position = _fall_death_backup.position
		hero.rotation = _fall_death_backup.rotation
		hero.scale = _fall_death_backup.scale
		hero.offset = _fall_death_backup.offset
		hero.flip_h = _fall_death_backup.flip_h
		hero.modulate = _fall_death_backup.modulate
	if _fall_death_backup.has("node_position"):
		position = _fall_death_backup.node_position
	_fall_death_backup = {}

func _reset_fall_death_visual() -> void:
	if camera:
		camera.offset = Vector2.ZERO
	_fall_death_backup = {}
	hero.flip_h = false
	hero.visible = true
	hero.rotation = 0.0
	hero.modulate.a = 1.0
	hero.play("idle")

func _play_defeat() -> void:
	hero.scale = Vector2.ONE * 82 / 512
	hero.play("lose")
	align_feet()


func _update_fall_death(delta: float) -> void:
	var t := _fall_death_time
	if reacting:
		if traps.state.contact == &"rock":
			traps.advance_rock(maxf(0, t - impact.hold))
		if reduced_motion:
			_fall_death_active = t < 0.15
			return
		hero.position = _fall_death_backup.position + impact.displacement(maxf(0, t - impact.hold), airborne, _fall_death_vy)
		t -= contact_delay
		if t < 0:
			return
		if hero.animation != &"lose":
			_play_defeat()
			_play_sfx("Fall")
	if hero.animation == &"lose":
		# Let all eight defeat frames play in place before covering the retry.
		var frames := hero.sprite_frames
		var duration := frames.get_frame_count(&"lose") / frames.get_animation_speed(&"lose")
		veil.color.a = smoothstep(duration, duration + 0.2, t)
		if t >= duration + 0.2:
			_fall_death_active = false
		return
	# Visual downward movement: continue the fall with the simulation
	# gravity; no teleportation, the movement is a continuation.
	# It stops once the sequence has hidden the character (phase C end).
	if t < FALL_HIDE_END:
		_fall_death_y += _fall_death_vy * delta + 0.5 * 900.0 * delta * delta
		hero.position = Vector2(hero.position.x, maxf(_fall_death_y, 0.0))
	# Animation selection: intro plays frames 01-02 once, then the
	# loop plays frames 03-06 and repeats. Avoid re-calling play().
	var want_anim := "fall_death_intro" if t < FALL_INTRO_END else "fall_death_loop"
	if hero.animation != want_anim:
		hero.play(want_anim)
	# Small body tilt: ramps to FALL_TILT during phase B and settles
	# back to 0 once the sequence enters phase C.
	var tilt_target := 0.0
	if t >= FALL_INTRO_END and t < FALL_LOOP_END:
		tilt_target = FALL_TILT
	if tilt_target != _fall_death_tilt:
		_fall_death_tilt = move_toward(_fall_death_tilt, tilt_target, minf(1.0, delta * 30.0))
	hero.rotation = _fall_death_tilt * PI / 180.0
	# Background shake synced with the fall start: decaying camera
	# offset oscillation while the descent begins, settling to zero
	# well before the dialog. Applied via camera.offset (like the
	# landing shake), so the whole world view shakes together.
	if not checkpoints and t < FALL_SHAKE_DURATION:
		var decay := 1.0 - t / FALL_SHAKE_DURATION
		decay *= decay
		camera.offset = Vector2(
			FALL_SHAKE_AMP * 0.6 * decay * sin(t * 47.0),
			FALL_SHAKE_AMP * decay * sin(t * 59.0))
	elif t < FALL_HIDE_END:
		camera.offset = Vector2.ZERO
	# Golden trail: on during phase B only, off afterwards.
	_fall_death_trail.emitting = t >= FALL_INTRO_END and t < FALL_LOOP_END
	# Phase C: gradual opacity fade and trail reduction.
	if t >= FALL_LOOP_END:
		var fade := clampf((t - FALL_LOOP_END) / (FALL_HIDE_END - FALL_LOOP_END), 0.0, 1.0)
		hero.modulate.a = 1.0 - fade
	if t >= FALL_HIDE_END:
		hero.visible = false
		hero.modulate.a = 0.0
	# Subtle magical disappearance sound during the fade (synced
	# with the hero disappearing, not after it).
	if t >= 0.6 and not _fall_death_sfx_played:
		_fall_death_sfx_played = true
		if _can_play():
			_play_sfx("VictorySparkle")
	# Cover the camera relocation during the last part of a story fall.
	if veil:
		veil.color.a = smoothstep(FALL_HIDE_END, FALL_TOTAL, t)
	if t >= FALL_TOTAL:
		_fall_death_active = false

func _process(delta: float) -> void:
	_update_ambience(delta)
	if impact:
		impact.advance(delta)
	if _land_offset != 0.0:
		_land_offset = move_toward(_land_offset, 0.0, delta * 40.0)
		if impact:
			camera.impact_offset(Vector2(0, _land_offset))
		else:
			camera.offset.y = _land_offset
	if _fall_death_active:
		_fall_death_time += delta
		_update_fall_death(delta)
	if layout.level != Sim.STORY and not reduced_motion:
		# Stone bob is visual only; the AnimatedSprite keeps its shine loop.
		var bob := sin(Time.get_ticks_msec() / 1000.0 * 1.4) * 3.0
		stone.position.y = _stone_base_y + bob
		stone_fx.position.y = _stone_base_y + bob

func prepare_encounter() -> void:
	if magic:
		magic.hide()
	hero_fx.stop_squash()
	hero.scale = Vector2.ONE * 82 / 444
	hero.offset = Vector2(0, -196)
	hero.play(&"idle")
	_sfx("Footstep").stop()
	_was_running = false
	_steps_since_footstep = 0
	hero_fx.present(hero.position, -1.0 if hero.flip_h else 1.0, true, false, false, false, 1.0)


func restore_story(env: Sim) -> void:
	if magic:
		magic.bursts.clear()
	if traps:
		traps.voice.stop()
	cancel_fall_death()
	_fog_reset()
	_reset_fall_death_visual()
	_fall_death_trail.visible = false
	_prev_gaps = env.gaps
	_prev.steps = env.steps
	_camera_snap_pending = true
	render(env)
	_set_loop_volumes(env.x)
	if veil and veil.color.a > 0:
		return_fade = veil.create_tween().set_trans(Tween.TRANS_SINE)
		return_fade.tween_property(veil, "color:a", 0.0, 0.12 if reduced_motion else 0.24)


func render(env: Sim) -> void:
	var half := view.x * 0.5
	var step_edge := env.steps != int(_prev["steps"])
	var was_grounded: bool = _prev["grounded"]
	var prev_vx: float = _prev["vx"]
	var prev_vy: float = _prev["vy"]
	# --- camera presentation (never feeds back into the simulation) ---
	# ResponsiveCamera owns zoom/look-ahead/dead-zones/clamping and
	# smooths in its own _process; render() only feeds it a target.
	var snap_now := _camera_snap_pending or env.steps == 0
	if camera and camera.has_method("set_follow_target"):
		camera.call("set_follow_target", Vector2(env.x, env.y), env.vx, env.grounded, maxi(playback_speed, 1), snap_now)
	if snap_now:
		_camera_snap_pending = false
	view = camera_visible_size()
	if magic:
		var bolt := env.hazards.bolt
		magic.visible = not env.is_terminal()
		if env.steps == 0:
			magic.bursts.clear()
		magic.sync(step_edge, reduced_motion)
		if step_edge and magic.visible:
			if bolt.cooldown == bolt.COOLDOWN:
				_play_sfx("BoltCast")
			if bolt.impacts:
				_play_sfx("BoltImpact")
				if not reduced_motion and (not impact or impact.kind == &""):
					_land_offset = -1.4
			if bolt.defeated:
				_play_sfx("EnemyDefeat")
	if traps:
		traps.sync(env.steps, camera.get_screen_center_position().x,
			view.x, reduced_motion, 0.0, _can_play() and not env.is_terminal())
	if layout.level != Sim.CLASSIC:
		ambience.position.x = clampf(camera.position.x - Sim.WIDTH / 2, 0, layout.world_width - Sim.WIDTH)
	if not _fall_death_active:
		hero.position = Vector2(env.x, env.y if layout.level == Sim.EXPANDED else minf(env.y, Sim.HEIGHT - 12))
		if env.vx != 0.0:
			hero.flip_h = env.vx < 0
	stone.visible = layout.level != Sim.STORY and env.reason != "Goal"
	stone_fx.visible = stone.visible
	if env.steps == 0:
		_prev_gaps = env.gaps
		if camera and camera.has_method("reset_smoothing_state"):
			camera.call("reset_smoothing_state")
		for name_id in SFX_PLAYERS:
			_sfx(name_id).stop()
		_episode_started = false
		_fog_reset()
		_reset_fall_death_visual()
		_start_loops(env.x)
	# --- character presentation ---
	var terminal := env.is_terminal()
	if _fall_death_active:
		# The falling-death presentation owns the hero; idle, running,
		# jumping, normal falling and the ground collapse animation
		# must not override it.
		pass
	elif env.reason == "Goal" and layout.level == Sim.STORY:
		hero.play("idle")
	elif env.reason == "Goal":
		if camera and camera.has_method("begin_victory_zoom"):
			camera.call("begin_victory_zoom")
		hero.scale = Vector2.ONE * 82 / 362
		hero.offset = Vector2(60, -156)
		hero.play("win")
		if not _celebrated:
			_celebrated = true
			stone_fx.call("celebrate")
			hero_fx.call("burst", false, 1.0)
			hero_fx.call("ring_pulse")
			if _can_play():
				$Pickup.play()
				$VictorySparkle.play()
				$VictoryFanfare.play()
	elif terminal:
		if death_cause(env.reason) == "ravine":
			# Story contact deaths share the retry gate with ravine falls.
			_begin_fall_death(env)
		else:
			_play_defeat()
			if not _celebrated:
				_celebrated = true
				hero_fx.call("burst", true, 0.8)
				if env.reason == "Timeout":
					_play_sfx("Timeout")
	else:
		hero.scale = Vector2.ONE * 82 / 444
		hero.offset = Vector2(0, -196)
		var pose := "walk" if env.vx else "idle"
		if not env.grounded:
			pose = "rise" if env.vy < 0 else "fall"
		if magic and magic.state.frame() < 6:
			if hero.animation != &"cast":
				hero_fx.stop_squash()
			magic.pose(hero)
		else:
			if magic:
				hero.flip_h = magic.state.facing < 0
			hero.play(pose)
			if magic and not reduced_motion:
				if env.grounded and not was_grounded and step_edge:
					_landing_step = env.steps
					_landing_strength = clampf(prev_vy / 480.0, 0.0, 1.0)
				var stretch := 0.0
				if env.grounded:
					stretch = -0.08 * _landing_strength * (1 - smoothstep(0, 8, env.steps - _landing_step))
				elif env.vy < 0:
					stretch = -0.045 if env.vy == -390 else -env.vy * 0.0001
				hero.scale *= Vector2(1 - stretch, 1 + stretch)
	# --- transition-driven character effects (actual state edges only) ---
	if step_edge and not terminal and not _intro_active:
		var facing := -1.0 if hero.flip_h else 1.0
		var budget := 1.0 / float(maxi(playback_speed, 1))
		var now_running: bool = env.grounded and env.vx != 0.0
		if now_running and not _was_running:
			hero_fx.call("burst", true, 0.4)
		if magic and _was_running and env.grounded and not now_running and not reduced_motion:
			hero_fx.skid(signf(prev_vx))
			hero_fx.burst(true, 0.32)
		if env.grounded and prev_vx != 0.0 and env.vx != 0.0 and signf(prev_vx) != signf(env.vx):
			hero_fx.call("skid", facing)
			_play_sfx("Skid")
		if not was_grounded and env.grounded:
			var strength := clampf(absf(prev_vy) / 450.0, 0.0, 1.0)
			if impact and not reduced_motion:
				impact.pulse(roundi(8 + strength * 12))
			_play_sfx("Land")
			hero_fx.call("burst", true, strength)
			if not magic:
				hero_fx.call("squash_on", hero, strength * (0.4 if reduced_motion else 1.0))
			if (layout.level != Sim.EXPANDED and prev_vy > LAND_SHAKE_VY
					and not reduced_motion and (not impact or impact.kind == &"")):
				_land_offset = 2.5 * strength
		if env.vy == -390.0:
			if impact and not reduced_motion:
				impact.pulse(35, false, true)
			_play_sfx("Jump")
			hero_fx.call("burst", true, 0.65)
			hero_fx.call("ring_pulse")
		if env.gaps > _prev_gaps:
			_play_sfx("GapCleared")
		_prev_gaps = env.gaps
		if env.grounded:
			_steps_since_grounded = 0
			_whistled = false
			if not magic and env.vx != 0.0:
				_steps_since_footstep += 1
				if _steps_since_footstep >= FOOTSTEP_STEPS:
					_steps_since_footstep = 0
					_play_sfx("Footstep")
			else:
				_steps_since_footstep = 0
		else:
			_steps_since_grounded += 1
			_steps_since_footstep = 0
			if _steps_since_grounded >= OFF_GROUND_STEPS and not _whistled and env.vy > 20.0:
				_whistled = true
				_play_sfx("FallingWhistle")
		if not _episode_started and env.steps > 0:
			_episode_started = true
			_play_sfx("EpisodeStart")
		_set_loop_volumes(env.x)
		_was_running = now_running
		hero_fx.call("present", hero.position, facing, env.grounded, env.vx != 0.0, env.vy < -20.0, env.vy > 20.0, budget)
		if hero.animation == &"cast":
			hero_fx.casting = true
			hero_fx.staff_tip(BoltView.TIPS[hero.frame] * Vector2(facing, 1))
	_prev = {"grounded": env.grounded, "vy": env.vy, "vx": env.vx, "steps": env.steps, "reason": env.reason}