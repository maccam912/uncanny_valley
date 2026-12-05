extends Control
## One level: HUD, board, Nibs, results. Runs this level's glitch schedule.

const S := Board.Special

var n := 1
var def: Dictionary
var world := 1
var session: LevelSession
var board_view: BoardView
var nibs: NibsView
var hud: Control
var moves_label: Label
var score_label: Label
var seal_label: Label
var goal_box: HBoxContainer
var goal_labels: Array = []
var star_bar: ProgressBar
var star_marks: Array = []
var bg: TextureRect
var shown_score := 0
var idle := 0.0
var _hinted := false
var _over := false
var _playing := false
var _ambient_clock := 0.0
var _plan := {}
var _phantom_count := 0
var _extra_moves_used := false
var _letters_this_level: Array = []
var _self_cascade_running := false
var _lucky_watch := 0
var _since_start := 0.0
var _attempt := 0


func _ready() -> void:
	var params: Dictionary = get_meta("params", {})
	n = int(params.get("n", 1))
	_attempt = int(params.get("attempt", 0))
	def = Levels.get_level(n)
	world = def.world
	_plan = _make_plan()
	var extra := 1 if _plan.ninth_column else 0
	session = LevelSession.new(def, _attempt * 977 + int(Save.data.sessions) * 13, extra)
	_apply_plan()
	Director.begin_level(n)
	Sfx.world_pitch = Director.chime_pitch(n)
	_build()
	_start.call_deferred()


func _make_plan() -> Dictionary:
	var clean := Director.is_clean_level(n)
	var w := world
	var p := {
		"ninth_column": Levels.ninth_column_rows(n) > 0 and Director.unlocked("ninth_column", n),
		"charm": Levels.charm_letter_for(n) if Director.unlocked("charm_letters", n) else "",
		"phantom": Director.unlocked("phantom_hint", n) and (n == 3 or not clean),
		"lucky": n == 7 or (Director.unlocked("lucky_streak", n) and not clean and randf() < 0.35),
		"hand": Director.unlocked("hand", n) and not (clean and w == 5),
		"hand_wild": 0.0 if n < 45 else (0.25 if w == 5 else 0.5),
		"negative": Director.unlocked("negative_moves", n) and not clean and (w >= 6 or randf() < 0.5 or n == 34),
		"cannot_fail": w >= 6 and Save.data.get("ending", "") != "out",
		"self_cascade": Director.unlocked("self_cascade", n) and not clean,
		"undo": Director.unlocked("undo", n) and not clean,
		"upward": Director.unlocked("upward_refill", n) and int(Save.data.loss_streak) > 0,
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
	if _plan.lucky:
		b.lucky_queue = 0  # armed after the first move so the streak is visible
	session.allow_negative = _plan.negative
	session.cannot_fail = _plan.cannot_fail
	if _plan.upward:
		b.upward_columns[randi_range(0, 7)] = true


# ------------------------------------------------------------ layout

func _build() -> void:
	bg = TextureRect.new()
	bg.texture = Art.world_map(world)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.48, 0.6) if world < 5 else Color(0.35, 0.28, 0.32)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var wash := ColorRect.new()
	wash.color = Color(0.25, 0.1, 0.3, 0.25)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	board_view = BoardView.new()
	add_child(board_view)
	var vw := get_viewport_rect().size
	var cols := 9 if _plan.ninth_column else 8
	var cell := minf(80.0, (vw.x - 40.0) / (cols + 0.55))
	board_view.setup(session.board, world, n, cell)
	board_view.track_eyes = _plan.track_eyes
	board_view.swap_requested.connect(_on_swap)
	board_view.touched.connect(_on_touch)
	board_view.step_played.connect(_on_step)
	board_view.tile_landed.connect(func(): Sfx.play("land", randf_range(0.9, 1.2), -16.0))

	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_build_hud()

	nibs = NibsView.new()
	nibs.set_world(world)
	nibs.size = Vector2(250, 236)
	add_child(nibs)
	if world == 5:
		nibs.rip_stage = clampi((def.local + 2) / 3, 1, 3)

	var pause := UI.icon_button("ui/controls/pause", 84)
	pause.position = Vector2(vw.x - 100, 26)
	pause.pressed.connect(_pause)
	add_child(pause)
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
	var title := UI.label("Level " + Levels.label(n), 24, UI.CREAM, UI.PLUM, 8)
	title.position = Vector2(150, 4)
	title.size = Vector2(420, 34)
	hud.add_child(title)
	goal_box = HBoxContainer.new()
	goal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_box.add_theme_constant_override("separation", 26)
	goal_box.position = Vector2(170, 38)
	goal_box.size = Vector2(380, 84)
	hud.add_child(goal_box)
	for g in def.goals:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(66, 66)
		icon.texture = Art.tex("ui/controls/score") if g.type == "score" else Art.tile(g.kind)
		item.add_child(icon)
		var l := UI.label("", 32, UI.INK, UI.CREAM, 6)
		item.add_child(l)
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
	# Rule 2: the seal count is honest from level 1. It just starts very small.
	seal_label = UI.label("Seals %d" % Save.seals_left(), Director.seal_font_size(world), Color(1, 1, 1, 0.75), UI.PLUM, 2)
	seal_label.position = Vector2(10, 122)
	seal_label.size = Vector2(136, 20)
	seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	var vw := get_viewport_rect().size
	var bsize := board_view.size
	var top := 214.0
	var bottom := vw.y - 250.0
	var y := top + maxf(0.0, (bottom - top - bsize.y) / 2.0)
	var x := (vw.x - 8 * board_view.cell) / 2.0
	if _plan.ninth_column:
		x = (vw.x - board_view.cols * board_view.cell) / 2.0 - board_view.cell * 0.15
	board_view.position = Vector2(x, y)
	board_view.pivot_offset = board_view.size / 2.0
	nibs.position = Vector2(6, vw.y - nibs.size.y - 8)
	hud.size = Vector2(vw.x, 220)


