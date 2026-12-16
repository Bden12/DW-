"""Draft sketches of region 2's maps (docs/PLAN-region2.md, "Draft layouts").

Paints Gloamfen (field) and Blightroot Hollow (dungeon) on a 5 m grid, checks that every room is one
filled rectangle, prints the text grids (paste them into the plan) and draws the pictures with a key
to docs/region2/. These are design sketches, not game data: steps 129 and 134 redraw the real maps.

    python3 tools/region2_draft_maps.py            # print grids, write the PNGs
    python3 tools/sh/shrink_pngs.py docs/region2/*.png
Needs Pillow and the DejaVu fonts.
"""
import os
from collections import deque

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "region2")


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [["#"] * w for _ in range(h)]

    def rect(self, r0, c0, r1, c1, ch):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                self.g[r][c] = ch

    def hline(self, r, c0, c1, ch):
        self.rect(r, min(c0, c1), r, max(c0, c1), ch)

    def vline(self, c, r0, r1, ch):
        self.rect(min(r0, r1), c, max(r0, r1), c, ch)

    def put(self, r, c, ch):
        self.g[r][c] = ch

    def puts(self, cells, ch):
        for r, c in cells:
            self.g[r][c] = ch

    def rows(self):
        return ["".join(x) for x in self.g]


def flood(rows, start, solid):
    seen = {start}
    q = deque([start])
    while q:
        r, c = q.popleft()
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (r + dr, c + dc)
            if 0 <= n[0] < len(rows) and 0 <= n[1] < len(rows[0]) and n not in seen \
                    and rows[n[0]][n[1]] not in solid:
                seen.add(n)
                q.append(n)
    return seen


def find(rows, ch):
    return [(r, c) for r, row in enumerate(rows) for c, x in enumerate(row) if x == ch]


def rooms_ok(rows, chars):
    for ch in chars:
        cells = find(rows, ch)
        if not cells:
            continue
        rs = [r for r, _ in cells]
        cs = [c for _, c in cells]
        if (max(rs) - min(rs) + 1) * (max(cs) - min(cs) + 1) != len(cells):
            print("  room", ch, "is not one filled rectangle")


# ---------------------------------------------------------------- Gloamfen
f = Grid(47, 46)
# the Gloam Mere and the boardwalk loop round it
f.rect(13, 12, 29, 34, ".")          # shore band inside the loop
f.rect(15, 14, 27, 32, "~")          # the mere
f.rect(14, 14, 14, 32, "~"); f.rect(28, 14, 28, 32, "~")
f.rect(15, 13, 27, 13, "~"); f.rect(15, 33, 27, 33, "~")
f.hline(12, 11, 35, ","); f.hline(30, 11, 35, ",")
f.vline(11, 12, 30, ","); f.vline(35, 12, 30, ",")
f.puts([(13, 13), (13, 14), (14, 12), (29, 20), (29, 21), (29, 22), (13, 31), (13, 32),
        (14, 34), (21, 12), (22, 12), (21, 34), (29, 33), (29, 34)], "x")   # toxic pools at the edge
