#!/usr/bin/env python3
"""The Crucible's text map (PLAN-region3 row R3-13, step 233): source, checks, GDScript rows.

Run it: prints the MAP rows for scripts/world/crucible.gd, the open-cell count and a reach check
(everything reachable from E with every gate open; each gate shuts what it should). Edit the painting
below, run, paste the rows. One char per 5 m cell, row 0 far north.

The shape: the Containment Atrium (a 9 x 9 hall) in the middle with the dead lift shaft at its heart;
the entrance and hall in the south; three wings leave it by west, north and east doors.
  west  = Research Labs      B lab (scan bar) · C lab (twin bars) · D generator 1 · shrine u · nook n (secret Y)
  north = Specimen Holding   H tank hall · I cryo lab · N combination room (R3-14) · F Patient Nine's pen
                             (drops the Override Key) · G generator 2 · Trial of the Grid l (X) · Trial of the Swarm m (V)
  east  = the Reactor        K key door (Override Key) · Q safe room · O reactor lobby · f the Reactor Climb's pool
                             (R3-14) · U generator gantry (the Custodian, generator 3) · Elite room h, Hard only (Z)
  the lift: 1 (outer ring) opens with generator 1, 2 with generator 2, > (the lift car) with generator 3.
  after generator 3 the lift takes you to < (shrine z) and the boss arena M.
Glyphs: # rock  E entrance  q u z shrines  e event spot (3x3 alcove)  P patrol
  L laser gate (taught alone in wing 1)  y low sweeper (jump it)  T tripwire  k shock floor  ~ coolant vent
  c conveyor lane (east)  g the sealed door generator 1 opens  K key door  f the Climb's pool (R3-14)
"""
import sys
from collections import deque

W, H = 47, 51
g = [["#"] * W for _ in range(H)]


def put(c, r, ch):
    g[r][c] = ch


def rect(c0, r0, c1, r1, ch="."):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def hline(c0, c1, r, ch="."):
    rect(min(c0, c1), r, max(c0, c1), r, ch)


def vline(c, r0, r1, ch="."):
    rect(c, min(r0, r1), c, max(r0, r1), ch)


# --- The atrium and the lift ---------------------------------------------------------------------
rect(21, 21, 29, 29)
rect(23, 23, 27, 27, "1")
rect(24, 24, 26, 26, "2")
put(25, 25, ">")

# --- South: entrance, hall, shrine 1, the way up to the atrium ------------------------------------
put(25, 50, "E")
vline(25, 45, 49)
put(25, 47, "k")                       # shock floor, taught alone on the quiet entrance corridor
rect(22, 41, 27, 44, "A")
vline(25, 30, 40)
rect(31, 42, 33, 44, "q")
hline(28, 30, 43)
rect(22, 32, 24, 34)                   # event alcoves off the corridor
put(23, 33, "e")
rect(26, 32, 28, 34)
put(27, 33, "e")

# --- West: Research Labs ----------------------------------------------------------------------------
hline(11, 20, 25)
put(16, 25, "L")                       # the first laser, taught alone
put(13, 25, "T")                       # a tripwire (walk round it, jump it or break it)
rect(5, 23, 10, 27, "B")
rect(16, 21, 18, 23, "n")
put(17, 24, "Y")                       # secret: the vent duct (teaches secrets)
rect(13, 29, 15, 31, "u")
vline(14, 26, 28)
rect(12, 22, 14, 24)                   # event alcove
put(13, 23, "e")
vline(7, 28, 30)
put(7, 29, "y")                        # a low sweeper to jump
rect(4, 31, 9, 34, "C")
vline(7, 35, 37)
put(7, 36, "L")
rect(4, 38, 8, 41, "D")                # generator 1
hline(9, 21, 41)                       # the way back: round to the hall
put(15, 41, "P")
rect(12, 42, 14, 44)
put(13, 43, "e")

# --- North: Specimen Holding -----------------------------------------------------------------------
vline(25, 15, 20)
put(25, 18, "g")                       # sealed until generator 1 (forced backtrack 1)
rect(21, 10, 28, 14, "H")
hline(14, 20, 12)
put(17, 12, "c")
put(18, 12, "c")
put(19, 12, "~")
rect(8, 10, 13, 14, "I")
put(17, 13, "V")                       # secret: the Trial of the Swarm
rect(15, 14, 19, 19, "m")               # 25 x 30 m (step 678)
vline(10, 6, 9)
rect(6, 2, 13, 5, "N")                 # the combination room (R3-14 builds its puzzle)
hline(14, 33, 3)
put(22, 4, "X")                        # secret: the Trial of the Grid
rect(19, 5, 25, 8, "l")                 # 35 x 20 m (step 678)
rect(15, 4, 17, 6)
put(16, 5, "e")
rect(27, 4, 29, 6)
put(28, 5, "e")
rect(34, 1, 39, 5, "F")                # Patient Nine's pen
vline(36, 6, 8)
rect(33, 9, 37, 12, "G")               # generator 2
hline(29, 32, 11)                      # round to the tank hall (the lift shortcut's neighbour)

