class_name LevelSession
extends RefCounted
## One attempt at one level: moves, score, goals, stars, win and loss.
## The counters here are always true. The disguise only lives in the view.

var def: Dictionary
var board: Board
var moves_left: int
var moves_made := 0
var score := 0
var state := "playing"  # playing, won, failed
var allow_negative := false  # Negative-moves glitch: the counter keeps going below zero.
var cannot_fail := false  # World 6: it won't let you stop.
var undo_stack: Array = []
var collected := [0, 0, 0, 0, 0, 0]


func _init(p_def: Dictionary, seed_offset := 0, extra_columns := 0) -> void:
	def = p_def
	var columns := 8 + extra_columns
	var m := Levels.mask_rows(def.mask, columns)
	if extra_columns > 0:
		var rows := Levels.ninth_column_rows(def.n)
		for y in 8:
			m[8][y] = y >= 8 - rows
	board = Board.new(columns, 8, int(def.seed) + seed_offset, m)
	if extra_columns > 0:
		board.realistic_column = 8
	board.fill_initial()
	if extra_columns > 0:
		for y in 8:
			var t := board.tile_at(Vector2i(8, y))
			if t != null:
				t.real = true
	if int(def.get("stuck", 0)) > 0:
		board.place_stuck(def.stuck)
	allow_negative = def.moves == 0
	moves_left = def.moves


func goal_value(goal: Dictionary) -> int:
	if goal.type == "score":
		return score
	return collected[goal.kind]


func goal_done(goal: Dictionary) -> bool:
	if goal.type == "score":
		return score >= goal.target
	return collected[goal.kind] >= goal.count


func goals_met() -> bool:
	for g in def.goals:
		if not goal_done(g):
			return false
	return true


func stars() -> int:
	if not goals_met():
		return 0
	var s := 1
	if score >= def.stars[1]:
		s = 2
	if score >= def.stars[2]:
		s = 3
	return s


func can_move() -> bool:
	return state == "playing"


func try_swap(a: Vector2i, b: Vector2i, remember := false) -> Dictionary:
	if state != "playing":
		return {"ok": false, "reason": "over", "steps": [], "score": 0}
	var before := {}
	if remember:
		before = _save()
	var before_cleared: Array = board.cleared_by_kind.duplicate()
	var result := board.swap(a, b)
	if not result.ok:
		return result
	if remember:
		undo_stack.append(before)
	moves_left -= 1
	moves_made += 1
	score += result.score
	for k in Board.KINDS:
		collected[k] += board.cleared_by_kind[k] - before_cleared[k]
	_after_move()
	result["moves_left"] = moves_left
	result["state"] = state
	return result


func apply_bonus_steps(result: Dictionary) -> void:
	## For glitches that resolve on their own (self-cascade): score is still honest.
	score += result.get("score", 0)


func collect_from(before_cleared: Array) -> void:
	for k in Board.KINDS:
		collected[k] += board.cleared_by_kind[k] - before_cleared[k]


func _after_move() -> void:
	if goals_met():
		state = "won"
		return
	if moves_left <= 0:
		if allow_negative or cannot_fail:
			return
		state = "failed"


func ensure_moves() -> Dictionary:
	## Shuffles when the board has no swaps left.
	if board.find_moves().is_empty():
		return board.shuffle()
	return {}


func bonus_round() -> Array:
	## Leftover moves become lanterns that go off one by one: the "Hex Rush".
	var results := []
	var left := maxi(moves_left, 0)
	for i in mini(left, 12):
		var options: Array[Vector2i] = []
		for p in board.cells():
			var t := board.tile_at(p)
			if t != null and t.special == Board.Special.NONE and not t.stuck:
				options.append(p)
		if options.is_empty():
			break
		var p: Vector2i = options[board.rng.randi_range(0, options.size() - 1)]
		var t := board.tile_at(p)
		t.special = Board.Special.LINE_H if board.rng.randf() < 0.5 else Board.Special.LINE_V
		var before_cleared: Array = board.cleared_by_kind.duplicate()
		var steps := board._resolve([p], [board._activation_for(p, t)])
		var gained := 0
		for s in steps:
			gained += s.score
		score += gained
		collect_from(before_cleared)
		moves_left -= 1
		results.append({"pos": p, "id": t.id, "special": t.special, "steps": steps, "score": gained})
	return results


func undo_last() -> Dictionary:
	## The undo glitch: the last move rewinds, counters and all.
	if undo_stack.is_empty():
		return {}
	var s: Dictionary = undo_stack.pop_back()
	_load(s)
	return s


func _save() -> Dictionary:
	return {
		"board": board.save_state(), "moves_left": moves_left, "moves_made": moves_made,
		"score": score, "collected": collected.duplicate(),
	}


func _load(s: Dictionary) -> void:
	board.load_state(s.board)
	moves_left = s.moves_left
	moves_made = s.moves_made
	score = s.score
	collected = s.collected.duplicate()
	state = "playing"
