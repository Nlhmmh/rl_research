extends Node2D
## Rear paintings and collision-aligned foreground cuts share simulator coordinates.
const Atlas = preload("res://scripts/expanded_layout.gd")
const PILLARS = preload("res://assets/forest/prop-ruined-pillars.png")
const HALL = preload("res://assets/expansion/forest/retort-hall.png")
const BRIDGE = preload("res://assets/expansion/forest/bridge-pair.png")
const CAMP = preload("res://assets/expansion/forest/camp.png")
const TABLET = preload("res://assets/expansion/forest/tablet.png")
const SPINE = preload("res://assets/expansion/forest/tree-spine.png")
const BOUGHS = preload("res://assets/expansion/forest/tree-boughs.png")
const VINES = preload("res://assets/expansion/forest/bound-roots.png")
const KNOT = preload("res://assets/expansion/forest/knot.png")
const WALL = preload("res://assets/expansion/forest/falls-wall.png")
const SHELVES = preload("res://assets/expansion/forest/falls-shelves.png")
const PIPE = preload("res://assets/expansion/forest/channel.png")
const BASIN = preload("res://assets/expansion/forest/basin.png")
const SPURS = preload("res://assets/expansion/forest/ravine-spurs.png")
const TEMPLE = preload("res://assets/expansion/forest/temple.png")
const CAPS = preload("res://assets/expansion/forest/temple-tops.png")
const ROOT = preload("res://assets/platforms/forest/elevated/platform-elevated-root.png")
const RUIN = preload("res://assets/platforms/forest/elevated/platform-elevated-ruins.png")

# Silhouettes traced in a 960-wide bough sheet and 800-wide cliff sheets.
# Coordinates are converted to imported pixels when constructing each cut.
const SHORT_BRANCH := [Vector2(340, 83), Vector2(448, 83), Vector2(460, 165),
	Vector2(406, 153), Vector2(340, 140)]
const LONG_BRANCH := [Vector2(500, 126), Vector2(540, 105), Vector2(629, 85),
	Vector2(941, 70), Vector2(948, 220), Vector2(500, 220)]
const ROOT_CLUSTER := [Vector2(88, 117), Vector2(215, 96), Vector2(300, 108),
	Vector2(455, 224), Vector2(449, 357), Vector2(349, 307), Vector2(90, 214)]
const FALLS_LIP := [Vector2(178, 146), Vector2(183, 108), Vector2(341, 104),
	Vector2(341, 264), Vector2(216, 264), Vector2(221, 208),
	Vector2(198, 195), Vector2(179, 193), Vector2(177, 180)]
const RAVINE_LIP := [Vector2(314, 171), Vector2(316, 149), Vector2(459, 144),
	Vector2(463, 305), Vector2(343, 304), Vector2(329, 260), Vector2(339, 217),
	Vector2(314, 207)]


# Clip neighbouring painted objects without stretching the selected one.
func silhouette(parent: Node2D, tex: Texture2D, outline: Array, origin: Vector2,
		ratio: float, reference_width: float, mirror := false) -> Polygon2D:
	var art := Polygon2D.new()
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in outline:
		points.append((point - origin) * ratio)
		uv.append(point * tex.get_width() / reference_width)
	art.polygon = points
	art.uv = uv
	art.texture = tex
	if mirror:
		art.scale.x = -1
	parent.add_child(art)
	return art


