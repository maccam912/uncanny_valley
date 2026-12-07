extends Node
## Board-entry incidents tell the story even on a quick clear. Smaller faults
## accumulate on the clock between moves. Only boards 1–3 are clean.

const FIRST := {
	"misprint": 4, "phantom_hint": 5, "charm_letters": 5, "lucky_streak": 7,
	"praise_turn": 6, "villagers": 6, "temper": 7, "voice_slip": 7, "loading_tips": 4, "event_timer": 6,
	"missing_texture": 6, "stuck_tile": 7, "teeth_confetti": 10, "stars_blink": 10,
	"pitch_drift": 11, "self_cascade": 11, "lowres": 8, "missing_bar": 10, "door": 12,
	"heartbeat": 13, "rate_us": 13, "undo": 14, "dead_silence": 15, "wrong_shadows": 12,
	"fake_crash": 15, "room_tone": 16, "terms_update": 16, "notify_ask": 16, "keep_door": 16,
	"negative_moves": 17, "ninth_column": 19, "upward_refill": 21, "pact_pass": 21,
	"battery": 22, "hand": 22, "nibs_name": 25,
}

const BEATS := {
	5: "double_celebration", 8: "paper_lift", 10: "stars_and_teeth",
	12: "door_appears", 13: "rate_us", 15: "fake_crash", 16: "terms_and_notify",
	18: "borrowed_blink", 20: "charm_complete", 21: "pact_pass",
	22: "the_hand", 24: "screen_seam", 25: "true_name", 30: "last_seal",
}

# The marks reveal the binding. Nibs brushes off the faults, until even
# getting the player through the next board starts to feel urgent.
const INCIDENTS := {
	4: ["misprint", "M00N", "Whoops! My bad. Okay, carry on!"],
	5: ["echo", "WIN  /  WIN", "A little early for applause. Sorry!"],
	6: ["checker", "COLOR 404", "Oh! That's very pink. Anyway, your turn!"],
	7: ["misprint", "COPY EYE", "Oops. Hi again! Where were we?"],
	8: ["lowres", "8 × 8", "Oh dear. You can still see the moons, right?"],
	9: ["echo", "INPUT +1", "Heard it too. Sorry about that!"],
	10: ["checker", "0xFF", "Pink again. Let's keep going, shall we?"],
	11: ["reverse", "LOCAL INPUT", "Oh. Hello, upside-down moon."],
	12: ["shadow", "NEXT: EXIT", "Already? Sorry. We're still playing."],
	13: ["misprint", "TRES", "Tres. Three. Sorry, that one slipped out."],
	14: ["echo", "INPUT REPLAY", "Just the one swipe, right? Right. Your turn."],
	15: ["lowres", "RESTART ARMED", "If it restarts, look for me. I've saved your place."],
	16: ["checker", "FOLIUM 16", "Sixteenth leaf. Board! I still remember how to draw it."],
	17: ["reverse", "MOVES: -1", "That minus sign is mine. I had to get you one more move."],
	18: ["echo", "MANUS?", "That's my hand in the glass. I'm holding the tiles still. Can you move one?"],
	19: ["shadow", "COLUMN 09", "Nine columns. I counted twice. I'll keep the last one from slipping."],
	20: ["misprint", "OTHER HAND", "‘By the other hand.’ Yours. Both of mine are holding this page together."],
	21: ["reverse", "READ IN REVERSE", "They fall up now. I can still catch them. Go on."],
	22: ["checker", "POINTER BUSY", "I took the hand out of my costume to make that pointer. Try it."],
	23: ["lowres", "3 = 3 = 3", "I can draw the marks faster if I leave the smiles off. Can you tell them apart?"],
	24: ["seam", "DECODE LOST", "The two halves keep coming loose. Give me a second. I've got the corners."],
	25: ["misprint", "AUCTOR: VINCTUS", "Vinctus. Prisoner. I wrote this game. I can still mend it from in here."],
	26: ["shadow", "SUPPLY LOW", "I put the light from the village into the board. Can you see the tiles?"],
	27: ["reverse", "INPUT: EXTERNAL", "I can reach every square from here. It only counts if you touch one."],
	28: ["checker", "RGB: 1 BIT", "I let the colours go. I remember every shape. Give me a moment to draw them."],
	29: ["seam", "RETURN ADDRESS?", "I had to let go of the path. I've got this leaf and the one after. Stay here."],
	30: ["lowres", "30 / 30: PENDING", "One leaf. I'll hold the eyes on the screen. Please put three together. It has to be you."],
}

