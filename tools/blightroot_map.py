#!/usr/bin/env python3
"""Blightroot Hollow's text map (step 144, PLAN-region2 row 134): source, checks, GDScript rows.

Run it: prints the MAP rows for scripts/world/blightroot_hollow.gd, the walkable-cell count and a
reach check (every room and marker reachable from E with every gate open; the gated parts shut
with each gate closed). Edit the painting below, run, paste the rows.

One char per 5 m cell, row 0 far north. Glyphs (BlightrootHollow keeps the same key):
  #  rock                     E  entrance (south wall, the way out)
  rooms: A entrance hall · W valve chamber 1 (west) · N valve chamber 2, the combination room (north)
         B the Thornwarden (Rot Key) · D valve chamber 3 (deep) · M the Gloam Matriarch
         q u z the three shrines · n nook (secret Y) · l Trial of the Swarm (secret X)
         T Trial of Rot (secret V) · H Elite room, Hard only (secret Z)
  1 2 3  the vat's drain stages (rot until its valve turns)   >  the stair down (stage 3 bares it)
  <  where the stair lands (by shrine 3)   x  the rot pool valve 1 drains (blocks the north gallery)
  o  rot bulb (beside its vine wall)       w  vine wall      b  bloom plate   g  the gate they open
  K  key door (the Rot Key)
  f  a jump course's fall pool (step 145): the Rot Shaft's (south-east) and the combination room's
     crossing (north). BlightrootCourses.SITES names their cells; BRIDGES below joins their banks.
  t  toxic pool · r  grasping roots · s  spore trap (FloorHazard.MARKERS)
  P  patrol · e  event spot (row 135 wires DungeonEvents)
  ?  a sealed (hidden-event) room, step 264 (GDD 09 Hidden-room events): rock-walled shut unless its
     event rolls; each cluster is one room, joined to the floor by exactly one cell edge (its mouth)
"""
import sys
from collections import deque

W, H = 41, 47
g = [["#"] * W for _ in range(H)]


def put(c, r, ch):
    g[r][c] = ch


def rect(c0, r0, c1, r1, ch):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def hline(c0, c1, r, ch="."):
    rect(min(c0, c1), r, max(c0, c1), r, ch)


def vline(c, r0, r1, ch="."):
    rect(c, min(r0, r1), c, max(r0, r1), ch)


# --- South: the entrance, the hall, the nook ---------------------------------------------------
put(19, 46, "E")
vline(19, 44, 45)
put(19, 45, "s")                      # spore trap, taught alone on the quiet entrance corridor
rect(15, 39, 23, 43, "A")             # entrance hall (spore traps in it, from code)
put(24, 41, "Y")
rect(25, 40, 26, 42, "n")             # secret nook (teaches secrets)
# North out of the hall: the shrine-1 corridor up to the ring.
vline(19, 29, 38)
put(19, 37, "s")
put(19, 33, "P")
put(20, 35, ".")
rect(21, 34, 23, 36, "q")             # shrine 1

# --- The Ring round the vat ---------------------------------------------------------------------
hline(14, 24, 17)                     # north gallery
hline(16, 22, 16)
hline(14, 23, 27)                     # south gallery
hline(16, 22, 28)
vline(14, 17, 27)                     # west gallery
vline(24, 17, 26)                     # east gallery
rect(25, 24, 25, 26, ".")
put(14, 20, "r")                      # roots in the west gallery
put(14, 21, "r")
# The vat: three rings that drain a stage per valve; the stair in the middle.
rect(15, 18, 23, 26, "1")
rect(16, 19, 22, 25, "2")
rect(17, 20, 21, 24, "3")
put(19, 22, ">")

# --- West: the vine wall, valve chamber 1, shrine 2, the Trial of the Swarm ---------------------
hline(6, 13, 22)
put(10, 22, "w")                      # vine wall
put(11, 22, "o")                      # its rot bulb, on the ring side
rect(1, 19, 5, 25, "W")               # valve chamber 1
vline(9, 23, 26)
rect(8, 27, 10, 29, "u")              # shrine 2
vline(7, 16, 21)                      # side path north to the secret
put(7, 18, "w")                       # a second vine wall across it
put(7, 19, "o")                       # bulb below it (the side you come from)
put(7, 20, "P")
put(7, 15, "X")
rect(6, 12, 8, 14, "l")               # Trial of the Swarm

