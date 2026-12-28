extends Node2D
## Independent canvases use logical viewport units. Only the foreground
## uses automatic Parallax2D scrolling in the gameplay canvas.
const Sim = preload("res://scripts/environment.gd")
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


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	var viewport := get_viewport_rect().size
	if viewport.y <= 0.0:
		return
	var center := _camera.get_screen_center_position()
	var base := viewport.y / Sim.HEIGHT
	# Expand can increase logical height on tablets. Remove that factor
	# from the lens before blending it into the responsive sheet height.
	var lens := _camera.zoom.x / base
	for sheet in _sheets:
		var rate := sheet.travel
		var factor := maxf(viewport.x / sheet.width, base * lerpf(1.0, lens, rate.z))
		var margin := (sheet.width * factor - viewport.x) * 0.5
		var dx := (center.x - Sim.WIDTH * 0.5) * rate.x * factor
		var dy := (Sim.HEIGHT * 0.5 - center.y) * rate.y * base
		# Keep the lower canopy registered as the lens changes. The sky
		# and peaks have no vertical travel or lens influence.
		var extra_height := maxf(0.0, Sim.HEIGHT * factor - viewport.y)
		var origin := Vector2(-margin - clampf(dx, -margin, margin), minf(0.0, dy - extra_height * 0.7))
		sheet.node.transform = Transform2D(0.0, Vector2.ONE * factor, 0.0, origin) * sheet.original
