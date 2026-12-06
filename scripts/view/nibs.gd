class_name NibsView
extends Control
## Nibs, the face it wears. One rig, a texture set per world, and the same idle
## loop everywhere so changes read as changes. One new tell per world.

var world := 1
var pose := "idle"
var t := 0.0
var _pose_until := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _talk_until := 0.0
var sweating := 0.0  # W4: sweats while the player is losing
var rip_stage := 1  # W5
var missing_eye := false
var finger := Vector2.INF
var _hop := -1.0   # Seconds into the current hop; negative when standing.

# The hop: crouch, launch stretch, apex, fall, landing squash, settle.
# Each key is [seconds, vertical squash], eased between keys. Between the
# crouch and the landing Nibs is airborne on a smooth arc HOP_HEIGHT px high.
const HOP_KEYS := [
	[0.00, 1.00],
	[0.13, 0.86],
	[0.20, 1.10],
	[0.33, 0.98],
	[0.46, 1.06],
	[0.53, 0.88],
	[0.70, 1.00],
]
const HOP_HEIGHT := 36.0
var flat := false  # Finale: snaps back to the W1 sticker when you're winning
var fixed_portrait: Texture2D
var bubble: PanelContainer
var bubble_label: Label
var _bubble_tween: Tween
var _laying_out_bubble := false
var bubble_side := 1  # 1 = bubble to the right of Nibs
var anger := 0.0  # 1 while its temper shows through; snaps back to 0
var _anger_until := 0.0
var _calm_style: StyleBoxFlat
var _angry_style: StyleBoxFlat

# Eye centres and radii in the 576x544 texture of each world's face. The
# temper draws over them: black eyes, red pinpoints, a heavy brow, teeth.
const EYES := {
	1: [Vector3(199, 215, 62), Vector3(356, 236, 45)],
	2: [Vector3(206, 223, 60), Vector3(355, 244, 44)],
	3: [Vector3(203, 225, 62), Vector3(356, 247, 46)],
	4: [Vector3(203, 218, 60), Vector3(357, 240, 46)],
	5: [Vector3(200, 215, 62), Vector3(362, 238, 45)],
	6: [Vector3(215, 235, 48), Vector3(344, 250, 40)],
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_color = UI.PLUM
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(28)
	sb.set_content_margin_all(18)
	sb.shadow_color = Color(0.2, 0, 0.2, 0.25)
	sb.shadow_size = 10
	bubble.add_theme_stylebox_override("panel", sb)
	_calm_style = sb
	_angry_style = sb.duplicate()
	_angry_style.bg_color = Color("2a0008")
	_angry_style.border_color = Color("ff2a3d")
	_angry_style.set_corner_radius_all(6)
	_angry_style.shadow_color = Color(0.6, 0, 0.05, 0.5)
	bubble_label = UI.body("", 27, UI.INK)
	bubble_label.custom_minimum_size = Vector2(330, 0)
	bubble.add_child(bubble_label)
	bubble.modulate.a = 0.0
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)


func set_world(w: int) -> void:
	world = clampi(w, 1, 6)
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	if anger > 0.0 and t > _anger_until:
		# No fade. The face is just back, as if nothing happened.
		anger = 0.0
		self_modulate = Color.WHITE
	if _hop >= 0.0:
		_hop += delta
		if _hop >= HOP_KEYS.back()[0]:
			_hop = -1.0
	if Time.get_ticks_msec() / 1000.0 > _pose_until and pose != "idle":
		pose = "idle"
	_next_blink -= delta
	if _next_blink <= 0.0:
		# W1's tell: it blinks a beat after it should, and holds it a little long.
		_blink = 0.34 if world == 1 else 0.14
		_next_blink = randf_range(2.5, 5.5)
	_blink = maxf(0.0, _blink - delta)
	finger = get_global_mouse_position()
	queue_redraw()


