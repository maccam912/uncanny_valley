# Uncanny Valley: Horror Design Doc

Dec 4, 2026 · @Matthew Koski

## Premise and the disguise

Uncanny Valley is a cute occult match-3 that is really a demon in disguise. Every level the player clears breaks one of the seals holding it in, and the last level asks them to put the seals back.

> Uncanny Valley looks like every free mobile game you've ever deleted. Pastel candles, smiling little skulls, a level map winding through a sleepy purple valley, and a round imp named Nibs who is so glad you're here. The art is a bit off, and Nibs has one finger too many. The first wrong thing is small: the hint arrow points at a move that isn't on the board. Then the same tile keeps dropping, level after level, until you notice it's spelling something. Nibs learns your name. The daily login bonus turns into a daily offering. Eventually you figure out what all the cute stuff was for. The whole game is a disguise, and every match you made broke a seal. The final level is match-3 in reverse, and you're putting the seals back.

**What's under the board.** The board is a binding: sixty seals, one per level, and the thing under it can't break any of them itself. So it wrapped the binding in the most harmless thing it could find, a free-to-play puzzle game, and waited for somebody bored on a couch. Nibs is the face it wears. Its real name can't be displayed; when Nibs finally says it, the text renders as missing-glyph boxes (□□□□), and it never renders correctly anywhere in the game, endings included.

**Rules of the disguise.** These keep the weirdness feeling authored instead of random. Every glitch in this doc should obey them.

1. **It copied cute without understanding it.** Every asset imitates a free-to-play hit and gets one detail wrong: an extra finger, melted lettering on a sign, a smile with a second row of teeth tucked behind the first. This is where the AI-art look lives.
2. **The rules never lie.** Counters, goals and text are always true. The disguise only hides things in presentation, so a player who zooms in on the results screen can read the seal count from level 1.
3. **It has to be invited.** Every step forward takes a tap from the player: Continue, Accept, Allow. Free-to-play prompts are how it collects consent.
4. **Stress makes the costume slip.** Losing streaks, long sessions, quitting mid-level and playing after midnight all raise the glitch rate. A player on a winning streak gets a cleaner game.
5. **It never says anything occult in its own voice until World 5.** The candles and skulls are just "the aesthetic."

**The board.** Six tiles: a smiling candle, a sleepy moon, a skull wearing a bow, a winking eye, a round little bat and a potion bottle. Each one is also a stroke of a sigil, so a full board seen zoomed out is part of a summoning circle. The doodled rug pattern behind the board is that circle at low opacity, and it gets darker and more precise every world.

**Occult imagery stays cartoony and generic.** Pentagrams, summoning circles, candles and sigils are all fine. The game can brush against religion, but it never names, quotes or targets any specific one.

**The demonic language.** Apart from English, the game has one made-up script and language that belongs to the thing under the board. It shows up on the seals, in the fine print of the binding, around Nibs's W6 mask and in the whispers under the reversed music. The script is a cipher of English, so dedicated players can decode it.

## Structure and pacing

The game is six worlds of ten levels, about two to three hours, with the first wrong thing two minutes in. Each world opens clean, wears down over its ten levels and ends on a scripted beat at level 10.

| World | Act | What the player believes | Level 10 beat |
| --- | --- | --- | --- |
| W1 | The pitch | It's a cute, slightly cheap puzzle game. | The win celebration plays twice, the second time a beat late. |
| W2 | The pitch | It has a couple of weird bugs. | The results-screen stars blink, and there are teeth in the confetti. |
| W3 | The seams | Something is off on purpose, and Nibs keeps covering for it. | A fake crash, and the app relaunches to a splash screen where Nibs has one eye. |
| W4 | The seams | The game is haunted. | The Charm Book completes: UNDER THE BOARD. |
| W5 | The slip | Something wants out, and Nibs is its face. | Nibs says its real name, □□□□. The seal counter reads 10. |
| W6 | No costume | It's begging, bargaining and threatening. | The counter hits 0 and the door at level 23½ opens. |
| Finale |  | The player can still put it back. | One of three endings. |

&#91;embedded content: design targets from this doc · 7 glitch families across 6 worlds\]

Board, visuals and UI misbehave from World 1, sound and the free-to-play rituals turn in World 3, and the phone itself joins in World 4. The tiers: deniable means one frame that could be a real bug; repeats means it keeps happening and Nibs covers for it; admitted means Nibs stops covering; hostile means the disguise is gone.

