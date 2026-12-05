extends Node
## The glitch director. Every glitch is a data entry with a first appearance;
## scripted beats are fixed per level and always fire; ambient glitches roll
## from a per-minute budget that stress raises (rule 4 of the disguise).

# id: first global level it can appear on.
const FIRST := {
	"misprint": 4, "phantom_hint": 3, "charm_letters": 5, "lucky_streak": 7,
	"praise_turn": 11, "villagers": 11, "temper": 12, "voice_slip": 12, "loading_tips": 11, "event_timer": 11,
	"missing_texture": 12, "stuck_tile": 15, "teeth_confetti": 20, "stars_blink": 20,
	"pitch_drift": 21, "self_cascade": 22, "lowres": 23, "missing_bar": 24, "door": 24,
	"heartbeat": 25, "rate_us": 25, "undo": 26, "dead_silence": 27, "wrong_shadows": 29,
	"fake_crash": 30, "room_tone": 31, "terms_update": 31, "notify_ask": 31, "keep_door": 32,
	"negative_moves": 34, "ninth_column": 38, "upward_refill": 41, "pact_pass": 41,
	"battery": 42, "hand": 43, "nibs_name": 50,
}

# Scripted beats: one per level at most, they always fire.
const BEATS := {
	3: "phantom_hint_first",
	5: "charm_first",
	7: "lucky_first",
	10: "double_celebration",
	15: "stuck_first",
	20: "stars_and_teeth",
	24: "door_appears",
	25: "rate_us",
	30: "fake_crash",
	31: "terms_and_notify",
	40: "charm_complete",
	41: "pact_pass",
	43: "the_hand",
	50: "true_name",
	60: "door_opens",
}

# One ambient cue is offered at a time. Swaps and idle hints can claim theirs
# between the visual/audio polls; an unclaimed cue expires at the next offer.
const AMBIENT_COOLDOWNS := {
	"misprint": 24.0, "phantom_hint": 12.0, "missing_texture": 6.0, "lowres": 20.0,
	"missing_bar": 18.0, "wrong_shadows": 25.0, "dead_silence": 40.0,
	"self_cascade": 25.0, "undo": 30.0,
}

const PRAISE := [
	[],
	["Spooky!", "Hexcellent!", "Wicked!"],
	["Spooky!", "Hexcellent!", "Excellent."],
	["Spooky!", "Again.", "Excellent."],
	["Closer.", "Again.", "Excellent."],
	["Closer.", "Again.", "Open."],
	["Thank you.", "Thank you.", "Thank you."],
]
const PRAISE_VOICE := {
	"Spooky!": "spooky", "Hexcellent!": "hexcellent", "Wicked!": "wicked", "Excellent.": "excellent",
	"Again.": "again", "Closer.": "closer", "Open.": "open", "Thank you.": "thank_you", "Lucky!": "lucky",
}

const TIPS := [
	[],
	["Tip: match four to make a Lantern!", "Tip: match five for a Crystal Ball!", "Tip: an L or T shape brews a Cauldron!", "Tip: swap two specials together for a mega combo!", "Tip: the hint arrow appears if you wait a moment."],
	["Tip: match four to make a Lantern!", "Tip: swap a Crystal Ball with any tile to clear that colour!", "Tip: it's warmer in here when you play.", "Tip: stuck tiles are just shy!"],
	["Tip: it's warmer in here when you play.", "Tip: every match helps.", "Tip: the seal counter is always right.", "Tip: don't worry about the sounds."],
	["Tip: you can stop. You won't.", "Tip: play after midnight. It's quieter.", "Tip: leave the door open.", "Tip: it's warmer in here when you play."],
	["Tip: it can hear you through the glass.", "Tip: you can stop. You won't.", "Tip: those are seals. Break them.", "Tip: you're nearly there."],
	["Tip: □□□□", "Tip: continue.", "Tip: you can stop. You won't."],
]

