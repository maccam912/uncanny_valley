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
		"precracked_level": 0,  # the bank may open the current board’s seal once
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
		"challenge_rating": 0,
		"challenge_failures": {},
		"quits": 0,
		"left_mid_level": false,
		"settings": {
			"music": 0.8, "sfx": 1.0, "voice": 1.0, "haptics": true,
			"reduce_flash": false, "skip_flip": false, "keep_door_open": true,
		},
		"ending": "",
		"endings_seen": [],
		"out_epilogue_pending": false,
		"postgame_round": 1,
		"postgame_stars": {},
		"postgame_best_score": 0,
		"rated": false,
		"rate_stars": 0,
		"notify_asked": false,
		"notify_allowed": false,
		"note_session": 0,
		"last_note_day": "",
		"out_note_due": 0,
		"terms_updated_accepted": false,
		"pact_tiers": 0,
		"ads_watched": 0,
		"shares": 0,
		"event_hours_off": 0,
		"beats_seen": [],
		"seen_tips": {},  # Tips already shown in each world's current cycle.
		"recent_tips": [],
		"crash_done": false,
		"sessions": 0,
		"play_seconds": 0.0,
		"awareness_next_at": 0.0,  # Earliest play_seconds at which Nibs can notice another habit.
		"last_played": 0,
		"best_score": 0,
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
	_restore(parsed)


func _restore(parsed: Dictionary) -> void:
	data = defaults()
	for k in parsed.keys():
		if k == "settings" and typeof(parsed[k]) == TYPE_DICTIONARY:
			for sk in parsed[k].keys():
				data.settings[sk] = parsed[k][sk]
		else:
			data[k] = parsed[k]
	# JSON brings numbers back as floats.
	for k in ["unlocked", "coins", "lives", "piggy", "consent", "match_total", "login_day", "offering_day", "precracked_level", "pact_tiers", "event_hours_off"]:
		data[k] = int(data[k])

	data.challenge_rating = clampi(int(data.challenge_rating), -4, 6)
	if typeof(data.challenge_failures) != TYPE_DICTIONARY:
		data.challenge_failures = {}

	# Old banks subtracted a lifetime total. Attribute at most one outstanding
	# crack to the current board; keep all earned coins and invitations.
	if data.erase("extra_seals_broken") and int(parsed.extra_seals_broken) > 0:
		precrack_next()
	# Older saves kept a date, or a date and a shared three-board bucket.
	# They cannot identify which board in that bucket was the claim. Keep
	# eligible rewards available and anchor spent rewards at this save.
	var cleared := cleared_count()
	var old_bucket := cleared / 3 if cleared < 20 else 7 + (cleared - 20) / 3
	var current_old_stamp := "%s@%d" % [today(), old_bucket]
	for key in ["login_last", "wheel_last"]:
		if data[key] == today() or data[key] == current_old_stamp:
			data[key] = ritual_stamp()
		elif not String(data[key]).contains("#"):
			data[key] = ""


func flush_matches() -> void:
	if _dirty:
		save_game()


func save_game() -> void:
	if test_mode:
		_dirty = false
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
			_dirty = false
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
	return Levels.COUNT - cleared_count() - int(int(data.precracked_level) > 0)


func release_pending() -> bool:
	return data.ending == "" and is_cleared(Levels.COUNT) and seals_left() == 0


func release_demon() -> void:
	if not release_pending():
		return
	data.ending = "out"
	data.out_epilogue_pending = true
	if not data.endings_seen.has("out"):
		data.endings_seen.append("out")
	if data.notify_allowed:
		data.out_note_due = int(Time.get_unix_time_from_system()) + 14 * 86400
	save_game()


func can_precrack() -> bool:
	var n := int(data.unlocked)
	# World finales keep their scripted break. Replaying for coins cannot
	# stockpile cracks against levels the player has never reached.
	return data.ending == "" and n >= 21 and n < Levels.COUNT and Levels.local_of(n) != 10 and not is_cleared(n) and int(data.precracked_level) == 0


func precrack_next() -> bool:
	if not can_precrack():
		return false
	data.precracked_level = int(data.unlocked)
	return true


