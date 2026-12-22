"""The picture behind the title: the compound on its hill, 11:52 at night, and tonight's reporter at the gate."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from kit import rng, fbm, noise, grid, lerp, smooth, fill, mul, blur

W, H = 960, 600        # painted at twice the size it's kept at


def mask(draw_it, soft=0.8):
    im = Image.new("L", (W * 2, H * 2), 0)
    draw_it(ImageDraw.Draw(im), 2)
    return blur(np.asarray(im.resize((W, H), Image.LANCZOS)).astype(float) / 255, soft)


def title():
    r = rng("title")
    y, x = grid(H, W)
    u, v = x / W, y / H
    # ---- sky: a full moon behind broken cloud
    img = lerp(fill(H, W, (0.012, 0.018, 0.040)), fill(H, W, (0.075, 0.095, 0.150)), smooth(v, 0.0, 0.62))
    mx, my = 0.735 * W, 0.215 * H
    d = np.hypot(x - mx, y - my)
    img += np.exp(-d / 150)[..., None] * np.array([0.20, 0.23, 0.29])
    stars = np.zeros((H, W))
    for k in range(230):
        stars[r.integers(0, int(H * 0.5)), r.integers(0, W)] = r.uniform(0.2, 1)
    img += blur(stars, 0.7)[..., None] * 1.5
    disc = 1 - smooth(d, 40, 42)
    seas = fbm(r, H, W, 26, 4)
    img = lerp(img, mul(fill(H, W, (0.93, 0.93, 0.84)), 0.70 + 0.42 * seas), disc)
    f = fbm(r, H, W, 150, 6, (0.55, 2.6), gain=0.6)
    c = smooth(f, 0.50, 0.74) * smooth(v, -0.1, 0.12) * (1 - smooth(v, 0.42, 0.66))
    lit = np.exp(-d / 130)
    edge = np.clip(1 - np.abs(c - 0.35) / 0.35, 0, 1)
    cloud = fill(H, W, (0.030, 0.036, 0.062)) + lit[..., None] * np.array([0.32, 0.34, 0.38]) + (edge * (0.03 + lit * 0.5))[..., None] * np.array([0.9, 0.95, 1.0])
    img = lerp(img, cloud, c * 0.90)

    # ---- far ridge and its pines
    ridge = 0.60 * H - 26 * np.sin(u * 5.0 + 0.6) - 10 * np.sin(u * 13) - 16 * noise(r, 1, W, 22)[0][None, :]
    img = lerp(img, fill(H, W, (0.030, 0.038, 0.062)), smooth(y - ridge, 0, 2))

    # ---- the house, drawn in sizes from its own ground line
    gx, gy = 0.68 * W, 0.645 * H
    def P(px, py, s):
        return ((gx + px) * s, (gy - py) * s)
    def rect(dr, s, x0, y0, x1, y1, f=255):
        dr.rectangle([P(x0, y1, s), P(x1, y0, s)], fill=f)
    def poly(dr, s, pts, f=255):
        dr.polygon([P(a, b, s) for a, b in pts], fill=f)
    def walls(dr, s):
        rect(dr, s, -150, -30, 150, 62)                  # the long wings
        rect(dr, s, -38, -30, 38, 86)                    # the middle, taller
        rect(dr, s, -128, 0, -88, 78); rect(dr, s, 88, 0, 128, 78)
        rect(dr, s, -214, -30, -178, 172)                # the bell tower
        rect(dr, s, -182, -30, -146, 34)
        rect(dr, s, 186, -40, 246, 58)                   # the chapel
        rect(dr, s, 236, -40, 262, 112)
    def roofs(dr, s):
        poly(dr, s, [(-158, 60), (-140, 88), (140, 88), (158, 60)])
        poly(dr, s, [(-46, 84), (0, 126), (46, 84)])
        poly(dr, s, [(-134, 76), (-108, 112), (-82, 76)]); poly(dr, s, [(82, 76), (108, 112), (134, 76)])
        for a in (-70, -24, 60, 74):
            rect(dr, s, a, 80, a + 9, 112)
        poly(dr, s, [(-220, 170), (-196, 222), (-172, 170)])
        rect(dr, s, -197, 218, -195, 240)
        poly(dr, s, [(180, 56), (216, 92), (252, 56)])
        poly(dr, s, [(232, 110), (249, 190), (266, 110)])
        rect(dr, s, 248, 186, 250, 212); rect(dr, s, 243, 202, 255, 204)
    mw, mr = mask(walls), mask(roofs)
    brick = 0.75 + 0.35 * noise(r, H, W, 3, (0.8, 2.2)) + 0.25 * fbm(r, H, W, 50, 4)
    side = 0.55 + 0.6 * smooth(-(x - gx) / 150 + 0.4 * np.sin((x - gx) / 11.0), -1, 1)
    img = lerp(img, mul(fill(H, W, (0.085, 0.082, 0.108)), brick * side), mw)
    slate = 0.7 + 0.5 * ((y % 5) < 3.4) * (0.7 + 0.5 * noise(r, H, W, 4))
    img = lerp(img, mul(fill(H, W, (0.095, 0.110, 0.160)), slate), mr)
    # moonlight along every edge that faces up and right
    whole = np.maximum(mw, mr)
    rim = np.clip(whole - np.roll(np.roll(whole, 2, 0), -1, 1), 0, 1)
    img += (rim * (0.25 + 0.5 * np.exp(-np.abs(x - mx) / 260)))[..., None] * np.array([0.50, 0.60, 0.78])
    # windows: rows of dead ones, three alive
    def panes(dr, s):
        for a in range(-140, 141, 20):
            if abs(a) > 34:
                for b in (10, 38):
                    rect(dr, s, a - 4, b, a + 4, b + 15)
        for a in (-24, 0, 24):
            rect(dr, s, a - 5, 40, a + 5, 60)
        rect(dr, s, -3, 88, 3, 102)
        for a in (-108, 108):
            rect(dr, s, a - 4, 78, a + 4, 92)
        for b in (20, 60, 100):
            rect(dr, s, -199, b, -193, b + 14)
        for a in (198, 214, 230):
            rect(dr, s, a - 3, 8, a + 3, 36)
    img = lerp(img, fill(H, W, (0.105, 0.135, 0.205)), mask(panes) * (0.35 + 0.5 * noise(r, H, W, 14)))
    def warm(dr, s):
        rect(dr, s, 56, 38, 64, 53)
        rect(dr, s, -84, 10, -76, 25)
        rect(dr, s, 211, 8, 217, 36)
        rect(dr, s, -9, -22, 9, 6)
    ws = mask(warm, 0.6)
    img = lerp(img, fill(H, W, (1.0, 0.66, 0.24)), ws * 0.95)
    img += (blur(ws, 9) * 1.5)[..., None] * np.array([1.0, 0.55, 0.18])
    # somebody standing in the upper one
    img = lerp(img, fill(H, W, (0.05, 0.02, 0.01)), mask(lambda dr, s: (rect(dr, s, 58, 38, 62, 47), dr.ellipse([P(58.4, 50.5, s), P(61.6, 46.5, s)], fill=255)), 0.4))
    # the clock: eight minutes to midnight
    cx, cy = gx - 196, gy - 146
    face = 1 - smooth(np.hypot(x - cx, y - cy), 13, 14.2)
    img = lerp(img, fill(H, W, (0.93, 0.80, 0.50)), face)
    img += (np.exp(-np.hypot(x - cx, y - cy) / 26) * 0.32)[..., None] * np.array([1.0, 0.76, 0.40])
    def hands(dr, s):
        for a, n, w in ((-4, 7, 3), (-48, 11, 2)):
            t = np.radians(a)
            dr.line([cx * s, cy * s, (cx + n * np.sin(t)) * s, (cy - n * np.cos(t)) * s], fill=255, width=w)
        dr.ellipse([(cx - 13.5) * s, (cy - 13.5) * s, (cx + 13.5) * s, (cy + 13.5) * s], outline=255, width=3)
    img = lerp(img, fill(H, W, (0.05, 0.03, 0.02)), mask(hands, 0.4))

    # ---- mist round its feet, then the hill
    fog = fbm(r, H, W, 120, 5, (0.5, 3.4))
    img = lerp(img, fill(H, W, (0.17, 0.21, 0.29)), np.exp(-((v - 0.665) / 0.050) ** 2) * (0.45 + 0.75 * fog) * 0.85)
    hill = 0.70 * H - 16 * np.exp(-((u - 0.68) / 0.24) ** 2) + 10 * (u - 0.5) ** 2 + 3 * noise(r, 1, W, 9)[0][None, :]
    on = smooth(y - hill, 0, 2)
    grass = noise(r, H, W, 3, (2.6, 0.7)) * 0.6 + fbm(r, H, W, 40, 4) * 0.8
    g = mul(fill(H, W, (0.030, 0.040, 0.046)), 0.4 + 0.95 * grass) * (1.25 - 0.75 * smooth(v, 0.7, 1.0))[..., None]
    img = lerp(img, g, on)
    # the drive: wet gravel, with the moon and the front door lying in it
    t = np.clip((y - hill) / (H - hill), 0, 1)
    mid = lerp(0.68 * W * np.ones_like(t), 0.60 * W + 60 * np.sin(t * 3.0), t ** 0.8)
    wide = 6 + 150 * t ** 1.5
    lane = (1 - smooth(np.abs(x - mid) + (noise(r, H, W, 12) - 0.5) * 22 * t, wide * 0.9, wide)) * on
    stone = noise(r, H, W, 5, (0.7, 1.8))
    way = mul(fill(H, W, (0.085, 0.090, 0.110)), 0.45 + 0.8 * stone)
    gl = smooth(fbm(r, H, W, 22, 4, (0.5, 2.6)), 0.46, 0.66)
    way += (gl * np.exp(-((x - mx + 40) / 120) ** 2) * 0.30)[..., None] * np.array([0.62, 0.70, 0.85])
    way += (gl * np.exp(-((x - mid) / (18 + 30 * t)) ** 2) * (1 - t) ** 1.3 * 0.65)[..., None] * np.array([1.0, 0.52, 0.17])
    img = lerp(img, way, lane)

    # ---- bare trees either side
    def tree(dr, s, bx, by, n, a, w, depth, rr):
        ex, ey = bx + n * np.sin(a), by - n * np.cos(a)
        dr.line([bx * s, by * s, ex * s, ey * s], fill=255, width=max(1, int(w * s)))
        if depth:
            for k in range(3 if depth > 3 else 2):
                tree(dr, s, ex, ey, n * rr.uniform(0.62, 0.84), a + rr.normal(0, 0.48) - 0.05 * a, w * 0.66, depth - 1, rr)
    for bx, by, n, w, seed in ((0.955, 0.98, 118, 15, 4), (0.445, 0.735, 34, 4.5, 9), (0.90, 0.72, 30, 4, 7), (0.015, 0.99, 125, 15, 12)):
        rr = np.random.default_rng(seed)
        m = mask(lambda dr, s: tree(dr, s, bx * W, by * H, n, rr.normal(0, 0.10), w, 8, rr), 0.5)
        near = by > 0.9
        img = lerp(img, fill(H, W, (0.006, 0.007, 0.012) if near else (0.018, 0.022, 0.034)), m)
        img += (np.clip(m - np.roll(m, -1, 1), 0, 1) * 0.16)[..., None] * np.array([0.6, 0.7, 0.9])

    # ---- the gate, standing open, and the reporter between its pillars
    def pillar(dr, s, px, wide_, top):
        dr.rectangle([(px - wide_) * s, top * s, (px + wide_) * s, H * s], fill=255)
        dr.rectangle([(px - wide_ - 7) * s, (top - 12) * s, (px + wide_ + 7) * s, (top + 4) * s], fill=255)
        dr.ellipse([(px - 13) * s, (top - 38) * s, (px + 13) * s, (top - 11) * s], fill=255)
    m = mask(lambda dr, s: (pillar(dr, s, 0.425 * W, 23, 0.60 * H), pillar(dr, s, 0.835 * W, 23, 0.60 * H)), 0.6)
    st = mul(fill(H, W, (0.050, 0.052, 0.066)), 0.55 + 0.8 * fbm(r, H, W, 14, 4)) * (0.55 + 0.45 * ((y % 30) > 3))[..., None]
    img = lerp(img, st, m)
    img += (np.clip(m - np.roll(np.roll(m, 2, 1), 2, 0), 0, 1) * 0.0)[..., None]
    img += (np.clip(m - np.roll(m, -2, 1), 0, 1) * 0.16)[..., None] * np.array([0.6, 0.7, 0.9])
    def leaf(dr, s, x0, x1, y0a, y0b, y1a, y1b):      # one gate, swung back
        n = 9
        for k in range(n + 1):
            q = k / n
            px = x0 + (x1 - x0) * q
            a, b = y0a + (y0b - y0a) * q, y1a + (y1b - y1a) * q
            lift = 16 * np.sin(q * np.pi / 2)
            dr.line([px * s, (a - lift) * s, px * s, b * s], fill=255, width=int(2.2 * s))
            dr.polygon([((px - 3) * s, (a - lift) * s), (px * s, (a - lift - 12) * s), ((px + 3) * s, (a - lift) * s)], fill=255)
        for z in (0.10, 0.55, 0.93):
            dr.line([x0 * s, (y0a + (y1a - y0a) * z) * s, x1 * s, (y0b + (y1b - y0b) * z) * s], fill=255, width=int(3 * s))
    m = mask(lambda dr, s: (leaf(dr, s, 0.45 * W, 0.505 * W, 0.66 * H, 0.60 * H, 0.985 * H, 1.06 * H),
                            leaf(dr, s, 0.81 * W, 0.755 * W, 0.66 * H, 0.60 * H, 0.985 * H, 1.06 * H)), 0.5)
    img = lerp(img, fill(H, W, (0.010, 0.011, 0.016)), m)
    img += (np.clip(m - np.roll(m, -1, 1), 0, 1) * 0.16)[..., None] * np.array([0.6, 0.7, 0.9])

    # the reporter, from behind: hat, coat, a lit flashlight held low
    fx, fy, k = 0.632 * W, 0.955 * H, 1.32
    def who(dr, s):
        q = lambda pts: dr.polygon([((fx + a * k) * s, (fy - b * k) * s) for a, b in pts], fill=255)
        q([(-14, 0), (-4, 0), (-2, 46), (-13, 46)]); q([(4, 0), (14, 0), (13, 46), (2, 46)])          # legs
        q([(-22, 30), (22, 27), (19, 78), (22, 108), (13, 118), (-13, 118), (-22, 108), (-18, 78)])    # coat
        q([(-22, 108), (-29, 70), (-27, 48), (-20, 50), (-16, 84)]); q([(22, 108), (31, 76), (34, 56), (26, 54), (16, 84)])
        q([(-8, 116), (8, 116), (10, 124), (-10, 124)])
        dr.ellipse([(fx - 9 * k) * s, (fy - 140 * k) * s, (fx + 9 * k) * s, (fy - 119 * k) * s], fill=255)
        q([(-17, 131), (17, 133), (17, 136), (-17, 135)]); q([(-10, 134), (10, 135), (9, 147), (-1, 145), (-9, 148)])   # hat
        q([(31, 60), (37, 60), (40, 46), (35, 44)])
    m = mask(who, 0.6)
    # the light it throws up the drive
    lx, ly = fx + 38 * k, fy - 46 * k
    dx, dy = x - lx, ly - y
    beam = np.exp(-((dx - dy * 0.10) / (4 + np.maximum(dy, 0) * 0.30)) ** 2) * smooth(dy, -2, 8) * np.exp(-np.maximum(dy, 0) / 95)
    img += (beam * 0.50 * (0.5 + 0.7 * lane))[..., None] * np.array([1.0, 0.86, 0.56])
    sh = mask(lambda dr, s: dr.polygon([((fx - 16) * s, fy * s), ((fx + 18) * s, fy * s), ((fx - 30) * s, H * 1.05 * s), ((fx - 96) * s, H * 1.05 * s)], fill=255), 5)
    img = mul(img, 1 - 0.7 * sh)
    img = lerp(img, mul(fill(H, W, (0.040, 0.034, 0.032)), 0.6 + 0.7 * fbm(r, H, W, 16, 3)), m)
    e = np.clip(m - np.roll(np.roll(m, -2, 1), 1, 0), 0, 1)
    img += (e * 0.40)[..., None] * np.array([0.60, 0.72, 0.95])
    img += (np.exp(-np.hypot(x - lx, y - ly) / 9) * 0.9)[..., None] * np.array([1.0, 0.85, 0.55])

    # ---- low mist over everything, and the left kept dark for the words
    img = lerp(img, fill(H, W, (0.13, 0.16, 0.23)), np.exp(-((v - 0.80) / 0.09) ** 2) * smooth(fog, 0.42, 0.85) * 0.45)
    img = mul(img, 0.24 + 0.76 * smooth(u + 0.08 * v, 0.20, 0.55))
    img = mul(img, 1 - 0.55 * smooth(np.hypot((u - 0.62) / 0.62, (v - 0.52) / 0.72), 0.62, 1.15))
    return img, None


def plan():
    """The map's paper: a surveyor's sheet, folded in eighths, handled, and set down under a cup."""
    r = rng("plan")
    y, x = grid(H, W)
    f, g = fbm(r, H, W, 190, 5), noise(r, H, W, 2.2)
    img = mul(fill(H, W, (0.735, 0.655, 0.485)), 0.80 + 0.26 * f + 0.07 * g)
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + 26 * (fbm(r, H, W, 60, 4) - 0.5)
    img = lerp(fill(H, W, (0.36, 0.25, 0.13)), img, 0.35 + 0.65 * smooth(edge, 0, 90))
    grid_ = np.minimum(x % 32, y % 32) < 1.6
    img = mul(img, 1 - 0.055 * grid_)
    for a, at in ((x, W * 0.25), (x, W * 0.5), (x, W * 0.75), (y, H * 0.5)):
        d = a - at
        img = mul(img, 1 - 0.20 * np.exp(-(d / 2.2) ** 2) + 0.10 * np.exp(-((d - 5) / 3) ** 2) - 0.05 * np.exp(-np.abs(d) / 40))
    for cx, cy, rad in ((0.60 * W, 0.80 * H, 66),):
        d = np.hypot(x - cx, y - cy) + 3 * noise(r, H, W, 30)
        ring = np.exp(-((d - rad) / 3.0) ** 2) * (0.4 + 0.8 * noise(r, H, W, 40)) + 0.18 * (1 - smooth(d, rad - 2, rad))
        img = lerp(img, fill(H, W, (0.30, 0.17, 0.07)), np.clip(ring, 0, 1) * 0.45)
    for k in range(34):
        cx, cy, s = r.random() * W, r.random() * H, abs(r.normal(0, 1.3)) + 0.7
        img = lerp(img, fill(H, W, (0.32, 0.20, 0.10)), (1 - smooth(np.hypot(x - cx, y - cy), s, s + 1.2)) * 0.3)
    return img * 0.93, None