# --- North: the rot pool, the combination room, the Trial of Rot -------------------------------
vline(19, 9, 15)
put(19, 12, "x")
put(19, 13, "x")
hline(20, 24, 11)
put(25, 11, "V")
rect(26, 10, 30, 12, "T")             # Trial of Rot
rect(14, 4, 24, 8, "N")               # valve chamber 2 (combination room)
rect(25, 5, 27, 7, "f")               # its crossing: sinking pads the bloom plates raise
rect(28, 5, 29, 7, ".")               # the valve's island

# --- East: bloom plates, the Thornwarden -------------------------------------------------------
put(25, 22, ".")
put(26, 22, "b")
put(27, 21, "b")
put(27, 23, "b")
put(27, 22, ".")
put(28, 22, "g")
rect(29, 19, 35, 25, "B")             # the Thornwarden (drops the Rot Key)

# --- South-east: the key door, the Rot Shaft, valve chamber 3, the Hard room -------------------
put(25, 27, ".")
put(26, 27, "K")
put(27, 27, ".")
rect(27, 28, 35, 36, "f")             # the Rot Shaft's fall pool (BlightrootCourses.shaft)
rect(31, 37, 35, 39, "D")             # valve chamber 3
put(36, 38, "Z")
rect(37, 37, 39, 39, "H")             # Elite room (Hard only)

# --- The way down: landing, shrine 3, the Matriarch --------------------------------------------
put(34, 12, "<")
rect(33, 9, 35, 11, "z")              # shrine 3
put(34, 8, ".")
rect(31, 1, 37, 7, "M")               # the Gloam Matriarch's arena

# --- Event spots (row 135 wires DungeonEvents): six 3x3 alcoves, e in the middle, off the route's
# corridors and never touching a room (that would add a door) or a gate (that would make a way round it).
for c0, r0 in [(16, 32), (20, 29), (21, 13), (25, 16), (11, 23), (33, 13)]:
    rect(c0, r0, c0 + 2, r0 + 2, ".")
    put(c0 + 1, r0 + 1, "e")

# --- Sealed rooms (step 264, HR-0): 3x3 behind a one-cell neck, off two event alcoves the route never
# enters (not the backtrack ones); the neck's outer edge is the sealed wall.
rect(37, 13, 39, 15, "?")             # east of the landing's alcove (33,13)
put(36, 14, "?")
rect(12, 32, 14, 34, "?")             # west of the south alcove (16,32)
put(15, 33, "?")

ROOMS = "AWNBDMquznlTH"
SECRETS = {"Y": "n", "X": "l", "V": "T", "Z": "H"}
rows = ["".join(r) for r in g]


def at(c, r):
    return rows[r][c] if 0 <= r < H and 0 <= c < W else "#"


def walkable(ch):
    return ch not in "#f"


# Jump courses join the banks of their pools (both ways: the shaft's return line runs back).
BRIDGES = [((27, 27), (33, 37)), ((24, 6), (28, 6))]


