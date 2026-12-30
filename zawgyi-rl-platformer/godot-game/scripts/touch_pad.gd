extends Control
## Ethereal forest touch pad (reusable gameplay control).
## Custom-drawn only: a Control has no theme StyleBox, so nothing paints a
## rectangle behind the disc. Input is hit-tested by controls.gd against
## this node's rect (the touch target); every draw here uses the centred
## visible disc, so tweens/ripples/particles animate only the visuals and
## never the hit rect. Decorative drawing never intercepts input
## (mouse_filter is IGNORE; main.gd routes touches via _input).

const BG := Color("142f29")
const MOVE_ICON := Color("e4eddb")
const MOVE_OUTLINE := Color("b6d6b4")
const MOVE_GLOW := Color("a8e6bd")
const JUMP_OUTLINE := Color("e9d38d")
const JUMP_ICON := Color("ffedbb")
const JUMP_GLOW := Color("ffd98a")
const PARTICLE := Color("f5dfa5")

const BG_ALPHA_IDLE := 0.30
const BG_ALPHA_HELD := 0.46
const OUTLINE_WIDTH := 1.25
const PRESS_SECONDS := 0.09
const RELEASE_SECONDS := 0.18
const BREATHE_SECONDS := 1.75

const ICON = preload("res://assets/ui/icons/icon-arcane-bolt.png")
var cooldown := 0.0:
	set(value):
		if cooldown != value:
			cooldown = value
			queue_redraw()

func activate() -> void:
	if not reduced_motion:
		_spawn_activation()

var glyph := ""
# Mirrored held state (main.gd via set_held); read by _pad_state transition checks.
var pad_pressed := false
var breathe_on := false
var reduced_motion := false

var _visible_diameter := 68.0
var _vis_scale := 1.0:
	set(value):
		_vis_scale = value
		queue_redraw()
var _glow := 0.0:
	set(value):
		_glow = value
		queue_redraw()
var _ripple := -1.0:
	set(value):
		_ripple = value
		queue_redraw()
var _particles: Array = []
var _tween: Tween
var _breathe_tween: Tween


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


func setup(key: String, visible_diameter: float, hit_diameter: float) -> void:
	glyph = key
	set_diameters(visible_diameter, hit_diameter)
	set_meta("pad_key", key)
	tooltip_text = tr({"move_left": "Jump left", "move_right": "Jump right", "leap": "Jump", "attack": "Arcane Bolt"}[key])
	accessibility_name = tooltip_text
	resized.connect(queue_redraw)


func set_diameters(visible_diameter: float, hit_diameter: float) -> void:
	_visible_diameter = visible_diameter
	custom_minimum_size = Vector2.ONE * hit_diameter
	queue_redraw()


func _is_jump() -> bool:
	return glyph == "leap"


func set_held(value: bool) -> void:
	if value == pad_pressed:
		return
	pad_pressed = value
	_kill_tweens()
	if value:
		_stop_breathe()
		if reduced_motion:
			_vis_scale = 0.94
			_glow = 1.0
		else:
			_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_vis_scale", 0.94, PRESS_SECONDS)
			_tween.parallel().tween_property(self, "_glow", 1.0, PRESS_SECONDS)
			if _is_jump():
				_tween.tween_callback(_spawn_activation)
		if _is_jump() and reduced_motion:
			_spawn_activation()
	else:
		if reduced_motion:
			_vis_scale = 1.0
			_glow = 0.0
			_ripple = -1.0
		else:
			_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_vis_scale", 1.0, RELEASE_SECONDS)
			_tween.parallel().tween_property(self, "_glow", 0.0, RELEASE_SECONDS)
		if _is_jump():
			_start_breathe()


## Hard reset for pause / restart / focus loss: no tween is left running.
func reset_visual() -> void:
	_kill_tweens()
	pad_pressed = false
	_vis_scale = 1.0
	_glow = 0.0
	_ripple = -1.0
	_particles.clear()
	queue_redraw()
	if _is_jump():
		_start_breathe()


func start_breathe() -> void:
	if _is_jump() and breathe_on and not reduced_motion:
		_start_breathe()


func _start_breathe() -> void:
	_stop_breathe()
	if not breathe_on or reduced_motion or pad_pressed or not is_inside_tree():
		return
	_breathe_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breathe_tween.tween_property(self, "_glow", 0.85, BREATHE_SECONDS)
	_breathe_tween.tween_property(self, "_glow", 0.25, BREATHE_SECONDS)


func _stop_breathe() -> void:
	if _breathe_tween and _breathe_tween.is_valid():
		_breathe_tween.kill()
	_breathe_tween = null


func _kill_tweens() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
	_stop_breathe()


func _spawn_activation() -> void:
	# One ripple + a few particles per fresh jump press; never per held step.
	_ripple = 0.0
	var rip := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rip.tween_property(self, "_ripple", 1.0, 0.42)
	rip.tween_callback(func() -> void: _ripple = -1.0)
	var c := size * 0.5
	var r := _visible_diameter * 0.5
	for i in range(4):
		var angle := -PI * 0.5 + randf_range(-0.9, 0.9)
		var dir := Vector2(cos(angle), sin(angle))
		_particles.append({
			"pos": c + dir * r * 0.72,
			"vel": dir * randf_range(16.0, 34.0) + Vector2(0, -6.0),
			"life": 0.0,
			"max": randf_range(0.35, 0.55),
		})


