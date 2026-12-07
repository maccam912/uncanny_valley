extends Control
## One level: HUD, board, Nibs, results. Runs this level's glitch schedule.

const S := Board.Special
const GOAL_LABELS := {"wax": "Wax", "runes": "Runes", "craft": "Make", "fire": "Fire", "cascade": "Cascades"}
const Habits := preload("res://scripts/core/awareness_habits.gd")

var awareness := preload("res://scripts/view/awareness.gd").new()
var _habits := Habits.new()

var n := 1
var board_title := ""
var def: Dictionary
var world := 1
var session: LevelSession
var board_view: BoardView
var nibs: NibsView
var hud: Control
var pause_button: TextureButton
var board_heading: Label
var moves_label: Label
var score_label: Label
var seal_label: Label
var goal_box: HBoxContainer
var goal_labels: Array = []
var star_bar: ProgressBar
var star_marks: Array = []
var bg: TextureRect
var shown_score := 0
var shown_collected := [0, 0, 0, 0, 0, 0]
var shown_goal_values: Array = []
var shown_moves := 0
var idle := 0.0
var _hinted := false
var _over := false
var _playing := false
var _ambient_clock := 0.0
var _fault_quiet := 0.0
var _plan := {}
var _extra_moves_used := false
var _booster_used := false
var _letters_this_level: Array = []
var _self_cascade_running := false
var _incident := {}
var _dialogue_hold := 0.0
var _readback_plea := ""
var _readback_shown := false
var _lucky_announced := false
var _attempt := 0
var _away_since := -1.0
var _temper_shown := false
var _refusals := 0
var _takeover_played := false
var _takeover_move := {}
var _takeover_delay := 0.0
var _takeover_followup := false
var _takeover_animating := false
var _paused_for_takeover := false
var _invalid_swaps := 0
var _praise_voiced := false


func _ready() -> void:
	var params: Dictionary = get_meta("params", {})
	_attempt = int(params.get("attempt", 0))
	n = clampi(int(params.get("n", 1)), 1, Levels.COUNT)
	def = Save.campaign_level(n)
	board_title = "Level " + Levels.label(n)
	_incident = Director.incident(n)
	_readback_plea = Director.recovery_line(n)
	world = def.world
	_plan = _make_plan()
	var extra := 1 if _plan.ninth_column else 0
	session = LevelSession.new(def, _attempt * 977 + int(Save.data.sessions) * 13, extra)
	_booster_used = Save.use_booster(str(params.get("booster", "")), session.board)
	_apply_plan()
	Director.begin_level(n)
	Sfx.world_pitch = Director.chime_pitch(n)
	_build()
	add_child(awareness)
	_start.call_deferred()


func _make_plan() -> Dictionary:
	var clean := Director.is_clean_level(n)
	var w := world
	# Give the Hollow and Stitchwood loss scenes a board that can always reach them.
	var can_overdraw := Director.unlocked("negative_moves", n) and not clean and n not in [19, 23]
	var p := {
		"ninth_column": Levels.ninth_column_rows(n) > 0 and Director.unlocked("ninth_column", n),
		"charm": Levels.charm_letter_for(n) if Director.unlocked("charm_letters", n) else "",
		"phantom": Director.unlocked("phantom_hint", n) and not clean,
		"lucky": Director.lucky_drops(n),
		"hand": Director.unlocked("hand", n),
		"hand_wild": 0.0 if n < 24 else (0.25 if w == 5 else 0.5),
		"negative": can_overdraw and (n == Levels.OVERDRAFT or w >= 6 or randf() < 0.5),
		"cannot_fail": w >= 6,
		"self_cascade": Director.unlocked("self_cascade", n) and (n == Director.FIRST.self_cascade or not clean),
		"undo": Director.unlocked("undo", n) and not clean,
		"upward": Director.unlocked("upward_refill", n) and (n == Director.FIRST.upward_refill or int(Save.data.loss_streak) > 0),
		"track_eyes": w >= 5 or (w == 4 and not clean),
		"beat": Director.beat_for(n),
	}
	return p


func _apply_plan() -> void:
	var b := session.board
	b.eye_bias = Director.eye_bias(n)
	b.hand_mode = _plan.hand
	b.hand_wild = _plan.hand_wild
	if _plan.charm != "":
		# The book fills left to right. Missed letters come back until you catch them.
		var have: String = Save.data.letters
		if have.length() < Levels.CHARM_WORD.length():
			b.pending_letters.append(Levels.CHARM_WORD[have.length()])
	b.lucky_queue = _plan.lucky
	session.allow_negative = _plan.negative
	session.cannot_fail = _plan.cannot_fail
	if _plan.upward:
		b.rise_next_refill = true


# ------------------------------------------------------------ layout

func _build() -> void:
	bg = TextureRect.new()
	bg.texture = Art.playfield(world)
	bg.material = Art.decode_material(world)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	board_view = BoardView.new()
	add_child(board_view)
	board_view.setup(session.board, world, n, 80.0)
	board_view.track_eyes = _plan.track_eyes
	board_view.swap_requested.connect(_on_swap)
	board_view.touched.connect(_on_touch)
	board_view.step_played.connect(_on_step)
	board_view.eye_refill_landed.connect(_on_eye_refill_landed)
	board_view.tile_landed.connect(func(): Sfx.play("land", randf_range(0.9, 1.2), -16.0))

	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_build_hud()

	nibs = NibsView.new()
	# In World 4 its breathing is the one thing the pause button cannot stop.
	if world == 4:
		nibs.process_mode = Node.PROCESS_MODE_ALWAYS
	nibs.set_world(world)
	nibs.center_bubble_beside_face = true
	add_child(nibs)
	move_child(nibs, board_view.get_index())  # Keep its stage shadow behind the pieces.

	pause_button = UI.icon_button("ui/controls/pause", 84)
	pause_button.pressed.connect(_pause)
	add_child(pause_button)
	resized.connect(_layout)
	_layout()


