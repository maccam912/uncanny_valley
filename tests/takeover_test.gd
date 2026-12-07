extends "res://tests/test_base.gd"

var app
var save
var level


func run() -> void:
	_goal_choice()
	save = root.get_node("Save")
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _open(21)
	save.data.challenge_failures = {"level": 21, "count": 2}
	level.idle = 7.0
	await _until(func(): return not level._takeover_move.is_empty())
	check(level._playing and not level._takeover_played, "a struggling World 5 player gets a preview while the board is still theirs")
	var point: Vector2 = level.board_view.get_global_transform_with_canvas() * level.board_view.center(Vector2i(3, 3))
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		root.push_input(event, true)
		await process_frame
	check(level._takeover_move.is_empty() and level._refusals == 0 and level._playing, "touching the board cancels the preview without spending an assisted turn")
	level.idle = 7.0
	await _until(func(): return not level._takeover_move.is_empty())
	level._pause()
	await _frames(20)
	check(paused and level._takeover_move.is_empty() and not level._takeover_played, "opening Pause cancels a planned swap")
	app.popup_root.get_child(-1).finish(null)
	await _until(func(): return not paused)
	level.idle = 7.0
	await _until(func(): return not level._takeover_move.is_empty())
	level.on_background()
	await _frames(240)
	check(level._takeover_move.is_empty() and not level._takeover_played, "leaving during the preview cancels the pending swap")
	level.on_resume()
	level.idle = 7.0
	await _until(func(): return level._takeover_animating)
	level.on_background()
	var shown: int = level.shown_score
	await _frames(120)
	check(paused and level._takeover_animating and level.shown_score == shown, "an interrupted committed swap waits onscreen for the player to return")
	level.on_resume()
	await _until(func(): return level._playing and not level._takeover_animating)
	check(not paused and level._refusals == 1 and level.shown_score == level.session.score and level.session.score > 0, "resuming completes the same visible swap and shows its true score")
	level.idle = 100.0
	await _frames(220)
	check(level._takeover_move.is_empty() and level._refusals == 1 and level.session.moves_made == 0, "World 5 yields after one free move")
	await _open(22)
	level.def.goals = [{"type": "score", "target": 1}]
	var rating: int = save.data.challenge_rating
	level.idle = 33.0
	await _until(func(): return level.session.goals_met() and level._playing)
	check(not save.is_cleared(22) and "Make a match of three." in level.score_label.text, "a finished objective waits for the player at the seal")
	var hint: Array = level.board_view._hint_nodes
	check(hint.size() >= 2 and hint[0] is Vector2i and hint[1] is Vector2i
			and "Signature missing" in level.nibs.bubble_label.text, "the guide locates a real match even after goals are complete")
	await level._on_swap(hint[0], hint[1])
	check(save.is_cleared(22) and save.data.challenge_rating == rating, "the player's final move opens the seal without training difficulty on Nibs's help")
	await _open(29)
	level.idle = 25.0
	await _until(func(): return level._refusals == 3 and level._playing)
	check(level._refusals == 3 and level._takeover_played and level.session.moves_left == level.def.moves, "World 6 takes a bounded three-swap turn with no charge to the player")
	level.idle = 100.0
	await _frames(200)
	check(level._takeover_move.is_empty() and level._refusals == 3, "World 6 cannot play a fourth swap")
	await _open(16)
	level.idle = 100.0
	await _frames(200)
	check(level._refusals == 0 and level._takeover_move.is_empty(), "World 4 leaves the player's board alone")
	app.queue_free()
	await _frames(2)
	root.get_node("Sfx").shutdown()


func _goal_choice() -> void:
	var marked := Vector2i(6, 1)
	var def := Levels.get_level(1)
	def.goals = [{"type": "wax", "count": 1, "cells": [marked]}]
	var session := LevelSession.new(def)
	for p in session.board.cells():
		session.board.set_tile(p, (p.x + 2 * p.y) % Board.KINDS)
	session.board.tile_at(Vector2i(6, 4)).special = Board.Special.LINE_V
	session.board.tile_at(Vector2i(1, 5)).special = Board.Special.LINE_H
	var before := session._save()
	var move := session.takeover_move()
	check(session._save() == before, "planning a takeover preserves live objectives, tiles and RNG")
	var result := session.board.swap(move.a, move.b)
	session.apply_bonus_steps(result)
	check(result.ok and session.goals_met() and session.state == "playing" and session.moves_made == 0, "Nibs picks an actual legal move that clears the marked wax and cannot win alone")


func _open(n: int) -> void:
	save.data.unlocked = n
	app.go("level", {"n": n}, false)
	level = app.screen
	await _until(func(): return level._playing)
	level._temper_shown = true
	level.def.goals = [{"type": "score", "target": 9999999}]


func _until(ready: Callable) -> void:
	for i in 1800:
		if ready.call():
			return
		await process_frame
	check(false, "timed out waiting for a takeover state")


func _frames(count: int) -> void:
	for i in count:
		await process_frame
