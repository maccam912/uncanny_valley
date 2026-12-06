extends Control
## The valley map: six areas stacked bottom to top, a winding road of level
## nodes, villagers along the path, melted shop signs, and (from W3-4) a locked
## door at level 23½ whose path grows off the edge of the map.

const MapPanel := preload("res://scripts/view/map_panel.gd")
const NODE_SIZE := 104.0
const NODE_TAP_RADIUS := NODE_SIZE * 0.62
const VILLAGERS := ["acorn_child", "frog_gardener", "moth_postman", "mushroom_baker", "owl_librarian", "snail_florist"]
# Centers of the villagers and signs on each illustration. Leave room for the
# road, level medals, star rows, and the door at 23½.
const VILLAGER_SPOTS := [
	[Vector2(.561, .740), Vector2(.472, .153)], [Vector2(.272, .563), Vector2(.328, .165)],
	[Vector2(.506, .786), Vector2(.672, .199)], [Vector2(.561, .740), Vector2(.206, .170)],
	[Vector2(.739, .637), Vector2(.428, .364)], [Vector2(.472, .751), Vector2(.694, .125)],
]
const SIGN_SPOTS := [
	[Vector2(.228, .945), Vector2(.550, .370)], [Vector2(.283, .911), Vector2(.628, .353)],
	[Vector2(.239, .939), Vector2(.583, .455)], [Vector2(.169, .448), Vector2(.500, .499), Vector2(.829, .384)],
	[Vector2(.417, .803), Vector2(.494, .552)], [Vector2(.283, .928), Vector2(.594, .398)],
]

var map_window: Control
var content: Control
var nodes: Array = []  # {n, pos, ctrl}
var door_rect := Rect2()
var door_open := false
var villager_spots: Array = []  # {pos, ctrl}
var map_h := 1404.0
var worlds_shown := 1
var current := 1
var cw := 1
var ending := ""
var avatar: Control
var top_bar: Control
var play_button: Button
var lives_label: Label
var coins_label: Label
var seal_label: Label
var event_label: Label
var _dragging := false
var _moved := 0.0
var _vel := 0.0
var _last_motion := 0
var _t := 0.0
var _busy := false
var _params := {}
var _reward_dots := {}


func _ready() -> void:
	_params = get_meta("params", {})
	ending = Save.data.get("ending", "")
	current = clampi(int(Save.data.unlocked), 1, Levels.COUNT)
	if ending != "":
		current = int(Save.data.postgame_round)
	cw = Save.current_world()
	if ending == "":
		Save.refresh_lives()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_build_top_bar()
	_build_side_buttons()
	_fit_viewport()
	_scroll_to_node(current, false)
	get_viewport().size_changed.connect(_fit_viewport)
	Sfx.music("w%d" % cw if ending == "" else "w1")
	var room_db := -60.0
	if Director.unlocked("room_tone", current):
		room_db = [-60.0, -60.0, -60.0, -60.0, -22.0, -16.0, -10.0][cw]
	Sfx.ambience("amb_meadow" if cw < 6 else "amb_room", "amb_room" if cw < 6 else "", room_db)
	_arrive.call_deferred()


# ------------------------------------------------------------ build

func _map_y(w: int) -> float:
	return (worlds_shown - w) * map_h * (1.0 - MapPanel.OVERLAP)


func _build() -> void:
	var backdrop := UI.tex_rect(Art.playfield(cw), Vector2.ZERO)
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.49, 0.39, 0.51)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The atlas has its own scrolling area between the two fixed control bands.
	# At either limit the edge of the painting is fully visible inside this area.
	map_window = Control.new()
	map_window.clip_contents = true
	map_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map_window)
	worlds_shown = mini(6, cw + 1) if ending == "" else 1
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = Vector2(720.0, _map_y(1) + map_h)
	map_window.add_child(content)
	var darkness := clampf(0.06 * Save.data.declined.size(), 0.0, 0.3)
	if ending != "":
		darkness = 0.0
	for w in range(1, worlds_shown + 1):
		var tr := MapPanel.new()
		var tex := Art.world_map(w)
		if w == 1 and ending == "out":
			tex = Art.tex("environments/maps/ending_out")
		elif w == 1 and ending in ["sealed", "never"]:
			tex = Art.tex("environments/maps/ending_sealed")
		tr.setup(w, Vector2(content.size.x, map_h), tex, ending == "")
		tr.position = Vector2(0, _map_y(w))
		var v := 1.0 - darkness
		tr.modulate = Color(v, v, v)
		if w > cw:
			tr.modulate = Color(0.40, 0.34, 0.44)
		content.add_child(tr)
	_build_trail()
	if ending == "":
		for w in range(1, worlds_shown + 1):
			_build_world_props(w)
		_build_door()
	for w in range(1, worlds_shown + 1):
		if w > cw:
			_fog(w)
			continue
		var first := (w - 1) * 10 + 1 if ending == "" else current - Levels.local_of(current) + 1
		for i in 10:
			_add_node(first + i)
	avatar = _make_avatar()
	content.add_child(avatar)
	_place_avatar(current, false)


