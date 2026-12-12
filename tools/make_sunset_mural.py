"""Draw the synthwave sunset mural for the back wall of the 3D lounge.

    python3 tools/make_sunset_mural.py   # writes art/3d/sunset.png

Drawn from scratch with PIL: gradient sky, stars, a striped sun, wireframe
mountains, a perspective grid floor and palm silhouettes.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 1536, 600
HZ = int(H * 0.66)
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "3d", "sunset.png")
rnd = random.Random(7)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


img = Image.new("RGB", (W, H))
d = ImageDraw.Draw(img)
# Sky
stops = [(0.0, hexc("#090314")), (0.55, hexc("#2A0B4A")), (0.85, hexc("#7A1F6E")), (1.0, hexc("#FF4F8B"))]
for y in range(HZ):
    f = y / HZ
    for i in range(len(stops) - 1):
        if stops[i][0] <= f <= stops[i + 1][0]:
            t = (f - stops[i][0]) / (stops[i + 1][0] - stops[i][0])
            d.line([(0, y), (W, y)], fill=lerp(stops[i][1], stops[i + 1][1], t))
            break
# Stars
for _ in range(140):
    x, y = rnd.random() * W, (rnd.random() ** 1.6) * HZ * 0.6
    b = rnd.randint(120, 255)
    r = rnd.choice([0.8, 1.2, 1.8])
    d.ellipse([x - r, y - r, x + r, y + r], fill=(b, b, min(255, b + 20)))

# Sun glow + striped sun
glow = Image.new("RGB", (W, H))
gd = ImageDraw.Draw(glow)
cx, R = W // 2, 190
cy = HZ - int(R * 0.25)
gd.ellipse([cx - R * 1.5, cy - R * 1.5, cx + R * 1.5, cy + R * 1.5], fill=(150, 30, 90))
glow = glow.filter(ImageFilter.GaussianBlur(60))
img = Image.blend(img, Image.composite(glow, img, glow.convert("L")), 0.6)
d = ImageDraw.Draw(img)
sun_cols = [(0.0, hexc("#FFE27A")), (0.4, hexc("#FF7A5C")), (0.75, hexc("#FF2F8E")), (1.0, hexc("#9B3CFF"))]
period = R * 0.13
for yy in range(-R, R + 1):
    py = cy + yy
    if py >= HZ:
        break
    f = (yy + R) / (2 * R)
    if f > 0.28 and ((yy % period) / period) < (f - 0.28) / 0.72 * 0.7:
        continue
    for i in range(len(sun_cols) - 1):
        if sun_cols[i][0] <= f <= sun_cols[i + 1][0]:
            c = lerp(sun_cols[i][1], sun_cols[i + 1][1], (f - sun_cols[i][0]) / (sun_cols[i + 1][0] - sun_cols[i][0]))
    half = math.sqrt(max(R * R - yy * yy, 0))
    d.line([(cx - half, py), (cx + half, py)], fill=c)

# Mountains
ridge = [0.0, 0.18, 0.1, 0.42, 0.3, 0.62, 0.38, 0.22, 0.5, 0.86, 0.55, 0.34, 0.2, 0.12, 0.0]
for x0, w, hgt, line in [(0, W * 0.4, 130, hexc("#3FD7FF")), (W * 0.6, W * 0.4, 115, hexc("#FF4F8B"))]:
    pts = [(x0 + w * i / (len(ridge) - 1), HZ - hgt * r) for i, r in enumerate(ridge)]
    d.polygon(pts + [(x0 + w, HZ), (x0, HZ)], fill=hexc("#0B0618"))
    for i in range(1, len(pts) - 1):
        d.line([pts[i], (pts[i][0], HZ)], fill=lerp(hexc("#0B0618"), line, 0.3), width=1)
    d.line(pts, fill=line, width=3)

# Floor grid
d.rectangle([0, HZ, W, H], fill=hexc("#0B0618"))
for i in range(-30, 31):
    x_far = cx + i * 22
    x_near = cx + i * W * 0.07
    d.line([(x_far, HZ), (x_near, H)], fill=hexc("#C2347E"), width=2)
for j in range(1, 13):
    f = (j / 12) ** 2
    y = HZ + (H - HZ) * f
    d.line([(0, y), (W, y)], fill=lerp(hexc("#5A1A6B"), hexc("#3FD7FF"), f), width=2)
d.line([(0, HZ), (W, HZ)], fill=hexc("#FFB0D0"), width=3)


# Palms
def palm(bx, by, h, lean, rim):
    top = (bx + lean * h * 0.42, by - h)
    ctrl = (bx + lean * h * 0.05, by - h * 0.55)

    def bez(s):
        a = (bx + (ctrl[0] - bx) * s, by + (ctrl[1] - by) * s)
        b = (ctrl[0] + (top[0] - ctrl[0]) * s, ctrl[1] + (top[1] - ctrl[1]) * s)
        return (a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s)

    left, right = [], []
    for i in range(15):
        s = i / 14
        p, q = bez(s), bez(min(s + 0.02, 1))
        dx, dy = q[0] - p[0], q[1] - p[1]
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n, dx / n
        wd = h * (0.045 + (0.022 - 0.045) * s)
        left.append((p[0] + nx * wd, p[1] + ny * wd))
        right.append((p[0] - nx * wd, p[1] - ny * wd))
    d.polygon(left + right[::-1], fill=hexc("#0B0618"))
    d.line(left, fill=rim, width=2)
    for ang, ln in zip([-168, -140, -112, -80, -52, -22, 4, -95], [0.5, 0.56, 0.48, 0.42, 0.5, 0.58, 0.46, 0.3]):
        a = math.radians(ang)
        L = h * ln
        ux, uy = math.cos(a), math.sin(a)
        lp, rp, sp = [], [], []
        for i in range(13):
            s = i / 12
            p = (top[0] + ux * L * s, top[1] + uy * L * s + L * 0.55 * s * s)
            s2 = s + 0.01
            q = (top[0] + ux * L * s2, top[1] + uy * L * s2 + L * 0.55 * s2 * s2)
            tx, ty = q[0] - p[0], q[1] - p[1]
            n = math.hypot(tx, ty) or 1
            nx, ny = -ty / n, tx / n
            wd = math.sin(math.pi * min(s * 1.15, 1)) * L * 0.1
            lp.append((p[0] + nx * wd, p[1] + ny * wd))
            rp.append((p[0] - nx * wd * 0.6, p[1] - ny * wd * 0.6))
            sp.append(p)
        d.polygon(lp + rp[::-1], fill=hexc("#0B0618"))
        d.line(sp, fill=rim, width=2)


palm(W * 0.08, H + 10, 470, 0.35, hexc("#FF4F8B"))
palm(W * 0.17, H + 10, 330, 0.55, hexc("#3FD7FF"))
palm(W * 0.92, H + 10, 440, -0.4, hexc("#FF4F8B"))
palm(W * 0.83, H + 10, 300, -0.6, hexc("#3FD7FF"))

img.save(OUT)
print("wrote", OUT)