# Stilthome, the hub south of the loop, and the boardwalk from the portal
f.rect(31, 17, 36, 29, ".")
f.vline(23, 31, 45, ",")
f.put(45, 23, "C"); f.put(42, 22, "N")
f.rect(38, 24, 40, 27, "."); f.put(39, 26, "$")        # Stilthome's back pocket
f.put(33, 19, "W"); f.put(33, 27, "S"); f.put(34, 23, "P"); f.put(35, 20, "e")
# Leechling nest on the loop (south-east)
f.rect(31, 31, 34, 36, "."); f.put(33, 34, "n"); f.put(32, 36, "e")
# North spoke: the Lilyreach
f.rect(1, 14, 11, 32, "~")
f.vline(23, 10, 11, ",")
f.rect(7, 20, 9, 26, "."); f.put(8, 21, "P"); f.put(9, 25, "e")    # first island, kill zone
f.puts([(6, 23), (5, 23), (4, 22), (3, 22)], "1")                    # static pads
f.puts([(3, 21), (2, 21)], "1")                                      # sinking pads
f.rect(0, 18, 1, 23, ".")                                            # idol island
f.put(0, 20, "I")
f.hline(1, 24, 27, "=")                                              # rope bridge to the chest isle
f.rect(0, 28, 2, 30, "."); f.put(1, 29, "$")
# East spoke: the Sporefields
f.hline(21, 36, 37, ",")
f.rect(16, 38, 28, 45, ".")
f.puts([(18, 40), (20, 43), (22, 39), (24, 42), (26, 40), (27, 44)], "s")
f.put(23, 41, "P"); f.put(27, 38, "$"); f.put(19, 44, "e")
f.rect(13, 38, 15, 45, "v")                                          # the cap pit
f.puts([(15, 39), (14, 40), (14, 41), (13, 42)], "3")               # crumbling caps
f.put(15, 44, "3")                                                   # spore-vent lift
f.rect(10, 41, 12, 45, "."); f.put(11, 44, "I")                      # idol ledge
f.puts([(13, 44), (14, 44)], "3")
# West spoke: the Tanglewood
f.hline(21, 8, 10, ",")
f.rect(19, 1, 29, 7, ".")
f.puts([(20, 3), (21, 3), (22, 3), (24, 5), (25, 5), (26, 5), (26, 2), (27, 2), (22, 6)], "#")  # root walls
f.puts([(23, 2), (25, 4), (28, 6)], "r")
f.put(27, 4, "P"); f.put(20, 6, "e"); f.put(29, 1, "$")
f.rect(15, 1, 18, 9, "v")                                            # the sinkhole
f.puts([(18, 2), (17, 2), (16, 2), (16, 3), (16, 4), (16, 5), (16, 6), (16, 7), (15, 7)], "2")  # root arches, then the log
f.rect(12, 5, 14, 9, "."); f.put(13, 7, "I")                         # idol ledge
f.puts([(15, 8)], "2")
# The optional course off the loop's south-west corner to the dead tree
f.rect(31, 3, 37, 10, "v")
f.puts([(31, 10), (32, 9), (33, 8), (34, 7), (35, 6)], "4")
f.rect(36, 3, 37, 5, "."); f.put(37, 4, "$")
f.put(30, 10, ","); f.put(31, 11, ",")
f.vline(11, 30, 31, ",")
# The causeway and the Hollow's gate (north-east)
f.rect(1, 33, 11, 40, "~")                                           # the moat
f.hline(12, 36, 37, ","); f.put(12, 37, "P")                         # warband at the causeway's foot
f.vline(37, 5, 11, "%")
f.rect(1, 34, 4, 40, ".")                                            # the siege ground
f.puts([(1, 37), (1, 38)], "G"); f.put(2, 40, "Q"); f.put(3, 35, "e")
f.rect(10, 42, 12, 45, "."); f.put(11, 44, "I")                      # Sporefields idol ledge
f.put(13, 23, "e"); f.put(25, 11, "e")
FIELD_MAP = f.rows()

