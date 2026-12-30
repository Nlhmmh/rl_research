extends Node2D
## Story presentation only. One clock, one burst and one transient voice.
const View = preload("res://scripts/hazard_view.gd")
const Camera = preload("res://scripts/camera_controller.gd")
const PROFILES := {
	&"spirit": {color = "ec3158", stop = 0.075, shake = 4, kick = 14, count = 8,
		flash = 0.85, ring = 31, edge = 0.28, ms = 60},
	&"naga": {color = "ff3754", stop = 0.085, shake = 5, kick = 19, count = 9,
		flash = 0.94, ring = 26, edge = 0.34, ms = 75},
	&"thorn": {color = "ff2344", stop = 0.07, shake = 4, kick = 11, count = 7,
		flash = 0.95, ring = 21, edge = 0.32, ms = 60},
	&"rock": {color = "ffc687", stop = 0.09, shake = 7, kick = 9, count = 10,
		flash = 0.9, ring = 36, edge = 0.38, ms = 100},
	# The existing fall sequence owns wind and fade. HazardView draws slab debris.
	&"gap": {ms = 40, edge = 0.18},
	&"slab": {ms = 20, shake = 1.8},
}

var voice := AudioStreamPlayer.new()
var edge := ColorRect.new()
var flash := ShaderMaterial.new()
var hero: AnimatedSprite2D
var camera: Camera
var original: Material
var enemy: View.EnemyView
var profile: Dictionary
var kind: StringName
var age := 0.0
var hold := 0.0
var direction := 1.0
var still := false
var onset_db := 0.0
var pulse_until := 0
var second_pulse := 0


func setup(player: AnimatedSprite2D, lens: Camera, overlay: CanvasLayer) -> void:
	hero = player
	camera = lens
	z_index = 6
	voice.bus = &"Sound Effects"
	add_child(voice)
	flash.shader = preload("res://scripts/impact_flash.gdshader")
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://scripts/impact_edge.gdshader")
	edge.material = shade
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.hide()


func pulse(ms: int, twice := false, priority := false) -> void:
	var now := Time.get_ticks_msec()
	if not priority and (now < pulse_until or second_pulse > 0):
		return
	second_pulse = now + 85 if twice else 0
	pulse_until = now + ms
	Input.vibrate_handheld(ms)


