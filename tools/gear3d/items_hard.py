"""Paddles and lucky charms: turned and cut shapes."""
import math
from kit import *

STEEL = "#C9D2E8"


# --- paddles -------------------------------------------------------------
def _paddle(base, knob, rim=None, top=None, skirt=None):
    """An air hockey mallet: a wide puck-shaped base and a rounded grip."""
    o = [lathe([(0, 0), (1.18, 0), (1.25, 0.08), (1.25, 0.34), (1.12, 0.46), (0.86, 0.42), (0.5, 0.40), (0, 0.40)], base, r=0.07)]
    # Grip: a waisted stem under a dome.
    o.append(lathe([(0.60, 0.40), (0.50, 0.50), (0.37, 0.72), (0.38, 0.95), (0.50, 1.10), (0.575, 1.28), (0.53, 1.50), (0.36, 1.655), (0.15, 1.71), (0, 1.715)], knob, r=0.13))
    if rim:
        o.append(torus(1.255, 0.05, rim, (0, 0, 0.21), flat=1.5))
    if top:
        o.append(torus(0.99, 0.035, top, (0, 0, 0.455)))
        o.append(torus(0.60, 0.035, top, (0, 0, 0.43)))
    if skirt:
        o.append(lathe([(1.10, -0.10), (1.20, -0.10), (1.26, -0.05), (1.26, 0.05), (1.1, 0.06)], skirt, r=0.03))
    return o


def _pscene(**k):
    studio(scale=3.0, aim=(0, 0, 0.70), elev=27, turn=0, **k)


def paddle_1(**k):
    _pscene(**k)
    p = mat("#7E8FB5", 0.5, bump=("noise", 9, 0.25))
    _paddle(p, mat("#9AAACD", 0.42, bump=("noise", 7, 0.2)), mat("#3F4A6B", 0.7), mat("#5C6A92", 0.6), mat("#3A3F58", 0.9))


def paddle_2(**k):
    _pscene(**k)
    red = mat("#E5303F", 0.22, coat=0.8)
    _paddle(red, mat("#E2C79C", 0.28, coat=0.7), None, mat("#FFD9B8", 0.4), None)
    felt = mat("#F7EBDD", 1.0, sheen=1.0, bump=("noise", 60, 1.0))
    import random
    random.seed(4)
    lathe([(1.20, -0.10), (1.33, -0.10), (1.37, 0.02), (1.37, 0.16), (1.30, 0.22), (1.2, 0.22)], felt, seg=360, r=0.05, wob=lambda a, r, z: r + (random.random() - 0.5) * 0.02 if r > 1.25 else r)
    th = mat("#C22435", 0.7)
    for i in range(44):
        a = 2 * math.pi * i / 44
        tube([(1.385 * math.cos(a + d), 1.385 * math.sin(a + d), z) for d, z in ((-0.02, 0.01), (0, 0.065), (0.02, 0.12))], 0.017, th)


def paddle_3(**k):
    _pscene(**k)
    neon = mat(CYAN, glow=1.35)
    _paddle(carbon(18), mat("#2B2F42", 0.34, 0.3, coat=1.0), None, None, mat("#14161F", 0.7))
    torus(1.262, 0.035, neon, (0, 0, 0.21))
    torus(0.64, 0.03, neon, (0, 0, 0.435))
    al = mat("#AEB8D6", 0.22, 1.0)
    torus(0.395, 0.035, al, (0, 0, 0.80))
    torus(1.0, 0.025, al, (0, 0, 0.455))
    lathe([(0, 1.70), (0.19, 1.70), (0.19, 1.735), (0, 1.735)], al, r=0.012)


def paddle_4(**k):
    _pscene(**k)
    gold = mat("#FFC23A", 0.2, 1.0)
    _paddle(mat("#1F55F0", 0.25, 0.5, coat=1.0), gold, gold, gold, mat("#10255F", 0.7))
    w = mat("#FFFFFF", 0.3, coat=0.5)
    for i in range(8):
        a = math.radians(-90 + i * 45)
        slab(star(0.13, 0.056, rot=90), 0.02, w, 0.008, (0.795 * math.cos(a), 0.795 * math.sin(a), 0.435), (0, 0, a + math.pi / 2))
    # Knurled grip band.
    for i in range(40):
        a = 2 * math.pi * i / 40
        ball((0.385 * math.cos(a), 0.385 * math.sin(a), 0.84), 0.03, gold, (1, 1, 2.6))


