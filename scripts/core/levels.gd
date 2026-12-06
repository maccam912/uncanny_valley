class_name Levels
extends RefCounted
## The sixty levels. Each world opens clean and wears down; the numbers are honest.

const COUNT := 60
const FINALE := 61  # Level 23½ is stored as 61 so it sorts after everything.

const WORLD_NAMES := [
	"Candlewick Meadow",
	"Moonbutton Hills",
	"Gumdrop Gully",
	"Velvet Hollow",
	"Stitchwood",
	"Under",
]

# The Charm Book fills left to right, one letter every few levels, done at W4-10.
const CHARM_WORD := "UNDERTHEBOARD"
const CHARM_LEVELS := [5, 8, 11, 13, 16, 19, 22, 25, 28, 31, 34, 37, 40]

const MASKS := {
	"full": [
		"########", "########", "########", "########",
		"########", "########", "########", "########"],
	"rounded": [
		".######.", "########", "########", "########",
		"########", "########", "########", ".######."],
	"heart": [
		".##..##.", "########", "########", "########", "########",
		".######.", ".######.", "..####..", "...##..."],
	"cross": [
		"..####..", "..####..", "########", "########",
		"########", "########", "..####..", "..####.."],
	"pillars": [
		"########", "########", "##.##.##", "##.##.##", "########",
		"########", "##.##.##", "##.##.##", "########", "########"],
	"diamond": [
		"..####..", ".######.", "########", "########",
		"########", "########", ".######.", "..####.."],
	"eye": [
		"..####..", ".######.", "########", "###..###",
		"###..###", "########", ".######.", "..####.."],
	"keyhole": [
		"..####..", ".######.", "###..###", "###..###",
		".######.", "..####..", "...###..", "...####.",
		"...####.", "...##...", "...####.", "...####."],
	"bars": [
		"#.######", "#.######", "########", "########",
		"########", "########", "######.#", "######.#"],
	"bell": [
		"...##...", "..####..", ".######.", ".######.", ".######.",
		"########", "########", "########", "...##..."],
	"candle": [
		"....##..", "...###..", "...###..", "..####..", "..####..",
		".######.", ".######.", ".######.", ".######.", "########", "########"],
	"hourglass": [
		"########", "########", ".######.", "..####..", "...##...",
		"...##...", "..####..", ".######.", "########", "########"],
	"switchback": [
		"######..", "######..", "..######", "..######", "....####",
		"..######", ".######.", "######..", "####....", "######..", "######.."],
	"aqueduct": [
		"###..###", "###..###", "###..###", "########", "########",
		"###..###", "###..###", "########", "########", "###..###", "###..###"],
	"chalice": [
		"##....##", "###..###", "########", "########", ".######.", "..####..",
		"...##...", "...##...", "...##...", "..####..", ".######.", "########"],
	"stairs": [
		"####....", "####....", "#####...", ".####...", ".#####..", "..####..",
		"..#####.", "...####.", "...#####", "....####", "...#####", "..######"],
	"spool": [
		".######.", "########", "########", "..####..", ".######.", ".######.",
		".######.", ".######.", "..####..", "########", "########", ".######."],
	"socket": [
		"..####..", ".######.", "########", "###..###", "##....##",
		"##....##", "###..###", "########", ".######.", "..####..", "..####.."],
}

const WORLD_MASKS := [
	["full", "bell", "candle", "rounded", "hourglass", "cross", "diamond", "spool", "switchback", "heart"],
	["stairs", "heart", "aqueduct", "bell", "candle", "hourglass", "switchback", "pillars", "chalice", "eye"],
	["spool", "switchback", "heart", "pillars", "stairs", "diamond", "aqueduct", "chalice", "hourglass", "keyhole"],
	["stairs", "socket", "candle", "keyhole", "spool", "bars", "hourglass", "stairs", "aqueduct", "pillars"],
	["socket", "spool", "bars", "switchback", "pillars", "hourglass", "aqueduct", "stairs", "keyhole", "socket"],
	["aqueduct", "stairs", "hourglass", "cross", "socket", "keyhole", "chalice", "spool", "switchback", "keyhole"],
]

# Hand tuning from the balance bot (tests/balance_test.gd), as goal multipliers.
const TUNE := {37: 0.82, 45: 0.85}

# Narrow crossings and sequential runes take extra moves to work through.
const CHALLENGE_MOVES := {
	9: 15, 13: 22, 16: 23, 19: 20, 24: 18, 30: 24,
	33: 13, 37: 14, 40: 17, 45: 20, 49: 21, 50: 16,
}