func _road_pos(w: int, y: float) -> Vector2:
	var x := MapPanel.joined_x(w, y) if ending == "" else MapPanel.road_x(w, y)
	return Vector2(x * content.size.x, _map_y(w) + y * map_h)


func _node_pos(n: int) -> Vector2:
	var w := Levels.world_of(n) if ending == "" else 1
	var stop := n if ending == "" else Levels.local_of(n)
	return _road_pos(w, MapPanel.stop_y(stop))


func _build_trail() -> void:
	# Inlaid markers follow the painted bends. Carry their spacing across the
	# world joins so that a junction reads as another step on the same trail.
	var next_stone := 22.0
	for w in range(1, worlds_shown + 1):
		var stones := PackedVector2Array()
		var bottom := MapPanel.stop_y(1) if w == 1 else 1.0 - MapPanel.OVERLAP
		var top := MapPanel.stop_y(60) if w == 6 else 0.0
		if ending != "":
			top = MapPanel.stop_y(10)
		var last := _road_pos(w, bottom)
		for i in range(1, 181):
			var p := _road_pos(w, lerpf(bottom, top, i / 180.0))
			var length := p.distance_to(last)
			var dir := last.direction_to(p)
			while next_stone <= length:
				var mid := last + dir * next_stone
				var across := Vector2(-dir.y, dir.x) * 5.0
				stones.append(mid - across)
				stones.append(mid + across)
				next_stone += 27.0
			next_stone -= length
			last = p
		var trail := Node2D.new()
		var ink := Color("6f46476e") if w < 5 else Color("30161db8")
		var inlay := Color("ffe3afdf") if w < 5 else Color("e8ac91bb")
		if w > cw:
			trail.modulate = Color(0.65, 0.55, 0.66)
		trail.draw.connect(func():
			trail.draw_multiline(stones, ink, 7.0, true)
			trail.draw_multiline(stones, inlay, 3.5, true))
		content.add_child(trail)


func _add_node(n: int) -> void:
	var pos := _node_pos(n)
	var state := "locked"
	var stars := Save.stars_for(n) if ending == "" else int(Save.data.postgame_stars.get(str(n), 0))
	var completed := Save.is_cleared(n) if ending == "" else stars > 0
	if completed:
		state = "completed"
	elif n == current:
		state = "selected"
	elif n < current:
		state = "unplayed"
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(NODE_SIZE, NODE_SIZE)
	c.position = pos - c.size / 2.0
	c.pivot_offset = c.size / 2.0
	var tr := UI.texture_rect("environments/props/level_node_" + state, c.size)
	c.add_child(tr)
	var l := UI.label(str(n), 34 if n < 10 else 30, UI.CREAM, UI.PLUM, 10)
	l.size = c.size
	l.position = Vector2(0, -4)
	if state == "locked":
		l.modulate = Color(1, 1, 1, 0.6)
	c.add_child(l)
	if state == "completed":
		for i in 3:
			var s := UI.texture_rect("ui/results/star", Vector2(34, 34))
			s.position = Vector2(NODE_SIZE / 2.0 - 51 + i * 34, NODE_SIZE - 22 - (6 if i == 1 else 0))
			s.modulate = Color.WHITE if i < stars else Color(0.3, 0.25, 0.35, 0.7)
			c.add_child(s)
	content.add_child(c)
	nodes.append({"n": n, "pos": pos, "ctrl": c, "state": state})


