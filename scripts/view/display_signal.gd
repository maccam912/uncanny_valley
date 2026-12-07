extends CanvasLayer
## Corrupt the final composite, including dialogue, loading tips and the map.

const MIN_CLEAR_SECONDS := 12.0
const MAX_CLEAR_SECONDS := 18.0
const MAX_BURST_SECONDS := 2.2
const TIP_BURST_SECONDS := 1.1

# Keep the fault modes and array sizes in sync with display_signal.gdshader.
enum Fault { ROW_SHIFT, COLUMN_LOSS, WRONG_PATCH, PASTE_TRAIL, CHROMA_OFFSET }
const MAX_FAULTS := 6

var copy := BackBufferCopy.new()
var output := ColorRect.new()
var decoder := ShaderMaterial.new()
var page := 0
var elapsed := 0.0
var in_play := false
var on_map := false
var dropout_time := 0.0
var dropout_duration := 0.0

# The decoder has its own RNG so visual timing cannot affect board generation.
var _rng := RandomNumberGenerator.new()
var _burst := false
var _phase_duration := 0.0
var _damage := 0.0
var _dominant := Fault.ROW_SHIFT
var _count := 0
var _regions := PackedVector4Array()
var _motions := PackedVector4Array()
var _holds := PackedFloat32Array()


func _ready() -> void:
	_regions.resize(MAX_FAULTS)
	_motions.resize(MAX_FAULTS)
	_holds.resize(MAX_FAULTS)
	set_process(false)
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	output.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	output.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decoder.shader = load("res://scripts/shaders/display_signal.gdshader")
	output.material = decoder
	add_child(output)
	_set_damage(0.0)


func set_page(n: int, map_screen: bool) -> void:
	page = n
	on_map = map_screen
	in_play = false
	_burst = false
	elapsed = 0.0
	_phase_duration = _rng.randf_range(0.30, 0.55)
	_damage = lerpf(0.14, 1.0, pow(clampf(float(n - 4) / (Levels.COUNT - 4), 0.0, 1.0), 1.4))
	dropout_time = 0.0
	dropout_duration = 0.0
	decoder.set_shader_parameter("page_seed", float(n))
	set_process(page >= 4)
	_refresh()


func start_play() -> void:
	in_play = true
	elapsed = 0.0
	_begin_clear_interval()
	_refresh()


func readable() -> bool:
	return dropout_time <= 0.0 and not _burst


func _begin_clear_interval() -> void:
	_burst = false
	_phase_duration = _rng.randf_range(MIN_CLEAR_SECONDS, MAX_CLEAR_SECONDS)


func dropout(n: int) -> void:
	if n != page:
		return
	dropout_duration = 1.45 if n == 4 else 1.72
	if Save.setting("reduce_flash"):
		dropout_duration = 1.35
	dropout_time = dropout_duration
	_roll_burst(0.94)
	Sfx.play("glitch", 0.82 if n == 4 else 0.67, -7.0)
	_refresh()
	# The entry line follows the recovered frame even after a pause or focus loss.
	while page == n and dropout_time > 0.0:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not get_tree().paused and not App.app._suspended and not App.app._unfocused:
		_advance_clock(delta)
	_refresh()


func _advance_clock(delta: float) -> void:
	if dropout_time > 0.0:
		dropout_time = maxf(0.0, dropout_time - delta)
		_advance_faults(delta)
		return
	elapsed += delta
	if elapsed >= _phase_duration:
		elapsed -= _phase_duration
		if _burst:
			_begin_clear_interval()
			return
		_burst = true
		if in_play or on_map:
			_phase_duration = _rng.randf_range(1.0, MAX_BURST_SECONDS)
		else:
			_phase_duration = _rng.randf_range(0.7, TIP_BURST_SECONDS)
		_roll_burst(_damage)
		delta = elapsed
	if _burst:
		_advance_faults(delta)


func _roll_burst(strength: float) -> void:
	_dominant = _rng.randi_range(0, Fault.size() - 1) as Fault
	_count = _rng.randi_range(1 + roundi(2.0 * strength), 2 + roundi(4.0 * strength))
	for i in _count:
		_roll_fault(i, strength)
	decoder.set_shader_parameter("fault_count", _count)
	_publish_regions()


