extends Node2D
## Story-only decoration. All positions are world coordinates except sheet art.
const Sim = preload("res://scripts/environment.gd")
const Story = preload("res://scripts/story_forest.gd")
const Fx = preload("res://scripts/fx_config.gd")
const Tx = preload("res://scripts/fx_textures.gd")
const GOLD = preload("res://assets/creatures/butterflies/butterfly-golden.png")
const MYSTIC = preload("res://assets/creatures/butterflies/butterfly-mystic.png")
const FIREFLY = preload("res://assets/effects/environment/firefly-glow.png")
const FLOW = preload("res://assets/effects/environment/waterfall-flow.png")
const SPLASH = preload("res://assets/effects/environment/waterfall-mist.png")
const MIST = preload("res://assets/effects/environment/forest-mist.png")
const FLOWERS = preload("res://assets/terrain/grass-flowers.png")
const WIND = preload("res://scripts/forest_wind.gdshader")
const HAZE = preload("res://scripts/forest_haze.gdshader")
const WATER = preload("res://scripts/forest_water.gdshader")
const LIGHT = preload("res://scripts/forest_light.gdshader")

# Wind, sunlight, canopy shade, turquoise haze. Blend over 440 world pixels.
const STARTS := [0, 1357, 3319, 5705, 8028]
const PROFILES := [
	Vector4(0.55, 1.0, 0.18, 0.05), # Entrance
	Vector4(0.94, 1.15, 0.33, 0.0), # Courage
	Vector4(0.46, 0.48, 0.52, 1.0), # Trust
	Vector4(1.3, 0.72, 1.0, 0.28), # Determination
	Vector4(0.3, 1.08, 0.18, 0.48), # Sanctuary
]

var expanded := false

static func profile(x: float, starts: Array = STARTS) -> Vector4:
	var value: Vector4 = PROFILES[0]
	for i in range(1, starts.size()):
		var start := float(starts[i])
		value = value.lerp(PROFILES[i], smoothstep(start - 220, start + 220, x))
	return value

class Insect:
	var home: Vector2
	var phase: float
	var speed: float
	var escape := Vector2.ZERO
	var art: Texture2D
	var extra: bool

var fireflies: Array[Insect] = []
var butterflies: Array[Insect] = []
var active_butterflies: Dictionary[Insect, Sprite2D] = {}
var available: Array[Sprite2D] = []
var banks: Array[Sprite2D] = []
var splashes: Array[Sprite2D] = []
var effects: Array[CanvasItem] = []
var fronds: Array[Sprite2D] = []
var rooted := ShaderMaterial.new()
var hanging: ShaderMaterial
var light := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var elapsed := 0.0
var tier := Fx.MEDIUM
@onready var hero: Node2D = $"../Zawgyi"
@onready var ambience: Node2D = $"../Ambience"

func setup(layout: Sim, story: Story, altar: Vector2) -> void:
	expanded = layout.level == Sim.EXPANDED
	rng.seed = 74231
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rooted.shader = WIND
	hanging = $"../FoliageFrame/Art".material
	light.shader = LIGHT
	for fern: Sprite2D in $"../Foreground/Foreground".get_children():
		fronds.append(fern)
	_build_layers()
	for i in Fx.HIGH * 5:
		var sprite := Sprite2D.new()
		sprite.z_index = 3 # Above terrain, before hazards and below Zawgyi.
		sprite.region_enabled = true
		sprite.scale = Vector2.ONE * 16.0 / 240.0
		sprite.hide()
		add_child(sprite)
		available.append(sprite)
	for i in layout.ground.size():
		var segment: Array = layout.ground[i]
		var count := 6 if not expanded and i == 16 else 1
		for j in count:
			var x := lerpf(segment[0], segment[1], (j + rng.randf_range(0.32, 0.68)) / count)
			var patch := Sprite2D.new()
			patch.texture = FLOWERS
			patch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			fronds.append(patch)
			patch.scale = Vector2.ONE * rng.randf_range(17, 26) / FLOWERS.get_height()
			patch.position = Vector2(x, layout.surface(i) - patch.scale.y * 125)
			patch.flip_h = rng.randf() < 0.5
			add_child(patch)
			if (expanded and i % 2 == 0) or i in [0, 1, 2, 4, 5, 7, 9, 11, 16]:
				var art := GOLD if i < 7 or (i == 16 and j == 3) else MYSTIC
				for k in rng.randi_range(1, 3):
					_insect(patch.position + Vector2(12 * (k - 1), -10), art, k == 2)
	if expanded:
		apply_quality(tier, false)
		return
	for prop: Array in Story.PROPS:
		if prop[2] in [Story.CAPS, Story.RUINS, Story.ARCH, Story.GUARD]:
			var base := Vector2(layout.ground[prop[0]][0] + prop[1], layout.surface(prop[0]))
			_cluster(base, 5 if prop[0] == 16 else 3)
	for shrine in story.shrines:
		_sacred(shrine.position)
	_sacred(altar)
	apply_quality(tier, false)

