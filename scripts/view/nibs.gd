class_name NibsView
extends Control
## The guide is an app sprite. Later pages lose more of its decoded picture.

var world := 1
var pose := "idle"
var t := 0.0
var _pose_until := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _talk_until := 0.0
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
var bubble: PanelContainer
var bubble_label: Label
var _bubble_tween: Tween
var _laying_out_bubble := false
var bubble_side := 1  # 1 = bubble to the right of Nibs
var center_bubble_beside_face := false
var anger := 0.0  # 1 while its temper shows through; snaps back to 0
var _anger_until := 0.0
var _calm_style: StyleBoxFlat
var _angry_style: StyleBoxFlat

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
	resized.connect(_place_bubble)
	bubble.resized.connect(_place_bubble)


func set_world(w: int) -> void:
	world = clampi(w, 1, 6)
	material = Art.decode_material(world)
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
	var w := world
	var box := Vector2(size.x, size.y)
	var tex_size := Vector2(576, 544)
	var s := minf(box.x / tex_size.x, box.y / tex_size.y)
	var draw_size := tex_size * s
	var bob := sin(t * 2.2) * 5.0
	var hop := _hop_shape(_hop)
	var squash: float = hop.y
	var origin := Vector2((box.x - draw_size.x) / 2.0, box.y - draw_size.y + bob - hop.x)
	var sc := Vector2(1.0 / squash, squash)
	if anger > 0.0 and not Save.setting("reduce_flash"):
		origin.x += 5.0
	var pivot := Vector2(box.x / 2.0, box.y)
	draw_set_transform(pivot + (origin - pivot) * sc, 0.0, sc)
	var r := Rect2(Vector2.ZERO, draw_size)
	match w:
		1:
			_draw_sticker(r)
		2:
			var talking := Time.get_ticks_msec() / 1000.0 < _talk_until
			var body := Art.tex("characters/nibs/world_02_plush/layers/body")
			if body != null:
				draw_texture_rect(body, r, false)
				# Its eyes follow your finger across the board.
				var eyes := global_position + pivot - Vector2(0, draw_size.y * 0.55)
				var look := eyes.direction_to(finger) if finger.is_finite() else Vector2.ZERO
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
		_:
			draw_texture_rect(Art.nibs(w), r, false)
	if anger > 0.0:
		# One scanline repeats across the icon while the speech channel clips.
		var tex := Art.nibs(w)
		var scan := Rect2(0, tex.get_height() * 0.42, tex.get_width(), 2)
		draw_texture_rect_region(tex, Rect2(0, r.size.y * 0.42, r.size.x, r.size.y * 0.12), scan, Color("a4ecdf"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


func _place_bubble() -> void:
	var x := size.x * 0.82 if bubble_side > 0 else size.x * 0.18 - bubble.size.x
	var y := (size.y - bubble.size.y) / 2.0 if center_bubble_beside_face else size.y * 0.02 - bubble.size.y * 0.35
	var safe := get_global_transform_with_canvas().affine_inverse() * UI.safe_rect(get_viewport()).grow(-8.0)
	bubble.position = Vector2(clampf(x, safe.position.x, maxf(safe.position.x, safe.end.x - bubble.size.x)),
			clampf(y, safe.position.y, maxf(safe.position.y, safe.end.y - bubble.size.y)))
	bubble.pivot_offset = Vector2(0 if bubble_side > 0 else bubble.size.x, bubble.size.y)


func say(text: String, seconds := 3.2, voice := true) -> void:
	if text == "":
		return
	bubble.add_theme_stylebox_override("panel", _calm_style)
	bubble_label.add_theme_color_override("font_color", UI.INK)
	bubble_label.text = text
	bubble_label.visible_ratio = 0.0
	_laying_out_bubble = true
	await get_tree().process_frame
	_laying_out_bubble = false
	bubble.reset_size()
	_place_bubble()
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	bubble.modulate.a = 1.0
	bubble.scale = Vector2(0.6, 0.6)
	_talk_until = Time.get_ticks_msec() / 1000.0 + minf(2.0, text.length() * 0.04)
	if voice:
		Sfx.babble(world)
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
	_place_bubble()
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
