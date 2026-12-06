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
	_nibs_lines(director, save)
	_tips_fit(director)
	_tip_rotation(director, save)
	await _rapid_swaps()


func _tips_fit(director) -> void:
	# The loading card's banner is 571 x 97 px. Every tip must fit inside it
	# at a readable size instead of spilling over the border.
	var ui = load("res://scripts/ui/ui.gd")
	var box := Vector2(840, 142) * 0.68
	var authored := {}
	for world_tips in director.TIPS:
		for t in world_tips:
			check(not authored.has(t), "loading tip is unique across worlds: " + t)
			authored[t] = true
			var l: Label = ui.body(t, 30, ui.INK)
			var size: int = ui.fit_text(l, box, 30, 18)
			var need: Vector2 = l.get_theme_font("font").get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, box.x, size)
			check(size >= 24 and need.y <= box.y, "tip fits its banner at %dpx: %s" % [size, t])
			l.free()


func _tip_rotation(director, save) -> void:
	var original: Dictionary = save.data.duplicate(true)
	for world in range(1, director.TIPS.size()):
		var pool: Array = director.TIPS[world]
		check(pool.size() >= 10, "world %d can cover its ten boards without repeating a tip" % world)
		save._restore({})  # Existing saves can predate tip history.
		var source = director
		var restarted = director.get_script().new()
		var seen := {}
		var recent: Array[String] = []
		for i in pool.size() + 6:
			if i == pool.size() / 2:
				source.tip(2 if world == 1 else 1)  # Revisit a different chapter.
				save._restore(JSON.parse_string(JSON.stringify(save.data)))
				source = restarted
			source.begin_level((world - 1) * 10 + 1)  # Retry the same board.
			var chosen: String = source.tip(world)
			check(pool.has(chosen), "world %d deals its own tone" % world)
			if i < pool.size():
				check(not seen.has(chosen), "a fresh tip remains in the world %d deck: %s" % [world, chosen])
				seen[chosen] = true
			check(not recent.has(chosen), "the last six tips stay out of rotation across reshuffles: " + chosen)
			recent.append(chosen)
			if recent.size() > 6:
				recent.pop_front()
		restarted.free()
	save._restore(original)


func _nibs_lines(director, save) -> void:
	# A player on W2 used to hear "Your best score is ... I remember." at the
	# start of level after level. It is a slip: once per save, then gone.
	save.data.best_score = 4200
	var heard := 0
	var previous := ""
	for i in 40:
		var s: String = director.line(2, "start")
		check(s != previous, "W2 start line never repeats back to back")
		previous = s
		if s.contains("I remember"):
			heard += 1
	check(heard == 1, "best-score line said once, heard %d" % heard)
	# Every line in a pool comes round before any repeats.
	var seen := {}
	for i in director.LINES[4].start.size():
		seen[director.line(4, "start")] = true
	check(seen.size() == director.LINES[4].start.size(), "W4 start lines all dealt before a repeat")


func _rapid_swaps() -> void:
	# This player makes a new move as soon as each animation finishes. The
	# W3-3 display slip must arrive even if they never pause to look for a move.
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	for n in [3, 23]:
		await _play_until_cue(app, n)
	for n in [11, 12]:
		await _idle_temper(app, n)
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


func _idle_temper(app, n: int) -> void:
	# From W2-2 Nibs loses its temper if the player sits idle, then covers for
	# it and is back to normal. Before that it only asks if you're there.
	app.go("level", {"n": n}, false)
	await process_frame
	var level = app.screen
	for frame in 900:
		if level._playing and not level.board_view.busy:
			break
		await process_frame
	level.idle = 60.0
	var snapped := false
	for frame in 30:
		await process_frame
		snapped = snapped or level.nibs.anger > 0.0
	check(snapped == (n >= 12), "level %d idle temper shows: %s" % [n, snapped])
	if not snapped:
		return
	check(level.nibs.bubble_label.text != level.nibs.bubble_label.text.to_upper(), "the plush slips without an early hostile subtitle")
	for frame in 150:
		await process_frame
	check(level.nibs.anger == 0.0 and level.nibs.self_modulate == Color.WHITE, "the face snaps back")
	check(level._temper_shown and level.nibs.bubble_label.text != level.nibs.bubble_label.text.to_upper(), "a cover line follows")
	level.idle = 60.0
	for frame in 30:
		await process_frame
		check(level.nibs.anger == 0.0, "one idle temper per level")
