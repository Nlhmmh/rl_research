extends Node2D
## Zawgyi presentation-only feedback, driven by forest.gd from real env
## snapshots/transitions. Never writes simulation state, never allocates
## nodes per frame, counts capped by effects quality + playback speed.
## Fixed pools only.

const Fx = preload("res://scripts/fx_config.gd")
const Tx = preload("res://scripts/fx_textures.gd")

const DUST := Color("a8895f66")
const MAGIC := Color("FFD98A")
const SPIRIT := Color("89e6b8")

var tier := Fx.MEDIUM
var reduced := false
var casting := false

var _run_dust: CPUParticles2D
var _burst: CPUParticles2D
var _magic_burst: CPUParticles2D
var _trail: CPUParticles2D
var _sparks: CPUParticles2D
var _staff_glow: Sprite2D
var _ring: Sprite2D
var _ring_tween: Tween
var _squash_tween: Tween
var _time := 0.0

const STAFF_TIP := Vector2(21, -70)

func _ready() -> void:
	z_index = 8
	_staff_glow = Tx.glow_sprite(MAGIC, 26.0, 0.5)
	_staff_glow.position = STAFF_TIP
	add_child(_staff_glow)
	_run_dust = _make("RunDust", DUST, 5, 0.55)
	_run_dust.direction = Vector2(-1, -0.25)
	_run_dust.spread = 35.0
	_run_dust.gravity = Vector2(0, 60)
	_run_dust.initial_velocity_min = 14.0
	_run_dust.initial_velocity_max = 30.0
	_run_dust.scale_amount_min = 0.04
	_run_dust.scale_amount_max = 0.09
	_run_dust.damping_min = 18.0
	_run_dust.damping_max = 42.0
	_run_dust.angular_velocity_min = -12.0
	_run_dust.angular_velocity_max = 12.0
	_run_dust.texture = Tx.glow()
	_run_dust.emitting = false
	add_child(_run_dust)
	_burst = _make("Burst", DUST, 6, 0.55)
	_burst.direction = Vector2(0, -1)
	_burst.spread = 72.0
	_burst.gravity = Vector2(0, 160)
	_burst.initial_velocity_min = 30.0
	_burst.initial_velocity_max = 70.0
	_burst.scale_amount_min = 0.05
	_burst.scale_amount_max = 0.11
	_burst.damping_min = 22.0
	_burst.damping_max = 48.0
	_burst.texture = Tx.glow()
	_burst.one_shot = true
	_burst.emitting = false
	add_child(_burst)
	_magic_burst = _make("MagicBurst", MAGIC, 6, 0.7)
	_magic_burst.direction = Vector2(0, -1)
	_magic_burst.spread = 180.0
	_magic_burst.gravity = Vector2(0, -30)
	_magic_burst.initial_velocity_min = 25.0
	_magic_burst.initial_velocity_max = 80.0
	_magic_burst.scale_amount_min = 0.03
	_magic_burst.scale_amount_max = 0.07
	_magic_burst.damping_min = 10.0
	_magic_burst.damping_max = 26.0
	_magic_burst.texture = Tx.glow()
	_magic_burst.one_shot = true
	_magic_burst.emitting = false
	add_child(_magic_burst)
	_trail = _make("Trail", MAGIC, 6, 0.4)
	_trail.direction = Vector2(0, 1)
	_trail.spread = 25.0
	_trail.gravity = Vector2.ZERO
	_trail.initial_velocity_min = 8.0
	_trail.initial_velocity_max = 18.0
	_trail.scale_amount_min = 0.025
	_trail.scale_amount_max = 0.055
	_trail.texture = Tx.glow()
	_trail.emitting = false
	add_child(_trail)
	_sparks = _make("StaffSparks", SPIRIT, 3, 1.1)
	_sparks.position = STAFF_TIP
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 180.0
	_sparks.gravity = Vector2(0, -12)
	_sparks.initial_velocity_min = 6.0
	_sparks.initial_velocity_max = 16.0
	_sparks.scale_amount_min = 0.025
	_sparks.scale_amount_max = 0.06
	_sparks.texture = Tx.glow()
	add_child(_sparks)
	_ring = Tx.glow_sprite(Color("FFD98A"), 64.0, 0.0)
	_ring.position = Vector2(0, -18)
	add_child(_ring)
	apply_quality(tier, reduced)

