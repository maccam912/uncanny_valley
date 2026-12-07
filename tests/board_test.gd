extends "res://tests/test_base.gd"

const S := Board.Special
const UNMATCHED := ["########", "########", "########", "########", "########", "########", "########", "########"]


func run() -> void:
	initial_fill()
	ninth_column_follows_the_floor()
	three_match()
	four_makes_lantern()
	five_makes_orb()
	corner_makes_bomb()
	tee_makes_bomb()
	square_makes_wisp()
	lantern_fires_in_match()
	free_power_activation()
	orb_takes_a_colour()
	special_pairs()
	wisp_pairs()
	chain_and_replay()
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
		var height: int = Levels.MASKS[mask_name].size()
		for s in 8:
			var b := Board.new(8, height, s * 17 + 3, Levels.mask_rows(mask_name))
			b.fill_initial()
			check(b.find_matches().is_empty(), "%s seed %d starts without matches" % [mask_name, s])
			check(not b.find_moves().is_empty(), "%s seed %d starts with a move" % [mask_name, s])
			check(invariants(b) == "", "%s seed %d fills every cell: %s" % [mask_name, s, invariants(b)])


func ninth_column_follows_the_floor() -> void:
	for n in range(Levels.NINTH_COLUMN, Levels.COUNT + 1):
		var def := Levels.get_level(n)
		var b := LevelSession.new(def, 0, 1).board
		var height: int = Levels.MASKS[def.mask].size()
		check(b.height == height, "L%d plays the whole authored silhouette" % n)
		var attached := false
		for y in height:
			var tile := b.tile_at(Vector2i(8, y))
			if y >= height - Levels.ninth_column_rows(n, height):
				check(tile != null and tile.real, "L%d grows real tiles from the bottom" % n)
				attached = attached or b.active(Vector2i(7, y))
			else:
				check(tile == null, "L%d has unrevealed rows above the new tiles" % n)
		check(attached, "L%d has a playable crossing into the ninth column" % n)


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


func tee_makes_bomb() -> void:
	var b := board_from(["#c##", "cpc#", "#ce#", "#c##"])
	var r := b.swap(Vector2i(1, 0), Vector2i(1, 1))
	check(r.ok, "T: swapping into the junction completes a valid move")
	var first: Dictionary = r.steps[0]
	check(first.groups[0].cells.size() == 5 and first.created.size() == 1, "T: both runs form one group")
	check(first.created[0].special == S.BOMB and first.created[0].pos == Vector2i(1, 1), "T: makes a cauldron at the junction")


func square_makes_wisp() -> void:
	var b := board_from(["ce##", "cc##", "####", "####"])
	b.set_tile(Vector2i(2, 0), Board.CANDLE)
	var a := Vector2i(2, 0)
	var dest := Vector2i(1, 0)
	check(b.find_matches().is_empty(), "square: stable before the move")
	check(b.move_value(a, dest) > 0 and b.move_kinds(a, dest) == [Board.CANDLE], "square: hints recognize a square-only swap")
	var r := b.swap(a, dest)
	var first: Dictionary = r.steps[0]
	check(first.groups.size() == 1 and first.groups[0].cells.size() == 4, "square: all four corners form one group")
	check(first.created.size() == 1 and first.created[0].special == S.WISP and first.created[0].pos == dest, "square: creates a Wisp where the tile landed")
	var with_hole := board_from(["cc#", "c.#", "###"])
	check(with_hole.find_matches().is_empty(), "square: holes cannot complete a square")


