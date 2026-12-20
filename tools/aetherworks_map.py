"""The Aetherworks Grounds' field map (docs/PLAN-region3.md row R3-08, step 226). Edit here, run
`python3 tools/aetherworks_map.py`, paste the printed rows into scripts/world/aetherworks_field.gd (MAP).
The script checks the map the way tests/unit/test_aetherworks_field.gd does (everything on foot from C,
shutters shut; then everything with the shutters open).

The campus ring: the Cargo Dock (south, the hub), Specimen Gardens (west), the Test Range (north) and the
Reactor Yard (east) round the lab dome (rock, always in view). The gate E and its arena face north.

Glyphs (FieldArea's own plus the lab's):
  # rock / dome   . ground   , track   C portal home   N Scout (Field Office)   h Field Office stone   u shrine
  E blast door (the Crucible's gate)   w Crucible gate stone (the Door Core's heart, R3-10)
  p pack   q relay guard pack   a drop-in ambush   z trip zone   e event spot   $ chest   g aether bloom
  W a relay pocket's wall  D its barred door (opened by the prism relay or the breakers, R3-09)
  f a jump course's pool (open ground, not walkable)   y a shortcut shutter (opens from the far side)
  r a laser run's start cell (R3-23)
  G power relay, K blast-door console, l lab terminal (R3-09, step 227); the Lockdown Siege (R3-10, step 230): M maw, 1-4 lanes, P ward plinth, S sap pod, X lane fence switch.
"""
from collections import deque

W, H = 51, 54
g = [["#"] * W for _ in range(H)]


def rect(c0, r0, c1, r1, ch="."):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(c, r, ch):
    g[r][c] = ch


def line(c0, r0, c1, r1, ch=","):
    if c0 == c1:
        for r in range(min(r0, r1), max(r0, r1) + 1):
            g[r][c0] = ch
    else:
        for c in range(min(c0, c1), max(c0, c1) + 1):
            g[r0][c] = ch


# Districts (meadow), then the dome is left as rock.
rect(12, 41, 38, 52)            # Cargo Dock
rect(3, 20, 15, 40)             # Specimen Gardens
rect(4, 9, 39, 16)              # Test Range band
rect(36, 18, 47, 40)            # Reactor Yard
ARENA = (14, 1, 36, 7)          # the blast doors' yard (the Lockdown Siege, R3-10)
rect(*ARENA)
rect(37, 5, 47, 7)              # its approach, and the service lane down the east edge to the Yard
rect(45, 8, 47, 17)
# The dome: rock in the middle (cols 19-31, rows 18-30), rounded corners.
rect(19, 18, 31, 30, "#")
# The ring road (track): Dock west -> Gardens -> Range -> Yard -> Dock east.
line(25, 51, 25, 43)            # portal home north
line(12, 46, 8, 46)             # to the west leg
line(9, 46, 9, 12)              # west leg north (through the Gardens)
line(9, 12, 41, 12)             # the Range's road
line(41, 12, 41, 46)            # east leg south (through the Yard)
line(38, 46, 41, 46)            # back to the Dock
line(25, 43, 25, 41)
# A rock spine between Gardens and Range so the north-west corner reads as a corner, and a gap in the dock wall.
rect(3, 17, 8, 19, "#")
# Dome-hugging shortcuts: col 17 (west) and col 33 (east), shut by shutters y.
line(17, 17, 17, 41)            # west corridor: Range -> Dock
put(16, 34, ",")                # Gardens -> west corridor
put(17, 30, "y")                # shutter 1 (Range side), opens from the Range
put(16, 34, "y")                # shutter 2 (Gardens side)
put(39, 46, "y")                # shutter 3: the cargo rail home from the Yard to the Dock
# Field Office (Dock): Scout, stone, shrine, first terminal, the crane course.
put(21, 47, "N"); put(19, 47, "h"); put(22, 49, "u"); put(20, 45, "l")
rect(28, 41, 31, 44, "f")       # the crane course's coolant pool (4 x 4 cells)
rect(43, 26, 46, 30, "f")       # the rail crossing's cooling pond (4 x 5 cells)
# Portal home.
put(25, 51, "C")
# Packs and spots, in the order a route meets them.
put(23, 44, "p")                # Dock skirmish
put(36, 44, "$"); put(14, 49, "g"); put(34, 49, "$"); put(16, 44, "e")
put(33, 47, "e")
put(12, 36, "p")                # Gardens kill zone (coolant ponds round it)
put(5, 36, "g"); put(4, 28, "$"); put(14, 27, "e"); put(11, 24, "z"); put(5, 21, "g")
put(5, 24, "G"); put(8, 28, "q")      # relay 1 slot + its guard pack (clear of its pocket and the Gardens run)
put(13, 31, "$")
put(14, 12, "p")                # Range crossfire
put(26, 11, "e"); put(7, 10, "$"); put(38, 14, "g"); put(32, 15, "a"); put(21, 14, "e")
put(38, 10, "G"); put(37, 14, "q")    # relay 2 slot
put(25, 16, "K")                # the console, north of the dome
put(36, 10, "$")
put(44, 22, "p")                # Yard guard (Bulwarks)
put(44, 33, "e"); put(47, 32, "$"); put(37, 22, "g"); put(46, 20, "$"); put(37, 28, "z")
put(45, 37, "G"); put(42, 40, "q")    # relay 3 slot (its guards stand clear of the relay's walled pocket)
put(37, 35, "p")                # Yard tank row (swarm); clear of the Yard run (step 300)
# Relay pockets (R3-09): a ring of wall cells W round the relay, one door cell D (a barred gate: the Gardens' prism
# relay opens the east door, the Yard's breaker panel the north door). The relay stands inside.
for c0, r0, c1, r1, door in ((3, 22, 6, 25, (6, 23)), (44, 36, 47, 39, (46, 36))):
    for c in range(c0, c1 + 1):
        for r in range(r0, r1 + 1):
            if c in (c0, c1) or r in (r0, r1):
                put(c, r, "W")
    put(door[0], door[1], "D")