func _sacred(base: Vector2) -> void:
	var halo := Tx.glow_sprite(Color("72ffbe") if base.x >= 8028 else Color("ffdf94"), 154, 0.22)
	halo.position = base + Vector2.UP * 46
	add_child(halo)
	_cluster(base, 6 if base.x >= 8028 else 4)

func _cluster(base: Vector2, count: int) -> void:
	for i in count:
		_insect(base + Vector2(rng.randf_range(-68, 68), -rng.randf_range(24, 99)), FIREFLY, i >= 3)

func _insect(home: Vector2, art: Texture2D, extra: bool) -> void:
	var bug := Insect.new()
	bug.home = home
	bug.art = art
	bug.extra = extra
	bug.speed = rng.randf_range(0.65, 1.18)
	bug.phase = rng.randf_range(0, 30)
	if art == FIREFLY:
		fireflies.append(bug)
	else:
		butterflies.append(bug)

func _build_layers() -> void:
	var haze := ShaderMaterial.new()
	haze.shader = HAZE
	for layer: Node2D in [$"../MidgroundBackground/CanopyMist", $"../MidgroundBackground/CanopyTeal"]:
		for i in 6:
			var bank := Sprite2D.new()
			bank.texture = MIST
			bank.material = haze
			bank.scale = Vector2(0.31, 0.18) if i % 2 else Vector2(0.26, 0.24)
			bank.flip_h = (i % 2 == 1) != (i >= 2)
			layer.add_child(bank)
			banks.append(bank)
	for x in range(60, 24953 if expanded else 11200, 560):
		_rect(self, Rect2(x + rng.randf_range(-90, 90), -260 if expanded else -50, 352, 900 if expanded else 480), light)
	if expanded:
		return
	# Measured in 2172x724 source pixels. Each ribbon follows a separate drop.
	var near_layer := $"../MidgroundBackground/ForestNear"
	_drop(near_layer, Rect2(168, 491, 64, 108), -0.44)
	_drop(near_layer, Rect2(241, 603, 83, 83), -0.64)
	_drop(near_layer, Rect2(1780, 362, 57, 94), 0.46)
	_drop($"../DistantBackground/MountainsTemple", Rect2(1504, 432, 87, 158), 0.47)

func _rect(parent: Node, box: Rect2, mat: ShaderMaterial) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = box.position
	rect.size = box.size
	rect.material = mat
	parent.add_child(rect)
	effects.append(rect)
	return rect

