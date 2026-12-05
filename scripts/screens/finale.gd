extends Control
## Level 23½. The board is drawn upside down until you turn the phone over.
## Fill it so nothing lines up while the thing under the board tries to force
## matches. Six boards, art rewinding from W6 to W1. The last seal closes only
## if you stop touching the phone for sixty seconds.

const WAIT := 60.0
const PLEAS := [
	"Tap it. Please.", "Just one more, {name}.", "You're so good at this.", "It's only one tile.",
	"I'll be good. I promise.", "Don't you want to see what's inside?", "Please. It's so small in here.",
	"I made you a valley.", "Just one tap. Then you can rest.", "{name}. {name}. {name}.",
]

var f: FinaleBoard
var stage: Control
var grid_view: Control
var tray_box: HBoxContainer
var tray_buttons: Array = []
var nibs: NibsView
var seal_label: Label
var board_label: Label
var crack_icon: TextureRect
var count_label: Label
var flip_hint: Control
var bg: TextureRect
var cell := 92.0
var world := 6
var selected := 0
var flipped := false
var _sensor_flip := false
var _ending := false
var _record: Array[String] = []
var busy := false
var _wait := WAIT
var _waiting := false
var _plea_clock := 6.0
var _t := 0.0
var _shake := 0.0
var _hand: TextureRect
var _shown_grid: Array = []
var _shown_rows: Array = []
var _fx: Fx
var _touches := {}
var _mouse_down := false
var _foreground := true


func _ready() -> void:
	var board := clampi(int(Save.data.finale_board), 0, FinaleBoard.BOARDS - 1)
	Sfx.music("w1_begging")
	Sfx.ambience("")
	App.app.set_persistent_tint(0.0)
	stage = Control.new()
	var safe := UI.safe_rect(get_viewport())
	stage.size = safe.size
	stage.position = safe.position
	_record = _remember()
	stage.pivot_offset = stage.size / 2.0
	add_child(stage)
	bg = TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = stage.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bg)
	_build_hud()
	grid_view = Control.new()
	grid_view.size = Vector2(FinaleBoard.COLS, FinaleBoard.ROWS) * cell
	grid_view.position = Vector2((stage.size.x - grid_view.size.x) / 2.0, 330)
	grid_view.draw.connect(_draw_grid)
	grid_view.gui_input.connect(_grid_input)
	stage.add_child(grid_view)
	_fx = Fx.new()
	grid_view.add_child(_fx)
	_hand = UI.texture_rect("board/specials/hand_grab/01_open", Vector2(150, 150))
	_hand.visible = false
	stage.add_child(_hand)
	_build_tray()
	nibs = NibsView.new()
	nibs.size = Vector2(230, 218)
	nibs.position = Vector2(10, stage.size.y - 240)
	stage.add_child(nibs)
	_load_board(board)
	_setup_flip()


# ------------------------------------------------------------ build

func _build_hud() -> void:
	var title := UI.label("Level 23½", 50, UI.CREAM, UI.WET_BLACK, 12)
	title.size = Vector2(stage.size.x, 70)
	title.position = Vector2(0, 40)
	stage.add_child(title)
	board_label = UI.label("", 26, UI.LILAC, UI.WET_BLACK, 8)
	board_label.size = Vector2(stage.size.x, 40)
	board_label.position = Vector2(0, 108)
	stage.add_child(board_label)
	seal_label = UI.label("", 64, UI.GOLD, UI.WET_BLACK, 14, "display")
	seal_label.size = Vector2(stage.size.x, 90)
	seal_label.position = Vector2(0, 150)
	stage.add_child(seal_label)
	crack_icon = UI.texture_rect("board/seals/intact", Vector2(90, 90))
	crack_icon.position = Vector2(stage.size.x - 120, 40)
	stage.add_child(crack_icon)
	var hint := UI.label("Choose a tile, then an empty space.\nKeep three of a kind apart.", 26, UI.CREAM, UI.WET_BLACK, 6)
	hint.size = Vector2(stage.size.x, 68)
	hint.position = Vector2(0, 238)
	stage.add_child(hint)


