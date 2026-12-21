"""The Skyreach Isles' field map (docs/PLAN-region4.md row R4-13, step 321). Edit here, run
`python3 tools/skyreach_map.py` (prints the rows and checks them) and `--write` to patch the MAP block of
scripts/world/skyreach_field.gd. Cell = 5 m; cells are written (col, row), row 0 north.

Glyphs (FieldArea's own plus the isles'):
  # rock rim   v cloud gap (open air: you fall, the gap hazard returns you)   . meadow   , track   = bridge
  C portal home   w hub waystone   h landing stone   N Celestial   u the Starhook altar
  E Dawn door   F Moonwell door   G Starfall door   O the Orrery Citadel's door (hub, under the orrery)   p pack   a drop-in ambush   z trip zone
  e event spot   $ chest   g aether bloom
Hook links (HOOKS) are chains of star anchors in cell units (integer = cell centre): the script walks the map
on foot (veils and the trial gate shut, no hook), then with every hook link, and checks each hop (HOOK_RANGE,
chain length, last anchor over land) the way tests/unit/test_skyreach_field.gd does.
"""
import math
import re
import sys
from collections import deque

W, H = 80, 60
HOOK_RANGE = 14.0
CHAIN_MAX = 5
CELL = 5.0
g = [["v"] * W for _ in range(H)]


def ell(cx, cy, rx, ry, ch="."):
    for r in range(H):
        for c in range(W):
            if ((c - cx) / rx) ** 2 + ((r - cy) / ry) ** 2 <= 1.0 + 1e-9:
                g[r][c] = ch


def put(c, r, ch):
    g[r][c] = ch


def hline(r, c0, c1, ch):
    for c in range(min(c0, c1), max(c0, c1) + 1):
        if ch != "=" or g[r][c] == "v":   # a bridge only spans the gap, never overwrites an isle
            g[r][c] = ch


def vline(c, r0, r1, ch):
    for r in range(min(r0, r1), max(r0, r1) + 1):
        if ch != "=" or g[r][c] == "v":
            g[r][c] = ch


# --- Isles ------------------------------------------------------------------------------------------
ell(40, 54, 7, 4)       # arrival isle (portal, landing stone, Celestial)
ell(40, 36, 9, 7)       # the hub (waystone, the orrery overhead)
ell(24, 40, 4, 4)       # trial entrance: the Starhook altar
ell(24, 50, 4, 3)       # trial room 1: zip
ell(10, 50, 4, 3)       # trial room 2: chain
ell(10, 36, 6, 5)        # trial room 3: the courtyard (guard pack) and the pull
ell(22, 29, 5, 4)       # Starfall launch isle
ell(22, 13, 6, 4)       # the Starfall isle
ell(40, 19, 5, 4)       # Dawn launch isle
ell(40, 6, 7, 4)        # the Dawn isle
ell(60, 36, 5, 5)       # Moonwell launch isle
ell(60, 22, 6, 4)       # the Moonwell isle
ell(58, 54, 5, 3)       # side isle 1: Lantern Reach
ell(73, 54, 4, 3)       # side isle 2: Eddy Perch (hook only)
ell(53, 30, 3, 2)       # side isle 3: the Glasshouse (thornglass; Sunlens)
ell(9, 24, 4, 3)        # side isle 4: Hidden Roost (hidden anchors; Sunlens)

# --- Bridges ----------------------------------------------------------------------------------------
vline(40, 40, 52, "=")          # arrival -> hub
hline(40, 27, 33, "=")          # hub -> trial entrance
vline(40, 20, 32, "=")          # hub -> Dawn launch isle
hline(36, 47, 56, "=")          # hub -> Moonwell launch isle (veiled)
hline(31, 26, 35, "=")          # hub -> Starfall launch isle (veiled)
hline(54, 46, 54, "=")          # arrival -> Lantern Reach
hline(31, 45, 52, "=")          # hub -> the Glasshouse (a thornglass wall on it)
hline(38, 14, 22, "=")          # courtyard <-> trial entrance (the trial gate)
vline(10, 40, 48, "=")          # chain room -> courtyard

VEILS = {"moon": [(51, 36), (52, 36)], "star": [(30, 31), (31, 31)]}
GATES = [(17, 38), (18, 38)]
GLASS = [(49, 31)]

# --- Markers ----------------------------------------------------------------------------------------
put(40, 57, "C")
for r in range(56, 49, -1):
    put(40, r, ",")
put(34, 54, "h")
put(44, 55, "N")
vline(40, 37, 49, ",") if False else None
for r in range(30, 44):
    if g[r][40] == ".":
        put(40, r, ",")
put(40, 33, "w")
put(24, 41, "u")
put(40, 2, "E")
put(60, 18, "F")
put(22, 9, "G")
put(43, 30, "O")   # step 358: the citadel's door on the hub's north rim, under the orrery (three seals open it)

# packs (recipe order is in the .gd): hub, trial courtyard, Dawn launch, Lantern, Moon launch, Star launch
for c, r, ch in [(36, 38, "p"), (10, 36, "p"), (40, 19, "p"), (58, 54, "p"), (60, 36, "p"), (22, 29, "p"),
                 (40, 6, "p"), (60, 22, "p"), (22, 13, "p")]:
    put(c, r, ch)