**Rhythm inside a world**

1. **Levels 1 to 3 are clean.** A new Nibs render, fresh music and no glitches. The relief is what makes the next glitch land. World 1 is the exception, with the phantom hint at level 3.
2. **Levels 4 to 7 carry ambient glitches** from the director, plus the world's one new glitch.
3. **Levels 8 and 9 build.** Silence returns, and the world's new glitch repeats more often.
4. **Level 10 is the scripted beat.** Players should put the phone down thinking about it.

## Glitch catalog

There are 35 glitches in five families below. The free-to-play rituals and Nibs have their own sections. Each glitch has a first appearance and a way it escalates, and once one starts it never fully stops.

"First" is world and level: W2-5 is World 2, level 5. The level map numbers levels globally, so W3-3 is level 23.

### Board and mechanics

| Glitch | What the player sees | First | How it escalates |
| --- | --- | --- | --- |
| Phantom hint | After a few idle seconds, the hint arrow suggests a swap into a ninth column that isn't there. | W1-3 | The arrow points off the board, then at the phone's edge. In W5 it points at the spot where the player's thumb rests. |
| Lucky streak | The eye tile drops five times in a row and a "Lucky!" banner fires. | W1-7 | Eye odds rise every world. By W6 most refills are eyes, and they follow the player's finger. |
| Charm letters | Rare charm tiles carry a letter and go into the Charm Book collection page. | W1-5 | The book fills left to right, U N D E R T H E B O A R D, one letter every few levels. It completes at W4-10. |
| Praise words | Combo callouts read Spooky! Hexcellent! Wicked! | W2-1 | One word turns each world: Excellent. Again. Closer. Open. In W6 every combo says Thank you. |
| Stuck tile | One tile won't swap, and there's no lock icon. Nibs: "not that one!" | W2-5 | More stuck tiles each world. In W5 the player learns these are seals it can't break alone. |
| Self-cascade | The board keeps cascading after it should settle, and the score climbs with no input. | W3-2 | It runs longer each time. Only backgrounding the app stops it. |
| Undo | A tile the player swapped slides back by itself. | W3-6 | Whole moves rewind. This quietly teaches the finale's mechanic. |
| Negative moves | The moves counter hits 0, then -1, and the level carries on. | W4-4 | From W6 on, a level can't be failed. It won't let the player stop. |
| Ninth column | The column from the phantom hint appears outside the board frame, painted in realistic textures. | W4-8 | It gains a row per level, so W6 boards are lopsided and too big. |
| Upward refill | One refill falls up instead of down. | W5-1 | It happens after every loss in W5 and W6. |
| The hand | The 4-match special, a cute lantern, is replaced by a six-fingered hand that grabs a row. | W5-3 | The hand starts grabbing tiles the player didn't target. |

### Visuals

| Glitch | What the player sees | First | How it escalates |
| --- | --- | --- | --- |
| Melted signs | Shop signs on the valley map have garbled AI-style lettering. | W1-1 | The lettering gets more legible each world. In W4, three signs in a row read LET, ME, OUT. |
| Board doodle | The rug sigil behind the board is wobbly and sticker-like. | W1-1 | Its geometry gets more correct each world. In W6 it's a precise, ruled circle. |
| Missing texture | One tile flashes magenta-and-black checkerboard for a single frame. | W2-2 | It spreads to background props, then to Nibs in W5. |
| Villagers | Cute villagers along the map path face the path. | W2-1 | More of them face the camera each world. By W4 they all do, in every world including old ones. |
| Teeth confetti | Level-complete confetti has a few tiny teeth mixed in. | W2-10 | More teeth each world, then adult teeth. |
| Level 23½ | A locked node appears on the map between levels 23 and 24. | W3-4 | Its path grows off the edge of the map. It's the finale's door. |
| Low-res drop | The whole screen drops to a blurry resolution for a beat, as if the disguise ran out of budget. | W3-3 | Drops last longer, and the true palette of deep red and wet black shows through the blur. |
| Wrong shadows | Tiles cast shadows from a light that isn't in the scene. | W3-9 | The shadow becomes a hand, then a head leaning over the board from the player's side of the glass. |

### Audio and haptics

