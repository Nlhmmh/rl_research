extends SceneTree
## Temporary terrain-alignment check (not a shipped test): builds the forest
## scene, verifies one sprite per segment, uniform scale, and that surface
## endpoints/lines land exactly on Sim.GROUND / Sim.FLOOR_Y.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var forest: Node = load("res://scenes/forest.tscn").instantiate()
	root.add_child(forest)
	await process_frame
	await process_frame
	var platforms: Node = forest.get_node("Platforms")
	var sim = load("res://scripts/environment.gd")
	var ok := true
	for i in sim.GROUND.size():
		var holder: Node2D = platforms.get_node("Platform%02d" % (i + 1))
		var spr: Sprite2D = holder.get_child(0)
		var seg: Array = sim.GROUND[i]
		var x0 := float(seg[0]); var x1 := float(seg[1])
		var tex_size := spr.texture.get_size()
		# rendered surface endpoints in world space, derived from holder pos + meta
		var meta = load("res://scripts/terrain/terrain_renderer.gd").PLATFORMS[i]
		var s: float = spr.scale.x
		var left := holder.position.x + float(meta["surface_left_px"]) * s
		var right := holder.position.x + float(meta["surface_right_px"]) * s
		var line := holder.position.y + float(meta["surface_y_px"]) * s
		var bottom := holder.position.y + tex_size.y * s
		var uniform := is_equal_approx(spr.scale.x, spr.scale.y)
		var pass_i := uniform and absf(left - x0) < 0.01 and absf(right - x1) < 0.01 and absf(line - sim.FLOOR_Y) < 0.01
		print("P%d tex=%s scale=%.4f left=%.1f(exp %.0f) right=%.1f(exp %.0f) line=%.1f(exp %.0f) bottom=%.0f depth=%.0f pass=%s" % [i + 1, str(tex_size), s, left, x0, right, x1, line, sim.FLOOR_Y, bottom, bottom - sim.FLOOR_Y, pass_i])
		ok = ok and pass_i
		# one primary sprite only, no modular children
		if holder.get_child_count() != 1:
			print("FAIL P%d child count %d" % [i + 1, holder.get_child_count()]); ok = false
	print("TERRAIN CHECK ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