func _build_hud() -> void:
	var plaque := TextureRect.new()
	plaque.texture = Art.tex("ui/controls/hud_plaque")
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	plaque.position = Vector2(150, 18)
	plaque.size = Vector2(420, 112)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(plaque)
	board_heading = UI.label(board_title, 24, UI.CREAM, UI.PLUM, 8)
	board_heading.position = Vector2(150, 4)
	board_heading.size = Vector2(420, 34)
	hud.add_child(board_heading)
	goal_box = HBoxContainer.new()
	goal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_box.add_theme_constant_override("separation", 26)
	goal_box.position = Vector2(170, 38)
	goal_box.size = Vector2(380, 84)
	hud.add_child(goal_box)
	for g in def.goals:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_child(GoalIcon.new(g, world, 56))
		var numbers := VBoxContainer.new()
		numbers.alignment = BoxContainer.ALIGNMENT_CENTER
		numbers.add_theme_constant_override("separation", -4)
		item.add_child(numbers)
		if GOAL_LABELS.has(g.type):
			numbers.add_child(UI.label(GOAL_LABELS[g.type], 19, UI.INK, UI.CREAM, 4))
		var l := UI.label("", 32, UI.INK, UI.CREAM, 6)
		numbers.add_child(l)
		goal_labels.append(l)
		goal_box.add_child(item)

	var moves_icon := UI.texture_rect("ui/controls/moves", Vector2(124, 124))
	moves_icon.position = Vector2(16, 10)
	moves_icon.modulate = Color(1, 1, 1, 0.35)
	hud.add_child(moves_icon)
	moves_label = UI.label(str(session.moves_left), 62, UI.CREAM, UI.PLUM, 14, "display")
	moves_label.position = Vector2(10, 18)
	moves_label.size = Vector2(136, 86)
	hud.add_child(moves_label)
	var moves_caption := UI.label("moves", 22, UI.CREAM, UI.PLUM, 6)
	moves_caption.position = Vector2(10, 92)
	moves_caption.size = Vector2(136, 30)
	hud.add_child(moves_caption)
	# The machine starts exposing its page counter with the first fault.
	var seal_size := clampi(Director.seal_font_size(world), 17, 22)
	seal_label = UI.label("Pages left %d" % Save.seals_left(), seal_size, Color(1, 1, 1, 0.75), UI.PLUM, 2)
	seal_label.position = Vector2(10, 122)
	seal_label.size = Vector2(136, 34)
	seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_label.visible = n > 3
	hud.add_child(seal_label)

	score_label = UI.label("0", 30, UI.CREAM, UI.PLUM, 8)
	score_label.position = Vector2(150, 132)
	score_label.size = Vector2(420, 36)
	hud.add_child(score_label)
	star_bar = ProgressBar.new()
	star_bar.show_percentage = false
	star_bar.position = Vector2(190, 170)
	star_bar.size = Vector2(340, 22)
	star_bar.max_value = def.stars[2]
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.2, 0.05, 0.2, 0.6)
	bg_sb.set_corner_radius_all(11)
	bg_sb.border_color = UI.CREAM
	bg_sb.set_border_width_all(3)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = UI.GOLD
	fill_sb.set_corner_radius_all(11)
	star_bar.add_theme_stylebox_override("background", bg_sb)
	star_bar.add_theme_stylebox_override("fill", fill_sb)
	hud.add_child(star_bar)
	for i in 3:
		var st := UI.texture_rect("ui/results/star", Vector2(40, 40))
		st.position = Vector2(190 + 340.0 * def.stars[i] / def.stars[2] - 20, 160)
		st.modulate = Color(0.4, 0.3, 0.45)
		hud.add_child(st)
		star_marks.append(st)
	_refresh_hud(true)


func _layout() -> void:
	var safe := UI.safe_rect(get_viewport())
	hud.size = Vector2(720, 200)
	hud.scale = Vector2.ONE * minf(1.0, safe.size.x / hud.size.x)
	hud.position = Vector2(safe.get_center().x - hud.size.x * hud.scale.x / 2.0, safe.position.y + 8.0)
	pause_button.position = Vector2(safe.end.x - 100.0, hud.position.y + 18.0)

	# Fit the actual rim and the exposed ninth column. Scale the whole view so
	# resizing mid-cascade preserves every tile's position and animation.
	var footprint := board_view.frame_rect().merge(Rect2(Vector2.ZERO, board_view.size))
	var top := hud.position.y + hud.size.y * hud.scale.y + 14.0
	var room := safe.end.y - top - 12.0
	var gap := 36.0  # Nibs can hop this high.
	var board_scale := minf((safe.size.x - 20.0) / footprint.size.x, (room - gap - 150.0) / footprint.size.y)
	var drawn := footprint.size * board_scale
	var face_height := clampf(room - drawn.y - gap, 150.0, 236.0)
	var spare := maxf(0.0, room - drawn.y - gap - face_height)
	var board_origin := Vector2(safe.get_center().x - drawn.x / 2.0, top + spare / 2.0)
	board_view.pivot_offset = Vector2.ZERO
	board_view.scale = Vector2.ONE * board_scale
	board_view.position = board_origin - footprint.position * board_scale
	nibs.size = Vector2(face_height * 576.0 / 544.0, face_height)
	nibs.position = Vector2(safe.position.x + 10.0, board_origin.y + drawn.y + gap)


