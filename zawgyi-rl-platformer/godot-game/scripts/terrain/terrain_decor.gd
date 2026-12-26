class_name TerrainDecor
extends Node2D
## RETIRED (complete-platform integration): superseded by terrain_renderer.gd
## one-sprite-per-segment rendering. Kept on disk for reference/recovery;
## not preloaded or built at runtime. Do not re-enable modular assembly.
## Small, correctly-proportioned decorations (character is ~82px tall):
## flowers/mushrooms 10-20px, ferns 15-25px, roots/vines BELOW the surface
## on cliff faces only, ruins low at the final segment. Nothing spans a
## ravine; mist is edge-faded and sits low (y~500) at subtle opacity.
## Presentation only, seeded RNG, gated by effects tier / Reduced motion.

const Sim = preload("res://scripts/environment.gd")
const Fx = preload("res://scripts/fx_config.gd")
const CHAR_H := 82.0

var tier := Fx.MEDIUM
var reduced := false
var _sway: Array = []
var _mists: Array = []

static func _at(tex: Texture2D, center: Vector2, target_h: float, alpha: float, tint: Color, flip: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * (target_h / tex.get_size().y)
	if flip:
		s.scale.x *= -1.0
	s.position = center
	s.modulate = Color(tint, alpha)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return s

static func build(assets: Dictionary, rng: RandomNumberGenerator, layers: Dictionary) -> TerrainDecor:
	var d := TerrainDecor.new()
	var A := func(k: String) -> Texture2D: return assets[k]
	# Surface vegetation (small; char-relative heights per spec table).
	if layers.get("vegetation", true):
		d._surface(d, A.call("flowers1"), Vector2(150, Sim.FLOOR_Y), CHAR_H * 0.16, 0.95, false, rng)
		d._surface(d, A.call("moss"), Vector2(215, Sim.FLOOR_Y), CHAR_H * 0.13, 0.95, true, rng)
		d._surface(d, A.call("fern1"), Vector2(480, Sim.FLOOR_Y), CHAR_H * 0.26, 0.95, false, rng)
		d._surface(d, A.call("mushrooms"), Vector2(820, Sim.FLOOR_Y), CHAR_H * 0.16, 0.9, false, rng)
		d._surface(d, A.call("fern2"), Vector2(960, Sim.FLOOR_Y), CHAR_H * 0.24, 0.92, true, rng)
		d._surface(d, A.call("flowers1"), Vector2(1340, Sim.FLOOR_Y), CHAR_H * 0.15, 0.92, true, rng)
	# Roots against the segment-3 cliff face, below the walk line.
	if layers.get("roots", true):
		d.add_child(_at(A.call("roots"), Vector2(880, Sim.FLOOR_Y + 95), CHAR_H * 1.05, 0.95, Color.WHITE, false))
	# Hanging vines from gap lips, fully inside their own segment side.
	if layers.get("vines", true):
		for v in [[272.0, false], [353.0, true], [642.0, false], [723.0, true], [1042.0, false], [1133.0, true]]:
			var wpos := Vector2(float(v[0]), Sim.FLOOR_Y + 34)
			var vine := _at(A.call("vines"), wpos, 68.0, 0.88, Color.WHITE, bool(v[1]))
			d.add_child(vine)
			d._sway.append({"node": vine, "phase": rng.randf_range(0.0, TAU)})
	# Ruins: low, near the final sanctuary, clear of the goal sightline.
	if layers.get("ruins", true):
		d._surface(d, A.call("ruins"), Vector2(1255, Sim.FLOOR_Y), 52.0, 0.9, false, rng, Color(0.94, 0.96, 0.94))
	# Ravine mist: cleaned asset, low, subtle, drifting; soft since the
	# source band itself fades at its edges after decontamination.
	if layers.get("mist", true):
		for gap in [[280.0, 345.0], [650.0, 715.0], [1050.0, 1125.0]]:
			var mid := (float(gap[0]) + float(gap[1])) * 0.5
			var m := _at(A.call("mist"), Vector2(mid, 508), 34.0, 0.42, Color(1, 1, 1), false)
			d.add_child(m)
			d._mists.append({"node": m, "base_x": mid, "phase": rng.randf_range(0.0, TAU)})
	return d

func _surface(parent: Node, tex: Texture2D, base: Vector2, target_h: float, alpha: float, flip: bool, rng: RandomNumberGenerator, tint := Color.WHITE) -> void:
	var s := _at(tex, Vector2(base.x, base.y - target_h * 0.5 + 3.0), target_h, alpha, tint, flip)
	parent.add_child(s)
	_sway.append({"node": s, "phase": rng.randf_range(0.0, TAU)})

func apply_quality(new_tier: int, is_reduced: bool) -> void:
	tier = new_tier
	reduced = is_reduced
	visible = visible and Fx.decor_on(tier) and not is_reduced  # never resurrect layers disabled in LAYERS
	set_process(visible)

func _process(_delta: float) -> void:
	if reduced or not visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for item in _sway:
		var n := item["node"] as Node2D
		if is_instance_valid(n):
			n.rotation = sin(t * 0.9 + float(item["phase"])) * 0.02
	for item in _mists:
		var n := item["node"] as Node2D
		if is_instance_valid(n):
			n.position.x = float(item["base_x"]) + sin(t * 0.1 + float(item["phase"])) * 10.0