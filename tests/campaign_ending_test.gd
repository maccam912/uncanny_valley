extends "res://tests/test_base.gd"

var app
var save


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _play_final_board()
	await _resume_old_saves()
	app.queue_free()
	await process_frame
	await process_frame
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()
	await process_frame


func _play_final_board() -> void:
	save._restore({"warning_seen": true, "terms_accepted": true, "unlocked": 60, "cleared": range(1, 60)})
	app.go("level", {"n": 60}, false)
	var level = app.screen
	var board = level.board_view
	var session: LevelSession = level.session
	var saw_zero := false
	var score_at_win := 0
	var swaps := 0
	check(save.seals_left() == 1 and not save.release_pending(), "the last board begins with one seal")
	for frame in 10000:
		if app.screen_name != "level" or app.has_popup():
			break
		if level.seal_label.visible and level.seal_label.text == "Seals 0":
			saw_zero = true
		if level._playing and board.input_enabled and not board.busy:
			var move := session.takeover_move()
			check(not move.is_empty(), "the final board has a player move")
			if move.is_empty() or swaps >= 50:
				break
			_swap(board, move)
			swaps += 1
			if session.state == "won":
				score_at_win = session.score
		await process_frame
	check(swaps > 0 and session.moves_made == swaps and session.goals_met(), "player input meets the authored level 60 goal")
	check(saw_zero and save.is_cleared(60) and save.seals_left() == 0, "the live HUD shows the last seal break")
	check(app.screen_name == "ending" and save.data.ending == "out" and not app.has_popup(), "the last match leads directly to Out")
	check(app._first_screen() == "ending", "closing the app during the reveal resumes the epilogue")
	check(score_at_win > 0 and save.data.best.get("60") == score_at_win and session.score == score_at_win,
			"the saved score is the player's winning match and cascades")
	if app.screen_name != "ending":
		return
	var ending_button: Button
	for frame in 1500:
		var buttons: Array = app.screen.find_children("*", "Button", true, false)
		if not buttons.is_empty():
			ending_button = buttons[0]
			break
		await process_frame
	check(ending_button != null and ending_button.text == "Keep playing", "the ending offers a way to keep playing")
	if not ending_button:
		return
	await create_timer(0.4).timeout
	_press(app.screen, "Keep playing")
	await create_timer(0.7).timeout
	check(app.screen_name == "map", "continue reaches the postgame map")
	check(app._first_screen() == "title", "continuing acknowledges the ending for future launches")
	if app.screen_name != "map":
		return
	var caption := Levels.postgame_title("out", 1)
	_press(app.screen, caption)
	await create_timer(0.4).timeout
	_press(app.popup_root, "Play!")
	for frame in 1500:
		if app.screen_name == "level" and app.screen._playing:
			break
		await process_frame
	check(app.screen_name == "level" and app.screen.round_number == 1 and app.screen._playing,
			"the first postgame board accepts another move")


func _resume_old_saves() -> void:
	var legacy := {"warning_seen": true, "terms_accepted": true, "unlocked": 60, "cleared": range(1, 61),
			"coins": 812, "stars": {"60": 3}, "best": {"60": 1920}, "finale_board": 4, "finale_seals": 40}
	for route in ["startup", "map", "finale"]:
		save._restore(JSON.parse_string(JSON.stringify(legacy)))
		check(save.release_pending() and app._first_screen() == "ending", "an interrupted last clear resumes at the ending")
		app.go(app._first_screen() if route == "startup" else route, {}, false)
		await process_frame
		check(app.screen_name == "ending" and save.data.ending == "out" and save.data.endings_seen.count("out") == 1,
				"%s recovers a player who already broke the last seal" % route)
		check(save.data.coins == 812 and save.stars_for(60) == 3 and save.data.best["60"] == 1920, "recovery preserves the win and its reward")
	for kind in ["sealed", "never"]:
		var finished := legacy.duplicate()
		finished["ending"] = kind
		finished["endings_seen"] = [kind]
		save._restore(finished)
		check(not save.release_pending() and app._first_screen() == "title", "an existing %s save starts at its title" % kind)
		app.go("map", {}, false)
		await process_frame
		check(app.screen_name == "map" and save.data.ending == kind and save.seals_left() == 60 and save.data.endings_seen == [kind],
				"the completed %s campaign keeps its postgame" % kind)


func _swap(board, move: Dictionary) -> void:
	var from: Vector2 = board.get_global_transform_with_canvas() * board.center(move.a)
	var to: Vector2 = board.get_global_transform_with_canvas() * board.center(move.b)
	_mouse(from, true)
	if from != to:
		var drag := InputEventMouseMotion.new()
		drag.position = to
		drag.global_position = to
		drag.relative = to - from
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(drag, true)
	_mouse(to, false)


func _mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = pressed
	root.push_input(event, true)


func _press(parent: Node, caption: String) -> void:
	for button in parent.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree() and not button.disabled:
			var point: Vector2 = button.get_global_rect().get_center()
			_mouse(point, true)
			_mouse(point, false)
			return
	check(false, "can press " + caption)