| Glitch | What the player hears or feels | First | How it escalates |
| --- | --- | --- | --- |
| Pitch drift | The match chime is a little lower than it was. | W3-1 | Lower every world. By W6 it's a low bell. |
| Missing bar | The world music loop skips a bar. | W3-4 | The gap fills with a breath. In W5 the loop plays backwards underneath itself. |
| Heartbeat | The phone vibrates in a slow heartbeat during long cascades. | W3-5 | In W5 it knocks back when the player taps the board, like something on the other side of the glass. |
| Dead silence | All audio cuts except the player's own taps. | W3-7 | Silence comes before every scripted beat, so players learn to dread it. |
| Room tone | The birds and wind chimes in the map ambience thin out. | W4-1 | A low indoor room tone grows underneath, like being inside somewhere very large. |

### UI screens

| Glitch | What the player sees | First | How it escalates |
| --- | --- | --- | --- |
| Seal counter | Tiny text on the results screen reads "Seals 59". It's honest from level 1. | W1-1 | The font grows every world. By W5 it's the biggest number on the screen. |
| Loading tips | "Tip: match four to make a Lantern!" | W2-1 | "Tip: it's warmer in here when you play." Later: "Tip: you can stop. You won't." |
| Stars blink | The three results-screen stars blink once. | W2-10 | In W5 they're eyes, and they close when the player loses. |
| Rate us | The standard five-star rating prompt. | W3-5 | Each star the player taps draws one line of a pentagram. Five stars closes it. |
| Fake crash | The board freezes, the screen goes black and the app "relaunches" to a splash where Nibs is missing an eye. | W3-10 | Later relaunches skip the splash and drop into a level the player didn't pick. |
| Settings | A new toggle appears, switched on and greyed out: "Keep door open." | W4-2 | The volume slider creeps back up after the player lowers it. |

### Phone and OS

| Glitch | What the player sees | First | How it escalates |
| --- | --- | --- | --- |
| Clock | Playing between midnight and 4 a.m. quietly raises glitch odds. | W1-1 | From W5, Nibs comments on the time. |
| Night pings | Local notifications in Nibs's voice: "Nibs misses you!" | W4-1 | "You left mid-level." Then, only after midnight: "Are you up?" Never more than one a day. |
| App icon | On Android, Nibs's face on the app icon turns a few degrees between sessions. | W4-6 | It keeps turning until it faces the next app over. iOS shows a system notice on icon changes, so use it there once, as a beat. |
| Battery | Nibs notices when the battery is low. | W5-2 | "You're at 12%. Plug in. Stay." |
| Reinstall memory | A player who deletes and reinstalls the game is greeted by name. | W5-1 | "You tried to leave." See implementation notes for how. |

## Nibs

Nibs gets a more realistic render every world, and every upgrade makes it less cute. In the story, each time the player notices something, the thing under the board puts on a better costume. So each world opens with a freshly upgraded, perfectly polished Nibs, like an apology, and that costume wears down over the next ten levels.

| World | Render | Voice and behavior | The tell |
| --- | --- | --- | --- |
| W1 | Flat sticker: two colors, a thick outline, huge eyes, stubby horns. | Chirpy babble with subtitles. Calls the player "friend" and cheers every match. | Six fingers on one hand, visible only in the celebration pose. It blinks a beat after it should. |
| W2 | Plush toy: soft shading and fuzzy texture, like a render of a stuffed animal. | A few real words slip into the babble. It remembers the player's best score and brings it up. | Its eyes follow the player's finger across the board. There's stitching around the mouth. |
| W3 | Glossy vinyl figure, like a shiny collectible toy. | Speaks the player's language. Says "we" instead of "you." Covers for glitches: "Silly game!" | A second row of teeth shows when it laughs. Its shadow is taller than it is. |
| W4 | Skin: the same cartoon proportions with pores, wet eyes, eyelashes and a breathing idle. | Uses the player's name and asks for things: notifications, one more level, playing at night. | It sweats when the player is losing. The breathing continues while the game is paused. |
| W5 | Seams: the cute model is a shell, and rips show checkerboard and realistic textures underneath. | Drops the act in pieces. Pleads, flatters and bargains, then says its real name: □□□□. | Lip-sync drifts away from the subtitles. It sends notifications it later denies sending. |
| W6 | Mask: the W1 sticker face held up in front of something that never fully renders, like negative space, too many hands or a lattice of eyes. | No babble and no Nibs voice. Short sentences, and it doesn't say please. | None. It stopped hiding. |
| Finale | Snaps back to the W1 sticker whenever the player is winning, trying to be loved again. | Begs, plays the World 1 theme and offers infinite lives. | Sealed, it flattens into a sticker on the outside of a closed box. Freed, it steps out of the board frame and over the HUD. |

