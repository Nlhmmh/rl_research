extends RefCounted

const TAY := preload("res://assets/characters/songbird/portraits/songbird-default.png")
const HERO := preload("res://assets/characters/zawgyi/spritesheet.png")

static func hero_entry() -> Dictionary:
	var portrait := AtlasTexture.new()
	portrait.atlas = HERO
	portrait.region = Rect2(113, 0, 221, 221)
	return {"id": &"hero", "name": "Zawgyi", "portrait": portrait}

static func lines(stage: int) -> Array[Dictionary]:
	var tay := {"id": &"tay", "name": "Tay Yi", "portrait": TAY, "animation": &"talk"}
	var hero := hero_entry()
	if stage == 0:
		return [
			tay.merged({"text": "A traveller? It has been many years since someone followed this forgotten path."}),
			hero.merged({"text": "You can speak? Who are you?"}),
			tay.merged({"text": "I am Tay Yi, a guardian of this ancient forest. What brings you here?"}),
			hero.merged({"text": "I seek the legendary Philosopher's Stone."}),
			tay.merged({"text": "Then your journey begins here. But the forest reveals its secrets only to those with courage and wisdom."}),
			tay.merged({"text": "Follow me, young alchemist."}),
		]
	if stage == 1:
		return [
			tay.merged({"text": "Courage is not the absence of fear, young alchemist. It is the will to move forward despite it."}),
			hero.merged({"text": "Then I shall take the first step."}),
		]
	if stage == 2:
		return [
			tay.merged({"text": "Not every path will remain beneath your feet. Trust your instincts, and the forest will guide you."}),
			hero.merged({"text": "I must learn to trust the path before me."}),
		]
	if stage == 3:
		return [
			tay.merged({"text": "The greatest journeys are not completed by strength alone, but by the determination to rise after every fall."}),
			hero.merged({"text": "No matter how many times I fall, I will continue."}),
			tay.merged({"text": "Then the forest shall witness your resolve."}),
		]
	if stage == 4:
		return [
			tay.merged({"text": "You have faced fear, trusted the uncertain path and risen after every fall."}),
			tay.merged({"text": "Beyond this path awaits the ancient guardian. The Heart of the Forest is near."}),
			hero.merged({"text": "Thank you, Tay Yi. I could not have found this path without your guidance."}),
		]
	return []

static func wisdom() -> Array[Dictionary]:
	var tay := {"id": &"tay", "name": "Tay Yi", "portrait": TAY}
	var hero := hero_entry()
	return [
		tay.merged({"text": "The Heart of the Forest has chosen you, young alchemist."}),
		hero.merged({"text": "I can feel its warmth. What is this power?"}),
		tay.merged({"text": "It is not power, but the wisdom you have earned through your journey."}),
		tay.merged({"text": "Two sacred relics remain. Your next destination lies beyond the forest, where the Sacred River flows."}),
		hero.merged({"text": "Then my journey has only just begun."}),
	]
