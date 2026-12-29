extends VBoxContainer

const Fantasy = preload("res://scripts/fantasy.gd")
const Chapter = preload("res://scripts/chapter_intro.gd")
const TRIALS := [
	["TRIAL I — COURAGE", "Beyond the Fear", "Trial of Courage Completed"],
	["TRIAL II — TRUST", "The Uncertain Path", "Trial of Trust Completed"],
	["TRIAL III — DETERMINATION", "The Will to Rise", "Trial of Determination Completed"],
]


var fade: Tween


func remaining() -> float:
	return maxf(0, 2.15 - fade.get_total_elapsed_time())


func present(ui: Fantasy, stage: int, completed: bool) -> void:
	var trial: Array = TRIALS[stage]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.safe.add_child(self)
	anchor_left = 0.14
	anchor_right = 0.86
	anchor_top = 0.16
	anchor_bottom = anchor_top
	add_theme_constant_override("separation", 1)
	var title := ui.label(self, tr(trial[2 if completed else 0]), 18 if completed else 23, Chapter.IVORY_WARM, true)
	title.add_theme_font_override("font", ui.display_font(18 if completed else 23, 600))
	title.add_theme_constant_override("outline_size", 4)
	var divider := Chapter.Divider.new()
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(divider)
	if not completed:
		var subtitle := ui.label(self, tr(trial[1]), 16, Fantasy.GOLD, true)
		subtitle.add_theme_constant_override("outline_size", 3)
	modulate.a = 0
	fade = create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(self, "modulate:a", 1.0, 0.25)
	if ui.reduced:
		divider.reveal = 1
	else:
		fade.parallel().tween_property(divider, "reveal", 1.0, 0.42)
	fade.tween_interval(1.55 if completed else 1.85)
	fade.tween_property(self, "modulate:a", 0.0, 0.35)
	fade.tween_callback(queue_free)
