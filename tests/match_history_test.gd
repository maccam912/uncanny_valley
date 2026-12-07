extends "res://tests/test_base.gd"
## Drive the board through viewport taps so the model, animation, HUD and save all
## see the same move. Match history includes attempts that end early.

var app
var save
var level


func run() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	save = root.get_node("Save")
	await _open_level(1)
	var move := _find_cascade()
	check(not move.is_empty(), "fixture has a multi-wave swap")
	if move.is_empty():
		return
	var first: Dictionary = move.steps[0]
	# The score goal will be reached on the next wave.
	level.def.goals[0].target = first.score + 1
	level.board_view.step_played.connect(_pause_after_step, CONNECT_ONE_SHOT)
	await _swap(move)
	await _wait_for_popup()
	check(paused, "pause is active mid-cascade")
	check(level.shown_score == first.score, "score shows the wave that landed")
	check(level.shown_collected == first.cleared_by_kind, "collection counters show only the visible wave")
	check(level.goal_labels[0].text != "Done", "a future wave cannot complete the visible goal")
	check(save.data.match_total == first.groups.size(), "history includes only the visible wave")
	await _frames(120)
	check(level.shown_score == first.score, "the board stays still while paused")
	app.popup_root.get_child(-1).finish("settings")
	await _frames(30)
	check(paused and level.shown_score == first.score, "opening settings keeps the board paused")
	app.popup_root.get_child(-1).finish(null)
	await _frames(30)
	await _wait_for_popup()
	check(level.session.state == "won" and level.shown_score == level.session.score, "bonus finishes at the score on the board")
	check(level.shown_moves == 0 and level.session.moves_left == 0,
			"Hex Rush spends all eight moves banked by the level-one win")
	check(save.data.best["1"] == level.shown_score and save.stars_for(1) == 3,
			"the opening board saves the three stars and score shown after Hex Rush")
	check(save.data.match_total == level.session.board.matches_made, "win and bonus are each counted once")
	check(save.data.matches_by_kind == level.session.board.cleared_by_kind, "the per-kind totals include the bonus")

	# Replay the cleared level and quit between two waves.
	var old_total: int = save.data.match_total
	await _open_level(1)
	move = _find_cascade()
	level.board_view.step_played.connect(_pause_after_step, CONNECT_ONE_SHOT)
	await _swap(move)
	await _wait_for_popup()
	app._leaving()
	check(save.data.left_mid_level, "backgrounding between waves marks a mid-level departure")
	app.popup_root.get_child(-1).finish("quit")
	await _frames(100)
	check(app.screen_name == "map" and not paused, "quitting releases pause and opens the map")
	check(save.data.match_total == old_total + move.steps[0].groups.size(), "quit keeps the replay's witnessed matches")

	old_total = save.data.match_total
	await _open_level(1)
	level.session.moves_left = 1
	level.def.goals[0].target = 999999
	await _swap(level.session.board.find_moves()[0])
	await _wait_for_popup()
	check(level.session.state == "failed", "attempt ran out of moves")
	check(save.data.match_total == old_total + level.session.board.matches_made, "failed attempts count")

	await _open_level(root.get_node("Director").FIRST.undo)
	level.def.goals[0].count = 9999
	for i in 2:
		await _swap(level.session.board.find_moves()[0])
		await _ready_for_move()
	var before: Array = level.session.board.snapshot()
	var old_score: int = level.shown_score
	var old_moves: int = level.shown_moves
	old_total = save.data.match_total
	var ordinary_moves: Array = level.session.board.find_moves().filter(func(m: Dictionary):
		return level.session.board.tile_at(m.a).special == Board.Special.NONE and level.session.board.tile_at(m.b).special == Board.Special.NONE)
	check(not ordinary_moves.is_empty(), "the rewind fixture offers a swap which matches ordinary pieces")
	if ordinary_moves.is_empty():
		return
	await _swap(ordinary_moves[0])
	await _ready_for_move()
	check(level.session.board.snapshot() == before, "the first scripted rewind restored the board")
	check(level.shown_score == old_score and level.shown_moves == old_moves and level.shown_collected == level.session.collected, "undo rewinds all visible counters")
	check(save.data.match_total > old_total, "the history retains matches the player saw rewind")
	app.queue_free()
	await _frames(2)
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()


func _find_cascade() -> Dictionary:
	var b: Board = level.session.board
	var before := b.save_state()
	for move in b.find_moves():
		var result := b.swap(move.a, move.b)
		b.load_state(before)
		if result.steps.size() > 1:
			move["steps"] = result.steps
			return move
	return {}


func _pause_after_step(_step: Dictionary) -> void:
	level.on_back()


func _open_level(n: int) -> void:
	app.go("level", {"n": n}, false)
	level = app.screen
	await _ready_for_move()


func _ready_for_move() -> void:
	for i in 1800:
		if level._playing and not level.board_view.busy:
			return
		await process_frame
	check(false, "board accepts the next move")


func _wait_for_popup() -> void:
	for i in 3600:
		if app.has_popup():
			return
		await process_frame
	check(false, "expected a popup")


func _swap(move: Dictionary) -> void:
	var board = level.board_view
	for cell in [move.a, move.b]:
		var pos: Vector2 = board.get_global_transform_with_canvas() * board.center(cell)
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = pos
			root.push_input(event, true)
			await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame
