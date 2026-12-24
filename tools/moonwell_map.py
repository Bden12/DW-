#!/usr/bin/env python3
"""The Moonwell Sanctum's text map (PLAN-region4 row R4-17, step 323): source, checks, GDScript rows.

Run it: prints the MAP rows for scripts/world/moonwell_sanctum.gd, the open-cell count and a reach check
(everything reachable from E with bridges and the veil chasm treated as crossable; the secret walls shut).
One char per 5 m cell, row 0 far north. The route, south to north:
  E -> C1 (g: a gravity well, taught alone) -> A (ambush hall, wells in its corners)
     west: Y secret -> n nook;   east: a lone moonlight bridge b -> c chest room
  north: t (a tide ring, alone) -> q shrine + e event alcove -> l (low gravity, alone)
     -> the Phase Span: span, ledge p (the moon-phase plate; V secret -> m), span (anchors on both ends)
     -> the Veil Chasm v (4 cells, no floor: only the Sunlens' hidden anchor and the Starhook cross)
     -> z shrine -> the entrance bridge -> the Royal arena: S south isle, L centre, N, W, R satellites
        joined by 2-cell fading bridges b (anchors on the rims).
Glyphs: # rock  E entrance  g well  t tide ring  l low gravity  b moonlight bridge  v chasm  Y V secrets
  e event spot  P patrol.  Rooms: A ambush, q z shrines, p plate ledge, c chest room, n m secret rooms,
  L N S W R the five isles.
"""
import sys
from collections import deque

W, H = 31, 57
g = [["#"] * W for _ in range(H)]


def put(c, r, ch):
    g[r][c] = ch


def rect(c0, r0, c1, r1, ch="."):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


# arena
rect(14, 0, 16, 2, "N")
rect(15, 3, 15, 4, "b")
rect(13, 5, 17, 9, "L")
rect(8, 6, 10, 8, "W")
rect(11, 7, 12, 7, "b")
rect(20, 6, 22, 8, "R")
rect(18, 7, 19, 7, "b")
rect(15, 10, 15, 11, "b")
rect(14, 12, 16, 14, "S")
rect(15, 15, 15, 16, "b")
# the second shrine and the veil chasm
rect(13, 17, 17, 19, "z")
put(15, 20, ".")
rect(15, 21, 15, 24, "v")
rect(15, 25, 15, 26)
# the phase span
rect(15, 27, 15, 28, "b")
rect(13, 29, 17, 31, "p")
put(18, 30, "V")
rect(19, 29, 21, 31, "m")
rect(15, 32, 15, 33, "b")
rect(15, 34, 15, 35, "l")
# junction: shrine q west, event alcove east
rect(15, 36, 15, 42)
rect(9, 36, 13, 38, "q")
put(14, 37, ".")
rect(17, 36, 19, 38)
put(16, 37, ".")
put(18, 37, "e")
put(15, 40, "t")
put(15, 41, "P")
# the ambush hall and its wings
rect(11, 43, 19, 49, "A")
rect(6, 46, 10, 46)
put(5, 46, "Y")
rect(1, 45, 3, 47, "n")
put(4, 46, ".")
rect(20, 46, 24, 46)
rect(25, 46, 26, 46, "b")
rect(27, 45, 29, 47, "c")
# the entrance
rect(15, 50, 15, 55)
put(15, 52, "g")
put(15, 56, "E")

# step 514: more event alcoves (3x3, off the route, `e` in the middle)
for ec, er, neck in [(19, 25, [(16, 25), (17, 25)]), (19, 54, [(16, 54), (17, 54)])]:
    for ex, ey in neck + [(ec + i, er + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "."
    g[er][ec] = "e"


# step 534: the sealed event rooms (TileLayout.SEALED): a one-cell neck and a 3x3 body, off a corridor
for (nx, ny), (mx, my) in [((8, 45), (8, 43)), ((22, 47), (22, 49))]:
    for ex, ey in [(nx, ny)] + [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "?"

rows = ["".join(r) for r in g]


def reach():
    start = None
    for r, row in enumerate(rows):
        if "E" in row:
            start = (row.index("E"), r)
    seen = {start}
    q = deque([start])
    while q:
        c, r = q.popleft()
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nc, nr = c + dc, r + dr
            if 0 <= nc < W and 0 <= nr < H and (nc, nr) not in seen and rows[nr][nc] not in "#YV":
                seen.add((nc, nr))
                q.append((nc, nr))
    return seen


if __name__ == "__main__":
    seen = reach()
    open_cells = sum(1 for r in rows for ch in r if ch != "#")
    secret = sum(1 for r in rows for ch in r if ch in "nm")
    print("MAP := [")
    for r in rows:
        print('\t"%s",' % r)
    print("]")
    miss = [(c, r) for r in range(H) for c in range(W) if rows[r][c] not in "#YV" and (c, r) not in seen
            and rows[r][c] not in "nm" and (c, r) != (4, 46)]
    print("open cells:", open_cells, "secret-room cells:", secret, "unreached:", miss)
    sys.exit(1 if miss else 0)
