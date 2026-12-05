extends Control
## The splash. After the fake crash it "relaunches" with Nibs missing an eye,
## and from World 4 a relaunch sometimes skips the title and drops you into a
## level you didn't pick.

var _next := "title"
var _done := false


func _ready() -> void:
	var params: Dictionary = get_meta("params", {})
	var missing_eye := bool(params.get("missing_eye", false))
	_next = String(params.get("next", "title"))
	var bg := ColorRect.new()
	bg.color = Color("fff3d6")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := TextureRect.new()
	art.texture = Art.tex("screens/splash_missing_eye" if missing_eye else "screens/splash")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	art.modulate.a = 0.0
	var tw := create_tween()
	if missing_eye:
		App.app.black(1.0)
		tw.tween_interval(1.4)
		tw.tween_callback(func():
			App.app.black(0.0, 0.05)
			Sfx.play("relaunch", 1.0, -2.0))
		tw.tween_property(art, "modulate:a", 1.0, 0.05)
		tw.tween_interval(3.2)
	else:
		tw.tween_property(art, "modulate:a", 1.0, 0.35)
		tw.tween_callback(func(): Sfx.play("giggle", 1.0, -6.0))
		tw.tween_interval(1.5)
	tw.tween_callback(_finish)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var crashed := bool(Save.data.get("crash_done", false))
	var world := Save.current_world()
	if _next == "title" and crashed and world >= 4 and Save.data.get("ending", "") == "" and randf() < 0.35:
		# Drop into a level the player didn't pick.
		var unlocked := int(Save.data.unlocked)
		var pick := randi_range(maxi(1, unlocked - 6), unlocked)
		App.app.go("level", {"n": clampi(pick, 1, Levels.COUNT)})
		return
	App.app.go(_next)
