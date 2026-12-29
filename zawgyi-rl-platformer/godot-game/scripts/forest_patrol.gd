extends RefCounted
## Feet anchor for naga, body centre for spirits. All times in fixed ticks.
enum State { IDLE, PATROL, ALERT }
# Platform, left and right centre limits, flight height (zero for naga).
const ROUTES := [
	[4, 2320, 2410, 30],
	[6, 3505, 3585, 0], [7, 3920, 4015, 105], [9, 4760, 4860, 101],
	[11, 5820, 5910, 98], [12, 6305, 6334, 0],
	[13, 6650, 6680, 104], [14, 7145, 7173, 0],
]
const REST := 48
const BOB := 6.0
const DETECTION := Vector2(132, 120)
const SPIRIT_SIZE := Vector2(19, 24)
const NAGA_SIZE := Vector2(34, 32)
var flying: bool
var left: float
var right: float
var baseline: float
var speed: float
var warning: int
var state: State
var remaining: int
var at: Vector2
var velocity: Vector2
var direction: int
var bounds: Rect2
var tick: int
var inside: bool

func _init(row: Array, platform: Array) -> void:
	flying = row[3] > 0
	left = row[1]
	right = row[2]
	baseline = platform[2] - row[3]
	speed = 72 if flying else 54
	warning = 42 if flying else 57
	assert(left >= platform[0] + 28 and right <= platform[1] - 28 and right > left)
	reset()

func reset() -> void:
	tick = 0
	state = State.IDLE
	remaining = REST
	direction = 1
	inside = false
	at = Vector2(left, baseline)
	velocity = Vector2.ZERO
	_align()

func _align() -> void:
	var size := SPIRIT_SIZE if flying else NAGA_SIZE
	bounds = Rect2(at - size * Vector2(0.5, 0.5 if flying else 1.0), size)

func advance(feet: Vector2, dt: float) -> void:
	var previous := at
	tick += 1
	if remaining > 0:
		remaining -= 1
		if remaining == 0:
			state = State.PATROL
	var delta := (feet - Vector2(0, 31) - at).abs()
	var nearby := delta.x <= DETECTION.x and delta.y <= DETECTION.y
	if nearby and not inside and state == State.PATROL:
		state = State.ALERT
		remaining = warning
	# Hysteresis keeps bobbing near the detection boundary from retriggering.
	inside = (nearby and state != State.IDLE) or (inside and delta.x < DETECTION.x + 18 and delta.y < DETECTION.y + 18)
	if state == State.PATROL:
		# Ease through each turn without stalling at the endpoint.
		var edge := minf(at.x - left, right - at.x)
		var pace := lerpf(0.35, 1.0, smoothstep(0, 9, edge))
		at.x = clampf(at.x + direction * speed * pace * dt, left, right)
		if at.x == left or at.x == right:
			direction *= -1
	if flying:
		at.y = baseline + BOB * sin(TAU * (tick % 150) / 150.0)
	velocity = (at - previous) / dt
	_align()
