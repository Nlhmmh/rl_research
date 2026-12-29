extends Node2D
## Foreground vegetation at Parallax2D 1.12: the supplied soft fern-fronds
## artwork as a thin bottom fringe only, tinted darker for depth.
## Fronds are sunk deep (tops at most ~y=482, 60px below the platforms
## at y=420) so they can never cover Zawgyi, spawn or the Stone.
## Decorative only; hidden under Reduced motion.

const Sim = preload("res://scripts/environment.gd")
const FERNS := preload("res://assets/terrain/fern-fronds.png")

var reduced := false
var _rng: RandomNumberGenerator

func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 0xF00D + 3
	var parallax := Parallax2D.new()
	parallax.name = "Foreground"
	parallax.scroll_scale = Vector2(1.12, 1.0)
	parallax.repeat_size.x = Sim.WIDTH * 3.0
	parallax.z_index = 20
	add_child(parallax)
	var tex_w := FERNS.get_size().x
	var tex_h := FERNS.get_size().y
	# Three level-width copies so wide windows never expose an edge; each
	# fern cluster is ~150px wide in world space, sunk into the bottom.
	for copy in 3:
		var ox := float(copy - 1) * Sim.WIDTH
		var x := ox - 60.0
		while x < ox + Sim.WIDTH + 60.0:
			if _rng.randf() >= 0.22:
				var h := _rng.randf_range(28.0, 44.0)
				var s := Sprite2D.new()
				s.texture = FERNS
				s.centered = true
				s.scale = Vector2.ONE * (h / tex_h)
				s.position = Vector2(x, Sim.HEIGHT - h * 0.30)
				s.modulate = Color("274A3C", _rng.randf_range(0.4, 0.6))
				s.flip_h = _rng.randf() < 0.5
				s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				parallax.add_child(s)
			x += (tex_w * 0.55) / (tex_h / 72.0) * _rng.randf_range(0.75, 1.25)

func set_reduced(on: bool) -> void:
	reduced = on
	visible = not on