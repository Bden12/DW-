#!/usr/bin/env python3
"""Source and checks for the Nadir's text map (step 445, docs/PLAN-knellborn.md K4).
Run `python3 tools/nadir_map.py` to print MAP for scripts/world/under/nadir.gd and check it.
Key: rooms Q arrival shrine, H the star hall (hub), W the roost (a fight before the bridge), C the chime past the bridge, O the orrery of three rings, D the
chime behind it, A the Eclipse Walk (walked west to east), S the chime at its end, U shrine 2, M the boss hall (6x6 cells = 30x30 m), N and V secret rooms
(passages Y and Z); f the void under the Unseen Bridge (20 m wide, three stretches of 15 m between ledges); k a falling star, v a sun flare, w a gravity
well, c a line of stars across the way; b the boss gate (three chimes), r the orrery's gate, d the way back from the Eclipse Walk (opens from its far
side); 1, 2 path ambushes; E entrance; . corridor."""
import sys
W, H = 48, 38
g = [["#"] * W for _ in range(H)]


def rect(ch, c0, r0, c1, r1):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(ch, *at):
    for c, r in at:
        g[r][c] = ch


# north to south up the middle: the boss hall, shrine 2, the great door, the hub, the arrival
rect("M", 20, 5, 25, 10)
rect(".", 23, 11, 23, 11)
rect("U", 22, 12, 24, 14)
rect(".", 23, 15, 23, 17)
put("b", (23, 16))
rect("H", 19, 18, 27, 23)
rect(".", 23, 24, 23, 28)
put("c", (23, 24))
rect("Q", 22, 29, 24, 31)
rect(".", 23, 32, 23, 35)
put("k", (23, 34))
put("E", (23, 36))
# west: the roost, then the bridge north over the void, and its chime on the far side
rect(".", 15, 20, 18, 20)
put("w", (17, 20))
rect("W", 8, 18, 14, 22)
put(".", (11, 17))
rect(".", 9, 16, 12, 16)
rect("f", 9, 13, 12, 15)
rect(".", 9, 12, 12, 12)
rect("f", 9, 9, 12, 11)
rect(".", 9, 8, 12, 8)
rect("f", 9, 5, 12, 7)
rect(".", 9, 4, 12, 4)
rect("C", 9, 1, 12, 3)
# the first secret: off the roost
put("Y", (7, 20))
rect("N", 4, 19, 6, 21)
# east: the orrery, its chime to the north, the second secret off that
rect(".", 28, 20, 31, 20)
put("1", (29, 20))
put("k", (31, 20))
rect("O", 32, 17, 38, 22)
put("r", (35, 16))
rect("D", 34, 13, 36, 15)
put("Z", (37, 14))
rect("V", 38, 13, 40, 15)
# south-east: the Eclipse Walk, and the way back round by the orrery
rect(".", 24, 26, 26, 26)
put("v", (25, 26))
rect("A", 27, 26, 40, 27)
put(".", (41, 26))
rect("S", 42, 25, 44, 27)
rect(".", 43, 20, 43, 24)
rect(".", 39, 20, 42, 20)
put("2", (43, 22))
put("c", (41, 20))
put("d", (40, 20))
MAP = ["".join(r) for r in g]
ROOMS = "QHWCODASUMNV"
SHUT = {"b": "the three chimes", "f": "the bridge", "r": "the rings", "d": "the far side", "Y": "secret", "Z": "secret", "A": "the starlight"}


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
    if not set("QHWO") <= first or first & set("CSDUMNV"):
        bad.append("from the entrance, before any puzzle: %s" % "".join(sorted(first)))
    for shut, room in (("f", "C"), ("r", "D"), ("A", "S"), ("b", "M"), ("Y", "N")):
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
