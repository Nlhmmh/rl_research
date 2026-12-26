class_name TerrainTheme
extends RefCounted
## RETIRED (complete-platform integration): superseded by terrain_renderer.gd
## one-sprite-per-segment rendering. Kept on disk for reference/recovery;
## not preloaded or built at runtime. Do not re-enable modular assembly.
## Surface tint is WHITE (original artwork unmodified). Only rock darkens per segment.
const THEMES := [
	{"name": "entrance", "tint": Color.WHITE, "cliff_tint": Color(0.96, 0.94, 0.88), "body": 0},
	{"name": "trail", "tint": Color.WHITE, "cliff_tint": Color(0.88, 0.90, 0.86), "body": 1},
	{"name": "sanctuary", "tint": Color.WHITE, "cliff_tint": Color(0.82, 0.88, 0.86), "body": 2},
	{"name": "ruins", "tint": Color.WHITE, "cliff_tint": Color(0.78, 0.82, 0.82), "body": 1},
]
static func theme_for(segment_index: int) -> Dictionary:
	return THEMES[clampi(segment_index, 0, THEMES.size() - 1)]
