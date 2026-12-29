extends RefCounted

const ART := "res://assets/cinematics/chapter-01/"
const SHOTS := [
	{
		"image": ART + "intro-01-alchemist-study.jpeg",
		"text": "Long ago, beyond the lands known to mankind, a legendary stone lay hidden.",
		"seconds": 6.0, "fade": 0.85, "zoom": Vector2(1.0, 1.065),
		"light": Vector2(0.515, 0.565), "effect": "candle"
	},
	{
		"image": ART + "intro-02-ancient-manuscript.jpeg",
		"text": "An ancient manuscript revealed a forgotten path through forests, rivers and mountains.",
		"seconds": 7.0, "fade": 1.0, "zoom": Vector2(1.08, 1.08),
		"pan": Vector2(0.032, -0.032), "light": Vector2(0.52, 0.56), "effect": "gold"
	},
	{
		"image": ART + "intro-03-discovery.jpeg",
		"text": "Guided by ancient wisdom, Zawgyi resolved to uncover the secrets of the Philosopher's Stone.",
		"seconds": 7.0, "fade": 1.0, "zoom": Vector2(1.0, 1.085),
		"light": Vector2(0.58, 0.45), "effect": "magic",
		"sound": "res://assets/audio/effects/zawgyi_victory_magic_sparkle.mp3"
	},
	{
		"image": ART + "intro-04-departure.jpeg",
		"text": "And so, beneath the morning sun, his extraordinary journey began.",
		"seconds": 6.0, "fade": 1.0, "zoom": Vector2(1.08, 1.0),
		"light": Vector2(0.22, 0.15), "effect": "sun"
	}
]