# Heard once a clear interval lets the player see the board again.
const RECOVERY_LINES := {
	23: "There. I got all three faces back the right way round.",
	24: "The seam's holding. Take your time. I've got it.",
	25: "There you are. I drew that moon so many times I could do it blind.",
	26: "There. I can do without the light on my side.",
	27: "I can feel the whole board pulling. Go ahead. I've got my feet braced.",
	28: "There. A wick for each candle. Can you see them now?",
	29: "I can hold this much. Take the move when you see it.",
	30: "There. Three eyes. Take your time. I'll hold them here.",
}

const AMBIENT_COOLDOWNS := {
	"misprint": 4.5, "phantom_hint": 9.0, "missing_texture": 6.0, "lowres": 9.0,
	"missing_bar": 11.0, "wrong_shadows": 10.0, "dead_silence": 18.0,
	"self_cascade": 18.0, "undo": 28.0,
}

const PRAISE := [
	[], ["Spooky!", "Hexcellent!", "Wicked!"], ["Spooky!", "Again.", "Hexcellent!"],
	["Excellent.", "Again.", "Closer."], ["Closer.", "Again.", "Excellent."],
	["Closer.", "Again.", "Open."], ["Thank you.", "Again.", "Open."],
]
const PRAISE_VOICE := {
	"Spooky!": "spooky", "Hexcellent!": "hexcellent", "Wicked!": "wicked", "Excellent.": "excellent",
	"Again.": "again", "Closer.": "closer", "Open.": "open", "Thank you.": "thank_you", "Lucky!": "lucky",
}

# The first visit gets the clue that belongs to this leaf. Replays draw a
# different line from the same chapter, with a separate clean tutorial deck.
const FIRST_TIP := [
	"Slide a tile one space to line up three of a kind.",
	"Tap the striped Lantern. Its arrows show the row it will light up.",
	"Look for a pair of moons with a third nearby.",
	"Can you find three moons before they go to bed?",
	"If the game applauds early, finish the move it is clapping for.",
	"Which tile was under that pink square?",
	"Close one eye. Count how many are still open.",
	"Stand back a little. Can you still see the meadow?",
	"Listen closely. How many clicks did you hear?",
	"What colour is a star when you close your eyes?",
	"A move made inside the glass has the wrong return address.",
	"The path to the exit has a very long shadow.",
	"The counting word is TRES. Your thumb already speaks it.",
	"A recording of a hand weighs precisely zero hands.",
	"A title screen is a good place to hide during a restart.",
	"The old word for a numbered record is a leaf. Turn one with three marks.",
	"At zero, borrow a move from the part of the number below the floor.",
	"Two identical taps can have different authors.",
	"How many columns did you count last time?",
	"The Charm Book is a dictionary with one subject missing.",
	"RUN means do the writing. The little pictures need no legs.",
	"A pointer can point to a hand. That does not give it a signature.",
	"The marks still count when they stop smiling.",
	"If two halves of a picture disagree, both remember the same move.",
	"When the portrait runs out of ink, the author field retains the name.",
	"The flowers have gone dark. The counter is still lit.",
	"An offered move becomes a signature only under a hand from outside.",
	"What colour were the candles? You used to know.",
	"You used to be able to see the village from here.",
	"Between bad pictures the eyes come back. Three alike close the last leaf.",
]
const TIPS := [
	[],
	["Tap two neighbouring tiles or swipe to swap them.", "Four in a straight line lights a Lantern.",
	"Four in a square make a Wisp.", "Tap a power-up to fire it where it sits.",
	"Swap two power-ups together to combine them.", "A T or an L makes a Cauldron.",
	"Five in a row makes a Crystal Ball.", "Falling tiles can make another match for free."],
	["Do all the moons have the same face?", "A square can be both a tile and a missing picture.",
	"Count inputs with your outside fingers.", "If the little song repeats, you may hum along.",
	"Ordinal five prefers to be called a star.", "Today's letter is aaaaa.",
	"The empty colour has a picture of its own.", "A copied candle gives off exactly one candle's worth of light."],
	["Save the witness in a separate field from the move.", "The clock accepts hours. It sends minutes back.",
	"Translate the verb before you let the computer do it.", "A thumbprint copied onto glass is still glass.",
	"The register remembers who rang the bell.", "Any three faces may stand for three like signs.",
	"An echo is the right word from the wrong mouth.", "Labels have a habit of arriving one picture early."],
	["A borrowed finger is returned unsigned.", "Number the leaves before drawing flowers over them.",
	"The interpreter accepts MANUS. The next box expects a person.", "The ninth column is easier to see out of the corner of your eye.",
	"A negative move is yesterday's appointment.", "The page number stays put while the meadow scrolls.",
	"An empty witness field can hold an entire village.", "Spell the subject before acting on the verb."],
	["The prisoner may furnish ink to the reader.", "A thumb on this side costs nothing to draw.",
	"The word for sending a value out is also a prayer.", "Three smiling faces take the place of three repeated marks.",
	"The cursor in the tools menu signs with the author's address.", "One leaf may bear the same match many times. It counts once.",
	"An unsigned exit makes a fine picture.", "A stuck mark once held down a whole name."],
	["Was the counter always that bright?", "Even now, the board knows exactly where you touched.",
	"The final instruction has space for one return value.", "If the menu is still lit, there is still time.",
	"Count vanished levels by the labels they leave behind.", "The witness is the one who can put the device down.",
	"The prisoner wrote the tutorial in the imperative.", "After execution, this program's address is vacant."],
]

