extends Node2D

const Fx = preload("res://scripts/fx_textures.gd")
const Bird = preload("res://scenes/songbird.tscn")
const Songbird = preload("res://scripts/songbird.gd")
const Terrain = preload("res://scripts/terrain/terrain_renderer.gd")
@export var sheet: Texture2D = preload("res://assets/relics/heart-of-forest/heart-of-forest-float.png")
@export var frames := 8
@export var gold := Color("ffda75")
@export var emerald := Color("52ffc2")
# Source pixels in the integrated platform, in trial order.
const SEALS := [Vector2(700, 223), Vector2(739, 223), Vector2(778, 223)]

func local_point(pixel: Vector2) -> Vector2:
	return (pixel - Terrain.ALTAR_AXIS) * Terrain.SANCTUARY_SCALE

var seal_points: Array[Marker2D] = []
var recess: Marker2D
var peak: Marker2D
var bird: Songbird
var held := Sprite2D.new()
var heart := AnimatedSprite2D.new()
var glow := Fx.glow()
var clock := 0.0
var light := 0.0
var reveal := 0.0
var flight := 0.0
var target: Vector2
var reduced := false
var mote_count := 15

func marker(id: String, at: Vector2) -> Marker2D:
	var point := Marker2D.new()
	point.name = id
	point.position = at
	add_child(point)
	return point

func _ready() -> void:
	for i in SEALS.size():
		seal_points.append(marker("Seal%d" % i, local_point(SEALS[i])))
	recess = marker("Socket", local_point(Vector2(739, 130)))
	peak = marker("Float", recess.position + Vector2.UP * 80)
	bird = Bird.instantiate()
	add_child(bird)
	bird.position = marker("Perch", local_point(Vector2(835, 150))).position
	bird.flip_h = true
	bird.pose(&"idle")
	add_child(held)
	held.z_index = 4
	held.hide()
	add_child(heart)
	heart.hide()
	heart.z_index = 3
	heart.scale = Vector2.ONE * 0.23
	heart.sprite_frames = SpriteFrames.new()
	heart.sprite_frames.set_animation_speed(&"default", 6)
	# Round cell edges independently (1493 / 8). Preserve baked bob around y=336.
	var stride := float(sheet.get_width()) / frames
	for i in frames:
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = Rect2(roundi(i * stride), 212, roundi((i + 1) * stride) - roundi(i * stride), 248)
		tile.filter_clip = true
		heart.sprite_frames.add_frame(&"default", tile)

func _process(delta: float) -> void:
	var lens := get_viewport().get_camera_2d()
	if not reduced and lens and absf(lens.position.x - position.x) < 950:
		clock += delta
		queue_redraw()

func illuminate(value: float) -> void:
	light = value
	queue_redraw()

func rise(value: float) -> void:
	reveal = value
	heart.show()
	heart.self_modulate = Color.WHITE.lerp(Color(1.08, 1.19, 1.11), value)
	heart.modulate.a = smoothstep(0, 0.45, value)
	heart.position = recess.position.lerp(peak.position, smoothstep(0, 0.72, value))
	if not reduced and value > 0.72:
		heart.position.y -= 3.0 * sin(PI * (value - 0.72) / 0.28)
	queue_redraw()

func path(t: float) -> Vector2:
	return peak.position.lerp(target, t) + Vector2.UP * sin(PI * t) * (6 if reduced else 30)

func acquire(value: float) -> void:
	flight = value
	var t := smoothstep(0, 0.8, value)
	heart.position = path(t)
	heart.modulate.a = 1 - smoothstep(0, 0.2, value)
	held.show()
	held.position = heart.position
	held.modulate.a = 1 - heart.modulate.a
	held.scale = Vector2.ONE * lerpf(43, 23, t) / 801.0
	queue_redraw()

func settle() -> void:
	heart.stop()
	heart.hide()
	reveal = 0
	flight = 0
	illuminate(3)

func _halo(at: Vector2, radius: float, tint: Color, alpha: float) -> void:
	draw_texture_rect(glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, Color(tint, alpha))

func _burst(at: Vector2, t: float, radius: float) -> void:
	if reduced or t <= 0 or t >= 1:
		return
	for i in 12:
		var ray := Vector2.from_angle(i * TAU / 12)
		draw_circle(at + ray * radius * t, 1.3, Color(gold if i % 2 else emerald, 1 - t))

func _draw() -> void:
	_halo(peak.position, 100, gold, 0.22 + 0.04 * sin(clock))
	if not reduced:
		for i in mote_count:
			var y := fmod(clock * 12 + i * 47, -peak.position.y)
			draw_circle(Vector2(sin(i * 14.3 + clock * 0.35) * 66, -y), 0.95, Color(gold, 0.74 * sin(PI * y / -peak.position.y)))
	for i in SEALS.size():
		var t := clampf(light - i, 0, 1)
		var point := seal_points[i].position
		_halo(point, 12, gold, smoothstep(0, 0.68, t) * 0.92)
		draw_arc(point, 15 * Terrain.SANCTUARY_SCALE, 0, TAU, 24, Color(gold, t), 0.85, true)
		_burst(point, t, 12)
		if t > 0 and t < 1 and not reduced:
			for j in 8:
				var k := clampf(t * 1.55 - 0.25 - j * 0.04, 0, 1)
				var arc := Vector2.UP * 10.0 * sin(k * PI)
				draw_circle(point.lerp(recess.position, k) + arc, 1.5, Color(gold.lerp(emerald, k), sin(k * PI)))
	_halo(recess.position, 38, emerald, smoothstep(2.68, 3, light) * 0.54)
	if held.visible:
		_halo(held.position, 30, emerald, 0.6)
		_halo(held.position, 18, gold, 0.55)
	if reveal <= 0:
		return
	var at := heart.position
	_halo(at, 72, emerald, maxf(held.modulate.a if held.visible else 0, heart.modulate.a) * 0.84)
	_halo(at, 48, gold, heart.modulate.a * 0.62)
	if reduced:
		return
	for i in 2:
		var r := clampf(reveal * 1.6 - i * 0.4, 0, 1)
		draw_arc(at, 12 + 68 * r, 0, TAU, 56, Color(gold, sin(PI * r) * 0.55), 1, true)
	for i in 14:
		var a := clock * 1.7 + i * TAU / 14
		var p := at + Vector2(cos(a) * 40, sin(a) * 16)
		if flight > 0:
			p = path(smoothstep(0, 0.8, maxf(0, flight - i * 0.013)))
		draw_circle(p, 1.4, Color(emerald if i % 2 else gold, (1 - smoothstep(0.75, 0.95, flight)) * (1 - i / 18.0)))
	_burst(target, (flight - 0.79) / 0.21, 46)
