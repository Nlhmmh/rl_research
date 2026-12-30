extends RefCounted
## Feet anchor for naga, body centre for spirits. All times in fixed ticks.
enum State { IDLE, PATROL, DETECT, INVESTIGATE, THREATEN, RECOVER, RETURN }
# Platform, left and right centre limits, flight height (zero for naga).
const ROUTES := [
	[4, 2330, 2430, 30], [5, 2780, 2910, 0],
	[6, 3540, 3610, 105], [8, 4350, 4400, 103], [9, 4710, 4850, 99],
	[12, 6330, 6410, 0], [14, 7190, 7235, 100], [15, 7526, 7582, 0],
]
const REST := 48
const BOB := 6.0
const SPIRIT_RANGE := 186.0
const NAGA_RANGE := 156.0
const EXIT_MARGIN := 18.0
const FACE_MARGIN := 5.0
const WARNING_PERIOD := 150
const LOWER := 30
const APPROACH := 0.6
const PREFERRED := 68.0
const INVESTIGATION_RADIUS := 96.0
const SPIRIT_SIZE := Vector2(19, 24)
const NAGA_SIZE := Vector2(34, 32)
var flying: bool
var left: float
var right: float
var baseline: float
var speed: float
var detect_ticks: int
var recovery_ticks: int
var territory: Vector2
var home: float
var heading: int
var warning_left: int
var raise_age: int
var state: State
var remaining: int
var at: Vector2
var velocity: Vector2
var direction: int
var bounds: Rect2
var tick: int
var hp: int
var hit_tick: int
var hit_direction: int

func _init(row: Array, platform: Array) -> void:
	flying = row[3] > 0
	left = row[1]
	right = row[2]
	baseline = platform[2] - row[3]
	speed = 72 if flying else 54
	detect_ticks = 30 if flying else 45
	recovery_ticks = 90 if flying else 60
	territory = Vector2(platform[0], platform[1])
	assert(left >= platform[0] + 28 and right <= platform[1] - 28 and right > left)
	reset()

func reset() -> void:
	tick = 0
	hp = 2 if flying else 3
	hit_tick = -100
	hit_direction = 0
	state = State.IDLE
	remaining = REST
	direction = 1
	heading = 1
	home = left
	warning_left = 0
	raise_age = 0
	at = Vector2(left, baseline)
	velocity = Vector2.ZERO
	_align()

func _align() -> void:
	var size := SPIRIT_SIZE if flying else NAGA_SIZE
	bounds = Rect2(at - size * Vector2(0.5, 0.5 if flying else 1.0), size)

func advance(feet: Vector2, dt: float) -> void:
	var previous := at
	var returning := state == State.RETURN
	tick += 1
	remaining = maxi(0, remaining - 1)
	warning_left = maxi(0, warning_left - 1)
	var tracking := state == State.DETECT or state == State.INVESTIGATE or state == State.THREATEN
	var margin := EXIT_MARGIN if tracking else 0.0
	var dx := feet.x - at.x
	var nearby := absf(dx) <= (SPIRIT_RANGE if flying else NAGA_RANGE) + margin
	nearby = nearby and absf(feet.y - 31 - baseline) <= 120 + margin
	if flying:
		nearby = nearby and feet.x >= territory.x and feet.x <= territory.y
	if nearby:
		if state == State.IDLE or state == State.PATROL:
			home = at.x
		if not tracking:
			state = State.DETECT
			remaining = detect_ticks - raise_age
		if absf(dx) > FACE_MARGIN:
			direction = 1 if dx > 0 else -1
		if warning_left == 0:
			warning_left = WARNING_PERIOD
		raise_age = mini(detect_ticks, raise_age + 1)
		if remaining == 0:
			state = State.THREATEN
			if flying and absf(dx) > PREFERRED:
				var reach := INVESTIGATION_RADIUS
				var goal := clampf(feet.x - signf(dx) * PREFERRED, home - reach, home + reach)
				goal = clampf(goal, left, right)
				if signf(goal - at.x) == signf(dx):
					state = State.INVESTIGATE
					at.x = move_toward(at.x, goal, speed * APPROACH * dt)
	elif tracking:
		state = State.RECOVER
		warning_left = 0
		remaining = recovery_ticks + (0 if flying else LOWER)
	elif state == State.RECOVER:
		if not flying and remaining < LOWER:
			raise_age = roundi(detect_ticks * float(remaining) / LOWER)
		else:
			raise_age = mini(detect_ticks, raise_age + 1)
		if remaining == 0:
			state = State.RETURN if flying else State.PATROL
	elif state == State.RETURN:
		direction = 1 if home > at.x else -1
		at.x = move_toward(at.x, home, speed * APPROACH * dt)
		if at.x == home:
			state = State.PATROL
			raise_age = 0
	elif state == State.IDLE and remaining == 0:
		state = State.PATROL
	if state == State.PATROL and not returning:
		direction = heading
		# Ease through each turn without stalling at the endpoint.
		var edge := minf(at.x - left, right - at.x)
		var pace := lerpf(0.35, 1.0, smoothstep(0, 9, edge))
		at.x = clampf(at.x + direction * speed * pace * dt, left, right)
		if at.x == left or at.x == right:
			heading *= -1
	if flying:
		at.y = baseline + BOB * sin(TAU * (tick % 150) / 150.0)
	velocity = (at - previous) / dt
	_align()
