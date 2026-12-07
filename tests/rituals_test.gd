extends "res://tests/test_base.gd"

var app
var save


func run() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	save = root.get_node("Save")
	app.go("map", {}, false)
	await _frames(100)
	await _calendar()
	await _wheel_and_bank()
	await _starting_boosters()
	await _ad()
	await _turned_rituals()
	await _reward_cadence()
	_legacy_rituals()
	app.queue_free()
	await _frames(2)
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()


func _calendar() -> void:
	var popup = await _open("daily_popup")
	await _tap(popup, "Not today")
	await _frames(16)
	check(save.data.consent == 0 and save.data.login_day == 0, "declining the first day keeps both the reward and consent unclaimed")
	for day in 6:
		save.data.login_last = ""  # A new local date for each visit.
		popup = await _open("daily_popup")
		await _tap(popup, "Claim")
		await _tap(popup, "Claim")
		await _frames(16)
		check(save.data.consent == day + 1 and save.data.login_day == day + 1, "daily claim is single-use on day %d" % (day + 1))
	check(save.data.coins == 120 + 50 + 75 + 100, "claimed coin prizes reached the wallet")
	for booster in Board.BOOSTERS:
		check(save.booster_count(booster) == 1, "%s entered the inventory" % booster)


func _wheel_and_bank() -> void:
	var popup = await _open("wheel_popup")
	# Pin the next random target to the Lantern slice, without changing production odds.
	var chosen_seed := 0
	while true:
		popup.prize_rng.seed = chosen_seed
		if popup.prize_rng.randi_range(0, 7) == 4:
			break
		chosen_seed += 1
	popup.prize_rng.seed = chosen_seed
	await _tap(popup, "Spin!")
	await _tap(popup, "Close")
	await _frames(16)
	check(save.data.wheel_spins == 1 and save.data.consent == 7, "an early-world spin counts even when closed mid-animation")
	check(save.booster_count("Lantern") == 2, "the wheel Lantern survived closing before it landed")
	popup = await _open("wheel_popup")
	check(_button(popup, "Spin!") == null, "the same date cannot spend the spin again")
	await _tap(popup, "Close")
	await _frames(16)
	save.data.piggy = 160
	var coins_before: int = save.data.coins
	popup = await _open("piggy_popup")
	await _tap(popup, "Crack it!")
	await _tap(popup, "Crack it!")
	await _frames(16)
	check(save.data.piggy == 0 and save.data.coins == coins_before + 160, "ordinary piggy paid out once")
	check(save.data.consent == 8 and save.data.piggy_cracks == 1 and save.seals_left() == Levels.COUNT, "the first-world bank records one invitation and leaves the seals intact")


func _starting_boosters() -> void:
	for booster: String in Board.BOOSTERS:
		var count: int = save.booster_count(booster)
		# The card is opened through the map's Play button.
		await _tap(app.screen, "Play 1")
		await _frames(40)
		var card = app.popup_root.get_child(-1)
		await _tap(card, "%s  ×%d" % [booster, count])
		check(card.booster == booster, "the card selected %s" % booster)
		app._on_back()
		await _frames(16)
		check(save.booster_count(booster) == count, "dismissing the card preserves %s" % booster)
		await _tap(app.screen, "Play 1")
		await _frames(40)
		card = app.popup_root.get_child(-1)
		check(card.booster == "", "a new card defaults to no booster")
		await _tap(card, "%s  ×%d" % [booster, count])
		await _tap(card, "Play!")
		await _until_playing()
		var level = app.screen
		check(app.screen_name == "level" and level._playing, "map launched a playable board")
		check(save.booster_count(booster) == count - 1, "only the chosen %s was spent" % booster)
		level.def.goals = [{"type": "score", "target": 999999}]
		var b: Board = level.session.board
		var p := Vector2i(-1, -1)
		for cell in b.cells():
			if b.tile_at(cell).special == Board.BOOSTERS[booster]:
				p = cell
		check(p.x >= 0 and level.board_view.view_at(p).special == Board.BOOSTERS[booster], "the promised %s is visible on the board" % booster)
		var move := _firing_swap(b, p)
		check(not move.is_empty(), "the %s has a legal opening activation" % booster)
		if not move.is_empty():
			for cell in [move.a, move.b]:
				await _click_at(level.board_view.get_global_transform_with_canvas() * level.board_view.center(cell))
			await _frames(500)
			check(b.find_tile(move.id).x < 0, "the player's swap fired %s" % booster)
		app.go("map", {}, false)
		await _frames(100)
	check(save.data.consent == 8, "using boosters adds no invisible invitation")


