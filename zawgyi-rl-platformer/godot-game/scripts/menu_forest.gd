extends Control

# All coordinates use the illustration's half-resolution design space.
const ART := Vector2(960, 540)
const STONE := Vector2(860, 394)
const LEAF = preload("res://assets/backgrounds/menu-leaf.svg")
const LEAF_COLORS := [Color("95b24d"), Color("b2a33c"), Color("d48932")]
const Type = preload("res://scripts/menu_type.gd")
const Fantasy = preload("res://scripts/fantasy.gd")
const FIREFLIES := 20
const DUST := 16
const LEAVES := 4
const EMBERS := 10
var random := RandomNumberGenerator.new()
var drift := 0.0
var cover_scale := 1.0
var burst := -5.0
var burst_origin := STONE
var glow := GradientTexture2D.new()
var field: Control
var motes: Array[Mote] = []

enum Kind { FLY, DUST_GRAIN, LEAF_FALL, EMBER }

class Mote:
	var kind: Kind
	var origin: Vector2
	var velocity: Vector2
	var phase: float
	var radius: float
	var age: float
	var life: float
	var color: Color


func build(ui: Fantasy) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = ART
	ui.add_child(self)
	ui.move_child(self, 0)
	# Opaque backdrop matching the artwork's average tone: the screen
	# fade-in must reveal this, never the black clear colour beneath.
	var backing := ColorRect.new()
	backing.color = Color("92977e")
	backing.mouse_filter = MOUSE_FILTER_IGNORE
	ui.pin(self, backing, PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = preload("res://assets/backgrounds/menu-background-1920x1080.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = TEXTURE_FILTER_LINEAR
	art.mouse_filter = MOUSE_FILTER_IGNORE
	ui.pin(self, art, PRESET_FULL_RECT)
	var light := ColorRect.new()
	var lighting := ShaderMaterial.new()
	lighting.shader = preload("res://scripts/menu_light.gdshader")
	lighting.set_shader_parameter("stone", STONE)
	lighting.set_shader_parameter("motion", 0.0 if ui.reduced else 1.0)
	light.material = lighting
	light.mouse_filter = MOUSE_FILTER_IGNORE
	ui.pin(self, light, PRESET_FULL_RECT)
	ui.appear(light, 0.1, 0.8)
	var fit := func() -> void:
		var cover := maxf(ui.size.x / ART.x, ui.size.y / ART.y)
		position = ui.size * 0.5 - ART * 0.5
		pivot_offset = ART * 0.5
		cover_scale = cover
		scale = Vector2.ONE * cover * (1.0 if ui.reduced else 1.015)
	ui.resized.connect(fit)
	fit.call()
	set_process(not ui.reduced)
	if ui.reduced:
		return
	field = Control.new()
	field.mouse_filter = MOUSE_FILTER_IGNORE
	ui.pin(self, field, PRESET_FULL_RECT)
	field.draw.connect(_paint)
	glow.width = 24
	glow.height = 24
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0, 0.18, 0.45, 1])
	glow.gradient.colors = PackedColorArray([Type.SPARK, Type.DUST, Color("f6bd6555"), Color("f6bd6500")])
	_seed(Kind.FLY, FIREFLIES)
	_seed(Kind.DUST_GRAIN, DUST)
	_seed(Kind.LEAF_FALL, LEAVES)
	_seed(Kind.EMBER, EMBERS)


func _seed(kind: Kind, count: int) -> void:
	for i in count:
		var mote := Mote.new()
		mote.kind = kind
		_reset(mote)
		mote.age = random.randf() * mote.life
		motes.append(mote)


