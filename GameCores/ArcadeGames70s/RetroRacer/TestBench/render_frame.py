"""Rebuild one video frame from the trace written by the testbench and check it.

Each trace line is 5 characters: HSYNC VSYNC B G R, one line per pixel clock.
Only the sync edges are used to find where each sample belongs on screen,
the same way a monitor does it.
"""
import sys
from PIL import Image

TRACE = sys.argv[1] if len(sys.argv) > 1 else "Car-Sprite-Renderer.txt"
CARS = {"011": "player", "010": "enemy"}   # BGR value TOP_LEVEL uses for each car

H_ACTIVE, H_FP, H_BP, H_SYNC = 1024, 40, 88, 104
V_ACTIVE, V_FP, V_BP, V_SYNC = 600, 1, 69, 10
H_TOTAL = H_ACTIVE + H_FP + H_BP + H_SYNC
V_TOTAL = V_ACTIVE + V_FP + V_BP + V_SYNC
H_SYNC_START = H_ACTIVE + H_FP          # column where HSYNC goes high
V_SYNC_START = V_ACTIVE + V_FP          # line where VSYNC goes high
NAMES = {"000": "black", "001": "red", "010": "green", "011": "yellow",
         "100": "blue", "101": "magenta", "110": "cyan", "111": "white"}

samples = open(TRACE).read().split()
hs = [s[0] for s in samples]
vs = [s[1] for s in samples]
bgr = [s[2:] for s in samples]

# 1. Use the first HSYNC and VSYNC rising edges to line samples up with the screen.
k = next(i for i in range(1, len(samples)) if hs[i] == "1" and hs[i - 1] == "0")
v = next(i for i in range(k, len(samples)) if vs[i] == "1" and vs[i - 1] == "0")
col_of = lambda i: (i - k + H_SYNC_START) % H_TOTAL
frame_start = v - V_SYNC_START * H_TOTAL - col_of(v)     # sample at row 0, column 0
frame_start += H_TOTAL * V_TOTAL if frame_start < 0 else 0
assert frame_start + H_TOTAL * V_TOTAL <= len(samples), "trace too short for a full frame"

# 2. Paint the frame. Blanking is grey so it's visible in the picture.
img = Image.new("RGB", (H_TOTAL, V_TOTAL))
px = img.load()
where = {}                                   # colour -> list of (col, row) in the active area
bad_values, lit_in_blanking = 0, 0
for n in range(H_TOTAL * V_TOTAL):
    row, col = divmod(n, H_TOTAL)
    b = bgr[frame_start + n]
    if set(b) - set("01"):
        bad_values += 1
        px[col, row] = (255, 0, 0)
        continue
    active = col < H_ACTIVE and row < V_ACTIVE
    if active:
        where.setdefault(b, []).append((col, row))
    elif b != "000":
        lit_in_blanking += 1
    rgb = (255 * (b[2] == "1"), 255 * (b[1] == "1"), 255 * (b[0] == "1"))
    px[col, row] = rgb if (active or b != "000") else (60, 60, 60)

# 3. Report.
print(f"samples with U/X: {bad_values}   lit during blanking: {lit_in_blanking}")
for b, pts in sorted(where.items(), key=lambda kv: -len(kv[1])):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    print(f"{NAMES[b]:>8}: {len(pts):7d} px   box x {min(xs)}-{max(xs)}, y {min(ys)}-{max(ys)}")

saved = []
for colour, name in CARS.items():
    car = where.get(colour, [])
    if not car:
        print(f"{name} car ({NAMES[colour]}): NOT FOUND in the frame")
        continue
    xs, ys = [p[0] for p in car], [p[1] for p in car]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    print(f"{name} car ({NAMES[colour]}): {len(car)} px, {x1-x0+1} x {y1-y0+1} at ({x0}, {y0})")
    on = set(car)
    step = 1 if (x1 - x0) < 40 else 2           # halve big cars for the terminal
    for r in range(y0, y1 + 1, step):
        print("  " + "".join("#" if (c, r) in on else "." for c in range(x0 - step, x1 + step + 1, step)))
    pad = 8
    crop = img.crop((x0 - pad, y0 - pad, x1 + pad + 1, y1 + pad + 1))
    crop.resize((crop.width * 8, crop.height * 8), Image.NEAREST).save(f"{name}_zoom.png")
    saved.append(f"{name}_zoom.png")
img.save("frame.png")
print("wrote " + " and ".join(["frame.png"] + saved))
