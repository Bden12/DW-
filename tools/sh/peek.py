#!/usr/bin/env python3
"""A small look at a big render, so checking it costs little (the lean-session skill).

    python3 tools/sh/peek.py <png> [options]       -> writes <png minus .png>_peek.png

Model sheets (6 panels: front, 3/4, side, back, game camera, silhouette):
    --panels 4          just the game camera (default for sheets: 0,4 = front + game camera)
Filmstrips (a row per move):
    --row 2             just that row (0-based); --every 2 keeps every 2nd frame
Any image:
    --width 900         shrink to this width (default 900)
    --crop x0,y0,x1,y1  a region first, as fractions of the image (0..1)

The kind of image is guessed from its name (docs/art/sheets or a *sheet* name = model sheet,
enemy_* or anim = filmstrip); --sheet / --strip force it.
"""
import argparse
import os
import sys

from PIL import Image

SHEET_PANELS = 6
FRAME = (200, 240)   # a filmstrip frame (tools/anim_sheet.gd PANEL)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("png")
    ap.add_argument("--panels", default=None)
    ap.add_argument("--row", type=int, default=None)
    ap.add_argument("--rows", type=int, default=None, help="rows in the filmstrip (default: height / 240)")
    ap.add_argument("--every", type=int, default=1)
    ap.add_argument("--width", type=int, default=900)
    ap.add_argument("--crop", default=None)
    ap.add_argument("--sheet", action="store_true")
    ap.add_argument("--strip", action="store_true")
    ap.add_argument("--out", default=None)
    a = ap.parse_args()
    im = Image.open(a.png).convert("RGB")
    w, h = im.size
    name = os.path.basename(a.png)
    sheet = a.sheet or (not a.strip and ("sheets" in a.png or "sheet" in name) and not name.startswith("enemy_"))
    strip = a.strip or (not sheet and (name.startswith("enemy_") or "anim" in a.png or a.row is not None))
    if a.crop:
        x0, y0, x1, y1 = (float(v) for v in a.crop.split(","))
        im = im.crop((int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h)))
    elif sheet and name != "lineup.png":
        pw = w // SHEET_PANELS
        panels = [int(p) for p in (a.panels or "0,4").split(",")]
        out = Image.new("RGB", (pw * len(panels), h))
        for i, p in enumerate(panels):
            out.paste(im.crop((p * pw, 0, (p + 1) * pw, h)), (i * pw, 0))
        im = out
    elif strip:
        rh = h // (a.rows or max(1, h // FRAME[1]))
        if a.row is not None:
            im = im.crop((0, a.row * rh, w, (a.row + 1) * rh))
        if a.every > 1:
            fw = FRAME[0]
            frames = [im.crop((i * fw, 0, (i + 1) * fw, im.height)) for i in range(0, w // fw, a.every)]
            out = Image.new("RGB", (fw * len(frames), im.height))
            for i, f in enumerate(frames):
                out.paste(f, (i * fw, 0))
            im = out
    if im.width > a.width:
        im = im.resize((a.width, max(1, round(im.height * a.width / im.width))), Image.LANCZOS)
    out_path = a.out or os.path.splitext(a.png)[0] + "_peek.png"
    im.save(out_path, optimize=True)
    print(f"{out_path}: {im.width}x{im.height}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
