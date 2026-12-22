#!/usr/bin/env python3
"""Draws tools/swing_trace.gd's JSON: a row per action, seen from the top, the right side and the front.
usage: swing_plot.py trace.json out.png [family ...]
Lines are the weapon, grip to tip: grey winds up, orange strikes, red is the contact frame, blue follows through."""
import json, sys
from PIL import Image, ImageDraw

P = 230
M = P / 7.0   # pixels a metre


def main():
    data = json.load(open(sys.argv[1]))
    rows = [(f, a, t) for f in (sys.argv[3:] or data) for a, t in data[f].items()]
    cols = 2 if len(rows) > 5 else 1
    n = (len(rows) + cols - 1) // cols
    img = Image.new("RGB", (P * 3 * cols, P * n), "white")
    d = ImageDraw.Draw(img)
    for i, (f, a, t) in enumerate(rows):
        ox, oy = (i // n) * P * 3, (i % n) * P
        views = [("top", lambda p: (p[0], p[2]), 0.65), ("side", lambda p: (-p[2], -p[1]), 0.85), ("front", lambda p: (-p[0], -p[1]), 0.85)]
        for v, (name, proj, base) in enumerate(views):
            cx = ox + v * P + P * (0.35 if name == "side" else 0.5)
            cy = oy + P * base
            pt = lambda p: (cx + proj(p)[0] * M, cy + proj(p)[1] * M)
            d.rectangle([ox + v * P, oy, ox + v * P + P - 1, oy + P - 1], outline="#cccccc")
            if name == "top":
                d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], outline="black")
                d.line([cx, cy, cx, cy - 14], fill="black")
            else:
                d.line([ox + v * P, cy, ox + v * P + P, cy], fill="#999999")
                d.rectangle([cx - 8, cy - 1.6 * M, cx + 8, cy], outline="black")
            d.text((ox + v * P + 4, oy + 3), f"{f} {a} {name}" if v == 0 else name, fill="black")
            for h in t["hands"]:
                k = len(h["tip"])
                c = min(max(round(t["contact"] * k) - 1, 1), k - 2)
                peak = min(range(c), key=lambda j: -sum((h["tip"][j][q] - h["tip"][c][q]) ** 2 for q in range(3)))
                for j in range(0, int(k * 0.75)):
                    col = "#c4c4c4" if j < peak else "#f0a030" if j < c else "#80a8e0"
                    if j % 2 == 0 or j == c:
                        d.line([pt(h["grip"][j]), pt(h["tip"][j])], fill="#d00000" if j == c else col, width=3 if j == c else 1)
                d.line([pt(h["grip"][c]), pt(h["tip"][c])], fill="#d00000", width=3)
    img.save(sys.argv[2])


main()
