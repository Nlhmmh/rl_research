shader_type canvas_item;
uniform float sway = 1.0;
uniform float phase_time = 0.0;
varying float tip;

void vertex() {
	tip = step(VERTEX.y, -1.0);
	float phase = MODEL_MATRIX[3].x * 0.071 + phase_time * 1.55;
	VERTEX.x += tip * sway * abs(VERTEX.y) * (0.025 * sin(phase) + 0.009 * sin(phase * 1.7));
}

void fragment() {
	float red = smoothstep(0.04, 0.32, COLOR.r - COLOR.g);
	float spike = red * smoothstep(0.48, 0.94, tip);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.16, 0.045, 0.21), (1.0 - red) * (0.40 - 0.19 * tip));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.86, 0.025, 0.16), red * 0.32);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.44, 0.075), spike * 0.78);
}