func _refresh_hud(instant := false) -> void:
	var m := session.moves_left
	moves_label.text = str(m)
	moves_label.add_theme_color_override("font_color", UI.CREAM if m > 5 else (Color("ff6b6b") if m >= 0 else Color("b0001a")))
	for i in def.goals.size():
		var g: Dictionary = def.goals[i]
		var l: Label = goal_labels[i]
		if session.goal_done(g):
			l.text = "Done"
			l.add_theme_color_override("font_color", Color("2e9e6a"))
		elif g.type == "score":
			l.text = UI.number(g.target)
		else:
			l.text = str(maxi(0, g.count - session.goal_value(g)))
	if instant:
		shown_score = session.score
	score_label.text = UI.number(shown_score)
	star_bar.value = shown_score
	for i in 3:
		var lit: bool = shown_score >= def.stars[i] and (i > 0 or session.goals_met())
		star_marks[i].modulate = Color.WHITE if lit else Color(0.4, 0.3, 0.45)


# ------------------------------------------------------------ flow

func _start() -> void:
	board_view.input_enabled = false
	_set_music()
	await _loading_card()
	Sfx.play("level_start", 1.0, -3.0)
	await board_view.intro_drop()
	board_view.input_enabled = true
	_playing = true
	var line := Director.line(world, "start")
	if n == 1 and not Save.beat_seen("intro"):
		line = "Hiya, friend! I'm Nibs! Swipe two cuties to make three in a row!"
		Save.mark_beat("intro")
	if Save.data.get("left_mid_level", false) and world >= 2:
		line = "Where did you go? I waited." if world < 4 else Director.fill("You left, {name}. I counted.")
		Save.data.left_mid_level = false
	if int(Save.data.get("nibs_sulk", 0)) > 0:
		line = "..." if world < 4 else Director.fill("You said no, {name}.")
		nibs.set_pose("sulk", 3.0)
		Save.data.nibs_sulk = 0
	nibs.say(line, 3.4)
	if _plan.beat == "the_hand":
		await get_tree().create_timer(3.6).timeout
		nibs.say("New special! Match four. Meet the Hand." if world < 6 else "Hand.", 3.0)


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
	var tip := UI.body(Director.tip(world) if Director.unlocked("loading_tips", n) or world == 1 else Director.tip(1), 30, UI.INK)
	tip.position = Vector2((vw.x - 520) / 2.0, vw.y * 0.5 - 60)
	tip.size = Vector2(520, 120)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(tip)
	var head := UI.label(Levels.WORLD_NAMES[world - 1] if Levels.local_of(n) != 0 else "", 40, UI.PINK, UI.PLUM, 12)
	head.position = Vector2(0, vw.y * 0.5 - 280)
	head.size = Vector2(vw.x, 60)
	card.add_child(head)
	var lvl := UI.label("Level " + Levels.label(n), 64, UI.CREAM, UI.PLUM, 16)
	lvl.position = Vector2(0, vw.y * 0.5 - 220)
	lvl.size = Vector2(vw.x, 80)
	card.add_child(lvl)
	var goal_text := ""
	for g in def.goals:
		goal_text += ("Score %s" % UI.number(g.target)) if g.type == "score" else ("Collect %d %ss" % [g.count, Board.KIND_NAMES[g.kind]])
		goal_text += "   "
	var goal := UI.label(goal_text.strip_edges() + " in %d moves" % def.moves, 30, UI.CREAM, UI.PLUM, 8)
	goal.position = Vector2(0, vw.y * 0.5 + 190)
	goal.size = Vector2(vw.x, 50)
	card.add_child(goal)
	UI.pop_in(art)
	await get_tree().create_timer(1.5 if n > 3 else 1.1).timeout
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 0.25)
	tw.tween_callback(card.queue_free)
	await tw.finished


