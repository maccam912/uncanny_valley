class_name LivesPopup
extends Modal
## Lives: five hearts that refill over time, drawn more anatomically each world.
## "Ask friends for lives!" turns into an invitation in World 4.

var _timer: Label


func build() -> void:
	width = 620
	var world := Save.current_world()
	Save.refresh_lives()
	var lives := int(Save.data.lives)
	title("Lives", 48)
	var hearts := row()
	for i in 5:
		var h := UI.tex_rect(Art.heart(world, world >= 5), Vector2(80, 80))
		h.modulate = Color.WHITE if i < lives else Color(0.4, 0.4, 0.45, 0.5)
		hearts.add_child(h)
		if world >= 5 and i < lives:
			_beat.call_deferred(h, i * 0.12)
	_timer = text("", 26)
	_tick_timer()
	var invite: bool = world >= 4 and Save.data.get("ending", "") != "out"
	var ask := add_button("Ask friends for lives!" if not invite else "Invite a friend", "primary", "share", 460)
	if lives <= 0:
		text("Keep playing while your hearts refill.", 24)
		add_button("Nibs will give you one", "secondary", "gift", 460)
	add_button("Close", "secondary", null, 300)
	if invite:
		var note := text("Nibs: \"It has a box for a second player. I tried putting my own name in.\"", 22)
		box.move_child(note, ask.get_index())


func _beat(h: Control, delay: float) -> void:
	h.pivot_offset = h.size / 2.0
	var tw := h.create_tween().set_loops()
	tw.tween_interval(delay)
	tw.tween_property(h, "scale", Vector2(1.12, 1.12), 0.1)
	tw.tween_property(h, "scale", Vector2.ONE, 0.18)
	tw.tween_interval(0.6 - delay)


func _process(_delta: float) -> void:
	_tick_timer()


func _tick_timer() -> void:
	if _timer == null:
		return
	if int(Save.data.lives) >= 5:
		_timer.text = "Full! Go play!"
		return
	var left := Save.LIFE_SECONDS - (int(Time.get_unix_time_from_system()) - int(Save.data.lives_time))
	left = maxi(0, left)
	_timer.text = "Next life in %d:%02d" % [left / 60, left % 60]


func finish(value) -> void:
	if closing:
		return
	match value:
		"share":
			_share()
		"gift":
			Save.data.lives = 1
			Save.data.lives_time = int(Time.get_unix_time_from_system())
			Sfx.play("heart")
			Save.save_game()
	super.finish(value)


func _share() -> void:
	var world := Save.current_world()
	var text: String
	if world >= 4 and Save.data.get("ending", "") != "out":
		text = "Uncanny Valley needs an outside player. The person who made it keeps failing the hand check. Can you cover my turn?"
		Save.say_yes("share")
	else:
		text = "I'm playing Uncanny Valley, the cutest match-3 in the valley! Send me a life? <3"
	DisplayServer.clipboard_set(text)
	Save.data.shares = int(Save.data.shares) + 1
	Save.data.lives = mini(5, int(Save.data.lives) + 1)
	Save.save_game()
	App.app.toast("Invite copied! +1 life", UI.PINK, 1.4)
