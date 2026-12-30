extends VBoxContainer

const Fantasy = preload("res://scripts/fantasy.gd")
const Chapter = preload("res://scripts/chapter_intro.gd")
const TRIALS := [
	["TRIAL I — COURAGE", "Beyond the Fear", "Trial of Courage Completed"],
	["TRIAL II — TRUST", "The Uncertain Path", "Trial of Trust Completed"],
	["TRIAL III — DETERMINATION", "The Will to Rise", "Trial of Determination Completed"],
]


const ACCENTS := [Color("ffdc90"), Color("87f5ea"), Color("ffb590")]
var fade: Tween


func present(ui: Fantasy, stage: int, completed: bool) -> void:
	var trial: Array = TRIALS[stage]
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	ui.safe.add_child(self)
	anchor_left = 0.14
	anchor_right = 0.86
	anchor_top = 0.16
	anchor_bottom = anchor_top
	add_theme_constant_override("separation", 1)
	var title := ui.label(self, tr(trial[2 if completed else 0]), 18 if completed else 23, Chapter.IVORY_WARM, true)
	title.add_theme_color_override("font_color", ACCENTS[stage])
	title.add_theme_font_override("font", ui.display_font(18 if completed else 23, 600))
	title.add_theme_constant_override("outline_size", 4)
	var divider := Chapter.Divider.new()
	divider.accent = ACCENTS[stage]
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(divider)
	if completed:
		var stamp := ui.label(self, tr("Checkpoint Activated"), 15, Color("aaffdb"), true)
		stamp.add_theme_constant_override("outline_size", 3)
		ui.appear(stamp, 0.15)
		if not ui.reduced and ui.effects_tier > 0 and DisplayServer.get_name() != "headless":
			var dust := CPUParticles2D.new()
			dust.amount = 8
			dust.one_shot = true
			dust.explosiveness = 0.65
			dust.color = ACCENTS[stage]
			dust.gravity = Vector2(0, -28)
			dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			dust.emission_rect_extents = Vector2(120, 3)
			dust.scale_amount_max = 2.5
			divider.add_child(dust)
			divider.resized.connect(func() -> void: dust.position = divider.size * 0.5)
	else:
		var subtitle := ui.label(self, tr(trial[1]), 16, Fantasy.GOLD, true)
		subtitle.add_theme_constant_override("outline_size", 3)
	ui.float_in(self, 0)
	fade = create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_interval(0.25)
	if ui.reduced:
		divider.reveal = 1
	else:
		fade.parallel().tween_property(divider, "reveal", 1.0, 0.42)
	fade.tween_interval(1.55 if completed else 1.85)
	fade.tween_property(self, "modulate:a", 0.0, 0.35)
	if not ui.reduced:
		fade.parallel().tween_property(self, "offset_top", -5.0, 0.35)
	fade.tween_callback(queue_free)