def paddle_5(**k):
    studio(scale=3.45, aim=(0, 0, 0.97), elev=25, **k)
    hot = mat(PINK, glow=1.35)
    gold = mat("#FFC23A", 0.16, 1.0)
    _paddle(mat("#E0257A", 0.15, 0.35, coat=1.0), mat("#7A2BE8", 0.12, 0.2, coat=1.0), None, None, mat("#3A0E4A", 0.6))
    torus(1.262, 0.045, hot, (0, 0, 0.21))
    torus(1.0, 0.03, gold, (0, 0, 0.455))
    torus(0.66, 0.035, mat(CYAN, glow=1.35), (0, 0, 0.44))
    # The crown.
    n, seg = 7, 280
    V, F = [], []
    for side, lean in ((0.0, 1), (-0.05, 1)):
        for j in range(seg):
            a = 2 * math.pi * j / seg - math.pi / 2
            t = abs(((j / seg * n) % 1) * 2 - 1)
            top = 1.64 + 0.56 * t ** 1.15
            for z in (1.42, 1.60, top):
                r = 0.56 + side + (z - 1.42) * 0.20
                V.append((r * math.cos(a), r * math.sin(a), z))
    for s in (0, 1):
        for j in range(seg):
            for q in (0, 1):
                A = s * seg * 3
                F.append((A + j * 3 + q, A + (j + 1) % seg * 3 + q, A + (j + 1) % seg * 3 + q + 1, A + j * 3 + q + 1))
    for j in range(seg):
        k2 = (j + 1) % seg
        F.append((j * 3 + 2, k2 * 3 + 2, seg * 3 + k2 * 3 + 2, seg * 3 + j * 3 + 2))
    mesh(V, F, gold, angle=40)
    torus(0.57, 0.05, gold, (0, 0, 1.43))
    torus(0.60, 0.025, gold, (0, 0, 1.60))
    gems = [mat(c, 0.05, glow=0.7, coat=1) for c in (CYAN, PINK)]
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        r = 0.56 + 0.78 * 0.20
        ball((r * math.cos(a), r * math.sin(a), 2.24), 0.075, gold)
        b = a + math.pi / n
        ball((0.60 * math.cos(a), 0.60 * math.sin(a), 1.52), 0.055, gems[0])
        ball((0.60 * math.cos(b), 0.60 * math.sin(b), 1.52), 0.045, gems[1])


# --- charms --------------------------------------------------------------
def _chain(pts, m, R=0.10, r=0.028):
    """Links from point to point, every other one turned on its side."""
    out = []
    P = [Vector(p) for p in pts]
    L = [0]
    for a, b in zip(P, P[1:]):
        L.append(L[-1] + (b - a).length)
    n = max(1, round(L[-1] / (R * 1.55)))
    for i in range(n + 1):
        d = L[-1] * i / n
        p = Vector([np.interp(d, L, [q[k] for q in P]) for k in range(3)])
        e = min(d + 0.05, L[-1])
        dirv = (Vector([np.interp(e, L, [q[k] for q in P]) for k in range(3)]) - Vector([np.interp(e - 0.06, L, [q[k] for q in P]) for k in range(3)])).normalized()
        link = [(0.62 * R * math.cos(t), R * 1.15 * math.sin(t), 0) for t in np.linspace(0, 2 * math.pi, 17)[:-1]]
        o = tube(link, r, m, closed=True)
        o.rotation_mode = "QUATERNION"
        from mathutils import Quaternion
        o.rotation_quaternion = dirv.to_track_quat("Y", "Z") @ Quaternion((0, 1, 0), math.radians(90 if i % 2 else 15))
        o.location = p
        out.append(o)
    return out


