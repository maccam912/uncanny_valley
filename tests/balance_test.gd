extends "res://tests/test_base.gd"
## Play the authored campaign across multiple seeds. Normal boards should
## include losses; the zero-move story level and World 6 always let play continue.

const SEEDS := 8


func run() -> void:
	var total_wins := 0
	var total := 0
	var lines := []
	var finite_wins := 0
	var finite_attempts := 0
	var world_six_wins := 0
	for n in range(1, Levels.COUNT + 1):
		var def := Levels.get_level(n)
		var wins := 0
		var moves_used := 0
		for s in SEEDS:
			var result := play(def, s)
			if result.won:
				wins += 1
				moves_used += result.moves
		total_wins += wins
		total += SEEDS
		if def.world < 6 and n != Levels.OVERDRAFT:
			finite_wins += wins
			finite_attempts += SEEDS
		elif def.world == 6:
			world_six_wins += wins
			check(wins == SEEDS, "world 6 eventually completes even beyond the move budget")
		var goal_text := ""
		for g in def.goals:
			goal_text += Levels.goal_text(g) + "  "
		lines.append("L%02d %-9s moves %2d  wins %d/%d  avg used %4.1f  %s" % [n, def.mask, def.moves, wins, SEEDS, float(moves_used) / maxf(wins, 1), goal_text])
		check(wins >= SEEDS / 2, "level %d is winnable by a casual player (%d/%d)" % [n, wins, SEEDS])
		if n <= 3:
			check(wins >= SEEDS - 1, "level %d is a gentle opener (%d/%d)" % [n, wins, SEEDS])
		if n <= 3:
			check(float(moves_used) / maxi(wins, 1) <= 6.0, "level %d reaches the next beat within six moves on average" % n)
	print("\n".join(lines))
	print("overall %d/%d; finite W1–5 %d/%d; W6 %d/%d" % [total_wins, total, finite_wins, finite_attempts, world_six_wins, Levels.PER_WORLD * SEEDS])
	check(finite_attempts - finite_wins >= 8, "finite boards give an ordinary player real occasions to fail")
	_profile_comparison()


func _profile_comparison() -> void:
	# These seeds are separate from the sweep above. Compare the same visible
	# boards per style; only the opening move budget changes between samples.
	var save = root.get_node("Save")
	var wins := {"neutral_deliberate": 0, "tight": 0, "neutral_new": 0, "retry": 0}
	var boards := [9, 12, 13, 15, 21, 25]
	for n in boards:
		save.data = save.defaults()
		save.data.unlocked = n
		var standard: Dictionary = save.campaign_level(n)
		save.data.challenge_rating = 6
		var tight: Dictionary = save.campaign_level(n)
		save.record_exhaustion(n)
		save.record_exhaustion(n)
		var relief: Dictionary = save.campaign_level(n)
		for s in range(SEEDS, SEEDS * 2):
			wins.neutral_deliberate += int(play(standard, s, "deliberate").won)
			wins.tight += int(play(tight, s, "deliberate").won)
			wins.neutral_new += int(play(standard, s, "new").won)
			wins.retry += int(play(relief, s, "new").won)
	var total := boards.size() * SEEDS
	print("Held-out challenge boards (%d per profile): %s" % [total, wins])
	check(wins.neutral_deliberate > wins.tight and wins.tight > total / 5, "tighter move budgets create losses for a deliberate player and leave attainable wins")
	check(wins.retry >= wins.neutral_new + total / 10 and wins.retry >= total / 2, "retry allowances substantially help a less directed player")


static func play(def: Dictionary, s: int, style := "casual") -> Dictionary:
	var extra := int(Levels.ninth_column_rows(def.n) > 0)
	var session := LevelSession.new(def, s * 101, extra)
	session.cannot_fail = def.world == 6
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7 + def.n
	var wanted := {}
	for g in def.goals:
		if g.type == "collect":
			wanted[g.kind] = g.count
	var guard := 0
	while session.state == "playing" and guard < 200:
		guard += 1
		var moves := session.board.find_moves()
		var marks := session.goal_marks()
		if moves.is_empty():
			session.ensure_moves()
			continue
		# A casual player: looks for the goal colour, misses things now and then.
		var best: Dictionary = moves[0]
		var best_score := -1.0
		for m in moves:
			var v: float = m.value + rng.randf() * (1.5 if style == "deliberate" else 6.0)
			for k in session.board.move_kinds(m.a, m.b):
				if session.collected[k] < int(wanted.get(k, 0)):
					v += 6.0
			if not marks.is_empty():
				var distance := 16.0
				for cell: Vector2i in marks:
					distance = minf(distance, minf(cell.distance_to(m.a), cell.distance_to(m.b)))
				v += maxf(0.0, 4.0 - distance) * 4.0
			if v > best_score:
				best_score = v
				best = m
		if style == "new" and rng.randf() < 0.65:
			best = moves[rng.randi_range(0, moves.size() - 1)]
		elif style == "casual" and rng.randf() < 0.25:
			best = moves[rng.randi_range(0, mini(moves.size(), 6) - 1)]
		if def.n == 2 and session.moves_made == 0:
			session.try_swap(Levels.LESSON_LANTERN, Levels.LESSON_LANTERN)
		else:
			session.try_swap(best.a, best.b)
	return {"won": session.state == "won", "moves": session.moves_made}
