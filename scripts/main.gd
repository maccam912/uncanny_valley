class_name App
extends Control
## Root of the game: routes between screens, owns the popup, toast, glitch and
## fade layers, and handles the phone's lifecycle (back button, backgrounding).

signal screen_beat_finished

static var app: App

const SCREEN_BEAT_SECONDS := {"paper_lift": 1.45, "borrowed_blink": 1.15, "screen_seam": 1.95}

var screen: Control
var screen_name := ""
var popup_root: Control
var toast_root: Control
var glitch_rect: ColorRect
var glitch_mat: ShaderMaterial
var display_signal := preload("res://scripts/view/display_signal.gd").new()
var fade: ColorRect
var args := {}
var _glitch_tween: Tween
var _persistent_tint := 0.0
var _busy := false
var _suspended := false
var _unfocused := false


func _ready() -> void:
	app = self
	get_tree().root.theme = UI.make_theme()
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	_parse_args()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("f7dff0")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var popups := CanvasLayer.new()
	popups.layer = 10
	add_child(popups)
	popup_root = Control.new()
	popup_root.theme = UI.make_theme()
	popup_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popups.add_child(popup_root)
	toast_root = Control.new()
	toast_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popups.add_child(toast_root)

	var glitch_layer := CanvasLayer.new()
	glitch_layer.layer = 50
	add_child(glitch_layer)
	glitch_rect = ColorRect.new()
	glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch_mat = ShaderMaterial.new()
	glitch_mat.shader = load("res://scripts/shaders/glitch.gdshader")
	glitch_rect.material = glitch_mat
	glitch_rect.visible = false
	glitch_layer.add_child(glitch_rect)

	add_child(display_signal)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 60
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	fade_layer.add_child(fade)

	Save.data.sessions = int(Save.data.get("sessions", 0)) + 1
	Save.refresh_lives()
	print("Uncanny Valley | ready")
	if Save.test_mode and not args.has("screen") and not args.has("level"):
		return
	go(_first_screen(), {}, false)


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
		elif a.begins_with("--"):
			args[a.substr(2)] = "1"
	if args.has("reset"):
		Save.reset_all()
	if args.has("unlock"):
		# Debug: pretend every level before this one is cleared.
		var to := clampi(int(args.unlock), 1, Levels.COUNT)
		for n in range(1, to):
			if not Save.is_cleared(n):
				Save.data.cleared.append(n)
				Save.data.stars[str(n)] = 3
		Save.data.unlocked = to
		Save.data.warning_seen = true
		Save.data.terms_accepted = true
		if Save.data.name == "":
			Save.data.name = "Tester"
		var letters := ""
		for i in Levels.CHARM_LEVELS.size():
			if Levels.CHARM_LEVELS[i] < to:
				letters += Levels.CHARM_WORD[i]
		Save.data.letters = letters
		Save.save_game()


func _first_screen() -> String:
	if args.has("level"):
		return "level"
	if args.has("screen"):
		return args.screen
	return startup_screen()


func _terminal_screen() -> String:
	if Save.release_pending() or (Save.data.ending == "out" and Save.data.out_epilogue_pending):
		return "ending"
	if Save.data.ending != "":
		return "missing"
	return ""


func startup_screen() -> String:
	var terminal := _terminal_screen()
	if terminal != "":
		return terminal
	if not ProjectSettings.get_setting("playtest/skip_startup_notices", false):
		if not Save.data.warning_seen:
			return "warning"
		if not Save.data.terms_accepted:
			return "terms"
	return "splash"