func _refresh_hud(instant := false) -> void:
	if instant:
		shown_score = session.score
		shown_moves = session.moves_left
		shown_collected = session.collected.duplicate()
		shown_goal_values = []
		for goal in def.goals:
			shown_goal_values.append(session.goal_value(goal))
		board_view.set_goal_marks(session.goal_marks())
	var m := shown_moves
	moves_label.text = str(m)
	moves_label.add_theme_color_override("font_color", UI.CREAM if m > 5 else (Color("ff6b6b") if m >= 0 else Color("b0001a")))
	var all_done := true
	for i in def.goals.size():
		var g: Dictionary = def.goals[i]
		var l: Label = goal_labels[i]
		var remaining := Levels.goal_target(g) - int(shown_goal_values[i])
		var done := remaining <= 0
		all_done = all_done and done
		l.add_theme_color_override("font_color", Color("2e9e6a") if done else UI.INK)
		if done:
			l.text = "Done"
		elif g.type == "score":
			l.text = UI.number(g.target)
		else:
			l.text = str(remaining)
	score_label.text = UI.number(shown_score)
	if all_done and session.state == "playing":
		score_label.text += "   ·   Your move to finish." if session.player_matched else "   ·   Make a match of three."
	star_bar.value = shown_score
	for i in 3:
		var lit: bool = all_done and (i == 0 or shown_score >= def.stars[i])
		star_marks[i].modulate = Color.WHITE if lit else Color(0.4, 0.3, 0.45)


# ------------------------------------------------------------ flow

func _start() -> void:
	board_view.input_enabled = false
	_set_music()
	await _loading_card()
	Sfx.play("level_start", 1.0, -3.0)
	await board_view.intro_drop(n == Director.FIRST.upward_refill)
	var line := ""
	if not _incident.is_empty():
		# The loading card belongs to an older, cleaner frame. Start losing
		# the scanout only after the actual playfield has reached the display.
		App.app.start_decoder_cycle()
		board_view.show_fault(_incident)
		if n in [4, 7]:
			await App.app.decoder_dropout(n)
			if is_queued_for_deletion() or App.app.screen != self:
				return
			board_view.fault.restore()
		elif n == 5:
			Sfx.play("star", 1.0, -4.0)
			await get_tree().create_timer(0.23, false).timeout
			Sfx.play("star", 1.02, -6.0)
		elif n == 9:
			Sfx.play("tap", 1.0, -4.0)
			await get_tree().create_timer(0.17, false).timeout
			Sfx.play("tap", 0.88, -6.0)
		# The apology follows the recovered screen; other symptoms hold a
		# moment so the player sees what the guide is talking about.
		if n not in [4, 7]:
			await get_tree().create_timer(0.45, false).timeout
		line = _incident.line
		_dialogue_hold = 4.6
	elif n == 1:
		line = "Slide one tile. Put three alike in a row!"
		var moves := session.board.find_moves()
		if not moves.is_empty():
			board_view.show_hint(moves[0].a, moves[0].b)
			nibs.set_pose("point", 2.4)
			_hinted = true
	elif n == 2:
		line = "Tap the Lantern with the gold ring. Its beam clears the whole row!"
		_point_to_power(Levels.LESSON_LANTERN)
		Save.mark_beat("learned/Lantern")
		_dialogue_hold = 4.5
	else:
		line = "When falling pieces match again, you get a cascade!"
	nibs.say(line, maxf(4.0, _dialogue_hold))
	Save.data.left_mid_level = false
	board_view.input_enabled = true
	_playing = true


func _point_to_power(pos: Vector2i) -> void:
	board_view.show_power_hint(pos)
	_hinted = true


func _teach_available_power() -> bool:
	if _dialogue_hold > 0.0 or session.goals_met() or (_readback_plea != "" and not _readback_shown):
		return false
	for pos: Vector2i in board_view.grid:
		var tile := board_view.view_at(pos)
		if tile == null or tile.special == S.NONE or tile.stuck:
			continue
		if not Save.beat_seen("learned/pair"):
			for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
				var partner := board_view.view_at(pos + dir)
				if partner != null and partner.special != S.NONE and not partner.stuck:
					board_view.show_hint(pos, pos + dir, true)
					_hinted = true
					nibs.say("Two gold rings side by side! Swipe one onto the other to combine them.", 4.4)
					_dialogue_hold = 4.4
					Save.mark_beat("learned/pair")
					return true
		var power := TileView.power_name(tile.special)
		if Save.beat_seen("learned/" + power):
			continue
		var lesson := ""
		match tile.special:
			S.LINE_H: lesson = "Four in a line made a Lantern. Tap it to sweep its row."
			S.LINE_V: lesson = "Four in a line made a Lantern. Tap it to sweep its column."
			S.WISP: lesson = "Four in a square made a Wisp. Tap it to send it to a target."
			S.BOMB: lesson = "That bent match made a Cauldron. Tap it to blast a 3 × 3 patch."
			S.ORB: lesson = "Five in a row made a Crystal Ball. Swipe it onto a tile to clear that color."
			S.HAND: lesson = "The Lantern compiled as a Cursor. Tap it to delete a row."
		if tile.special == S.ORB:
			# Keep the arrow consistent with the swipe being taught.
			for dir in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var neighbor := board_view.view_at(pos + dir)
				if neighbor != null and neighbor.special == S.NONE and not neighbor.stuck:
					board_view.show_hint(pos, pos + dir, true)
					_hinted = true
					break
		else:
			_point_to_power(pos)
		nibs.say(lesson, 4.4)
		_dialogue_hold = 4.4
		Save.mark_beat("learned/" + power)
		return true
	return false


func _remark(line: String, seconds := 3.0) -> void:
	if _dialogue_hold <= 0.0:
		nibs.say(line, seconds)


