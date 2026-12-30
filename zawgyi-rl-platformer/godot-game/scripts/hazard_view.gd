extends Node2D
## One shared draw layer and one effects voice per story scene.
const H = preload("res://scripts/forest_hazards.gd")
const Spirit = preload("res://scenes/forest_spirit.tscn")
const Naga = preload("res://scenes/forest_naga.tscn")
const EnemyView = preload("res://scripts/enemy_view.gd")
var enemies: Array[EnemyView] = []
const P = H.Phase
const SMALL := preload("res://assets/traps/forest/trap-thorn-small.png")
const WIDE := preload("res://assets/traps/forest/trap-thorn-wide.png")
const SWAY := preload("res://scripts/thorn_sway.gdshader")
# Alpha bounds in original pixels, before Godot import downscaling.
const SMALL_REGION := Rect2(84, 320, 852, 456)
const WIDE_REGION := Rect2(59, 251, 1130, 383)
const SLAB := preload("res://assets/traps/forest/trap-crumbling-platform.png")
const BREAKING := preload("res://assets/traps/forest/trap-crumbling-destroy.png")
const ROCK := preload("res://assets/traps/forest/trap-falling-boulder.png")
const CHIPS := preload("res://assets/traps/forest/trap-rock-debris.png")
const RUMBLE := preload("res://assets/audio/effects/zawgyi_skid.mp3")
const CHUNK_COUNT := 7

signal rock_landed
signal slab_event(collapsing: bool)

var state: H
var warning := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var vine_material := ShaderMaterial.new()
var reduced := false
var left := 0.0
var right := 0.0
var previous_step := -1
var alert_after := 0
var last_enemy_tick := -1
var contact_time := 0.0
var contact_rock := H.Trap.new()


func _init(model: H) -> void:
	state = model
	for enemy in state.enemies:
		var view: EnemyView = (Spirit if enemy.flying else Naga).instantiate()
		add_child(view)
		enemies.append(view)
	z_index = 3
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	voice.bus = &"Sound Effects"
	add_child(voice)
	warning.bus = &"Sound Effects"
	add_child(warning)
	warning.volume_db = -9
	vine_material.shader = SWAY
	for i in state.thorns.size():
		var bush := state.thorns[i]
		var width := float(H.BUSHES[i][2])
		var small := width == H.SMALL_WIDTH
		var sprite := Sprite2D.new()
		sprite.texture = SMALL if small else WIDE
		var source := Vector2(1024, 1024) if small else Vector2(1248, 832)
		var region := SMALL_REGION if small else WIDE_REGION
		var ratio := sprite.texture.get_size() / source
		sprite.region_enabled = true
		sprite.region_rect = Rect2(region.position * ratio, region.size * ratio)
		sprite.region_filter_clip_enabled = true
		sprite.scale = Vector2.ONE * width / sprite.region_rect.size.x
		sprite.offset.y = -sprite.region_rect.size.y * 0.5
		sprite.position = Vector2(bush.get_center().x, bush.end.y)
		# Project just the root silhouette onto the grass, independent of sway.
		var shadow := Sprite2D.new()
		shadow.texture = sprite.texture
		var roots := sprite.region_rect
		roots.position.y += roots.size.y * 0.75
		roots.size.y *= 0.25
		shadow.region_enabled = true
		shadow.region_rect = roots
		shadow.region_filter_clip_enabled = true
		shadow.scale = sprite.scale * Vector2(1, 0.38)
		shadow.position = sprite.position + Vector2(0.5, 0.25)
		shadow.modulate = Color(0.12, 0.025, 0.15, 0.46)
		add_child(shadow)
		sprite.material = vine_material
		add_child(sprite)


