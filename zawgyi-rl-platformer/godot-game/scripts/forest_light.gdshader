shader_type canvas_item;
uniform float sunlight = 0.8;
uniform float shade = 0.3;
varying float phase;

void vertex() {
	phase = MODEL_MATRIX[3].x * 0.021;
}

void fragment() {
	float t = TIME * 0.26 + phase;
	float u = UV.x + 0.32 * (UV.y - 0.5) + 0.025 * sin(t);
	float edge = smoothstep(0.0, 0.18, min(UV.x, 1.0 - UV.x));
	float beams = exp(-82.0 * (u - 0.4) * (u - 0.4)) + 0.55 * exp(-320.0 * (u - 0.59) * (u - 0.59));
	float canopy = 0.5 + 0.5 * sin(26.0 * u + sin(t + 9.0 * UV.y));
	float lit = beams * sunlight * (0.13 + 0.023 * sin(t)) * (1.0 - UV.y);
	float dark = shade * canopy * 0.083 * smoothstep(0.25, 0.82, UV.y);
	COLOR = vec4(mix(vec3(0.025, 0.12, 0.13), vec3(1.0, 0.87, 0.52), lit / (lit + dark + 0.0001)),
		(lit + dark) * edge * smoothstep(0.0, 0.17, min(UV.y, 1.0 - UV.y)));
}
