extends "res://tests/test_base.gd"

const Senses = preload("res://scripts/core/awareness_senses.gd")
const DAY := {"year": 2026, "month": 3, "day": 12, "weekday": Time.WEEKDAY_THURSDAY, "hour": 15, "minute": 28, "second": 4}
const STEP := 0.125
const UPRIGHT := Vector3(0, -9.8, 0)
const INVERTED := Vector3(0, 9.8, 0)
const FACE_UP := Vector3(0, 0, -9.8)
const FACE_DOWN := Vector3(0, 0, 9.8)
const SIDEWAYS := Vector3(9.8, 0, 0)
var senses := Senses.new()


func run() -> void:
	_tilts()
	_flat_and_covered()
	_clock_readings()
	_press_timing()
	check(Senses.LINES.size() == 10, "ten separate sense observations have dialogue")
	for id in Senses.GRAVITY_IDS + Senses.CLOCK_IDS:
		check(Senses.LINES.has(id), "the gated observation %s has dialogue" % id)


func _hold(gravity: Vector3, ticks: int, clock := DAY) -> Array[String]:
	var ids: Array[String] = []
	for i in ticks:
		var id := senses.sample(STEP, gravity, clock)
		if id != "":
			ids.append(id)
	return ids


func _tilts() -> void:
	var ids: Array[String] = []
	var bank := Vector3(6.0, -7.6, 0.0)
	for i in 4:
		ids.append_array(_hold(bank, 4))
		bank.x *= -1.0
	check(ids == ["rocking_cradle"], "three alternating real tilts rock the valley")
	senses.reset()
	ids.clear()
	for i in 4:
		ids.append_array(_hold(bank, 16))
		bank.x *= -1.0
	check(ids.is_empty(), "turns too far apart do not count as rocking")
	senses.reset()
	_hold(UPRIGHT, 6)
	check(_hold(SIDEWAYS, 80) == ["wall_floor"], "turning sideways and holding is observed once")
	senses.reset()
	check(_hold(SIDEWAYS, 40).is_empty(), "starting already sideways does not imply a turn")
	senses.reset()
	_hold(INVERTED, 8)
	ids.clear()
	for i in 6:
		senses.contact(float(i))
		ids.append_array(_hold(INVERTED, 2))
	check(ids == ["inverted_reader"], "three upside-down taps trigger once for this position")
	senses.reset()
	_hold(INVERTED, 8)
	for i in 2:
		senses.contact(float(i))
		check(_hold(INVERTED, 2).is_empty(), "two taps upside down leave Nibs quiet")
	_hold(UPRIGHT, 8)
	_hold(INVERTED, 8)
	senses.contact(5.0)
	check(_hold(INVERTED, 2).is_empty(), "inverted taps cannot span two separate holds")


func _flat_and_covered() -> void:
	senses.reset()
	check(_hold(FACE_DOWN, 35).is_empty(), "no dialogue while the screen is hidden")
	_hold(Vector3(0, -7, 7), 3)
	check(_hold(UPRIGHT, 16) == ["under_the_glass"], "looking again after a face-down spell releases the line")
	senses.reset()
	_hold(FACE_DOWN, 15)
	check(_hold(FACE_UP, 8).is_empty(), "a passing flip is too short")
	senses.reset()
	_hold(FACE_DOWN, 20)
	_hold(Vector3.ZERO, 3)
	check(_hold(UPRIGHT, 8).is_empty(), "a disconnected gravity sensor breaks a flip")
	senses.reset()
	_hold(FACE_UP, 80)
	check(_hold(UPRIGHT, 16) == ["ceiling_view"], "lifting a flat undisturbed phone catches Nibs looking up")
	senses.reset()
	_hold(FACE_UP, 80)
	senses.contact(0.0)
	check(_hold(UPRIGHT, 16).is_empty(), "interacting with the phone ends the quiet flat spell")
	senses.reset()
	_hold(FACE_UP, 80)
	senses.reset()
	check(_hold(UPRIGHT, 16).is_empty(), "leaving the board forgets earlier poses")
	check(_hold(Vector3.ZERO, 160).is_empty(), "absent hardware never supplies a pose")


func _clock_readings() -> void:
	senses.reset()
	var before := DAY.merged({"hour": 23, "minute": 59, "second": 59}, true)
	var midnight := DAY.merged({"day": 13, "weekday": Time.WEEKDAY_FRIDAY, "hour": 0, "minute": 0, "second": 0}, true)
	check(_hold(Vector3.ZERO, 1, midnight).is_empty(), "entering at midnight has no crossover")
	_hold(Vector3.ZERO, 1, before)
	check(_hold(Vector3.ZERO, 5, midnight) == ["lost_yesterday"], "both sides of consecutive local midnights are witnessed")
	_hold(Vector3.ZERO, 1, before)
	check(_hold(Vector3.ZERO, 1, midnight.merged({"day": 15}, true)).is_empty(), "a clock jump over multiple days does not qualify")
	var wish := DAY.merged({"hour": 11, "minute": 11}, true)
	check(_hold(Vector3.ZERO, 8, wish).is_empty(), "the wish waits for a press")
	senses.contact(1.0)
	check(_hold(Vector3.ZERO, 1, wish) == ["wish_minute"], "touching at eleven eleven gets a wish")
	senses.contact(2.0)
	check(_hold(Vector3.ZERO, 1, wish).is_empty(), "another press in that minute gives no fresh roll")
	senses.reset()
	senses.contact(1.0)
	check(_hold(Vector3.ZERO, 1, DAY.merged({"day": 13}, true)).is_empty(), "the thirteenth alone is not Friday the thirteenth")
	senses.contact(2.0)
	check(_hold(Vector3.ZERO, 1, midnight) == ["calendar_teeth"], "Friday the thirteenth is recognized at the next actual touch")
	senses.contact(3.0)
	check(_hold(Vector3.ZERO, 1, midnight).is_empty(), "the date is offered once")


func _press_timing() -> void:
	senses.reset()
	_hold(Vector3.ZERO, 160)
	senses.contact(20.0)
	check(_hold(Vector3.ZERO, 150).is_empty(), "leaving the initial board untouched cannot count as a return")
	senses.contact(40.0)
	check(_hold(Vector3.ZERO, 8) == ["held_breath"], "returning to touch after the board was quiet gets a single line")
	senses.reset()
	var ids: Array[String] = []
	for stamp in [10.0, 14.04, 16.95, 19.06, 19.98]:
		senses.contact(stamp)
		ids.append_array(_hold(Vector3.ZERO, 1))
	check(ids == ["countdown"], "four-three-two-one press intervals are recognized using touch timestamps")
	senses.reset()
	ids.clear()
	for stamp in [1.0, 5.0, 8.0, 11.0, 12.0]:
		senses.contact(stamp)
		ids.append_array(_hold(Vector3.ZERO, 1))
	check(ids.is_empty(), "a mistimed countdown gives no line")