func sync(step: int, centre: float, width: float, still: bool, db: float, audible: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	left = centre - width / 2 - H.SPAN
	right = centre + width / 2 + H.SPAN
	var tick := state.enemies[0].tick
	if tick < last_enemy_tick:
		alert_after = 0
	if warning.playing and (not audible or tick < last_enemy_tick):
		warning.stop()
	for i in enemies.size():
		enemies[i].sync(state.enemies[i], left, right, still)
		var enemy := state.enemies[i]
		var age := H.Patrol.WARNING_PERIOD - enemy.warning_left
		if enemy.hp > 0 and enemy.state == H.Patrol.State.DETECT and age < 6 and tick - age > last_enemy_tick and enemies[i].visible:
			if audible and tick >= alert_after and not warning.playing:
				alert_after = tick + 120
				warning.stream = preload("res://assets/audio/sfx/enemies/forest-spirit-alert.wav") if enemy.flying else preload("res://assets/audio/sfx/enemies/naga-alert.wav")
				warning.pitch_scale = randf_range(0.96, 1.04)
				warning.volume_db = db - 9
				warning.play()
	last_enemy_tick = tick
	if reduced != still:
		reduced = still
		vine_material.set_shader_parameter("sway", 0.0 if still else 1.0)
	queue_redraw()
	if previous_step == step:
		return
	previous_step = step
	vine_material.set_shader_parameter("phase_time", step / 60.0)
	for i: int in H.LEDGES:
		var slab := state.fragile[i]
		if slab.age == 0 and left < slab.at.x and slab.at.x < right and audible:
			if slab.phase == P.WARNING:
				slab_event.emit(false)
			elif slab.phase == P.COLLAPSING:
				slab_event.emit(true)
	for rock in state.rocks:
		if rock.age == 0 and left < rock.at.x and rock.at.x < right:
			if rock.phase == P.WARNING and audible:
				_sound(RUMBLE, db - 10, 0.48)
			elif rock.phase == P.IMPACT and audible:
				rock_landed.emit()


func _sound(stream: AudioStream, db: float, pitch: float) -> void:
	voice.stream = stream
	voice.volume_db = db
	voice.pitch_scale = pitch
	voice.play()


# Fit an equal atlas cell uniformly using its measured source-space anchor.
func _art(tex: Texture2D, point: Vector2, width: float, anchor: Vector2,
		alpha := 1.0, frame := 0, cells := 1) -> void:
	var cell := tex.get_size() / Vector2(cells, 1)
	var size := cell * (width / cell.x)
	draw_texture_rect_region(tex, Rect2(point - size * anchor, size),
		Rect2(Vector2(frame * cell.x, 0), cell), Color(1, 1, 1, alpha))


# The simulator stops at contact. Finish only the artwork on the defeat clock.
func advance_rock(seconds: float) -> void:
	contact_time = seconds
	queue_redraw()


func _after_contact(rock: H.Trap) -> H.Trap:
	var elapsed := rock.age / 60.0 + contact_time
	var landing := sqrt(2.0 * H.DROP / H.GRAVITY)
	if rock.phase == P.IMPACT:
		elapsed += landing
	contact_rock.at = rock.at
	contact_rock.drop = minf(H.DROP, 0.5 * H.GRAVITY * elapsed * elapsed)
	if elapsed < landing:
		contact_rock.phase = P.FALLING
		contact_rock.age = floori(elapsed * 60)
	else:
		contact_rock.age = floori((elapsed - landing) * 60)
		contact_rock.phase = P.IMPACT if contact_rock.age < H.FADE else P.COOLDOWN
	return contact_rock


func _draw() -> void:
	if not reduced:
		for i in state.thorns.size():
			var bush := state.thorns[i]
			var t := ((previous_step + i * 53) % 137) / 40.0
			if left < bush.position.x and bush.position.x < right and t < 1:
				var tip := Vector2(bush.get_center().x + 8 * sin(i + t), bush.position.y - 12 * t)
				draw_circle(tip, 1.15, Color(1, 0.13, 0.09, sin(PI * t)))
	for i: int in H.LEDGES:
		var slab := state.fragile[i]
		if left < slab.at.x and slab.at.x < right:
			_platform(slab)
	for rock in state.rocks:
		if left < rock.at.x and rock.at.x < right:
			if contact_time > 0 and rock.phase in [P.FALLING, P.IMPACT] and absf(rock.at.x - state.point.x) <= H.RADIUS:
				_boulder(_after_contact(rock))
			else:
				_boulder(rock)


func _platform(slab: H.Trap) -> void:
	var point := slab.at
	var alpha := 1.0
	match slab.phase:
		P.INACTIVE:
			return
		P.COLLAPSING:
			var frame := mini(5, floori(slab.age * H.FPS / 60))
			_art(BREAKING, point, H.SPAN / 0.92, Vector2(0.5, 0.155), 1, frame, 6)
			_burst(point, slab.age)
			return
		P.REGENERATING:
			alpha = smoothstep(0, H.FADE, slab.age) * 0.78
		P.WARNING:
			if not reduced:
				point.x += sin(slab.age * 1.7) * 2 * slab.age / slab.warning
				for i in 3:
					var t := fmod(slab.age / 24.0 + i * 0.33, 1)
					_chip(point + Vector2((i - 1) * 36, 25 + t * t * 56), i, 1 - t)
	_art(SLAB, point, H.SPAN * 1248 / 1080, Vector2(0.5, 0.35), alpha)


func _boulder(rock: H.Trap) -> void:
	if rock.phase in [P.WAITING, P.COOLDOWN]:
		return
	var alpha := 1.0
	var point := rock.at - Vector2(0, H.RADIUS + H.DROP - rock.drop)
	if rock.phase == P.WARNING:
		alpha = smoothstep(0, 16, rock.age)
		if not reduced:
			point.x += sin(rock.age * 0.85) * 0.9 * rock.age / rock.warning
			for i in 2:
				var t := clampf((rock.age - 9 - i * 29) / 32.0, 0, 1)
				if t > 0 and t < 1:
					var origin := point + Vector2(23 * i - 12, 25)
					_chip(origin + Vector2(0, 112 * t * t), i, 0.72 * (1 - t))
					draw_circle(origin + Vector2(0, 35 * t), 2 + 2 * t,
						Color(0.76, 0.66, 0.52, 0.21 * sin(PI * t)))
	if rock.phase == P.FALLING and not reduced:
		for i in 5:
			var t := fmod(rock.age / 17.0 + i * 0.2, 1)
			var trail := point + Vector2((i - 2) * 12, -minf(rock.drop, 18 + 58 * t))
			draw_circle(trail, 3 + 5 * t, Color(0.85, 0.71, 0.58, 0.34 * (1 - t)))
			_chip(trail, i, 1 - t)
	if rock.phase == P.IMPACT:
		alpha = 1 - smoothstep(0, H.FADE, rock.age)
		if state.contact != &"rock":
			_burst(rock.at, rock.age, 1.4)
	_boulder_shadow(rock, 1.0 if rock.phase == P.WARNING else alpha)
	draw_set_transform(point, 0 if reduced else rock.drop / 155)
	_art(ROCK, Vector2.ZERO, 2 * H.RADIUS * 1024 / 710, Vector2(0.5, 0.502), alpha)
	draw_set_transform(Vector2.ZERO)


func _boulder_shadow(rock: H.Trap, alpha: float) -> void:
	var warning := smoothstep(0, rock.warning, rock.age) if rock.phase == P.WARNING else 1.0
	var near := smoothstep(0, H.DROP, rock.drop)
	draw_set_transform(rock.at, 0, Vector2(1, 0.16))
	# Feather the shadow inward, keeping its outer edge at the impact radius.
	for i in 6:
		var radius := H.RADIUS * (1 - i * lerpf(0.12, 0.06, near))
		draw_circle(Vector2.ZERO, radius, Color(0.045, 0.06, 0.035, alpha * (0.045 + 0.06 * warning + 0.05 * near)))
	draw_set_transform(Vector2.ZERO)


func _chip(point: Vector2, index: int, alpha: float) -> void:
	_art(CHIPS, point, 12, Vector2(0.5, 0.5), alpha, index % 4, 4)


func _burst(point: Vector2, age: int, force := 1.0) -> void:
	if reduced or age >= H.FADE:
		return
	var t := float(age) / H.FADE
	for i in CHUNK_COUNT:
		var x := (2.0 * i / (CHUNK_COUNT - 1) - 1) * (16 + 48 * t)
		var y := 120 * t * t - (90 + i % 3 * 20) * t
		_chip(point + Vector2(x, y) * force, i, 1 - t)
		draw_circle(point + Vector2(x, -10 * t), (4 + 9 * t) * force, Color(0.8, 0.68, 0.53, 0.32 * (1 - t)))