# The last board in each world previews its results beat. Board 34 is the
# first overdraft: zero is the honest opening balance, not a fail screen.
const SET_PIECES := {
	10: {"moves": 20, "goals": [{"type": "collect", "kind": Board.CANDLE, "count": 10}, {"type": "collect", "kind": Board.MOON, "count": 10}]},
	20: {"moves": 20, "goals": [{"type": "collect", "kind": Board.SKULL, "count": 12}]},
	30: {"moves": 21, "goals": [{"type": "runes", "count": 5}, {"type": "fire", "count": 3}]},
	34: {"moves": 0, "goals": [{"type": "collect", "kind": Board.MOON, "count": 9}]},
	40: {"moves": 23, "goals": [{"type": "collect", "kind": Board.EYE, "count": 13}, {"type": "collect", "kind": Board.CANDLE, "count": 13}]},
	50: {"moves": 20, "goals": [{"type": "collect", "kind": Board.EYE, "count": 10}, {"type": "collect", "kind": Board.SKULL, "count": 10}]},
	60: {"moves": 23, "goals": [{"type": "collect", "kind": Board.EYE, "count": 23}]},
}

# Each world revisits the verbs in a different order. Its last board uses the
# authored set piece above; board 30 also turns the keyhole into a rune path.
const WORLD_GOALS := [
	["score", "collect", "score", "wax", "craft", "fire", "collect", "cascade", "runes", ""],
	["collect", "wax", "cascade", "craft", "collect+fire", "runes", "score", "wax+collect", "fire", ""],
	["craft", "runes", "collect+collect", "fire", "wax", "collect", "cascade", "craft+collect", "wax+fire", ""],
	["runes", "fire", "wax+collect", "", "cascade", "craft+fire", "score", "runes+collect", "wax", ""],
	["fire", "wax", "craft+collect", "runes", "collect", "cascade+fire", "wax+collect", "score", "runes", ""],
	["wax+fire", "runes", "cascade", "craft+fire", "score", "runes+collect", "fire", "wax", "cascade+collect", ""],
]

# Use a smaller count when a second objective shares the move budget.
const SINGLE_TARGETS := {"wax": 10, "runes": 5, "craft": 5, "fire": 5, "cascade": 8}
const PAIRED_TARGETS := {"wax": 7, "runes": 4, "craft": 4, "fire": 3, "cascade": 7}

# Two wax patches flank the board. Rune sequences either curl around the
# middle or descend the board. All footprints use an eight-row reference.
const WAX_PATCH := [
	Vector2i(2, 3), Vector2i(5, 5), Vector2i(1, 3), Vector2i(6, 5),
	Vector2i(2, 2), Vector2i(5, 4), Vector2i(1, 2), Vector2i(6, 4),
	Vector2i(2, 4), Vector2i(5, 6),
]
const RUNE_PATH := [
	Vector2i(2, 4), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 4),
	Vector2i(5, 3),
]
const RUNE_TRAIL := [
	Vector2i(2, 1), Vector2i(4, 2), Vector2i(5, 4), Vector2i(3, 5), Vector2i(2, 6),
]


static func _marked_goal(type: String, n: int, mask_name: String, count: int) -> Dictionary:
	var rows: Array = MASKS[mask_name]
	var floor_cells: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				floor_cells.append(Vector2i(x, y))
	var pattern: Array = WAX_PATCH
	if type == "runes":
		pattern = RUNE_PATH if n % 4 < 2 else RUNE_TRAIL
	var marks: Array[Vector2i] = []
	for cell: Vector2i in pattern:
		var x := cell.x if n % 2 == 0 else 7 - cell.x
		var row := cell.y if n % 3 == 0 else 7 - cell.y
		var target := Vector2i(x, roundi(row * (rows.size() - 1) / 7.0))
		# Lay the design along the actual floor, including the narrow necks.
		var nearest := floor_cells[0]
		for candidate in floor_cells:
			if target.distance_squared_to(candidate) < target.distance_squared_to(nearest):
				nearest = candidate
		marks.append(nearest)
		floor_cells.erase(nearest)
		if marks.size() == count:
			break
	return {"type": type, "count": marks.size(), "cells": marks}


static func goal_target(goal: Dictionary) -> int:
	return int(goal.target) if goal.type == "score" else int(goal.count)


static func goal_text(goal: Dictionary) -> String:
	var count := goal_target(goal)
	match goal.type:
		"score":
			return "Score %d" % count
		"collect":
			return "Collect %d %ss" % [count, Board.KIND_NAMES[goal.kind]]
		"wax":
			return "Melt %d wax spots" % count
		"runes":
			return "Trace %d runes" % count
		"craft":
			return "Make %d power-ups" % count
		"fire":
			return "Fire %d power-ups" % count
		"cascade":
			return "Trigger %d cascades" % count
	return ""


static func goal_hint(goal: Dictionary) -> String:
	match goal.type:
		"wax":
			return "Match on wax or hit it with a power-up to melt it."
		"runes":
			return "Match on the glowing rune or hit it with a power-up to light the next."
		"craft":
			return "Match four in a line or square, five in a line, or a T or L."
		"fire":
			return "Tap a power-up to fire it, or swap two together."
		"cascade":
			return "A cascade counts each time falling tiles make another match."
	return ""


