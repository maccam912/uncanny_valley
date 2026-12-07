class_name BoardView
extends Control
## Draws a Board and plays back the steps the rules return. Owns input on the
## board, hints and every glitch that happens on the board itself.

signal swap_requested(a: Vector2i, b: Vector2i)
signal touched(cell_pos: Vector2i)
signal step_played(step: Dictionary)
signal tile_landed
signal eye_refill_landed

const S := Board.Special
# Frame border in source pixels (left, right, top, bottom), measured from the art.
const FRAME_BORDER := [[59, 59, 63, 61], [62, 67, 82, 88], [70, 71, 68, 72], [74, 79, 77, 79], [72, 73, 73, 75], [72, 75, 81, 82]]
# Distances in the 512 px source art. The cloth starts inside a transparent hem.
const RUG_CROP := 32
const FRAME_RAIL_MIDLINE := 48

var board: Board
var world := 1
var level_n := 1
var cell := 76.0
var cols := 8
var rows := 8
var views := {}  # id -> TileView
var grid := {}  # Vector2i -> id, as currently shown
var cells_bg: Control
var goal_marks := {}
var tile_layer: Node2D
var clip: Control
var fx: Fx
var overlay: Node2D
var rug: TextureRect
var fault := preload("res://scripts/view/board_fault.gd").new()
var frame: NinePatchRect
var busy := false
var input_enabled := true
var selected := Vector2i(-1, -1)
var selection_before_press := Vector2i(-1, -1)
var press_cell := Vector2i(-1, -1)
var press_pos := Vector2.ZERO
var pressing := false
var finger := Vector2.INF
var track_eyes := false
var _shake := 0.0
var _shake_offset := Vector2.ZERO
var _hint_nodes: Array = []
var _hint_tween: Tween


func setup(p_board: Board, p_world: int, n: int, p_cell: float) -> void:
	board = p_board
	world = p_world
	level_n = n
	cell = p_cell
	cols = board.width
	rows = board.height
	custom_minimum_size = Vector2(cols * cell, rows * cell)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	for c in get_children():
		c.queue_free()
	views.clear()
	grid.clear()

	# Leave a little fabric visible past the edge wells. The real ninth column
	# has its own illustrated backing outside the normal frame.
	var inner := Rect2(Vector2.ZERO, Vector2(mini(cols, 8) * cell, rows * cell)).grow(cell * 0.12)
	var border: Array = FRAME_BORDER[mini(world, 3) - 1]
	var rim_scale := cell / 160.0
	var rim := inner.grow_individual(border[0] * rim_scale, border[2] * rim_scale,
		border[1] * rim_scale, border[3] * rim_scale)
	var cloth := rim.grow(-FRAME_RAIL_MIDLINE * rim_scale)
	var fabric := AtlasTexture.new()
	fabric.atlas = Art.world_rug(world)
	fabric.region = Rect2(Vector2.ZERO, fabric.atlas.get_size()).grow(-RUG_CROP)
	rug = TextureRect.new()
	rug.texture = fabric
	rug.material = Art.decode_material(world)
	rug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rug.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rug.position = cloth.position
	rug.size = cloth.size
	rug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rug)

	cells_bg = Control.new()
	cells_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cells_bg.draw.connect(_draw_cells.bind(cells_bg))
	add_child(cells_bg)

	frame = NinePatchRect.new()
	frame.texture = Art.world_frame(world)
	frame.material = Art.decode_material(world)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw_center = false
	frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(side, 116)
	frame.scale = Vector2.ONE * rim_scale
	frame.size = rim.size / rim_scale
	frame.position = rim.position
	add_child(frame)

	clip = Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(0, 0)
	clip.size = Vector2(cols * cell, rows * cell)
	add_child(clip)
	tile_layer = Node2D.new()
	clip.add_child(tile_layer)

	fx = Fx.new()
	add_child(fx)
	add_child(fault)
	overlay = Node2D.new()
	add_child(overlay)
	pivot_offset = size / 2.0

	for p in board.cells():
		var t := board.tile_at(p)
		if t != null:
			_make_view(t.to_dict(p), p)


func frame_rect() -> Rect2:
	return Rect2(frame.position, frame.size * frame.scale)