func _set_music() -> void:
	var name := "w%d" % world
	if _plan.beat in ["fake_crash", "true_name", "door_opens"]:
		name = "w%d" % world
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
	if Levels.local_of(n) == 10 and world >= 3 and not Save.beat_seen("silence_%d" % n):
		# Silence before every scripted beat, so players learn to dread it.
		Sfx.dead_silence(6.0)


func _on_touch() -> void:
	idle = 0.0
	if _hinted:
		_hinted = false
	if world >= 5 and randf() < 0.08 and _playing:
		# Something on the other side of the glass knocks back.
		await get_tree().create_timer(0.35).timeout
		Sfx.play("knock", 1.0, -4.0)
		Sfx.vibrate(60, 1.0)


func _on_swap(a: Vector2i, b: Vector2i) -> void:
	if not _playing or board_view.busy or _self_cascade_running:
		return
	idle = 0.0
	var result := session.try_swap(a, b, _plan.undo)
	if not result.ok:
		await board_view.play_invalid(a, b, result.reason)
		if result.reason == "stuck":
			nibs.say(Director.line(world, "stuck") if world >= 2 else "Hmm? That one's shy!", 2.0)
			if world == 2 and not Save.beat_seen("not_that_one"):
				Sfx.voice("not_that_one")
				Save.mark_beat("not_that_one")
		return
	_playing = false
	board_view.input_enabled = false
	if _plan.lucky and session.moves_made == 1 and session.board.lucky_queue == 0:
		session.board.lucky_queue = 5
		_lucky_watch = 5
	await board_view.play_swap(a, b, result)
	await _after_move(result)


func _on_step(step: Dictionary) -> void:
	shown_score += step.score
	if step.combo >= 2 or not step.created.is_empty():
		var c: int = maxi(step.combo, 2 if step.created.is_empty() else 3)
		if step.combo >= 2:
			var word := Director.praise(n, step.combo)
			board_view.callout(word, UI.PINK if world < 4 else Color("ff4d6d"))
			if Director.PRAISE_VOICE.has(word):
				Sfx.voice(Director.PRAISE_VOICE[word])
			nibs.set_pose("cheer", 1.2)
		if step.combo >= 4 and Director.unlocked("heartbeat", n):
			Sfx.heartbeat_buzz()
	for l in step.letters:
		_letters_this_level.append(l)
		Save.add_letter(l)
		App.app.toast("Charm found: %s!" % l, UI.GOLD, 1.6, 0.18)
		Sfx.play("claim", 1.1, -4.0)
	for s in step.spawns:
		if _lucky_watch > 0 and s.kind == Board.EYE:
			_lucky_watch -= 1
			if _lucky_watch == 0:
				board_view.callout("Lucky!", UI.GOLD)
				Sfx.voice("lucky")
				nibs.say("Lucky lucky!" if world < 3 else "Lucky.", 1.6)
	_refresh_hud()


