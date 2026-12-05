extends Node
## Everything the game remembers. The consent score lives here and is never shown.

const PATH := "user://uncanny.save"
const VERSION := 1

var data := {}
var test_mode := false
var _dirty := false


func _ready() -> void:
	test_mode = OS.get_cmdline_user_args().has("--test-mode")
	if test_mode:
		data = defaults()
	else:
		load_game()


func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"warning_seen": false,
		"terms_accepted": false,
		"name": "",
		"unlocked": 1,
		"stars": {},
		"best": {},
		"cleared": [],
		"extra_seals_broken": 0,  # the piggy bank cracks one early
		"consent": 0,
		"consent_log": [],
		"declined": [],
		"match_total": 0,
		"matches_by_kind": [0, 0, 0, 0, 0, 0],
		"letters": "",
		"coins": 120,
		"boosters": {},
		"lives": 5,
		"lives_time": 0,
		"piggy": 0,
		"piggy_cracks": 0,
		"login_day": 0,
		"login_last": "",
		"offering_day": 0,
		"wheel_last": "",
		"wheel_spins": 0,
		"win_streak": 0,
		"loss_streak": 0,
		"quits": 0,
		"left_mid_level": false,
		"settings": {
			"music": 0.8, "sfx": 1.0, "voice": 1.0, "haptics": true,
			"reduce_flash": false, "skip_flip": false, "keep_door_open": true,
		},
		"ending": "",
		"endings_seen": [],
		"postgame_round": 1,
		"postgame_stars": {},
		"postgame_best_score": 0,
		"rated": false,
		"rate_stars": 0,
		"notify_asked": false,
		"notify_allowed": false,
		"note_session": 0,
		"last_note_day": "",
		"terms_updated_accepted": false,
		"pact_tiers": 0,
		"ads_watched": 0,
		"shares": 0,
		"event_hours_off": 0,
		"beats_seen": [],
		"crash_done": false,
		"sessions": 0,
		"play_seconds": 0.0,
		"last_played": 0,
		"best_score": 0,
		"finale_board": 0,
		"finale_seals": 0,
		"nibs_sulk": 0,
		"wardens": 0,
	}


func load_game() -> void:
	data = defaults()
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for k in parsed.keys():
		if k == "settings" and typeof(parsed[k]) == TYPE_DICTIONARY:
			for sk in parsed[k].keys():
				data.settings[sk] = parsed[k][sk]
		else:
			data[k] = parsed[k]
	# JSON brings numbers back as floats.
	for k in ["unlocked", "coins", "lives", "piggy", "consent", "match_total", "login_day", "offering_day", "finale_board", "finale_seals", "extra_seals_broken", "pact_tiers", "event_hours_off"]:
		data[k] = int(data[k])


func save_game() -> void:
	if test_mode:
		return
	# A match can be recorded just as the app is suspended. Keep the last
	# complete save until all of the replacement has been written.
	var pending := PATH + ".tmp"
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if f == null:
		push_warning("Could not open the save file: " + error_string(FileAccess.get_open_error()))
		return
	var written := f.store_string(JSON.stringify(data))
	f.close()
	if written:
		var err := DirAccess.rename_absolute(pending, PATH)
		if err == OK:
			return
		push_warning("Could not replace the save file: " + error_string(err))
	else:
		push_warning("Could not write the save file.")
	DirAccess.remove_absolute(pending)


func reset_all() -> void:
	data = defaults()
	save_game()


func setting(key: String):
	return data.settings.get(key)


func set_setting(key: String, value) -> void:
	data.settings[key] = value
	save_game()


# ------------------------------------------------------------ progress

func is_cleared(n: int) -> bool:
	return data.cleared.has(float(n)) or data.cleared.has(n)


func cleared_count() -> int:
	var c := 0
	for n in range(1, Levels.COUNT + 1):
		if is_cleared(n):
			c += 1
	return c