func go(name: String, params := {}, with_fade := true) -> void:
	if _busy:
		return
	# Resolve the saved state for every route, including links left open in an
	# older build and command-line screen shortcuts.
	var terminal := _terminal_screen()
	if terminal != "":
		name = terminal
		params = {}
	elif name in ["ending", "finale", "missing"]:
		name = "map"
	if name in ["ending", "missing"] and name == screen_name and not Save.release_pending():
		return
	_busy = true
	if name == "level" and not params.has("n"):
		params["n"] = int(args.get("level", Save.data.unlocked))
	if with_fade:
		var tw := create_tween()
		tw.tween_property(fade, "modulate:a", 1.0, 0.22)
		await tw.finished
	_stop_screen_beat()
	set_persistent_tint(0.0)
	for c in popup_root.get_children() + toast_root.get_children():
		c.queue_free()
	if screen != null:
		screen.queue_free()
		screen = null
	var script_path := "res://scripts/screens/%s.gd" % name
	var s: Control = load(script_path).new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.set_meta("params", params)
	screen_name = name
	screen = s
	var page := 0
	if name == "level":
		page = clampi(int(params.n), 1, Levels.COUNT)
	elif name == "map":
		page = clampi(int(Save.data.unlocked), 1, Levels.COUNT)
	display_signal.set_page(page, name == "map")
	add_child(s)
	move_child(s, 1)
	if with_fade:
		var tw2 := create_tween()
		tw2.tween_property(fade, "modulate:a", 0.0, 0.3)
	_busy = false


func open_popup(p: Control) -> Control:
	if screen_name in ["ending", "missing"]:
		p.queue_free()
		return p
	_stop_screen_beat()
	popup_root.add_child(p)
	return p


func has_popup() -> bool:
	for c in popup_root.get_children():
		if not c.is_queued_for_deletion():
			return true
	return false


func is_foreground_screen(owner_screen: Control) -> bool:
	return (screen == owner_screen and not _busy and not _suspended and not _unfocused
		and not get_tree().paused and not has_popup() and not screen_beat_active())


