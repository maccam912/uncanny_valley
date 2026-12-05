class_name NotifyPopup
extends Modal
## Nibs asks if it can "reach you." Styled like a system permission dialog.

func build() -> void:
	width = 560
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color("f2f2f4")
	flat.set_corner_radius_all(28)
	flat.set_content_margin_all(30)
	flat.shadow_color = Color(0, 0, 0, 0.4)
	flat.shadow_size = 24
	panel.add_theme_stylebox_override("panel", flat)
	var icon := UI.texture_rect("ui/app_icon/turned_slightly", Vector2(110, 110))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var t := UI.label("Allow \"Uncanny Valley\" to reach you?", 30, Color("111111"), UI.PLUM, 0)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(t)
	var b := UI.label("Nibs would like to be able to reach you when you're not here. Even at night. Especially at night.", 22, Color("444444"), UI.PLUM, 0, "body")
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(b)
	box.add_child(HSeparator.new())
	for pair in [["Don't Allow", "no"], ["Allow", "yes"]]:
		var btn := Button.new()
		btn.text = pair[0]
		btn.custom_minimum_size = Vector2(480, 72)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("e6e6ea")
		sb.set_corner_radius_all(18)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", Color("1a6cf0"))
		btn.add_theme_color_override("font_hover_color", Color("1a6cf0"))
		btn.add_theme_color_override("font_pressed_color", Color("0a4cc0"))
		btn.add_theme_constant_override("outline_size", 0)
		btn.add_theme_font_size_override("font_size", 30)
		btn.pressed.connect(func(): Sfx.tap(); finish(pair[1]))
		box.add_child(btn)
	dismissable = false


func finish(value) -> void:
	Save.data.notify_asked = true
	if value == "yes":
		Save.data.notify_allowed = true
		Save.say_yes("notifications")
	elif value == "no":
		Save.say_no("notifications")
	super.finish(value)
