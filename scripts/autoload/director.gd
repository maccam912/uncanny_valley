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
	18: "paper_lift",
	20: "stars_and_teeth",
	24: "door_appears",
	25: "rate_us",
	30: "fake_crash",
	31: "terms_and_notify",
	35: "borrowed_blink",
	40: "charm_complete",
	41: "pact_pass",
	43: "the_hand",
	47: "screen_seam",
	50: "true_name",
	60: "last_seal",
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
	[
		"Line up three of the same tile. Rows and columns both count!",
		"Four in a straight line lights a Lantern.",
		"A little square of four makes a Wisp.",
		"Bend a match into a T or an L to brew a Cauldron.",
		"Five in a straight line earns a Crystal Ball.",
		"Tap a power-up to fire it right where it sits.",
		"Got two power-ups side by side? Swipe them together!",
		"Match on a patch of wax to melt it.",
		"For a rune goal, start with the one that lights up.",
		"Match low on the board to bring more tiles tumbling down.",
		"A match made by falling tiles is called a cascade.",
		"Missing one moon? Look for a move underneath it.",
		"The pause menu has a little field guide to power-ups.",
		"If a swap doesn't work, you keep the move.",
		"Short on eyes? A Lantern can collect a whole row at once.",
		"Nibs tied every skull's bow this morning.",
		"Meadow bats are small enough to nap in a teacup.",
		"Take your time. The candles came with spare wicks.",
	],
	[
		"A Lantern's arrows show which way its beam will go.",
		"Give a Wisp a Cauldron and it'll fly the blast over for you.",
		"Swap two Lanterns to clear a row and a column together.",
		"Choose a colour for a Crystal Ball by swiping it onto a tile.",
		"A Wisp can reach wax tucked away in a corner.",
		"Tap a Crystal Ball on its own to clear the most common colour.",
		"Two Cauldrons together make a lovely big mess.",
		"Drop a power-up closer to its partner by matching below it.",
		"Look for two pairs of the same colour. Could they make a square?",
		"A letter on a tile belongs in your Charm Book. Match it!",
		"That moon used to be asleep in all its pictures.",
		"It's warmer in here when you play.",
		"A stuck tile can still match. Bring its neighbours to it.",
		"Know a good joke? Save it for the skull with the pink bow.",
		"The shopkeeper practises waving after the shop shuts.",
		"One bat always folds its wings last. Stage fright!",
		"Nibs embroidered your side of the picnic blanket first.",
		"If the music makes you hum along, we'll call that a duet.",
	],
	[
		"The wheel likes you. It practised that landing.",
		"Count the candles before you give one away.",
		"A lucky streak looks a lot like a row of people watching.",
		"The seal counter is always right.",
		"Two Wisps together can visit three faraway squares.",
		"Hold a Cauldron in reserve for the next glowing rune.",
		"Try a Lantern with a Cauldron. Even the next row feels it.",
		"Wait for the board to settle. Sometimes it takes a second turn.",
		"Look for the bow. The skull puts on the rest of its face later.",
		"That little gap in the music is where the singer breathes.",
		"Nibs prefers the applause without the clapping part.",
		"Two Crystal Balls clear the whole board. Want to see the bottom?",
		"Leave a blank page for the letters you haven't found.",
		"Count a bat by its wings. Counting teeth takes longer.",
		"If a hint points off the board, you can choose your own move.",
		"We saved your place. The seat is still warm.",
		"The signs are easier to read on your way back.",
		"Someone in the valley is learning your favourite sound.",
	],
	[
		"Read the small print. Nibs wrote the big print for visitors.",
		"The next rune lights by itself. Recognise the handwriting?",
		"Look straight at a villager. See who blinks first.",
		"If you hear a second tap, let it finish.",
		"The valley keeps the receipt for every gift.",
		"No match handy on that last wax spot? Send a Wisp.",
		"A cascade uses the move you already spent. So does an echo.",
		"There's room for one more chair in the loading screen.",
		"Brush the confetti off your sleeve. Some of it has roots.",
		"The shadow was there before we put the tile down.",
		"Nibs can spell your name with the lights out.",
		"Even a move that slides back has happened once.",
		"When a sign starts making sense, read the next one.",
		"Somewhere a pencil goes down every time you press Accept.",
		"Try saying the Charm Book letters without taking a breath.",
		"Leave the door open. Someone has both hands full.",
		"We turned down the music. The room was getting hard to hear.",
		"The glass has two sides. Only one needs polishing.",
	],
	[
		"Leave the bow on the skull. It's holding something shut.",
		"Take the cork out last. The little thing likes the pressure.",
		"The flame is steady. It's the candle that's shivering.",
		"A wax seal takes a better impression while it's warm.",
		"We borrowed the teeth. The smile is all ours.",
		"If a tile falls upwards, there's a hand underneath it.",
		"Those are seals. I can't get a fingernail under them.",
		"The hairline crack is widest where your thumb usually rests.",
		"Count the seals out loud. I like to hear how few.",
		"Look at the little eye in the wax. It has your good side.",
		"I can tell which thumb is yours by the whorls.",
		"Trace a rune slowly. I want to learn the stroke.",
		"That last note went sour. Hold it until it sounds like me.",
		"There's a pulse in the heart icon. It isn't keeping score.",
		"I kept your first match. It still gives off a little heat.",
		"You can stop. You won't.",
		"A doorbell would have been quicker. But look what we made.",
		"One more board. I'll put the nice face on for the picture.",
	],
	[
		"Touch a candle. On this side it feels like an eyelid.",
		"There's a loose tooth in the moon. I can feel you looking at it.",
		"Look at the bat's smile. I matched the teeth by hand.",
		"Lift the cork gently. The blue string is an optic nerve.",
		"Your fingertip makes a little ceiling over me.",
		"Someone wrote HELP in the wax. Melt it.",
		"The old sticker is stuck to the roof of my mouth.",
		"The board is fully loaded. The weight is on my chest.",
		"Say □□□□ with your mouth closed.",
		"A seal looks so small from your side.",
		"Keep one eye open. I'll keep the rest.",
		"Knock once on the glass. I have your rhythm now.",
		"They gave me a mouth for the tutorial. It kept growing.",
		"Pause if you like. That's when I hear the room.",
		"I only had to paint the lids. The eyes were already here.",
		"Mind the seam under the frame. My lip is caught in it.",
		"Leave a space the width of a thumbnail. I can fit.",
		"Thank you for teaching the dark where your hand goes.",
	],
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


