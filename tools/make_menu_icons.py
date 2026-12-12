"""Placeholder main-menu icons: neon line art on transparent 256x256 PNGs.
Replace art/ui/menu/<name>.png with the artist's versions (same names);
see docs/ART_BRIEF_MENU.md. Run: python3 tools/make_menu_icons.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ui", "menu")
PINK = (255, 79, 139); CYAN = (63, 215, 255); GOLD = (255, 201, 79); WHITE = (246, 238, 255)
S = 4  # supersample


def canvas():
    return Image.new("RGBA", (256 * S, 256 * S), (0, 0, 0, 0))


def finish(img, name, col):
    big = img
    glow = big.filter(ImageFilter.GaussianBlur(14 * S))
    out = Image.new("RGBA", big.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(glow)
    out.alpha_composite(big)
    out = out.resize((256, 256), Image.LANCZOS)
    out.save(os.path.join(OUT, name + ".png"))


def P(*xy):
    return [v * S for v in xy]


def play():
    im = canvas(); d = ImageDraw.Draw(im); w = 12 * S
    # Two paddles crossed, puck in front.
    for ang, col in ((-35, CYAN), (35, PINK)):
        cx, cy = 128, 110
        a = math.radians(ang)
        hx, hy = cx + math.sin(a) * 60, cy - math.cos(a) * 60
        d.ellipse(P(hx - 46, hy - 46, hx + 46, hy + 46), outline=col, width=w)
        d.ellipse(P(hx - 18, hy - 18, hx + 18, hy + 18), outline=col, width=w // 2)
    d.ellipse(P(78, 168, 178, 214), outline=WHITE, width=w)
    d.ellipse(P(98, 178, 158, 200), outline=GOLD, width=w // 2)
    finish(im, "play", PINK)


def gallery():
    im = canvas(); d = ImageDraw.Draw(im); w = 11 * S
    d.rounded_rectangle(P(40, 62, 216, 196), radius=18 * S, outline=CYAN, width=w)
    d.rectangle(P(84, 44, 140, 66), outline=CYAN, width=w // 2)
    d.ellipse(P(92, 88, 164, 160), outline=PINK, width=w)
    d.ellipse(P(114, 110, 142, 138), outline=WHITE, width=w // 2)
    d.ellipse(P(182, 80, 198, 96), fill=GOLD)
    finish(im, "gallery", CYAN)


def settings():
    im = canvas(); d = ImageDraw.Draw(im); w = 12 * S
    c = 128
    for k in range(8):
        a = k * math.pi / 4
        x, y = c + math.cos(a) * 84, c + math.sin(a) * 84
        d.line(P(c + math.cos(a) * 58, c + math.sin(a) * 58, x, y), fill=CYAN, width=w + 10 * S)
    d.ellipse(P(c - 64, c - 64, c + 64, c + 64), outline=CYAN, width=w)
    d.ellipse(P(c - 26, c - 26, c + 26, c + 26), outline=PINK, width=w)
    finish(im, "settings", CYAN)


def howto():
    im = canvas(); d = ImageDraw.Draw(im); w = 11 * S
    # A little table seen from above with an arrow: "how to play".
    d.rounded_rectangle(P(36, 66, 220, 190), radius=14 * S, outline=CYAN, width=w)
    d.line(P(128, 66, 128, 190), fill=PINK, width=w // 2)
    d.ellipse(P(104, 104, 152, 152), outline=PINK, width=w // 2)
    d.line(P(64, 160, 176, 96), fill=GOLD, width=w)
    d.polygon(P(176, 96, 150, 98, 166, 120), fill=GOLD)
    d.ellipse(P(52, 150, 76, 174), fill=WHITE)
    finish(im, "howto", GOLD)


def credits():
    im = canvas(); d = ImageDraw.Draw(im); w = 11 * S
    pts = []
    for k in range(10):
        r = 92 if k % 2 == 0 else 40
        a = -math.pi / 2 + k * math.pi / 5
        pts.append((128 + math.cos(a) * r, 132 + math.sin(a) * r))
    flat = [v * S for p in pts + [pts[0]] for v in p]
    d.line(flat, fill=GOLD, width=w, joint="curve")
    finish(im, "credits", GOLD)


def quit_():
    im = canvas(); d = ImageDraw.Draw(im); w = 11 * S
    d.rectangle(P(70, 40, 186, 220), outline=PINK, width=w)
    d.polygon(P(70, 40, 140, 62, 140, 236, 70, 220), outline=PINK, fill=None)
    d.line(P(70, 40, 140, 62, 140, 236, 70, 220, 70, 40), fill=PINK, width=w)
    d.ellipse(P(116, 138, 130, 152), fill=GOLD)
    finish(im, "quit", PINK)


def shop():
    im = canvas(); d = ImageDraw.Draw(im); w = 11 * S
    d.line(P(40, 70, 70, 70, 96, 170, 196, 170, 214, 96, 82, 96), fill=GOLD, width=w, joint="curve")
    d.ellipse(P(96, 184, 124, 212), outline=CYAN, width=w // 2)
    d.ellipse(P(168, 184, 196, 212), outline=CYAN, width=w // 2)
    finish(im, "shop", GOLD)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for f in (play, gallery, settings, howto, credits, quit_, shop):
        f()
    print("wrote", sorted(os.listdir(OUT)))
