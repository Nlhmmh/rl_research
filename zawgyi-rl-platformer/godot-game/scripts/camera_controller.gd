class_name ResponsiveCamera
extends Camera2D
## Responsive cinematic presentation camera. Presentation only: reads
## simulator snapshots via forest.gd, never writes simulation state.
## With stretch canvas_items + expand, get_viewport_rect().size is the
## effective gameplay viewport, so zoom derives from it directly (no
## double scaling). Visible height targets Zawgyi at a fraction of
## screen height, clamped to a minimum visible width and world height.

const Sim = preload("res://scripts/environment.gd")
const HERO_HEIGHT_WORLD := 82.0
const POSITION_SMOOTHING_SPEED := 11.0
const LOOK_AHEAD_FRACTION := 0.065
const LOOK_SMOOTHING_SPEED := 4.5
const DEAD_ZONE_X_FRACTION := 0.008
const GROUND_SCREEN_FRACTION := 0.78
const VICTORY_ZOOM_MULTIPLIER := 1.12
const VICTORY_ZOOM_DURATION := 0.9
const ZOOM_SMOOTHING_SPEED := 9.0
const MIN_VISIBLE_WIDTH := 460.0

var expanded := false
var _stable := Vector2.ZERO
var world_width := Sim.WIDTH
var _target_feet := Vector2(Sim.SPAWN, Sim.FLOOR_Y)
var _target_vx := 0.0
var _grounded := true
var _has_target := false
var discovery_zoom := 1.0
var _frozen := false
var _impact_active := false
var _reduced_motion := false
var _speed_multiplier := 1.0
var _look := 0.0
var _look_target := 0.0
var _anchor_y := Sim.HEIGHT * 0.5
var _zoom_target := 1.0
var _victory_active := false
var _victory_time := 0.0
var _victory_multiplier := 1.0


static func hero_height_ratio_for(aspect: float, touch: bool, mobile_feature: bool) -> float:
	if aspect < 0.9:
		return 0.25
	if touch or mobile_feature:
		if aspect >= 2.3:
			return 0.25
		if aspect <= 1.45:
			return 0.24
		return 0.275
	if aspect <= 1.45:
		return 0.24
	return 0.22


static func compute_params(vp_size: Vector2, touch: bool, mobile_feature: bool) -> Dictionary:
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return {}
	var aspect := vp_size.x / vp_size.y
	var ratio := hero_height_ratio_for(aspect, touch, mobile_feature)
	var visible_height := HERO_HEIGHT_WORLD / ratio
	visible_height = maxf(visible_height, MIN_VISIBLE_WIDTH / aspect)
	visible_height = minf(visible_height, Sim.HEIGHT)
	var visible := Vector2(visible_height * aspect, visible_height)
	return {"zoom": vp_size.y / visible_height, "visible_size": visible, "hero_ratio": HERO_HEIGHT_WORLD / visible_height, "aspect": aspect}


func _is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


func viewport_params() -> Dictionary:
	return compute_params(get_viewport_rect().size, _is_touch(), OS.has_feature("mobile"))


func visible_size() -> Vector2:
	var size := get_viewport_rect().size
	if size.x <= 0.0 or zoom.x <= 0.0:
		return Vector2(world_width, Sim.HEIGHT)
	return size / zoom.x


func _ready() -> void:
	position_smoothing_enabled = false
	limit_left = 0
	limit_top = 0
	limit_right = int(world_width)
	limit_bottom = int(Sim.HEIGHT)
	refresh_zoom_target(true)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	refresh_zoom_target(false)
	position = _clamp_to_world(position, visible_size())


func refresh_zoom_target(snap: bool = false) -> void:
	var params := viewport_params()
	if params.is_empty():
		return
	_zoom_target = float(params["zoom"])
	if expanded:
		# Keep the same scale through forks, jumps and landmark boundaries.
		var viewport := get_viewport_rect().size
		_zoom_target = minf(viewport.x / 560.0, viewport.y / 440.0)
	if snap:
		zoom = Vector2.ONE * _zoom_target


func set_reduced_motion(on: bool) -> void:
	_reduced_motion = on
	if on:
		_look_target = 0.0
		cancel_victory_zoom()


func set_frozen(on: bool) -> void:
	_frozen = on


func reset_smoothing_state() -> void:
	_look = 0.0
	_look_target = 0.0
	cancel_victory_zoom()
	refresh_zoom_target(true)


func set_follow_target(feet: Vector2, vx: float, grounded: bool, speed_multiplier: int, snap := false) -> void:
	_target_feet = feet
	if grounded or snap:
		_stable = feet
	_target_vx = vx
	_grounded = grounded
	_speed_multiplier = maxf(1.0, float(speed_multiplier))
	_has_target = true
	if snap:
		refresh_zoom_target(true)
		_look = 0.0
		_look_target = 0.0
		_victory_multiplier = 1.0
		cancel_victory_zoom()
		position = _clamp_to_world(_desired_position(true), visible_size())
		reset_smoothing()


