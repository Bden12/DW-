#!/usr/bin/env python3
"""Source and checks for the Sunken Belfry's text map (step 427, docs/PLAN-knellborn.md K1).
Run `python3 tools/belfry_map.py` to print MAP for scripts/world/sunken_belfry.gd and check it.
Key: rooms Q arrival shrine, H the hall (hub), P the Peal, C its chime, R the rope room, G the chime at the end of the rope's run,
D the far bank of the Tide Locks and its chime, U shrine 2, M the boss hall (6x6 cells = 30x30 m), N and V secret rooms (passages Y and Z);
f the locks' pool (no floor); k shock panel, v geyser, K / J the same on the rope's run; b the boss gate (three chimes), p the Peal's gate, x the rope's grille, d the
locks' way back (opens from its far side); 1, 2 path ambushes; E entrance; . corridor."""
import sys
W, H = 48, 35
g = [["#"] * W for _ in range(H)]


def rect(ch, c0, r0, c1, r1):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(ch, *at):
    for c, r in at:
        g[r][c] = ch


rect("M", 19, 1, 24, 6)
rect(".", 22, 7, 22, 7)
rect("U", 21, 8, 23, 10)
rect(".", 22, 11, 22, 13)
put("b", (22, 12))
rect("H", 18, 14, 26, 20)
rect(".", 22, 21, 22, 26)
put("k", (22, 25), (22, 24))
put("v", (22, 22))
rect("Q", 21, 27, 23, 29)
rect(".", 22, 30, 22, 32)
put("E", (22, 33))
# the first secret: off the way up from the arrival shrine
put("Y", (23, 23))
rect("N", 24, 22, 26, 24)
# west: the Peal, its chime behind it
rect(".", 14, 17, 17, 17)
put("v", (15, 17))
rect("P", 5, 14, 13, 20)
put("p", (9, 13))
rect("C", 8, 10, 10, 12)
# east: the Tide Locks, the far bank, and the way back over the top
rect(".", 27, 17, 30, 17)
put("k", (28, 17))
rect("f", 31, 14, 38, 20)
rect("D", 39, 16, 41, 18)
rect(".", 40, 10, 40, 15)
rect(".", 25, 10, 40, 10)
rect(".", 25, 10, 25, 13)
put("2", (33, 10))
put("v", (37, 10), (29, 10))
put("d", (25, 12))
put("Z", (42, 17))
rect("V", 43, 16, 45, 18)
# south-west: the rope room and its run
rect(".", 19, 21, 19, 25)
rect(".", 16, 25, 19, 25)
put("1", (19, 23))
rect("R", 9, 23, 15, 27)
rect(".", 4, 25, 8, 25)
rect(".", 4, 25, 4, 31)
rect(".", 4, 31, 8, 31)
put("K", (7, 25), (6, 25), (4, 28), (4, 29), (6, 31), (7, 31))
put("J", (4, 26), (4, 31))
put("x", (8, 31))
rect("G", 9, 30, 11, 32)
MAP = ["".join(r) for r in g]
ORIGIN_COL = 22
ROOMS = "QHPCRGDUMNV"
SHUT = {"b": "the three chimes", "p": "the Peal", "x": "the rope", "d": "the far bank", "Y": "secret", "Z": "secret", "f": "the tide"}


def flood(start, shut):
    seen, todo = {start}, [start]
    while todo:
        c, r = todo.pop()
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c + dc, r + dr)
            if not (0 <= n[0] < W and 0 <= n[1] < H) or n in seen or MAP[n[1]][n[0]] == "#" or MAP[n[1]][n[0]] in shut:
                continue
            seen.add(n)
            todo.append(n)
    return {MAP[r][c] for c, r in seen}


def checks():
    bad = []
    for ch in ROOMS:
        cells = [(c, r) for r in range(H) for c in range(W) if MAP[r][c] == ch]
        c0, c1, r0, r1 = min(c for c, _ in cells), max(c for c, _ in cells), min(r for _, r in cells), max(r for _, r in cells)
        if len(cells) != (c1 - c0 + 1) * (r1 - r0 + 1):
            bad.append("room %s is not a rectangle" % ch)
    start = [(c, r) for r in range(H) for c in range(W) if MAP[r][c] == "E"][0]
    first = flood(start, set(SHUT))
    if not set("QHPR") <= first or first & set("CGDUMNV"):
        bad.append("from the entrance, before any puzzle: %s" % "".join(sorted(first)))
    for shut, room in (("p", "C"), ("x", "G"), ("f", "D"), ("b", "M"), ("Y", "N")):
        if room not in flood(start, set(SHUT) - {shut}):
            bad.append("%s does not lead to %s" % (SHUT[shut], room))
    if "M" in flood(start, {"b"}):
        bad.append("the boss can be reached past the gate")
    if not set(ROOMS) <= flood(start, set()):
        bad.append("not every room is reachable")
    return bad


if __name__ == "__main__":
    for r in MAP:
        print('\t"%s",' % r)
    issues = checks()
    print("\n".join(issues) if issues else "OK", file=sys.stderr)
    sys.exit(1 if issues else 0)
