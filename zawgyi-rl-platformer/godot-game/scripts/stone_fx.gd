extends Node2D
## Philosopher's Stone presentation layer: pulsing halo, orbiting sparks and
## an expanding ring. Visual only - goal position, collection check and
## collision live in environment.gd and are untouched.

const Fx = preload("res://scripts/fx_config.gd")
const Tx = preload("res://scripts/fx_textures.gd")

const GOLD := Color("FFD98A")

var tier := Fx.MEDIUM
var reduced := false

var _halo: Sprite2D
var _orbit: CPUParticles2D
var _ring: Sprite2D
var _ring_tween: Tween
var _time := 0.0

func _ready() -> void:
	z_index = 7
	_halo = Tx.glow_sprite(GOLD, 120.0, 0.34)
	_halo.position = Vector2(0, -22)
	add_child(_halo)
	_orbit = CPUParticles2D.new()
	_orbit.name = "Orbit"
	_orbit.amount = 14
	_orbit.lifetime = 2.6
	_orbit.position = Vector2(0, -22)
	_orbit.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_orbit.emission_ring_radius = 26.0
	_orbit.direction = Vector2(1, 0)
	_orbit.spread = 18.0
	_orbit.gravity = Vector2.ZERO
	_orbit.initial_velocity_min = 16.0
	_orbit.initial_velocity_max = 30.0
	_orbit.angular_velocity_min = -30.0
	_orbit.angular_velocity_max = 30.0
	_orbit.scale_amount_min = 0.6
	_orbit.scale_amount_max = 1.2
	_orbit.texture = Tx.spark()
	_orbit.color = GOLD
	add_child(_orbit)
	_ring = Tx.glow_sprite(GOLD, 60.0, 0.0)
	_ring.position = Vector2(0, -22)
	add_child(_ring)

func apply_quality(new_tier: int, is_reduced: bool) -> void:
	tier = new_tier
	reduced = is_reduced
	if not is_node_ready():
		return
	_orbit.amount = [6, 14, 22][tier] if not is_reduced else 5
	_halo.modulate.a = 0.34 * Fx.glow_alpha(tier) * (0.5 if is_reduced else 1.0)

func celebrate() -> void:
	if not is_node_ready() or not is_instance_valid(_ring):
		return
	if _ring_tween and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring.scale = Vector2.ONE * 0.5
	_ring.modulate.a = 0.7 * Fx.glow_alpha(tier)
	if reduced:
		return
	_ring_tween = create_tween().set_parallel(true)
	_ring_tween.tween_property(_ring, "scale", Vector2.ONE * 3.2, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ring_tween.tween_property(_ring, "modulate:a", 0.0, 0.9)

func _process(delta: float) -> void:
	_time += delta
	if reduced:
		return
	_halo.modulate.a = (0.26 + 0.12 * sin(_time * 1.6)) * Fx.glow_alpha(tier)
	_halo.scale = Vector2.ONE * (1.7 + 0.18 * sin(_time * 1.6))