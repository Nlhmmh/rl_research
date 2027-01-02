extends Node2D
## Living-forest ambience inside the flattened backdrop: fireflies, drifting
## leaves/petals, layered mist, sun rays, drifting cloud wisps, waterfall
## shimmer overlays and decorative wildlife. All decorative -- own RNG,
## bounded counts, disabled/low tiers shrink gracefully. Never touches the
## simulator. Coordinates are level space (1550x540), drawn behind platforms.

const Sim = preload("res://scripts/environment.gd")
const Fx = preload("res://scripts/fx_config.gd")
const Tx = preload("res://scripts/fx_textures.gd")
const FLOCK_FRAMES: Array[Texture2D] = [
	preload("res://assets/creatures/flock-frame-0.png"),
	preload("res://assets/creatures/flock-frame-1.png"),
	preload("res://assets/creatures/flock-frame-2.png"),
	preload("res://assets/creatures/flock-frame-3.png"),
]
# Reserved story character (teal-gold songbird, raw_assets + assets/creatures/
# songbird-frame-*.png) is intentionally NOT spawned as ambient wildlife.

const GOLD := Color("FFD98A")
const PALE_GREEN := Color("B8E6A3")
const IVORY := Color("FFF1C2")
const PETAL := Color("E9A6BC")
const LEAF := Color("7FB86B")
const MIST := Color("A8D8E8")
const SUN := Color("EBD5A0")

var tier := Fx.MEDIUM
var reduced := false
var _rng: RandomNumberGenerator
var _fireflies: CPUParticles2D
var _petals: CPUParticles2D
var _leaves: CPUParticles2D
var _mist_root: Node2D
var _mist_bands: Array = []
var _rays: Array = []
var _clouds: Array = []
var _waterfalls: Array = []
var _wildlife: Array = []
var _time := 0.0

# Waterfall centres measured in forest-near.png (2172x724, scaled to
# 1550x540). Convert x to the uniform 3:1 sheet coordinates.
const FALLS := [Vector2(148, 378), Vector2(1290, 278)]

func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 0xA17B + 77
	var story: bool = get_parent().layout.level == Sim.EXPANDED or (
		get_parent().layout.level == Sim.STORY and DisplayServer.get_name() != "headless")
	if not story:
		_build_fireflies()
	_build_petals()
	if not story:
		_build_mist()
		_build_rays()
	_build_clouds()
	if not story:
		_build_waterfalls()
	_build_wildlife(not story)
	apply_quality(tier, reduced)

func _ready_rng() -> RandomNumberGenerator:
	return _rng

# --- fireflies -------------------------------------------------------------
func _build_fireflies() -> void:
	var p := CPUParticles2D.new()
	p.name = "Fireflies"
	p.amount = 44
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(Sim.WIDTH * 0.5, Sim.HEIGHT * 0.42)
	p.position = Vector2(Sim.WIDTH * 0.5, Sim.HEIGHT * 0.55)
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 12.0
	p.angular_velocity_min = -14.0
	p.angular_velocity_max = 14.0
	p.linear_accel_min = -6.0
	p.linear_accel_max = 6.0
	p.damping_min = 0.0
	p.damping_max = 0.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	p.texture = Tx.spark()
	p.color_ramp = _alpha_ramp(0.0, 0.85, 1.0, 0.0)
	p.color = GOLD
	p.z_index = 4
	add_child(p)
	_fireflies = p
	# A second, sparser layer nearer the canopy floor in pale green.
	var q := CPUParticles2D.new()
	q.name = "FirefliesLow"
	q.amount = 18
	q.lifetime = 9.0
	q.preprocess = 9.0
	q.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	q.emission_rect_extents = Vector2(Sim.WIDTH * 0.5, 120)
	q.position = Vector2(Sim.WIDTH * 0.5, 330)
	q.direction = Vector2(0, -1)
	q.spread = 180.0
	q.gravity = Vector2.ZERO
	q.initial_velocity_min = 3.0
	q.initial_velocity_max = 8.0
	q.angular_velocity_min = -10.0
	q.angular_velocity_max = 10.0
	q.scale_amount_min = 0.5
	q.scale_amount_max = 1.2
	q.texture = Tx.spark()
	q.color_ramp = _alpha_ramp(0.0, 0.6, 0.8, 0.0)
	q.color = PALE_GREEN
	q.z_index = 4
	add_child(q)

