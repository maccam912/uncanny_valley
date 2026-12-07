extends "res://tests/test_base.gd"
## Loads every script so parse and compile errors fail the suite, then boots
## the app and opens each screen and popup once to catch errors in _ready.

const SCREENS := ["warning", "terms", "splash", "title", "map", "level", "ending", "missing"]
const POPUPS := ["SettingsPopup", "AdPlayer", "CharmBook", "DailyPopup", "WheelPopup", "PiggyPopup",
	"RatePopup", "NotifyPopup", "PactPopup", "LivesPopup", "NamePopup", "LevelStartPopup", "PausePopup"]


func run() -> void:
	var paths: Array[String] = []
	_collect("res://scripts", paths)
	for p in paths:
		var s = load(p)
		check(s != null and s is Script and s.can_instantiate(), "script compiles: " + p)
	check(root.has_node("Save") and root.has_node("Sfx") and root.has_node("Director"), "autoloads present")
	var art = load("res://scripts/ui/art.gd")
	for world in range(1, 7):
		for path in art.board_cues(world, world >= 5):
			check(art.tex(path) != null, "board art exists in world %d: %s" % [world, path])
	for world in range(1, 7):
		check(art.playfield(world) != null and art.nibs(world) != null, "decoded artwork is packaged for world %d" % world)
		if world >= 3:
			check(art.nibs(world).resource_path.ends_with("/page_%d.webp" % world), "the guide uses its databent sprite")
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var app = main
	for name in SCREENS:
		if not FileAccess.file_exists("res://scripts/screens/%s.gd" % name):
			check(false, "screen exists: " + name)
			continue
		if name == "ending":
			root.get_node("Save").data.cleared = range(1, Levels.COUNT + 1)
		elif name == "missing":
			root.get_node("Save").finish_epilogue()
		app.go(name, {"n": 1} if name == "level" else {}, false)
		await _frames(4)
		check(app.screen_name == name and is_instance_valid(app.screen), "screen opens: " + name)
	root.get_node("Save").reset_all()
	app.go("map", {}, false)
	await _frames(3)
	for cls in POPUPS:
		var script: Script = _class_script(cls)
		if script == null:
			check(false, "popup class exists: " + cls)
			continue
		var p = script.new()
		app.open_popup(p)
		await _frames(3)
		check(is_instance_valid(p) and p.is_inside_tree(), "popup opens: " + cls)
		if cls == "LevelStartPopup":
			check(p.panel.get_theme_stylebox("panel") == root.theme.get_stylebox("panel", "PanelContainer"),
					"the level card inherits the game theme across its canvas layer")
		elif cls == "SettingsPopup":
			var toggle: CheckButton = p.find_children("*", "CheckButton", true, false)[0]
			for state in ["font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
				check(toggle.get_theme_color(state) == toggle.get_theme_color("font_color"),
						"settings switch keeps its dark label in " + state)
			check(toggle.get_theme_constant("outline_size") == 0, "switch labels are free of the action-button outline")
		p.queue_free()
		await _frames(1)
	# Tear down so nothing is reported as leaked at exit.
	for c in app.popup_root.get_children():
		c.queue_free()
	main.queue_free()
	await _frames(3)
	root.theme = null
	# Loaded dynamically: a static reference would compile these before the autoloads exist.
	var ui_script: Script = load("res://scripts/ui/ui.gd")
	ui_script.set("theme", null)
	var art_script: Script = load("res://scripts/ui/art.gd")
	art_script.get("_cache").clear()
	art_script.get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()
	ui_script = null
	art_script = null
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _class_script(cls: String) -> Script:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == cls:
			return load(c["path"])
	return null


func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_collect(dir + "/" + d, out)
