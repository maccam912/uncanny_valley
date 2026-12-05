class_name PausePopup
extends Modal

var world := 1


func build() -> void:
	title("Paused", 50)
	if world >= 4:
		text("It's still breathing.", 22)
	add_button("Resume", "primary", null)
	add_button("Settings", "secondary", "settings")
	add_button("Quit level", "secondary", "quit")
