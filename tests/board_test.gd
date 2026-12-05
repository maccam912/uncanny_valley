extends "res://tests/test_base.gd"

const S := Board.Special


func run() -> void:
	initial_fill()
	three_match()
	four_makes_lantern()
	five_makes_orb()
	corner_makes_bomb()
	lantern_fires_in_match()
	orb_takes_a_colour()
	special_pairs()
	invalid_swap_restores()
	stuck_tiles_hold()
	holes_stay_empty()
	upward_refill()
	save_and_rewind()
	self_cascade()
	charm_letters_drop()
	hand_grabs_rows()


func initial_fill() -> void:
	for mask_name in Levels.MASKS.keys():
		for s in 8:
			var b := Board.new(8, 8, s * 17 + 3, Levels.mask_rows(mask_name))
			b.fill_initial()
			check(b.find_matches().is_empty(), "%s seed %d starts without matches" % [mask_name, s])
			check(not b.find_moves().is_empty(), "%s seed %d starts with a move" % [mask_name, s])
			check(invariants(b) == "", "%s seed %d fills every cell: %s" % [mask_name, s, invariants(b)])


func three_match() -> void:
	var b := board_from([
		"########", "########", "########", "cc#e####",
		"##c#####", "########", "########", "########"])
	check(b.find_matches().is_empty(), "three: no match before the swap")
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	check(r.ok, "three: swap accepted")
	var first: Dictionary = r.steps[0]
	check(first.groups.size() == 1, "three: one group")
	var cells: Array = first.groups[0].cells
	check(cells.size() == 3 and cells.has(Vector2i(0, 3)) and cells.has(Vector2i(2, 3)), "three: the row of candles matched")
	check(first.created.is_empty(), "three: no special from three")
	check(first.cleared.size() == 3, "three: three tiles cleared")
	check(first.spawns.size() >= 3, "three: refills arrive")
	check(r.score >= 60, "three: scores at least 60")
	check(invariants(b) == "", "three: board settles full: " + invariants(b))
	check(b.find_matches().is_empty(), "three: board settles without leftover matches")


func four_makes_lantern() -> void:
	var b := board_from([
		"########", "########", "########", "cc#c####",
		"##c#####", "########", "########", "########"])
	check(b.find_matches().is_empty(), "four: no match before")
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	var first: Dictionary = r.steps[0]
	check(first.created.size() == 1, "four: one special created")
	if first.created.size() == 1:
		check(first.created[0].special == S.LINE_V, "four: horizontal four makes a column lantern")
		check(first.created[0].pos == Vector2i(2, 3), "four: lantern appears where the tile landed")
	check(first.cleared.size() == 3, "four: the other three clear")


func five_makes_orb() -> void:
	var b := board_from([
		"########", "########", "########", "cc#cc###",
		"##c#####", "########", "########", "########"])
	check(b.find_matches().is_empty(), "five: no match before")
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	var first: Dictionary = r.steps[0]
	check(first.created.size() == 1 and first.created[0].special == S.ORB, "five: makes a crystal ball")
	var orb := b.tile_at(first.created[0].pos) if first.created.size() == 1 else null
	# The orb may have fallen, so find it by id.
	if first.created.size() == 1:
		var at := b.find_tile(first.created[0].id)
		check(at.x >= 0 and b.tile_at(at).special == S.ORB, "five: orb is on the board")


func corner_makes_bomb() -> void:
	var b := board_from([
		"########", "########", "########", "cc#c####",
		"##c#####", "##c#####", "########", "########"])
	check(b.find_matches().is_empty(), "corner: no match before")
	var r := b.swap(Vector2i(3, 3), Vector2i(2, 3))
	check(r.ok, "corner: swap accepted")
	var first: Dictionary = r.steps[0]
	check(first.created.size() == 1 and first.created[0].special == S.BOMB, "corner: L shape makes a cauldron")
	if first.created.size() == 1:
		check(first.created[0].pos == Vector2i(2, 3), "corner: cauldron sits on the corner")


