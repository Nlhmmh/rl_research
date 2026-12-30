extends RefCounted
## Both presentations use the host's safe-area modal and fixed action footer.
const Fantasy = preload("res://scripts/fantasy.gd")
const Discovery = preload("res://scripts/relic_discovery.gd")

static func acquisition(ui: Fantasy, body: BoxContainer, altar: Discovery) -> void:
	var crest := ui.label(body, "SACRED RELIC ACQUIRED", 18, ui.GOLD)
	crest.add_theme_font_override("font", ui.display_font(18))
	ui.ornamental_divider(body, 164).reveal_anim(ui.reduced)
	ui.jewel(body, altar.base, 116, true)
	var title := ui.label(body, altar.title, 23, ui.IVORY, true)
	title.add_theme_font_override("font", ui.display_font(23))
	ui.appear(title, 0.07)
	ui.appear(ui.label(body, altar.description, 15, ui.IVORY, true), 0.13)
	var row := ui.stack(body, true, 8)
	for i in altar.slots.size():
		var badge := ui.stack(row, false, 0)
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.jewel(badge, altar.base, 34, false)
		var gem: Control = badge.get_child(0)
		if i == 0:
			ui.appear(badge, 0.18, 0.38)
			ui.aura(gem, Color("ffdd7788"), Vector2(60, 44))
		else:
			gem.get_child(0).modulate = Color("233e37")
			gem.draw.connect(func() -> void:
				var at := gem.size * 0.5 + Vector2(9, 5)
				gem.draw_arc(at, 4, PI, TAU, 12, Fantasy.GOLD, 2, true)
				gem.draw_rect(Rect2(at - Vector2(6, 0), Vector2(12, 9)), Fantasy.GOLD)
				gem.draw_circle(at + Vector2(0, 4), 1.5, Fantasy.DARK)
			)
		ui.label(badge, altar.slots[i], 14, ui.SUCCESS if i == 0 else ui.MUTED, true)
	ui.gild(ui.label(body, altar.count, 16, ui.GOLD, true), 0.30)

static func completion(ui: Fantasy, body: BoxContainer, altar: Discovery, seconds: int, deaths: int, trials: int, total: int, debug_run: bool) -> void:
	ui.label(body, "CHAPTER I", 16, ui.GOLD)
	var title := ui.label(body, "Himavanta Forest", 24, ui.IVORY, true)
	title.add_theme_font_override("font", ui.display_font(24))
	ui.gild(title)
	ui.ornamental_divider(body, 164).reveal_anim(ui.reduced)
	ui.appear(ui.label(body, "CHAPTER COMPLETED", 18, ui.GOLD, true), 0.06)
	ui.jewel(body, altar.base, 98, true)
	ui.appear(ui.label(body, "Heart of the Forest Acquired", 18, ui.SUCCESS, true), 0.12)
	if debug_run:
		ui.label(body, "Debug run statistics", 15, ui.GOLD, true)
	var stats := ui.stack(body, true, 6)
	var names := ["Journey time", "Deaths", "Trials completed"]
	var values := ["%02d:%02d" % [floori(seconds / 60.0), seconds % 60], str(deaths), "%d/%d" % [trials, total]]
	for i in names.size():
		var column := ui.stack(stats, false, 0)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var metric := ui.stack(column, true, 5)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/icons/%s.svg" % ["History", "Restart", "Policies"][i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.x = 16
		icon.modulate = ui.GOLD
		metric.add_child(icon)
		ui.label(metric, values[i], 21, ui.GOLD)
		ui.label(column, names[i], 14, ui.MUTED, true)
		ui.appear(column, 0.22 + i * 0.11)
	ui.gild(ui.label(body, altar.count, 15, ui.GOLD, true), 0.54)
	ui.label(body, "Chapter II — Sacred River: Coming Soon", 14, ui.MUTED, true)