def charm_1(**k):
    """No charm: a key ring with nothing on it."""
    studio(scale=2.9, aim=(0, 0, 0), elev=6, **k)
    st = mat("#A9B2CC", 0.25, 1.0)
    a = torus(0.78, 0.055, st, (0, -0.03, 0.38), (math.radians(84), 0, math.radians(14)))
    b = torus(0.78, 0.055, st, (0, 0.07, 0.38), (math.radians(90), 0, math.radians(14)))
    c = _chain([(0, 0, -0.42), (0.03, 0, -1.02)], st, 0.155, 0.04)
    tube([(0.03 + 0.11 * math.cos(t), 0, -1.17 + 0.13 * math.sin(t)) for t in np.linspace(0.3, 2 * math.pi - 0.6, 14)], 0.03, st)


def charm_2(**k):
    studio(scale=2.9, aim=(0, 0, 0), elev=0, **k)
    steel = mat("#D6DDEF", 0.18, 1.0)
    red = mat("#E3203A", 0.2, 0.25, coat=1.0)
    n = 21
    def wob(a, r, z):
        f = min(1, max(0, (r - 0.92) / 0.3))
        return r + f * 0.065 * math.cos(n * a)
    cap = lathe([(0, 0.30), (0.80, 0.30), (0.96, 0.24), (1.10, 0.04), (1.22, -0.12), (1.19, -0.15), (1.0, -0.02), (0, 0.1)], steel, seg=420, r=0.10, wob=wob)
    face = lathe([(0, 0.335), (0.76, 0.335), (0.84, 0.30), (0.84, 0.26), (0, 0.26)], red, r=0.04)
    rim = torus(0.83, 0.03, steel, (0, 0, 0.31))
    s = slab(star(0.60, 0.265), 0.05, mat("#FFFFFF", 0.22, coat=1), 0.025, (0, 0, 0.35))
    group([cap, face, rim, s], rot=(74, 0, 16))


def charm_3(**k):
    studio(scale=3.3, aim=(0.0, 0, 0.22), elev=5, **k)
    st = mat("#D3DBF0", 0.2, 1.0)
    torus(0.42, 0.05, st, (-0.34, 0, 1.28), (math.radians(90), 0, math.radians(20)))
    _chain([(-0.17, 0, 0.86), (0.0, 0, 0.56)], st, 0.13, 0.035)
    r, w, h = 0.22, 0.86, 0.80
    box = []
    for cx, cy, s in ((w - r, h - r, 0), (-w + r, h - r, 90), (-w + r, -h + r, 180), (w - r, -h + r, 270)):
        box += [(cx + r * math.cos(math.radians(s + a)), cy + r * math.sin(math.radians(s + a))) for a in range(0, 91, 10)]
    back = slab(box, 0.12, mat("#1B0F3A", 0.12, coat=1), 0.05)
    frame = tube([(x * 0.93, y * 0.93, 0.13) for x, y in box], 0.05, mat(CYAN, glow=1.35), closed=True, smooth=False)
    ht = tube([(x, y - 0.05, 0.15) for x, y in heart(0.50)], 0.062, mat(PINK, glow=1.35), closed=True)
    ht2 = tube([(x, y - 0.05, 0.14) for x, y in heart(0.24)], 0.045, mat("#FF8FBA", glow=1.35), closed=True)
    lug = tube([(0.13 * math.cos(t), 0.86 + 0.13 * math.sin(t), 0) for t in np.linspace(0, 2 * math.pi, 20)[:-1]], 0.04, st, closed=True)
    group([back, frame, ht, ht2, lug], loc=(0.04, 0, -0.42), rot=(90, 9, 12))


