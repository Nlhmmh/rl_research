class_name TerrainRenderer
extends Node2D
## Builds playable terrain from the selected layout (presentation only).
## Complete-platform architecture: one primary Sprite2D per ground
## segment, using the fully-composed artwork in assets/terrain/platform-0*.png
## (grass, soil, rock, roots, moss and cliff silhouette already painted in).
## Story segment 17 continues with overlapping whole sprites at similar density.
## No modular assembly underneath: no repeated surface tiles, no separate
## rocky foundations, cliff edges, vegetation, roots, vines or mist layers.
##
## Alignment: the simulator is authoritative. For each segment the sprite is
## scaled uniformly (same factor on X and Y -- never stretched) by
##   scale = (seg_end - seg_start) / (surface_right_px - surface_left_px)
## using walkable-surface anchors measured from the alpha channel (see
## PLATFORMS below), then positioned so the surface line lands exactly on
## the segment elevation and the surface endpoints land on the segment ends:
##   position = (seg_start - surface_left_px * scale,
##               FLOOR_Y    - surface_y_px    * scale)
## Attach in World/platform/screen units of the parent ($Platforms); no
## extra world-to-render factor is applied here (the parent already renders
## in simulator coordinates -- see forest.gd, which positions sprites at
## env.x/env.y directly).
##
## Asset validation (Phase 1): all four sources are genuine RGBA with real
## transparent surrounds (23-29% transparent pixels, transparent corners),
## no opaque rectangles, no baked checkerboards. Runtime copies are verbatim
## (no crop/resize -- uniform fit is done by the scale above, so artwork is
## never distorted). Anchor measurement: median opaque-column top across the
## surface run (grass blades above the line are decoration, not walk line);
## endpoints from the contiguous opaque run at surface_y + 18px. Depths below
## the floor at the fitted scale: 201-225px, so no floating undersides in the
## normal viewport/camera range (camera Y is fixed at 270, view height 540).
##
## Debug: set OS environment ZAWGYI_TERRAIN_DEBUG=1 to draw segment bounds,
## the collision floor, sprite bounds, surface anchors and scale per platform.
## Off by default; never shown in production gameplay.

const Sim = preload("res://scripts/environment.gd")

# Measured metadata per ground segment, in source-image pixels.
const PLATFORMS := [
	{
		"texture": preload("res://assets/terrain/platforms/platform-01-forest-entrance.png"),
		"surface_left_px": 18.0, "surface_right_px": 1033.0, "surface_y_px": 209.0,
	},
	{
		"texture": preload("res://assets/terrain/platforms/platform-02-rocky-trail.png"),
		"surface_left_px": 19.0, "surface_right_px": 1069.0, "surface_y_px": 147.0,
	},
	{
		"texture": preload("res://assets/terrain/platforms/platform-03-root-sanctuary.png"),
		"surface_left_px": 10.0, "surface_right_px": 1120.0, "surface_y_px": 120.0,
	},
	{
		"texture": preload("res://assets/terrain/platforms/platform-04-alchemist-sanctuary.png"),
		"surface_left_px": 7.0, "surface_right_px": 1267.0, "surface_y_px": 171.0,
	},
]

const STORY_ART := [0, 2, 3, 1, 0, 2, 3, 1, 2, 0, 1, 3, 2, 1, 0, 2, 3]

const SANCTUARY := preload("res://assets/platforms/forest/platform-sacred-sanctuary.png")
# Both paintings share platform 04's grass line and left cliff. Cut
# through solid terrain and meet the mirrored approach at the same column.
const SANCTUARY_SCALE := 0.42
const JOIN_X := 145.0
const RIGHT_X := 1267.0
const WALK_Y := 171.0
const ALTAR_AXIS := Vector2(739, WALK_Y)

static func altar_anchor(layout: Sim) -> Vector2:
	return Vector2(layout.world_width - (RIGHT_X - ALTAR_AXIS.x) * SANCTUARY_SCALE,
		layout.surface(16))

var _debug := false
# Continuous main bough, before the thin fork. The bank meets the roots at y=970.
const FxTextures := preload("res://scripts/fx_textures.gd")
const TREE_ART := preload("res://assets/platforms/forest/elevated/platform-elevated-ancient-tree.png")
const BRANCH_START := Vector2(500, 650)
const BRANCH_WIDTH := 352.0

var _anchors: Array = []  # per-segment dictionaries kept for debug drawing

