extends RefCounted

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"leap": [KEY_W, KEY_UP, KEY_SPACE],
	"pause_game": [KEY_P, KEY_ESCAPE],
	"restart": [KEY_R]
}
var touches := {}
var regions := {}


func _init() -> void:
	for id: String in KEYS:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id)
		for code: int in KEYS[id]:
			var event := InputEventKey.new()
			event.keycode = code
			InputMap.action_add_event(id, event)


func touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touches.erase(event.index)
		if event is InputEventScreenTouch and not event.pressed:
			return
		# regions are the pads' own hit rects (already the touch target,
		# larger than the visible disc). No extra grow: adjacent pads
		# must never claim the same point.
		for id: String in regions:
			if regions[id].get_global_rect().has_point(event.position):
				touches[event.index] = id
				break


func held(id: String) -> bool:
	return Input.is_action_pressed(id) or touches.values().has(id)


func action() -> int:
	var left := held("move_left")
	var right := held("move_right")
	var direction := 0 if left == right else (1 if left else 2)
	return direction + (3 if held("leap") else 0)


func clear() -> void:
	touches.clear()
	for id: String in KEYS:
		Input.action_release(id)
