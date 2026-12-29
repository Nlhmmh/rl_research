extends RefCounted

const TAY := preload("res://assets/characters/songbird/portraits/songbird-default.png")
const HERO := preload("res://assets/characters/zawgyi/spritesheet.png")

static func hero_entry() -> Dictionary:
	var portrait := AtlasTexture.new()
	portrait.atlas = HERO
	portrait.region = Rect2(113, 0, 221, 221)
	return {"id": &"hero", "name": "Zawgyi", "portrait": portrait}

static func lines() -> Array[Dictionary]:
	var tay := {"id": &"tay", "name": "Tay Yi", "portrait": TAY, "animation": &"talk"}
	var hero := hero_entry()
	return [
		tay.merged({"text": "A traveller? It has been many years since someone followed this forgotten path."}),
		hero.merged({"text": "You can speak? Who are you?"}),
		tay.merged({"text": "I am Tay Yi, a guardian of this ancient forest. What brings you here?"}),
		hero.merged({"text": "I seek the legendary Philosopher's Stone."}),
		tay.merged({"text": "Then your journey begins here. But the forest reveals its secrets only to those with courage and wisdom."}),
		tay.merged({"text": "Follow me, young alchemist."}),
	]