# Lab terminals (R3-09): the Field Office's first one is above; the studies, schematics and hints (AetherworksField.TERMINALS).
for tc, tr in ((31, 47), (8, 32), (8, 21), (7, 38), (22, 10), (16, 15), (34, 10), (28, 16), (43, 35), (45, 31), (38, 40)):
    put(tc, tr, "l")
# Laser runs (R3-23, step 300): r marks each run's start cell (the shutter sits on its entry edge; the corridor is 34 m
# long, 4 m wide, built by GroundsRuns). Gardens runs north from (6, 33), the Range east from (31, 9), the Yard south from (40, 33).
put(6, 33, "r"); put(31, 9, "r"); put(40, 33, "r")
put(30, 5, "p")                 # the doors' warband
# The gate, the Crucible's stone, the siege slot.
put(25, 1, "E"); put(25, 4, "w"); put(25, 33, "g"); put(22, 34, "$")
put(18, 4, "e"); put(32, 4, "$")
# The Lockdown Siege (R3-10): M maws (drop-pod bays), 1-4 lanes to the stone w, P ward plinths, S sap pods,
# X one fence switch per lane (beside its lane). Lanes 1-2 come from the west, 3 along the east, 4 is the rush lane.
for c in range(15, 22):
    put(c, 1, "1")                # lane 1: the long north-west lane, along the top wall then down to the stone
put(22, 2, "1"); put(23, 3, "1"); put(24, 3, "1"); put(14, 1, "M")
for c in range(15, 24):
    put(c, 6, "2")                # lane 2: along the south wall
put(24, 5, "2"); put(14, 6, "M")
for c in range(35, 28, -1):
    put(c, 3, "3")                # lane 3: the east lane
put(28, 3, "3"); put(27, 3, "3"); put(26, 3, "3"); put(36, 3, "M")
put(28, 6, "4"); put(27, 5, "4"); put(26, 5, "4"); put(29, 7, "M")      # lane 4: the rush lane (short)
for c, r in ((19, 4), (22, 4), (28, 4), (31, 4), (34, 5), (21, 7), (35, 6)):
    put(c, r, "P")
for c, r in ((16, 2), (18, 5), (34, 2), (33, 7), (20, 7)):
    put(c, r, "S")
for c, r in ((17, 2), (17, 5), (33, 4), (28, 7)):
    put(c, r, "X")
rect(20, 31, 30, 35)            # the dome's south apron (the Dock's north)
line(25, 36, 25, 41)
out = ["".join(r) for r in g]


def find(ch):
    return [(c, r) for r, row in enumerate(out) for c, x in enumerate(row) if x == ch]


BLOCK = set("#fW")


def flood(start, extra_open=()):
    seen = {start}
    q = deque([start])
    while q:
        c, r = q.popleft()
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c + dc, r + dr)
            if 0 <= n[0] < W and 0 <= n[1] < H and n not in seen:
                ch = out[n[1]][n[0]]
                if ch in BLOCK or (ch in "yD" and n not in extra_open):
                    continue
                seen.add(n)
                q.append(n)
    return seen


if __name__ == "__main__":
    for r in out:
        print('\t"%s",' % r)
    c0 = find("C")[0]
    shut = flood(c0)
    opened = flood(c0, extra_open=set(find("y")))
    print("cols", W, "rows", H, "| C at", c0)
    for ch in "NhuwEpqaze$gfGKlyCr":
        cells = find(ch)
        print("  %s %d cells, %d on foot shut, %d open" % (ch, len(cells),
              sum(1 for x in cells if x in shut), sum(1 for x in cells if x in opened)))