func _build_world_props(w: int) -> void:
	# Villagers face the path. From W2 more of them face the camera each
	# world, and from W4 they all do, in every world.
	var extent := Vector2(content.size.x, map_h)
	var origin := Vector2(0, _map_y(w))
	for i: int in VILLAGER_SPOTS[w - 1].size():
		var spot: Vector2 = VILLAGER_SPOTS[w - 1][i]
		var idx := (w * 2 + i) % VILLAGERS.size()
		var facing := _faces_camera(w, i)
		var v := UI.texture_rect("characters/villagers/%s/%s" % [VILLAGERS[idx], "camera" if facing else "path"], Vector2(130, 125))
		v.position = origin + spot * extent - v.size * 0.5
		v.flip_h = spot.x > MapPanel.joined_x(w, spot.y) and not facing
		v.pivot_offset = Vector2(65, 120)
		content.add_child(v)
		villager_spots.append({"pos": v.position + Vector2(65, 110), "ctrl": v, "facing": facing})
	# Across the fourth world the three signs can be read together: LET ME OUT.
	var stage := clampi(cw, 1, 4)
	var words := ["let", "me", "out"]
	var signs: Array = SIGN_SPOTS[w - 1]
	for i in signs.size():
		var word: String = words[i] if w == 4 else words[(w + i) % words.size()]
		var s := UI.texture_rect("environments/props/shop_sign_%s_%02d" % [word, stage], Vector2(170, 100))
		s.position = origin + signs[i] * extent - s.size * 0.5
		content.add_child(s)


func _faces_camera(w: int, i: int) -> bool:
	if ending == "out" or not Director.unlocked("villagers", current):
		return false
	if cw >= 4:
		return true
	var share: float = [0.0, 0.0, 0.25, 0.5][cw]
	var slot := float((w * 7 + i * 3) % 4) / 4.0
	return slot < share


func _fog(w: int) -> void:
	var l := UI.label("World %d\n%s" % [w, Levels.WORLD_NAMES[w - 1] if w < 6 else "□□□□□"], 44, UI.CREAM, UI.PLUM, 12)
	l.size = Vector2(content.size.x, 200)
	l.position = Vector2(0, _map_y(w) + map_h * 0.62)
	content.add_child(l)
	var lock := UI.label("Finish World %d to continue!" % (w - 1), 26, UI.CREAM, UI.PLUM, 8)
	lock.size = Vector2(content.size.x, 60)
	lock.position = Vector2(0, _map_y(w) + map_h * 0.62 + 190)
	content.add_child(lock)