func toast(text: String, color := UI.CREAM, hold := 1.6, y := 0.22) -> void:
	if screen_name in ["ending", "missing"]:
		return
	var l := UI.label(text, 40, color, UI.PLUM, 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	toast_root.add_child(l)
	await get_tree().process_frame
	if not is_instance_valid(l) or l.is_queued_for_deletion():
		return
	l.position = Vector2((size.x - l.size.x) / 2.0, size.y * y)
	l.pivot_offset = l.size / 2.0
	UI.pop_in(l)
	var tw := l.create_tween()
	tw.tween_interval(hold)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------ glitches

func start_decoder_cycle() -> void:
	display_signal.start_play()


func decoder_dropout(n: int) -> void:
	await display_signal.dropout(n)


func decoder_readable() -> bool:
	return display_signal.readable()


func screen_beat_active() -> bool:
	return glitch_rect.material != glitch_mat


func _stop_screen_beat() -> void:
	if screen_beat_active():
		_glitch_tween.kill()
		_restore_tint()


func play_screen_beat(beat: String, contact := Vector2(0.5, 0.5)) -> bool:
	if not SCREEN_BEAT_SECONDS.has(beat) or Save.data.ending != "" or Save.beat_seen(beat):
		return false
	if Save.setting("reduce_flash") or _suspended or _unfocused or screen_beat_active():
		return false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/shaders/%s.gdshader" % beat)
	if beat != "paper_lift":
		mat.set_shader_parameter("contact", contact)
	if _glitch_tween and _glitch_tween.is_valid():
		_glitch_tween.kill()
	glitch_rect.material = mat
	glitch_rect.show()
	Save.mark_beat(beat)
	_glitch_tween = create_tween()
	_glitch_tween.tween_method(func(p: float): mat.set_shader_parameter("phase", p), 0.0, 1.0, SCREEN_BEAT_SECONDS[beat])
	_glitch_tween.tween_callback(_restore_tint)
	return true


func glitch(kind: String, seconds := 0.4, strength := 1.0) -> void:
	if bool(Save.setting("reduce_flash")) or screen_beat_active():
		# Keep the scripted sound and persistent world tint, not the flash.
		return
	# Ambient cues and rewind effects can join a decoder burst. Keep the
	# intervening board time available to read and plan a move.
	if kind in ["lowres", "tear"] and display_signal.in_play and display_signal.page >= 9 and decoder_readable():
		return
	if _glitch_tween and _glitch_tween.is_valid():
		_glitch_tween.kill()
	glitch_rect.visible = true
	glitch_mat.set_shader_parameter("screen_size", size)
	glitch_mat.set_shader_parameter("time_seed", randf() * 100.0)
	var p := {"block": 1.0, "aberration": 0.0, "true_palette": 0.0, "jitter": 0.0, "vignette": 0.0}
	match kind:
		"lowres":
			p.block = lerpf(6.0, 18.0, strength)
			p.true_palette = 0.25 * strength
		"palette":
			p.true_palette = 0.85 * strength
			p.vignette = 0.6
		"tear":
			p.jitter = 0.08 * strength
			p.aberration = 6.0 * strength
		"crash":
			p.jitter = 0.2
			p.aberration = 14.0
			p.block = 4.0
	p.true_palette = maxf(p.true_palette, _persistent_tint)
	p.vignette = maxf(p.vignette, _persistent_tint)
	for k in p.keys():
		glitch_mat.set_shader_parameter(k, p[k])
	_glitch_tween = create_tween()
	_glitch_tween.tween_interval(seconds)
	_glitch_tween.tween_callback(_restore_tint)


func set_persistent_tint(amount: float) -> void:
	## World 6: the true palette shows through everything a little.
	_persistent_tint = amount
	if _glitch_tween and _glitch_tween.is_valid():
		_glitch_tween.kill()
	_restore_tint()


func _restore_tint() -> void:
	var finished_beat := screen_beat_active()
	glitch_rect.material = glitch_mat
	glitch_rect.visible = _persistent_tint > 0.0
	if glitch_rect.visible:
		glitch_mat.set_shader_parameter("screen_size", size)
		glitch_mat.set_shader_parameter("block", 1.0)
		glitch_mat.set_shader_parameter("aberration", 0.0)
		glitch_mat.set_shader_parameter("jitter", 0.0)
		glitch_mat.set_shader_parameter("true_palette", _persistent_tint)
		glitch_mat.set_shader_parameter("vignette", _persistent_tint)
	if finished_beat:
		if display_signal.in_play:
			display_signal.start_play()
		screen_beat_finished.emit()


func black(alpha: float, seconds := 0.0) -> void:
	if seconds <= 0.0:
		fade.modulate.a = alpha
		return
	create_tween().tween_property(fade, "modulate:a", alpha, seconds)


# ------------------------------------------------------------ lifecycle

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_leaving()
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			var was_away := _suspended or _unfocused
			match what:
				NOTIFICATION_APPLICATION_PAUSED: _suspended = true
				NOTIFICATION_APPLICATION_RESUMED: _suspended = false
				NOTIFICATION_APPLICATION_FOCUS_OUT: _unfocused = true
				NOTIFICATION_APPLICATION_FOCUS_IN: _unfocused = false
			if not was_away and (_suspended or _unfocused):
				_leaving()
			elif was_away and not (_suspended or _unfocused) and screen != null and screen.has_method("on_resume"):
				screen.on_resume()


func _leaving() -> void:
	if is_instance_valid(glitch_rect):
		_stop_screen_beat()
	Save.data.last_played = int(Time.get_unix_time_from_system())
	if screen != null and screen.has_method("on_background"):
		screen.on_background()
	Save.save_game()


func _on_back() -> void:
	if has_popup():
		var top: Control = popup_root.get_child(popup_root.get_child_count() - 1)
		if top.has_method("close"):
			top.close()
		return
	if screen != null and screen.has_method("on_back"):
		screen.on_back()
	else:
		_leaving()
		get_tree().quit()


func _exit_tree() -> void:
	Art._decode_materials.clear()
