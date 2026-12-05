class_name Board
extends RefCounted
## Pure match-3 rules. No nodes, no rendering: a whole level can be played in a test.
##
## Coordinates are Vector2i(x, y) with y = 0 at the top. Every mutating call returns
## plain dictionaries describing what happened so the view can animate it step by step.

const KINDS := 6
const CANDLE := 0
const MOON := 1
const SKULL := 2
const EYE := 3
const BAT := 4
const POTION := 5
const KIND_NAMES := ["candle", "moon", "skull", "eye", "bat", "potion"]

enum Special { NONE, LINE_H, LINE_V, BOMB, ORB, HAND }

const BOOSTERS := {"Lantern": Special.LINE_V, "Crystal Ball": Special.ORB, "Cauldron": Special.BOMB}

const TILE_POINTS := 20
const CREATE_POINTS := {Special.LINE_H: 60, Special.LINE_V: 60, Special.BOMB: 90, Special.ORB: 150, Special.HAND: 60}


class Tile:
	extends RefCounted
	var id: int
	var kind: int
	var special: int = 0
	var letter: String = ""
	var stuck: bool = false
	var real: bool = false

	func _init(p_id: int, p_kind: int) -> void:
		id = p_id
		kind = p_kind

	func to_dict(pos: Vector2i) -> Dictionary:
		return {"id": id, "pos": pos, "kind": kind, "special": special, "letter": letter, "stuck": stuck, "real": real}


var width: int
var height: int
var mask: Array = []  # mask[x][y] -> bool, whether the cell exists
var grid: Array = []  # grid[x][y] -> Tile or null
var rng := RandomNumberGenerator.new()
var next_id := 1

# Knobs the glitch director turns. All of them change what drops, never the rules.
var eye_bias := 0.0  # extra weight added to the eye tile in refills
var lucky_queue := 0  # forced eye drops remaining (the "Lucky!" streak)
var pending_letters: Array[String] = []  # charm letters waiting to drop
var rise_next_refill := false  # one column refills from below on the next clear
var hand_mode := false  # 4-matches make the Hand instead of a lantern
var hand_wild := 0.0  # chance the Hand grabs a row the player did not target
var realistic_column := -1  # tiles spawning in this column are drawn "real"

# Running totals for goals, the Charm Book and the finale's tile pool.
var cleared_by_kind := [0, 0, 0, 0, 0, 0]
var matches_made := 0
var letters_collected: Array[String] = []
var seals_broken := 0
var specials_made := 0
var biggest_combo := 0


func _init(p_width := 8, p_height := 8, seed_value := 1, p_mask: Array = []) -> void:
	width = p_width
	height = p_height
	rng.seed = seed_value
	mask.clear()
	grid.clear()
	for x in width:
		var col_mask := []
		var col := []
		for y in height:
			var on := true
			if not p_mask.is_empty():
				on = bool(p_mask[x][y])
			col_mask.append(on)
			col.append(null)
		mask.append(col_mask)
		grid.append(col)


# ---------------------------------------------------------------- queries

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func active(p: Vector2i) -> bool:
	return in_bounds(p) and mask[p.x][p.y]


func tile_at(p: Vector2i) -> Tile:
	if not active(p):
		return null
	return grid[p.x][p.y]


func kind_at(p: Vector2i) -> int:
	var t := tile_at(p)
	if t == null or t.special == Special.ORB:
		return -1
	return t.kind


func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in height:
		for x in width:
			if mask[x][y]:
				out.append(Vector2i(x, y))
	return out


func find_tile(id: int) -> Vector2i:
	for x in width:
		for y in height:
			var t: Tile = grid[x][y]
			if t != null and t.id == id:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func snapshot() -> Array:
	var rows := []
	for p in cells():
		var t := tile_at(p)
		if t != null:
			rows.append(t.to_dict(p))
	return rows


func count_kind(kind: int) -> int:
	var n := 0
	for p in cells():
		if kind_at(p) == kind:
			n += 1
	return n


func stuck_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in cells():
		var t := tile_at(p)
		if t != null and t.stuck:
			out.append(p)
	return out


# ---------------------------------------------------------------- setup

