extends CanvasLayer

const Fantasy = preload("res://scripts/fantasy.gd")
const Locales = preload("res://scripts/locales.gd")
const TITLE_FONT = preload("res://assets/fonts/Cinzel.ttf")
const SERIF = preload("res://assets/fonts/Cormorant.ttf")
const STONE = preload("res://assets/objects/philosopher-stone.png")
const MAIN := "res://scenes/main.tscn"

var root := Control.new()
var center := CenterContainer.new()
var column := VBoxContainer.new()
var art := Control.new()
var stone := TextureRect.new()
var divider := Control.new()
var track := Control.new()
var title := Label.new()
var subtitle := Label.new()
var message := Label.new()
var percent := Label.new()
var halo: GradientTexture2D
var reduced := false
var elapsed := 0.0
var displayed := 0.0
var target := 0.0
var progress: Array = []
var loading := true


func _ready() -> void:
	if not OS.has_feature("web") and not OS.has_feature("ios") and DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN
	var settings := ConfigFile.new()
	settings.load("user://settings.cfg")
	Locales.install()
	TranslationServer.set_locale(settings.get_value("game", "language", "en"))
	reduced = settings.get_value("game", "reduced", false)

	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var background := TextureRect.new()
	background.texture = radial(Color("214034"), Color("0c211b"))
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	root.add_child(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(draw_magic)
	halo = radial(Color("e8c98764"), Color("b58c4600"))
	var frame := AtlasTexture.new()
	frame.atlas = STONE
	frame.region = Rect2(0, 210, 249, 272)
	frame.filter_clip = true
	stone.texture = frame
	stone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(stone)

	var burmese := TranslationServer.get_locale().begins_with("my")
	var italic := FontVariation.new()
	italic.base_font = SERIF
	italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(0.18, 1), Vector2.ZERO)
	add_label(title, tr("ZAWGYI"), Fantasy.FONT if burmese else TITLE_FONT, Fantasy.IVORY)
	add_label(subtitle, tr("Quest for the Philosopher's Stone"),
		Fantasy.FONT if burmese else SERIF, Fantasy.IVORY)
	column.add_child(divider)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.draw.connect(draw_divider)
	add_label(message, tr("Entering Himavanta Forest…"),
		Fantasy.FONT if burmese else italic, Fantasy.MUTED)
	column.add_child(track)
	track.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.draw.connect(draw_progress)
	add_label(percent, "0%", Fantasy.FONT if burmese else SERIF, Fantasy.GOLD)

	root.resized.connect(layout)
	root.get_viewport().size_changed.connect(layout)
	art.resized.connect(update_stone)
	layout()
	if not reduced:
		title.modulate.a = 0.0
		subtitle.modulate.a = 0.0
		var entrance := create_tween().set_parallel()
		entrance.tween_property(title, "modulate:a", 1.0, 0.28)
		entrance.tween_property(subtitle, "modulate:a", 1.0, 0.32).set_delay(0.06)
	if OS.has_feature("web"):
		# The Web preset uses a single-threaded engine and its shell tracks download bytes.
		loading = false
		enter_game.call_deferred()
	elif ResourceLoader.load_threaded_request(MAIN) != OK:
		fail()


func add_label(label: Label, copy: String, font: Font, color: Color) -> void:
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = copy
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)


func layout() -> void:
	var area := Rect2(Vector2.ZERO, root.size)
	if DisplayServer.is_touchscreen_available() and not OS.has_feature("web"):
		var bounds := Rect2(DisplayServer.get_display_safe_area())
		var safe := area.intersection(root.get_viewport().get_screen_transform().affine_inverse() * bounds)
		if safe.has_area():
			area = safe
	var padding := minf(20.0, minf(area.size.x, area.size.y) * 0.045)
	area = area.grow(-padding)
	# Keep the stack readable in normal windows and fit even unusually small ones.
	var fit := minf(1.0, minf(area.size.x / 280.0, area.size.y / 240.0))
	var available := area.size / maxf(fit, 0.001)
	var unit := clampf(minf(available.x / 560.0, available.y / 450.0), 0.53, 1.35)
	center.position = area.position
	center.scale = Vector2.ONE * maxf(fit, 0.001)
	center.set_deferred("size", available)
	column.custom_minimum_size.x = minf(available.x, clampf(available.x * 0.58, 260, 660))
	column.add_theme_constant_override("separation", roundi(9 * unit))
	art.custom_minimum_size.y = roundf(154 * unit)
	divider.custom_minimum_size.y = maxf(8, 13 * unit)
	track.custom_minimum_size = Vector2(minf(available.x * 0.5, 390), maxf(12, 18 * unit))
	track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title.add_theme_font_size_override("font_size", roundi(58 * unit))
	subtitle.add_theme_font_size_override("font_size", maxi(15, roundi(25 * unit)))
	message.add_theme_font_size_override("font_size", maxi(13, roundi(20 * unit)))
	percent.add_theme_font_size_override("font_size", maxi(12, roundi(16 * unit)))
	art.queue_redraw()
	divider.queue_redraw()
	track.queue_redraw()


