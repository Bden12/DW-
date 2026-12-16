"""Gloamfen's real field map (docs/PLAN-region2.md row 129): the draft grid redrawn to FieldArea's
glyphs. Edit here, run `python3 tools/gloamfen_map.py`, paste the printed rows into
scripts/world/gloamfen_field.gd (MAP). The script checks the map the way the unit tests do.

Glyphs (FieldArea's own plus the swamp's): # rock . meadow , track ~ the mere (walled) = bridge
C portal home, N scout, E dungeon gate, w gate waystone, h Stilthome's waystone, u cleansing shrine,
p pack, q an idol's guard pack, n Leechling nest, e event spot, $ chest, g aether bloom, i Bloom Idol, x toxic pool,
t spore trap, o grasping roots, f a jump course's pool (open ground, not walkable), y a root wall
that withers when its idol is lit, k causeway cell (water until all three idols are lit).
"""
import re, sys
from collections import deque

PLAN = open("docs/PLAN-region2.md").read()
block = PLAN.split("### Gloamfen (47×46)")[1].split("```")[1].strip("\n").split("\n")
rows = [list(r) for r in block]
H, W = len(rows), len(rows[0])
assert (H, W) == (46, 47), (H, W)


def put(r, c, ch):
    rows[r][c] = ch


def rect(r0, c0, r1, c1, ch):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            rows[r][c] = ch


# Re-letter the draft (coordinates are the draft's, before the extra rock row on top).
for r in range(H):
    for c in range(W):
        ch = rows[r][c]
        rows[r][c] = {"P": "p", "I": "i", "W": "h", "S": "u", "Q": "w", "G": "E", "%": "k",
                      "s": "t", "r": "o", "v": "f", "1": "f", "2": "f", "3": "f", "4": "f"}.get(ch, ch)
# The three courses' pools are open ground cells, not walled water or chasm.
rect(2, 19, 6, 26, "f")              # Lily Steps over the mere's north arm
rows[1][37] = "E"; rows[1][38] = "."   # one gate cell
for c in (14, 15, 16, 17):
    rows[1][c] = "."
rect(1, 14, 11, 14, ".")             # the Lilyreach's west shore: the idol's way home
put(1, 17, "y")                      # its root wall, withers when the idol is lit
put(13, 10, "y")                     # Tanglewood idol ledge -> loop
rows[12][10] = "#"                   # (the ledge reaches the loop at row 13 only)
put(12, 38, "."); put(12, 39, "."); put(12, 40, "."); put(12, 41, ".")
put(12, 40, "y")                     # Sporefields idol ledge -> loop's north-east corner
rows[10][41] = "."; rows[11][41] = "."
def place(r, c, ch):
    assert rows[r][c] in ".", (r, c, rows[r][c])
    rows[r][c] = ch


# The dead-tree course's pool is rows 32-36 (new numbering); the chest ledge below it is plain ground.
rect(36, 3, 37, 10, ".")
put(37, 4, "$")
# Idol guard packs (q) and aether blooms (g), draft coordinates.
place(1, 21, "q"); place(13, 8, "q"); place(11, 43, "q")
for rc in [(8, 24), (20, 2), (17, 43), (36, 27), (13, 26)]:
    place(*rc, "g")
# Prepend the closed north edge.
rows.insert(0, list("#" * W))
H += 1
out = ["".join(r) for r in rows]

# The Blight Siege's arena (row 130): rows 1-5, cols 28-45, round the gate (E) and the Wardheart (w).
# M a maw, 1-4 a lane (1, 2 long from the west, 3 along the east wall, 4 the short rush lane),
# P a ward plinth, S a sap pod. The mere's north-east corner and the rock east of the gate are opened up.
def _arena():
    g = {r: list(out[r]) for r in range(1, 6)}
    for r in range(1, 6):
        for c in range(28, 46):
            if out[r][c] not in "E$=w":
                g[r][c] = "."
    for c in range(34, 41):
        g[1][c] = "#"                        # the dead tree's backdrop above the gate
    g[1][33] = "#"; g[1][41] = "."
    for c in range(29, 40):
        g[3][c] = "1"                        # lane 1: west maw along row 3
        g[5][c] = "2"                        # lane 2: west maw along row 5
    g[3][28] = "M"; g[5][28] = "M"
    for c in (44, 43, 42, 41):
        g[1][c] = "3"                        # lane 3: north-east maw round the east side
    g[1][45] = "M"
    g[2][41] = "3"; g[2][42] = "." ; g[3][41] = "3"
    g[4][44] = "M"
    for c in (43, 42, 41):
        g[4][c] = "4"                        # lane 4: the rush lane
    g[5][37] = "2"
    for rc in ((4, 31), (4, 35), (4, 38), (2, 43), (5, 42)):
        g[rc[0]][rc[1]] = "P"
    for rc in ((1, 30), (2, 32), (3, 45), (5, 44), (4, 33)):
        g[rc[0]][rc[1]] = "S"
    for r in range(1, 6):
        out[r] = "".join(g[r])
_arena()

WALK_BLOCK = set("#~fk")


def find(ch):
    return [(r, c) for r, row in enumerate(out) for c, x in enumerate(row) if x == ch]


def flood(start, blocked, extra_open=()):
    seen = {start}
    q = deque([start])
    while q:
        r, c = q.popleft()
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (r + dr, c + dc)
            if 0 <= n[0] < H and 0 <= n[1] < W and n not in seen and (out[n[0]][n[1]] not in blocked or n in extra_open):
                seen.add(n)
                q.append(n)
    return seen


if __name__ == "__main__":
    for i, r in enumerate(out):
        print('\t"%s",' % r)
    print()
    c0 = find("C")[0]
    reach = flood(c0, WALK_BLOCK | {"y"})
    print("rows", H, "cols", W, "| from C on foot (idol walls shut, courses uncrossed):")
    for ch in "Nhuwpqne$gixyEkMPS1234":
        cells = find(ch)
        print("  %s %d cells, %d reachable" % (ch, len(cells), sum(1 for x in cells if x in reach)))