func _build_tray() -> void:
	count_label = UI.label("", 24, UI.CREAM, UI.WET_BLACK, 8)
	count_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	count_label.size = Vector2(stage.size.x - 80, 70)
	count_label.position = Vector2(40, 330 + FinaleBoard.ROWS * cell + 30)
	stage.add_child(count_label)
	tray_box = HBoxContainer.new()
	tray_box.add_theme_constant_override("separation", 26)
	tray_box.position = Vector2(stage.size.x / 2.0 - 190, count_label.position.y + 80)
	stage.add_child(tray_box)
	for i in 3:
		var b := TextureButton.new()
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(110, 110)
		b.pivot_offset = Vector2(55, 55)
		b.pressed.connect(_select.bind(i))
		b.draw.connect(func():
			if selected == i:
				b.draw_arc(b.size / 2.0, b.size.x * 0.49, 0, TAU, 64, UI.GOLD, 3.0, true))
		tray_box.add_child(b)
		tray_buttons.append(b)


func _load_board(i: int) -> void:
	f = FinaleBoard.new(i, int(Save.data.consent), Save.data.matches_by_kind, int(Time.get_ticks_msec()) + i)
	Save.data.finale_board = i
	Save.save_game()
	world = FinaleBoard.BOARDS - i  # Each restored board takes the artwork back one world.
	bg.texture = Art.playfield(world)
	bg.modulate = Color(0.5, 0.42, 0.5) if world >= 4 else Color(0.8, 0.75, 0.82)
	App.app.set_persistent_tint(0.4 if world == 6 else (0.15 if world == 5 else 0.0))
	nibs.set_world(world)
	board_label.text = "Board %d of %d" % [i + 1, FinaleBoard.BOARDS]
	selected = 0
	_refresh()


func _setup_flip() -> void:
	if bool(Save.setting("skip_flip")):
		flipped = true
		_intro_lines()
		return
	stage.rotation = PI
	var prompt := PanelContainer.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("261525")
	surface.border_color = Color("b38a67")
	surface.set_border_width_all(3)
	surface.set_corner_radius_all(24)
	surface.set_content_margin_all(18)
	prompt.add_theme_stylebox_override("panel", surface)
	flip_hint = prompt
	flip_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	flip_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	flip_hint.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(flip_hint)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	prompt.add_child(actions)
	var l := UI.label("Turn it over.", 40, UI.CREAM, UI.WET_BLACK, 12)
	actions.add_child(l)
	var b := UI.button("I can't turn it", "secondary", 340)
	b.pressed.connect(_flip_by_hand)
	actions.add_child(b)
	await get_tree().create_timer(0.8).timeout
	if not flipped:
		Sfx.voice("turn_it_over")