This is what makes the title literal. Sticker and plush sit on the friendly slope of the uncanny valley curve, the vinyl figure is near the top, skin is at the bottom of the valley, and the last two forms are off the chart.

&#91;embedded content: Mori's uncanny valley curve, schematic · Nibs's forms placed as this doc describes them\]

The only time Nibs climbs back up the curve is the finale, where it snaps back to the W1 sticker whenever the player is winning.

**Rules for animating Nibs.** Keep the W1 idle loop identical in every world so changes read as changes. Introduce only one new tell per world. Nibs never reacts to a glitch as it happens, so players have to notice it on their own.

## Free-to-play rituals

Every free-to-play prompt is a door the player opens. Each one starts as a normal mobile-game feature, turns in a later world, and every yes adds to a hidden consent score that makes the finale harder. The game itself is free, with no purchases, energy system or real ads, so every feature here is a parody inside the fiction.

| Feature | Starts as | Becomes | Turns in | Counts as a yes |
| --- | --- | --- | --- | --- |
| Daily login | A 7-day calendar of coins and boosters. | "Daily offering." The rewards become things the player gives: a candle, a song, an hour. The calendar has 13 days. | W3 | Claiming the day |
| Lucky wheel | A daily prize wheel. | Slices fade to blank one by one until a single slice is left. It always lands there. | W3 | Spinning |
| Watch an ad | "Watch an ad for an extra move." The ad is a fake trailer for Uncanny Valley itself. | Ads for products that don't exist, then footage of an empty room in the valley, then Nibs pleading into the camera. | W3 | Watching to the end |
| Piggy bank | Coins pile up in a little piggy bank the player can crack open. | The piggy bank is a seal. Cracking it pays out coins and breaks a seal early. | W3 | Cracking it |
| Lives | Five hearts that refill over time. | The hearts are drawn more anatomically each world. In W5 they beat. | W4 | None |
| Ask a friend | "Ask friends for lives!" opens the share sheet. | The share text changes to an invitation, and Nibs explains it needs more doors. | W4 | Sending a share |
| Terms update | The real, short terms screen at first launch. | "We've updated our Terms." Scrolling to the bottom shows the binding written in plain language. | W4 | Tapping Accept |
| Notifications | Never asked for at launch. | Nibs asks if it can "reach you." | W4 | Allowing |
| Pact Pass | A season pass with free reward tiers. | The tiers read like contract clauses, and the last tier's reward is "Out." | W5 | Claiming a tier |
| Event timer | "Spooky Season starts in 3d 4h!" | It runs in real time, and every cleared level takes an hour off. It hits zero at W6-10, when the finale's door opens. | W5 | None |

**Every prompt has a real No.** Declining never blocks progress. It costs something small and in-world instead: Nibs sulks for a level, or the map gets a little darker.

**The consent score pays off in the finale.** Each yes gives the thing under the board more strength in the reverse match-3, as extra tiles it gets to drop. A player who refused everything gets an easier finale and a unique line: "You never once let me in."

## The finale

The finale is level 23½, and it plays match-3 backwards. The player fills the board so that no three tiles line up, while the thing under the board tries to make matches. The last seal closes only if the player stops touching the phone.

**Setup.** The door opens after W6-10. The board is drawn upside down and Nibs says "turn it over," so the player physically flips the phone. An accessibility setting skips the flip.

**The tile pool is the player's own history.** The game has logged every match they made, and the counter over the tray shows the real total: "You made 4,312 matches. Put them back."

**Rules.**

1. The board starts as rubble: cracked seal fragments and empty cells.
2. The player places one tile per turn from a tray of three.
3. Any placement that makes three in a row shatters those tiles and cracks a seal. The puzzle is to fill the board with zero matches, like a no-three-in-a-row logic puzzle.
4. After each placement, the thing takes a turn and swaps two tiles to try to force a match. It uses the self-cascade and the hand from earlier worlds. Its swaps per turn scale with the consent score.
5. Each row completed with no matches restores one seal, and the seal counter climbs back toward 60.
6. There are six boards, one per world in reverse order. The art rewinds as the player wins, from W6's hostile palette back to W1's pastel valley.

**Nibs during the finale.** It snaps back to the W1 sticker whenever the player is winning. It plays the World 1 theme, offers infinite lives and shouts "Hexcellent!" when the player slips and makes a match.

