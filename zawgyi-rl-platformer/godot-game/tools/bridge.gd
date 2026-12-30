extends SceneTree

const Sim = preload("res://scripts/environment.gd")
const Policy = preload("res://scripts/policy.gd")
var combat := "--combat-v1" in OS.get_cmdline_user_args()
var pair := [Sim.new(Sim.CLASSIC), Sim.new(Sim.CLASSIC)]
var policy := Policy.new()


func request(msg: Variant) -> Dictionary:
	if not msg is Array or msg.size() != 2:
		return {"error": "Expected [environment, action]"}
	if not combat and msg[0] is String and msg[0] == "load" and msg[1] is String:
		return load_policy(msg[1])
	if msg[0] not in [0.0, 1.0]:
		return {"error": "Invalid environment"}
	var env: Sim = pair[int(msg[0])]
	if msg[1] == null:
		env.reset()
	elif not combat and msg[1] is String and msg[1] == "infer" and not policy.data.is_empty():
		return {"action": policy.choose(env.observe()), "values": policy.values}
	elif msg[1] is float and msg[1] == floorf(msg[1]) and int(msg[1]) in range(Sim.COMBAT_ACTIONS.size() if combat else Sim.ACTIONS.size()):
		env.step(int(msg[1]))
	else:
		return {"error": "Invalid action"}
	return env.snapshot()


func _initialize() -> void:
	if combat:
		for i in pair.size():
			var env := Sim.new(Sim.STORY)
			env.combat_bridge = true
			env.reset()
			pair[i] = env
	print(JSON.stringify(pair[0].combat_contract() if combat else Sim.CONTRACT))
	while true:
		var line := OS.read_string_from_stdin()
		if line.is_empty() or line.strip_edges() == "quit":
			break
		print(JSON.stringify(request(JSON.parse_string(line)), "", false, true))
	quit()


func load_policy(path: String) -> Dictionary:
	var data: Variant = Policy.read(path)
	var issue := Policy.validate(data)
	if issue:
		return {"error": issue}
	policy.data = data
	return {"loaded": true}
