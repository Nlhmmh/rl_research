extends RefCounted

const Hazards = preload("res://scripts/forest_hazards.gd")
var hazards: Hazards
var hazard_hit := false

const WIDTH := 1550.0
const HEIGHT := 540.0
const FLOOR_Y := 420.0
const SPAWN := 80.0
const GOAL := 1470.0
const GROUND := [[0, 280], [345, 650], [715, 1050], [1125, 1550]]
const CLASSIC := "forest_classic"
const Atlas = preload("res://scripts/expanded_layout.gd")
const EXPANDED := Atlas.LEVEL
const STORY := "forest_story"
const SPEED := 180.0
const FINAL_CHECKPOINT := 8008
const FAREWELL := FINAL_CHECKPOINT + int(4 * SPEED)
const GUARDIAN_ENTRY := FAREWELL + int(5 * SPEED)
const CLEARING := GUARDIAN_ENTRY + int(4 * SPEED)
const STORY_GOAL := CLEARING + 240
# Optional one-way lookout over the Trust thorn bed.
const LOOKOUT := Rect2(5234, 265, 88, 0)
# Inclusive left/right bounds and feet Y. Trial starts share the preceding rest.
const STORY_GROUND := [
	[0, 560, 420],
	[615, 1000, 405],
	[1068, 1620, 420],
	[1692, 2110, 395],
	[2188, 2550, 420],
	[2634, 3047, 390],
	[3139, 3719, 410],
	[3797, 4160, 366],
	[4250, 4500, 394],
	[4590, 5012, 360],
	[5106, 5418, 345],
	[5525, 6100, 377],
	[6210, 6530, 412],
	[6618, 6998, 370],
	[7100, 7330, 408],
	[7414, 7720, 360],
	[7848, STORY_GOAL + 440, 405],
]
const DT := 1.0 / 60
const GAP_SCALE := 300.0
const VERTICAL_SCALE := 450.0
const LIMIT := 1200
const ACTIONS := ["Idle", "Left", "Right", "Jump", "Jump left", "Jump right"]
const COMBAT_LIMIT := 6000
const COMBAT_ACTIONS := ACTIONS + ["Bolt", "Bolt left", "Bolt right", "Jump bolt", "Jump bolt left", "Jump bolt right"]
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


var combat_bridge := false
var level := CLASSIC
var ground := GROUND
var world_width := WIDTH
var goal := GOAL


const HUMAN_V2 := "forest_story-human-v2"
var profile := ""
var coyote_ticks := 0
var jump_buffer := 0
var jump_held := false
var attack_buffer := 0

func clear_inputs() -> void:
	jump_buffer = 0
	attack_buffer = 0
	jump_held = false
	coyote_ticks = 0

func _human_motion(target: float, jump: bool) -> void:
	if target * vx < 0:
		vx = 0
	vx = move_toward(vx, target, 90.0 if target == 0 else 60.0)
	if jump and not jump_held:
		jump_buffer = 9
	else:
		jump_buffer = maxi(0, jump_buffer - 1)
	if grounded:
		coyote_ticks = 7
	if jump_buffer > 0 and coyote_ticks > 0:
		vy = -390.0
		jump_buffer = 0
		coyote_ticks = 0
	else:
		if not grounded:
			coyote_ticks = maxi(0, coyote_ticks - 1)
		if not jump and vy < -180:
			vy = -180
		vy += 900 * DT
	jump_held = jump

func _init(layout: String = CLASSIC, version: String = "") -> void:
	assert(layout in [CLASSIC, STORY, EXPANDED])
	if layout == EXPANDED:
		assert(version == HUMAN_V2 and Atlas.validate())
		level = EXPANDED
		profile = HUMAN_V2
		ground = Atlas.BANKS
		world_width = ground.back()[1]
		goal = Atlas.GOAL
		timed = false
	elif layout == STORY:
		level = STORY
		profile = version
		ground = STORY_GROUND
		hazards = Hazards.new(ground)
		hazards.bolt.fast_cast = profile == HUMAN_V2
		world_width = ground.back()[1]
		goal = STORY_GOAL
		timed = false


