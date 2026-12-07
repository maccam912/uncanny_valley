class_name RatePopup
extends Modal
## "Enjoying Uncanny Valley? Rate us!" At W3-5 the five stars sit on a circle,
## and as you tap them the lines between them draw a pentagram.

var _stars: Array = []
var _lit := 0
var _canvas: Control
var _haunted := false
const ORDER := [0, 2, 4, 1, 3]  # the order a pentagram is drawn in


func build() -> void:
	width = 620
	_haunted = Save.current_world() >= 3 and Save.data.get("ending", "") != "out"
	title("Enjoying Uncanny Valley?", 40)
	text("Tap a star to rate us!", 26)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(440, 400 if _haunted else 130)
	_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_canvas.draw.connect(_draw_lines)
	box.add_child(_canvas)
	for i in 5:
		var b := TextureButton.new()
		b.texture_normal = Art.tex("ui/results/star")
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.size = Vector2(84, 84)
		b.pivot_offset = Vector2(42, 42)
		b.modulate = Color(0.45, 0.4, 0.5, 0.7)
		b.position = _star_pos(i) - Vector2(42, 42)
		b.pressed.connect(_tap.bind(i))
		_canvas.add_child(b)
		_stars.append(b)
	add_button("Not now", "secondary", "no", 300)


func _star_pos(i: int) -> Vector2:
	if not _haunted:
		return Vector2(48 + i * 86, 65)
	var a := deg_to_rad(-90.0 + 72.0 * i)
	return Vector2(220, 205) + Vector2(cos(a), sin(a)) * 165.0


func _tap(i: int) -> void:
	if closing or _lit > 0 or Save.data.rated:
		return
	_lit = i + 1
	for k in 5:
		_stars[k].modulate = Color.WHITE if k < _lit else Color(0.45, 0.4, 0.5, 0.7)
	var s: TextureButton = _stars[i]
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(1.3, 1.3), 0.08)
	tw.tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	Sfx.play("star", 0.9 + 0.08 * i, -4.0)
	_canvas.queue_redraw()
	if _lit == 5 and _haunted:
		Sfx.play("lowres", 0.7, -6.0)
	Save.data.rated = true
	Save.data.rate_stars = _lit
	Save.say_yes("rate_us")
	await get_tree().create_timer(0.9 if _lit < 5 else 1.6).timeout
	App.app.toast("Thank you!" if not _haunted else "Those lines? I fed the stars to the wrong drawing routine.", UI.GOLD if not _haunted else UI.CREAM, 3.1)
	finish("rated")


func _draw_lines() -> void:
	if not _haunted:
		return
	var col := Color(0.48, 0.05, 0.09, 0.85)
	# Draw the pentagram segments between lit stars in drawing order.
	var lit_order: Array = []
	for idx in ORDER:
		if idx < _lit:
			lit_order.append(idx)
	for k in range(lit_order.size() - 1):
		_canvas.draw_line(_star_pos(lit_order[k]), _star_pos(lit_order[k + 1]), col, 5.0, true)
	if _lit == 5:
		_canvas.draw_line(_star_pos(ORDER[4]), _star_pos(ORDER[0]), col, 5.0, true)
		_canvas.draw_arc(Vector2(220, 205), 190.0, 0, TAU, 64, col, 4.0, true)


func finish(value) -> void:
	if closing or (_lit > 0 and value != "rated"):
		return
	if value == "no":
		Save.say_no("rate_us")
	super.finish(value)
