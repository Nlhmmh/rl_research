shader_type canvas_item;
void fragment() {
	vec2 edge = abs(UV * 2.0 - 1.0);
	COLOR.a *= smoothstep(0.55, 1.05, max(edge.x, edge.y));
}
