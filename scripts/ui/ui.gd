class_name UI
extends RefCounted
## Builders for the cute free-to-play look: chunky outlined text, pill buttons
## from the art set, cream panels with a plum border.

const PLUM := Color("3a1638")
const CREAM := Color("fff4e0")
const PINK := Color("ff8fb8")
const LILAC := Color("c9a3f5")
const MINT := Color("9fe3c4")
const GOLD := Color("ffc84a")
const INK := Color("2b1030")
const BLOOD := Color("7a0d16")
const WET_BLACK := Color("0b0507")

static var theme: Theme


static func make_theme() -> Theme:
	if theme != null:
		return theme
	theme = Theme.new()
	theme.default_font = Art.get_font("body_bold")
	theme.default_font_size = 30
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_outline_color", "Button", PLUM)
	theme.set_constant("outline_size", "Button", 10)
	theme.set_font_size("font_size", "Button", 34)
	var empty := StyleBoxEmpty.new()
	theme.set_stylebox("focus", "Button", empty)
	theme.set_stylebox("normal", "Button", _pill("button_primary"))
	theme.set_stylebox("hover", "Button", _pill("button_primary", 1.05))
	theme.set_stylebox("pressed", "Button", _pill("button_primary", 0.9))
	theme.set_stylebox("disabled", "Button", _pill("button_disabled"))
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.75))
	var panel := StyleBoxFlat.new()
	panel.bg_color = CREAM
	panel.border_color = PLUM
	panel.set_border_width_all(6)
	panel.set_corner_radius_all(34)
	panel.shadow_color = Color(0.1, 0, 0.1, 0.35)
	panel.shadow_size = 18
	panel.shadow_offset = Vector2(0, 8)
	panel.set_content_margin_all(28)
	theme.set_stylebox("panel", "PanelContainer", panel)
	# Sliders and toggles for the settings screen.
	var track := StyleBoxFlat.new()
	track.bg_color = Color("e7d3f2")
	track.set_corner_radius_all(12)
	track.content_margin_top = 10
	track.content_margin_bottom = 10
	theme.set_stylebox("slider", "HSlider", track)
	var fill := track.duplicate()
	fill.bg_color = PINK
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	theme.set_icon("grabber", "HSlider", _dot(36, PLUM, CREAM))
	theme.set_icon("grabber_highlight", "HSlider", _dot(40, PLUM, CREAM))
	# A switch stays on the cream settings card in every input state.
	# Give it its own styles so it doesn't inherit the action buttons' pills.
	var switch_row := StyleBoxFlat.new()
	switch_row.bg_color = Color("f3e7dc")
	switch_row.set_corner_radius_all(14)
	switch_row.set_content_margin_all(12.0)
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", switch_row)
	var switch_focus := switch_row.duplicate()
	switch_focus.draw_center = false
	switch_focus.border_color = PLUM
	switch_focus.set_border_width_all(3)
	theme.set_stylebox("focus", "CheckButton", switch_focus)
	for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "CheckButton", INK)
	theme.set_color("font_disabled_color", "CheckButton", Color("665363"))
	theme.set_constant("outline_size", "CheckButton", 0)
	theme.set_font_size("font_size", "CheckButton", 28)
	for on in [false, true]:
		var source := Art.tex("ui/controls/toggle_on" if on else "ui/controls/toggle_off").get_image()
		var thumb := source.get_region(source.get_used_rect())
		thumb.resize(76, 38, Image.INTERPOLATE_LANCZOS)
		var icon := ImageTexture.create_from_image(thumb)
		var key := "checked" if on else "unchecked"
		theme.set_icon(key, "CheckButton", icon)
		theme.set_icon(key + "_disabled", "CheckButton", icon)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color("785d75"))
	theme.set_color("caret_color", "LineEdit", INK)
	var le := StyleBoxFlat.new()
	le.bg_color = Color.WHITE
	le.border_color = PLUM
	le.set_border_width_all(4)
	le.set_corner_radius_all(18)
	le.set_content_margin_all(14)
	theme.set_stylebox("normal", "LineEdit", le)
	theme.set_stylebox("focus", "LineEdit", le)
	theme.set_font_size("font_size", "LineEdit", 34)
	theme.set_stylebox("panel", "ScrollContainer", empty)
	return theme


