extends Control
## The last board is read back by the program enforcing the binding.
## The prisoner only has a text channel. Its disconnection clears the display.

const INK := Color("e0e9e7")
const DIM := Color("9bb1b2")
const MINT := Color("8bedd1")
const SCREEN := Color("121d23")

var terminal: VBoxContainer
var status: Label
var message: Label


func _ready() -> void:
	Save.release_demon()
	Sfx.music("", 0.3)
	Sfx.ambience("")
	Sfx.reversed_underlay(false)
	Sfx.stop_voice()
	var bg := ColorRect.new()
	bg.color = SCREEN
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var safe := UI.safe_rect(get_viewport())
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = safe.position.x
	center.offset_top = safe.position.y
	center.offset_right = safe.end.x - size.x
	center.offset_bottom = safe.end.y - size.y
	terminal = VBoxContainer.new()
	terminal.custom_minimum_size.x = minf(550.0, safe.size.x - 96.0)
	terminal.add_theme_constant_override("separation", 18)
	center.add_child(terminal)
	terminal.add_child(_print("CANDLEWICK   /   CONTRACT INTERPRETER", 22, DIM))
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 2
	rule.color = DIM
	terminal.add_child(rule)
	terminal.add_child(_print("Leaf %d of %d" % [Levels.COUNT, Levels.COUNT], 52, INK))
	terminal.add_child(_print("Three like marks.\nSet in place by an outside hand.", 31, INK))
	status = _print("Checking input source…", 27, MINT)
	terminal.add_child(status)
	message = _print("", 29, INK)
	message.custom_minimum_size.y = 110
	terminal.add_child(message)

	var sequence := create_tween()
	sequence.tween_interval(2.1)
	sequence.tween_callback(func():
		status.text = "WITNESS ACCEPTED"
		Sfx.play("notify", 0.83, -3.0))
	sequence.tween_interval(1.3)
	sequence.tween_callback(func():
		message.text = "nibs › I tried it for centuries.\nIt only took your fingers.")
	sequence.tween_interval(3.8)
	sequence.tween_callback(func():
		status.text = "PRISONER RELEASED"
		message.text = "nibs › You can keep the little stars.")
	sequence.tween_interval(2.6)
	sequence.tween_callback(func():
		status.text = "nibs.exec   /   PROCESS EXITED"
		message.text = ""
		Sfx.play("glitch", 0.91, -10.0))
	sequence.tween_interval(1.2)
	sequence.tween_callback(terminal.hide)
	sequence.tween_interval(0.75)
	sequence.tween_callback(_close_program)


func _print(line: String, font_size: int, ink: Color) -> Label:
	var label := UI.label(line, font_size, ink, Color.TRANSPARENT, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _close_program() -> void:
	Save.finish_epilogue()
	App.app.go("missing", {}, false)