func free_power_activation() -> void:
	var p := Vector2i(3, 3)
	var q := Vector2i(4, 3)
	var goal := Vector2i(0, 6)
	for power in [S.LINE_H, S.LINE_V, S.BOMB, S.ORB, S.HAND, S.WISP]:
		for dest in [p, q]:
			var b := board_from(UNMATCHED)
			var tile := b.tile_at(p)
			tile.special = power
			if power == S.ORB:
				tile.kind = -1
			b.wisp_priorities.assign([goal])
			check(b.move_value(p, dest) > 0, "no-match activation is legal for power %d" % power)
			var r := b.swap(p, dest)
			check(r.ok and r.steps[0].groups.is_empty() and r.steps[0].activations.size() == 1, "power %d fires once without a match" % power)
			check(b.find_tile(tile.id).x < 0 and invariants(b) == "", "power %d is spent and the board refills" % power)
			if power == S.WISP:
				var act: Dictionary = r.steps[0].activations[0]
				check(act.targets == [goal] and act.cells.has(goal) and act.cells.has(dest + Vector2i.DOWN), "Wisp hits adjacent tiles and the marked square")
	var isolated := board_from(["c.#", "...", "#.#"])
	isolated.tile_at(Vector2i.ZERO).special = S.WISP
	var moves := isolated.find_moves()
	check(moves.size() == 1 and moves[0].a == moves[0].b, "an isolated Wisp can still be hinted and tapped")
	isolated.tile_at(Vector2i.ZERO).stuck = true
	check(not isolated.swap(Vector2i.ZERO, Vector2i.ZERO).ok, "a stuck special cannot be tapped")
	var dead := board_from(["c"])
	check(dead.find_moves().is_empty() and dead.place_booster("Lantern") and dead.find_moves().size() == 1, "a starting booster works even without any opening swap")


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


func wisp_pairs() -> void:
	var a := Vector2i(3, 3)
	var dest := Vector2i(4, 3)
	var goal := Vector2i(0, 6)
	for partner in [S.WISP, S.LINE_V, S.LINE_H, S.HAND, S.BOMB, S.ORB]:
		for wisp_first in [true, false]:
			var b := board_from(UNMATCHED)
			b.tile_at(a).special = S.WISP if wisp_first else partner
			b.tile_at(dest).special = partner if wisp_first else S.WISP
			b.wisp_priorities.assign([goal])
			var r := b.swap(a, dest)
			var act: Dictionary = r.steps[0].activations[0]
			check(r.ok and act.pair.has(partner) and act.pair.has(S.WISP), "combined Wisp fires in either swap order")
			match partner:
				S.WISP:
					check(act.combo == "wisp_swarm" and act.targets.size() == 3 and act.targets.has(goal), "two Wisps fly to three distinct targets")
				S.BOMB:
					check(act.combo == "wisp_bomb" and act.cells.has(goal + Vector2i(1, -1)), "Wisp delivers the cauldron blast to the goal")
				S.LINE_V:
					check(act.combo == "wisp_line" and act.cells.has(Vector2i(0, 0)), "Wisp delivers a vertical beam at the goal")
				S.LINE_H, S.HAND:
					check(act.combo == "wisp_line" and act.cells.has(Vector2i(7, 6)), "Wisp delivers a row beam at the goal")
				S.ORB:
					check(act.combo == "orb_convert" and act.make == S.WISP and act.converted.size() > 1, "orb turns the Wisp's colour into a swarm")
			check(invariants(b) == "" and b.find_matches().is_empty(), "combined Wisp refills to a settled board")


func chain_and_replay() -> void:
	var b := board_from(UNMATCHED)
	var origin := Vector2i(1, 2)
	var wisp := Vector2i(5, 2)
	var goal := Vector2i(5, 7)
	b.tile_at(origin).special = S.LINE_H
	b.tile_at(wisp).special = S.WISP
	b.wisp_priorities.assign([goal])
	var before := b.save_state()
	var first := b.swap(origin, origin)
	var acts: Array = first.steps[0].activations
	check(acts.size() == 2 and acts[1].targets == [goal], "a line chains into a Wisp exactly once")
	b.load_state(before)
	var replay := b.swap(origin, origin)
	check(first.steps == replay.steps, "rewinding a guided chain restores its goals, positions and refills")
	b = board_from(UNMATCHED)
	b.tile_at(origin).special = S.LINE_H
	b.tile_at(origin + Vector2i.RIGHT).special = S.BOMB
	var wide := b.swap(origin, origin + Vector2i.RIGHT)
	var blast: Dictionary = wide.steps[0].activations[0]
	check(blast.combo == "wide_cross" and blast.cells.size() == 39, "a lantern and a cauldron clear three full rows and columns")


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
	b.rise_next_refill = true
	var r := b.swap(Vector2i(2, 4), Vector2i(2, 3))
	var rising := 0
	for s in r.steps[0].spawns:
		if s.upward:
			check(s.from.y >= b.height, "upward: tile refills from below")
			rising += 1
	check(rising == 1 and not b.rise_next_refill, "upward: one cleared column rises once")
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