**The last seal.** On the sixth board, the final empty cell can't be filled without making a match, whatever is in the tray. Nibs, in its sweetest voice, asks the player to tap it. The seal closes on its own after 60 seconds of the player touching nothing. The way to win is to stop playing.

**Endings.** Failing a board just restarts that board. The bad ending only happens by choice, or by a slip during the final 60 seconds.

| Ending | How the player gets it | What the game is like afterward |
| --- | --- | --- |
| Sealed | Wait out the final 60 seconds. | Endless mode unlocks and the game stays faintly haunted: the eye tile blinks now and then. The title screen shows Nibs as a sticker on a closed box. The player is the warden now. |
| Out | Tap the final cell. | The game becomes perfectly normal: clean art, no glitches and a new, generic mascot. Nothing is inside anymore. Weeks later, one last notification arrives signed by Nibs. A reinstall resets everything to World 1, with Nibs back inside. |
| Never let in | Seal it with a consent score of zero. | The Sealed ending, plus a gold lock on the box and the closing line "You never once let me in." |

The inversion is the point. The good ending leaves the game haunted, and the bad ending leaves it clean, because the thing that was in it has left.

## Retention and audience

The biggest risk is players deleting the game in the first five minutes because it looks like cheap slop. The fix is to show something wrong within two minutes and to make the cheapness look deliberate from the first screen.

**Keeping players past the slop**

- **Something wrong by minute two.** Levels 1 to 3 run under a minute each, so the phantom hint at W1-3 lands about two minutes in.
- **Tells nobody can miss.** Nibs's six-fingered celebration pose fires on the very first win, and the first map screen has melted signs. A player who spots them feels clever rather than cheated.
- **A reason to come back.** From W2, backgrounding the app mid-level means the next launch opens with Nibs asking where they went.
- **Lives never actually block play.** When the hearts run out, Nibs "gives you one, just for you." Real waiting would turn the satire into the thing it mocks, and the gift is manipulation anyway.
- **Per-player secrets.** The player's name, their consent score and their real match total make every playthrough a little different, which gives streamers and word of mouth something to compare.
- **Measure where people quit.** Anonymous level-quit data shows where to move glitches earlier.

**Letting kids self-select out**

- **A plain content warning at first launch**, before any cute screen and not in character: "This game contains horror, disturbing imagery and psychological themes. It isn't meant for children." Like Doki Doki Literature Club's, it also tells the right players the horror is coming.
- **Store page honesty.** Four cute screenshots and a fifth with a glitched board. The description ends with the same warning. The trailer is 25 seconds of cute and 5 seconds of wrong.
- **An age rating that matches the content**, and an icon that is cute but subtly off, with mismatched eyes, so it doesn't read as a kids' game in a store grid.
- **Free, with no purchases or ads**, so the game has no commercial reason to appeal to kids.

## Implementation notes for mobile

Most of the horror runs through one system, a glitch director, plus a few shaders and a handful of phone features that each have platform limits worth knowing before you design around them. The game is built in Godot.

**Engine: Godot**

- **Uncanniness is built in.** A full-screen shader layer can glitch every screen, menus included, and audio buses handle pitch drift and muffling at runtime.
- **Notifications come from a plugin.** The community Notification Scheduler plugin covers local notifications on Android and iOS.
- **One small native plugin per platform covers the rest:** haptic patterns, the app icon, the Keychain flag and battery level. Use Swift via SwiftGodot on iOS and a Kotlin plugin on Android. Build it first, since it's the riskiest part.
- **Video format.** Godot's video player plays Ogg Theora, so encode the fake ads as .ogv.

**Glitch director**

- Each glitch is a data entry: family, tier, earliest level, cooldown, one-shot or repeatable, and preconditions.
- Scripted beats are fixed per level, at most one per level, and always fire. Ambient glitches are rolled from a budget per minute.
- A stress value drives the ambient budget: recent losses, session length, quitting mid-level, wasted moves and local time after midnight. That makes rule 4 of the disguise systemic.
- Silence before a scripted beat is part of the beat, so the director owns the audio mix too.

**Rendering**

- Build Nibs as one 2D rig with a texture set per world, rather than six separate models, so the idle loop stays identical.
- Skin in W4 can be a normal map plus a wet specular pass on the same sprite. The W5 rips are a dissolve mask that reveals a second layer underneath.
- Missing texture is a material swap to a checker shader. The low-res drop renders to a small target and upscales with nearest-neighbor filtering. The palette slip is a color lookup table swap.
- Fake ads are short pre-rendered video clips, not live scenes.

