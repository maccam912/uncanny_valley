extends "res://tests/test_base.gd"
## Exercise the same live board as the available portrait space changes.

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	root.add_child(viewport)
	var app = load("res://main.tscn").instantiate()
	viewport.add_child(app)
	app.go("level", {"n": Levels.NINTH_COLUMN}, false)
	var level = app.screen
	var view = level.board_view
	check(view.rows > 8 and view.cols == 9, "test board includes tall rows and the outside column")
	var main_grid := Rect2(0, 0, 8 * view.cell, view.rows * view.cell)
	var cloth: Rect2 = view.rug.get_rect()
	check(cloth.encloses(main_grid.grow(view.cell * 0.12)), "fabric extends beyond the outer tile wells")
	check(not cloth.has_point(view.center(Vector2i(8, view.rows - 1))), "the ninth column has its own backing")
	check(view.rug.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "a tall board keeps the sigil round")
	while not level._playing:
		await process_frame
	var touches: Array[Vector2i] = []
	view.touched.connect(func(at: Vector2i): touches.append(at))
	var previous_height := 0.0
	for height in [1280, 1600]:
		viewport.size = Vector2i(720, height)
		await process_frame
		var transform: Transform2D = view.get_global_transform_with_canvas()
		var drawn: Rect2 = transform * view.frame_rect().merge(Rect2(Vector2.ZERO, view.size))
		var bounds := viewport.get_visible_rect()
		check(bounds.encloses(drawn), "all tiles and the illustrated rim fit at height %d" % height)
		check(drawn.position.y > level.hud.get_global_rect().end.y, "score and stars clear the frame")
		check(drawn.end.y < level.nibs.get_global_rect().position.y, "Nibs has room below the board")
		check(drawn.size.y > previous_height, "the board uses the available portrait height")
		previous_height = drawn.size.y
		level.nibs.say("These pixels are where the register used to be. It needed more room to read the hand on the other side.", 5.0, false)
		for frame in 125:
			await process_frame
		check(bounds.encloses(level.nibs.bubble.get_global_rect()), "the entire incident caption stays inside the safe area at height %d" % height)
		var bottom := Vector2i(8, view.rows - 1)
		touches.clear()
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = transform * view.center(bottom)
			event.global_position = event.position
			event.pressed = pressed
			viewport.push_input(event, true)
		check(touches == [bottom], "a tap reaches the bottom ninth-column tile")
	viewport.queue_free()
	await process_frame
	root.get_node("Sfx").shutdown()