func _process(delta: float) -> void:
	if loading:
		match ResourceLoader.load_threaded_get_status(MAIN, progress):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				target = maxf(target, float(progress[0]))
			ResourceLoader.THREAD_LOAD_LOADED:
				target = 1.0
				loading = false
				enter_game()
			_:
				fail()
	if not reduced:
		elapsed += delta
		update_stone()
		art.queue_redraw()
	var next := target if reduced else lerpf(displayed, target, 1.0 - exp(-16.0 * delta))
	if not is_equal_approx(displayed, next):
		displayed = next
		var value := floori(displayed * 100.0) if target < 1.0 else roundi(displayed * 100.0)
		percent.text = "%d%%" % value
		track.queue_redraw()


func enter_game() -> void:
	var tree := get_tree()
	var web := OS.has_feature("web")
	var scene := (load(MAIN) if web else ResourceLoader.load_threaded_get(MAIN)) as PackedScene
	if scene == null:
		fail()
		return
	# Keep the overlay alive while SceneTree replaces the startup scene.
	reparent(tree.root)
	if tree.change_scene_to_packed(scene) != OK:
		fail()
		return
	await tree.scene_changed
	if web:
		JavaScriptBridge.eval("window.dispatchEvent(new Event('zawgyi-ready'))")
	elif not reduced:
		var fade := create_tween()
		fade.tween_property(root, "modulate:a", 0.0, 0.34)
		await fade.finished
	queue_free()


func fail() -> void:
	loading = false
	message.text = tr("Unable to load Zawgyi.")
	set_process(false)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.dispatchEvent(new Event('zawgyi-ready'))")


func update_stone() -> void:
	stone.size = Vector2.ONE * art.size.y * 0.72
	stone.position = (art.size - stone.size) * 0.5 + Vector2.DOWN * sin(elapsed * 1.7) * art.size.y * 0.035


func draw_magic() -> void:
	var origin := art.size * 0.5
	var radius := art.size.y * 0.39
	var glow := radius * (1.29 + 0.07 * sin(elapsed * 1.35))
	art.draw_texture_rect(halo, Rect2(origin - Vector2.ONE * glow, Vector2.ONE * glow * 2), false)
	var angle := elapsed * 0.24
	art.draw_arc(origin, radius, 0, TAU, 64, Color("b58c4650"), 1.0, true)
	for i in range(4):
		var start := angle + i * TAU / 4.0
		art.draw_arc(origin, radius * 0.91, start, start + 0.65, 12, Color("e8c98780"), 1.0, true)
		draw_diamond(art, origin + Vector2.from_angle(start) * radius, radius * 0.045, Fantasy.GOLD)
	for i in range(10):
		var phase := fposmod(i * 0.618 + elapsed * (0.09 + 0.015 * (i % 3)), 1.0)
		var point := Vector2(sin(i * 7.3 + phase * 0.9) * 1.39, 1.08 - phase * 2.16)
		var color := Fantasy.GOLD
		color.a = sin(phase * PI) * 0.58
		art.draw_circle(origin + point * radius, radius * (0.013 + (i % 3) * 0.005), color, true, -1, true)


func draw_divider() -> void:
	var mid := divider.size * 0.5
	var wing := minf(mid.x * 0.48, 100)
	divider.draw_line(mid - Vector2(wing, 0), mid - Vector2(8, 0), Fantasy.EDGE, 1, true)
	divider.draw_line(mid + Vector2(8, 0), mid + Vector2(wing, 0), Fantasy.EDGE, 1, true)
	draw_diamond(divider, mid, divider.size.y * 0.24, Fantasy.GOLD)


func draw_progress() -> void:
	var start := Vector2(0, track.size.y * 0.5)
	var end := start + Vector2(track.size.x, 0)
	var tip := start.lerp(end, displayed)
	track.draw_line(start, end, Color("b58c4655"), 1, true)
	track.draw_line(start, tip, Fantasy.GOLD, 1.5, true)
	var glow := Vector2.ONE * track.size.y * 0.48
	track.draw_texture_rect(halo, Rect2(tip - glow, glow * 2), false)
	draw_diamond(track, tip, track.size.y * 0.24, Fantasy.IVORY)


func draw_diamond(canvas: Control, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius,
	]), color)


func radial(inner: Color, outer: Color) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([inner, outer])
	return texture
