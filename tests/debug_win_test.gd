extends "res://tests/test_base.gd"

var app


func run() -> void:
	var save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	save._restore({"unlocked": 29, "cleared": range(1, 29)})
	await _clear_from_pause({"n": 29}, true)
	check(save.is_cleared(29) and save.data.unlocked == 30 and save.stars_for(29) >= 1,
			"the touch shortcut records a campaign win and unlocks the next board")
	check(save.data.win_streak == 1 and save.data.challenge_rating == 0,
			"the shortcut awards one win and leaves the challenge rating alone")

	save._restore({"ending": "out"})
	await _clear_from_pause({"round": 1}, false)
	check(save.data.postgame_round == 2 and int(save.data.postgame_stars.get("1", 0)) >= 1,
			"the mouse shortcut advances the postgame round")
	check(save.data.cleared.is_empty(), "a postgame shortcut leaves campaign progress alone")
	app.queue_free()
	await process_frame
	root.get_node("Sfx").shutdown()


func _clear_from_pause(params: Dictionary, touch: bool) -> void:
	app.go("level", params, false)
	var level = app.screen
	for frame in 900:
		if level._playing and level.board_view.input_enabled:
			break
		await process_frame
	_tap(level.pause_button.get_global_rect().get_center(), touch)
	await create_timer(0.6).timeout
	var heading: Label
	for label: Label in app.popup_root.find_children("*", "Label", true, false):
		if label.text == "Paused":
			heading = label
			break
	check(paused and heading != null, "the pause button opens the card")
	if heading == null:
		return
	var point := heading.get_global_rect().get_center()
	for tap in 4:
		_tap(point, touch)
		await process_frame
	check(paused and not app.popup_root.get_child(-1).closing and level.session.can_move(),
			"four taps on the title leave the board paused and playable")
	_tap(point, touch)

	var cont: Button
	for frame in 700:
		cont = app.popup_root.find_child("Continue", true, false)
		if cont != null and not cont.disabled:
			break
		await process_frame
	check(not paused and cont != null and not cont.disabled, "the fifth tap reaches the normal results")
	check(level.session.state == "won" and level.session.goals_met() and level.board_view.goal_marks.is_empty(),
			"the win completes the authored objectives and removes their marks")
	check(level.session.moves_made == 0 and level.session.board.matches_made == 0,
			"the shortcut resolves without player swaps or Hex Rush cascades")


func _tap(point: Vector2, touch: bool) -> void:
	for down in [true, false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.position = root.get_final_transform() * point
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		else:
			var event := InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)
