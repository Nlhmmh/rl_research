shader_type canvas_item;
uniform float wind = 0.0;
varying float phase;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	phase = MODEL_MATRIX[3].x * 0.081;
}

void fragment() {
	float reach = 1.0 - smoothstep(0.0, 0.96, UV.y);
	float wave = sin(TIME * 1.47 + phase + UV.x * 2.0);
	float sway = wind * reach * (0.42 + 0.58 * wave);
	float edge = smoothstep(0.0, 0.04, min(UV.x, 1.0 - UV.x));
	vec2 offset = vec2(sway * edge * 0.022, 0.0);
	COLOR = texture(TEXTURE, UV - offset) * tint;
}