func _reset(m: Mote) -> void:
	m.age = 0
	m.phase = random.randf() * TAU
	var side := random.randi_range(0, 1)
	m.origin = Vector2(random.randf_range(15, 276) + side * 660, random.randf_range(100, 525))
	m.color = Type.DUST
	match m.kind:
		Kind.FLY:
			m.life = random.randf_range(5, 12)
			m.velocity = Vector2(random.randf_range(6, 14), random.randf_range(5, 10))
			m.radius = random.randf_range(4, 8)
		Kind.DUST_GRAIN:
			m.life = random.randf_range(6, 10)
			m.velocity = Vector2(random.randf_range(-3, 3), random.randf_range(-11, -5))
			m.radius = random.randf_range(0.55, 1.25)
		Kind.LEAF_FALL:
			m.life = random.randf_range(12, 19)
			m.origin.y = random.randf_range(0, 175)
			m.velocity = Vector2(6 if side == 0 else -5, random.randf_range(13, 21))
			m.radius = random.randf_range(4.5, 8)
			m.color = LEAF_COLORS[random.randi_range(0, 2)]
			m.age = -random.randf_range(1, 5)
		Kind.EMBER:
			m.origin = STONE + Vector2(random.randf_range(-23, 23), 12)
			m.life = random.randf_range(2.6, 4.8)
			m.velocity = Vector2(m.origin.x - STONE.x, -random.randf_range(45, 87)) / m.life
			m.radius = random.randf_range(2.5, 5.5)


func _process(delta: float) -> void:
	drift += delta * TAU / 24.0
	# Transform the whole illustration, shader and mote field together.
	scale = Vector2.ONE * cover_scale * (1.015 + 0.005 * sin(drift))
	position = (get_parent().size - ART) * 0.5 + cover_scale * Vector2(4 * sin(drift), 2 * cos(drift))
	for m in motes:
		m.age += delta
		if m.age >= m.life:
			_reset(m)
	burst += delta
	if burst > 1.1:
		burst = -random.randf_range(3, 6.9)
		burst_origin = STONE + Vector2(random.randf_range(-19, 19), random.randf_range(-25, 0))
	field.queue_redraw()


func _paint() -> void:
	for m in motes:
		if m.age < 0:
			continue
		var fade := sin(PI * m.age / m.life)
		var t := m.age + m.phase
		var p := m.origin + m.velocity * m.age
		match m.kind:
			Kind.FLY:
				p = m.origin + m.velocity * Vector2(sin(t), cos(t * 0.73)) + Vector2(7, 5) * sin(t * 0.47)
				_glow(p, m.radius, fade * (0.76 + 0.23 * sin(t * 2.4)))
			Kind.DUST_GRAIN:
				p.x += 4 * sin(t)
				field.draw_circle(p, m.radius, Color(m.color, fade * (0.72 + 0.25 * sin(3 * t))), true, -1, true)
			Kind.LEAF_FALL:
				p.x += 13 * sin(t * 0.84)
				field.draw_set_transform(p, 0.64 * sin(t) + m.phase, Vector2(1, 0.7 + 0.3 * cos(t)))
				var half := Vector2(m.radius, m.radius * 0.5)
				field.draw_texture_rect(LEAF, Rect2(-half, half * 2), false, Color(m.color, fade * 0.88))
				field.draw_set_transform(Vector2.ZERO)
			Kind.EMBER:
				p.x += 3 * sin(t * 1.6)
				_glow(p, m.radius, fade)
				if m.phase < 1.6:
					_star(p, 2.4, fade)
	if burst > 0:
		var strength := sin(PI * burst / 1.1)
		for i in 3:
			var p := burst_origin + Vector2.UP.rotated(i - 1.0) * burst * 17
			_glow(p, 8, strength)
			_star(p, 4 * strength, strength)


func _glow(p: Vector2, radius: float, opacity: float) -> void:
	var half := Vector2.ONE * radius
	field.draw_texture_rect(glow, Rect2(p - half, half * 2), false, Color(Color.WHITE, opacity))


func _star(p: Vector2, radius: float, opacity: float) -> void:
	var tint := Color(Type.SPARK, opacity)
	field.draw_line(p - Vector2.UP * radius, p + Vector2.UP * radius, tint, 1, true)
	field.draw_line(p - Vector2.RIGHT * radius, p + Vector2.RIGHT * radius, tint, 1, true)