func _build_door() -> void:
	if not Director.unlocked("door", current) or worlds_shown < 3:
		return
	# The branch leaves the inside of the bend between 23 and 24. Later
	# versions of the same trail continue past the door towards the map edge.
	var junction := _road_pos(3, (MapPanel.stop_y(23) + MapPanel.stop_y(24)) * 0.5)
	var stage := "short" if cw <= 3 else ("growing" if cw <= 5 else "extended")
	var path := UI.texture_rect("environments/props/path_23_half_" + stage, Vector2(970 if stage == "short" else 610, 82))
	path.stretch_mode = TextureRect.STRETCH_SCALE
	path.position = junction - Vector2(path.size.x, path.size.y * 0.5)
	path.flip_h = true
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/shaders/map_junction.gdshader")
	path.material = material
	content.add_child(path)
	var pos := junction - Vector2(300, 0)
	door_open = Save.is_cleared(Levels.COUNT)
	var d := UI.texture_rect("environments/props/door_23_half_" + ("open" if door_open else "locked"), Vector2(112, 112))
	d.pivot_offset = Vector2(56, 92)
	d.position = pos - d.pivot_offset
	content.add_child(d)
	var l := UI.label(Levels.label(Levels.FINALE), 26, UI.CREAM, UI.WET_BLACK, 8)
	l.size = Vector2(d.size.x, 34)
	l.position = d.position + Vector2(0, d.size.y - 4)
	content.add_child(l)
	door_rect = d.get_rect().merge(l.get_rect())
	if door_open:
		var tw := d.create_tween().set_loops()
		tw.tween_property(d, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


func _make_avatar() -> Control:
	var c := Control.new()
	c.size = Vector2(120, 120)
	c.pivot_offset = Vector2(60, 120)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := Art.nibs(cw, "idle") if ending == "" else Art.ending_mascot(ending)
	var tr := UI.tex_rect(tex, Vector2(120, 120))
	tr.name = "Sprite"
	c.add_child(tr)
	return c


func _place_avatar(n: int, animate: bool) -> void:
	var p := _node_pos(n) - Vector2(60, NODE_SIZE * 0.5 + 105)
	if not animate:
		avatar.position = p
		return
	var tw := avatar.create_tween()
	var mid := (avatar.position + p) / 2.0 - Vector2(0, 80)
	tw.tween_property(avatar, "position", mid, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(avatar, "position", p, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("land", 0.8, -4.0))
	await tw.finished


# ------------------------------------------------------------ top bar & buttons

func _build_top_bar() -> void:
	top_bar = Control.new()
	top_bar.position.y = UI.safe_rect(get_viewport()).position.y
	top_bar.size = Vector2(get_viewport_rect().size.x, 120)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)
	if ending == "":
		var lives_btn := _pill_button(Art.heart(cw, cw >= 5), Vector2(24, 22), 170)
		lives_label = lives_btn.get_meta("label")
		lives_btn.pressed.connect(func(): App.app.open_popup(LivesPopup.new()))
		var coin_btn := _pill_button(Art.tex("ui/rewards/coins"), Vector2(206, 22), 170)
		coins_label = coin_btn.get_meta("label")
		coin_btn.pressed.connect(func(): App.app.open_popup(PiggyPopup.new()))
	else:
		var best := UI.label("Best  %s" % UI.number(int(Save.data.postgame_best_score)), 32)
		best.position = Vector2(25, 24)
		top_bar.add_child(best)
	# Settings
	var gear := UI.icon_button("ui/controls/settings", 80)
	gear.position = Vector2(get_viewport_rect().size.x - 100, 18)
	gear.pressed.connect(func(): App.app.open_popup(SettingsPopup.new()))
	top_bar.add_child(gear)
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# The seal counter. Tiny and honest; it grows every world.
	var seal_caption := UI.label("Seals", 22, UI.CREAM, UI.WET_BLACK, 4)
	seal_caption.position = Vector2(get_viewport_rect().size.x - 320, 27)
	seal_caption.size = Vector2(64, 58)
	seal_caption.visible = ending != "out"
	top_bar.add_child(seal_caption)
	seal_caption.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	seal_label = UI.label("", mini(78, Director.seal_font_size(cw) + 12), UI.CREAM, UI.WET_BLACK, 6)
	seal_label.position = Vector2(seal_caption.position.x + 65, 8)
	seal_label.size = Vector2(145, 88)
	seal_label.visible = ending != "out"
	top_bar.add_child(seal_label)
	seal_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_refresh_bar()


func _pill_button(icon: Texture2D, pos: Vector2, w: float) -> Button:
	var b := Button.new()
	b.position = pos
	b.custom_minimum_size = Vector2(w, 72)
	b.size = Vector2(w, 72)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.23, 0.09, 0.22, 0.85)
	sb.border_color = UI.CREAM
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(36)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	var tr := UI.tex_rect(icon, Vector2(60, 60))
	tr.position = Vector2(6, 6)
	b.add_child(tr)
	var l := UI.label("", 30, UI.CREAM, UI.PLUM, 8)
	l.position = Vector2(66, 8)
	l.size = Vector2(w - 76, 56)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.set_meta("label", l)
	b.pressed.connect(func(): Sfx.tap())
	top_bar.add_child(b)
	return b


func _refresh_bar() -> void:
	for dot: ColorRect in _reward_dots:
		dot.visible = _reward_dots[dot].call()
	if lives_label != null:
		Save.refresh_lives()
		lives_label.text = str(int(Save.data.lives))
		coins_label.text = UI.number(int(Save.data.coins))
	seal_label.text = str(Save.seals_left())