**Art pipeline.** Start with real AI-generated art. The deliberate tells, like six fingers and melted signs, can be prompted for or painted in afterward. Keeping Nibs recognizable across six render styles is the part most likely to need hand cleanup.

**Phone features and their limits**

- **Player name.** Ask for it on the profile screen. Since iOS 16, apps without a special entitlement get a generic device name instead of the user's.
- **Reinstall memory.** On iOS, Keychain items have historically survived an app being deleted. On Android, Auto Backup can restore app data on reinstall if the user has backups on. Store only the player's name and a played-before flag there, so a reinstall still resets progress and endings. Say so in the privacy policy, and test on current OS versions before building a beat on it.
- **Notifications.** Use local notifications only; no server is needed. Both iOS and Android 13+ require the player's permission, which suits the in-game ask.
- **App icon.** On iOS, changing the icon shows a system alert, so use it once as a deliberate beat. On Android, swapping icon aliases can drop the home-screen shortcut on some launchers, so test widely.
- **The phone flip.** Recent iPhones don't let apps rotate to upside-down portrait. Keep the app in portrait and use the gravity sensor to detect the flip, then rotate the board yourself.
- **Battery level** is readable without any permission on both platforms.
- **Haptics.** Core Haptics on iPhone handles the heartbeat and knock patterns well. Android vibration quality varies a lot by device, so give each pattern a simpler fallback.

**Things to avoid**

- **Fake OS dialogs.** Keep fake crashes inside the game's own visuals. Imitating system alerts risks store rejection, and the disguise only copies other games anyway.
- **The camera and microphone.** The permission prompt would make a great beat, but it raises privacy and review problems that pre-rendered footage avoids.
- **Flashing.** Keep flashes under three per second and add a setting that reduces flashing. Subtitle every line Nibs says, and let players turn off the flip and the haptics.

## Decisions

The rest of the doc follows these calls.

| Question | Decision |
| --- | --- |
| Engine | Godot. See implementation notes for why and what needs native code. |
| Price | Free, with no in-app purchases, no energy system and no ads. Every free-to-play feature in the game is a parody inside the fiction. |
| Art | Start with real AI-generated art, and hand-make pieces only where it falls short. |
| Length | Two to three hours: 60 levels at two to three minutes each. |
| Occult imagery | Pentagrams and summoning circles are fine if they stay cartoony and generic. The game can touch on religion but never singles out a specific one. |
| Out ending | Not permanent. A reinstall undoes it. |
| Consent score | Never shown to the player, in any form. |
| Nibs's real name | Never renders correctly, anywhere, endings included. |
| Language | English only, plus a made-up demonic language and script for some parts. |

## Asset list

This covers every asset the design above needs, grouped by type. "First needed" is the earliest level that uses it, so anything marked W1-1 blocks a first playable build.

### Characters

| Asset | What's needed | First needed |
| --- | --- | --- |
| Nibs, W1 sticker | Base 2D rig. Idle, late blink, talk, cheer, sulk, point (for hints), six-fingered celebration pose | W1-1 |
| Nibs, W2 plush | Texture set on the same rig, an eye layer that tracks the player's finger, mouth stitching | W2-1 |
| Nibs, W3 vinyl | Glossy texture set, laugh with a second row of teeth, oversized shadow sprite | W3-1 |
| Nibs, W4 skin | Pore texture, normal map, wet eye highlights, eyelashes, sweat overlay, breathing idle | W4-1 |
| Nibs, W5 seams | Three to five rip stages, realistic under-layer textures, checkerboard patches | W5-1 |
| Nibs, W6 mask | The W1 face as a flat mask, too many hands holding it, negative-space body, lattice of eyes | W6-1 |
| Nibs, finale | Sticker flattened onto a box, and a step out of the board frame over the HUD | Finale |
| Valley villagers | Six to eight cute characters, each with a face-the-path pose and a face-the-camera pose | W1-1 |
| Generic mascot | Clean, cheerful replacement mascot | Out ending |

### Tiles and board

