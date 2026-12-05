class_name PausePopup
extends Modal

var world := 1
var hand := false


func build() -> void:
	title("Paused", 50)
	if world >= 4:
		text("It's still breathing.", 22)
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