func surface(index: int) -> float:
	return ground[index][2] if level != CLASSIC else FLOOR_Y


func reset(_seed: int = 0) -> void:
	if level != CLASSIC:
		clear_inputs()
	if hazards:
		hazards.reset()
		hazards.bolt.unlocked = combat_bridge
	x = SPAWN
	y = FLOOR_Y
	vx = 0
	vy = 0
	grounded = true
	steps = 0
	reason = ""
	hazard_hit = false
	furthest = SPAWN
	gaps = 0
	reward = 0
	total = 0


# Keep elapsed steps and reward high-water marks across human retries.
func respawn(feet: Vector2) -> void:
	assert(level != CLASSIC and reason == "Fall")
	clear_inputs()
	if hazards:
		hazards.reset()
	x = feet.x
	y = feet.y
	vx = 0
	vy = 0
	grounded = true
	reason = ""
	hazard_hit = false
	reward = 0


func is_terminal() -> bool:
	return reason != ""


func step(action: int) -> void:
	reward = 0
	if is_terminal() or action < 0 or action >= (COMBAT_ACTIONS.size() if hazards else ACTIONS.size()):
		return
	var attack := action >= ACTIONS.size()
	action %= ACTIONS.size()
	var old_x := x
	var old_y := y
	var walking := grounded
	var target: float = [0, -1, 1][action % 3] * SPEED
	if profile == HUMAN_V2:
		_human_motion(target, action >= 3)
		if attack and hazards.bolt.unlocked and hazards.bolt.cooldown <= 6:
			attack_buffer = 6
		attack = hazards != null and attack_buffer > 0 and hazards.bolt.cooldown <= 1
		attack_buffer = 0 if attack else maxi(0, attack_buffer - 1)
	else:
		vx = target
		vy = -390.0 if grounded and action >= 3 else vy + 900 * DT
	x = clampf(x + vx * DT, 0, world_width)
	y += vy * DT
	hazard_hit = hazards != null and hazards.advance(Vector2(old_x, old_y), Vector2(x, y), DT, attack, SPEED * 2.5 * DT)
	grounded = false
	var main_landing := level != EXPANDED
	if level == EXPANDED and vy >= 0:
		# Inclusive seams share one height. Keep the highest crossing, then atlas order.
		for spans: Array in [ground, Atlas.TOPS]:
			for row: Array in spans:
				if row[0] > x:
					break
				if x <= row[1] and old_y <= row[2] and y >= row[2] and (not grounded or y > row[2]):
					y = row[2]
					vy = 0
					grounded = true
					main_landing = spans == ground
	elif (hazards and vy >= 0 and old_y <= LOOKOUT.position.y and y >= LOOKOUT.position.y
			and x >= LOOKOUT.position.x and x <= LOOKOUT.end.x):
		grounded = true
		y = LOOKOUT.position.y
		vy = 0
	elif vy >= 0:
		for i in ground.size():
			var segment: Array = ground[i]
			var floor_y := surface(i)
			if old_y <= floor_y and y >= floor_y and x >= segment[0] and x <= segment[1]:
				if hazards and not hazards.supports(i, x):
					continue
				grounded = true
				y = floor_y
				vy = 0
				break
	steps += 1
	reward = -0.01 + 0.05 * (x - old_x)
	if walking and grounded:
		reward += 0.02 * maxf(0, x - furthest)
	furthest = maxf(x, furthest)
	if walking and vy < 0:
		reward -= 0.5
	while (grounded and main_landing and gaps + 1 < ground.size()
			and ground[gaps][1] < ground[gaps + 1][0] and x >= ground[gaps + 1][0] + 8):
		gaps += 1
		reward += 4
	if grounded and x >= goal:
		reason = "Goal"
	elif hazard_hit or (Atlas.fallen(x, y) if level == EXPANDED else y > HEIGHT + 50):
		reason = "Fall"
	elif (timed and steps >= LIMIT) or (combat_bridge and steps >= COMBAT_LIMIT):
		reason = "Timeout"
	if is_terminal():
		reward += 100 if reason == "Goal" else -40
	total += reward


