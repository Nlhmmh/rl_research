shader_type canvas_item;
uniform float sway = 1.0;

void vertex() {
	// The cropped quad ends at the root line. Its lower vertices stay fixed.
	float tip = step(VERTEX.y, -1.0);
	float phase = MODEL_MATRIX[3].x * 0.071;
	VERTEX.x += tip * sway * 0.024 * abs(VERTEX.y) * sin(TIME * 1.55 + phase);
}

void fragment() {
	// Lift red and violet accents without brightening green foliage.
	float spike = smoothstep(0.03, 0.25, max(COLOR.r, COLOR.b) - COLOR.g);
	COLOR.rb = min(vec2(1.0), COLOR.rb * (1.0 + 0.16 * spike));
}
