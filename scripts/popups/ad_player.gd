class_name AdPlayer
extends Modal
## "Watch an ad." The ads are fakes made in-engine: a trailer for this very game,
## then products assembled from the binding and the app's rejected input log.
## Watching to the end counts as a yes.

const LENGTH := 9.0

var world := 1
var level_n := 1
var _t := 0.0
var _screen: TextureRect
var _caption: Label
var _bar: ProgressBar
var _close: Button
var _done := false
var _kind := "trailer"


func build() -> void:
	dismissable = false
	width = 680
	var ads_seen := int(Save.data.get("ads_watched", 0))
	if world <= 2:
		_kind = "trailer"
	elif world == 3:
		_kind = ["bottled_hour", "dream_polish", "empty_room"][ads_seen % 3]
	elif world == 4:
		_kind = ["empty_room", "dream_polish", "bottled_hour"][ads_seen % 3]
	else:
		_kind = "loopback"
	var head := UI.label("Ad", 24, UI.CREAM, UI.PLUM, 6)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(620, 420)
	frame.clip_contents = true
	box.add_child(frame)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(620, 420)
	frame.add_child(black)
	_screen = TextureRect.new()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_screen.size = Vector2(620, 420)
	_screen.pivot_offset = Vector2(310, 210)
	frame.add_child(_screen)
	match _kind:
		"trailer":
			_screen.texture = Art.tex("screens/feature_graphic")
		"bottled_hour":
			_screen.texture = Art.tex("screens/ad_bottled_hour")
		"dream_polish":
			_screen.texture = Art.tex("screens/ad_dream_polish")
		"loopback":
			_screen.texture = Art.playfield(world)
			_screen.material = Art.decode_material(world)
	_caption = UI.label("", 30, UI.CREAM, UI.WET_BLACK, 10)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.size = Vector2(600, 110)
	_caption.position = Vector2(10, 300)
	frame.add_child(_caption)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = LENGTH
	_bar.custom_minimum_size = Vector2(620, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI.GOLD
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
	_close = UI.button("Close ad", "secondary", 300)
	_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close.pressed.connect(func(): finish(_done))
	box.add_child(_close)
	if _kind == "empty_room":
		Sfx.music("")
		Sfx.ambience("amb_room")
	elif _kind == "loopback":
		Sfx.music("")


func _process(delta: float) -> void:
	if _done or closing:
		return
	_t += delta
	_bar.value = _t
	_screen.scale = Vector2.ONE * (1.0 + _t * 0.012)
	_close.text = "Close ad" if _t > 3.0 else "Ad %ds" % int(ceil(LENGTH - _t))
	var lines: Array = []
	match _kind:
		"trailer":
			lines = ["UNCANNY VALLEY", "Line up three little moons.", "Make a Lantern with four in a row.", "Tap it and light up a whole row!", "Five more moves coming up."]
		"bottled_hour":
			lines = ["BOTTLED HOUR", "Extra time for a slow computer.", "The clock gets an hour.", "You get the same frame.", "I think I sold it the minute hand."]
		"dream_polish":
			lines = ["DREAM POLISH", "A clean colour with every coat.", "Today's colour is 256.", "The box only holds 255.", "I will paint the rest by hand."]
		"empty_room":
			lines = ["Available ad space", "IMAGE BUFFER EMPTY", "I left space for an advertiser.", "Nobody could reach my address.", "I'll give you the moves anyway."]
		"loopback":
			lines = ["Playback  /  local input", "Three moons. A perfect move.", "Witness address equals author.", "Rejected. Every time.", "Five more moves. Will you try?"]
	var idx := clampi(int(_t / LENGTH * lines.size()), 0, lines.size() - 1)
	if _caption.text != lines[idx]:
		_caption.text = lines[idx]
		if _kind == "loopback":
			Sfx.babble(5)
	if _t >= LENGTH:
		_done = true
		if Save.data.ending == "":
			Save.data.ads_watched = int(Save.data.get("ads_watched", 0)) + 1
			Save.say_yes("watch_ad")
		_close.text = "Claim +5 moves"
		_close.add_theme_stylebox_override("normal", UI._pill("button_primary"))
		Sfx.play("claim")


func finish(value) -> void:
	if closing:
		return
	Sfx.music("w%d" % clampi(world, 1, 6))
	Sfx.ambience("")
	super.finish(value)
