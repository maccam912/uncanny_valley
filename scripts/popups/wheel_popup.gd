class_name WheelPopup
extends Modal
## Lucky wheel. From World 3 the slices fade to blank one at a time until a
## single slice is left, and it always lands there.

const PRIZES := [["50", 50], ["Life", 0], ["100", 100], ["25", 25], ["Lantern", 0], ["200", 200], ["Life", 0], ["75", 75]]
const LAST := 5  # the slice that survives

var _wheel: Control
var _disc: TextureRect
var _labels: Array = []
var _spin: Button
var _dismiss: Button
var _prize_label: Label
var _spinning := false
var _blank := 0
var _last_tick := 0
var prize_rng := RandomNumberGenerator.new()


func build() -> void:
	width = 640
	var world := Save.current_world()
	var haunted: bool = world >= 3 and Save.data.get("ending", "") != "out"
	if haunted:
		_blank = clampi(1 + maxi(0, int(Save.data.unlocked) - (2 * Levels.PER_WORLD + 1)) / 3, 0, 7)
	title("Lucky Wheel!", 48)
	_wheel = Control.new()
	_wheel.custom_minimum_size = Vector2(460, 480)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_wheel)
	_disc = UI.texture_rect("ui/lucky_wheel/wheel", Vector2(440, 440))
	_disc.position = Vector2(10, 30)
	_disc.pivot_offset = Vector2(220, 220)
	_wheel.add_child(_disc)
	var order := _fade_order()
	for i in 8:
		if order.find(i) < _blank:
			_blank_slice(i)
	for i in 8:
		var a := deg_to_rad(-90.0 + 22.5 + 45.0 * i)
		var l := UI.label(PRIZES[i][0], 26, UI.CREAM, UI.PLUM, 8)
		l.size = Vector2(120, 40)
		l.pivot_offset = Vector2(60, 20)
		l.position = Vector2(220, 220) + Vector2(cos(a), sin(a)) * 140.0 - Vector2(60, 20)
		l.rotation = a + PI / 2.0
		_disc.add_child(l)
		_labels.append(l)
		if order.find(i) < _blank:
			l.text = ""
	var ptr := UI.texture_rect("ui/lucky_wheel/pointer", Vector2(80, 80))
	ptr.position = Vector2(190, -6)
	_wheel.add_child(ptr)
	if Save.ritual_ready(Save.data.wheel_last):
		_spin = UI.button("Spin!", "primary", 300)
		_spin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_spin.pressed.connect(_do_spin)
		box.add_child(_spin)
		_prize_label = text("", 30)
		_prize_label.custom_minimum_size.y = _spin.custom_minimum_size.y
		_prize_label.hide()
		_dismiss = add_button("Not today", "secondary", "no", 300)
	else:
		text(Save.ritual_wait_text(Save.data.wheel_last), 26)
		_dismiss = add_button("Close", "secondary", null, 300)


func _fade_order() -> Array:
	var o := [0, 2, 4, 6, 1, 3, 7, 5]
	return o


func _blank_slice(i: int) -> void:
	var shade := Polygon2D.new()
	var pts := PackedVector2Array([Vector2(220, 220)])
	for k in 9:
		var a := deg_to_rad(-90.0 + 45.0 * i + 45.0 * k / 8.0)
		pts.append(Vector2(220, 220) + Vector2(cos(a), sin(a)) * 196.0)
	shade.polygon = pts
	shade.color = Color(0.93, 0.9, 0.88)
	_disc.add_child(shade)


func _do_spin() -> void:
	if closing or _spin == null or _spin.disabled or not Save.ritual_ready(Save.data.wheel_last):
		return
	_spinning = true
	_spin.disabled = true
	_spin.text = "Spinning…"
	_dismiss.text = "Close"
	Save.data.wheel_last = Save.ritual_stamp()
	Save.data.wheel_spins = int(Save.data.wheel_spins) + 1
	var target: int
	if _blank > 0:
		target = LAST
	else:
		target = prize_rng.randi_range(0, PRIZES.size() - 1)
	# The spin and its prize are one saved choice, even if the player closes the wheel mid-spin.
	var prize: Array = PRIZES[target]
	var message: String
	match prize[0]:
		"Life":
			Save.refresh_lives()
			message = "Hearts are full!" if int(Save.data.lives) == 5 else "+1 life!"
			Save.data.lives = mini(5, int(Save.data.lives) + 1)
		"Lantern":
			Save.grant_booster("Lantern")
			message = "Lantern booster!"
		_:
			Save.data.coins = int(Save.data.coins) + int(prize[1])
			message = "+%d coins!" % int(prize[1])
	Save.say_yes("wheel")
	# Slice i is centred at -90+22.5+45i degrees; the pointer is at -90.
	var land := -(22.5 + 45.0 * target) + randf_range(-14.0, 14.0)
	var final := deg_to_rad(360.0 * 6 + land)
	var tw := create_tween()
	tw.tween_property(_disc, "rotation", final, 4.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tw.finished
	_spinning = false
	if closing:
		return
	Sfx.play("wheel_land")
	var l: Label = _labels[target]
	l.pivot_offset = l.size / 2.0
	var bump := l.create_tween()
	bump.tween_property(l, "scale", Vector2(1.5, 1.5), 0.15)
	bump.tween_property(l, "scale", Vector2.ONE, 0.3)
	if _blank > 0 and target == LAST:
		message += "\nThat one again. Congratulations!" if _blank >= 7 else "\nOops. You can keep the prize!"
	if int(prize[1]) > 0:
		Sfx.play("coin")
	_spin.hide()
	_prize_label.text = message
	_prize_label.show()


func finish(value) -> void:
	if not closing and value == "no" and _spin != null and not _spin.disabled and Save.ritual_ready(Save.data.wheel_last):
		Save.data.wheel_last = Save.ritual_stamp()
		Save.say_no("wheel")
	super.finish(value)


func _process(_delta: float) -> void:
	if not _spinning or _disc == null:
		return
	var slice := int(floor(rad_to_deg(_disc.rotation) / 45.0))
	if slice != _last_tick:
		_last_tick = slice
		Sfx.play("wheel_tick", randf_range(0.95, 1.08), -8.0)