func _new_tile(kind: int) -> Tile:
	var t := Tile.new(next_id, kind)
	next_id += 1
	return t


func _random_kind(avoid: Array = []) -> int:
	if lucky_queue > 0 and not avoid.has(EYE):
		lucky_queue -= 1
		return EYE
	var weights := []
	var total := 0.0
	for k in KINDS:
		var w := 0.0 if avoid.has(k) else 1.0
		if k == EYE and w > 0.0:
			w += eye_bias
		weights.append(w)
		total += w
	if total <= 0.0:
		return rng.randi_range(0, KINDS - 1)
	var r := rng.randf() * total
	for k in KINDS:
		r -= weights[k]
		if r <= 0.0:
			return k
	return KINDS - 1


func fill_initial() -> void:
	## Fills every empty cell so there are no matches and at least one move.
	for attempt in 50:
		for x in width:
			for y in height:
				if mask[x][y] and (grid[x][y] == null or not grid[x][y].stuck):
					grid[x][y] = null
		for y in height:
			for x in width:
				var p := Vector2i(x, y)
				if not mask[x][y] or grid[x][y] != null:
					continue
				grid[x][y] = _new_tile(_random_kind(_kinds_that_would_match(p)))
		if find_matches().is_empty() and not find_moves().is_empty():
			return
	# Extremely unlikely; shuffle guarantees a move.
	shuffle()


func _kinds_that_would_match(p: Vector2i) -> Array:
	var avoid := []
	var l1 := kind_at(p + Vector2i(-1, 0))
	if l1 >= 0 and l1 == kind_at(p + Vector2i(-2, 0)):
		avoid.append(l1)
	var u1 := kind_at(p + Vector2i(0, -1))
	if u1 >= 0 and u1 == kind_at(p + Vector2i(0, -2)):
		avoid.append(u1)
	var r1 := kind_at(p + Vector2i(1, 0))
	if r1 >= 0 and r1 == kind_at(p + Vector2i(2, 0)):
		avoid.append(r1)
	var d1 := kind_at(p + Vector2i(0, 1))
	if d1 >= 0 and d1 == kind_at(p + Vector2i(0, 2)):
		avoid.append(d1)
	return avoid


func place_stuck(count: int) -> Array[Vector2i]:
	## Marks `count` random tiles as seals that refuse to be swapped or moved.
	var candidates: Array[Vector2i] = []
	for p in cells():
		var t := tile_at(p)
		if t != null and not t.stuck and t.special == Special.NONE and p.y >= 2:
			candidates.append(p)
	var placed: Array[Vector2i] = []
	for i in count:
		if candidates.is_empty():
			break
		var idx := rng.randi_range(0, candidates.size() - 1)
		var p: Vector2i = candidates[idx]
		candidates.remove_at(idx)
		tile_at(p).stuck = true
		placed.append(p)
	return placed


func set_tile(p: Vector2i, kind: int, special := Special.NONE) -> Tile:
	## Test and director helper: puts a fresh tile at p.
	var t := _new_tile(kind)
	t.special = special
	grid[p.x][p.y] = t
	return t


func place_booster(booster: String) -> bool:
	if not BOOSTERS.has(booster):
		return false
	# Put it on a tile the player can already use in a match on the opening board.
	for move in find_moves():
		var a: Vector2i = move.a
		var b: Vector2i = move.b
		_raw_swap(a, b)
		var tile: Tile = null
		for destination in [a, b]:
			var candidate := tile_at(destination)
			if _would_match_at(destination) and candidate.special == Special.NONE and not candidate.real:
				tile = candidate
				break
		_raw_swap(a, b)
		if tile != null:
			tile.special = BOOSTERS[booster]
			if tile.special == Special.ORB:
				tile.kind = -1
			return true
	return false


# ---------------------------------------------------------------- matching

