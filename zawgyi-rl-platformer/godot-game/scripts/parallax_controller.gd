extends Node2D
## Independent canvases use logical viewport units. Only the foreground
## uses automatic Parallax2D scrolling in the gameplay canvas.
const Sim = preload("res://scripts/environment.gd")
const JOIN = preload("res://scripts/forest_join.gdshader")
# Stop before the first near waterfall (x=168) and the temple cascade (x=1504).
const OVERLAPS := {&"ForestNear": 150.0, &"MountainsTemple": 380.0}

# Horizontal travel, vertical travel and gameplay zoom influence.
const LAYERS := {
	"DistantBackground/Sky": Vector3(0.05, 0.0, 0.0),
	"DistantBackground/MountainsFar": Vector3(0.15, 0.0, 0.0),
	"DistantBackground/MountainsTemple": Vector3(0.30, 0.05, 0.0),
	"MidgroundBackground/CanopyMist": Vector3(0.50, 0.10, 0.10),
	"MidgroundBackground/CanopyTeal": Vector3(0.65, 0.15, 0.20),
	"MidgroundBackground/ForestNear": Vector3(0.78, 0.30, 0.40),
}

class Sheet:
	var node: Node2D
	var original: Transform2D
	var travel: Vector3
	var width: float
	var period := 0.0

var _sheets: Array[Sheet] = []
@onready var _camera: Camera2D = $"../Camera"


func _ready() -> void:
	# Run after ResponsiveCamera has smoothed its position and zoom.
	process_priority = _camera.process_priority + 1
	for path: String in LAYERS:
		var sheet := Sheet.new()
		sheet.node = get_parent().get_node(path)
		sheet.original = sheet.node.transform
		sheet.travel = LAYERS[path]
		var art: Sprite2D = sheet.node.get_node("Art")
		art.scale = Vector2.ONE * Sim.HEIGHT / art.texture.get_height()
		sheet.width = art.texture.get_width() * art.scale.x
		_sheets.append(sheet)
	get_viewport().size_changed.connect(_apply)
	_apply()


func extend_sheets() -> void:
	for sheet in _sheets:
		var art: Sprite2D = sheet.node.get_node("Art")
		var overlap := float(OVERLAPS.get(sheet.node.name, 0.0))
		if overlap > 0:
			# Only the narrow overlap needs the join shader. Art stays at the
			# source origin so waterfall anchors still use original pixels.
			var size := art.texture.get_size()
			var period := size.x - overlap
			sheet.period = period * art.scale.x
			art.region_enabled = true
			art.region_rect = Rect2(overlap, 0, period - overlap, size.y)
			art.offset.x = overlap
			var edge := Sprite2D.new()
			edge.texture = art.texture
			edge.centered = false
			edge.region_enabled = true
			edge.region_rect = Rect2(0, 0, overlap, size.y)
			var mat := ShaderMaterial.new()
			mat.shader = JOIN
			mat.set_shader_parameter("overlap_px", overlap)
			edge.material = mat
			art.add_child(edge)
		for side in [-1, 1]:
			var neighbour := art.duplicate() as Sprite2D
			neighbour.flip_h = sheet.period == 0
			neighbour.position.x = (sheet.period if sheet.period else sheet.width) * side
			sheet.node.add_child(neighbour)
	_apply()


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	var viewport := get_viewport_rect().size
	if viewport.y <= 0.0:
		return
	var center := _camera.get_screen_center_position()
	if _camera.limit_top < 0:
		# Keep the hanging fringe in the top margin and ferns at the bottom
		# as world-space y moves far beyond the original artwork.
		var half := viewport.y / (2 * _camera.zoom.y)
		$"../FoliageFrame".scroll_offset.y = center.y - half - 264
		$"../Foreground/Foreground".scroll_offset.y = center.y + half - Sim.HEIGHT + 20
	var base := viewport.y / Sim.HEIGHT
	# Expand can increase logical height on tablets. Remove that factor
	# from the lens before blending it into the responsive sheet height.
	var lens := _camera.zoom.x / base
	for sheet in _sheets:
		var rate := sheet.travel
		var factor := maxf(viewport.x / sheet.width, base * lerpf(1.0, lens, rate.z))
		if _camera.limit_top < 0:
			factor = maxf(factor, base * (1.0 + 2.0 * 630.0 * rate.y / Sim.HEIGHT))
		var margin := (sheet.width * factor - viewport.x) * 0.5
		var dx := (center.x - Sim.WIDTH * 0.5) * rate.x * factor
		var origin_x := -margin - clampf(dx, -margin, margin)
		var scale_x := factor
		if _camera.limit_right > Sim.WIDTH:
			var width := (sheet.period if sheet.period else sheet.width) * factor
			var tile := floori(dx / width + 0.5)
			origin_x = -margin - (dx - tile * width)
			if sheet.period == 0 and tile % 2 != 0:
				scale_x = -factor
				origin_x += width
		var dy := (Sim.HEIGHT * 0.5 - center.y) * rate.y * base
		# Keep the lower canopy registered as the lens changes. The sky
		# and peaks have no vertical travel or lens influence.
		var extra_height := maxf(0.0, Sim.HEIGHT * factor - viewport.y)
		var origin := Vector2(origin_x, clampf(dy - extra_height * (0.5 if _camera.limit_top < 0 else 0.7), -extra_height, 0.0))
		sheet.node.transform = Transform2D(0.0, Vector2(scale_x, factor), 0.0, origin) * sheet.original
