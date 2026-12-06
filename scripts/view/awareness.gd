extends Node
## Optional asides from Nibs. Roll once when the board opens. Repeating a tap
## or holding a phone in the same pose can't turn a quiet visit into a sighting.

const Gestures := preload("res://scripts/core/awareness_gestures.gd")
const Habits := preload("res://scripts/core/awareness_habits.gd")
const Senses := preload("res://scripts/core/awareness_senses.gd")
const GestureEcho := preload("res://scripts/view/gesture_echo.gd")
const VISIT_CHANCE := 0.45
const SPACING_SECONDS := 240.0
const SAMPLE_SECONDS := 0.125

var listening := false
var gestures := Gestures.new()
var senses := Senses.new()
var _sample_clock := 0.0
var _pending := ""
var _pending_seconds := 0.0
var _last_line := ""
var _echo: Node2D
var _points := PackedVector2Array()
var _times := PackedFloat32Array()
static var _lines := Gestures.LINES.merged(Habits.LINES).merged(Senses.LINES)
@onready var level = get_parent()


func _ready() -> void:
	# Keep this draw separate from the board's random stream.
	start_visit(RandomNumberGenerator.new().randf())


func start_visit(roll: float) -> void:
	listening = (level.round_number == 0 and level.world >= 2
		and not Director.is_clean_level(level.n) and Director.beat_for(level.n) == ""
		and roll < VISIT_CHANCE)
	set_process(listening)
	set_process_input(listening)


func reset_observations() -> void:
	gestures.reset()
	senses.reset()
	_sample_clock = 0.0
	_pending = ""
	_points.clear()
	_times.clear()
	if is_instance_valid(_echo):
		_echo.hide()
		_echo.queue_free()
		_echo = null


func speaking() -> bool:
	return _last_line != "" and level.nibs.bubble_label.text == _last_line and level.nibs.is_speaking()


func _can_listen() -> bool:
	return (listening and float(Save.data.play_seconds) >= float(Save.data.awareness_next_at)
		and App.app.is_foreground_screen(level))


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION or not _can_listen():
		return
	var interactive: bool = level.awareness_interactive()
	# A swipe can start a board animation before lift-off. Finish watching
	# that contact, even though the board cannot accept another move yet.
	if not interactive and not gestures.in_contact():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var was_down := gestures.in_contact()
	var id := gestures.observe(event, get_viewport().get_visible_rect().size, now)
	if interactive and not was_down and gestures.in_contact():
		senses.contact(now)
	offer(id)


func _process(delta: float) -> void:
	if not _can_listen():
		return
	if _pending != "":
		_pending_seconds -= delta
		if _pending_seconds < 0.0:
			_pending = ""
			_points.clear()
			_times.clear()
		elif level.awareness_ready():
			_speak(_pending)
			return
	if not level.awareness_interactive():
		_sample_clock = 0.0
		return
	_sample_clock += delta
	if _sample_clock >= SAMPLE_SECONDS:
		var gravity := Vector3.ZERO
		if level.world >= 4 and not Save.setting("skip_flip"):
			gravity = Input.get_gravity()
		var clock := Time.get_datetime_dict_from_system() if level.world >= 5 else {}
		offer(senses.sample(_sample_clock, gravity, clock))
		_sample_clock = 0.0


func offer(id: String) -> void:
	if not _lines.has(id) or _pending != "" or not _can_listen() or Save.beat_seen("awareness/" + id):
		return
	if id in Senses.GRAVITY_IDS and (level.world < 4 or Save.setting("skip_flip")):
		return
	if id in Senses.CLOCK_IDS and level.world < 5:
		return
	# Wait for the UI to handle this input and for a short swap to settle.
	# Discard a stale observation if a story line or a result takes priority.
	_pending = id
	_pending_seconds = 2.0
	if id in Gestures.LINES and not gestures.echo_points.is_empty():
		# Copy the shape now. A subsequent contact can arrive before Nibs speaks.
		_points = gestures.echo_points.duplicate()
		_times = gestures.echo_times.duplicate()


func _speak(id: String) -> void:
	listening = false
	set_process(false)
	set_process_input(false)
	_last_line = _lines[id]
	level.nibs.say(_last_line, 3.0)
	Save.data.awareness_next_at = float(Save.data.play_seconds) + SPACING_SECONDS
	Save.mark_beat("awareness/" + id)
	var knocking := id == "knock_code"
	if not _points.is_empty() and (knocking or not Save.setting("reduce_flash")):
		_echo = GestureEcho.new()
		_echo.visible = not Save.setting("reduce_flash")
		add_child(_echo)
		_echo.play(_points, _times, knocking)
	_pending = ""
	_points.clear()
	_times.clear()
	gestures.reset()
	senses.reset()
