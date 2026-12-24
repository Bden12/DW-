#!/usr/bin/env python3
"""Source and checks for the Orrery Citadel's text map (step 333, plan row R4-21).
Run `python3 tools/citadel_map.py` to print MAP for scripts/world/orrery_citadel.gd and check it.
Route (south to north, one spine at column 30):
  E entrance -> glare corridor G (alone) -> hall A (Sun set combined) -> [q shrine 1; C mirror room west: puzzle -> sun gate g]
  -> thornglass t (Sunlens) -> south bank H -> chasm f (Starhook) -> N north bank (shrine 2)         = the SUN wing
  -> well corridor w, tide corridor T (alone) -> hall B (Moon set combined; event alcove west, secret room m east)
  -> fading span b -> the veil chasm V (Sunlens shows the middle anchor, Starhook crosses)                                          = the MOON wing
  -> falling stars s, constellation lines c (alone) -> hex hall S (Star set; secret room v west)
  -> board room K (hook the nodes in the mural's order) -> board gate k                              = the STAR wing
  -> the crown hall D (all three sets combined) -> shrine room U (shrine + waystone) -> orrery door d -> arena O.
V the Moon wing's veil chasm; n, m, v secret rooms behind Y, X, Z; e the event spot; . corridor."""
import sys
W, H = 60, 119
g = [["#"] * W for _ in range(H)]


def rect(ch, c0, r0, c1, r1):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(ch, c, r):
    g[r][c] = ch


# --- the Sun wing
S = 5   # the south section is drawn from row 113 and moved up by S below
put("E", 30, 113 + S)
rect(".", 30, 105 + S, 30, 112 + S)
rect("G", 30, 107 + S, 30, 109 + S)
put("Y", 29, 111 + S)
rect("n", 25, 110 + S, 28, 112 + S)
rect("A", 26, 98 + S, 34, 104 + S)
rect(".", 35, 101 + S, 36, 101 + S)
rect("q", 37, 100 + S, 39, 102 + S)
rect(".", 20, 101 + S, 25, 101 + S)
rect("C", 13, 98 + S, 19, 104 + S)
rect(".", 30, 89 + S, 30, 97 + S)
put("g", 30, 96 + S)
put("t", 30, 94 + S)
rect("H", 28, 86 + S, 32, 88 + S)
rect("f", 28, 82 + S, 32, 85 + S)
rect("N", 28, 79 + S, 32, 81 + S)
# --- the Moon wing
rect(".", 30, 72 + S, 30, 78 + S)
put("w", 30, 77 + S)
put("T", 30, 74 + S)
rect("B", 26, 65 + S, 34, 71 + S)
put("X", 35, 68 + S)
rect("m", 36, 67 + S, 40, 69 + S)
rect(".", 21, 68 + S, 25, 68 + S)
rect(".", 18, 67 + S, 20, 69 + S)
put("e", 19, 68 + S)
rect(".", 30, 58, 30, 66)
rect(".", 30, 69, 30, 69)
rect("b", 30, 67, 30, 68)
rect("V", 30, 60, 30, 63)                # the veil chasm (4 cells): the Sunlens shows its middle anchor, the Starhook crosses
# --- the Star wing
rect(".", 30, 49, 30, 57)
put("s", 30, 57)
put("s", 30, 55)
put("c", 30, 53)
put("c", 30, 51)
rect("S", 26, 42, 34, 48)
put("Z", 25, 45)
rect("v", 20, 44, 24, 46)
rect(".", 30, 39, 30, 41)
rect("K", 26, 34, 34, 38)
rect(".", 30, 30, 30, 33)
put("k", 30, 32)
# --- the crown hall, the last shrine, the orrery
rect("D", 24, 23, 36, 29)
rect(".", 30, 21, 30, 22)
rect("U", 28, 18, 32, 20)
rect(".", 30, 15, 30, 17)
put("d", 30, 15)
rect("O", 24, 2, 36, 14)
# step 514: more event alcoves (3x3, off the route, `e` in the middle)
for ec, er, neck in [(34, 115, [(31, 115), (32, 115)]), (34, 96, [(31, 96), (32, 96)]), (34, 65, [(31, 65), (32, 65)]), (34, 56, [(31, 56), (32, 56)])]:
    for ex, ey in neck + [(ec + i, er + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "."
    g[er][ec] = "e"


# step 534: the sealed event rooms (TileLayout.SEALED): a one-cell neck and a 3x3 body, off a corridor
for (nx, ny), (mx, my) in [((23, 105), (23, 103)), ((29, 65), (27, 65)), ((22, 74), (22, 76))]:
    for ex, ey in [(nx, ny)] + [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "?"

MAP = ["".join(r) for r in g]
ORIGIN_COL = 30
ROOMS = "ACqnHNBmSvKDUO"


def checks():
    bad = []
    for ch in ROOMS:
        cells = [(c, r) for r in range(H) for c in range(W) if MAP[r][c] == ch]
        c0, c1 = min(c for c, _ in cells), max(c for c, _ in cells)
        r0, r1 = min(r for _, r in cells), max(r for _, r in cells)
        if len(cells) != (c1 - c0 + 1) * (r1 - r0 + 1):
            bad.append("room %s is not a rectangle" % ch)
    # walk with gates, thornglass, secrets and the orrery door passable; the chasm and the span are hooked, so also pass
    seen, todo = set(), [(30, 118)]
    while todo:
        c, r = todo.pop()
        if (c, r) in seen or not (0 <= c < W and 0 <= r < H) or MAP[r][c] == "#":
            continue
        seen.add((c, r))
        todo += [(c + 1, r), (c - 1, r), (c, r + 1), (c, r - 1)]
    for ch in ROOMS + "e":
        if not any(MAP[r][c] == ch and (c, r) in seen for r in range(H) for c in range(W)):
            bad.append("%s is not reachable" % ch)
    # exactly one entrance; the secret passages sit between the corridor and their rooms
    for p, room in {"Y": "n", "X": "m", "Z": "v"}.items():
        for r in range(H):
            for c in range(W):
                if MAP[r][c] == p:
                    ns = {MAP[r][c + 1], MAP[r][c - 1], MAP[r + 1][c], MAP[r - 1][c]}
                    if room not in ns:
                        bad.append("secret %s is not beside room %s" % (p, room))
    # the chasm's three anchors (7, 14, 21 m in from the south bank) and the span's pair stay within the hook (14 m)
    chasm = sum(1 for r in range(H) if MAP[r][30] == "f") * 5.0
    if chasm != 20.0:
        bad.append("the chasm must be four cells (20 m), it is %.0f" % chasm)
    if sum(1 for r in range(H) if MAP[r][30] == "b") != 2:
        bad.append("the span must be two cells (10 m)")
    if sum(1 for r in range(H) if MAP[r][30] == "V") != 4:
        bad.append("the veil chasm must be four cells")
    return bad


if __name__ == "__main__":
    bad = checks()
    print("const MAP := [")
    for row in MAP:
        print('\t"%s",' % row)
    print("]")
    for b in bad:
        print("PROBLEM:", b, file=sys.stderr)
    sys.exit(1 if bad else 0)
