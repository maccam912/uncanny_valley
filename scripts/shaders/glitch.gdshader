shader_type canvas_item;
// Scanline displacement, reduced precision, and a misaddressed colour table.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float block = 1.0;
uniform float aberration = 0.0;
uniform float true_palette = 0.0;
uniform float jitter = 0.0;
uniform float time_seed = 0.0;
uniform float vignette = 0.0;
uniform vec2 screen_size = vec2(720.0, 1280.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	if (jitter > 0.0) {
		float row = floor(uv.y * 80.0);
		float n = fract(sin(row * 12.9898 + time_seed * 7.13) * 43758.5453);
		if (n > 0.82) {
			uv.x += (n - 0.82) * jitter * (fract(n * 91.7) > 0.5 ? 1.0 : -1.0);
		}
	}
	if (block > 1.0) {
		vec2 px = screen_size / block;
		uv = (floor(uv * px) + 0.5) / px;
	}
	vec2 off = vec2(aberration / screen_size.x, 0.0);
	vec4 c = vec4(texture(screen_tex, uv + off).r, texture(screen_tex, uv).g, texture(screen_tex, uv - off).b, 1.0);
	vec3 bytes = floor(c.rgb * 255.0 + 0.5);
	vec3 mask = vec3(32.0, 64.0, 32.0);
	vec3 flipped = (bytes + mask * (1.0 - 2.0 * mod(floor(bytes / mask), 2.0))) / 255.0;
	c.rgb = mix(c.rgb, flipped.gbr, true_palette);
	float d = distance(SCREEN_UV, vec2(0.5));
	c.rgb *= 1.0 - vignette * smoothstep(0.3, 0.75, d);
	COLOR = c;
}