func _build_side_buttons() -> void:
	if ending != "":
		_add_play_button(Levels.postgame_title(ending, current))
		return
	var col := HBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.position = Vector2(14, 111)
	top_bar.add_child(col)
	var haunted := ending != "out"
	_side(col, "ui/cards/calendar_offering" if cw >= 3 and haunted else "ui/cards/calendar_login",
		"Offering" if cw >= 3 and haunted else "Daily", func(): App.app.open_popup(DailyPopup.new()),
		func(): return Save.ritual_ready(Save.data.login_last))
	_side(col, "ui/lucky_wheel/wheel", "Spin", func(): App.app.open_popup(WheelPopup.new()), func(): return Save.ritual_ready(Save.data.wheel_last))
	_side(col, "ui/piggy_bank/seal" if cw >= 3 and haunted else "ui/piggy_bank/full", "Piggy", func(): App.app.open_popup(PiggyPopup.new()), func(): return int(Save.data.piggy) >= PiggyPopup.CRACK_AT)
	if String(Save.data.letters) != "":
		_side(col, "ui/charms/book_closed", "Charms", func(): App.app.open_popup(CharmBook.new()))
	if Director.unlocked("pact_pass", current) and haunted:
		_side(col, "ui/cards/pact_tier", "Pact", func(): App.app.open_popup(PactPopup.new()), func(): return int(Save.data.pact_tiers) < PactPopup.TIERS.size() - 1)
	# Event banner, top right under the bar.
	if Director.unlocked("event_timer", current) and haunted:
		var banner := Control.new()
		banner.position = Vector2(get_viewport_rect().size.x - 240, 108)
		banner.size = Vector2(234, 96)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_bar.add_child(banner)
		banner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		var title := UI.label("Spooky Season", 23, UI.LILAC, UI.WET_BLACK, 4)
		title.size = Vector2(banner.size.x, 38)
		title.position.y = 8
		banner.add_child(title)
		event_label = UI.label("", 18, UI.CREAM, UI.WET_BLACK, 3)
		event_label.size = Vector2(banner.size.x, 36)
		event_label.position.y = 45
		banner.add_child(event_label)
		_refresh_event()
	# Play button
	_add_play_button("Open the door" if door_open else "Play " + Levels.label(current))


func _add_play_button(caption: String) -> void:
	var play := UI.button(caption, "primary", 380)
	play.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	play.anchor_left = 0.5
	play.anchor_right = 0.5
	play.anchor_top = 1.0
	play.anchor_bottom = 1.0
	play.offset_left = -190
	play.offset_right = 190
	play.pressed.connect(func(): _open_level(current))
	add_child(play)
	play_button = play


func _side(col: HBoxContainer, icon: String, label: String, cb: Callable, reward_available := Callable()) -> void:
	var b := TextureButton.new()
	b.texture_normal = Art.tex(icon)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(87, 92)
	b.pivot_offset = Vector2(46, 46)
	b.pressed.connect(func():
		Sfx.tap()
		cb.call())
	b.button_down.connect(func(): b.scale = Vector2(0.9, 0.9))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK))
	var l := UI.label(label, 20, UI.CREAM, UI.PLUM, 6)
	l.size = Vector2(87, 28)
	l.position = Vector2(0, 70)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	if reward_available.is_valid():
		var d := ColorRect.new()
		_reward_dots[d] = reward_available
		d.visible = reward_available.call()
		d.color = Color("ff4d6d")
		d.size = Vector2(20, 20)
		d.position = Vector2(72, 2)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(d)
		var tw := d.create_tween().set_loops()
		tw.tween_property(d, "modulate:a", 0.4, 0.5)
		tw.tween_property(d, "modulate:a", 1.0, 0.5)
	col.add_child(b)


func _refresh_event() -> void:
	if event_label == null:
		return
	var s := Director.event_seconds_left()
	if s <= 0:
		event_label.text = "It’s HERE"
		return
	var d := s / 86400
	var h := (s % 86400) / 3600
	var m := (s % 3600) / 60
	var secs := s % 60
	event_label.text = "Starts in %dd %dh %02dm %02ds!" % [d, h, m, secs] if cw >= 5 else "Starts in %dd %dh!" % [d, h]


# ------------------------------------------------------------ arrival & beats

func _arrive() -> void:
	_busy = true
	var from := int(_params.get("from", 0))
	var won := bool(_params.get("won", false))
	if won and from > 0 and from + 1 == current and _find_node(from) != null:
		# The node you just beat stamps, Nibs hops to the next one.
		await get_tree().create_timer(0.35).timeout
		var prev = _find_node(from)
		if prev:
			var c: Control = prev.ctrl
			c.scale = Vector2(1.4, 1.4)
			c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK)
			Sfx.play("seal_tick" if ending == "" else "star", 1.0, -2.0)
		_place_avatar(from, false)
		_scroll_to_node(from, false)
		await get_tree().create_timer(0.25).timeout
		_scroll_to_node(current, true)
		await _place_avatar(current, true)
		var nxt = _find_node(current)
		if nxt:
			UI.pop_in(nxt.ctrl, 0.0, 0.5)
			Sfx.play("star", 1.2, -6.0)
	await _beats(from, won)
	_busy = false


