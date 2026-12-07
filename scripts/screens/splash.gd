extends Control
## The mid-campaign reboot reloads the splash from the wrong texture rows.

var _next := "title"
var _done := false


func _ready() -> void:
	var params: Dictionary = get_meta("params", {})
	var restore_buffer := bool(params.get("restore_buffer", false))
	_next = String(params.get("next", "title"))
	var bg := ColorRect.new()
	bg.color = Color("fff3d6")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := TextureRect.new()
	art.texture = Art.tex("screens/splash")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	art.modulate.a = 0.0
	var tw := create_tween()
	if restore_buffer:
		var decoder := ShaderMaterial.new()
		decoder.shader = preload("res://scripts/shaders/tile_fault.gdshader")
		decoder.set_shader_parameter("fault", 2)
		art.material = decoder
		var repair_note := UI.label("Sprite decoder restarted.\nNibs: There we go! Welcome back.", 30, UI.CREAM, UI.PLUM, 8)
		add_child(repair_note)
		repair_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		repair_note.offset_top = -220.0
		repair_note.offset_bottom = -52.0
		repair_note.modulate.a = 0.0
		tw.tween_property(art, "modulate:a", 1.0, 0.35)
		tw.tween_callback(func(): Sfx.play("relaunch", 1.0, -2.0))
		tw.tween_property(repair_note, "modulate:a", 1.0, 0.25)
		tw.tween_interval(3.0)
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
	App.app.go(_next)
