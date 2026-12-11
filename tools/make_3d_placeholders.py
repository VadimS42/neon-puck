"""Draws the placeholder textures for the 3D table in art/3d/.

The artist's files replace these one for one (same name, same size); see
docs/ART_LIST_3D.md. Run: python3 tools/make_3d_placeholders.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "3d")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(7)

PINK = (255, 79, 139)
CYAN = (61, 224, 255)
PURPLE = (150, 90, 255)


def glow_line(img, pts, col, w, blur):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.line(pts, fill=col + (255,), width=w * 3)
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img.alpha_composite(layer)
    d2 = ImageDraw.Draw(img)
    d2.line(pts, fill=tuple(min(255, c + 80) for c in col) + (255,), width=w)


def floor():
    # 512 tile: dark rubber floor with a neon grid on the tile seams.
    s = 512
    img = Image.new("RGBA", (s, s), (10, 7, 20, 255))
    px = img.load()
    for _ in range(9000):
        x, y = rng.randrange(s), rng.randrange(s)
        v = rng.randrange(8, 22)
        px[x, y] = (v, v - 4, v + 10, 255)
    for t in (0, s - 1):
        glow_line(img, [(t, 0), (t, s)], PURPLE, 3, 6)
        glow_line(img, [(0, t), (s, t)], PURPLE, 3, 6)
    glow_line(img, [(s // 2, s // 2 - 30), (s // 2, s // 2 + 30)], PINK, 2, 4)
    glow_line(img, [(s // 2 - 30, s // 2), (s // 2 + 30, s // 2)], PINK, 2, 4)
    img.save(os.path.join(OUT, "floor.png"))


def table_top():
    # 2048x1152 = the playing surface (16:9, the sim's 960x540).
    w, h = 2048, 1152
    img = Image.new("RGBA", (w, h), (16, 11, 34, 255))
    d = ImageDraw.Draw(img)
    # Air holes.
    for y in range(24, h, 48):
        for x in range(24, w, 48):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(36, 28, 64, 255))
    k = w / 960.0
    glow_line(img, [(w // 2, 0), (w // 2, h)], PINK, 6, 10)
    cr = int(70 * k)
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).ellipse([w // 2 - cr, h // 2 - cr, w // 2 + cr, h // 2 + cr], outline=PINK + (255,), width=16)
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(9)))
    ImageDraw.Draw(img).ellipse([w // 2 - cr, h // 2 - cr, w // 2 + cr, h // 2 + cr], outline=(255, 170, 200, 255), width=5)
    gr = int(120 * k)
    for cx, col in ((0, CYAN), (w, (220, 210, 255))):
        lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(lay).ellipse([cx - gr, h // 2 - gr, cx + gr, h // 2 + gr], outline=col + (200,), width=12)
        img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(8)))
        ImageDraw.Draw(img).ellipse([cx - gr, h // 2 - gr, cx + gr, h // 2 + gr], outline=col + (160,), width=4)
    img.save(os.path.join(OUT, "table_top.png"))


def rail():
    # 512x64: the rail top. Brushed dark metal with a bright neon strip
    # (the strip is what glows; the game tints it).
    w, h = 512, 64
    img = Image.new("RGBA", (w, h), (28, 26, 38, 255))
    d = ImageDraw.Draw(img)
    for y in range(h):
        v = 26 + rng.randrange(0, 10)
        d.line([(0, y), (w, y)], fill=(v, v, v + 10, 255))
    glow_line(img, [(0, h // 2), (w, h // 2)], (255, 255, 255), 6, 6)
    img.save(os.path.join(OUT, "rail.png"))


def body():
    # 512x256: the table's sides. Dark panel with an arcade stripe.
    w, h = 512, 256
    img = Image.new("RGBA", (w, h), (20, 16, 30, 255))
    d = ImageDraw.Draw(img)
    for i in range(0, w, 64):
        d.rectangle([i + 4, 30, i + 60, h - 30], outline=(40, 32, 62, 255), width=3)
    glow_line(img, [(0, 14), (w, 14)], PINK, 4, 6)
    glow_line(img, [(0, h - 14), (w, h - 14)], CYAN, 4, 6)
    img.save(os.path.join(OUT, "table_body.png"))


def disc(name, rim, ring_r, knob):
    # 512 grayscale-ish top of a paddle or the puck; the game tints it.
    s = 512
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = s // 2
    d.ellipse([0, 0, s - 1, s - 1], fill=(rim, rim, rim, 255))
    r = int(s * ring_r)
    d.ellipse([c - r, c - r, c + r, c + r], fill=(255, 255, 255, 255))
    r2 = int(r * 0.82)
    d.ellipse([c - r2, c - r2, c + r2, c + r2], fill=(150, 150, 150, 255))
    if knob:
        r3 = int(s * knob)
        d.ellipse([c - r3, c - r3, c + r3, c + r3], fill=(255, 255, 255, 255))
    img.save(os.path.join(OUT, name))


def wall():
    # 1024x512: lounge back wall. Dark brick, faint neon spill.
    w, h = 1024, 512
    img = Image.new("RGBA", (w, h), (14, 10, 22, 255))
    d = ImageDraw.Draw(img)
    bh, bw = 32, 96
    for row, y in enumerate(range(0, h, bh)):
        off = (bw // 2) * (row % 2)
        for x in range(-off, w, bw):
            v = rng.randrange(18, 30)
            d.rectangle([x + 2, y + 2, x + bw - 2, y + bh - 2], fill=(v + 6, v - 2, v + 12, 255))
    spill = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(spill).ellipse([w * 0.2, -h * 0.4, w * 0.8, h * 0.5], fill=PINK + (60,))
    img.alpha_composite(spill.filter(ImageFilter.GaussianBlur(80)))
    img.save(os.path.join(OUT, "wall.png"))


floor()
table_top()
rail()
body()
disc("paddle_top.png", 90, 0.44, 0.17)
disc("puck_top.png", 200, 0.38, 0.0)
wall()
print("wrote", sorted(os.listdir(OUT)))
