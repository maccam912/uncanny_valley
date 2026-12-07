extends "res://tests/test_base.gd"

var app
var save
var level


func run() -> void:
	save = root.get_node("Save")
	var director = root.get_node("Director")
	var schedule := {8: "paper_lift", 18: "borrowed_blink", 24: "screen_seam"}
	for n in range(1, Levels.COUNT + 1):
		var beat: String = director.beat_for(n)
		if schedule.has(n) or beat in schedule.values():
			check(beat == schedule.get(n, ""), "rare screen beat scheduled on board %d" % n)
	for beat in schedule.values():
		check(not director.AMBIENT_COOLDOWNS.has(beat), "ordinary play cannot roll " + beat)

	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	_sample_decoder_bursts()
	await _map_and_loading_signal()
	await _entry_incidents()
	# An existing player can see an earlier beat by replaying its board.
	save._restore({"unlocked": 24, "cleared": range(1, 24)})
	await _open_level(8)
	level.def.goals = [{"type": "score", "target": 1}]
	level.session.moves_left = 1
	_swap()
	await _until(func(): return app.screen_beat_active(), "results image loses a region")
	var cont: Button = app.popup_root.find_child("Continue", true, false)
	check(cont != null and cont.disabled and save.beat_seen("paper_lift"), "decoder fault plays once before Continue")
	await _until(func(): return cont != null and not cont.disabled, "results can continue")
	check(not app.screen_beat_active() and not app.glitch_rect.visible, "ordinary picture returns after the decoder recovers")

	await _open_level(18)
	level.def.goals = [{"type": "score", "target": 999999}]
	save.set_setting("reduce_flash", true)
	_swap()
	await _until(func(): return not level.board_view.busy, "reduced-flashing swap finishes")
	check(level.board_view.input_enabled and not app.screen_beat_active(), "reduced flashing adds no input hold or screen material")

	save.set_setting("reduce_flash", false)
	# Exercise restoration with a tint already in use, as in the later worlds.
	app.set_persistent_tint(0.18)
	var contact := _swap()
	await _until(func(): return app.screen_beat_active(), "a player match triggers the blink")
	_check_contact("borrowed_blink", contact)
	app.glitch("tear")
	await create_timer(0.2, false).timeout
	var phase = app.glitch_rect.material.get_shader_parameter("phase")
	check(phase != null and phase > 0.0 and phase < 1.0, "the blink progresses on the rendered material")
	check(app.screen_beat_active() and not level.board_view.input_enabled, "an ambient tear cannot interrupt the blink")
	await _until(func(): return level.board_view.input_enabled, "next swap available after blink")
	check(app.glitch_rect.material == app.glitch_mat and app.glitch_rect.visible and is_equal_approx(app.glitch_mat.get_shader_parameter("true_palette"), 0.18), "world tint returns after the blink")

	await _open_level(24)
	contact = _swap()
	await _until(func(): return app.screen_beat_active(), "the next chapter beat reaches a level 24 save")
	_check_contact("screen_seam", contact)
	level.on_back()
	check(app.has_popup() and not app.glitch_rect.visible, "opening pause immediately clears the seam")
	app.popup_root.get_child(-1).finish("quit")
	await _until(func(): return app.screen_name == "map" and not paused, "quitting during a screen beat reaches the map")
	check(not app.screen_beat_active(), "the map starts without a leftover effect")

	save._restore(JSON.parse_string(JSON.stringify(save.data)))
	for beat in schedule.values():
		check(save.beat_seen(beat) and not app.play_screen_beat(beat), "a witnessed " + beat + " remains spent after reload")
	save._restore({"ending": "out"})
	for n in schedule:
		check(director.beat_for(n) == "" and not app.play_screen_beat(schedule[n]), "postgame suppresses " + schedule[n])
	app.queue_free()
	await process_frame
	await process_frame
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/ui/art.gd").get("_decode_materials").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()


func _sample_decoder_bursts() -> void:
	var layer = app.display_signal
	layer.set_page(30, false)
	layer._rng.seed = 170328
	layer.start_play()
	var layouts := {}
	var modes := {}
	var short_holds := 0
	var long_holds := 0
	var independent_changes := 0
	var growing_trails := 0
	var shortest_gap := INF
	var longest_gap := 0.0
	for burst in 400:
		var gap: float = layer._phase_duration
		shortest_gap = minf(shortest_gap, gap)
		longest_gap = maxf(longest_gap, gap)
		layer._advance_clock(gap - layer.elapsed + 0.001)
		layouts[hash(layer._regions.slice(0, layer._count))] = true
		var held := PackedFloat32Array()
		held.resize(layer._count)
		while not layer.readable():
			var before: PackedVector4Array = layer._motions.duplicate()
			layer._advance_clock(1.0 / 60.0)
			var changes := 0
			for i in layer._count:
				modes[int(before[i].w)] = true
				held[i] += 1.0 / 60.0
				if before[i] == layer._motions[i]:
					continue
				changes += 1
				if held[i] < 0.2:
					short_holds += 1
				if held[i] > 0.9:
					long_holds += 1
				held[i] = 0.0
				if int(before[i].w) == layer.Fault.PASTE_TRAIL and layer._motions[i].z == before[i].z + 1:
					growing_trails += 1
			if changes > 0 and changes < layer._count:
				independent_changes += 1
	check(shortest_gap >= 12.0 and longest_gap - shortest_gap > 4.0, "varied bursts leave twelve clear seconds or more")
	check(layouts.size() >= 390 and modes.size() == layer.Fault.size(), "four hundred bursts vary their layouts and sample every fault")
	check(short_holds > 0 and long_holds > 0 and independent_changes > 0 and growing_trails > 0,
		"individual faults hang or cut short and paste trails grow in place")


