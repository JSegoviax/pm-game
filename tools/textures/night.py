"""What stands outside at night: the sky, the trees, the house across the yard, windows, water."""
from things import *


def sky(key, H=288, W=448, moon=True):
    """28 m wide by 18 m tall. Cloud banks lit from behind by the moon, stars where it's clear."""
    r = rng(key)
    s = 2
    h, w = H * s, W * s
    y, x = grid(h, w)
    t = y / h
    base = lerp(fill(h, w, (0.020, 0.028, 0.055)), fill(h, w, (0.105, 0.135, 0.190)), smooth(t, 0.15, 1.0))
    c = fbm(r, h, w, 150, 6, (0.45, 1.9), 0.62)
    dens = smooth(c + 0.22 * (t - 0.4), 0.42, 0.80)
    mx, my = 0.70 * w, 0.27 * h
    d = np.hypot(np.minimum(np.abs(x - mx), w - np.abs(x - mx)), y - my)
    halo = np.exp(-d / (0.16 * w)) if moon else np.zeros((h, w))
    img = base + mul(fill(h, w, (0.34, 0.40, 0.48)), halo * 0.75)
    stars = np.zeros((h, w))
    for _ in range(150):
        yy, xx = int(r.random() * h * 0.72), int(r.random() * w)
        stars[yy:yy + s, xx:xx + s] = r.uniform(0.25, 0.8) * (1 if r.random() < 0.85 else 1.5)
    img += mul(fill(h, w, (0.80, 0.85, 1.0)), stars * (1 - smooth(dens, 0.05, 0.4)))
    if moon:
        disc = 1 - smooth(d, 0.0225 * w, 0.0240 * w)
        mare = 0.80 + 0.25 * fbm(r, h, w, 14, 3)
        img = lerp(img, mul(fill(h, w, (0.86, 0.87, 0.80)), mare), disc)
    under = lerp(fill(h, w, (0.050, 0.058, 0.080)), fill(h, w, (0.125, 0.140, 0.170)), c)
    edge = np.clip(1 - np.abs(dens - 0.35) / 0.3, 0, 1)
    under += mul(fill(h, w, (0.42, 0.46, 0.50)), edge * halo * 0.9 + edge * 0.05)
    return lerp(img, under, dens * 0.93), None


def sky_top(key):
    r = rng(key)
    h = w = 256
    c = fbm(r, h, w, 110, 6, gain=0.62)
    img = lerp(fill(h, w, (0.022, 0.030, 0.058)), fill(h, w, (0.060, 0.070, 0.095)), smooth(c, 0.45, 0.85))
    for _ in range(40):
        yy, xx = int(r.random() * h), int(r.random() * w)
        if c[yy, xx] < 0.5:
            img[yy:yy + 2, xx:xx + 2] += r.uniform(0.2, 0.6)
    return img, None


