# Uncanny Valley

A portrait match-3 about an ancient prisoner who learned just enough programming to write a game. Candlewick Meadow runs perfectly for three levels. On the fourth, the display browns out. When it comes back, the guide says, “Whoops! My bad. Okay, carry on!”

The game contains deliberate visual corruption, simulated app failure, sudden sounds and psychological horror. Reduce flashing is available on the first title screen and in Settings.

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

Finish a board with moves left and Hex Rush turns up to twelve of them into Lanterns. Their blasts and cascades count toward your stars. Tap a cleared board on the map to see your best score and the target for a missing third star.

On new campaign boards, finishing with plenty of moves left gradually tightens the next move budgets. Close finishes and losses ease them. When you run out of moves, the retry button shows how many moves you get on a fresh board.

## Story playtesting (spoilers)

The campaign has six chapters of five boards. The binding accepts three like marks set in motion by an outside hand on each of thirty leaves. Nibs can draw the marks, run the program and even suggest a swap. Its own inputs cannot sign the record.

| Levels | What happens |
| --- | --- |
| 1–3 | Three ordinary puzzles teach swapping, firing a Lantern and recognizing cascades. |
| 4–10 | The display browns out, a win sound plays twice, and a stuck copy command repeats the frame across the entire screen. Nibs acknowledges the faults. |
| 11–15 | The game submits a local input and loses its signature. A fractional level address appears on the map. The decoder restarts at the end of 15. |
| 16–20 | Untranslated terms describe the leaves, the outside hand and the three marks. The move counter underflows, another column leaks into view and the collected letters spell OTHER HAND. |
| 21–25 | Rows refill backwards, a Lantern compiles as a Cursor, and the author field identifies the prisoner who wrote the game. |
| 26–30 | Nibs diverts the display's current into the counter. By board 30 the whole image, including its pleas, loses sync. Nibs holds the picture steady for twelve to eighteen seconds between bursts so the player can line up the final match and discharge the contract. After the interpreter loses contact, the software catalogue shows GAME MISSING on every launch. |

A started campaign from the sixty-board version carries its progress into the corresponding chapter. Two cleared old boards become one signed leaf. A completed save retains its ending. The normal navigation, Back button and relaunch all respect that terminal state.

## Corrupted art

The late mascot, six tile sprites and two playfields contain actual JPEG decoding errors. The art generator flips individual bits inside a copy of the JPEG scan data, decodes the result and saves the exact resulting pixels as a lossless WebP. Restart markers limit the affected rows. The final meadow uses an ImageGen rendition of the opening landscape as its source before this bit-flip pass.

The assets ship with the game. To regenerate them, run `uv run --with Pillow python tools/glitch_art.py`. The script includes the source prompt and reports the flipped bits and changed visible pixels for each image.
