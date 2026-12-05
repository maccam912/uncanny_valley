shader_type canvas_item;
// Missing texture: the magenta-and-black checkerboard every engine falls back to.
uniform float cells = 4.0;
uniform float amount = 1.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 g = floor(UV * cells);
	float k = mod(g.x + g.y, 2.0);
	vec3 checker = mix(vec3(1.0, 0.0, 1.0), vec3(0.0), k);
	COLOR = vec4(mix(base.rgb, checker, amount), base.a > 0.05 ? 1.0 * mix(base.a, 1.0, amount) : base.a * (1.0 - amount) + amount);
}
