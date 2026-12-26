shader_type canvas_item;

uniform vec2 stone;
uniform float motion;

void fragment() {
	vec2 p = UV * vec2(960.0, 540.0);
	float t = TIME * motion;
	float breath = sin(t * TAU / 3.4);
	float edge = smoothstep(0.24, 1.0, length(UV - 0.5)) * 0.35;
	float glow = (1.0 - smoothstep(0.0, 70.0 + 5.0 * breath, distance(p, stone))) * (0.25 + breath * 0.1);

	vec2 sun = p - vec2(242.0, 97.0);
	float cycle = sin(t * TAU / 13.0);
	float axis = sun.x - sun.y * (0.54 + 0.035 * cycle);
	float shafts = 1.0 - smoothstep(0.0, 12.0 + abs(sun.y) * 0.16, abs(axis));
	shafts += 0.56 * (1.0 - smoothstep(0.0, 21.0, abs(axis - sun.y * 0.38)));
	float rays = shafts * smoothstep(-12.0, 36.0, sun.y) * (1.0 - smoothstep(28.0, 245.0, length(sun)));
	rays *= (0.09 + cycle * 0.04) * motion;

	vec2 valley = (p - vec2(480.0, 305.0)) / vec2(330.0, 108.0);
	float drift = sin(valley.x * 8.0 - t * TAU / 19.0);
	valley.y += 0.22 * drift + 0.14 * sin(valley.x * 12.0 + t * 0.25);
	float mist = (1.0 - smoothstep(0.0, 1.0, length(valley))) * (0.047 + 0.025 * drift) * motion;

	float alpha = edge + glow + rays + mist;
	vec3 tint = vec3(0.029, 0.094, 0.074) * edge + vec3(1.0, 0.69, 0.24) * glow;
	tint += vec3(1.0, 0.89, 0.53) * rays + vec3(0.94, 1.0, 0.88) * mist;
	COLOR *= vec4(tint / max(alpha, 0.001), alpha);
}
