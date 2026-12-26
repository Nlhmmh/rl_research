extends Node2D
## Presentation layer for the deterministic simulator (scripts/environment.gd
## is untouched). forest.gd renders snapshots, owns the camera presentation,
## and drives the visual-overhaul components from real state transitions:
## grounded/airborne edges, direction changes, run start, and terminal
## outcomes. Nothing here writes simulation state, and all decorative
## randomness lives in the fx_* components with their own RNGs.

const Sim = preload("res://scripts/environment.gd")
const Fx = preload("res://scripts/fx_config.gd")
const HERO = preload("res://assets/characters/zawgyi/spritesheet.png")
const VICTORY = preload("res://assets/characters/zawgyi/zawgyi_victory.png")
const DEFEAT = preload("res://assets/characters/zawgyi/defeat_nimation.png")
const TerrainRendererC = preload("res://scripts/terrain/terrain_renderer.gd")
const STONE = preload("res://assets/objects/philosopher-stone.png")
const EDGES := [0, 249, 497, 743, 989, 1238, 1478, 1715, 1950, 2172]
const FEET := [476, 477, 478, 478, 450, 441, 439, 440]

const LOOK_AHEAD := 56.0
const LOOK_SPEED := 90.0
const CAMERA_Y := 270.0
const LAND_SHAKE_VY := 300.0
const FOOTSTEP_STEPS := 14
const OFF_GROUND_STEPS := 10
const STONE_HUM_RANGE := 260.0
const FALLS_X := [148.0, 1290.0]
const FALLS_RANGE := 420.0
const SFX_PLAYERS := ["Pickup", "VictorySparkle", "VictoryFanfare", "Jump", "Land", "Footstep", "Skid", "Fall", "Timeout", "FallingWhistle", "GapCleared", "EpisodeStart"]
const LOOP_PLAYERS := ["WaterfallLoop", "BirdsLoop", "StoneHumLoop"]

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
var _look := 0.0
var _land_offset := 0.0
var _stone_base_y := 0.0
var _celebrated := false
var _intro_active := false
var _prev_gaps := 0
var _steps_since_grounded := 0
var _steps_since_footstep := 0
var _whistled := false
var _episode_started := false
var _effects_db := 0.0
var terrain: TerrainRenderer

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

func _ready() -> void:
	# Real multi-layer parallax from separated artwork (raw_assets ->
	# assets/backgrounds/parallax). Every layer is a full-frame 2172x724
	# sheet registered to the same composition; Parallax2D scroll_scale
	# gives genuine depth. Copies tile sideways so wide windows show no
	# edge. The old flattened backdrop is retired from the scene (kept
	# on disk for the menu/other uses).
	for layer_name in ["Sky", "MountainsFar", "MountainsTemple", "CanopyMist", "CanopyTeal", "ForestNear", "FoliageFrame"]:
		var art: Sprite2D = get_node(layer_name + "/Art")
		art.scale = Vector2(Sim.WIDTH, Sim.HEIGHT) / art.texture.get_size()
		for side: float in [-Sim.WIDTH, Sim.WIDTH]:
			var extra: Sprite2D = art.duplicate()
			extra.position = Vector2(side, 0)
			art.get_parent().add_child(extra)
	get_viewport().size_changed.connect(fit)
	fit()
	# Grounded terrain (presentation only): one complete platform sprite per
	# segment, surface line aligned to Sim.FLOOR_Y from measured anchors; see terrain/.
	terrain = TerrainRendererC.build($Platforms, $Decor)
	stone.sprite_frames = SpriteFrames.new()
	clip(stone, "shine", STONE, 0, 9, 8)
	_stone_base_y = Sim.FLOOR_Y - 17
	stone.position = Vector2(Sim.GOAL, _stone_base_y)
	stone.scale = Vector2.ONE * 36 / 272
	stone.play("shine")
	stone_fx.position = Vector2(Sim.GOAL, _stone_base_y)
	hero.sprite_frames = SpriteFrames.new()
	clip(hero, "idle", HERO, 0, 2, 2)
	clip(hero, "walk", HERO, 2, 4, 1 / 0.14)
	clip(hero, "rise", HERO, 6, 1, 6)
	clip(hero, "fall", HERO, 7, 1, 6)
	clip(hero, "win", VICTORY, 0, 8, 6, false)
	clip(hero, "lose", DEFEAT, 0, 8, 8, false)
	hero.frame_changed.connect(align_feet)
	for name_id in LOOP_PLAYERS:
		(_sfx(name_id).stream as AudioStreamMP3).loop = true
	apply_effects(effects_tier, reduced_motion)