static func _pill(name: String, brighten := 1.0) -> StyleBox:
	var t := Art.tex("ui/controls/" + name)
	if t == null:
		var f := StyleBoxFlat.new()
		f.bg_color = MINT
		f.set_corner_radius_all(40)
		return f
	var s := StyleBoxTexture.new()
	s.texture = t
	s.texture_margin_left = 70
	s.texture_margin_right = 70
	s.texture_margin_top = 40
	s.texture_margin_bottom = 40
	s.content_margin_left = 54
	s.content_margin_right = 54
	s.content_margin_top = 18
	s.content_margin_bottom = 24
	s.modulate_color = Color(brighten, brighten, brighten)
	return s


static func _dot(size: int, ring: Color, fill: Color) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) / 2.0
	for x in size:
		for y in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= size / 2.0 - 0.5:
				img.set_pixel(x, y, fill if d < size / 2.0 - 5 else ring)
	return ImageTexture.create_from_image(img)


static func label(text: String, size := 32, color := CREAM, outline := PLUM, outline_size := -1, font := "body_bold") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Art.get_font(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline_size < 0:
		outline_size = maxi(4, size / 4)
	if outline_size > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", outline_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func body(text: String, size := 28, color := INK) -> Label:
	var l := label(text, size, color, PLUM, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func fit_text(l: Label, box: Vector2, largest: int, smallest: int) -> int:
	## Picks the largest font size at which the label's wrapped text fits box.
	var font: Font = l.get_theme_font("font")
	var size := largest
	while size > smallest:
		var need := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, box.x, size,
			-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		if need.y <= box.y and need.x <= box.x:
			break
		size -= 1
	l.add_theme_font_size_override("font_size", size)
	return size


static func button(text: String, kind := "primary", width := 360) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 104)
	if kind != "primary":
		b.add_theme_stylebox_override("normal", _pill("button_" + kind))
		b.add_theme_stylebox_override("hover", _pill("button_" + kind, 1.05))
		b.add_theme_stylebox_override("pressed", _pill("button_" + kind, 0.9))
	b.pressed.connect(func(): Sfx.tap())
	b.button_down.connect(func(): _squish(b, 0.94))
	b.button_up.connect(func(): _squish(b, 1.0))
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	return b


static func reduce_flashing_switch() -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = "Reduce flashing"
	toggle.button_pressed = bool(Save.setting("reduce_flash"))
	toggle.toggled.connect(func(on: bool): Save.set_setting("reduce_flash", on))
	return toggle


static func icon_button(tex_path: String, size := 96.0) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = Art.tex(tex_path)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.pivot_offset = Vector2(size, size) / 2.0
	b.pressed.connect(func(): Sfx.tap())
	b.button_down.connect(func(): _squish(b, 0.88))
	b.button_up.connect(func(): _squish(b, 1.0))
	return b


static func _squish(c: Control, s: float) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(s, s), 0.08 if s < 1.0 else 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func texture_rect(path: String, size := Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Art.tex(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if size != Vector2.ZERO:
		r.custom_minimum_size = size
		r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func tex_rect(t: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func pop_in(c: CanvasItem, delay := 0.0, from := 0.3) -> void:
	if c is Control:
		c.pivot_offset = c.size / 2.0
	c.scale = Vector2(from, from)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.18)


static func number(n: int) -> String:
	## 4312 -> "4,312"
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func safe_rect(viewport: Viewport) -> Rect2:
	var bounds := viewport.get_visible_rect()
	if not OS.has_feature("mobile"):
		return bounds
	var device := Rect2(DisplayServer.get_display_safe_area())
	var local := viewport.get_screen_transform().affine_inverse() * device
	var safe := bounds.intersection(local)
	return safe if safe.has_area() else bounds
