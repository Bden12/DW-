"""Shrink PNGs before committing them (256-colour palette, no dither): about 1/3 to 1/2 the size.
Usage: $BPY tools/sh/shrink_pngs.py docs/art/sheets/*.png   (any Python with Pillow)"""
import sys
from PIL import Image

for p in sys.argv[1:]:
    im = Image.open(p).convert("RGB").quantize(256, method=Image.Quantize.MEDIANCUT,
                                                dither=Image.Dither.NONE)
    im.save(p, optimize=True)
