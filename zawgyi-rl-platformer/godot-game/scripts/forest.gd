extends Node2D

const Sim = preload("res://scripts/environment.gd")
const HERO = preload("res://assets/characters/zawgyi/spritesheet.png")
const VICTORY = preload("res://assets/characters/zawgyi/zawgyi_victory.png")
const DEFEAT = preload("res://assets/characters/zawgyi/defeat_nimation.png")
const GRASS = preload("res://assets/terrain/grass-platform.png")
const STONE = preload("res://assets/objects/philosopher-stone.png")
const EDGES := [0, 249, 497, 743, 989, 1238, 1478, 1715, 1950, 2172]
const FEET := [476, 477, 478, 478, 450, 441, 439, 440]
@onready var hero: AnimatedSprite2D = $Zawgyi
@onready var stone: AnimatedSprite2D = $Stone
@onready var camera: Camera2D = $Camera
var view := Vector2(960, Sim.HEIGHT)


func clip(
	sprite: AnimatedSprite2D,
	name_id: String,
	image: Texture2D,
	first: int,
	count: int,
	fps: float,
	loop := true
) -> void:
	var frames := sprite.sprite_frames
	frames.add_animation(name_id)
	frames.set_animation_speed(name_id, fps)
	frames.set_animation_loop(name_id, loop)
	var size := image.get_size() / Vector2(4, 2)
	for i in range(first, first + count):
		var part := AtlasTexture.new()
		part.atlas = image
		if image == STONE:
			part.region = Rect2(EDGES[i], 210, EDGES[i + 1] - EDGES[i], 272)
		else:
			var corner := Vector2(i % 4, floori(i / 4.0)) * size
			part.region = Rect2(corner.round(), (corner + size).round() - corner.round())
		frames.add_frame(name_id, part)


func _ready() -> void:
	$Canopy/Trees.scale = Vector2(Sim.WIDTH, Sim.HEIGHT) / $Canopy/Trees.texture.get_size()
	# Views wider than the level expose the backdrop edges; tile copies
	# on both sides so the forest continues instead of showing clear colour.
	for side: float in [-Sim.WIDTH, Sim.WIDTH]:
		var extra: Sprite2D = $Canopy/Trees.duplicate()
		extra.position = Vector2(side, 0)
		$Canopy.add_child(extra)
	get_viewport().size_changed.connect(fit)
	fit()
	for segment: Array in Sim.GROUND:
		var tile := Sprite2D.new()
		tile.texture = GRASS
		tile.centered = false
		tile.region_enabled = true
		tile.region_rect = Rect2(54, 145, 2063, 449)
		tile.offset.y = -217
		tile.scale = Vector2.ONE * (segment[1] - segment[0]) / 2063
		tile.position = Vector2(segment[0], Sim.FLOOR_Y)
		$Platforms.add_child(tile)
	stone.sprite_frames = SpriteFrames.new()
	clip(stone, "shine", STONE, 0, 9, 8)
	stone.position = Vector2(Sim.GOAL, Sim.FLOOR_Y - 17)
	stone.scale = Vector2.ONE * 36 / 272
	stone.play("shine")
	hero.sprite_frames = SpriteFrames.new()
	clip(hero, "idle", HERO, 0, 2, 2)
	clip(hero, "walk", HERO, 2, 4, 1 / 0.14)
	clip(hero, "rise", HERO, 6, 1, 6)
	clip(hero, "fall", HERO, 7, 1, 6)
	clip(hero, "win", VICTORY, 0, 8, 6, false)
	clip(hero, "lose", DEFEAT, 0, 8, 8, false)
	hero.frame_changed.connect(align_feet)


func fit(vp := Vector2.ZERO) -> void:
	# Anchor the visible height to the level so the floor and jump arcs are
	# never cropped; wider windows simply show more of the level sideways.
	if vp.x <= 0.0:
		vp = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	camera.zoom = Vector2.ONE * (vp.y / Sim.HEIGHT)
	view = vp / camera.zoom.x


func align_feet() -> void:
	if hero.animation == &"lose":
		hero.offset.y = 256 - FEET[hero.frame]


func render(env: Sim) -> void:
	var half := view.x * 0.5
	camera.position.x = (
		Sim.WIDTH * 0.5 if view.x >= Sim.WIDTH else clampf(env.x, half, Sim.WIDTH - half)
	)
	hero.position = Vector2(env.x, minf(env.y, Sim.HEIGHT - 12))
	hero.flip_h = env.vx < 0
	stone.visible = env.reason != "Goal"
	if env.steps == 0:
		camera.reset_smoothing()
		$Pickup.stop()
	if env.reason == "Goal":
		hero.scale = Vector2.ONE * 82 / 362
		hero.offset = Vector2(60, -156)
		hero.play("win")
		if DisplayServer.get_name() != "headless":
			$Pickup.play()
	elif env.is_terminal():
		hero.scale = Vector2.ONE * 82 / 512
		hero.play("lose")
		align_feet()
	else:
		hero.scale = Vector2.ONE * 82 / 444
		hero.offset = Vector2(0, -222)
		var pose := "walk" if env.vx else "idle"
		if not env.grounded:
			pose = "rise" if env.vy < 0 else "fall"
		hero.play(pose)