func _alpha_ramp(a0: float, a1: float, a2: float, a3: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([
		Color(1, 1, 1, a0), Color(1, 1, 1, a1), Color(1, 1, 1, a2), Color(1, 1, 1, a3)])
	return g

# --- leaves & petals --------------------------------------------------------
func _build_petals() -> void:
	_petals = _drift_emitter("Petals", PETAL, 16, 6.0)
	_leaves = _drift_emitter("Leaves", LEAF, 12, 8.0)

func _drift_emitter(e_name: String, tint: Color, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = e_name
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(Sim.WIDTH * 0.5, 30)
	p.position = Vector2(Sim.WIDTH * 0.5, -10)
	p.direction = Vector2(0.25, 1)
	p.spread = 22.0
	p.gravity = Vector2(0, 16)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 30.0
	p.angular_velocity_min = -70.0
	p.angular_velocity_max = 70.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.5
	p.texture = Tx.petal(Color(tint, 1))
	p.color_ramp = _alpha_ramp(0.0, 0.9, 0.9, 0.0)
	p.color = tint
	p.z_index = 6
	add_child(p)
	return p

# --- mist -------------------------------------------------------------------
func _build_mist() -> void:
	_mist_root = Node2D.new()
	_mist_root.name = "Mist"
	_mist_root.z_index = 3
	add_child(_mist_root)
	# y, height, alpha, speed, tint -- bands sit between painted layers and
	# below the platforms; never over the play corridor centre.
	var bands := [
		[300.0, 46.0, 0.16, 3.0, Color("A8D8E8")],
		[372.0, 56.0, 0.20, 5.0, Color("BFE6D2")],
		[452.0, 64.0, 0.26, 7.0, Color("A8D8E8")],
		[508.0, 40.0, 0.30, 9.0, Color("CDEBD8")],
	]
	for i in bands.size():
		var cfg: Array = bands[i]
		var band := Node2D.new()
		band.name = "MistBand%d" % i
		band.position = Vector2(0, cfg[0])
		band.set_meta("speed", cfg[3])
		band.set_meta("base_alpha", cfg[2])
		_mist_root.add_child(band)
		_mist_bands.append(band)
		for k in range(-1, 3):
			var s := Sprite2D.new()
			s.texture = Tx.mist_puff()
			s.centered = true
			s.scale = Vector2(cfg[1] * 14.0 / 256.0, cfg[1] / 64.0)
			s.position = Vector2(Sim.WIDTH * 0.5 + float(k) * Sim.WIDTH * 0.92 + float(i) * 131.0, _rng.randf_range(-10, 10))
			s.modulate = Color(cfg[4], cfg[2])
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			band.add_child(s)

# --- sun rays ---------------------------------------------------------------
func _build_rays() -> void:
	# Long soft quads of warm light leaning with the painting's canopy light,
	# behind everything gameplay-facing. Opacity breathes slowly.
	for i in 5:
		var holder := Node2D.new()
		holder.name = "SunRay%d" % i
		holder.position = Vector2(180 + i * 270 + _rng.randf_range(-30, 30), -60)
		holder.rotation_degrees = 18.0
		holder.set_meta("phase", _rng.randf_range(0, TAU))
		add_child(holder)
		var s := Sprite2D.new()
		s.texture = Tx.glow()
		s.centered = true
		s.scale = Vector2(0.9, 7.0)
		s.position = Vector2(0, 220)
		s.modulate = Color(SUN, 0.05)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		holder.add_child(s)
		_rays.append(holder)

# --- clouds (independent drifts over the painted sky) -----------------------
func _build_clouds() -> void:
	for i in 4:
		var c := Node2D.new()
		c.name = "CloudWisp%d" % i
		c.position = Vector2(_rng.randf_range(0, Sim.WIDTH), 40 + i * 26)
		c.set_meta("speed", _rng.randf_range(2.0, 6.0))
		$"../DistantBackground/Sky".add_child(c)
		var s := Sprite2D.new()
		s.texture = Tx.mist_puff()
		s.centered = true
		s.scale = Vector2(_rng.randf_range(1.1, 1.9), _rng.randf_range(0.32, 0.5))
		s.modulate = Color(1, 1, 1, 0.34)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		c.add_child(s)
		_clouds.append(c)

# --- waterfalls -------------------------------------------------------------
func _build_waterfalls() -> void:
	var layer := $"../MidgroundBackground/ForestNear/WaterfallLayer" as Node2D
	for i in FALLS.size():
		var base: Vector2 = FALLS[i]
		var root := Node2D.new()
		root.name = "Waterfall%d" % i
		root.position = Vector2(base.x * 3.0 * Sim.HEIGHT / Sim.WIDTH, base.y)
		root.z_index = 0
		layer.add_child(root)
		# Falling droplet streaks localised to the painted cascade.
		var streaks := CPUParticles2D.new()
		streaks.local_coords = true
		streaks.name = "Streaks"
		streaks.amount = 22
		streaks.lifetime = 0.55
		streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		streaks.emission_rect_extents = Vector2(16, 4)
		streaks.direction = Vector2(0, 1)
		streaks.spread = 7.0
		streaks.gravity = Vector2.ZERO
		streaks.initial_velocity_min = 90.0
		streaks.initial_velocity_max = 140.0
		streaks.scale_amount_min = 1.4
		streaks.scale_amount_max = 2.6
		streaks.texture = Tx.spark()
		streaks.color = Color("DFF4FF", 0.55)
		streaks.color_ramp = _alpha_ramp(0.0, 0.8, 0.8, 0.0)
		root.add_child(streaks)
		# Base mist puff + splash sparks.
		var mist := Sprite2D.new()
		mist.texture = Tx.mist_puff()
		mist.centered = true
		mist.position = Vector2(0, 62)
		mist.scale = Vector2(0.34, 0.3)
		mist.modulate = Color("DFF4FF", 0.4)
		mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		root.add_child(mist)
		var splash := CPUParticles2D.new()
		splash.local_coords = true
		splash.name = "Splash"
		splash.amount = 8
		splash.lifetime = 0.4
		splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		splash.emission_rect_extents = Vector2(15, 2)
		splash.position = Vector2(0, 64)
		splash.direction = Vector2(0, -1)
		splash.spread = 55.0
		splash.gravity = Vector2(0, 260)
		splash.initial_velocity_min = 18.0
		splash.initial_velocity_max = 40.0
		splash.scale_amount_min = 0.5
		splash.scale_amount_max = 1.1
		splash.texture = Tx.spark()
		splash.color = Color("EAF9FF", 0.8)
		root.add_child(splash)
		_waterfalls.append(root)

# --- wildlife (decorative only) ---------------------------------------------
func _build_wildlife(include_butterflies: bool) -> void:
	# Butterflies: two soft-sprite wanderers near the flower bands.
	for i in range(2 if include_butterflies else 0):
		var b := Node2D.new()
		b.name = "Butterfly%d" % i
		# The ambience layer follows the camera. Keep flower patches in world space.
		b.top_level = true
		b.z_index = 7
		b.set_meta("kind", "butterfly")
		b.set_meta("phase", _rng.randf_range(0, TAU))
		b.set_meta("home", Vector2(300 + i * 700, 392))
		add_child(b)
		for wing in [-1.0, 1.0]:
			var w := Sprite2D.new()
			w.texture = Tx.petal(Color("F2B8C6" if i == 0 else "BFE3FF"))
			w.centered = true
			w.scale = Vector2.ONE * 0.8
			w.position = Vector2(wing * 3.0, 0)
			w.set_meta("side", wing)
			b.add_child(w)
		_wildlife.append(b)
	# Distant flock: animated teal birds on the far-mountain parallax layer.
	for i in 2:
		var flock := Node2D.new()
		flock.name = "Flock%d" % i
		flock.z_index = 1
		flock.set_meta("kind", "flock")
		flock.set_meta("speed", _rng.randf_range(14.0, 20.0))
		flock.set_meta("phase", _rng.randf_range(0, TAU))
		flock.position = Vector2(660.0 + i * 400.0, 90.0 + i * 30.0)
		flock.modulate.a = 1.0 - i * 0.12
		var layer := $"../DistantBackground/MountainsFar/FlockLayer" as Node2D
		layer.add_child(flock)
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = SpriteFrames.new()
		sprite.sprite_frames.add_animation("fly")
		sprite.sprite_frames.set_animation_speed("fly", 6.0)
		sprite.sprite_frames.set_animation_loop("fly", true)
		for frame: Texture2D in FLOCK_FRAMES:
			sprite.sprite_frames.add_frame("fly", frame)
		sprite.scale = Vector2.ONE * (0.16 - i * 0.04)
		sprite.play("fly")
		flock.add_child(sprite)
		_wildlife.append(flock)

## Apparent-size guard for decorative world-space particles: counter the
## responsive camera zoom so sparkles/petals keep their design size.
func fx_zoom_inverse() -> float:
	var cam := get_parent().get_node_or_null("Camera") as Camera2D
	if cam != null and cam.zoom.x > 0.0:
		return 1.0 / cam.zoom.x
	return 1.0


func apply_quality(new_tier: int, is_reduced: bool) -> void:
	tier = new_tier
	reduced = is_reduced
	if not is_node_ready():
		return
	var mult := 0.35 if is_reduced else 1.0
	if is_instance_valid(_fireflies):
		_fireflies.amount = int(round(float(Fx.ambient_particles(tier)) * mult))
		_fireflies.scale_amount_min = 0.18 * Fx.particle_scale(tier) * fx_zoom_inverse()
		_fireflies.scale_amount_max = 0.45 * Fx.particle_scale(tier) * fx_zoom_inverse()
	var low := get_node_or_null("FirefliesLow") as CPUParticles2D
	if low:
		low.amount = int(round(float(Fx.ambient_particles(tier)) * 0.7 * mult))
		low.scale_amount_min = 0.15 * Fx.particle_scale(tier) * fx_zoom_inverse()
		low.scale_amount_max = 0.35 * Fx.particle_scale(tier) * fx_zoom_inverse()
	if _petals:
		_petals.amount = int(round(float(Fx.petal_amount(tier)) * mult))
		_petals.scale_amount_min = 0.45 * fx_zoom_inverse()
		_petals.scale_amount_max = 0.85 * fx_zoom_inverse()
	if _leaves:
		_leaves.amount = int(round(float(Fx.petal_amount(tier)) * 0.6 * mult))
		_leaves.scale_amount_min = 0.3 * fx_zoom_inverse()
		_leaves.scale_amount_max = 0.65 * fx_zoom_inverse()
	for i in _mist_bands.size():
		(_mist_bands[i] as Node2D).visible = i < Fx.mist_layers(tier) or is_reduced and i == 0
	for r in _rays:
		(r as Node2D).visible = Fx.sun_rays_on(tier) and not is_reduced
	for w in _wildlife:
		(w as Node2D).visible = Fx.wildlife_on(tier) and not is_reduced
	for f in _waterfalls:
		(f as Node2D).visible = true

func _process(delta: float) -> void:
	_time += delta
	var wind := 0.0 if reduced else Fx.wind_strength()
	# Mist bands drift slowly and wrap across the level span.
	for band in _mist_bands:
		var b := band as Node2D
		if not b.visible:
			continue
		var speed: float = b.get_meta("speed") + wind * 0.12
		b.position.x = wrapf(b.position.x + speed * delta, 0.0, Sim.WIDTH * 0.92)
	for c in _clouds:
		var n := c as Node2D
		n.position.x = wrapf(n.position.x + float(n.get_meta("speed")) * delta, -160.0, Sim.WIDTH + 160.0)
	# Sun rays breathe.
	for r in _rays:
		var n := r as Node2D
		if not n.visible:
			continue
		var ph: float = n.get_meta("phase")
		var spr := n.get_child(0) as Sprite2D
		spr.modulate.a = 0.038 + 0.022 * (0.5 + 0.5 * sin(_time * 0.22 + ph)) * Fx.glow_alpha(tier)
	# Wildlife wander / cross.
	for w in _wildlife:
		var n := w as Node2D
		if not n.visible:
			continue
		var phase: float = n.get_meta("phase")
		if n.get_meta("kind") == "flock":
			var spr := n.get_child(0) as AnimatedSprite2D
			if reduced:
				if spr.is_playing():
					spr.pause()
			elif not spr.is_playing():
				spr.play()
			var mountain := n.get_parent() as Node2D
			var left := mountain.get_global_transform_with_canvas().affine_inverse().origin.x
			var width := get_viewport_rect().size.x / mountain.global_scale.x
			n.position.x = wrapf(n.position.x + float(n.get_meta("speed")) * delta, left - 45.0, left + width + 45.0)
			n.position.y = 105.0 + 16.0 * sin(phase) + 5.0 * sin(_time * 0.7 + phase)
			continue
		var flap := sin(_time * (9.0 if n.get_meta("kind") == "butterfly" else 5.0) + phase)
		for wing_node in n.get_children():
			var wing := wing_node as Sprite2D
			var side: float = wing.get_meta("side")
			wing.rotation = side * (0.25 + 0.55 * flap) if n.get_meta("kind") == "butterfly" else side * (0.2 + 0.35 * flap)
		if n.get_meta("kind") == "butterfly":
			var home: Vector2 = n.get_meta("home")
			n.position = home + Vector2(
				sin(_time * 0.31 + phase) * 110.0,
				sin(_time * 0.53 + phase * 2.0) * 26.0 + sin(_time * 1.7 + phase) * 5.0)
			n.rotation = cos(_time * 0.31 + phase) * 0.18
		else:
			n.position.x = wrapf(n.position.x + float(n.get_meta("speed")) * delta, -40.0, Sim.WIDTH + 40.0)
			n.position.y += sin(_time * 1.3 + phase) * 6.0 * delta


func set_story_wind(strength: float) -> void:
	for emitter: CPUParticles2D in [_leaves, _petals]:
		emitter.gravity.x = 5.0 * strength