static func build(parent_platforms: Node, _parent_decor: Node, layout: Sim = Sim.new()) -> TerrainRenderer:
	# _parent_decor is accepted for call-site compatibility (forest.gd) but no
	# longer used: terrain decor layers are retired with the modular renderer.
	var t := TerrainRenderer.new()
	t.name = "Terrain"
	t._debug = OS.get_environment("ZAWGYI_TERRAIN_DEBUG") == "1"
	if layout.level == Sim.EXPANDED:
		var landmarks := preload("res://scripts/terrain/expanded_art.gd").new()
		landmarks.name = "Landmarks"
		parent_platforms.add_child(landmarks)
		landmarks.build(TREE_ART)
	for i in layout.ground.size():
		var seg: Array = layout.ground[i]
		var art: int = i
		if layout.level == Sim.EXPANDED:
			art = seg[4] - 1
		elif layout.level == Sim.STORY:
			art = STORY_ART[i]
		var meta: Dictionary = PLATFORMS[art]
		var surface_level := layout.surface(i)
		var tex: Texture2D = meta["texture"]
		var x0 := float(seg[0])
		var x1 := float(seg[1])
		if layout.hazards and layout.hazards.fragile.has(i):
			x1 -= Sim.Hazards.SPAN
		var surface_left: float = meta["surface_left_px"]
		var surface_right: float = meta["surface_right_px"]
		var surface_y: float = meta["surface_y_px"]
		# Keep the long continuous clearing at the original art density.
		var path := layout.level == Sim.STORY and i == 16
		var uniform_scale := (720.0 if path else x1 - x0) / (surface_right - surface_left)
		var holder := Node2D.new()
		holder.name = "Platform%02d" % (i + 1)
		holder.position = Vector2(x0 - surface_left * uniform_scale, surface_level - surface_y * uniform_scale)
		holder.z_index = 2
		var sprite := Sprite2D.new()
		sprite.name = "TerrainSprite"
		sprite.texture = tex
		sprite.centered = false
		sprite.scale = Vector2.ONE * uniform_scale
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		holder.add_child(sprite)
		if layout.level == Sim.EXPANDED:
			# The narrowest banks end only ~190 px below the grass. Continue
			# their shaded inner cliffs behind the painted edge during deep falls.
			var bottom := (tex.get_height() - surface_y) * uniform_scale
			while surface_level + bottom < 900:
				var base := Sprite2D.new()
				base.texture = tex
				base.centered = false
				base.region_enabled = true
				base.region_rect = Rect2(tex.get_width() * 0.14, surface_y + 100,
					tex.get_width() * 0.72, tex.get_height() - surface_y - 100)
				base.scale = sprite.scale
				base.position = Vector2(base.region_rect.position.x * uniform_scale,
					surface_y * uniform_scale + bottom - 32)
				base.modulate = Color("536368")
				base.z_index = -1
				holder.add_child(base)
				bottom += base.region_rect.size.y * uniform_scale - 32
		if path:
			var cursor := x0 + 720
			var width := (RIGHT_X - JOIN_X) * SANCTUARY_SCALE
			var join_x := x1 - width
			var span := (join_x - width + 46.0 - cursor) / 4.0
			for variant: int in [0, 1, 2, 0]:
				var piece: Dictionary = PLATFORMS[variant]
				var ratio: float = (span + 46) / (piece.surface_right_px - piece.surface_left_px)
				var next := Sprite2D.new()
				next.texture = piece.texture
				next.centered = false
				next.scale = Vector2.ONE * ratio
				next.position = Vector2(cursor - 46 - piece.surface_left_px * ratio,
					surface_level - piece.surface_y_px * ratio) - holder.position
				next.texture_filter = sprite.texture_filter
				holder.add_child(next)
				cursor += span
			var seam := Vector2(join_x, surface_level - WALK_Y * SANCTUARY_SCALE)
			for mirrored in [true, false]:
				var section := Sprite2D.new()
				section.name = "Approach" if mirrored else "SacredSanctuary"
				section.texture = PLATFORMS[3].texture if mirrored else SANCTUARY
				section.region_enabled = true
				section.region_rect = Rect2(JOIN_X, 0, RIGHT_X - JOIN_X, section.texture.get_height())
				section.centered = false
				section.flip_h = mirrored
				section.position = seam - holder.position
				if mirrored:
					section.position.x -= width
				section.scale = Vector2.ONE * SANCTUARY_SCALE
				section.texture_filter = sprite.texture_filter
				holder.add_child(section)
		parent_platforms.add_child(holder)
		t._anchors.append({
			"index": i, "x0": x0, "x1": x1, "y": surface_level,
			"holder_pos": holder.position, "scale": uniform_scale,
			"tex_size": tex.get_size(),
			"surface_left_px": surface_left, "surface_right_px": surface_right,
			"surface_y_px": surface_y,
		})
	if layout.hazards:
		var tree := Sprite2D.new()
		tree.name = "AncientTree"
		tree.texture = TREE_ART
		tree.centered = false
		tree.scale = Vector2.ONE * (Sim.LOOKOUT.size.x / BRANCH_WIDTH)
		tree.position = Sim.LOOKOUT.position - BRANCH_START * tree.scale
		tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tree.z_index = 1 # Behind the bank (2), thorns (3) and hero (4).
		parent_platforms.add_child(tree)
		var shadow := Sprite2D.new()
		shadow.name = "TreeContact"
		shadow.texture = FxTextures.glow()
		shadow.position = Vector2(tree.position.x + 450 * tree.scale.x, layout.surface(10))
		shadow.scale = Vector2(82, 14) / shadow.texture.get_size()
		shadow.modulate = Color(0.06, 0.08, 0.025, 0.55)
		shadow.z_index = 2
		parent_platforms.add_child(shadow)
	t.z_index = 6
	parent_platforms.add_child(t)
	return t

func apply_quality(_new_tier: int, _is_reduced: bool) -> void:
	# Complete sprites are static and cheap; nothing to degrade. Kept so
	# forest.gd's effects-quality path keeps working unchanged.
	pass

func _draw() -> void:
	if not _debug:
		return
	var font := ThemeDB.fallback_font
	for a in _anchors:
		var s: float = a["scale"]
		var x0: float = a["x0"]
		var x1: float = a["x1"]
		var y: float = a["y"]
		var hp: Vector2 = a["holder_pos"]
		var ts: Vector2 = a["tex_size"]
		draw_line(Vector2(x0, y), Vector2(x1, y), Color.RED, 1.5)
		draw_rect(Rect2(hp, ts * s), Color.CYAN, false, 1.0)
		var sl := Vector2(hp.x + float(a["surface_left_px"]) * s, y)
		var sr := Vector2(hp.x + float(a["surface_right_px"]) * s, y)
		draw_circle(sl, 3.0, Color.YELLOW)
		draw_circle(sr, 3.0, Color.YELLOW)
		draw_string(font, Vector2(x0, y - 6.0), "P%d scale=%.3f" % [int(a["index"]) + 1, s], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color.WHITE)

func _ready() -> void:
	set_process(false)
