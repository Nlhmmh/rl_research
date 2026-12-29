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
const WIDE_REGION := Rect2(59, 252, 1130, 382)
const SLAB := preload("res://assets/traps/forest/trap-crumbling-platform.png")
const BREAKING := preload("res://assets/traps/forest/trap-crumbling-destroy.png")
const ROCK := preload("res://assets/traps/forest/trap-falling-boulder.png")
const CHIPS := preload("res://assets/traps/forest/trap-rock-debris.png")
const CRACK := preload("res://assets/audio/effects/zawgyi_footstep.mp3")
const RUMBLE := preload("res://assets/audio/effects/zawgyi_skid.mp3")
const IMPACT := preload("res://assets/audio/effects/zawgyi_land.mp3")
const SHAKE := 2.0
const CHUNK_COUNT := 7

signal slab_event(collapsing: bool)

var state: H
var voice := AudioStreamPlayer.new()
var vine_material := ShaderMaterial.new()
var reduced := false
var left := 0.0
var right := 0.0
var previous_step := -1


func _init(model: H) -> void:
	state = model
	for enemy in state.enemies:
		var view: EnemyView = (Spirit if enemy.flying else Naga).instantiate()
		add_child(view)
		enemies.append(view)
	z_index = 3
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(voice)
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
		shadow.modulate = Color(0.08, 0.10, 0.06, 0.24)
		add_child(shadow)
		sprite.material = vine_material
		add_child(sprite)


func sync(step: int, centre: float, width: float, still: bool, db: float, audible: bool) -> float:
	left = centre - width / 2 - H.SPAN
	right = centre + width / 2 + H.SPAN
	for i in enemies.size():
		enemies[i].sync(state.enemies[i], left, right, still)
	if reduced != still:
		reduced = still
		vine_material.set_shader_parameter("sway", 0.0 if still else 1.0)
	queue_redraw()
	if previous_step == step:
		return 0
	previous_step = step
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
			elif rock.phase == P.IMPACT:
				if audible:
					_sound(IMPACT, db - 2, 0.55)
				return 0.0 if reduced else SHAKE
	return 0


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


func _draw() -> void:
	for i: int in H.LEDGES:
		var slab := state.fragile[i]
		if left < slab.at.x and slab.at.x < right:
			_platform(slab)
	for rock in state.rocks:
		if left < rock.at.x and rock.at.x < right:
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
			for i in 4:
				var t := fmod(rock.age / 38.0 + i * 0.25, 1)
				_chip(point + Vector2(i * 13 - 20, 24 + 270 * t * t), i, 1 - t)
	if rock.phase == P.IMPACT:
		alpha = 1 - smoothstep(0, H.FADE, rock.age)
		_burst(rock.at, rock.age)
	_boulder_shadow(rock, alpha)
	draw_set_transform(point, 0 if reduced else rock.drop / 155)
	_art(ROCK, Vector2.ZERO, 2 * H.RADIUS * 1024 / 710, Vector2(0.5, 0.502), alpha)
	draw_set_transform(Vector2.ZERO)


func _boulder_shadow(rock: H.Trap, alpha: float) -> void:
	# A high rock casts a diffuse shadow that tightens near the ground.
	var near := 0.0 if reduced else smoothstep(0, H.DROP, rock.drop)
	var radius := H.RADIUS * lerpf(1.18, 0.98, near)
	var softness := lerpf(0.62, 0.24, near)
	draw_set_transform(rock.at, 0, Vector2(1, 0.17))
	for i in 8:
		var inset := softness * i / 7.0
		var opacity := alpha * lerpf(0.085, 0.16, near)
		draw_circle(Vector2.ZERO, radius * (1 - inset), Color(0.025, 0.055, 0.035, opacity))
	draw_set_transform(Vector2.ZERO)


func _chip(point: Vector2, index: int, alpha: float) -> void:
	_art(CHIPS, point, 12, Vector2(0.5, 0.5), alpha, index % 4, 4)


func _burst(point: Vector2, age: int) -> void:
	if reduced or age >= H.FADE:
		return
	var t := float(age) / H.FADE
	for i in CHUNK_COUNT:
		var x := (2.0 * i / (CHUNK_COUNT - 1) - 1) * (16 + 48 * t)
		var y := 120 * t * t - (90 + i % 3 * 20) * t
		_chip(point + Vector2(x, y), i, 1 - t)
		draw_circle(point + Vector2(x, -10 * t), 4 + 9 * t, Color(0.8, 0.68, 0.53, 0.32 * (1 - t)))
