extends RefCounted
## Immutable atlas. Main rows: inclusive left, right, feet y, ID, art (one-based).
const LEVEL := "forest_story_expanded_v1"
const REVISION := "story-expanded-v1"
const GOAL := 24513.0
const STARTS := [0, 1898, 6993, 12943, 20563]
const ARENA := Rect2(21803, 35, 900, 370)
const TRIGGER := 21853
const GUARDIAN := Vector2(22568, 405)
const EXIT := 22683
const BANKS := [
	[0, 560, 420, "A1", 1],
	[615, 1000, 405, "A2", 3],
	[1068, 1838, 420, "A3", 4],
	[1898, 2318, 355, "C4", 3],
	[2358, 2943, 320, "C5", 2],
	[3048, 3648, 385, "C6", 1],
	[3738, 4414, 410, "C7", 4],
	[4458, 4868, 345, "C8", 2],
	[4938, 5543, 300, "C9", 4],
	[5608, 6128, 340, "C10", 2],
	[6238, 6918, 400, "C11", 4],
	[6993, 7648, 360, "T12", 3],
	[7693, 8045, 295, "T13", 3],
	[8113, 8423, 265, "T14", 4],
	[8463, 9090, 200, "T15", 3],
	[9193, 9683, 260, "T16", 2],
	[9763, 10449, 295, "T17", 4],
	[10503, 11001, 230, "T18", 3],
	[11043, 11585, 195, "T19", 4],
	[11693, 12078, 215, "T20", 2],
	[12173, 12838, 300, "T21", 4],
	[12943, 13581, 340, "D22", 1],
	[13673, 14088, 435, "D23", 2],
	[14203, 14488, 480, "D24", 2],
	[14583, 15203, 555, "D25", 3],
	[15263, 15918, 495, "D26", 4],
	[15963, 16229, 455, "D27", 2],
	[16283, 16623, 390, "D28", 2],
	[16733, 17318, 465, "D29", 2],
	[17403, 17891, 505, "D30", 3],
	[17953, 18583, 445, "D31", 4],
	[18623, 18995, 380, "D32", 2],
	[19063, 19683, 340, "D33", 2],
	[19793, 20478, 365, "D34", 4],
	[20563, 21223, 405, "J35", 4],
	[21223, 21803, 405, "J36", 4],
	[21803, 22703, 405, "J37", 4],
	[22703, 23353, 405, "H38", 4],
	[23353, 23853, 405, "H39", 3],
	[23853, 24953, 405, "H40", 4],
]
# Raised rows: left, right, feet y, ID, parent bank number.
const TOPS := [
	[2030, 2118, 285, "E1", 4],
	[2500, 2740, 250, "E2", 5],
	[5060, 5220, 230, "E3", 9],
	[5260, 5430, 170, "E4", 9],
	[5500, 5680, 130, "E5", 9],
	[5740, 5900, 185, "E6", 10],
	[7120, 7280, 290, "E7", 12],
	[7320, 7500, 225, "E8", 12],
	[7550, 7730, 160, "E9", 12],
	[7770, 7960, 95, "E10", 13],
	[8000, 8190, 30, "E11", 14],
	[8230, 8390, -30, "E12", 14],
	[8430, 8890, 30, "E13", 15],
	[11310, 11490, 125, "E14", 19],
	[13070, 13300, 270, "E15", 22],
	[13345, 13565, 205, "E16", 22],
	[13645, 13815, 225, "E17", 23],
	[13865, 14105, 255, "E18", 23],
	[14200, 14365, 315, "E19", 24],
	[16870, 17120, 395, "E20", 29],
	[17165, 17415, 330, "E21", 29],
	[17485, 17750, 275, "E22", 30],
	[17800, 18050, 215, "E23", 30],
	[18110, 18365, 275, "E24", 31],
	[21903, 22043, 335, "B1", 37],
	[22083, 22223, 270, "B2", 37],
	[22263, 22403, 335, "B3", 37],
]
const SAVES := {
	"CP1": [Vector2(1660, 420), 3, "lamp"],
	"CP2": [Vector2(3890, 410), 7, "lamp"],
	"CP3": [Vector2(6420, 400), 11, "shrine"],
	"CP4": [Vector2(9940, 295), 17, "lamp"],
	"CP5": [Vector2(12360, 300), 21, "shrine"],
	"CP6": [Vector2(15440, 495), 26, "lamp"],
	"CP7": [Vector2(19980, 365), 34, "shrine"],
	"CP8": [Vector2(21690, 405), 36, "lamp"],
	"CP9": [Vector2(22840, 405), 38, "lamp"],
}


static func start(id: String) -> Vector2:
	if SAVES.has(id):
		return SAVES[id][0]
	for row: Array in BANKS + TOPS:
		if row[3] == id:
			return Vector2(row[0] + (80 if id == "A1" else 32), row[2])
	return Vector2(80, 420)


static func validate() -> bool:
	var ids := {}
	var right := 0
	var gaps := 0
	for row: Array in BANKS + TOPS:
		assert(row[0] < row[1] and not ids.has(row[3]))
		ids[row[3]] = true
		if row in BANKS:
			assert(row[0] >= right)
			gaps += int(row[0] > right)
			right = row[1]
		else:
			var parent: Array = BANKS[row[4] - 1]
			assert(row[1] > parent[0] and row[0] < parent[1] and row[2] < parent[2])
	for save: Array in SAVES.values():
		var bank: Array = BANKS[save[1] - 1]
		assert(save[0].x >= bank[0] + 90 and save[0].x <= bank[1] - 90 and save[0].y == bank[2])
	return gaps == 34 and right == 24953 and SAVES.size() == 9


static func fallen(x: float, y: float) -> bool:
	if y > 740:
		return true
	for i in range(1, BANKS.size()):
		if x < BANKS[i][0]:
			return x > BANKS[i - 1][1] and y > maxi(BANKS[i - 1][2], BANKS[i][2]) + 185
	return false
