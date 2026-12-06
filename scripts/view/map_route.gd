extends RefCounted
## The track is laid out in map pixels. Stops, both kerbs, and the fork all use
## the same baked curves, independently of the artwork behind them.
const ROAD_WIDTH := 90.0
const HEIGHT := 1540.0
const PAVING := preload("res://scripts/shaders/map_paving.gdshader")
# Horizontal positions at equal heights, in travel order from south to north.
const BENDS := [
	[360, 503, 444, 221, 196, 420, 523, 375, 360],
	[360, 217, 191, 407, 535, 385, 193, 258, 360],
	[360, 466, 531, 428, 209, 239, 464, 485, 360],
	[360, 217, 265, 496, 515, 306, 189, 292, 360],
	[360, 500, 466, 256, 181, 352, 525, 459, 360],
	[360, 237, 189, 392, 536, 421, 223, 268, 360],
]
const STONE := [Color("#dfad83"), Color("#bbaba1"), Color("#cf968c"),
		Color("#ae9aae"), Color("#ae807a"), Color("#9a7e78")]


static func chapter(world: int, north_y: float) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	var bends: Array = BENDS[world - 1]
	var step := HEIGHT / (bends.size() - 1)
	for i in bends.size():
		var dx := 0.0
		if i > 0 and i < bends.size() - 1:
			dx = (bends[i + 1] - bends[i - 1]) * 0.5
		var handle := Vector2(dx, -step) / 3.0
		curve.add_point(Vector2(bends[i], north_y + HEIGHT - step * i), -handle, handle)
	return curve


static func paved(curve: Curve2D, start: float, finish: float, phase: float,
		south: Color, north: Color) -> MeshInstance2D:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var length := curve.get_baked_length()
	var count := ceili((finish - start) / 7.0)
	for i in range(count + 1):
		var d := lerpf(start, finish, float(i) / count)
		var center := curve.sample_baked(d, true)
		var direction := curve.sample_baked_with_rotation(d, true).x
		var across := Vector2(-direction.y, direction.x) * ROAD_WIDTH * 0.5
		vertices.append(center - across)
		vertices.append(center + across)
		uvs.append(Vector2(0, phase + d))
		uvs.append(Vector2(1, phase + d))
		var tint := south.lerp(north, smoothstep(0.0, length, d))
		colors.append(tint)
		colors.append(tint)
		if i < count:
			var row := 2 * i
			indices.append_array([row, row + 1, row + 2, row + 1, row + 3, row + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ribbon := MeshInstance2D.new()
	ribbon.mesh = surface
	var paving := ShaderMaterial.new()
	paving.shader = PAVING
	paving.set_shader_parameter("flagstones", preload("res://assets/environments/atlas/paving.webp"))
	paving.set_shader_parameter("road_width", ROAD_WIDTH)
	ribbon.material = paving
	return ribbon