func _after_move(result: Dictionary) -> void:
	_refresh_hud()
	# Glitches that only happen after a move.
	if _plan.undo and session.state == "playing" and _undo_roll():
		await get_tree().create_timer(0.25).timeout
		session.undo_last()
		App.app.glitch("tear", 0.18, 0.6)
		await board_view.rewind_to_board()
		shown_score = session.score
		_refresh_hud(true)
		if world == 3:
			nibs.say(Director.line(3, "cover"), 2.2)
	elif _plan.self_cascade and session.state == "playing" and Director.roll("self_cascade", n, 25.0):
		await _self_cascade()
	var sh := session.ensure_moves()
	if not sh.is_empty():
		App.app.toast("No moves! Shuffling...", UI.CREAM, 1.0)
		await board_view.play_shuffle(sh)
	if session.moves_left < 0 and Director.unlocked("negative_moves", n) and not Save.beat_seen("negative"):
		Save.mark_beat("negative")
		nibs.say("Keep going." if world < 6 else "Continue.", 2.0)
	if session.state == "won":
		await _win()
	elif session.state == "failed":
		await _fail()
	else:
		if world == 4 and session.moves_left <= 4:
			nibs.sweating = clampf(1.0 - session.moves_left / 5.0, 0.2, 1.0)
		_playing = true
		board_view.input_enabled = true


func _undo_roll() -> bool:
	if n == 26 and not Save.beat_seen("undo_first") and session.moves_made == 3:
		Save.mark_beat("undo_first")
		return true
	return Director.roll("undo", n, 30.0) and randf() < 0.5


func _self_cascade() -> void:
	## It keeps cascading after it should settle. Only backgrounding stops it.
	_self_cascade_running = true
	var runs := 2 + world
	for i in runs:
		if not _self_cascade_running:
			break
		var before_cleared: Array = session.board.cleared_by_kind.duplicate()
		var r := session.board.force_cascade()
		if not r.ok:
			break
		await board_view.play_recolor(r.recolor)
		for step in r.steps:
			await board_view.play_step(step)
		# Score climbs with no input, and those clears count toward goals, honestly.
		session.apply_bonus_steps(r)
		session.collect_from(before_cleared)
		_refresh_hud()
		await get_tree().create_timer(0.25).timeout
	_self_cascade_running = false
	if world == 3:
		nibs.say(Director.line(3, "cover"), 2.0)


func on_background() -> void:
	if _self_cascade_running:
		_self_cascade_running = false
	if _playing and not _over:
		Save.data.left_mid_level = true


func on_back() -> void:
	_pause()


# ------------------------------------------------------------ idle & ambient

func _process(delta: float) -> void:
	if not _playing:
		return
	_since_start += delta
	idle += delta
	Director.tick(n, delta)
	if idle > 5.5 and not _hinted and not board_view.busy:
		_hinted = true
		_hint()
	_ambient_clock += delta
	if _ambient_clock >= 1.0:
		_ambient_clock = 0.0
		_ambient()


func _hint() -> void:
	var phantom := false
	if _plan.phantom:
		if n == 3 and _phantom_count == 0:
			phantom = true
		elif n > 3 and Director.roll("phantom_hint", n, 12.0):
			phantom = true
	if phantom:
		_phantom_count += 1
		var stage := 1
		if world == 4:
			stage = 2
		elif world >= 5:
			stage = 3
		var thumb := board_view.get_global_transform().affine_inverse() * Vector2(get_viewport_rect().size.x * 0.5, get_viewport_rect().size.y - 60)
		board_view.show_phantom_hint(stage, thumb)
		if n == 3:
			Save.mark_beat("phantom_hint_first")
		return
	var moves := session.board.find_moves()
	if moves.is_empty():
		return
	var m: Dictionary = moves[randi() % mini(3, moves.size())]
	board_view.show_hint(m.a, m.b)
	if randf() < 0.4:
		nibs.say(Director.line(world, "hint"), 1.6)


