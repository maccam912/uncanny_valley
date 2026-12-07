extends RefCounted
## Short-lived observations from an interactive board. Gravity is in the phone's
## portrait coordinates. An unavailable sensor breaks every half-finished pose.

const GRAVITY_IDS := ["rocking_cradle", "under_the_glass", "wall_floor", "ceiling_view", "inverted_reader"]
const CLOCK_IDS := ["lost_yesterday", "wish_minute", "calendar_teeth"]
const LINES := {
	"rocking_cradle": "The little number goes left when you rock right. I named them the wrong way round.",
	"under_the_glass": "Face down, face up. The same shapes, even while nobody reads them.",
	"wall_floor": "The numbers say your floor is sideways. I'll take your word for it.",
	"ceiling_view": "For eight seconds I was looking straight up. You've picked me up again.",
	"inverted_reader": "You can read me upside down. It took me another alphabet to do that.",
	"lost_yesterday": "On your side it just became tomorrow. Which part of the board changed?",
	"wish_minute": "Eleven eleven. Four identical marks. Here that would earn you a Lantern.",
	"calendar_teeth": "Friday the thirteenth. A very good day to be a counting mistake.",
	"held_breath": "You came back to the same frame. I kept it warm in memory.",
	"countdown": "Four, three, two, one. I missed my cue. May we do zero again?",
}

enum Pose { BETWEEN, UPRIGHT, SIDEWAYS, INVERTED, FACE_UP, FACE_DOWN }

var _elapsed := 0.0
var _quiet := 0.0
var _touch_times: Array[float] = []
var _presses := 0
var _timing_line := ""
var _clock := {}
var _wish_offered := false
var _friday_offered := false
var _pose := Pose.BETWEEN
var _pose_age := 0.0
var _upright_at := -INF
var _covered_at := -INF
var _flat_at := -INF
var _pose_offered := false
var _inverted_taps := 0
var _rock_start := -INF
var _rock_side := 0
var _reversals := 0


func reset() -> void:
	_elapsed = 0.0
	_quiet = 0.0
	_touch_times.clear()
	_presses = 0
	_timing_line = ""
	_clock = {}
	_wish_offered = false
	_friday_offered = false
	_forget_motion()


func _forget_motion() -> void:
	_pose = Pose.BETWEEN
	_pose_age = 0.0
	_upright_at = -INF
	_covered_at = -INF
	_flat_at = -INF
	_pose_offered = false
	_inverted_taps = 0
	_rock_start = -INF
	_rock_side = 0
	_reversals = 0


func contact(now := -1.0) -> void:
	# Tap spacing uses real time, so a cascade between presses cannot make the
	# player seem to count faster. Only sampled, playable time counts as quiet.
	if now < 0.0:
		now = Time.get_ticks_msec() / 1000.0
	if _quiet >= 18.0 and not _touch_times.is_empty():
		_timing_line = "held_breath"
	_quiet = 0.0
	_flat_at = -INF
	_presses = mini(3, _presses + 1)
	_touch_times.append(now)
	if _touch_times.size() > 5:
		_touch_times.pop_front()
	if _touch_times.size() == 5:
		for i in 4:
			var gap := _touch_times[i + 1] - _touch_times[i]
			if absf(gap - (4 - i)) > 0.34:
				return
		_timing_line = "countdown"


func sample(delta: float, gravity: Vector3, local_time: Dictionary) -> String:
	if delta <= 0.0:
		return ""
	if delta > 0.75:
		# A delayed frame is not a continuous observation of a held pose.
		reset()
		return ""
	_elapsed += delta
	_quiet += delta
	var clock_line := _clock_event(local_time)
	var motion_line := _motion_event(delta, gravity)
	var timing_line := _timing_line
	_presses = 0
	_timing_line = ""
	if motion_line != "":
		return motion_line
	if clock_line != "":
		return clock_line
	return timing_line


func _clock_event(clock: Dictionary) -> String:
	var previous := _clock
	_clock = clock
	if clock.is_empty():
		return ""
	# Witness both sides of midnight on this board. Opening it at 00:00
	# cannot manufacture the missing observation.
	if clock.hour == 0 and clock.minute == 0 and clock.second == 0 and previous.get("hour") == 23:
		if previous.minute == 59 and previous.second == 59 and Time.get_unix_time_from_datetime_dict(clock) - Time.get_unix_time_from_datetime_dict(previous) == 1:
			return "lost_yesterday"
	if clock.hour == 11 and clock.minute == 11:
		if _presses > 0 and not _wish_offered:
			_wish_offered = true
			return "wish_minute"
	else:
		_wish_offered = false
	if clock.day == 13 and clock.weekday == Time.WEEKDAY_FRIDAY:
		if _presses > 0 and not _friday_offered:
			_friday_offered = true
			return "calendar_teeth"
	else:
		_friday_offered = false
	return ""


func _orientation(g: Vector3) -> Pose:
	if g.z < -0.90: return Pose.FACE_UP
	if g.z > 0.90: return Pose.FACE_DOWN
	if g.y < -0.72: return Pose.UPRIGHT
	if g.y > 0.72: return Pose.INVERTED
	if absf(g.x) > 0.85: return Pose.SIDEWAYS
	return Pose.BETWEEN


func _motion_event(delta: float, gravity: Vector3) -> String:
	if not gravity.is_finite() or gravity.length_squared() < 49.0 or gravity.length_squared() > 169.0:
		_forget_motion()
		return ""
	var g := gravity.normalized()
	var next_pose := _orientation(g)
	if next_pose != _pose:
		_pose = next_pose
		_pose_age = 0.0
		_pose_offered = false
		_inverted_taps = 0
	_pose_age += delta

	match _pose:
		Pose.FACE_DOWN:
			if _pose_age >= 2.0:
				_covered_at = _elapsed
				_flat_at = -INF
		Pose.FACE_UP, Pose.UPRIGHT:
			if _pose_age >= 0.375 and _elapsed - _covered_at <= 4.0:
				_covered_at = -INF
				return "under_the_glass"
			if _pose == Pose.FACE_UP and _pose_age >= 8.0 and _quiet >= 8.0:
				_flat_at = _elapsed
			elif _pose == Pose.UPRIGHT and _pose_age >= 0.375:
				_upright_at = _elapsed
				if _elapsed - _flat_at <= 4.0:
					_flat_at = -INF
					return "ceiling_view"
		Pose.SIDEWAYS:
			if not _pose_offered and _pose_age >= 3.5 and _elapsed - _upright_at <= 8.0:
				_pose_offered = true
				return "wall_floor"
		Pose.INVERTED:
			if not _pose_offered and _pose_age >= 0.75:
				_inverted_taps += _presses
				if _inverted_taps >= 3:
					_pose_offered = true
					return "inverted_reader"
	return _rocking(g)


func _rocking(g: Vector3) -> String:
	# Ignore pitch, full turns and tiny tremors. Look for alternating banks
	# while the top edge of the phone is still above the bottom edge.
	if absf(g.x) < 0.46 or g.y > -0.46:
		return ""
	var side := -1 if g.x < 0.0 else 1
	if _elapsed - _rock_start > 4.0:
		_rock_start = _elapsed
		_rock_side = side
		_reversals = 0
	elif side != _rock_side:
		_rock_side = side
		_reversals += 1
		if _reversals >= 3:
			_rock_start = -INF
			return "rocking_cradle"
	return ""
