"""Models the Pro Shop's gear in Blender and renders art/ui/gear/*.png.

  pip install bpy scipy matplotlib scikit-image pillow
  python tools/gear3d/render.py [--draft] [--out DIR] [item ...]

Everything is modelled in code: items_hard.py (paddles, charms) and
items_soft.py (gloves, shoes). To use an artist's version instead, replace the
PNG with one of the same name.
"""
import argparse
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
import kit
import items_hard
try:
    import items_soft
except ImportError:
    items_soft = None

ROOT = Path(__file__).resolve().parents[2]
NAMES = [f"{s}_{i}" for s, n in (("paddle", 5), ("grip", 5), ("shoes", 4), ("charm", 5)) for i in range(1, n + 1)]


def finish(src, dst, px):
    """Bloom round the brightest parts, then down to size."""
    im = Image.open(src).convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255
    rgb, al = a[..., :3] * a[..., 3:], a[..., 3:]
    sat = rgb.max(-1, keepdims=True) - rgb.min(-1, keepdims=True)
    hot = rgb * np.clip((rgb.max(-1, keepdims=True) - 0.93) / 0.07, 0, 1) * np.clip(sat * 1.6, 0, 1)
    k = im.width / 512
    glow = sum(np.stack([gaussian_filter(hot[..., c], r * k) for c in range(3)], -1) * g
               for r, g in ((5, 0.55), (16, 0.6)))
    ga = np.clip(glow.max(-1, keepdims=True), 0, 1)
    out = np.clip(rgb + glow, 0, 1)
    oa = np.clip(al + ga * (1 - al), 1e-5, 1)
    res = np.concatenate([np.clip(out / oa, 0, 1), np.where(oa < 2e-3, 0, oa)], -1)
    Image.fromarray((res * 255).round().astype(np.uint8)).resize((px, px), Image.LANCZOS).save(dst, optimize=True)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("items", nargs="*")
    p.add_argument("--draft", action="store_true")
    p.add_argument("--out", default=str(ROOT / "art" / "ui" / "gear"))
    o = p.parse_args()
    os.makedirs(o.out, exist_ok=True)
    for n in o.items or NAMES:
        f = getattr(items_hard, n, None) or getattr(items_soft, n)
        f(px=320 if o.draft else 768, samples=24 if o.draft else 64)
        with tempfile.TemporaryDirectory() as t:
            kit.shoot(f"{t}/r.png")
            finish(f"{t}/r.png", f"{o.out}/{n}.png", 256 if o.draft else 384)
        print("wrote", n, flush=True)


if __name__ == "__main__":
    main()