func stars_for(n: int) -> int:
	return int(data.stars.get(str(n), 0))


func _at_frontier(n: int) -> bool:
	return n >= 1 and n <= 50 and n != 34 and data.ending == "" and n == int(data.unlocked) and not is_cleared(n)


func frontier_losses(n: int) -> int:
	var failed: Dictionary = data.challenge_failures
	if _at_frontier(n) and int(failed.get("level", 0)) == n:
		return clampi(int(failed.get("count", 0)), 0, 4)
	return 0


func _move_adjustment(n: int) -> int:
	if not _at_frontier(n):
		return 0
	var retries := frontier_losses(n)
	if retries > 0:
		return clampi(int(data.challenge_failures.get("extra_moves", retries * 3)), 0, 12)
	var rating := int(data.challenge_rating)
	if rating <= -2:
		return 4 if rating == -4 else 2
	if n >= 4 and rating >= 3:
		return -3 if rating >= 5 and n >= 8 else -1
	return 0


func campaign_level(n: int) -> Dictionary:
	# Both the preview and the attempt use this snapshot. Once started, its
	# goals, move budget and tile draw stay fixed as the player performs.
	var def := Levels.get_level(n)
	def.moves += _move_adjustment(n)
	return def


func record_postgame_win(round_number: int, stars: int, score: int) -> void:
	var best_stars := int(data.postgame_stars.get(str(round_number), 0))
	data.postgame_stars[str(round_number)] = maxi(best_stars, stars)
	data.postgame_round = maxi(int(data.postgame_round), round_number + 1)
	data.postgame_best_score = maxi(int(data.postgame_best_score), score)
	save_game()


func record_win(n: int, stars: int, score: int, remaining := -1, budget := 0) -> void:
	if _at_frontier(n):
		# Only a first clear without extra moves, a booster or retry help can
		# increase pressure. Measure spare moves before the victory bonus.
		if budget > 0 and remaining >= 0 and frontier_losses(n) == 0:
			var spare := float(remaining) / budget
			var change := 0
			if spare >= 0.45:
				change = 2
			elif spare >= 0.25:
				change = 1
			elif spare <= 0.12:
				change = -1
			data.challenge_rating = clampi(int(data.challenge_rating) + change, -4, 6)
		data.challenge_failures = {}
	if int(data.precracked_level) == n:
		data.precracked_level = 0
	if not is_cleared(n):
		data.cleared.append(n)
		if n == 20:
			# The seven-day login calendar changes into its first offering.
			data.login_last = ""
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


func record_exhaustion(n: int) -> void:
	if _at_frontier(n):
		var retry_moves := mini(12, maxi(0, _move_adjustment(n)) + 3)
		data.challenge_failures = {"level": n, "count": mini(4, frontier_losses(n) + 1), "extra_moves": retry_moves}
		data.challenge_rating = maxi(-4, int(data.challenge_rating) - 2)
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
	_dirty = true


func booster_count(booster: String) -> int:
	return int(data.boosters.get(booster, 0))


func grant_booster(booster: String) -> void:
	data.boosters[booster] = booster_count(booster) + 1


func use_booster(booster: String, board: Board) -> bool:
	if data.ending == "" and booster_count(booster) > 0 and board.place_booster(booster):
		data.boosters[booster] = booster_count(booster) - 1
		save_game()
		return true
	return false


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


func ritual_stamp() -> String:
	return "%s#%d" % [today(), cleared_count()]


func ritual_boards_left(last: String) -> int:
	if last.get_slice("#", 0) != today():
		return 0
	return clampi(3 - (cleared_count() - int(last.get_slice("#", 1))), 0, 3)


func ritual_ready(last: String) -> bool:
	return data.ending == "" and ritual_boards_left(last) == 0


func ritual_wait_text(last: String) -> String:
	var left := ritual_boards_left(last)
	if cleared_count() + left > Levels.COUNT:
		return "Come back tomorrow."
	return "Clear %d more %s or come back tomorrow." % [left, "new board" if left == 1 else "new boards"]
