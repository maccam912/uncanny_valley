extends Control
## Terms. At first launch: the real, short ones. From World 4, "We've updated
## our Terms," and the binding is at the bottom, in plain language.

const SHORT := """[b]Terms of Play[/b]

1. Uncanny Valley is free. There are no purchases, no real ads and no account.

2. Your progress is saved on this device only. Nothing is sent anywhere.

3. "Lives," "coins," "ads" and "offers" in the game are part of the story. None of them cost anything.

4. You can delete your save at any time by uninstalling the game.

5. Please take breaks."""

const UPDATED := """[b]Untranslated strings found[/b]

[i]Nibs put these in the Terms field. It was the only box that took the old alphabet.[/i]

[b]I   FOLIA XXX[/b]
Thirty leaves in the binding. The computer calls them records. Each time you finish a different board, one record closes.

[b]II   SIGNA TRIA[/b]
On each leaf three like marks must vanish together. The marks may take any shape. A candle with a smile qualifies as a mark.

[b]III   MANUS ALTERA[/b]
An outside hand must set them in motion freely. A hand drawn on a screen has the same address as its maker. Its signature fails.

[b]Margin note[/b]
I spent a very long time teaching a machine what a hand was. Then I saw somebody playing a game on the bus. They were already doing the right thing.

Your copy has counted {matches} matches."""


var updated := false
var _next := "splash"
var _scroll: ScrollContainer
var _accept: Button
var _read_to_end := false


func _ready() -> void:
	var params: Dictionary = get_meta("params", {})
	updated = bool(params.get("updated", false))
	_next = String(params.get("next", "map" if updated else "splash"))
	var bg := ColorRect.new()
	bg.color = Color("fbf3ea") if not updated else Color("f3ece4")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 44
	col.offset_right = -44
	col.offset_top = 70
	col.offset_bottom = -50
	col.add_theme_constant_override("separation", 24)
	add_child(col)
	var mark := UI.texture_rect("screens/wordmark", Vector2(0, 150))
	col.add_child(mark)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	# Let drags that start on a paragraph reach the outer ScrollContainer.
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_override("normal_font", Art.get_font("body"))
	text.add_theme_font_override("bold_font", Art.get_font("body_bold"))
	text.add_theme_font_override("italics_font", Art.get_font("body"))
	text.add_theme_font_size_override("normal_font_size", 28)
	text.add_theme_font_size_override("bold_font_size", 32)
	text.add_theme_font_size_override("italics_font_size", 26)
	text.add_theme_color_override("default_color", UI.INK)
	var body := UPDATED if updated else SHORT
	text.text = body.replace("{matches}", UI.number(int(Save.data.match_total)))
	if updated:
		text.append_text("\n\n")
		for ch in "the other hand.":
			if ch == " ":
				text.add_text("   ")
			else:
				text.add_image(Art.tex(Art.glyph_path(ch)), 32, 32)
	_scroll.add_child(text)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	if updated:
		var no := UI.button("Not now", "secondary", 280)
		no.pressed.connect(_decline)
		row.add_child(no)
	_accept = UI.button("Keep translation" if updated else "Accept", "primary", 300)
	_accept.pressed.connect(_accept_terms)
	row.add_child(_accept)
	if updated:
		Sfx.music("")
		Sfx.ambience("amb_room")


func _on_scrolled(v: float) -> void:
	var bar := _scroll.get_v_scroll_bar()
	if v >= bar.max_value - bar.page - 8 and not _read_to_end:
		_read_to_end = true
		if updated:
			Sfx.play("breath", 1.0, -10.0)


func _accept_terms() -> void:
	if updated:
		Save.data.terms_updated_accepted = true
		Save.say_yes("terms_update")
	else:
		Save.data.terms_accepted = true
	Save.save_game()
	App.app.go(_next)


func _decline() -> void:
	Save.say_no("terms_update")
	Save.save_game()
	App.app.go(_next)


func on_back() -> void:
	if updated:
		_decline()
	else:
		get_tree().quit()