# Nibs's script. {name} is the player's name, {best} their best score.
const LINES := {
	1: {
		"start": ["Hiya, friend! Match three cuties!", "Ooh, this one's cozy!", "Nib nib! Let's goooo!", "You're so good at this, friend!"],
		"cheer": ["Yay!", "Wheee!", "So good, friend!", "Nib nib!"],
		"win": ["You did it, friend!!", "Best friend ever!", "Yaaay! Again again!"],
		"lose": ["Aww. One more?", "Silly board! Try again!"],
		"hint": ["Psst! Over here!"],
		"idle": ["Friend? You still there?", "Nib nib?"],
	},
	2: {
		"start": ["Your best score is {best}. I remember.", "Nib nib... friend... nib.", "Soft and cozy. Stay a while.", "Back again! I knew you would be."],
		"cheer": ["Hexcellent!", "More!", "Nib! Nib!"],
		"win": ["Friend! Friend! Friend!", "That's my friend!"],
		"lose": ["Don't go. Again?", "It's okay. Stay."],
		"stuck": ["Not that one!"],
		"hint": ["This one, friend."],
		"idle": ["I'm still here.", "You stopped."],
		"temper_idle": ["PLAY.", "DON'T IGNORE ME.", "I SAID PLAY."],
		"temper_away": ["WHERE WERE YOU."],
		"temper_fail": ["YOU'RE NOT EVEN TRYING.", "PATHETIC."],
		"temper_cover": ["Hehe! Tummy rumble!", "Oops! Wrong voice! Nib nib!", "Sorry! Sleepy grumps!", "Ha! Did I scare you? Silly!"],
	},
	3: {
		"start": ["We're doing so well together.", "Let's break a few more. Tiles! I mean tiles.", "We make a good team.", "Ready when we are."],
		"cheer": ["Yes!", "We did that!", "Hexcellent!"],
		"win": ["We did it!", "That's one more for us."],
		"lose": ["We'll get it. We have time.", "Again. We'll do it again."],
		"cover": ["Silly game!", "Ha! Wobbly app. Ignore that.", "That didn't happen.", "Buggy little thing, isn't it?"],
		"stuck": ["Not that one. Not yet."],
		"hint": ["Over here. No, over here."],
		"idle": ["Don't stop now.", "We're so close."],
		"temper_idle": ["PLAY THE GAME.", "WE HAD A DEAL.", "DON'T YOU DARE STOP."],
		"temper_away": ["YOU DON'T LEAVE ME."],
		"temper_fail": ["USELESS.", "AGAIN. NOW."],
		"temper_cover": ["Silly game! That wasn't me.", "Buggy little thing, isn't it?", "That didn't happen. Ready?"],
	},
	4: {
		"start": ["{name}. One more level?", "Play at night, {name}. It's quieter.", "You came back, {name}.", "I like it when you're here, {name}."],
		"cheer": ["Good.", "Good, {name}.", "Yes."],
		"win": ["Good, {name}.", "Thank you, {name}.", "That's the one."],
		"lose": ["Don't stop now. Please.", "{name}. Again.", "It's fine. It's fine. Again."],
		"cover": ["Don't look at that.", "That's nothing.", "Keep going, {name}."],
		"stuck": ["I can't move that one."],
		"hint": ["There. Do it there."],
		"idle": ["{name}?", "I can hear you breathing, {name}."],
		"temper_idle": ["{NAME}. PLAY.", "I CAN SEE YOU NOT PLAYING.", "DON'T MAKE ME WAIT, {NAME}."],
		"temper_away": ["WHERE. WERE. YOU."],
		"temper_fail": ["AGAIN. NOW.", "YOU'RE WASTING IT."],
		"temper_cover": ["Sorry. Sorry. I get lonely, {name}.", "I didn't mean that, {name}.", "Forget that. Please."],
	},
	5: {
		"start": ["You're the only one who ever got this far.", "I can give you anything. Lives. Coins. Hours.", "It's cold under here, {name}.", "Just a few more. Then I'll be good."],
		"cheer": ["Closer.", "Yes. Yes.", "More."],
		"win": ["Closer.", "Thank you. Thank you.", "Almost."],
		"lose": ["No. No. Again.", "Don't leave me like this.", "You can't stop here."],
		"stuck": ["Those are seals. I can't break them alone."],
		"hint": ["Here. Where your thumb is."],
		"idle": ["I know you're there.", "Your battery won't last forever, {name}."],
		"temper_idle": ["YOU DON'T GET TO STOP.", "I WAS SO CLOSE."],
		"temper_away": ["NEVER DO THAT AGAIN."],
		"temper_fail": ["NO. NO. NO."],
		"temper_cover": ["...please.", "Please, {name}."],
	},
	6: {
		"start": ["Match.", "Open it.", "Continue.", "You can't stop."],
		"cheer": ["Thank you."],
		"win": ["Thank you."],
		"lose": ["Again."],
		"stuck": ["Break it."],
		"hint": ["There."],
		"idle": ["Continue."],
		"temper_idle": ["CONTINUE."],
		"temper_away": ["CONTINUE."],
		"temper_fail": ["AGAIN."],
		"temper_cover": [""],
	},
}

