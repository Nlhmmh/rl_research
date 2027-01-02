shader_type canvas_item;

// Blend the boundaries of the painted scenes into the moving forest.
void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	COLOR.a *= smoothstep(0.0, 0.12, edge.x) * smoothstep(0.0, 0.13, edge.y);
}
