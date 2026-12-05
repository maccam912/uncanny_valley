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
var bounce := 0.0
var flat := false  # Finale: snaps back to the W1 sticker when you're winning
var fixed_portrait: Texture2D
var bubble: PanelContainer
var bubble_label: Label
var _bubble_tween: Tween
var bubble_side := 1  # 1 = bubble to the right of Nibs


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
	bounce = maxf(0.0, bounce - delta * 3.0)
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
	var squash := 1.0 + 0.12 * sin(bounce * PI) if bounce > 0.0 else 1.0
	var breath := 1.0
	if w >= 4 and w <= 5:
		breath = 1.0 + 0.022 * sin(t * 1.4)  # W4: a breathing idle
	var origin := Vector2((box.x - draw_size.x) / 2.0, box.y - draw_size.y + bob - bounce * 30.0)
	var sc := Vector2(1.0 / squash, squash * breath)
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
			if talking:
				pass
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
			if rip != null:
				draw_texture_rect(rip, r, false)
			elif under != null:
				draw_texture_rect(under, r, false)
		6:
			var mask := Art.nibs(6, "idle")
			var jitter := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2.0 if fmod(t, 4.0) < 0.2 else 0.0)
			draw_texture_rect(mask, Rect2(r.position + jitter, r.size), false)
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
		bounce = 1.0


func hop() -> void:
	bounce = 1.0


func say(text: String, seconds := 3.2, voice := true) -> void:
	if text == "" or fixed_portrait != null:
		return
	bubble_label.text = text
	bubble_label.visible_ratio = 0.0
	await get_tree().process_frame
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


func hush() -> void:
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	bubble.modulate.a = 0.0