func seals_left() -> int:
	if data.ending in ["sealed", "never"]:
		return Levels.COUNT
	## The honest seal count: sixty, minus every cleared level, minus piggy cracks.
	return maxi(0, 60 - cleared_count() - int(data.extra_seals_broken))


func stars_for(n: int) -> int:
	return int(data.stars.get(str(n), 0))


func record_postgame_win(round_number: int, stars: int, score: int) -> void:
	var best_stars := int(data.postgame_stars.get(str(round_number), 0))
	data.postgame_stars[str(round_number)] = maxi(best_stars, stars)
	data.postgame_round = maxi(int(data.postgame_round), round_number + 1)
	data.postgame_best_score = maxi(int(data.postgame_best_score), score)
	save_game()


func record_win(n: int, stars: int, score: int) -> void:
	if not is_cleared(n):
		data.cleared.append(n)
	data.stars[str(n)] = maxi(stars_for(n), stars)
	data.best[str(n)] = maxi(int(data.best.get(str(n), 0)), score)
	data.best_score = maxi(int(data.best_score), score)
	if n < Levels.COUNT:
		data.unlocked = maxi(int(data.unlocked), n + 1)
	data.win_streak = int(data.win_streak) + 1
	data.loss_streak = 0
	data.event_hours_off = int(data.event_hours_off) + 1
	data.coins = int(data.coins) + 10 * stars
	data.piggy = int(data.piggy) + 15 + 10 * stars
	save_game()


func record_loss() -> void:
	data.loss_streak = int(data.loss_streak) + 1
	data.win_streak = 0
	save_game()


func record_matches(by_kind: Array, matches: int) -> void:
	# Remember what the player saw, even if the board subsequently rewinds or they quit.
	data.match_total = int(data.match_total) + matches
	for k in Board.KINDS:
		data.matches_by_kind[k] = int(data.matches_by_kind[k]) + int(by_kind[k])
	save_game()


func booster_count(booster: String) -> int:
	return int(data.boosters.get(booster, 0))


func grant_booster(booster: String) -> void:
	data.boosters[booster] = booster_count(booster) + 1


func use_booster(booster: String, board: Board) -> void:
	if data.ending == "" and booster_count(booster) > 0 and board.place_booster(booster):
		data.boosters[booster] = booster_count(booster) - 1
		save_game()


func say_yes(feature: String) -> void:
	## Every accepted prompt is a door opened. Never displayed, anywhere.
	data.consent = int(data.consent) + 1
	data.consent_log.append(feature)
	save_game()


func say_no(feature: String) -> void:
	data.declined.append(feature)
	data.nibs_sulk = 1
	save_game()


func beat_seen(id: String) -> bool:
	return data.beats_seen.has(id)


func mark_beat(id: String) -> void:
	if not data.beats_seen.has(id):
		data.beats_seen.append(id)
		save_game()


func add_letter(letter: String) -> void:
	var word := Levels.CHARM_WORD
	var have: String = data.letters
	if have.length() < word.length() and word[have.length()] == letter:
		data.letters = have + letter
		save_game()


func current_world() -> int:
	if data.ending != "":
		return 1
	return Levels.world_of(clampi(int(data.unlocked), 1, Levels.COUNT))


# ------------------------------------------------------------ lives

const LIFE_SECONDS := 20 * 60


func refresh_lives() -> void:
	var now := int(Time.get_unix_time_from_system())
	if int(data.lives) >= 5:
		data.lives_time = now
		return
	var elapsed := now - int(data.lives_time)
	var gained := elapsed / LIFE_SECONDS
	if gained > 0:
		data.lives = mini(5, int(data.lives) + gained)
		data.lives_time = int(data.lives_time) + gained * LIFE_SECONDS


func spend_life() -> void:
	refresh_lives()
	if int(data.lives) >= 5:
		data.lives_time = int(Time.get_unix_time_from_system())
	data.lives = maxi(0, int(data.lives) - 1)
	save_game()


func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]
