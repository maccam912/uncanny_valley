shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float phase : hint_range(0.0, 1.0);
uniform vec2 contact = vec2(0.5);

// A scan-out voltage sag latches one row into the rows that follow it.
void fragment() {
	vec2 uv = SCREEN_UV;
	float sag = smoothstep(0.02, 0.28, phase) * (1.0 - smoothstep(0.56, 1.0, phase));
	float origin = clamp(contact.y - 0.12, 0.16, 0.65);
	float region = step(origin, uv.y) * (1.0 - step(origin + 0.42 * sag, uv.y));
	vec2 held = vec2(uv.x, origin + mod(uv.y - origin, 8.0 * SCREEN_PIXEL_SIZE.y));
	vec3 src = texture(screen_tex, mix(uv, held, region)).rgb;
	float dc = floor(uv.y / (SCREEN_PIXEL_SIZE.y * 4.0));
	src.g *= 1.0 - region * (0.24 + 0.14 * mod(dc, 2.0));
	COLOR = vec4(src * (1.0 - 0.16 * sag), 1.0);
}
