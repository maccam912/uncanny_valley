shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D eye_plate : source_color, filter_linear, repeat_disable;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform vec2 contact = vec2(0.5);

float seam_x(float y, float center) {
	return center + (y - 0.52) * 0.095 + 0.020 * sin(10.0 * y + 0.7)
		+ 0.009 * sin(29.0 * y) + 0.002 * sin(107.0 * y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float height_in_widths = SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
	vec2 gaze = clamp(contact - vec2(0.5), vec2(-0.5), vec2(0.5));
	float center = 0.48 + gaze.x * 0.10;
	float eye_y = 0.48 + gaze.y * 0.10;
	float height = (uv.y - eye_y) * height_in_widths;
	float seam = seam_x(uv.y, center);
	float across = uv.x - seam;

	// The split travels out from one point. The middle stays open a beat longer.
	float travel = min(abs(height) * 0.27, 0.26);
	float opening = smoothstep(0.02 + travel, 0.41 + travel, phase)
		* (1.0 - smoothstep(0.70 - travel * 0.5, 0.99 - travel * 0.5, phase));
	float taper = smoothstep(0.025, 0.16, uv.y) * (1.0 - smoothstep(0.83, 0.975, uv.y));
	float bow = 1.0 / (1.0 + 10.0 * height * height);
	float gap = opening * taper * (0.009 + 0.145 * bow * bow);
	float edge = abs(across) - gap;
	float px = SCREEN_PIXEL_SIZE.x;

	// The two banks still carry the live score, tiles and lettering as they buckle.
	float bend = 1.0 - smoothstep(0.0, 0.19, max(edge, 0.0));
	vec2 printed_uv = uv - vec2(sign(across) * gap, -0.085 * gap) * bend;
	vec3 printed = texture(screen_tex, printed_uv).rgb;
	float rim = opening * taper;
	printed *= 1.0 - 0.45 * rim * (1.0 - smoothstep(0.0, 0.013, edge));
	float bevel = 1.0 - smoothstep(px, 3.0 * px, abs(edge - 0.0045));
	printed += vec3(0.39, 0.27, 0.21) * bevel * rim * (across < 0.0 ? 0.85 : 0.35);

	vec3 color = printed;
	if (gap > 0.0 && edge < px) {
		// Keep the metal eye socket fixed behind the glass. Only the soft center
		// shifts when its gaze finds the player's last move.
		vec2 eye_pos = vec2(uv.x - seam_x(eye_y, center), height);
		vec2 eye_uv = vec2(0.55, 0.47) + eye_pos * 1.19;
		float soft_center = 1.0 - smoothstep(0.09, 0.215, length(eye_uv - vec2(0.55, 0.47)));
		vec2 look = mix(vec2(-0.026, -0.010), gaze * 0.09, smoothstep(0.38, 0.61, phase));
		vec4 eye = texture(eye_plate, eye_uv - soft_center * look);
		// Rucked lining catches a little light behind the edges of the socket.
		float folds = 0.5 + 0.5 * sin(146.0 * across + 4.0 * sin(height * 12.0) + sin(height * 32.0));
		vec3 well = mix(vec3(0.046, 0.019, 0.030), vec3(0.155, 0.060, 0.068), folds * folds);
		vec3 inside = mix(well, eye.rgb * vec3(0.99, 0.94, 0.86), eye.a);
		float recess = smoothstep(0.0, 0.023, -edge);
		inside *= mix(0.28, 1.0, recess);
		// Two strands of the binding survive the tear, one above and one below the eye.
		float along = clamp(across / max(gap, px), -1.0, 1.0);
		float sag = (1.0 - along * along) * 0.018 * (1.0 - 0.6 * opening);
		float thread = height < 0.0 ? height + 0.30 - sag - 0.014 * along
			: height - 0.33 - sag + 0.009 * along;
		float twist = 0.83 + 0.17 * sin(1280.0 * across);
		vec3 cord = mix(vec3(0.51, 0.36, 0.26), vec3(0.16, 0.085, 0.075), smoothstep(-px, px, thread)) * twist;
		inside = mix(inside, cord, 1.0 - smoothstep(px, 1.8 * px, abs(thread)));
		color = mix(printed, inside, 1.0 - smoothstep(-px, px, edge));
	}
	COLOR = vec4(color, 1.0);
}
