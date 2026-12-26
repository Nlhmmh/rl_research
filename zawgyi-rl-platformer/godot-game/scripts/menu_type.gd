extends Control

const Fantasy = preload("res://scripts/fantasy.gd")
const DISPLAY = preload("res://assets/fonts/Cinzel.ttf")
const SERIF = preload("res://assets/fonts/Cormorant.ttf")
const TITLE := Color("173e32")
const MUTED := Color("365044")
const PRIMARY := Color("103729")
const SECONDARY := Color("244c38")
const HIGHLIGHT := Color("d4b66e")
const DUST := Color("ffe6a0")
const SPARK := Color("fff9e6")
const GOLD := Color("96753c")
const SURFACE := Color("234638")
const IVORY := Color("f4e4b8")
const LIGHT := Color("fff4c5")
const PRESSED := Color("0d291f")
var line := TextLine.new()
var ink := Rect2()


func _init(key: String, points: int, font: Font = SERIF, weight := 600) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var face := FontVariation.new()
	var burmese := TranslationServer.get_locale() == "my"
	face.base_font = Fantasy.FONT if burmese else font
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	if font == DISPLAY and not burmese:
		face.spacing_glyph = 3
	line.add_string(tr(key), face, points, TranslationServer.get_locale())
	# Include shaped marks above and below the baseline in the optical centre.
	var server := TextServerManager.get_primary_interface()
	var pen := 0.0
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = glyph.font_rid
		if rid.is_valid():
			var offset := server.font_get_glyph_offset(rid, Vector2i(points, 0), glyph.index)
			var bounds := server.font_get_glyph_size(rid, Vector2i(points, 0), glyph.index)
			if bounds.x > 0 and bounds.y > 0:
				var rect := Rect2(offset + Vector2(pen, 0) + glyph.offset, bounds)
				ink = ink.merge(rect) if ink.has_area() else rect
		pen += glyph.advance * glyph.repeat
	custom_minimum_size = ink.size.ceil()


func _draw() -> void:
	var origin := (size * 0.5 - ink.get_center() - Vector2.DOWN * line.get_line_ascent()).round()
	line.draw(get_canvas_item(), origin)
