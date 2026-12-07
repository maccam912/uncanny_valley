extends "res://scripts/ui/modal.gd"

var hand := false


func build() -> void:
	title("Power-ups", 46)
	text("Tap a gold-ringed piece to fire it. Swipe it one space to fire from the new square.", 25)
	if hand:
		_recipe("Cursor", "", "Four in a line", "Deletes a row. A bad address can send it to another row.")
	else:
		_recipe("Lantern", "board/specials/lantern_idle", "Four in a line", "The arrows show which row or column it clears.")
	_recipe("Wisp", "board/specials/wisp", "A square of four", "Hits nearby tiles, then flies to a target. It seeks glowing goals.")
	_recipe("Cauldron", "board/specials/cauldron", "A T or an L", "Blasts the nine squares around its center, including its own.")
	_recipe("Crystal Ball", "board/specials/crystal_ball_idle", "Five in a line", "Swipe onto a tile to clear its color. A tap clears the most common color.")
	text("Swipe two neighboring power-ups together. A Wisp can carry a Cauldron's blast!", 24)
	add_button("Back", "secondary", null, 300)


func _recipe(power: String, path: String, pattern: String, effect: String) -> void:
	var line := row()
	if path == "":
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(64, 64)
		icon.draw.connect(func(): TileView.draw_cursor(icon, Rect2(Vector2.ZERO, icon.size)))
		line.add_child(icon)
	else:
		line.add_child(UI.texture_rect(path, Vector2(64, 64)))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(copy)
	var name_label := UI.label(power + "  ·  " + pattern, 26, UI.INK, UI.PLUM, 0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	copy.add_child(name_label)
	var body := UI.body(effect, 23)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	copy.add_child(body)