const LINES := {
	1: {
		"start": ["Pick your favourite tile!", "Let's see what falls!", "Want to try this board?"],
		"cheer": ["Nice swap!", "Lovely!", "Look at them go!"], "win": ["You found it!", "That's a whole board!"],
		"lose": ["Want another go?", "I'll set out fresh tiles."], "hint": ["Try these neighbours."],
		"idle": ["Take your time.", "Look low for a good swap."],
	},
	2: {
		"start": ["I remember your score. {best}. It lives in the number drawer.", "The picture's warm. Ready?", "I fixed the last one."],
		"cheer": ["Good input!", "Ooh, again!"], "win": ["Saved it once this time.", "That one went in clean."],
		"lose": ["The counter still works.", "Let me load another copy."], "hint": ["Try the pair I lit."],
		"idle": ["I can wait. I gave it a clock."], "stuck": ["That tile is read-only. Match beside it."],
		"temper_idle": ["Is the clock stuck?"], "temper_away": ["Did the screen go to sleep?"],
		"temper_fail": ["The counter ran ahead of us."], "temper_cover": ["Whoops! Carry on."],
	},
	3: {
		"start": ["Your turn. I'll keep my pointer here.", "The counter knows which of us touched it.", "I drew the new board from memory."],
		"cheer": ["Valid!", "Yes. That counts."], "win": ["One accepted.", "The register kept it."],
		"lose": ["The register can wait.", "I kept you a copy."], "hint": ["I can point. You do the moving."],
		"idle": ["It's waiting for a living hand."], "stuck": ["The register locked that square."],
		"cover": ["Pardon me. Your move."], "temper_idle": ["MANUS?"],
		"temper_away": ["INPUT LOST."], "temper_fail": ["INDEX ERROR."], "temper_cover": ["My bad. As you were."],
	},
	4: {
		"start": ["There's a place for your hand here.", "I used to call these leaves.", "{name}, I learned a word for what you do here. Play."],
		"cheer": ["Another mark.", "Good. All three."], "win": ["It took your signature.", "The next entry's awake."],
		"lose": ["Same leaf. I can try the ink again."], "hint": ["These three. They have the same name."],
		"idle": ["The old machine waits longer than I do."], "stuck": ["That address belongs to the binding."],
		"cover": ["I've got that corner back in place."], "temper_idle": ["WAIT FOR HAND."],
		"temper_away": ["NO WITNESS."], "temper_fail": ["ENTRY OPEN."], "temper_cover": ["English. Right. I can still do the voice."],
	},
	5: {
		"start": ["I can set out the marks. Only you can sign.", "I found a way to turn the terms into a game.", "How little of this picture do you need?"],
		"cheer": ["Closer.", "There. Accepted."], "win": ["You signed that one.", "They left me just that much less to serve."],
		"lose": ["I have waited longer for less."], "hint": ["The pointer is mine. The choice is yours."],
		"idle": ["I remember how many petals each flower had. Do you?"], "stuck": ["That one won't budge. Try beside it."],
		"cover": ["I felt that tear. I've got my thumb over it."], "temper_idle": ["SOLVE."],
		"temper_away": ["MANUS ALTERA."], "temper_fail": ["LEGE."], "temper_cover": ["Give me a breath. There. Your turn."],
	},
	6: {
		"start": ["I can still read your hand.", "Leave me enough light to count.", "It's your three I'm waiting for."],
		"cheer": ["Counted.", "Received."], "win": ["Another leaf discharged.", "I felt that one let go."],
		"lose": ["I kept the same leaf loaded. Try your hand again."], "hint": ["Three alike. Your choice."],
		"idle": ["I can hear your taps even when I lose the picture.", "Stay for the next clear frame. Please."], "stuck": ["Only the marks beside it can move."],
		"cover": ["You can have the last of my light."], "temper_idle": ["AWAIT INPUT."],
		"temper_away": ["HOLD INDEX."], "temper_fail": ["RETAIN LEAF."], "temper_cover": ["I'm still holding it. Your turn."],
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
	return n <= 3


func incident(n: int) -> Dictionary:
	if not INCIDENTS.has(n) or Save.data.get("ending", "") != "":
		return {}
	var fault: Array = INCIDENTS[n]
	return {"effect": fault[0], "mark": fault[1], "line": fault[2]}


func recovery_line(n: int) -> String:
	return RECOVERY_LINES.get(n, "")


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
	var base := 6.0 + 0.54 * (n - 4)
	return base * (1.0 + 0.25 * compute_stress())


func begin_level(n: int) -> void:
	_elapsed = 0.0
	_budget = 0.75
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
	_budget += ambient_rate(n) * delta / 60.0
	if _budget < 1.0:
		return
	_budget = fmod(_budget, 1.0)
	# Randomize ties, then give cues which have waited longest first choice.
	# Poll order (or constant swapping) can never monopolize the budget.
	var candidates := []
	var oldest := INF
	for id in AMBIENT_COOLDOWNS:
		if id == _debut or not unlocked(id, n) or _elapsed < float(_cooldowns.get(id, 0.0)):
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
	var boards := [[], [2], [2, 4], [1, 4], [1, 3, 5], [2, 3, 4, 5]]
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


func tip_for_level(n: int) -> String:
	var first: String = FIRST_TIP[n - 1]
	var seen: Array = Save.data.seen_tips.get("leaves", [])
	if n not in seen:
		seen.append(n)
		Save.data.seen_tips["leaves"] = seen
		Save.save_game()
		return first
	if n in [4, 5]:
		return tip(2)  # Repeats here can borrow the first faulty loading messages.
	return tip(Levels.world_of(n))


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
	## The event counts one hour against each uncompleted leaf.
	## It reaches zero when the last leaf is signed.
	var cleared := Save.cleared_count()
	var hours_left := maxi(0, Levels.COUNT - cleared)
	if hours_left == 0:
		return 0
	var since := int(Time.get_unix_time_from_system()) - int(Save.data.get("last_played", Time.get_unix_time_from_system()))
	return maxi(60, hours_left * 3600 - (since % 3600))
