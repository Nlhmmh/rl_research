extends RefCounted

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_F],
	"leap": [KEY_W, KEY_UP, KEY_SPACE],
	"pause_game": [KEY_P, KEY_ESCAPE],
	"restart": [KEY_R]
}
var leap_pending := false
var attack_pending := false
var touches := {}
var regions := {}


const BUTTONS := {
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
	"leap": JOY_BUTTON_A, "attack": JOY_BUTTON_X,
}


func _init() -> void:
	for id: String in KEYS:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id)
		if BUTTONS.has(id):
			var button := InputEventJoypadButton.new()
			button.button_index = BUTTONS[id]
			InputMap.action_add_event(id, button)
		for code: int in KEYS[id]:
			var event := InputEventKey.new()
			event.keycode = code
			InputMap.action_add_event(id, event)


func touch(event: InputEvent) -> void:
	if event.is_action_pressed("leap"):
		leap_pending = true
	if event.is_action_pressed("attack"):
		attack_pending = true
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var previous: String = touches.get(event.index, "")
		touches.erase(event.index)
		if event is InputEventScreenTouch and (event.canceled or not event.pressed):
			return
		# regions are the pads' own hit rects (already the touch target,
		# larger than the visible disc). No extra grow: adjacent pads
		# must never claim the same point.
		for id: String in regions:
			if regions[id].visible and regions[id].get_global_rect().has_point(event.position):
				if id == "leap" and previous != id:
					leap_pending = true
				if id == "attack" and previous != id:
					attack_pending = true
				touches[event.index] = id
				break


func held(id: String) -> bool:
	return Input.is_action_pressed(id) or touches.values().has(id)


func action() -> int:
	var left := held("move_left")
	var right := held("move_right")
	var direction := 0 if left == right else (1 if left else 2)
	var leap := leap_pending or held("leap")
	leap_pending = false
	var attack := attack_pending
	attack_pending = false
	return (6 if attack else 0) + direction + (3 if leap else 0)


func clear() -> void:
	leap_pending = false
	attack_pending = false
	touches.clear()
	for id: String in KEYS:
		Input.action_release(id)
