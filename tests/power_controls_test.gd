extends "res://tests/test_base.gd"
## Exercise the touch decision at release: tapping fires and dragging combines.

var level
var board
var app
var last_combo := ""
var launched := 0


func run() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _lantern_lesson()
	app.go("level", {"n": 15}, false)
	level = app.screen
	await _settled()
	board = level.board_view
	# This test inspects the counters after the swipe. The authored replay
	# fault can otherwise rewind the completed move before those assertions.
	level._plan.undo = false
	level._plan.self_cascade = false
	var initial_marks: Dictionary = board.goal_marks.duplicate()
	check(not initial_marks.is_empty(), "active rune is drawn at level start")
	var cell := Vector2i(1, 3)
	var neighbor := cell + Vector2i.RIGHT
	# Start with two ordinary unlocked cells, then install their power-ups.
	level.session.board.set_tile(cell, Board.CANDLE, Board.Special.WISP)
	level.session.board.set_tile(neighbor, Board.MOON, Board.Special.BOMB)
	board.sync_from_board()
	board.step_played.connect(_wave)
	var start := _point(cell)
	_press(start, true)
	check(level.session.moves_made == 0, "press leaves time to choose a swipe")
	var end := _point(neighbor)
	var motion := InputEventMouseMotion.new()
	motion.position = end
	motion.global_position = end
	motion.relative = end - start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	_press(end, false)
	await _settled()
	check(last_combo == "wisp_bomb" and level.session.moves_made == 1, "swiping two powers fires their combined effect once")
	check(board.goal_marks == level.session.goal_marks() and board.goal_marks != initial_marks, "visible rune advances with the guided hit")
	check(level.session.goal_value({"type": "fire"}) >= 2, "both powers count as fired")

	level.session.board.set_tile(cell, Board.BAT, Board.Special.LINE_H)
	board.sync_from_board()
	start = _point(cell)
	_press(start, true)
	check(level.session.moves_made == 1, "a tap waits for release")
	_press(start, false)
	check(level.session.moves_made == 2, "releasing a power activates it in place")
	await _orb_volley()
	app.queue_free()
	await process_frame


func _lantern_lesson() -> void:
	app.go("level", {"n": 2}, false)
	level = app.screen
	await _settled()
	board = level.board_view
	var cell := Levels.LESSON_LANTERN
	check(board.view_at(cell).special == Board.Special.LINE_H, "tutorial opens with a horizontal Lantern on the board")
	check(level.nibs.bubble_label.text.contains("Tap the Lantern") and cell in board._hint_nodes,
		"the guide names the gesture and points at the piece before input")
	var at := _point(cell)
	_press(at, true)
	_press(at, false)
	for frame in 1500:
		if app.has_popup():
			break
		await process_frame
	check(level.session.moves_made == 1 and level.session.goals_met() and level.session.player_matched,
		"one touch fires the Lantern, makes a real cascade and satisfies the board")
	check(app.has_popup() and level.shown_moves == 0 and level.session.moves_left == 0,
		"the second board converts its eight remaining moves before showing results")


func _orb_volley() -> void:
	app.go("level", {"n": 1}, false)
	level = app.screen
	await _settled()
	board = level.board_view
	level.def.goals[0].target = 999999
	var model: Board = level.session.board
	var kind := Board.CANDLE
	for k in Board.KINDS:
		if model.count_kind(k) > model.count_kind(kind):
			kind = k
	var start := Vector2i(3, 3)
	model.set_tile(start, kind, Board.Special.WISP)
	model.set_tile(start + Vector2i.RIGHT, -1, Board.Special.ORB)
	board.sync_from_board()
	board.overlay.child_entered_tree.connect(func(node: Node):
		if node is Sprite2D and node.texture == Art.tex("board/specials/wisp"):
			launched += 1)
	board.step_played.connect(_check_first_wave, CONNECT_ONE_SHOT)
	level._on_swap(start, start + Vector2i.RIGHT)
	await _settled()
	check(launched > 3, "crystal ball conversion sent multiple Wisps")


func _check_first_wave(step: Dictionary) -> void:
	var expected := 0
	for act in step.activations:
		if act.special == Board.Special.WISP:
			expected += act.targets.size()
	check(launched == expected, "every Wisp launched before the volley is scored")
	for sprite in board.overlay.get_children():
		if sprite is Sprite2D and sprite.texture == Art.tex("board/specials/wisp"):
			check(sprite.is_queued_for_deletion(), "a Wisp landed before its wave was scored")


func _wave(step: Dictionary) -> void:
	for act in step.activations:
		if act.has("pair"):
			last_combo = act.combo


func _point(cell: Vector2i) -> Vector2:
	return board.get_global_transform_with_canvas() * board.center(cell)


func _press(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = point
	event.global_position = point
	root.push_input(event, true)


func _settled() -> void:
	for frame in 1800:
		if level._playing and not level.board_view.busy:
			return
		await process_frame
	check(false, "board accepts input")
