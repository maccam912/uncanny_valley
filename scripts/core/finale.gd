class_name FinaleBoard
extends RefCounted
## Level 23½: match-3 in reverse. The player places tiles from a tray of three
## and must fill the board without ever lining up three. After each placement
## the thing under the board swaps two tiles to force a match. A full row with
## no match locks and restores two seals. Three cracks and the board restarts.
## On the sixth board the last cell can't be filled without a match.

const COLS := 6
const ROWS := 5
const EMPTY := -1
const CRACKS_ALLOWED := 3
const SEALS_PER_ROW := 2
const BOARDS := 6
const LAST_CELL := Vector2i(2, 2)

var board_index := 0  # 0..5; board 0 is drawn as World 6, board 5 as World 1
var consent := 0
var kinds: Array = []  # kinds in play on this board
var weights: Array = [1, 1, 1, 1, 1, 1]
var grid: Array = []  # grid[x][y] = kind or EMPTY
var fixed: Dictionary = {}  # Vector2i -> true for pre-placed tiles the thing can't move
var locked_rows: Array = []  # bool per row
var tray: Array = []
var cracks := 0
var turn := 0
var final_phase := false
var rng := RandomNumberGenerator.new()


func _init(p_board: int, p_consent: int, history: Array, seed_value := 0) -> void:
	board_index = p_board
	consent = maxi(0, p_consent)
	rng.seed = seed_value if seed_value != 0 else 9001 + p_board * 31
	for k in 6:
		weights[k] = 1 + int(history[k]) if k < history.size() else 1
	# Fewer kinds on later boards: fewer kinds means fewer safe placements.
	var count := 5 if board_index < 2 else 4
	var order := [0, 1, 2, 3, 4, 5]
	order.sort_custom(func(a, b): return weights[a] > weights[b])
	kinds = order.slice(0, count)
	reset()


func reset() -> void:
	grid = []
	for x in COLS:
		var col := []
		col.resize(ROWS)
		col.fill(EMPTY)
		grid.append(col)
	fixed.clear()
	locked_rows = []
	locked_rows.resize(ROWS)
	locked_rows.fill(false)
	cracks = 0
	turn = 0
	final_phase = false
	if is_last_board():
		_build_last_seal()
	tray = []
	for i in 3:
		tray.append(_draw())


func is_last_board() -> bool:
	return board_index == BOARDS - 1


func _build_last_seal() -> void:
	## Four pairs point at the last cell, one per kind, so every tile in the
	## tray would complete a line there.
	var c := LAST_CELL
	var ks: Array = kinds.slice(0, 4)
	var plan := {
		Vector2i(c.x - 2, c.y): ks[0], Vector2i(c.x - 1, c.y): ks[0],
		Vector2i(c.x + 1, c.y): ks[1], Vector2i(c.x + 2, c.y): ks[1],
		Vector2i(c.x, c.y - 2): ks[2], Vector2i(c.x, c.y - 1): ks[2],
		Vector2i(c.x, c.y + 1): ks[3], Vector2i(c.x, c.y + 2): ks[3],
	}
	for p in plan:
		grid[p.x][p.y] = plan[p]
		fixed[p] = true


func at(p: Vector2i) -> int:
	if p.x < 0 or p.y < 0 or p.x >= COLS or p.y >= ROWS:
		return -2
	return grid[p.x][p.y]


func is_locked(p: Vector2i) -> bool:
	return fixed.has(p) or locked_rows[p.y]


func empty_cells() -> Array:
	var out := []
	for y in ROWS:
		for x in COLS:
			if grid[x][y] == EMPTY:
				out.append(Vector2i(x, y))
	return out


func _draw() -> int:
	var total := 0
	for k in kinds:
		total += weights[k]
	var r := rng.randi_range(1, maxi(1, total))
	for k in kinds:
		r -= weights[k]
		if r <= 0:
			return k
	return kinds[0]


func matches_at(p: Vector2i) -> Array:
	## Cells in any line of three or more through p.
	var k := at(p)
	var out := []
	if k < 0:
		return out
	for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
		var line := [p]
		var q: Vector2i = p + dir
		while at(q) == k:
			line.append(q)
			q += dir
		q = p - dir
		while at(q) == k:
			line.append(q)
			q -= dir
		if line.size() >= 3:
			for c in line:
				if not out.has(c):
					out.append(c)
	return out


func would_match(p: Vector2i, kind: int) -> bool:
	var old := at(p)
	grid[p.x][p.y] = kind
	var m := matches_at(p).size() > 0
	grid[p.x][p.y] = old
	return m


func can_place(p: Vector2i) -> bool:
	return at(p) == EMPTY and not (is_last_board() and p == LAST_CELL and empty_cells().size() > 1)