func _draw_cells(c: Control) -> void:
	# Soft cream wells under each cell so the grid reads over the rug.
	for p in board.cells():
		var r := Rect2(Vector2(p) * cell, Vector2(cell, cell)).grow(-cell * 0.04)
		var tint := Color(1, 0.97, 0.92, 0.42 if (p.x + p.y) % 2 == 0 else 0.3)
		if world >= 5:
			tint = Color(0.15, 0.05, 0.08, 0.35 if (p.x + p.y) % 2 == 0 else 0.25)
		if p.x >= 8:
			tint = Color(0.1, 0.08, 0.07, 0.6)
		var sb := StyleBoxFlat.new()
		sb.bg_color = tint
		sb.set_corner_radius_all(int(cell * 0.16))
		c.draw_style_box(sb, r)
		if goal_marks.has(p):
			GoalIcon.draw_mark(c, r, goal_marks[p] == "wax")


func set_goal_marks(marks: Dictionary, animate := false) -> void:
	if animate:
		for p in goal_marks:
			if not marks.has(p):
				fx.ring(center(p), cell * 0.25, cell * 0.65, 0.3, GoalIcon.WAX if goal_marks[p] == "wax" else GoalIcon.RUNE, 5)
	if goal_marks != marks:
		goal_marks = marks
		cells_bg.queue_redraw()


func center(p: Vector2i) -> Vector2:
	return Vector2((p.x + 0.5) * cell, (p.y + 0.5) * cell)


func cell_at(local: Vector2) -> Vector2i:
	var p := Vector2i(floori(local.x / cell), floori(local.y / cell))
	return p if board.active(p) else Vector2i(-1, -1)


func _make_view(d: Dictionary, at: Vector2i) -> TileView:
	var v := TileView.new()
	v.setup(d, cell, world)
	v.position = center(at)
	tile_layer.add_child(v)
	views[d.id] = v
	grid[at] = d.id
	return v


func view_at(p: Vector2i) -> TileView:
	if not grid.has(p):
		return null
	return views.get(grid[p])


# ------------------------------------------------------------ input

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var p := cell_at(e.position)
			touched.emit(p)
			finger = get_global_mouse_position()
			if not input_enabled or busy or p.x < 0:
				pressing = false
				return
			clear_hint()
			pressing = true
			press_pos = e.position
			press_cell = p
			selection_before_press = selected
			if selected != p:
				_deselect()
				_select(p)
		elif pressing:
			pressing = false
			var p := press_cell
			press_cell = Vector2i(-1, -1)
			if not input_enabled or busy or p != cell_at(e.position):
				_deselect()
				return
			var tile := view_at(p)
			if selection_before_press.x >= 0 and _adjacent(selection_before_press, p):
				_deselect()
				swap_requested.emit(selection_before_press, p)
			elif tile != null and tile.special != S.NONE:
				# Release distinguishes a tap to fire from a swipe to combine.
				_deselect()
				swap_requested.emit(p, p)
			elif selection_before_press == p:
				_deselect()
	elif e is InputEventMouseMotion:
		finger = get_global_mouse_position()
		if pressing and press_cell.x >= 0 and input_enabled and not busy:
			var d: Vector2 = e.position - press_pos
			if d.length() > cell * 0.32:
				var dir := Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y)))
				var a := press_cell
				press_cell = Vector2i(-1, -1)
				pressing = false
				_deselect()
				swap_requested.emit(a, a + dir)


func _adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func _select(p: Vector2i) -> void:
	selected = p
	var v := view_at(p)
	if v != null:
		v.set_state("selected")
		Sfx.play("select", randf_range(0.95, 1.08), -6.0)
		var tw := v.create_tween()
		tw.tween_property(v, "scale", Vector2(1.14, 1.14), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(v, "scale", Vector2(1.06, 1.06), 0.12)


func _deselect() -> void:
	if selected.x >= 0:
		var v := view_at(selected)
		if v != null:
			v.set_state("idle")
			v.create_tween().tween_property(v, "scale", Vector2.ONE, 0.1)
	selected = Vector2i(-1, -1)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 60.0)
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		tile_layer.position = off
		fx.position = off
		overlay.position = off
	elif tile_layer != null and tile_layer.position != Vector2.ZERO:
		tile_layer.position = Vector2.ZERO
		fx.position = Vector2.ZERO
		overlay.position = Vector2.ZERO
	if track_eyes and finger != Vector2.INF:
		for v in views.values():
			if v.kind == Board.EYE:
				v.eye_target = finger


func shake(amount: float) -> void:
	if not Save.setting("reduce_flash"):
		_shake = maxf(_shake, amount)


# ------------------------------------------------------------ playback

func play_swap(a: Vector2i, b: Vector2i, result: Dictionary) -> void:
	busy = true
	clear_hint()
	if a != b:
		await _slide_swap(a, b)
	for step in result.steps:
		await play_step(step)
	busy = false