func _flip_by_hand() -> void:
	if flipped:
		return
	flipped = true
	flip_hint.queue_free()
	Sfx.play("flip")
	var tw := create_tween()
	tw.tween_property(stage, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_intro_lines()


func _phone_flipped() -> void:
	_sensor_flip = true
	flipped = true
	if is_instance_valid(flip_hint):
		flip_hint.queue_free()
	Sfx.play("flip")
	_intro_lines()


func _remember() -> Array[String]:
	# A different receipt for each player. Invitations have names, not points.
	var lines: Array[String] = []
	if Save.data.consent_log.has("daily_offering"):
		lines.append("You gave me a candle.")
	if int(Save.data.rate_stars) > 0:
		var stars := int(Save.data.rate_stars)
		lines.append("You gave me %d %s." % [stars, "star" if stars == 1 else "stars"])
	if int(Save.data.shares) > 0:
		lines.append("You asked somebody to come to the valley.")
	if int(Save.data.ads_watched) > 0:
		lines.append("You watched the little film to the end.")
	if Save.data.declined.has("terms_update"):
		lines.append("You wouldn't sign the second page.")
	if int(Save.data.quits) > 0:
		lines.append("You left a board unfinished. I kept your place.")
	if int(Save.data.play_seconds) >= 3600:
		lines.append("You gave me an hour. Not the one on the card.")
	if lines.is_empty():
		lines.append("I remember the board before you touched it.")
	return lines


func _intro_lines() -> void:
	await get_tree().create_timer(0.4).timeout
	nibs.say(Director.fill("You made %s matches, {name}. Every one of them was a yes." % UI.number(int(Save.data.match_total))), 3.4)


# ------------------------------------------------------------ view

func _refresh() -> void:
	_shown_grid = f.grid.duplicate(true)
	_shown_rows = f.locked_rows.duplicate()
	var base := f.board_index * 10
	var seals := base + f.seals_restored()
	if f.final_phase:
		seals = 59
	seal_label.text = "Seals: %d / 60" % seals
	crack_icon.texture = Art.tex(["board/seals/intact", "board/seals/cracked", "board/seals/broken", "board/seals/broken"][clampi(f.cracks, 0, 3)])
	count_label.text = "You made %s matches. Put them back.\n%s" % [UI.number(int(Save.data.match_total)), _record[f.board_index % _record.size()]]
	for i in 3:
		var b: TextureButton = tray_buttons[i]
		b.texture_normal = Art.tile(f.tray[i], "idle", world)
		b.scale = Vector2(1.18, 1.18) if i == selected else Vector2.ONE
		b.modulate = Color.WHITE if i == selected else Color(0.85, 0.82, 0.9)
		b.queue_redraw()
	nibs.flat = f.final_phase or (f.cracks == 0 and f.seals_restored() > 0)
	grid_view.queue_redraw()


func _cell_rect(p: Vector2i) -> Rect2:
	return Rect2(Vector2(p) * cell, Vector2(cell, cell))


func _draw_grid() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.1, 0.03, 0.1, 0.72)
	frame.set_corner_radius_all(18)
	frame.border_color = Color(0.85, 0.7, 0.4, 0.8)
	frame.set_border_width_all(4)
	grid_view.draw_style_box(frame, Rect2(Vector2(-14, -14), grid_view.size + Vector2(28, 28)))
	var rubble := Art.tex("board/finale/seal_fragment")
	var socket := Art.tex("board/finale/empty_socket")
	var restored := Art.tex("board/finale/restored_seal")
	for y in FinaleBoard.ROWS:
		if _shown_rows[y]:
			grid_view.draw_rect(Rect2(0, y * cell, grid_view.size.x, cell), Color(1.0, 0.85, 0.45, 0.16))
		for x in FinaleBoard.COLS:
			var p := Vector2i(x, y)
			var r := _cell_rect(p).grow(-4)
			var k: int = _shown_grid[x][y]
			var well := Color(0.84, 0.7, 0.65, 0.10 if (x + y) % 2 == 0 else 0.06)
			grid_view.draw_rect(r, well)
			if k == FinaleBoard.EMPTY:
				if f.is_last_board() and p == FinaleBoard.LAST_CELL:
					var closed := clampf(1.0 - _wait / WAIT, 0.0, 1.0) if f.final_phase else 0.0
					grid_view.draw_texture_rect(restored, r, false, Color(1, 1, 1, closed))
					if closed < 1.0:
						grid_view.draw_texture_rect(socket, r.grow(-r.size.x * 0.49 * closed), false)
				else:
					grid_view.draw_texture_rect(rubble, r.grow(-6), false, Color(1, 1, 1, 0.45))
			else:
				var tint := Color.WHITE
				if f.fixed.has(p):
					tint = Color(0.8, 0.7, 0.75)
				grid_view.draw_texture_rect(Art.tile(k, "idle", world), r, false, tint)
		if _shown_rows[y]:
			grid_view.draw_texture_rect(restored, Rect2(grid_view.size.x + 2, y * cell + cell * 0.2, cell * 0.6, cell * 0.6), false)


