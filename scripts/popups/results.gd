class_name Results
extends Modal
## Level complete. The reward display begins leaking register values on page four.

var level_screen: Control
var n := 1
var world := 1
var stars := 0
var score := 0
var seals_before := Levels.COUNT
var seals_after := Levels.COUNT - 1
var beat := ""
var fx: Fx
var star_rects: Array = []
var seal_label: Label


func setup(p_screen: Control, p_n: int, p_world: int, p_stars: int, p_score: int, before: int, after: int, p_beat: String) -> void:
	level_screen = p_screen
	n = p_n
	world = p_world
	stars = p_stars
	score = p_score
	seals_before = before
	seals_after = after
	beat = p_beat
	dismissable = false


func build() -> void:
	title("Level Complete!" if world < 5 else "Level complete.", 52, UI.GOLD if world < 5 else Color("ff4d6d"))
	if n == 1:
		image("characters/nibs/world_01_sticker/celebrate", Vector2(300, 260))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size = Vector2(0, 150)
	for i in 3:
		var tr := UI.texture_rect("ui/results/star", Vector2(140, 140))
		tr.modulate = Color(0.35, 0.3, 0.4, 0.6)
		tr.pivot_offset = Vector2(70, 70)
		tr.material = Art.decode_material(world)
		if i != 1:
			tr.position.y += 18
		row.add_child(tr)
		star_rects.append(tr)
	box.add_child(row)
	var score_l := UI.label("0", 54, UI.CREAM, UI.PLUM, 14)
	score_l.name = "Score"
	box.add_child(score_l)
	var best := int(Save.data.best.get(str(n), 0))
	if best > score:
		text("Best: " + UI.number(best), 24)
	# The seal counter. Tiny in W1, the biggest number on screen by W5.
	var seal_row := HBoxContainer.new()
	seal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var fsize := Director.seal_font_size(world)
	seal_label = UI.label("Seals %d" % seals_before, fsize, UI.INK if world < 4 else UI.BLOOD, UI.CREAM, 0 if world < 4 else 4)
	seal_label.modulate.a = 0.55 if world < 3 else 1.0
	seal_row.add_child(seal_label)
	box.add_child(seal_row)
	seal_row.visible = n > 3
	var cont := add_button("Continue", "primary", null, 360)
	cont.name = "Continue"
	cont.modulate.a = 0.0
	cont.disabled = true
	fx = Fx.new()
	add_child(fx)
	_run(score_l, cont)


func _center() -> void:
	super._center()
	# On a long phone the scorecard needn't hide the whole board.
	var safe := UI.safe_rect(get_viewport())
	if safe.size.y > 1.95 * safe.size.x:
		panel.position.y = maxf(panel.position.y, safe.end.y - panel.size.y - 40.0)


func _run(score_l: Label, cont: Button) -> void:
	await get_tree().create_timer(0.45).timeout
	var vw := get_viewport_rect().size
	fx.confetti(Rect2(0, -40, vw.x, 10), 40 if Save.setting("reduce_flash") else 70)
	for i in 3:
		if i < stars:
			var tr: TextureRect = star_rects[i]
			tr.modulate = Color.WHITE
			tr.scale = Vector2(2.0, 2.0)
			var tw := tr.create_tween()
			tw.tween_property(tr, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Sfx.play("star", 1.0 + 0.12 * i, -2.0)
			Sfx.vibrate(25)
			fx.sparkle(tr.get_global_rect().get_center(), 140.0, 6)
			await get_tree().create_timer(0.16).timeout
	var tw2 := create_tween()
	tw2.tween_method(func(v): score_l.text = UI.number(int(v)), 0.0, float(score), 0.42).set_ease(Tween.EASE_OUT)
	await tw2.finished
	if n == 10:
		await _palette_overflow()
	await _seal_tick()
	# The same card can expose the decoder fault on a replay.
	if Director.beat_for(n) == "paper_lift" and App.app.play_screen_beat("paper_lift"):
		await App.app.screen_beat_finished
	match beat:
		"charm_complete":
			await _charm_complete()
		"true_name":
			await _true_name()
	cont.disabled = false
	create_tween().tween_property(cont, "modulate:a", 1.0, 0.25)


func _palette_overflow() -> void:
	for tr in star_rects:
		tr.self_modulate = Color("65ffff")
	Sfx.play("lowres", 1.15, -7.0)
	var message := text("“All three stars read the same byte. I can fix the colour.”", 24)
	box.move_child(message, box.get_child_count() - 2)
	await get_tree().create_timer(0.95).timeout
	for tr in star_rects:
		tr.self_modulate = Color.WHITE


func _seal_tick() -> void:
	if n <= 3 or seals_after == seals_before:
		return
	await get_tree().create_timer(0.3).timeout
	Sfx.play("chime", 1.0, -6.0 if world < 4 else 0.0)
	seal_label.text = "Seals %d" % seals_after
	if world >= 3:
		Sfx.play("lowres", 1.0, -14.0 + 2.0 * world)
	seal_label.pivot_offset = seal_label.size / 2.0
	var tw := seal_label.create_tween()
	tw.tween_property(seal_label, "scale", Vector2(1.25, 1.25), 0.08)
	tw.tween_property(seal_label, "scale", Vector2.ONE, 0.2)
	await tw.finished


func _charm_complete() -> void:
	## The translated subject of the contract.
	Save.data.letters = Levels.CHARM_WORD
	Save.save_game()
	var book := CharmBook.new()
	App.app.open_popup(book)
	await book.closed


func _true_name() -> void:
	## The name column returns the author of the app.
	Sfx.silence(true)
	await get_tree().create_timer(1.2).timeout
	Sfx.silence(false)
	Sfx.play("true_name", 1.0, 2.0)
	Sfx.vibrate(70, 0.5)
	App.app.glitch("palette", 2.2, 1.0)
	var l := text("AUTHOR  /  VINCTUS\n“Prisoner. It put my sentence in the name field.”", 28)
	box.move_child(l, box.get_child_count() - 2)
	UI.pop_in(l)
	Save.mark_beat("true_name")
	await get_tree().create_timer(2.4).timeout
