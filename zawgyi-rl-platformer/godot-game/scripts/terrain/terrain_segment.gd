class_name TerrainSegment
extends Node2D
## RETIRED (complete-platform integration): superseded by terrain_renderer.gd
## one-sprite-per-segment rendering. Kept on disk for reference/recovery;
## not preloaded or built at runtime. Do not re-enable modular assembly.
## One grounded segment: original platform surface + rocky foundation.
## - Surface is the ORIGINAL pre-overhaul artwork used verbatim:
##   grass-platform.png region (54,145,2063,449), offset.y=-217,
##   scale = width/2063, anchored at FLOOR_Y (see git HEAD forest.gd).
## - Foundation is ONE pre-baked continuous texture per segment
##   (assets/terrain/cliffs/foundations/foundation-<i>.png, built offline
##   by tools/build_cliff_foundations.py): upper transition band once,
##   brightness-normalised interior windows crossfaded (no stacked-tile
##   seams, no per-row tint steps), continuous baked vertical depth
##   light, and an organic alpha silhouette on ravine-facing edges.
##   Drawn behind the surface, tucked ~16 screen px under the soil tail,
##   width-matched to the surface (inset only via the baked mask).
##   Nothing protrudes into a ravine; collision is untouched.
## Presentation only -- no collision, never reads Sim state.

const SURFACE_REGION := Rect2(54, 145, 2063, 449)
const SURFACE_OFFSET_Y := -217.0
const SURFACE_SRC_W := 2063.0
const OVERLAP_PX := 30.0

static func _foundation(index: int) -> Texture2D:
	var path := "res://assets/terrain/cliffs/foundations/foundation-%d.png" % index
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

static func build(x0: float, x1: float, floor_y: float, theme: Dictionary, assets: Dictionary, rng: RandomNumberGenerator, layers: Dictionary, index: int = 0) -> TerrainSegment:
	var seg := TerrainSegment.new()
	var width := x1 - x0
	var k := width / SURFACE_SRC_W
	# Rocky foundation (behind the surface): single baked texture.
	if layers.get("rock", true):
		var rock := _foundation(index)
		if rock == null:
			rock = assets["rock"]
		var soil_bottom := floor_y + (SURFACE_REGION.size.y + SURFACE_OFFSET_Y) * k
		var disp := k * SURFACE_SRC_W / rock.get_size().x
		var s := Sprite2D.new()
		s.texture = rock
		s.centered = false
		s.scale = Vector2.ONE * disp
		s.position = Vector2(x0, soil_bottom - OVERLAP_PX)
		s.modulate = theme.get("cliff_tint", Color.WHITE)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		seg.add_child(s)
	# Original surface LAST (front): identical to pre-overhaul placement.
	if layers.get("grass", true):
		var grass: Texture2D = assets.get("grass_original", assets.get("grass"))
		var tile := Sprite2D.new()
		tile.texture = grass
		tile.centered = false
		tile.region_enabled = true
		tile.region_rect = SURFACE_REGION
		tile.offset.y = SURFACE_OFFSET_Y
		tile.scale = Vector2.ONE * k
		tile.position = Vector2(x0, floor_y)
		tile.modulate = theme["tint"]
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		seg.add_child(tile)
	return seg
