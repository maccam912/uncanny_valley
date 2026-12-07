class_name TileView
extends Node2D
## One tile on the board. Drawn from the art set with overlays for specials,
## charm letters, seals and the "real" ninth column.

const S := Board.Special

var id := 0
var kind := 0
var special := 0
var letter := ""
var stuck := false
var real := false
var cell := 80.0
var state := "idle"  # idle, selected, hint_glow, pop
var hand_frame := 1
var misprint := 0
var checker := 0.0  # Missing-texture flash amount.
var shadow_dir := Vector2.ZERO  # Wrong-shadow glitch: a light that isn't there.
var eye_target := Vector2.INF  # Pupil follows the player's finger.
var blink := 0.0
var can_blink := true
var phase := randf() * TAU
var alive := 0.0
var world := 1

static var _checker_mat: ShaderMaterial


static func power_name(type: int) -> String:
	match type:
		S.LINE_H, S.LINE_V: return "Lantern"
		S.BOMB: return "Cauldron"
		S.WISP: return "Wisp"
		S.ORB: return "Crystal Ball"
		S.HAND: return "Cursor"
	return ""


func setup(d: Dictionary, p_cell: float, p_world := 1) -> void:
	id = d.id
	kind = d.kind
	special = d.special
	letter = d.get("letter", "")
	stuck = d.get("stuck", false)
	real = d.get("real", false)
	cell = p_cell
	world = p_world
	can_blink = Save.data.ending != "out"
	queue_redraw()


func _process(delta: float) -> void:
	alive += delta
	var redraw := false
	if special != S.NONE or state == "hint_glow" or (kind == Board.EYE and not real and can_blink):
		redraw = true
	if kind == Board.EYE and not real and can_blink:
		# Eyes blink now and then. After the Sealed ending they still do.
		blink -= delta
		if blink < -randf_range(3.0, 9.0):
			blink = 0.18
	if redraw:
		queue_redraw()


