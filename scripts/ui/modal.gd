class_name Modal
extends Control
## A modal card that pops in over a dimmed screen. Subclasses fill `box`.

signal closed(result)

var panel: PanelContainer
var box: VBoxContainer
var dim: ColorRect
var result = null
var dismissable := true
var closing := false
var width := 600.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	dim = ColorRect.new()
	dim.color = Color(0.12, 0.02, 0.14, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	panel = PanelContainer.new()
	add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)


func _ready() -> void:
	build()
	panel.custom_minimum_size.x = width
	await get_tree().process_frame
	_center()
	panel.pivot_offset = panel.size / 2.0
	Sfx.play("open", 1.0, -4.0)
	UI.pop_in(panel, 0.0, 0.6)
	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	resized.connect(_center)
	panel.resized.connect(_center)


func _center() -> void:
	panel.position = UI.safe_rect(get_viewport()).get_center() - panel.size / 2.0
	panel.pivot_offset = panel.size / 2.0


func build() -> void:
	pass


func title(text: String, size := 46, color := UI.PINK) -> Label:
	var l := UI.label(text, size, color, UI.PLUM, 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l


func text(t: String, size := 28) -> Label:
	var l := UI.body(t, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func image(path: String, size: Vector2) -> TextureRect:
	var r := UI.texture_rect(path, size)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(r)
	return r


func row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 14)
	box.add_child(r)
	return r


func add_button(label: String, kind: String, value, width := 380) -> Button:
	var b := UI.button(label, kind, width)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): finish(value))
	box.add_child(b)
	return b


func _on_dim_input(e: InputEvent) -> void:
	if dismissable and e is InputEventMouseButton and e.pressed:
		close()


func close() -> void:
	if not dismissable:
		return
	finish(null)


func finish(value) -> void:
	if closing or is_queued_for_deletion():
		return
	closing = true
	result = value
	Sfx.play("close", 1.0, -6.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2(0.7, 0.7), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func():
		closed.emit(result)
		queue_free())
