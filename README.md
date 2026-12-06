# Uncanny Valley

A cute occult match-3 that is really a demon in disguise. Every level you clear breaks one of the
seals holding it in; the last level asks you to put them back.

> **Content warning:** this game contains body horror, disturbing imagery and psychological themes.
> It isn't meant for children.

Built with Godot 4.7 (GL Compatibility, portrait).

## Download

Every commit pushed to `main` is tested and released as a signed Android APK with a
monotonically increasing version: see [Releases](../../releases/latest).

## Development

```bash
godot --path .                 # play on desktop
python3 tools/run_tests.py     # rules, balance and boot checks (headless)
```

## Playing the boards

Four in a line lights a Lantern. A T or L brews a Cauldron, a 2×2 square makes a Wisp, and five in a line makes a Crystal Ball. Tap a power-up to fire it where it sits, swipe it onto a neighbor to move and fire it, or swipe two power-ups together to combine them. The pause menu includes a power-up guide.

The level card tells you what to work on. Some boards ask you to melt wax on specific squares, trace runes in order, make or fire power-ups, or trigger cascades.

On new campaign boards, finishing with plenty of moves left gradually tightens the next move budgets. Close finishes and losses ease them. When you run out of moves, the retry button shows how many moves you get on a fresh board.

## Story playtesting (spoilers)

- After taking a spin or claiming a daily reward, the next one becomes available after three **new** board clears or on the next local date. The two rewards keep their own counts. At World 3 the calendar turns into offerings. Replaying a board doesn't advance either reward.
- A late piggy can precrack the current board, but never a world finale. The player still plays that board; its seal doesn't break twice. Level 50 should end at 10 seals and level 60 at 0.
- Level 34 starts at zero moves and lets you keep playing. Levels 37 and 45 have finite move budgets and can reach their worlds’ loss scenes.
- In World 5, leave the board alone for 32 seconds and watch which swap Nibs points to. In World 6, Nibs starts after 24 seconds and can play up to three moves in a row. Repeated unsuccessful swaps bring the offer forward. Touch the board during the warning to take it back. Nibs can meet the goals, but the player opens the seal.
- In the finale, stillness counts only while the game is in the foreground. A call or lock pauses the minute; a touch in the game starts it over. A physical flip continues to track orientation; a manual flip does not.

`tests/story_pacing_test.gd` checks the seal accounting (including old saves), ritual pacing, reduced effects, refusal and orientation. `tests/finale_choice_test.gd` drives the three last-cell choices, including held touches and interrupted waits.

**Still needs device playtesting:** notched-screen layout, real gravity sensors, calls/auto-lock, audio timing and first-effect frame times on lower-end phones. Notes from Nibs (including the delayed Out postcard) are local **in-game** messages, not push notifications.