func _make(e_name: String, tint: Color, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = e_name
	p.amount = amount
	p.lifetime = lifetime
	p.color_ramp = _ramp()
	p.color = tint
	return p

func _ramp() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
	return g

func apply_quality(new_tier: int, is_reduced: bool) -> void:
	tier = new_tier
	reduced = is_reduced
	if not is_node_ready():
		return
	var budget := float(Fx.hero_particles(tier)) / 12.0
	if is_reduced:
		budget *= 0.4
	_run_dust.amount = maxi(2, roundi(5.0 * budget))
	_burst.amount = maxi(3, roundi(6.0 * budget))
	_magic_burst.amount = maxi(3, roundi(6.0 * budget))
	_trail.amount = maxi(2, roundi(6.0 * budget))
	_sparks.amount = maxi(1, roundi(3.0 * budget))
	_staff_glow.modulate.a = 0.5 * Fx.glow_alpha(tier) * (0.4 if is_reduced else 1.0)

func stop_squash() -> void:
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()

func staff_tip(tip: Vector2 = STAFF_TIP) -> void:
	_staff_glow.position = tip
	_sparks.position = tip

func present(pos: Vector2, facing: float, grounded: bool, moving: bool, rising: bool, falling: bool, budget: float) -> void:
	casting = false
	position = pos
	staff_tip(Vector2(STAFF_TIP.x * facing, STAFF_TIP.y))
	_run_dust.position = Vector2(-facing * 4.0, 0)
	_run_dust.direction = Vector2(-facing, -0.65)
	_run_dust.emitting = grounded and moving and budget > 0.3
	_trail.position = Vector2(0, -26)
	_trail.emitting = rising and budget > 0.5
	_trail.emitting = _trail.emitting or (falling and budget > 0.8)
	_sparks.emitting = budget > 0.3

func burst(at_feet: bool, strength: float) -> void:
	_burst.position = Vector2(0, 0 if at_feet else -30)
	_burst.restart()
	if strength > 0.55:
		_magic_burst.position = _burst.position
		_magic_burst.restart()

func skid(facing: float) -> void:
	_run_dust.position = Vector2(facing * 6.0, 0)
	_run_dust.direction = Vector2(facing, -0.35)
	_run_dust.restart()
	_run_dust.emitting = false

func ring_pulse() -> void:
	if _ring_tween and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring.scale = Vector2.ONE * 0.4
	_ring.modulate.a = 0.55 * Fx.glow_alpha(tier)
	if reduced:
		_ring.modulate.a = 0.2
		return
	_ring_tween = create_tween().set_parallel(true)
	_ring_tween.tween_property(_ring, "scale", Vector2.ONE * 2.4, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ring_tween.tween_property(_ring, "modulate:a", 0.0, 0.7)

func squash_on(hero: Node2D, amount: float) -> void:
	stop_squash()
	var base := hero.scale
	hero.scale = Vector2(base.x * (1.0 + amount * 0.35), base.y * (1.0 - amount * 0.35))
	if reduced:
		hero.scale = base
		return
	_squash_tween = create_tween()
	_squash_tween.tween_property(hero, "scale", base, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func reset_effects() -> void:
	casting = false
	_run_dust.emitting = false
	_trail.emitting = false
	_burst.emitting = false
	_magic_burst.emitting = false
	if _ring_tween and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring.modulate.a = 0.0
	stop_squash()

func _process(delta: float) -> void:
	_time += delta
	if not reduced:
		var pulse := 0.5 + 0.5 * sin(_time * 2.4)
		_staff_glow.modulate.a = (0.92 if casting else 0.32 + 0.22 * pulse) * Fx.glow_alpha(tier)
		_staff_glow.scale = Vector2.ONE * (0.36 + 0.07 * pulse)

func awaken_staff() -> void:
	if reduced or DisplayServer.get_name() == "headless":
		return
	var light := Tx.glow_sprite(Color("ffdb75"), 68, 0.0)
	light.position = _staff_glow.position
	add_child(light)
	var flash := light.create_tween().set_trans(Tween.TRANS_SINE)
	flash.tween_property(light, "modulate:a", 0.88, 0.22)
	flash.tween_property(light, "modulate:a", 0.0, 0.52)
	flash.tween_callback(light.queue_free)
	if tier > Fx.LOW:
		_magic_burst.position = light.position
		_magic_burst.restart()
