extends Node2D

const Tx = preload("res://scripts/fx_textures.gd")

var glow: Sprite2D
var motes: CPUParticles2D
var reduced := false
var frequency := 1.6
var elapsed := 0.0
var active := false


func place(texture: Texture2D, height: float, base: float, mirror: bool) -> void:
	var art := Sprite2D.new()
	art.texture = texture
	art.flip_h = mirror
	art.scale = Vector2.ONE * height / texture.get_height()
	art.position.y = (0.5 - base) * height + 3.0
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(art)
	var shadow := Sprite2D.new()
	shadow.texture = Tx.glow()
	shadow.modulate = Color(0.02, 0.08, 0.06, 0.72)
	shadow.scale = Vector2(texture.get_width() * art.scale.x, 11) / 64
	shadow.show_behind_parent = true
	add_child(shadow)
	set_process(false)


func illuminate(y: float, tint: Color, radius: float, count: int, burst := false) -> void:
	glow = Sprite2D.new()
	glow.texture = Tx.glow()
	glow.modulate = tint
	glow.position.y = -y
	glow.scale = Vector2.ONE * radius / 32
	add_child(glow)
	elapsed = position.x
	set_process(true)
	var gate := VisibleOnScreenEnabler2D.new()
	gate.rect = Rect2(-140, -240, 280, 280)
	add_child(gate)
	if count == 0:
		return
	motes = CPUParticles2D.new()
	motes.emitting = false
	motes.one_shot = burst
	motes.amount = count
	motes.texture = Tx.spark()
	motes.position = glow.position
	motes.color = tint
	motes.lifetime = 0.85 if burst else 3.4
	motes.explosiveness = 0.92 if burst else 0.0
	motes.direction = Vector2.UP
	motes.spread = 115 if burst else 32
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 28 if burst else 5
	motes.initial_velocity_max = 78 if burst else 14
	motes.scale_amount_min = 0.15
	motes.scale_amount_max = 0.46
	if not burst:
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(radius * 0.65, 6)
	add_child(motes)


func apply_quality(tier: int, quiet: bool) -> void:
	reduced = quiet
	set_process(glow != null and not quiet)
	if glow and quiet:
		glow.modulate.a = 0.8 if active else 0.45
	if motes:
		motes.visible = tier > 0 and not quiet
		motes.emitting = motes.visible and not motes.one_shot


func _process(delta: float) -> void:
	elapsed += delta
	glow.modulate.a = (0.77 if active else 0.44) + 0.11 * sin(elapsed * frequency) + 0.04 * sin(elapsed * frequency * 2.7)
