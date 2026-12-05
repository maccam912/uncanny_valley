extends "res://tests/test_base.gd"
## The reverse match-3: placement, shattering, row locks, the thing's swaps,
## the last seal, and a bot that checks the boards are fair and that every yes
## makes them harder.

const HISTORY := [40, 30, 20, 10, 5, 2]


func run() -> void:
	_basics()
	_thing_swaps()
	_last_seal()
	_balance()


func _fresh(board := 0, consent := 0, seed_value := 77) -> FinaleBoard:
	return FinaleBoard.new(board, consent, HISTORY, seed_value)


func _basics() -> void:
	var f := _fresh()
	check(f.kinds.size() == 5 and f.kinds[0] == 0, "early boards use the five most-matched kinds")
	check(f.empty_cells().size() == FinaleBoard.COLS * FinaleBoard.ROWS, "board starts empty")
	check(f.tray.size() == 3, "tray holds three")
	# Force a match: two of a kind then a third.
	var k: int = f.kinds[0]
	f.grid[0][4] = k
	f.grid[1][4] = k
	f.tray[0] = k
	f.consent = 0
	var r := f.place(0, Vector2i(2, 4))
	check(r.ok and r.cracked and r.shattered.size() == 3, "three in a row shatters and cracks a seal")
	check(f.at(Vector2i(0, 4)) == FinaleBoard.EMPTY, "shattered cells are empty again")
	check(f.cracks == 1, "one crack")
	# Lock a row with no matches.
	var g := _fresh(0, 0, 5)
	var pattern := [0, 1, 0, 1, 0, 1]
	for x in FinaleBoard.COLS - 1:
		g.grid[x][4] = g.kinds[pattern[x]]
	g.tray[1] = g.kinds[2]
	var r2 := g.place(1, Vector2i(5, 4))
	check(r2.rows.has(4) and g.locked_rows[4], "a full row with no match locks")
	check(g.seals_restored() == FinaleBoard.SEALS_PER_ROW, "a locked row restores two seals")
	# Three cracks restart the board.
	var h := _fresh()
	h.cracks = FinaleBoard.CRACKS_ALLOWED - 1
	var kk: int = h.kinds[1]
	h.grid[3][0] = kk
	h.grid[4][0] = kk
	h.tray[2] = kk
	var r3 := h.place(2, Vector2i(5, 0))
	check(r3.failed, "the third crack fails the board")


func _thing_swaps() -> void:
	var f := _fresh(0, 30)
	check(f.thing_period() == 1, "lots of yeses: the thing swaps every turn")
	check(_fresh(0, 0).thing_period() == 4, "no yeses: the thing swaps every fourth turn")
	# a a b a: swapping b with the last a makes a line.
	var a: int = f.kinds[0]
	var b: int = f.kinds[1]
	f.grid[0][0] = a
	f.grid[1][0] = a
	f.grid[2][0] = b
	f.grid[3][0] = a
	var s := f.find_forcing_swap()
	check(not s.is_empty(), "finds a forcing swap")
	f.locked_rows[0] = true
	check(f.find_forcing_swap().is_empty(), "locked rows can't be swapped")
	f.locked_rows[0] = false
	# A player can shatter a line on the same turn the Hand forces a second one.
	# Each actor's animation needs only the tiles broken by that actor.
	var c: int = f.kinds[2]
	f.grid[0][4] = c
	f.grid[1][4] = c
	f.tray[0] = c
	var turn := f.place(0, Vector2i(2, 4))
	check(f.cracks == 2 and turn.player_shattered.size() == 3, "the placed tile breaks its own line")
	check(turn.thing.size() == 1 and turn.thing[0].shattered.size() == 3, "the hand breaks a separate line")
	for p in turn.thing[0].shattered:
		check(p.y == 0 and not turn.player_shattered.has(p), "hand playback skips the player's earlier break")


func _last_seal() -> void:
	var f := _fresh(5, 0, 3)
	check(f.is_last_board() and f.fixed.size() == 8, "the last board starts with four pairs aimed at one cell")
	check(not f.can_place(FinaleBoard.LAST_CELL), "the last cell waits")
	for kind in f.kinds:
		check(f.would_match(FinaleBoard.LAST_CELL, kind), "every kind matches in the last cell")
	# Fill everything else by hand (no thing turns), then trigger the final phase.
	var cells := f.empty_cells()
	for p in cells:
		if p != FinaleBoard.LAST_CELL:
			f.grid[p.x][p.y] = 99 + (p.x + p.y * 7)  # distinct filler, never matches
	var res := {"rows": []}
	f._check_final(res)
	check(f.final_phase, "only the last cell left: the final phase starts")
	var all_match := true
	for k in f.tray:
		all_match = all_match and f.would_match(FinaleBoard.LAST_CELL, k)
	check(all_match, "whatever is in the tray, it makes a match there")
	var r := f.place(0, FinaleBoard.LAST_CELL)
	check(r.ending == "out", "tapping the last cell lets it out")


func _bot_board(board: int, consent: int, seed_value: int) -> Dictionary:
	## A careful player: never matches if it can help it, avoids giving the
	## thing a forcing swap, prefers cells that finish rows.
	var f := FinaleBoard.new(board, consent, HISTORY, seed_value)
	var restarts := 0
	var moves := 0
	while moves < 400:
		if f.board_done() or f.final_phase:
			return {"won": true, "restarts": restarts, "final": f.final_phase}
		var best := []
		var best_score := -999.0
		for p in f.empty_cells():
			if not f.can_place(p):
				continue
			for slot in f.tray.size():
				var k: int = f.tray[slot]
				var score := 0.0
				if f.would_match(p, k):
					score -= 100.0
				elif f.vulnerable_after(p, k):
					score -= 10.0
				var filled := 0
				for x in FinaleBoard.COLS:
					if f.at(Vector2i(x, p.y)) != FinaleBoard.EMPTY:
						filled += 1
				score += filled * 1.0 + randf() * 0.5
				if score > best_score:
					best_score = score
					best = [slot, p]
		if best.is_empty():
			break
		var r := f.place(best[0], best[1])
		moves += 1
		if r.failed:
			restarts += 1
			if restarts > 6:
				return {"won": false, "restarts": restarts, "final": false}
			f.reset()
	return {"won": false, "restarts": restarts, "final": false}


func _balance() -> void:
	seed(4242)
	for board in [0, 2, 4]:
		var clean_restarts := 0
		var clean_wins := 0
		var bound_restarts := 0
		for s in 10:
			var a := _bot_board(board, 0, 100 + s)
			var b := _bot_board(board, 14, 100 + s)
			clean_wins += 1 if a.won else 0
			clean_restarts += a.restarts
			bound_restarts += b.restarts
		print("finale board %d: clean wins %d/10, restarts clean %d vs bound %d" % [board, clean_wins, clean_restarts, bound_restarts])
		check(clean_wins >= 8, "board %d is fair for a player who never said yes" % board)
		check(bound_restarts >= clean_restarts, "board %d is harder after many yeses" % board)
	var finals := 0
	for s in 10:
		if _bot_board(5, 0, 300 + s).final:
			finals += 1
	print("finale last board reaches the last seal %d/10" % finals)
	check(finals >= 7, "the last board reaches the last seal")
