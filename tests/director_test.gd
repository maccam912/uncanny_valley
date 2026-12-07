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

	for n in range(1, Levels.COUNT + 1):
		var entry: Dictionary = director.incident(n)
		if n <= 3:
			director.begin_level(n)
			director.tick(n, 300.0)
			check(entry.is_empty() and director.beat_for(n).is_empty(), "board %d starts clean" % n)
			for id in director.FIRST:
				check(not director.unlocked(id, n), "board %d keeps %s off" % [n, id])
		else:
			check(entry.has("effect") and entry.has("line") and entry.has("mark"), "board %d has a visible fault and its own explanation" % n)
			check(director.ambient_rate(n) >= director.ambient_rate(n - 1), "fault rate accumulates at board %d" % n)
		check(director.tip_for_level(n) == director.FIRST_TIP[n - 1], "the first visit loads the clue authored for board %d" % n)

	# Fixed polling order mirrors the screen. The first checker flash used
	# to take every budget point, starving the other visual and audio cues.
	director.begin_level(23)
	var seen := {}
	for second in 600:
		director.tick(23, 1.0)
		var fired := 0
		for id in director.AMBIENT_COOLDOWNS:
			if director.roll(id, 23):
				seen[id] = true
				fired += 1
		check(fired <= 1, "one cue per offer")
	for id in director.AMBIENT_COOLDOWNS:
		check(seen.has(id), "Stitchwood offered " + id)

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
	for world_tips in [director.FIRST_TIP] + director.TIPS:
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
		check(pool.size() >= Levels.PER_WORLD, "world %d can cover its five boards without repeating a tip" % world)
		save._restore({})  # Existing saves can predate tip history.
		var source = director
		var restarted = director.get_script().new()
		var seen := {}
		var recent: Array[String] = []
		for i in pool.size() + 6:
			if i == pool.size() / 2:
				recent.append(source.tip(2 if world == 1 else 1))  # Revisit a different chapter.
				if recent.size() > 6:
					recent.pop_front()
				save._restore(JSON.parse_string(JSON.stringify(save.data)))
				source = restarted
			source.begin_level((world - 1) * Levels.PER_WORLD + 1)  # Retry the same board.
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
	# The player starts as soon as input opens. They can still see the exact
	# fault and hear its interpretation on every post-tutorial board.
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	for n in [1, 2, 3, 4, 8, 17, 24, 30]:
		app.go("level", {"n": n}, false)
		var level = app.screen
		for frame in 900:
			if level._playing:
				break
			await process_frame
		check(level._playing, "board %d reaches normal input" % n)
		check((level.board_view.fault.serial == 0) == (n <= 3), "the entry fault first appears on board four")
		if n > 3:
			var incident: Dictionary = root.get_node("Director").incident(n)
			check(level.board_view.fault.mark == incident.mark and level.nibs.bubble_label.text == incident.line,
					"the mark and the spoken interpretation agree on board %d" % n)
		if n == 2:
			var at := Levels.LESSON_LANTERN
			var session: LevelSession = level.session
			await level._on_swap(at, at)
			check(session.state == "won" and session.player_matched and session.moves_made == 1,
					"the first Lantern tap teaches firing and makes a real three-tile match")
			app.go("map", {}, false)
		await process_frame
	app.queue_free()
	await process_frame
	await process_frame
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_decode_materials").clear()
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()
	await process_frame
