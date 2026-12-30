extends Node2D
## Session-local scenery and checkpoint controller. No simulation dependencies on art.
const Sim = preload("res://scripts/environment.gd")
const Prop = preload("res://scripts/forest_prop.gd")
const Shrine = preload("res://scenes/checkpoint.tscn")
const LAMP := preload("res://assets/forest/prop-stone-lantern.png")
const CAPS := preload("res://assets/forest/prop-mushrooms.png")
const LOG_ART := preload("res://assets/forest/prop-fallen-tree.png")
const ARCH := preload("res://assets/forest/prop-ancient-archway.png")
const RUINS := preload("res://assets/forest/prop-ruined-pillars.png")
const GUARD := preload("res://assets/forest/prop-guardian-statue.png")
# Alpha silhouette bases as fractions of the uncropped source height.
const BASE := {
	LAMP: 978.0 / 1024, CAPS: 944.0 / 1024, LOG_ART: 640.0 / 832,
	ARCH: 978.0 / 1024, RUINS: 800.0 / 832, GUARD: 1201.0 / 1248,
}
# Platform, offset from left, texture, full canvas height, mirror.
const PROPS := [
	[0, 338, LAMP, 82, false], [0, 430, CAPS, 34, false],
	[1, 185, LOG_ART, 118, false], [1, 320, CAPS, 42, true],
	[2, 235, ARCH, 192, false], [2, 374, LAMP, 74, true],
	[3, 100, RUINS, 127, false], [4, 185, LOG_ART, 102, true],
	[5, 234, RUINS, 156, true], [6, 406, CAPS, 44, true],
	[7, 144, GUARD, 125, false], [8, 232, CAPS, 39, false],
	[9, 188, RUINS, 132, false], [10, 65, CAPS, 48, true],
	[11, 414, GUARD, 146, true], [12, 85, LAMP, 85, false],
	[13, 177, ARCH, 210, true], [14, 72, GUARD, 138, false],
	[15, 68, LAMP, 95, true],
	[16, 265, LAMP, 76, false], [16, 478, LOG_ART, 103, true],
	[16, 590, CAPS, 30, false], [16, 837, LAMP, 65, true],
	[16, 1290, RUINS, 112, false], [16, 1490, LAMP, 81, true],
	[16, 1675, ARCH, 204, true], [16, 1930, RUINS, 149, true],
	[16, 2470, LAMP, 94, false], [16, 2700, ARCH, 227, false],
	[16, 2855, LAMP, 73, true], [16, 3480, RUINS, 102, false],
]
const SHRINE_PLATFORMS := [6, 11, 16]
var shrines: Array[Node2D] = []
var reached := 0
var spawn := Vector2(Sim.SPAWN, Sim.FLOOR_Y)


func build(layout: Sim) -> void:
	for row: Array in PROPS:
		var prop := Prop.new()
		var art: Texture2D = row[2]
		var height := float(row[3])
		prop.position = Vector2(layout.ground[row[0]][0] + row[1], layout.surface(row[0]))
		add_child(prop)
		prop.place(art, height, BASE[art], row[4])
		if art == LAMP:
			prop.frequency = 5.2
			prop.illuminate(height * 0.48, Color("ffd076"), 36, 0)
		elif art == CAPS:
			prop.illuminate(height * 0.5, Color("63ffe1"), 26, 3)
		elif art == ARCH or art == RUINS:
			prop.illuminate(26, Color("ffdf93", 0.3), 66, 6)
	var grass := preload("res://assets/terrain/grass-flowers.png")
	var moss := preload("res://assets/terrain/moss-garden.png")
	var fern := preload("res://assets/terrain/fern-fronds.png")
	for bed: Array in [[420, grass, 22], [683, fern, 30], [1272, grass, 17],
			[1630, moss, 16], [1875, fern, 24], [2490, moss, 15], [2610, grass, 20], [3075, fern, 32],
			[3271, moss, 11], [3366, grass, 16], [3388, fern, 24]]:
		var tuft := Sprite2D.new()
		tuft.texture = bed[1]
		tuft.scale = Vector2.ONE * float(bed[2]) / tuft.texture.get_height()
		tuft.position = Vector2(layout.ground[16][0] + bed[0], layout.surface(16) + 3 - bed[2] * 0.5)
		tuft.flip_h = bed[0] % 2 == 0
		tuft.z_index = 2
		add_child(tuft)
	for i in SHRINE_PLATFORMS:
		var shrine := Shrine.instantiate() as Node2D
		shrine.position = Vector2(layout.ground[i][0] + 180, layout.surface(i))
		add_child(shrine)
		shrines.append(shrine)


# Trial jumps start at their introductory visit. Event jumps use the same
# grounded thresholds as play and never synthesize simulation rewards.
func prepare_section(env: Sim, index: int) -> void:
	var prior := mini(index, 3)
	for i in prior:
		shrines[i].call("activate", false)
		spawn = shrines[i].position
	reached = prior
	var platform: int = 2 if index == 0 else SHRINE_PLATFORMS[prior - 1]
	var starts := [1357, shrines[0].position.x + 25, shrines[1].position.x + 10,
		Sim.GUARDIAN_ENTRY - 240, Sim.FAREWELL, Sim.GUARDIAN_ENTRY, Sim.CLEARING, Sim.CLEARING]
	env.x = starts[index]
	env.y = env.surface(platform)
	env.gaps = platform
	env.furthest = env.x

# Called only on a fresh human debug run, before its first render.
func prepare_checkpoint(env: Sim, index: int) -> void:
	for i in index:
		shrines[i].call("activate", false)
		spawn = shrines[i].position
	reached = index
	var feet := shrines[index].position - Vector2(60, 0)
	env.x = feet.x
	env.y = feet.y
	# Avoid awarding skipped gaps and distance on the first simulation tick.
	env.gaps = SHRINE_PLATFORMS[index]
	env.furthest = feet.x


func advance(env: Sim) -> bool:
	if reached >= shrines.size() or not env.grounded:
		return false
	var shrine := shrines[reached]
	if env.x < shrine.position.x - 20:
		return false
	shrine.call("activate")
	spawn = shrine.position
	reached += 1
	return true


func apply_quality(tier: int, reduced: bool) -> void:
	for prop in get_children():
		if prop is Prop:
			prop.apply_quality(tier, reduced)
