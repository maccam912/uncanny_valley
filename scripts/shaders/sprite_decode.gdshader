shader_type canvas_item;
render_mode unshaded;

// A bad restart marker shifts the remaining blocks on the same scanline.
// The faults stay put between frames so the underlying illustration reads.
uniform float damage : hint_range(0.0, 1.0);
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
float hash21(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 4375.5453);
}
void fragment() {
	vec2 cell = floor(UV * vec2(32.0, 48.0));
	float row = hash21(vec2(0.0, cell.y));
	float bad_run = step(1.0 - 0.49 * damage, row)
		* step(hash21(vec2(6.0, cell.y)) * 26.0, cell.x);
	float dc = hash21(vec2(floor(cell.x * 0.25), cell.y));
	vec2 src = UV + bad_run * vec2((dc - 0.5) * 0.30, (row - 0.7) * 0.33) * damage;
	vec4 base = texture(TEXTURE, clamp(src, vec2(0.0), vec2(1.0)));
	vec3 chroma = floor(base.brg * 5.0 + 0.5) / 5.0;
	base.rgb = mix(base.rgb, chroma, bad_run * (0.34 + 0.64 * damage));
	COLOR = base * tint;
}
