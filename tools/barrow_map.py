#!/usr/bin/env python3
"""Source and checks for the Wether Barrow's text map (step 434, docs/PLAN-knellborn.md K2).
Run `python3 tools/barrow_map.py` to print MAP for scripts/world/under/wether_barrow.gd and check it.
Key: rooms Q arrival shrine, H the nave (hub), F the Lost Flock's fold yard, C its chime, L the Grave Lanterns' plot (walked by its lit slabs),
D the far side of it and its chime, R the Rootways, S the chime behind them, U shrine 2, M the boss hall (6x6 cells = 30x30 m), N and V secret
rooms (passages Y and Z); t toxic pool, r grasping roots, s spore trap; b the boss gate (three chimes), p the fold's gate, x the Rootways' gate,
d the way back from the plot (opens from its far side); 1, 2 path ambushes; E entrance; . corridor."""
import sys
W, H = 46, 37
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
rect("H", 19, 14, 24, 22)
rect(".", 22, 23, 22, 28)
put("r", (22, 24))
put("s", (22, 27))
rect("Q", 21, 29, 23, 31)
rect(".", 22, 32, 22, 34)
put("E", (22, 35))
# the first secret: off the way up from the arrival shrine
put("Y", (23, 26))
rect("N", 24, 25, 26, 27)
# west: the fold yard, its chime behind the fold
rect(".", 15, 17, 18, 17)
put("t", (16, 17))
rect("F", 9, 15, 14, 19)
put("p", (8, 17))
rect("C", 5, 16, 7, 18)
# east: the plot, its far side, and the way back over the top
rect(".", 25, 18, 27, 18)
put("r", (26, 18))
rect("L", 28, 16, 36, 20)
rect(".", 37, 18, 37, 18)
rect("D", 38, 17, 40, 19)
rect(".", 39, 10, 39, 16)
rect(".", 26, 10, 39, 10)
rect(".", 26, 10, 26, 14)
rect(".", 25, 14, 25, 14)
put("2", (33, 10))
put("t", (37, 10))
put("s", (29, 10))
put("d", (26, 12))
put("Z", (41, 18))
rect("V", 42, 17, 44, 19)
# south-west: the Rootways and the chime under them
rect(".", 17, 25, 21, 25)
put("1", (19, 25))
rect("R", 10, 23, 16, 27)
put("x", (13, 28))
rect("S", 12, 29, 14, 31)
MAP = ["".join(r) for r in g]
ROOMS = "QHFCLDRSUMNV"
SHUT = {"b": "the three chimes", "p": "the flock", "x": "the sap", "d": "the far side", "Y": "secret", "Z": "secret", "L": "the lit slabs"}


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
    if not set("QHFR") <= first or first & set("CSDUMNV"):
        bad.append("from the entrance, before any puzzle: %s" % "".join(sorted(first)))
    for shut, room in (("p", "C"), ("x", "S"), ("L", "D"), ("b", "M"), ("Y", "N")):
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