func _drop(layer: Node2D, box: Rect2, bend: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("flow", FLOW)
	mat.set_shader_parameter("bend", bend)
	for art: Sprite2D in layer.get_children().filter(func(n: Node) -> bool: return n is Sprite2D):
		var root := Node2D.new()
		root.scale = art.scale
		root.position = art.position
		if art.flip_h:
			root.scale.x *= -1
			root.position.x += art.texture.get_width() * art.scale.x
		var holder := layer.get_node_or_null("WaterfallLayer")
		if not holder:
			holder = layer
		holder.add_child(root)
		_rect(root, box, mat)
		var puff := Sprite2D.new()
		puff.texture = SPLASH
		puff.hframes = 8
		puff.scale = Vector2(0.37, 0.19)
		puff.position = box.position + box.size * Vector2(0.5 - bend * 0.5, 1.0)
		puff.modulate.a = 0.23
		root.add_child(puff)
		splashes.append(puff)

func apply_quality(quality: int, reduced: bool) -> void:
	tier = quality
	var active := not reduced and tier >= Fx.MEDIUM
	set_process(active)
	for sprite in fronds:
		sprite.material = rooted if active else null
	for item in effects:
		item.visible = active
	for bank in banks:
		bank.visible = active
	for puff in splashes:
		puff.visible = active
	if not active:
		for bug: Insect in active_butterflies.keys():
			_release(bug)
		_wind(0.0)
	queue_redraw()

func _wind(strength: float) -> void:
	rooted.set_shader_parameter("wind", strength)
	hanging.set_shader_parameter("wind", strength)
	ambience.set_story_wind(strength)

func _process(delta: float) -> void:
	elapsed += delta
	_update_butterflies(delta)
	var p := profile(hero.position.x, Sim.Atlas.STARTS if expanded else STARTS)
	var gust := smoothstep(0.71, 1.0, sin(elapsed * 0.77) * cos(elapsed * 0.24))
	_wind(p.x * (1.0 + 0.58 * gust))
	light.set_shader_parameter("sunlight", p.y)
	light.set_shader_parameter("shade", p.z)
	for i in banks.size():
		var bank := banks[i]
		# Mirror both neighbours so the controller can swap sheets without a pop.
		var slot := i % 2 + 2 * floori(i / 6.0)
		var t := elapsed * (0.044 + slot * 0.009) + slot * 4.3
		var x := 410 + 800 * (slot % 2) + 68 * sin(t)
		var tile := i % 6
		bank.position = Vector2(x if tile < 2 else (-x if tile < 4 else 6.0 * Sim.HEIGHT - x), 280 + slot * 27 + 10 * cos(t))
		bank.modulate = Color("fff4cf").lerp(Color("69ffec"), p.w)
		bank.modulate.a = 0.075 + p.w * 0.06
	for puff in splashes:
		puff.frame = int(elapsed * 6) % 8
		puff.offset.y = -106 - 14 * sin(elapsed * 2.1)
	queue_redraw()

func _release(bug: Insect) -> void:
	var sprite := active_butterflies[bug]
	sprite.hide()
	available.append(sprite)
	active_butterflies.erase(bug)
	bug.escape = Vector2.ZERO

func _update_butterflies(delta: float) -> void:
	# Keep each slot until even the longest flight and escape are off screen.
	var bounds := (get_viewport_rect() * get_canvas_transform()).grow(150)
	for bug: Insect in active_butterflies.keys():
		var outside := not bounds.has_point(bug.home) and not bounds.has_point(active_butterflies[bug].position)
		if outside or (bug.extra and tier < Fx.HIGH):
			_release(bug)
	# A High to Medium change can leave more than five non-extra slots.
	while active_butterflies.size() > tier * 5:
		_release(active_butterflies.keys().back())
	for bug in butterflies:
		if active_butterflies.size() >= tier * 5:
			break
		if active_butterflies.has(bug) or not bounds.has_point(bug.home) or (bug.extra and tier < Fx.HIGH):
			continue
		var sprite: Sprite2D = available.pop_back()
		active_butterflies[bug] = sprite
		sprite.texture = bug.art
		sprite.modulate.a = 0.0
		sprite.show()

	for bug: Insect in active_butterflies:
		var sprite := active_butterflies[bug]
		var t := elapsed * bug.speed + bug.phase
		var flight := smoothstep(-0.93, -0.42, sin(t * 0.53))
		var pos := bug.home + flight * Vector2(43 * sin(t), -40 + 16 * cos(t * 1.7) + 4 * sin(t * 3.7))
		# Start rising before the runner reaches the flower patch. A fixed
		# upward offset can leave a resting butterfly behind the hero's hat.
		var diff := pos - hero.position
		var proximity := 1.0 - smoothstep(52, 166, absf(diff.x))
		proximity *= 1.0 - smoothstep(100, 180, absf(diff.y + 42))
		var lift := clampf(diff.y + 116, 34, 188)
		var away := Vector2(clampf(diff.x, -34, 34), -lift) * proximity
		var rate := 8.0 if away.y < bug.escape.y else 5.0
		bug.escape = bug.escape.lerp(away, 1.0 - exp(-delta * rate))
		sprite.position = pos + bug.escape
		sprite.modulate.a = move_toward(sprite.modulate.a, 0.88, delta * 3)
		var fps := 12 if bug.art == GOLD else 10
		var resting := flight < 0.01 and bug.escape.length() < 2
		sprite.region_rect = _cell(bug, 3 if resting else int(elapsed * fps + bug.phase) % 6)

func _cell(bug: Insect, frame: int) -> Rect2:
	return Rect2(roundf(bug.art.get_width() * frame / 6.0) + 5, 200, 240, 240)

func _draw() -> void:
	if not is_processing():
		return
	var bounds := (get_viewport_rect() * get_canvas_transform()).grow(120)
	var flies := 0
	for bug in fireflies:
		if flies >= tier * 10:
			break
		if not bounds.has_point(bug.home) or (bug.extra and tier < Fx.HIGH):
			continue
		flies += 1
		var t := elapsed * bug.speed + bug.phase
		var pos := bug.home + Vector2(17 * sin(t), 9 * cos(t * 1.37))
		var alpha := 0.55 + 0.23 * sin(t * 2.2)
		var source := _cell(bug, int(elapsed * 3 + bug.phase) % 6)
		draw_texture_rect_region(FIREFLY, Rect2(pos - Vector2(5, 5), Vector2(10, 10)), source, Color(Color.WHITE, alpha))