# ---------------------------------------------------------------- Blightroot Hollow
d = Grid(39, 47)
# the Vat: 9x9, drains outer ring (1), middle (2), inner (3), stair at the centre
VR, VC = 18, 15
d.rect(VR, VC, VR + 8, VC + 8, "1")
d.rect(VR + 1, VC + 1, VR + 7, VC + 7, "2")
d.rect(VR + 2, VC + 2, VR + 6, VC + 6, "3")
d.rect(VR + 3, VC + 3, VR + 5, VC + 5, "3")
d.put(VR + 4, VC + 4, ">")
# the Ring: galleries round the vat
d.hline(17, 14, 24, "."); d.hline(27, 14, 24, ".")
d.vline(14, 17, 27, "."); d.vline(24, 17, 27, ".")
d.hline(16, 16, 22, "."); d.hline(28, 16, 22, ".")                   # the galleries widen mid-side
d.puts([(17, 14), (27, 24)], "e")
d.puts([(20, 14)], "r"); d.puts([(21, 14)], "r")                     # roots in the west gallery
# entrance hall and the way up
d.rect(39, 15, 43, 23, "A")
d.vline(19, 44, 46, "."); d.put(46, 19, "E")
d.vline(19, 29, 38, "."); d.put(33, 19, "P"); d.put(31, 19, "e")
d.rect(34, 21, 36, 23, "q")                                          # shrine 1
d.hline(35, 20, 20, ".")
d.rect(40, 25, 42, 26, "n"); d.put(41, 24, "Y")                      # secret 1: treasure nook
# west: rot bulbs and vine walls, the west shrine, valve chamber 1
d.hline(22, 6, 13, "."); d.put(22, 10, "w"); d.put(21, 10, "o")
d.rect(19, 1, 25, 5, "W")
d.vline(9, 23, 26, "."); d.rect(27, 8, 29, 10, "u")                  # shrine 2
d.vline(7, 15, 21, "."); d.put(15, 7, "Y"); d.rect(12, 6, 14, 8, "l")  # secret 2: a nook
d.put(18, 7, "w"); d.put(18, 6, "o"); d.put(19, 7, "P")
# north: the gallery the toxic pool blocks until valve 1, then the combination room
d.vline(19, 9, 15, "."); d.puts([(12, 19), (13, 19)], "x"); d.put(10, 19, "e")
d.rect(4, 14, 8, 24, "N")
d.hline(11, 20, 24, "."); d.put(11, 25, "Y"); d.rect(10, 26, 12, 30, "t")  # secret 3: trial room
# east: bloom plates gate the way to the Thornwarden
d.hline(22, 25, 28, "."); d.puts([(22, 26)], "b"); d.put(22, 28, "g")
d.puts([(21, 27), (23, 27)], "b")
d.rect(19, 29, 25, 35, "B")
d.put(24, 25, "."); d.vline(25, 24, 26, ".")
# key door at the ring's south-east corner, then the Rot Shaft down to valve 3
d.hline(27, 25, 27, "."); d.put(27, 26, "K")
d.rect(28, 27, 39, 36, "f")                                          # the edge pool you fall into
d.puts([(28, 27), (29, 27), (29, 28), (29, 29), (30, 29), (31, 29), (31, 30), (31, 31),
        (32, 31), (33, 31), (34, 31), (34, 32), (35, 32), (36, 32), (36, 33)], "j")
d.puts([(31, 32), (31, 33)], ".")                                    # the valve ledge halfway
d.rect(37, 33, 39, 36, "H")                                          # valve chamber 3
d.puts([(33, 32), (33, 33), (33, 34), (33, 35)], "j"); d.put(33, 36, "Y")  # secret 4
d.rect(32, 37, 34, 38, "h")                                          # the hard course's chest ledge
# the Matriarch's arena, under the vat: the stair takes you down
d.rect(1, 31, 7, 37, ".")
d.rect(2, 32, 6, 36, "M")
d.vline(34, 8, 10, "."); d.put(10, 34, "<")
d.rect(9, 35, 10, 37, "z")                                          # shrine 3 by the arena
HOLLOW_MAP = d.rows()



C = 22  # pixels per cell
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 13)
SMALL = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 14)
TITLE = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)

ROCK = (46, 42, 40)
GROUND = (112, 128, 84)
BOARD = (150, 112, 70)
MERE = (58, 40, 78)
PIT = (16, 14, 18)
TOXIC = (120, 170, 40)

