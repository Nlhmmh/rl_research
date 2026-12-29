shader_type canvas_item;
uniform vec4 tint : source_color;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, tint.a);
}