func _ambient() -> void:
	if Director.roll("missing_texture", n, 6.0):
		board_view.flash_missing_texture()
	if Director.roll("lowres", n, 20.0):
		Sfx.play("lowres", 1.0, -6.0)
		App.app.glitch("lowres", 0.4 + 0.15 * (world - 3), clampf(0.4 + 0.15 * (world - 3), 0.3, 1.0))
	if Director.roll("wrong_shadows", n, 25.0):
		var stage := 1 if world <= 4 else (2 if world == 5 else 3)
		board_view.wrong_shadows(3.0, stage)
	if Director.roll("missing_bar", n, 18.0):
		Sfx.skip_bar(world >= 4)
	if Director.roll("dead_silence", n, 40.0) and Director.is_build_level(n):
		Sfx.dead_silence(4.0)
	if idle > 14.0 and randf() < 0.08:
		nibs.say(Director.line(world, "idle"), 2.2)


# ------------------------------------------------------------ endings of a level

func _win() -> void:
	_over = true
	_playing = false
	board_view.input_enabled = false
	board_view.clear_hint()
	await get_tree().create_timer(0.3).timeout
	if session.moves_left > 0:
		board_view.callout("Hex Rush!", UI.GOLD)
		Sfx.play("orb_make", 1.2, -4.0)
		await get_tree().create_timer(0.6).timeout
		var bonus := session.bonus_round()
		for b in bonus:
			moves_label.text = str(maxi(0, session.moves_left))
			var v := board_view.view_at(b.pos)
			if v != null:
				v.special = b.special
				v.queue_redraw()
				board_view.fx.sparkle(board_view.center(b.pos), board_view.cell, 4)
			Sfx.play("lantern_make", 1.0 + 0.05 * bonus.find(b), -6.0)
			await get_tree().create_timer(0.12).timeout
			for step in b.steps:
				await board_view.play_step(step)
		_refresh_hud(true)
	var stars := session.stars()
	var before_seals := Save.seals_left()
	var first_clear := not Save.is_cleared(n)
	Save.record_win(n, stars, session.score)
	Save.record_matches(session.board.cleared_by_kind, session.board.matches_made)
	nibs.set_pose("celebrate" if world == 1 else "cheer", 3.0)
	nibs.say(Director.line(world, "win"), 2.4)
	Sfx.play("fanfare", 1.0, -2.0)
	if _plan.beat == "double_celebration" and first_clear:
		# The win celebration plays twice. The second one is a beat late.
		await get_tree().create_timer(3.4).timeout
		Sfx.play("fanfare", 0.985, -3.0)
		nibs.set_pose("celebrate", 2.0)
		board_view.callout("Level Complete!", UI.GOLD)
		Save.mark_beat("double_celebration")
	if _plan.beat == "fake_crash" and first_clear and not Save.beat_seen("fake_crash"):
		await _fake_crash()
		return
	var results := Results.new()
	results.setup(self, n, world, stars, session.score, before_seals, Save.seals_left(), _plan.beat if first_clear else "")
	App.app.open_popup(results)
	results.closed.connect(func(_r): _leave_to_map(true))


func _fail() -> void:
	_over = true
	_playing = false
	board_view.input_enabled = false
	Sfx.play("fail", 1.0, -2.0)
	nibs.set_pose("sulk", 3.0)
	nibs.say(Director.line(world, "lose"), 2.6)
	if world == 4:
		nibs.sweating = 1.0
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
			_refresh_hud()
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
	var p := PausePopup.new()
	p.world = world
	App.app.open_popup(p)
	var choice = await p.closed
	if choice == "quit":
		Save.data.quits = int(Save.data.quits) + 1
		Save.record_loss()
		_leave_to_map(false)
	elif choice == "settings":
		App.app.open_popup(SettingsPopup.new())


func _leave_to_map(won: bool) -> void:
	App.app.set_persistent_tint(0.0)
	App.app.go("map", {"from": n, "won": won})


func _fake_crash() -> void:
	## W3-10: the board freezes, the screen goes black, the app "relaunches".
	Save.mark_beat("fake_crash")
	Save.data.crash_done = true
	Sfx.silence(true)
	Sfx.play("freeze", 1.0, 0.0, "Taps")
	Sfx.vibrate(400, 1.0)
	App.app.glitch("crash", 1.2)
	await get_tree().create_timer(1.3).timeout
	App.app.black(1.0)
	Sfx.music("")
	await get_tree().create_timer(2.2).timeout
	Sfx.silence(false)
	App.app.go("splash", {"missing_eye": true, "next": "map"}, false)
	App.app.black(0.0, 0.6)
