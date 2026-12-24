#!/usr/bin/env python3
"""Cuts the artist's girl pictures out of their flat background for the game.

  python3 tools/cut_girls.py <folder with <picture>_<expression>.jpg> [id ...]

Writes art/heroines/<id>/vn_<expression>.png. The game frames roster cards and
match portraits from those. CAST says which picture is which girl: to move a
drawing to another girl, change it there and run this again (and delete the
folder of a girl who no longer has art). Needs pillow, numpy and scipy.
"""
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

OUT = pathlib.Path(__file__).resolve().parent.parent / "art" / "heroines"
CAST = {
    "mila": ["mila"],
    "brooke": ["brooke"],
    "twins": ["lux", "nyx"],
    "roxie": ["ginger"],
    "lily": ["scarf"],
    "hana": ["orangedress"],
    "vesper": ["purplehair"],
    "celeste": ["ponytail"],
    "nova": ["redhead"],
}
# Ada has no drawing in the game yet.
HEIGHT = 1200
MIN_WIDTH = 680
TWIN_STEP = 390
# Background-colour areas closed in by the figure (between arm and body, under
# a hair loop) that must also go: (x, y) points in the source picture.
HOLES = {
    "orangedress": [(738, 493), (498, 1284), (1238, 1129)],
    "ginger": [(476, 766), (1065, 782), (1065, 895), (431, 936), (492, 940), (470, 1029), (484, 1558),
               (1147, 1637), (797, 2136)],
    "redhead": [(1097, 923), (570, 963), (488, 1183), (1150, 1698)],
    "nyx": [(909, 1092)],
    "purplehair": [(572, 752), (1102, 848), (580, 931), (1057, 1085), (835, 2197)],
    "ponytail": [(977, 1040), (1016, 1035), (810, 1045)],
    "scarf": [(836, 2178)],
    "mila": [(563, 1383)],
}


def cut(path, holes):
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.int16)
    black = rgb[:20, :20].mean() < 128
    ink = rgb.max(axis=2) if black else 255 - rgb.min(axis=2)
    if black:
        # The paper has a faint blue-grey smudge; the drawing's darks are purple.
        soft = ndi.uniform_filter(rgb.astype(np.float32), (9, 9, 1))
        ink = np.where((ink < 45) & (soft[..., 0] <= soft[..., 1] + 1), 0, ink)
    lab, _ = ndi.label(ink <= (15 if black else 26))
    keep = set(np.unique(np.concatenate([lab[0], lab[:, 0], lab[:, -1]])))
    keep |= {lab[y, x] for x, y in holes}
    keep.discard(0)
    bg = np.isin(lab, list(keep))
    # Drop specks: only the figure itself stays.
    fig, _ = ndi.label(~bg)
    sizes = np.bincount(fig.ravel())
    sizes[0] = 0
    solid = np.isin(fig, np.nonzero(sizes > (1500 if black else sizes.max() - 1))[0])
    if black:
        # Her outline is as black as the paper, so put a few pixels of it back.
        disk = ndi.distance_transform_edt(~solid) <= 9
        solid = ndi.distance_transform_edt(disk) > 5
    out = rgb.astype(np.float32)
    alpha = solid.astype(np.float32)
    rim = solid & (ndi.distance_transform_edt(solid) <= 3)
    if black:
        alpha = ndi.gaussian_filter(alpha, 1.0)
    else:
        # The rim is a dark line blended into white paper: undo the blend.
        ref = ndi.maximum_filter(ink, 7).astype(np.float32)
        a = np.clip(ink / np.maximum(ref, 1), 0, 1)
        alpha[rim] = a[rim]
        a3 = np.maximum(alpha, 0.05)[..., None]
        out = np.where(rim[..., None], (out - 255 * (1 - a3)) / a3, out)
    # Give clear pixels the nearest figure colour so scaling adds no halo.
    idx = ndi.distance_transform_edt(alpha < 0.5, return_distances=False, return_indices=True)
    out = np.where((alpha < 0.5)[..., None], out[idx[0], idx[1]], out)
    rgba = np.dstack([np.clip(out, 0, 255), alpha * 255]).astype(np.uint8)
    return rgba, lab, bg, ink


def load(src, name):
    """{expression: cut-out} for one drawing, all on the same crop."""
    pics = {}
    for f in sorted(src.glob(name + "_*.jpg")):
        rgba, lab, bg, ink = cut(f, HOLES.get(name, []))
        pics[f.stem.split("_", 1)[1]] = rgba
        for i, sl in enumerate(ndi.find_objects(lab), 1):
            n = (lab[sl] == i).sum()
            if n > 300 and not bg[sl][lab[sl] == i].any():
                ys, xs = np.nonzero(lab[sl] == i)
                k = len(ys) // 2
                print("  closed area", f.stem, n, (int(xs[k] + sl[1].start), int(ys[k] + sl[0].start)))
    # One crop for all of a girl's expressions, so she doesn't jump.
    box = np.max([p[..., 3] for p in pics.values()], axis=0) > 20
    ys, xs = np.nonzero(box.any(1))[0], np.nonzero(box.any(0))[0]
    y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
    size = (round((x1 - x0) * HEIGHT / (y1 - y0)), HEIGHT)
    return {e: Image.fromarray(p[y0:y1, x0:x1]).resize(size, Image.LANCZOS) for e, p in pics.items()}


def main():
    src = pathlib.Path(sys.argv[1])
    for gid in sys.argv[2:] or CAST:
        group = [load(src, name) for name in CAST[gid]]
        d = OUT / gid
        d.mkdir(parents=True, exist_ok=True)
        for expr in group[0]:
            ims = [g.get(expr, g["neutral"]) for g in group]
            # The twins stand side by side, the second one a little in front.
            xs = [i * TWIN_STEP for i in range(len(ims))]
            w = xs[-1] + ims[-1].width
            # Slim pictures get clear sides, or cards zoom in too far.
            pad = max(0, MIN_WIDTH - w) // 2
            out = Image.new("RGBA", (max(w, MIN_WIDTH), HEIGHT))
            for x, im in zip(xs, ims):
                out.alpha_composite(im, (x + pad, 0))
            out.save(d / f"vn_{expr}.png")
        print(gid, out.size, sorted(group[0]))


main()
