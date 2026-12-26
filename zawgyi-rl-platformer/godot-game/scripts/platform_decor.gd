extends Node2D
## Decorative platform dressing generated from Sim.GROUND only (read-only):
## lush grass/moss clusters on top edges, hanging vine strands beneath the
## lip, and tiny glowing mushrooms. Uses the supplied soft-leaf artwork
## (assets/terrain/{grass-flowers,moss-garden,vines-*}.png, black-keyed to
## transparency) instead of procedural sprigs. Pure sprites -- no collision
## shape, kept below/above the tile art line so nothing reads as walkable.

const Sim = preload("res://scripts/environment.gd")
const Fx = preload("res://scripts/fx_config.gd")
const Tx = preload("res://scripts/fx_textures.gd")
const GRASS_FLOWERS := preload("res://assets/terrain/grass-flowers.png")
const MOSS := preload("res://assets/terrain/moss-garden.png")
const VINE_TEX := [
	preload("res://assets/terrain/vines-left.png"),
	preload("res://assets/terrain/vines-mid.png"),
	preload("res://assets/terrain/vines-right.png"),
]

var tier := Fx.MEDIUM
var reduced := false
var _rng: RandomNumberGenerator
var _sway: Array = []

func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 0xDEC0 + 9
	z_index = 1
	visible = false  # superseded by terrain/ (oversized double decor); scene node kept for apply_quality path
	for seg: Array in Sim.GROUND:
		_decorate_span(float(seg[0]), float(seg[1]))
	apply_quality(tier, reduced)
	for child in get_children(): child.visible = false

## Place a sprite by target height, anchored so its bottom sits at `base_y`.
func _place(tex: Texture2D, x: float, base_y: float, target_h: float, alpha: float, sway := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = true
	var scl := target_h / tex.get_size().y
	s.scale = Vector2.ONE * scl
	s.position = Vector2(x, base_y - target_h * 0.5)
	s.modulate = Color(1, 1, 1, alpha)
	s.flip_h = _rng.randf() < 0.5
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	if sway:
		_sway.append({"node": s, "phase": _rng.randf_range(0, TAU), "base": 0.0})
	return s

## Keep decor out of the spawn (x~80) and goal (x=1470) sightlines.
func _clear_of_ends(x: float) -> bool:
	return x > 210.0 and x < Sim.GOAL - 190.0

func _decorate_span(x0: float, x1: float) -> void:
	var span := x1 - x0
	if span < 60.0:
		return
	# Top-edge lush clusters: grass with flowers most spans, wide moss rarer.
	var n_top := int(span / 150.0)
	for i in n_top:
		var x := x0 + span * (float(i) + _rng.randf_range(0.3, 0.85)) / float(maxi(n_top, 1))
		if not _clear_of_ends(x):
			continue
		if _rng.randf() < 0.62:
			_place(GRASS_FLOWERS, x, Sim.FLOOR_Y + 5.0, _rng.randf_range(17.0, 25.0), 0.96, true)
		else:
			_place(MOSS, x, Sim.FLOOR_Y + 4.0, _rng.randf_range(15.0, 22.0), 0.95, true)
	# Hanging vines beneath the lip, tops tucked just under the tile edge.
	var n_vine := int(span / 170.0)
	for i in n_vine:
		var x := x0 + span * (float(i) + _rng.randf_range(0.25, 0.9)) / float(maxi(n_vine, 1))
		if not _clear_of_ends(x):
			continue
		var tex: Texture2D = VINE_TEX[_rng.randi_range(0, VINE_TEX.size() - 1)]
		var h := _rng.randf_range(48.0, 92.0)
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false # origin at top: hangs from the anchor, sway pivots there
		s.scale = Vector2.ONE * (h / tex.get_size().y)
		s.position = Vector2(x - tex.get_size().x * s.scale.x * 0.5, Sim.FLOOR_Y + 16.0)
		s.modulate = Color(1, 1, 1, 0.92)
		s.flip_h = _rng.randf() < 0.5
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(s)
		_sway.append({"node": s, "phase": _rng.randf_range(0, TAU), "base": 0.0})
	# Occasional glowing mushroom cluster on the surface.
	if span > 180.0 and _rng.randf() < 0.7:
		var mx := _rng.randf_range(x0 + 40.0, x1 - 40.0)
		if _clear_of_ends(mx):
			_mushrooms(mx)

func _mushrooms(mx: float) -> void:
		var tint := Color("BFE8FF")
		var glow := Sprite2D.new()
		glow.texture = Tx.glow()
		glow.centered = true
		glow.position = Vector2(mx, Sim.FLOOR_Y - 4)
		glow.scale = Vector2.ONE * 0.4
		glow.modulate = Color(tint, 0.32)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(glow)
		for k in 3:
			var cap := Sprite2D.new()
			cap.texture = Tx.spark()
			cap.centered = true
			cap.position = Vector2(mx + _rng.randf_range(-6, 6), Sim.FLOOR_Y - 5 - k * 2)
			cap.scale = Vector2(_rng.randf_range(1.2, 2.0), _rng.randf_range(0.7, 1.2))
			cap.modulate = Color(tint, 0.9)
			add_child(cap)

func apply_quality(new_tier: int, is_reduced: bool) -> void:
	tier = new_tier
	reduced = is_reduced
	visible = false  # disabled: superseded/oversized decor, spec SS11

func _process(_delta: float) -> void:
	if reduced or not visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for item in _sway:
		var n := item["node"] as Node2D
		if is_instance_valid(n):
			n.rotation = sin(t * 1.1 + float(item["phase"])) * 0.035