func _draw() -> void:
	var w := 1 if flat else world
	var box := Vector2(size.x, size.y)
	var tex_size := Vector2(576, 544)
	var s := minf(box.x / tex_size.x, box.y / tex_size.y)
	var draw_size := tex_size * s
	var bob := sin(t * 2.2) * 5.0
	var hop := _hop_shape(_hop)
	var squash: float = hop.y
	var breath := 1.0
	if w >= 4 and w <= 5:
		breath = 1.0 + 0.022 * sin(t * 1.4)  # W4: a breathing idle
	var origin := Vector2((box.x - draw_size.x) / 2.0, box.y - draw_size.y + bob - hop.x)
	var sc := Vector2(1.0 / squash, squash * breath)
	if anger > 0.0:
		# It leans in, too big, and can't hold still.
		sc *= 1.0 + 0.16 * anger
		origin += Vector2(randf_range(-5, 5), randf_range(-4, 4)) * anger
	var pivot := Vector2(box.x / 2.0, box.y)
	draw_set_transform(pivot + (origin - pivot) * sc, 0.0, sc)
	var r := Rect2(Vector2.ZERO, draw_size)
	if fixed_portrait != null:
		draw_texture_rect(fixed_portrait, r, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if w == 3:
		# The shadow is taller than it is.
		var sh := Art.tex("characters/nibs/world_03_vinyl/oversized_shadow")
		if sh != null:
			var ss := draw_size.x / 576.0
			draw_texture_rect(sh, Rect2(Vector2(draw_size.x * 0.12, -draw_size.y * 0.42), Vector2(576, 768) * ss * 1.0), false, Color(1, 1, 1, 0.4))
	match w:
		1:
			_draw_sticker(r)
		2:
			var talking := Time.get_ticks_msec() / 1000.0 < _talk_until
			var body := Art.tex("characters/nibs/world_02_plush/layers/body")
			if body != null:
				draw_texture_rect(body, r, false)
				# Its eyes follow your finger across the board.
				var center := global_position + origin + r.get_center() * s
				var look := (finger - (global_position + pivot - Vector2(0, draw_size.y * 0.55))).normalized()
				var off := look * draw_size.x * 0.018
				for side in ["left", "right"]:
					var pupil := Art.tex("characters/nibs/world_02_plush/layers/pupil_viewer_" + side)
					if pupil != null and _blink <= 0.0:
						draw_texture_rect(pupil, Rect2(r.position + off, r.size), false)
			else:
				draw_texture_rect(Art.nibs(2), r, false)
			if talking and body != null:
				# A stitched smile can only tug the fabric, not open.
				var patch := Rect2(218, 292, 145, 38)
				var hem := Rect2(patch.position * s, patch.size * s)
				hem.position.y += s * 2.0 * sin(t * 24.0)
				draw_texture_rect_region(body, hem, patch)
		3:
			var p := "idle"
			if missing_eye:
				p = "missing_eye"
			elif pose in ["cheer", "celebrate", "laugh"]:
				p = "laugh"
			draw_texture_rect(Art.nibs(3, p), r, false)
		4:
			draw_texture_rect(Art.nibs(4, "idle"), r, false)
			if sweating > 0.0:
				var sw := Art.tex("characters/nibs/world_04_skin/sweat")
				if sw != null:
					draw_texture_rect(sw, r, false, Color(1, 1, 1, sweating))
		5:
			var under := Art.tex("characters/nibs/world_05_seams/underlayer")
			var rip := Art.tex("characters/nibs/world_05_seams/rip_%02d" % clampi(rip_stage, 1, 3))
			if under != null:
				draw_texture_rect(under, r, false)
			if rip != null:
				# The face keeps forming words just after the voice stops.
				var speaking := Time.get_ticks_msec() / 1000.0 < _talk_until + 0.45
				var skin := 0.93 - 0.16 * pow(sin(t * 6.0), 2) if speaking else 0.98
				draw_texture_rect(rip, r, false, Color(1, 1, 1, skin))
		6:
			var mask := Art.nibs(6, "idle")
			var jitter := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2.0 if not Save.setting("reduce_flash") and fmod(t, 4.0) < 0.2 else 0.0)
			draw_texture_rect(mask, Rect2(r.position + jitter, r.size), false)
	if w == 6:
		var words := "let me out."
		for i in words.length():
			if words[i] == " ":
				continue
			var a := PI + i * PI / (words.length() - 1)
			var pos := r.get_center() + Vector2(cos(a), sin(a)) * draw_size.x * 0.42
			draw_texture_rect(Art.tex(Art.glyph_path(words[i])), Rect2(pos, Vector2.ONE * draw_size.x * 0.09), false)
	if anger > 0.0:
		_draw_temper(w, s)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_temper(w: int, s: float) -> void:
	var eyes: Array = EYES[w]
	var ink := Color(0.07, 0.0, 0.03)
	for i in eyes.size():
		var e: Vector3 = eyes[i]
		var c := Vector2(e.x, e.y) * s
		var rad := e.z * s
		draw_circle(c, rad * 1.04, ink)
		# Red pinpoints that look straight out of the screen.
		draw_circle(c, rad * 0.36, Color(1, 0.05, 0.08, 0.22))
		draw_circle(c, rad * 0.2, Color(1, 0.12, 0.1, 0.7))
		draw_circle(c, rad * 0.1, Color(1, 0.85, 0.8))
		var side := -1.0 if i == 0 else 1.0
		var outer := c + Vector2(side * rad * 1.1, -rad * 1.5)
		var inner := c + Vector2(-side * rad * 0.8, -rad * 0.85)
		draw_line(outer, inner, ink, rad * 0.34, true)
	# A mouth full of teeth where the smile was.
	var l: Vector3 = eyes[0]
	var r: Vector3 = eyes[1]
	var mc := Vector2((l.x + r.x) / 2.0 + 6.0, maxf(l.y, r.y) + 62.0) * s
	var mw := 118.0 * s
	var mh := 46.0 * s
	var lip := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		lip.append(mc + Vector2(-cos(a) * mw / 2.0, -sin(a) * mh * 0.25))
	for k in 17:
		var a := PI * k / 16.0
		lip.append(mc + Vector2(cos(a) * mw / 2.0, sin(a) * mh * 0.75))
	draw_colored_polygon(lip, Color(0.18, 0.0, 0.03))
	var teeth := 7
	for k in teeth:
		var x0 := mc.x - mw * 0.42 + mw * 0.84 * k / teeth
		var x1 := x0 + mw * 0.84 / teeth
		draw_colored_polygon(PackedVector2Array([Vector2(x0, mc.y - mh * 0.1), Vector2(x1, mc.y - mh * 0.1), Vector2((x0 + x1) / 2.0, mc.y + mh * 0.28)]), Color(1, 0.96, 0.88))
		draw_colored_polygon(PackedVector2Array([Vector2(x0, mc.y + mh * 0.6), Vector2(x1, mc.y + mh * 0.6), Vector2((x0 + x1) / 2.0, mc.y + mh * 0.3)]), Color(1, 0.96, 0.88))