func piece(tex: Texture2D, pos: Vector2, width: float, cut := Rect2(), depth := 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.position = pos
	sprite.region_enabled = cut.has_area()
	sprite.region_rect = cut
	sprite.region_filter_clip_enabled = true
	sprite.scale = Vector2.ONE * width / (cut.size.x if cut.has_area() else tex.get_width())
	sprite.z_index = depth
	add_child(sprite)
	return sprite


func backdrop(tex: Texture2D, pos: Vector2, width: float, tint: Color) -> void:
	var art := piece(tex, pos, width)
	var fade := ShaderMaterial.new()
	fade.shader = preload("res://scripts/terrain/landmark_fade.gdshader")
	art.material = fade
	art.modulate = tint


func prop(tex: Texture2D, base: Vector2, width: float, bottom: float) -> void:
	piece(tex, base - Vector2(width / 2, bottom * width / tex.get_width()), width, Rect2(), 1)


func ruins() -> void:
	# Sink the oven floors into C9 and C10. The roof mouldings sit just
	# behind the playable bridge and east gallery instead of above them.
	var fade := ShaderMaterial.new()
	fade.shader = preload("res://scripts/terrain/landmark_fade.gdshader")
	var west := piece(HALL, Vector2(5190, 42), 265, Rect2(0, 0, 440, 458))
	var east := piece(HALL, Vector2(5708, 53), 307, Rect2(837, 0, 443, 440))
	for room: Sprite2D in [west, east]:
		room.material = fade
		room.modulate = Color("b7c4c3")
	# Reuse the full carved shaft, including its flared foot. The bridge
	# pieces are independent so a future collapse can leave the piers.
	# The shared pillar asset has a 512 px import limit. Convert original
	# artwork coordinates to the imported texture before selecting the shaft.
	var ratio := PILLARS.get_size() / Vector2(1248, 832)
	var shaft := Rect2(Vector2(187, 119) * ratio, Vector2(390, 681) * ratio)
	for anchor: Vector3 in [Vector3(5140, 300, 230), Vector3(5440, 300, 170),
			Vector3(5650, 340, 130), Vector3(5820, 340, 185)]:
		var base := Vector2(anchor.x, anchor.y + 3)
		var height := base.y - anchor.z - 8
		var width := height * shaft.size.x / shaft.size.y
		var pier := piece(PILLARS, base - Vector2(width / 2, height), width, shaft, 1)
		pier.modulate = Color("b9b8a4")
	prop(CAMP, Vector2(6000, 340), 218, 376)
	prop(TABLET, Vector2(5800, 185), 52, 545)


func scenery() -> void:
	ruins()
	backdrop(WALL, Vector2(12510, -185), 2330, Color("c4ced4fa"))
	backdrop(BASIN, Vector2(14500, -100), 2048, Color("88a8b6ed"))
	backdrop(BASIN, Vector2(16400, -316), 2380, Color("7298a6ef"))
	# Align the painted plinth axes (354, 640, 926) with B1–B3. Their
	# original crowns are covered by the independently drawn masonry caps.
	backdrop(TEMPLE, Vector2(21750, 108), 806, Color("d9cbb7ff"))
	piece(SPINE, Vector2(6910, -710), 2048).modulate = Color("acbfae")
	for base: Vector2 in [Vector2(8830, 30), Vector2(17900, 215)]:
		prop(TABLET, base, 51, 545)
	var knots := [Vector2(7260, 244), Vector2(7700, 114), Vector2(8370, -76)]
	for i in knots.size():
		var vine := silhouette(self, VINES, ROOT_CLUSTER, Vector2(365, 238), 0.45, 960, i == 2)
		vine.position = knots[i]
		vine.z_index = 1
		vine.name = "Corruption%d" % (i + 1)
		var knot := piece(KNOT, knots[i] - Vector2(18, 18), 36, Rect2(), 1)
		knot.reparent(vine)
	# Keep the dry conduit at the foot of the rear wall, below the walking
	# surface except for the broken socket and exposed stretches at gaps.
	var route := PackedVector2Array([Vector2(14330, 269), Vector2(14368, 498),
		Vector2(14640, 594), Vector2(15440, 510), Vector2(16380, 417),
		Vector2(17400, 540), Vector2(19200, 363), Vector2(21223, 437)])
	for i in range(1, route.size()):
		var run := route[i] - route[i - 1]
		var distance := 0.0
		while distance < run.length():
			var width := minf(run.length() - distance, 104)
			var segment := piece(PIPE, route[i - 1] + distance * run.normalized(), width,
				Rect2(0, 0, width / 104 * PIPE.get_width(), PIPE.get_height()))
			segment.offset.y = -PIPE.get_height() * 0.5
			segment.rotation = run.angle()
			segment.modulate = Color("89968fbb")
			distance += width


func branch(node: Node2D, width: float, index: int) -> void:
	var right := index >= 11
	var socket := node.position + Vector2(width * (0.14 if right else 0.86), 18)
	# A whole tapering limb reaches from the trunk to the socket. Sink
	# the broad end inside the trunk so there are no repeated bark seams.
	var trunk := Vector2(7910, minf(265, socket.y + 122))
	var reach := socket - trunk
	var limb := silhouette(self, BOUGHS, LONG_BRANCH, Vector2(522, 145),
		reach.length() / 336, 960, not right)
	limb.position = trunk
	limb.rotation = reach.angle() if right else (-reach).angle()
	limb.modulate = Color("899780")
	if index == 7:
		node.z_index = 1
		limb.z_index = 0
	if index == 13:
		silhouette(node, BOUGHS, LONG_BRANCH, Vector2(520, 126), width / 315, 960)
	else:
		var tip := silhouette(node, BOUGHS, SHORT_BRANCH, Vector2(347, 99),
			width / 98, 960, right)
		tip.position.x = width if right else 0.0


func shelf(node: Node2D, width: float, row: Array, falls: bool) -> void:
	var bank: Array = Atlas.BANKS[row[4] - 1]
	var middle := node.position.x + width / 2
	var mirror: bool = middle < (bank[0] + bank[1]) * 0.5
	var tex := SHELVES if falls else SPURS
	var outline := FALLS_LIP if falls else RAVINE_LIP
	# Keep the hanging rock beneath the grass line of the lower route.
	node.z_index = 1
	var origin := Vector2(178, 149) if falls else Vector2(314, 180)
	var ratio := width / (159.0 if falls else 142.0)
	var ledge := silhouette(node, tex, outline, origin, ratio, 800, mirror)
	ledge.position.x = width if mirror else 0.0
	# The back of the ledge rests on a jagged cliff rib. Leave the
	# overhang free, and hide the base behind the local bank.
	var height := float(bank[2]) - node.position.y + 20
	var span := minf(width * 0.48, height * 0.78)
	var x := node.position.x + (width if mirror else 0.0)
	var rib := Polygon2D.new()
	rib.texture = SHELVES
	rib.position = Vector2(x, node.position.y + 12)
	rib.z_index = 0
	rib.modulate = Color("acb8b1") if falls else Color("789993")
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.89, 0.38),
		Vector2(0.76, 0.55), Vector2(0.88, 0.77), Vector2(1, 1), Vector2(-0.3, 1),
		Vector2(-0.15, 0.69), Vector2(-0.21, 0.42), Vector2(-0.04, 0.24)])
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for point in shape:
		var local := point * Vector2(span, height)
		points.append(local)
		uv.append(Vector2(1230, 15) + local * minf(165 / span, 300 / height))
	rib.polygon = points
	rib.uv = uv
	if mirror:
		rib.scale.x = -1
	add_child(rib)


