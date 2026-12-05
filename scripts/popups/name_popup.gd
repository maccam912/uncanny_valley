class_name NamePopup
extends Modal
## Nibs asks your name, right after your first win, so it can cheer for you.

var _edit: LineEdit


func build() -> void:
	width = 600
	image("ui/profile/nibs", Vector2(180, 180))
	title("What should I call you?", 40)
	_edit = LineEdit.new()
	_edit.max_length = 16
	_edit.placeholder_text = "Your name"
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.custom_minimum_size = Vector2(420, 80)
	_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_edit.text_submitted.connect(func(_t): finish("ok"))
	box.add_child(_edit)
	add_button("That's me!", "primary", "ok", 340)
	add_button("Skip", "secondary", "skip", 340)


func finish(value) -> void:
	if value == "ok" and _edit.text.strip_edges() != "":
		Save.data.name = _edit.text.strip_edges().substr(0, 16)
	elif value == "ok":
		return
	Save.mark_beat("asked_name")
	Save.save_game()
	super.finish(value)
