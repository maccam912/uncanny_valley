class_name PiggyPopup
extends Modal
## The piggy is a coin reserve. Opening its latch cannot witness a leaf.

const CRACK_AT := 150


func build() -> void:
	width = 600
	var coins := int(Save.data.piggy)
	title("Piggy Bank", 46)
	var art := "ui/piggy_bank/full" if coins >= CRACK_AT else "ui/piggy_bank/empty"
	image(art, Vector2(300, 300))
	text("%s coins saved" % UI.number(coins), 30)
	if Save.current_world() >= 3:
		text("“I tried the piggy latch on a closed leaf once. All I got was coins.”", 24)
	else:
		text("Winning fills the bank. Crack it at %d coins to collect the lot." % CRACK_AT, 23)
	if coins >= CRACK_AT:
		add_button("Crack it!", "primary", "crack", 320)
	else:
		var b := UI.button("Crack it! (%d)" % CRACK_AT, "disabled", 320)
		b.disabled = true
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)
	add_button("Later", "secondary", null, 320)


func finish(value) -> void:
	if closing:
		return
	if value == "crack" and Save.data.ending == "" and int(Save.data.piggy) >= CRACK_AT:
		Save.data.coins = int(Save.data.coins) + int(Save.data.piggy)
		Save.data.piggy = 0
		Save.data.piggy_cracks = int(Save.data.piggy_cracks) + 1
		Sfx.play("piggy_crack")
		Sfx.play("coin", 1.0, -2.0)
		Save.say_yes("piggy_bank")
	super.finish(value)
