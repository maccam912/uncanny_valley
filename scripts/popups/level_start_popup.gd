class_name LevelStartPopup
extends Modal
## "Level 12" card with goals, best stars and a big Play button.

var n := 1
var booster := ""


func build() -> void:
	width = 600
	var def := Save.campaign_level(n)
	title("Level " + Levels.label(n), 54)
	var sub := UI.label(Levels.WORLD_NAMES[def.world - 1], 24, UI.LILAC, UI.PLUM, 6)
	box.add_child(sub)
	var stars := row()
	var count := Save.stars_for(n)
	for i in 3:
		var s := UI.texture_rect("ui/results/star", Vector2(70, 70))
		s.modulate = Color.WHITE if i < count else Color(0.4, 0.35, 0.45, 0.45)
		stars.add_child(s)
	for g in def.goals:
		var item := row()
		item.add_child(GoalIcon.new(g, def.world, 56))
		item.add_child(UI.label(Levels.goal_text(g), 28, UI.INK, UI.CREAM, 4))
		var hint := Levels.goal_hint(g)
		if hint != "":
			text(hint, 23)
	text("%d moves" % def.moves, 26)
	if Save.data.best.has(str(n)):
		var best := "Best  " + UI.number(int(Save.data.best[str(n)]))
		if count < 3:
			best += "   ·   3 stars at " + UI.number(def.stars[2])
		text(best, 22)
	_boosters()
	add_button("Play!", "primary", "play", 360)


func _boosters() -> void:
	var supplies := {
		"Lantern": ["lantern_idle", "Tap the striped Lantern to clear its column."],
		"Cauldron": ["cauldron", "Tap the Cauldron to blast a three-by-three area."],
		"Crystal Ball": ["crystal_ball_idle", "Swipe the Crystal Ball onto a tile to clear its colour."],
	}
	var idle := StyleBoxFlat.new()
	idle.bg_color = Color("f3e7dc")
	idle.set_corner_radius_all(14)
	idle.set_content_margin_all(6)
	var selected := idle.duplicate()
	selected.bg_color = UI.MINT
	selected.border_color = UI.PLUM
	selected.set_border_width_all(3)
	var help: Label
	var choices := ButtonGroup.new()
	choices.allow_unpress = true
	for item: String in Board.BOOSTERS:
		var count := Save.booster_count(item)
		if count <= 0:
			continue
		if choices.get_buttons().is_empty():
			help = text("Choose one to start with a power-up on the board.", 23)
		var choice := Button.new()
		choice.toggle_mode = true
		choice.icon = Art.tex("board/specials/" + String(supplies[item][0]))
		choice.expand_icon = true
		choice.add_theme_constant_override("icon_max_width", 56)
		for state in ["normal", "hover"]:
			choice.add_theme_stylebox_override(state, idle)
		for state in ["pressed", "hover_pressed"]:
			choice.add_theme_stylebox_override(state, selected)
		choice.text = "%s  ×%d" % [item, count]
		choice.custom_minimum_size = Vector2(300, 64)
		choice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		choice.button_group = choices
		choice.add_theme_font_size_override("font_size", 26)
		for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
			choice.add_theme_color_override(state, UI.INK)
		choice.add_theme_constant_override("outline_size", 0)
		choice.toggled.connect(func(on: bool):
			if on:
				booster = item
				help.text = supplies[item][1]
			elif booster == item:
				booster = ""
				help.text = "Choose one to start with a power-up on the board.")
		box.add_child(choice)