## Quality + accessibility entry point. main.gd calls this whenever the
## effects-quality or reduced-motion settings change.
func apply_effects(tier: int, is_reduced: bool) -> void:
	effects_tier = tier
	reduced_motion = is_reduced
	if not is_node_ready():
		return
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
	camera.zoom = Vector2.ONE * (vp.y / Sim.HEIGHT)
	view = vp / camera.zoom.x

func align_feet() -> void:
	if hero.animation == &"lose":
		hero.offset.y = 256 - FEET[hero.frame]

func _sfx(name_id: String) -> AudioStreamPlayer:
	return get_node(name_id) as AudioStreamPlayer

func _can_play() -> bool:
	return DisplayServer.get_name() != "headless" and playback_speed == 1 and not _intro_active

func _play_sfx(name_id: String) -> void:
	if _can_play():
		_sfx(name_id).play()

func _set_loop_volumes(hero_x: float) -> void:
	# Ambient loops are presentation only: birds always faintly, waterfall
	# and stone hum fade in with proximity. Volumes ride the effects volume
	# already applied by main.gd (_audio), so only the proximity term is set.
	_sfx("BirdsLoop").volume_db = -24.0 + _effects_db
	var falls_near := 0.0
	for fall_x in FALLS_X:
		falls_near = maxf(falls_near, clampf(1.0 - absf(hero_x - fall_x) / FALLS_RANGE, 0.0, 1.0))
	_sfx("WaterfallLoop").volume_db = lerpf(-30.0, -10.0, falls_near) + _effects_db
	var stone_near := clampf(1.0 - absf(hero_x - Sim.GOAL) / STONE_HUM_RANGE, 0.0, 1.0)
	_sfx("StoneHumLoop").volume_db = lerpf(-30.0, -12.0, stone_near) + _effects_db

func set_effects_volume(db: float) -> void:
	_effects_db = db
	if is_node_ready():
		_set_loop_volumes(hero.position.x)

func _start_loops(hero_x: float) -> void:
	_set_loop_volumes(hero_x)
	for name_id in LOOP_PLAYERS:
		if not _sfx(name_id).playing and DisplayServer.get_name() != "headless":
			_sfx(name_id).play()

func set_intro_active(on: bool) -> void:
	_intro_active = on
	if on:
		hero_fx.call("reset_effects")
		camera.reset_smoothing()

func _fog_reset() -> void:
	_prev = {"grounded": true, "vy": 0.0, "vx": 0.0, "steps": -1, "reason": ""}
	_was_running = false
	_look = 0.0
	_land_offset = 0.0
	_celebrated = false
	_prev_gaps = 0
	_steps_since_grounded = 0
	_steps_since_footstep = 0
	_whistled = false
	hero_fx.call("reset_effects")
	camera.zoom = Vector2.ONE * (get_viewport_rect().size.y / Sim.HEIGHT) if get_viewport_rect().size.y > 0 else camera.zoom

func _process(delta: float) -> void:
	if _land_offset != 0.0:
		_land_offset = move_toward(_land_offset, 0.0, delta * 40.0)
		camera.offset.y = _land_offset
	if not _intro_active and not reduced_motion:
		# Stone bob is visual only; the AnimatedSprite keeps its shine loop.
		var bob := sin(Time.get_ticks_msec() / 1000.0 * 1.4) * 3.0
		stone.position.y = _stone_base_y + bob
		stone_fx.position.y = _stone_base_y + bob

