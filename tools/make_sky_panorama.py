"""Draw the synthwave sky panorama for the title screen's open-air table,
and the palm sprite that stands around it.

    python3 tools/make_sky_panorama.py
      -> art/3d/sky_pano.png   (equirectangular 360 x 180 sky)
      -> art/3d/palm.png       (palm silhouette with a neon rim, transparent)

Drawn from scratch with PIL: night-to-magenta sky, stars, a striped sun, two
wireframe mountain ranges, a neon city skyline and a glow on the horizon.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 4096, 2048
HZ = H // 2  # the horizon sits on the equator of the panorama
ART = os.path.join(os.path.dirname(__file__), "..", "art", "3d")
rnd = random.Random(11)


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


PINK, CYAN, NIGHT = hexc("#FF4F8B"), hexc("#3FD7FF"), hexc("#0B0618")

img = Image.new("RGB", (W, H), NIGHT)
d = ImageDraw.Draw(img)
# Sky: deep night at the top, violet, magenta at the horizon.
stops = [(0.0, hexc("#05020C")), (0.55, hexc("#160838")), (0.8, hexc("#4A1460")), (0.93, hexc("#A0287A")), (1.0, hexc("#FF5C8A"))]
for y in range(HZ):
    f = y / HZ
    for i in range(len(stops) - 1):
        if stops[i][0] <= f <= stops[i + 1][0]:
            t = (f - stops[i][0]) / (stops[i + 1][0] - stops[i][0])
            d.line([(0, y), (W, y)], fill=lerp(stops[i][1], stops[i + 1][1], t))
            break
# Below the horizon: the floor plane covers it; keep it dark violet.
for y in range(HZ, H):
    f = (y - HZ) / (H - HZ)
    d.line([(0, y), (W, y)], fill=lerp(hexc("#2A0B40"), NIGHT, min(1.0, f * 4)))

# Stars, denser high up.
for _ in range(900):
    x, y = rnd.random() * W, (rnd.random() ** 1.8) * HZ * 0.8
    b = rnd.randint(110, 255)
    r = rnd.choice([0.8, 1.0, 1.4, 2.0])
    d.ellipse([x - r, y - r, x + r, y + r], fill=(b, b, min(255, b + 25)))

# The sun, a quarter of the way round, with its glow.
cx, R = int(W * 0.25), 125
cy = HZ - 22
glow = Image.new("L", (W, H), 0)
ImageDraw.Draw(glow).ellipse([cx - R * 1.9, cy - R * 1.9, cx + R * 1.9, cy + R * 1.9], fill=170)
glow = glow.filter(ImageFilter.GaussianBlur(60))
img = Image.composite(Image.new("RGB", (W, H), hexc("#FF3D8B")), img, glow.point(lambda v: int(v * 0.55)))
d = ImageDraw.Draw(img)
sun_cols = [(0.0, hexc("#FFE27A")), (0.4, hexc("#FF9A4C")), (0.75, hexc("#FF2F8E")), (1.0, hexc("#B23CFF"))]
period = R * 0.13
for yy in range(-R, R + 1):
    py = cy + yy
    if py >= HZ:
        break
    f = (yy + R) / (2 * R)
    if f > 0.3 and ((yy % period) / period) < (f - 0.3) / 0.7 * 0.7:
        continue
    c = sun_cols[0][1]
    for i in range(len(sun_cols) - 1):
        if sun_cols[i][0] <= f <= sun_cols[i + 1][0]:
            c = lerp(sun_cols[i][1], sun_cols[i + 1][1], (f - sun_cols[i][0]) / (sun_cols[i + 1][0] - sun_cols[i][0]))
    half = math.sqrt(max(R * R - yy * yy, 0))
    d.line([(cx - half, py), (cx + half, py)], fill=c)


def mountains(x0, x1, peak, line, seed, back=False):
    r = random.Random(seed)
    pts = [(x0, HZ)]
    x = int(x0)
    while x < x1:
        x += r.randint(30, 80)
        pts.append((min(x, x1), HZ - r.random() * peak * (0.35 + 0.65 * math.sin(math.pi * (x - x0) / (x1 - x0)))))
    pts.append((x1, HZ))
    d.polygon(pts, fill=lerp(NIGHT, hexc("#1A0830"), 0.6 if back else 0.2))
    for i in range(1, len(pts) - 1):
        d.line([pts[i], (pts[i][0] + (pts[i + 1][0] - pts[i][0]) * 0.5, HZ)], fill=lerp(NIGHT, line, 0.35), width=2)
        d.line([pts[i], (pts[i][0], HZ)], fill=lerp(NIGHT, line, 0.25), width=1)
    d.line(pts, fill=line, width=4)


# Ranges either side of the sun and on the far side, the back range first.
mountains(W * 0.02, W * 0.2, 105, hexc("#9B3CFF"), 3, back=True)
mountains(W * 0.3, W * 0.48, 95, hexc("#9B3CFF"), 4, back=True)
mountains(W * 0.06, W * 0.17, 70, CYAN, 5)
mountains(W * 0.33, W * 0.44, 62, PINK, 6)
mountains(W * 0.86, W * 1.0, 85, CYAN, 7)


def city(x0, x1, seed):
    r = random.Random(seed)
    x = int(x0)
    while x < x1:
        bw = r.randint(12, 34)
        mid = 1.0 - abs((x - x0) / (x1 - x0) - 0.5) * 1.6
        bh = r.randint(14, 45) + int(max(0.0, mid) * r.randint(25, 125))
        top = HZ - bh
        d.rectangle([x, top, x + bw, HZ], fill=hexc("#0E0620"))
        edge = PINK if r.random() < 0.5 else CYAN
        d.line([(x, top), (x + bw, top)], fill=edge, width=2)
        if r.random() < 0.25:  # antenna
            d.line([(x + bw // 2, top), (x + bw // 2, top - r.randint(8, 24))], fill=edge, width=1)
        for wy in range(top + 5, HZ - 4, 7):
            for wx in range(x + 3, x + bw - 3, 5):
                if r.random() < 0.32:
                    c = r.choice([hexc("#FFD36B"), CYAN, PINK, hexc("#FFE9F2")])
                    d.rectangle([wx, wy, wx + 1, wy + 2], fill=lerp(hexc("#0E0620"), c, 0.8))
        x += bw + r.randint(1, 5)


# The skyline: across from the sun, with smaller towns round the sides.
city(W * 0.6, W * 0.8, 21)
city(W * 0.5, W * 0.56, 22)
city(W * 0.8, W * 0.84, 23)

# A neon line and haze along the horizon.
haze = Image.new("L", (W, H), 0)
ImageDraw.Draw(haze).rectangle([0, HZ - 14, W, HZ + 14], fill=200)
haze = haze.filter(ImageFilter.GaussianBlur(10))
img = Image.composite(Image.new("RGB", (W, H), hexc("#FF6FA8")), img, haze.point(lambda v: int(v * 0.45)))
d = ImageDraw.Draw(img)
d.line([(0, HZ), (W, HZ)], fill=hexc("#FFC2DA"), width=3)

img.resize((W, H // 2), Image.LANCZOS).save(os.path.join(ART, "sky_pano.png"))
print("wrote sky_pano.png")

# ---- palm sprite
PW, PH = 512, 1024
pal = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
pd = ImageDraw.Draw(pal)
bx, by, h, lean = PW * 0.42, PH - 4, PH * 0.78, 0.3
top = (bx + lean * h * 0.42, by - h)
ctrl = (bx + lean * h * 0.05, by - h * 0.55)


def bez(s):
    a = (bx + (ctrl[0] - bx) * s, by + (ctrl[1] - by) * s)
    b = (ctrl[0] + (top[0] - ctrl[0]) * s, ctrl[1] + (top[1] - ctrl[1]) * s)
    return (a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s)


left, right = [], []
for i in range(21):
    s = i / 20
    p, q = bez(s), bez(min(s + 0.02, 1))
    dx, dy = q[0] - p[0], q[1] - p[1]
    n = math.hypot(dx, dy) or 1
    nx, ny = -dy / n, dx / n
    wd = h * (0.04 + (0.02 - 0.04) * s)
    left.append((p[0] + nx * wd, p[1] + ny * wd))
    right.append((p[0] - nx * wd, p[1] - ny * wd))
pd.polygon(left + right[::-1], fill=NIGHT + (255,))
pd.line(left, fill=PINK + (255,), width=4)
for ang, ln in zip([-170, -145, -118, -88, -60, -32, -6, 12, -100], [0.42, 0.5, 0.44, 0.36, 0.44, 0.5, 0.42, 0.34, 0.26]):
    a = math.radians(ang)
    L = h * ln
    ux, uy = math.cos(a), math.sin(a)
    lp, rp, sp = [], [], []
    for i in range(17):
        s = i / 16
        p = (top[0] + ux * L * s, top[1] + uy * L * s + L * 0.6 * s * s)
        s2 = s + 0.01
        q = (top[0] + ux * L * s2, top[1] + uy * L * s2 + L * 0.6 * s2 * s2)
        tx, ty = q[0] - p[0], q[1] - p[1]
        n = math.hypot(tx, ty) or 1
        nx, ny = -ty / n, tx / n
        wd = math.sin(math.pi * s ** 0.8) * L * 0.11
        lp.append((p[0] + nx * wd, p[1] + ny * wd))
        rp.append((p[0] - nx * wd * 0.6, p[1] - ny * wd * 0.6))
        sp.append(p)
    pd.polygon(lp + rp[::-1], fill=NIGHT + (255,))
    pd.line(sp, fill=CYAN + (255,) if ang in (-118, -32) else PINK + (255,), width=3)
pal.save(os.path.join(ART, "palm.png"))
print("wrote palm.png")