func _firing_swap(b: Board, p: Vector2i) -> Dictionary:
	var before := b.save_state()
	var id := b.tile_at(p).id
	for m in b.find_moves():
		var r := b.swap(m.a, m.b)
		b.load_state(before)
		for step in r.steps:
			for tile in step.cleared:
				if tile.id == id and not step.activations.is_empty():
					m["id"] = id
					return m
	return {}


func _ad() -> void:
	app.go("level", {"n": 1}, false)
	await _until_playing()
	var level = app.screen
	level.session.moves_left = 1
	level.def.goals[0].target = 999999
	var move: Dictionary = level.session.board.find_moves()[0]
	for cell in [move.a, move.b]:
		await _click_at(level.board_view.get_global_transform_with_canvas() * level.board_view.center(cell))
	await _frames(500)
	var fail = app.popup_root.get_child(-1)
	await _tap(fail, "+5 moves (watch ad)")
	await _frames(240)
	var ad = app.popup_root.get_child(-1)
	await _tap(ad, "Close ad")
	await _frames(24)
	check(save.data.ads_watched == 0 and save.data.consent == 8, "closing a trailer early gives no invitation")
	await _tap(fail, "+5 moves (watch ad)")
	await _frames(940)
	ad = app.popup_root.get_child(-1)
	await _tap(ad, "Claim +5 moves")
	await _frames(40)
	check(save.data.ads_watched == 1 and save.data.consent == 9 and not app.has_popup(), "one full World 1 trailer earns extra moves and exactly one yes")
	check(level._playing and level.shown_moves == 5 and level.session.moves_left == 5, "the ad resumed the failed board with five actual moves")


func _turned_rituals() -> void:
	save.data.unlocked = 22
	save.data.pact_tiers = 1
	save.data.piggy = 200
	var before: int = save.seals_left()
	var popup = await _open("piggy_popup")
	await _tap(popup, "Crack it!")
	await _tap(popup, "Crack it!")
	await _frames(16)
	check(save.seals_left() == before and save.data.consent == 10, "spending bank credits cannot sign a leaf")
	var lanterns: int = save.booster_count("Lantern")
	popup = await _open("pact_popup")
	await _tap(popup, "Claim")
	await _tap(popup, "Claim")
	await _frames(40)
	check(save.booster_count("Lantern") == lanterns + 1 and save.data.pact_tiers == 2 and save.data.consent == 11, "the Pact Lantern and its invitation are both single-use")
	await _tap(app.popup_root.get_child(-1), "Close")
	await _frames(16)
	popup = await _open("rate_popup")
	await _click_at(popup._stars[4].get_global_rect().get_center())
	await _click_at(popup._stars[0].get_global_rect().get_center())
	await _tap(popup, "Not now")
	await _frames(130)
	check(save.data.rate_stars == 5 and save.data.consent == 12 and not save.data.declined.has("rate_us"), "taps during the drawing do not change the rating or charge twice")
	popup = await _open("notify_popup")
	await _tap(popup, "Allow")
	await _tap(popup, "Allow")
	await _frames(16)
	check(save.data.notify_allowed and save.data.consent == 13, "one permission choice is recorded")
	save.data.sessions += 1
	save.mark_beat("door_appears")
	app.go("map", {}, false)
	await _frames(100)
	check(save.data.last_note_day == save.today() and save.data.note_session == save.data.sessions, "permission delivers a note on the next visit")
	save.data.sessions += 1
	await app.screen._beats(0, false)
	check(save.data.note_session < save.data.sessions, "the next visit that day has no second note")


