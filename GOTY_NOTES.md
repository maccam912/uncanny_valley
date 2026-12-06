# Uncanny Valley: notes toward GOTY

Basis: read the design doc, all of `scripts/`, the tests' intent, the asset tree and the two playtest screenshots.
Nothing was run or played. `[code]` = confirmed by reading the code. `[check]` = suspicion to confirm on a device.

## Diagnosis

The design doc is a 9/10 and the script is the best asset in the repo ("Let's break a few more. Tiles! I mean tiles.", Terms clause 6).
The build implements nearly every beat in the doc, each at thin fidelity: a toast, a static image, a pitch-shifted clip.
GOTY horror of this kind (DDLC, Inscryption, Pony Island) wins on a few beats done deeply, not on beat count.
The work is mostly deepening and cutting, not adding.

## Fix first: things that are probably broken

1. **Seal counter hits 0 early for anyone who cracks the piggy.** `[code]`
   Piggy gains 25-45 per win and cracks at 150, so about every 4-6 wins; from W3 each crack adds to `extra_seals_broken` (`piggy_popup.gd`, `save.gd:156`).
   That is roughly 7-10 extra seals, so the counter reads 0 from about level 50 and the W5-10 "reads 10" and W6-10 "hits 0" beats both miss.
   It also breaks rule 2: levels keep "breaking seals" at 0. Suggested fix: a crack breaks the *next level's* seal, so that level arrives already cleared ("I did one for you").
2. **Disk write on every cascade step.** `[code]` `level.gd:441` calls `Save.record_matches`, which stringifies and rewrites the whole save (`save.gd:197`).
   Likely hitches during cascades on cheap Android phones. `_dirty` exists in `save.gd` and is unused; flush on level end and on background instead.
3. **First spoken line looks truncated.** `[check]` `build/playtest/first-board.png` shows the bubble ending "...line up three of a". May be mid-typewriter or an old build.
4. **No safe-area handling.** `[code]` Zero uses of the display safe area; the level title sits at y=4 and immersive mode is on.
   `first-win-android.png` shows "Level 1" clipped at the top edge. Check under a punch-hole camera.
5. **Tall-screen layout.** `[check]` On 20:9 the board floats low with a dead band under the HUD, and the results card covers the board.
6. **The 60-second wait resets on backgrounding** (`finale.gd:298`). `[check]` It relies on Godot's default keep-screen-on. Confirm a 30 s auto-lock, a notification shade pull and a call cannot make Sealed unreachable.
7. **Phone flip.** `[check]` Gravity is only read before the flip (`finale.gd:265`). If the player turns the phone back upright, the board stays upside down for all six boards.
8. **`reduce_flash` only scales `tear` and `palette`** (`main.gd:179`). `[code]` Low-res, crash, board shake and the magenta checker ignore it. The content warning promises more than that.
9. **One voice player.** `[check]` `Sfx.babble` and `Sfx.voice` share `_voice`, so a bubble can cut off a praise callout mid-word.
10. **Lazy texture loads.** `[check]` `Art.tex` loads on first use, so the first Hand, confetti or crash frame may hitch exactly on its beat. The loading card already holds 2.4-4 s; preload the world there.

## Biggest design levers, in order

### 1. Refusing to play is unrewarded
In W6 an idle player gets one temper line per level (`_temper_shown`) and then nothing, forever. `[code]`
Self-cascade only rolls after a player move (`level.gd:520`), so the game never plays itself at someone who has stopped.
By W6 the player knows what the matches do. Not matching is the most interesting thing they can do, and it is the finale's lesson.
Make W6 answer it: idle long enough and it starts making the matches itself, slowly, badly, getting angrier. That also teaches the last seal.

Related: W6 cannot be failed and W5+ self-cascade can finish a level alone (`level.gd:559`). Ten levels with no stakes sit right before the finale. Cut W6 to about five levels or make resisting the gameplay.

### 2. The rituals run on calendar days; the game runs 2-3 hours
Daily offering and the wheel unlock once per real day (`login_last != today()`, `wheel_last`). `[code]`
A player who finishes in one or two sittings sees the 13-day calendar once and never sees the wheel go blank.
Key the escalation to levels cleared. The game insisting it is "Day 9" when you installed it an hour ago is a better glitch than the current one, if the copy stays honest about what it counts.

### 3. Read the player's own record back to them
Already saved and never shown: `consent_log`, `declined`, `rate_stars`, `play_seconds`, `quits`, `sessions`, `shares`, `ads_watched`. `[code]`
In the finale, list them: "You gave me a candle. You gave me an hour. You rated me five stars. You tried to leave three times."
This is the per-player secret the doc wants for streamers, it costs one screen, and it makes the invisible consent score land without ever showing a number.
Cheap follow-ups: Nibs commenting on the clock in W5 (`local_hour()` is only used for stress), and real battery level (`"battery": 42` is declared in `director.gd` and nothing reads it).