for c, r, ch in [(36, 33, "e"), (45, 40, "e"), (40, 31, "e"), (36, 22, "e") if False else (38, 17, "e"),
                 (24, 52, "e") if False else (22, 31, "e"), (57, 33, "e"), (57, 54, "e"), (44, 35, "e"),
                 (10, 40, "e")]:
    put(c, r, ch)
for c, r in [(33, 36), (60, 55), (73, 54), (54, 30), (9, 24), (43, 6), (60, 24), (20, 13), (25, 51), (36, 54)]:
    put(c, r, "$")
for c, r in [(34, 40), (43, 40), (46, 54), (62, 36), (42, 20), (14, 36), (75, 54), (10, 50), (52, 30)]:
    put(c, r, "g")
put(40, 41, "z")
put(41, 20, "a")

# the rim of rock
for c in range(W):
    g[0][c] = g[H - 1][c] = "#"
for r in range(H):
    g[r][0] = g[r][W - 1] = "#"

# Hook links: (name, [(start edge point)], [anchors], landing cell). Cell units, integer = cell centre.
HOOKS = {
    "zip":   {"from": (24, 44.4), "anchors": [(24, 46.6)], "land": (24, 47.2)},
    "chain": {"from": (19.6, 50), "anchors": [(17.5, 50), (15.4, 50), (13.0, 50)], "land": (12.5, 50)},
    "dawn":  {"from": (40, 14.6), "anchors": [(40, 12.0), (40, 9.8)], "land": (40, 9.2)},
    "moon":  {"from": (60, 30.6), "anchors": [(60, 28.4), (60, 25.8)], "land": (60, 25.2)},
    "star":  {"from": (22, 24.6), "anchors": [(22, 22.2), (22, 19.6), (22, 17.0)], "land": (22, 16.5)},
    # step 362: each sanctum isle hooks back to its launch isle (the spokes were one-way: you were stranded)
    # Their last anchor sits just behind the spoke's own start, and a middle one off to the side, so the Starhook's
    # pick never takes them on the way out (an anchor right over the start would be grabbed first).
    "dawnback": {"from": (40, 10.4), "anchors": [(40, 12.0), (41.4, 13.6), (40, 15.0)], "land": (40, 15.6)},
    "moonback": {"from": (60, 26.4), "anchors": [(60, 28.4), (61.4, 30.0), (60, 31.0)], "land": (60, 31.6)},
    "starback": {"from": (22, 17.4), "anchors": [(22, 19.6), (22, 22.2), (23.4, 23.8), (22, 25.0)], "land": (22, 25.6)},
    "eddy":  {"from": (63.4, 54), "anchors": [(65.6, 54), (67.8, 54), (69.6, 54)], "land": (70.2, 54)},
    "eddyback": {"from": (68.6, 54), "anchors": [(67.8, 54), (65.6, 54), (63.2, 54)], "land": (62.6, 54)},
    "roost": {"from": (12.2, 25.0), "anchors": [(14.4, 25.8), (16.6, 27.2), (18.6, 28.4)], "land": (19.2, 28.8)},
    "roostback": {"from": (17.6, 28.0), "anchors": [(16.6, 27.2), (14.4, 25.8), (12.0, 25.0)], "land": (11.4, 25.0)},
}
# note: roost runs from the Hidden Roost to the Starfall launch isle; the hidden anchors are lit by the Sunlens


def cell(c, r):
    return g[r][c]


def land(ch):
    return ch not in "v#"


def blocked_walk(c, r, veils, gates):
    ch = g[r][c]
    if not land(ch):
        return True
    if (c, r) in veils or (c, r) in gates:
        return True
    return False


def flood(starts, hooks, veils=True, gates=True):
    vs = set(v for k in VEILS.values() for v in k) if veils else set()
    gs = set(GATES) | set(GLASS) if gates else set()
    seen = set()
    dq = deque(starts)
    for s in starts:
        seen.add(s)
    while dq:
        c, r = dq.popleft()
        nxt = [(c + 1, r), (c - 1, r), (c, r + 1), (c, r - 1)]
        for n in nxt:
            if n in seen or blocked_walk(n[0], n[1], vs, gs):
                continue
            seen.add(n)
            dq.append(n)
        for h in hooks:
            f = HOOKS[h]
            if (round(f["from"][0]), round(f["from"][1])) == (c, r) or near(f["from"], (c, r)):
                lc = (round(f["land"][0]), round(f["land"][1]))
                if lc not in seen:
                    seen.add(lc)
                    dq.append(lc)
    return seen


def near(p, q):
    return abs(p[0] - q[0]) <= 0.65 and abs(p[1] - q[1]) <= 0.65