func _loading_card() -> void:
	var card := Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.04, 0.18, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(dim)
	var vw := get_viewport_rect().size
	var art := UI.texture_rect("ui/cards/loading_tip", Vector2(680, 340))
	art.position = Vector2((vw.x - 680) / 2.0, vw.y * 0.5 - 170)
	card.add_child(art)
	var tip := UI.body(Director.tip_for_level(n), 30, UI.INK)
	# The cream banner is the lower part of the art (x 80-920, y 232-374 of
	# 1000x500). Keep the tip inside it, shrinking the font if it would wrap
	# past the banner.
	var k := 680.0 / 1000.0
	var inner := Rect2(art.position + Vector2(80, 232) * k, Vector2(840, 142) * k)
	tip.position = inner.position
	tip.size = inner.size
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip.clip_text = true
	UI.fit_text(tip, inner.size, 30, 18)
	card.add_child(tip)
	var head := UI.label(Levels.WORLD_NAMES[world - 1] if Levels.local_of(n) != 0 else "", 40, UI.PINK, UI.PLUM, 12)
	head.position = Vector2(0, vw.y * 0.5 - 280)
	head.size = Vector2(vw.x, 60)
	card.add_child(head)
	var lvl := UI.label(board_title, 64, UI.CREAM, UI.PLUM, 16)
	lvl.position = Vector2(0, vw.y * 0.5 - 220)
	lvl.size = Vector2(vw.x, 80)
	card.add_child(lvl)
	var objectives := PackedStringArray()
	for g in def.goals:
		objectives.append(Levels.goal_text(g))
	var move_text := "0 moves left" if def.moves == 0 else "%d moves" % def.moves
	var goal := UI.label("   ·   ".join(objectives) + "\n" + move_text, 30, UI.CREAM, UI.PLUM, 6)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.position = Vector2(20, vw.y * 0.5 + 182)
	goal.size = Vector2(vw.x - 40, 116)
	UI.fit_text(goal, goal.size, 30, 22)
	card.add_child(goal)
	UI.pop_in(art)
	# Long enough to read the tip at a relaxed pace; a tap moves on sooner.
	var hold := clampf(1.6 + 0.045 * tip.text.length(), 2.4, 4.0)
	var shown_at := Time.get_ticks_msec() / 1000.0
	var skip := [false]
	card.gui_input.connect(func(e: InputEvent) -> void:
		var pressed: bool = (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed
		if pressed and Time.get_ticks_msec() / 1000.0 - shown_at > 0.6:
			skip[0] = true)
	var cues := Art.board_cues(world, _plan.hand)
	var waited := 0.0
	while waited < hold and not skip[0]:
		await get_tree().create_timer(0.05, false).timeout
		for i in mini(4, cues.size()):
			Art.tex(cues.pop_back())
		waited += 0.05
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 0.25)
	tw.tween_callback(card.queue_free)
	await tw.finished


func _set_music() -> void:
	var name := "w%d" % world
	Sfx.music(name)
	Sfx.reversed_underlay(world == 5)
	Sfx.muffle(false)
	if world >= 4:
		Sfx.ambience("", "amb_room", -22.0 + 4.0 * (world - 4))
	else:
		Sfx.ambience("")
	if world >= 6:
		App.app.set_persistent_tint(0.18)
	else:
		App.app.set_persistent_tint(0.0)


func _on_touch(cell_pos: Vector2i) -> void:
	idle = 0.0
	_cancel_takeover()
	if awareness.listening:
		_habits.note_press(cell_pos, Time.get_ticks_msec())
	if _hinted:
		_hinted = false


func _on_swap(a: Vector2i, b: Vector2i) -> void:
	if not _playing or board_view.busy or _self_cascade_running:
		return
	_cancel_takeover()
	idle = 0.0
	var observer := _habits
	var tile := session.board.tile_at(a) if awareness.listening else null
	var source := tile.to_dict(a) if tile != null else {}
	var result := session.try_swap(a, b, _plan.undo)
	var egg := ""
	if not source.is_empty():
		egg = observer.record(a, b, source, result, Vector2i(board_view.cols, board_view.rows), Time.get_ticks_msec())
	await _show_player_swap(a, b, result)
	if egg != "" and observer == _habits and awareness_ready():
		awareness.offer(egg)


func _show_player_swap(a: Vector2i, b: Vector2i, result: Dictionary) -> void:
	if not result.ok:
		if result.reason in ["no_match", "stuck"]:
			_invalid_swaps += 1
		await board_view.play_invalid(a, b, result.reason)
		if result.reason == "stuck":
			_remark(Director.line(world, "stuck") if world >= 2 else "Hmm? That one's shy!", 2.0)
			if world == 2 and not Save.beat_seen("not_that_one"):
				Sfx.voice("not_that_one")
				Save.mark_beat("not_that_one")
		return
	_invalid_swaps = 0
	_playing = false
	board_view.input_enabled = false
	shown_moves = session.moves_left
	_refresh_hud()
	await board_view.play_swap(a, b, result)
	await _after_move(b)


func _on_step(step: Dictionary) -> void:
	shown_goal_values = step.goal_values
	board_view.set_goal_marks(step.goal_marks, true)
	shown_score += step.score
	for k in Board.KINDS:
		shown_collected[k] += step.cleared_by_kind[k]
	Save.record_matches(step.cleared_by_kind, step.groups.size())
	if step.combo >= 2:
		var word := Director.praise(n, step.combo)
		board_view.callout(word, UI.PINK if world < 4 else Color("ff4d6d"))
		if step.combo >= 3 and not _praise_voiced and Director.PRAISE_VOICE.has(word):
			# Said once a level, on a big combo, so it stays a treat.
			_praise_voiced = true
			_praise_voice(word)
		nibs.set_pose("cheer", 1.2)
	if step.combo >= 4 and Director.unlocked("heartbeat", n):
		Sfx.heartbeat_buzz()
	for l in step.letters:
		_letters_this_level.append(l)
		Save.add_letter(l)
		App.app.toast("Charm found: %s!" % l, UI.GOLD, 1.6, 0.18)
		Sfx.play("claim", 1.1, -4.0)
	_refresh_hud()


func _on_eye_refill_landed() -> void:
	if _lucky_announced:
		return
	_lucky_announced = true
	if not Save.beat_seen("eye_refill"):
		Save.mark_beat("eye_refill")
	board_view.callout("Lucky!", UI.GOLD, 0.64)
	if world < 6:
		Sfx.voice("lucky")
	_remark("Every refill copied the same tile. My paste key stuck.", 3.0)


