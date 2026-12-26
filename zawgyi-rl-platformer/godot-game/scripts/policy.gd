extends RefCounted

const Sim = preload("res://scripts/environment.gd")
const NETWORK := "8x64:relu,64x64:relu,64x6:linear,input-major"
const MAX_BYTES := 16777216
var data := {}
var values := []
var observation := []
var action := -1


static func vector(row: Variant, size: int) -> bool:
	if not row is Array or row.size() != size:
		return false
	for n: Variant in row:
		if typeof(n) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(n) or absf(n) > 1e30:
			return false
	return true


static func validate(p: Variant) -> String:
	if not p is Dictionary or not p.get("contract") is Dictionary:
		return "Invalid file"
	for field: String in Sim.CONTRACT:
		if field == "schema":
			if not vector([p.contract.get(field)], 1) or p.contract[field] != Sim.CONTRACT[field]:
				return "Incompatible version"
		elif [p.contract.get(field)] != [Sim.CONTRACT[field]]:
			return "Incompatible version"
	for field: String in ["name", "id", "run", "agent", "created", "kind"]:
		if not p.get(field) is String or p[field].is_empty():
			return "Invalid metadata"
	if not p.get("algorithm") is String:
		return "Unknown model"
	for field: String in ["episodes", "steps", "seed", "seconds"]:
		if p.get(field) != null and (not vector([p[field]], 1) or p[field] < 0):
			return "Invalid metadata"
	if p.kind not in ["best", "manual", "final"]:
		return "Invalid metadata"
	for field: String in ["best", "evaluation"]:
		if p.get(field) != null:
			var result: Variant = p[field]
			if (
				not result is Dictionary
				or not result.get("success") is bool
				or not vector([result.get("steps"), result.get("reward")], 2)
			):
				return "Invalid metadata"
	if p.kind == "best" and (not p.get("evaluation") or not p.evaluation.success):
		return "Invalid metadata"
	if p.get("algorithm") == "q-learning" and p.get("table") is Dictionary:
		var pattern := RegEx.create_from_string(
			"^(near:-?([0-9]|1[0-2])|far:[2-6])\\|[0-3]\\|[0-8]\\|[0-8]\\|[01]$"
		)
		for k: String in p.table:
			if not pattern.search(k) or not vector(p.table[k], 6):
				return "Invalid Q-table"
	elif p.get("algorithm") == "dqn" and p.get("network") is String and p.network == NETWORK:
		if not p.get("weights") is Array or p.weights.size() != 6:
			return "Invalid network"
		var dims := [8, 64, 64, 6]
		for i in range(3):
			var matrix: Variant = p.weights[2 * i]
			if (
				not matrix is Array
				or matrix.size() != dims[i]
				or not vector(p.weights[2 * i + 1], dims[i + 1])
			):
				return "Invalid network"
			for row: Variant in matrix:
				if not vector(row, dims[i + 1]):
					return "Invalid network"
	else:
		return "Unknown model"
	return ""


static func read(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return null
	return JSON.parse_string(file.get_as_text())


func choose(obs: Array) -> int:
	observation = obs
	if data.is_empty():
		values = []
		action = randi_range(0, Sim.ACTIONS.size() - 1)
		return action
	if data.algorithm == "q-learning":
		values = data.table.get(Sim.key(obs), [])
	else:
		values = obs
		for i in [0, 2, 4]:
			var output: Array = data.weights[i + 1].duplicate()
			var matrix: Array = data.weights[i]
			for j in values.size():
				var row: Array = matrix[j]
				var value: float = values[j]
				for k in output.size():
					output[k] += value * row[k]
			if i < 4:
				for k in output.size():
					output[k] = maxf(0, output[k])
			values = output
	action = 0 if values.is_empty() else values.find(values.max())
	return action
