#!/usr/bin/env python3
"""Paints P.M.'s textures and writes them to data/tex as PNG files.

    python3 tools/textures/paint.py            every texture
    python3 tools/textures/paint.py wall_ door  only the ones whose names contain these

Needs numpy and Pillow. Nothing is downloaded or traced: every texture is made by the
code in this folder, so it is the project's own, and a change here can be repainted at any time.
`catalog.json` tells the game (scripts/dressing.gd) how much ground each one covers and how it
takes the light.
"""
import json
import os
import sys
import multiprocessing as mp

os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import SS, shrink, normal_map
import library

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "tex")


def one(key):
    spec = library.LIB[key]
    out = spec["paint"]()
    img, ht = out if isinstance(out, tuple) else (out, None)
    img = np.clip(img, 0, 1)
    f = spec.get("ss", SS)
    if img.shape[2] == 4:   # see-through: colour is averaged over the painted part only
        a = shrink(img[..., 3:4], f)
        rgb = shrink(img[..., :3] * img[..., 3:4], f) / np.maximum(a, 1e-4)
        small = np.dstack([rgb, (a[..., 0] > spec.get("cut", 0.5)).astype(float) if spec.get("hard", True) else a[..., 0]])
    else:
        small = shrink(img, f)
    g = spec.get("gain", 1.0)
    small[..., :3] = np.clip(small[..., :3] * g, 0, 1)
    Image.fromarray((small * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, key + ".png"), optimize=True)
    entry = {k: spec[k] for k in ("span", "size", "text", "rough", "spec", "metal", "bump") if k in spec}
    if ht is not None and spec.get("normal", True):
        n = normal_map(shrink(ht, f), spec.get("deep", 1.0) / f * 1.0)
        Image.fromarray((n * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, key + "_n.png"), optimize=True)
        entry["n"] = 1
    entry["avg"] = [round(float(v), 3) for v in small[..., :3].reshape(-1, 3).mean(0)]
    return key, entry


def main():
    os.makedirs(OUT, exist_ok=True)
    want = [k for k in library.LIB if len(sys.argv) < 2 or any(a in k for a in sys.argv[1:])]
    path = os.path.join(OUT, "catalog.json")
    cat = json.load(open(path)) if os.path.exists(path) else {}
    with mp.Pool(min(4, os.cpu_count() or 1)) as pool:
        for key, entry in pool.imap_unordered(one, want):
            cat[key] = entry
    cat = {k: cat[k] for k in library.LIB if k in cat}
    json.dump(cat, open(path, "w"), indent=0, sort_keys=True)
    print(len(want), "textures painted")


if __name__ == "__main__":
    main()
