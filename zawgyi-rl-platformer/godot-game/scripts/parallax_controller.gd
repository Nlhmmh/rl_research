extends Node2D
## Independent parallax zoom compensation + vertical parallax (presentation
## only; never touches simulation, terrain geometry or the camera itself).
##
## Problem: the responsive camera (camera_controller.gd) zooms the whole
## canvas, so distant scenery was magnified and cropped along with the
## character. Fix: scale each layer by
##   apparent_zoom = lerpf(1.0, gameplay_zoom, zoom_influence)
##   compensation  = apparent_zoom / gameplay_zoom
## so a layer with 0% influence keeps its original apparent size at any
## gameplay zoom, and 100% follows the full zoom.
##
## IMPORTANT (flicker fix): compensation is applied to a plain Node2D
## wrapper INSIDE each Parallax2D, never to the Parallax2D itself.
## Parallax2D rewrites its own position from the camera transform while
## moving; setting layer.position/scale from _process fought that rewrite
## and one frame in ~18 rendered at the old offset (the old background
## flashing over the compensated one). The wrapper is untouched by
## Parallax2D, so the compensated composition is stable every frame.
## Children moved into the wrapper (Art sprites, FlockLayer birds,
## WaterfallLayer particles) keep their local transforms, so effects stay
## attached to their artwork.
##
## Layers are scaled about a per-layer anchor_y (all sheets share one
## registered composition): far layers anchor near the centre shifted
## slightly down (dy) so snow peaks/clouds sit inside the frame; near
## layers anchor low so their bottom edges never lift off frame. pad
## guarantees a minimum apparent height so compensated layers always
## cover the view vertically.
##
## Vertical scroll: scroll_scale.y gives depth-based vertical parallax
## (distant layers barely move on jumps). The wrapper dy term cancels the
## static shift Parallax2D introduces relative to its captured camera
## home (270), keeping the horizon registered without exposing edges.

const Sim = preload("res://scripts/environment.gd")

## name -> [horizontal scroll, vertical scroll, zoom influence, anchor_y, dy, pad]
const LAYERS := {
	"Sky": [0.05, 0.00, 0.00, 270.0, -10.0, 1.04],
	"MountainsFar": [0.15, 0.05, 0.10, 270.0, -78.0, 1.03],
	"MountainsTemple": [0.30, 0.10, 0.20, 300.0, -30.0, 1.02],
	"CanopyMist": [0.50, 0.20, 0.35, 360.0, 2.0, 1.01],
	"CanopyTeal": [0.65, 0.35, 0.50, 440.0, 2.0, 1.00],
	"ForestNear": [0.78, 0.65, 0.75, 500.0, 4.0, 1.00],
	"FoliageFrame": [1.15, 1.00, 1.00, 270.0, 0.0, 1.00],
}
const ANCHOR_X := Sim.WIDTH * 0.5
const CAMERA_HOME_Y := 270.0

var _camera: Camera2D
var _entries: Array = []  # {wrapper, v, influence, anchor_y, dy, pad}


func _ready() -> void:
	var parent := get_parent()
	_camera = parent.get_node_or_null("Camera") as Camera2D
	for layer_name in LAYERS:
		var layer := parent.get_node_or_null(layer_name) as Parallax2D
		if layer == null:
			continue
		var cfg: Array = LAYERS[layer_name]
		layer.scroll_scale = Vector2(float(cfg[0]), float(cfg[1]))
		# Wrap existing children in a compensation node (identity transform
		# at setup, so reparenting changes nothing visually). Parallax2D
		# never rewrites the wrapper, unlike its own position/scale.
		var wrapper := Node2D.new()
		wrapper.name = "ZoomCompensation"
		layer.add_child(wrapper)
		for child in layer.get_children():
			if child != wrapper:
				layer.remove_child(child)
				wrapper.add_child(child)
		_entries.append({
			"wrapper": wrapper,
			"v": float(cfg[1]),
			"influence": float(cfg[2]),
			"anchor_y": float(cfg[3]),
			"dy": float(cfg[4]),
			"pad": float(cfg[5]),
		})
	_apply()
	get_viewport().size_changed.connect(_apply)


static func compensation(gameplay_zoom: float, influence: float) -> float:
	if gameplay_zoom <= 0.0:
		return 1.0
	var apparent := lerpf(1.0, gameplay_zoom, clampf(influence, 0.0, 1.0))
	return apparent / gameplay_zoom


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	if _camera == null or _entries.is_empty():
		return
	var z := _camera.zoom.x
	if z <= 0.0:
		return
	var vis_h := float(Sim.HEIGHT)
	if _camera.has_method("visible_size"):
		vis_h = (_camera.call("visible_size") as Vector2).y
	else:
		vis_h = get_viewport_rect().size.y / z
	for entry in _entries:
		var wrapper: Node2D = entry["wrapper"]
		var comp := compensation(z, float(entry["influence"]))
		comp = maxf(comp, vis_h * float(entry["pad"]) / float(Sim.HEIGHT) / z)
		wrapper.scale = Vector2.ONE * comp
		var anchor := Vector2(ANCHOR_X, float(entry["anchor_y"]))
		var pos := (Vector2.ONE - Vector2.ONE * comp) * anchor
		pos.y += float(entry["dy"])
		pos.y -= (1.0 - float(entry["v"])) * (_camera.position.y - CAMERA_HOME_Y)
		wrapper.position = pos
