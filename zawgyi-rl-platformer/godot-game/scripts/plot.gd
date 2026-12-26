extends Control

const UI = preload("res://scripts/fantasy.gd")
const Sim = preload("res://scripts/environment.gd")
var samples := []
var action := -1


func history(data: Variant) -> void:
	action = -1
	samples = []
	if data is Array:
		for value: Variant in data.slice(-120):
			if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value):
				samples.append(value)
	visible = samples.size() > 1
	custom_minimum_size.y = 88
	queue_redraw()


func decision(values: Array, selected: int) -> void:
	samples = values
	action = selected
	visible = not samples.is_empty()
	custom_minimum_size.y = 156
	queue_redraw()


func _draw() -> void:
	if samples.is_empty():
		return
	var extent := maxf(absf(samples.min()), absf(samples.max()))
	if extent == 0:
		extent = 1
	if action < 0:
		draw_string(UI.FONT, Vector2(2, 18), tr("Recent rewards"), 0, -1, 13, UI.GOLD)
		draw_line(Vector2(0, 54), Vector2(size.x, 54), UI.MUTED)
		var points := PackedVector2Array()
		for i in samples.size():
			points.append(Vector2(i * size.x / (samples.size() - 1), 54 - samples[i] / extent * 30))
		draw_polyline(points, UI.GOLD, 2)
	else:
		var half := (size.x - 110) / 2
		var zero := 110 + half
		draw_line(Vector2(zero, 0), Vector2(zero, size.y), UI.IVORY)
		for i in samples.size():
			var width: float = half * samples[i] / extent
			var tint := UI.SUCCESS if width >= 0 else UI.LOSS
			var y := i * 26
			if i == action:
				draw_rect(Rect2(0, y, size.x, 26), UI.GOLD, false)
			draw_string(UI.FONT, Vector2(5, y + 18), tr(Sim.ACTIONS[i]), 0, 100, 13, UI.IVORY)
			draw_rect(Rect2(zero + minf(width, 0), y + 8, absf(width), 10), tint)