func top(row: Array, index: int, tree: Texture2D) -> void:
	var pos := Vector2(row[0], row[2])
	var width := float(row[1] - row[0])
	var node := Node2D.new()
	node.name = row[3]
	node.position = pos
	node.z_index = 3
	add_child(node)
	var tex: Texture2D
	var cut: Rect2
	match index:
		1:
			piece(tree, pos - Vector2(500, 650) * 0.25, 256, Rect2(), 1)
		2:
			tex = ROOT
			cut = Rect2(454, 142, 951, 420)
		3, 6:
			tex = RUIN
			cut = Rect2(194, 23, 1339, 186)
		4, 5:
			tex = BRIDGE
			cut = Rect2(90, 115, 356, 118) if index == 4 else Rect2(578, 42, 356, 118)
		7, 8, 9, 10, 11, 12, 13:
			branch(node, width, index)
			return
		15, 16, 17, 18, 19, 20, 21, 22, 23, 24:
			shelf(node, width, row, index <= 19)
			return
		25, 26, 27:
			tex = CAPS
			cut = Rect2(53 + 682 * (index - 25), 191, 577, 198)
		_:
			tex = RUIN
			cut = Rect2(224, 67, 1280, 509)
	if tex:
		var cap := piece(tex, pos, width, cut)
		cap.reparent(node)
		cap.position = Vector2.ZERO
		if index >= 3 and index <= 6:
			# Allow the moss to extend above the stone contact line.
			cap.position.y = (-14.0 if index in [4, 5] else -46.0) * cap.scale.y
			return
	if index == 14:
		var base := Vector2(pos.x + width / 2, Atlas.BANKS[row[4] - 1][2])
		prop(PILLARS, base, 94, 800 * PILLARS.get_height() / 832.0)


func marker(id: String, pos: Vector2) -> void:
	var point := Marker2D.new()
	point.name = id
	point.position = pos
	add_child(point)


func build(tree: Texture2D) -> void:
	for id: String in Atlas.SAVES:
		marker(id, Atlas.SAVES[id][0])
	marker("ArenaTrigger", Vector2(Atlas.TRIGGER, Atlas.ARENA.end.y))
	marker("Guardian", Atlas.GUARDIAN)
	marker("ArenaExit", Vector2(Atlas.EXIT, Atlas.ARENA.end.y))
	scenery()
	for i in Atlas.TOPS.size():
		top(Atlas.TOPS[i], i + 1, tree)
