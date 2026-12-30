extends Node2D

const Bolt = preload("res://scripts/arcane_bolt.gd")
const CAST = preload("res://assets/characters/zawgyi/sprites/zawgyi-cast.png")
const PROJECTILE = preload("res://assets/effects/arcane-bolt/arcane-bolt-projectile.png")
const BURST = preload("res://assets/effects/arcane-bolt/arcane-bolt-cast-burst.png")
const IMPACT = preload("res://assets/effects/arcane-bolt/arcane-bolt-impact.png")
# Unequal crops. Anchors are between the feet in source pixels.
const EDGES := [20, 245, 492, 749, 1023, 1260, 1480]
const ANCHORS := [119, 359, 601, 838, 1102, 1362]
const TIPS := [Vector2(21,-47), Vector2(26,-48), Vector2(31,-68),
	Vector2(40,-56), Vector2(31,-49), Vector2(21,-47)]
const FEET := [473, 473, 474, 474, 473, 473]
var state: Bolt
var bursts: Array[Dictionary] = []
var reduced := false

func setup(hero: AnimatedSprite2D, bolt: Bolt) -> void:
	state = bolt
	z_index = 3
	var frames := hero.sprite_frames
	frames.add_animation("cast")
	frames.set_animation_speed("cast", Bolt.FPS)
	frames.set_animation_loop("cast", false)
	for i in 6:
		var part := AtlasTexture.new()
		part.atlas = CAST
		part.region = Rect2(EDGES[i], 160, EDGES[i + 1] - EDGES[i], 320)
		part.filter_clip = true
		frames.add_frame("cast", part)

func pose(hero: AnimatedSprite2D) -> void:
	var i := state.frame()
	hero.animation = &"cast"
	hero.pause()
	hero.frame = i
	hero.flip_h = state.direction < 0
	hero.scale = Vector2.ONE * 82 / 310
	var centre: float = (EDGES[i] + EDGES[i + 1]) * 0.5
	var recoil := 8 if i == 4 and not reduced else 0
	hero.offset = Vector2((centre - ANCHORS[i] - recoil) * state.direction, 320 - FEET[i])

func sync(fresh: bool, still: bool) -> void:
	reduced = still
	if fresh:
		for fx in bursts:
			fx.age += 1
		bursts = bursts.filter(func(fx: Dictionary) -> bool: return fx.age < 23)
		if state.released:
			bursts.append({"at": state.muzzle, "age": 0, "kind": BURST, "dir": state.direction})
		for at in state.impacts:
			bursts.append({"at": at, "age": 0, "kind": IMPACT, "dir": 1})
		for at in state.defeated:
			bursts.append({"at": at, "age": 0, "kind": null, "dir": 1})
	queue_redraw()

func _strip(sheet: Texture2D, at: Vector2, frame: int, count: int, width: float, dir: int) -> void:
	var cell := sheet.get_width() / float(count)
	var source := Rect2(roundf(cell * frame), 320 - cell / 2, floorf(cell), cell)
	draw_set_transform(at, 0, Vector2(dir, 1))
	draw_texture_rect_region(sheet, Rect2(Vector2.ONE * -width / 2, Vector2.ONE * width), source)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for shot in state.shots:
		draw_circle(shot.at, 10, Color("183149aa"))
		_strip(PROJECTILE, shot.at - Vector2(14 * shot.direction, 0), floori(shot.age / 5.0) % 4, 4, 84, shot.direction)
		draw_circle(shot.at, 3, Color("fff6bf"))
	for fx in bursts:
		var frame := floori(fx.age * Bolt.FPS / 60.0)
		if fx.kind == BURST and frame < 5:
			# The painted thrust is ten pixels above the horizontal damage ray.
			_strip(BURST, fx.at + Vector2.UP * maxf(0, 10 - fx.age * 3), frame, 5, 54, fx.dir)
		elif fx.kind == IMPACT:
			_strip(IMPACT, fx.at, frame, 6, 68, 1)
		if not reduced:
			var t: float = fx.age / 23.0
			for i in (16 if fx.kind == null else 5):
				var offset := Vector2.RIGHT.rotated(i * 2.4) * (5 + t * (18 + i))
				offset.y -= t * t * 18
				var color := Color("98ffda") if i % 2 else Color("ffe38e")
				draw_circle(fx.at + offset, 2 * (1 - t), color)
