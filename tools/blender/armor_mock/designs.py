SIDES = (1, -1)


def both(ctrl):
    """A centred outline given for the right half (from the spine out), mirrored to run left to right."""
    return [(-a, y) for a, y in ctrl[:0:-1]] + ctrl


# ============ A: SLIPSTREAM (aero: teardrop shells and swept blades) ============
def a_core(m, b, top):
    S, k, x, z = b.S, b.k, b.sx, b.sz
    for s in SIDES:
        cap = [(z - 0.13 * k, x - 0.02 * k, S - 0.05 * k, 0.015, -20, 40),
               (z - 0.07 * k, x - 0.01 * k, S - 0.055 * k, 0.115 * k, -50, 100),
               (z + 0.04 * k, x + 0.0, S - 0.05 * k, 0.14 * k, -50, 112),
               (z + 0.16 * k, x + 0.04 * k, S - 0.01 * k, 0.085 * k, -40, 100),
               (z + (0.36 if top else 0.27) * k, x + (0.12 if top else 0.08) * k, S + (0.09 if top else 0.05) * k, 0.008, -20, 60)]
        m.dome(s, cap)
        m.dome_line(s, cap, 0.52)
        if top:
            m.blade([(s * (x + 0.10 * k), S - 0.02 * k, z - 0.02), (s * (x + 0.21 * k), S + 0.02 * k, z + 0.14 * k),
                     (s * (x + 0.28 * k), S + 0.16 * k, z + 0.40 * k)], [0.035 * k, 0.062 * k, 0.002], up=(s * 0.5, 1, 0), line=0.9)
            m.blade([(s * (x + 0.11 * k), S - 0.09 * k, z), (s * (x + 0.19 * k), S - 0.11 * k, z + 0.14 * k),
                     (s * (x + 0.23 * k), S - 0.05 * k, z + 0.31 * k)], [0.028 * k, 0.045 * k, 0.002], up=(s, 0.6, 0))
    # a V collar running from the nape down to points over the chest
    t = [(-142, S - 0.14), (-100, S + 0.02), (0, S + 0.035), (100, S + 0.02), (142, S - 0.14)]
    o = [(-150, S - 0.16), (-100, S - 0.055), (0, S - 0.04), (100, S - 0.055), (150, S - 0.16)]
    m.shell(t, o, off=0.02)
    m.line(t, o, 0.5, off=0.02, r=0.006)
    if top:
        H = b.H
        for s in SIDES:
            t = [(s * 55, H * 0.66), (s * 110, H * 0.62), (s * 160, H * 0.60)]
            o = [(s * 55, H * 0.655), (s * 110, H * 0.57), (s * 160, H * 0.595)]
            m.shell(t, o, off=0.02)


def a_board(m, b, top):
    S, k, H = b.S, b.k, b.H
    y0, y1 = S - 0.08 * k, H * 0.56
    t = both([(0, y0), (16, y0 - 0.01), (36, y0 - 0.06 * H)])
    o = both([(0, y1), (12, y1 + 0.05 * H), (37, y0 - 0.065 * H)])
    m.shell(t, o, off=0.035, bulge=0.035)
    m.line(t, o, 0.48, off=0.035, bulge=0.035)
    bz = max(b.radius(0, H * 0.68, b.zc(H * 0.68)) + b.zc(H * 0.68), 0.1) + 0.05
    y = H * 0.70
    for s in SIDES:
        def wing(dy, reach, rise, w, line):
            m.blade([(s * 0.06 * k, y + dy, bz), (s * reach * 0.55 * k, y + dy + rise * 0.35 * k, bz + 0.09 * k),
                     (s * reach * k, y + dy + rise * k, bz + 0.26 * k)], [w * 0.7 * k, w * k, 0.002], up=(0, 0.45, 1), line=line)
        if top:
            wing(0.07 * k, 0.70, 0.27, 0.085, 0.92)
            wing(-0.04 * k, 0.62, 0.05, 0.062, 0.85)
            wing(-0.14 * k, 0.46, -0.13, 0.048, 0.8)
        else:
            wing(0.02 * k, 0.43, 0.08, 0.068, 0.55)