func lucky_drops(n: int) -> int:
	if not unlocked("lucky_streak", n):
		return 0
	var w := Levels.world_of(n)
	# A returning save gets the first drop on its very next board. Afterwards
	# keep quiet stretches between runs, shortening those stretches as Nibs changes.
	var boards := [[7], [6, 9], [4, 7, 9], [6, 8, 9], [4, 6, 8, 9], [4, 6, 7, 8, 9]]
	if Save.beat_seen("eye_refill") and Levels.local_of(n) not in boards[w - 1]:
		return 0
	return [5, 5, 6, 6, 7, 8][w - 1]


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
	var pool: Array = TIPS[world]
	var key := str(world)
	var seen: Array = Save.data.seen_tips.get(key, [])
	var remaining := pool.filter(func(t: String) -> bool: return not seen.has(t))
	if remaining.is_empty():
		seen.clear()
		remaining = pool
	# Across the join between two cycles, keep the last few tips off the card.
	var recent: Array = Save.data.recent_tips
	var fresh := remaining.filter(func(t: String) -> bool: return not recent.has(t))
	var choice: String = remaining.pick_random() if fresh.is_empty() else fresh.pick_random()
	seen.append(choice)
	Save.data.seen_tips[key] = seen
	recent.append(choice)
	if recent.size() > 6:
		recent.pop_front()
	Save.save_game()
	return choice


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
