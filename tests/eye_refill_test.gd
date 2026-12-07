extends "res://tests/test_base.gd"

var app
var wave := {}
var landings := 0


func run() -> void:
	var director = root.get_node("Director")
	var save = root.get_node("Save")
	check(director.lucky_drops(6) == 0 and director.lucky_drops(7) == 5, "the first streak opens on board seven")
	save._restore({"unlocked": 29, "cleared": range(1, 29)})
	check(director.lucky_drops(26) == 8, "a returning player can see the streak on the next board")
	_check_generation()

	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.go("level", {"n": 26}, false)
	var level = app.screen
	while not level._playing:
		await process_frame
	var view = level.board_view
	view.step_played.connect(func(step: Dictionary): wave = step)
	view.eye_refill_landed.connect(func():
		landings += 1
		check(wave.get("eye_refill", false), "only an actual copied refill announces itself")
		for tile in wave.spawns:
			var face = view.view_at(tile.pos)
			check(face != null and face.id == tile.id and face.kind == Board.EYE and face.position.is_equal_approx(view.center(tile.pos)), "each visible copy has reached its square")
			check(face.blink > 0.0 and face.blink < 0.09, "late-world eyes open together"))
	level.def.goals = [{"type": "score", "target": 1}]
	level.session.moves_left = 1
	var move: Dictionary = level.session.board.find_moves()[0]
	view.swap_requested.emit(move.a, move.b)
	check(not save.beat_seen("eye_refill") and landings == 0, "the cue waits for the real tiles to land")
	for frame in 1800:
		if landings > 0:
			break
		await process_frame
	check(landings > 0 and save.beat_seen("eye_refill") and level.session.moves_made == 1, "a single winning move still shows the eye refill")
	check(director.lucky_drops(26) == 0 and director.lucky_drops(29) == 8, "later returns respect quiet boards and fixed repeats")
	save._restore({"ending": "out"})
	check(director.lucky_drops(29) == 0, "terminal state disables the streak")
	app.queue_free()
	await process_frame


func _check_generation() -> void:
	var b := board_from(["#####", "#####", "#####", "#####"])
	b.lucky_queue = 5
	b.fill_initial()
	check(b.lucky_queue == 5 and b.find_matches().is_empty(), "opening board generation preserves the queued refill")
	for count in [3, 7, 3]:
		for i in count:
			b.grid[i % b.width][floori(float(i) / b.width)] = null
		var before := b.save_state()
		var wave_data := {"cleared": [], "spawns": [], "falls": []}
		b._gravity_and_refill(wave_data)
		check(wave_data.spawns.size() == count and invariants(b) == "", "refill replaces exactly the missing pieces")
		check(wave_data.get("eye_refill", false) == (before.lucky_queue > 0), "ordinary refills resume when the run ends")
		if before.lucky_queue > 0:
			for tile in wave_data.spawns:
				check(tile.kind == Board.EYE, "every replacement in the whole wave is identical")
		b.load_state(before)
		var replay := {"cleared": [], "spawns": [], "falls": []}
		b._gravity_and_refill(replay)
		check(replay == wave_data, "an undo restores both the run and refill RNG")