func _roll_fault(i: int, strength: float) -> void:
	var kind := _dominant if _rng.randf() < 0.60 else _rng.randi_range(0, Fault.size() - 1) as Fault
	var scale_factor := lerpf(0.45, 1.15, strength)
	var extent := Vector2(_rng.randf_range(0.08, 0.42), _rng.randf_range(0.035, 0.27)) * scale_factor
	var at := Vector2(_rng.randf(), _rng.randf()) * (Vector2.ONE - extent)
	if i == 0 and not in_play and not on_map:
		# A loading fault should catch part of the text even on a sparse early page.
		at = Vector2(_rng.randf_range(0.30, 0.70), 0.53) - extent * 0.5
	var motion := Vector2.ZERO
	var detail := 0.0
	match kind:
		Fault.ROW_SHIFT:
			at.x = 0.0
			extent.x = 1.0
			motion.x = _rng.randf_range(0.06, 0.44) * scale_factor * (-1.0 if _rng.randf() < 0.5 else 1.0)
		Fault.COLUMN_LOSS:
			extent.x *= 0.65
			extent.y = 1.0 - at.y
			motion.y = _rng.randf_range(0.001, 0.025)
			detail = _rng.randf_range(0.82, 0.98) if _rng.randf() < 0.5 else _rng.randf_range(0.05, 0.32)
		Fault.WRONG_PATCH, Fault.CHROMA_OFFSET:
			motion = Vector2(_rng.randf(), _rng.randf()) * (Vector2.ONE - extent) - at
			detail = _rng.randf_range(0.0, 0.95)
		Fault.PASTE_TRAIL:
			# The first paste lands at 'at'. Leave room in the direction of
			# travel so later predictions can visibly accumulate on screen.
			var direction := Vector2.from_angle(_rng.randf_range(0.0, TAU))
			motion = direction * extent * _rng.randf_range(0.32, 1.10)
			if motion.dot(Vector2(0.5, 0.5) - at - extent * 0.5) < 0.0:
				motion = -motion
			at = (at - motion).clamp(Vector2.ZERO, Vector2.ONE - extent)
			detail = float(_rng.randi_range(1, 3))
	_regions[i] = Vector4(at.x, at.y, extent.x, extent.y)
	_motions[i] = Vector4(motion.x, motion.y, detail, float(kind))
	_holds[i] = _rng.randf_range(0.14, 1.45) if kind != Fault.PASTE_TRAIL else _rng.randf_range(0.06, 0.32)


func _advance_faults(delta: float) -> void:
	if Save.setting("reduce_flash"):
		return
	var changed := false
	for i in _count:
		_holds[i] -= delta
		if _holds[i] > 0.0:
			continue
		var motion := _motions[i]
		if int(motion.w) == Fault.PASTE_TRAIL and motion.z < 8 and _rng.randf() < 0.85:
			motion.z += 1.0
			_motions[i] = motion
			_holds[i] = _rng.randf_range(0.05, 0.23)
		else:
			_roll_fault(i, 0.94 if dropout_time > 0.0 else _damage)
		changed = true
	if changed:
		_publish_regions()


func _publish_regions() -> void:
	decoder.set_shader_parameter("regions", _regions)
	decoder.set_shader_parameter("motions", _motions)


func _refresh() -> void:
	if App.app.screen_beat_active():
		_set_damage(0.0)
		return
	var reduced: bool = Save.setting("reduce_flash")
	var strength := 0.0
	var opacity := 0.0
	var early_fault := 0.0
	if _burst:
		strength = _damage
		opacity = smoothstep(0.0, 0.12, elapsed) * (1.0 - smoothstep(_phase_duration - 0.24, _phase_duration, elapsed))
	if dropout_time > 0.0:
		var progress := 1.0 - dropout_time / dropout_duration
		early_fault = smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.67, 1.0, progress))
		strength = maxf(strength, 0.94)
		opacity = maxf(opacity, early_fault)
	if reduced:
		opacity *= 0.45
		strength *= 0.65
		early_fault *= 0.35
	if App.app.has_popup():
		# Players can still operate pause/settings while the board is offline.
		early_fault = 0.0
		var popup := App.app.popup_root.get_child(-1)
		opacity = minf(opacity, 0.40 if popup is Results else 0.18)
	decoder.set_shader_parameter("opacity", opacity)
	decoder.set_shader_parameter("early_fault", early_fault)
	_set_damage(strength if opacity > 0.001 else 0.0)


func _set_damage(strength: float) -> void:
	output.visible = strength > 0.001
	copy.visible = output.visible
	decoder.set_shader_parameter("damage", strength)
