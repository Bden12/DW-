#!/usr/bin/env python3
"""Writes the website's logo files from the title screen's logo (TitleUI._build_logo):
the falling aether shard over SHARDFALL, pale gold-white at the top of the letters to aether aqua
at the foot. The letters are turned into outlines, so the SVG needs no font.
Usage: python3 tools/site/logo.py   (needs fonttools and brotli: pip install fonttools brotli)
Writes site/media/shardfall-logo.svg and site/media/favicon.svg."""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "site")
FONT = os.path.join(ROOT, "fonts", "archivo-expanded-800.woff2")
SHARD = open(os.path.join(os.path.dirname(__file__), "shard.svgfrag")).read()


def word(text, size, track):
    f = TTFont(FONT)
    gs, cmap, hmtx = f.getGlyphSet(), f.getBestCmap(), f["hmtx"]
    scale = size / f["head"].unitsPerEm
    x, paths = 0.0, []
    for ch in text:
        name = cmap[ord(ch)]
        pen = SVGPathPen(gs)
        gs[name].draw(TransformPen(pen, (scale, 0, 0, -scale, x, 0)))
        paths.append(pen.getCommands())
        x += hmtx[name][0] * scale + track * size
    asc = f["OS/2"].sCapHeight * scale
    return " ".join(paths), x - track * size, asc


def main():
    d, w, cap = word("SHARDFALL", 120, 0.02)
    pad = 24
    W = w + pad * 2
    em_h = 240 * 0.62   # the emblem's viewBox is 120 x 240, drawn at 62%
    top = pad + em_h - 4 + cap   # the letters' baseline, just under the shard's tip
    H = top + pad
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {H:.0f}" width="{W:.0f}" height="{H:.0f}">
<title>ShardFall</title>
<defs>
<linearGradient id="word" x1="0" y1="{-cap:.1f}" x2="0" y2="0" gradientUnits="userSpaceOnUse">
<stop offset=".08" stop-color="#fff7e2"/><stop offset=".34" stop-color="#ffeebf"/><stop offset=".7" stop-color="#a9efff"/><stop offset="1" stop-color="#4fd2ff"/>
</linearGradient>
{SHARD}
</defs>
<g transform="translate({W / 2:.1f} {pad + 160 * 0.62:.1f}) scale(.62)"><use href="#shard"/></g>
<path transform="translate({pad} {top:.1f})" d="{d}" fill="url(#word)" stroke="#0d1f33" stroke-opacity=".85" stroke-width="5" paint-order="stroke"/>
</svg>
"""
    open(os.path.join(ROOT, "media", "shardfall-logo.svg"), "w").write(svg)
    fav = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="-60 -110 120 200"><defs>{SHARD}</defs><use href="#shard"/></svg>
"""
    open(os.path.join(ROOT, "media", "favicon.svg"), "w").write(fav)
    print(f"logo {W:.0f}x{H:.0f}")


if __name__ == "__main__":
    main()
