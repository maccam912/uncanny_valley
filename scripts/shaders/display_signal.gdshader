shader_type canvas_item;
render_mode unshaded;

uniform sampler2D framebuffer : hint_screen_texture, repeat_disable, filter_nearest;
uniform float damage : hint_range(0.0, 1.0);
uniform float early_fault = 0.0;
uniform float mix_back = 0.0;
uniform float page_seed = 0.0;
uniform float scan_time = 0.0;

float hash(float k) {
	return fract(sin(k * 37.71 + page_seed * 11.37) * 4375.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Heights are fractions of the final composite. Lettering, stars, and
	// sprite art share the very same damaged scanlines at every resolution.
	float row = floor(uv.y * 61.0);
	float lane = floor(uv.y * 19.0);
	float noise = hash(lane + 7.0);
	float err = damage * damage;
	float wandering = sin(scan_time * 0.83 + lane * 3.1);
	float live_row = smoothstep(0.10, 0.27, abs(sin(uv.y * 3.1 - scan_time * 0.42)));
	float slip = (hash(row) - 0.5) * 0.09 + (noise - 0.45) * 0.39;
	vec2 source = uv;
	source.x = fract(source.x + slip * err * live_row + wandering * err * 0.016);
	// A stale stride repeats some lines and takes other strips from a
	// neighboring field. Horizontal runs can begin halfway across a row.
	float stuck = smoothstep(0.78 - 0.40 * damage, 0.86 - 0.40 * damage, noise) * err;
	float block = floor(uv.y * 28.0);
	source.y += stuck * (hash(block + 91.0) - 0.5) * 0.13;
	source.y = mix(source.y, floor(source.y * 48.0) / 48.0 + 0.006, stuck * 0.89);
	float bad_run = smoothstep(hash(lane + 104.0) * 0.96, hash(lane + 104.0) * 0.96 + 0.01, uv.x)
		* smoothstep(0.16, 0.82, hash(row + 51.0));
	vec2 resolution = vec2(410.0, 650.0) / (1.0 + 5.0 * err);
	vec2 held = (floor(source * resolution) + 0.5) / resolution;
	source = mix(source, held, bad_run * damage);
	if (early_fault > 0.0 && page_seed == 7.0) {
		// Copy stayed asserted on the display bus. Repeat part of the actual
		// board across every layer until the write line is released.
		vec2 repeated = vec2(fract(source.x * 3.0), 0.32 + mod(source.y, 0.14));
		source = mix(source, repeated, early_fault);
	}
	source = clamp(source, vec2(0.0), vec2(1.0));
	vec3 rgb = texture(framebuffer, source).rgb;
	float chroma_dx = (0.003 + 0.034 * hash(lane + 18.0)) * damage;
	vec3 shifted = vec3(texture(framebuffer, clamp(source + vec2(chroma_dx, 0.0), vec2(0.0), vec2(1.0))).r,
			rgb.g, texture(framebuffer, clamp(source - vec2(chroma_dx * 0.83, 0.0), vec2(0.0), vec2(1.0))).b);
	rgb = mix(rgb, shifted, damage * (0.70 + 0.30 * bad_run));
	vec3 bytes = floor(rgb * 255.0 + 0.5);
	vec3 bits = vec3(64.0, 32.0, 128.0);
	vec3 bad_color = (bytes + bits * (1.0 - 2.0 * mod(floor(bytes / bits), 2.0))) / 255.0;
	rgb = mix(rgb, bad_color, bad_run * err * 0.84);
	// A voltage-starved output holds dark bands; no bright strobe is required.
	float brownout = smoothstep(0.79 - 0.18 * damage, 0.98, hash(block + 5.0));
	rgb *= 1.0 - err * (0.68 * brownout + 0.16 * bad_run);
	if (early_fault > 0.0 && page_seed == 4.0) {
		float residual = 0.18 * (1.0 - smoothstep(0.0, 0.06, abs(uv.y - 0.48)));
		rgb *= 1.0 - early_fault * (0.93 - residual);
	}
	vec3 clean = texture(framebuffer, uv).rgb;
	COLOR = vec4(mix(rgb, clean, mix_back), 1.0);
}
