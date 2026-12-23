#!/usr/bin/env python3
"""Source and checks for the Strike Floor's text map (step 438, docs/PLAN-knellborn.md K3).
Run `python3 tools/strike_map.py` to print MAP for scripts/world/under/strike_floor.gd and check it.
Key: rooms Q arrival shrine, H the test hall (hub), F the Circuit's board, C its chime, P the Prism hall, D the chime behind it, A the Hammer line (two
lanes of presses, walked east to west), S the chime at its end, U shrine 2, M the boss hall (6x6 cells = 30x30 m), N and V secret rooms (passages Y and Z);
k shock floor, g laser gate, v coolant vent; b the boss gate (three chimes), p the Circuit's gate, x the Prism hall's gate, d the way back from the
Hammer line (opens from its far side); 1, 2 path ambushes; E entrance; . corridor."""
import sys
W, H = 48, 34
g = [["#"] * W for _ in range(H)]


def rect(ch, c0, r0, c1, r1):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(ch, *at):
    for c, r in at:
        g[r][c] = ch


rect("M", 20, 1, 25, 6)
rect(".", 23, 7, 23, 7)
rect("U", 22, 8, 24, 10)
rect(".", 23, 11, 23, 13)
put("b", (23, 12))
rect("H", 19, 14, 27, 19)
rect(".", 23, 20, 23, 24)
put("g", (23, 20))
rect("Q", 22, 25, 24, 27)
rect(".", 23, 28, 23, 31)
put("k", (23, 30))
put("E", (23, 32))
# the first secret: off the way up from the arrival shrine
put("Y", (24, 22))
rect("N", 25, 21, 27, 23)
# west: the Circuit, its chime to the north of it
rect(".", 15, 16, 18, 16)
put("v", (17, 16))
rect("F", 8, 14, 14, 18)
put("p", (11, 13))
rect("C", 10, 10, 12, 12)
# east: the Prism hall and the chime behind it
rect(".", 28, 16, 31, 16)
put("1", (29, 16))
put("k", (31, 16))
rect("P", 32, 14, 38, 18)
put("x", (39, 16))
rect("D", 40, 15, 42, 17)
put("Z", (43, 16))
rect("V", 44, 15, 46, 17)
# south-west: the Hammer line, and the way back round by the Circuit
rect(".", 20, 22, 22, 22)
put("v", (21, 22))
rect("A", 6, 22, 19, 23)
put(".", (5, 22))
rect("S", 2, 21, 4, 23)
rect(".", 3, 16, 3, 20)
rect(".", 4, 16, 7, 16)
put("2", (3, 18))
put("g", (5, 16))
put("d", (6, 16))
MAP = ["".join(r) for r in g]
ROOMS = "QHFCPDASUMNV"
SHUT = {"b": "the three chimes", "p": "the current", "x": "the light", "d": "the far side", "Y": "secret", "Z": "secret", "A": "the presses"}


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
    if not set("QHFP") <= first or first & set("CSDUMNV"):
        bad.append("from the entrance, before any puzzle: %s" % "".join(sorted(first)))
    for shut, room in (("p", "C"), ("x", "D"), ("A", "S"), ("b", "M"), ("Y", "N")):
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
