shader_type canvas_item;

// Coordinates on the original sheets at half resolution, independent of import scale.
instance uniform float bolt_flash = 0.0;
instance uniform float fade = 1.0;
instance uniform vec4 eyes;
instance uniform vec4 energy; // strength, pulse, source units per world pixel, naga
instance uniform float contact = 0.0;

void fragment() {
	vec2 p = UV * vec2(746.5, 320.0);
	float unit = energy.z;
	float d = min(distance(p, eyes.xy), distance(p, eyes.zw)) / unit;
	float heat = energy.x + contact;
	float head = 1.0 - smoothstep(4.0, 19.0, d);
	vec2 delta = vec2(1.65 * unit) / vec2(746.5, 320.0);
	float edge = max(max(texture(TEXTURE, UV + vec2(delta.x, 0.0)).a,
		texture(TEXTURE, UV - vec2(delta.x, 0.0)).a),
		max(texture(TEXTURE, UV + vec2(0.0, delta.y)).a,
		texture(TEXTURE, UV - vec2(0.0, delta.y)).a));
	float pulse = energy.y + contact;
	vec3 rim = mix(vec3(0.15, 0.025, 0.24), vec3(0.85, 0.045, 0.15),
		clamp(0.16 * heat + pulse * (0.45 + head * 0.4), 0.0, 1.0));
	vec3 body = mix(COLOR.rgb, vec3(0.87, 0.055, 0.09),
		energy.w * head * smoothstep(0.1, 0.5, COLOR.r - COLOR.b) * (0.25 + pulse * 0.32));
	vec3 fire = mix(vec3(0.94, 0.035, 0.02), vec3(1.0, 0.77, 0.22),
		(0.55 + 0.38 * heat) * (1.0 - smoothstep(0.3, 1.45, d)));
	body = mix(body, fire, 1.0 - smoothstep(1.05, 2.45 + heat * 0.45, d));
	COLOR.rgb = mix(rim, body, COLOR.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.86, 1.0, 0.8), bolt_flash);
	COLOR.a = max(COLOR.a, fade * edge * min(0.94, 0.52 + heat * 0.35));
}
