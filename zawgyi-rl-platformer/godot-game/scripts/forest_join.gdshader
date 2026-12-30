shader_type canvas_item;

// Sprite regions retain source UVs. Blend the previous tile's tail into
// this tile's head, weighting transparent pixels by their coverage.
uniform float overlap_px = 181.0;
uniform bool foliage = false;
uniform float wind = 0.0;

vec3 sample_coords(vec2 px, vec2 pixel_size) {
	if (foliage) {
		// Detached leaves at the bottom of foliage-frame.png. Keep both vine tips.
		if (px.y > 390.0 && (px.x < 97.0 || (px.x > 1920.0 && px.x < 2062.0) || px.x > 2120.0)) {
			return vec3(0.0);
		}
		float reach = smoothstep(0.0, 350.0, px.y);
		float wave = sin(TIME * 1.47 + 46.0 * px.x * pixel_size.x);
		px.x -= wind * reach * (1.8 + 2.5 * wave);
	}
	return vec3(px * pixel_size, 1.0);
}

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec3 src = sample_coords(px, TEXTURE_PIXEL_SIZE);
	vec4 head = texture(TEXTURE, src.xy) * src.z;
	if (px.x < overlap_px) {
		vec2 other = px + vec2(1.0 / TEXTURE_PIXEL_SIZE.x - overlap_px, 0.0);
		src = sample_coords(other, TEXTURE_PIXEL_SIZE);
		vec4 tail = texture(TEXTURE, src.xy) * src.z;
		float weight = foliage ? smoothstep(32.0, 68.0, px.x) : smoothstep(0.26, 0.74, px.x / overlap_px);
		float a = mix(tail.a, head.a, weight);
		head = vec4(mix(tail.rgb * tail.a, head.rgb * head.a, weight) / max(a, 0.0001), a);
	}
	COLOR = head;
}
