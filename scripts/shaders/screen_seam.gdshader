shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float phase : hint_range(0.0, 1.0);
uniform vec2 contact = vec2(0.5);

// A high colour bit goes low in runs of adjacent macroblocks. A second
// address fault fetches the blue plane from another part of the picture.
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 block = floor(uv / (SCREEN_PIXEL_SIZE * 16.0));
	float amp = smoothstep(0.01, 0.28, phase) * (1.0 - smoothstep(0.63, 0.99, phase));
	vec2 group = vec2(floor(block.x / 5.0), block.y);
	float seed = fract(sin(dot(group, vec2(17.07, 41.3))) * 4375.54);
	float active = step(seed + distance(contact, uv) * 0.24, amp * 0.86);
	vec3 c = texture(screen_tex, uv).rgb;
	vec3 swap = texture(screen_tex, clamp(uv + vec2((seed - 0.43) * 0.58, -0.09), vec2(0.0), vec2(1.0))).rgb;
	// Flip bit six independently for each colour in the normalized sample.
	vec3 bytes = floor(vec3(c.r, swap.g, swap.b) * 255.0);
	vec3 flip = (bytes + 64.0 * (1.0 - 2.0 * mod(floor(bytes / 64.0), 2.0))) / 255.0;
	COLOR = vec4(mix(c, flip, active * amp), 1.0);
}
