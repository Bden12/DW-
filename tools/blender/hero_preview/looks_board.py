"""The comparison picture for cindrel_looks.py: python looks_board.py <renders dir> <out.jpg> [look=Label ...]. Needs <look>_<view>.png from view.gd."""
import sys

from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1:3]
COLS = [a.split("=") for a in sys.argv[3:]] or [("now", "Now"), ("hero", "A  Hero"), ("soft", "B  Soft"), ("rascal", "C  Rascal")]
EYES = len(sys.argv) > 3        # a face detail: faces first, no view from behind
ROWS = [("face2", (90, 60, 990, 960)), ("fface", (90, 60, 990, 960)), ("q34", (150, 60, 930, 1130))] if EYES else \
    [("q34", (150, 60, 930, 1130)), ("face2", (90, 60, 990, 960)), ("game", (40, 60, 1040, 1110))]
W, GAP, TOP = 560, 8, 110
heights = [round(W * (b[3] - b[1]) / (b[2] - b[0])) for _, b in ROWS]
im = Image.new("RGB", (len(COLS) * (W + GAP) + GAP, TOP + sum(heights) + GAP * len(ROWS) + 80), "#16201f")
d = ImageDraw.Draw(im)
big, small = (ImageFont.truetype("arialbd.ttf", s) for s in (60, 34))
for i, (k, name) in enumerate(COLS):
    x = GAP + i * (W + GAP)
    d.text((x + W / 2, TOP / 2), name, font=big, fill="#9fb0ab" if i == 0 else "#ffb45a", anchor="mm")
    y = TOP
    for (v, box), h in zip(ROWS, heights):
        im.paste(Image.open(f"{src}/{k}_{v}.png").convert("RGB").crop(box).resize((W, h), Image.LANCZOS), (x, y))
        y += h + GAP
d.text((im.width / 2, im.height - 40), "The same fox each time: only the black round the eyes changes." if EYES else "Top: whole body.   Middle: face.   Bottom: seen from the game camera.", font=small, fill="#dfe8e4", anchor="mm")
im.save(out, quality=90)
