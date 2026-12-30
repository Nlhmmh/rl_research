extends RefCounted

const ART := "res://assets/cinematics/chapter-01/ending/"
const SHOTS := [
	{
		"image": ART + "forest-ending-01-blessing.jpg",
		"text": "The forest had entrusted Zawgyi with its ancient wisdom.",
		"seconds": 5.0, "fade": 0.85, "zoom": Vector2(1.0, 1.075),
		"pan": Vector2(0, 0.008)
	},
	{
		"image": ART + "forest-ending-02-departure.jpg",
		"text": "With the first sacred relic in his possession, he journeyed beyond the familiar forest.",
		"seconds": 6.0, "fade": 1.0, "zoom": Vector2(1.09, 1.09),
		"pan": Vector2(0.038, -0.038)
	},
	{
		"image": ART + "forest-ending-03-sacred-river.jpg",
		"text": "Beyond the mountains, the Sacred River awaited, guarding secrets lost to time.",
		"title": "Chapter II — The Sacred River",
		"seconds": 7.0, "fade": 1.0, "zoom": Vector2(1.095, 1.0)
	}
]
