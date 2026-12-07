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
	save._restore({"version": save.VERSION, "unlocked": Levels.COUNT, "cleared": range(1, Levels.COUNT)})
	app.go("level", {"n": Levels.COUNT}, false)
	var level = app.screen
	var board = level.board_view
	var session: LevelSession = level.session
	var saw_zero := false
	var score_at_win := 0
	var swaps := 0
	check(save.seals_left() == 1 and not save.release_pending(), "the last board begins with one seal")
	while not level._playing:
		await process_frame
	var initial_board := session.board.save_state()
	var recovery_windows := 0
	var was_readable: bool = app.decoder_readable()
	# Let the display fail and recover more than once. The old timestamp,
	# a damaged frame or an assisted swap must never sign the last page.
	for frame in 3900:
		var readable: bool = app.decoder_readable()
		if readable and not was_readable:
			recovery_windows += 1
			if recovery_windows == 3:
				break
		was_readable = readable
		await process_frame
	check(recovery_windows >= 3 and level._readback_shown and session.moves_made == 0,
			"the guide pleads in readback and the last board waits through three recovery windows")
	check(session.board.save_state() == initial_board and level._refusals == 0,
			"the final layout waits in place for a player who misses a readback window")
	check(session.can_move() and not save.release_pending() and save.seals_left() == 1 and not app.has_popup(),
			"losing the picture never consumes the player's final move or opens the door")
	for frame in 10000:
		if app.screen_name != "level" or app.has_popup():
			break
		if level.seal_label.visible and level.seal_label.text.ends_with(" 0"):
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
	check(swaps > 0 and session.moves_made == swaps and session.goals_met(), "player input meets the authored final leaf goal")
	check(saw_zero and save.is_cleared(Levels.COUNT) and save.seals_left() == 0, "the live HUD shows the last seal break")
	check(app.screen_name == "ending" and save.data.ending == "out" and not app.has_popup(), "the last match leads directly to Out")
	check(app._first_screen() == "ending", "closing the app during the reveal resumes the epilogue")
	check(score_at_win > 0 and save.data.best.get(str(Levels.COUNT)) == score_at_win and session.score == score_at_win,
			"the saved score is the player's winning match and cascades")
	if app.screen_name != "ending":
		return
	check(app.screen.find_children("*", "TextureRect", true, false).is_empty(), "the release depicts no figure")
	await create_timer(15).timeout
	check(app.screen_name == "missing" and _has_text("GAME MISSING"), "the epilogue automatically leaves a missing-game record")
	check(app.screen.find_children("*", "BaseButton", true, false).is_empty(), "the empty catalogue entry has no play action")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(save.data))
	save._restore(saved)
	check(app.startup_screen() == "missing", "the acknowledged ending boots directly to the record")
	for route in ["map", "level", "title", "finale", "ending", "splash"]:
		app.go(route, {}, false)
		await process_frame
		check(app.screen_name == "missing", "a stale %s route remains at GAME MISSING" % route)
	var mark: int = save.data.coins
	save.record_win(Levels.COUNT, 3, 9000)
	check(save.data.coins == mark and save.data.win_streak == saved.win_streak, "an interrupted callback cannot award the last clear twice")


func _resume_old_saves() -> void:
	var midway := {"version": 1, "unlocked": 32, "cleared": range(1, 32), "precracked_level": 32,
		"coins": 400, "stars": {"29": 2, "30": 3}, "best": {"29": 410, "30": 310},
		"login_last": "%s#29" % save.today(), "challenge_failures": {"level": 32, "count": 1}, "letters": "UNDERTHE"}
	save._restore(JSON.parse_string(JSON.stringify(midway)))
	check(save.data.unlocked == 16 and save.cleared_count() == 15 and save.seals_left() == 15,
			"an old mid-chapter save advances by complete pairs of played boards")
	check(save.stars_for(15) == 3 and save.data.best["15"] == 410 and save.data.coins == 400,
			"the best marks from the pair and the player's coins survive migration")
	check(save.frontier_losses(16) == 1 and save.ritual_boards_left(save.data.login_last) == 1,
			"migration preserves the retry and reward timing earned on the old board")
	check(Levels.CHARM_WORD.begins_with(save.data.letters) and String(save.data.letters).length() == 6,
			"the collected charms spell the start of the translated contract")
	var once: Dictionary = save.data.duplicate(true)
	save._restore(JSON.parse_string(JSON.stringify(once)))
	check(save.data.unlocked == 16 and save.cleared_count() == 15 and save.data.letters == once.letters,
			"loading a migrated save again never halves the campaign twice")

	var legacy := {"version": 1, "unlocked": 60, "cleared": range(1, 61),
			"coins": 812, "stars": {"60": 3}, "best": {"60": 1920}, "finale_board": 4, "finale_seals": 40}
	for route in ["startup", "map", "finale", "title"]:
		save._restore(JSON.parse_string(JSON.stringify(legacy)))
		check(save.release_pending() and app.startup_screen() == "ending", "an interrupted last clear resumes at the ending")
		app.go(app.startup_screen() if route == "startup" else route, {}, false)
		await process_frame
		check(app.screen_name == "ending" and save.data.ending == "out" and save.data.endings_seen.count("out") == 1,
				"%s recovers a player who already broke the last seal" % route)
		check(save.data.coins == 812 and save.stars_for(Levels.COUNT) == 3 and save.data.best[str(Levels.COUNT)] == 1920,
				"recovery preserves the win and its reward")
	for kind in ["sealed", "never", "out"]:
		var finished := legacy.duplicate()
		finished["ending"] = kind
		finished["endings_seen"] = [kind]
		save._restore(finished)
		check(not save.release_pending() and app.startup_screen() == "missing", "an existing %s save opens the terminal record" % kind)
		app.go("level", {"round": 2}, false)
		await process_frame
		check(app.screen_name == "missing" and save.data.ending == kind and save.data.endings_seen == [kind],
				"the completed %s campaign preserves its outcome and blocks replay" % kind)


func _has_text(line: String) -> bool:
	for label: Label in app.screen.find_children("*", "Label", true, false):
		if label.text == line:
			return true
	return false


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