func _process(delta: float) -> void:
	if coaching and not reduced_motion:
		phase = fmod(phase + delta / 2.4, 1.0)
		queue_redraw()
	if confirmation > 0:
		confirmation = maxf(0, confirmation - delta)
		queue_redraw()
	if _particles.is_empty():
		return
	for p: Dictionary in _particles:
		p["life"] = float(p["life"]) + delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
	_particles = _particles.filter(func(p: Dictionary) -> bool: return float(p["life"]) < float(p["max"]))
	queue_redraw()


func _exit_tree() -> void:
	_kill_tweens()


var coaching := false
var phase := 0.0
var confirmation := 0.0

func coach(enabled: bool, success := false) -> void:
	coaching = enabled
	phase = 0.0
	confirmation = 0.2 if success and not reduced_motion else 0.0
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var c := size * 0.5
	var r := _visible_diameter * 0.5 * _vis_scale
	var jump := _is_jump() or glyph == "attack"
	var held := pad_pressed
	var bg_alpha := lerpf(BG_ALPHA_HELD if held else BG_ALPHA_IDLE, BG_ALPHA_HELD, _glow) if held else BG_ALPHA_IDLE
	var outline_base := JUMP_OUTLINE if jump else MOVE_OUTLINE
	var outline := (JUMP_GLOW if jump else MOVE_GLOW) if held else outline_base
	var outline_alpha := 0.95 if held else lerpf(0.55, 0.95, _glow) if jump else 0.55
	var ink := JUMP_ICON if jump else MOVE_ICON
	if held:
		ink = ink.lerp(Color.WHITE, 0.12)
	if coaching or confirmation > 0:
		var glow := 0.5 - 0.2 * cos(TAU * phase) if coaching else confirmation * 4
		draw_arc(c, r + 3, 0, TAU, 64, Color(JUMP_GLOW, glow * 0.22), 8, true)
		draw_arc(c, r + 3, 0, TAU, 64, Color(JUMP_GLOW, glow), 2, true)
		if coaching and not reduced_motion:
			draw_arc(c, r + 4 + 11 * phase, 0, TAU, 64, Color(JUMP_GLOW, 0.32 * sin(PI * phase)), 1.4, true)
	draw_circle(c, r, Color(BG, bg_alpha))
	if jump and not held:
		# Breathing ambient halo: glow intensity only, size/position untouched.
		var halo_a := 0.05 + _glow * 0.13
		draw_arc(c, r + 2.5, 0, TAU, 72, Color(JUMP_GLOW, halo_a * 0.5), 5.0, true)
		draw_arc(c, r + 1.25, 0, TAU, 72, Color(JUMP_GLOW, halo_a), 2.5, true)
	draw_arc(c, r - OUTLINE_WIDTH * 0.5, 0, TAU, 72, Color(outline, outline_alpha), OUTLINE_WIDTH, true)
	draw_arc(c, r * 0.86, 0, TAU, 64, Color(outline, 0.16 if not held else 0.28), 1.0, true)
	_draw_glyph(c, r, ink)
	if _ripple >= 0.0:
		var t := _ripple
		draw_arc(c, r + t * 20.0, 0, TAU, 72, Color(JUMP_GLOW, (1.0 - t) * 0.55), lerpf(1.75, 0.5, t), true)
	for p: Dictionary in _particles:
		var f := 1.0 - float(p["life"]) / float(p["max"])
		draw_circle(p["pos"], 1.9, Color(PARTICLE, f * 0.9))


func _draw_glyph(c: Vector2, r: float, ink: Color) -> void:
	var lw := clampf(r * 0.10, 2.75, 5.0)
	var w := r * 0.34
	var h := r * 0.40
	if glyph == "attack":
		draw_circle(c, r * 0.85, Color("08684988"))
		draw_texture_rect(ICON, Rect2(c - Vector2.ONE * r * 0.81, Vector2.ONE * r * 1.62), false)
		if cooldown > 0:
			draw_circle(c, r * 0.85, Color("071c19aa"))
			draw_arc(c, r * 0.92, -PI / 2, TAU * cooldown - PI / 2, 48, JUMP_ICON, 3, true)
	elif glyph == "move_left":
		draw_polyline(PackedVector2Array([c + Vector2(w, -h), c + Vector2(-w * 0.72, 0), c + Vector2(w, h)]), ink, lw, true)
	elif glyph == "move_right":
		draw_polyline(PackedVector2Array([c + Vector2(-w, -h), c + Vector2(w * 0.72, 0), c + Vector2(-w, h)]), ink, lw, true)
	elif glyph == "leap":
		# Bounding box is symmetric about c, so the arrow is truly centred.
		draw_polyline(PackedVector2Array([c + Vector2(-w, h * 0.12), c + Vector2(0, -h), c + Vector2(w, h * 0.12)]), ink, lw, true)
		draw_line(c + Vector2(0, h * 0.12), c + Vector2(0, h), ink, lw, true)
