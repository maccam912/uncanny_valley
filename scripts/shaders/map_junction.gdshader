shader_type canvas_item;

// The painted side trail meets each main road at its original left edge.
void fragment() {
	COLOR.a *= smoothstep(0.06, 0.19, UV.x);
}
