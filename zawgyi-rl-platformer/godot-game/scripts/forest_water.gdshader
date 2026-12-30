shader_type canvas_item;
uniform sampler2D flow : filter_linear, repeat_disable;
uniform float bend = 0.0;

void fragment() {
	// Follow the lip into the vertical run. Only add moving foam inside the ribbon.
	float y = UV.y;
	float x = UV.x - 0.5 - bend * (pow(1.0 - y, 3.5) - 0.5);
	float mask = 1.0 - smoothstep(0.055, 0.5 - abs(bend) * 0.5, abs(x));
	mask *= smoothstep(0.0, 0.13, min(y, 1.0 - y));
	float frame = mod(floor(TIME * 12.0), 8.0);
	vec4 foam = texture(flow, vec2((frame + 0.5 + x * 0.72) / 8.0, y));
	COLOR = vec4(0.84, 0.98, 1.0, mask * foam.a * (0.06 + 0.34 * foam.r));
}