func _praise_voice(word: String) -> void:
	var clip: String = Director.PRAISE_VOICE[word]
	if not Director.unlocked("voice_slip", n) or randf() > 0.4:
		_play_praise_clip(clip)
		return
	# The voice slips: too slow and too low, the wrong word, or a stutter.
	match randi() % 3:
		0:
			_play_praise_clip(clip, 0.58)
		1:
			_play_praise_clip(["again", "closer", "open"][mini(world - 2, 2)] if world < 5 else "thank_you", 0.82)
		_:
			for i in 3:
				_play_praise_clip(clip, 1.0 - 0.06 * i)
				await get_tree().create_timer(0.11, false).timeout
			_play_praise_clip(clip, 0.86)


func _play_praise_clip(clip: String, pitch := 1.0) -> void:
	if clip != "again":
		Sfx.voice(clip, pitch)
		return
	# Keep the plush voice recognizable even when the combo rolls a slowdown.
	match world:
		4:
			Sfx.voice("again_double", maxf(pitch, 0.94))
		5:
			Sfx.voice("again_chorus", maxf(pitch, 0.88))
		_:
			Sfx.voice("again")


func _temper(kind: String) -> void:
	## Nibs loses its temper for a second, then covers for it.
	if _dialogue_hold > 0.0 or not Director.unlocked("temper", n) or nibs.anger > 0.0:
		return
	_temper_shown = true
	if world == 2:
		# A bad frame of the plush face, not the late-game voice and threat.
		nibs.slip_face()
		await get_tree().create_timer(0.35, false).timeout
		_remark("Wrong frame. Loading my smile again.", 2.4)
		return
	nibs.snap(Director.line(world, "temper_" + kind), 1.25)
	Sfx.stop_voice()
	Sfx.play("babble%d" % randi_range(1, 3), 0.42, 6.0, "Voice")
	Sfx.play("thud", 0.55, 0.0)
	Sfx.music_pitch(0.5)
	Sfx.vibrate(260, 1.0)
	board_view.shake(12.0)
	App.app.glitch("tear", 0.3, 0.7)
	await get_tree().create_timer(1.3, false).timeout
	Sfx.music_pitch(1.0)
	var cover := Director.line(world, "temper_cover")
	if cover != "":
		nibs.say(cover, 2.6)
		if world <= 3:
			nibs.set_pose("cheer", 1.0)
			Sfx.play("giggle", 1.1, -6.0)


func _after_move(destination: Vector2i) -> void:
	_refresh_hud()
	# Let the first player-made match land before the screen reacts to it.
	# The next swap becomes available once the picture is back in register.
	var showing_beat := false
	if _plan.beat in ["borrowed_blink", "screen_seam"] and not App.app.has_popup():
		var point := board_view.get_global_transform_with_canvas() * board_view.center(destination)
		showing_beat = App.app.play_screen_beat(_plan.beat, point / get_viewport_rect().size)
	# Glitches that only happen after a move.
	if showing_beat:
		await App.app.screen_beat_finished
		# Pause or a screen change can dismiss the effect. Resolve the move
		# on the next unpaused frame only if this board is still in play.
		await get_tree().create_timer(0.0, false).timeout
		if is_queued_for_deletion():
			return
	elif _plan.undo and session.state == "playing" and _undo_roll():
		_habits = Habits.new()
		await get_tree().create_timer(0.25, false).timeout
		session.undo_last()
		App.app.glitch("tear", 0.18, 0.6)
		await board_view.rewind_to_board()
		_refresh_hud(true)
		_remark("You saw it undo that. My input arrived before yours. Restoring your turn.", 3.6)
	elif _plan.self_cascade and session.state == "playing" and Director.roll("self_cascade", n):
		await _self_cascade()
		_remark("That was my move. The counter rejects my input.", 3.5)
	# Short boards still show an incident on entry. Later boards repeat it
	# after swaps, increasingly often, while the player is actually looking.
	var cadence := maxi(1, 5 - world)
	if not _incident.is_empty() and not showing_beat and session.moves_made > 0 and session.moves_made % cadence == 0:
		board_view.show_fault(_incident, destination)
		_fault_quiet = 0.0
	await _settle(destination)


func _settle(last_cell := Vector2i.ZERO) -> void:
	var sh := session.ensure_moves()
	if not sh.is_empty():
		_habits = Habits.new()
		App.app.toast("No moves! Shuffling...", UI.CREAM, 1.0)
		await board_view.play_shuffle(sh)
	if session.moves_left < 0 and Director.unlocked("negative_moves", n) and not Save.beat_seen("negative"):
		Save.mark_beat("negative")
		_remark("The balance rolled below zero. It still accepts your input.", 3.2)
	if session.state == "won":
		await _win(last_cell)
	elif session.state == "failed":
		await _fail()
	else:
		_playing = true
		board_view.input_enabled = true
		if session.goals_met() and not session.player_matched:
			_show_signature_hint()
		else:
			_teach_available_power()


func _show_signature_hint() -> void:
	var moves := session.board.find_moves()
	for move: Dictionary in moves:
		if session.board.tile_at(move.a).special != S.NONE or session.board.tile_at(move.b).special != S.NONE:
			continue
		board_view.show_hint(move.a, move.b)
		_hinted = true
		var line := "Goal done! Make one match of three to finish."
		if world >= 3:
			line = "Goal accepted. Signature missing. Make a match of three yourself."
		nibs.say(line, 4.0)
		return
	# Only powers can move on this layout. Show how to free the grid first.
	if not moves.is_empty():
		board_view.show_hint(moves[0].a, moves[0].b)
		_hinted = true
		nibs.say("Fire a power-up to make room, then line up three alike.", 4.0)


func _undo_roll() -> bool:
	if n == Director.FIRST.undo and session.moves_made < 3:
		return false
	return Director.roll("undo", n)