func render(env: Sim) -> void:
	var half := view.x * 0.5
	var step_edge := env.steps != int(_prev["steps"])
	var was_grounded: bool = _prev["grounded"]
	var prev_vx: float = _prev["vx"]
	var prev_vy: float = _prev["vy"]
	# --- camera presentation (never feeds back into the simulation) ---
	var target_look := 0.0
	if env.vx != 0.0 and not reduced_motion:
		target_look = LOOK_AHEAD * signf(env.vx)
	_look = move_toward(_look, target_look, LOOK_SPEED / 60.0 if playback_speed == 1 else LOOK_SPEED * float(playback_speed) / 60.0)
	camera.position.x = (
		Sim.WIDTH * 0.5 if view.x >= Sim.WIDTH
		else clampf(env.x + _look, half, Sim.WIDTH - half))
	camera.position.y = CAMERA_Y if _intro_active else CAMERA_Y
	hero.position = Vector2(env.x, minf(env.y, Sim.HEIGHT - 12))
	hero.flip_h = env.vx < 0
	stone.visible = env.reason != "Goal"
	stone_fx.visible = env.reason != "Goal"
	if env.steps == 0:
		camera.reset_smoothing()
		camera.zoom = Vector2.ONE * (get_viewport_rect().size.y / Sim.HEIGHT) if get_viewport_rect().size.y > 0 else camera.zoom
		for name_id in SFX_PLAYERS:
			_sfx(name_id).stop()
		_episode_started = false
		_fog_reset()
		_start_loops(env.x)
	# --- character presentation ---
	var terminal := env.is_terminal()
	if env.reason == "Goal":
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
		hero.scale = Vector2.ONE * 82 / 512
		hero.play("lose")
		align_feet()
		if not _celebrated:
			_celebrated = true
			hero_fx.call("burst", true, 0.8)
			if env.reason == "Fall":
				_play_sfx("Fall")
			elif env.reason == "Timeout":
				_play_sfx("Timeout")
	else:
		hero.scale = Vector2.ONE * 82 / 444
		hero.offset = Vector2(0, -196)
		var pose := "walk" if env.vx else "idle"
		if not env.grounded:
			pose = "rise" if env.vy < 0 else "fall"
		hero.play(pose)
	# --- transition-driven character effects (actual state edges only) ---
	if step_edge and not terminal and not _intro_active:
		var facing := -1.0 if env.vx < 0 else 1.0
		var budget := 1.0 / float(maxi(playback_speed, 1))
		var now_running: bool = env.grounded and env.vx != 0.0
		if now_running and not _was_running:
			hero_fx.call("burst", true, 0.4)
		if env.grounded and prev_vx != 0.0 and env.vx != 0.0 and signf(prev_vx) != signf(env.vx):
			hero_fx.call("skid", facing)
			_play_sfx("Skid")
		if not was_grounded and env.grounded:
			var strength := clampf(absf(prev_vy) / 450.0, 0.0, 1.0)
			_play_sfx("Land")
			hero_fx.call("burst", true, strength)
			hero_fx.call("squash_on", hero, strength * (0.4 if reduced_motion else 1.0))
			if prev_vy > LAND_SHAKE_VY and not reduced_motion:
				_land_offset = 2.5
		if was_grounded and not env.grounded and env.vy < 0.0:
			_play_sfx("Jump")
			hero_fx.call("burst", true, 0.65)
			hero_fx.call("ring_pulse")
		if env.gaps > _prev_gaps:
			_play_sfx("GapCleared")
		_prev_gaps = env.gaps
		if env.grounded:
			_steps_since_grounded = 0
			_whistled = false
			if env.vx != 0.0:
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
	_prev = {"grounded": env.grounded, "vy": env.vy, "vx": env.vx, "steps": env.steps, "reason": env.reason}