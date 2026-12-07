shader_type canvas_item;

// A faulty copy of the atlas. Only ink on the affected pieces is sampled.
uniform int fault = 0;
uniform float lost_bits = 0.0;
uniform float eye_copy = 0.0;
uniform sampler2D copy_tile : source_color;
uniform float ink : hint_range(0.0, 1.0) = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV;
	vec4 good = texture(TEXTURE, uv);
	vec4 bad = good;
	float strip = step(0.23, uv.y) * step(uv.y, 0.69);
	if (fault == 0) {
		// One address bit swaps the two halves of a printed symbol.
		uv.x = mix(uv.x, fract(uv.x + 0.5), strip);
		bad = texture(TEXTURE, uv);
	} else if (fault == 1) {
		float check = mod(floor(uv.x * 6.0) + floor(uv.y * 6.0), 2.0);
		bad.rgb = mix(vec3(0.21, 0.045, 0.22), vec3(0.93, 0.44, 0.68), check);
	} else if (fault == 2) {
		uv.y = fract(uv.y * 2.0);
		bad = texture(TEXTURE, uv);
	} else if (fault == 3) {
		bad = texture(TEXTURE, (floor(uv * 8.0) + 0.5) / 8.0);
		bad.rgb = floor(bad.rgb * 5.0 + 0.5) / 5.0;
	} else if (fault == 4) {
		vec4 stamp = texture(TEXTURE, clamp(uv + vec2(0.15, 0.09), vec2(0.0), vec2(1.0)));
		bad = mix(vec4(0.12, 0.03, 0.11, stamp.a), good, good.a * 0.72);
	} else if (fault == 5) {
		float shift = (step(0.5, fract(uv.y * 3.0)) - 0.5) * 0.44;
		bad = texture(TEXTURE, vec2(fract(uv.x + shift), uv.y));
	} else {
		bad = texture(TEXTURE, vec2(uv.x, 1.0 - uv.y));
	}
	if (eye_copy > 0.5) {
		bad = texture(copy_tile, UV);
	}
	// A narrow chroma range and quantized macroblocks accumulate with the
	// address fault. No strobe or wall-clock noise is used.
	vec2 block = (floor(UV * 12.0) + 0.5) / 12.0;
	vec3 coarse = texture(TEXTURE, block).rgb;
	bad.rgb = mix(bad.rgb, floor(mix(bad.rgb, coarse, 0.35) * 4.0 + 0.5) / 4.0, lost_bits);
	COLOR = mix(good, bad, ink) * tint;
}
