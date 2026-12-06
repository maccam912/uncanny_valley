extends "res://tests/test_base.gd"
## Drive the map, start card, board and results using viewport input.

var app
var save


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await _campaign_door()
	await _campaign_retry_budget()
	_campaign_overdraw()
	for ending in ["sealed", "never", "out"]:
		await _play_round(ending)
	save.data = save.defaults()
	save.data.lives = 0
	save.data.lives_time = int(Time.get_unix_time_from_system())
	app.go("map", {}, false)
	await _frames(10)
	await _press(app.screen, "Play 1")
	check(app.has_popup() and _button(app.popup_root, "Play!") != null, "empty hearts allow level entry")
	check(save.data.consent == 0 and save.data.lives == 0, "entry needs no gift or consent")
	await _press(app.popup_root, "Play!")
	await _until_playing()
	await _lose_and_retry(0, 1)
	check(save.data.lives == 0 and save.data.consent == 0, "retry at zero hearts is immediate and free")
	app.queue_free()
	await _frames(4)
	root.theme = null
	load("res://scripts/ui/ui.gd").set("theme", null)
	load("res://scripts/ui/art.gd").get("_cache").clear()
	load("res://scripts/ui/art.gd").get("_fonts").clear()
	load("res://scripts/main.gd").set("app", null)
	root.get_node("Sfx").shutdown()
	await _frames(3)


func _campaign_door() -> void:
	save.data = save.defaults()
	for n in range(1, 24):
		save.record_win(n, 3, 100)
	save.mark_beat("door_appears")
	app.go("map", {}, false)
	await _frames(4)
	var map = app.screen
	var door: Rect2 = map.door_rect
	check(door.has_area() and not map.door_open, "locked door appears at level 24")
	for n in range(22, 26):
		var p: Vector2 = map._node_pos(n)
		check(p.distance_to(p.clamp(door.position, door.end)) >= map.NODE_TAP_RADIUS, "door clears the tap target for level %d" % n)
	for n in [23, 24]:
		_tap(map.content.get_global_transform() * map._node_pos(n))
		var card = app.popup_root.get_child(0) if app.has_popup() else null
		check(card != null and card.get("n") == n and _button(card, "Play!") != null, "tapping level %d opens its own start card" % n)
		if card:
			card.close()
			await _frames(20)


func _campaign_retry_budget() -> void:
	var n := 30
	save.data = save.defaults()
	save.data.unlocked = n
	save.data.cleared = range(1, n)
	save.mark_beat("door_appears")
	app.go("map", {}, false)
	await _frames(12)
	await _press(app.screen, "Play 30")
	var first := _preview_moves()
	await _press(app.popup_root, "Play!")
	await _until_playing()
	check(first > 0 and app.screen.session.moves_left == first, "the first attempt starts with the advertised moves")
	await _lose_and_retry(0, n)
	var retry: int = app.screen.session.moves_left
	check(retry > first and app.screen.shown_moves == retry and retry == save.campaign_level(n).moves,
			"the retry HUD and board use the new move budget after an actual loss")
	var rating: int = save.data.challenge_rating
	app._on_back()
	await _frames(30)
	await _press(app.popup_root, "Resume")
	app._on_back()
	await _frames(30)
	await _press(app.popup_root, "Quit level")
	check(app.screen_name == "map" and save.frontier_losses(n) == 1 and save.data.challenge_rating == rating,
			"resuming and then quitting does not count a second difficulty loss")
	await _press(app.screen, "Play 30")
	check(_preview_moves() == retry, "reopening the card advertises the retry budget")
	await _press(app.popup_root, "Play!")
	await _until_playing()
	check(app.screen.session.moves_left == retry, "fresh entry from the map honors that budget")


func _preview_moves() -> int:
	for label in app.popup_root.find_children("*", "Label", true, false):
		if label.text.ends_with(" moves"):
			return label.text.to_int()
	return -1


func _campaign_overdraw() -> void:
	var level = load("res://scripts/screens/level.gd").new()
	for n in [34, 37, 45]:
		level.n = n
		level.world = Levels.world_of(n)
		var correct := true
		for attempt in 32:
			if level._make_plan().negative != (n == 34):
				correct = false
		check(correct, "level %d keeps its scripted move limit across attempts" % n)
	level.free()


