"""Gloves and shoes: sculpted from distance fields and stacked outlines."""
import math
from skimage.measure import marching_cubes
from kit import *


# --- gloves --------------------------------------------------------------
# The back of a right hand, fingers up. x right, z up, the camera at -y.
FINGERS = [  # knuckle x, z, lean (degrees), length, radius
    (-0.47, 0.16, 11, 0.86, 0.165),
    (-0.155, 0.25, 3, 0.99, 0.172),
    (0.16, 0.20, -5, 0.90, 0.165),
    (0.45, 0.05, -14, 0.70, 0.145)]


def _cap(P, a, b, ra, rb):
    a, b = np.array(a, np.float32), np.array(b, np.float32)
    d = b - a
    t = np.clip(((P - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(P - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def _finger(i):
    x, z, lean, L, r = FINGERS[i]
    s, c = -math.sin(math.radians(lean)), math.cos(math.radians(lean))
    pts, p, bend = [(x, -0.05, z)], [x, -0.05, z], 4
    for part in (0.44, 0.31, 0.25):
        q = L * part
        b = math.radians(bend)
        p = [p[0] + s * q * math.cos(b), p[1] + q * math.sin(b), p[2] + c * q * math.cos(b)]
        pts.append(tuple(p))
        bend += 13
    return pts, r


def _hand(m, fat=0.0, step=0.022):
    X = np.arange(-1.45, 1.0, step, np.float32)
    Y = np.arange(-0.6, 0.75, step, np.float32)
    Z = np.arange(-1.4, 1.6, step, np.float32)
    P = np.stack(np.meshgrid(X, Y, Z, indexing="ij"), -1)
    d = None
    for i, (x, z, *_r) in enumerate(FINGERS):
        wx = (-0.27, -0.09, 0.10, 0.27)[i]
        e = _cap(P, (wx, 0.02, -1.1), (x, 0.0, z - 0.02), 0.225, 0.215)
        d = e if d is None else _smin(d, e, 0.16)
    # Heel of the thumb, then the thumb.
    th = _smin(_cap(P, (-0.20, 0.10, -0.85), (-0.66, 0.06, -0.38), 0.23, 0.215), _cap(P, (-0.66, 0.06, -0.38), (-0.90, 0.02, -0.03), 0.205, 0.18), 0.06)
    th = _smin(th, _cap(P, (-0.90, 0.02, -0.03), (-0.98, 0.07, 0.25), 0.178, 0.15), 0.04)
    d = _smin(d, th, 0.17)
    for i in range(4):
        pts, r = _finger(i)
        f = None
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            e = _cap(P, a, b, r * (1.03 - 0.06 * k), r * (0.99 - 0.07 * k))
            f = e if f is None else _smin(f, e, 0.03)
        d = _smin(d, f, 0.07)
    V, F, _, _ = marching_cubes(d - fat, 0, spacing=(step,) * 3)
    V += (X[0], Y[0], Z[0])
    o = mesh(V, F[:, ::-1], m)
    md = o.modifiers.new("s", "SMOOTH")
    md.iterations, md.factor = 6, 0.5
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="s")
    return o, Surface(o)


def _cuff(prof, m, r=0.04, ribs=0, x=0.0):
    w = (lambda a, q, z: q + 0.018 * abs(math.cos(ribs * a)) if q > 0.4 else q) if ribs else None
    o = lathe(prof, m, seg=360 if ribs else 128, r=r, wob=w)
    o.scale = (1, 0.74, 1)
    o.location = (x, 0.03, 0)
    return o


def _gscene(**k):
    studio(scale=3.15, aim=(-0.13, 0, -0.01), elev=6, turn=-16, **k)


def _knuckle(i, z=0.0):
    return FINGERS[i][0], FINGERS[i][1] + z


def grip_1(**k):
    _gscene(**k)
    skin = mat("#E8A27C", 0.45, sss=0.25, bump=("noise", 22, 0.08))
    o, s = _hand(skin, -0.012)
    nail = mat("#F7C3AE", 0.15, coat=0.7)
    for i in range(4):
        pts, r = _finger(i)
        a, b = Vector(pts[2]), Vector(pts[3])
        d = (b - a).normalized()
        lean = math.radians(-FINGERS[i][2])
        h = s.front(b.x - d.x * 0.01, b.z - 0.01, -0.03)
        if h:
            ball(h, r * 0.62, nail, (0.95, 0.30, 1.28), (-math.radians(38), lean, 0))
    crease = mat("#C07450", 0.6, sss=0.1)
    for i in range(4):
        pts, r = _finger(i)
        for j, n in ((1, 2), (2, 1)):
            for q in range(n):
                c = pts[j]
                s.seam([(c[0] - r * 0.5, c[2] - 0.03 + q * 0.055), (c[0], c[2] - 0.012 + q * 0.055), (c[0] + r * 0.5, c[2] - 0.03 + q * 0.055)], 0.007, crease, -0.002)
    # A rolled denim sleeve.
    den = mat("#3F6FB5", 0.85, bump=("noise", 70, 0.6))
    _cuff([(0.42, -0.86), (0.60, -0.86), (0.63, -0.90), (0.66, -1.42), (0.3, -1.42)], den)
    st = mat("#E9C98F", 0.7)
    for z in (-0.93, -1.34):
        for i in range(36):
            a = 2 * math.pi * i / 36
            q = 0.645 if z > -1 else 0.668
            tube([((q) * math.cos(a + e), 0.03 + 0.74 * q * math.sin(a + e), z) for e in (-0.05, 0, 0.05)], 0.010, st)
    ball((-0.30, -0.405, -1.13), 0.075, mat("#F2EFE6", 0.2, coat=1), (1, 0.4, 1))


def grip_2(**k):
    _gscene(**k)
    o, s = _hand(mat("#E6E9F6", 0.95, sheen=0.6, bump=("noise", 55, 0.5)), 0.012)
    line = mat("#A4ABC9", 0.9)
    for i in range(3):
        x = (_knuckle(i)[0] + _knuckle(i + 1)[0]) / 2
        s.seam([(x * 0.95, 0.02), (x * 0.72, -0.52)], 0.020, line, 0.004)
    red = mat("#E5303F", 0.9, sheen=0.5)
    _cuff([(0.42, -0.80), (0.58, -0.80), (0.60, -0.84), (0.57, -1.08), (0.62, -1.38), (0.58, -1.42), (0.3, -1.42)], red, 0.05, ribs=26)
    w = mat("#FFFFFF", 0.9)
    for z in (-1.14, -1.24):
        t = torus(0.615, 0.022, w, (0, 0.03, z))
        t.scale = (1, 0.74, 1)


def _pads(s, m, size=0.115):
    for i in range(4):
        x, z = _knuckle(i, 0.02)
        h = s.front(x, z, -0.015)
        ball(h, size * (1 if i < 3 else 0.88), m, (1.15, 0.5, 1.0))


def grip_3(**k):
    _gscene(**k)
    o, s = _hand(mat("#9A5426", 0.36, coat=0.25, bump=("leather", 26, 0.25)), 0.014)
    dark = mat("#4A2410", 0.45, coat=0.3)
    th = mat("#F3C98E", 0.7)
    for i in range(3):
        x = (_knuckle(i)[0] + _knuckle(i + 1)[0]) / 2
        s.seam([(x * 0.97, 0.0), (x * 0.72, -0.50)], 0.022, dark, 0.004)
        for e in (-0.05, 0.05):
            s.seam([(x * 0.97 + e, -0.02), (x * 0.72 + e, -0.48)], 0.010, th, 0.006, (0.055, 0.035))
    for i in range(4):
        x, z = _knuckle(i, 0.03)
        q = 0.075 if i < 3 else 0.062
        s.badge(circle(q + 0.028, 40, (x, z)), dark, 0.002, 0.012)
        s.badge(circle(q - 0.01, 40, (x, z)), mat("#1B0D08", 0.8), 0.010, 0.006)
    _cuff([(0.42, -0.84), (0.58, -0.84), (0.60, -0.88), (0.66, -1.42), (0.3, -1.42)], mat("#9A5426", 0.36, coat=0.25, bump=("leather", 26, 0.25)))
    _cuff([(0.5, -0.94), (0.635, -0.94), (0.66, -1.20), (0.5, -1.20)], dark, 0.03)
    ball((0.22, -0.46, -1.07), 0.088, mat("#E8A62E", 0.2, 1.0), (1, 0.5, 1))
    t = torus(0.615, 0.022, dark, (0, 0.03, -0.86)); t.scale = (1, 0.74, 1)


def grip_4(**k):
    _gscene(**k)
    o, s = _hand(mat("#1F55F0", 0.42, coat=0.35, bump=("leather", 40, 0.12)), 0.018)
    gold = mat("#FFC23A", 0.24, 1.0)
    navy = mat("#0E1F66", 0.5)
    _pads(s, mat("#F2F5FF", 0.3, coat=0.8), 0.125)
    for i in range(4):
        pts, r = _finger(i)
        a, b = pts[1], pts[2]
        q = r * 0.62
        c = ((a[0] + b[0]) / 2, (a[2] + b[2]) / 2)
        s.badge([(c[0] + x * q, c[1] + z * 0.15) for x, z in ((-1, -1), (0, -0.6), (1, -1), (1, 0.7), (0, 1.1), (-1, 0.7))], navy, 0.004, 0.022)
    ch = [(-0.42, -0.16), (0, -0.44), (0.40, -0.16), (0.40, -0.33), (0, -0.62), (-0.40, -0.33)]
    s.badge([(x - 0.01, z + 0.02) for x, z in ch], gold, 0.006, 0.035)
    s.badge([(x * 0.62 - 0.005, z * 0.62 - 0.38) for x, z in ch], mat("#FFFFFF", 0.3, coat=1), 0.006, 0.03)
    _cuff([(0.42, -0.84), (0.57, -0.84), (0.60, -0.88), (0.65, -1.42), (0.3, -1.42)], navy)
    _cuff([(0.5, -0.95), (0.64, -0.95), (0.67, -1.27), (0.5, -1.27)], gold, 0.03)
    slab([(-0.15, -0.10), (0.15, -0.10), (0.15, 0.10), (-0.15, 0.10)], 0.03, mat("#FFFFFF", 0.3, coat=1), 0.02, (0.16, -0.482, -1.11), (math.radians(84), 0, math.radians(8)))


def grip_5(**k):
    _gscene(**k)
    o, s = _hand(mat("#2C1268", 0.26, 0.35, coat=0.9), 0.014)
    hot = mat(PINK, glow=1.35)
    moon = mat("#FFD45C", glow=1.25)
    c, R = (0.0, -0.30), 0.27
    a = [(c[0] + R * math.cos(t), c[1] + R * math.sin(t)) for t in np.linspace(math.radians(50), math.radians(310), 40)]
    x1, z1 = a[-1]
    x0, z0 = a[0]
    c2, r2 = (c[0] + 0.115, c[1]), math.hypot(x0 - c[0] - 0.115, z0 - c[1])
    b0 = math.atan2(z1 - c2[1], x1 - c2[0]) % (2 * math.pi)
    b1 = math.atan2(z0 - c2[1], x0 - c2[0]) % (2 * math.pi)
    b = [(c2[0] + r2 * math.cos(t), c2[1] + r2 * math.sin(t)) for t in np.linspace(b0, b1, 30)][1:-1]
    s.badge(a + b, moon, 0.004, 0.025)
    for x, z, q in ((0.17, -0.22, 0.10), (0.30, -0.42, 0.062), (-0.36, -0.05, 0.05)):
        s.badge([(x + u, z + w) for u, w in star(q, q * 0.36, 4)], mat("#FFFFFF", glow=1.1), 0.004, 0.02, 0.012)
    for i in range(4):
        pts, r = _finger(i)
        p = [(q[0], q[2]) for q in pts]
        s.seam([(p[0][0], p[0][1] + 0.06), p[1], p[2], ((p[2][0] + p[3][0]) / 2, (p[2][1] + p[3][1]) / 2)], 0.014, hot, 0.004)
    _cuff([(0.42, -0.84), (0.56, -0.84), (0.60, -0.90), (0.64, -1.10), (0.78, -1.40), (0.74, -1.43), (0.3, -1.3)], mat("#2C1268", 0.26, 0.35, coat=0.9))
    for z, q in ((-0.88, 0.60), (-1.405, 0.775)):
        t = torus(q, 0.032, hot, (0, 0.03, z)); t.scale = (1, 0.74, 1)
    t = torus(0.635, 0.03, mat("#FFC23A", 0.18, 1.0), (0, 0.03, -1.08)); t.scale = (1, 0.74, 1)


# --- shoes ---------------------------------------------------------------
class Shoe:
    """A shoe's upper as outlines stacked from the sole to the collar.
    P(a, t): a = angle round the foot (0 = toe), t = 0 at the sole to 1."""
    T = [0, 0.12, 0.25, 0.37, 0.5, 0.65, 0.82, 1]
    FRONT = [1.36, 1.39, 1.33, 1.13, 0.80, 0.44, 0.13, -0.10]
    BACK = [-1.20, -1.24, -1.25, -1.23, -1.19, -1.15, -1.15, -1.19]
    WIDE = [0.43, 0.47, 0.475, 0.45, 0.40, 0.35, 0.315, 0.30]
    TOP = 1.06

    def __init__(self, top=None, front=None):
        from scipy.interpolate import PchipInterpolator as I
        self.f, self.b, self.w = I(self.T, front or self.FRONT), I(self.T, self.BACK), I(self.T, self.WIDE)
        self.top = top or self.TOP

    def ring(self, a, t, off=0.0):
        t = min(max(t, 0), 1)
        f, b, w = float(self.f(t)), float(self.b(t)), float(self.w(t))
        def q(a):
            c, s = math.cos(a), math.sin(a)
            u = math.copysign(abs(c) ** 0.86, c)
            x = (f + b) / 2 + (f - b) / 2 * u
            waist = 1 - 0.14 * math.exp(-((x + 0.25) / 0.42) ** 2) * (1 - t) - 0.10 * (x < -0.25) * min(1, (-0.25 - x) / 0.5)
            return np.array([x, -w * waist * math.copysign(abs(s) ** 0.9, s)])
        p = q(a)
        if off:
            d = q(a + 0.02) - q(a - 0.02)
            n = np.array([-d[1], d[0]])
            n /= np.linalg.norm(n) + 1e-9
            if n @ (p - np.array([np.clip(p[0], b + w, max(f - w, b + w)), 0])) < 0:
                n = -n
            p = p + n * off
        return p

    def P(self, a, t, off=0.0):
        """A point on the upper, pushed out by off along the surface normal."""
        z = lambda a, t, p: t * self.top + 0.10 * max(0, t - 0.6) / 0.4 * (1 if p[0] < -0.7 else 0.5 + 0.5 * math.cos(min(1, (p[0] + 0.7) / 0.5) * math.pi)) + 0.05 * max(0, p[0] - 0.6) ** 2
        g = lambda a, t: (lambda p: np.array([p[0], p[1], z(a, t, p)]))(self.ring(a, t))
        p = g(a, t)
        if off:
            t0, t1 = max(t - 0.02, 0), min(t + 0.02, 1)
            n = np.cross(g(a + 0.02, t) - g(a - 0.02, t), g(a, t1) - g(a, t0))
            n /= np.linalg.norm(n) + 1e-9
            if n @ (p - np.array([np.clip(p[0], -0.9, 0.9), 0, 0.2])) < 0:
                n = -n
            p = p + n * off
        return p

    def upper(self, m, lining):
        N, M = 160, 40
        V = [self.P(2 * math.pi * i / N, j / M) for j in range(M + 1) for i in range(N)]
        o = mesh(V, _grid(N, M), m)
        V = [self.P(2 * math.pi * i / N, 1 - 0.6 * j / 12, -0.05 if j else 0) for j in range(13) for i in range(N)]
        mesh(V, _grid(N, 12), lining)
        tube([self.P(2 * math.pi * i / 60, 0.995, -0.02) for i in range(60)], 0.045, lining, closed=True)
        return o

    def patch(self, a0, a1, t0, t1, m, lift=0.006, thick=0.03, N=60, M=24):
        """A panel sewn on: bounds may be numbers or functions of t (0..1)."""
        g = lambda v, s: v(s) if callable(v) else v
        V = []
        for j in range(M + 1):
            t = t0 + (t1 - t0) * j / M
            for i in range(N + 1):
                V.append(self.P(g(a0, t) + (g(a1, t) - g(a0, t)) * i / N, t, lift))
        F = [(j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i) for j in range(M) for i in range(N)]
        o = mesh(V, F, m)
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(f.normal.dot(f.calc_center_median() - Vector((min(max(f.calc_center_median().x, -0.9), 0.9), 0, 0.3))) for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(o.data); bm.free()
        md = o.modifiers.new("s", "SOLIDIFY"); md.thickness, md.offset = thick, 1
        b = o.modifiers.new("b", "BEVEL"); b.width, b.segments, b.limit_method, b.angle_limit = thick * 0.4, 3, "ANGLE", 0.9
        return o

    def line(self, pts, r, m, lift=0.03, dash=None):
        """Stitching along (angle, t) points."""
        q = [self.P(a, t, lift) for a, t in pts]
        if not dash:
            return tube(q, r, m)
        L = np.r_[0, np.cumsum([np.linalg.norm(b - a) for a, b in zip(q, q[1:])])]
        at = lambda d: [np.interp(d, L, [p[k] for p in q]) for k in range(3)]
        for d in np.arange(0, L[-1] - dash[0], sum(dash)):
            tube([at(d), at(d + dash[0] / 2), at(d + dash[0])], r, m)

    def sole(self, layers):
        """layers: (z low, z high, overhang, material, bulge)."""
        N = 180
        for z0, z1, off, m, bulge in layers:
            V, M = [], 10
            for j in range(M + 1):
                u = j / M
                o = off + bulge * math.sin(math.pi * u) - 0.02 * (2 * u - 1) ** 6
                for i in range(N):
                    p = self.ring(2 * math.pi * i / N, 0.08, o)
                    V.append((p[0], p[1], z0 + (z1 - z0) * u + self.spring(p[0])))
            n = len(V)
            V += [(0, 0, z0), (0, 0, z1)]
            F = _grid(N, M) + [(i, (i + 1) % N, n) for i in range(N)] + [(M * N + i, M * N + (i + 1) % N, n + 1) for i in range(N)]
            mesh(V, F, m, angle=45)

    @staticmethod
    def spring(x):
        return 0.10 * max(0, x - 0.6) ** 2

    def tongue(self, m, label=None):
        out = []
        a = self.P(0, 0.90)
        prof = [(a[0] + 0.02, a[2] - 0.05), (a[0] - 0.06, a[2] + 0.12), (a[0] - 0.09, a[2] + 0.30)]
        V, F, N, M = [], [], 16, 12
        for j in range(M + 1):
            u = j / M
            x = (1 - u) ** 2 * prof[0][0] + 2 * u * (1 - u) * prof[1][0] + u * u * prof[2][0]
            z = (1 - u) ** 2 * prof[0][1] + 2 * u * (1 - u) * prof[1][1] + u * u * prof[2][1]
            for i in range(N + 1):
                v = 2 * i / N - 1
                w = 0.25 * (1 - 0.25 * max(0, u - 0.75) / 0.25 * abs(v))
                V.append((x - 0.10 * v * v, v * w, z - 0.05 * max(0, u - 0.7) / 0.3 * v ** 4))
        F = [(j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i) for j in range(M) for i in range(N)]
        o = mesh(V, F, m)
        md = o.modifiers.new("s", "SOLIDIFY"); md.thickness, md.offset = 0.09, 0
        b = o.modifiers.new("b", "BEVEL"); b.width, b.segments, b.limit_method, b.angle_limit = 0.035, 4, "ANGLE", 0.9

    def laces(self, m, eyes, ts=(0.47, 0.57, 0.67, 0.77, 0.87), r=0.036, ang=None, bow=True):
        ang = ang or (lambda t: 0.62 + 0.25 * (t - 0.47))
        for t in ts:
            for s in (-1, 1):
                p = self.P(s * ang(t), t, 0.045)
                q = self.P(s * ang(t), t, 0.3) - p
                e = torus(0.042, 0.015, eyes, tuple(p))
                e.rotation_euler = Vector(q).to_track_quat("Z", "Y").to_euler()
        for k, t in enumerate(ts):
            pairs = [(t, t)] if k == 0 else []
            if k + 1 < len(ts):
                pairs += [(t, ts[k + 1]), (ts[k + 1], t)]
            for n, (t0, t1) in enumerate(pairs):
                pts = []
                for v in np.linspace(-1, 1, 13):
                    tt = t0 + (t1 - t0) * (v + 1) / 2
                    pts.append(self.P(v * ang(tt), tt, 0.05 + 0.035 * (1 - v * v) + 0.03 * (n % 2) * (1 - abs(v))))
                tube(pts, r, m)
        if bow:
            c = self.P(0, ts[-1], 0.13)
            ball(c, 0.07, m)
            for s in (-1, 1):
                L = [(0, 0, 0), (0.10, 0.16, 0.14), (0.20, 0.36, 0.10), (0.24, 0.42, -0.04), (0.20, 0.30, -0.09), (0.08, 0.12, -0.03), (0, 0, 0)]
                tube([(c[0] + x, c[1] + s * y, c[2] + z) for x, y, z in L], r * 0.9, m)
                tube([(c[0] + x, c[1] + s * y, c[2] + z) for x, y, z in [(0, 0, 0), (0.14, 0.10, 0.02), (0.26, 0.20, -0.12), (0.32, 0.26, -0.27)]], r * 0.9, m)


def _grid(N, M):
    return [(j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i) for j in range(M) for i in range(N)]


def _sscene(**k):
    studio(scale=2.85, aim=(0.05, 0, 0.44), elev=17, turn=27, **k)


def shoes_1(**k):
    _sscene(**k)
    sh = Shoe(top=0.98)
    br = mat("#7A4526", 0.38, coat=0.35, bump=("leather", 22, 0.15))
    dk = mat("#55301A", 0.36, coat=0.4, bump=("leather", 22, 0.15))
    th = mat("#D9A56B", 0.8)
    sh.upper(br, mat("#3A2A26", 0.9))
    sh.patch(-1.12, 1.12, 0.0, 0.40, dk, thick=0.025)
    sh.patch(math.pi - 0.75, math.pi + 0.75, 0, 0.62, dk, thick=0.025)
    for s in (-1, 1):
        sh.patch(s * 0.30, lambda t, s=s: s * (1.75 - 0.5 * (t - 0.44)), 0.44, 0.97, dk, thick=0.03)
        sh.line([(s * (1.68 - 0.5 * (t - 0.44)), t) for t in np.linspace(0.46, 0.95, 14)], 0.009, th, 0.045, (0.05, 0.03))
    sh.line([(a, 0.375) for a in np.linspace(-1.1, 1.1, 50)], 0.009, th, 0.038, (0.05, 0.03))
    sh.line([(a, 0.345) for a in np.linspace(-1.1, 1.1, 50)], 0.009, th, 0.038, (0.05, 0.03))
    sh.tongue(br)
    sh.laces(mat("#2A1A16", 0.8), mat("#B98A4A", 0.3, 1.0), (0.55, 0.67, 0.79, 0.90), 0.026)
    sole = mat("#231820", 0.6)
    sh.sole([(-0.08, 0.05, 0.07, mat("#8A5B34", 0.6), 0), (-0.17, -0.08, 0.06, sole, 0)])
    # Stacked heel.
    N, V = 90, []
    for z in (-0.34, -0.16):
        for i in range(N):
            p = sh.ring(math.pi / 2 + math.pi * i / (N - 1), 0.08, 0.05)
            V.append((min(p[0], -0.52), p[1], z))
    mesh(V, [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)] + [tuple(range(N)), tuple(range(N, 2 * N))], sole, angle=40)


def shoes_2(**k):
    _sscene(**k)
    sh = Shoe(top=1.10)
    red = mat("#DE2B38", 0.9, sheen=0.3, bump=("noise", 60, 0.5))
    w = mat("#F4F1EA", 0.4, coat=0.3)
    th = mat("#FFE9D8", 0.8)
    sh.upper(red, mat("#F2E8DC", 0.9))
    sh.patch(-1.02, 1.02, 0.0, 0.385, w, thick=0.045)
    sh.patch(math.pi - 0.28, math.pi + 0.28, 0, 0.95, w, thick=0.02)
    for s in (-1, 1):
        sh.patch(s * 0.34, s * 0.98, 0.46, 0.985, red, thick=0.03)
        sh.line([(s * 0.92, t) for t in np.linspace(0.47, 0.96, 20)], 0.009, th, 0.045, (0.05, 0.03))
        sh.line([(s * a, 0.93) for a in np.linspace(1.05, 2.8, 30)], 0.009, th, 0.012, (0.05, 0.03))
    sh.tongue(red)
    sh.laces(mat("#FFFFFF", 0.85), mat("#DDE3F2", 0.2, 1.0))
    o = sh.upper(red, red)
    s = Surface(o)
    s.badge(circle(0.235, 60, (-0.52, 0.56)), mat("#FFFFFF", 0.5), 0.004, 0.03)
    s.badge([(-0.52 + x, 0.555 + z) for x, z in heart(0.15, 60)], mat("#2456E6", 0.45), 0.034, 0.02, 0.015)
    sh.sole([(-0.20, 0.13, 0.085, w, 0.01), (-0.26, -0.20, 0.08, mat("#8C5A3A", 0.7), 0)])
    sh.sole([(0.02, 0.065, 0.102, mat("#DE2B38", 0.5), 0.0), (-0.12, -0.09, 0.100, mat("#2456E6", 0.5), 0)])


def shoes_3(**k):
    _sscene(**k)
    sh = Shoe()
    w = mat("#EDF0FA", 0.34, coat=0.5)
    b = mat("#1F55F0", 0.34, coat=0.6)
    gold = mat("#FFC23A", 0.25, 1.0)
    o = sh.upper(w, mat("#1F55F0", 0.9))
    s = Surface(o)
    sh.patch(-1.15, 1.15, 0.0, 0.27, b, thick=0.035)
    sh.patch(math.pi - 0.72, math.pi + 0.72, 0, 0.55, b, thick=0.04)
    sh.patch(math.pi - 0.45, math.pi + 0.45, 0.74, 0.99, b, thick=0.04)
    for q in (-1, 1):
        sh.patch(q * 0.34, lambda t, q=q: q * (1.05 + 0.35 * (t - 0.44)), 0.44, 0.985, b, thick=0.035)
    for x in (-0.52, -0.24):  # Two chevrons, the same mark as on the Pro glove.
        s.badge([(x - 0.15, 0.68), (x + 0.02, 0.68), (x + 0.17, 0.48), (x + 0.02, 0.28), (x - 0.15, 0.28), (x, 0.48)], gold, 0.005, 0.03, 0.015)
    for i in range(3):
        for j in (-1, 0, 1):
            p = sh.P(j * (0.20 - 0.03 * i), 0.305 + 0.045 * i, -0.004)
            ball(p, 0.022, mat("#1B2A66", 0.8))
    sh.tongue(w)
    sh.laces(mat("#FFFFFF", 0.85), gold)
    sh.sole([(-0.20, 0.10, 0.09, mat("#FFFFFF", 0.35, coat=0.3), 0.02), (-0.28, -0.20, 0.085, b, 0)])
    sh.sole([(-0.06, -0.01, 0.118, gold, 0)])


def shoes_4(**k):
    _sscene(**k)
    sh = Shoe(top=1.12)
    c = mat("#12A6E8", 0.3, 0.25, coat=0.9)
    p = mat("#FF2F80", 0.25, 0.2, coat=0.9)
    w = mat("#F5F8FF", 0.3, coat=0.7)
    hot, ice = mat(PINK, glow=1.35), mat(CYAN, glow=1.35)
    o = sh.upper(c, mat("#2A1560", 0.9))
    sh.patch(-1.05, 1.05, 0.0, 0.30, w, thick=0.04)
    sh.patch(math.pi - 0.72, math.pi + 0.72, 0, 0.60, p, thick=0.045)
    for q in (-1, 1):
        sh.patch(q * 0.34, lambda t, q=q: q * (1.0 + 0.35 * (t - 0.44)), 0.44, 0.985, w, thick=0.035)
    sh.tongue(p)
    sh.laces(mat("#FFFFFF", 0.8), mat("#FFC23A", 0.2, 1.0))
    # Wing: three rows of feathers fanning back off the ankle.
    f = mat("#FFFFFF", 0.3, glow=0.12, coat=0.8)
    for row, (L, n, lift) in enumerate(((1.02, 5, 0.0), (0.68, 4, 0.05), (0.38, 3, 0.10))):
        for i in range(n):
            a = math.radians(172 - i * (64 / n) - row * 3)
            l = L * (1 - 0.13 * i)
            pr = [(0, -0.055)] + [(l * u, -0.055 - 0.045 * math.sin(math.pi * u)) for u in np.linspace(0.1, 0.9, 9)] + [(l, 0.03)] + [(l * u, 0.05 + 0.04 * math.sin(math.pi * u)) for u in np.linspace(0.9, 0.1, 9)] + [(0, 0.05)]
            slab([(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in pr], 0.02, f, 0.015,
                 (-0.16 - 0.02 * i, -0.50 - lift - 0.012 * i, 0.42 + 0.055 * i), (math.radians(90), 0, math.radians(-9)))
    ball((-0.15, -0.60, 0.47), 0.10, mat("#FFC23A", 0.2, 1.0), (1, 0.6, 1))
    sh.sole([(-0.02, 0.11, 0.09, w, 0.015), (-0.32, -0.26, 0.085, mat("#2A1560", 0.5), 0), (-0.27, -0.01, 0.045, mat("#1FA8F0", 0.05, glow=0.45, coat=1), 0.03)])
    sh.sole([(-0.045, -0.015, 0.10, hot, 0)])
