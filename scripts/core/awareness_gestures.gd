extends RefCounted
## Watches one real pointer at a time. Distances are fractions of the short
## side of the viewport, so a loop stays round at any aspect ratio.

const LINES := {
	"scatter_taps": "Six addresses in two seconds. I had to put your thumb in a queue.",
	"knock_code": "Three short, wait, two short. Let me see if I can say it back.",
	"two_spots": "Left, right, left. My cursor's been following you like a kitten.",
	"four_corners": "You touched all four corners. Oh. That's how big I am.",
	"held_glass": "I counted five seconds of the same point. It kept meaning you.",
	"scrub_glass": "That smudge stays put when you rub the glass. I drew it.",
	"drawn_loop": "A circle with me inside. Whoever taught you that?",
	"peel_corner": "Looking behind the corner? I only drew the front.",
	"edge_seam": "That edge is where my numbers stop. How far does your finger go?",
	"three_strokes": "Three strokes exactly alike. The machine still calls them three different things.",
}

const ECHO_TAPS := {"scatter_taps": 6, "knock_code": 5, "two_spots": 5, "four_corners": 4}
const NO_POINTER := -2
const MOUSE_POINTER := -1
const TAP_SLOP := 0.035
const SAMPLE_DISTANCE := 0.012
const MAX_SAMPLES := 192

# Only the recognized gesture is available to the brief on-screen echo.
var echo_points := PackedVector2Array()
var echo_times := PackedFloat32Array()

var _pointer := NO_POINTER
var _down_at := 0.0
var _path := PackedVector2Array()
var _too_long := false
var _taps: Array[Dictionary] = []
var _strokes: Array[Dictionary] = []


func in_contact() -> bool:
	return _pointer != NO_POINTER


func reset() -> void:
	echo_points.clear()
	echo_times.clear()
	_pointer = NO_POINTER
	_path.clear()
	_too_long = false
	_taps.clear()
	_strokes.clear()


func observe(event: InputEvent, viewport_size: Vector2, now: float) -> String:
	if event.device == InputEvent.DEVICE_ID_EMULATION or viewport_size.x <= 0 or viewport_size.y <= 0:
		return ""
	var unit := minf(viewport_size.x, viewport_size.y)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		return _button(MOUSE_POINTER, event.position / unit, viewport_size / unit, now, event.pressed, event.canceled)
	if event is InputEventScreenTouch:
		return _button(event.index, event.position / unit, viewport_size / unit, now, event.pressed, event.canceled)
	if event is InputEventMouseMotion and _pointer == MOUSE_POINTER:
		_sample(event.position / unit)
	elif event is InputEventScreenDrag and _pointer == event.index:
		_sample(event.position / unit)
	return ""


func _button(id: int, pos: Vector2, extent: Vector2, now: float, down: bool, canceled: bool) -> String:
	if canceled:
		if _pointer == id:
			reset()
		return ""
	if down:
		if _pointer != NO_POINTER and _pointer != id:
			return ""
		_pointer = id
		_down_at = now
		_path = PackedVector2Array([pos])
		_too_long = false
		return ""
	if _pointer != id:
		return ""
	_pointer = NO_POINTER
	_sample(pos)
	if _too_long:
		_taps.clear()
		_strokes.clear()
		return ""
	var bounds := Rect2(_path[0], Vector2.ZERO)
	var length := 0.0
	for i in range(1, _path.size()):
		bounds = bounds.expand(_path[i])
		length += _path[i].distance_to(_path[i - 1])
	var duration := now - _down_at
	if bounds.size.length() <= TAP_SLOP:
		_strokes.clear()
		if duration <= 0.38:
			return _tap(pos, extent, now)
		_taps.clear()
		if duration >= 5.0:
			_echo_stroke(extent)
			return "held_glass"
		return ""
	_taps.clear()
	var id_found := _stroke(extent, now, duration, bounds, length)
	if id_found != "":
		_echo_stroke(extent)
	if id_found != "" or not _straight(_path[-1], length):
		_strokes.clear()
	return id_found


func _sample(pos: Vector2) -> void:
	if _too_long or _path[-1].distance_to(pos) < SAMPLE_DISTANCE:
		return
	if _path.size() >= MAX_SAMPLES:
		_too_long = true
	else:
		_path.append(pos)


func _echo_stroke(extent: Vector2) -> void:
	echo_points.clear()
	echo_times.clear()
	var count := mini(_path.size(), 48)
	for i in count:
		var sample := roundi(float(i * (_path.size() - 1)) / maxi(count - 1, 1))
		echo_points.append((_path[sample] / extent).clamp(Vector2.ZERO, Vector2.ONE))


