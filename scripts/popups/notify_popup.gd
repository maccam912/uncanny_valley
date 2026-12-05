class_name NotifyPopup
extends Modal
## Nibs asks for permission to leave notes inside the valley.

func build() -> void:
	width = 580
	dismissable = false
	title("A note from Nibs", 42)
	image("ui/app_icon/turned_slightly", Vector2(110, 110))
	text(Director.fill("Can I reach you, {name}? Even when you're away?"), 30)
	text("Nibs can leave notes here for your next visit.", 22)
	add_button("Allow", "primary", "yes", 320)
	add_button("Not now", "secondary", "no", 320)


func finish(value) -> void:
	if closing:
		return
	if not Save.data.notify_asked:
		Save.data.notify_asked = true
		if value == "yes":
			Save.data.notify_allowed = true
			Save.data.note_session = int(Save.data.sessions)
			Save.say_yes("notifications")
		else:
			Save.say_no("notifications")
	super.finish(value)