func _map_and_loading_signal() -> void:
	var signal_layer = app.display_signal
	save.data.unlocked = 28
	app.go("map", {}, false)
	await create_timer(0.8).timeout
	check(signal_layer.output.visible, "the map route shares the decoder burst on arrival")
	var map_peak: float = signal_layer.decoder.get_shader_parameter("damage")
	await create_timer(2.0).timeout
	check(not signal_layer.output.visible, "the path becomes readable for navigation")
	app.go("level", {"n": 28}, false)
	await create_timer(0.8).timeout
	check(not app.screen._playing and signal_layer.output.visible, "the decoder reaches the loading tip")
	check(is_equal_approx(signal_layer.decoder.get_shader_parameter("damage"), map_peak), "the path and tip show the same peak damage")
	await create_timer(1.0).timeout
	check(not app.screen._playing and not signal_layer.output.visible, "the tip recovers while the card is still up")
	await _until(func(): return app.screen._playing, "the loading card gives way to the board")
	save.data.unlocked = 1


func _entry_incidents() -> void:
	var director = root.get_node("Director")
	for n in range(1, Levels.COUNT + 1):
		save.set_setting("reduce_flash", n % 2 == 0)
		await _open_level(n)
		var fault = level.board_view.fault
		if n <= 3:
			check(fault.serial == 0 and not level.seal_label.visible and level._incident.is_empty(), "clean opening board %d" % n)
		else:
			var authored: Dictionary = director.incident(n)
			check(fault.serial == 1 and fault.mark == authored.mark and level.nibs.bubble_label.text == authored.line,
				"entry fault and Nibs's reaction appear before the first swap on %d" % n)
			if n in [4, 7]:
				check(fault._tiles.is_empty() and fault.reveal == 0.0, "the opening dropout recovers before the guide apologizes on %d" % n)
			else:
				check(not fault._tiles.is_empty() and fault._tiles.front().material == fault.plate,
					"the visible fault is applied to a real tile, including in reduced mode on %d" % n)
		if n == 28:
			level.def.goals = [{"type": "score", "target": 999999}]
			# A move in the clear interval must not summon another row fault.
			level._plan.undo = false
			_swap()
			await _until(func(): return level._playing, "the late match settles")
			check(fault.serial == 1 and app.decoder_readable(), "the player gets a clear look after a late swap")
			while app.display_signal.elapsed < 11.9:
				if app.display_signal.output.visible or not app.decoder_readable():
					check(false, "the late board stays clear for a full planning interval")
					break
				await process_frame
			await _until(func(): return fault.serial == 2, "the next decoder burst also corrupts a row")
			check(not app.decoder_readable() and level.board_view.input_enabled, "input stays live during damage")
			var material: ShaderMaterial = app.display_signal.decoder
			var regions: PackedVector4Array = material.get_shader_parameter("regions")
			var motions: PackedVector4Array = material.get_shader_parameter("motions")
			await create_timer(0.5).timeout
			check(float(material.get_shader_parameter("opacity")) <= 0.45 and material.get_shader_parameter("regions") == regions
					and material.get_shader_parameter("motions") == motions,
				"Reduce flashing uses a translucent stationary packet pattern")
			await create_timer(2.0).timeout
			check(app.decoder_readable() and not app.display_signal.output.visible, "the decoder releases the whole display")
	save.set_setting("reduce_flash", false)


func _open_level(n: int) -> void:
	app.go("level", {"n": n}, false)
	level = app.screen
	await _until(func(): return level._playing and level.board_view.input_enabled, "board %d ready for a move" % n)
	check(not app.screen_beat_active(), "opening board %d keeps the picture still" % n)


func _swap() -> Vector2:
	var move: Dictionary = level.session.board.find_moves()[0]
	var board = level.board_view
	var position: Vector2 = board.get_global_transform_with_canvas() * board.center(move.b)
	board.swap_requested.emit(move.a, move.b)
	return position / root.get_visible_rect().size


func _check_contact(beat: String, expected: Vector2) -> void:
	var material: ShaderMaterial = app.glitch_rect.material
	check(material.shader.resource_path.get_file() == beat + ".gdshader" and save.beat_seen(beat), beat + " uses its own material on a real match")
	if app.screen_beat_active():
		var actual: Vector2 = material.get_shader_parameter("contact")
		check(actual.is_equal_approx(expected), beat + " tracks the destination tile")


func _until(condition: Callable, description: String) -> void:
	for frame in 2400:
		if condition.call():
			return
		await process_frame
	check(false, description)
