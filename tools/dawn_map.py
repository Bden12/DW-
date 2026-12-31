#!/usr/bin/env python3
"""The Dawn Sanctum's text map (step 322, plan row R4-15): builds MAP for scripts/world/dawn_sanctum.gd and checks it.

    python3 tools/dawn_map.py          # prints MAP (paste into DawnSanctum.MAP) and the checks

Glyphs (one per 5 m cell, row 0 far north):
  rooms  M the Solarch's sun-court (empty until R4-16), L the lens room (the exit puzzle), P the portal alcove,
         N the north bank (shrine 2), H the south bank (the Starhook's chasm starts here), B the ambush room,
         A the hall, q shrine 1, C the mirror room (puzzle 1), n / m secret rooms
  f the chasm (rock under a pit; the hook crosses it), g the gate puzzle 1 opens, d the lens gate (the exit puzzle)
  d (no cell: the lens gate stands inside L) G the glare corridor, b the sunbeam corridor, e the event spot, Y / X secret passages, E the entrance
Route: E -> glare corridor G (taught alone) -> hall A (patrol) -> shrine q -> beam corridor b (taught alone) -> B (the
ambush: glare, beam, flares combined) -> west corridor W (event alcove e) -> mirror room C (puzzle 1: the sun-eye's
beam, two turnable mirrors, a dial) -> gate g -> H -> the chasm f (Starhook chain, three anchors) -> N (shrine 2) -> M.
Exit: M east -> L (lens puzzle) -> gate d -> P (return portal).
"""
W, H = 45, 46
g = [["#"] * W for _ in range(H)]


def rect(ch, x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = ch


def cell(ch, x, y):
    g[y][x] = ch


rect("M", 18, 1, 26, 9)
rect(".", 22, 10, 22, 10)
rect("N", 20, 11, 24, 13)
rect("f", 20, 14, 24, 17)
rect("H", 20, 18, 24, 20)
cell("g", 22, 21)
rect("B", 18, 22, 26, 25)
rect(".", 22, 26, 22, 29)   # the beam corridor (b at 28)
cell("b", 22, 28)
rect("A", 19, 30, 25, 34)
rect(".", 22, 35, 22, 42)
for y in (36, 37, 38):
    cell("G", 22, y)
cell("E", 22, 43)
# shrine q off the hall's east side
cell(".", 26, 32)
rect("q", 27, 31, 29, 33)
# secret 1 near the start: the east wall of the glare corridor
cell("Y", 23, 37)
rect("n", 24, 36, 26, 38)
# the west corridor from B to the mirror room C, with the event alcove under it
rect(".", 12, 23, 17, 23)
rect("C", 5, 20, 11, 26)
rect(".", 13, 24, 15, 26)
cell("e", 14, 25)
# secret 2 off B's east side (the flare run, step 672: a 14-cell hall)
cell("X", 27, 23)
rect("m", 28, 22, 41, 24)
# the exit: east of the court
rect(".", 27, 5, 28, 5)
rect("L", 29, 3, 33, 7)
cell(".", 34, 7)
rect("P", 35, 6, 37, 8)

# step 514: more event alcoves (3x3, off the route, `e` in the middle)
for ec, er, neck in [(29, 27, [(23, 27), (24, 27), (25, 27), (26, 27), (27, 27)]), (19, 41, [(21, 41)]), (16, 12, [(18, 12), (19, 12)])]:
    for ex, ey in neck + [(ec + i, er + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "."
    g[er][ec] = "e"


# step 534: the sealed event rooms (TileLayout.SEALED): a one-cell neck and a 3x3 body, off a corridor
for (nx, ny), (mx, my) in [((15, 22), (15, 20)), ((31, 27), (33, 27))]:
    for ex, ey in [(nx, ny)] + [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "?"

MAP = ["".join(r) for r in g[:44]]   # the entrance is the last row

ROOMS = "MLPNHBAqCnm"
SECRETS = {"Y": "n", "X": "m"}


def floor(x, y):
    return g[y][x] != "#"


def reach(blocked):
    start = [(x, y) for y in range(H) for x in range(W) if g[y][x] == "E"][0]
    seen = {start}
    todo = [start]
    while todo:
        x, y = todo.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in seen or not floor(*n) or g[n[1]][n[0]] in blocked:
                continue
            seen.add(n)
            todo.append(n)
    return seen


def room_ok(ch):
    cells = [(x, y) for y in range(H) for x in range(W) if g[y][x] == ch]
    xs = [c[0] for c in cells]
    ys = [c[1] for c in cells]
    return len(cells) == (max(xs) - min(xs) + 1) * (max(ys) - min(ys) + 1)


if __name__ == "__main__":
    print("const MAP := [")
    for r in MAP:
        print('\t"%s",' % r)
    print("]")
    bad = [ch for ch in ROOMS if not room_ok(ch)]
    print("rooms not rectangles:", bad or "none")
    blocked = set("fgYX")
    open_cells = reach(blocked)
    print("open cells reachable before any puzzle:", len(open_cells))
    for ch in "ABHqCNMeLP":
        pts = [(x, y) for y in range(H) for x in range(W) if g[y][x] == ch]
        print(" ", ch, "reached" if pts and pts[0] in open_cells else ("(behind a puzzle)" if pts else "MISSING"))
    allf = reach(set())
    total = sum(1 for y in range(H) for x in range(W) if floor(x, y))
    print("every floor cell reachable with every puzzle open (f is crossed by hook):", len(allf), "of", total)