func _draw_sticker(r: Rect2) -> void:
	var dir := "characters/nibs/world_01_sticker/"
	var talking := Time.get_ticks_msec() / 1000.0 < _talk_until
	if pose in ["cheer", "celebrate", "point", "sulk"]:
		var tex := Art.tex(dir + pose)
		if tex != null:
			draw_texture_rect(tex, r, false)
			return
	var body := Art.tex(dir + "layers/body")
	if body == null:
		draw_texture_rect(Art.nibs(1), r, false)
		return
	draw_texture_rect(body, r, false)
	draw_texture_rect(Art.tex(dir + "layers/arms"), r, false)
	draw_texture_rect(Art.tex(dir + ("layers/eyes_blink" if _blink > 0.0 else "layers/eyes_open")), r, false)
	var mouth := "layers/mouth_smile"
	if talking and int(t * 9.0) % 2 == 0:
		mouth = "layers/mouth_talk"
	draw_texture_rect(Art.tex(dir + mouth), r, false)


func set_pose(p: String, seconds := 1.6) -> void:
	pose = p
	_pose_until = Time.get_ticks_msec() / 1000.0 + seconds
	if p in ["cheer", "celebrate"]:
		hop()


func hop() -> void:
	## Starts a hop with a wind-up. A hop asked for mid-air finishes the one in
	## flight; one asked for while landing crouches from the current squash,
	## so the body never snaps between poses.
	if _hop < 0.0:
		_hop = 0.0
		return
	var land: float = HOP_KEYS[5][0]
	if _hop < land:
		return
	var now := _hop_shape(_hop).y
	var crouch: float = HOP_KEYS[1][0]
	var best := 0.0
	for i in 13:
		var tt := crouch * i / 12.0
		if absf(_hop_shape(tt).y - now) < absf(_hop_shape(best).y - now):
			best = tt
	_hop = best