func _process(delta: float) -> void:
	_t += delta
	grid_view.queue_redraw()
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 3.0)
		grid_view.position.x = (stage.size.x - grid_view.size.x) / 2.0 + randf_range(-8, 8) * _shake
	if _foreground and (not flipped or _sensor_flip):
		_orient(Input.get_gravity().y)
	if _waiting and _foreground:
		if _touches.is_empty() and not _mouse_down:
			_wait -= delta
		_plea_clock -= delta
		if _plea_clock <= 0.0:
			_plea_clock = lerpf(3.8, 8.0, _wait / WAIT)
			nibs.say(Director.fill(PLEAS[randi() % PLEAS.size()]), 3.0)
			if randf() < 0.4:
				Sfx.voice("tap_it", randf_range(0.97, 1.03))
		Sfx.music_pitch(lerpf(1.0, 0.92, 1.0 - _wait / WAIT))
		if _wait <= 0.0:
			_waiting = false
			_sealed()


func _orient(gravity_y: float) -> void:
	# Hysteresis: a flat phone holds its last readable orientation. Manual
	# and accessibility flips never enroll in sensor tracking.
	if not flipped and gravity_y > 6.0:
		_phone_flipped()
	if _sensor_flip and absf(gravity_y) > 6.0:
		stage.rotation = PI if gravity_y > 0.0 else 0.0


func _input(e: InputEvent) -> void:
	if not _foreground:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = true
		else:
			_touches.erase(e.index)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = e.pressed
	else:
		return
	if _waiting:
		if _wait < WAIT - 8.0 and e.pressed:
			nibs.say("There you are.", 2.0)
			_plea_clock = 4.0
		_wait = WAIT


func on_background() -> void:
	_foreground = false
	_touches.clear()
	_mouse_down = false
	# An interruption neither earns quiet time nor spends it.


func on_resume() -> void:
	_foreground = true


# ------------------------------------------------------------ play

func _select(i: int) -> void:
	if busy or not flipped:
		return
	selected = i
	Sfx.play("select", 1.0 + 0.05 * i, -6.0)
	_refresh()


func _grid_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if busy or not flipped:
		return
	var p := Vector2i(floor(e.position.x / cell), floor(e.position.y / cell))
	if f.at(p) != FinaleBoard.EMPTY:
		return
	if not f.can_place(p) and not f.final_phase:
		Sfx.play("invalid", 1.0, -6.0)
		nibs.say("Not that one. Not yet.", 1.8)
		return
	_place(p)


func _place(p: Vector2i) -> void:
	busy = true
	var kind: int = f.tray[selected]
	var r := f.place(selected, p)
	if not r.ok:
		busy = false
		return
	Sfx.play("place", randf_range(0.95, 1.05), -2.0)
	_shown_grid[p.x][p.y] = kind
	_fx.ring(_cell_rect(p).get_center(), cell * 0.20, cell * 0.48, 0.25, UI.GOLD, 3.0)
	grid_view.queue_redraw()
	if r.ending == "out":
		_waiting = false
		await _shatter(r.shattered)
		_end("out")
		return
	if not r.player_shattered.is_empty():
		await _shatter(r.player_shattered)
	for t in r.thing:
		await _thing(t)
		if t.type == "swap":
			await _shatter(t.shattered)
	for y in r.rows:
		Sfx.play("seal_restore", 1.0 + 0.06 * y, -2.0)
		Sfx.vibrate(35, 0.55)
		for x in FinaleBoard.COLS:
			_fx.sparkle(_cell_rect(Vector2i(x, y)).get_center(), cell, 2)
	_refresh()
	if r.failed:
		await get_tree().create_timer(0.6).timeout
		nibs.say("Again! Again!" if nibs.world <= 2 else "Again.", 2.0)
		App.app.toast("The board breaks open. Try again.", UI.CREAM, 1.6)
		Sfx.play("shatter", 0.7)
		f.reset()
		_refresh()
	elif r.has("final"):
		_begin_wait()
	elif f.board_done():
		await _next_board()
	busy = false


