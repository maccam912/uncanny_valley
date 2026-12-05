class_name LevelStartPopup
extends Modal
## "Level 12" card with goals, best stars and a big Play button.

var n := 1


func build() -> void:
	width = 600
	var def := Levels.get_level(n)
	title("Level " + Levels.label(n), 54)
	var sub := UI.label(Levels.WORLD_NAMES[def.world - 1], 24, UI.LILAC, UI.PLUM, 6)
	box.add_child(sub)
	var stars := row()
	for i in 3:
		var s := UI.texture_rect("ui/results/star", Vector2(70, 70))
		s.modulate = Color.WHITE if i < Save.stars_for(n) else Color(0.4, 0.35, 0.45, 0.45)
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
	if Save.data.get("best", {}).has(str(n)):
		text("Best: " + UI.number(int(Save.data.best[str(n)])), 22)
	add_button("Play!", "primary", "play", 360)
