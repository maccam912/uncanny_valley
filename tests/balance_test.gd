extends "res://tests/test_base.gd"
## Plays every level with a casual bot to keep the curve fair: the horror
## should come from the disguise, not from unbeatable boards.

const SEEDS := 8


func run() -> void:
	var total_wins := 0
	var total := 0
	var lines := []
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
		var goal_text := ""
		for g in def.goals:
			goal_text += Levels.goal_text(g) + "  "
		lines.append("L%02d %-9s moves %2d  wins %d/%d  avg used %4.1f  %s" % [n, def.mask, def.moves, wins, SEEDS, float(moves_used) / maxf(wins, 1), goal_text])
		check(wins >= SEEDS / 2, "level %d is winnable by a casual player (%d/%d)" % [n, wins, SEEDS])
		if n <= 3:
			check(wins >= SEEDS - 1, "level %d is a gentle opener (%d/%d)" % [n, wins, SEEDS])
		check(n <= 3 or wins == 0 or float(moves_used) / wins >= def.moves * 0.4, "level %d is not over in a few moves" % n)
	print("\n".join(lines))
	print("overall %d/%d" % [total_wins, total])


static func play(def: Dictionary, s: int) -> Dictionary:
	var session := LevelSession.new(def, s * 101)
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
			var v: float = m.value + rng.randf() * 6.0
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
		if rng.randf() < 0.25:
			best = moves[rng.randi_range(0, mini(moves.size(), 6) - 1)]
		session.try_swap(best.a, best.b)
	return {"won": session.state == "won", "moves": session.moves_made}
