extends "res://tests/test_base.gd"

const SKIP_NOTICES := "playtest/skip_startup_notices"
var app
var save


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	var original = ProjectSettings.get_setting(SKIP_NOTICES)
	ProjectSettings.set_setting(SKIP_NOTICES, true)
	await _playtest_intro()
	ProjectSettings.set_setting(SKIP_NOTICES, false)
	await _full_intro()
	ProjectSettings.set_setting(SKIP_NOTICES, original)
	app.queue_free()
	await process_frame
	await process_frame
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()


func _playtest_intro() -> void:
	app.go(app.startup_screen(), {}, false)
	check(app.screen_name == "splash", "a fresh playtest opens on the splash")
	await create_timer(2.6).timeout
	check(app.screen_name == "title", "the splash leads straight to the title")
	var toggle := _flash_switch(app.screen)
	check(toggle != null, "the first title offers Reduce flashing")
	if toggle == null:
		return
	_check_initial_text(toggle)
	_click(toggle)
	await create_timer(0.4).timeout
	check(app.screen_name == "title" and save.setting("reduce_flash"), "tapping the switch enables reduced flashing and stays on the title")

	var gear: TextureButton = app.screen.find_children("*", "TextureButton", true, false)[0]
	_click(gear)
	await create_timer(0.5).timeout
	var settings_toggle := _flash_switch(app.popup_root)
	check(settings_toggle != null and settings_toggle.button_pressed, "Settings reflects the title choice")
	if settings_toggle == null:
		return
	_click(settings_toggle)
	app.popup_root.get_child(-1).close()
	await create_timer(0.3).timeout
	check(not save.setting("reduce_flash") and not toggle.button_pressed, "closing Settings refreshes the title switch")

	_click(app.screen._tap)
	await create_timer(0.6).timeout
	check(app.screen_name == "map", "Tap to play enters the map")
	check(not save.data.warning_seen and not save.data.terms_accepted and save.data.consent == 0,
			"playtesting records no warning acknowledgement or terms acceptance")
	save._restore(JSON.parse_string(JSON.stringify(save.data)))
	app.go("title", {}, false)
	check(_flash_switch(app.screen) == null, "the one-time switch stays dismissed after reloading")


func _full_intro() -> void:
	save.reset_all()
	app.go(app.startup_screen(), {}, false)
	await process_frame
	check(app.screen_name == "warning", "the full intro starts on its warning")
	var toggle := _flash_switch(app.screen)
	check(toggle != null, "the warning offers Reduce flashing")
	if toggle == null:
		return
	_check_initial_text(toggle)
	for button: Button in app.screen.find_children("*", "Button", true, false):
		if button.text == "I understand":
			_click(button)
			break
	await create_timer(0.6).timeout
	check(app.screen_name == "terms" and app.startup_screen() == "terms", "acknowledging the full warning leads to terms")


func _flash_switch(parent: Node) -> CheckButton:
	for toggle: CheckButton in parent.find_children("*", "CheckButton", true, false):
		if toggle.text == "Reduce flashing" and toggle.is_visible_in_tree():
			return toggle
	return null


func _check_initial_text(toggle: CheckButton) -> void:
	var style: StyleBoxFlat = toggle.get_theme_stylebox("normal")
	var background := style.bg_color.srgb_to_linear().get_luminance()
	var ink := toggle.get_theme_color("font_color").srgb_to_linear().get_luminance()
	var contrast := (maxf(background, ink) + 0.05) / (minf(background, ink) + 0.05)
	check(not toggle.button_pressed and contrast >= 4.5, app.screen_name + " shows legible text before any interaction")


func _click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		root.push_input(event, true)
