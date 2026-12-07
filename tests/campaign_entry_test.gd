extends "res://tests/test_base.gd"
## Drive the map, start card, loss and retry through actual viewport input.

var app
var save


func run() -> void:
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await _campaign_retry_budget()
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
	await _lose_and_retry(1)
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


func _campaign_retry_budget() -> void:
	var n := 8
	save.data = save.defaults()
	save.data.unlocked = n
	save.data.cleared = range(1, n)
	app.go("map", {}, false)
	await _frames(12)
	await _press(app.screen, "Play %d" % n)
	var first := _preview_moves()
	await _press(app.popup_root, "Play!")
	await _until_playing()
	check(first > 0 and app.screen.session.moves_left == first, "the first attempt starts with the advertised moves")
	await _lose_and_retry(n)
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
	await _press(app.screen, "Play %d" % n)
	check(_preview_moves() == retry, "reopening the card advertises the retry budget")
	await _press(app.popup_root, "Play!")
	await _until_playing()
	check(app.screen.session.moves_left == retry, "fresh entry from the map honors that budget")


func _preview_moves() -> int:
	for label in app.popup_root.find_children("*", "Label", true, false):
		if label.text.ends_with(" moves"):
			return label.text.to_int()
	return -1


func _lose_and_retry(frontier_level: int) -> void:
	var level = app.screen
	level.def.goals = [{"type": "score", "target": 999999}]
	level.session.moves_left = 1
	_swap(level, level.session.board.find_moves().front())
	for frame in 2000:
		await process_frame
		if app.has_popup():
			break
	check(level.session.state == "failed" and app.has_popup(), "running out of moves ends the attempt")
	check(save.frontier_losses(frontier_level) == 1,
			"exhaustion is recorded before the player decides whether to retry")
	var retry_caption: String = "Try again · %d moves" % save.campaign_level(frontier_level).moves
	await _frames(40)
	var button := _button(app.popup_root, retry_caption)
	if button != null:
		var available := button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x
		var width := button.get_theme_font("font").get_string_size(retry_caption, HORIZONTAL_ALIGNMENT_LEFT, -1,
				button.get_theme_font_size("font_size")).x
		check(width <= available, "retry caption fits the button")
	await _press(app.popup_root, retry_caption)
	await _until_playing()
	check(app.screen_name == "level" and app.screen.n == frontier_level and app.screen._attempt == 1,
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