static func world_of(n: int) -> int:
	if n >= FINALE:
		return 7
	return (n - 1) / 10 + 1


static func local_of(n: int) -> int:
	return (n - 1) % 10 + 1


static func label(n: int) -> String:
	if n == FINALE:
		return "23½"
	return str(n)


static func mask_rows(name: String, columns := 8) -> Array:
	## Returns mask[x][y] for the named shape, optionally widened.
	var rows: Array = MASKS[name]
	var m := []
	for x in columns:
		var col := []
		for y in rows.size():
			col.append(x < 8 and rows[y][x] == "#")
		m.append(col)
	return m


static func get_level(n: int) -> Dictionary:
	var w := world_of(n)
	var l := local_of(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * n + 13
	var scene: Dictionary = SET_PIECES.get(n, {})
	var mask_name: String = WORLD_MASKS[w - 1][l - 1]
	var cells := 0
	for row in MASKS[mask_name]:
		cells += row.count("#")
	var size_factor := float(cells) / 64.0
	# Early levels run under a minute so the first wrong thing lands by minute two.
	var moves := 0
	if n <= 3:
		moves = [12, 14, 15][n - 1]
	else:
		moves = 18 + mini(w, 4) + (l % 3)
	var difficulty := minf(0.8, 0.6 + 0.04 * (w - 1) + 0.015 * l) * float(TUNE.get(n, 1.0))
	var goals := []
	var recipe: String = WORLD_GOALS[w - 1][l - 1]
	var kinds := [0, 1, 2, 3, 4, 5]
	# Shuffle colour choices deterministically, but keep eyes for W1-7's lucky streak.
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	if n == 7:
		kinds = [Board.EYE] + kinds.filter(func(k): return k != Board.EYE)
	var per_move := 175.0 * size_factor
	if n <= 3:
		per_move = 120.0
	var collect_index := 0
	var objectives := recipe.split("+", false)
	for type in objectives:
		match type:
			"score":
				var target := int(round(per_move * moves * difficulty / 50.0)) * 50
				goals.append({"type": "score", "target": maxi(target, 500)})
			"collect":
				var ratio := 0.62 if objectives.size() > 1 else 0.98
				var count := roundi(moves * ratio * difficulty * size_factor + 3)
				goals.append({"type": type, "kind": kinds[collect_index], "count": count})
				collect_index += 1
			_:
				var targets := PAIRED_TARGETS if objectives.size() > 1 else SINGLE_TARGETS
				var count: int = targets[type]
				goals.append({"type": type, "count": count})
	if not scene.is_empty():
		goals = scene.goals.duplicate(true)
		moves = scene.moves
	for i in goals.size():
		if goals[i].type in ["runes", "wax"]:
			goals[i] = _marked_goal(goals[i].type, n, mask_name, goals[i].count)
	var base_star := int(round(per_move * (12 if n == 34 else moves) * 0.62 / 50.0)) * 50
	for g in goals:
		if g.type == "score":
			base_star = g.target
	var stars := [base_star, int(base_star * 1.45 / 50) * 50, int(base_star * 1.95 / 50) * 50]
	# The move budget can change independently of the goals and star thresholds.
	if n >= 7 and n <= 50 and n != 34:
		moves = int(CHALLENGE_MOVES.get(n, moves - 2))
	return {
		"n": n,
		"world": w,
		"local": l,
		"moves": moves,
		"goals": goals,
		"stars": stars,
		"mask": mask_name,
		"seed": 1000 + n * 31,
		"stuck": stuck_tiles(n),
		"charm": charm_letter_for(n),
	}


static func postgame_title(ending: String, round_number: int) -> String:
	return "Level %d" % round_number if ending == "out" else "Endless %d" % round_number


static func postgame_level(round_number: int, ending: String) -> Dictionary:
	# Revisit the authored goal and shape combinations with a fresh board each lap.
	var start := 0 if ending == "out" else 10
	var template := 1 + posmod(round_number - 1 + start, 30)
	var def := get_level(template)
	def.world = 1
	def.stuck = 0
	def.charm = ""
	def.seed = 32003 + round_number * 7919
	for goal in def.goals:
		if goal.type == "collect":
			goal.kind = posmod(goal.kind + (round_number - 1) / 30, Board.KINDS)
	return def


static func stuck_tiles(n: int) -> int:
	## Seals that refuse to move: first at W2-5, more each world.
	var w := world_of(n)
	if n < 15:
		return 0
	if w == 2:
		return 1
	var l := local_of(n)
	if l <= 3:
		return 0 if w < 5 else 1  # Fresh worlds open clean.
	return w - 1


static func charm_letter_for(n: int) -> String:
	var i := CHARM_LEVELS.find(n)
	if i < 0:
		return ""
	return CHARM_WORD[i]


static func ninth_column_rows(n: int, height := 8) -> int:
	## The ninth column appears at W4-8 and gains a row every level.
	if n < 38 or n > 60:
		return 0
	return mini(height, n - 37)