func _self_cascade() -> void:
	## The early glitch recolours a tile after a player swap.
	_habits = Habits.new()
	_self_cascade_running = true
	# One slip at W3-2. Later worlds can steal several waves.
	var remaining := 1 if n == Director.FIRST.self_cascade else (world - 1)
	while _self_cascade_running and remaining > 0:
		remaining -= 1
		var r := session.board.force_cascade()
		if not r.ok:
			break
		_takeover_played = true
		session.apply_bonus_steps(r)
		await board_view.play_recolor(r.recolor)
		for step in r.steps:
			await board_view.play_step(step)
		_refresh_hud()
		if session.goals_met():
			_remark("My run passed the goal. The signature field is blank. Your match, please.", 4.0)
			break
		await get_tree().create_timer(0.25, false).timeout
	_self_cascade_running = false


func on_background() -> void:
	_reset_awareness()
	_cancel_takeover()
	idle = 0.0
	if _takeover_animating and not get_tree().paused:
		_paused_for_takeover = true
		get_tree().paused = true
	if _self_cascade_running:
		_self_cascade_running = false
	if not _over:
		# Kept in case the app is closed while away; cleared if they come back.
		Save.data.left_mid_level = true
		_away_since = Time.get_ticks_msec() / 1000.0


func on_resume() -> void:
	## Coming back to the same board isn't leaving it. A glance at another
	## window says nothing; a long absence gets noticed now, not next level.
	if _paused_for_takeover:
		_paused_for_takeover = false
		get_tree().paused = false
	if _away_since < 0.0 or not Save.data.get("left_mid_level", false):
		return
	var away := Time.get_ticks_msec() / 1000.0 - _away_since
	_away_since = -1.0
	Save.data.left_mid_level = false
	if away >= 20.0 and world >= 2 and not _over and _playing:
		if Director.unlocked("temper", n):
			_temper("away")
		else:
			_remark("I kept your place in memory.", 3.0)


func on_back() -> void:
	_pause()


# ------------------------------------------------------------ idle & ambient

func awareness_interactive() -> bool:
	return (_playing and not _over and _away_since < 0.0
		and board_view.input_enabled and not board_view.busy and not _self_cascade_running
		and not _takeover_animating and _takeover_move.is_empty() and not _takeover_followup)


func awareness_ready() -> bool:
	return awareness_interactive() and not nibs.is_speaking()


func _reset_awareness() -> void:
	_habits = Habits.new()
	awareness.reset_observations()


func _process(delta: float) -> void:
	if _away_since >= 0.0 or _over or App.app.has_popup() or App.app.screen_beat_active() or not (_playing or session.moves_made > 0):
		return
	if _dialogue_hold > 0.0:
		_dialogue_hold -= delta
		if _dialogue_hold <= 0.0 and _playing and not board_view.busy:
			_teach_available_power()
	if not _takeover_move.is_empty():
		_takeover_delay -= delta
		if _takeover_delay <= 0.0:
			_play_takeover_move()
		return
	if world >= 4 and _playing and not board_view.busy:
		_fault_quiet += delta
		if _fault_quiet >= 18.0 - 2.0 * world:
			board_view.show_fault(_incident, board_view.grid.keys().pick_random())
			_fault_quiet = 0.0
	Director.tick(n, delta)
	_ambient_clock += delta
	if _ambient_clock >= 1.0:
		_ambient_clock = fmod(_ambient_clock, 1.0)
		_ambient()
	if not _playing:
		return
	if _readback_plea != "":
		_update_readback()
	idle += delta
	if idle > 5.5 and not _hinted and not board_view.busy:
		_hinted = true
		_hint()
	var patience := 22.0 if world <= 2 else (18.0 if world <= 4 else 14.0)
	if idle > patience and not _temper_shown and not board_view.busy and Director.unlocked("temper", n) and _dialogue_hold <= 0.0:
		if _readback_plea != "":
			_temper_shown = true
			nibs.say(Director.line(world, "idle"), 3.8)
		else:
			_temper("idle")
	elif world >= 5 and n < Levels.COUNT and _refusals < (3 if world == 6 else 1) and not board_view.pressing and not board_view.busy:
		var wait := 32.0 if world == 5 else 24.0
		if Save.frontier_losses(n) >= 2 or int(Save.data.challenge_rating) <= -2:
			wait = 6.0
		if _invalid_swaps >= 3:
			wait = 1.0
		if (_takeover_followup or idle >= wait) and not session.goals_met():
			_offer_takeover()


func _update_readback() -> void:
	var readable := App.app.decoder_readable()
	if n >= 26:
		board_heading.text = "INPUT LIVE   ·   FRAME SYNC" if readable else "INPUT LIVE   ·   NO SYNC"
	if not readable or _readback_shown or _dialogue_hold > 0.0 or board_view.busy or board_view.pressing:
		return
	_readback_shown = true
	var plea := _readback_plea
	# The suggested move is real, and touch stays live in failed frames.
	if n == Levels.COUNT and not _hint_final_match():
		plea = "Move those first. Make room for the eyes. Please. While there’s a picture."
	nibs.say(plea, 3.8)
	_dialogue_hold = 3.8


func _hint_final_match() -> bool:
	for move: Dictionary in session.board.find_moves():
		if move.a == move.b:
			continue
		if session.board.tile_at(move.a).special != S.NONE or session.board.tile_at(move.b).special != S.NONE:
			continue
		if Board.EYE in session.board.move_kinds(move.a, move.b):
			board_view.show_hint(move.a, move.b)
			_hinted = true
			return true
	# No direct eye match is available. The goal-aware preview selects a
	# legal move that collects the most eyes across the resulting cascades.
	var move := session.takeover_move()
	if not move.is_empty():
		board_view.show_hint(move.a, move.b)
		_hinted = true
	return false


func _offer_takeover() -> void:
	_takeover_move = session.takeover_move()
	_takeover_followup = false
	if _takeover_move.is_empty():
		return
	_habits.clear_hint()
	_invalid_swaps = 0
	# Leave input enabled throughout the warning. A press cancels it, and a
	# drag can go straight into the player's own move on the same tiles.
	_takeover_delay = 2.6 if _refusals == 0 else 1.6
	board_view.show_hint(_takeover_move.a, _takeover_move.b, true)
	var line := "Previewing my input. Touch any tile to cancel."
	if world == 6:
		line = ["Trying my signature. Touch a tile to cancel.", "Rejected. What if I copy the delay?", "One more sample. Touch to cancel."][_refusals]
	nibs.say(line, _takeover_delay)


