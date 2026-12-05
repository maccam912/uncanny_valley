extends "res://tests/test_base.gd"

func run() -> void:
	var save = root.get_node("Save")
	var stamp: String = save.ritual_stamp()
	for n in range(1, 61):
		var before: int = save.seals_left()
		var cracked: bool = save.precrack_next()
		check(cracked == (n >= 21 and n % 10 != 0), "bank eligibility at %d" % n)
		check(not save.precrack_next(), "cannot bank a second seal")
		if n > 1:
			save.record_win(n - 1, 1, 100)
		check(save.seals_left() == before - int(cracked), "replay cannot spend a seal")
		save.record_win(n, 2, 200)
		check(save.seals_left() == 60 - n, "honest chapter counter after %d" % n)
		if n < 4:
			check(save.ritual_ready(stamp) == (n == 3), "valley day advances on the third new clear")
	var legacy := {"unlocked": 49, "cleared": range(1, 49), "extra_seals_broken": 8, "coins": 499, "login_last": save.today()}
	save._restore(JSON.parse_string(JSON.stringify(legacy)))
	check(save.seals_left() == 11 and save.data.coins == 499 and not save.ritual_ready(save.data.login_last), "migration preserves old rewards and attributes one current crack")
	save.record_win(49, 1, 100)
	save.record_win(50, 1, 100)
	check(save.seals_left() == 10, "migrated W5 closes with ten seals left")
	save.record_matches([3, 0, 0, 0, 0, 0], 1)
	check(save._dirty and save.data.match_total == 1, "visible wave updates memory without a save")
	save.flush_matches()
	check(not save._dirty, "flush at a checkpoint clears the dirty flag")
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	save.set_setting("reduce_flash", true)
	app.go("level", {"n": 60}, false)
	var level = app.screen
	while not level._playing:
		await process_frame
	for cue in ["crash", "tear", "lowres", "palette"]:
		app.glitch(cue)
		check(app.glitch_mat.get_shader_parameter("block") == 1.0 and app.glitch_mat.get_shader_parameter("jitter") == 0.0, "reduced cue keeps only world tint: " + cue)
	var v = level.board_view.views.values()[0]
	v.flash_missing()
	level.board_view.shake(14.0)
	check(v.checker == 0.0 and level.board_view._shake == 0.0, "no checker flash or shake")
	level._temper_shown = true
	level.idle = 30.0
	level.def.goals = [{"type": "score", "target": 1}]
	for i in 1500:
		await process_frame
		if level._refusals > 0 and level._playing:
			break
	check(level._refusals == 1 and level.session.score > 0 and level.session.moves_made == 0, "refusal makes a witnessed match without spending a move")
	check(level.shown_score == level.session.score and level.session.state == "playing" and not save.is_cleared(60), "it can meet the goal but cannot break the last seal by itself")
	app.go("finale", {}, false)
	var finale = app.screen
	finale._orient(8.0)
	check(finale.flipped and is_equal_approx(finale.stage.rotation, PI), "physical flip enrolls the board")
	finale._orient(0.0)
	check(is_equal_approx(finale.stage.rotation, PI), "flat sensor reading preserves orientation")
	finale._orient(-8.0)
	check(is_zero_approx(finale.stage.rotation), "turning upright makes the board readable again")
	app.queue_free()
	await process_frame
	await process_frame
	root.get_node("Sfx").shutdown()
