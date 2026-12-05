extends "res://tests/test_base.gd"
## Play the penultimate tile through the UI, then exercise the actual last-cell
## choice. The suite uses fixed FPS. --realtime-finale runs one wall-clock wait.

var app
var save
var scene


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	if OS.get_cmdline_user_args().has("--realtime-finale"):
		await _enter_wait(0)
		var corner := Vector2(10, 10)
		_mouse(corner, true)
		await create_timer(1.0).timeout
		var start := Time.get_ticks_msec()
		_mouse(corner, false)
		while scene._waiting and Time.get_ticks_msec() - start < 66000:
			await process_frame
		var seconds := (Time.get_ticks_msec() - start) / 1000.0
		print("Last seal closed after %.2f real seconds" % seconds)
		check(not scene._waiting and seconds >= 59.9, "a real minute of stillness closed the last seal")
		await create_timer(4.5).timeout
		check(app.screen_name == "ending" and save.data.ending == "never", "quiet ending after the real-time wait")
	else:
		await _enter_wait(4, true)
		await _interrupt_wait()
		await _expect_quiet_ending("sealed")
		await _enter_wait(0)
		await _expect_quiet_ending("never")
		await _enter_wait(0)
		var last := _cell(FinaleBoard.LAST_CELL)
		_mouse(last, true)
		_mouse(last, false)
		await create_timer(4.5).timeout
		check(app.screen_name == "ending" and save.data.ending == "out", "choosing the final socket releases it")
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


func _enter_wait(consent: int, hold_placement := false) -> void:
	save.data = save.defaults()
	save.data.consent = consent
	save.data.finale_board = FinaleBoard.BOARDS - 1
	save.data.settings.skip_flip = true
	app.go("finale", {}, false)
	await process_frame
	scene = app.screen
	var f: FinaleBoard = scene.f
	var next := Vector2i(FinaleBoard.COLS - 1, FinaleBoard.ROWS - 1)
	for p in f.empty_cells():
		if p != next and p != FinaleBoard.LAST_CELL:
			f.grid[p.x][p.y] = _safe_kind(f, p)
	f.tray[0] = _safe_kind(f, next)
	scene._refresh()
	var point := _cell(next)
	_mouse(point, true)
	if not hold_placement:
		_mouse(point, false)
	for i in 120:
		await process_frame
		if scene._waiting and not scene.busy:
			break
	check(f.final_phase and scene._waiting, "penultimate placement starts the 59-seal decision")
	check(scene.seal_label.text.contains("59"), "the final decision starts with 59 seals")
	if hold_placement:
		await create_timer(1.5).timeout
		check(scene._wait >= 59.9, "a finger already on the board holds the newly armed wait")
		_mouse(point, false)


func _safe_kind(f: FinaleBoard, p: Vector2i) -> int:
	for kind in f.kinds:
		if not f.would_match(p, kind):
			return kind
	check(false, "fixture has a safe tile at %s" % p)
	return f.kinds[0]


func _cell(p: Vector2i) -> Vector2:
	return scene.grid_view.get_global_transform() * ((Vector2(p) + Vector2(0.5, 0.5)) * scene.cell)


func _interrupt_wait() -> void:
	var corner := Vector2(10, 10)
	await create_timer(2.0).timeout
	var before: float = scene._wait
	_mouse(corner, true)
	await create_timer(1.5).timeout
	check(scene._wait >= 59.9 and scene._wait > before, "pressing outside the socket resets and holds the wait")
	_mouse(corner, false)
	await create_timer(1.5).timeout
	check(scene._wait < 59.0, "the wait resumes when the mouse lifts")
	_touch(0, corner, true)
	_touch(1, corner + Vector2(30, 50), true)
	_touch(0, corner, false)
	await create_timer(2.0).timeout
	check(scene._wait >= 59.9, "a second finger still touching the screen holds the wait")
	_touch(1, corner + Vector2(30, 50), false)
	await create_timer(1.5).timeout
	check(scene._wait < 59.0, "the last finger has to lift")
	var remaining: float = scene._wait
	app.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var background: float = scene._wait
	await create_timer(62.0).timeout
	check(save.data.ending == "" and is_instance_valid(scene) and scene._waiting and scene._wait == background,
			"an entire minute outside the game cannot close the seal")
	app.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await create_timer(2.0).timeout
	check(scene._wait == background, "a notification shade can keep focus after the app resumes")
	app.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(is_instance_valid(scene) and is_equal_approx(scene._wait, remaining), "returning resumes the quiet time already earned")


func _expect_quiet_ending(expected: String) -> void:
	await create_timer(scene._wait - 1.0).timeout
	check(is_instance_valid(scene) and scene._waiting and save.data.ending == "", "59 seals hold until the full minute")
	await create_timer(5.5).timeout
	check(app.screen_name == "ending" and save.data.ending == expected, "quiet ending: " + expected)


func _mouse(point: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = point
	e.global_position = point
	root.push_input(e, true)


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.pressed = pressed
	e.position = point
	root.push_input(e, true)