func find_matches() -> Array:
	## Returns groups: {cells: Array[Vector2i], kind, runs: [{cells, horizontal}]}
	var runs := []
	for y in height:
		var x := 0
		while x < width:
			var k := kind_at(Vector2i(x, y))
			var end := x + 1
			if k >= 0:
				while end < width and kind_at(Vector2i(end, y)) == k:
					end += 1
				if end - x >= 3:
					var run_cells: Array[Vector2i] = []
					for i in range(x, end):
						run_cells.append(Vector2i(i, y))
					runs.append({"cells": run_cells, "horizontal": true, "kind": k})
			x = end
	for x in width:
		var y := 0
		while y < height:
			var k := kind_at(Vector2i(x, y))
			var end := y + 1
			if k >= 0:
				while end < height and kind_at(Vector2i(x, end)) == k:
					end += 1
				if end - y >= 3:
					var run_cells: Array[Vector2i] = []
					for i in range(y, end):
						run_cells.append(Vector2i(x, i))
					runs.append({"cells": run_cells, "horizontal": false, "kind": k})
			y = end
	# Union runs that share a cell (L and T shapes).
	var groups := []
	for run in runs:
		var merged := false
		for g in groups:
			if g.kind != run.kind:
				continue
			for c in run.cells:
				if g.cells.has(c):
					merged = true
					break
			if merged:
				for c in run.cells:
					if not g.cells.has(c):
						g.cells.append(c)
				g.runs.append(run)
				break
		if not merged:
			var cells_copy: Array[Vector2i] = []
			cells_copy.append_array(run.cells)
			groups.append({"cells": cells_copy, "kind": run.kind, "runs": [run]})
	# A second pass catches chains merged through a later run.
	var changed := true
	while changed:
		changed = false
		for i in groups.size():
			for j in range(i + 1, groups.size()):
				var a: Dictionary = groups[i]
				var b: Dictionary = groups[j]
				if a.kind != b.kind:
					continue
				var touching := false
				for c in b.cells:
					if a.cells.has(c):
						touching = true
						break
				if touching:
					for c in b.cells:
						if not a.cells.has(c):
							a.cells.append(c)
					a.runs.append_array(b.runs)
					groups.remove_at(j)
					changed = true
					break
			if changed:
				break
	return groups


func special_for_group(group: Dictionary) -> int:
	var longest := 0
	var has_h := false
	var has_v := false
	var long_horizontal := false
	for run in group.runs:
		var n: int = run.cells.size()
		if n > longest:
			longest = n
			long_horizontal = run.horizontal
		if run.horizontal:
			has_h = true
		else:
			has_v = true
	if longest >= 5:
		return Special.ORB
	if has_h and has_v:
		return Special.BOMB
	if longest == 4:
		if hand_mode:
			return Special.HAND
		# A horizontal four makes a lantern that shines down its column.
		return Special.LINE_V if long_horizontal else Special.LINE_H
	return Special.NONE


func _would_match_at(p: Vector2i) -> bool:
	var k := kind_at(p)
	if k < 0:
		return false
	var h := 1
	var i := p.x - 1
	while kind_at(Vector2i(i, p.y)) == k:
		h += 1
		i -= 1
	i = p.x + 1
	while kind_at(Vector2i(i, p.y)) == k:
		h += 1
		i += 1
	if h >= 3:
		return true
	var v := 1
	i = p.y - 1
	while kind_at(Vector2i(p.x, i)) == k:
		v += 1
		i -= 1
	i = p.y + 1
	while kind_at(Vector2i(p.x, i)) == k:
		v += 1
		i += 1
	return v >= 3


func can_swap(a: Vector2i, b: Vector2i) -> String:
	## "" when the swap is allowed to be attempted, otherwise a reason.
	if not active(a) or not active(b):
		return "outside"
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return "not_adjacent"
	var ta := tile_at(a)
	var tb := tile_at(b)
	if ta == null or tb == null:
		return "empty"
	if ta.stuck or tb.stuck:
		return "stuck"
	return ""


func _raw_swap(a: Vector2i, b: Vector2i) -> void:
	var t = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = t


func _is_special_swap(ta: Tile, tb: Tile) -> bool:
	if ta.special == Special.ORB or tb.special == Special.ORB:
		return true
	return ta.special != Special.NONE and tb.special != Special.NONE


