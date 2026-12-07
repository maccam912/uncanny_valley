extends CanvasLayer
## Corrupt the final composite, including dialogue, loading tips and the map.

const CLEAR_SECONDS := 12.0
const BURST_SECONDS := 2.2
const TIP_BURST_SECONDS := 1.1

var copy := BackBufferCopy.new()
var output := ColorRect.new()
var decoder := ShaderMaterial.new()
var page := 0
var elapsed := 0.0
var in_play := false
var on_map := false
var dropout_time := 0.0
var dropout_duration := 0.0


func _ready() -> void:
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
	# Catch the arrival of a new map or loading card, then let it settle.
	elapsed = CLEAR_SECONDS - 0.45
	dropout_time = 0.0
	dropout_duration = 0.0
	decoder.set_shader_parameter("page_seed", float(n))
	set_process(page >= 4)
	_refresh()


func start_play() -> void:
	in_play = true
	elapsed = 0.0
	_refresh()


func readable() -> bool:
	return dropout_time <= 0.0 and (page < 4 or _burst_time() < 0.0)


func _burst_duration() -> float:
	return BURST_SECONDS if in_play or on_map else TIP_BURST_SECONDS


func _burst_time() -> float:
	return fmod(elapsed, CLEAR_SECONDS + _burst_duration()) - CLEAR_SECONDS


func dropout(n: int) -> void:
	if n != page:
		return
	dropout_duration = 1.45 if n == 4 else 1.72
	if Save.setting("reduce_flash"):
		dropout_duration = 1.35
	dropout_time = dropout_duration
	Sfx.play("glitch", 0.82 if n == 4 else 0.67, -7.0)
	_refresh()
	# The entry line follows the recovered frame even after a pause or focus loss.
	while page == n and dropout_time > 0.0:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not get_tree().paused and not App.app._suspended and not App.app._unfocused:
		elapsed += delta
		dropout_time = maxf(0.0, dropout_time - delta)
	_refresh()


func _refresh() -> void:
	if App.app.screen_beat_active():
		_set_damage(0.0)
		return
	var reduced: bool = Save.setting("reduce_flash")
	var strength := 0.0
	var opacity := 0.0
	var early_fault := 0.0
	var t := _burst_time()
	if page >= 4 and t >= 0.0:
		strength = lerpf(0.14, 1.0, pow(float(page - 4) / (Levels.COUNT - 4), 1.4))
		var duration := _burst_duration()
		opacity = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(duration - 0.24, duration, t))
	if dropout_time > 0.0:
		var progress := 1.0 - dropout_time / dropout_duration
		early_fault = smoothstep(0.0, 0.14, progress) * (1.0 - smoothstep(0.67, 1.0, progress))
		strength = maxf(strength, 0.94)
		opacity = maxf(opacity, early_fault)
		t = dropout_duration - dropout_time
	if reduced:
		opacity *= 0.45
		strength *= 0.65
		early_fault *= 0.35
	if App.app.has_popup():
		# Players can still operate pause/settings while the board is offline.
		early_fault = 0.0
		var popup := App.app.popup_root.get_child(-1)
		opacity = minf(opacity, 0.40 if popup is Results else 0.18)
	# Hold each corruption pattern across several rendered frames. Reduced
	# flashing keeps one stationary pattern for the entire pulse.
	var packet := floorf(elapsed / (CLEAR_SECONDS + _burst_duration())) * 7.0 + floorf(maxf(t, 0.0) * 2.5)
	decoder.set_shader_parameter("packet_index", 0.0 if reduced else packet)
	decoder.set_shader_parameter("opacity", opacity)
	decoder.set_shader_parameter("early_fault", early_fault)
	_set_damage(strength if opacity > 0.001 else 0.0)


func _set_damage(strength: float) -> void:
	output.visible = strength > 0.001
	copy.visible = output.visible
	decoder.set_shader_parameter("damage", strength)