func place(slot: int, p: Vector2i) -> Dictionary:
	## The player's move. Returns what happened, for the view to animate.
	var result := {"ok": false, "shattered": [], "player_shattered": [], "cracked": false, "rows": [], "thing": [], "ending": "", "failed": false}
	if slot < 0 or slot >= tray.size() or at(p) != EMPTY:
		return result
	if is_last_board() and p == LAST_CELL and empty_cells().size() > 1:
		return result  # the last cell waits until it's the only one left
	var kind: int = tray[slot]
	grid[p.x][p.y] = kind
	tray[slot] = _draw()
	result.ok = true
	turn += 1
	if final_phase:
		# The slip: the last cell can only make a match.
		result.ending = "out"
		result.shattered = matches_at(p)
		return result
	var m := matches_at(p)
	if not m.is_empty():
		result.player_shattered = _shatter(m, result)
	_lock_rows(result)
	if _check_final(result):
		return result
	if not result.failed and not board_done():
		_thing_turn(result)
		_lock_rows(result)
		_check_final(result)
	return result


func _shatter(cells: Array, result: Dictionary) -> Array:
	var gone := []
	for c in cells:
		if not is_locked(c):
			grid[c.x][c.y] = EMPTY
			gone.append(c)
	result.shattered.append_array(gone)
	cracks += 1
	result.cracked = true
	if cracks >= CRACKS_ALLOWED:
		result.failed = true
	return gone


func _lock_rows(result: Dictionary) -> void:
	for y in ROWS:
		if locked_rows[y]:
			continue
		var full := true
		for x in COLS:
			if grid[x][y] == EMPTY:
				full = false
				break
		if full:
			locked_rows[y] = true
			result.rows.append(y)


func _check_final(result: Dictionary) -> bool:
	if is_last_board() and not final_phase:
		var e := empty_cells()
		if e.size() == 1 and e[0] == LAST_CELL:
			final_phase = true
			# Whatever is in the tray, it makes a match there.
			for i in tray.size():
				tray[i] = kinds[i % 4]
			result["final"] = true
			return true
	return false


func board_done() -> bool:
	if is_last_board():
		return false  # only waiting finishes it
	for y in ROWS:
		if not locked_rows[y]:
			return false
	return true


func seals_restored() -> int:
	## Seals restored on this board so far.
	var c := 0
	for y in ROWS:
		if locked_rows[y]:
			c += SEALS_PER_ROW
	return c


func thing_period() -> int:
	## How often the thing gets a swap. Every yes makes it more often.
	return clampi(4 - consent / 3 - (1 if board_index >= 3 else 0), 1, 4)


func drops_this_turn() -> int:
	## Extra tiles it gets to drop, from the consent score.
	if consent <= 0:
		return 0
	return 1 if rng.randf() < minf(0.6, 0.06 * consent) else 0


func _thing_turn(result: Dictionary) -> void:
	if turn % thing_period() == 0:
		var swap := find_forcing_swap()
		if not swap.is_empty():
			var a: Vector2i = swap[0]
			var b: Vector2i = swap[1]
			var t := at(a)
			grid[a.x][a.y] = at(b)
			grid[b.x][b.y] = t
			var cells := matches_at(a)
			for c in matches_at(b):
				if not cells.has(c):
					cells.append(c)
			result.thing.append({"type": "swap", "a": a, "b": b, "shattered": _shatter(cells, result)})
			return
	for i in drops_this_turn():
		var options := []
		for p in empty_cells():
			if is_last_board() and p == LAST_CELL:
				continue
			options.append(p)
		if options.is_empty():
			return
		var p: Vector2i = options[rng.randi_range(0, options.size() - 1)]
		# It drops a tile that sets up a pair if it can, never one that matches outright.
		var best := -1
		for k in kinds:
			if would_match(p, k):
				continue
			if best == -1 or _pairs_with(p, k) > _pairs_with(p, best):
				best = k
		if best == -1:
			continue
		grid[p.x][p.y] = best
		result.thing.append({"type": "drop", "pos": p, "kind": best})


func _pairs_with(p: Vector2i, k: int) -> int:
	var c := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if at(p + d) == k:
			c += 1
	return c


func find_forcing_swap() -> Array:
	## An adjacent swap of two unlocked tiles that makes a line. Empty if none.
	var found := []
	for y in ROWS:
		for x in COLS:
			var a := Vector2i(x, y)
			if at(a) < 0 or is_locked(a):
				continue
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if at(b) < 0 or is_locked(b) or at(b) == at(a):
					continue
				var ka := at(a)
				grid[a.x][a.y] = at(b)
				grid[b.x][b.y] = ka
				var hit := not matches_at(a).is_empty() or not matches_at(b).is_empty()
				grid[b.x][b.y] = grid[a.x][a.y]
				grid[a.x][a.y] = ka
				if hit:
					found.append([a, b])
	if found.is_empty():
		return []
	return found[rng.randi_range(0, found.size() - 1)]


func vulnerable_after(p: Vector2i, kind: int) -> bool:
	## Would placing this give the thing a forcing swap? (Used by the bot test.)
	var old := at(p)
	grid[p.x][p.y] = kind
	var v := not find_forcing_swap().is_empty()
	grid[p.x][p.y] = old
	return v
