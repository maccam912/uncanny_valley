shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float phase : hint_range(0.0, 1.0) = 0.0;

// Across the curl the sheet follows half a cylinder, then extends back over
// the picture. Inverting that projection gives the print on its reverse.
float reverse_length(float outward, float radius) {
	if (outward < 0.0) {
		return PI * radius - outward / 0.88;
	}
	return radius * (PI - asin(clamp(outward / radius, 0.0, 1.0)));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = texture(screen_tex, uv).rgb;
	float lift = smoothstep(0.0, 0.45, phase) * (1.0 - smoothstep(0.53, 1.0, phase));
	vec2 aspect = vec2(1.0, SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y);
	// Distances inward from the lower-right corner, in units of screen width.
	vec2 paper = (1.0 - uv) * aspect;
	if (lift > 0.001 && max(paper.x, paper.y) < 0.42 * lift) {
		vec2 normal = vec2(0.8, 0.6);
		float crease = 0.208 * lift;
		float radius = 0.035 * lift;
		float outward = crease - dot(paper, normal);
		float aa = SCREEN_PIXEL_SIZE.x;
		float grain = fract(sin(dot(floor(paper * 640.0), vec2(15.13, 42.37))) * 4375.5);

		// The portion beyond the rounded edge exposes the matte release liner.
		float exposed = smoothstep(radius - aa, radius + aa, outward);
		vec3 liner = vec3(0.50, 0.43, 0.45) + (grain - 0.5) * 0.019;
		float emboss = abs(fract((paper.x * 0.4 + paper.y) * 91.0) - 0.5);
		liner += 0.013 * (1.0 - smoothstep(0.0, 0.19, emboss));
		if (outward > 0.0) {
			float turn = asin(clamp(outward / radius, 0.0, 1.0));
			vec2 print_pos = paper + normal * (outward - radius * turn);
			color = texture(screen_tex, 1.0 - print_pos / aspect).rgb;
			color *= 1.0 - 0.24 * sin(turn);
		}
		color = mix(color, liner, exposed);

		// Sample the flap silhouette slightly toward the light to cast its
		// contact shadow onto both the printed sheet and the exposed backing.
		vec2 shadow_pos = paper + vec2(0.010, 0.016) * lift;
		float shadow_out = crease - dot(shadow_pos, normal);
		shadow_pos += normal * (shadow_out - reverse_length(shadow_out, radius));
		float shadow_edge = min(min(shadow_pos.x, shadow_pos.y), radius - shadow_out);
		color *= 1.0 - 0.28 * smoothstep(-0.014 * lift, 0.003 * lift, shadow_edge);

		vec2 reverse_pos = paper + normal * (outward - reverse_length(outward, radius));
		float rim = min(min(reverse_pos.x, reverse_pos.y), radius - outward);
		vec3 ink = texture(screen_tex, 1.0 - reverse_pos / aspect).rgb;
		vec3 reverse = mix(vec3(0.88, 0.79, 0.75), ink, 0.41);
		float bend = clamp(outward / radius, 0.0, 1.0);
		reverse *= 1.0 - 0.26 * bend * bend;
		reverse += (grain - 0.5) * 0.022;
		reverse += 0.05 * (1.0 - smoothstep(0.0, 2.0 * aa, rim));
		color = mix(color, reverse, smoothstep(-aa, aa, rim));
	}
	COLOR = vec4(color, 1.0);
}
