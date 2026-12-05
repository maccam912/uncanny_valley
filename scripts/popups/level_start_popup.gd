class_name LevelStartPopup
extends Modal
## "Level 12" card with goals, best stars and a big Play button.

var n := 1
var ending := ""
var booster := ""


func build() -> void:
	width = 600
	var def := Levels.get_level(n) if ending == "" else Levels.postgame_level(n, ending)
	title("Level " + Levels.label(n) if ending == "" else Levels.postgame_title(ending, n), 54)
	var sub := UI.label(Levels.WORLD_NAMES[def.world - 1], 24, UI.LILAC, UI.PLUM, 6)
	box.add_child(sub)
	var stars := row()
	var count := Save.stars_for(n) if ending == "" else int(Save.data.postgame_stars.get(str(n), 0))
	for i in 3:
		var s := UI.texture_rect("ui/results/star", Vector2(70, 70))
		s.modulate = Color.WHITE if i < count else Color(0.4, 0.35, 0.45, 0.45)
		stars.add_child(s)
	var goals := row()
	goals.add_theme_constant_override("separation", 30)
	for g in def.goals:
		var item := VBoxContainer.new()
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		if g.type == "score":
			item.add_child(UI.texture_rect("ui/controls/score", Vector2(80, 80)))
			item.add_child(UI.label(UI.number(g.target), 30, UI.CREAM, UI.PLUM, 8))
		else:
			item.add_child(UI.tex_rect(Art.tile(g.kind), Vector2(80, 80)))
			item.add_child(UI.label("× %d" % g.count, 30, UI.CREAM, UI.PLUM, 8))
		goals.add_child(item)
	text("%d moves" % def.moves, 26)
	if ending == "" and Save.data.get("best", {}).has(str(n)):
		text("Best: " + UI.number(int(Save.data.best[str(n)])), 22)
	if ending == "":
		if int(Save.data.precracked_level) == n:
			text("I opened this one for you.", 24)
		_boosters()
	add_button("Play!", "primary", "play", 360)


func _boosters() -> void:
	var choices := ButtonGroup.new()
	choices.allow_unpress = true
	for item: String in Board.BOOSTERS:
		var count := Save.booster_count(item)
		if count <= 0:
			continue
		if choices.get_buttons().is_empty():
			text("Bring a booster?", 24)
		var choice := CheckBox.new()
		choice.text = "%s  ×%d" % [item, count]
		choice.custom_minimum_size = Vector2(300, 64)
		choice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		choice.button_group = choices
		choice.toggled.connect(func(on: bool):
			if on:
				booster = item
			elif booster == item:
				booster = "")
		box.add_child(choice)