func move_value(a: Vector2i, b: Vector2i) -> int:
	## 0 if the swap does nothing, otherwise a rough size of what it would clear.
	if can_swap(a, b) != "":
		return 0
	var ta := tile_at(a)
	var tb := tile_at(b)
	if _is_special_swap(ta, tb):
		return 20
	_raw_swap(a, b)
	var value := 0
	for p in [a, b]:
		if _would_match_at(p):
			value += 3
			var t := tile_at(p)
			if t.special != Special.NONE:
				value += 6
	if value > 0:
		for g in find_matches():
			value += g.cells.size()
			if special_for_group(g) != Special.NONE:
				value += 8
	_raw_swap(a, b)
	return value


func move_kinds(a: Vector2i, b: Vector2i) -> Array:
	## Which colours a swap would match (for hints and the balance bot).
	var out := []
	if can_swap(a, b) != "":
		return out
	var ta := tile_at(a)
	var tb := tile_at(b)
	if ta.special == Special.ORB and tb.special != Special.ORB:
		return [tb.kind]
	if tb.special == Special.ORB and ta.special != Special.ORB:
		return [ta.kind]
	_raw_swap(a, b)
	for p in [a, b]:
		if _would_match_at(p) and not out.has(kind_at(p)):
			out.append(kind_at(p))
	_raw_swap(a, b)
	return out


func find_moves() -> Array:
	## Every useful swap as {a, b, value}, best first.
	var moves := []
	for p in cells():
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = p + d
			var v := move_value(p, q)
			if v > 0:
				moves.append({"a": p, "b": q, "value": v})
	moves.sort_custom(func(m1, m2): return m1.value > m2.value)
	return moves


# ---------------------------------------------------------------- the move

func swap(a: Vector2i, b: Vector2i, wild_hand_roll := -1.0) -> Dictionary:
	## Attempts the player's swap. On success the board fully settles and every
	## cascade step is returned for the view to play back.
	var reason := can_swap(a, b)
	if reason != "":
		return {"ok": false, "reason": reason, "steps": [], "score": 0}
	var ta := tile_at(a)
	var tb := tile_at(b)
	_raw_swap(a, b)
	var forced := []
	if _is_special_swap(ta, tb):
		forced = _special_swap_activations(b, a, ta, tb)
	elif find_matches().is_empty():
		_raw_swap(a, b)
		return {"ok": false, "reason": "no_match", "steps": [], "score": 0}
	if wild_hand_roll >= 0.0:
		_wild_roll_override = wild_hand_roll
	var steps := _resolve([a, b], forced)
	_wild_roll_override = -1.0
	var total := 0
	for s in steps:
		total += s.score
	return {"ok": true, "reason": "", "steps": steps, "score": total}


var _wild_roll_override := -1.0


func _special_swap_activations(target: Vector2i, other: Vector2i, moved: Tile, stayed: Tile) -> Array:
	## `moved` now sits at `target`, `stayed` now sits at `other`.
	var s1 := moved.special
	var s2 := stayed.special
	var acts := []
	if s1 == Special.ORB and s2 == Special.ORB:
		var all_cells: Array[Vector2i] = []
		for p in cells():
			if tile_at(p) != null:
				all_cells.append(p)
		acts.append({"pos": target, "special": Special.ORB, "kind": -1, "cells": all_cells, "combo": "orb_orb", "consume": [target, other]})
		return acts
	if s1 == Special.ORB or s2 == Special.ORB:
		var orb_pos := target if s1 == Special.ORB else other
		var partner_pos := other if s1 == Special.ORB else target
		var partner: Tile = tile_at(partner_pos)
		var k := partner.kind
		if partner.special == Special.NONE:
			var hits: Array[Vector2i] = [orb_pos]
			for p in cells():
				if kind_at(p) == k:
					hits.append(p)
			acts.append({"pos": orb_pos, "special": Special.ORB, "kind": k, "cells": hits, "combo": "orb_color", "consume": [orb_pos]})
			return acts
		# Orb + special: every tile of the partner's colour becomes that special and fires.
		var make := partner.special
		var converted: Array[Vector2i] = []
		for p in cells():
			var t := tile_at(p)
			if t != null and kind_at(p) == k and not t.stuck:
				if make == Special.LINE_H or make == Special.LINE_V:
					t.special = Special.LINE_H if rng.randf() < 0.5 else Special.LINE_V
				else:
					t.special = make
				converted.append(p)
		acts.append({"pos": orb_pos, "special": Special.ORB, "kind": k, "cells": [orb_pos], "combo": "orb_convert", "converted": converted, "make": make, "consume": [orb_pos]})
		for p in converted:
			acts.append(_activation_for(p, tile_at(p)))
		return acts
	# Two non-orb specials.
	var pair := [s1, s2]
	var area: Array[Vector2i] = []
	var combo := ""
	var lines := 0
	for s in pair:
		if s == Special.LINE_H or s == Special.LINE_V or s == Special.HAND:
			lines += 1
	var bombs := 0
	for s in pair:
		if s == Special.BOMB:
			bombs += 1
	if lines == 2:
		combo = "cross"
		for p in cells():
			if p.x == target.x or p.y == target.y:
				area.append(p)
	elif bombs == 2:
		combo = "big_bomb"
		for p in cells():
			if absi(p.x - target.x) <= 2 and absi(p.y - target.y) <= 2:
				area.append(p)
	else:
		combo = "wide_cross"
		for p in cells():
			if absi(p.x - target.x) <= 1 or absi(p.y - target.y) <= 1:
				area.append(p)
	moved.special = Special.NONE
	stayed.special = Special.NONE
	acts.append({"pos": target, "special": s1, "kind": moved.kind, "cells": area, "combo": combo, "pair": pair, "consume": [target, other]})
	return acts


