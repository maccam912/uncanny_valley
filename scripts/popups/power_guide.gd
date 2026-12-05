extends "res://scripts/ui/modal.gd"

var hand := false


func build() -> void:
	title("Power-ups", 46)
	text("Tap one to fire it. Swipe it onto a neighbor to fire from there.", 25)
	_recipe("board/specials/wisp", "Wisp", "A 2 × 2 square. Clears nearby tiles and flies to a target.")
	if hand:
		_recipe("board/specials/hand_grab/04_claw", "Hand", "Four in a line. Grabs a whole row.")
	else:
		_recipe("board/specials/lantern_idle", "Lantern", "Four in a line. Clears the row or column its arrows point to.")
	_recipe("board/specials/cauldron", "Cauldron", "A T or L. Blasts the surrounding 3 × 3 tiles.")
	_recipe("board/specials/crystal_ball_idle", "Crystal Ball", "Five in a line. Swipe onto a tile to clear its color.")
	text("Swipe two power-ups together. Try sending a Cauldron across the board with a Wisp.", 24)
	add_button("Back", "secondary", null, 300)


func _recipe(path: String, label: String, recipe: String) -> void:
	var line := row()
	line.add_child(UI.texture_rect(path, Vector2(64, 64)))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(copy)
	var name_label := UI.label(label, 26, UI.INK, UI.PLUM, 0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	copy.add_child(name_label)
	var body := UI.body(recipe, 23)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	copy.add_child(body)