func _reward_cadence() -> void:
	save.data = save.defaults()
	for n in range(1, 10):
		save.record_win(n, 1, 100)
	save.data.login_last = save.ritual_stamp()
	save.data.wheel_last = save.ritual_stamp()
	save.record_win(10, 1, 100)
	check(save.ritual_ready(save.data.login_last) and save.ritual_boards_left(save.data.wheel_last) == 2, "entering World 3 opens the first offering and preserves the separate spin clock")
	for n in range(11, 19):
		save.record_win(n, 1, 100)
	var popup = await _open("daily_popup")
	await _tap(popup, "Not today")
	await _frames(16)
	save.record_win(19, 1, 100)
	check(save.ritual_boards_left(save.data.login_last) == 2, "skipping the offering at 18 suppresses it across the former day boundary at 19")
	var coins: int = save.data.coins
	popup = await _open("wheel_popup")
	await _tap(popup, "Spin!")
	popup._do_spin()
	await _frames(300)
	var prize: Label = popup._prize_label
	check(prize.is_visible_in_tree() and prize.text == "+200 coins!\nI saved over the other prizes.", "the forced 200 and its aside appear on two lines in one label")
	check(prize.get_global_rect().position.y >= popup._wheel.get_global_rect().end.y and prize.get_global_rect().end.y <= popup._dismiss.get_global_rect().position.y, "the wheel, payout and Close button occupy separate rows")
	check(not popup._spin.visible and app.toast_root.get_child_count() == 0, "the result replaces Spin without creating overlapping toasts")
	await _frames(150)
	check(prize.is_visible_in_tree() and save.data.coins == coins + 200 and save.data.wheel_spins == 1, "the payout stays readable and a repeated press cannot pay twice")
	await _tap(popup, "Close")
	await _frames(16)
	save.record_win(19, 1, 100)
	save._restore(JSON.parse_string(JSON.stringify(save.data)))
	check(save.ritual_boards_left(save.data.login_last) == 2 and save.ritual_boards_left(save.data.wheel_last) == 3, "replay and reload preserve each claim's separate progress")
	save.record_win(20, 1, 100)
	save.record_win(21, 1, 100)
	check(save.ritual_ready(save.data.login_last) and save.ritual_boards_left(save.data.wheel_last) == 1, "the declined offering returns after three new boards while the wheel needs one more")
	popup = await _open("daily_popup")
	await _tap(popup, "Give")
	await _frames(16)
	save.record_win(22, 1, 100)
	popup = await _open("wheel_popup")
	await _tap(popup, "Not today")
	await _frames(16)
	save.record_win(23, 1, 100)
	save.record_win(24, 1, 100)
	check(save.ritual_ready(save.data.login_last) and save.ritual_boards_left(save.data.wheel_last) == 1, "the given offering is due again at 24 and the declined spin is still on cooldown")
	check(save.data.wheel_spins == 1 and save.data.consent == 2, "declining a spin takes no prize and grants no consent")
	check(save.ritual_ready("2000-01-01#24"), "a new local date allows a claim without new boards")


func _legacy_rituals() -> void:
	# An old World 3 bucket might have been claimed on any of 29, 30 or 31.
	var legacy := {"version": 1, "unlocked": 31, "cleared": range(1, 31), "login_last": save.today() + "@10", "wheel_last": save.today() + "@9"}
	save._restore(legacy)
	check(save.ritual_boards_left(save.data.login_last) == 3 and save.ritual_ready(save.data.wheel_last), "legacy bucket migration keeps a spent offering and an available spin")
	legacy.login_last = save.today()
	legacy.wheel_last = "2000-01-01"
	save._restore(legacy)
	check(not save.ritual_ready(save.data.login_last) and save.ritual_ready(save.data.wheel_last), "legacy date-only claims retain same-day and next-date behavior")


func _open(popup_name: String) -> Control:
	var popup: Control = load("res://scripts/popups/%s.gd" % popup_name).new()
	app.open_popup(popup)
	await _frames(40)
	return popup


func _button(parent: Node, caption: String) -> BaseButton:
	for b in parent.find_children("*", "BaseButton", true, false):
		if b is Button and b.text == caption:
			return b
	return null


func _tap(parent: Node, caption: String) -> void:
	var button := _button(parent, caption)
	check(button != null, "button present: " + caption)
	if button != null:
		await _click_at(button.get_global_rect().get_center())


func _click_at(pos: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = pos
		root.push_input(event, true)
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _until_playing(limit := 900) -> void:
	## The loading card holds as long as its tip needs, so wait for the board
	## to accept input rather than counting a fixed number of frames.
	for i in limit:
		var s = app.screen
		if s != null and app.screen_name == "level" and s.get("_playing") and not s.board_view.busy:
			break
		await process_frame
	await _frames(2)
