shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float phase : hint_range(0.0, 1.0);

// The decoder loses a restart marker. Groups of 8x8 blocks repeat the
// wrong DC colour until the next row is reconstructed.
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = floor(uv / SCREEN_PIXEL_SIZE / 8.0);
	float amp = smoothstep(0.02, 0.27, phase) * (1.0 - smoothstep(0.64, 1.0, phase));
	float row = floor(px.y / 3.0);
	float seed = fract(sin(row * 17.11) * 4375.54);
	float affected = step(0.42, seed) * step(0.80 - 0.56 * amp + 0.27 * seed, uv.x);
	vec2 copy = clamp(uv + vec2((seed - 0.3) * 0.34, -0.06) * affected, vec2(0.0), vec2(1.0));
	vec3 original = texture(screen_tex, uv).rgb;
	vec3 moved = texture(screen_tex, copy).rgb;
	vec3 dc = texture(screen_tex, floor(copy / (SCREEN_PIXEL_SIZE * 8.0)) * SCREEN_PIXEL_SIZE * 8.0).rgb;
	vec3 bad = mix(moved, dc.brg, 0.58);
	COLOR = vec4(mix(original, bad, affected * amp), 1.0);
}
