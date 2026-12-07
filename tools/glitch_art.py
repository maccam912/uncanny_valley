"""Bake genuine JPEG entropy errors. Run: uv run --with Pillow python tools/glitch_art.py

The source painting and its JPEG headers stay intact. Restart intervals bound
each error to a few rows. Godot receives a valid WebP of the decoder's output.

The w06_decode.jpg source was made with built-in ImageGen, editing
w01_sleepy_valley.png with this prompt:
Make the final world background for this portrait match-3 game from the provided
opening meadow. It is exactly the SAME meadow JPEG, severely digitally corrupted, as
if a DC coefficient and restart marker got overwritten. Preserve its original
framing and the small candle, roof and flowers as identifiable pieces around the
edges. Channel planes have shifted at different offsets; rectangles of flowers lie
where sky should be. Large contiguous offset strips of badly quantized purple and
turquoise, ochre, inky indigo and occasional electric chartreuse chroma blocks. A
big quiet dark plum area in the center for live game UI. The landscape exists only
as misdecoded pixel data. Portrait 2:3, edge to edge. No actual damage to any
physical object, no cracks, rips, ruins, paper, blood, demons, faces, animals, text,
UI, or watermark.
"""
from io import BytesIO
from pathlib import Path
from random import Random
import re

from PIL import Image, ImageChops

ASSETS = Path(__file__).resolve().parents[1] / "assets"
GUIDE = ASSETS / "characters/nibs"
FIELDS = ASSETS / "environments/playfields"


def bake(source, output, *, bands, flips, seed, restart_rows=1):
    rgba = Image.open(source).convert("RGBA")
    encoded = BytesIO()
    rgba.convert("RGB").save(encoded, "JPEG", quality=82, subsampling=2,
                             restart_marker_rows=restart_rows, optimize=False)
    original = encoded.getvalue()
    stream = bytearray(original)
    sos = stream.index(b"\xff\xda")
    start = sos + 2 + int.from_bytes(stream[sos + 2:sos + 4], "big")
    intervals = []
    scan_start = start
    for marker in re.finditer(b"\xff[\xd0-\xd7\xd9]", original[scan_start:]):
        end = scan_start + marker.start()
        if end - start >= 8:
            intervals.append((start, end))
        start = end + 2
    rng = Random(seed)
    for lo, hi in rng.sample(intervals, bands):
        # Never change an FF marker or its stuffed zero. A different Huffman
        # code or coefficient is enough to corrupt the colours after this MCU.
        candidates = [i for i in range(lo + 1, hi - 1)
                      if stream[i] != 255 and stream[i - 1] != 255]
        for i in rng.sample(candidates, flips):
            possible = [1 << b for b in range(8) if stream[i] ^ (1 << b) != 255]
            stream[i] ^= rng.choice(possible)
    bit_changes = sum((a ^ b).bit_count() for a, b in zip(original, stream))
    assert bit_changes == bands * flips
    clean = Image.open(BytesIO(original)).convert("RGB")
    damaged = Image.open(BytesIO(stream)).convert("RGB")
    alpha = rgba.getchannel("A")
    diff = ImageChops.difference(clean, damaged)
    changed = ImageChops.lighter(ImageChops.lighter(*diff.split()[:2]), diff.getchannel("B"))
    changed = ImageChops.multiply(changed.point(lambda x: 255 if x else 0), alpha)
    visible = changed.width * changed.height - changed.histogram()[0]
    assert visible > 0, "mutations must affect visible pixels"
    if alpha.getextrema()[0] < 255:
        damaged.putalpha(alpha)
    output.parent.mkdir(exist_ok=True, parents=True)
    damaged.save(output, "WEBP", lossless=True, method=6)
    print(f"{output.relative_to(ASSETS)}: {bit_changes} entropy bits flipped, {visible:,} visible pixels changed")


if __name__ == "__main__":
    for world, bands in [(3, 5), (4, 9), (5, 17), (6, 24)]:
        bake(GUIDE / "world_01_sticker/idle.png", GUIDE / "decoder" / f"page_{world}.webp",
             bands=bands, flips=world - 2, seed=310 + world)
    tiles = ASSETS / "board/tiles"
    for index, kind in enumerate(("candle", "moon", "skull", "eye", "bat", "potion")):
        bake(tiles / kind / "idle.png", tiles / kind / "cache.webp",
             bands=5, flips=2, seed=901 + index)
    bake(FIELDS / "w02_lantern_marsh.png", FIELDS / "w05_cache.webp",
         bands=19, flips=2, seed=619, restart_rows=2)
    bake(FIELDS / "w06_decode.jpg", FIELDS / "w06_buffer.webp",
         bands=25, flips=3, seed=626, restart_rows=2)
