extends Node
## Audio: pooled one-shots, crossfading music, Nibs's voice, haptics, and the
## audio glitches (pitch drift, missing bars, the reversed stem, dead silence).

const BUSES := ["Music", "Sfx", "Voice", "Taps"]
const POOL := 18

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _rev: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _amb2: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _babble: AudioStreamPlayer
var current_music := ""
var world_pitch := 1.0  # The match chime drifts lower every world from W3.
var _silenced := false
var _bar_skip_until := 0.0
var _music_generation := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	var music_bus := AudioServer.get_bus_index("Music")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 900
	AudioServer.add_bus_effect(music_bus, lp, 0)
	AudioServer.set_bus_effect_enabled(music_bus, 0, false)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_pool.append(p)
	_music_a = _player("Music")
	_music_b = _player("Music")
	_rev = _player("Music")
	_amb = _player("Music")
	_amb2 = _player("Music")
	_voice = _player("Voice")
	_babble = _player("Voice")
	apply_volumes()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func apply_volumes() -> void:
	var s: Dictionary = Save.data.settings
	_set_bus("Music", float(s.get("music", 0.8)))
	_set_bus("Sfx", float(s.get("sfx", 1.0)))
	_set_bus("Taps", float(s.get("sfx", 1.0)))
	_set_bus("Voice", float(s.get("voice", 1.0)))


func _set_bus(name: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(i, linear <= 0.001 or (_silenced and name != "Taps"))


func stream(name: String) -> AudioStream:
	if Save.test_mode:
		return null  # Tests run silent.
	if _streams.has(name):
		return _streams[name]
	var s: AudioStream = null
	for folder in ["sfx", "voice", "music"]:
		var path := "res://assets/audio/%s/%s.mp3" % [folder, name]
		if ResourceLoader.exists(path):
			s = load(path)
			break
	_streams[name] = s
	return s


func play(name: String, pitch := 1.0, db := 0.0, bus := "Sfx") -> AudioStreamPlayer:
	var s := stream(name)
	if s == null:
		return null
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stop()
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.1, 4.0)
	p.volume_db = db
	p.bus = bus
	p.play()
	return p


func tap() -> void:
	## The player's own taps. They survive dead silence.
	play("tap", randf_range(0.96, 1.06), -4.0, "Taps")


func chime(step: int) -> void:
	## Cascade chain: rising steps of the match chime, drifted lower each world.
	var semis := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
	var st: int = semis[clampi(step, 0, semis.size() - 1)]
	play("chime", world_pitch * pow(2.0, st / 12.0), -3.0)


func voice(name: String, pitch := 1.0) -> void:
	var s := stream(name)
	if s == null:
		return
	_babble.stop()
	_voice.stream = s
	_voice.pitch_scale = pitch
	_voice.play()


func babble(world: int) -> void:
	if world >= 6:
		return  # No babble and no Nibs voice in World 6.
	var pick := "babble%d" % randi_range(1, 3)
	var pitch := randf_range(1.02, 1.18) - 0.04 * (world - 1)
	var s := stream(pick)
	if s == null:
		return
	if not _voice.playing:
		_babble.stream = s
		_babble.pitch_scale = pitch
		_babble.play()


func shutdown() -> void:
	## Lets go of every stream (tests call this so nothing is held at exit).
	for c in get_children():
		if c is AudioStreamPlayer:
			c.stop()
			c.stream = null
	_streams.clear()
	current_music = ""


func stop_voice() -> void:
	_voice.stop()
	_babble.stop()


func music(name: String, fade := 0.8) -> void:
	if name == current_music:
		return
	current_music = name
	_music_generation += 1
	var s := stream(name) if name != "" else null
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	if old.playing:
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -40.0, fade)
		tw.tween_callback(old.stop)
	if s != null:
		if s is AudioStreamMP3:
			s.loop = true
		_music_a.stream = s
		_music_a.volume_db = -30.0
		_music_a.pitch_scale = 1.0
		_music_a.play()
		create_tween().tween_property(_music_a, "volume_db", 0.0, fade)


func music_pitch(p: float) -> void:
	_music_a.pitch_scale = p


func reversed_underlay(on: bool, name := "w5_reversed") -> void:
	## World 5: the loop plays backwards underneath itself.
	if on:
		var s := stream(name)
		if s == null:
			return
		if s is AudioStreamMP3:
			s.loop = true
		if _rev.stream != s or not _rev.playing:
			_rev.stream = s
			_rev.volume_db = -14.0
			_rev.play()
	else:
		_rev.stop()


func ambience(name: String, second := "", second_db := -40.0) -> void:
	for pair in [[_amb, name], [_amb2, second]]:
		var p: AudioStreamPlayer = pair[0]
		var n: String = pair[1]
		if n == "":
			p.stop()
			continue
		var s := stream(n)
		if s == null:
			continue
		if s is AudioStreamMP3:
			s.loop = true
		if p.stream != s or not p.playing:
			p.stream = s
			p.play()
	_amb.volume_db = -10.0
	_amb2.volume_db = second_db


func skip_bar(repeat_sample := false) -> void:
	## The music buffer loses a bar. Later, a clipped sample fills the gap.
	if not _music_a.playing or Time.get_ticks_msec() < _bar_skip_until:
		return
	var bar: float = {"w3": 2.4, "w4": 3.0, "w5": 3.0, "w6": 3.0}.get(current_music, 0.0)
	if bar == 0.0:
		return
	var p := _music_a
	var generation := _music_generation
	var position := p.get_playback_position() + AudioServer.get_time_since_last_mix()
	var lead := bar - fmod(position, bar)
	_bar_skip_until = Time.get_ticks_msec() + (lead + bar + 1.0) * 1000.0
	await get_tree().create_timer(lead).timeout
	if generation != _music_generation or not p.playing:
		return
	# Leave the transport running: the missing measure really disappears.
	var db := p.volume_db
	p.volume_db = -80.0
	if repeat_sample:
		play("lowres", 0.72, -7.0)
	await get_tree().create_timer(bar).timeout
	if generation == _music_generation:
		p.volume_db = db


func dead_silence(seconds: float) -> void:
	## Everything cuts but the player's own taps.
	_silenced = true
	apply_volumes()
	await get_tree().create_timer(seconds, true, false, true).timeout
	_silenced = false
	apply_volumes()


func silence(on: bool) -> void:
	_silenced = on
	apply_volumes()


func muffle(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, on)


func vibrate(ms: int, amplitude := 0.6) -> void:
	if not bool(Save.setting("haptics")):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


func heartbeat_buzz() -> void:
	vibrate(70, 0.7)
	await get_tree().create_timer(0.18).timeout
	vibrate(110, 0.9)
