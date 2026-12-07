class_name DailyPopup
extends Modal
## Daily login: a seven-day calendar of coins and boosters. From World 3 it is a
## "Daily offering" with thirteen days, and the rewards are things you give.

const LOGIN := [["coins", "50 coins", 50], ["booster", "Lantern", 0], ["coins", "75 coins", 75], ["booster", "Crystal Ball", 0], ["coins", "100 coins", 100], ["booster", "Cauldron", 0], ["coins", "250 coins", 250]]
const OFFERING := [["candle", "A candle"], ["song", "A song"], ["hour", "An hour"], ["candle", "A candle"], ["song", "Your favourite song"], ["hour", "An hour"], ["candle", "A candle"], ["hour", "An hour"], ["song", "A lullaby"], ["hour", "An hour"], ["candle", "A candle"], ["hour", "A night"], ["invitation", "Yourself"]]

var offering := false


func build() -> void:
	width = 660
	offering = Save.current_world() >= 3 and Save.data.get("ending", "") != "out"
	var day: int = int(Save.data.offering_day) if offering else int(Save.data.login_day)
	var days: Array = OFFERING if offering else LOGIN
	day = posmod(day, days.size())
	var claimed_today: bool = not Save.ritual_ready(Save.data.login_last)
	title("Daily offering" if offering else "Daily bonus!", 46, UI.BLOOD if offering else UI.PINK)
	if not claimed_today:
		text("“I meant to program Receive. Now the rewards go the other way.”" if offering else "Clear three new boards after each reward, or come back tomorrow.", 24)
	var grid := GridContainer.new()
	grid.columns = 5 if offering else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	var card_w := 104.0 if offering else 130.0
	for i in days.size():
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(card_w, card_w * 1.3)
		var card := UI.texture_rect("ui/cards/daily_reward", Vector2(card_w, card_w * 1.3))
		cell.add_child(card)
		var icon := UI.texture_rect("ui/rewards/" + days[i][0], Vector2(card_w * 0.62, card_w * 0.62))
		icon.position = Vector2(card_w * 0.19, card_w * 0.3)
		cell.add_child(icon)
		var d := UI.label("Day %d" % (i + 1), 18, UI.CREAM, UI.PLUM, 6)
		d.size = Vector2(card_w, 30)
		d.position = Vector2(0, 4)
		cell.add_child(d)
		var r := UI.label(days[i][1], 15 if offering else 17, UI.INK, UI.PLUM, 0)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.size = Vector2(card_w - 8, 40)
		r.position = Vector2(4, card_w * 0.95)
		cell.add_child(r)
		if i < day:
			cell.modulate = Color(0.6, 0.6, 0.6, 0.8)
			var tick := UI.label("✓", 44, UI.MINT, UI.PLUM, 10)
			tick.size = Vector2(card_w, card_w)
			tick.position = Vector2(0, card_w * 0.2)
			cell.add_child(tick)
		elif i == day and not claimed_today:
			_pulse.call_deferred(cell)
		grid.add_child(cell)
	if claimed_today:
		text(Save.ritual_wait_text(Save.data.login_last), 26)
		add_button("OK", "primary", null, 280)
	else:
		add_button("Give" if offering else "Claim", "primary", "claim", 320)
		add_button("Not today", "secondary", "no", 320)


func _pulse(c: Control) -> void:
	c.pivot_offset = c.custom_minimum_size / 2.0
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.08, 1.08), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func finish(value) -> void:
	if closing:
		return
	if Save.data.ending == "" and Save.ritual_ready(Save.data.login_last) and value in ["claim", "no"]:
		Save.data.login_last = Save.ritual_stamp()
		var feature := "daily_offering" if offering else "daily_login"
		if value == "no":
			Save.say_no(feature)
		elif offering:
			Save.data.offering_day = (int(Save.data.offering_day) + 1) % OFFERING.size()
			Save.say_yes(feature)
			Sfx.play("claim", 0.8)
			App.app.toast("Received on this side.", UI.CREAM, 1.5)
		else:
			var day := posmod(int(Save.data.login_day), LOGIN.size())
			var reward: Array = LOGIN[day]
			Save.data.login_day = (day + 1) % LOGIN.size()
			if reward[0] == "booster":
				Save.grant_booster(reward[1])
			else:
				Save.data.coins = int(Save.data.coins) + int(reward[2])
				Sfx.play("coin", 1.1, -4.0)
			Save.say_yes(feature)
			Sfx.play("claim")
			App.app.toast("+%s" % reward[1], UI.GOLD, 1.2)
	super.finish(value)