func begin_victory_zoom() -> void:
	if _reduced_motion or _victory_active:
		return
	_victory_active = true
	_victory_time = 0.0


func cancel_victory_zoom() -> void:
	_victory_active = false
	_victory_time = 0.0
	_victory_multiplier = 1.0


func _ground_anchor_y() -> float:
	var vis := visible_size()
	return _target_feet.y - (GROUND_SCREEN_FRACTION - 0.5) * vis.y


func _clamp_to_world(center: Vector2, vis: Vector2) -> Vector2:
	var half := vis * 0.5
	center.x = world_width * 0.5 if vis.x >= world_width else clampf(center.x, half.x, world_width - half.x)
	if expanded:
		center.y = 270.0 if vis.y >= 1260 else clampf(center.y, -360 + half.y, 900 - half.y)
		return center
	center.y = Sim.HEIGHT * 0.5 if vis.y >= Sim.HEIGHT else clampf(center.y, half.y, Sim.HEIGHT - half.y)
	return center


func _trail_position(vis: Vector2) -> Vector2:
	# A steady lead keeps the landing visible without pulling back when
	# the player brakes, changes direction briefly or reaches another bank.
	var lead := minf(56.0, vis.x * 0.1)
	var floor_y := _stable.y
	# The normal framing already fits all main-bank drops. Ease down only
	# where an upper exit would put the lower trail near the bottom edge.
	for row: Array in Sim.Atlas.TOPS:
		if row[0] > _stable.x:
			break
		if _stable.x <= row[1] and _stable.y == row[2] and row[3] in ["E6", "E13", "E19", "E24"]:
			var lower: float = Sim.Atlas.BANKS[row[4] - 1][2]
			var reveal := maxf(0, lower - floor_y + 48 - vis.y * 0.35)
			floor_y += reveal * smoothstep(row[1] - 180, row[1], _stable.x)
			break
	# Keep takeoff height through a normal jump. Track falling feet once
	# they pass the reference plane, including drops from either side.
	var anchor := maxf(floor_y, _target_feet.y) - vis.y * 0.15
	return _clamp_to_world(Vector2(_target_feet.x + lead, anchor), vis)


func _desired_position(snap: bool) -> Vector2:
	var vis := visible_size()
	if expanded:
		return _trail_position(vis)
	if snap or _grounded:
		_anchor_y = _ground_anchor_y()
	elif not _reduced_motion:
		# Hold the takeoff horizon through normal arcs, then follow deep drops.
		_anchor_y = maxf(_anchor_y, _ground_anchor_y() - 24.0)
	var desired := Vector2(_target_feet.x + _look, _anchor_y)
	return _clamp_to_world(desired, vis)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	refresh_zoom_target(false)
	if _victory_active:
		_victory_time += delta
		var t := clampf(_victory_time / VICTORY_ZOOM_DURATION, 0.0, 1.0)
		_victory_multiplier = lerpf(1.0, VICTORY_ZOOM_MULTIPLIER, t * t * (3.0 - 2.0 * t))
		if t >= 1.0:
			_victory_active = false
	var target_zoom := _zoom_target * _victory_multiplier * discovery_zoom
	var zoom_weight := 1.0 - exp(-ZOOM_SMOOTHING_SPEED * delta)
	var new_zoom := lerpf(zoom.x, target_zoom, zoom_weight)
	if not is_equal_approx(new_zoom, zoom.x):
		zoom = Vector2.ONE * new_zoom
	if _frozen or not _has_target:
		return
	var vis := visible_size()
	if not _reduced_motion and not expanded:
		_look_target = LOOK_AHEAD_FRACTION * vis.x * signf(_target_vx)
	else:
		_look_target = 0.0
	var scaled_delta := delta * _speed_multiplier
	_look = lerpf(_look, _look_target, 1.0 - exp(-LOOK_SMOOTHING_SPEED * scaled_delta))
	var desired := _desired_position(false)
	if not expanded and absf(desired.x - position.x) < DEAD_ZONE_X_FRACTION * 0.5 * vis.x:
		desired.x = position.x
	if absf(desired.y - position.y) < 0.5:
		desired.y = position.y
	var weight := 1.0 - exp(-POSITION_SMOOTHING_SPEED * scaled_delta)
	var next := position.lerp(desired, weight)
	if expanded:
		# Landing changes the grounded reference in one tick. Limit camera
		# travel independently of the horizontal follow and render rate.
		var rate := 360.0 if desired.y > position.y else 240.0
		next.y = move_toward(position.y, next.y, rate * scaled_delta)
	position = _clamp_to_world(next, vis)
	if _impact_active:
		offset = _clamp_to_world(position + offset, vis) - position


func impact_offset(impulse: Vector2) -> void:
	_impact_active = impulse != Vector2.ZERO
	offset = _clamp_to_world(position + impulse, visible_size()) - position if _impact_active else Vector2.ZERO