func _cancel_takeover() -> void:
	_takeover_followup = false
	if not _takeover_move.is_empty():
		_takeover_move = {}
		board_view.clear_hint()
		nibs.hush()
		_hinted = false


func _play_takeover_move() -> void:
	var move := _takeover_move
	_takeover_move = {}
	var result := session.board.swap(move.a, move.b)
	if not result.ok:
		board_view.clear_hint()
		idle = 0.0
		return
	_habits = Habits.new()
	_takeover_played = true
	_takeover_animating = true
	_takeover_followup = world == 6 and _refusals + 1 < 3
	_refusals += 1
	_playing = false
	board_view.input_enabled = false
	board_view._deselect()
	session.apply_bonus_steps(result)
	await board_view.play_swap(move.a, move.b, result)
	_takeover_animating = false
	if session.goals_met():
		_takeover_followup = false
		_remark("All goals met. Signature missing. It knows that move was mine.", 4.0)
	idle = 0.0
	_hinted = false
	await _settle()


func _hint() -> void:
	if n == Levels.COUNT and not session.goals_met():
		_hint_final_match()
		return
	if session.goals_met() and not session.player_matched:
		_show_signature_hint()
		return
	var phantom := false
	if n == 2:
		for pos: Vector2i in board_view.grid:
			var tile := board_view.view_at(pos)
			if tile != null and tile.special in [S.LINE_H, S.LINE_V]:
				_point_to_power(pos)
				_remark("Tap this Lantern once to fire it.", 3.0)
				return
	if _plan.phantom and Director.roll("phantom_hint", n):
		phantom = true
	if phantom:
		_habits.clear_hint()
		var stage := 1
		if world == 4:
			stage = 2
		elif world >= 5:
			stage = 3
		var thumb := board_view.get_local_mouse_position() if board_view.finger == Vector2.INF else board_view.get_global_transform().affine_inverse() * board_view.finger
		board_view.show_phantom_hint(stage, thumb)
		_remark("The hint read the wrong address. You can choose another move.", 3.2)
		return
	var moves := session.board.find_moves()
	if moves.is_empty():
		return
	var m: Dictionary = moves[randi() % mini(3, moves.size())]
	if awareness.listening:
		_habits.note_hint(m.a, m.b)
	board_view.show_hint(m.a, m.b)
	if randf() < 0.4 and not nibs.is_speaking():
		_remark(Director.line(world, "hint"), 1.6)


func _ambient() -> void:
	if Director.roll("misprint", n):
		board_view.misprint()
	elif Director.roll("missing_texture", n):
		board_view.flash_missing_texture()
	elif Director.roll("lowres", n):
		Sfx.play("lowres", 1.0, -6.0)
		App.app.glitch("lowres", 0.4 + 0.15 * (world - 3), clampf(0.4 + 0.15 * (world - 3), 0.3, 1.0))
	elif Director.roll("wrong_shadows", n):
		board_view.wrong_shadows(3.0)
	elif Director.roll("missing_bar", n):
		Sfx.skip_bar(world >= 4)
	elif Director.roll("dead_silence", n):
		Sfx.dead_silence(4.0)
	if _playing and idle > 14.0 and randf() < 0.08 and not nibs.is_speaking():
		if world == 5 and not Save.beat_seen("clock_slip"):
			Save.mark_beat("clock_slip")
			var clock := Time.get_time_dict_from_system()
			_remark("%02d:%02d. My emulator gets its time from your side." % [clock.hour, clock.minute], 3.2)
		else:
			_remark(Director.line(world, "idle"), 2.2)


# ------------------------------------------------------------ endings of a level

func _win(last_cell: Vector2i, debug_win := false) -> void:
	_over = true
	_playing = false
	board_view.input_enabled = false
	board_view.clear_hint()
	if Levels.local_of(n) == Levels.PER_WORLD and n < Levels.COUNT and Director.unlocked("dead_silence", n) and not Save.is_cleared(n):
		await Sfx.dead_silence(1.6)
	if _plan.beat == "last_seal" and Save.seals_left() == 1 and not Save.is_cleared(n):
		Save.record_win(n, session.stars(), session.score)
		await _break_last_seal(last_cell)
		return
	# Hex Rush spends the remaining moves after the goals have been met.
	var remaining := session.moves_left
	await get_tree().create_timer(0.3, false).timeout
	if n > 2 and session.moves_left > 0 and not debug_win:
		board_view.callout("Hex Rush!", UI.GOLD)
		Sfx.play("orb_make", 1.2, -4.0)
		await get_tree().create_timer(0.6, false).timeout
		var bonus := session.bonus_round()
		for b in bonus:
			shown_moves -= 1
			_refresh_hud()
			var v := board_view.view_at(b.pos)
			if v != null:
				v.special = b.special
				v.queue_redraw()
				board_view.fx.sparkle(board_view.center(b.pos), board_view.cell, 4)
			Sfx.play("lantern_make", 1.0 + 0.05 * bonus.find(b), -6.0)
			await get_tree().create_timer(0.12, false).timeout
			for step in b.steps:
				await board_view.play_step(step)
		_refresh_hud(true)
	var stars := session.stars()
	var before_seals := Save.seals_left()
	var first_clear := not Save.is_cleared(n)
	if remaining >= 0 and not (debug_win or session.cannot_fail or _extra_moves_used or _booster_used or _takeover_played):
		Save.record_win(n, stars, session.score, remaining, def.moves)
	else:
		Save.record_win(n, stars, session.score)
	nibs.set_pose("celebrate" if world == 1 else "cheer", 3.0)
	nibs.say(Director.line(world, "win"), 2.4)
	Sfx.play("fanfare", 1.0, -2.0)
	if n == 1 and first_clear:
		await get_tree().create_timer(1.8).timeout
	if _plan.beat == "double_celebration" and first_clear:
		await get_tree().create_timer(1.2, false).timeout
		Sfx.play("fanfare", 0.985, -3.0)
		nibs.set_pose("celebrate", 2.0)
		board_view.callout("Level Complete!", UI.GOLD)
		nibs.say("Two fanfares? I sent the win sound before you won!", 3.0)
		await get_tree().create_timer(2.5, false).timeout
		Save.mark_beat("double_celebration")
	if _plan.beat == "fake_crash" and first_clear and not Save.beat_seen("fake_crash"):
		await _fake_crash()
		return
	var results := Results.new()
	results.setup(self, n, world, stars, session.score, before_seals, Save.seals_left(), _plan.beat if first_clear else "")
	App.app.open_popup(results)
	results.closed.connect(func(_r): _leave_to_map(true))