func _slide_swap(a: Vector2i, b: Vector2i) -> void:
	var va := view_at(a)
	var vb := view_at(b)
	Sfx.play("swap", randf_range(0.96, 1.05), -2.0)
	var tw := create_tween().set_parallel(true)
	if va != null:
		tw.tween_property(va, "position", center(b), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		va.z_index = 1
	if vb != null:
		tw.tween_property(vb, "position", center(a), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	if va != null:
		va.z_index = 0
		va.scale = Vector2.ONE
		va.set_state("idle")
	if vb != null:
		vb.scale = Vector2.ONE
		vb.set_state("idle")
	if va != null:
		grid[b] = va.id
	if vb != null:
		grid[a] = vb.id


func play_invalid(a: Vector2i, b: Vector2i, reason: String) -> void:
	busy = true
	var va := view_at(a)
	var vb := view_at(b)
	if reason == "stuck":
		Sfx.play("thud", 1.0, 0.0)
		Sfx.vibrate(40, 0.8)
		for v in [va, vb]:
			if v != null and v.stuck:
				var tw0: Tween = v.create_tween()
				for i in 3:
					tw0.tween_property(v, "rotation", 0.12, 0.04)
					tw0.tween_property(v, "rotation", -0.12, 0.04)
				tw0.tween_property(v, "rotation", 0.0, 0.04)
		await get_tree().create_timer(0.28, false).timeout
		busy = false
		return
	if va == null or vb == null or reason in ["outside", "not_adjacent", "empty"]:
		busy = false
		return
	Sfx.play("swap", 1.0, -6.0)
	var half := (center(b) - center(a)) * 0.42
	var tw := create_tween().set_parallel(true)
	tw.tween_property(va, "position", center(a) + half, 0.09)
	tw.tween_property(vb, "position", center(b) - half, 0.09)
	await tw.finished
	Sfx.play("invalid", 1.0, -3.0)
	var back := create_tween().set_parallel(true)
	back.tween_property(va, "position", center(a), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	back.tween_property(vb, "position", center(b), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await back.finished
	va.set_state("idle")
	busy = false


func play_step(step: Dictionary) -> void:
	var combo: int = step.combo
	var biggest := 0
	for g in step.groups:
		biggest = maxi(biggest, g.cells.size())
	if biggest >= 5:
		Sfx.play("match5", 1.0, -1.0)
	elif biggest == 4:
		Sfx.play("match4", 1.0, -2.0)
	elif biggest == 3:
		Sfx.play("match3", randf_range(0.98, 1.04), -4.0)
	if not step.groups.is_empty():
		Sfx.chime(combo - 1)
		if step.activations.is_empty():
			Sfx.vibrate(14 + 5 * mini(combo, 4), minf(0.65, 0.3 + 0.06 * combo))
		# Light the actual matched shape before the pieces are consumed.
		for g in step.groups:
			var color: Color = Fx.TILE_COLORS[g.kind]
			for pos: Vector2i in g.cells:
				for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
					var neighbor: Vector2i = pos + dir
					if neighbor in g.cells:
						fx.beam(center(pos), center(neighbor), color, cell * 0.12, 0.28)
		if combo > 1:
			shake(minf(6.0, 1.5 + combo))

	# Tiles that make a special fly into it first.
	var flying := false
	for g in step.groups:
		if g.has("at"):
			flying = true
			for c in g.cells:
				if c == g.at:
					continue
				var v := view_at(c)
				if v != null:
					v.z_index = 2
					var tw := v.create_tween().set_parallel(true)
					tw.tween_property(v, "position", center(g.at), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw.tween_property(v, "scale", Vector2(0.7, 0.7), 0.11)
	if flying:
		await get_tree().create_timer(0.11, false).timeout
	# Specials going off.
	if not step.activations.is_empty():
		# A large conversion shares one short volley. Targets and counters only
		# resolve after every queued power has fired and the last Wisp has landed.
		var flights: Array[Tween] = []
		var volley := create_tween().set_parallel(true)
		var stagger := minf(0.06, 0.16 / maxi(1, step.activations.size() - 1))
		for i in step.activations.size():
			volley.tween_callback(_activation_fx.bind(step.activations[i], flights)).set_delay(i * stagger)
		if step.activations.size() >= 3 or step.activations[0].has("pair"):
			volley.tween_interval(0.07)
		shake(minf(12.0, 6.0 + 1.3 * step.activations.size()))
		Sfx.vibrate(35 + 10 * step.activations.size(), 0.7)
		await volley.finished
		if not flights.is_empty() and flights.back().is_running():
			await flights.back().finished
	# Pops.
	var center_sum := Vector2.ZERO
	for c in step.cleared:
		var v: TileView = views.get(c.id)
		center_sum += center(c.pos)
		if v == null:
			continue
		views.erase(c.id)
		if grid.get(c.pos, -1) == c.id:
			grid.erase(c.pos)
		var hit_by_act := false
		for act in step.activations:
			if act.cells.has(c.pos):
				hit_by_act = true
				break
		var delay := 0.0
		if hit_by_act:
			delay = randf_range(0.0, 0.08)
		_pop(v, c, delay)
	if not step.cleared.is_empty() and step.score > 0:
		var at: Vector2 = center_sum / step.cleared.size()
		var score_text := "+%d" % step.score
		if combo > 1:
			score_text += "  ×%d" % combo
		_float_text(score_text, at, 38 + mini(combo, 5) * 3, UI.GOLD if combo > 1 else UI.CREAM)
		fx.ring(at, cell * 0.14, cell * (0.62 + 0.12 * mini(combo, 5)), 0.34, UI.GOLD, 5.0)
		if biggest >= 4 or combo >= 2:
			fx.sparkle(at, cell, mini(4 + combo, 10))
	for cr in step.created:
		var v: TileView = views.get(cr.id)
		if v == null:
			continue
		v.special = cr.special
		if cr.special == S.ORB:
			v.kind = -1
		v.stuck = false
		v.z_index = 1
		v.scale = Vector2(0.4, 0.4)
		var tw := v.create_tween()
		tw.tween_property(v, "scale", Vector2(1.25, 1.25), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(v, "scale", Vector2.ONE, 0.12)
		tw.tween_callback(func(): v.z_index = 0)
		v.queue_redraw()
		_float_text(TileView.power_name(cr.special), center(cr.pos) - Vector2(0, cell * 0.4), 30, UI.MINT)
		fx.ring(center(cr.pos), cell * 0.2, cell * 0.9, 0.35, Color(1, 0.85, 0.5), 8.0)
		fx.sparkle(center(cr.pos), cell, 6)
		match cr.special:
			S.ORB:
				Sfx.play("orb_make")
			S.BOMB:
				Sfx.play("bomb_make")
			S.WISP:
				Sfx.play("lantern_make", 1.28, -3.0)
			S.HAND:
				Sfx.play("lowres", 1.45, -6.0)
				_animate_hand(v, false)
			_:
				Sfx.play("lantern_make")
	step_played.emit(step)
	await get_tree().create_timer(0.17, false).timeout
	await _gravity(step)


func _pop(v: TileView, c: Dictionary, delay: float) -> void:
	var t := v.create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_callback(func():
		v.set_state("pop")
		if c.get("stuck", false):
			Sfx.play("lowres", 1.3, -5.0)
			fx.ring(v.position, cell * 0.3, cell * 1.35, 0.48, UI.MINT, 6.0)
			shake(8.0)
		fx.burst(v.position, c.kind if c.special != S.ORB else 4, cell, 6))
	t.tween_property(v, "scale", Vector2(1.22, 1.22), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.set_parallel(true)
	t.tween_property(v, "scale", Vector2(0.0, 0.0), 0.14).set_delay(0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(v, "modulate:a", 0.0, 0.14).set_delay(0.07)
	t.chain().tween_callback(v.queue_free)


func _activation_fx(act: Dictionary, flights: Array[Tween]) -> void:
	var p: Vector2 = center(act.pos)
	var combo: String = str(act.get("combo", ""))
	if act.has("pair"):
		var names := {
			"cross": "Crossfire!", "wide_cross": "Triple Cross!", "big_bomb": "Double Brew!",
			"orb_orb": "Blackout!", "orb_convert": "Enchantment!", "wisp_swarm": "Swarm!",
			"wisp_line": "Flying Lantern!", "wisp_bomb": "Flying Cauldron!",
		}
		if names.has(combo):
			var title: String = names[combo]
			if combo == "wisp_line" and act.get("carry") == S.HAND:
				title = "Flying Cursor!"
			callout(title, UI.MINT if act.special == S.WISP else UI.GOLD, 0.08)
	if combo == "cross" or combo == "wide_cross":
		var w := 1 if combo == "cross" else 3
		for i in range(-(w / 2), w / 2 + 1):
			fx.beam(Vector2(0, p.y + i * cell), Vector2(cols * cell, p.y + i * cell), Color(1, 0.86, 0.45), cell * 0.42)
			fx.beam(Vector2(p.x + i * cell, 0), Vector2(p.x + i * cell, rows * cell), Color(1, 0.86, 0.45), cell * 0.42)
		Sfx.play("lantern_fire", 0.9)
		shake(12)
		return
	match act.special:
		S.WISP:
			Sfx.play("orb_fire", 1.4, -7.0)
			fx.ring(p, cell * 0.18, cell, 0.27, UI.MINT, 7)
			for target in act.targets:
				flights.append(_fly_wisp(p, center(target), act.get("carry", S.NONE)))
		S.LINE_H, S.LINE_V:
			if act.special == S.LINE_H:
				fx.beam(Vector2(0, p.y), Vector2(cols * cell, p.y), Color(1, 0.86, 0.45), cell * 0.5)
				Sfx.play("lantern_fire", randf_range(0.95, 1.08))
			else:
				fx.beam(Vector2(p.x, 0), Vector2(p.x, rows * cell), Color(1, 0.86, 0.45), cell * 0.5)
				Sfx.play("lantern_fire", randf_range(0.95, 1.08))
			fx.sparkle(p, cell, 8)
		S.BOMB:
			var big := combo == "big_bomb"
			fx.ring(p, cell * 0.3, cell * (2.8 if big else 1.8), 0.45, Color(1, 0.55, 0.85), 14.0)
			fx.ring(p, cell * 0.2, cell * (2.2 if big else 1.3), 0.35, Color(1, 0.9, 0.6), 8.0)
			Sfx.play("bomb_fire", 0.85 if big else 1.0)
			shake(14.0 if big else 9.0)
		S.ORB:
			Sfx.play("orb_fire")
			fx.ring(p, cell * 0.2, cell * 2.4, 0.5, Color(0.8, 0.6, 1.0), 10.0)
			var targets: Array = act.cells
			if act.has("converted"):
				targets = act.converted
				for c in act.converted:
					var v := view_at(c)
					if v != null:
						v.special = act.make
						v.queue_redraw()
			var i := 0
			for c in targets:
				if c == act.pos:
					continue
				fx.bolt(p, center(c), Color(0.8, 0.6, 1.0), 0.4 + 0.01 * i)
				i += 1
			shake(10)
		S.HAND:
			var row: int = act.get("row", act.pos.y)
			var v := view_at(act.pos)
			if v != null:
				_animate_hand(v, true)
			Sfx.play("glitch", 0.86, -4.0)
			var y := (row + 0.5) * cell
			fx.beam(Vector2(0, y), Vector2(cols * cell, y), Color("64e9ce"), cell * 0.36, 0.38)
			shake(10)


func _fly_wisp(from: Vector2, to: Vector2, carry: int) -> Tween:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("board/specials/wisp")
	sprite.scale = Vector2.ONE * cell * 0.74 / sprite.texture.get_width()
	sprite.flip_h = to.x < from.x
	sprite.position = from
	overlay.add_child(sprite)
	var arc := Vector2.UP * minf(cell, from.distance_to(to) * 0.25)
	var flight := sprite.create_tween()
	flight.tween_method(func(t: float): sprite.position = from.lerp(to, t) + arc * sin(t * PI), 0.0, 1.0, 0.18)
	flight.tween_callback(func():
		fx.sparkle(to, cell, 6)
		match carry:
			S.LINE_H, S.HAND:
				fx.beam(Vector2(0, to.y), Vector2(cols * cell, to.y), UI.GOLD, cell * 0.4)
			S.LINE_V:
				fx.beam(Vector2(to.x, 0), Vector2(to.x, rows * cell), UI.GOLD, cell * 0.4)
			S.BOMB:
				fx.ring(to, cell * 0.25, cell * 1.8, 0.35, UI.PINK, 12)
			_:
				fx.ring(to, cell * 0.15, cell * 0.60, 0.25, UI.MINT, 6)
		sprite.queue_free())
	return flight


func _animate_hand(v: TileView, closing: bool) -> void:
	var frames := [1, 2, 3, 4, 5] if closing else [1, 2, 1]
	for f in frames:
		if not is_instance_valid(v):
			return
		v.hand_frame = f
		v.queue_redraw()
		await get_tree().create_timer(0.05, false).timeout


func _gravity(step: Dictionary) -> void:
	var longest := 0.0
	for f in step.falls:
		var v: TileView = views.get(f.id)
		if v == null:
			continue
		if grid.get(f.from, -1) == f.id:
			grid.erase(f.from)
		grid[f.to] = f.id
		var dist: float = absf(f.to.y - f.from.y)
		var dur := 0.1 + 0.045 * dist
		var delay: float = 0.012 * f.to.x
		_drop(v, center(f.to), dur, delay)
		longest = maxf(longest, dur + delay)
	var eye_refill: bool = step.get("eye_refill", false)
	# Single-file timing makes the copies countable. Even a full-board clear
	# completes its last landing within a second of the first.
	var stagger := minf(0.16, 0.88 / maxi(1, step.spawns.size() - 1))
	for i in step.spawns.size():
		var s: Dictionary = step.spawns[i]
		var v := _make_view(s, s.pos)
		v.position = center(s.from)
		var dist: float = absf(s.pos.y - s.from.y)
		var dur := 0.1 + 0.045 * dist
		var delay: float = 0.012 * s.pos.x + 0.03
		if eye_refill:
			dur = clampf(dur, 0.28, 0.45)
			delay = 0.45 - dur + stagger * i
			if world >= 3:
				v.blink = 2.0
		_drop(v, center(s.pos), dur, delay, eye_refill)
		longest = maxf(longest, dur + delay)
	if longest > 0.0:
		await get_tree().create_timer(longest + 0.05, false).timeout
	if eye_refill:
		if world >= 3:
			for s in step.spawns:
				var v: TileView = views[s.id]
				v.blink = 0.085  # All the new lids lift on the same beat.
				v.queue_redraw()
		eye_refill_landed.emit()
		await get_tree().create_timer(0.28, false).timeout


func _drop(v: TileView, to: Vector2, dur: float, delay: float, eye_drop := false) -> void:
	var tw := v.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(v, "position", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		tile_landed.emit()
		if eye_drop:
			fx.ring(to, cell * 0.36, cell * 0.51, 0.56, UI.MINT, cell * 0.06))
	# Squash on landing, then settle.
	tw.tween_property(v, "scale", Vector2(1.12, 0.86), 0.06)
	tw.tween_property(v, "scale", Vector2(0.96, 1.05), 0.07)
	tw.tween_property(v, "scale", Vector2.ONE, 0.06)


func _float_text(text: String, at: Vector2, size_px: int, color := UI.CREAM) -> void:
	var l := UI.label(text, size_px, color, UI.PLUM, 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.size = Vector2(240, 60)
	l.position = at - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.5, 0.5)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - cell * 0.9, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func callout(text: String, color := UI.PINK, height_fraction := 0.42) -> void:
	var l := UI.label(text, 74, color, UI.PLUM, 16, "body_bold")
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var available := minf(cols * cell, get_viewport_rect().size.x - 48)
	var line_width := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
	l.add_theme_font_size_override("font_size", mini(74, floori(74.0 * available / maxf(1.0, line_width))))
	l.size = Vector2(cols * cell + 28, 120)
	l.position = Vector2(-14, rows * cell * height_fraction)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.2, 0.2)
	l.rotation = randf_range(-0.12, 0.12)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.08, 1.08), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.45)
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_property(l, "scale", Vector2(1.3, 1.3), 0.25)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------ hints

func show_hint(a: Vector2i, b: Vector2i, exact_direction := false) -> void:
	clear_hint()
	Sfx.play("hint", 1.0, -6.0)
	for p in [a, b]:
		var v := view_at(p)
		if v != null:
			v.set_state("hint_glow")
	var va := view_at(a)
	var vb := view_at(b)
	if va == null or vb == null:
		return
	if a == b:
		_hint_nodes = [a]
		_hint_arrow(center(a) - Vector2(cell * 0.65, cell * 0.65), center(a))
		return
	var dir := (center(b) - center(a)).normalized()
	_hint_tween = create_tween().set_loops()
	_hint_tween.tween_property(va, "position", center(a) + dir * cell * 0.1, 0.25).set_trans(Tween.TRANS_SINE)
	_hint_tween.parallel().tween_property(vb, "position", center(b) - dir * cell * 0.1, 0.25).set_trans(Tween.TRANS_SINE)
	_hint_tween.tween_property(va, "position", center(a), 0.25).set_trans(Tween.TRANS_SINE)
	_hint_tween.parallel().tween_property(vb, "position", center(b), 0.25).set_trans(Tween.TRANS_SINE)
	_hint_tween.tween_interval(0.5)
	_hint_nodes = [a, b]
	var forward := exact_direction or board.move_kinds(a, b).has(board.kind_at(a))
	_hint_arrow(center(a if forward else b), center(b if forward else a))


func show_phantom_hint(stage: int, thumb_local := Vector2.ZERO) -> void:
	## The hint arrow suggests a swap into a ninth column that isn't there.
	## Later it points off the board, then at the phone's edge, then at your thumb.
	clear_hint()
	Sfx.play("hint", 0.97, -6.0)
	var edges := []
	for y in rows:
		var edge := Vector2i(7, y)
		if view_at(edge) != null and view_at(edge + Vector2i.RIGHT) == null:
			edges.append(edge)
	if edges.is_empty():
		for y in rows:
			if view_at(Vector2i(cols - 1, y)) != null:
				edges.append(Vector2i(cols - 1, y))
	if edges.is_empty():
		return
	var from_cell: Vector2i = edges.pick_random()
	var v := view_at(from_cell)
	if v != null:
		v.set_state("hint_glow")
		_hint_nodes = [from_cell]
	var start := center(from_cell)
	var target := start + Vector2(cell, 0)
	if stage == 2:
		var to_local := get_global_transform_with_canvas().affine_inverse()
		target.x = (to_local * get_viewport_rect().end).x - cell * 0.3
	elif stage >= 3:
		target = thumb_local
	_hint_arrow(start, target)


func _hint_arrow(start: Vector2, target: Vector2) -> void:
	var dir := (target - start).normalized()
	if dir == Vector2.ZERO:
		return
	var arrow := Sprite2D.new()
	arrow.texture = Art.tex("board/hint_arrow")
	arrow.scale = Vector2.ONE * cell / arrow.texture.get_width() * 0.68
	arrow.rotation = dir.angle() + PI  # The art points left.
	var end := target - dir * cell * 0.24
	var begin := end - dir * minf(cell * 0.40, target.distance_to(start) * 0.4)
	arrow.position = begin
	arrow.modulate.a = 0.0
	overlay.add_child(arrow)
	arrow.create_tween().tween_property(arrow, "modulate:a", 1.0, 0.16)
	var loop := arrow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	loop.tween_property(arrow, "position", end, 0.45)
	loop.tween_property(arrow, "position", begin, 0.45)
	_hint_nodes.append(arrow)


func clear_hint() -> void:
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()
	for h in _hint_nodes:
		if h is Vector2i:
			var v := view_at(h)
			if v != null:
				v.set_state("idle")
				v.position = center(h)
		elif is_instance_valid(h):
			h.queue_free()
	_hint_nodes.clear()


# ------------------------------------------------------------ glitches

func show_fault(incident: Dictionary, focus := Vector2i(-1, -1)) -> void:
	if incident.is_empty():
		return
	# Choose a populated row on shaped boards, and follow later player moves.
	var candidates := grid.keys()
	if candidates.is_empty():
		return
	if not grid.has(focus):
		var middle := Vector2(cols * 0.5, rows * 0.5)
		var distance := INF
		for pos: Vector2i in candidates:
			var tile := view_at(pos)
			if tile == null or tile.special != S.NONE or (level_n == 4 and tile.kind != Board.MOON):
				continue
			var d := Vector2(pos).distance_squared_to(middle)
			if d < distance:
				focus = pos
				distance = d
		if not grid.has(focus):
			focus = candidates[0]
	var affected := []
	for pos: Vector2i in candidates:
		var dy := absi(pos.y - focus.y)
		var in_band := dy == 0 or (world >= 4 and dy == 1) or (world == 6 and dy == 3)
		if in_band and (world >= 3 or absi(pos.x - focus.x) <= world):
			var tile := view_at(pos)
			if tile != null and tile.special == S.NONE:
				affected.append(tile)
	fault.strike(incident.effect, incident.mark, world, size, center(focus), affected)
	Sfx.play("glitch", 1.24 - 0.105 * world, -10.0 + world * 0.65)


func show_power_hint(pos: Vector2i) -> void:
	clear_hint()
	var tile := view_at(pos)
	if tile == null:
		return
	tile.set_state("hint_glow")
	_hint_nodes.append(pos)
	var label := UI.label("TAP", 24, UI.GOLD, UI.PLUM, 7)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = center(pos) - Vector2(cell * 0.5, cell * 0.82)
	label.size = Vector2(cell, cell * 0.4)
	overlay.add_child(label)
	_hint_nodes.append(label)


func misprint() -> void:
	# The face, never the colour or the counters, is briefly misregistered.
	if views.is_empty() or Save.setting("reduce_flash"):
		return
	var tile: TileView = views.values().pick_random()
	tile.misprint = randi_range(1, 3)
	tile.queue_redraw()
	await get_tree().create_timer(0.09, false).timeout
	if is_instance_valid(tile):
		tile.misprint = 0
		tile.queue_redraw()


func flash_missing_texture() -> void:
	var keys := views.keys()
	if keys.is_empty():
		return
	var v: TileView = views[keys[randi() % keys.size()]]
	Sfx.play("glitch", 1.0, -10.0)
	v.flash_missing(0.07)


func wrong_shadows(seconds: float) -> void:
	## Tiles cast shadows from a light that isn't in the scene.
	var dir := Vector2(-1.0, -1.3)
	for v in views.values():
		v.shadow_dir = dir
		v.queue_redraw()
	await get_tree().create_timer(seconds, false).timeout
	for v in views.values():
		if is_instance_valid(v):
			v.shadow_dir = Vector2.ZERO
			v.queue_redraw()


func play_recolor(info: Dictionary) -> void:
	var v: TileView = views.get(info.id)
	if v == null:
		return
	Sfx.play("glitch", 0.8, -8.0)
	var tw := v.create_tween()
	tw.tween_property(v, "modulate", Color(2, 2, 2), 0.06)
	tw.tween_callback(func():
		v.kind = info.kind
		v.queue_redraw())
	tw.tween_property(v, "modulate", Color.WHITE, 0.12)
	await tw.finished


func rewind_to_board() -> void:
	## The undo glitch: the board slides back to how it was.
	busy = true
	Sfx.play("undo")
	var keep := {}
	for p in board.cells():
		var t := board.tile_at(p)
		if t == null:
			continue
		keep[t.id] = true
		var v: TileView = views.get(t.id)
		if v == null:
			v = _make_view(t.to_dict(p), p)
			v.scale = Vector2(1.2, 1.2)
			v.modulate.a = 0.0
			var tw0: Tween = v.create_tween().set_parallel(true)
			tw0.tween_property(v, "scale", Vector2.ONE, 0.3)
			tw0.tween_property(v, "modulate:a", 1.0, 0.3)
		else:
			v.kind = t.kind
			v.special = t.special
			v.letter = t.letter
			v.stuck = t.stuck
			v.queue_redraw()
			v.create_tween().tween_property(v, "position", center(p), 0.32).set_trans(Tween.TRANS_SINE)
	for id in views.keys():
		if not keep.has(id):
			var v: TileView = views[id]
			views.erase(id)
			var tw := v.create_tween()
			tw.tween_property(v, "scale", Vector2.ZERO, 0.25)
			tw.tween_callback(v.queue_free)
	grid.clear()
	for p in board.cells():
		var t := board.tile_at(p)
		if t != null:
			grid[p] = t.id
	await get_tree().create_timer(0.36, false).timeout
	busy = false


func play_shuffle(info: Dictionary) -> void:
	busy = true
	Sfx.play("swap", 0.8)
	grid.clear()
	var tw := create_tween().set_parallel(true)
	for m in info.moves:
		var v: TileView = views.get(m.id)
		if v == null:
			continue
		v.kind = m.kind
		v.queue_redraw()
		grid[m.to] = m.id
		tw.tween_property(v, "position", center(m.to), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	for p in board.cells():
		var t := board.tile_at(p)
		if t != null and not grid.has(p):
			grid[p] = t.id
	await tw.finished
	busy = false


func sync_from_board() -> void:
	## Rebuild the visible tiles from the current board.
	for v in views.values():
		v.queue_free()
	views.clear()
	grid.clear()
	for p in board.cells():
		var t := board.tile_at(p)
		if t != null:
			_make_view(t.to_dict(p), p)


func intro_drop(upward := false) -> void:
	## Tiles tumble in row by row when a level opens.
	busy = true
	var longest := 0.0
	for p in grid.keys():
		var v: TileView = views.get(grid[p])
		if v == null:
			continue
		var to := center(p)
		v.position = to + Vector2(0, (1.0 if upward else -1.0) * (rows + 1) * cell)
		var delay: float = 0.05 * (rows - 1 - p.y) + 0.015 * p.x + randf_range(0.0, 0.03)
		var dur := 0.38
		_drop(v, to, dur, delay)
		longest = maxf(longest, delay + dur)
	await get_tree().create_timer(longest + 0.15, false).timeout
	busy = false
