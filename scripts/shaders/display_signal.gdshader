shader_type canvas_item;
render_mode unshaded;

uniform sampler2D framebuffer : hint_screen_texture, repeat_disable, filter_nearest;
uniform float damage : hint_range(0.0, 1.0);
uniform float early_fault = 0.0;
uniform float opacity = 1.0;
uniform float page_seed = 0.0;

// Each active fault owns a rectangle in screen UVs. Motion holds its offset,
// paste count (or column fill), and the operation from DisplaySignal.Fault.
const int MAX_FAULTS = 6;
uniform int fault_count;
uniform vec4 regions[MAX_FAULTS];
uniform vec4 motions[MAX_FAULTS];

bool inside_rect(vec2 point, vec2 size) {
	return all(greaterThanEqual(point, vec2(0.0))) && all(lessThan(point, size));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 src = uv;
	float loss = 0.0;
	bool chroma_only = false;
	float color_error = 0.0;
	for (int i = 0; i < MAX_FAULTS; i++) {
		if (i >= fault_count) { break; }
		vec4 box = regions[i];
		vec2 local = uv - box.xy;
		vec4 motion = motions[i];
		int kind = int(motion.w);
		if (kind == 3) {
			// One vector is reused across successive predictions. Every new
			// destination inherits the same patch, including its fine detail.
			for (int copy = 8; copy >= 1; copy--) {
				if (float(copy) <= motion.z) {
					vec2 offset = float(copy) * motion.xy;
					if (inside_rect(local - offset, box.zw)) {
						src = uv - offset;
						loss = 0.0;
						chroma_only = false;
						color_error = 0.16;
						break;
					}
				}
			}
		} else if (inside_rect(local, box.zw)) {
			loss = 0.0;
			chroma_only = kind == 4;
			if (kind == 0) {
				src = vec2(fract(uv.x + motion.x), uv.y);
				color_error = 0.05;
			} else if (kind == 1) {
				// Below the last good sample the column either repeats a few
				// surviving pixels or drops nearly to black.
				src = vec2(uv.x, box.y - mod(local.y, motion.y));
				loss = motion.z;
				color_error = 0.25;
			} else {
				src = uv + motion.xy;
				color_error = motion.z;
			}
		}
	}
	if (early_fault > 0.0 && page_seed == 7.0) {
		src = mix(src, vec2(fract(uv.x * 3.0), 0.32 + mod(uv.y, 0.14)), early_fault);
	}
	vec3 decoded = texture(framebuffer, src).rgb;
	vec3 clean = texture(framebuffer, uv).rgb;
	if (chroma_only) {
		// Correct luminance with color predicted from a different region.
		vec3 weights = vec3(0.299, 0.587, 0.114);
		decoded = clamp(decoded + dot(clean - decoded, weights), 0.0, 1.0);
		color_error = 0.0;
	}
	vec3 bytes = floor(decoded * 255.0 + 0.5);
	vec3 bits = vec3(64.0, 32.0, 128.0);
	vec3 flipped = (bytes + bits * (1.0 - 2.0 * mod(floor(bytes / bits), 2.0))) / 255.0;
	decoded = mix(decoded, flipped, damage * color_error) * (1.0 - loss);
	if (early_fault > 0.0 && page_seed == 4.0) {
		decoded *= 1.0 - early_fault * 0.94;
	}
	COLOR = vec4(mix(clean, decoded, opacity), 1.0);
}