def tree(key, tall=False):
    """A bare-edged crown against the sky, the moon down one side of it."""
    r = rng(key)
    H, W = 192, (64 if tall else 160)
    s = 2
    h, w = H * s, W * s
    y, x = grid(h, w)
    a = np.zeros((h, w))
    lum = np.zeros((h, w))
    if tall:
        blobs = []
        for i in range(420):
            t = r.random()
            half = 0.36 * np.sin(np.pi * np.clip(t, 0.02, 1) ** 0.62) + 0.04
            blobs.append((t * 0.92 + 0.02, 0.5 + r.uniform(-1, 1) * half, r.uniform(0.018, 0.045)))
    else:
        blobs = []
        mains = [(0.30, 0.50, 0.25), (0.42, 0.27, 0.17), (0.43, 0.74, 0.18), (0.22, 0.36, 0.15), (0.24, 0.66, 0.15), (0.50, 0.48, 0.17)]
        for i in range(380):
            cy, cx, rad = mains[r.integers(0, len(mains))]
            an, d = r.random() * 6.283, np.sqrt(r.random()) * rad
            blobs.append((cy + np.sin(an) * d * w / h * 1.15, cx + np.cos(an) * d, r.uniform(0.012, 0.040)))
    if not tall:       # trunk and boughs
        def limb(y0, x0, ang, L, wd, depth):
            n = int(L)
            for i in range(n):
                y0 -= np.sin(ang)
                x0 += np.cos(ang)
                ang += r.normal(0, 0.05)
                k = max(1, int(wd * (1 - 0.5 * i / n)))
                yy, xx = int(y0), int(x0)
                if 2 < yy < h - 1 and k < xx < w - k:
                    a[yy - 1:yy + 1, xx - k // 2:xx - k // 2 + k] = 1
            if depth:
                for q in range(3):
                    limb(y0, x0, ang + r.uniform(-0.75, 0.75), L * 0.62, wd * 0.55, depth - 1)
        limb(h - 1, w * 0.5, np.pi / 2, h * 0.36, 17, 4)
    order = sorted(blobs, key=lambda b: -b[0])
    n = fbm(r, h, w, 10, 3)
    for cy, cx, rad in order:
        d = np.hypot((y - cy * h), (x - cx * w)) / (rad * w if not tall else rad * h * 0.8)
        m = d + (n - 0.5) * 1.1 < 1
        a = np.where(m, 1, a)
        lit = np.clip(0.55 - 0.62 * ((x - cx * w) * -0.7 + (y - cy * h) * 0.7) / (rad * w), 0.05, 1.25)
        lum = np.where(m, lit * (0.55 + 0.6 * n), lum)
    rim = smooth(blur(a, 9) * -1 + 1, 0.15, 0.6)
    img = lerp(fill(h, w, (0.012, 0.017, 0.016)), fill(h, w, (0.060, 0.082, 0.078)), np.clip(lum * (0.35 + 0.9 * rim), 0, 1))
    return np.dstack([img, a]), None


def facade(key):
    """4 m of the house at night: brick you can just make out, a stone string course."""
    r = rng(key)
    img, ht = brick("facade_night", (0.115, 0.080, 0.075), (0.080, 0.074, 0.074))
    h, w = ht.shape
    y, x = grid(h, w)
    on = y < 0.16 * M
    st = mul(fill(h, w, (0.155, 0.150, 0.145)), 0.7 + 0.4 * fbm(r, h, w, 20, 4))
    img = np.minimum(img, img * 0.4 + 0.05)
    img = np.where(on[..., None], st, img)
    img = mul(img, 1 - 0.5 * np.exp(-((y - 0.19 * M) / 12) ** 2))
    return img, None


def roof(key):
    r = rng(key)
    h = w = M
    y, x = grid(h, w)
    n = 6
    row = np.floor(y / (h / n)).astype(int)
    cw = w / 5
    xx = (x + (row % 2) * cw / 2) % w
    ids = (row * 7 + np.floor(xx / cw)).astype(int) % 53
    ly, lx = (y % (h / n)) / (h / n), xx % cw
    img = mul(fill(h, w, (0.060, 0.068, 0.085)), (1 + r.uniform(-0.25, 0.25, 53)[ids]) * (0.65 + 0.5 * ly) * (0.75 + 0.4 * fbm(r, h, w, 14, 3)))
    img = mul(img, 0.35 + 0.65 * smooth(np.minimum(lx, cw - lx), 0, 3) * smooth(1 - ly, 0, 0.12))
    return img, None


def window(key, lit):
    """A sash window, 1 m by 1.5 m."""
    r = rng(key)
    H, W = 96 * SS, 64 * SS
    y, x = grid(H, W)
    fr = (0.195, 0.185, 0.165) if not lit else (0.12, 0.085, 0.06)
    img = mul(fill(H, W, fr), 0.7 + 0.5 * fbm(r, H, W, 20, 4))
    sd = box_sdf(y, x, 0.06 * H, 0.10 * W, 0.92 * H, 0.90 * W)
    if lit:
        g = np.exp(-(((x / W - 0.52) / 0.36) ** 2 + ((y / H - 0.38) / 0.42) ** 2))
        glass = lerp(fill(H, W, (0.38, 0.20, 0.07)), fill(H, W, (0.98, 0.76, 0.38)), g)
        fold = 0.5 + 0.5 * np.sin(x / W * 90)
        cur = np.abs(x / W - 0.5) > 0.17 + 0.10 * np.clip(y / H - 0.2, 0, 1) ** 1.2
        glass = np.where(cur[..., None], mul(fill(H, W, (0.40, 0.17, 0.075)), (0.5 + 0.5 * fold) * (0.5 + 0.8 * g)), glass)
        fig = (np.hypot((x / W - 0.55) / 0.045, (y / H - 0.42) / 0.034) < 1) | ((np.abs(x / W - 0.55) < 0.09 - 0.05 * np.clip((0.54 - y / H) / 0.08, 0, 1)) & (y / H > 0.46))
        glass = np.where((fig & ~cur)[..., None], glass * 0.22, glass)      # someone stands there
    else:
        glass = lerp(fill(H, W, (0.018, 0.025, 0.042)), fill(H, W, (0.055, 0.075, 0.115)), 1 - y / H)
        gl = np.exp(-(((x + y * 0.55) / W - 0.75) / 0.08) ** 2) + 0.5 * np.exp(-(((x + y * 0.55) / W - 1.02) / 0.03) ** 2)
        glass = lerp(glass, fill(H, W, (0.24, 0.30, 0.38)), np.clip(gl, 0, 1) * 0.55)
    img = np.where((sd > 0)[..., None], glass, img)
    for m in (np.abs(y / H - 0.49) < 0.018, np.abs(x / W - 0.5) < 0.016):
        img = np.where((m & (sd > 0))[..., None], fill(H, W, fr) * 1.1, img)
    img = np.where((y > 0.945 * H)[..., None], fill(H, W, (0.27, 0.26, 0.24)), img)
    return img, None


def water_night(key):
    r = rng(key)
    h = w = 256 * 2
    n = fbm(r, h, w, 44, 5, (0.45, 1.8))
    f = noise(r, h, w, 4, (0.6, 2.6))
    img = lerp(fill(h, w, (0.016, 0.026, 0.034)), fill(h, w, (0.070, 0.095, 0.105)), n * 0.8)
    gl = smooth(n + 0.35 * f, 0.98, 1.18)
    return img + mul(fill(h, w, (0.24, 0.29, 0.33)), gl * 0.6), None


def ground_night(key):
    img, ht = grass(key, (0.060, 0.082, 0.045), 0.9)
    return img * 0.62, None


def panes(key, cols, rows, W=256, H=192, bars=(0.40, 0.37, 0.29), low_bushes=True, roofing=False):
    """Glazing with the night behind it, no two panes alike."""
    r = rng(key)
    h, w = H * SS, W * SS
    y, x = grid(h, w)
    img = np.zeros((h, w, 3))
    ph, pw = h / rows, w / cols
    dirt = fbm(r, h, w, 60, 5)
    bush = fbm(r, h, w, 40, 5)
    for i in range(rows):
        for j in range(cols):
            y0, y1, x0, x1 = int(i * ph), int((i + 1) * ph), int(j * pw), int((j + 1) * pw)
            yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0].astype(float)
            t = yy / (y1 - y0)
            c = np.array([0.050, 0.075, 0.125]) * r.uniform(0.65, 1.35)
            p = c[None, None] * (1.25 - 0.55 * t)[..., None]
            if r.random() < 0.7:
                o, wd = r.uniform(-0.3, 1.3), r.uniform(0.04, 0.14)
                g = np.exp(-(((xx / (x1 - x0) + t * 0.8) - o) / wd) ** 2)
                p = p + g[..., None] * np.array([0.13, 0.17, 0.22])[None, None] * r.uniform(0.4, 1)
            if low_bushes and i == rows - 1:
                b = bush[y0:y1, x0:x1]
                p = np.where((t > 0.35 + 0.65 * b)[..., None], np.array([0.010, 0.015, 0.014])[None, None], p)
            d = dirt[y0:y1, x0:x1]
            grim = smooth(t, 0.55, 1.0) * 0.6 + smooth(d, 0.55, 0.9) * 0.45
            p = lerp(p, np.ones_like(p) * np.array([0.115, 0.125, 0.085])[None, None], np.clip(grim, 0, 0.8))
            if r.random() < 0.10:       # a broken one
                cy, cx = r.uniform(0.3, 0.7), r.uniform(0.3, 0.7)
                an = np.arctan2(t - cy, xx / (x1 - x0) - cx)
                rd = np.hypot(t - cy, xx / (x1 - x0) - cx)
                m = rd < 0.20 + 0.10 * np.sin(an * 5 + 1) + 0.06 * np.sin(an * 11)
                p = np.where(m[..., None], np.array([0.006, 0.008, 0.012])[None, None], p)
            img[y0:y1, x0:x1] = p
    ey = np.minimum(y % ph, ph - y % ph)
    ex = np.minimum(x % pw, pw - x % pw)
    e = np.minimum(ey, ex) if roofing else ey
    b = mul(fill(h, w, bars), (0.62 + 0.4 * fbm(r, h, w, 20, 4)))
    img = np.where((e < 7)[..., None], b, img)
    img = mul(img, 1 - 0.5 * np.exp(-((e - 9) / 5) ** 2) * (e >= 7))
    return img, None