func lantern_fires_in_match() -> void:
	var b := board_from([
		"########", "########", "########", "cc#e####",
		"##c#####", "########", "########", "########"])
	b.tile_at(Vector2i(2, 4)).special = S.LINE_H
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	var first: Dictionary = r.steps[0]
	check(first.activations.size() >= 1, "lantern: fires when matched")
	if first.activations.size() >= 1:
		check(first.activations[0].cells.size() == 8, "lantern: clears its whole row")
	check(first.cleared.size() >= 8, "lantern: at least the row is cleared")
	check(invariants(b) == "", "lantern: board refills")


func orb_takes_a_colour() -> void:
	var b := board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	b.tile_at(Vector2i(3, 3)).special = S.ORB
	b.tile_at(Vector2i(3, 3)).kind = -1
	var k := b.kind_at(Vector2i(4, 3))
	var n := b.count_kind(k)
	var r := b.swap(Vector2i(3, 3), Vector2i(4, 3))
	check(r.ok, "orb: swap with any tile is allowed")
	var first: Dictionary = r.steps[0]
	var same := 0
	for c in first.cleared:
		if c.kind == k:
			same += 1
	check(same == n, "orb: every tile of that colour cleared (%d of %d)" % [same, n])


func special_pairs() -> void:
	var b := board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	b.tile_at(Vector2i(3, 3)).special = S.LINE_H
	b.tile_at(Vector2i(4, 3)).special = S.LINE_V
	var r := b.swap(Vector2i(3, 3), Vector2i(4, 3))
	check(r.ok, "cross: two lanterns can swap without a match")
	check(r.steps[0].activations[0].combo == "cross", "cross: combo is a cross")
	check(r.steps[0].activations[0].cells.size() == 15, "cross: row plus column")

	b = board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	b.tile_at(Vector2i(3, 3)).special = S.BOMB
	b.tile_at(Vector2i(3, 4)).special = S.BOMB
	r = b.swap(Vector2i(3, 3), Vector2i(3, 4))
	check(r.steps[0].activations[0].combo == "big_bomb", "big bomb: two cauldrons")
	check(r.steps[0].activations[0].cells.size() == 25, "big bomb: five by five")

	b = board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	b.tile_at(Vector2i(3, 3)).special = S.ORB
	b.tile_at(Vector2i(3, 3)).kind = -1
	b.tile_at(Vector2i(4, 3)).special = S.ORB
	b.tile_at(Vector2i(4, 3)).kind = -1
	r = b.swap(Vector2i(3, 3), Vector2i(4, 3))
	check(r.steps[0].cleared.size() == 64, "two orbs clear the whole board")

	b = board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	b.tile_at(Vector2i(3, 3)).special = S.ORB
	b.tile_at(Vector2i(3, 3)).kind = -1
	b.tile_at(Vector2i(4, 3)).special = S.BOMB
	var k := b.kind_at(Vector2i(4, 3))
	var n := b.count_kind(k)
	r = b.swap(Vector2i(3, 3), Vector2i(4, 3))
	var converts: Array = r.steps[0].activations[0].get("converted", [])
	check(converts.size() == n, "orb + cauldron converts every tile of that colour")
	check(invariants(b) == "", "special pairs: board refills")


func invalid_swap_restores() -> void:
	var b := board_from([
		"########", "########", "########", "########",
		"########", "########", "########", "########"])
	var before := b.snapshot()
	var r := b.swap(Vector2i(0, 0), Vector2i(1, 0))
	check(not r.ok and r.reason == "no_match", "invalid: rejected with no_match")
	check(b.snapshot() == before, "invalid: board unchanged")
	r = b.swap(Vector2i(0, 0), Vector2i(2, 0))
	check(not r.ok and r.reason == "not_adjacent", "invalid: must be neighbours")


