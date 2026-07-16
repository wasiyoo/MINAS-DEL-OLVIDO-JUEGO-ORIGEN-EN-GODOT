from PIL import Image
from pathlib import Path
import json
import shutil

src = Path(r"C:\Users\wilia\Documents\Codex\2026-07-13\da\outputs\hud-dark-corruption-atlas.png")
src_dir = Path(r"C:\Users\wilia\Documents\Codex\2026-07-13\da\outputs")
out = Path(r"C:\Users\wilia\Desktop\MinasDelOlvido\assets\ui\hud_dark")
out.mkdir(parents=True, exist_ok=True)

im = Image.open(src).convert("RGBA")
w, h = im.size
print("atlas", w, h)
px = im.load()
visited = [[False] * h for _ in range(w)]


def is_on(x, y):
    return px[x, y][3] > 20


boxes = []
for y in range(h):
    for x in range(w):
        if visited[x][y] or not is_on(x, y):
            continue
        stack = [(x, y)]
        visited[x][y] = True
        minx = maxx = x
        miny = maxy = y
        count = 0
        while stack:
            cx, cy = stack.pop()
            count += 1
            minx = min(minx, cx)
            maxx = max(maxx, cx)
            miny = min(miny, cy)
            maxy = max(maxy, cy)
            for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if 0 <= nx < w and 0 <= ny < h and not visited[nx][ny] and is_on(nx, ny):
                    visited[nx][ny] = True
                    stack.append((nx, ny))
        if count >= 40:
            boxes.append((minx, miny, maxx + 1, maxy + 1, count))

boxes.sort(key=lambda b: (b[1], b[0]))
print("components", len(boxes))
for i, b in enumerate(boxes):
    print(i, "xy", b[0], b[1], "wh", b[2] - b[0], b[3] - b[1], "px", b[4])

# Manual semantic names by approximate position from visual layout
# We'll save all pieces then rename by index mapping after inspection
meta = []
for i, b in enumerate(boxes):
    crop = im.crop((b[0], b[1], b[2], b[3]))
    name = f"piece_{i:02d}.png"
    crop.save(out / name)
    meta.append({"i": i, "x": b[0], "y": b[1], "w": b[2] - b[0], "h": b[3] - b[1], "file": name})
(out / "atlas_pieces.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")

# Copy pause buttons and mockup reference
for f in src_dir.glob("pause-button-*.png"):
    shutil.copy2(f, out / f.name)
shutil.copy2(src, out / "atlas.png")
shutil.copy2(src_dir / "hud-dark-corruption-mockup.png", out / "mockup.png")
print("saved", out)
