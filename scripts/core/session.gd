class_name LevelSession
extends RefCounted
## One attempt at one level: moves, score, goals, stars, win and loss.
## The counters here are always true. The disguise only lives in the view.

var def: Dictionary
var board: Board
var moves_left: int
var moves_made := 0
var player_matched := false  # The binding counts only groups resolved from a player action.
var score := 0
var state := "playing"  # playing, won, failed
var allow_negative := false  # Negative-moves glitch: the counter keeps going below zero.
var cannot_fail := false  # World 6: it won't let you stop.
var undo_stack: Array = []
var collected := [0, 0, 0, 0, 0, 0]
var _progress := {"craft": 0, "fire": 0, "cascade": 0, "wax": 0, "runes": 0}
var _wax := {}  # Fixed board positions. Gravity and shuffling only move the tiles.
var _rune_path: Array[Vector2i] = []


func _init(p_def: Dictionary, seed_offset := 0, extra_columns := 0) -> void:
	def = p_def
	var columns := 8 + extra_columns
	var m := Levels.mask_rows(def.mask, columns)
	var height: int = m[0].size()
	if extra_columns > 0:
		var rows := Levels.ninth_column_rows(def.n, height)
		for y in range(height - rows, height):
			m[8][y] = true
	var opening_seed := 5 if def.n == 2 else int(def.seed) + seed_offset
	board = Board.new(columns, height, opening_seed, m)
	if extra_columns > 0:
		board.realistic_column = 8
	board.fill_initial()
	if def.n == 2:
		# In this opening a horizontal blast drops two potions onto a third.
		# The player sees a real cascade from the very first Lantern tap.
		board.tile_at(Levels.LESSON_LANTERN).special = Board.Special.LINE_H
		board.rng.seed = int(def.seed) + seed_offset
	if extra_columns > 0:
		for y in height:
			var t := board.tile_at(Vector2i(8, y))
			if t != null:
				t.real = true
	if int(def.get("stuck", 0)) > 0:
		board.place_stuck(def.stuck)
	allow_negative = def.moves == 0
	moves_left = def.moves
	for goal in def.goals:
		if goal.type == "wax":
			for pos in goal.cells:
				_wax[pos] = "wax"
		elif goal.type == "runes":
			_rune_path.assign(goal.cells)
	_sync_wisp_targets()


func goal_value(goal: Dictionary) -> int:
	match goal.type:
		"score":
			return score
		"collect":
			return collected[goal.kind]
	return _progress[goal.type]


func goal_marks() -> Dictionary:
	var marks := _wax.duplicate()
	if _progress.runes < _rune_path.size():
		marks[_rune_path[_progress.runes]] = "rune"
	return marks


func _sync_wisp_targets() -> void:
	board.wisp_priorities.assign(goal_marks().keys())
	board.wisp_rune_path = _rune_path.slice(_progress.runes)


func goal_done(goal: Dictionary) -> bool:
	return goal_value(goal) >= Levels.goal_target(goal)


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


func debug_complete() -> void:
	score = maxi(score, def.stars[0])
	for goal in def.goals:
		var value := maxi(goal_value(goal), Levels.goal_target(goal))
		match goal.type:
			"score":
				score = value
			"collect":
				collected[goal.kind] = value
			_:
				_progress[goal.type] = value
	_wax.clear()
	_sync_wisp_targets()
	player_matched = true
	state = "won"


func try_swap(a: Vector2i, b: Vector2i, remember := false) -> Dictionary:
	if state != "playing":
		return {"ok": false, "reason": "over", "steps": [], "score": 0}
	var before := {}
	if remember:
		before = _save()
	var result := board.swap(a, b)
	if not result.ok:
		return result
	if remember:
		undo_stack.append(before)
	moves_left -= 1
	moves_made += 1
	for step in result.steps:
		if not step.groups.is_empty():
			player_matched = true
			break
	_record_steps(result.steps)
	_after_move()
	result["moves_left"] = moves_left
	result["state"] = state
	return result


