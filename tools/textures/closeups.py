#!/usr/bin/env python3
"""Paints what you see when you stop at a picture or a paper (scripts/looks.gd): the same thing that
hangs there or lies there, big enough to fill the screen, with whatever its words speak of in it.

    python3 tools/textures/closeups.py            every one
    python3 tools/textures/closeups.py portrait_  only the ones whose names contain these

One picture for each line in looks.gd, called by where the line is: portrait_03 is the fourth line of
"portrait", portrait_again_00 the first of the ones for a face you've seen before. SAME says which
lines share a picture. They are WIDE x HIGH pixels and shown 1:1 (scripts/look_view.gd), so lettering is the game's
own pixel font. Written to data/close, loaded only when opened. tests/test_looks.gd checks that every line has one.
"""
import json
import multiprocessing as mp
import os
import re
import sys

os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import blur, cells, fbm, fill, grid, lerp, mul, noise, rng, shrink, smooth
import faces
from faces import seg, spot

OUT = os.path.join(HERE, "..", "..", "data", "close")
WIDE, HIGH = 304, 180
S = 3   # painted this many times larger, then shrunk

# ---------------------------------------------------------------- lettering, 1:1 on the finished picture

GLYPHS = {}
for m in re.finditer(r'^\t"((?:[^"\\]|\\.)+)": \[(.*?)\],?$', open(os.path.join(HERE, "..", "..", "scripts", "pixel_font.gd"), encoding="utf-8").read(), re.M):
    GLYPHS[m[1].replace('\\"', '"').replace("\\\\", "\\")] = re.findall(r'"([.#]+)"', m[2])


def width(text):
    return sum((len(GLYPHS[c][0]) + 1) if c in GLYPHS else 4 for c in text) - 1