func _activation_for(p: Vector2i, t: Tile) -> Dictionary:
	var area: Array[Vector2i] = []
	var act := {"pos": p, "special": t.special, "kind": t.kind, "cells": area, "combo": ""}
	match t.special:
		Special.LINE_H:
			for x in width:
				if active(Vector2i(x, p.y)):
					area.append(Vector2i(x, p.y))
		Special.LINE_V:
			for y in height:
				if active(Vector2i(p.x, y)):
					area.append(Vector2i(p.x, y))
		Special.HAND:
			var row := p.y
			var roll := _wild_roll_override if _wild_roll_override >= 0.0 else rng.randf()
			if hand_wild > 0.0 and roll < hand_wild:
				row = rng.randi_range(0, height - 1)
				act["wild"] = true
			act["row"] = row
			for x in width:
				if active(Vector2i(x, row)):
					area.append(Vector2i(x, row))
			if not area.has(p):
				area.append(p)
		Special.BOMB:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var q := p + Vector2i(dx, dy)
					if active(q):
						area.append(q)
		Special.ORB:
			# Caught in a blast: takes the most common colour with it.
			var best := -1
			var best_n := -1
			for k in KINDS:
				var n := count_kind(k)
				if n > best_n:
					best_n = n
					best = k
			act["kind"] = best
			area.append(p)
			for q in cells():
				if kind_at(q) == best:
					area.append(q)
	return act


