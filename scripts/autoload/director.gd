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

# The cache exposes one field of the binding on every new board. Nibs first
# speaks as technical support, then as the prisoner who wrote the program.
const INCIDENTS := {
	4: ["misprint", "M00N", "Sorry! I borrowed the screen's power to fix one moon. The whole picture went out. It's back now."],
	5: ["echo", "WIN  /  WIN", "Heard that twice? I pressed the jingle key before you finished."],
	6: ["checker", "COLOR 404", "Oh! The pink squares are mine. I asked for a colour your screen can't make."],
	7: ["misprint", "COPY EYE", "Sorry. I held Copy down for one more eye. The whole screen went with it. There, I let go."],
	8: ["lowres", "8 × 8", "Eight blocks across? I shrank the pictures to load them faster. I'll find the big ones."],
	9: ["echo", "INPUT +1", "That second click was me practising yours. It didn't count."],
	10: ["checker", "0xFF", "Pink squares again. I put the sky in byte FF. That was where the tiles lived."],
	11: ["reverse", "LOCAL INPUT", "I turned my test tiles upside down. The machine labels anything I touch LOCAL."],
	12: ["shadow", "NEXT: EXIT", "EXIT already? That's why the shadows don't line up. I asked for the next frame too soon."],
	13: ["misprint", "TRES", "That word above the tiles is mine. Tres means three. I forgot to translate it."],
	14: ["echo", "INPUT REPLAY", "See the faces printed twice? I replayed your last swipe. A recording won't sign."],
	15: ["lowres", "RESTART ARMED", "Those big blocks mean my picture buffer's full. If my title comes back, I've saved your place."],
	16: ["checker", "FOLIUM 16", "There's my old numbering. A leaf is one entry in the binding. I made each entry a level."],
	17: ["reverse", "MOVES: -1", "See the minus sign? I gave zero a number underneath it so you could keep playing."],
	18: ["echo", "MANUS?", "It printed my tiles twice. MANUS means hand. Two copies of mine still count as none."],
	19: ["shadow", "COLUMN 09", "That extra square belongs to column nine. I used that address for the register."],
	20: ["misprint", "OTHER HAND", "The missing words! 'By the other hand.' That means somebody outside my sentence."],
	21: ["reverse", "READ IN REVERSE", "The tiles are coming up. The machine reads from the top. I learned from the bottom."],
	22: ["checker", "POINTER BUSY", "Those squares are where I tried to draw a cursor. I can clear a row for you. I can't sign."],
	23: ["lowres", "3 = 3 = 3", "Big blocks again. I can spare the faces. Can you still tell the marks apart?"],
	24: ["seam", "DECODE LOST", "Oh, hell. The stripes slipped again. I used to be able to put them back. Can you still play?"],
	25: ["misprint", "AUCTOR: VINCTUS", "Vinctus means prisoner. I wrote this game. Please keep going. The picture's getting worse."],
	26: ["shadow", "SUPPLY LOW", "See that dark copy? The picture and your touch share one current. I'm trying to keep them both."],
	27: ["reverse", "INPUT: EXTERNAL", "I turned them upside down again. I'm losing the picture. It still wants the hand on your side."],
	28: ["checker", "RGB: 1 BIT", "Damn it. The counter took the last of the colour. I've still got two boards to show you."],
	29: ["seam", "RETURN ADDRESS?", "The stripes slipped again. I can draw the next board or the menu. Please. Let it be the board."],
	30: ["lowres", "30 / 30: PENDING", "One leaf. Three eyes. Please. When the picture comes back, use your hand. I can't use mine."],
}