| Asset | What's needed | First needed |
| --- | --- | --- |
| Six base tiles | Candle, moon, skull with bow, eye, bat, potion. Idle, selected, pop and hint-glow states for each | W1-1 |
| Eye tile extras | Pupil layer that follows the finger, blink | W1-7 |
| Charm tiles | Charm frame plus ten letter overlays: U, N, D, E, R, T, H, B, O, A | W1-5 |
| Lantern special | 4-match special, idle and firing | W1-1 |
| 5-match special | Second special tile, idle and firing | W1-1 |
| The hand | Six-fingered hand that replaces the lantern, with a grab animation | W5-3 |
| Stuck seal tile | Normal-looking tile with a faint seal mark visible only up close | W2-5 |
| Board frames | One per world, more ornate each world, cracked by W6 | W1-1 |
| Rug sigil | Six stages, from wobbly sticker doodle to precise ruled circle | W1-1 |
| Ninth column | Realistic-texture versions of all six tiles, plus a frame extension | W4-8 |
| Seal icon | Intact, cracked and broken states | W1-1 |
| Finale board pieces | Cracked seal fragments, empty sockets, restored seal | Finale |

### Map and environments

| Asset | What's needed | First needed |
| --- | --- | --- |
| Valley map areas | Six areas, one per world, each with a path, level nodes and props | W1-1 |
| Shop signs | Melted lettering in four legibility stages, ending with LET, ME, OUT | W1-1 |
| Level 23½ | Locked node, path growing off the map edge, open-door state | W3-4 |
| Title screen | Normal; Sealed with Nibs as a sticker on a closed box; gold-lock variant; Out | W1-1 |
| Splash screen | Normal, and a version where Nibs is missing an eye | W3-10 |
| Empty room | The large indoor room seen in the fake ads | W3-1 |
| Ending maps | W1 map dimmed for Sealed, spotless for Out | Endings |

### UI screens

| Asset | What's needed | First needed |
| --- | --- | --- |
| HUD | Moves, score, level goal, small seal count | W1-1 |
| Results screen | Stars in normal, blinking, eye-open and eye-closed states; seal counter that grows each world | W1-1 |
| Content warning | Plain, unthemed screen | First launch |
| Loading screen | Tip card layout with a Nibs pose | W1-1 |
| Profile | Name entry; avatars: default Nibs, then a silhouette holding a phone, lit from below | W1-1 |
| Settings | Standard settings plus the greyed-out "Keep door open" toggle | W1-1 |
| Daily login | 7-day calendar and 13-day offering calendar. Reward icons: coins, boosters, candle, song, hour | W1-1 |
| Lucky wheel | Wheel with prize slices, blanked-slice states, pointer | W1-1 |
| Piggy bank | Empty, full and cracked, plus a seal version | W1-1 |
| Lives | Heart icon in five stages from cartoon to anatomical, plus a beating animation | W1-1 |
| Ad button and player | "Watch an ad" button and a fake ad player frame | W1-1 |
| Share card | Image for the share sheet, normal and invitation versions | W1-1 |
| Charm Book | Collection page with 13 letter slots | W1-5 |
| Event banner | Countdown banner | W2-1 |
| Rate-us prompt | Five stars plus five pentagram-line overlays | W3-5 |
| Terms screens | Real short terms, and the "updated terms" with the binding at the bottom | W4-1 |
| Notification ask | In-game pre-permission screen with Nibs | W4-1 |
| Pact Pass | Track, tier cards in contract-clause styling, final "Out" reward | W5-1 |
| Fonts | Rounded display font, body font, the missing-glyph box for Nibs's name, and the demonic script | W1-1 |
| App icon | Main icon with mismatched eyes; Android rotation steps; one iOS alternate | Launch |
| Store art | Five screenshots, one glitched, plus a feature graphic | Launch |

### VFX and shaders

| Asset | What's needed | First needed |
| --- | --- | --- |
| Match particles | Pop, cascade sparkle, special-tile bursts | W1-1 |
| Confetti | Normal, with baby teeth, with adult teeth | W2-10 |
| Missing-texture shader | Magenta and black checker material | W2-2 |
| Palette tables | One pastel color table per world, plus the true palette of deep red and wet black | W3-3 |
| Low-res drop | Downscaled render with nearest-neighbor upscale | W3-3 |
| Shadow sprites | Wrong-direction tile shadows, a hand shadow, a head shadow | W3-9 |
| Fake crash | Freeze, black screen, relaunch transition | W3-10 |
| Pentagram line draw | Line-draw effect for the rate-us prompt | W3-5 |
| Wet skin lighting | Normal-map and specular pass for Nibs | W4-1 |
| Rip dissolve | Mask shader that reveals Nibs's under-layer | W5-1 |