def text(img, x, y, words, ink, amount=0.9, lean=False, wobble=None, center=False, skip=0.0):
    """Writes on the finished picture. `lean`: by hand."""
    ink = np.asarray(ink, dtype=float)
    r = wobble
    for row, line in enumerate(words.split("\n")):
        cx = x - (width(line) // 2 if center else 0)
        cy = y + row * 11
        for c in line:
            g = GLYPHS.get(c)
            if g is None:
                cx += 4
                continue
            dy = int(r.integers(-1, 2)) if r is not None and r.random() < 0.3 else 0
            a = amount * (1.0 if r is None else r.uniform(0.75, 1.0))
            for j, bits in enumerate(g):
                off = (6 - j) // 3 if lean else 0
                for i, b in enumerate(bits):
                    px, py = cx + i + off, cy + j + dy
                    if b == "#" and 0 <= px < img.shape[1] and 0 <= py < img.shape[0]:
                        if skip and r is not None and r.random() < skip:
                            continue
                        img[py, px] = img[py, px] * (1 - a) + ink * a
            cx += len(g[0]) + 1
    return img


def rect(img, x0, y0, x1, y1, c, a=1.0):
    x0, y0 = max(int(x0), 0), max(int(y0), 0)
    img[y0:int(y1), x0:int(x1)] = img[y0:int(y1), x0:int(x1)] * (1 - a) + np.asarray(c) * a
    return img


def plate(img, words, cy=156, cx=152, tone=(0.62, 0.47, 0.20), scraped=False, least=54):
    lines = words.split("\n") if words else [""]
    w = max(max(width(t) for t in lines) + 12, least)
    h = 11 * (len(lines) + (1 if scraped else 0)) + 3
    x0, y0 = cx - w // 2, cy - h // 2
    r = rng("plate" + words)
    rect(img, x0 - 1, y0 + 1, x0 + w + 2, y0 + h + 2, (0, 0, 0), 0.55)
    for j in range(h):
        k = 1.12 - 0.5 * j / h
        img[y0 + j, x0:x0 + w] = np.clip(np.asarray(tone) * k * (0.93 + 0.12 * r.random((w, 1))), 0, 1)
    rect(img, x0, y0, x0 + w, y0 + 1, np.asarray(tone) * 1.5)
    rect(img, x0, y0 + h - 1, x0 + w, y0 + h, np.asarray(tone) * 0.35)
    for sx in (x0 + 2, x0 + w - 3):
        img[y0 + h // 2, sx] = np.asarray(tone) * 0.3
    for i, t in enumerate(lines):
        text(img, cx, y0 + 3 + i * 11, t, (0.10, 0.065, 0.025), 0.92, center=True)
    if scraped:
        y = y0 + 3 + len(lines) * 11
        for k in range(46):
            a, b = r.integers(x0 + 10, x0 + w - 22), r.integers(y, y + 7)
            rect(img, a, b, a + r.integers(4, 13), b + 1, np.asarray(tone) * r.uniform(0.8, 1.9), 0.8)
    return img


def tag(img, x, y, words, tone=(0.74, 0.68, 0.52), ink=(0.16, 0.12, 0.12), lean=False, pad=5):
    lines = words.split("\n")
    w, h = max(width(t) for t in lines) + pad * 2 + 1, len(lines) * 11 + pad + 2
    r = rng("tag" + words)
    rect(img, x + 2, y + 2, x + w + 2, y + h + 2, (0, 0, 0), 0.5)
    img[y:y + h, x:x + w] = np.asarray(tone) * (0.88 + 0.14 * r.random((h, w, 1))) * (1.05 - 0.2 * np.linspace(0, 1, h)[:, None, None])
    rect(img, x, y, x + w, y + 1, np.asarray(tone) * 1.2)
    text(img, x + pad, y + pad - 1, words, ink, 0.88, lean=lean)
    return w, h


def line(img, a, b, c, amount=1.0):
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
    for i in range(n + 1):
        x, y = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
        x, y = int(round(x)), int(round(y))
        if 0 <= x < img.shape[1] and 0 <= y < img.shape[0]:
            img[y, x] = img[y, x] * (1 - amount) + np.asarray(c) * amount
    return img


# ---------------------------------------------------------------- the wall, the frame, the varnish

def wall(r, tone=(0.190, 0.140, 0.085)):
    """Wallpaper by lamplight: the same dim flower the front rooms have."""
    H, W = HIGH * S, WIDE * S
    y, x = grid(H, W)
    p = 38 * S
    u, v = (x % p) / p - 0.5, ((y + p * 0.5 * (np.floor(x / p) % 2)) % p) / p - 0.5
    a, d = np.arctan2(v, u), np.hypot(u, v)
    leaf = 1 - smooth(np.abs(d - 0.24 - 0.10 * np.cos(5 * a)), 0.015, 0.045)
    leaf = np.maximum(leaf, 1 - smooth(d, 0.05, 0.08))
    stripe = np.exp(-(((x % p) - p * 0.02) / (0.8 * S)) ** 2)
    img = mul(fill(H, W, tone), 0.80 + 0.32 * fbm(r, H, W, 60 * S, 4) - 0.20 * leaf - 0.15 * stripe)
    return mul(img, np.clip(1.20 - 0.95 * np.hypot((x / W - 0.5) * 1.15, (y / H - 0.15) * 0.85), 0.25, 1.2))


GOLD = (0.56, 0.40, 0.14)


def framed(canvas, inner, box, fw=9, tone=GOLD, carved=True):
    """Hangs `inner` on the wall in a frame whose outside is `box` (small pixels)."""
    H, W = canvas.shape[:2]
    x0, y0, x1, y1 = [int(k * S) for k in box]
    y, x = grid(H, W)
    drop = blur(((x > x0) & (x < x1 + 3 * S) & (y > y0) & (y < y1 + 5 * S)).astype(float), 3 * S)
    canvas = mul(canvas, 1 - 0.75 * drop)
    e = np.minimum(np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y))
    on = e >= 0
    k = fw * S
    t = np.clip(e / k, 0, 1)
    prof = 0.50 + 0.55 * np.sin(np.clip(t * 1.25, 0, 1) * np.pi) ** 1.3 - 0.35 * smooth(np.abs(t - 0.80) / 0.05, 1.4, 0.6) + 0.25 * np.exp(-((t - 0.92) / 0.04) ** 2)
    along = np.where(np.minimum(x - x0, x1 - x) < np.minimum(y - y0, y1 - y), y, x)
    if carved:
        beads = 0.5 + 0.5 * np.cos(along / (3.2 * S) * 2 * np.pi)
        prof = prof + 0.32 * (beads - 0.5) * np.exp(-((t - 0.40) / 0.20) ** 2)
    left = (x - x0 == e) | (y - y0 == e)
    prof = prof * np.where(left, 1.18, 0.74)
    mitre = np.abs(np.minimum(x - x0, x1 - x) - np.minimum(y - y0, y1 - y)) < 0.5 * S
    prof = np.where(mitre, prof * 0.6, prof)
    r = rng("frame%s" % (box,))
    f = mul(fill(H, W, tone), np.clip(prof, 0.12, 1.6) * (0.80 + 0.34 * noise(r, H, W, 4 * S)))
    canvas = np.where((on & (t < 1))[..., None], f, canvas)
    ih, iw = inner.shape[:2]
    a, b = y0 + k, x0 + k
    lip = np.minimum(grid(ih, iw)[1], grid(ih, iw)[0])
    shade = 1 - 0.55 * np.exp(-(lip / (2.2 * S)) ** 2)
    canvas[a:a + ih, b:b + iw] = mul(inner, shade)
    return canvas


def varnish(img, r, crack=0.16, keep=None, cell=5.0, dark=0.62):
    h, w = img.shape[:2]
    y, x = grid(h, w)
    d = np.hypot((x / w - 0.48) * 1.45, (y / h - 0.42) * 1.35)
    img = mul(img, 1.14 - dark * smooth(d, 0.25, 1.0))
    img = img * np.array([1.0, 0.93, 0.77])
    n = int(max(h, w) / (cell * S) * 6)
    hh, ww = h // 2, w // 2
    d1, d2, _ = cells(r, hh, ww, min(n, 170))
    ck = 1 - smooth(np.kron(d2 - d1, np.ones((2, 2))), 0.0, 1.5)
    ck = np.pad(ck, ((0, h - ck.shape[0]), (0, w - ck.shape[1])))
    if keep is not None:
        ck = ck * (1 - keep)
    img = mul(img, 1 - crack * 2.2 * ck)
    return mul(img, 0.90 + 0.20 * noise(r, h, w, 5, (0.7, 2.4)))


# ---------------------------------------------------------------- the three sitters

CANVAS = []   # where the canvas is inside the frame of the picture painted last
PBOX = (86, 4, 218, 160)
PIN = (114, 138)
ASH = dict(at=(0.5, 0.385, 0.232), skin=(0.72, 0.56, 0.42), hair=(0.66, 0.64, 0.58), coat=(0.050, 0.047, 0.050), age=0.9,
           long=True, beard=(0.70, 0.67, 0.60), sunk=0.55, hand=(-0.05, 2.02, 0.46))
RED = dict(at=(0.5, 0.43, 0.250), skin=(0.70, 0.54, 0.40), hair=(0.15, 0.10, 0.06), coat=(0.135, 0.045, 0.038), smile=0.85,
           sunk=0.7, collar=(0.62, 0.57, 0.46))
PALE = dict(at=(0.5, 0.43, 0.250), skin=(0.66, 0.56, 0.46), hair=(0.36, 0.29, 0.19), coat=(0.070, 0.085, 0.100), smile=1.0,
            sunk=0.95, age=0.25, wide=0.6, side=1.0, collar=(0.55, 0.53, 0.46), iris=(0.22, 0.25, 0.22))
GROUND = {"ash": (0.12, 0.085, 0.05), "red": (0.16, 0.12, 0.06), "pale": (0.085, 0.115, 0.12)}
WHO = {"ash": ASH, "red": RED, "pale": PALE}


def sitter(who, name, ground=None, before=None, after=None, crack=0.13, keep=None, dark=0.62, **kw):
    """The canvas inside the frame, large. `before`/`after`: painted under and over the person."""
    r = rng(who)      # the same sitting every time
    W, H = PIN[0] * S, PIN[1] * S
    y, x = grid(H, W)
    img = mul(fill(H, W, ground or GROUND[who]), 0.55 + 0.8 * fbm(r, H, W, 40 * S, 4))
    img = lerp(img, img * 2.2, np.exp(-(((x - W * 0.36) / (0.5 * W)) ** 2 + ((y - H * 0.40) / (0.42 * H)) ** 2)) * 0.5)
    k = dict(WHO[who])
    k.update(kw)
    cx, cy, s = k.pop("at")
    g = {"H": H, "W": W, "x": x, "y": y, "u": (x - cx * W) / (s * H), "v": (y - cy * H) / (s * H), "r": rng(name)}
    if before:
        img = before(img, g)
    img = faces.person(img, r, cx * W, cy * H, s * H, **k)
    if after:
        img = after(img, g)
    return varnish(img, rng(who + "v"), crack, keep(g) if keep else None, dark=dark)


def hung(inner, name, on_wall=None, dy=0, box=PBOX, tone=GOLD, wall_tone=(0.190, 0.140, 0.085)):
    r = rng("wall")
    c = wall(r, wall_tone)
    if on_wall:
        c = on_wall(c)
    b = (box[0], box[1] + dy, box[2], box[3] + dy)
    global CANVAS
    CANVAS = [b[0] + 9, b[1] + 9, b[2] - b[0] - 18, b[3] - b[1] - 18]
    return shrink(framed(c, inner, b, tone=tone), S).copy()


def by_pixel(f):
    """A thing on the wall, given in small pixels."""
    def g(c):
        y, x = grid(*c.shape[:2])
        return f(c, x / S, y / S)
    return g


def eyes_kept(g):
    return np.clip(sum(spot(g["u"], g["v"], q * 0.245, -0.10, 0.19, 0.13, 0.5) for q in (-1, 1)), 0, 1)


# ---- Father Ashgrove

def portrait_00():
    def clean(img, g):
        return lerp(img, np.clip(img * 1.25, 0, 1), eyes_kept(g) * 0.8)
    a = sitter("ash", "00", crack=0.42, keep=eyes_kept, after=clean)
    return hung(a, "00")


def portrait_01():
    return plate(hung(sitter("ash", "01"), "01"), "PAINTED FROM LIFE", 155, scraped=True)


def portrait_02():
    def patch(img, g):
        u, v = g["u"], g["v"]
        q = np.maximum(np.abs(u + 0.98) / 0.42, np.abs(v - 1.62 + 0.10 * u) / 0.30) + 0.16 * (noise(g["r"], g["H"], g["W"], 30) - 0.5)
        m = 1 - smooth(q, 0.90, 1.02)
        img = lerp(img, mul(fill(g["H"], g["W"], (0.125, 0.112, 0.105)), 0.75 + 0.45 * noise(g["r"], g["H"], g["W"], 7, (0.6, 3))), m * 0.85)
        h = spot(u, v, -0.98, 1.66, 0.125, 0.105, 0.3)
        for k in range(4):
            h = np.maximum(h, seg(u, v, (-1.06 + 0.055 * k, 1.62), (-1.10 + 0.075 * k, 1.44 + 0.03 * abs(k - 1.4)), 0.030, 0.4))
        h = np.maximum(h, seg(u, v, (-0.90, 1.68), (-0.79, 1.60), 0.030, 0.4))
        return lerp(img, fill(g["H"], g["W"], (0.50, 0.37, 0.28)), h * 0.42)
    return hung(sitter("ash", "02", after=patch), "02")


def portrait_03():
    def rub(img, g):
        u, v = g["u"], g["v"]
        m = spot(u, v, 0.02, 2.02, 0.42, 0.26, 0.6)
        return lerp(img, np.clip(img * 1.75 + 0.075, 0, 1), m)
    return hung(sitter("ash", "03", after=rub, hand=(-0.05, 2.02, 0.46, 0.25)), "03")


def portrait_04():
    return hung(sitter("ash", "04", look=(-1.0, 0.0)), "04")


def portrait_04_then():
    return hung(sitter("ash", "04", look=(0.0, 0.0)), "04")


def portrait_05():
    def clock(img, g):
        x, y, H, W = g["x"], g["y"], g["H"], g["W"]
        cx, cy, R = W * 0.845, H * 0.17, W * 0.115
        d = np.hypot(x - cx, y - cy) / R
        a = 1 - smooth(d, 0.96, 1.04)
        img = lerp(img, fill(H, W, (0.20, 0.155, 0.095)), a * 0.75)
        img = lerp(img, fill(H, W, (0.30, 0.22, 0.11)), np.exp(-((d - 1.0) / 0.07) ** 2) * 0.8)
        u, v = (x - cx) / R, (y - cy) / R
        for k in range(12):
            q = k * np.pi / 6
            img = lerp(img, fill(H, W, (0.045, 0.03, 0.02)), seg(u, v, (0.74 * np.sin(q), -0.74 * np.cos(q)), (0.88 * np.sin(q), -0.88 * np.cos(q)), 0.045) * 0.9)
        for q, n, w in ((np.radians(52 * 6), 0.70, 0.050), (np.radians(11.867 * 30), 0.46, 0.075)):
            img = lerp(img, fill(H, W, (0.035, 0.025, 0.02)), seg(u, v, (0, 0), (n * np.sin(q), -n * np.cos(q)), w))
        return img
    return hung(sitter("ash", "05", before=clock), "05")


def blossom(img, cx, cy, big=3.0, tone=(0.93, 0.90, 0.84)):
    for j in range(-4, 5):
        for i in range(-4, 5):
            d, a = np.hypot(i, j), np.arctan2(j, i)
            if d < big * (0.72 + 0.34 * np.cos(5 * a + cx)):
                k = 1.05 - 0.10 * d - (0.25 if i + j > 2 else 0)
                x, y = int(cx + i), int(cy + j)
                if 0 <= x < WIDE and 0 <= y < HIGH:
                    img[y, x] = np.clip(np.asarray(tone) * k, 0, 1)
    img[int(cy), int(cx)] = (0.72, 0.52, 0.18)
    return img


def portrait_06():
    img = hung(sitter("ash", "06"), "06")
    twig = (0.16, 0.10, 0.06)
    for a, b in (((222, 34), (196, 8)), ((210, 22), (214, 8)), ((204, 16), (190, 18)), ((216, 28), (228, 20))):
        line(img, (a[0] + 1, a[1] + 1), (b[0] + 1, b[1] + 1), (0, 0, 0), 0.5)
        line(img, a, b, twig)
    for x, y in ((208, 14), (218, 24), (225, 33)):
        rect(img, x, y, x + 4, y + 2, (0.16, 0.24, 0.10))
        rect(img, x + 1, y + 2, x + 3, y + 3, (0.10, 0.16, 0.07))
    for x, y in ((195, 9), (190, 18), (214, 8), (202, 15), (228, 20)):
        blossom(img, x, y, 3.6)
    return img


def portrait_07():
    @by_pixel
    def shadow(c, x, y):
        m = (np.abs(x - 152) < 124) & (y > 2) & (y < 164)
        m = blur(m.astype(float), S)
        return mul(c, 1.55 - 0.95 * m)
    return hung(sitter("ash", "07", smile=0.55, lips=0.0), "07", on_wall=shadow, wall_tone=(0.20, 0.15, 0.09))


def portrait_08():
    img = hung(sitter("ash", "08"), "08", dy=8)
    r = rng("dust")
    for x in range(87, 218):
        if any(abs(x - g) < 3 for g in (118, 126, 134, 142)):
            continue
        for y in range(9, 14):
            if r.random() < (0.98, 0.95, 0.72, 0.38, 0.14)[y - 9]:
                img[y, x] = img[y, x] * 0.35 + np.array([0.50, 0.48, 0.43]) * r.uniform(0.50, 0.70)
    return img


def portrait_09():
    img = hung(sitter("ash", "09"), "09")
    line(img, (216, 92), (226, 112), (0.55, 0.48, 0.34))
    line(img, (216, 100), (226, 112), (0.55, 0.48, 0.34))
    tag(img, 219, 111, "DUST DAILY.\nDO NOT TURN\nTO THE WALL.")
    return img


def portrait_10():
    return hung(sitter("ash", "10", lips=1.0), "10")


def portrait_11():
    @by_pixel
    def burns(c, x, y):
        r = rng("burn")
        for i in range(9):
            cx, base, h = 96 + i * 14 + r.uniform(-2, 2), 178, r.uniform(13, 22)
            t = np.clip((base - y) / h, 0, 1)
            w = 3.4 * np.sin(np.clip(t, 0, 1) ** 0.6 * np.pi) ** 0.8 + 0.3
            m = (1 - smooth(np.abs(x - cx - np.sin(t * 5 + i)) / np.maximum(w, 0.3), 0.5, 1.5)) * (y < base) * (y > base - h)
            c = mul(c, 1 - 0.93 * m)
            c = mul(c, 1 - 0.40 * spot(x, y, cx, 166, 7, 14, 0.9))
        return c
    img = hung(sitter("ash", "11"), "11", on_wall=burns, dy=-2)
    r = rng("wax")
    for i in range(9):
        x = int(96 + i * 14 + r.integers(-1, 2))
        rect(img, x - 2, 176, x + 3, 180, (0.70, 0.64, 0.48))
        rect(img, x + r.integers(-1, 2), 173, x + 1, 177, (0.62, 0.56, 0.42))
    return img


def portrait_12():
    return hung(sitter("ash", "12", bare_eyes=True), "12")


def portrait_13():
    return hung(sitter("ash", "13", lips=0.45, look=(0.0, 0.35)), "13")


def portrait_14():
    img = hung(sitter("ash", "14"), "14")
    text(img, 101, 137, "L", (0.80, 0.76, 0.66), 0.80)
    text(img, 108, 138, ".", (0.80, 0.76, 0.66), 0.80)
    text(img, 113, 135, "A", (0.80, 0.76, 0.66), 0.80)
    text(img, 121, 137, ".", (0.80, 0.76, 0.66), 0.80)
    r = rng("sign")
    x = 180
    for i in range(22):
        img[int(143 + 2 * np.sin(i * 1.7) * r.uniform(0.3, 1)), x + i] = (0.42, 0.30, 0.17)
    return img


def portrait_15():
    r = rng("glass")
    a = sitter("ash", "15")
    H, W = a.shape[:2]
    y, x = grid(H, W)
    face = faces.person(np.zeros((H, W, 3)), rng("you"), W * 0.83, H * 0.30, H * 0.155, skin=(0.62, 0.62, 0.64), hair=(0.20, 0.20, 0.22),
                        coat=(0.12, 0.13, 0.15), wide=0.4)
    a = 1 - (1 - np.clip(a, 0, 1)) * (1 - np.clip(blur(face, 1.6 * S), 0, 1) * 0.42)
    sheen = smooth(np.sin((x + y * 0.7) / W * 5.2 + 0.7), 0.80, 0.97)
    return hung(np.clip(a + (sheen * 0.045)[..., None], 0, 1), "15")


def portrait_16():
    img = hung(sitter("ash", "16"), "16", dy=17)
    for q in (-1, 1):
        line(img, (152 + q * 3, 8), (152 + q * 34, 21), (0.42, 0.36, 0.24))
        line(img, (152 + q * 3, 9), (152 + q * 34, 22), (0.08, 0.06, 0.04))
    for j in range(-6, 7):
        for i in range(-6, 7):
            d = np.hypot(i, j)
            if d < 6.2:
                k = 0.55 - 0.055 * (i + j) - (0.25 if d > 5.2 else 0)
                y = 7 + j
                if y >= 0:
                    img[y, 152 + i] = np.clip(np.array([0.34, 0.31, 0.29]) * (k + 0.55), 0, 1)
    rect(img, 147, 14, 160, 16, (0, 0, 0), 0.6)
    return img


def portrait_again_00():
    return hung(sitter("ash", "a0", look=(1.0, 0.0)), "a0")


def portrait_again_01():
    return hung(sitter("ash", "a1"), "a1")


# ---- the first member, in dark red

def painting_a_00():
    return plate(hung(sitter("red", "00"), "00"), "No. 41", 156)


def painting_a_01():
    return hung(sitter("red", "01", smile=1.0, sunk=0.9, tired=0.5), "01")


def painting_a_02():
    return plate(hung(sitter("red", "02"), "02"), "IN RESIDENCE", 156)


def painting_a_03():
    return hung(sitter("red", "03", old_mouth=True, smile=0.8), "03")


def painting_a_04():
    img = hung(sitter("red", "04", tears=True), "04")
    tag(img, 107, 145, "KEPT, AND GRATEFUL")
    return img


def painting_a_05():
    def strap(img, g):
        u, v = g["u"], g["v"]
        y0 = 2.02 + 0.05 * u
        m = smooth(v - y0 + 0.13, -0.01, 0.01) * (1 - smooth(v - y0 - 0.13, -0.01, 0.01))
        img = lerp(img, mul(fill(g["H"], g["W"], (0.23, 0.14, 0.075)), np.clip(1.15 - 0.3 * u, 0.5, 1.5) * (0.8 + 0.3 * noise(g["r"], g["H"], g["W"], 5))), m)
        for e in (-0.10, 0.10):
            img = mul(img, 1 - 0.5 * np.exp(-((v - y0 - e) / 0.008) ** 2) * (np.cos(u * 60) > 0))
        b = np.maximum(np.abs(u + 0.42) / 0.17, np.abs(v - y0) / 0.19)
        ring = smooth(b, 0.68, 0.76) * (1 - smooth(b, 0.98, 1.04))
        img = lerp(img, mul(fill(g["H"], g["W"], (0.66, 0.60, 0.48)), np.clip(1.25 - 1.0 * (v - y0 + 0.19) / 0.38, 0.3, 1.3)), ring)
        return lerp(img, fill(g["H"], g["W"], (0.70, 0.64, 0.52)), seg(u, v, (-0.42, 2.02), (-0.24, 2.01), 0.020, 0.3))
    return hung(sitter("red", "05", after=strap, dark=0.45), "05")


def painting_a_06():
    return plate(hung(sitter("red", "06"), "06"), "OUR TWELFTH", 156)


def painting_a_07():
    return hung(sitter("red", "07", big_collar=True), "07")


def painting_a_08():
    return hung(sitter("red", "08", smile=0.95, new_smile=True), "08")


def painting_a_09():
    inner = sitter("red", "09")
    r = rng("wall")
    c = shrink(wall(r), S).copy()
    img = hung(inner, "09")
    tag(img, 212, 60, "THEY ASKED\nNOT TO BE\nVISITED.", lean=True, pad=8)
    f = hung(inner, "09")
    img[:, :218] = f[:, :218]   # behind the frame
    return img


def painting_a_again_00():
    return plate(hung(sitter("red", "x0"), "x0"), "MISS A. WARD", 156)


def painting_a_again_01():
    return hung(sitter("red", "x1"), "x1")


# ---- the second, pale

def painting_b_00():
    return plate(hung(sitter("pale", "00", wide=1.5, sunk=0.7), "00"), "SLEEPS SOUNDLY NOW", 156)


def painting_b_01():
    return hung(sitter("pale", "01", new_smile=True, crack=0.22, keep=lambda g: spot(g["u"], g["v"], 0, 0.45, 0.46, 0.22, 0.2)), "01")


def painting_b_02():
    img = hung(sitter("pale", "02", green=1.0), "02")
    f = img[:, 86:218].copy()
    tag(img, 206, 104, "    TONIC", tone=(0.60, 0.62, 0.40), ink=(0.10, 0.26, 0.13), pad=9)
    img[:, 86:218] = f
    return img


def painting_b_03():
    img = plate(hung(sitter("pale", "03"), "03", dy=-2), "MEMBER NINE", 154)
    return text(img, 152, 167, "only came for the weekend", (0.62, 0.58, 0.50), 0.75, lean=True, wobble=rng("pencil"), center=True)


def painting_b_04():
    def throat(img, g):
        u, v = g["u"], g["v"]
        m = spot(u, v, 0.0, 1.00, 0.44, 0.20, 0.15)
        return lerp(img, mul(fill(g["H"], g["W"], (0.60, 0.50, 0.40)), np.clip(0.95 - 0.55 * u, 0.4, 1.2) * (0.86 + 0.25 * noise(g["r"], g["H"], g["W"], 6, (0.7, 2.6)))), m * 0.80)
    return hung(sitter("pale", "04", crack=0.42, after=throat, keep=lambda g: spot(g["u"], g["v"], 0.0, 1.00, 0.46, 0.22, 0.1)), "04")


def painting_b_05():
    a = sitter("pale", "05", crack=0.26)
    grey = a.mean(2, keepdims=True) * np.array([1.12, 0.94, 0.68])
    return plate(hung(a * 0.45 + grey * 0.55, "05"), "ATLAS SPRINGS\nSANATORIUM, 1908", 156)


def painting_b_06():
    def glow(img, g):
        x, y, H, W = g["x"], g["y"], g["H"], g["W"]
        d = np.hypot((x / W - 0.52) / 0.62, (y / H - 0.34) / 0.55)
        return fill(H, W, (0.05, 0.12, 0.05)) + fill(H, W, (0.30, 0.52, 0.16)) * np.exp(-d ** 2 * 1.6)[..., None] * (0.8 + 0.3 * noise(g["r"], H, W, 40))[..., None]
    return hung(sitter("pale", "06", before=glow), "06")


def painting_b_07():
    inner = sitter("pale", "07")
    f = hung(inner, "07")
    img = f.copy()
    r = rng("letters")
    for x, y, w, h in ((206, 26, 40, 27), (204, 44, 52, 30), (202, 70, 46, 28), (60, 88, 40, 28), (56, 108, 44, 30)):
        rect(img, x + 2, y + 2, x + w + 2, y + h + 2, (0, 0, 0), 0.5)
        t = np.array([0.72, 0.66, 0.52]) * r.uniform(0.82, 1.0)
        img[y:y + h, x:x + w] = t * (0.92 + 0.1 * r.random((h, w, 1)))
        left = x < 100
        ax = x if left else x + w
        for k in range(h):   # torn open along the edge that shows
            n = r.integers(0, 4)
            if left:
                img[y + k, x:x + n] = f[y + k, x:x + n]
            else:
                img[y + k, x + w - n:x + w] = f[y + k, x + w - n:x + w]
        for k in range(3):
            q = r.integers(10, 18)
            a = x + 6 if left else x + w - 8 - q
            rect(img, a, y + 9 + k * 5, a + q, y + 10 + k * 5, (0.18, 0.18, 0.32), 0.7)
        sx = x + 4 if left else x + w - 11
        rect(img, sx, y + 3, sx + 6, y + 8, (0.42, 0.14, 0.12), 0.9)
    img[:, 86:218] = f[:, 86:218]
    return plate(img, "DONATED BY\nTHE FAMILY", 156)


def painting_b_08():
    a = np.clip(sitter("pale", "08"), 0, 1)
    H, W = a.shape[:2]
    y, x = grid(H, W)
    g = blur(a.mean(2), 0.8 * S)
    gy, gx = np.gradient(g)
    edge = np.clip(np.hypot(gx, gy) * 60, 0, 1)
    r = rng("draw")
    paper = mul(fill(H, W, (0.66, 0.59, 0.44)), 0.88 + 0.2 * noise(r, H, W, 20 * S))
    hatch = smooth(np.sin((x + y) / (0.62 * S)), 0.1, 0.6) * smooth(0.10 - g, 0.0, 0.08) * smooth(np.hypot(x / W - 0.52, y / H - 0.62), 0.42, 0.30)
    draw = mul(paper, np.clip(1 - 0.85 * edge - 0.26 * hatch, 0.12, 1))
    m = smooth(x / W + 0.10 * (noise(r, H, W, 12 * S) - 0.5) + 0.06 * np.sin(y / H * 9), 0.47, 0.60)
    return hung(lerp(a, draw, m), "08")


def painting_b_again_00():
    return hung(sitter("pale", "x0", tired=1.0, smile=0.85, wide=-0.2), "x0")


def painting_b_again_01():
    return plate(hung(sitter("pale", "x1"), "x1"), "", 156, least=70)


# ---------------------------------------------------------------- the house on its hill

LBOX = (28, 5, 276, 163)
LIN = (230, 140)
LIT = (0.98, 0.70, 0.27)


def house(name, light=1.0, tower=(0.060, 0.048, 0.046), figure=None, child=False, wear=1.0, steps=False, watchers=False, only=None,
          near=False, at_edge=False):
    r = rng("painting_c")
    W, H = LIN[0] * S, LIN[1] * S
    y, x = grid(H, W)
    X, Y = x / S, y / S          # small pixels inside the frame
    t = y / H
    sky = lerp(fill(H, W, (0.165, 0.200, 0.255)), fill(H, W, (0.70, 0.50, 0.29)), smooth(t, 0.02, 0.60))
    cl = fbm(r, H, W, 34 * S, 5, (0.45, 2.4))
    sky = lerp(sky, fill(H, W, (0.13, 0.135, 0.165)), smooth(cl, 0.42, 0.9) * 0.78)
    sky = lerp(sky, fill(H, W, (0.86, 0.62, 0.36)), smooth(cl, 0.42, 0.30) * smooth(t, 0.25, 0.55) * 0.55)
    img = sky * light
    for k, (base, tone) in enumerate((((0.53), (0.20, 0.205, 0.22)), ((0.57), (0.135, 0.150, 0.145)))):
        far = base + 0.028 * np.sin(X / 23 + k * 2) + 0.012 * np.sin(X / 7 + k) + 0.012 * noise(r, H, W, 4 * S)
        img = lerp(img, mul(fill(H, W, tone), 0.8 + 0.4 * cl), smooth(t - far, -0.004, 0.006))
    # Broad and flat on top: the wings and the tower stand on it too, from one end to the other
    hill = 0.655 - 0.205 * np.exp(-((X - 155) / 72) ** 6) + 0.008 * noise(r, H, W, 5 * S)
    gr = fbm(r, H, W, 9 * S, 5, (1.6, 0.7))
    ground = mul(fill(H, W, (0.185, 0.185, 0.085)), (0.42 + 0.95 * gr) * np.clip(1.25 - 0.55 * (t - 0.45) / 0.55, 0.5, 1.3))
    blades = noise(r, H, W, 3, (3.0, 0.6))
    ground = ground + (np.clip(blades - 0.72, 0, 1) * 0.35)[..., None] * np.array([0.42, 0.36, 0.17])
    img = lerp(img, ground, smooth(t - hill, -0.003, 0.004))

    dark = np.array([0.082, 0.064, 0.058])
    top = H / S

    def box(a, b, c, d, tone=dark, side=0.0):
        nonlocal img
        m = (X >= a) & (X <= c) & (Y >= b) & (Y <= d)
        f = mul(fill(H, W, tone), np.clip(1.25 - 0.9 * (X - a) / max(c - a, 1) * 0.5, 0.5, 1.4) * (0.9 + 0.2 * (np.sin(Y * 2 * np.pi / 2.2) > 0.4)))
        img = np.where(m[..., None], f, img)

    def roof(a, c, y0, peak, tone=(0.050, 0.043, 0.050)):
        nonlocal img
        mid = (a + c) / 2
        h = (y0 - peak) * (1 - np.abs(X - mid) / ((c - a) / 2))
        m = (np.abs(X - mid) <= (c - a) / 2) & (Y <= y0) & (Y >= y0 - h)
        lit = np.where(X < mid, 1.7, 0.75)
        img = np.where(m[..., None], mul(fill(H, W, tone), lit * (0.85 + 0.25 * (np.sin(Y * 2 * np.pi / 1.8) > 0))), img)

    def window(a, b, on=True, w=3, h=5, tone=LIT):
        nonlocal img
        m = (X >= a) & (X < a + w) & (Y >= b) & (Y < b + h)
        if on:
            halo = np.exp(-(((X - a - w / 2) / 4.5) ** 2 + ((Y - b - h / 2) / 5.0) ** 2))
            img = img + halo[..., None] * np.array([0.20, 0.115, 0.03])
        img = np.where(m[..., None], np.asarray(tone if on else (0.10, 0.11, 0.135)), img)
        bar = m & ((np.abs(X - a - w / 2) < 0.34) | (np.abs(Y - b - h * 0.45) < 0.34))
        img = np.where(bar[..., None], np.asarray(tone if on else (0.1, 0.1, 0.1)) * 0.45, img)

    # wings, main block, tower
    box(116, 51, 182, 68)
    for a, c, y0, p in ((114, 138, 51, 42), (160, 184, 51, 42)):
        roof(a, c, y0, p)
    m = (X > 136) & (X < 162) & (Y > 44.5) & (Y < 51.5)
    img = np.where(m[..., None], mul(fill(H, W, (0.055, 0.047, 0.055)), 1.0 + 0.4 * (np.sin(Y * 3.4) > 0)), img)
    box(139, 47, 159, 68, (0.095, 0.074, 0.066))
    roof(137, 161, 47, 36)
    for cx in (124, 171):
        box(cx, 36, cx + 3, 47, (0.070, 0.050, 0.045))
    box(186, 33, 197, 69, tower)
    mid = 191.5
    h = np.clip((Y - 9) / 25, 0, 1)
    img = np.where(((np.abs(X - mid) <= 7.0 * h) & (Y > 9) & (Y < 34))[..., None], mul(fill(H, W, np.asarray(tower) * 0.9), np.where(X < mid, 1.6, 0.8)), img)
    line_ = (np.abs(X - mid) < 0.4) & (Y > 4) & (Y < 11) | ((np.abs(Y - 6.5) < 0.4) & (np.abs(X - mid) < 1.6))
    img = np.where(line_[..., None], np.asarray(tower), img)
    box(184, 60, 188, 69, dark)
    porch = (X > 143) & (X < 155) & (Y > 59) & (Y < 60.4)
    img = np.where(porch[..., None], np.array([0.17, 0.13, 0.10]), img)
    spots = {"a": (119, 54), "b": (126, 54), "c": (164, 54), "d": (171, 54), "e": (142, 50), "f": (147.5, 50), "g": (153, 50),
             "h": (119, 62), "i": (126, 62), "j": (164, 62), "k": (171, 62), "t": (190, 37), "u": (190, 49)}
    on = only if only is not None else "abdfgjt"
    for k, (a, b) in spots.items():
        window(a, b, k in on)
    window(147.5, 61, "door" in (only or []) or only is None, 3, 7, (0.62, 0.38, 0.14))
    ink = np.array([0.03, 0.02, 0.02])
    if figure:
        a, b = spots[figure]
        m = (np.abs(X - a - 1.5) < 0.62) & (Y > b + 1.0) & (Y < b + 5) | (np.hypot(X - a - 1.5, Y - b - 1.1) < 0.7)
        img = np.where(m[..., None], ink, img)
    if child:
        a, b = spots["f"]
        m = (np.abs(X - a - 1.5) < 0.55) & (Y > b + 1.7) & (Y < b + 3.9) | (np.hypot(X - a - 1.5, Y - b - 1.3) < 0.55)
        img = np.where(m[..., None], np.array([0.96, 0.95, 0.92]), img)
        m = (np.abs(np.abs(X - a - 1.5) - 0.42) < 0.3) & (Y > b + 4.0) & (Y < b + 4.75)
        img = np.where(m[..., None], np.array([0.96, 0.95, 0.92]), img)

    # Where the walls meet the hill: their shadow on the grass, and the grass grown up against them
    under = np.clip((Y - 67.0) / 1.2, 0, 1) * np.exp(-np.clip(Y - 68.4, 0, 99) / 2.6) * (X > 114.5) * (X < 199.5)
    img = mul(img, 1 - 0.55 * under)
    tuft = 67.4 - 1.5 * noise(rng("house_tufts"), H, W, 2, (0.35, 6.0)) + 0.9 * (X > 184)
    img = np.where(((Y > tuft + 1.0) & (Y < 70.2) & (X > 114.5) & (X < 198.5))[..., None], ground * 0.62, img)

    # The road, from the door to the bottom of the frame
    yy = np.clip((Y - 68) / (top - 68), 0, 1)
    mid = 149 - 26 * np.sin(yy * 3.3) * (0.35 + yy) - 34 * yy ** 2
    half = (1.0 + 11.0 * yy ** 1.5) * (0.85 + 0.35 * wear)
    m = (1 - smooth(np.abs(X - mid) / half, 0.86, 1.08)) * (Y > 67.5)
    rd = mul(fill(H, W, (0.43, 0.34, 0.215)), 0.62 + 0.55 * noise(r, H, W, 5 * S, (0.6, 2.0)))
    for q in (-0.45, 0.45):
        rd = mul(rd, 1 - 0.38 * wear * np.exp(-((X - mid - q * half) / (0.13 * half + 0.2)) ** 2))
    img = lerp(img, rd, m)
    edge = np.exp(-((np.abs(X - mid) - half * 1.05) / (0.5 + 0.9 * yy)) ** 2) * (Y > 68)
    img = mul(img, 1 - 0.35 * edge)

    # Trees on the left, and one leaning in on the right
    trees = [(14, 122, 60), (30, 112, 50), (45, 118, 56), (62, 106, 40), (76, 101, 30), (88, 97, 21), (222, 126, 58), (211, 108, 32)]
    if near:
        trees += [(4, 146, 120), (226, 150, 118)]
    for cx, base, h in trees:
        w = h * 0.30
        n = noise(r, H, W, 5 * S)
        d = np.full((H, W), 9.0)
        for k in range(6):
            ox, oy = r.uniform(-0.7, 0.7) * w, -h * r.uniform(0.35, 0.92)
            d = np.minimum(d, np.hypot((X - cx - ox) / (w * r.uniform(0.55, 0.85)), (Y - base - oy) / (h * r.uniform(0.18, 0.28))))
        crown = 1 - smooth(d + 0.55 * (n - 0.5), 0.86, 1.04)
        leaf = mul(fill(H, W, (0.070, 0.078, 0.048)), 0.55 + 0.9 * noise(r, H, W, 2 * S) * np.clip(1.4 - 0.9 * (X - cx + w) / (2 * w), 0.4, 1.4))
        trunk = (np.abs(X - cx - 0.4 * np.sin(Y / 5)) < 0.9 + h * 0.012) & (Y > base - h * 0.55) & (Y < base + 1)
        img = np.where(trunk[..., None], np.array([0.045, 0.035, 0.030]), img)
        img = lerp(img, leaf, crown)
        img = mul(img, 1 - 0.40 * spot(X, Y, cx + 6, base + 1, w * 1.2, 2.6, 0.8))
    if watchers:
        for i in range(11):
            a, b = 20 + i * 7.6 + r.uniform(-1, 1), 125 - i * 2.35 + r.uniform(-0.6, 0.6)
            h = 7.6 - i * 0.30
            m = (np.abs(X - a) < 0.95 - 0.03 * i) & (Y > b - h) & (Y < b) | (np.hypot(X - a - 0.25, Y - b + h) < 1.05 - 0.03 * i)
            img = np.where(m[..., None], ink, img)
    if steps:
        k, yk = 0, 137.0
        while yk > 71:
            q = (yk - 68) / (top - 68)
            mx = 149 - 26 * np.sin(q * 3.3) * (0.35 + q) - 34 * q ** 2 + (1 if k % 2 else -1) * (0.5 + 2.2 * q)
            m = spot(X, Y, mx, yk, 0.55 + 1.2 * q, 0.55 + 1.9 * q, 0.2)
            img = lerp(img, fill(H, W, (0.09, 0.06, 0.045)), m * 0.9)
            yk -= 1.6 + 4.6 * q
            k += 1
    if at_edge:   # somebody on the road, only just in the picture
        mx = 149 - 26 * np.sin(3.3) * 1.35 - 34 + 3
        m = spot(X, Y, mx, 134.6, 1.7, 2.0, 0.1) + (np.abs(X - mx) < 2.5) * (Y > 136.4)
        img = np.where((m > 0.5)[..., None], ink, img)
    return varnish(img, rng("cv"), 0.10, dark=0.50)


def hill(name, words=None, **kw):
    img = hung(house(name, **kw), name, box=LBOX)
    return plate(img, words, 159) if words else img


def painting_c_00(): return hill("00", figure="g")
def painting_c_01(): return hill("01", steps=True)
def painting_c_02(): return hill("02", near=True, only="i")
def painting_c_03(): return hill("03", tower=(0.020, 0.026, 0.050))
def painting_c_04(): return hill("04", watchers=True)
def painting_c_05(): return hill("05", light=1.55)
def painting_c_06(): return hill("06", child=True)
def painting_c_07(): return hill("07", at_edge=True)
def painting_c_08(): return hill("08", "HOME BY DARK")
def painting_c_again_00(): return hill("x0")
def painting_c_again_01(): return hill("x1", wear=1.9)


# ---------------------------------------------------------------- papers, where they fell

INK = (0.15, 0.13, 0.15)
BLUE = (0.14, 0.18, 0.40)
CREAM = (0.80, 0.75, 0.61)
LEAD = (0.33, 0.32, 0.33)


def boards(name="boards"):
    """The floor they lie on, under a lamp that hangs somewhere to the left."""
    r = rng(name)
    H, W = HIGH * S, WIDE * S
    y, x = grid(H, W)
    row = np.floor(y / (30 * S))
    tone = np.array([0.86, 1.10, 0.95, 1.05, 0.80, 1.0, 0.9])[(row.astype(int)) % 7]
    grain = noise(r, H, W, 7, (0.35, 9.0)) * 0.6 + fbm(r, H, W, 50, 4, (0.3, 3)) * 0.5
    img = mul(fill(H, W, (0.215, 0.130, 0.072)), tone * (0.55 + 0.70 * grain))
    gap = np.abs((y % (30 * S)) - 0) < 1.1 * S
    img = np.where(gap[..., None], img * 0.18, img)
    for k in range(6):
        jx = (r.uniform(0.1, 0.9) * W)
        img = np.where(((np.abs(x - jx) < 0.7 * S) & (row == k))[..., None], img * 0.25, img)
        for q in (-5, 5):
            img = lerp(img, fill(H, W, (0.05, 0.04, 0.035)), spot(x / S, y / S, jx / S + q, 30 * k + 6, 1.1, 1.1, 0.2))
    return mul(img, np.clip(1.30 - 1.05 * np.hypot((x / W - 0.42) * 1.1, (y / H - 0.42) * 0.95), 0.25, 1.3))


def sheet(img, x, y, w, h, tone=CREAM, turn=0.0, seed="s", crease=(), foot=False, torn=0):
    """A sheet of paper on the large picture (small pixels). `turn` in degrees; written on only when it lies straight."""
    H, W = img.shape[:2]
    yy, xx = grid(H, W)
    r = rng(seed)
    cx, cy = (x + w / 2) * S, (y + h / 2) * S
    a = np.radians(turn)
    u = ((xx - cx) * np.cos(a) + (yy - cy) * np.sin(a)) / S
    v = (-(xx - cx) * np.sin(a) + (yy - cy) * np.cos(a)) / S
    e = np.minimum(w / 2 - np.abs(u), h / 2 - np.abs(v)) + (torn * (noise(r, H, W, 4 * S) - 0.5) if torn else 0.25 * (noise(r, H, W, 3 * S) - 0.5))
    m = smooth(e, -0.15, 0.25)
    sh = blur(m, 2.2 * S)
    sh = np.roll(np.roll(sh, int(2.0 * S), 0), int(1.4 * S), 1)
    img = mul(img, 1 - 0.62 * sh * (1 - m))
    p = mul(fill(H, W, tone), 0.84 + 0.20 * fbm(r, H, W, 40 * S, 5))
    p = mul(p, 0.80 + 0.20 * smooth(e, 0, 7))
    for t in crease:
        d = (v - (t - 0.5) * h) if t > 0 else (u + (t + 0.5) * w)
        p = mul(p, 1 - 0.20 * np.exp(-(d / 0.5) ** 2) + 0.12 * np.exp(-((d - 1.0) / 0.6) ** 2))
    if foot:   # somebody walked on it
        fx, fy = u - w * 0.31, v - h * 0.06
        s1 = spot(fx, fy, 0, -16, 11, 19, 0.15) + spot(fx, fy, -1, 18, 8.5, 9, 0.15)
        s1 = np.clip(s1, 0, 1) * (0.35 + 0.65 * (np.sin(fy * 1.9) > -0.2)) * (0.5 + 0.7 * noise(r, H, W, 3 * S))
        p = mul(p, 1 - 0.34 * np.clip(s1, 0, 1))
    k = np.clip(1.20 - 0.75 * np.hypot((xx / W - 0.42) * 1.1, (yy / H - 0.42) * 0.9), 0.45, 1.2)
    return lerp(img, mul(p, k), m)


def rule(img, x, y, w, ink=INK, a=0.35):
    return rect(img, x, y, x + w, y + 1, ink, a)


def scrawl(img, r, x, y, w, ink=INK, a=0.55):
    """A line too small to read: words, not a bar."""
    cx = x
    while cx < x + w - 3:
        n = int(min(r.integers(4, 15), x + w - cx))
        for i in range(n):
            if r.random() < 0.82:
                k = int(r.integers(0, 3))
                img[y + k, cx + i] = img[y + k, cx + i] * (1 - a) + np.asarray(ink) * a
                if r.random() < 0.35:
                    img[y + (k + 1) % 3, cx + i] = img[y + (k + 1) % 3, cx + i] * (1 - a) + np.asarray(ink) * a
        cx += n + 3
    return img


def under(*sheets, floor="boards"):
    """The floor with some loose sheets under the one that can be read."""
    img = boards(floor)
    for i, k in enumerate(sheets):
        img = sheet(img, *k[:4], turn=k[4], tone=k[5] if len(k) > 5 else np.asarray(CREAM) * 0.86, seed="u%d" % i)
    return img


def paper_00():
    big = under((20, 30, 96, 134, -13), (196, 12, 96, 134, 9))
    big = sheet(big, 34, 8, 118, 164, seed="a")
    big = sheet(big, 158, 14, 118, 164, seed="b")
    img = shrink(big, S).copy()
    r = rng("names")
    names = ["Ward, A.", "Tull, J.", "Marsh, E.", "Coyle, P.", "Lunt, R.", "Haines, D.", "Orr, M.", "Pell, S.", "Voss, C.", "Kemp, L.", "Rudd, T."]
    rooms = ["4", "4", "6", "7", "7", "9", "11", "12", "12", "14", "15"]
    text(img, 42, 15, "RESIDENTS", INK, 0.85, wobble=r)
    text(img, 116, 15, "ROOM", INK, 0.85, wobble=r)
    rule(img, 42, 25, 102)
    for i, (n, q) in enumerate(zip(names, rooms)):
        text(img, 42, 29 + i * 12, n, INK, 0.82, wobble=r)
        text(img, 124, 29 + i * 12, q, INK, 0.82, wobble=r)
    text(img, 166, 21, "RESIDENTS", INK, 0.85, wobble=r)
    text(img, 240, 21, "ROOM", INK, 0.85, wobble=r)
    rule(img, 166, 31, 102)
    for i in range(11):
        rule(img, 166, 44 + i * 12, 64, a=0.30)
        text(img, 248, 35 + i * 12, str(16 + i), INK, 0.82, wobble=r)
    return img


def paper_01():
    big = under((36, 26, 112, 140, -11), (168, 18, 112, 140, 8), (60, 12, 112, 150, -4), (134, 14, 112, 150, 4))
    big = sheet(big, 86, 6, 132, 168, seed="c", tone=(0.82, 0.77, 0.64))
    img = shrink(big, S).copy()
    r = rng("service")
    text(img, 152, 14, "ORDER OF SERVICE", INK, 0.88, center=True)
    text(img, 152, 26, "THE QUIET HOUR", INK, 0.88, center=True)
    rule(img, 122, 37, 60)
    for i in range(4):
        scrawl(img, r, 98, 45 + i * 7, 108)
    text(img, 152, 80, "SIT STILL", INK, 0.95, center=True)
    text(img, 152, 91, "AND BE KEPT", INK, 0.95, center=True)
    for k in range(2):
        for i in range(74):
            img[102 + k + int(1.2 * np.sin(i / 9)), 115 + i] = (0.52, 0.13, 0.11)
    for i in range(8):
        scrawl(img, r, 98, 112 + i * 7, 108 if i % 4 != 3 else 60)
    return img


def paper_02():
    big = under((10, 24, 100, 140, -8, (0.70, 0.72, 0.58)), (200, 20, 100, 140, 10, (0.74, 0.70, 0.55)), (24, 60, 110, 110, 5))
    big = sheet(big, 72, 6, 160, 168, seed="o", tone=(0.79, 0.77, 0.61))
    img = shrink(big, S).copy()
    r = rng("order")
    text(img, 152, 13, "PERENNIAL BIOSCIENCES", (0.10, 0.36, 0.34), 0.9, center=True)
    text(img, 152, 25, "TONIC, BY POST", (0.10, 0.36, 0.34), 0.9, center=True)
    for i, (a, b) in enumerate((("NAME", "Mrs. D. Pruitt"), ("TOWN", "Duluth, Minn."), ("BOTTLES", "12"), ("BEFORE", "6"))):
        y = 43 + i * 17
        text(img, 82, y, a, INK, 0.75)
        rule(img, 128, y + 9, 94)
        text(img, 132, y, b, BLUE, 0.9, lean=True, wobble=r)
    text(img, 82, 116, "REMARKS", INK, 0.75)
    for i in range(3):
        rule(img, 82, 139 + i * 12, 140)
    text(img, 88, 130, "PLEASE SEND MORE", BLUE, 0.95, lean=True, wobble=r)
    return img


def paper_03():
    big = boards()
    spots_ = [(8, 10, -9), (178, 4, 7), (20, 96, 6), (190, 88, -7), (96, 100, 3), (92, -6, -3)]
    for i, (x, y, t) in enumerate(spots_):
        big = sheet(big, x, y, 118, 84, turn=t, seed="d%d" % i, tone=np.asarray(CREAM) * (0.84 + 0.03 * i))
    big = sheet(big, 56, 44, 192, 92, seed="dm", tone=(0.84, 0.79, 0.66), crease=(0.5,))
    img = shrink(big, S).copy()
    r = rng("dear")
    text(img, 70, 58, "Dear Mother,", BLUE, 0.92, lean=True, wobble=r)
    text(img, 84, 76, "I am sleeping well.", BLUE, 0.92, lean=True, wobble=r)
    for j in range(-3, 4):   # where the pen was held still
        for i in range(-3, 4):
            if np.hypot(i, j) < 2.9 + r.uniform(-0.6, 0.3):
                img[99 + j, 84 + i] = np.asarray(BLUE) * 0.8
    return img


def paper_04():
    big = under((30, 20, 112, 146, -8, (0.17, 0.18, 0.28)), (180, 16, 104, 146, 7, (0.72, 0.70, 0.64)))
    big = sheet(big, 82, 6, 142, 168, seed="cc", tone=(0.75, 0.73, 0.68))
    img = shrink(big, S).copy()
    r = rng("carbon")
    pale = (0.30, 0.33, 0.50)
    for i in range(20):
        y = 14 + i * 8
        if i in (3, 4, 13, 14):
            continue
        for k in range(1):
            scrawl(img, r, 94, y, 118 if i % 5 != 4 else 70, pale, 0.20)
    text(img, 100, 39, "FATHER SAYS", pale, 0.72, wobble=r, skip=0.10)
    text(img, 94, 119, "FATHER DID NOT SAY", pale, 0.66, wobble=r, skip=0.14)
    return img


def signature(img, r, x, y, t, ink=BLUE):
    """Somebody's name (t = 0) on its way to being his (t = 1): the same hand, taught another."""
    def own(k):
        return np.array([k * 74, 3.2 * np.sin(k * 34) * (1 - 0.4 * k) + 1.5 * np.sin(k * 9)])

    def his(k):
        big = np.exp(-((k - 0.06) / 0.07) ** 2)
        return np.array([k * 92 - 9 * big, -13 * big + 2.6 * np.sin(k * 52) * (k < 0.80) + (np.clip(k - 0.80, 0, 1) * -36 if k > 0.8 else 0) + 5 * np.sin(k * 3.1)])
    last = None
    for i in range(260):
        k = i / 259
        p = own(k) * (1 - t) + his(k) * t
        q = (x + p[0], y + p[1])
        if last is not None:
            line(img, last, q, ink, 0.55)
        last = q
    if t > 0.6:
        for i in range(int(84 * t)):
            img[int(y + 9 - i * 0.05 + 1.5 * np.sin(i / 13)), int(x + 4 + i)] = np.asarray(ink)
    return img


def paper_05():
    big = under((14, 30, 100, 134, -10), (196, 16, 100, 134, 8))
    big = sheet(big, 40, 8, 110, 164, seed="s1")
    big = sheet(big, 156, 8, 116, 164, seed="s2")
    img = shrink(big, S).copy()
    r = rng("sig")
    for i in range(7):
        signature(img, r, 52, 28 + i * 21, i / 13.0)
    for i in range(7):
        signature(img, r, 168, 28 + i * 21, min((i + 7) / 12.0, 1.0))
    return img


def paper_again_00():
    big = under((16, 26, 104, 140, -9), (190, 20, 104, 140, 7))
    big = sheet(big, 76, 6, 152, 168, seed="t")
    img = shrink(big, S).copy()
    r = rng("gives out")
    for i in range(9):
        scrawl(img, r, 88, 15 + i * 7, 128 if i % 4 != 3 else 80, INK, 0.60)
    text(img, 88, 80, "and the rest of", INK, 0.55, wobble=r, skip=0.12)
    text(img, 88, 92, "them wer", INK, 0.30, wobble=r, skip=0.30)
    for i, t in enumerate(("were awake the whole", "time. We only had to", "ask them. Nobody had", "asked them.")):
        text(img, 90, 110 + i * 14, t, BLUE, 0.92, lean=True, wobble=r)
    return img


def note_00():
    big = sheet(boards("b2"), 44, 28, 216, 122, seed="n0", tone=(0.76, 0.71, 0.57), torn=3, foot=True, crease=(0.36, 0.70, -0.4))
    img = shrink(big, S).copy()
    r = rng("n0")
    for i, t in enumerate(("If they offer you a chair,", "stay on your feet.")):
        text(img, 66, 66 + i * 20, t, LEAD, 0.92, lean=True, wobble=r)
    return img


def note_01():
    big = sheet(boards("b2"), 92, 6, 122, 166, seed="n1", tone=(0.83, 0.79, 0.67), crease=(0.5,))
    img = shrink(big, S).copy()
    for i in range(9):
        rule(img, 100, 30 + i * 16, 106, (0.30, 0.40, 0.60), 0.35)
    for i, t in enumerate(("candles", "lamp oil", "soap", "", "", "", "shoes,", "child's, white")):
        text(img, 108, 22 + i * 16, t, BLUE, 0.95, lean=True)
    return img


def note_02():
    big = sheet(boards("b2"), 48, 24, 208, 128, seed="n2", tone=(0.80, 0.74, 0.60), crease=(0.5, -0.33, -0.67))
    img = shrink(big, S).copy()
    r = rng("n2")
    text(img, 72, 62, "Come to the orchard.", BLUE, 0.92, lean=True, wobble=r)
    text(img, 72, 98, "I've stopped taking it.", BLUE, 0.92, lean=True, wobble=r)
    return img


def note_03():
    big = sheet(boards("b2"), 60, 32, 184, 112, seed="n3", tone=(0.80, 0.76, 0.64), torn=1.5)
    img = shrink(big, S).copy()
    r = rng("n3")
    text(img, 78, 54, "Sorry about the noise.", INK, 0.92, lean=True, wobble=r)
    text(img, 78, 78, "It won't be for much", INK, 0.92, lean=True, wobble=r)
    text(img, 78, 92, "longer.", INK, 0.92, lean=True, wobble=r)
    return img


def note_again_00():
    big = sheet(boards("b2"), 86, 50, 132, 78, seed="n4", tone=(0.82, 0.78, 0.66), crease=(0.5,))
    img = shrink(big, S).copy()
    return text(img, 152, 84, "Quietly.", INK, 0.95, lean=True, center=True)


def big_text(img, cx, y, words, ink, k=2, a=0.9):
    x = cx - width(words) * k // 2
    for c in words:
        g = GLYPHS.get(c)
        if g is None:
            x += 4 * k
            continue
        for j, bits in enumerate(g):
            for i, b in enumerate(bits):
                if b == "#":
                    rect(img, x + i * k, y + j * k, x + i * k + k, y + j * k + k, ink, a)
        x += (len(g[0]) + 1) * k
    return img


def press(name, head, second, tone=(0.73, 0.69, 0.56), sheets=()):
    big = under(*sheets, floor="b2")
    big = sheet(big, 62, 4, 180, 172, seed=name, tone=tone, crease=(0.5,), torn=1.0)
    img = shrink(big, S).copy()
    big_text(img, 152, 11, head, INK, 2, 0.88)
    rule(img, 70, 28, 164, a=0.8)
    rule(img, 70, 30, 164, a=0.5)
    if second:
        text(img, 152, 34, second, INK, 0.88, center=True)
        rule(img, 70, 45, 164, a=0.5)
    return img


def newspaper_00():
    img = press("np0", "THE COURIER", "ATLAS CITY")
    r = rng("np0")
    floor = shrink(boards("b2"), S)
    for i in range(17):
        scrawl(img, r, 72, 51 + i * 7, 46, INK, 0.5)
        if not 50 < 51 + i * 7 < 124:
            scrawl(img, r, 124, 51 + i * 7, 50, INK, 0.5)
            scrawl(img, r, 182, 51 + i * 7, 50, INK, 0.5)
    img[52:122, 124:232] = floor[52:122, 124:232] * 0.80
    rect(img, 124, 52, 232, 55, (0, 0, 0), 0.55)
    rect(img, 124, 52, 126, 122, (0, 0, 0), 0.45)
    return img


def newspaper_01():
    img = press("np1", "THE GAZETTE", "THE SOCIETY PAGE")
    text(img, 152, 47, "GARDEN PARTY AT THE QUIET HOUR", INK, 0.88, center=True)
    H, W = 74 * S, 156 * S
    y, x = grid(H, W)
    r = rng("party")
    g = 0.60 + 0.16 * noise(r, H, W, 12 * S) - 0.18 * (y / H)
    g = np.where(y > 0.62 * H, 0.38 + 0.2 * noise(r, H, W, 3 * S), g)
    ph = np.dstack([g, g, g])
    for row, (n, cy, s) in enumerate(((7, 0.42, 0.105), (6, 0.66, 0.125))):
        for i in range(n):
            cx = (i + 0.6 + 0.4 * row) / (n + 0.35) * W
            v = r.uniform(0.75, 1.1)
            ph = faces.person(ph, rng("g%d%d" % (row, i)), cx, cy * H, s * H, skin=np.array([0.72] * 3) * v, hair=np.array([r.uniform(0.06, 0.45)] * 3),
                              coat=np.array([r.uniform(0.05, 0.45)] * 3), smile=1.0, sunk=0.5, long=bool(r.random() < 0.4))
    ph = np.clip(shrink(ph, S), 0, 1).mean(2)
    yy, xx = grid(*ph.shape)
    dots = 0.5 + 0.5 * ((xx + yy) % 2)
    ph = np.clip(ph * 1.15 + 0.10 * (dots - 0.75), 0, 1)
    img[60:134, 74:230] = np.array([0.10, 0.095, 0.09]) + ph[..., None] * np.array([0.64, 0.60, 0.49])
    for i in range(5):
        for a in (72, 128, 184):
            scrawl(img, r, a, 139 + i * 7, 48, INK, 0.5)
    return img


def newspaper_02():
    img = press("np2", "THE COURIER", None, tone=(0.66, 0.62, 0.46))
    r = rng("cross")
    H, W = img.shape[:2]
    y, x = grid(H, W)
    f = noise(r, H, W, 16)   # it was round a bottle, and the bottle leaked
    st = spot(x, y, 196, 128, 40, 34, 0.35)
    img = mul(img, 0.72 + 0.46 * f)
    img = lerp(img, img * np.array([0.74, 0.92, 0.62]), st * 0.9)
    cell, ox, oy = 11, 77, 36
    grid_ = {}
    words = [(0, 2, 1, 0), (2, 0, 0, 1), (2, 0, 1, 0), (7, 4, 1, 0), (9, 2, 0, 1), (5, 6, 1, 0), (5, 6, 0, 1), (3, 8, 1, 0), (7, 4, 0, 1), (1, 10, 1, 0), (8, 10, 1, 0)]
    for a, b, dx, dy in words:
        for i, c in enumerate("SLEEP"):
            p = (a + dx * i, b + dy * i)
            assert grid_.get(p, c) == c
            grid_[p] = c
    for j in range(11):
        for i in range(13):
            x0, y0 = ox + i * cell, oy + j * cell
            rect(img, x0, y0, x0 + cell, y0 + cell, INK, 0.75)
            if (i, j) in grid_:
                rect(img, x0 + 1, y0 + 1, x0 + cell, y0 + cell, (0.70, 0.67, 0.55), 0.95)
                text(img, x0 + 3, y0 + 2, grid_[(i, j)], BLUE, 0.95, wobble=r)
    rect(img, ox + 13 * cell, oy, ox + 13 * cell + 1, oy + 11 * cell + 1, INK, 0.75)
    rect(img, ox, oy + 11 * cell, ox + 13 * cell, oy + 11 * cell + 1, INK, 0.75)
    return img


def newspaper_again_00():
    img = press("np3", "THE COURIER", "ATLAS CITY", tone=(0.70, 0.66, 0.52))
    r = rng("np3")
    floor = shrink(boards("b2"), S)
    for i in range(17):
        for a in (72, 128, 184):
            scrawl(img, r, a, 51 + i * 7, 48, INK, 0.5)
    img[58:114, 74:178] = floor[58:114, 74:178] * 0.80
    rect(img, 74, 58, 178, 61, (0, 0, 0), 0.55)
    rect(img, 74, 58, 76, 114, (0, 0, 0), 0.45)
    return img


def clipboard(name, sheets=1):
    H, W = HIGH * S, WIDE * S
    y, x = grid(H, W)
    r = rng(name)
    big = boards("b2")
    big = sheet(big, 72, 2, 160, 176, seed="cb", tone=(0.30, 0.19, 0.10))
    for k in range(sheets - 1, -1, -1):
        big = sheet(big, 80 + k * 2, 14 + k * 2, 144, 158, seed="cs%d" % k, tone=np.array([0.80, 0.78, 0.69]) * (1 - 0.06 * k))
    X, Y = x / S, y / S
    m = (np.abs(X - 152) < 26) & (Y > 5) & (Y < 18)
    big = np.where(m[..., None], mul(fill(H, W, (0.50, 0.50, 0.48)), np.clip(1.35 - (Y - 5) / 13 * 0.9, 0.3, 1.4) * (0.9 + 0.2 * noise(r, H, W, 3, (0.5, 5)))), big)
    return shrink(big, S).copy()


def trace(img, x0, y0, w, h, f, ink=(0.62, 0.14, 0.12)):
    for i in range(0, w + 1, 6):
        rect(img, x0 + i, y0, x0 + i + 1, y0 + h, (0.45, 0.55, 0.52), 0.35)
    for j in range(0, h + 1, 6):
        rect(img, x0, y0 + j, x0 + w + 1, y0 + j + 1, (0.45, 0.55, 0.52), 0.35)
    last = None
    for i in range(w + 1):
        p = (x0 + i, y0 + f(i / w) * h)
        if last:
            line(img, last, p, ink)
        last = p
    return img


def chart_00():
    img = clipboard("c0", 4)
    text(img, 90, 23, "SLEEP, NIGHTS 1 TO 40", INK, 0.85)
    wave = lambda k: 0.5 + 0.34 * np.sin(k * 26) * np.exp(-k * 1.2)
    trace(img, 88, 36, 126, 36, wave)
    trace(img, 88, 80, 126, 36, lambda k: 0.5 + 0.34 * 0.3 * np.sin(26 + k * 26) * max(0, 1 - k * 3.2))
    trace(img, 88, 124, 126, 36, lambda k: 0.5)
    return img


def chart_01():
    img = clipboard("c1", 1)
    r = rng("c1")
    text(img, 88, 23, "HOURS SLEPT", INK, 0.85)
    text(img, 170, 23, "MOOD", INK, 0.85)
    rule(img, 86, 33, 132, a=0.6)
    for i in range(11):
        rule(img, 86, 46 + i * 12, 132, a=0.22)
        text(img, 116, 37 + i * 12, "0", BLUE, 0.92, wobble=r)
        text(img, 162, 37 + i * 12, "GRATEFUL", BLUE, 0.92, wobble=r)
    rect(img, 158, 24, 159, 168, INK, 0.4)
    return img


def chart_02():
    img = clipboard("c2", 1)
    r = rng("c2")
    text(img, 88, 23, "NAME", INK, 0.85)
    rule(img, 118, 32, 98)
    trace(img, 88, 42, 126, 30, lambda k: 0.5 + 0.30 * np.sin(k * 21) * (0.4 + 0.6 * np.sin(k * 5) ** 2))
    for i in range(3):
        scrawl(img, r, 88, 80 + i * 7, 120)
    for i, t in enumerate(("she asked me what", "year it was, and I", "had to go and look")):
        text(img, 90, 110 + i * 15, t, BLUE, 0.92, lean=True, wobble=r)
    return img


def chart_again_00():
    img = clipboard("c3", 2)
    text(img, 90, 23, "SLEEP", INK, 0.85)
    for k in range(3):
        trace(img, 88, 36 + 44 * k, 126, 36, lambda q: 0.5)
    return img


GREEN = (0.10, 0.30, 0.16)


def label(img, x, y, back=False):
    w, h = 132, 74
    r = rng("label%d%d" % (x, y))
    rect(img, x + 2, y + 2, x + w + 2, y + h + 2, (0, 0, 0), 0.45)
    img[y:y + h, x:x + w] = np.array([0.80, 0.75, 0.57] if not back else [0.72, 0.66, 0.50]) * (0.92 + 0.08 * r.random((h, w, 1)))
    if back:
        return
    for a, b, c, d in ((x + 3, y + 3, x + w - 3, y + 4), (x + 3, y + h - 4, x + w - 3, y + h - 3), (x + 3, y + 3, x + 4, y + h - 3), (x + w - 4, y + 3, x + w - 3, y + h - 3)):
        rect(img, a, b, c, d, GREEN, 0.9)
    text(img, x + w // 2, y + 9, "PERENNIAL", GREEN, 0.92, center=True)
    text(img, x + w // 2, y + 20, "QUIET HOUR", GREEN, 0.92, center=True)
    big_text(img, x + w // 2 + 1, y + 33, "TONIC", GREEN, 2)
    rule(img, x + 40, y + 52, 52, GREEN, 0.7)
    text(img, x + w // 2, y + 57, "FOR A REST THAT LASTS", GREEN, 0.92, center=True)


def heap_of_labels(seed):
    big = boards("b2")
    r = rng(seed)
    for i in range(26):
        big = sheet(big, r.uniform(-10, 230), r.uniform(-10, 140), 74, 44, turn=r.uniform(-40, 40), seed="l%d" % i, tone=np.array([0.72, 0.68, 0.50]) * r.uniform(0.75, 1.0))
    img = shrink(big, S).copy()
    r = rng(seed + "x")
    return img


def label_tonic_00():
    img = heap_of_labels("lab")
    label(img, 14, 12)
    label(img, 160, 28)
    label(img, 84, 96)
    return img


def label_tonic_01():
    img = heap_of_labels("lab1")
    label(img, 10, 8)
    r = rng("help")
    x, y, w, h = 78, 62, 164, 92
    rect(img, x + 2, y + 2, x + w + 2, y + h + 2, (0, 0, 0), 0.45)
    shine = noise(rng("glue"), h, w, 14)
    img[y:y + h, x:x + w] = np.array([0.70, 0.64, 0.48]) * (0.82 + 0.30 * shine[..., None])
    big_text(img, x + w // 2, y + 18, "HELP", LEAD, 3)
    text(img, x + w // 2, y + 64, "THANK YOU", LEAD, 0.9, center=True, wobble=r)
    for k in range(2):
        line(img, (x + 50, y + 66 + k * 2), (x + 114, y + 69 - k * 2), LEAD, 0.9)
    return img


def ledgers_00():
    H, W = HIGH * S, WIDE * S
    y, x = grid(H, W)
    X, Y = x / S, y / S
    r = rng("ledger")
    big = mul(fill(H, W, (0.16, 0.095, 0.055)), 0.6 + 0.7 * fbm(r, H, W, 60, 4, (0.3, 4)))
    big = sheet(big, 14, 4, 276, 172, seed="lc", tone=(0.24, 0.07, 0.06))
    big = sheet(big, 22, 8, 130, 164, seed="lp", tone=(0.82, 0.78, 0.66))
    big = sheet(big, 152, 8, 130, 164, seed="lq", tone=(0.82, 0.78, 0.66))
    big = mul(big, 1 - 0.55 * np.exp(-((X - 152) / 6.0) ** 2) * (Y > 8) * (Y < 172))
    img = shrink(big, S).copy()
    text(img, 86, 15, "GIFTS TO THE", INK, 0.88, center=True)
    text(img, 86, 26, "FELLOWSHIP", INK, 0.88, center=True)
    text(img, 34, 42, "GIVEN", INK, 0.8)
    text(img, 96, 42, "YEARS", INK, 0.8)
    given = ["$ 200", "$ 450", "$ 900", "$ 1,500", "$ 2,000", "$ 4,000", "$ 7,500", "$ 10,000", "$ 25,000"]
    years = ["2", "4", "9", "15", "20", "31", "44", "52", "70"]
    w = rng("hand")
    for i in range(10):
        rule(img, 30, 55 + i * 12, 114, (0.45, 0.30, 0.30), 0.30)
    for i, (a, b) in enumerate(zip(given, years)):
        text(img, 34, 57 + i * 12, a, BLUE, 0.92, wobble=w)
        text(img, 106, 57 + i * 12, b, BLUE, 0.92, wobble=w)
    rect(img, 90, 40, 91, 164, (0.55, 0.20, 0.18), 0.6)
    for i in range(12):
        rule(img, 162, 31 + i * 12, 112, (0.45, 0.30, 0.30), 0.30)
    rect(img, 226, 18, 227, 164, (0.55, 0.20, 0.18), 0.6)
    for i in range(6):
        scrawl(img, w, 166, 24 + i * 12, 52, BLUE, 0.6)
        scrawl(img, w, 234, 24 + i * 12, 26, BLUE, 0.6)
    return img


def framed_note_00():
    """The house telephone's rule, in its frame."""
    ih, iw = 116 * S, 186 * S
    r = rng("phone")
    inner = mul(fill(ih, iw, (0.80, 0.75, 0.60)), 0.84 + 0.2 * fbm(r, ih, iw, 40 * S, 4))
    y, x = grid(ih, iw)
    inner = mul(inner, 0.82 + 0.18 * smooth(np.minimum(np.minimum(x, iw - x), np.minimum(y, ih - y)), 0, 14 * S))
    img = hung(inner, "phone", box=(50, 22, 254, 156), tone=(0.22, 0.13, 0.075))
    big_text(img, 152, 42, "HOUSE TELEPHONE", INK, 1, 0.95)
    rule(img, 104, 55, 96, a=0.8)
    big_text(img, 152, 68, "CALLS ARE", INK, 2)
    big_text(img, 152, 86, "KEPT SHORT.", INK, 2)
    big_text(img, 152, 114, "CALLS ARE KEPT.", INK, 2)
    return img


def cloth_00():
    """The rolls on the Sewing Room's shelves, and the white piece you hold up."""
    H, W = HIGH * S, WIDE * S
    y, x = grid(H, W)
    X, Y = x / S, y / S
    r = rng("cloth")
    img = mul(fill(H, W, (0.13, 0.082, 0.048)), 0.55 + 0.7 * fbm(r, H, W, 50, 4, (4, 0.4)))
    weave = 0.90 + 0.10 * np.sin(X * 2 * np.pi / 1.4) * np.sin(Y * 2 * np.pi / 1.4)

    def roll(cy, rad, x0, x1, tone, stripe=None, pile=0.0):
        nonlocal img
        v = (Y - cy) / rad
        m = smooth(1 - np.abs(v), -0.01, 0.03) * (X > x0) * (X < x1)
        lit = 0.30 + 0.95 * np.sqrt(np.clip(1 - (v + 0.38) ** 2 / 1.95, 0, 1)) ** 2.2
        c = mul(fill(H, W, tone), lit * weave * (0.88 + 0.22 * noise(r, H, W, 9 * S, (0.6, 3))))
        if stripe:
            q = (X % 9) / 9
            c = np.where(((q < 0.16) | ((q > 0.30) & (q < 0.38)))[..., None], mul(fill(H, W, stripe), lit * weave), c)
        if pile:
            c = c + (np.exp(-((v + 0.62) / 0.16) ** 2) * pile)[..., None] * np.asarray(tone)
        img = lerp(img, c, m)
        end = np.hypot((X - x1) / (rad * 0.34), v)
        e = 1 - smooth(end, 0.96, 1.04)
        sp = 0.55 + 0.35 * np.sin(end * rad * 1.9 + np.arctan2(v, (X - x1) / (rad * 0.34)))
        img = lerp(img, mul(fill(H, W, np.asarray(tone) * 0.80), sp), e)
        img = lerp(img, fill(H, W, (0.30, 0.21, 0.12)), 1 - smooth(end, 0.16, 0.22))
        img = mul(img, 1 - 0.5 * np.exp(-((Y - cy - rad - 1.5) / 2.0) ** 2) * (X > x0) * (X < x1 + rad * 0.3))

    for sy in (60, 120, 178):
        m = (np.abs(Y - sy) < 3)
        img = np.where(m[..., None], mul(fill(H, W, (0.30, 0.19, 0.105)), np.clip(1.2 - (Y - sy + 3) / 6 * 0.8, 0.3, 1.2) * (0.8 + 0.3 * noise(r, H, W, 4, (0.4, 8)))), img)
    roll(43, 13, 14, 158, (0.40, 0.40, 0.41))
    roll(20, 11, 28, 146, (0.36, 0.36, 0.375))
    roll(43, 13, 178, 286, (0.74, 0.70, 0.58), stripe=(0.22, 0.27, 0.42))
    roll(20, 10, 190, 272, (0.72, 0.68, 0.56), stripe=(0.22, 0.27, 0.42))
    roll(102, 14, 14, 128, (0.27, 0.035, 0.042), pile=0.7)
    roll(78, 10, 26, 118, (0.24, 0.032, 0.038), pile=0.7)
    # The linen, cut to one length and folded: a pile of them, and one let down over the shelf
    for k in range(6):
        a = 114 - k * 6.0
        m = (X > 150 + (k % 2)) & (X < 282 - (k % 3)) & (Y < a) & (Y > a - 5.4)
        img = np.where(m[..., None], mul(fill(H, W, (0.84, 0.83, 0.78)), (0.62 + 0.42 * np.clip((a - Y) / 5.4, 0, 1)) * weave), img)
    m = smooth(np.minimum(X - 176, 250 - X) + 0.5 * np.sin(Y / 9), -0.1, 0.4) * (Y > 82) * (Y < 172)
    folds = 0.80 + 0.17 * np.sin(X / 4.6 + 0.5 * np.sin(Y / 30)) + 0.06 * noise(r, H, W, 8 * S)
    img = mul(img, 1 - 0.5 * blur(m, 2.5 * S) * (1 - m))
    img = lerp(img, mul(fill(H, W, (0.90, 0.89, 0.84)), folds * weave * np.clip(1.08 - (Y - 82) / 260, 0.5, 1.1)), m)
    hem = (np.abs(Y - 168) < 0.5) * m
    img = mul(img, 1 - 0.25 * hem)
    img = mul(img, np.clip(1.25 - 0.85 * np.hypot((x / W - 0.5) * 1.1, (y / H - 0.45) * 0.95), 0.3, 1.25))
    out = shrink(img, S).copy()
    for i in range(3):   # the laundry's mark in the corner
        rect(out, 240, 158 + i * 3, 246, 159 + i * 3, (0.42, 0.16, 0.15), 0.7)
    return out


# ---------------------------------------------------------------- which line looks at which picture

## A line that shares another's picture: its own name -> the one it shows.
SAME = {
    "portrait_again_02": "portrait_again_01", "portrait_again_03": "portrait_again_01", "portrait_again_04": "portrait_04",
    "painting_a_again_02": "painting_a_again_01", "paper_again_01": "paper_00", "label_tonic_again_00": "label_tonic_00",
    "ledgers_again_00": "ledgers_00", "framed_note_again_00": "framed_note_00",
}


def dither(img):
    """Down to the picture's own fifteen bits, the way the rest of the game is."""
    b = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
    h, w = img.shape[:2]
    t = np.tile(b, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
    return np.clip(np.floor(np.clip(img, 0, 1) * 31 + 0.5 + t * 0.85), 0, 31) / 31


def one(name):
    global CANVAS
    CANVAS = []
    img = dither(globals()[name]())
    assert img.shape == (HIGH, WIDE, 3), (name, img.shape)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8)).quantize(128, dither=0).save(os.path.join(OUT, name + ".png"), optimize=True)
    return name, list(CANVAS)


def main():
    os.makedirs(OUT, exist_ok=True)
    every = [k for k in globals() if re.search(r"_\d\d(_then)?$", k)]
    want = [k for k in every if len(sys.argv) < 2 or any(a in k for a in sys.argv[1:])]
    with mp.Pool(min(4, os.cpu_count() or 1)) as pool:
        done = pool.map(one, want)
    # What the game needs to know about them: which lines share one, and where the canvas is in its
    # frame (in the Inverted Compound what is in the frame hangs on its head)
    path = os.path.join(OUT, "index.json")
    known = json.load(open(path)) if os.path.exists(path) else {}
    canvas = known.get("canvas", {})
    canvas.update({n: c for n, c in done if c and re.match("portrait|painting", n)})
    with open(path, "w") as f:
        rows = ['  "%s": %s' % kv for kv in sorted(canvas.items())]
        f.write('{\n "same": %s,\n "canvas": {\n%s\n }\n}\n' % (json.dumps(SAME), ",\n".join(rows)))
    print(len(want), "close-ups painted")


if __name__ == "__main__":
    main()