static func _hop_shape(tt: float) -> Vector2:
	## x: lift in px, y: vertical squash (width is its inverse).
	if tt < 0.0:
		return Vector2(0.0, 1.0)
	for i in range(1, HOP_KEYS.size()):
		var b: Array = HOP_KEYS[i]
		if tt <= b[0]:
			var a: Array = HOP_KEYS[i - 1]
			var k := smoothstep(0.0, 1.0, (tt - a[0]) / (b[0] - a[0]))
			var lift := 0.0
			var up: float = HOP_KEYS[1][0]
			var down: float = HOP_KEYS[5][0]
			if tt > up and tt < down:
				var f := (tt - up) / (down - up)
				lift = HOP_HEIGHT * 4.0 * f * (1.0 - f)
			return Vector2(lift, lerpf(a[1], b[1], k))
	return Vector2(0.0, 1.0)


func is_speaking() -> bool:
	return _laying_out_bubble or (bubble != null and bubble.modulate.a > 0.0)


func say(text: String, seconds := 3.2, voice := true) -> void:
	if text == "" or fixed_portrait != null:
		return
	bubble.add_theme_stylebox_override("panel", _calm_style)
	bubble_label.add_theme_color_override("font_color", UI.INK)
	bubble_label.text = text
	bubble_label.visible_ratio = 0.0
	_laying_out_bubble = true
	await get_tree().process_frame
	_laying_out_bubble = false
	bubble.reset_size()
	if bubble_side > 0:
		bubble.position = Vector2(size.x * 0.82, size.y * 0.02 - bubble.size.y * 0.35)
	else:
		bubble.position = Vector2(-bubble.size.x + size.x * 0.18, size.y * 0.02 - bubble.size.y * 0.35)
	bubble.pivot_offset = Vector2(0 if bubble_side > 0 else bubble.size.x, bubble.size.y)
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	bubble.modulate.a = 1.0
	bubble.scale = Vector2(0.6, 0.6)
	_talk_until = Time.get_ticks_msec() / 1000.0 + minf(2.0, text.length() * 0.04)
	if voice:
		Sfx.babble(world if not flat else 1)
	var dur := clampf(text.length() * 0.028, 0.25, 1.6)
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(bubble, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.parallel().tween_property(bubble_label, "visible_ratio", 1.0, dur)
	_bubble_tween.tween_interval(seconds)
	_bubble_tween.tween_property(bubble, "modulate:a", 0.0, 0.3)


func slip_face() -> void:
	if not Save.setting("reduce_flash"):
		anger = 1.0
		_anger_until = t + 0.09


func snap(text: String, seconds := 1.3) -> void:
	## Its temper shows for a moment: the face, the voice, a bubble in caps
	## that appears all at once. Then it is gone without a transition.
	if fixed_portrait != null:
		return
	anger = 1.0
	_anger_until = t + seconds
	self_modulate = Color(1.0, 0.62, 0.62)
	_hop = -1.0
	pose = "idle"
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	bubble.add_theme_stylebox_override("panel", _angry_style)
	bubble_label.add_theme_color_override("font_color", Color("ffe9e9"))
	bubble_label.text = text.to_upper()
	bubble_label.visible_ratio = 1.0
	_laying_out_bubble = true
	await get_tree().process_frame
	_laying_out_bubble = false
	bubble.reset_size()
	if bubble_side > 0:
		bubble.position = Vector2(size.x * 0.82, size.y * 0.02 - bubble.size.y * 0.35)
	else:
		bubble.position = Vector2(-bubble.size.x + size.x * 0.18, size.y * 0.02 - bubble.size.y * 0.35)
	bubble.modulate.a = 1.0
	bubble.scale = Vector2(1.12, 1.12)
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(bubble, "scale", Vector2.ONE, 0.08)
	_bubble_tween.tween_interval(maxf(0.1, seconds - 0.08))
	_bubble_tween.tween_callback(func() -> void: bubble.modulate.a = 0.0)


func hush() -> void:
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	bubble.modulate.a = 0.0
