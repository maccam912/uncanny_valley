extends "res://tests/test_base.gd"
## Measure the rendered strip, its joins and its markers in atlas coordinates.
## Exercise the actual scroll and tap regions in portrait viewports.

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 1600)
	root.add_child(viewport)
	var app = load("res://main.tscn").instantiate()
	viewport.add_child(app)
	var save = root.get_node("Save")
	save.data = save.defaults()
	save.data.unlocked = Levels.COUNT
	save.data.cleared = range(1, Levels.COUNT)
	save.data.letters = "OPEN"
	save.data.terms_updated_accepted = true
	save.data.notify_asked = true
	save.mark_beat("door_appears")
	save.mark_beat("pact_pass_offer")
	app.go("map", {}, false)
	await process_frame
	for dimensions in [Vector2i(720, 1600), Vector2i(720, 1280), Vector2i(800, 1400)]:
		viewport.size = dimensions
		await process_frame
		var map = app.screen
		var window: Rect2 = map.map_window.get_global_rect()
		check(viewport.get_visible_rect().encloses(window), "the live scroll window fits after resizing")
		check(map.nodes.size() == Levels.COUNT, "all campaign stops exist")
		_check_road(map, 6)
		var closest := INF
		var longest_step := 0.0
		for a in map.nodes:
			for b in map.nodes:
				if b.n <= a.n:
					continue
				var distance: float = a.pos.distance_to(b.pos)
				closest = minf(closest, distance)
				if b.n == a.n + 1:
					longest_step = maxf(longest_step, distance)
		check(closest >= map.NODE_TAP_RADIUS * 2.0, "every pair of tap regions clears")
		check(longest_step <= 270.0, "no long jump between consecutive stages")
		print("%s portrait map: closest stops %.0f, longest step %.0f" % [dimensions, closest, longest_step])
		check(not window.intersects(map.seal_label.get_global_rect()), "seal counter clears the map")
		for button in map.find_children("*", "BaseButton", true, false):
			check(not window.intersects(button.get_global_rect()), "fixed controls clear the map")
		# Scroll through the actual GUI input layer all the way to both ends.
		for n in [1, Levels.COUNT]:
			for tick in 120:
				_mouse(viewport, window.get_center(), MOUSE_BUTTON_WHEEL_DOWN if n == 1 else MOUSE_BUTTON_WHEEL_UP, true)
			var button_center: Vector2 = map.content.get_global_transform() * map._node_pos(n)
			var radius: Vector2 = map.content.get_global_transform().get_scale() * float(map.NODE_TAP_RADIUS)
			check(window.encloses(Rect2(button_center - radius, radius * 2.0)), "level %d fits at scroll limit" % n)
			if n == Levels.COUNT:
				var mascot: Control = map.avatar.get_node("Sprite")
				var figure := mascot.get_global_transform() * Rect2(Vector2.ZERO, mascot.size)
				check(window.encloses(figure), "the travelling mascot fits above the final stop")
			_mouse(viewport, button_center, MOUSE_BUTTON_LEFT, true)
			_mouse(viewport, button_center, MOUSE_BUTTON_LEFT, false)
			var card = app.popup_root.get_child(0) if app.has_popup() else null
			check(card != null and card.get("n") == n, "level %d opens from its marker" % n)
			if card:
				card.close()
				for i in 20:
					await process_frame
		map._scroll_to_y(map.door_rect.get_center().y, false)
		var door: Rect2 = map.content.get_global_transform() * map.door_rect
		check(window.encloses(door), "the full 23½ branch door fits")
		var before: int = app.toast_root.get_child_count()
		_mouse(viewport, door.get_center(), MOUSE_BUTTON_LEFT, true)
		_mouse(viewport, door.get_center(), MOUSE_BUTTON_LEFT, false)
		check(app.toast_root.get_child_count() > before, "the locked door responds to a tap")
		await process_frame
		await process_frame
	save.data = save.defaults()
	app.go("map", {}, false)
	await process_frame
	check(app.screen.nodes.size() == 10, "the first world opens with the next chapter locked")
	_check_road(app.screen, 2)
	# A single chapter can be shorter than the space available on a tall
	# phone. A panel stretched vertically would distort every bend in its road.
	save.data.ending = "out"
	save.data.postgame_round = 24
	viewport.size = Vector2i(720, 2100)
	await process_frame
	app.go("map", {}, false)
	await process_frame
	var postgame = app.screen
	check(postgame.nodes.size() == 10 and postgame._find_node(21) != null, "postgame uses its own ten numbered stops")
	_check_road(postgame, 1)
	var post_window: Rect2 = postgame.map_window.get_global_rect()
	for n in [21, 30]:
		postgame._scroll_to_node(n, false)
		var marker := Rect2(postgame._node_pos(n) - Vector2.ONE * postgame.NODE_TAP_RADIUS, Vector2.ONE * postgame.NODE_TAP_RADIUS * 2.0)
		check(post_window.encloses(postgame.content.get_global_transform() * marker), "postgame stop %d fits at its scroll limit" % n)
	viewport.queue_free()
	await process_frame
	root.get_node("Sfx").shutdown()


