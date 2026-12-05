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
		".##..##.", "########", "########", "########",
		"########", "########", ".######.", "..####.."],
	"cross": [
		"..####..", "..####..", "########", "########",
		"########", "########", "..####..", "..####.."],
	"pillars": [
		"########", "########", "##.##.##", "########",
		"########", "##.##.##", "########", "########"],
	"diamond": [
		"..####..", ".######.", "########", "########",
		"########", "########", ".######.", "..####.."],
	"eye": [
		"..####..", ".######.", "########", "###..###",
		"###..###", "########", ".######.", "..####.."],
	"keyhole": [
		"########", "###..###", "###..###", "########",
		"########", "########", "########", "########"],
	"bars": [
		"#.######", "#.######", "########", "########",
		"########", "########", "######.#", "######.#"],
}

const WORLD_MASKS := [
	["full", "rounded", "full", "heart", "rounded", "full", "diamond", "rounded", "heart", "full"],
	["rounded", "full", "cross", "rounded", "diamond", "full", "heart", "cross", "rounded", "diamond"],
	["full", "diamond", "rounded", "pillars", "full", "cross", "diamond", "pillars", "eye", "rounded"],
	["full", "eye", "rounded", "keyhole", "diamond", "pillars", "eye", "full", "keyhole", "eye"],
	["eye", "full", "bars", "keyhole", "pillars", "eye", "bars", "diamond", "keyhole", "eye"],
	["eye", "bars", "keyhole", "eye", "pillars", "bars", "eye", "keyhole", "bars", "full"],
]

# Goal recipe per level inside a world: s = score, c = collect one, cc = collect two.
# Hand tuning from the balance bot (tests/balance_test.gd), as goal multipliers.
const TUNE := {37: 0.82, 45: 0.85}

# The last board in each world previews its results beat. Board 34 is the
# first overdraft: zero is the honest opening balance, not a fail screen.
const SET_PIECES := {
	10: {"mask": "heart", "moves": 20, "goals": [{"type": "collect", "kind": Board.CANDLE, "count": 10}, {"type": "collect", "kind": Board.MOON, "count": 10}]},
	20: {"mask": "eye", "moves": 20, "goals": [{"type": "collect", "kind": Board.SKULL, "count": 12}]},
	30: {"mask": "keyhole", "moves": 21, "goals": [{"type": "score", "target": 2650}]},
	34: {"mask": "keyhole", "moves": 0, "goals": [{"type": "collect", "kind": Board.MOON, "count": 9}]},
	40: {"mask": "pillars", "moves": 23, "goals": [{"type": "collect", "kind": Board.EYE, "count": 13}, {"type": "collect", "kind": Board.CANDLE, "count": 13}]},
	50: {"mask": "eye", "moves": 20, "goals": [{"type": "collect", "kind": Board.EYE, "count": 10}, {"type": "collect", "kind": Board.SKULL, "count": 10}]},
	60: {"mask": "keyhole", "moves": 23, "goals": [{"type": "collect", "kind": Board.EYE, "count": 23}]},
}

const GOAL_PATTERN := ["s", "c", "s", "cc", "s", "c", "c", "cc", "cc", "s"]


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
		for y in 8:
			col.append(x < 8 and rows[y][x] == "#")
		m.append(col)
	return m


static func get_level(n: int) -> Dictionary:
	var w := world_of(n)
	var l := local_of(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * n + 13
	var scene: Dictionary = SET_PIECES.get(n, {})
	var mask_name: String = scene.get("mask", WORLD_MASKS[w - 1][l - 1])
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
	var pattern: String = GOAL_PATTERN[l - 1]
	var kinds := [0, 1, 2, 3, 4, 5]
	# Shuffle colour choices deterministically, but keep eyes for W1-7's lucky streak.
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	if n == 7:
		pattern = "c"
		kinds = [Board.EYE] + kinds.filter(func(k): return k != Board.EYE)
	var per_move := 175.0 * size_factor
	if n <= 3:
		per_move = 120.0
	match pattern:
		"s":
			var target := int(round(per_move * moves * difficulty / 50.0)) * 50
			goals.append({"type": "score", "target": maxi(target, 500)})
		"c":
			var count := int(round(moves * 0.98 * difficulty * size_factor + 3))
			goals.append({"type": "collect", "kind": kinds[0], "count": count})
		"cc":
			var count := int(round(moves * 0.62 * difficulty * size_factor + 2))
			goals.append({"type": "collect", "kind": kinds[0], "count": count})
			goals.append({"type": "collect", "kind": kinds[1], "count": count})
	if not scene.is_empty():
		goals = scene.goals.duplicate(true)
		moves = scene.moves
	var base_star := int(round(per_move * (12 if n == 34 else moves) * 0.62 / 50.0)) * 50
	for g in goals:
		if g.type == "score":
			base_star = g.target
	var stars := [base_star, int(base_star * 1.45 / 50) * 50, int(base_star * 1.95 / 50) * 50]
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


static func ninth_column_rows(n: int) -> int:
	## The ninth column appears at W4-8 and gains a row every level.
	if n < 38 or n > 60:
		return 0
	return mini(8, n - 37)