### Video

| Asset | What's needed | First needed |
| --- | --- | --- |
| Fake ad: the game itself | 15-second fake trailer for Uncanny Valley | W1-1 |
| Fake ads: products | Two or three ads for products that don't exist | W3-1 |
| Fake ad: empty room | Slow footage of the empty room | W3-1 |
| Fake ad: Nibs | Nibs pleading straight into the camera | W5-1 |
| Store trailer | 25 seconds of cute, 5 seconds of wrong | Launch |

### Sound effects

| Asset | What's needed | First needed |
| --- | --- | --- |
| Tile movement | Swap, invalid swap, tile land | W1-1 |
| Matches | Match of 3, 4 and 5; match chime with six pitch steps, one per world | W1-1 |
| Cascade chain | Six to eight rising combo steps | W1-1 |
| Specials | Create and fire sounds for the lantern, the 5-match special and the hand | W1-1 |
| Hint chime | Plays with the hint arrow | W1-3 |
| UI basics | Tap, back, open, close | W1-1 |
| Level flow | Level start, complete fanfare, a late-by-a-beat fanfare, fail sting | W1-1 |
| Results | Star award, star blink, eye close, seal counter tick | W1-1 |
| Rewards | Login claim, wheel spin, wheel tick, wheel land, coin clink, piggy crack, heart refill | W1-1 |
| Glitch blips | Missing-texture blip, low-res whoosh, stuck-tile thud, undo slide-back, ninth-column creak, teeth clatter | W2-2 |
| Fake crash | Freeze buzz, relaunch chime | W3-10 |
| Breath | Fills the missing bar in the music | W3-4 |
| Knock | Pairs with the knock haptic | W5-1 |
| Notification sound | Custom chime | W4-1 |
| Finale | Tile place, shatter, seal restore, phone-flip cue | Finale |
| Ending stingers | Sealed, Out, Never let in | Endings |

### Voice

| Asset | What's needed | First needed |
| --- | --- | --- |
| Praise callouts | Spooky! Hexcellent! Wicked! Excellent. Again. Closer. Open. Thank you. | W1-1 |
| Nibs babble | Syllable bank for procedural babble | W1-1 |
| Nibs babble with words | Babble bank with real words mixed in | W2-1 |
| Nibs spoken lines | Sweet voice for W3 to W5; script to be written | W3-1 |
| Nibs's real name | One unpronounceable sound for □□□□ | W5-10 |
| W6 voice | Low, flat voice, a different performer or heavy processing, with some lines in the demonic language | W6-1 |
| Finale lines | Begging, bargaining, praise | Finale |

### Music

| Asset | What's needed | First needed |
| --- | --- | --- |
| Title theme | Loop | W1-1 |
| World themes | Six loops. From W3, a version missing a bar; from W5, a reversed stem | W1-1 |
| Jingles | Results, fail, event | W1-1 |
| Finale music | W1 theme rearranged, a begging version, and a near-silent bed for the 60-second wait | Finale |
| Ending music | Sealed (subdued), Out (bright and generic), credits | Endings |

### Ambience

| Asset | What's needed | First needed |
| --- | --- | --- |
| Map ambience | Birds and wind chimes, one bed per world | W1-1 |
| Night layer | Extra layer for play after midnight | W1-1 |
| Room tone | Low indoor tone that grows under the map ambience | W4-1 |
| Finale wait | Bed for the final 60 seconds | Finale |

### Haptics

| Asset | What's needed | First needed |
| --- | --- | --- |
| Basic feel | Tile land tick, match pulse, cascade rumble | W1-1 |
| Heartbeat | Slow pattern during long cascades | W3-5 |
| Freeze buzz | For the fake crash | W3-10 |
| Knock-back | Answers the player's taps | W5-1 |
| Seal restore | Finale reward pulse | Finale |

### Writing

| Asset | What's needed | First needed |
| --- | --- | --- |
| Nibs script | Every spoken line and subtitle, per world | W1-1 |
| Loading tips | Normal tips, then the turned ones | W1-1 |
| Demonic language | Script glyphs mapped to English letters, a small vocabulary, and every line written in it | W2-5 |
| Notification copy | Nibs's notifications, in escalation order | W4-1 |
| Terms | Real short terms, and the in-world binding | W4-1 |
| Store copy | Description ending with the content warning | Launch |