func _draw() -> void:
	var half := cell / 2.0
	var r := Rect2(-half, -half, cell, cell)
	if state == "selected" or state == "hint_glow":
		var color := UI.GOLD if state == "selected" else UI.MINT
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at: Vector2 = corner * half * 0.89
			var points := PackedVector2Array([at - Vector2(corner.x, 0) * cell * 0.16, at, at - Vector2(0, corner.y) * cell * 0.16])
			draw_polyline(points, UI.PLUM, cell * 0.075, true)
			draw_polyline(points, color, cell * 0.037, true)
	if shadow_dir != Vector2.ZERO:
		var sh := Art.tex("effects/shadows/tile")
		if sh != null:
			draw_texture_rect(sh, Rect2(-half + shadow_dir.x * cell * 0.25, -half * 0.4 + shadow_dir.y * cell * 0.35, cell, cell * 0.6), false, Color(0, 0, 0, 0.45))
	if real:
		var fc := Art.tex("board/ninth_column/frame_cell")
		if fc != null:
			draw_texture_rect(fc, r, false, Color(1, 1, 1, 0.8))
		var rt := Art.real_tile(kind)
		if rt != null and special == S.NONE:
			draw_texture_rect(rt, r.grow(-cell * 0.04), false)
			return
	if special != S.NONE:
		draw_arc(Vector2.ZERO, cell * 0.44, 0, TAU, 40, UI.PLUM, cell * 0.08, true)
		draw_arc(Vector2.ZERO, cell * 0.44, 0, TAU, 40, UI.GOLD, cell * 0.032, true)
	if special == S.ORB:
		var orb := Art.tex("board/specials/crystal_ball_firing" if state == "pop" else "board/specials/crystal_ball_idle")
		var pulse := 1.0 + 0.04 * sin(alive * 4.0 + phase)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(pulse, pulse))
		draw_texture_rect(orb, r, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if letter != "":
		var frame := Art.tex("board/charms/letter_frame")
		if frame != null:
			draw_texture_rect(frame, r.grow(cell * 0.02), false)
	var tile_rect := r if letter == "" else r.grow(-cell * 0.14)
	if special == S.BOMB:
		var pulse := 0.5 + 0.5 * sin(alive * 5.0 + phase)
		draw_circle(Vector2.ZERO, half * (0.86 + 0.06 * pulse), Color(1.0, 0.55, 0.85, 0.28 + 0.18 * pulse))
		draw_arc(Vector2.ZERO, half * (0.9 + 0.05 * pulse), 0, TAU, 40, Color(1.0, 0.85, 0.4, 0.9), 4.0, true)
	if special in [S.WISP, S.BOMB, S.LINE_H, S.LINE_V, S.HAND]:
		var body_rect := r
		if special == S.WISP:
			body_rect.position.y += 0.025 * cell * sin(alive * 4.0 + phase)
		match special:
			S.WISP: draw_texture_rect(Art.tex("board/specials/wisp"), body_rect, false)
			S.BOMB: draw_texture_rect(Art.tex("board/specials/cauldron"), body_rect, false)
			S.HAND: draw_cursor(self, body_rect, hand_frame)
			_: draw_texture_rect(Art.tex("board/specials/lantern_idle"), body_rect.grow(-cell * 0.055), false)
		# Keep the original symbol legible for color matching and crystal balls.
		tile_rect = Rect2(half * 0.04, half * 0.04, cell * 0.46, cell * 0.46)
		draw_circle(tile_rect.get_center(), tile_rect.size.x * 0.49, UI.PLUM)
		draw_circle(tile_rect.get_center(), tile_rect.size.x * 0.43, UI.CREAM)
	var tex: Texture2D
	if kind == Board.EYE and blink > 0.0:
		tex = Art.tile(kind, "blink" if blink > 0.09 else "half_blink", world)
	elif stuck and kind == Board.CANDLE:
		tex = Art.tile(kind, "stuck_seal", world)
	elif kind == Board.EYE and eye_target != Vector2.INF:
		tex = Art.tile(kind, "tracking_base", world)
	else:
		tex = Art.tile(kind, state, world)
	if tex != null:
		if checker > 0.0:
			draw_rect(tile_rect.grow(-cell * 0.08), Color.BLACK)
			_draw_checker(tile_rect.grow(-cell * 0.08))
		else:
			match misprint:
				1: draw_texture_rect(tex, Rect2(tile_rect.position, tile_rect.size * Vector2(-1, 1)), false)
				2: draw_texture_rect(tex, tile_rect.grow(-cell * 0.12), false)
				3: draw_texture_rect(tex, tile_rect, false, Color.WHITE, true)
				_: draw_texture_rect(tex, tile_rect, false)
	if kind == Board.EYE and eye_target != Vector2.INF and blink <= 0.0 and checker <= 0.0:
		var iris := Art.tile(kind, "tracking_iris", world)
		var look := (eye_target - global_position)
		var off := look.normalized() * minf(look.length() * 0.08, tile_rect.size.x * 0.12) if look.length() > 1.0 else Vector2.ZERO
		if iris != null:
			draw_texture_rect(iris, Rect2(tile_rect.position + off, tile_rect.size), false)
	if special == S.LINE_H or special == S.LINE_V:
		_draw_lantern(r)
	if letter != "":
		var lt := Art.tex("board/charms/letter_" + letter.to_lower())
		if lt != null:
			var lr := Rect2(half * 0.05, half * 0.05, cell * 0.5, cell * 0.5)
			draw_circle(lr.get_center(), cell * 0.17, Color(0.23, 0.08, 0.22, 0.85))
			draw_texture_rect(lt, lr, false)
	if stuck and world >= 2:
		var glyph := Art.tex(Art.glyph_path("hold"[posmod(id, 4)]))
		draw_texture_rect(glyph, Rect2(-half * 0.85, half * 0.35, cell * 0.25, cell * 0.25), false, Color(1, 1, 1, 0.5))
	if stuck and kind != Board.CANDLE:
		var seal := Art.tex("board/seals/intact")
		if seal != null:
			draw_texture_rect(seal, Rect2(-half * 0.95, half * 0.32, cell * 0.3, cell * 0.3), false, Color(1, 1, 1, 0.42))


func _draw_lantern(r: Rect2) -> void:
	var half := cell / 2.0
	var t := 0.5 + 0.5 * sin(alive * 6.0 + phase)
	var glow := Color(1.0, 0.85, 0.4, 0.55 + 0.35 * t)
	var horizontal := special == S.LINE_H
	# Light streaks show which way the lantern will shine.
	for side in [-1.0, 1.0]:
		var tip: Vector2
		var base1: Vector2
		var base2: Vector2
		var reach := half * (1.02 + 0.08 * t)
		if horizontal:
			tip = Vector2(side * reach, 0)
			base1 = Vector2(side * half * 0.62, -half * 0.2)
			base2 = Vector2(side * half * 0.62, half * 0.2)
		else:
			tip = Vector2(0, side * reach)
			base1 = Vector2(-half * 0.2, side * half * 0.62)
			base2 = Vector2(half * 0.2, side * half * 0.62)
		draw_colored_polygon(PackedVector2Array([tip, base1, base2]), glow)


static func draw_cursor(canvas: CanvasItem, r: Rect2, frame := 1) -> void:
	# The delete tool is an application cursor drawn on the grid.
	var points := PackedVector2Array()
	var shift := Vector2(0.01 * (frame - 1), 0.0)
	for uv in [Vector2(0.21, 0.09), Vector2(0.81, 0.53), Vector2(0.56, 0.56),
			Vector2(0.69, 0.83), Vector2(0.54, 0.90), Vector2(0.40, 0.64), Vector2(0.23, 0.82)]:
		points.append(r.position + r.size * (uv + shift))
	canvas.draw_colored_polygon(points, UI.MINT)
	points.append(points[0])
	canvas.draw_polyline(points, UI.PLUM, r.size.x * 0.055, true)


func _draw_checker(rect: Rect2) -> void:
	var n := 4
	var w := rect.size.x / n
	for x in n:
		for y in n:
			if (x + y) % 2 == 0:
				draw_rect(Rect2(rect.position + Vector2(x, y) * w, Vector2(w, w)), Color(1, 0, 1))


func flash_missing(seconds := 0.06) -> void:
	if Save.setting("reduce_flash"):
		return
	checker = 1.0
	queue_redraw()
	await get_tree().create_timer(seconds).timeout
	if is_instance_valid(self):
		checker = 0.0
		queue_redraw()


func set_state(s: String) -> void:
	if state != s:
		state = s
		queue_redraw()
