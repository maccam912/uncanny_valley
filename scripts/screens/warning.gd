extends Control
## The content warning. Plain, unthemed, not in character. Shown once, first.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("111111")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 64
	col.offset_right = -64
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 36)
	add_child(col)
	var head := Label.new()
	head.text = "Content warning"
	head.add_theme_font_override("font", Art.get_font("body_bold"))
	head.add_theme_font_size_override("font_size", 40)
	head.add_theme_color_override("font_color", Color("eeeeee"))
	col.add_child(head)
	var body := Label.new()
	body.text = "This game contains body horror, disturbing imagery and psychological themes. It isn't meant for children.\n\nIt also contains flashing effects and sudden loud sounds. You can reduce flashing in Settings."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", Art.get_font("body"))
	body.add_theme_font_size_override("font_size", 30)
	body.add_theme_color_override("font_color", Color("cccccc"))
	col.add_child(body)
	var reduce := CheckButton.new()
	reduce.text = "Reduce flashing"
	reduce.button_pressed = bool(Save.setting("reduce_flash"))
	reduce.add_theme_color_override("font_color", Color("eeeeee"))
	reduce.toggled.connect(func(on: bool): Save.set_setting("reduce_flash", on))
	col.add_child(reduce)
	var ok := Button.new()
	ok.text = "I understand"
	ok.custom_minimum_size = Vector2(0, 96)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color("eeeeee")
	flat.set_corner_radius_all(8)
	ok.add_theme_stylebox_override("normal", flat)
	ok.add_theme_stylebox_override("hover", flat)
	var pressed := flat.duplicate()
	pressed.bg_color = Color("bbbbbb")
	ok.add_theme_stylebox_override("pressed", pressed)
	ok.add_theme_color_override("font_color", Color("111111"))
	ok.add_theme_color_override("font_hover_color", Color("111111"))
	ok.add_theme_color_override("font_pressed_color", Color("111111"))
	ok.add_theme_constant_override("outline_size", 0)
	ok.add_theme_font_override("font", Art.get_font("body_bold"))
	ok.add_theme_font_size_override("font_size", 32)
	ok.pressed.connect(_continue)
	col.add_child(ok)


func _continue() -> void:
	Save.data.warning_seen = true
	Save.save_game()
	App.app.go("terms" if not bool(Save.data.terms_accepted) else "splash")


func on_back() -> void:
	get_tree().quit()
