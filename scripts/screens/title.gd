extends Control
## Title. It changes with the ending: a sticker on a closed box (Sealed), a gold
## lock (Never let in), or a spotless valley and a brand-new mascot (Out).

var _tap: Label
var _t := 0.0
var _nibs_blink := 4.0
var _bob: Control
var _reduce_flashing: CheckButton


func _ready() -> void:
	var ending: String = Save.data.get("ending", "")
	var bg := TextureRect.new()
	bg.texture = Art.tex({"sealed": "screens/title_sealed", "never": "screens/title_never_let_in", "out": "screens/title_out"}.get(ending, "screens/title"))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var mark := UI.texture_rect("screens/wordmark", Vector2(600, 400))
	mark.position = Vector2(60, 40)
	add_child(mark)
	_bob = mark
	mark.pivot_offset = Vector2(300, 200)
	UI.pop_in(mark, 0.15, 0.5)
	_tap = UI.label("Tap to play", 44, UI.CREAM, UI.PLUM, 14)
	_tap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_tap.position = Vector2(0, -210)
	_tap.size = Vector2(720, 80)
	_tap.anchor_left = 0.0
	_tap.anchor_right = 1.0
	_tap.offset_left = 0
	_tap.offset_right = 0
	_tap.offset_top = -230
	_tap.offset_bottom = -150
	add_child(_tap)
	if (ProjectSettings.get_setting("playtest/skip_startup_notices", false) and ending == ""
			and not Save.data.warning_seen and not Save.beat_seen("first_title_play")):
		_reduce_flashing = UI.reduce_flashing_switch()
		_reduce_flashing.custom_minimum_size = Vector2(352, 84)
		add_child(_reduce_flashing)
		_reduce_flashing.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
		_reduce_flashing.position.y -= 56
	if ending == "never":
		var line := UI.label("You never once let me in.", 30, UI.CREAM, UI.WET_BLACK, 10)
		line.anchor_left = 0.0
		line.anchor_right = 1.0
		line.anchor_top = 1.0
		line.anchor_bottom = 1.0
		line.offset_top = -130
		line.offset_bottom = -80
		add_child(line)
	var gear := UI.icon_button("ui/controls/settings", 84)
	gear.position = UI.safe_rect(get_viewport()).position + Vector2(24, 24)
	gear.pressed.connect(_open_settings)
	add_child(gear)
	var ver := UI.label(_version(), 18, Color(1, 1, 1, 0.6), UI.PLUM, 0)
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -260
	ver.offset_right = -16
	ver.offset_top = -40
	ver.offset_bottom = -10
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)
	Sfx.music("title" if ending != "sealed" and ending != "never" else "w1")
	Sfx.ambience("amb_meadow")
	# The permission was for notes on the next visit, not OS notifications.
	var due := int(Save.data.out_note_due)
	if ending == "out" and Save.data.notify_allowed and due > 0 and Time.get_unix_time_from_system() >= due:
		Save.data.out_note_due = 0
		Save.save_game()
		Sfx.play("notify")
		App.app.toast("A postcard\nIt looks smaller from out here. — Nibs", UI.CREAM, 4.0, 0.56)


func _open_settings() -> void:
	var settings := SettingsPopup.new()
	App.app.open_popup(settings)
	await settings.closed
	if _reduce_flashing != null:
		_reduce_flashing.set_pressed_no_signal(bool(Save.setting("reduce_flash")))


func _version() -> String:
	var v: String = ProjectSettings.get_setting("application/config/version", "")
	return "v" + v if v != "" else ""


func _process(delta: float) -> void:
	_t += delta
	_tap.modulate.a = 0.65 + 0.35 * sin(_t * 3.2)
	_bob.position.y = 40 + sin(_t * 1.4) * 6.0
	_bob.rotation = sin(_t * 0.9) * 0.015


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if e.position.y < 120 and e.position.x < 130:
			return
		if _reduce_flashing != null:
			Save.mark_beat("first_title_play")
		Sfx.play("level_start", 1.0, -6.0)
		App.app.go("map")


func on_back() -> void:
	get_tree().quit()