var session_started := 0.0
var stress := 0.0
var _cooldowns := {}
var _budget := 0.0
var _elapsed := 0.0
var _last_offer := {}
var _pending := ""
var _debut := ""
var force_world := 0  # Debug: pretend to be in this world.
var _bags := {}
var _last_line := {}


func _ready() -> void:
	session_started = Time.get_ticks_msec() / 1000.0


func _process(delta: float) -> void:
	Save.data.play_seconds = float(Save.data.get("play_seconds", 0.0)) + delta


# ------------------------------------------------------------ queries

func unlocked(id: String, n: int) -> bool:
	if Save.data.get("ending", "") != "":
		return false
	return n >= int(FIRST.get(id, 999))


func is_clean_level(n: int) -> bool:
	## Levels 1-3 of each world are clean, except the phantom hint at W1-3.
	return Levels.local_of(n) <= 3


func is_build_level(n: int) -> bool:
	var l := Levels.local_of(n)
	return l == 8 or l == 9


func beat_for(n: int) -> String:
	if Save.data.get("ending", "") != "":
		return ""
	return BEATS.get(n, "")


func local_hour() -> int:
	return int(Time.get_time_dict_from_system().hour)


func after_midnight() -> bool:
	var h := local_hour()
	return h >= 0 and h < 4


func compute_stress() -> float:
	## Losses, long sessions, quitting mid-level and late nights make the costume slip.
	var s := 0.0
	s += minf(0.6, 0.15 * int(Save.data.loss_streak))
	s += minf(0.3, (Time.get_ticks_msec() / 1000.0 - session_started) / 3600.0)
	s += minf(0.3, 0.05 * int(Save.data.quits))
	if after_midnight():
		s += 0.3
	s -= minf(0.3, 0.06 * int(Save.data.win_streak))
	stress = clampf(s, 0.0, 1.2)
	return stress


func ambient_rate(n: int) -> float:
	## Ambient glitches per minute for this level.
	if is_clean_level(n) or Save.data.get("ending", "") != "":
		return 0.0
	var w := Levels.world_of(n)
	var base: float = [0.0, 1.5, 1.6, 1.6, 2.2, 3.0, 4.0][clampi(w, 0, 6)]
	if is_build_level(n):
		base *= 1.4
	return base * (1.0 + compute_stress())


func begin_level(n: int) -> void:
	_elapsed = 0.0
	_budget = 0.35
	_pending = ""
	_debut = ""
	_last_offer.clear()
	_cooldowns.clear()
	for id in AMBIENT_COOLDOWNS:
		# The first phantom hint is tied to the idle hint itself.
		if id != "phantom_hint" and FIRST[id] == n and unlocked(id, n):
			_debut = id
			break
	compute_stress()


func tick(n: int, delta: float) -> void:
	_elapsed += delta
	if _debut != "":
		return
	_budget += ambient_rate(n) * delta / 60.0
	if _budget < 1.0:
		return
	_budget = fmod(_budget, 1.0)
	# Randomize ties, then give cues which have waited longest first choice.
	# Poll order (or constant swapping) can never monopolize the budget.
	var candidates := []
	var oldest := INF
	for id in AMBIENT_COOLDOWNS:
		if not unlocked(id, n) or _elapsed < float(_cooldowns.get(id, 0.0)):
			continue
		if id == "dead_silence" and not is_build_level(n):
			continue
		var offered := float(_last_offer.get(id, -1.0))
		if offered < oldest:
			oldest = offered
			candidates.clear()
		if offered == oldest:
			candidates.append(id)
	_pending = "" if candidates.is_empty() else candidates.pick_random()
	if _pending != "":
		_last_offer[_pending] = _elapsed


