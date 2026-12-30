extends PanelContainer
## One presentation slot per human run. Checkpoint retries retain done.
const Fantasy = preload("res://scripts/fantasy.gd")
const Sim = preload("res://scripts/environment.gd")
const Pad = preload("res://scripts/touch_pad.gd")
enum { MOVE, JUMP, HEIGHT, UNLOCK, CAST, LEDGE, SHRINE, ENEMY }
enum Device { KEYS, PAD, TOUCH }
const TARGET := ["move_right", "leap", "leap", "attack", "attack", "move_right", "", "attack"]
const PRESS := ["Move with %s", "Jump right with %s", "Hold %s to jump higher", "", "Press %s to cast"]
const TOUCH := ["Hold to move", "Jump while moving right", "Hold to jump higher", "", "Tap to cast"]
var ui: Fantasy
var track: Control
var caption: Label
var icon := TextureRect.new()
var done := {}
var current := -1
var device := -1
var controller := -1
var held_ticks := 0
var reveal_ticks := 0
var target: Pad
var placed_target: Pad
var transition: Tween
var lift := 0.0
var pointer := -1.0

func setup(host: Fantasy, hud: Control, progress: Control) -> void:
	ui = host
	track = progress
	hud.add_child(self)
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var style := ui.box(Color("082e26da"), Color("dbbb7299"), 5, 6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.shadow_size = 0
	add_theme_stylebox_override("panel", style)
	var row := ui.stack(self, true, 5)
	icon.texture = Pad.ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	row.add_child(icon)
	caption = ui.label(row, "", 16, Fantasy.IVORY)
	caption.add_theme_constant_override("line_spacing", 3)
	reset()

func reset() -> void:
	if transition:
		transition.kill()
	if is_instance_valid(target):
		target.coach(false)
	target = null
	placed_target = null
	done.clear()
	held_ticks = 0
	reveal_ticks = 0
	current = -1
	modulate.a = 0
	hide()

func update_hint(env: Sim, shrines: Array, input: int, pads: Dictionary, blocked: bool, pad_id: int) -> void:
	var bolt := env.hazards.bolt
	if env.vx != 0:
		done[MOVE] = true
	if env.vy < 0:
		done[JUMP] = true
	held_ticks = held_ticks + 1 if env.jump_held and env.vy < 0 else 0
	if held_ticks >= 14 and env.x >= Sim.STORY_GROUND[1][0]:
		done[HEIGHT] = true
	var enemy := env.hazards.enemies[0]
	var near_enemy := env.x >= enemy.left - 360
	if enemy.hp == 0 or env.x > enemy.right + 24:
		done[ENEMY] = true
	if bolt.unlocked and bolt.cooldown == bolt.COOLDOWN:
		done[CAST] = true
		if near_enemy:
			done[ENEMY] = true
		reveal_ticks = 0
	var slab := env.hazards.fragile[Sim.Hazards.LEDGES[0]]
	if env.grounded and env.x > slab.at.x + Sim.Hazards.SPAN / 2:
		done[LEDGE] = true
	if shrines[0].active:
		done[SHRINE] = true
	var next := -1
	if blocked or env.is_terminal():
		held_ticks = 0
		reveal_ticks = 0
	elif not bolt.unlocked:
		if not done.has(MOVE):
			next = MOVE
		elif not done.has(JUMP) and env.x >= 350:
			next = JUMP
		elif not done.has(HEIGHT) and env.x >= 715 and done.has(JUMP):
			next = HEIGHT
	elif reveal_ticks > 0:
		reveal_ticks -= 1
		next = UNLOCK
	elif not done.has(SHRINE) and env.x >= shrines[0].position.x - 300:
		next = SHRINE
	elif not done.has(LEDGE) and env.x >= slab.at.x - 320:
		next = LEDGE
	elif near_enemy and not done.has(ENEMY):
		next = ENEMY
	elif not near_enemy and not done.has(CAST) and env.x >= Sim.STORY_GROUND[2][0]:
		next = CAST
	if input == Device.TOUCH and pads.is_empty():
		input = Device.KEYS
	_show_hint(next, input, pads, pad_id)

func _button(action: String) -> String:
	var name_lower := Input.get_joy_name(controller).to_lower()
	var nintendo := "nintendo" in name_lower or "switch pro" in name_lower
	var sony := "playstation" in name_lower or "dualsense" in name_lower or "dualshock" in name_lower or "wireless controller" == name_lower
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			match event.button_index:
				JOY_BUTTON_DPAD_RIGHT: return "D-pad"
				JOY_BUTTON_A: return "Cross" if sony else ("B" if nintendo else "A")
				JOY_BUTTON_X: return "Square" if sony else ("Y" if nintendo else "X")
				_: return event.as_text()
	return action

func _copy() -> String:
	match current:
		ENEMY:
			if device == Device.TOUCH:
				return tr("Face the enemy and tap")
			return tr("Face the enemy and press %s") % (_button("attack") if device == Device.PAD else "F")
		UNLOCK: return tr("Arcane Bolt unlocked")
		LEDGE: return tr("Cracked ground · Keep moving")
		SHRINE: return tr("Reach the shrine to save")
	if device == Device.TOUCH:
		return tr(TOUCH[current])
	var key: String = _button(TARGET[current]) if device == Device.PAD else ["A/D", "Space", "Space", "", "F"][current]
	return tr(PRESS[current]) % key

func _show_hint(next: int, input: int, pads: Dictionary, pad_id: int) -> void:
	if current == next and (next < 0 or (device == input and controller == pad_id)):
		return
	var success := done.has(current)
	current = next
	device = input
	controller = pad_id
	if is_instance_valid(target):
		target.coach(false, success)
	target = null
	if current >= 0 and device == Device.TOUCH:
		target = pads.get(TARGET[current])
		if target:
			target.coach(true)
	if transition:
		transition.kill()
	if ui.reduced:
		_present()
		lift = 0
		modulate.a = 1 if current >= 0 else 0
		return
	transition = create_tween().set_trans(Tween.TRANS_SINE)
	if modulate.a > 0:
		if success:
			transition.tween_property(caption, "self_modulate", Fantasy.GOLD, 0.06)
		transition.tween_property(self, "modulate:a", 0.0, 0.16)
	transition.tween_callback(_present)
	if current >= 0:
		transition.tween_property(self, "modulate:a", 1.0, 0.22)
		transition.parallel().tween_property(self, "lift", 0.0, 0.22).from(5.0)

func _present() -> void:
	visible = current >= 0
	if not visible:
		return
	placed_target = target
	icon.visible = current == UNLOCK
	caption.self_modulate = Color.WHITE
	caption.text = _copy()
	caption.custom_minimum_size.x = 0
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	var limit := minf(260.0, get_parent_control().size.x - 12.0) - (49 if icon.visible else 20)
	if caption.get_minimum_size().x > limit:
		caption.custom_minimum_size.x = limit
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_size()
	_place()

func _process(_delta: float) -> void:
	if visible:
		_place()

func _place() -> void:
	var width := get_parent_control().size.x
	var x := width * 0.5
	var y := track.get_rect().end.y + 12
	var touch := is_instance_valid(placed_target) and placed_target.visible
	if touch:
		var rect := placed_target.get_global_rect()
		x = rect.get_center().x - get_parent_control().global_position.x
		y = rect.position.y - get_parent_control().global_position.y - size.y - 10
	position = Vector2(clampf(x - size.x * 0.5, 6, width - size.x - 6), y + lift).round()
	var tip := x - position.x if touch else -1.0
	if tip != pointer:
		pointer = tip
		queue_redraw()

func _draw() -> void:
	if pointer >= 0:
		var base := Vector2(pointer, size.y)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(5, 0), base + Vector2(0, 6)]), Fantasy.GOLD)
