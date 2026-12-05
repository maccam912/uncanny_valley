class_name PiggyPopup
extends Modal
## The piggy bank fills with coins as you win. From World 3 the piggy bank is a
## seal, and cracking it pays out and breaks a seal early.

const CRACK_AT := 150


func build() -> void:
	width = 600
	var seal: bool = Save.current_world() >= 3 and Save.data.get("ending", "") != "out"
	var coins := int(Save.data.piggy)
	title("Piggy Bank", 46)
	var art := "ui/piggy_bank/seal" if seal else ("ui/piggy_bank/full" if coins >= CRACK_AT else "ui/piggy_bank/empty")
	image(art, Vector2(300, 300))
	text("%s coins saved" % UI.number(coins), 30)
	if seal:
		text("Crack it open for all of them! (It's only a little seal.)", 22)
	else:
		text("Win levels to fill it up, then crack it open!", 22)
	if coins >= CRACK_AT:
		var b := add_button("Crack it!", "primary", "crack", 320)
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
		var seal: bool = Save.current_world() >= 3 and Save.data.get("ending", "") != "out"
		Save.data.coins = int(Save.data.coins) + int(Save.data.piggy)
		Save.data.piggy = 0
		Save.data.piggy_cracks = int(Save.data.piggy_cracks) + 1
		Sfx.play("piggy_crack")
		Sfx.play("coin", 1.0, -2.0)
		if seal:
			Save.data.extra_seals_broken = int(Save.data.extra_seals_broken) + 1
			Sfx.play("seal_crack", 0.8, -2.0)
			App.app.toast("A seal broke.", UI.CREAM, 1.4)
		Save.say_yes("piggy_bank")
	super.finish(value)
