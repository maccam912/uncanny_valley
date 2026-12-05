class_name SettingsPopup
extends Modal
## Standard settings, plus a toggle nobody added: "Keep door open."

var _creep: Dictionary = {}


func build() -> void:
	width = 620
	title("Settings", 48)
	var world := Save.current_world()
	for pair in [["Music", "music"], ["Sounds", "sfx"], ["Nibs's voice", "voice"]]:
		if pair[1] == "voice" and Save.data.ending != "":
			continue
		_slider(pair[0], pair[1], world >= 4)
	_toggle("Vibration", "haptics", false)
	_toggle("Reduce flashing", "reduce_flash", false)
	_toggle("Skip phone flip", "skip_flip", false)
	if Director.unlocked("keep_door", int(Save.data.unlocked)) and Save.data.get("ending", "") != "out":
		var t := _toggle("Keep door open", "keep_door_open", true)
		t.disabled = true
		t.button_pressed = true
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	var nl := UI.body("Name", 28)
	nl.custom_minimum_size.x = 160
	name_row.add_child(nl)
	var edit := LineEdit.new()
	edit.text = Save.data.name
	edit.max_length = 16
	edit.custom_minimum_size = Vector2(340, 64)
	edit.placeholder_text = "friend"
	edit.text_submitted.connect(func(t): _set_name(t))
	edit.focus_exited.connect(func(): _set_name(edit.text))
	name_row.add_child(edit)
	box.add_child(name_row)
	add_button("Done", "primary", null, 300)
	if OS.is_debug_build() or OS.get_cmdline_user_args().has("--dev"):
		var reset := UI.button("Reset progress", "disabled", 300)
		reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		reset.pressed.connect(func():
			Save.reset_all()
			finish(null)
			App.app.go("warning"))
		box.add_child(reset)


func _set_name(t: String) -> void:
	Save.data.name = t.strip_edges().substr(0, 16)
	Save.save_game()


func _slider(label: String, key: String, creeps: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UI.body(label, 28)
	l.custom_minimum_size.x = 200
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = float(Save.setting(key))
	s.custom_minimum_size = Vector2(320, 48)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v):
		Save.data.settings[key] = v
		Sfx.apply_volumes())
	s.drag_ended.connect(func(_changed):
		Save.save_game()
		if creeps and s.value < 0.6:
			_creep_back(s, key))
	row.add_child(s)
	box.add_child(row)


func _creep_back(s: HSlider, key: String) -> void:
	## From World 4 the volume slider creeps back up after you lower it.
	await get_tree().create_timer(1.4).timeout
	if not is_instance_valid(s):
		Save.data.settings[key] = minf(1.0, float(Save.setting(key)) + 0.25)
		Sfx.apply_volumes()
		Save.save_game()
		return
	var tw := s.create_tween()
	tw.tween_property(s, "value", minf(1.0, s.value + 0.3), 2.5).set_trans(Tween.TRANS_SINE)


func _toggle(label: String, key: String, locked: bool) -> CheckButton:
	var c := CheckButton.new()
	c.text = label
	c.button_pressed = bool(Save.setting(key))
	c.add_theme_font_size_override("font_size", 28)
	c.add_theme_color_override("font_color", UI.INK)
	c.add_theme_color_override("font_disabled_color", Color(0.4, 0.3, 0.4, 0.7))
	c.toggled.connect(func(on):
		Save.set_setting(key, on)
		Sfx.tap())
	if locked:
		c.disabled = true
	box.add_child(c)
	return c