def charm_4(**k):
    studio(scale=2.9, aim=(0, 0, 0), elev=0, **k)
    g, g2 = mat("#FFC02E", 0.2, 1.0), mat("#B5690A", 0.42, 1.0)
    o = [lathe([(0, 0.09), (1.0, 0.09), (1.03, 0.16), (1.17, 0.16), (1.22, 0.1), (1.22, -0.1), (1.17, -0.16), (0, -0.16)], g, seg=480, r=0.03,
               wob=lambda a, r, z: r + (0.016 * math.cos(80 * a) if r > 1.2 else 0))]
    o.append(lathe([(0, 0.095), (0.97, 0.095), (0.97, 0.085), (0, 0.085)], g2, r=0.002))
    for i in range(36):
        a = 2 * math.pi * i / 36
        o.append(ball((0.90 * math.cos(a), 0.90 * math.sin(a), 0.10), 0.034, g))
    # A crown over a mallet-and-puck emblem: the token's "heads" side.
    o.append(slab([(-0.5, 0.06), (-0.6, 0.56), (-0.29, 0.31), (0, 0.68), (0.29, 0.31), (0.6, 0.56), (0.5, 0.06)], 0.06, g, 0.035, (0, 0.03, 0.13)))
    o.append(slab([(-0.5, -0.17), (-0.5, -0.05), (0.5, -0.05), (0.5, -0.17)], 0.06, g, 0.03, (0, 0.03, 0.13)))
    for x, y in ((-0.6, 0.62), (0, 0.75), (0.6, 0.62)):
        o.append(ball((x, y, 0.14), 0.07, g))
    o.append(slab(star(0.20, 0.085), 0.05, g, 0.02, (0, -0.47, 0.13)))
    for x in (-0.42, 0.42):
        o.append(slab(star(0.13, 0.056), 0.05, g, 0.016, (x, -0.42, 0.13)))
    group(o, rot=(80, 0, 24))


def _gem(R, h, m, n=10):
    """A brilliant cut: table, crown facets, girdle and pavilion."""
    V, F = [], []
    def ring(r, z, off):
        s = len(V)
        for i in range(n):
            a = 2 * math.pi * (i + off) / n
            V.append((r * math.cos(a), r * math.sin(a), z))
        return s
    a, b, c, d = ring(0.55 * R, 0.36 * h, 0), ring(0.85 * R, 0.2 * h, 0.5), ring(R, 0.0, 0), ring(R * 0.5, -0.45 * h, 0.5)
    V.append((0, 0, -0.9 * h))
    F.append([a + i for i in range(n)])
    for i in range(n):
        j = (i + 1) % n
        F += [(a + i, b + i, a + j), (b + i, c + j, a + j), (b + i, c + i, c + j), (a + i, c + i, b + i) if False else (b + i, a + i, c + i),
              (c + i, d + i, c + j), (d + i, d + j, c + j), (d + i, len(V) - 1, d + j)]
    return mesh(V, F, m, smooth=False)


def charm_5(**k):
    studio(scale=2.9, aim=(0, 0, 0.24), elev=12, **k)
    g = mat("#FFBE2E", 0.14, 1.0)
    # Band: widens into shoulders at the top, like a championship ring.
    V, F = [], []
    N, M = 160, 24
    for i in range(N):
        a = 2 * math.pi * i / N
        up = max(0, math.sin(a)) ** 3
        w, t = 0.20 + 0.34 * up, 0.09 + 0.07 * up
        for j in range(M):
            b = 2 * math.pi * j / M
            sx, sy = np.sign(math.cos(b)) * abs(math.cos(b)) ** 0.6, np.sign(math.sin(b)) * abs(math.sin(b)) ** 0.6
            r = 0.84 + t * sx
            V.append((r * math.cos(a), w * sy, r * math.sin(a)))
    for i in range(N):
        for j in range(M):
            F.append((i * M + j, (i + 1) % N * M + j, (i + 1) % N * M + (j + 1) % M, i * M + (j + 1) % M))
    o = [mesh(V, F, g)]
    bez = lathe([(0, 0), (0.50, 0), (0.60, 0.10), (0.68, 0.26), (0.62, 0.30), (0.5, 0.26), (0, 0.2)], g, r=0.03)
    bez.location = (0, 0, 0.86)
    o.append(bez)
    dia = mat("#F4FBFF", 0.04, 0.0, glow=0.12, coat=1, ior=1.9)
    for i in range(16):
        a = 2 * math.pi * i / 16
        q = _gem(0.105, 0.12, dia, 6)
        q.location = (0.625 * math.cos(a), 0.625 * math.sin(a), 1.17)
        o.append(q)
    gm = _gem(0.54, 0.95, mat("#F2166C", 0.03, 0.3, glow=0.32, coat=1, ior=1.8))
    gm.location = (0, 0, 1.24)
    o.append(gm)
    group(o, loc=(0, 0, -0.18), rot=(20, 0, 20))
