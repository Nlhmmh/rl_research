extends RefCounted
## Visual-overhaul quality presets (presentation only; never read by the
## simulator). main.gd sets the tier from the user://settings.cfg value
## "effects_quality" ("Low"/"Medium"/"High", default Medium) and from the
## Reduced-motion toggle. forest.gd pushes it into every component via
## apply_quality(). Decorative randomness must use its own RandomNumberGenerator
## here -- never the global RNG, so training stays reproducible.

const LOW := 0
const MEDIUM := 1
const HIGH := 2

static var rng := RandomNumberGenerator.new()

static func _static_init() -> void:
	rng.seed = 0x5EED + 20261226

static func tier_name(tier: int) -> String:
	return ["Low", "Medium", "High"][clampi(tier, 0, 2)]

static func from_setting(value: Variant) -> int:
	match str(value):
		"Low": return LOW
		"High": return HIGH
		_: return MEDIUM

# Per-tier knobs. Array index = tier.
static func ambient_particles(tier: int) -> int:
	return [10, 26, 44][clampi(tier, 0, 2)]

static func petal_amount(tier: int) -> int:
	return [4, 10, 16][clampi(tier, 0, 2)]

static func mist_layers(tier: int) -> int:
	return [1, 3, 4][clampi(tier, 0, 2)]

static func sun_rays_on(tier: int) -> bool:
	return tier >= MEDIUM

static func wildlife_on(tier: int) -> bool:
	return tier >= MEDIUM

static func decor_on(tier: int) -> bool:
	return tier >= MEDIUM

static func hero_particles(tier: int) -> int:
	return [6, 12, 20][clampi(tier, 0, 2)]

static func particle_scale(tier: int) -> float:
	return [0.7, 1.0, 1.25][clampi(tier, 0, 2)]

static func glow_alpha(tier: int) -> float:
	return [0.4, 0.7, 1.0][clampi(tier, 0, 2)]

static func wind_strength() -> float:
	return 14.0
