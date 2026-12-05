extends SceneTree
## Minimal harness: subclasses implement run(); every check() is counted and
## the runner looks for CHECKS PASSED at the end.

var failures := 0
var checks := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await run()
	if failures == 0:
		print("CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("CHECKS FAILED: %d of %d" % [failures, checks])
		quit(1)


func run() -> void:
	pass


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + what)


const LETTERS := {"c": 0, "m": 1, "s": 2, "e": 3, "b": 4, "p": 5}


static func board_from(rows: Array, seed_value := 5) -> Board:
	## Builds a board from strings. Letters are tile kinds, '.' is a hole,
	## '#' is a filler that never matches its neighbours.
	var h := rows.size()
	var w: int = rows[0].length()
	var m := []
	for x in w:
		var col := []
		for y in h:
			col.append(rows[y][x] != ".")
		m.append(col)
	var b := Board.new(w, h, seed_value, m)
	for y in h:
		for x in w:
			var ch: String = rows[y][x]
			if ch == ".":
				continue
			var k: int
			if LETTERS.has(ch):
				k = LETTERS[ch]
			elif LETTERS.has(ch.to_lower()):
				k = LETTERS[ch.to_lower()]
			else:
				k = (x + 2 * y) % 6
			var t := b.set_tile(Vector2i(x, y), k)
			if ch != ch.to_lower():
				t.stuck = true
	return b


static func invariants(b: Board) -> String:
	var seen := {}
	for x in b.width:
		for y in b.height:
			var t = b.grid[x][y]
			if not b.mask[x][y]:
				if t != null:
					return "tile in a hole at %s" % Vector2i(x, y)
				continue
			if t == null:
				return "empty cell after settle at %s" % Vector2i(x, y)
			if seen.has(t.id):
				return "duplicate tile id %d" % t.id
			seen[t.id] = true
	return ""
