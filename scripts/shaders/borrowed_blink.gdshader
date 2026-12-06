shader_type canvas_item;
render_mode unshaded;

// For a moment the player sees the board through an eye that can blink.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float phase : hint_range(0.0, 1.0);
uniform vec2 contact = vec2(0.5);

void fragment() {
	vec2 uv = SCREEN_UV;
	float closure = smoothstep(0.07, 0.45, phase) * (1.0 - smoothstep(0.48, 0.95, phase));
	vec3 scene = texture(screen_tex, uv).rgb;
	if (closure > 0.0) {
		// The heavy upper lid arrives first. The lower lid lifts to meet it
		// over the last match, leaving a little slit where the board is sharp.
		float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		float x = uv.x - 0.5;
		float bend = x * x * aspect;
		float meeting = mix(0.50, contact.y, 0.30) - 0.09 * x;
		float top = mix(-0.16, meeting - 0.026 + bend * 0.32, closure);
		float bottom = mix(1.16, meeting + 0.026 - bend * 0.32, closure * closure);
		float top_gap = uv.y - top;
		float bottom_gap = bottom - uv.y;
		float gap = min(top_gap, bottom_gap);
		float feather = max(2.0 * SCREEN_PIXEL_SIZE.y, 0.006);
		// A thin film of moisture lenses the last visible rows of tiles.
		float film = exp(-abs(gap) * 66.0) * closure;
		vec2 wet_uv = uv + vec2(x * 0.032, top_gap < bottom_gap ? 0.021 : -0.017) * film;
		scene = texture(screen_tex, wet_uv).rgb;
		scene *= 1.0 - 0.50 * film;

		float lid = 1.0 - smoothstep(-feather, feather, gap);
		float transmitted = exp(-max(-gap, 0.0) * 17.0);
		vec3 skin = mix(vec3(0.039, 0.016, 0.025), vec3(0.225, 0.073, 0.080), transmitted);
		// Lash shadows lean across the opening. Vary their spacing and
		// length along the curve so the fringe doesn't read as a grille.
		float above_rim = max(top_gap, 0.0);
		float root = uv.x + above_rim * (0.8 - 0.9 * x);
		float roots = 25.0 * root + 0.27 * sin(root * 42.0) + 0.19 * sin(root * 78.0);
		float length_y = aspect * (0.018 + 0.027 * fract(sin(floor(roots) * 5.3) * 437.51));
		float tip = smoothstep(0.0, length_y, above_rim);
		float lash = 1.0 - smoothstep(0.012, 0.19, abs(fract(roots) - 0.5) + tip * 0.16);
		scene = mix(scene, vec3(0.041, 0.018, 0.027), lash * (1.0 - tip) * closure * 0.85);
		scene = mix(scene, skin, lid);
		float tear_line = exp(-abs(bottom_gap + 0.002) * 480.0);
		scene += vec3(0.20, 0.12, 0.10) * tear_line * (0.45 + 0.55 * cos(x * 7.0)) * closure;
	}
	COLOR = vec4(scene, 1.0);
}