func _beats(from: int, won: bool) -> void:
	if ending != "":
		return
	if won and from == 1 and not Save.beat_seen("asked_name") and String(Save.data.name) == "":
		var np := NamePopup.new()
		App.app.open_popup(np)
		await np.closed
		App.app.toast("Hi, %s!" % Director.fill("{name}"), UI.PINK, 1.4)
		return
	if won and Save.is_cleared(25) and not Save.beat_seen("rate_us"):
		Save.mark_beat("rate_us")
		var rp := RatePopup.new()
		App.app.open_popup(rp)
		await rp.closed
		return
	# Showing the terms is recorded before the transition. An app restart
	# during the prompt should still let the player read them and choose.
	if Save.is_cleared(31) and not Save.data.terms_updated_accepted and not Save.data.declined.has("terms_update"):
		Save.mark_beat("terms_update")
		await get_tree().create_timer(0.6).timeout
		App.app.go("terms", {"updated": true, "next": "map"})
		return
	if Save.beat_seen("terms_update") and not Save.data.notify_asked and Director.unlocked("notify_ask", current):
		var npop := NotifyPopup.new()
		App.app.open_popup(npop)
		await npop.closed
		return
	if Save.is_cleared(41) and not Save.beat_seen("pact_pass_offer"):
		Save.mark_beat("pact_pass_offer")
		App.app.open_popup(PactPopup.new())
		return
	if Director.unlocked("door", current) and not Save.beat_seen("door_appears"):
		Save.mark_beat("door_appears")
		_scroll_to_y(door_rect.get_center().y, true)
		await get_tree().create_timer(0.8).timeout
		Sfx.play("creak", 1.0, -4.0)
		App.app.toast("What's that?", UI.CREAM, 1.4, 0.4)
		return
	if Save.data.notify_allowed and int(Save.data.note_session) < int(Save.data.sessions) and Save.data.last_note_day != Save.today():
		var note := "Nibs misses you!"
		if Director.after_midnight():
			note = "Are you up?"
		elif Save.data.left_mid_level:
			note = "You left mid-level."
		Save.data.note_session = int(Save.data.sessions)
		Save.data.last_note_day = Save.today()
		Save.save_game()
		Sfx.play("notify")
		App.app.toast("A note from Nibs\n“%s”" % note, UI.CREAM, 3.5)
		return
	if Save.ritual_ready(Save.data.login_last) and int(Save.data.sessions) > 0 and current > 2 and not Save.beat_seen("daily_" + Save.today()):
		Save.mark_beat("daily_" + Save.today())
		var dp := DailyPopup.new()
		App.app.open_popup(dp)
		await dp.closed


func _find_node(n: int):
	for e in nodes:
		if e.n == n:
			return e
	return null


# ------------------------------------------------------------ scrolling & input

func _fit_viewport() -> void:
	# Keep the same part of the trail in view if the window or safe area changes.
	var focus := (map_window.size.y * 0.52 - content.position.y) / content.scale.y
	var view := get_viewport_rect().size
	var safe := UI.safe_rect(get_viewport())
	top_bar.position.y = safe.position.y
	top_bar.size.x = view.x
	map_window.position.y = safe.position.y + (106 if ending != "" else 215)
	map_window.size = Vector2(view.x, safe.end.y - 136 - map_window.position.y)
	var zoom := view.x / content.size.x
	content.scale = Vector2(zoom, maxf(zoom, map_window.size.y / content.size.y))
	var bottom_inset := view.y - safe.end.y
	play_button.offset_top = -121 - bottom_inset
	play_button.offset_bottom = -17 - bottom_inset
	_scroll_to_y(focus, false)


func _min_y() -> float:
	return minf(0.0, map_window.size.y - content.size.y * content.scale.y)


func _scroll_to_node(n: int, animate: bool) -> void:
	_scroll_to_y(_node_pos(n).y, animate)


