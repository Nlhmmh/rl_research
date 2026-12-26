shader_type canvas_item;

// Local glyph vertices, independent of the font atlas and viewport scale.
uniform float strength = 1.0;
uniform float sweep_x = -100.0;
varying float glyph_x;

void vertex() {
	glyph_x = VERTEX.x;
}

void fragment() {
	float band = 1.0 - smoothstep(0.0, 14.0, abs(glyph_x - sweep_x));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.83, 0.71, 0.43), band * strength * 0.32);
}
