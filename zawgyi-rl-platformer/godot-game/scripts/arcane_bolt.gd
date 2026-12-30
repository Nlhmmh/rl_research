extends RefCounted

const Patrol = preload("res://scripts/forest_patrol.gd")
const COOLDOWN := 36
const RELEASE := 12 # First tick on frame 4 at 16 fps.
const RANGE := 410.0
const FPS := 16.0

class Shot:
	var at: Vector2
	var direction: int
	var distance := 0.0
	var age := 0

var fast_cast := false
var unlocked := false
var facing := 1
var direction := 1
var cooldown := 0
var shots: Array[Shot] = []
# Transient output, never read by physics.
var impacts: Array[Vector2] = []
var defeated: Array[Vector2] = []
var released := false
var muzzle: Vector2

func reset() -> void:
	cooldown = 0
	facing = 1
	direction = 1
	shots.clear()
	_clear_events()

func _clear_events() -> void:
	impacts.clear()
	defeated.clear()
	released = false

func frame() -> int:
	return floori((COOLDOWN - cooldown) * (20.0 if fast_cast else FPS) / 60.0)

func advance(feet: Vector2, vx: float, attack: bool, travel: float,
		enemies: Array[Patrol], terrain: Array[Rect2]) -> void:
	_clear_events()
	if vx != 0:
		facing = 1 if vx > 0 else -1
	cooldown = maxi(0, cooldown - 1)
	if attack and unlocked and cooldown == 0:
		cooldown = COOLDOWN
		direction = facing
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.age += 1
		var step := minf(travel, RANGE - shot.distance)
		shot.distance += step
		_move(shot, step, enemies, terrain)
	if cooldown == COOLDOWN - (9 if fast_cast else RELEASE):
		released = true
		var shot := Shot.new()
		shot.direction = direction
		shot.at = feet - Vector2(0, 46)
		shots.append(shot)
		# Sweep to the staff tip too, so point-blank shots cannot skip a target.
		_move(shot, 40, enemies, terrain)
		muzzle = shot.at

func _crossing(box: Rect2, start: Vector2, end: Vector2) -> Variant:
	if start.y < box.position.y or start.y > box.end.y:
		return null
	if maxf(start.x, end.x) < box.position.x or minf(start.x, end.x) > box.end.x:
		return null
	return Vector2(clampf(start.x, box.position.x, box.end.x), start.y)

func _move(shot: Shot, length: float, enemies: Array[Patrol], terrain: Array[Rect2]) -> void:
	var end := shot.at + Vector2(shot.direction * length, 0)
	var target: Patrol
	var blocked := false
	for solid in terrain:
		var hit: Variant = _crossing(solid.grow(12), shot.at, end)
		if hit != null:
			end = hit
			blocked = true
	for enemy in enemies:
		if enemy.hp == 0:
			continue
		var hit: Variant = _crossing(enemy.bounds.grow(16), shot.at, end)
		if hit != null:
			end = hit
			target = enemy
	shot.at = end
	if target:
		target.hp -= 1
		target.hit_tick = target.tick
		target.hit_direction = shot.direction
		if target.hp == 0:
			target.velocity = Vector2.ZERO
			defeated.append(target.bounds.get_center())
	if target or blocked:
		impacts.append(end)
	if target or blocked or shot.distance >= RANGE:
		shots.erase(shot)