func _play_round(ending: String) -> void:
	save.data = save.defaults()
	save.data.unlocked = 60
	for n in range(1, 61):
		save.data.cleared.append(n)
	save.data.ending = ending
	save.data.warning_seen = true
	save.data.terms_accepted = true
	save.data.consent = 0 if ending == "never" else 7
	save.data.match_total = 4312
	save.data.stars["1"] = 2
	var round_number := 61 if ending == "out" else (10 if ending == "sealed" else 1)
	save.data.postgame_round = round_number
	var original: Dictionary = save.data.duplicate(true)
	check(app._first_screen() == "title", ending + " launches to the matching title art")
	app.go("title", {}, false)
	await _frames(5)
	_tap(app.size * 0.5)
	await _frames(45)
	check(app.screen_name == "map", ending + " title opens map")
	if app.screen_name != "map":
		return
	var caption := Levels.postgame_title(ending, round_number)
	check(app.screen.current == round_number and app.screen.nodes.size() == 10, ending + " has its own map progress")
	var node = app.screen._find_node(round_number)
	check(node != null and node.state == "selected", ending + " active node reachable")
	check(app.screen.door_rect.size == Vector2.ZERO, ending + " closes the finale route")
	await _press(app.screen, caption)
	await _press(app.popup_root, "Play!")
	await _until_playing()
	check(app.screen_name == "level", ending + " launches from the start card")
	if app.screen_name != "level":
		return
	var level = app.screen
	check(level.board_title == caption and level.round_number == round_number, ending + " starts the selected round")
	check(level.world == 1 and level.session.board.width == 8 and not level.session.cannot_fail, ending + " uses ordinary match rules")
	check(not level._plan.lucky and not level._plan.phantom and level._plan.beat == "", ending + " suppresses story beats")
	check(level.nibs.fixed_portrait.resource_path.contains("replacement_mascot" if ending == "out" else "nibs_sealed"),
			ending + " shows its own mascot")
	check(level.seal_label.visible == (ending != "out"), ending + " seal indicator")
	if ending != "out":
		check(save.seals_left() == 60, ending + " holds all sixty seals")
	var eyes := 0
	for v in level.board_view.views.values():
		if v.kind == Board.EYE:
			eyes += 1
			check(v.can_blink == (ending != "out"), ending + " eye behavior")
	check(eyes > 0, "playtest has eye tiles")
	if ending == "never":
		await _lose_and_retry(round_number)
		level = app.screen
	var swaps := 0
	while level._playing and swaps < 25:
		var moves: Array = level.session.board.find_moves()
		if moves.is_empty():
			break
		var m: Dictionary = moves.front()
		_swap(level, m)
		swaps += 1
		for frame in 10000:
			await process_frame
			if app.has_popup() or level._playing:
				break
	check(level.session.state == "won" and app.has_popup(), "%s reached results in %d swaps" % [ending, swaps])
	if level.session.state != "won" or not app.has_popup():
		return
	await _frames(290)
	await _press(app.popup_root, "Continue")
	await _frames(130)
	check(app.screen_name == "map" and save.data.postgame_round == round_number + 1, ending + " opens next round")
	check(_button(app.screen, Levels.postgame_title(ending, round_number + 1)) != null, ending + " next round is playable")
	check(int(save.data.postgame_stars.get(str(round_number), 0)) > 0 and save.data.postgame_best_score > 0,
			ending + " saves the postgame result")
	for key in ["consent", "match_total", "matches_by_kind", "cleared", "stars", "best", "coins", "piggy",
			"event_hours_off", "beats_seen", "letters", "unlocked", "win_streak", "loss_streak", "lives", "ending"]:
		check(save.data[key] == original[key], ending + " preserves campaign " + key)


func _lose_and_retry(round_number: int, frontier_level := 0) -> void:
	var level = app.screen
	level.def.goals = [{"type": "score", "target": 999999}]
	level.session.moves_left = 1
	_swap(level, level.session.board.find_moves().front())
	for frame in 2000:
		await process_frame
		if app.has_popup():
			break
	check(level.session.state == "failed" and app.has_popup(), "running out of moves ends the attempt")
	var retry_caption := "Try again"
	if frontier_level > 0:
		check(save.frontier_losses(frontier_level) == 1,
				"exhaustion is recorded before the player decides whether to retry")
		retry_caption = "Try again · %d moves" % save.campaign_level(frontier_level).moves
	await _frames(40)
	var button := _button(app.popup_root, retry_caption)
	if button != null:
		var available := button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x
		var width := button.get_theme_font("font").get_string_size(retry_caption, HORIZONTAL_ALIGNMENT_LEFT, -1,
				button.get_theme_font_size("font_size")).x
		check(width <= available, "retry caption fits the button")
	await _press(app.popup_root, retry_caption)
	await _until_playing()
	check(app.screen_name == "level" and app.screen.round_number == round_number and app.screen._attempt == 1,
			"retry restarts the same board")


func _swap(level: Control, move: Dictionary) -> void:
	var view = level.board_view
	_tap(view.get_global_transform() * view.center(move.a))
	_tap(view.get_global_transform() * view.center(move.b))


func _button(parent: Node, caption: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		if node.text == caption and node.is_visible_in_tree():
			return node
	return null


func _press(parent: Node, caption: String) -> void:
	var b := _button(parent, caption)
	check(b != null and not b.disabled, "can press " + caption)
	if b != null:
		_tap(b.get_global_rect().get_center())
	await _frames(28)


func _tap(point: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = point
		e.global_position = point
		root.push_input(e, true)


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
