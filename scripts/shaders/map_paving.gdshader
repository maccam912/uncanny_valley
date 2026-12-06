shader_type canvas_item;
render_mode unshaded;

uniform sampler2D flagstones : source_color, repeat_enable, filter_linear_mipmap;
uniform float road_width;
uniform vec2 side_entrance = vec2(-10000.0);
varying vec2 atlas_position;

void vertex() {
	atlas_position = VERTEX;
}

void fragment() {
	// The stone size is measured along and across the road in atlas pixels.
	vec2 road = vec2(UV.x * road_width, UV.y);
	float edge = min(UV.x, 1.0 - UV.x) * road_width;
	vec3 stone = texture(flagstones, road / 122.0).rgb;
	float light = dot(stone, vec3(0.299, 0.587, 0.114));
	vec3 face = mix(vec3(light), stone, 0.55) * COLOR.rgb * 1.38;

	// Smaller stones frame both sides. Leave a break where the door path joins.
	float rim = smoothstep(35.0, 50.0, distance(atlas_position, side_entrance));
	float kerb = (1.0 - smoothstep(6.5, 8.0, edge)) * rim;
	float joint = smoothstep(0.5, 2.0, abs(mod(UV.y + 12.0, 24.0) - 12.0));
	vec3 border = face * (0.68 + 0.26 * joint);
	float bevel = smoothstep(0.5, 2.0, edge) * (1.0 - smoothstep(2.0, 4.0, edge));
	border += vec3(0.075, 0.065, 0.05) * bevel;
	COLOR.rgb = mix(face, border, kerb);
	COLOR.rgb *= 1.0 - 0.25 * rim * (1.0 - smoothstep(0.4, 1.7, abs(edge - 7.0)));
	COLOR.a *= smoothstep(0.0, 1.0, edge);
}
