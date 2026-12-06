extends "res://tests/test_base.gd"
## Exercise the listener through the real level, viewport input, pause and save.

var app
var level
var listener
var save
const SCATTER := [Vector2i(0, 0), Vector2i(7, 7), Vector2i(1, 6),
	Vector2i(6, 1), Vector2i(1, 2), Vector2i(4, 6)]


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _open(14)
	var ids := {}
	for family in [listener.Gestures.LINES, listener.Habits.LINES, listener.Senses.LINES]:
		for id in family:
			check(not ids.has(id) and not family[id].is_empty(), "distinct authored response for " + id)
			ids[id] = true
	check(ids.size() == 30, "thirty discoverable reactions")
	listener.start_visit(0.99)
	for repeat in 5:
		_scatter()
	await process_frame
	check(not _seen("scatter_taps"), "activity cannot reroll a quiet visit")

	listener.start_visit(0.0)
	listener.offer("wall_floor")
	listener.offer("lost_yesterday")
	await process_frame
	check(listener._pending == "" and listener.listening, "phone and clock cues wait for later worlds")
	for i in 3:
		_tap(SCATTER[i])
	level.on_back()
	check(app.has_popup(), "board pause opened")
	var pause_card = app.popup_root.get_child(-1)
	pause_card.finish(null)
	await pause_card.closed
	await process_frame
	for i in range(3, 6):
		_tap(SCATTER[i])
	await process_frame
	check(not _seen("scatter_taps"), "pause separated two partial gestures")
	listener.reset_observations()
	_scatter()
	await process_frame
	await process_frame
	check(_seen("scatter_taps") and level.nibs.bubble_label.text == listener.Gestures.LINES.scatter_taps,
		"scattered mouse clicks reach Nibs through the viewport")
	check(level.session.moves_made == 0 and level.board_view.selected == SCATTER[-1],
		"the same clicks still select real tiles without spending a move")
	check(is_instance_valid(listener._echo) and listener._echo._points.size() == 6,
		"the six actual contacts feed the ghost prints")
	listener.offer("eye_picker")
	await process_frame
	check(not listener.listening and not _seen("eye_picker"), "at most one egg per board visit")

	save._restore(JSON.parse_string(JSON.stringify(save.data)))
	await _open(16)
	listener.start_visit(0.0)
	listener.offer("eye_picker")
	await process_frame
	check(not _seen("eye_picker"), "a reload keeps the four-minute interval")
	save.data.play_seconds = float(save.data.awareness_next_at) + 1.0
	_scatter()
	await process_frame
	check(listener.listening and listener._pending == "", "the same taps cannot spend a witnessed egg twice")
	save.set_setting("reduce_flash", true)
	var a := Vector2i(1, 1)
	var b := Vector2i(6, 5)
	for cell in [a, b, a, b, a]:
		_tap(cell)
	await process_frame
	await process_frame
	check(_seen("two_spots") and not is_instance_valid(listener._echo),
		"reduced flashing retains the remark and omits the visual echo")

	for n in [1, 6, 12, 18, 20, 35, 47, 60]:
		app.go("level", {"n": n}, false)
		listener = app.screen.awareness
		listener.start_visit(0.0)
		check(not listener.listening, "clean or scripted board %d stays quiet" % n)
	save.data.ending = "sealed"
	app.go("level", {"round": 1}, false)
	listener = app.screen.awareness
	listener.start_visit(0.0)
	check(not listener.listening, "postgame keeps its ending mascot")
	app.queue_free()
	await process_frame
	await process_frame
	root.get_node("Sfx").shutdown()


func _seen(id: String) -> bool:
	return save.beat_seen("awareness/" + id)


func _open(n: int) -> void:
	app.go("level", {"n": n}, false)
	level = app.screen
	listener = level.awareness
	for frame in 1800:
		if level.awareness_interactive():
			await process_frame
			level.nibs.hush()
			return
		await process_frame
	check(false, "level %d became interactive" % n)


func _scatter() -> void:
	for cell in SCATTER:
		_tap(cell)


func _tap(cell: Vector2i) -> void:
	var board = level.board_view
	var at: Vector2 = board.get_global_transform_with_canvas() * board.center(cell)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
