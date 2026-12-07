class_name PausePopup
extends Modal

var world := 1
var hand := false
var can_debug_win := false
var _title_taps := 0


func build() -> void:
	var heading := title("Paused", 50)
	if can_debug_win:
		heading.mouse_filter = Control.MOUSE_FILTER_STOP
		heading.gui_input.connect(_on_title_input)
	if world >= 4:
		text("Input suspended. I can wait here.", 22)
	add_button("Resume", "primary", null)
	var guide_button := UI.button("Power-up guide", "secondary")
	guide_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	guide_button.pressed.connect(func():
		var guide = preload("res://scripts/popups/power_guide.gd").new()
		guide.hand = hand
		guide.process_mode = Node.PROCESS_MODE_ALWAYS
		App.app.open_popup(guide))
	box.add_child(guide_button)
	add_button("Settings", "secondary", "settings")
	add_button("Quit level", "secondary", "quit")


func _on_title_input(event: InputEvent) -> void:
	# Touch generates the same left click as a desktop mouse.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_title_taps += 1
		if _title_taps == 5:
			finish("debug_win")
