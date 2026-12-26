class_name TerrainRenderer
extends Node2D
## Builds playable terrain from Sim.GROUND (presentation only).
## Surface = ORIGINAL pre-overhaul grass-platform.png (clean, correct
## proportions). Generated grass-surface.png is REJECTED (baked pale
## background + oversized neon vegetation from a black-keyed meadow).
## Decorative layers (vegetation/roots/vines/ruins/mist/log) default OFF
## per critical-recovery spec: only surface + rock + cliff edges ship
## until basic composition passes visual inspection. Rejected assets
## stay on disk under assets/terrain/ but are not preloaded here.
## Render order: Platforms (rock -> edges -> surface) before Decor;
## Zawgyi is a later scene sibling, so terrain never covers him.

const Sim = preload("res://scripts/environment.gd")
const TTheme = preload("res://scripts/terrain/terrain_theme.gd")
const Segment = preload("res://scripts/terrain/terrain_segment.gd")
const Decor = preload("res://scripts/terrain/terrain_decor.gd")

const LAYERS := {
	"grass": true, "rock": true, "cliff_edges": true,
	"vegetation": false, "roots": false, "vines": false,
	"ruins": false, "mist": false, "log": false,
}

const ASSETS := {
	"grass_original": preload("res://assets/terrain/grass-platform.png"),
	"grass": preload("res://assets/terrain/grass-platform.png"),
	"rock": preload("res://assets/terrain/cliffs/cliff-foundation.png"),
	"edge_l": preload("res://assets/terrain/cliffs/cliff-edge-left.png"),
	"edge_r": preload("res://assets/terrain/cliffs/cliff-edge-right.png"),
	# Rejected / disabled: cliff bodies (grass-topped, repetitive),
	# roots spanning ravines, mist band with hard boundaries, oversized
	# vegetation. Kept on disk; not loaded at runtime.
	"bodies": [],
	"roots": preload("res://assets/terrain/roots/ancient-roots-01.png"),
	"vines": preload("res://assets/terrain/vegetation/hanging-vines-01.png"),
	"fern1": preload("res://assets/terrain/vegetation/fern-01.png"),
	"fern2": preload("res://assets/terrain/vegetation/fern-02.png"),
	"flowers1": preload("res://assets/terrain/vegetation/flowers-01.png"),
	"moss": preload("res://assets/terrain/vegetation/moss-rocks.png"),
	"mushrooms": preload("res://assets/terrain/vegetation/mushrooms.png"),
	"ruins": preload("res://assets/terrain/structures/ancient-ruins.png"),
	"mist": preload("res://assets/terrain/atmosphere/ravine-mist.png"),
}

var decor: TerrainDecor
var _layers := {}

static func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 0x7E11A1 + 42
	return r

static func build(parent_platforms: Node, parent_decor: Node, layers: Dictionary = {}) -> TerrainRenderer:
	var t := TerrainRenderer.new()
	t.name = "Terrain"
	t._layers = LAYERS.duplicate()
	for k in layers:
		t._layers[k] = layers[k]
	var rng := _rng()
	for i in Sim.GROUND.size():
		var seg: Array = Sim.GROUND[i]
		var built := Segment.build(float(seg[0]), float(seg[1]), Sim.FLOOR_Y, TTheme.theme_for(i), ASSETS, rng, t._layers, i)
		built.name = "Segment%d" % i
		built.z_index = 2
		parent_platforms.add_child(built)
	var d := Decor.build(ASSETS, rng, t._layers)
	d.name = "TerrainDecor"
	d.z_index = 4
	d.visible = t._layers.get("vegetation", false) or t._layers.get("roots", false) or t._layers.get("vines", false) or t._layers.get("ruins", false) or t._layers.get("mist", false)
	parent_decor.add_child(d)
	t.decor = d
	return t

func apply_quality(new_tier: int, is_reduced: bool) -> void:
	if is_instance_valid(decor):
		decor.apply_quality(new_tier, is_reduced)