func apply_bonus_steps(result: Dictionary) -> void:
	## Results generated without a player move still advance every visible counter.
	_record_steps(result.steps)


func _record_steps(steps: Array) -> void:
	for step in steps:
		score += step.score
		for k in Board.KINDS:
			collected[k] += step.cleared_by_kind[k]
		_progress.craft += step.created.size()
		# A pair can fire as one combined effect. An orb can also turn a
		# whole colour into devices. Count each firing position once per wave.
		var fired := {}
		for activation in step.activations:
			fired[activation.pos] = true
			for pos in activation.get("consume", []):
				fired[pos] = true
		_progress.fire += fired.size()
		if step.combo > 1 and not step.groups.is_empty():
			_progress.cascade += 1
		if not _wax.is_empty() or _progress.runes < _rune_path.size():
			_record_mark_hits(step)
		# The board resolves immediately but the view presents one wave at a time.
		var values: Array[int] = []
		for goal in def.goals:
			values.append(goal_value(goal))
		step["goal_values"] = values
		step["goal_marks"] = goal_marks()
	_sync_wisp_targets()


func _record_mark_hits(step: Dictionary) -> void:
	# A matched tile that turns into a power-up also clears its floor.
	var next_rune := Vector2i(-1, -1)
	if _progress.runes < _rune_path.size():
		next_rune = _rune_path[_progress.runes]
	for affected in [step.cleared, step.created]:
		for tile in affected:
			if _wax.erase(tile.pos):
				_progress.wax += 1
			if tile.pos == next_rune:
				_progress.runes += 1
				next_rune = Vector2i(-1, -1)


func _after_move() -> void:
	# A borrowed pointer can finish the objectives, but only a real match
	# in the player's own input history can sign this board.
	if player_matched and goals_met():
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


func takeover_move() -> Dictionary:
	## Nibs uses the same legal moves and goal rules as the player. Trying
	## them on a separate board keeps the visible tiles and their RNG intact.
	var moves := board.find_moves()
	if moves.size() < 2:
		return {} if moves.is_empty() else moves[0]
	var probe := LevelSession.new(def, 0, board.width - 8)
	probe.board.eye_bias = board.eye_bias
	probe.board.hand_mode = board.hand_mode
	probe.board.hand_wild = board.hand_wild
	var before := _save()
	var best: Dictionary = moves[0]
	var best_gain := -1.0
	var best_distance := INF
	var marks := goal_marks()
	for move in moves:
		probe._load(before)
		probe.board.pending_letters.assign(board.pending_letters)
		var result := probe.board.swap(move.a, move.b)
		probe.apply_bonus_steps(result)
		var gain := 0.0
		for goal in def.goals:
			var remaining := Levels.goal_target(goal) - goal_value(goal)
			if remaining > 0:
				gain += minf(1.0, float(probe.goal_value(goal) - goal_value(goal)) / remaining)
		var distance := INF
		for cell: Vector2i in marks:
			distance = minf(distance, minf(cell.distance_squared_to(move.a), cell.distance_squared_to(move.b)))
		if gain > best_gain or (gain == best_gain and distance < best_distance):
			best = move
			best_gain = gain
			best_distance = distance
		if probe.goals_met():
			break
	return best


func bonus_round() -> Array:
	## Hex Rush turns up to twelve leftover moves into Lanterns, one at a time.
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
		var steps := board._resolve([p], [board._activation_for(p, t)])
		var gained := 0
		for s in steps:
			gained += s.score
		_record_steps(steps)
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
		"board": board.save_state(), "moves_left": moves_left, "moves_made": moves_made, "player_matched": player_matched,
		"score": score, "collected": collected.duplicate(), "progress": _progress.duplicate(), "wax": _wax.duplicate(),
	}


func _load(s: Dictionary) -> void:
	board.load_state(s.board)
	moves_left = s.moves_left
	moves_made = s.moves_made
	player_matched = s.player_matched
	score = s.score
	collected = s.collected.duplicate()
	_progress = s.progress.duplicate()
	_wax = s.wax.duplicate()
	_sync_wisp_targets()
	state = "playing"
