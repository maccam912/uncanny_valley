shader_type canvas_item;
// Full-screen costume slips: low-res drop, the true palette, chromatic tearing.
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
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 truec = mix(vec3(0.03, 0.008, 0.012), vec3(0.58, 0.03, 0.07), smoothstep(0.08, 0.85, l));
	c.rgb = mix(c.rgb, truec, true_palette);
	float d = distance(SCREEN_UV, vec2(0.5));
	c.rgb *= 1.0 - vignette * smoothstep(0.3, 0.75, d);
	COLOR = c;
}
