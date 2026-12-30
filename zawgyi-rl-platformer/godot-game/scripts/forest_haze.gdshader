shader_type canvas_item;

void fragment() {
	vec2 edge = smoothstep(vec2(0.0), vec2(0.22), min(UV, 1.0 - UV));
	COLOR.a *= edge.x * edge.y;
}