def check():
    problems = []
    c0 = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "C"][0]
    on_foot = flood([c0], [], True, True)
    # every marker the player must reach on foot
    for name, ch in [("hub stone", "w"), ("landing stone", "h"), ("Celestial", "N"), ("altar", "u"), ("citadel door", "O")]:
        cells = [(c, r) for r in range(H) for c in range(W) if g[r][c] == ch]
        for x in cells:
            if x not in on_foot:
                problems.append("%s at %s not reachable on foot" % (name, x))
    full = flood([c0], list(HOOKS), False, False)
    for r in range(H):
        for c in range(W):
            if g[r][c] in "pe$gazEFGONhwu" and (c, r) not in full:
                problems.append("%s at (%d,%d) unreachable even with hooks" % (g[r][c], c, r))
    # a marker needs ground under it and on every side (a chest on an isle's rim would hang over the cloud sea)
    for r in range(H):
        for c in range(W):
            if g[r][c] in "pe$gazNhwuC":
                for dc, dr in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                    if g[r + dr][c + dc] in "v#":
                        problems.append("%s at (%d,%d) is on an isle's rim" % (g[r][c], c, r))
                        break
    # sanctum doors are hook-only
    for ch in "EFG":
        for r in range(H):
            for c in range(W):
                if g[r][c] == ch and (c, r) in on_foot:
                    problems.append("door %s reachable on foot" % ch)
    # every isle you can reach leads back to the arrival stone (no one-way hook into a dead end)
    stone = [(c, r) for r in range(H) for c in range(W) if g[r][c] == "h"][0]
    for x in sorted(full):
        if stone not in flood([x], list(HOOKS), False, False):
            problems.append("no way back to the arrival stone from %s" % (x,))
            break
    # hook hops
    for name, f in HOOKS.items():
        pts = [f["from"]] + f["anchors"]
        for a, b in zip(pts, pts[1:]):
            d = math.hypot(a[0] - b[0], a[1] - b[1]) * CELL
            if d > HOOK_RANGE - 0.4:
                problems.append("%s hop %s -> %s is %.1f m" % (name, a, b, d))
        if len(f["anchors"]) > CHAIN_MAX:
            problems.append("%s chain too long" % name)
        la = f["anchors"][-1]
        if not land(g[round(la[1])][round(la[0])]):
            problems.append("%s last anchor %s is not over land" % (name, la))
        fr = f["from"]
        # the hop out must start on land
        if not land(g[round(fr[1])][round(fr[0])]):
            problems.append("%s starts over a gap %s" % (name, fr))
        # and the first anchor is not reachable by a 3.5 m jump from land (the gap needs the hook)
    return problems


def rows():
    return ["".join(r) for r in g]


UPDRAFTS = [(72, 56), (56, 52), (45, 32), (13, 38)]
HIDDEN_ANCHORS = [(14.4, 25.8), (16.6, 27.2)]


def v2(p):
    return "Vector2(%s, %s)" % (p[0], p[1])


def cells(lst):
    return "[%s]" % ", ".join("Vector2i(%d, %d)" % t for t in lst)


def data_block():
    out = ["# --- DATA BEGIN (tools/skyreach_map.py --write)"]
    out.append("## Hook links: {from: where you stand, anchors: star anchors in order (cell units, integer = a cell centre),")
    out.append("## land: where you end up}. The same anchor shared by two links is one node.")
    out.append("const HOOKS := {")
    for k, f in HOOKS.items():
        out.append('\t"%s": {"from": %s, "anchors": [%s], "land": %s},' % (
            k, v2(f["from"]), ", ".join(v2(a) for a in f["anchors"]), v2(f["land"])))
    out.append("}")
    out.append("const HIDDEN_ANCHORS := [%s]" % ", ".join(v2(a) for a in HIDDEN_ANCHORS))
    out.append("const UPDRAFTS := [%s]" % ", ".join(v2(a) for a in UPDRAFTS))
    out.append("const VEIL_CELLS := {&\"moon\": %s, &\"star\": %s}" % (cells(VEILS["moon"]), cells(VEILS["star"])))
    out.append("const GATE_CELLS := %s" % cells(GATES))
    out.append("const GLASS_CELLS := %s" % cells(GLASS))
    out.append("# --- DATA END")
    return "\n".join(out)


def write_gd(path):
    src = open(path).read()
    body = ",\n".join('\t"%s"' % r for r in rows())
    new = "# --- MAP BEGIN (tools/skyreach_map.py --write)\nconst MAP := [\n%s,\n]\n# --- MAP END" % body
    src2, n = re.subn(r"# --- MAP BEGIN.*?# --- MAP END", lambda m: new, src, flags=re.S)
    src2, n2 = re.subn(r"# --- DATA BEGIN.*?# --- DATA END", lambda m: data_block(), src2, flags=re.S)
    if n != 1 or n2 != 1:
        raise SystemExit("MAP/DATA markers not found in " + path)
    open(path, "w").write(src2)


if __name__ == "__main__":
    for i, r in enumerate(rows()):
        print("%2d %s" % (i, r))
    probs = check()
    print("\n".join(probs) if probs else "map ok")
    if "--write" in sys.argv:
        write_gd("scripts/world/skyreach_field.gd")
        print("written")
    sys.exit(1 if probs else 0)
