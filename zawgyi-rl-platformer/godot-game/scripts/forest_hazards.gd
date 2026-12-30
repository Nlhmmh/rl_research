extends RefCounted
## Story only. All durations in simulation ticks at 60 Hz.
const Patrol = preload("res://scripts/forest_patrol.gd")
const Bolt = preload("res://scripts/arcane_bolt.gd")
var bolt := Bolt.new()
var terrain: Array[Rect2] = []
var enemies: Array[Patrol] = []
enum Phase { STABLE, WARNING, COLLAPSING, INACTIVE, REGENERATING, WAITING, FALLING, IMPACT, COOLDOWN }
const LEDGES := [7, 9, 12, 14]
const SPAN := 120.0
const CRACK := 48
const FPS := 12.0
const BREAK := ceili(6 * 60 / FPS)
const REBUILD := 240
const FADE := 18
const RUMBLE := 72
const COOLDOWN := 300
const DROP := 302.0
const GRAVITY := 1100.0
const RADIUS := 29.0
const BODY := Vector2(10, 62) # half width, height above feet
# Platform index, centre, visible width. Tips and outer leaves are forgiving.
const SMALL_WIDTH := 60
const WIDE_WIDTH := 94
# Inset spike crowns and shorter outer vines, in world pixels.
const CROWNS := {SMALL_WIDTH: Vector2(34, 27), WIDE_WIDTH: Vector2(64, 26)}
const FRINGES := {SMALL_WIDTH: Vector2(49, 15), WIDE_WIDTH: Vector2(81, 15)}
const BUSHES := [
	[3, 1930, SMALL_WIDTH], [5, 2790, WIDE_WIDTH],
	[8, 4370, SMALL_WIDTH], [10, 5260, WIDE_WIDTH],
	[13, 6800, SMALL_WIDTH], [15, 7575, WIDE_WIDTH],
]
# Platform index, centre, trigger half-width, warning ticks.
const ROCKS := [[11, 5985, 90, RUMBLE], [13, 6650, 72, RUMBLE]]

class Trap:
	var at: Vector2
	var phase: Phase
	var age := 0
	var inside := false
	var drop := 0.0
	var trigger := 0.0
	var warning := CRACK

	func enter(next: Phase) -> void:
		phase = next
		age = 0

var fragile: Dictionary[int, Trap] = {}
var rocks: Array[Trap] = []
var thorns: Array[Rect2] = []
var fringes: Array[Rect2] = []


func _init(ground: Array) -> void:
	for row: Array in ground:
		terrain.append(Rect2(row[0], row[2], row[1] - row[0], 540))
	for route: Array in Patrol.ROUTES:
		enemies.append(Patrol.new(route, ground[route[0]]))
	for row: Array in BUSHES:
		var size: Vector2 = CROWNS[row[2]]
		var fringe: Vector2 = FRINGES[row[2]]
		var base := Vector2(row[1], ground[row[0]][2])
		thorns.append(Rect2(base - Vector2(size.x / 2, size.y), size))
		fringes.append(Rect2(base - Vector2(fringe.x / 2, fringe.y), fringe))
	for i: int in LEDGES:
		var slab := Trap.new()
		slab.at = Vector2(ground[i][1] - SPAN / 2, ground[i][2])
		fragile[i] = slab
	for row: Array in ROCKS:
		var rock := Trap.new()
		rock.at = Vector2(row[1], ground[row[0]][2])
		rock.trigger = row[2]
		rock.warning = row[3]
		rocks.append(rock)
	reset()


# Snapshot of the winning swept test. Never used to decide a collision.
var contact := &"gap"
var point := Vector2.ZERO
var actor_index := -1

func reset() -> void:
	bolt.reset()
	contact = &"gap"
	actor_index = -1
	for enemy in enemies:
		enemy.reset()
	for slab: Trap in fragile.values():
		slab.enter(Phase.STABLE)
	for rock in rocks:
		rock.enter(Phase.WAITING)
		rock.inside = false
		rock.drop = 0


