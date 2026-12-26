extends RefCounted

const WIDTH := 1550.0
const HEIGHT := 540.0
const FLOOR_Y := 420.0
const SPAWN := 80.0
const GOAL := 1470.0
const GROUND := [[0, 280], [345, 650], [715, 1050], [1125, 1550]]
const DT := 1.0 / 60
const GAP_SCALE := 300.0
const VERTICAL_SCALE := 450.0
const SPEED := 180.0
const LIMIT := 1200
const ACTIONS := ["Idle", "Left", "Right", "Jump", "Jump left", "Jump right"]
const CONTRACT := {
	"schema": 1,
	"simulation": "explicit-1",
	"level": "himavanta-01",
	"observation": "v2",
	"reward": "v2",
	"mapping": "v1",
	"actions": ACTIONS,
	"features": ["x", "gapDistance", "gapWidth", "height", "vx", "vy", "grounded", "goalDistance"]
}
var x := SPAWN
var y := FLOOR_Y
var vx := 0.0
var vy := 0.0
var grounded := true
var steps := 0
var reason := ""
var furthest := SPAWN
var gaps := 0
var reward := 0.0
var total := 0.0
var timed := true


func reset(_seed: int = 0) -> void:
	x = SPAWN
	y = FLOOR_Y
	vx = 0
	vy = 0
	grounded = true
	steps = 0
	reason = ""
	furthest = SPAWN
	gaps = 0
	reward = 0
	total = 0


func is_terminal() -> bool:
	return reason != ""


func step(action: int) -> void:
	reward = 0
	if is_terminal() or action < 0 or action >= ACTIONS.size():
		return
	var old_x := x
	var old_y := y
	var walking := grounded
	vx = [0, -1, 1][action % 3] * SPEED
	vy = -390.0 if grounded and action >= 3 else vy + 900 * DT
	x = clampf(x + vx * DT, 0, WIDTH)
	y += vy * DT
	grounded = false
	if vy >= 0 and old_y <= FLOOR_Y and y >= FLOOR_Y:
		for segment: Array in GROUND:
			if x >= segment[0] and x <= segment[1]:
				grounded = true
				y = FLOOR_Y
				vy = 0
				break
	steps += 1
	reward = -0.01 + 0.05 * (x - old_x)
	if walking and grounded:
		reward += 0.02 * maxf(0, x - furthest)
	furthest = maxf(x, furthest)
	if walking and vy < 0:
		reward -= 0.5
	while grounded and gaps + 1 < GROUND.size() and x >= GROUND[gaps + 1][0] + 8:
		gaps += 1
		reward += 4
	if grounded and x >= GOAL:
		reason = "Goal"
	elif y > HEIGHT + 50:
		reason = "Fall"
	elif timed and steps >= LIMIT:
		reason = "Timeout"
	if is_terminal():
		reward += 100 if reason == "Goal" else -40
	total += reward


func observe() -> Array:
	var distance := GAP_SCALE
	var width := 0.0
	for i in range(1, GROUND.size()):
		if GROUND[i][0] >= x:
			distance = GROUND[i - 1][1] - x
			width = GROUND[i][0] - GROUND[i - 1][1]
			break
	return [
		x / WIDTH,
		clampf(distance / GAP_SCALE, -1, 1),
		width / 100,
		clampf((FLOOR_Y - y) / 220, -1, 1),
		vx / SPEED,
		clampf(vy / VERTICAL_SCALE, -1, 1),
		int(grounded),
		maxf(0, (GOAL - x) / WIDTH)
	]


static func key(v: Array) -> String:
	var d: float = v[1] * GAP_SCALE
	var bucket := "near:%d" % floori(d / 10) if absf(d) <= 120 else "far:%d" % floori(d / 50)
	return (
		"%s|%d|%d|%d|%d"
		% [bucket, floori(v[2] * 3), floori((v[3] + 1) * 4), floori((v[5] + 1) * 4), v[6]]
	)


func snapshot() -> Dictionary:
	var obs := observe()
	return {
		"x": x,
		"y": y,
		"vx": vx,
		"vy": vy,
		"grounded": grounded,
		"steps": steps,
		"done": is_terminal(),
		"success": reason == "Goal",
		"reason": reason,
		"reward": reward,
		"total": total,
		"furthest": furthest,
		"gaps": gaps,
		"obs": obs,
		"key": key(obs)
	}
