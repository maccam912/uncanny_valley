extends MeshInstance2D
## Keep the landmarks along both banks at their painted scale. The open ground
## between them takes up the difference between the painting and atlas widths.
const BLEND := 160.0
const COLUMNS := 16


func setup(painting: Texture2D, extent: Vector2, blend_bottom: bool) -> void:
	texture = painting
	var painted_width := extent.y * painting.get_width() / painting.get_height()
	var rows := PackedFloat32Array([0.0, extent.y])
	if blend_bottom:
		rows.insert(1, extent.y - BLEND)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	for row in rows.size():
		for col in range(COLUMNS + 1):
			var x := float(col) / COLUMNS
			var u := (x * extent.x + (painted_width - extent.x) * smoothstep(0.19, 0.81, x)) / painted_width
			points.append(Vector2(x * extent.x, rows[row]))
			uvs.append(Vector2(u, rows[row] / extent.y))
			colors.append(Color(1, 1, 1, 0 if blend_bottom and row == rows.size() - 1 else 1))
			if row > 0 and col > 0:
				var i := points.size() - 1
				faces.append_array([i - COLUMNS - 2, i - COLUMNS - 1, i, i - COLUMNS - 2, i, i - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var ground := ArrayMesh.new()
	ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = ground
