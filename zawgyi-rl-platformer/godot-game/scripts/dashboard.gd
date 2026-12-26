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


func summary(env: Sim, p: Dictionary) -> String:
	var lines := [
		(
			"%s     %s     %s"
			% [
				metric("Step", env.steps),
				metric("Time", "%.2f s" % (env.steps * Sim.DT)),
				metric("Total", "%.2f" % env.total)
			]
		),
		(
			"%s     %s     %s"
			% [
				metric("Furthest", env.furthest),
				metric("Gaps", env.gaps),
				metric("Remaining", maxf(0, Sim.GOAL - env.x))
			]
		)
	]
	if p.get("best"):
		lines.append(metric("Recorded best", result(p.best)))
	return "\n".join(lines)


func decision(policy: Policy) -> String:
	var v := policy.observation
	if not v:
		return tr("Unavailable")
	var lines := [tr("Observation")]
	for i in v.size():
		lines.append("%s   %.4f" % [tr(Sim.CONTRACT.features[i]), v[i]])
	lines.append_array(
		[
			metric("Grounded", tr("Yes" if v[6] else "No")),
			metric("Velocity", "%d, %d" % [v[4] * Sim.SPEED, v[5] * Sim.VERTICAL_SCALE]),
			metric("Gap distance", "%.0f" % (v[1] * Sim.GAP_SCALE) if v[2] else tr("Unavailable")),
			metric("Action", tr(Sim.ACTIONS[policy.action]))
		]
	)
	if policy.values.is_empty():
		lines.append(metric("Q", tr("Unavailable")))
	else:
		lines.append(metric("Highest", tr(Sim.ACTIONS[policy.action])))
		for i in Sim.ACTIONS.size():
			lines.append("Q  %s   %.5f" % [tr(Sim.ACTIONS[i]), policy.values[i]])
	return "\n".join(lines)


func history(p: Dictionary) -> String:
	if p.is_empty():
		return tr("No history")
	return "\n".join(
		[
			p.name + " · " + p.algorithm + " · " + tr(p.kind),
			metric("Run", p.run),
			metric("Agent", p.agent),
			metric("Date", p.created),
			metric("Seed", p.get("seed")),
			metric("Step", p.get("steps")),
			metric("Episodes", p.get("episodes")),
			metric("Duration", p.get("seconds")),
			metric("Recorded best", result(p.get("best"))),
			metric("Final evaluation" if p.kind == "final" else "Evaluation", result(p.get("evaluation"))),
			metric("Exploratory success rate", p.get("success_rate")),
			metric("Recent rewards", p.get("rewards")),
			metric("Evaluation history", history_rows(p)),
			metric("Configuration", p.get("config"))
		]
	)


func history_rows(p: Dictionary) -> String:
	var rows := PackedStringArray()
	if p.get("evaluations") is Array:
		for row: Variant in p.evaluations:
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
							metric("Step", row[0]),
							result({"success": row[1], "steps": row[2], "reward": row[3]})
						]
					)
				)
	return "\n".join(rows) if rows.size() else tr("Unavailable")
