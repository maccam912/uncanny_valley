extends "res://tests/test_base.gd"

const Habits := preload("res://scripts/core/awareness_habits.gd")
const SIZE := Vector2i(8, 8)
const MID := Vector2i(3, 3)

var next_id := 10


func run() -> void:
	check(Habits.LINES.size() == 10, "each of the ten board habits has dialogue")
	_failed_moves()
	_hints()
	_paths()
	_tiles_and_powers()
	await _bad_seam_in_play()


func _move(h: Habits, a: Vector2i, b: Vector2i, id := -1, kind := Board.CANDLE, steps := [], now_ms := 1000) -> String:
	if id < 0:
		next_id += 1
		id = next_id
	var tile := Board.Tile.new(id, kind)
	if a == b:
		tile.special = Board.Special.BOMB
	return h.record(a, b, tile.to_dict(a), {"ok": true, "steps": steps}, SIZE, now_ms)


func _failed_moves() -> void:
	var h := Habits.new()
	var b := board_from(["cmsb", "epsc", "smbe", "bpcp"])
	var a := Vector2i.ZERO
	var n := Vector2i.RIGHT
	for i in 3:
		var attempt := b.swap(a, n)
		check(attempt.reason == "no_match", "board actually rejected the pair")
		var id := h.record(a, n, {}, attempt, Vector2i(4, 4), 1000)
		check(id == ("bad_seam" if i == 2 else ""), "same rejected pair from either end, attempt %d" % i)
		var swap := a
		a = n
		n = swap
	h = Habits.new()
	var outside := {"ok": false, "reason": "outside"}
	check(h.record(MID, MID + Vector2i.UP, {}, outside, SIZE, 1000) == "", "internal hole is not an outer wall")
	check(h.record(Vector2i.ZERO, Vector2i.LEFT, {}, outside, SIZE, 1000) == "", "first wall")
	check(h.record(Vector2i.ZERO, Vector2i.LEFT, {}, outside, SIZE, 1000) == "", "repeating one side does not count twice")
	check(h.record(Vector2i.ZERO, Vector2i.UP, {}, outside, SIZE, 1000) == "", "second wall")
	check(h.record(Vector2i(7, 3), Vector2i(8, 3), {}, outside, SIZE, 1000) == "three_walls", "third distinct wall")


func _hints() -> void:
	for follows: bool in [true, false]:
		var h := Habits.new()
		var expected := "follow_the_arrow" if follows else "snub_the_arrow"
		for i in 3:
			h.note_hint(MID, MID + Vector2i.RIGHT)
			var source := MID + Vector2i.RIGHT if follows else MID + Vector2i.UP
			h.note_press(source, 900)
			check(_move(h, source, MID) == (expected if i == 2 else ""), "third actual response to a hint")
		h.clear_hint()
		for i in 2:
			h.note_hint(MID, MID + Vector2i.RIGHT)
			var source := MID + Vector2i.RIGHT if follows else MID + Vector2i.UP
			h.note_press(source, 900)
			check(_move(h, source, MID) == "", "a phantom or takeover hint breaks the chain")

	var h := Habits.new()
	for i in 3:
		h.note_hint(MID, MID + Vector2i.RIGHT)
		h.note_press(Vector2i.ZERO, 900)
		h.note_press(MID, 920)
		check(_move(h, MID, MID + Vector2i.RIGHT) == "", "unrelated taps dismissed an old arrow")
	for i in 3:
		h.note_hint(MID, MID + Vector2i.RIGHT)
		h.note_press(MID, 500)
		check(_move(h, MID, MID + Vector2i.RIGHT, -1, Board.CANDLE, [], 3700) == "", "a much later swap is not a reply to a dismissed hint")
	for i in 3:
		h.note_hint(MID, MID + Vector2i.RIGHT)
		h.note_press(MID, 560)
		h.note_press(MID + Vector2i.RIGHT, 800)
		check(_move(h, MID, MID + Vector2i.RIGHT) == ("follow_the_arrow" if i == 2 else ""), "two adjacent taps can reply to a hint")


