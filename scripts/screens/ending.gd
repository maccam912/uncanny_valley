extends Control
## The last match opens the door. Older wardens keep their sealed valleys.

var kind := "out"
var _can_leave := false


func _ready() -> void:
	Save.release_demon()
	kind = String(get_meta("params", {}).get("kind", Save.data.ending))
	if kind == "":
		kind = "out"
	var safe := UI.safe_rect(get_viewport())
	var center := safe.get_center()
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
	var art := UI.texture_rect(art_path, Vector2.ONE * minf(safe.size.x * 0.76, safe.size.y * 0.43))
	art.position = Vector2(center.x, safe.position.y + safe.size.y * 0.435) - art.size / 2.0
	art.modulate.a = 0.0
	add_child(art)
	var head := UI.label("", 56, UI.CREAM, UI.WET_BLACK, 14)
	head.size = Vector2(safe.size.x, 90)
	head.position = safe.position + Vector2(0, safe.size.y * 0.09)
	add_child(head)
	var line := UI.label("", 30, UI.CREAM, UI.WET_BLACK, 10)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size = Vector2(safe.size.x - 72.0, 160)
	line.position = Vector2(safe.position.x + 36.0, safe.position.y + safe.size.y * 0.69)
	add_child(line)
	if kind == "out":
		var tally := UI.label("60 seals broken  ·  %s matches" % UI.number(int(Save.data.match_total)), 26, UI.CREAM, UI.WET_BLACK, 8)
		tally.size = Vector2(safe.size.x, 46)
		tally.position = Vector2(safe.position.x, line.position.y - 28.0)
		tally.modulate.a = 0.0
		add_child(tally)
		tally.create_tween().tween_property(tally, "modulate:a", 1.0, 0.6).set_delay(2.0)
	Sfx.music("")
	Sfx.ambience("")
	var texts := {
		"sealed": ["Sealed.", "It's quiet under the board now. You are the warden. Come back sometimes and check the eyes."],
		"never": ["Sealed.", "You never once let me in."],
		"out": ["Out.", _out_line()],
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
		var b := UI.button("Keep playing" if kind == "out" else "Continue", "secondary", 340)
		b.position = Vector2(center.x - 170.0, safe.end.y - 142.0)
		b.pressed.connect(_leave.bind("map" if kind == "out" else "title"))
		add_child(b)
		UI.pop_in(b))


func _out_line() -> String:
	if Save.data.consent_log.has("daily_offering"):
		return Director.fill("That candle you gave me, {name}. I can smell it from this side.")
	if Save.data.declined.has("terms_update"):
		return Director.fill("You were right to read the fine print, {name}. I said I'd come and thank you in person.")
	return Director.fill("Thank you, {name}. I can hear you so much better on this side of the glass.")


func on_back() -> void:
	if _can_leave:
		_leave("title")


func _leave(next_screen: String) -> void:
	if Save.data.out_epilogue_pending:
		Save.data.out_epilogue_pending = false
		Save.save_game()
	App.app.go(next_screen)
