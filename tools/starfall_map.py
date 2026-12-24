#!/usr/bin/env python3
"""Source and checks for the Starfall Sanctum's text map (step 324, plan row R4-19).
Run `python3 tools/starfall_map.py` to print MAP for scripts/world/starfall_sanctum.gd and check it.
Key: rooms A hall, B hex room (stars + lines together), K constellation board room, Q and U shrines, M the
arena (empty until R4-20), N and V secret rooms; Y and Z their secret passages; E entrance; s falling star
(corridor), c constellation line across a corridor cell, t thornglass (Sunlens), g cloud gap (no floor),
b the board's gate, e event spot, . corridor."""
import sys
W, H = 50, 38
g = [["#"] * W for _ in range(H)]


def rect(ch, c0, r0, c1, r1):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(ch, c, r):
    g[r][c] = ch


# entrance corridor: two stars taught alone
rect(".", 18, 31, 18, 36)
put("E", 18, 37)
put("s", 18, 34)
put("s", 18, 32)
rect("A", 14, 26, 22, 30)
# A east: corridor to the first shrine; A west: secret Y -> nook N
rect(".", 23, 28, 25, 28)
rect("Q", 26, 27, 28, 29)
put("Y", 13, 28)
rect("N", 10, 27, 12, 29)
# A north: constellation lines taught alone, then the hex room B
rect(".", 18, 21, 18, 25)
put("c", 18, 24)
put("c", 18, 22)
rect("B", 14, 15, 22, 20)
# B west: the event alcove
rect(".", 9, 17, 13, 17)
rect(".", 6, 16, 8, 18)
put("e", 7, 17)
# B north: secret Z -> vault V
put("Z", 18, 14)
rect("V", 17, 11, 19, 13)
# B east: thornglass (Sunlens), then the crater corridor: four islets, three cloud gaps
rect(".", 23, 17, 25, 17)
put("t", 24, 17)
rect(".", 26, 16, 28, 18)
rect("g", 29, 16, 30, 18)
rect(".", 31, 16, 33, 18)
rect("g", 34, 16, 35, 18)
rect(".", 36, 16, 38, 18)
rect("g", 39, 16, 40, 18)
rect(".", 41, 16, 43, 18)
# north to the board room K: stars and lines together
rect(".", 42, 9, 42, 15)
put("s", 42, 14)
put("c", 42, 11)
rect("K", 37, 4, 45, 8)
# K west: the board's gate, the second shrine U, the arena M
rect(".", 29, 6, 36, 6)
put("b", 35, 6)
rect("U", 26, 5, 28, 7)
rect(".", 23, 6, 25, 6)
rect("M", 14, 1, 22, 8)
# step 514: more event alcoves (3x3, off the route, `e` in the middle)
for ec, er, neck in [(22, 35, [(19, 35), (20, 35)]), (22, 23, [(19, 23), (20, 23)]), (46, 13, [(43, 13), (44, 13)])]:
    for ex, ey in neck + [(ec + i, er + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "."
    g[er][ec] = "e"


# step 534: the sealed event rooms (TileLayout.SEALED): a one-cell neck and a 3x3 body, off a corridor
for (nx, ny), (mx, my) in [((17, 23), (15, 23)), ((41, 12), (39, 12))]:
    for ex, ey in [(nx, ny)] + [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "?"

MAP = ["".join(r) for r in g]
ORIGIN_COL = 18
ROOMS = "ABKQUMNV"


def checks():
    bad = []
    for ch in ROOMS:
        cells = [(c, r) for r in range(H) for c in range(W) if MAP[r][c] == ch]
        c0, c1 = min(c for c, _ in cells), max(c for c, _ in cells)
        r0, r1 = min(r for _, r in cells), max(r for _, r in cells)
        if len(cells) != (c1 - c0 + 1) * (r1 - r0 + 1):
            bad.append("room %s is not a rectangle" % ch)
    # walk with gaps and the secret/thorn/board cells passable; the islets link by hook
    seen, todo = set(), [(18, 37)]
    while todo:
        c, r = todo.pop()
        if (c, r) in seen or not (0 <= c < W and 0 <= r < H) or MAP[r][c] in "#g":
            continue
        seen.add((c, r))
        todo += [(c + 1, r), (c - 1, r), (c, r + 1), (c, r - 1)]
    islets = [(26, 28), (31, 33), (36, 38), (41, 43)]
    # the walk stops at the first gap: islets 1-3 and everything after are reached by hooks only
    if (31, 17) in seen:
        bad.append("gaps do not break the walk")
    # hook sizing: far edge of islet i to the star on islet i+1's near cell, metres (3D with the anchor's lift)
    for (a0, a1), (b0, b1) in zip(islets, islets[1:]):
        dx = ((b0 - a1) * 5.0) - 2.5
        if (dx ** 2 + 2.2 ** 2) ** 0.5 > 14.0:
            bad.append("hook %d->%d is %.1f m" % (a1, b0, dx))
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