func observe() -> Array:
	var distance := GAP_SCALE
	var width := 0.0
	for i in range(1, ground.size()):
		if ground[i][0] >= x:
			distance = ground[i - 1][1] - x
			width = ground[i][0] - ground[i - 1][1]
			break
	return [
		x / world_width,
		clampf(distance / GAP_SCALE, -1, 1),
		width / 100,
		clampf((FLOOR_Y - y) / 220, -1, 1),
		vx / SPEED,
		clampf(vy / VERTICAL_SCALE, -1, 1),
		int(grounded),
		maxf(0, (goal - x) / world_width)
	]


# Separate story sensor for diagnostics. Never supplied to classic policies.
func observe_enemies_v1() -> Array:
	assert(level == STORY)
	var rows := []
	for enemy in hazards.enemies:
		var box := enemy.bounds
		rows.append([enemy.flying, enemy.at.x - x, enemy.at.y - y, enemy.direction,
			enemy.velocity.x, enemy.velocity.y, mini(enemy.state, 2), enemy.remaining,
			box.position.x - x, box.position.y - y, box.size.x, box.size.y])
	return rows


func observe_enemies_v2() -> Array:
	var rows := observe_enemies_v1()
	for i in rows.size():
		var enemy := hazards.enemies[i]
		rows[i][6] = enemy.state
		rows[i].append_array([enemy.home - x, enemy.heading, enemy.tick % 150,
			enemy.warning_left, enemy.raise_age])
	return rows


static func key(v: Array) -> String:
	var d: float = v[1] * GAP_SCALE
	var bucket := "near:%d" % floori(d / 10) if absf(d) <= 120 else "far:%d" % floori(d / 50)
	return (
		"%s|%d|%d|%d|%d"
		% [bucket, floori(v[2] * 3), floori((v[3] + 1) * 4), floori((v[5] + 1) * 4), v[6]]
	)


func combat_contract() -> Dictionary:
	var features: Array = CONTRACT.features + ["facing", "castDirection", "cooldownTicks"]
	for i in hazards.enemies.size():
		for field in ["dx", "dy", "hp", "vx", "vy", "state"]:
			features.append("enemy%d.%s" % [i, field])
	for i in 2:
		for field in ["dx", "dy", "direction", "remaining"]:
			features.append("bolt%d.%s" % [i, field])
	return {"schema": 1, "simulation": "story-combat-v3", "level": STORY,
		"observation": "combat-v1", "mapping": "combat-v1", "reward": "v2",
		"actions": COMBAT_ACTIONS, "features": features, "limit": COMBAT_LIMIT}


func observe_combat_v1() -> Array:
	var obs := observe()
	var bolt := hazards.bolt
	obs.append_array([bolt.facing, bolt.direction, bolt.cooldown])
	for enemy in hazards.enemies:
		obs.append_array([enemy.at.x - x, enemy.at.y - y, enemy.hp,
			enemy.velocity.x, enemy.velocity.y, enemy.state])
	# At most two live shots (55 ticks of flight, 36 ticks apart).
	for i in 2:
		if i < bolt.shots.size():
			var shot := bolt.shots[i]
			obs.append_array([shot.at.x - x, shot.at.y - y, shot.direction, bolt.RANGE - shot.distance])
		else:
			obs.append_array([0, 0, 0, 0])
	return obs


func snapshot() -> Dictionary:
	var obs := observe_combat_v1() if combat_bridge else observe()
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
		"key": null if combat_bridge else key(obs)
	}
