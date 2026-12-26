extends RefCounted

const Sim = preload("res://scripts/environment.gd")
const Policy = preload("res://scripts/policy.gd")


func metric(key: String, value: Variant) -> String:
	return "%s  %s" % [tr(key), str(value) if value != null else tr("Unavailable")]


func result(data: Variant) -> String:
	if not data:
		return tr("Unavailable")
	return (
		"%s · %s · %s · %.2f s"
		% [
			tr("Success" if data.success else "Failure"),
			metric("Step", int(data.steps)),
			metric("Total", "%.2f" % data.reward),
			data.steps * Sim.DT
		]
	)


func decision(policy: Policy) -> Array:
	var v := policy.observation
	if not v:
		return []
	var rows := [[tr("Action"), tr(Sim.ACTIONS[policy.action])]]
	if policy.values.is_empty():
		rows.append(["Q", tr("Unavailable")])
	else:
		rows.append([tr("Highest"), tr(Sim.ACTIONS[policy.values.find(policy.values.max())])])
		for i in Sim.ACTIONS.size():
			rows.append(["Q  " + tr(Sim.ACTIONS[i]), "%.5f" % policy.values[i]])
	rows.append_array([
		[tr("Grounded"), tr("Yes" if v[6] else "No")],
		[tr("Velocity"), "%.1f, %.1f" % [v[4] * Sim.SPEED, v[5] * Sim.VERTICAL_SCALE]],
		[tr("Gap distance"), "%.0f" % (v[1] * Sim.GAP_SCALE) if v[2] else tr("Unavailable")]
	])
	for i in v.size():
		rows.append([tr(Sim.CONTRACT.features[i]), "%.4f" % v[i]])
	return rows


func history(p: Dictionary) -> Array:
	if p.is_empty():
		return []
	var rows := []
	for pair: Array in [["Steps", "steps"], ["Episodes", "episodes"], ["Seed", "seed"], ["Duration", "seconds"]]:
		var value: Variant = p.get(pair[1])
		if value != null and pair[1] != "seconds":
			value = "%.0f" % value
		rows.append([tr(pair[0]), str(value) if value != null else tr("Unavailable")])
	var rate: Variant = p.get("success_rate")
	var valid_rate: bool = Policy.vector([rate], 1) and rate >= 0 and rate <= 1
	rows.append([tr("Exploratory success rate"), "%.2f%%" % (rate * 100) if valid_rate else tr("Unavailable")])
	rows.append([tr("Recorded best"), result(p.get("best"))])
	if p.kind != "best" or not p.get("best"):
		rows.append([tr("Final evaluation" if p.kind == "final" else "Evaluation"), result(p.get("evaluation"))])
	rows.append([tr("Evaluation history"), history_rows(p)])
	var config: Variant = p.get("config")
	if config is Dictionary and not config.is_empty():
		for key: String in config:
			rows.append([key, str(config[key])])
	else:
		rows.append([tr("Configuration"), tr("Unavailable")])
	rows.append_array([[tr("Run"), p.run], [tr("Agent"), p.agent], [tr("Date"), p.created]])
	return rows


func history_rows(p: Dictionary) -> String:
	var rows := PackedStringArray()
	if p.get("evaluations") is Array:
		for row: Variant in p.evaluations.slice(-120):
			if (
				row is Array
				and row.size() == 4
				and row[1] is bool
				and Policy.vector([row[0], row[2], row[3]], 3)
			):
				rows.append(
					(
						"%s → %s"
						% [
							metric("Steps", int(row[0])),
							result({"success": row[1], "steps": row[2], "reward": row[3]})
						]
					)
				)
	return "\n".join(rows) if rows.size() else tr("Unavailable")
