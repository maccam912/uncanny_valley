extends MeshInstance2D
## Each painting has a different road. The centerline samples are percentages of
## image width, read from the top down at 1/40 of the painting's height.
const CENTERS := [
	[42, 55, 56, 57, 57, 47, 31, 20, 16, 18, 38, 49, 53, 52, 41, 24, 22, 20, 16, 32, 52, 67, 73, 78, 79, 73, 54, 52, 45, 41, 37, 35, 34, 36, 41, 43, 48, 50, 51, 51, 50],
	[57, 56, 52, 46, 44, 47, 57, 70, 79, 82, 81, 79, 64, 36, 23, 14, 13, 16, 30, 51, 68, 80, 82, 78, 73, 60, 46, 28, 19, 13, 18, 21, 28, 37, 43, 50, 53, 55, 56, 56, 56],
	[33, 31, 44, 50, 54, 56, 52, 40, 29, 27, 33, 44, 56, 64, 69, 70, 60, 42, 25, 20, 18, 20, 39, 51, 65, 71, 76, 77, 64, 49, 39, 34, 33, 34, 36, 41, 45, 46, 49, 54, 51],
	[60, 56, 51, 47, 46, 47, 56, 64, 67, 70, 68, 63, 46, 28, 18, 18, 19, 27, 48, 63, 74, 79, 82, 79, 77, 66, 51, 41, 40, 37, 35, 35, 40, 45, 50, 53, 56, 55, 55, 53, 46],
	[47, 52, 54, 56, 60, 59, 60, 43, 28, 22, 16, 14, 22, 37, 58, 74, 80, 82, 78, 66, 46, 29, 18, 16, 14, 19, 27, 42, 51, 58, 61, 66, 67, 66, 64, 59, 52, 49, 46, 44, 44],
	[52, 54, 53, 51, 46, 38, 37, 44, 59, 78, 81, 79, 66, 26, 17, 12, 15, 20, 40, 59, 69, 77, 82, 84, 83, 75, 53, 30, 30, 24, 24, 28, 33, 37, 43, 46, 48, 49, 50, 49, 50],
]
# Per-thousand heights in travel order. Space the stops on the bends as well as
# along the trail, so their tap regions stay clear across hairpin turns.
const STOPS := [
	[865, 725, 627, 520, 467, 420, 330, 238, 192, 80],
	[900, 788, 648, 600, 472, 425, 313, 267, 220, 80],
	[900, 772, 688, 600, 530, 483, 377, 330, 215, 80],
	[900, 780, 643, 588, 460, 408, 362, 263, 217, 80],
	[900, 768, 658, 597, 472, 425, 318, 268, 222, 80],
	[900, 783, 657, 610, 493, 447, 358, 312, 208, 140],
]
const OVERLAP := 0.035
# Crop at a north-facing stretch of road just below each skyline.
const HORIZON := [0.044, 0.061, 0.087, 0.067, 0.099, 0.0]


static func road_x(world: int, y: float) -> float:
	var centers: Array = CENTERS[world - 1]
	var sample := clampf(y, 0.0, 1.0) * (centers.size() - 1)
	var i := mini(int(sample), centers.size() - 2)
	return cubic_interpolate(centers[i], centers[i + 1], centers[maxi(0, i - 1)],
			centers[mini(i + 2, centers.size() - 1)], sample - i) * 0.01


static func painting_y(world: int, y: float) -> float:
	return lerpf(HORIZON[world - 1], 1.0, y)


static func joined_x(world: int, y: float) -> float:
	var source := road_x(world, painting_y(world, y))
	# Align the shared strip exactly. Ease the small offset at its edge back to
	# zero without flattening or displacing the following bend in the painting.
	if world < CENTERS.size() and y < 0.22:
		if y <= OVERLAP:
			return 0.5
		var edge := road_x(world, painting_y(world, OVERLAP))
		return source + (0.5 - edge) * (1.0 - smoothstep(OVERLAP, 0.22, y))
	if world > 1 and y > 0.80:
		if y >= 1.0 - OVERLAP:
			return 0.5
		var edge := road_x(world, painting_y(world, 1.0 - OVERLAP))
		return source + (0.5 - edge) * smoothstep(0.80, 1.0 - OVERLAP, y)
	return source


static func stop_y(n: int) -> float:
	return STOPS[(n - 1) / 10][(n - 1) % 10] * 0.001


func setup(world: int, area: Vector2, painting: Texture2D, campaign: bool) -> void:
	texture = painting
	# A strip on either side of the centerline lets the road meet its neighbour
	# without moving the outside edges of the illustration. Fade the foreground
	# of the next world over the horizon of the previous one.
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	const ROWS := 80
	for row in range(ROWS + 1):
		var y := float(row) / ROWS
		var v := painting_y(world, y) if campaign else y
		var source := road_x(world, v)
		var target := joined_x(world, y) if campaign else source
		var alpha := 1.0
		if campaign and world > 1:
			alpha -= smoothstep(1.0 - OVERLAP, 1.0, y)
		for x in [0.0, target, 1.0]:
			vertices.append(Vector2(x, y) * area)
			colors.append(Color(1, 1, 1, alpha))
		for u in [0.0, source, 1.0]:
			uvs.append(Vector2(u, v))
		if row == ROWS:
			continue
		for col in 2:
			var i := row * 3 + col
			indices.append_array(PackedInt32Array([i, i + 1, i + 3, i + 1, i + 4, i + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain := ArrayMesh.new()
	terrain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = terrain
