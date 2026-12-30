extends Control

const Fantasy = preload("res://scripts/fantasy.gd")
const Type = preload("res://scripts/menu_type.gd")
const PLAY_PERIOD := 3.6
const WATCH_PERIOD := 4.4
const FLOAT_PERIOD := 3.2
const AURA_PERIOD := 3.8
const SWEEP_PERIOD := 6.1
const SWEEP_DURATION := 0.86
const FLOAT_DISTANCE := 5.0
const DUST_COUNT := 10

class Mote:
	var age: float
	var lifetime: float
	var offset: Vector2
	var drift: Vector2
	var radius: float
	var sparkle: bool

	func reset(random: RandomNumberGenerator) -> void:
		lifetime = random.randf_range(1.5, 3.0)
		age = -random.randf_range(0.0, 0.45)
		offset = Vector2(random.randf_range(10, 52), random.randf_range(3, 16))
		drift = Vector2(random.randf_range(-3, 4), -random.randf_range(4, 8))
		radius = random.randf_range(0.65, 1.4)
		sparkle = random.randf() < 0.22


var caption: Type
var halo: TextureRect
var base: Color
var reduced: bool
@onready var carrier: Node2D = get_parent()
var clock := 0.0
var primary: bool
var entrance := 0.0
var compression := 1.0
var random := RandomNumberGenerator.new()
var motes: Array[Mote] = []
var sweep: ShaderMaterial
var petal := PackedVector2Array([Vector2(-6, 0), Vector2(0, -4), Vector2(6, 0), Vector2(0, 4)])
var wing := PackedVector2Array([Vector2(-2, -5), Vector2(5, -4), Vector2(10, 0), Vector2(5, 4), Vector2(-2, 5)])
var light := 0.0:
	set(value):
		light = value
		if reduced:
			queue_redraw()
var flash := 0.0:
	set(value):
		flash = value
		if reduced:
			queue_redraw()


func _init(ui: Fantasy, key: String) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	# Fractional motion needs interpolation even when the game uses nearest filtering.
	texture_filter = TEXTURE_FILTER_LINEAR
	reduced = ui.reduced
	primary = key == "Play Game"
	base = Type.PRIMARY if primary else Type.SECONDARY
	caption = Type.new(key, 22 if TranslationServer.get_locale() == "my" else 29, Type.SERIF, 700)
	halo = ui.aura(self, Type.LIGHT, Vector2(caption.ink.size.x + 156, 62))
	ui.pin(self, caption, PRESET_FULL_RECT)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	halo.resized.connect(func() -> void: halo.pivot_offset = halo.size * 0.5)
	halo.pivot_offset = halo.size * 0.5
	if reduced:
		return
	sweep = ShaderMaterial.new()
	sweep.shader = preload("res://scripts/menu_gold.gdshader")
	for i in DUST_COUNT:
		var mote := Mote.new()
		mote.reset(random)
		mote.age = random.randf() * mote.lifetime
		motes.append(mote)


func _ready() -> void:
	visibility_changed.connect(_visibility)
	_visibility()


func _visibility() -> void:
	set_process(is_visible_in_tree() and not reduced)


func _process(delta: float) -> void:
	clock += delta
	_pose()
	queue_redraw()
	if light <= 0:
		return
	for mote in motes:
		mote.age += delta
		if mote.age >= mote.lifetime:
			mote.reset(random)


func _pose() -> void:
	var wave := sin(TAU * clock / PLAY_PERIOD) if primary else sin(TAU * clock / WATCH_PERIOD + 1.8)
	var lift := lerpf(2.5, 5.0 if primary else 4.0, light)
	carrier.position.y = entrance - wave * lift
	var breath := (wave + 1.0) * 0.5 * lerpf(0.01, 0.027 if primary else 0.015, light)
	scale = Vector2.ONE * compression * (1.0 + breath)


func _draw() -> void:
	var mid := size * 0.5
	var half := caption.ink.size.x * 0.5
	var breath := sin(TAU * clock / AURA_PERIOD)
	var idle := 23.0 + sin(TAU * clock / 4.85)
	var selected := 17.0 - FLOAT_DISTANCE * sin(TAU * clock / FLOAT_PERIOD)
	var distance := half + lerpf(idle, selected, light)
	halo.scale = Vector2.ONE * (1.0 + 0.035 * breath)
	caption.modulate = base.lerp(Type.PRESSED, light)
	halo.modulate.a = minf(1.0, light * (0.68 + 0.15 * breath) + flash * 0.3)
	var gold := Color(Type.GOLD.lerp(Type.HIGHLIGHT, flash * 0.8), 0.47 + light * 0.53)
	for side: int in [-1, 1]:
		draw_set_transform(mid + Vector2.RIGHT * side * distance, 0, Vector2(side, 1))
		draw_colored_polygon(petal, gold)
		draw_polyline(wing, gold, 1, true)
		draw_line(Vector2(10, 0), Vector2(40, 0), gold, 1, true)
		draw_circle(Vector2(42, 0), 1.4, gold, true, -1, true)
		if not reduced and light > 0:
			var phase := fmod(clock + (0.24 if side == 1 else 0.0), 3.55)
			if phase < 1.0:
				var x := 43 * (1.0 - phase)
				var shine := Color(Type.SPARK, sin(PI * phase) * light)
				draw_line(Vector2(x - 3, 0), Vector2(x + 3, 0), shine, 1.2, true)
				_star(Vector2(x, 0), 2.7, shine)
	draw_set_transform(Vector2.ZERO)
	if reduced:
		return
	if light <= 0:
		if caption.material:
			caption.material = null
		return
	var progress := fmod(clock + 4.6, SWEEP_PERIOD) / SWEEP_DURATION
	if progress < 1:
		var reach := half + 18
		sweep.set_shader_parameter("sweep_x", mid.x + lerpf(-reach, reach, progress))
		sweep.set_shader_parameter("strength", light)
		if not caption.material:
			caption.material = sweep
	elif caption.material:
		caption.material = null
	for i in motes.size():
		var mote := motes[i]
		if mote.age <= 0:
			continue
		var offset := mote.offset + mote.age * mote.drift
		offset.x = (half + offset.x) * (-1 if i % 2 else 1)
		var opacity := sin(PI * mote.age / mote.lifetime) * light
		draw_circle(mid + offset, mote.radius, Color(Type.DUST, opacity), true, -1, true)
		if mote.sparkle:
			_star(mid + offset, 3.6, Color(Type.SPARK, opacity))


func _star(point: Vector2, radius: float, tint: Color) -> void:
	var dx := Vector2.RIGHT * radius * 0.72
	var dy := Vector2.DOWN * radius
	draw_line(point - dx, point + dx, tint, 1, true)
	draw_line(point - dy, point + dy, tint, 1, true)