# ============ B: HALO (thin aether-tech: crescents and floating light) ============
def b_core(m, b, top):
    S, k, x, z = b.S, b.k, b.sx, b.sz
    for s in SIDES:
        # a slim crescent arching over the shoulder, front to back
        def arch(lift, out, half, wid, line=True):
            pts = []
            for i in range(9):
                a = math.radians(-half + 2 * half * i / 8)
                pts.append((s * (x + out * k), S - 0.09 * k + math.cos(a) * (0.13 + lift) * k, z + math.sin(a) * (0.17 + lift) * k))
            m.blade(pts, [0.002, wid * 0.6 * k, wid * k, wid * 0.6 * k, 0.002], up=(s * 0.45, 1, 0), t=0.012, line=0.93 if line else 0)
        arch(0.01, 0.02, 105, 0.105)
        if top:
            arch(0.085, 0.085, 85, 0.062)
            arch(0.15, 0.15, 58, 0.04)
            m.blade([(s * (x + 0.12 * k), S + 0.02, z + 0.1 * k), (s * (x + 0.22 * k), S + 0.08 * k, z + 0.22 * k),
                     (s * (x + 0.27 * k), S + 0.2 * k, z + 0.3 * k)], [0.012 * k, 0.026 * k, 0.002], slot="glow", edge=False)
    t = [(-178, S - 0.10), (-100, S + 0.015), (0, S + 0.03), (100, S + 0.015), (178, S - 0.10)]
    o = [(-178, S - 0.135), (-100, S - 0.025), (0, S - 0.015), (100, S - 0.025), (178, S - 0.135)]
    m.shell(t, o, off=0.018, slot="metal")
    m.line(t, o, 0.5, off=0.018, r=0.007)
    if top:
        H = b.H
        for s in SIDES:
            t = [(s * 20, H * 0.61), (s * 90, H * 0.63), (s * 160, H * 0.60)]
            o = [(s * 20, H * 0.585), (s * 90, H * 0.595), (s * 160, H * 0.575)]
            m.shell(t, o, off=0.018)
            m.line(t, o, 0.5, off=0.018, r=0.006)


def b_board(m, b, top):
    S, k, H = b.S, b.k, b.H
    y = H * 0.66
    zc = b.zc(y)
    bz = b.radius(0, y, zc) + zc
    t = both([(0, y + 0.10 * k), (14, y + 0.07 * k), (26, y)])
    o = both([(0, y - 0.13 * k), (10, y - 0.06 * k), (27, y - 0.01)])
    m.shell(t, o, off=0.03, bulge=0.025)
    m.line(t, o, 0.5, off=0.03, bulge=0.025, u0=0.3, u1=0.7, r=0.022)

    def ring(R, a0, a1, wid, dz, line=True):
        for s in SIDES:
            pts = []
            for i in range(11):
                a = math.radians(a0 + (a1 - a0) * i / 10)   # 0 = straight down, 90 = sideways
                pts.append((s * math.sin(a) * R * k, y + 0.08 * k - math.cos(a) * R * k * 0.78, bz + dz * k + abs(math.sin(a)) * 0.04))
            m.blade(pts, [0.004, wid * k, wid * 0.9 * k, 0.002], up=(0, 0.25, 1), t=0.012, line=0.9 if line else 0)
    if top:
        ring(0.46, 22, 128, 0.085, 0.17)
        ring(0.63, 55, 132, 0.045, 0.21)
        for s in SIDES:
            for i, (a, L) in enumerate(((132, 0.30), (105, 0.24), (78, 0.17))):
                ar = math.radians(a)
                p = Vector((s * math.sin(ar) * 0.66 * k, y + 0.08 * k - math.cos(ar) * 0.66 * k * 0.78, bz + 0.25 * k))
                d = Vector((s * math.sin(ar), -math.cos(ar) * 0.8, 0.15)).normalized()
                m.blade([p, p + d * L * 0.5 * k, p + d * L * k], [0.014 * k, 0.036 * k, 0.002], up=(0, 0.25, 1), slot="glow", edge=False)
    else:
        ring(0.40, 30, 114, 0.078, 0.14)