func sound(stream: AudioStream, db: float, pitch: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	voice.stream = stream
	onset_db = db - 6
	voice.volume_db = onset_db
	voice.pitch_scale = pitch * (0.98 if Time.get_ticks_msec() % 2 else 1.02)
	voice.play()


func slab(collapse: bool, db: float, reduced: bool) -> void:
	var slab_profile: Dictionary = PROFILES.slab
	if collapse:
		sound(preload("res://assets/audio/sfx/traps/platform-collapse.wav"), db, 1.0)
		if not reduced:
			kind = &"slab"
			profile = slab_profile
			age = 0
			hold = 0
			direction = 1
	else:
		sound(preload("res://assets/audio/sfx/traps/crumbling-warning.wav"), db + 3, 1.0)
		pulse(slab_profile.ms, false, true)


func rock_landed(db: float, reduced: bool) -> void:
	sound(preload("res://assets/audio/sfx/traps/boulder-impact.wav"), db, 1.0)
	pulse(85, false, true)
	if not reduced:
		kind = &"landing"
		profile = {shake = 5.5}
		age = 0
		hold = 0
		direction = 1


func begin(view: View, reduced: bool, db: float) -> void:
	clear()
	var state := view.state
	kind = state.contact
	profile = PROFILES[kind]
	still = reduced
	age = 0
	hold = 0.0 if still else profile.get("stop", 0.0)
	pulse(profile.ms, false, true)
	edge.show()
	if kind != &"gap":
		position = state.point
		direction = -1 if position.x > hero.position.x else 1
		original = hero.material
		hero.material = flash
		hero.pause()
		camera.set_frozen(not still)
		if state.actor_index >= 0:
			enemy = view.enemies[state.actor_index]
		view.voice.stop()
		if kind == &"rock":
			sound(preload("res://assets/audio/sfx/traps/boulder-impact.wav"), db, 1.0)
		else:
			sound(preload("res://assets/audio/sfx/player/player-hit.wav"), db, 1.0)
	_update()


func clear() -> void:
	second_pulse = 0
	pulse_until = 0
	voice.stop()
	edge.hide()
	if hero.material == flash:
		hero.material = original
		camera.set_frozen(false)
	if enemy:
		enemy.sprite.set_instance_shader_parameter("contact", 0.0)
		enemy.scale = Vector2.ONE
		enemy.skew = 0
		enemy.sprite.position = Vector2.ZERO
		enemy = null
	camera.impact_offset(Vector2.ZERO)
	kind = &""
	queue_redraw()


func advance(delta: float) -> void:
	if second_pulse and Time.get_ticks_msec() >= second_pulse:
		pulse(18, false, true)
	if kind == &"":
		return
	age += delta
	if kind in [&"slab", &"landing"] and age >= 0.22:
		camera.impact_offset(Vector2.ZERO)
		kind = &""
	elif age >= 0.44:
		clear()
	else:
		_update()


func _update() -> void:
	var t := maxf(0, age - hold)
	if kind == &"gap":
		edge.color = Color(0.01, 0.05, 0.08, profile.edge * sin(PI * age / 0.44))
		return
	if kind not in [&"slab", &"landing"]:
		# Leave room for the defeat cue, especially with the longer magic clip.
		if voice.playing:
			voice.volume_db = onset_db - 48 * smoothstep(0.075, 0.18, age)
		edge.color = Color(0.42, 0, 0.04, profile.edge * (0.3 if still else 1.0) * (1 - smoothstep(0, 0.31, age)))
		var tint := Color("ed2548", 0.36 * (1 - smoothstep(0.08, 0.22, age)))
		if not still:
			tint = Color("fff7dc", profile.flash).lerp(tint, smoothstep(0.045, 0.085, age))
		flash.set_shader_parameter("tint", tint)
		queue_redraw()
		if enemy:
			enemy.sprite.set_instance_shader_parameter("contact", (0.32 if still else 0.85) * (1 - smoothstep(0, 0.2, t)))
		if still or age < hold:
			return
		camera.set_frozen(false)
		if enemy:
			var recoil := smoothstep(0, 0.045, t) * (1 - smoothstep(0.045, 0.22, t))
			enemy.scale = Vector2(1 + recoil * 0.08, 1 - recoil * 0.15)
			if kind == &"naga":
				enemy.skew = -direction * recoil * 0.16
			else:
				enemy.sprite.position.x = -direction * recoil * 6
	var axis := Vector2(direction, -0.45)
	if kind in [&"rock", &"slab", &"landing"]:
		axis = Vector2(direction * 0.35, 1)
	var impulse: float = profile.shake * cos(t * 86) * pow(maxf(0, 1 - t / 0.22), 2)
	camera.impact_offset(axis * impulse)


func displacement(t: float, airborne: bool, vy: float) -> Vector2:
	var x := direction * float(profile.kick) * (1 - pow(1 - clampf(t / 0.16, 0, 1), 3))
	var y := -7 * sin(PI * minf(t / 0.18, 1))
	if airborne:
		y += clampf(vy, -100, 180) * t + 450 * t * t
	return Vector2(x, y)


func _draw() -> void:
	if kind in [&"", &"slab", &"landing", &"gap"]:
		return
	var color := Color(profile.color)
	var gold := Color("ffe497")
	var count: int = 3 if still else profile.count
	var t := maxf(0, age - hold)
	if not still:
		var a := 1 - smoothstep(0.04, 0.16, age)
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i * PI / 4 + 0.18)
			var side := ray.orthogonal() * 2.5
			var length := (22 if i % 2 == 0 else 12) * (0.45 + smoothstep(0, 0.1, age))
			draw_colored_polygon(PackedVector2Array([-side, ray * length, side]), Color(gold if i % 2 else color, a))
		if t > 0 and t < 0.25:
			draw_arc(Vector2.ZERO, lerpf(5, profile.ring, sqrt(t * 4)), 0, TAU, 32, Color(color, 0.8 - t * 3.2), 1.5)
	for i in count:
		var ray := Vector2.RIGHT.rotated(i * TAU / count + 0.3)
		var p := ray * (6 + t * (22 if still else 74 + i % 3 * 30))
		p.y += 160 * t * t
		var alpha := 1 - smoothstep(0.1, 0.34, t)
		draw_set_transform(p.round(), ray.angle() + t * 4)
		if kind == &"rock":
			var cell := Vector2(View.CHIPS.get_size()) / Vector2(4, 1)
			draw_circle(Vector2.ZERO, 6, Color(color, alpha * 0.24))
			draw_texture_rect_region(View.CHIPS, Rect2(-5, -5, 10, 10), Rect2(Vector2(cell.x * (i % 4), 0), cell), Color(Color.WHITE, alpha))
		else:
			var ink := color if i % 2 or kind == &"thorn" else gold
			draw_rect(Rect2(-3, -1, 11 if kind == &"thorn" else 6, 2), Color(ink, alpha))