func _shatter(cells: Array) -> void:
	if cells.is_empty():
		return
	# Let the player read the new line before it breaks.
	for p in cells:
		_fx.ring(_cell_rect(p).get_center(), cell * 0.2, cell * 0.48, 0.3, UI.PINK, 5.0)
	await get_tree().create_timer(0.32).timeout
	for p in cells:
		_fx.burst(_cell_rect(p).get_center(), _shown_grid[p.x][p.y], cell, 4)
		_shown_grid[p.x][p.y] = FinaleBoard.EMPTY
	_shake = 0.0 if Save.setting("reduce_flash") else 1.0
	Sfx.play("shatter", randf_range(0.9, 1.1))
	Sfx.play("seal_crack", 0.8, -4.0)
	Sfx.vibrate(80, 0.8)
	App.app.glitch("tear", 0.18, 0.6)
	# It loves it when you slip.
	nibs.set_world(1)
	nibs.flat = true
	nibs.set_pose("celebrate", 1.6)
	nibs.say("Hexcellent!", 1.4, false)
	Sfx.voice("hexcellent")
	await get_tree().create_timer(0.5).timeout
	nibs.set_world(FinaleBoard.BOARDS - f.board_index)


func _thing(t: Dictionary) -> void:
	if t.type == "swap":
		var a: Vector2i = t.a
		var b: Vector2i = t.b
		var mid := grid_view.position + (Vector2(a) + Vector2(b)) / 2.0 * cell + Vector2(cell, cell) / 2.0
		_hand.position = mid - Vector2(75, 40)
		_hand.visible = true
		_hand.texture = Art.tex("board/specials/hand_grab/01_open")
		_hand.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_hand, "modulate:a", 1.0, 0.15)
		await tw.finished
		for frame in ["02_reach", "03_curl", "04_claw", "05_closed"]:
			var tex := Art.tex("board/specials/hand_grab/" + frame)
			if tex:
				_hand.texture = tex
			await get_tree().create_timer(0.06).timeout
		var kind_a: int = _shown_grid[a.x][a.y]
		var kind_b: int = _shown_grid[b.x][b.y]
		var tile_a := _moving_tile(kind_a, a)
		var tile_b := _moving_tile(kind_b, b)
		_shown_grid[a.x][a.y] = FinaleBoard.EMPTY
		_shown_grid[b.x][b.y] = FinaleBoard.EMPTY
		var swap := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		swap.tween_property(tile_a, "position", tile_b.position, 0.24)
		swap.tween_property(tile_b, "position", tile_a.position, 0.24)
		await swap.finished
		tile_a.queue_free()
		tile_b.queue_free()
		_shown_grid[a.x][a.y] = kind_b
		_shown_grid[b.x][b.y] = kind_a
		Sfx.play("thud", 0.8)
		Sfx.play("whisper", 1.0, -12.0)
		grid_view.queue_redraw()
		await get_tree().create_timer(0.25).timeout
		var tw2 := create_tween()
		tw2.tween_property(_hand, "modulate:a", 0.0, 0.2)
		await tw2.finished
		_hand.visible = false
	elif t.type == "drop":
		var target: Vector2i = t.pos
		var tile := _moving_tile(t.kind, target)
		var rest := tile.position
		tile.position.y -= cell * 0.8
		tile.modulate.a = 0.0
		var drop := create_tween().set_parallel(true)
		drop.tween_property(tile, "modulate:a", 1.0, 0.12)
		drop.tween_property(tile, "position", rest, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await drop.finished
		tile.queue_free()
		_shown_grid[target.x][target.y] = t.kind
		Sfx.play("land", 0.6, -2.0)


func _moving_tile(kind: int, p: Vector2i) -> TextureRect:
	var rect := _cell_rect(p).grow(-4)
	var tile := UI.tex_rect(Art.tile(kind, "idle", world), rect.size)
	tile.position = rect.position
	grid_view.add_child(tile)
	return tile


func _next_board() -> void:
	await get_tree().create_timer(0.4).timeout
	Sfx.play("seal_restore", 0.8)
	Sfx.play("fanfare", 0.9, -6.0)
	App.app.toast("Ten seals restored.", UI.GOLD, 1.6)
	var next := f.board_index + 1
	if next >= FinaleBoard.BOARDS:
		return
	await get_tree().create_timer(1.4).timeout
	App.app.black(1.0, 0.4)
	await get_tree().create_timer(0.45).timeout
	_load_board(next)
	App.app.black(0.0, 0.5)
	var lines := ["", "You're getting better at this. Stop.", "I liked you better when you matched.", "I'll give you lives forever. Just make one match.", "Look, I'm cute again. See?", "Please. Please. One more match."]
	nibs.say(Director.fill(lines[clampi(next, 0, lines.size() - 1)]), 3.0)


func _begin_wait() -> void:
	_waiting = true
	_wait = WAIT
	_plea_clock = 7.0
	Sfx.music("finale_wait", 1.5)
	nibs.set_world(1)
	nibs.flat = true
	await get_tree().create_timer(0.8).timeout
	nibs.say(Director.fill("Oh! Just one left, {name}. Tap it for me?"), 3.6)
	Sfx.voice("tap_it")


func _sealed() -> void:
	busy = true
	Sfx.music("", 0.2)
	Sfx.play("seal_restore", 0.7)
	seal_label.text = "Seals: 60 / 60"
	App.app.toast("The last seal closes.", UI.GOLD, 2.2)
	await get_tree().create_timer(2.4).timeout
	_end("never" if int(Save.data.consent) == 0 else "sealed")


func _end(kind: String) -> void:
	_ending = true
	Save.data.ending = kind
	if kind == "out" and Save.data.notify_allowed:
		Save.data.out_note_due = int(Time.get_unix_time_from_system()) + 14 * 86400
	if not Save.data.endings_seen.has(kind):
		Save.data.endings_seen.append(kind)
	Save.save_game()
	App.app.set_persistent_tint(0.0)
	# Cross the frame of the board they just played, before cutting to the
	# epilogue. Commit the choice before the animation can be interrupted.
	var out := kind == "out"
	var tex := Art.tex("characters/finale/nibs_steps_out") if out else Art.ending_mascot(kind)
	var figure := UI.tex_rect(tex, Vector2(300, 300))
	figure.pivot_offset = figure.size / 2.0
	var well := grid_view.position + _cell_rect(FinaleBoard.LAST_CELL).get_center()
	figure.position = well - figure.pivot_offset if out else nibs.position
	figure.scale = Vector2.ONE * 0.18 if out else Vector2.ONE
	stage.add_child(figure)
	nibs.hush()
	nibs.hide()
	tray_box.hide()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if out:
		tw.tween_property(figure, "position", seal_label.position + Vector2(stage.size.x / 2.0, 40) - figure.pivot_offset, 0.9)
		tw.tween_property(figure, "scale", Vector2.ONE * 1.65, 0.9)
	else:
		tw.tween_property(figure, "position", well - figure.pivot_offset, 0.9)
		tw.tween_property(figure, "scale", Vector2(0.29, 0.25), 0.9)
	await tw.finished
	App.app.go("ending", {"kind": kind})


func on_back() -> void:
	if _waiting or busy or _ending:
		return  # Nothing to do but wait.
	App.app.set_persistent_tint(0.0)
	App.app.go("map")
