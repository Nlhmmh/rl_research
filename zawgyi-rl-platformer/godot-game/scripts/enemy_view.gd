extends Node2D

const Patrol = preload("res://scripts/forest_patrol.gd")
const Actor = preload("res://scripts/forest_actor.gd")
# Eye centres per atlas frame at half source resolution. Naga has one visible eye.
const MASK := {
	&"idle": [Vector4(68,146,94,146), Vector4(192,131,219,131), Vector4(317,112,344,112),
		Vector4(442,139,469,139), Vector4(566,159,593,159), Vector4(690,146,717,146)],
	&"fly": [Vector4(102,69,121,69), Vector4(294,67,311,68), Vector4(486,67,506,67),
		Vector4(671,67,689,67), Vector4(110,227,130,227), Vector4(296,227,316,227),
		Vector4(488,228,508,228), Vector4(668,228,688,228)],
	&"alert": [Vector4(107,135,141,135), Vector4(289,130,322,130),
		Vector4(471,123,507,123), Vector4(662,137,696,137)]
}
const CREST := {
	&"idle": [Vector2(100,144), Vector2(224,141), Vector2(346,141), Vector2(472,141), Vector2(598,145), Vector2(722,145)],
	&"slither": [Vector2(145,58), Vector2(332,57), Vector2(519,58), Vector2(706,58),
		Vector2(145,218), Vector2(332,217), Vector2(519,218), Vector2(706,218)],
	&"alert": [Vector2(93,175), Vector2(215,176), Vector2(336,164), Vector2(460,150), Vector2(584,147), Vector2(708,155)]
}
const EMBERS := [Color("ff4935"), Color("bc65ff"), Color("ff903a")]
static var threat: ShaderMaterial
@onready var sprite: Actor = $Actor
var phase := 0.0
var sparkle := false

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not threat:
		threat = ShaderMaterial.new()
		threat.shader = preload("res://scripts/threat.gdshader")
	sprite.material = threat

func sync(enemy: Patrol, left: float, right: float, reduced: bool) -> void:
	var age_since_hit := enemy.tick - enemy.hit_tick
	var fade := 1.0 if enemy.hp > 0 else 1.0 - smoothstep(2, 22, age_since_hit)
	modulate.a = fade
	visible = fade > 0 and left <= enemy.at.x and enemy.at.x <= right
	if not visible:
		return
	position = enemy.at
	var flash := 1.0 - smoothstep(3, 10, age_since_hit)
	if not reduced:
		position.x += enemy.hit_direction * 5 * flash * smoothstep(1, 4, age_since_hit)
		if enemy.hp == 0:
			position.y -= 7 * (1 - fade)
	if sprite.material:
		sprite.set_instance_shader_parameter("bolt_flash", flash * (0.35 if reduced else 0.9))
		sprite.set_instance_shader_parameter("fade", fade)
	sprite.flip_h = enemy.direction < 0
	var pose := &"idle"
	var age := enemy.tick
	var moving := enemy.state == Patrol.State.INVESTIGATE or enemy.state == Patrol.State.RETURN
	if enemy.state == Patrol.State.DETECT or (not enemy.flying and enemy.raise_age > 0):
		pose = &"alert"
		age = enemy.raise_age
	elif moving or enemy.state == Patrol.State.PATROL:
		pose = &"fly" if enemy.flying else &"slither"
	# Hold only the struck sprite for two ticks. Contact keeps moving.
	if not reduced and age_since_hit <= 2:
		return
	if sprite.animation != pose:
		sprite.animation = pose
	var frames := sprite.sprite_frames
	var index := floori(age * frames.get_animation_speed(pose) / 60.0)
	var count := frames.get_frame_count(pose)
	sprite.frame = index % count if frames.get_animation_loop(pose) else mini(index, count - 1)
	# Brief crest lift using the adjacent raised frame, keeping the feet planted.
	var warning_age := Patrol.WARNING_PERIOD - enemy.warning_left
	var raised := warning_age - enemy.detect_ticks
	var crest := not enemy.flying and raised >= 0 and raised < 9
	var gesture := not reduced and enemy.state == Patrol.State.THREATEN and (warning_age < 9 or crest)
	if gesture and not enemy.flying:
		sprite.frame = count - 2
	if not sprite.material:
		return
	var alert := smoothstep(0, 7, age) if pose == &"alert" else 0.0
	if enemy.state in [Patrol.State.THREATEN, Patrol.State.INVESTIGATE]:
		alert = 1.0
	elif enemy.state == Patrol.State.RECOVER:
		alert = minf(1.0, float(enemy.remaining) / enemy.recovery_ticks)
	var pulse := 0.0
	var pace := enemy.velocity.x / enemy.speed if pose != &"alert" else 0.0
	phase = enemy.tick * 0.052
	if not reduced and enemy.state == Patrol.State.DETECT:
		pulse = alert * (1 - smoothstep(8, 23, age))
	var wave := 0.0 if reduced else sin(phase) * (1 - alert) + sin(phase * 3) * alert
	var heat := 0.22 + absf(pace) * 0.15 * (1 - alert) + alert * 0.62 + wave * 0.12
	var eyes: Vector4
	if enemy.flying:
		eyes = MASK[pose][sprite.frame]
		sprite.rotation = 0.0 if reduced else lerpf(0.1 * pace, enemy.direction * 0.08, alert)
		if gesture:
			sprite.rotation += enemy.direction * 0.04 * sin(PI * (Patrol.WARNING_PERIOD - enemy.warning_left) / 9.0)
	else:
		var eye: Vector2 = CREST[pose][sprite.frame]
		eyes = Vector4(eye.x, eye.y, eye.x, eye.y)
	var clip: Array = Actor.SETS[sprite.kind][pose]
	sprite.set_instance_shader_parameter("eyes", eyes)
	sprite.set_instance_shader_parameter("energy", Vector4(heat, pulse, clip[5] * 0.5 / sprite.height, float(not enemy.flying)))
	sparkle = enemy.flying and not reduced
	queue_redraw()

func _draw() -> void:
	if sprite.kind == Actor.Kind.NAGA:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.16))
		draw_circle(Vector2.ZERO, 23, Color(0.08, 0.02, 0.12, 0.49))
	elif sparkle:
		for i in 3:
			var t := fposmod(phase * 0.23 + i / 3.0, 1)
			var c: Color = EMBERS[i]
			c.a = sin(PI * t)
			draw_circle(Vector2((18 + 3 * sin(phase + i)) * (-1 if i == 1 else 1), 19 - 36 * t), 1.1, c)