func stuck_tiles_hold() -> void:
	var b := board_from([
		"########", "########", "########", "########",
		"########", "##S#####", "mcc#####", "########"])
	var stuck := b.tile_at(Vector2i(2, 5))
	check(stuck.stuck, "stuck: tile is marked")
	b.tile_at(Vector2i(3, 7)).kind = Board.CANDLE
	check(b.find_matches().is_empty(), "stuck: no match before")
	var r := b.swap(Vector2i(2, 5), Vector2i(3, 5))
	check(not r.ok and r.reason == "stuck", "stuck: refuses to swap")
	r = b.swap(Vector2i(3, 7), Vector2i(3, 6))
	check(r.ok, "stuck: neighbouring match works")
	check(b.find_tile(stuck.id) == Vector2i(2, 5), "stuck: seal never moves while tiles fall past")
	check(invariants(b) == "", "stuck: refill fills below the seal: " + invariants(b))


func holes_stay_empty() -> void:
	for mask_name in ["pillars", "eye", "bars", "heart"]:
		var def := Levels.get_level(5)
		def.mask = mask_name
		var s := LevelSession.new(def)
		var played := 0
		for i in 30:
			var moves := s.board.find_moves()
			if moves.is_empty():
				s.ensure_moves()
				continue
			var r := s.board.swap(moves[0].a, moves[0].b)
			if r.ok:
				played += 1
			var bad := invariants(s.board)
			if bad != "":
				check(false, "%s: %s" % [mask_name, bad])
				break
		check(played > 20, "%s: plays many moves (%d)" % [mask_name, played])


func upward_refill() -> void:
	var b := board_from([
		"########", "########", "########", "cc#e####",
		"##c#####", "########", "########", "########"])
	b.upward_columns[2] = true
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	var rising := 0
	for s in r.steps[0].spawns:
		if s.pos.x == 2:
			check(s.upward and s.from.y >= b.height, "upward: column 2 refills from below")
			rising += 1
	check(rising == 1, "upward: exactly one tile rises in column 2")
	check(invariants(b) == "", "upward: board still full")


func save_and_rewind() -> void:
	var s := LevelSession.new(Levels.get_level(12))
	var before := s.board.snapshot()
	var moves := s.board.find_moves()
	var r := s.try_swap(moves[0].a, moves[0].b, true)
	check(r.ok and s.moves_made == 1, "rewind: a move was made")
	s.undo_last()
	check(s.board.snapshot() == before, "rewind: board returns exactly")
	check(s.moves_made == 0 and s.moves_left == s.def.moves and s.score == 0, "rewind: counters return too, honestly")


func self_cascade() -> void:
	var b := Board.new(8, 8, 99)
	b.fill_initial()
	var r := b.force_cascade()
	check(r.ok and r.steps.size() >= 1 and r.score > 0, "self-cascade: the board matches on its own")
	check(invariants(b) == "", "self-cascade: board settles")


func charm_letters_drop() -> void:
	var s := LevelSession.new(Levels.get_level(5))
	s.board.pending_letters.append("U")
	for i in 40:
		var moves := s.board.find_moves()
		if moves.is_empty():
			s.ensure_moves()
			continue
		s.moves_left = 99
		s.try_swap(moves[0].a, moves[0].b)
		if s.board.letters_collected.has("U"):
			break
	var seen := s.board.letters_collected.has("U")
	if not seen:
		for p in s.board.cells():
			if s.board.tile_at(p).letter == "U":
				seen = true
	check(seen, "charm: the letter dropped onto the board")


func hand_grabs_rows() -> void:
	var b := board_from([
		"########", "########", "########", "cc#c####",
		"##c#####", "########", "########", "########"])
	b.hand_mode = true
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	check(r.steps[0].created.size() == 1 and r.steps[0].created[0].special == S.HAND, "hand: replaces the lantern")
	var at := b.find_tile(r.steps[0].created[0].id)
	b.hand_wild = 1.0
	var act := b._activation_for(at, b.tile_at(at))
	check(act.get("wild", false), "hand: a wild hand grabs another row")
	check(act.cells.has(at), "hand: always takes itself")
