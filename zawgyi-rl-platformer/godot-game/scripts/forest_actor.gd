extends AnimatedSprite2D
## Sheet, columns, rows, fps, loop, reference height and pivot in source pixels.
## Use one scale per clip so breathing and the raised crest retain their motion.
const SPIRIT := {
	&"idle": [preload("res://assets/characters/forest-spirit/sprites/forest-spirit-idle.png"), 6, 1, 6, true, 390, Vector2(124, 330)],
	&"fly": [preload("res://assets/characters/forest-spirit/sprites/forest-spirit-fly.png"), 4, 2, 10, true, 228, Vector2(206, 160)],
	&"alert": [preload("res://assets/characters/forest-spirit/sprites/forest-spirit-alert.png"), 4, 1, 8, false, 480, Vector2(185, 320)],
}
const NAGA := {
	&"idle": [preload("res://assets/characters/forest-naga/sprites/forest-naga-idle.png"), 6, 1, 6, true, 210, Vector2(120, 430)],
	&"slither": [preload("res://assets/characters/forest-naga/sprites/forest-naga-slither.png"), 4, 2, 10, true, 253, Vector2(184, 289)],
	&"alert": [preload("res://assets/characters/forest-naga/sprites/forest-naga-alert.png"), 6, 1, 8, false, 295, Vector2(124, 559)],
}
const GUARDIAN := {
	&"awaken": [preload("res://assets/characters/stone-guardian/sprites/stone-guardian-awaken.png"), 8, 1, 8, false, 356, Vector2(93, 501)],
	&"idle": [preload("res://assets/characters/stone-guardian/sprites/stone-guardian-idle.png"), 6, 1, 4, true, 420, Vector2(124, 535)],
	&"talk": [preload("res://assets/characters/stone-guardian/sprites/stone-guardian-talk.png"), 6, 1, 6, true, 460, Vector2(124, 557)],
}
enum Kind { SPIRIT, NAGA, GUARDIAN }
const SETS := [SPIRIT, NAGA, GUARDIAN]
static var library: Dictionary[int, SpriteFrames] = {}
@export var kind: Kind
@export var height := 38.0

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if not library.has(kind):
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for id: StringName in SETS[kind]:
			var clip: Array = SETS[kind][id]
			var sheet: Texture2D = clip[0]
			var cell := sheet.get_size() / Vector2(clip[1], clip[2])
			frames.add_animation(id)
			frames.set_animation_speed(id, clip[3])
			frames.set_animation_loop(id, clip[4])
			for i in clip[1] * clip[2]:
				var tile := AtlasTexture.new()
				tile.atlas = sheet
				var origin := Vector2(i % clip[1], floori(float(i) / clip[1])) * cell
				tile.region = Rect2(origin.round(), (origin + cell).round() - origin.round())
				tile.filter_clip = true
				frames.add_frame(id, tile)
		library[kind] = frames
	sprite_frames = library[kind]
	animation_changed.connect(_align)
	animation = &"awaken" if kind == Kind.GUARDIAN else &"idle"
	_align()

func _align() -> void:
	var clip: Array = SETS[kind][animation]
	var sheet: Texture2D = clip[0]
	var ratio := sheet.get_size() / Vector2(1493, 640)
	scale = Vector2.ONE * height / (float(clip[5]) * ratio.y)
	offset = sheet.get_size() / Vector2(clip[1], clip[2]) * 0.5 - Vector2(clip[6]) * ratio