# --- East: the Reactor ----------------------------------------------------------------------------------
hline(30, 32, 25)
put(31, 25, "K")
put(32, 25, "T")                       # the alarm (step 411): a wire behind the key door
rect(33, 24, 35, 26, "Q")              # safe room
put(36, 25, ".")
rect(37, 23, 42, 27, "O")              # reactor lobby
put(30, 25, ".")
put(43, 25, "Z")
rect(44, 24, 46, 26, "h")              # Hard-only Elite room
vline(40, 19, 22)
put(40, 22, "T")                       # and one on the way to the Climb, before the Sentry on watch
rect(39, 12, 43, 18, "f")              # the Reactor Climb's pool (R3-14)
vline(41, 10, 11)
rect(40, 6, 45, 9, "U")                # generator 3 gantry (the Custodian)

# --- Below the lift --------------------------------------------------------------------------------------
put(43, 32, "<")
rect(42, 33, 44, 35, "z")
vline(43, 36, 37)
rect(40, 38, 46, 43, "M")

# step 534: the sealed event rooms (TileLayout.SEALED): a one-cell neck and a 3x3 body, off a corridor
for (nx, ny), (mx, my) in [((18, 40), (18, 38)), ((26, 17), (28, 17))]:
    for ex, ey in [(nx, ny)] + [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
        assert g[ey][ex] == "#", (ex, ey)
        g[ey][ex] = "?"

ROOMS = "AqBCDuHInmNlFGQOhUzM"
SECRETS = {"Y": "n", "X": "l", "V": "m", "Z": "h"}
rows = ["".join(r) for r in g]
BRIDGES = [((40, 19), (41, 11))]        # the Reactor Climb joins its banks (R3-14)


def at(c, r):
    return rows[r][c] if 0 <= r < H and 0 <= c < W else "#"


def walkable(ch):
    return ch not in "#f"


def neighbours(c, r):
    out = [(c + dc, r + dr) for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    for a, b in BRIDGES:
        if (c, r) == a:
            out.append(b)
        elif (c, r) == b:
            out.append(a)
    return out


def reach(blocked, bridges=True):
    start = next((c, r) for r in range(H) for c in range(W) if at(c, r) == "E")
    seen = {start}
    q = deque([start])
    land = next((c, r) for r in range(H) for c in range(W) if at(c, r) == "<")
    while q:
        c, r = q.popleft()
        for n in neighbours(c, r):
            ch = at(*n)
            if n in seen or not walkable(ch) or ch in blocked:
                continue
            if not bridges and ((c, r), n) in [(b, a) for a, b in BRIDGES] + BRIDGES:
                continue
            seen.add(n)
            q.append(n)
        if at(c, r) == ">" and land not in seen and "<" not in blocked:
            seen.add(land)
            q.append(land)
    return seen


def chars(cells):
    return {at(*p) for p in cells}


problems = []
for ch in ROOMS:
    cells = [(c, r) for r in range(H) for c in range(W) if at(c, r) == ch]
    if not cells:
        problems.append("room %s missing" % ch)
        continue
    cs = [c for c, _ in cells]
    rs = [r for _, r in cells]
    if len(cells) != (max(cs) - min(cs) + 1) * (max(rs) - min(rs) + 1):
        problems.append("room %s is not a rectangle" % ch)
everything = {at(c, r) for r in range(H) for c in range(W) if walkable(at(c, r))}
got = chars(reach(""))
if everything - got:
    problems.append("unreachable with all open: %s" % sorted(everything - got))
# What each gate shuts (secrets stay shut throughout).
shut_secrets = "YXVZ"
gates = {
    "g": ("generator 1's door shuts the north wing", "HINFGl"),
    "K": ("the key door shuts the Reactor", "QOUhf"),
    "12": ("the lift shuts the way down", ">M<z"),
}
for k, (why, expect) in gates.items():
    shut = chars(reach(k + shut_secrets))
    leaked = [ch for ch in expect if ch in shut and ch not in "c~f"]
    if leaked:
        problems.append("%s: still reachable %s" % (why, leaked))
# Without the Climb the gantry and the lift's far side are not reachable (R3-14 builds the bridge).
nb = chars(reach(shut_secrets, bridges=False))
if "U" in nb:
    problems.append("the gantry U is reachable without the Climb")
# Row 3 of the top corridor and every alcove: event spots need a 3x3 floor.
for r in range(H):
    for c in range(W):
        if at(c, r) == "e":
            for dc in (-1, 0, 1):
                for dr in (-1, 0, 1):
                    ch = at(c + dc, r + dr)
                    if not walkable(ch) or ch in ROOMS:
                        problems.append("event spot (%d, %d) has no free 3x3 (%s)" % (c, r, ch))
walk = sum(1 for r in range(H) for c in range(W) if walkable(at(c, r)))
print("const MAP := [")
for row in rows:
    print('\t"%s",' % row)
print("]")
print("walkable cells %d; events %d; secrets %d" % (
    walk, sum(row.count("e") for row in rows), sum(row.count(m) for row in rows for m in SECRETS)))
for p in problems:
    print("PROBLEM:", p)
sys.exit(1 if problems else 0)
