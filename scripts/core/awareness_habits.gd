extends RefCounted
## Tracks what the player chose on this board, before gravity changes the tiles.
## A match here is only a candidate. The awareness node decides whether to speak.

const LINES := {
	"bad_seam": "I checked that pair three times too. The answer stays zero.",
	"three_walls": "You tried three edges. I spent rather longer on the fourth.",
	"follow_the_arrow": "Three of my arrows, three of your choices. The register can tell the difference.",
	"snub_the_arrow": "Three times you found a better move than my arrow. May I keep those?",
	"wind_the_board": "Up, right, down, left. You've written a little loop with your hand.",
	"edge_walker": "Three sides in three moves. Are you measuring the window?",
	"eye_picker": "You keep picking the eyes first. Shall I put them nearer the top?",
	"cellar_power": "I kept that power-up's address while everything around it fell. So did you.",
	"short_fuses": "Two power-ups in two taps. You found the loud part.",
	"same_passenger": "You followed one tile through two addresses. That used to take me days.",
}

var _failed_pair := Rect2i()
var _same_failures := 0
var _exit_sides := {}
var _hint: Array[Vector2i] = []
var _hint_presses: Array[Vector2i] = []
var _hint_first_press_ms := 0
var _hint_streak := 0  # Positive for following the arrow, negative for ignoring it.
var _prev_dir := Vector2i.ZERO
var _turn_streak := 0  # Signed count of consecutive quarter-turns in the same direction.
var _rails: Array[Vector2i] = []
var _eye_streak := 0
var _previous_tile := -1
var _previous_power_tap := false
var _turn := 0
var _power_births := {}  # Surviving player-made specials, keyed by tile ID, even after a fall.


func note_hint(a: Vector2i, b: Vector2i) -> void:
	_hint.assign([a, b])
	_hint_presses.clear()


func note_press(cell: Vector2i, now_ms: int) -> void:
	if _hint.is_empty():
		return
	# BoardView dismisses the arrow on press. Allow the swipe that starts
	# there, or two neighboring taps that make one swap.
	if cell.x < 0 or _hint_presses.size() >= 2:
		clear_hint()
	elif _hint_presses.is_empty():
		_hint_first_press_ms = now_ms
		_hint_presses.append(cell)
	elif (cell - _hint_presses[0]).length_squared() == 1:
		_hint_presses.append(cell)
	else:
		clear_hint()


func clear_hint() -> void:
	_hint.clear()
	_hint_presses.clear()
	_hint_streak = 0


func record(a: Vector2i, b: Vector2i, source: Dictionary, result: Dictionary, board_size: Vector2i, now_ms: int) -> String:
	if not result.ok:
		clear_hint()
		return _failed_move(a, b, result.reason, board_size)
	_same_failures = 0
	_exit_sides.clear()
	_turn += 1
	var hint := _answer_hint(a, b, now_ms)
	var compass := _turn_compass(b - a)
	var rail := _along_rail(a, b, board_size)
	var tapped_power := a == b
	var old_power := tapped_power and _turn - int(_power_births.get(source.id, _turn)) >= 4
	var two_taps := tapped_power and _previous_power_tap
	var same_piece: bool = not tapped_power and _previous_tile == source.id
	_previous_power_tap = tapped_power
	_previous_tile = -1 if tapped_power else int(source.id)
	if not tapped_power and source.kind == Board.EYE and source.special == Board.Special.NONE and not source.real:
		_eye_streak += 1
	else:
		_eye_streak = 0
	for step in result.steps:
		for tile in step.cleared:
			_power_births.erase(tile.id)
		for tile in step.created:
			_power_births[tile.id] = _turn
	if old_power:
		return "cellar_power"
	if hint != "":
		return hint
	if compass:
		return "wind_the_board"
	if rail:
		return "edge_walker"
	if _eye_streak == 3:
		return "eye_picker"
	if two_taps:
		return "short_fuses"
	if same_piece:
		return "same_passenger"
	return ""


func _failed_move(a: Vector2i, b: Vector2i, reason: String, board_size: Vector2i) -> String:
	if reason == "no_match":
		var pair := Rect2i(a.min(b), a.max(b) - a.min(b))
		_same_failures = _same_failures + 1 if pair == _failed_pair else 1
		_failed_pair = pair
		if _same_failures == 3:
			return "bad_seam"
	else:
		_same_failures = 0
	if reason == "outside" and not Rect2i(Vector2i.ZERO, board_size).has_point(b):
		_exit_sides[b - a] = true
		if _exit_sides.size() == 3:
			_exit_sides.clear()
			return "three_walls"
	return ""


func _answer_hint(a: Vector2i, b: Vector2i, now_ms: int) -> String:
	if _hint_presses.is_empty() or _hint_presses[0] not in [a, b] or now_ms - _hint_first_press_ms > 3000:
		clear_hint()
		return ""
	var followed := (a == _hint[0] and b == _hint[1]) or (b == _hint[0] and a == _hint[1])
	_hint.clear()
	_hint_presses.clear()
	if followed:
		_hint_streak = maxi(0, _hint_streak) + 1
		return "follow_the_arrow" if _hint_streak == 3 else ""
	_hint_streak = mini(0, _hint_streak) - 1
	return "snub_the_arrow" if _hint_streak == -3 else ""


func _turn_compass(direction: Vector2i) -> bool:
	var quarter := _prev_dir.x * direction.y - _prev_dir.y * direction.x
	if quarter == 0 or signi(_turn_streak) != quarter:
		_turn_streak = 0
	_turn_streak += quarter
	_prev_dir = direction
	return absi(_turn_streak) == 3


func _along_rail(a: Vector2i, b: Vector2i, board_size: Vector2i) -> bool:
	var side := Vector2i.ZERO
	if a != b:
		if a.x == b.x and a.x in [0, board_size.x - 1]:
			side = Vector2i.LEFT if a.x == 0 else Vector2i.RIGHT
		elif a.y == b.y and a.y in [0, board_size.y - 1]:
			side = Vector2i.UP if a.y == 0 else Vector2i.DOWN
	if side == Vector2i.ZERO:
		_rails.clear()
		return false
	_rails.append(side)
	if _rails.size() > 3:
		_rails.pop_front()
	return _rails.size() == 3 and _rails[0] != _rails[1] and _rails[1] != _rails[2] and _rails[0] != _rails[2]