# Called only on a downward surface crossing, including walking onto the lip.
func supports(index: int, x: float) -> bool:
	var slab: Trap = fragile.get(index)
	if slab == null or x < slab.at.x - SPAN / 2:
		return true
	if slab.phase == Phase.STABLE:
		slab.enter(Phase.WARNING)
	return slab.phase == Phase.WARNING


func advance(old: Vector2, feet: Vector2, dt: float, attack := false, travel := 7.5) -> bool:
	var body := Rect2(feet - Vector2(BODY.x, BODY.y), Vector2(BODY.x * 2, BODY.y))
	var swept := body.merge(Rect2(body.position + old - feet, body.size))
	for i: int in LEDGES:
		var slab := fragile[i]
		slab.age += 1
		match slab.phase:
			Phase.WARNING:
				if slab.age >= slab.warning:
					slab.enter(Phase.COLLAPSING)
			Phase.COLLAPSING:
				if slab.age >= BREAK:
					slab.enter(Phase.INACTIVE)
			Phase.INACTIVE:
				if slab.age >= REBUILD:
					slab.enter(Phase.REGENERATING)
			Phase.REGENERATING:
				var volume := Rect2(slab.at - Vector2(SPAN / 2, 0), Vector2(SPAN, 34))
				if slab.age >= FADE and not volume.intersects(swept):
					slab.enter(Phase.STABLE)
	for i: int in LEDGES:
		var slab := fragile[i]
		var edge := slab.at.x + SPAN / 2
		terrain[i].end.x = edge if slab.phase in [Phase.STABLE, Phase.WARNING] else edge - SPAN
	bolt.advance(feet, feet.x - old.x, attack, travel, enemies, terrain)
	var hit := false
	for enemy in enemies:
		if enemy.hp == 0:
			enemy.tick += 1
			continue
		var before := enemy.bounds
		enemy.advance(feet, dt)
		var volume := before.merge(enemy.bounds)
		if swept.intersects(volume):
			contact = &"spirit" if enemy.flying else &"naga"
			point = swept.intersection(volume).get_center()
			actor_index = enemies.find(enemy)
			hit = true
	for i in thorns.size():
		if swept.intersects(thorns[i]) or swept.intersects(fringes[i]):
			contact = &"thorn"
			var thorn := thorns[i] if swept.intersects(thorns[i]) else fringes[i]
			point = swept.intersection(thorn).get_center()
			actor_index = -1
			hit = true
	for rock in rocks:
		var inside := absf(feet.x - rock.at.x) <= rock.trigger and feet.y <= rock.at.y + 4
		rock.age += 1
		match rock.phase:
			Phase.WAITING:
				if inside and not rock.inside:
					rock.enter(Phase.WARNING)
			Phase.WARNING:
				if rock.age >= rock.warning:
					rock.enter(Phase.FALLING)
			Phase.FALLING:
				var start := rock.at - Vector2(0, RADIUS + DROP - rock.drop)
				var previous := rock.drop
				rock.drop = minf(DROP, 0.5 * GRAVITY * pow(rock.age * dt, 2))
				# Distance between the vertical centre sweep and the swept body.
				var dx := maxf(0, absf(start.x - swept.get_center().x) - swept.size.x / 2)
				var dy := maxf(0, maxf(start.y - swept.end.y,
					swept.position.y - (start.y + rock.drop - previous)))
				if dx * dx + dy * dy <= RADIUS * RADIUS:
					contact = &"rock"
					point = start.clamp(swept.position, swept.end)
					actor_index = -1
					hit = true
				if rock.drop >= DROP:
					rock.enter(Phase.IMPACT)
			Phase.IMPACT:
				if rock.age >= FADE:
					rock.enter(Phase.COOLDOWN)
			Phase.COOLDOWN:
				if rock.age >= COOLDOWN:
					rock.drop = 0
					rock.enter(Phase.WAITING)
		rock.inside = inside
	return hit