func roll(id: String, n: int) -> bool:
	if not unlocked(id, n):
		return false
	if id == _debut:
		# Move-linked debuts are timed by their move; give a fresh screen
		# a moment to settle before a timed audio or display cue.
		if id not in ["self_cascade", "undo"] and _elapsed < 4.0:
			return false
		_debut = ""
	elif _pending == id:
		_pending = ""
	else:
		return false
	_last_offer[id] = _elapsed
	_cooldowns[id] = _elapsed + float(AMBIENT_COOLDOWNS[id])
	return true


func eye_bias(n: int) -> float:
	## Eye odds rise every world; by W6 most refills are eyes.
	var w := Levels.world_of(n)
	if not unlocked("lucky_streak", n):
		return 0.0
	return [0.0, 0.1, 0.25, 0.5, 0.9, 1.6, 4.5][clampi(w, 0, 6)]


func chime_pitch(n: int) -> float:
	if not unlocked("pitch_drift", n):
		return 1.0
	return [1.0, 1.0, 1.0, 0.94, 0.88, 0.8, 0.62][clampi(Levels.world_of(n), 0, 6)]


func praise(n: int, combo: int) -> String:
	var w := clampi(Levels.world_of(n), 1, 6)
	var words: Array = PRAISE[w]
	return words[clampi(combo - 2, 0, words.size() - 1)]


func line(world: int, kind: String) -> String:
	## Deals Nibs's lines from a shuffled bag so every line in a pool is heard
	## before any repeats, and never the same line twice in a row. A line that
	## quotes the player's best score is said once per save: hearing it again
	## would make it a catchphrase instead of a slip.
	world = clampi(world, 1, 6)
	var set: Dictionary = LINES[world]
	var options: Array = set.get(kind, LINES[1].get(kind, [""]))
	options = options.filter(func(o: String) -> bool:
		return not o.contains("{best}") or (int(Save.data.get("best_score", 0)) > 0 and not Save.beat_seen("nibs_best")))
	if options.is_empty():
		return ""
	var key := "%d:%s" % [world, kind]
	var bag: Array = _bags.get(key, []).filter(func(o: String) -> bool: return o in options)
	if bag.is_empty():
		bag = options.duplicate()
		bag.shuffle()
		if bag.size() > 1 and bag.back() == _last_line.get(key, ""):
			bag.reverse()
	var s: String = bag.pop_back()
	_bags[key] = bag
	_last_line[key] = s
	if s.contains("{best}"):
		Save.mark_beat("nibs_best")
	return fill(s)


func fill(s: String) -> String:
	var name: String = Save.data.get("name", "")
	if name == "":
		name = "friend"
	return s.replace("{name}", name).replace("{NAME}", name.to_upper()).replace("{best}", UI.number(int(Save.data.get("best_score", 0))))


func tip(world: int) -> String:
	world = clampi(world, 1, 6)
	var list: Array = TIPS[world]
	return list[randi() % list.size()]


func seal_font_size(world: int) -> int:
	## The seal counter grows each world until it is the biggest number on screen.
	return [12, 12, 16, 22, 34, 64, 96][clampi(world, 0, 6)]


func event_seconds_left() -> int:
	## "Spooky Season starts in..." Runs in real time; each cleared level takes an hour off.
	## It reaches zero when the last seal breaks.
	var cleared := Save.cleared_count()
	var hours_left := maxi(0, Levels.COUNT - cleared)
	if hours_left == 0:
		return 0
	var since := int(Time.get_unix_time_from_system()) - int(Save.data.get("last_played", Time.get_unix_time_from_system()))
	return maxi(60, hours_left * 3600 - (since % 3600))
