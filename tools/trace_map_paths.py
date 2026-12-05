"""Trace the road on each world map and place ten level nodes along it.

Writes assets/environments/maps/paths.json with normalized coordinates
(0..1, origin top-left). Re-run after replacing a map image.
"""
import json
from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
MAPS = ROOT / "assets/environments/maps"
# A point on the road near the bottom of each map (normalized).
SEEDS = {
    "w01_sleepy_valley": (0.58, 0.96),
    "w02_lantern_marsh": (0.62, 0.96),
    "w03_vinyl_fair": (0.42, 0.96),
    "w04_watcher_terraces": (0.42, 0.96),
    "w05_torn_valley": (0.58, 0.96),
    "w06_under_the_board": (0.40, 0.95),
}
TOLERANCE = {"w06_under_the_board": 16, "w02_lantern_marsh": 40}
W, H = 256, 384


def trace(name, seed):
    img = Image.open(MAPS / f"{name}.png").convert("RGB").resize((W, H)).filter(ImageFilter.GaussianBlur(2))
    px = img.load()
    sx, sy = int(seed[0] * W), int(seed[1] * H)
    ref = px[sx, sy]
    tol = TOLERANCE.get(name, 34)

    def close(c):
        return sum(abs(a - b) for a, b in zip(c, ref)) < tol * 3

    seen = {(sx, sy)}
    q = deque([(sx, sy)])
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and close(px[nx, ny]):
                seen.add((nx, ny))
                q.append((nx, ny))
    points = []
    cx = sx
    for y in range(H - 2, 0, -2):
        segs = []
        run = None
        for x in range(W):
            if (x, y) in seen:
                run = [x, x] if run is None else [run[0], x]
            elif run:
                segs.append(run)
                run = None
        if run:
            segs.append(run)
        segs = [s for s in segs if s[1] - s[0] >= 6]
        if not segs:
            continue
        best = min(segs, key=lambda s: abs((s[0] + s[1]) / 2 - cx))
        mid = (best[0] + best[1]) / 2
        if points and abs(mid - cx) > 40:
            continue
        cx = mid
        points.append((mid / W, y / H))
    # Even spacing along the traced road.
    lengths = [0.0]
    for a, b in zip(points, points[1:]):
        lengths.append(lengths[-1] + ((a[0] - b[0]) ** 2 * (W / H) ** 2 + (a[1] - b[1]) ** 2) ** 0.5)
    total = lengths[-1]
    nodes = []
    for i in range(10):
        target = total * (0.07 + 0.86 * i / 9)
        j = next(k for k, l in enumerate(lengths) if l >= target)
        nodes.append([round(points[j][0], 4), round(points[j][1], 4)])
    coverage = len(seen) / (W * H)
    return {"nodes": nodes, "road": [[round(x, 4), round(y, 4)] for x, y in points[::3]], "coverage": round(coverage, 3)}


def main():
    out = {name: trace(name, seed) for name, seed in SEEDS.items()}
    (MAPS / "paths.json").write_text(json.dumps(out, indent=1) + "\n")
    for name, data in out.items():
        print(name, "coverage", data["coverage"], "first", data["nodes"][0], "last", data["nodes"][-1])


if __name__ == "__main__":
    main()
