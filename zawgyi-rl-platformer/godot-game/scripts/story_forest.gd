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
	[3, 185, RUINS, 127, false], [4, 185, LOG_ART, 102, true],
	[5, 234, RUINS, 156, true], [6, 406, CAPS, 44, true],
	[7, 144, GUARD, 125, false], [8, 170, CAPS, 39, false],
	[9, 188, RUINS, 132, false], [10, 130, CAPS, 48, true],
	[11, 414, GUARD, 146, true], [12, 133, LAMP, 85, false],
	[13, 177, ARCH, 210, true], [14, 136, GUARD, 138, false],
	[15, 170, LAMP, 95, true],
	[16, 265, LAMP, 76, false], [16, 337, GUARD, 142, false],
	[16, 562, ARCH, 236, false], [16, 672, LAMP, 76, true],
]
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
	for i in [6, 11, 16]:
		var shrine := Shrine.instantiate() as Node2D
		shrine.position = Vector2(layout.ground[i][0] + 180, layout.surface(i))
		add_child(shrine)
		shrines.append(shrine)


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
	for prop: Prop in get_children():
		prop.apply_quality(tier, reduced)
