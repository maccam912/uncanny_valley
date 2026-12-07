class_name CharmBook
extends Modal
## The Charm Book: nine recovered characters from the witness clause.

func build() -> void:
	width = 680
	title("Charm Book", 46)
	var have: String = Save.data.letters
	var page := Control.new()
	page.custom_minimum_size = Vector2(640, 400)
	box.add_child(page)
	var open := UI.texture_rect("ui/charms/book_open", Vector2(640, 400))
	page.add_child(open)
	var word := Levels.CHARM_WORD
	# Two pages: OTHER | HAND
	for i in word.length():
		var left := i < 5
		var col := i if left else i - 5
		var per_row := 5 if left else 4
		var x0 := 70.0 if left else 340.0
		var row := 0 if left else col / per_row
		var cx := col % per_row
		var x := x0 + cx * 50.0 + (0 if left else 10)
		var y := 150.0 + row * 70.0 if not left else 170.0
		var slot := Control.new()
		slot.position = Vector2(x, y)
		slot.size = Vector2(48, 48)
		page.add_child(slot)
		var bgc := ColorRect.new()
		bgc.color = Color(0.55, 0.4, 0.3, 0.18)
		bgc.size = Vector2(46, 46)
		slot.add_child(bgc)
		if i < have.length():
			var lt := UI.texture_rect("board/charms/letter_" + word[i].to_lower(), Vector2(46, 46))
			slot.add_child(lt)
	if have.length() >= word.length():
		text("OTHER HAND", 36)
		text("“That was the part I couldn’t translate. It means yours.”", 25)
		Sfx.play("creak", 1.0, -4.0)
	else:
		text("%d of %d charms found. Keep matching!" % [have.length(), word.length()], 24)
	add_button("Close", "secondary", null, 280)
