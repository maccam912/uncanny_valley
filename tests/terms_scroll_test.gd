extends "res://tests/test_base.gd"


func run() -> void:
	root.size = Vector2i(360, 560)
	# The headless display advertises touch support when touch emulation is on.
	Input.emulate_touch_from_mouse = true
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	var save = root.get_node("Save")
	for decision in ["Keep translation", "Not now"]:
		# Prior builds marked the prompt as seen before the player could answer.
		save._restore({"unlocked": 17, "cleared": range(1, 17), "terms_accepted": true,
				"beats_seen": ["terms_update", "door_appears"], "notify_asked": true})
		app.go("map", {}, false)
		await create_timer(1.5).timeout
		check(app.screen_name == "terms", "returning to an unanswered update reopens the terms")
		if app.screen_name != "terms":
			continue
		var terms = app.screen
		var scroll: ScrollContainer = terms._scroll
		var text: RichTextLabel = scroll.find_children("*", "RichTextLabel", true, false)[0]
		var bar := scroll.get_v_scroll_bar()
		if decision == "Keep translation":
			check(bar.max_value > bar.page and bar.value == 0, "updated terms open at the top with text below the fold")
			var rect := scroll.get_global_rect()
			var start := rect.position + rect.size * Vector2(0.5, 0.75)
			check(text.get_global_rect().has_point(start), "the swipe starts on the paragraph text")
			await _swipe(start, Vector2.UP * rect.size.y * 0.5)
			check(bar.value > 0, "a touch swipe on the text scrolls the terms")
			check(terms._read_to_end and text.get_global_rect().end.y <= rect.end.y + 1.0, "the last clause and cipher can be brought fully into view")
			await _swipe(rect.get_center(), Vector2.DOWN * rect.size.y * 0.25)
			check(bar.value < bar.max_value - bar.page, "a downward swipe returns to earlier terms")
		for button: Button in terms.find_children("*", "Button", true, false):
			if button.text == decision:
				var at := button.get_global_rect().get_center()
				_touch(at, true)
				_touch(at, false)
		await create_timer(1.8).timeout
		check(app.screen_name == "map", decision + " returns to the map and dismisses the prompt")
		check(save.data.terms_updated_accepted == (decision == "Keep translation"), "only Accept records updated terms consent")
		check(save.data.declined.has("terms_update") == (decision == "Not now"), "only Not now records the refusal")
	app.queue_free()
	await process_frame
	root.get_node("Sfx").shutdown()


func _swipe(start: Vector2, distance: Vector2) -> void:
	_touch(start, true)
	var previous := root.get_final_transform() * start
	for step in range(1, 9):
		var drag := InputEventScreenDrag.new()
		drag.position = root.get_final_transform() * (start + distance * step / 8.0)
		drag.relative = drag.position - previous
		previous = drag.position
		Input.parse_input_event(drag)
		Input.flush_buffered_events()
		await process_frame
	_touch(start + distance, false)


func _touch(point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