func _scroll_to_y(y: float, animate: bool) -> void:
	var target := clampf(-y * content.scale.y + map_window.size.y * 0.52, _min_y(), 0.0)
	_vel = 0.0
	if not animate:
		content.position.y = target
		return
	var tw := content.create_tween()
	tw.tween_property(content, "position:y", target, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_dragging = true
				_moved = 0.0
				_vel = 0.0
			else:
				_dragging = false
				if _moved < 16.0:
					_tap(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_vel = 0.0
			content.position.y = clampf(content.position.y + 90.0, _min_y(), 0.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_vel = 0.0
			content.position.y = clampf(content.position.y - 90.0, _min_y(), 0.0)
	elif e is InputEventMouseMotion and _dragging:
		_moved += absf(e.relative.y) + absf(e.relative.x)
		content.position.y = clampf(content.position.y + e.relative.y, _min_y() - 60.0, 60.0)
		var now := Time.get_ticks_msec()
		var dt := maxf(0.008, (now - _last_motion) / 1000.0)
		_last_motion = now
		_vel = lerpf(_vel, e.relative.y / dt, 0.5)


func _process(delta: float) -> void:
	_t += delta
	if not _dragging:
		if absf(_vel) > 5.0:
			content.position.y += _vel * delta
			_vel *= pow(0.05, delta)
		var lo := _min_y()
		if content.position.y > 0.0:
			content.position.y = lerpf(content.position.y, 0.0, minf(1.0, delta * 12.0))
			_vel = 0.0
		elif content.position.y < lo:
			content.position.y = lerpf(content.position.y, lo, minf(1.0, delta * 12.0))
			_vel = 0.0
	if avatar:
		var spr: Control = avatar.get_node("Sprite")
		spr.position.y = -absf(sin(_t * 2.6)) * 12.0
		spr.rotation = sin(_t * 2.6) * 0.04
	var sel = _find_node(current)
	if sel:
		var c: Control = sel.ctrl
		c.rotation = sin(_t * 3.0) * 0.05
	if Engine.get_process_frames() % 30 == 0:
		_refresh_bar()
		_refresh_event()


func _tap(screen_pos: Vector2) -> void:
	if _busy or App.app.has_popup():
		return
	if not map_window.get_rect().has_point(screen_pos):
		return
	var p := content.get_global_transform().affine_inverse() * screen_pos
	if door_rect.size != Vector2.ZERO and door_rect.has_point(p):
		_tap_door()
		return
	var best = null
	var best_d := NODE_TAP_RADIUS
	for e in nodes:
		var d: float = p.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		if best.state == "locked":
			Sfx.play("invalid", 1.0, -6.0)
			var c: Control = best.ctrl
			var tw := c.create_tween()
			for i in 3:
				tw.tween_property(c, "position:x", c.position.x + 8, 0.04)
				tw.tween_property(c, "position:x", c.position.x - 8, 0.04)
			tw.tween_property(c, "position:x", c.position.x, 0.04)
			return
		_open_level(best.n)
		return
	for v in villager_spots:
		if p.distance_to(v.pos - Vector2(0, 50)) < 70:
			var c: Control = v.ctrl
			var tw := c.create_tween()
			tw.tween_property(c, "scale", Vector2(1.1, 0.88), 0.08)
			tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
			if v.facing:
				Sfx.play("whisper", randf_range(0.9, 1.1), -14.0)
			else:
				Sfx.babble(1)
			return


func _tap_door() -> void:
	if door_open:
		Sfx.play("creak")
		App.app.go("finale")
		return
	Sfx.play("knock", 1.0, -4.0)
	App.app.toast("It's locked." if cw < 6 else "Not yet. Almost.", UI.CREAM, 1.2, 0.4)


func _open_level(n: int) -> void:
	if _busy or App.app.has_popup():
		return
	if door_open and n == current and Save.is_cleared(Levels.COUNT):
		_tap_door()
		return
	var p := LevelStartPopup.new()
	p.n = n
	p.ending = ending
	App.app.open_popup(p)
	var r = await p.closed
	if r == "play":
		Sfx.play("level_start", 1.0, -4.0)
		App.app.go("level", {"n": n, "booster": p.booster} if ending == "" else {"round": n})


func on_back() -> void:
	App.app.go("title")


func on_resume() -> void:
	_refresh_bar()
