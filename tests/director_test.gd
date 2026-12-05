extends "res://tests/test_base.gd"


func run() -> void:
	var director = root.get_node("Director")
	var save = root.get_node("Save")
	for id in director.AMBIENT_COOLDOWNS:
		if id == "phantom_hint":
			continue  # The first phantom hint uses the board's idle timer.
		var first: int = director.FIRST[id]
		director.begin_level(first - 1)
		director.tick(first - 1, 120.0)
		check(not director.roll(id, first - 1), "%s stays hidden before its debut" % id)
		director.begin_level(first)
		director.tick(first, 4.1)
		check(director.roll(id, first), "%s debuts at level %d" % [id, first])
		check(not director.roll(id, first), "%s cannot fire twice on one offer" % id)

	director.begin_level(31)
	director.tick(31, 300.0)
	for id in director.AMBIENT_COOLDOWNS:
		check(not director.roll(id, 31), "fresh W4 opens clean: " + id)

	# Fixed polling order mirrors the screen. The first checker flash used
	# to take every budget point, starving the other visual and audio cues.
	director.begin_level(39)
	var seen := {}
	for second in 600:
		director.tick(39, 1.0)
		var fired := 0
		for id in director.AMBIENT_COOLDOWNS:
			if director.roll(id, 39):
				seen[id] = true
				fired += 1
		check(fired <= 1, "one cue per offer")
	for id in director.AMBIENT_COOLDOWNS:
		check(seen.has(id), "W4-9 offered " + id)

	save.data.ending = "out"
	director.begin_level(29)
	director.tick(29, 120.0)
	for id in director.AMBIENT_COOLDOWNS:
		check(not director.roll(id, 29), "ending suppresses cue: " + id)

	save.data.ending = ""
	await _rapid_swaps()


func _rapid_swaps() -> void:
	# This player makes a new move as soon as each animation finishes. The
	# W3-3 display slip must arrive even if they never pause to look for a move.
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	for n in [3, 23]:
		await _play_until_cue(app, n)
	app.queue_free()
	await process_frame


func _play_until_cue(app, n: int) -> void:
	app.go("level", {"n": n}, false)
	var level = app.screen
	var saw_slip := false
	for frame in 3600:
		await process_frame
		if n == 3 and level._phantom_count > 0:
			saw_slip = true
			break
		if n == 23 and app.glitch_rect.visible and app.glitch_mat.get_shader_parameter("block") > 1.0:
			saw_slip = true
			break
		if level._over:
			break
		if level._playing:
			var move: Dictionary = level.session.board.find_moves().front()
			for cell in [move.a, move.b]:
				var point: Vector2 = level.board_view.get_global_transform_with_canvas() * level.board_view.center(cell)
				for pressed in [true, false]:
					var event := InputEventMouseButton.new()
					event.button_index = MOUSE_BUTTON_LEFT
					event.pressed = pressed
					event.position = point
					root.push_input(event, true)
	check(level.session.moves_made > 0 and saw_slip, "level %d cue reaches a player making consecutive swaps" % n)