func _resolve(swap_cells: Array, forced: Array) -> Array:
	var steps := []
	var combo := 0
	var recent: Array = swap_cells.duplicate()
	var pending := forced
	while true:
		var groups := find_matches()
		if groups.is_empty() and pending.is_empty():
			break
		combo += 1
		biggest_combo = maxi(biggest_combo, combo)
		var step := {"combo": combo, "groups": [], "activations": [], "cleared": [], "created": [], "falls": [], "spawns": [], "score": 0, "letters": [], "seals": [], "cleared_by_kind": [0, 0, 0, 0, 0, 0]}
		var clear := {}  # Vector2i -> true
		var creations := []  # {pos, special, kind}
		var protected := {}  # cells becoming specials
		for g in groups:
			matches_made += 1
			var spec := special_for_group(g)
			var group_info := {"cells": g.cells.duplicate(), "kind": g.kind, "special": spec}
			step.groups.append(group_info)
			if spec != Special.NONE:
				var at := _choose_special_cell(g, recent, spec)
				if at.x >= 0:
					creations.append({"pos": at, "special": spec, "kind": g.kind})
					protected[at] = true
					group_info["at"] = at
			for c in g.cells:
				clear[c] = true
		# Activations: forced ones from a special swap, plus any special caught in a match.
		var queue := []
		var fired := {}
		for act in pending:
			queue.append(act)
			fired[act.pos] = true
			for c in act.get("consume", []):
				fired[c] = true
				clear[c] = true
		pending = []
		for c in clear.keys():
			var t := tile_at(c)
			if t != null and t.special != Special.NONE and not fired.has(c):
				fired[c] = true
				queue.append(_activation_for(c, t))
		while not queue.is_empty():
			var act: Dictionary = queue.pop_front()
			step.activations.append(act)
			for c in act.cells:
				if not active(c):
					continue
				clear[c] = true
				var t := tile_at(c)
				if t != null and t.special != Special.NONE and not fired.has(c):
					fired[c] = true
					queue.append(_activation_for(c, t))
		# A cell hit by a blast cannot also become a new special.
		for cr in creations.duplicate():
			var hit := false
			for act in step.activations:
				if act.cells.has(cr.pos):
					hit = true
			if hit:
				creations.erase(cr)
				protected.erase(cr.pos)
		# Remove tiles.
		var gained := 0
		for c in clear.keys():
			if protected.has(c):
				continue
			var t := tile_at(c)
			if t == null:
				continue
			step.cleared.append(t.to_dict(c))
			if t.kind >= 0 and t.kind < KINDS and t.special != Special.ORB:
				step.cleared_by_kind[t.kind] += 1
			if t.letter != "":
				letters_collected.append(t.letter)
				step.letters.append(t.letter)
			if t.stuck:
				seals_broken += 1
				step.seals.append(c)
			grid[c.x][c.y] = null
			gained += TILE_POINTS * combo
		for cr in creations:
			var t := tile_at(cr.pos)
			if t == null:
				continue
			t.special = cr.special
			t.stuck = false
			if cr.special == Special.ORB:
				t.kind = -1
			# The tile that became special still counts toward its colour's goal.
			if cr.kind >= 0:
				step.cleared_by_kind[cr.kind] += 1
			specials_made += 1
			gained += CREATE_POINTS.get(cr.special, 0) * combo
			step.created.append({"id": t.id, "pos": cr.pos, "kind": t.kind, "special": cr.special, "from_kind": cr.kind})
		for k in KINDS:
			cleared_by_kind[k] += step.cleared_by_kind[k]
		step.score = gained
		var moved := _gravity_and_refill(step)
		recent = moved
		steps.append(step)
		if combo > 60:
			break  # Safety valve; a board can't cascade forever.
	return steps


func _choose_special_cell(g: Dictionary, recent: Array, spec: int) -> Vector2i:
	var options: Array[Vector2i] = []
	for c in g.cells:
		var t := tile_at(c)
		if t != null and t.special == Special.NONE and not t.stuck:
			options.append(c)
	if options.is_empty():
		return Vector2i(-1, -1)
	if spec == Special.BOMB:
		# The corner where the two runs cross.
		for c in options:
			var in_h := false
			var in_v := false
			for run in g.runs:
				if run.cells.has(c):
					if run.horizontal:
						in_h = true
					else:
						in_v = true
			if in_h and in_v:
				return c
	for c in recent:
		if options.has(c):
			return c
	return options[options.size() / 2]


func _gravity_and_refill(step: Dictionary) -> Array:
	var moved := []
	var rising_column := -1
	if rise_next_refill and not step.cleared.is_empty():
		var tile: Dictionary = step.cleared[rng.randi_range(0, step.cleared.size() - 1)]
		rising_column = tile.pos.x
		rise_next_refill = false
	for x in width:
		var upward := x == rising_column
		var slots: Array[int] = []
		if upward:
			for y in height:
				if mask[x][y] and not (grid[x][y] != null and grid[x][y].stuck):
					slots.append(y)
		else:
			for y in range(height - 1, -1, -1):
				if mask[x][y] and not (grid[x][y] != null and grid[x][y].stuck):
					slots.append(y)
		if slots.is_empty():
			continue
		var tiles := []
		var origins := []
		for y in slots:
			if grid[x][y] != null:
				tiles.append(grid[x][y])
				origins.append(y)
				grid[x][y] = null
		for i in tiles.size():
			var y: int = slots[i]
			grid[x][y] = tiles[i]
			if origins[i] != y:
				step.falls.append({"id": tiles[i].id, "from": Vector2i(x, origins[i]), "to": Vector2i(x, y)})
				moved.append(Vector2i(x, y))
		for i in range(tiles.size(), slots.size()):
			var y: int = slots[i]
			var t := _new_tile(_random_kind())
			if not pending_letters.is_empty() and rng.randf() < 0.35:
				t.letter = pending_letters.pop_front()
			if x == realistic_column:
				t.real = true
			grid[x][y] = t
			# Spawned tiles queue up just past the edge they enter from.
			var queued := i - tiles.size()
			var from_y := (height + queued) if upward else (-1 - queued)
			var d := t.to_dict(Vector2i(x, y))
			d["from"] = Vector2i(x, from_y)
			d["upward"] = upward
			step.spawns.append(d)
			moved.append(Vector2i(x, y))
	return moved