# ============ C: CARAPACE (smooth overlapping plates that hug the body) ============
def c_core(m, b, top):
    S, k, x, z = b.S, b.k, b.sx, b.sz
    for s in SIDES:
        n = 4 if top else 2
        for i in range(n - 1, -1, -1):
            dx, dy = (0.045 * i) * k, -0.075 * i * k
            r = (0.14 - 0.012 * i) * k
            lame = [(z - 0.115 * k, x + dx - 0.015 * k, S - 0.065 * k + dy, r * 0.45, -30 + 20 * i, 95),
                    (z - 0.04 * k, x + dx - 0.015 * k, S - 0.06 * k + dy, r, -48 + 38 * i, 108),
                    (z + 0.07 * k, x + dx - 0.01 * k, S - 0.055 * k + dy, r * 1.02, -48 + 38 * i, 112),
                    (z + 0.17 * k, x + dx, S - 0.04 * k + dy, r * 0.5, -25 + 25 * i, 100)]
            m.dome(s, lame, slot="metal")
            if i == 0:
                m.dome_line(s, lame, 0.38, r=0.007)
        if top:
            m.blade([(s * (x + 0.02 * k), S + 0.07 * k, z + 0.02), (s * (x + 0.10 * k), S + 0.14 * k, z + 0.13 * k),
                     (s * (x + 0.13 * k), S + 0.24 * k, z + 0.27 * k)], [0.04 * k, 0.04 * k, 0.002], up=(s, 0.7, 0), line=0.8)
    t = [(-180, S - 0.07), (-110, S + 0.03), (0, S + 0.06), (110, S + 0.03), (180, S - 0.07)]
    o = [(-180, S - 0.15), (-110, S - 0.05), (0, S - 0.03), (110, S - 0.05), (180, S - 0.15)]
    m.shell(t, o, off=0.022, bulge=0.018)
    if top:
        m.line(t, o, 0.55, off=0.022, bulge=0.018, r=0.006, u0=0.2, u1=0.8)
        H = b.H
        for j, dy in enumerate((0.0, -0.065)):
            for s in SIDES:
                t = [(s * 70, H * (0.66 + dy)), (s * 120, H * (0.645 + dy)), (s * 168, H * (0.62 + dy))]
                o = [(s * 70, H * (0.595 + dy)), (s * 120, H * (0.59 + dy)), (s * 168, H * (0.605 + dy))]
                m.shell(t, o, off=0.022 - 0.006 * j, bulge=0.012)


def c_board(m, b, top):
    S, k, H = b.S, b.k, b.H
    n = 6 if top else 3
    y = S - 0.075 * k
    for i in range(n):
        h = H * 0.085
        yy = y - i * H * 0.062
        a = 58 - i * 5
        t = both([(0, yy), (a * 0.5, yy - h * 0.1), (a, yy - h * 0.55)])
        o = both([(0, yy - h), (a * 0.5, yy - h * 0.85), (a + 3, yy - h * 0.6)])
        off = 0.052 - i * 0.004
        m.shell(t, o, off=off, bulge=0.022, slot="metal")
        if i < (n if top else 1):
            m.line(t, o, 0.55, off=off, bulge=0.022, r=0.006, u0=0.36, u1=0.64)
    if top:
        zc = b.zc(H * 0.7)
        bz = b.radius(0, H * 0.7, zc) + zc
        for s in SIDES:
            for i, (dy, reach, rise, w) in enumerate(((0.05, 0.56, 0.20, 0.095), (-0.07, 0.52, -0.02, 0.080), (-0.18, 0.40, -0.20, 0.062))):
                y0 = H * 0.70 + dy * k
                m.blade([(s * 0.10 * k, y0, bz - 0.01), (s * reach * 0.6 * k, y0 + (rise * 0.4 + 0.05) * k, bz + 0.07 * k),
                         (s * reach * k, y0 + rise * k, bz + 0.18 * k)], [w * 0.8 * k, w * k, 0.002], up=(0, 0.45, 1), line=0.75 if i == 0 else 0)


DESIGNS = {"a": (a_core, a_board), "b": (b_core, b_board), "c": (c_core, c_board)}
