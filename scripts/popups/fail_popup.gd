class_name FailPopup
extends Modal
## Out of moves. Every option is a door; none of them is locked.

var n := 1
var world := 1
var used_extra := false


func setup(p_n: int, p_world: int, p_used_extra: bool) -> void:
	n = p_n
	world = p_world
	used_extra = p_used_extra
	dismissable = false


func build() -> void:
	title("Out of moves!" if world < 5 else "Out of moves.", 50, UI.PINK)
	if world >= 5:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in 3:
			# In W5 the stars are eyes, and they close when you lose.
			var tr := UI.texture_rect("ui/results/star_eye_open", Vector2(100, 100))
			row.add_child(tr)
			_close_eye.call_deferred(tr, 0.4 + 0.25 * i)
		box.add_child(row)
	if Save.data.ending == "":
		var hearts := row()
		Save.refresh_lives()
		for i in 5:
			var h := UI.tex_rect(Art.heart(world), Vector2(56, 56))
			h.modulate = Color.WHITE if i < int(Save.data.lives) - 1 else Color(0.4, 0.4, 0.45, 0.6)
			hearts.add_child(h)
		if int(Save.data.lives) <= 1:
			text("You can keep playing while your hearts refill.", 24)
	if not used_extra:
		var ad := UI.button("+5 moves (watch ad)", "secondary", 460)
		ad.icon = Art.tex("ui/controls/watch_ad")
		ad.expand_icon = true
		ad.add_theme_constant_override("icon_max_width", 56)
		ad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ad.pressed.connect(_watch_ad)
		box.add_child(ad)
	if Save.frontier_losses(n) > 0:
		add_button("Try again · %d moves" % Save.campaign_level(n).moves, "primary", "retry", 460)
	else:
		add_button("Try again", "primary", "retry", 380)
	add_button("Back to map", "secondary", "map", 380)


func _close_eye(tr: TextureRect, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(tr):
		tr.texture = Art.tex("ui/results/star_eye_closed")
		Sfx.play("eye_close", 1.0, -6.0)


func _watch_ad() -> void:
	if closing or App.app.popup_root.get_child(-1) != self:
		return
	var ad := AdPlayer.new()
	ad.world = world
	ad.level_n = n
	App.app.open_popup(ad)
	var watched = await ad.closed
	if watched == true:
		finish("extra")