# ---------------------------------------------------------------- upkeep

func shuffle() -> Dictionary:
	## Rearranges movable tiles until there is no match and at least one move.
	var movable: Array[Vector2i] = []
	for p in cells():
		var t := tile_at(p)
		if t != null and not t.stuck:
			movable.append(p)
	var before := {}
	for p in movable:
		before[tile_at(p).id] = p
	for attempt in 200:
		var tiles := []
		for p in movable:
			tiles.append(tile_at(p))
		for i in range(tiles.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = tiles[i]
			tiles[i] = tiles[j]
			tiles[j] = tmp
		for i in movable.size():
			grid[movable[i].x][movable[i].y] = tiles[i]
		if find_matches().is_empty() and not find_moves().is_empty():
			break
		if attempt > 150:
			# Re-roll colours as a last resort.
			for p in movable:
				var t := tile_at(p)
				if t.special == Special.NONE:
					t.kind = _random_kind(_kinds_that_would_match(p))
	var moves := []
	for p in movable:
		var t := tile_at(p)
		moves.append({"id": t.id, "from": before[t.id], "to": p, "kind": t.kind})
	return {"moves": moves}


func force_cascade() -> Dictionary:
	## The self-cascade glitch: quietly recolours one tile so the board matches
	## again with nobody touching it. Returns the recolour plus the steps.
	var options := []
	for p in cells():
		var t := tile_at(p)
		if t == null or t.special != Special.NONE or t.stuck:
			continue
		var old := t.kind
		for k in KINDS:
			if k == old:
				continue
			t.kind = k
			if _would_match_at(p):
				options.append({"pos": p, "kind": k, "old": old})
		t.kind = old
	if options.is_empty():
		return {"ok": false, "steps": []}
	var pick: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	var tile := tile_at(pick.pos)
	tile.kind = pick.kind
	var steps := _resolve([pick.pos], [])
	var total := 0
	for s in steps:
		total += s.score
	return {"ok": true, "recolor": {"id": tile.id, "pos": pick.pos, "kind": pick.kind, "old": pick.old}, "steps": steps, "score": total}


func save_state() -> Dictionary:
	var tiles := []
	for x in width:
		for y in height:
			var t: Tile = grid[x][y]
			if t != null:
				tiles.append([x, y, t.id, t.kind, t.special, t.letter, t.stuck, t.real])
	return {
		"tiles": tiles, "next_id": next_id, "cleared": cleared_by_kind.duplicate(),
		"matches": matches_made, "letters": letters_collected.duplicate(), "seals": seals_broken,
		"specials": specials_made, "rng_state": rng.state, "rise_next_refill": rise_next_refill,
	}


func load_state(s: Dictionary) -> void:
	for x in width:
		for y in height:
			grid[x][y] = null
	for row in s.tiles:
		var t := Tile.new(row[2], row[3])
		t.special = row[4]
		t.letter = row[5]
		t.stuck = row[6]
		t.real = row[7]
		grid[row[0]][row[1]] = t
	next_id = s.next_id
	cleared_by_kind = s.cleared.duplicate()
	matches_made = s.matches
	letters_collected.assign(s.letters)
	seals_broken = s.seals
	specials_made = s.specials
	rng.state = s.rng_state
	rise_next_refill = s.get("rise_next_refill", false)
