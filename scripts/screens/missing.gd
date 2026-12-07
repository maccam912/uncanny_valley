extends Control
## The empty entry left in the valley's own catalogue after the game is gone.

const INK := Color("dfded7")
const DIM := Color("ada7b3")


func _ready() -> void:
	Sfx.music("")
	Sfx.ambience("")
	Sfx.reversed_underlay(false)
	Sfx.stop_voice()
	var background := ColorRect.new()
	background.color = Color("19171d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var safe := UI.safe_rect(get_viewport())
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = safe.position.x
	center.offset_top = safe.position.y
	center.offset_right = safe.end.x - size.x
	center.offset_bottom = safe.end.y - size.y
	var entries := VBoxContainer.new()
	entries.custom_minimum_size.x = minf(540.0, safe.size.x - 88.0)
	entries.add_theme_constant_override("separation", 15)
	center.add_child(entries)
	entries.add_child(UI.label("CANDLEWICK  /  SOFTWARE CATALOGUE", 21, DIM, Color.TRANSPARENT, 0))
	var blank := Control.new()
	blank.custom_minimum_size = Vector2(132, 144)
	blank.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entries.add_child(blank)
	blank.draw.connect(func():
		# Only the four registration corners survive where the app icon sat.
		var box := Rect2(22, 30, 88, 88)
		for dir: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner := box.get_center() + dir * box.size * 0.5
			blank.draw_line(corner, corner - Vector2(dir.x * 15.0, 0), DIM, 2.0)
			blank.draw_line(corner, corner - Vector2(0, dir.y * 15.0), DIM, 2.0))
	entries.add_child(UI.label("GAME MISSING", 58, INK, Color.TRANSPARENT, 0))
	var line := UI.body("Uncanny Valley", 32, INK)
	entries.add_child(line)
	var disposition := "All %d leaves witnessed.\nThe prisoner has been released." % Levels.COUNT
	if Save.data.ending in ["sealed", "never"]:
		disposition = "Binding sealed.\nThis copy has been withdrawn."
	entries.add_child(UI.body(disposition, 26, DIM))