# char -> (fill colour, label drawn on top or None, label colour)
FIELD = {
    "#": (ROCK, None), ".": (GROUND, None), ",": (BOARD, None), "~": (MERE, None),
    "v": (PIT, None), "x": (TOXIC, None), "=": ((176, 140, 90), "="),
    "1": ((90, 170, 110), "1"), "2": ((140, 100, 60), "2"), "3": ((200, 160, 120), "3"),
    "4": ((170, 170, 170), "4"), "%": ((120, 110, 90), None),
    "C": ((80, 160, 230), "C"), "N": ((80, 160, 230), "N"), "W": ((80, 160, 230), "W"),
    "Q": ((80, 160, 230), "W"), "S": ((120, 200, 240), "+"),
    "P": ((210, 50, 50), "P"), "n": ((210, 50, 50), "n"), "e": ((240, 170, 40), "!"),
    "$": ((240, 210, 60), "$"), "I": ((230, 120, 230), "I"), "s": ((190, 200, 70), "s"),
    "r": ((100, 70, 40), "r"), "G": ((90, 60, 40), "G"),
}
HOLLOW = {
    "#": (ROCK, None), ".": (GROUND, None), "1": ((92, 70, 50), "1"), "2": ((78, 58, 44), "2"),
    "3": ((64, 48, 38), "3"), ">": ((230, 230, 230), ">"), "<": ((230, 230, 230), "<"),
    "f": (MERE, None), "j": ((200, 160, 120), None), "x": (TOXIC, None),
    "o": ((230, 120, 40), "o"), "w": ((60, 120, 50), "w"), "b": ((240, 200, 90), "b"),
    "g": ((150, 150, 150), "g"), "K": ((240, 210, 60), "K"), "Y": ((150, 150, 190), "?"),
    "r": ((100, 70, 40), "r"), "P": ((210, 50, 50), "P"), "e": ((240, 170, 40), "!"),
    "E": ((80, 160, 230), "E"),
}
# rooms: colour + name written once in the middle
ROOMS = {
    "A": ((95, 110, 75), "Entrance hall"), "W": ((70, 120, 140), "Valve 1"),
    "N": ((70, 120, 140), "Valve 2 (combination room)"), "H": ((70, 120, 140), "Valve 3"),
    "B": ((150, 60, 60), "Thornwarden"), "M": ((170, 40, 40), "Matriarch"),
    "q": ((120, 200, 240), "Shrine"), "u": ((120, 200, 240), "Shrine"), "z": ((120, 200, 240), "Shrine"),
    "n": ((130, 110, 160), "secret"), "l": ((130, 110, 160), "secret"),
    "t": ((130, 110, 160), "trial"), "h": ((130, 110, 160), "hard"),
}

FIELD_KEY = [
    ("#", "rock / dense wood"), (".", "ground"), (",", "boardwalk"), ("~", "toxic mere (no crossing)"),
    ("x", "toxic pool"), ("v", "pit / sinkhole (fall)"), ("%", "causeway (rises when 3 idols lit)"),
    ("1", "Lily Steps pads"), ("=", "rope bridge"), ("2", "Root Bridges"), ("3", "Cap Run caps / lift"),
    ("4", "optional course"), ("I", "Bloom Idol"), ("P", "pack"), ("n", "Leechling nest"),
    ("e", "event spot"), ("$", "chest"), ("s", "spore trap"), ("r", "roots"),
    ("C", "portal home"), ("N", "Scout"), ("W", "waystone"), ("S", "cleansing shrine"),
    ("G", "Hollow gate (dead tree)"),
]
HOLLOW_KEY = [
    ("#", "rock"), (".", "corridor / ring gallery"), ("1", "vat stage 1 (drains with valve 1)"),
    ("2", "vat stage 2"), ("3", "vat stage 3"), (">", "stair down"), ("<", "stair lands"),
    ("j", "Rot Shaft shelves / pads / lifts"), ("f", "vat edge pool (falls land here)"),
    ("x", "toxic pool (valve 1 drains)"), ("o", "rot bulb"), ("w", "vine wall"), ("b", "bloom plate"),
    ("g", "plate gate"), ("K", "key door"), ("Y", "secret wall"), ("r", "roots"), ("P", "patrol"),
    ("e", "event spot"), ("E", "entrance"),
]


def label_of(table, ch):
    lab = table[ch][1]
    return lab


