extends "res://tests/test_base.gd"

const Gestures := preload("res://scripts/core/awareness_gestures.gd")
const SCREEN := Vector2(720, 1280)
var watcher := Gestures.new()
var mouse := false
var display_scale := 1.0
var device := 0


func run() -> void:
	check(Gestures.LINES.size() == 10, "ten authored gestures")
	for use_mouse in [true, false]:
		mouse = use_mouse
		display_scale = 1.0 if mouse else 0.5
		_tap_patterns()
		_stroke_patterns()
		_false_positives()


func _tap_patterns() -> void:
	var spot := Vector2(340, 760)
	_check_result("knock_code", _tap_series([spot, spot, spot, spot, spot], [0.0, 0.2, 0.4, 1.2, 1.4]))
	check(watcher.echo_times.size() == 5 and is_equal_approx(watcher.echo_times[3], 1.2), "knock preserves its original rest")
	check(watcher.echo_points[0].is_equal_approx(spot / SCREEN), "contact echo is viewport relative")
	var other := Vector2(600, 550)
	_check_result("two_spots", _tap_series([spot, other, spot, other, spot], [0.0, 0.3, 0.6, 0.9, 1.2]))
	_check_result("four_corners", _tap_series([Vector2(36, 48), Vector2(680, 46), Vector2(680, 1200), Vector2(30, 1210)], [0, 0.6, 1.3, 2.2]))
	_check_result("scatter_taps", _tap_series([spot, Vector2(60, 930), Vector2(450, 300), Vector2(600, 740), Vector2(200, 280), Vector2(250, 950)], [0, 0.3, 0.6, 0.9, 1.2, 1.5]))


func _stroke_patterns() -> void:
	var spot := Vector2(340, 700)
	watcher.reset()
	_button(true, spot, 1.0)
	check(watcher.in_contact(), "press opens a gesture")
	_check_result("held_glass", _button(false, spot, 6.5))
	check(watcher.echo_points.size() == 1 and not watcher.in_contact(), "fingerprint on release")
	_check_result("scrub_glass", _new_stroke([spot, spot + Vector2(180, 5), spot, spot + Vector2(150, -4), spot, spot + Vector2(130, 0)]))
	_check_result("scrub_glass", _new_stroke([spot, spot + Vector2(160, 110), spot + Vector2(30, 80), spot + Vector2(140, -45), spot + Vector2(-65, 25)]))
	var circle: Array[Vector2] = []
	for i in 81:
		circle.append(spot + Vector2.from_angle(i * TAU / 80.0) * 118)
	_check_result("drawn_loop", _new_stroke(circle))
	check(watcher.echo_points.size() == 48 and watcher.echo_points[0].is_equal_approx(watcher.echo_points[-1]), "loop echoes its shape with bounded samples")
	_check_result("peel_corner", _new_stroke([Vector2(695, 1240), Vector2(605, 1130), Vector2(520, 1010)]))
	_check_result("edge_seam", _new_stroke([Vector2(30, 900), Vector2(31, 700), Vector2(28, 470), Vector2(32, 270)]))
	watcher.reset()
	for i in 3:
		var id := _stroke([spot, spot + Vector2(210, 12)], i * 1.2, 0.8)
		if i < 2:
			check(id == "", "one ordinary long swipe stays quiet")
		else:
			_check_result("three_strokes", id)


func _false_positives() -> void:
	var spot := Vector2(350, 750)
	check(_tap_series([spot, spot, spot, spot, spot], [0, 0.2, 0.4, 0.6, 0.8]) == "", "tapping a single tile is not the secret knock")
	check(_tap_series([spot, Vector2(500, 580), spot, Vector2(500, 580), spot], [0, 1, 2, 3, 4]) == "", "patient alternating selections stay quiet")
	check(_new_stroke([spot, spot + Vector2.RIGHT * 72]) == "", "ordinary match swipe stays quiet")
	check(_new_stroke([spot, spot + Vector2(200, 0), spot + Vector2(200, 200), spot + Vector2(0, 200), spot]) == "", "a square is not a circle")
	watcher.reset()
	_button(true, spot, 0.0)
	watcher.reset()
	check(_button(false, spot, 8.0) == "", "a release after a screen change is ignored")
	_button(true, spot, 0.0)
	check(_button(false, spot, 6.0, true) == "" and not watcher.in_contact(), "native cancellation discards long hold")
	if not mouse:
		_button(true, spot, 0.0)
		var second := InputEventScreenTouch.new()
		second.index = 1
		second.position = spot * display_scale
		watcher.observe(second, SCREEN * display_scale, 6.0)
		check(watcher.in_contact(), "another finger lifting cannot complete the primary gesture")
	watcher.reset()
	device = InputEvent.DEVICE_ID_EMULATION
	_button(true, spot, 0.0)
	check(not watcher.in_contact(), "emulated pointer never duplicates native input")
	device = 0


func _check_result(expected: String, actual: String) -> void:
	check(actual == expected and Gestures.LINES.has(actual), "recognized " + expected)
	check(not watcher.echo_points.is_empty(), "captured " + expected + " for playback")


func _tap_series(points: Array, times: Array) -> String:
	watcher.reset()
	var id := ""
	for i in points.size():
		_button(true, points[i], times[i])
		id = _button(false, points[i], times[i] + 0.04)
	return id


func _new_stroke(points: Array) -> String:
	watcher.reset()
	return _stroke(points, 0.0, 1.0)


func _stroke(points: Array, start: float, duration: float) -> String:
	_button(true, points[0], start)
	for i in range(1, points.size()):
		var ev: InputEvent = InputEventMouseMotion.new() if mouse else InputEventScreenDrag.new()
		ev.position = points[i] * display_scale
		watcher.observe(ev, SCREEN * display_scale, start + duration * i / points.size())
	return _button(false, points[-1], start + duration)


func _button(down: bool, position: Vector2, now: float, canceled := false) -> String:
	var ev: InputEvent
	if mouse:
		ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
	else:
		ev = InputEventScreenTouch.new()
	ev.device = device
	ev.pressed = down
	ev.canceled = canceled
	ev.position = position * display_scale
	return watcher.observe(ev, SCREEN * display_scale, now)
