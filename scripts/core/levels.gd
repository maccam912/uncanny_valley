class_name Levels
extends RefCounted
## Thirty leaves in the binding. The five boards of each chapter share a visual world.

const PER_WORLD := 5
const COUNT := 6 * PER_WORLD
const FINALE := COUNT + 1  # Map marker on the branch off the third chapter.
const OVERDRAFT := 17
const NINTH_COLUMN := 19
const LESSON_LANTERN := Vector2i(3, 4)

const WORLD_NAMES := [
	"Candlewick Meadow",
	"Moonbutton Hills",
	"Gumdrop Gully",
	"Velvet Hollow",
	"Stitchwood",
	"Under",
]

# Two facing pages. The missing subject of the instructions is the OTHER HAND.
const CHARM_WORD := "OTHERHAND"
const CHARM_LEVELS := [5, 7, 9, 11, 13, 15, 17, 19, 20]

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

# Each row is a board silhouette, move budget and objective list. A short
# first chapter makes time for the full sequence even on a first playthrough.
const BOARDS := [
	["full",      9,  [["score", 300]]],
	["rounded",   9,  [["fire", 1]]],
	["heart",    14,  [["collect", 5, Board.MOON]]],
	["candle",   12,  [["score", 650]]],
	["spool",    13,  [["collect", 8, Board.CANDLE]]],

	["stairs",   14,  [["wax", 4]]],
	["pillars",  12,  [["collect", 9, Board.EYE]]],
	["bell",     13,  [["craft", 2]]],
	["hourglass",14,  [["runes", 2]]],
	["eye",      15,  [["cascade", 3]]],

	["spool",    14,  [["fire", 2]]],
	["stairs",   14,  [["collect", 8, Board.SKULL], ["collect", 6, Board.BAT]]],
	["switchback",15, [["wax", 5]]],
	["aqueduct", 15,  [["craft", 2], ["fire", 1]]],
	["keyhole",  17,  [["runes", 3]]],

	["stairs",   14,  [["cascade", 4]]],
	["socket",    0,  [["collect", 7, Board.MOON]]],
	["candle",   14,  [["wax", 4], ["collect", 5, Board.CANDLE]]],
	["chalice",  15,  [["score", 1100]]],
	["pillars",  15,  [["collect", 11, Board.EYE], ["fire", 1]]],

	["spool",    15,  [["runes", 3]]],
	["bars",     15,  [["craft", 2], ["collect", 7, Board.SKULL]]],
	["stairs",   16,  [["collect", 11, Board.CANDLE]]],
	["aqueduct", 16,  [["cascade", 4], ["fire", 2]]],
	["socket",   16,  [["wax", 5]]],

	["chalice",  13,  [["runes", 2]]],
	["stairs",   12,  [["fire", 2]]],
	["hourglass",12,  [["cascade", 4], ["collect", 8, Board.EYE]]],
	["switchback",12, [["collect", 9, Board.POTION]]],
	["keyhole",  12,  [["collect", 3, Board.EYE]]],
]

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
			return "Fire a power-up" if count == 1 else "Fire %d power-ups" % count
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
			return "Line up four for a Lantern, or make a 2×2 square for a Wisp."
		"fire":
			return "Tap the power-up to fire it. Two adjacent power-ups can also combine."
		"cascade":
			return "A cascade counts each time falling tiles make another match."
	return ""


static func world_of(n: int) -> int:
	if n >= FINALE:
		return 7
	return (n - 1) / PER_WORLD + 1


static func local_of(n: int) -> int:
	return (n - 1) % PER_WORLD + 1


static func label(n: int) -> String:
	if n == FINALE:
		return "11½"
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
	var board: Array = BOARDS[n - 1]
	var mask_name: String = board[0]
	var moves: int = board[1]
	var goals := []
	var base_star := 100 * (moves if moves > 0 else 8)
	for entry: Array in board[2]:
		var type: String = entry[0]
		var target: int = entry[1]
		match type:
			"score":
				base_star = target
				goals.append({"type": type, "target": target})
			"collect":
				goals.append({"type": type, "count": target, "kind": entry[2]})
			"wax", "runes":
				goals.append(_marked_goal(type, n, mask_name, target))
			_:
				goals.append({"type": type, "count": target})
	var stars := [base_star, roundi(base_star * 1.45), roundi(base_star * 1.95)]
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


static func stuck_tiles(n: int) -> int:
	# Each world adds another immovable mark. The rot persists across borders.
	if n < 7:
		return 0
	return mini(4, world_of(n) - 1)


static func charm_letter_for(n: int) -> String:
	var i := CHARM_LEVELS.find(n)
	if i < 0:
		return ""
	return CHARM_WORD[i]


static func ninth_column_rows(n: int, height := 8) -> int:
	if n < NINTH_COLUMN or n > COUNT:
		return 0
	return mini(height, n - NINTH_COLUMN + 1)