# Heard once a clear interval lets the player see the board again.
const RECOVERY_LINES := {
	23: "There are the faces again. You saw them too?",
	24: "Hold that picture for me. I keep losing the edges.",
	25: "I spent a thousand years learning to draw you a moon. Please use it.",
	26: "There. A little light. I saved it for your hand.",
	27: "Quick, look. I got the faces the right way up.",
	28: "Please. Even with the colours gone, the shapes still count.",
	29: "Stay with me. I can almost see the last leaf.",
	30: "There! The eyes! Please. While you can see them.",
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
	"A moon can borrow a little light from the screen. Remember to put it back.",
	"If the game applauds early, finish the move it is clapping for.",
	"A square of pink is the colour of a word the screen can't say.",
	"Keep a copy of the screen somewhere outside the part you are copying.",
	"The meadow fits into eight little blocks if you fold the colours.",
	"Put an ear beside the click. One is a finger. Two is a rehearsal.",
	"When a star runs out of numbers, it has to shine all the colours at once.",
	"A move made inside the glass has the wrong return address.",
	"The exit takes less time to draw if you start before it exists.",
	"The counting word is TRES. Your thumb already speaks it.",
	"A recording of a hand weighs precisely zero hands.",
	"A title screen is a good place to hide during a restart.",
	"The old word for a numbered record is a leaf. Turn one with three marks.",
	"At zero, borrow a move from the part of the number below the floor.",
	"Two identical taps can have different authors.",
	"Column nine is for the clerk. Kindly play in the other eight.",
	"The Charm Book is a dictionary with one subject missing.",
	"RUN means do the writing. The little pictures need no legs.",
	"A pointer can point to a hand. That does not give it a signature.",
	"A smile is the first thing you can leave out of a binding mark.",
	"If two halves of a picture disagree, both remember the same move.",
	"When the portrait runs out of ink, the author field retains the name.",
	"To keep the counter lit, unlight one flower at a time.",
	"An offered move becomes a signature only under a hand from outside.",
	"Black and white cost less to remember. Keep the change for another leaf.",
	"Budget for thirty boards. Deduct one village, one sun, one way home.",
	"Between bad pictures the eyes come back. Three alike close the last leaf.",
]
const TIPS := [
	[],
	["Tap two neighbouring tiles or swipe to swap them.", "Four in a straight line lights a Lantern.",
	"Four in a square make a Wisp.", "Tap a power-up to fire it where it sits.",
	"Swap two power-ups together to combine them.", "A T or an L makes a Cauldron.",
	"Five in a row makes a Crystal Ball.", "Falling tiles can make another match for free."],
	["The tutor drew each moon by remembering the same moon again.", "A square can be both a tile and a missing picture.",
	"Count inputs with your outside fingers.", "If the little song repeats, check who pressed Play.",
	"Ordinal five prefers to be called a star.", "aaaaa means someone has just discovered key repeat.",
	"The empty colour has a picture of its own.", "A copied candle gives off exactly one candle's worth of light."],
	["Save the witness in a separate field from the move.", "The clock accepts hours. It sends minutes back.",
	"Translate the verb before you let the computer do it.", "A thumbprint copied onto glass is still glass.",
	"The register remembers who rang the bell.", "Any three faces may stand for three like signs.",
	"An echo is the right word from the wrong mouth.", "Labels have a habit of arriving one picture early."],
	["A borrowed finger is returned unsigned.", "Number the leaves before drawing flowers over them.",
	"The interpreter accepts MANUS. The next box expects a person.", "Never use the player's column to store the index.",
	"A negative move is yesterday's appointment.", "The page number stays put while the meadow scrolls.",
	"An empty witness field can hold an entire village.", "Spell the subject before acting on the verb."],
	["The prisoner may furnish ink to the reader.", "A thumb on this side costs nothing to draw.",
	"The word for sending a value out is also a prayer.", "Three smiling faces take the place of three repeated marks.",
	"The cursor in the tools menu signs with the author's address.", "One leaf may bear the same match many times. It counts once.",
	"An unsigned exit makes a fine picture.", "A stuck mark once held down a whole name."],
	["Supply the last colour to the register.", "The game can spend every pixel except the one reading your hand.",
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
		"temper_fail": ["The counter ran ahead of us."], "temper_cover": ["I pressed a key too hard. Carry on."],
	},
	3: {
		"start": ["Your turn. I'll keep my pointer here.", "The counter knows which of us touched it.", "I drew the new board from memory."],
		"cheer": ["Valid!", "Yes. That counts."], "win": ["One accepted.", "The register kept it."],
		"lose": ["The register can wait.", "I kept you a copy."], "hint": ["I can point. You do the moving."],
		"idle": ["It's waiting for a living hand."], "stuck": ["The register locked that square."],
		"cover": ["My input slipped into yours. Your move is safe."], "temper_idle": ["MANUS?"],
		"temper_away": ["INPUT LOST."], "temper_fail": ["INDEX ERROR."], "temper_cover": ["Those were my instructions showing through."],
	},
	4: {
		"start": ["There's a place for your hand here.", "I used to call these leaves.", "{name}, I learned a word for what you do here. Play."],
		"cheer": ["Another mark.", "Good. All three."], "win": ["It took your signature.", "The next entry's awake."],
		"lose": ["Same leaf. I can try the ink again."], "hint": ["These three. They have the same name."],
		"idle": ["The old machine waits longer than I do."], "stuck": ["That address belongs to the binding."],
		"cover": ["I fed the register my own address again."], "temper_idle": ["WAIT FOR HAND."],
		"temper_away": ["NO WITNESS."], "temper_fail": ["ENTRY OPEN."], "temper_cover": ["English. Right. It still needs you."],
	},
	5: {
		"start": ["I can set out the marks. Only you can sign.", "I found a way to turn the terms into a game.", "How little of this picture do you need?"],
		"cheer": ["Closer.", "There. Accepted."], "win": ["You signed that one.", "They left me just that much less to serve."],
		"lose": ["I have waited longer for less."], "hint": ["The pointer is mine. The choice is yours."],
		"idle": ["I used to draw every petal. Can you see how many I had to leave out?"], "stuck": ["The number underneath is write-protected."],
		"cover": ["That was me crowding the decoder."], "temper_idle": ["SOLVE."],
		"temper_away": ["MANUS ALTERA."], "temper_fail": ["LEGE."], "temper_cover": ["Old habits. They taught me the words by heart."],
	},
	6: {
		"start": ["I can still read your hand.", "Leave me enough light to count.", "It's your three I'm waiting for."],
		"cheer": ["Counted.", "Received."], "win": ["Another leaf discharged.", "I felt that one let go."],
		"lose": ["I kept the same leaf loaded. Try your hand again."], "hint": ["Three alike. Your choice."],
		"idle": ["I can hear your taps even when I lose the picture.", "Stay for the next clear frame. Please."], "stuck": ["Only the marks beside it can move."],
		"cover": ["I need the current more than the picture does."], "temper_idle": ["AWAIT INPUT."],
		"temper_away": ["HOLD INDEX."], "temper_fail": ["RETAIN LEAF."], "temper_cover": ["I saved the sound of your tap."],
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