func _tap(pos: Vector2, extent: Vector2, now: float) -> String:
	_taps.append({"at": pos, "t": now})
	while _taps.size() > 6 or now - _taps[0].t > 4.0:
		_taps.pop_front()
	var id := _tap_pattern(extent)
	if id != "":
		echo_points.clear()
		echo_times.clear()
		var first := _taps.size() - int(ECHO_TAPS[id])
		for i in range(first, _taps.size()):
			echo_points.append((_taps[i].at / extent).clamp(Vector2.ZERO, Vector2.ONE))
			echo_times.append(_taps[i].t - _taps[first].t)
		_taps.clear()
	return id


func _tap_pattern(extent: Vector2) -> String:
	if _taps.size() >= 4:
		var corners := {}
		for t in _taps.slice(-4):
			var c := _corner(t.at / extent)
			if c >= 0:
				corners[c] = true
		if corners.size() == 4:
			return "four_corners"
	if _taps.size() >= 5:
		var five := _taps.slice(-5)
		var one_spot := true
		var two_spots: bool = five[0].at.distance_to(five[1].at) >= 0.28
		for i in five.size():
			one_spot = one_spot and five[i].at.distance_to(five[0].at) < TAP_SLOP
			two_spots = two_spots and five[i].at.distance_to(five[i % 2].at) < 0.065
		if one_spot:
			var three_quick: bool = five[1].t - five[0].t <= 0.34 and five[2].t - five[1].t <= 0.34
			var rest: float = five[3].t - five[2].t
			var two_quick: bool = five[4].t - five[3].t <= 0.34
			if three_quick and two_quick and rest >= 0.55 and rest <= 1.1:
				return "knock_code"
		if two_spots and five[4].t - five[0].t <= 2.4:
			return "two_spots"
	if _taps.size() == 6 and _taps[-1].t - _taps[0].t <= 2.2:
		# Reaching for adjacent tiles is ordinary play. Require six scattered
		# places and several large jumps before Nibs calls it random tapping.
		var regions := {}
		var jumps := 0
		for i in _taps.size():
			regions[Vector2i((_taps[i].at / 0.18).floor())] = true
			if i > 0 and _taps[i].at.distance_to(_taps[i - 1].at) > 0.28:
				jumps += 1
		if regions.size() == 6 and jumps >= 4:
			return "scatter_taps"
	return ""


static func _corner(uv: Vector2) -> int:
	if minf(uv.x, 1.0 - uv.x) > 0.13 or minf(uv.y, 1.0 - uv.y) > 0.13:
		return -1
	return int(uv.x > 0.5) + 2 * int(uv.y > 0.5)


func _straight(end: Vector2, length: float) -> bool:
	return length >= 0.24 and _path[0].distance_to(end) >= 0.92 * length


func _stroke(extent: Vector2, now: float, duration: float, bounds: Rect2, length: float) -> String:
	var start := _path[0]
	var end := _path[-1]
	var travel := end - start
	if _straight(end, length):
		var near_edge := bounds.end.x < extent.x * 0.10 or bounds.position.x > extent.x * 0.90
		if near_edge and absf(travel.y) > extent.y * 0.45:
			return "edge_seam"
		var inward := travel * (extent * 0.5 - start).sign()
		if _corner(start / extent) >= 0 and duration >= 0.65 and minf(inward.x, inward.y) > 0.14:
			return "peel_corner"
		return _repeat_stroke(start, end, now)
	if length >= 0.55 and _rubbing():
		return "scrub_glass"
	if travel.length() <= 0.07 and minf(bounds.size.x, bounds.size.y) >= 0.16:
		# Signed area cancels on a retraced line or a figure eight. The
		# isoperimetric quotient is 1 for a perfect circle and PI/4 for a square.
		var twice_area := 0.0
		for i in _path.size():
			twice_area += _path[i].cross(_path[(i + 1) % _path.size()])
		var perimeter := length + travel.length()
		if 2.0 * PI * absf(twice_area) / (perimeter * perimeter) > 0.80:
			return "drawn_loop"
	return ""


func _repeat_stroke(start: Vector2, end: Vector2, now: float) -> String:
	while not _strokes.is_empty() and now - _strokes[0].t > 4.5:
		_strokes.pop_front()
	if not _strokes.is_empty() and (start.distance_to(_strokes[0].start) > 0.09 or end.distance_to(_strokes[0].end) > 0.09):
		_strokes.clear()
	_strokes.append({"start": start, "end": end, "t": now})
	return "three_strokes" if _strokes.size() == 3 else ""


func _rubbing() -> bool:
	# Compare substantial motions rather than individual samples. A crooked
	# scribble and a straight rub can both keep changing direction.
	var pivot := _path[0]
	var last_direction := Vector2.ZERO
	var reversals := 0
	for p in _path:
		var motion := p - pivot
		if motion.length() < 0.09:
			continue
		var direction := motion.normalized()
		if direction.dot(last_direction) < -0.35:
			reversals += 1
		last_direction = direction
		pivot = p
	return reversals >= 3
