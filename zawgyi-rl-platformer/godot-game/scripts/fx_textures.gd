extends RefCounted
## Procedurally generated soft textures for the visual overhaul.
## Built once at startup (no new binary assets, no licensing), cached in
## statics, and removed with their owning nodes. Pixel-art friendly: hard
## little squares for sparks/petals, soft radial falloff for glows/mist.

static var _cache := {}

static func _soft_disc(size: int, inner: float) -> Texture2D:
	var key := "disc_%d_%.2f" % [size, inner]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	var r := size * 0.5
	for y in size:
		for x in size:
			var d: float = Vector2(x, y).distance_to(c) / r
			var a := clampf((1.0 - d) / maxf(0.01, 1.0 - inner), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func glow() -> Texture2D:
	return _soft_disc(64, 0.0)

static func spark() -> Texture2D:
	# Small hard square reads well at pixel-art scale.
	var key := "spark"
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	for y in 6:
		for x in 6:
			var edge := x == 0 or y == 0 or x == 5 or y == 5
			img.set_pixel(x, y, Color(1, 1, 1, 0.35 if edge else 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func mist_puff() -> Texture2D:
	# Wide, low, horizontally-soft blob: several overlapping radial stamps.
	var key := "mist"
	if _cache.has(key):
		return _cache[key]
	var w := 256
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stamps := [Vector2(w * 0.20, h * 0.55), Vector2(w * 0.42, h * 0.45), Vector2(w * 0.62, h * 0.52), Vector2(w * 0.82, h * 0.58)]
	var radii := [h * 0.55, h * 0.72, h * 0.62, h * 0.5]
	for y in h:
		for x in w:
			var a := 0.0
			for i in stamps.size():
				var d: float = Vector2(x, y).distance_to(stamps[i]) / radii[i]
				a = maxf(a, clampf(1.0 - d, 0.0, 1.0))
			# Feather the horizontal ends so tiled copies never show a seam.
			var ex := minf(x, w - 1 - x) / (w * 0.18)
			a *= clampf(ex, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * 0.85))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func petal(color: Color) -> Texture2D:
	var key := "petal_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(10, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		for x in 10:
			var cx := (float(x) - 4.5) / 4.5
			var cy := (float(y) - 3.0) / 3.0
			if cx * cx + cy * cy * 1.6 <= 1.0:
				img.set_pixel(x, y, color)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func leaf_sprig() -> Texture2D:
	# Tiny foreground fern frond: chevron leaves along a stem, pointing up-right.
	var key := "frond"
	if _cache.has(key):
		return _cache[key]
	var s := 96
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var dark := Color("173d2a")
	var lite := Color("3c7a3c")
	for t in range(0, 100):
		var f := float(t) / 100.0
		var along := Vector2(8, s - 6) + (Vector2(s - 16, 10) - Vector2(8, s - 6)) * f
		var leaf_len := lerpf(26.0, 7.0, f)
		for side in [-1.0, 1.0]:
			var tip := along + Vector2(leaf_len * 0.8 * side, -leaf_len * 0.55)
			for k in range(0, 100):
				var p := along.lerp(tip, float(k) / 100.0)
				var px := floori(p.x)
				var py := floori(p.y)
				if px >= 0 and py >= 0 and px < s and py < s:
					img.set_pixel(px, py, lite if k > 55 else dark)
				if k % 7 == 0 and px >= 0 and py + 1 >= 0 and py + 1 < s:
					img.set_pixel(px, py + 1, dark)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func glow_sprite(tint: Color, size: float, alpha: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = glow()
	s.centered = true
	s.scale = Vector2.ONE * size / 64.0
	s.modulate = Color(tint, alpha)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s