func _paths() -> void:
	for d: int in [-1, 1]:
		var h := Habits.new()
		var dirs := [Vector2i.RIGHT, Vector2i(0, d), Vector2i.LEFT, Vector2i(0, -d)]
		for i in dirs.size():
			check(_move(h, MID, MID + dirs[i]) == ("wind_the_board" if i == 3 else ""), "complete a compass turn in either direction")
	var h := Habits.new()
	check(_move(h, Vector2i(2, 0), Vector2i(3, 0)) == "", "top rail")
	check(_move(h, Vector2i(7, 3), Vector2i(7, 4)) == "", "right rail")
	check(_move(h, Vector2i(3, 7), Vector2i(4, 7)) == "edge_walker", "three successive swaps along separate rails")


func _tiles_and_powers() -> void:
	var h := Habits.new()
	for i in 3:
		check(_move(h, MID, MID + Vector2i.RIGHT, -1, Board.EYE) == ("eye_picker" if i == 2 else ""), "pick up three eyeballs in succession")
	h = Habits.new()
	check(_move(h, MID, MID + Vector2i.RIGHT, 7) == "", "first move of a surviving piece")
	check(_move(h, MID + Vector2i.RIGHT, MID + Vector2i.ONE, 7) == "same_passenger", "same surviving tile ID after gravity moved it")
	h = Habits.new()
	check(_move(h, MID, MID) == "", "first manual power tap")
	check(_move(h, MID + Vector2i.RIGHT, MID + Vector2i.RIGHT) == "short_fuses", "back-to-back manual power taps")
	h = Habits.new()
	var creation := [{"cleared": [], "created": [{"id": 71}]}]
	_move(h, MID, MID + Vector2i.RIGHT, -1, Board.MOON, creation)
	for i in 3:
		_move(h, MID, MID + Vector2i.RIGHT)
	check(_move(h, Vector2i(2, 6), Vector2i(2, 6), 71) == "cellar_power", "manually firing the saved power after three intervening moves")
	h = Habits.new()
	_move(h, MID, MID + Vector2i.RIGHT, -1, Board.MOON, creation)
	for i in 2:
		_move(h, MID, MID + Vector2i.RIGHT)
	check(_move(h, MID, MID, 71) == "", "a freshly made power is too young for the saved-power line")


func _bad_seam_in_play() -> void:
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.go("level", {"n": 26}, false)
	var level = app.screen
	level.awareness.start_visit(0.0)
	check(level.awareness.listening and not level.awareness_interactive(), "a listening board starts silent during loading")
	for frame in 1100:
		if level.awareness_ready():
			break
		await process_frame
	check(level.awareness_ready(), "the board and Nibs are ready for real input")
	var model: Board = level.session.board
	var a := Vector2i(-1, -1)
	for cell in model.cells():
		if model.can_swap(cell, cell + Vector2i.RIGHT) == "" and model.move_value(cell, cell + Vector2i.RIGHT) == 0:
			a = cell
			break
	check(a.x >= 0, "found a genuinely unmatchable pair")
	if a.x >= 0:
		var view = level.board_view
		var start: Vector2 = view.get_global_transform_with_canvas() * view.center(a)
		var end: Vector2 = view.get_global_transform_with_canvas() * view.center(a + Vector2i.RIGHT)
		for i in 3:
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTON_LEFT
			button.position = start
			button.pressed = true
			root.push_input(button, true)
			var motion := InputEventMouseMotion.new()
			motion.position = end
			motion.relative = end - start
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion, true)
			var release := InputEventMouseButton.new()
			release.button_index = MOUSE_BUTTON_LEFT
			release.position = end
			root.push_input(release, true)
			for frame in 36:
				await process_frame
			var temp := end
			end = start
			start = temp
		check(level.nibs.bubble_label.text == Habits.LINES.bad_seam, "three real failed swipes speak the matching observation")
		check(level.session.moves_made == 0, "failed swipes and the reaction leave the move count alone")
	app.queue_free()
	await process_frame
