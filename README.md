# Uncanny Valley

A cute occult match-3 that is really a demon in disguise. Every level you clear breaks one of the sixty seals holding it in.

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

Playtest builds open on the splash and title. Players can turn on **Reduce flashing** before tapping to play or change it later in Settings. Set `playtest/skip_startup_notices` to `false` in `project.godot` to restore the first-launch content warning and terms.

To beat the current board instantly while playtesting, wait until it accepts moves,
open the pause menu, and tap or click **Paused** five times. This works in exported
builds too. It saves a normal clear and plays the level’s ending, skips Hex Rush,
and leaves the adaptive difficulty rating alone.

## Playing the boards

Four in a line lights a Lantern. A T or L brews a Cauldron, a 2×2 square makes a Wisp, and five in a line makes a Crystal Ball. Tap a power-up to fire it where it sits, swipe it onto a neighbor to move and fire it, or swipe two power-ups together to combine them. The pause menu includes a power-up guide.

The level card tells you what to work on. Some boards ask you to melt wax on specific squares, trace runes in order, make or fire power-ups, or trigger cascades.

On new campaign boards, finishing with plenty of moves left gradually tightens the next move budgets. Close finishes and losses ease them. When you run out of moves, the retry button shows how many moves you get on a fresh board.

## Story playtesting (spoilers)

- After taking a spin or claiming a daily reward, the next one becomes available after three **new** board clears or on the next local date. The two rewards keep their own counts. At World 3 the calendar turns into offerings. Replaying a board doesn't advance either reward.
- A late piggy can precrack the current board, but never a world finale. The player still plays that board; its seal doesn't break twice. Level 50 should end at 10 seals and level 60 at 0.
- Level 34 starts at zero moves and lets you keep playing. Levels 37 and 45 have finite move budgets and can reach their worlds’ loss scenes.
- In World 5, leave the board alone for 32 seconds and watch which swap Nibs points to. In World 6, Nibs starts after 24 seconds and can play up to three moves in a row. Repeated unsuccessful swaps bring the offer forward. Touch the board during the warning to take it back. Nibs can meet the goals, but the player opens the seal.
- The winning match on level 60 breaks the last seal, and the demon steps out of the board. After the ending, you can keep playing ordinary boards with the replacement mascot. A save interrupted after the last clear resumes at the ending.

`tests/story_pacing_test.gd` checks seal accounting, ritual pacing, reduced effects and Nibs’s refusal moves. `tests/campaign_ending_test.gd` plays through the last seal, resumes interrupted saves and checks access to the next round.

**Still needs device playtesting:** notched-screen layout, real gravity sensors, calls/auto-lock, audio timing and first-effect frame times on lower-end phones. Notes from Nibs (including the delayed Out postcard) are local **in-game** messages, not push notifications.
