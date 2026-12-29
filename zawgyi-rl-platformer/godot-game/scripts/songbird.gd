extends AnimatedSprite2D

const CLIPS := {
	&"fly": [preload("res://assets/characters/songbird/sprites/songbird-fly.png"), 12, true],
	&"land": [preload("res://assets/characters/songbird/sprites/songbird-land.png"), 10, false],
	&"idle": [preload("res://assets/characters/songbird/sprites/songbird-idle.png"), 4, true],
	&"talk": [preload("res://assets/characters/songbird/sprites/songbird-talk.png"), 8, true],
	&"takeoff": [preload("res://assets/characters/songbird/sprites/songbird-takeoff.png"), 12, false],
}
# Source-pixel foot pivots. Airborne frames follow the body instead of wing tips.
const PIVOTS := {
	&"land": [Vector2(207, 338), Vector2(228, 372), Vector2(239, 378), Vector2(242, 365), Vector2(245, 365), Vector2(245, 365)],
	&"takeoff": [Vector2(245, 365), Vector2(245, 365), Vector2(245, 374), Vector2(231, 377), Vector2(217, 344), Vector2(210, 344)],
}

func _ready() -> void:
	sprite_frames = SpriteFrames.new()
	for id: StringName in CLIPS:
		var clip: Array = CLIPS[id]
		var sheet: Texture2D = clip[0]
		var side := sheet.get_height()
		sprite_frames.add_animation(id)
		sprite_frames.set_animation_speed(id, clip[1])
		sprite_frames.set_animation_loop(id, clip[2])
		for index in range(sheet.get_width() / side):
			var tile := AtlasTexture.new()
			tile.atlas = sheet
			tile.region = Rect2(index * side, 0, side, side)
			tile.filter_clip = true
			sprite_frames.add_frame(id, tile)
	frame_changed.connect(_align)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	$Trail.color_ramp = fade
	pose(&"idle")

func pose(id: StringName) -> void:
	play(id)
	_align()
	$Trail.emitting = id == &"fly"

func _align() -> void:
	var pivot := Vector2(245, 365)
	if animation == &"fly":
		pivot = Vector2(181, 299)
	elif animation in PIVOTS:
		pivot = PIVOTS[animation][frame]
	var side := sprite_frames.get_frame_texture(animation, frame).get_height()
	scale = Vector2.ONE * 57.0 / side
	offset = Vector2.ONE * side * 0.5 - pivot
	if flip_h:
		offset.x *= -1
	$Trail.position = Vector2(100 if flip_h else -100, -110)

func fly(path: PackedVector2Array, t: float) -> void:
	position = path[0].bezier_interpolate(path[1], path[2], path[3], t)