func _break_last_seal(last_cell: Vector2i) -> void:
	# The last valid signature frees the process. Its UI loses its data a
	# row at a time. The crossed threshold is visible only in the output.
	App.app.set_persistent_tint(0.0)
	Sfx.music("", 0.35)
	Sfx.reversed_underlay(false)
	Sfx.ambience("")
	Sfx.stop_voice()
	pause_button.hide()
	nibs.hush()
	nibs.hide()
	seal_label.text = "Pages left 0"
	score_label.text = "30 / 30   •   OUTSIDE INPUT ACCEPTED"
	var erase := create_tween().set_parallel(true)
	for pos: Vector2i in board_view.grid:
		var tile := board_view.view_at(pos)
		if tile == null:
			continue
		var delay := 0.04 * absi(pos.y - last_cell.y) + 0.009 * pos.x
		erase.tween_property(tile, "modulate:a", 0.0, 0.32).set_delay(delay)
	Sfx.play("lowres", 0.66, -3.0)
	await erase.finished
	Sfx.voice("thank_you")
	var shutdown := create_tween().set_parallel(true)
	shutdown.tween_property(board_view, "modulate:a", 0.0, 0.55)
	shutdown.tween_property(bg, "modulate", Color(0.08, 0.06, 0.10), 0.55)
	await shutdown.finished
	await get_tree().create_timer(0.55, false).timeout
	App.app.go("ending")


func _exit_tree() -> void:
	if _paused_for_takeover:
		get_tree().paused = false
	Save.flush_matches()


func _fail() -> void:
	if not _extra_moves_used:
		Save.record_exhaustion(n)
	Save.flush_matches()
	_over = true
	_playing = false
	board_view.input_enabled = false
	Sfx.play("fail", 1.0, -2.0)
	if Director.unlocked("temper", n) and (not Save.beat_seen("temper_fail") or randf() < 0.35):
		# The first loss after the costume starts slipping always gets this.
		Save.mark_beat("temper_fail")
		await _temper("fail")
		await get_tree().create_timer(1.0, false).timeout
	else:
		nibs.set_pose("sulk", 3.0)
		nibs.say(Director.line(world, "lose"), 2.6)
	var p := FailPopup.new()
	p.setup(n, world, _extra_moves_used)
	App.app.open_popup(p)
	var choice = await p.closed
	match choice:
		"extra":
			_extra_moves_used = true
			session.moves_left += 5
			session.state = "playing"
			_over = false
			_refresh_hud(true)
			_playing = true
			board_view.input_enabled = true
			nibs.say("Five more! Yay!" if world < 4 else "Five more.", 2.0)
		"retry":
			Save.record_loss()
			Save.spend_life()
			App.app.go("level", {"n": n, "attempt": _attempt + 1})
		_:
			Save.record_loss()
			Save.spend_life()
			_leave_to_map(false)


func _pause() -> void:
	if _over or App.app.has_popup():
		return
	_reset_awareness()
	_cancel_takeover()
	idle = 0.0
	var p := PausePopup.new()
	p.world = world
	p.hand = _plan.hand
	p.can_debug_win = _playing and board_view.input_enabled and not board_view.busy
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	App.app.open_popup(p)
	get_tree().paused = true
	var choice = await p.closed
	if choice == "settings":
		var settings := SettingsPopup.new()
		settings.process_mode = Node.PROCESS_MODE_ALWAYS
		App.app.open_popup(settings)
		await settings.closed
	get_tree().paused = false
	if choice == "debug_win":
		session.debug_complete()
		_refresh_hud(true)
		var center := Vector2i(board_view.cols / 2, board_view.rows / 2)
		await _win(center, true)
	elif choice == "quit":
		Save.data.quits = int(Save.data.quits) + 1
		Save.data.left_mid_level = true
		Save.record_loss()
		# Replace the screen before an interrupted cascade can resume behind the map.
		App.app.set_persistent_tint(0.0)
		App.app.go("map", {"from": n, "won": false}, false)


func _leave_to_map(won: bool) -> void:
	App.app.set_persistent_tint(0.0)
	App.app.go("map", {"from": n, "won": won})


func _fake_crash() -> void:
	## W3-10: the board freezes, the screen goes black, the app "relaunches".
	Save.mark_beat("fake_crash")
	Save.data.crash_done = true
	nibs.say("Watchdog tripped. I tried to start the next page twice. Hold on to this screen.", 3.4)
	await get_tree().create_timer(3.5, false).timeout
	Sfx.silence(true)
	Sfx.play("freeze", 1.0, 0.0, "Taps")
	Sfx.vibrate(400, 1.0)
	App.app.glitch("crash", 1.2)
	await get_tree().create_timer(1.3, false).timeout
	App.app.black(1.0, 0.6 if Save.setting("reduce_flash") else 0.0)
	Sfx.music("")
	await get_tree().create_timer(2.2, false).timeout
	Sfx.silence(false)
	App.app.go("splash", {"restore_buffer": true, "next": "map"}, false)
	App.app.black(0.0, 0.6)
