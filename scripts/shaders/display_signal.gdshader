shader_type canvas_item;
render_mode unshaded;

uniform sampler2D framebuffer : hint_screen_texture, repeat_disable, filter_nearest;
uniform float damage : hint_range(0.0, 1.0);
uniform float early_fault = 0.0;
uniform float opacity = 1.0;
uniform float page_seed = 0.0;
uniform float packet_index = 0.0;

float hash(vec2 address) {
	return fract(sin(dot(address, vec2(27.17, 71.63)) + page_seed * 3.73) * 4375.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Square macroblocks keep their boundaries on portrait and wide viewports.
	vec2 grid = 28.0 * SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(uv * grid);
	vec2 group = floor(cell / vec2(4.0, 2.0));
	vec2 key = group + vec2(packet_index * 3.0, packet_index);
	float bad = step(0.95 - damage * 0.53, hash(key));
	// One missing packet leaves a contiguous run of bad blocks. Each new
	// packet changes the addresses in a single cut, even in moving scenes.
	float band = floor(cell.y / 2.0);
	float run_start = floor(hash(vec2(band, packet_index)) * 18.0);
	float run = step(0.88 - damage * 0.24, hash(vec2(packet_index + 24.0, band)))
		* step(run_start, cell.x) * step(cell.x, run_start + 3.0 + 14.0 * damage);
	bad = max(bad, run);

	vec2 offset = floor((vec2(hash(key + 11.0), hash(key + 73.0)) - 0.5) * (4.0 + 12.0 * damage));
	vec2 src = (cell + fract(uv * grid) + offset * bad) / grid;
	if (early_fault > 0.0 && page_seed == 7.0) {
		src = mix(src, vec2(fract(uv.x * 3.0), 0.32 + mod(uv.y, 0.14)), early_fault);
	}
	vec3 decoded = texture(framebuffer, src).rgb;
	// Mispredicted luma retains detail from the wrong tile. Chroma is
	// reconstructed from one coarse sample shared by its neighbors.
	vec2 chroma_uv = (floor(src * grid * 0.5) * 2.0 + 1.0) / grid;
	vec3 chroma = texture(framebuffer, chroma_uv).rgb;
	vec3 weights = vec3(0.299, 0.587, 0.114);
	vec3 smeared = vec3(dot(decoded, weights)) + chroma - dot(chroma, weights);
	decoded = mix(decoded, smeared, bad * 0.8);
	vec3 bytes = floor(clamp(decoded, 0.0, 1.0) * 255.0 + 0.5);
	vec3 bits = vec3(64.0, 32.0, 128.0);
	vec3 flipped = (bytes + bits * (1.0 - 2.0 * mod(floor(bytes / bits), 2.0))) / 255.0;
	decoded = mix(decoded, flipped, bad * step(0.48, hash(key + 39.0)) * damage);
	if (early_fault > 0.0 && page_seed == 4.0) {
		decoded *= 1.0 - early_fault * (0.94 - 0.18 * hash(group));
	}
	COLOR = vec4(mix(texture(framebuffer, uv).rgb, decoded, opacity), 1.0);
}