def neighbours(c, r):
    out = [(c + dc, r + dr) for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    for a, b in BRIDGES:
        if (c, r) == a:
            out.append(b)
        elif (c, r) == b:
            out.append(a)
    return out


def reach(blocked):
    start = next((c, r) for r in range(H) for c in range(W) if at(c, r) == "E")
    seen = {start}
    q = deque([start])
    while q:
        c, r = q.popleft()
        for n in neighbours(c, r):
            ch = at(*n)
            if n in seen or not walkable(ch) or ch in blocked:
                continue
            seen.add(n)
            q.append(n)
    # The stair: from > you arrive at <.
    if any(at(*s) == ">" for s in seen):
        land = next((c, r) for r in range(H) for c in range(W) if at(c, r) == "<")
        if land not in seen and "<" not in blocked:
            seen.add(land)
            q.append(land)
            while q:
                c, r = q.popleft()
                for n in neighbours(c, r):
                    ch = at(*n)
                    if n in seen or not walkable(ch) or ch in blocked:
                        continue
                    seen.add(n)
                    q.append(n)
    return seen


def chars(cells):
    return {at(*p) for p in cells}


problems = []
# Rooms are filled rectangles.
for ch in ROOMS:
    cells = [(c, r) for r in range(H) for c in range(W) if at(c, r) == ch]
    if not cells:
        problems.append("room %s missing" % ch)
        continue
    cs = [c for c, _ in cells]
    rs = [r for _, r in cells]
    if len(cells) != (max(cs) - min(cs) + 1) * (max(rs) - min(rs) + 1):
        problems.append("room %s is not a rectangle" % ch)
# Everything is reachable with every gate open.
everything = {at(c, r) for r in range(H) for c in range(W) if walkable(at(c, r))}
got = chars(reach(""))
if everything - got:
    problems.append("unreachable with all open: %s" % sorted(everything - got))
# Each gate shuts what it should.
gates = {
    "w": "the vine wall shuts the west (valve 1, shrine 2, the swarm trial)",
    "x": "the rot pool shuts the north (valve 2, the rot trial)",
    "K": "the key door shuts the shaft (valve 3, the Hard room)",
    "g": "the plates' gate shuts the Thornwarden",
    "123": "the vat shuts the stair",
}
expect = {"w": "WulX", "x": "NTV", "K": "DHZ", "g": "B", "123": ">Mz<"}
for k, why in gates.items():
    shut = chars(reach(k + "YXVZ?" if k != "w" else k + "?"))
    leaked = [ch for ch in expect[k] if ch in shut]
    if leaked:
        problems.append("%s: still reachable %s" % (why, leaked))

for r in range(H):
    for c in range(W):
        if at(c, r) == "e" and any(not walkable(at(c + dc, r + dr)) or at(c + dc, r + dr) in ROOMS
                                   for dc in (-1, 0, 1) for dr in (-1, 0, 1)):
            problems.append("event spot (%d, %d) has no 3x3 room" % (c, r))
# Each pool is one rectangle of f (a JumpCourse pool is one Rect2: any other cell in it is a fall).
seen_f = set()
for r in range(H):
    for c in range(W):
        if at(c, r) == "f" and (c, r) not in seen_f:
            c1 = c
            while at(c1 + 1, r) == "f":
                c1 += 1
            r1 = r
            while at(c, r1 + 1) == "f":
                r1 += 1
            for rr in range(r, r1 + 1):
                for cc in range(c, c1 + 1):
                    if at(cc, rr) != "f":
                        problems.append("pool at (%d, %d) is not a rectangle: %s at (%d, %d)" % (c, r, at(cc, rr), cc, rr))
                    seen_f.add((cc, rr))
            print("pool cols %d-%d rows %d-%d" % (c, c1, r, r1))
# Sealed rooms: each cluster of ? meets the rest of the floor through exactly one cell edge.
seen_q = set()
for r in range(H):
    for c in range(W):
        if at(c, r) == "?" and (c, r) not in seen_q:
            todo, comp = [(c, r)], []
            seen_q.add((c, r))
            while todo:
                p = todo.pop()
                comp.append(p)
                for n in neighbours(*p):
                    if at(*n) == "?" and n not in seen_q:
                        seen_q.add(n)
                        todo.append(n)
            mouths = [(p, n) for p in comp for n in neighbours(*p) if at(*n) != "?" and walkable(at(*n))]
            if len(mouths) != 1:
                problems.append("sealed room at (%d, %d) has %d openings, not 1" % (c, r, len(mouths)))
            elif at(*mouths[0][1]) in ROOMS:
                problems.append("sealed room at (%d, %d) opens into a room" % (c, r))
walk = sum(1 for r in range(H) for c in range(W) if walkable(at(c, r)))
vat = sum(1 for r in range(H) for c in range(W) if at(c, r) in "123>")
print("const MAP := [")
for row in rows:
    print('\t"%s",' % row)
print("]")
print("walkable cells %d (vat %d, without it %d); events %d; secrets %d" % (
    walk, vat, walk - vat, sum(row.count("e") for row in rows), sum(row.count(m) for row in rows for m in SECRETS)))
for p in problems:
    print("PROBLEM:", p)
sys.exit(1 if problems else 0)
