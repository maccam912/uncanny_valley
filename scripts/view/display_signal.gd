extends CanvasLayer
## Scan-out happens after every game canvas, including Nibs's dialogue.
## The final chapter can keep reacquiring the picture for as long as it takes.

const CYCLE := 8.2
const READBACK_START := 4.75
const READBACK_END := 7.85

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
	elapsed = 0.0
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
	var t := fmod(elapsed, CYCLE)
	return dropout_time <= 0 and (page < 23 or (t >= READBACK_START and t <= READBACK_END))


func dropout(n: int) -> void:
	if n != page:
		return
	dropout_duration = 1.45 if n == 4 else 1.72
	if Save.setting("reduce_flash"):
		dropout_duration = 1.35
	dropout_time = dropout_duration
	Sfx.play("glitch", 0.82 if n == 4 else 0.67, -7.0)
	_refresh()
	# The apology follows the recovered frame even after a pause or focus loss.
	while page == n and dropout_time > 0.0:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not get_tree().paused and not App.app._suspended and not App.app._unfocused:
		elapsed += delta
		dropout_time = maxf(0.0, dropout_time - delta)
	_refresh()


func _refresh() -> void:
	var reduced: bool = Save.setting("reduce_flash")
	var strength := 0.0
	var mix_back := 0.0
	var early_fault := 0.0
	if page >= 9:
		var base := lerpf(0.09, 1.0, pow(float(page - 9) / (Levels.COUNT - 9), 1.70))
		var t := fmod(elapsed, CYCLE)
		var relock := smoothstep(4.0, READBACK_START, t) * (1.0 - smoothstep(READBACK_END, CYCLE, t))
		# In readback, the picture lines up again but some chroma is still lost.
		strength = base * lerpf(1.0, 0.24, relock)
		if reduced:
			strength = base * 0.49
			# Crossfade a stationary damaged frame into the live feed.
			mix_back = relock * 0.68
		if on_map:
			strength *= 0.68
		elif not in_play:
			strength *= 0.30
	if dropout_time > 0:
		var t := 1.0 - dropout_time / dropout_duration
		var envelope := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.67, 1.0, t))
		strength = maxf(strength, envelope * (0.45 if reduced else 0.94))
		early_fault = envelope * (0.28 if reduced else 1.0)
	if App.app.has_popup():
		# Players can still operate pause/settings while the board is offline.
		early_fault = 0.0
		var popup := App.app.popup_root.get_child(-1)
		strength = minf(strength, 0.40 if popup is Results else 0.18)
	decoder.set_shader_parameter("mix_back", mix_back)
	decoder.set_shader_parameter("early_fault", early_fault)
	decoder.set_shader_parameter("scan_time", 0.0 if reduced else elapsed)
	_set_damage(strength)


func _set_damage(strength: float) -> void:
	output.visible = strength > 0.001
	copy.visible = output.visible
	decoder.set_shader_parameter("damage", strength)