### 4. World 1 is thin, and the doc names that as the main risk
The ambient pool in W1 is only the phantom hint, at 0.6 per minute, and only if the player idles 5.5 s. `[code]`
The charm letter and "Lucky!" read as features. So levels 4-10 carry about one deniable wrong thing in fifteen minutes.
Add four or five one-frame, zero-art glitches for W1-W2: a score digit that flickers to the seal count, one tile whose face inverts, a moves counter that ticks before the swap lands.
Also check the six-finger pose: it is about 250 px wide, shown for 3 s, and the results popup dims over it. `[check]` Put Nibs's celebration large on the results card.

### 5. The match-3 has less in it than the games it parodies
Sixty levels come from one formula: nine masks, three goal recipes, no blockers (`levels.gd:95`). The balance test only sets a floor of 50% bot wins.
Do not add generic blockers. Hand-author the six level-10s and each glitch's debut level so the glitch is the puzzle:
a level only winnable by letting the self-cascade run, a goal of "collect 0 eyes" during a lucky streak, a level that needs negative moves.
Rule 2 (counters never lie) is the best idea in the doc; build puzzles whose answer is reading an honest number.

### 6. Endings are one image and one sentence
`ending.gd` is 70 lines: fade in a picture, type one line, Continue. No credits. `[code]`
The doc's staging is missing: Nibs stepping over the live HUD, the flattening into a sticker, the later notification for Out.
Stage both endings in the actual board UI the player has looked at for two hours.

The wait also needs a tell. Today the only feedback that waiting works is music pitch drifting from 1.0 to 0.92 (`finale.gd:278`). `[code]`
Most players will tap or assume a hang. Show it diegetically: the socket closing, the pleas speeding up, visible relief from Nibs when a touch resets it.

### 7. Give the player a reason to want to let it out
Nibs is need and menace throughout, so Out is the bad ending by decree. The endings people argue about are ones where the wrong choice was tempting.
Add one beat where Nibs gives something and asks for nothing. "I made you a valley." is the seed.

### 8. Sound is the largest production gap
- Every world theme is a 30.04 s loop, and a world lasts about 25 minutes. `[code]` Ambience loops at 22 s.
- Voice is 12 clips: the praise words plus three cues. No spoken Nibs for W3-W5, no W6 voice, babble is three clips pitch-shifted.
- "Missing bar" pauses the stream for 1.9 s (`sfx.gd:212`), so it is not on a bar line and reads as a stutter.

Longer loops with stems, a real voice for W3-W5 and a different one for W6 would move the score more than any visual work.

### 9. Unshipped from the doc
| Feature | State |
| --- | --- |
| Demonic cipher | 27 glyph PNGs in `assets/ui/cipher`, zero references in code. This is the community-decoding layer. |
| Notifications | In-game toast on the map only (`map.gd:554`). No OS notifications, so no night pings and no post-Out message. |
| App icon turning | Three icon assets exist; used only as a picture in the notify popup. |
| Reinstall memory | Absent; `retain_data_on_uninstall=false`. |
| Fake ads | A still image with a slow zoom and captions (`ad_player.gd`). No video, no ad audio. |
| Share | Copies text to the clipboard; no share sheet. |
| Nibs rig | W1 is layered. W2+ are stills: no mouth movement (`nibs.gd:157` is `pass`), no W5 lip-sync drift, no rip dissolve, W6 is a mask with 2 px jitter. |
| iOS | No export preset. Android and macOS only. |
| Coins | No sink anywhere. Every coin reward is for a currency that buys nothing. Either add a shop that turns, or make "you can't spend these" a beat. |

The cipher and real notifications are the two worth doing. The rest can be cut from the doc without much loss.

## Calls to make

- **Temper from W2-2** (latest commit). "PATHETIC." with red eyes at minute 15 is the hostile tier in a world the doc marks deniable, and it spends the W5 reveal.
  It may also be what carries players through W2. Playtest both; a one-frame face with no caps text is the middle option.
- **Never-let-in** needs zero yeses, and claiming a W1 daily bonus counts (`daily_popup.gd`). Fine as a community secret; decide whether that is intended.
- **Analytics vs Terms.** The doc wants level-quit data; Terms clause 2 says nothing is sent anywhere and the internet permission is off. Use local logs in playtest builds.
- **Art resolution.** Playfields are 1024x1536 on 1080x2400 phones; Nibs is 576x544. Soft is on-theme for W1, but the W4 "pores and wet eyes" render needs to be sharp to work.

## Suggested order

1. The ten fixes above.
2. W6 answers refusal; endings staged in the live UI; the wait gets a tell.
3. Read-back of the player's record; rituals keyed to levels.
4. W1 glitch density; hand-authored level-10s and debut levels.
5. Music and voice.
6. Cipher; real notifications; iOS.