def draw_map(rows, table, key, title, out, notes):
    h, w = len(rows), len(rows[0])
    key_w = 330
    W = w * C + key_w + 30
    H = max(h * C, len(key) * 24 + 220) + 60
    img = Image.new("RGB", (W, H), (24, 22, 26))
    d = ImageDraw.Draw(img)
    d.text((10, 10), title, font=TITLE, fill=(235, 235, 235))
    ox, oy = 10, 45
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            x, y = ox + c * C, oy + r * C
            if ch in ROOMS and table is HOLLOW:
                d.rectangle([x, y, x + C - 1, y + C - 1], fill=ROOMS[ch][0])
                continue
            col, lab = table.get(ch, ((255, 0, 255), ch))
            d.rectangle([x, y, x + C - 1, y + C - 1], fill=col)
            if lab:
                if ch not in ".,#~vf":
                    d.rectangle([x, y, x + C - 1, y + C - 1], outline=(20, 20, 20))
                tw = d.textlength(lab, font=FONT)
                d.text((x + (C - tw) / 2, y + 3), lab, font=FONT,
                       fill=(255, 255, 255) if sum(col) < 380 else (20, 20, 20))
    # room names
    if table is HOLLOW:
        for ch, (col, name) in ROOMS.items():
            cells = [(r, c) for r, row in enumerate(rows) for c, x in enumerate(row) if x == ch]
            if not cells:
                continue
            r0 = min(r for r, _ in cells); r1 = max(r for r, _ in cells)
            c0 = min(c for _, c in cells); c1 = max(c for _, c in cells)
            d.rectangle([ox + c0 * C, oy + r0 * C, ox + (c1 + 1) * C - 1, oy + (r1 + 1) * C - 1],
                        outline=(240, 240, 240), width=2)
            cx = ox + (c0 + c1 + 1) * C / 2; cy = oy + (r0 + r1 + 1) * C / 2
            words = name.split(" ", 1) if (c1 - c0 + 1) * C < d.textlength(name, font=FONT) + 6 else [name]
            for i, wd in enumerate(words):
                tw = d.textlength(wd, font=FONT)
                d.text((cx - tw / 2, cy - 8 * len(words) + 16 * i), wd, font=FONT, fill=(255, 255, 255))
    # area names for the field
    for (r, c, text) in notes:
        tw = d.textlength(text, font=FONT)
        x = ox + c * C - tw / 2; y = oy + r * C
        d.rectangle([x - 3, y - 1, x + tw + 3, y + 16], fill=(0, 0, 0))
        d.text((x, y), text, font=FONT, fill=(255, 255, 255))
    # key
    kx, ky = ox + w * C + 20, oy
    d.text((kx, ky), "Key", font=TITLE, fill=(235, 235, 235)); ky += 32
    for ch, text in key:
        col, lab = table[ch]
        d.rectangle([kx, ky, kx + 18, ky + 18], fill=col, outline=(90, 90, 90))
        if lab:
            tw = d.textlength(lab, font=FONT)
            d.text((kx + (19 - tw) / 2, ky + 2), lab, font=FONT,
                   fill=(255, 255, 255) if sum(col) < 380 else (20, 20, 20))
        d.text((kx + 26, ky + 1), text, font=SMALL, fill=(220, 220, 220))
        ky += 24
    d.text((kx, ky + 10), "1 cell = 5 m, north is up.\nDraft sketch, not final.", font=SMALL,
           fill=(170, 170, 170))
    img.save(out, optimize=True)




def main():
    for name, rows, rooms in (("Gloamfen", FIELD_MAP, ""), ("Blightroot", HOLLOW_MAP, "ABHMNWnqultzh")):
        open_cells = sum(ch != "#" for row in rows for ch in row)
        print(f"== {name}: {len(rows[0])}x{len(rows)}, non-rock cells {open_cells}")
        rooms_ok(rows, rooms)
        for row in rows:
            print("   " + row)
    os.makedirs(OUT, exist_ok=True)
    draw_map(FIELD_MAP, FIELD, FIELD_KEY, "Gloamfen (field) - draft", os.path.join(OUT, "gloamfen_draft.png"), [
        (20.5, 23, "GLOAM MERE"), (31.2, 27, "STILTHOME"), (3.3, 9, "LILYREACH"), (10.4, 4, "TANGLEWOOD"),
        (29.5, 42, "SPOREFIELDS"), (5.8, 38, "GATE / SIEGE"), (38.3, 6, "dead-tree chest"),
        (31.6, 34, "nest"), (9.4, 34, "causeway"),
    ])
    draw_map(HOLLOW_MAP, HOLLOW, HOLLOW_KEY, "Blightroot Hollow (dungeon) - draft",
             os.path.join(OUT, "blightroot_draft.png"), [(14.6, 19, "THE VAT"), (29.2, 32, "ROT SHAFT")])
    print("wrote", OUT)


if __name__ == "__main__":
    main()
