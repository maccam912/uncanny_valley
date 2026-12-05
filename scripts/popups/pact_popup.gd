class_name PactPopup
extends Modal
## The Pact Pass: a season pass with free tiers that read like contract clauses.
## The last tier's reward is "Out."

const TIERS := [
	["Clause 1. The Holder agrees to keep playing.", "50 coins"],
	["Clause 2. The Holder's matches are given freely.", "A Lantern"],
	["Clause 3. The Holder's name may be spoken aloud.", "An extra life"],
	["Clause 4. The Holder's hours are not returned.", "A bottled hour"],
	["Clause 5. The Holder will hold the phone face up.", "A song"],
	["Clause 6. Upon the final seal, the Bearer is released.", "Out."],
]


func build() -> void:
	width = 660
	title("Pact Pass", 48, UI.GOLD)
	text("Season rewards. All tiers free!", 24)
	var have := int(Save.data.pact_tiers)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	box.add_child(list)
	for i in TIERS.size():
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		var badge := UI.texture_rect("ui/controls/pact_star", Vector2(56, 56))
		badge.modulate = Color.WHITE if i < have else Color(0.5, 0.45, 0.55, 0.8)
		r.add_child(badge)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var clause := UI.label(TIERS[i][0], 19, UI.INK, UI.PLUM, 0, "body")
		clause.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clause.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(clause)
		var reward := UI.label("Reward: " + TIERS[i][1], 22, UI.PLUM, UI.PLUM, 0)
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(reward)
		r.add_child(col)
		if i == have and i < TIERS.size() - 1:
			var claim := UI.button("Claim", "primary", 150)
			claim.custom_minimum_size = Vector2(150, 80)
			claim.add_theme_font_size_override("font_size", 26)
			claim.pressed.connect(_claim.bind(i))
			r.add_child(claim)
		elif i == TIERS.size() - 1:
			var lock := UI.label("At the door", 18, UI.BLOOD, UI.PLUM, 0)
			lock.custom_minimum_size.x = 150
			r.add_child(lock)
		list.add_child(r)
	add_button("Close", "secondary", null, 300)


func _claim(i: int) -> void:
	if closing or i != int(Save.data.pact_tiers):
		return
	Save.data.pact_tiers = i + 1
	match i:
		0:
			Save.data.coins = int(Save.data.coins) + 50
		1:
			Save.grant_booster("Lantern")
		2:
			Save.data.lives = mini(5, int(Save.data.lives) + 1)
	Save.say_yes("pact_tier_%d" % (i + 1))
	Sfx.play("claim", 0.85)
	finish("claimed")
	await closed
	var again := PactPopup.new()
	App.app.open_popup(again)
