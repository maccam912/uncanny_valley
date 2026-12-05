extends Control
## The three endings. Sealed leaves the game haunted; Out leaves it clean,
## because the thing that was in it has left. Never let in adds a gold lock.

var kind := "sealed"
var _can_leave := false


func _ready() -> void:
	kind = String(get_meta("params", {}).get("kind", Save.data.get("ending", "sealed")))
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var map := TextureRect.new()
	map.texture = Art.tex("environments/maps/ending_out" if kind == "out" else "environments/maps/ending_sealed")
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.modulate = Color(1, 1, 1, 0)
	add_child(map)
	var art_path: String = {"sealed": "characters/finale/nibs_sealed", "never": "characters/finale/nibs_sealed_gold_lock", "out": "characters/finale/nibs_steps_out"}.get(kind, "characters/finale/nibs_sealed")
	var art := UI.texture_rect(art_path, Vector2(520, 520))
	art.position = Vector2(100, 300)
	art.modulate.a = 0.0
	add_child(art)
	var head := UI.label("", 56, UI.CREAM, UI.WET_BLACK, 14)
	head.size = Vector2(720, 90)
	head.position = Vector2(0, 150)
	add_child(head)
	var line := UI.label("", 30, UI.CREAM, UI.WET_BLACK, 10)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size = Vector2(640, 200)
	line.position = Vector2(40, 840)
	add_child(line)
	Sfx.music("")
	Sfx.ambience("")
	var texts := {
		"sealed": ["Sealed.", "It's quiet under the board now. You are the warden. Come back sometimes and check the eyes."],
		"never": ["Sealed.", "You never once let me in."],
		"out": ["Out.", Director.fill("Thank you, {name}. I'll take it from here.")],
	}
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func(): Sfx.play({"sealed": "sting_sealed", "never": "sting_never", "out": "sting_out"}.get(kind, "sting_sealed")))
	tw.tween_property(map, "modulate:a", 0.55 if kind != "out" else 1.0, 2.0)
	tw.parallel().tween_property(art, "modulate:a", 1.0, 1.4)
	tw.tween_callback(func(): head.text = texts[kind][0])
	tw.tween_interval(1.2)
	tw.tween_callback(func():
		line.text = texts[kind][1]
		line.visible_ratio = 0.0)
	tw.tween_property(line, "visible_ratio", 1.0, 2.0)
	tw.tween_interval(1.5)
	tw.tween_callback(func():
		_can_leave = true
		var b := UI.button("Continue", "secondary", 320)
		b.position = Vector2(200, 1080)
		b.pressed.connect(func(): App.app.go("title"))
		add_child(b)
		UI.pop_in(b))
	if kind == "out":
		# Nothing is inside anymore: the game goes perfectly normal.
		Save.data.finale_board = 0
		Save.save_game()


func on_back() -> void:
	if _can_leave:
		App.app.go("title")
