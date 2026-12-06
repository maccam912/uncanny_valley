extends "res://tests/test_base.gd"
## Verify world joins, hit-target separation and both scroll limits with the late-game HUD.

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
		for w in range(1, 6):
			for y in [0.0, map.MapPanel.OVERLAP * 0.5, map.MapPanel.OVERLAP]:
				var low: Vector2 = map._road_pos(w, y)
				var high: Vector2 = map._road_pos(w + 1, 1.0 - map.MapPanel.OVERLAP + y)
				check(low.distance_to(high) < 0.1, "world %d connects to the next painted road" % w)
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
			var radius := Vector2.ONE * float(map.NODE_TAP_RADIUS)
			check(window.encloses(Rect2(button_center - radius, radius * 2.0)), "level %d fits at scroll limit" % n)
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
	viewport.queue_free()
	await process_frame
	root.get_node("Sfx").shutdown()


func _mouse(viewport: Viewport, point: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)