func _check_road(map, expected_worlds: int) -> void:
	var scale_on_screen: Vector2 = map.content.get_global_transform().get_scale()
	check(is_equal_approx(scale_on_screen.x, scale_on_screen.y), "the atlas keeps the same scale on both axes")
	check(map.routes.size() == expected_worlds and map.road_sections.size() == expected_worlds, "each visible world has a curve and a rendered road")
	var prev_left := PackedVector2Array()
	var prev_right := PackedVector2Array()
	var prev_phase := 0.0
	for i in expected_worlds:
		var w := i + 1
		var curve: Curve2D = map.routes[i]
		var section: MeshInstance2D = map.road_sections[i]
		var arrays: Array = section.mesh.surface_get_arrays(0)
		var verts = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		check(verts.size() >= 6 and verts.size() % 2 == 0 and uv.size() == verts.size(), "world %d has pairs of road edges" % w)
		if verts.size() < 6 or verts.size() % 2 != 0 or uv.size() != verts.size():
			return
		var local: Transform2D = map.content.get_global_transform().affine_inverse() * section.get_global_transform()
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var centers := PackedVector2Array()
		var full_texture_width := true
		for k in range(0, verts.size(), 2):
			left.append(local * Vector2(verts[k].x, verts[k].y))
			right.append(local * Vector2(verts[k + 1].x, verts[k + 1].y))
			centers.append((left[-1] + right[-1]) * 0.5)
			full_texture_width = full_texture_width and is_zero_approx(uv[k].x) and is_equal_approx(uv[k + 1].x, 1.0)
		check(full_texture_width, "world %d uses the whole road texture at every cross-section" % w)
		var length := curve.get_baked_length()
		var start := curve.sample_baked(0.05 * length if w == 1 else 0.0, true)
		var finish := curve.sample_baked(0.95 * length if w == 6 or map.ending != "" else length, true)
		var reversed := centers[-1].distance_to(start) < centers[0].distance_to(start)
		if reversed:
			left.reverse()
			right.reverse()
			centers.reverse()
		check(centers[0].distance_to(start) < 0.5 and centers[-1].distance_to(finish) < 0.5, "world %d draws the road between its stops or world joins" % w)
		var min_width := INF
		var max_width := 0.0
		var worst_skew := 0.0
		var max_drift := 0.0
		for k in centers.size():
			var along := centers[maxi(0, k - 1)].direction_to(centers[mini(k + 1, centers.size() - 1)])
			var across := right[k] - left[k]
			var width := absf(along.cross(across))
			min_width = minf(min_width, width)
			max_width = maxf(max_width, width)
			worst_skew = maxf(worst_skew, absf(along.dot(across.normalized())))
			max_drift = maxf(max_drift, centers[k].distance_to(curve.get_closest_point(centers[k])))
		check(absf(min_width - map.Route.ROAD_WIDTH) < 1.0 and absf(max_width - map.Route.ROAD_WIDTH) < 1.0,
				"world %d perpendicular width stays constant through bends (%.2f–%.2f)" % [w, min_width, max_width])
		check(worst_skew < 0.10 and max_drift < 0.75, "world %d strip follows the curve with perpendicular edges" % w)
		if not prev_left.is_empty():
			check(prev_left[-1].distance_to(left[0]) < 0.5 and prev_right[-1].distance_to(right[0]) < 0.5, "both edges meet between worlds %d and %d" % [w - 1, w])
			var first_phase := uv[-1].y if reversed else uv[0].y
			check(absf(first_phase - prev_phase) < 0.1, "the paving pattern continues across the world %d join" % w)
			check(prev_left[-2].direction_to(prev_left[-1]).dot(left[0].direction_to(left[1])) > 0.985
					and prev_right[-2].direction_to(prev_right[-1]).dot(right[0].direction_to(right[1])) > 0.985,
					"both sides leave world %d on a smooth tangent" % (w - 1))
		prev_left = left
		prev_right = right
		prev_phase = uv[0].y if reversed else uv[-1].y
		for button in map.nodes:
			if expected_worlds > 1 and Levels.world_of(button.n) != w:
				continue
			var fraction := (Levels.local_of(button.n) - 0.5) / 10.0
			var position: Vector2 = map.content.get_global_transform().affine_inverse() * button.ctrl.get_global_transform() * (button.ctrl.size * 0.5)
			var expected := curve.sample_baked(length * fraction)
			var nearest := INF
			for k in range(1, centers.size()):
				var on_segment := Geometry2D.get_closest_point_to_segment(position, centers[k - 1], centers[k])
				nearest = minf(nearest, position.distance_to(on_segment))
			check(position.distance_to(expected) < 0.75 and position.distance_to(map._road_pos(w, fraction)) < 0.75 and nearest < 1.0,
					"level %d sits on the rendered road at its travel distance" % button.n)


func _mouse(viewport: Viewport, point: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)
