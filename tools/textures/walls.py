"""Walls, floors and ceilings. Walls are 4 m wide and 4 m tall, floors and ceilings 4 m square,
at 64 texels a metre. Each painter returns (colour, height) at SS times that."""
from kit import *

M = 64 * SS          # one metre
W4 = 4 * M


# `age`: how far gone a surface is. 1 is the deepest rooms (stains, runs, cracks, plaster off the
# lath), 0 is a room somebody dusts. The dice fall the same way whatever the age, so a wall's
# pattern doesn't change between them, only its wear.

def born(key):
    """The name a surface's dice are seeded with: its own, without how it has aged."""
    return key.removesuffix("_kept").removesuffix("_aging")


def dirt_down(img, amount, start=0.55, tone=(0.42, 0.36, 0.28)):
    """Grime gathers toward the floor."""
    h = img.shape[0]
    y = np.linspace(0, 1, h)[:, None] * np.ones((1, img.shape[1]))
    t = smooth(y, start, 1.0) * amount
    return lerp(img, img * col(*tone), t)


# ------------------------------------------------------------------ the estate's papered walls

def damask(h, w, period):
    """A damask repeat: ogee stems with a seedling in every eye. 0 ground, 1 figure."""
    y, x = grid(h, w)
    u = (x / period) % 1.0 - 0.5
    v = (y / (period * 1.5)) % 1.0
    half = ((x / period) + 0.5) % 1.0 - 0.5
    fig = np.zeros((h, w))

    def sprig(u, v0):
        """The Fellowship's seedling, hidden in the paper: a bud between two broad leaves."""
        vv = ((v - v0) + 0.5) % 1.0 - 0.5
        a, q = np.abs(u), vv * 1.5
        f = np.zeros_like(u)
        for cx, cy, rx, ry, rot, vein in ((0.105, 0.035, 0.115, 0.048, -0.62, 1), (0.075, 0.135, 0.070, 0.026, -0.35, 0)):
            dx, dy = a - cx, q - cy
            c, s = np.cos(rot), np.sin(rot)
            p, t = dx * c + dy * s, -dx * s + dy * c
            wide = ry * np.sqrt(np.clip(1 - (p / rx) ** 2, 0, 1)) ** 1.25
            m = 1 - smooth(np.abs(t) - wide, -0.004, 0.006)
            m = m * (np.abs(p) < rx)
            if vein:
                m = m * (1 - 0.8 * (1 - smooth(np.abs(t), 0.002, 0.009)) * (np.abs(p) < rx * 0.8))
            f = np.maximum(f, m)
        # the bud, pointed at the top
        t = np.clip((q + 0.165) / 0.17, 0, 1)
        wide = 0.052 * np.sin(np.pi * t ** 0.75) ** 0.9
        bud = (1 - smooth(a - wide, -0.004, 0.006)) * (q > -0.165) * (q < 0.005)
        bud = bud * (1 - 0.7 * (1 - smooth(np.abs(a - wide * 0.45), 0.002, 0.007)) * (t > 0.25))
        f = np.maximum(f, bud)
        f = np.maximum(f, (1 - smooth(a, 0.006, 0.013)) * (q > 0) * (q < 0.19))      # the stem
        return f

    fig = np.maximum(sprig(u, 0.25), sprig(half, 0.75))
    # the ogee stems that frame them
    wave = 0.25 + 0.17 * np.cos(2 * np.pi * (v - 0.25))
    for s in (u, half):
        ww = wave if s is u else 0.25 + 0.17 * np.cos(2 * np.pi * (v - 0.75))
        d = np.abs(np.abs(s) - ww)
        fig = np.maximum(fig, (1 - smooth(d, 0.012, 0.024)) * 0.9)
    return fig


def panelling(r, h, w, wood, top, height, img, ht):
    """A wood dado from `top` down: rail, raised panels every metre, skirting."""
    y, x = grid(h, w)
    g = woodgrain(r, h, w, along_x=False, ring=34)
    gx = woodgrain(r, h, w, along_x=True, ring=30)
    d = np.zeros((h, w))
    face = mul(fill(h, w, wood), 0.72 + 0.5 * g)
    rail = mul(fill(h, w, wood), 0.78 + 0.45 * gx)
    zone = y >= top
    z = np.zeros((h, w))
    img = np.where(zone[..., None], face, img)
    # panels
    pw = M
    p0, p1 = top + 0.20 * M, h - 0.36 * M
    px = x % pw
    sd = box_sdf(y, px, p0, 0.10 * pw, p1, 0.90 * pw)
    z = np.where(zone, 14.0, 0)
    z = np.where(zone & (sd > 0), 14 - 12 * smooth(sd, 0, 0.02 * M) + 9 * smooth(sd, 0.045 * M, 0.10 * M), z)
    # rails run the other way
    cross = zone & ((y < p0) | (y > p1))
    img = np.where(cross[..., None], rail, img)
    # chair rail: a rounded bead over a step
    t = (y - top) / (0.11 * M)
    bead = zone & (t < 1)
    z = np.where(bead, 16 + 16 * np.sqrt(np.clip(1 - ((t - 0.45) / 0.55) ** 2, 0, 1)), z)
    # skirting
    sk0 = h - 0.30 * M
    t = (y - sk0) / (0.30 * M)
    skirt = t >= 0
    z = np.where(skirt, 18 + 8 * smooth(t, 0, 0.18), z)
    img = np.where((bead | skirt)[..., None], rail * 0.92, img)
    ht = np.where(zone, z, ht)
    return img, ht


def crown(r, h, w, tone, img, ht, deep=0.26):
    y, x = grid(h, w)
    t = y / (deep * M)
    z = np.where(t < 0.35, 30.0, np.where(t < 0.8, 30 - 18 * smooth(t, 0.35, 0.8), 10.0))
    z = z + np.where(np.abs(t - 0.9) < 0.1, 5 * (1 - ((t - 0.9) / 0.1) ** 2), 0)
    n = fbm(r, h, w, 40, 4)
    c = mul(fill(h, w, tone), 0.86 + 0.2 * n)
    # dentils
    k = (x / (0.0625 * M)) % 2 < 1.1
    z = np.where((t > 0.42) & (t < 0.62) & k, z + 9, z)
    on = t < 1
    return np.where(on[..., None], c, img), np.where(on, z, ht)


def estate(key, paper, motif, wood, crown_tone, gilt=0.0, stripes=False, age=1.0):
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    base = fbm(r, h, w, 180, 5)
    fine = fbm(r, h, w, 5, 2)
    fig = damask(h, w, M * 0.5)
    img = fill(h, w, paper)
    img = lerp(img, fill(h, w, motif), fig * (0.72 + 0.2 * fine))
    if stripes:
        s = (x / (M * 0.25)) % 1.0
        img = mul(img, 1 - 0.10 * (s < 0.5))
    img = mul(img, 0.86 + 0.22 * base + 0.08 * (fine - 0.5))
    # each drop of paper has aged a little differently, and its seam has lifted
    drop = np.floor(x / (M * 0.5)).astype(int)
    tone = 1 + (r.random(9)[drop % 8] - 0.5) * 0.07 * age
    img = mul(img, tone)
    seam = np.exp(-((x % (M * 0.5)) / 2.2) ** 2)
    ht = fig * 1.2 + seam * 2.0 + (fine - 0.5) * 0.8
    # damp: brown tide marks from the ceiling, dark runs
    wet = stains(r, h, w, 7, 0.25 * M, 0.75 * M) * smooth(1 - y / h, 0.35, 0.95) * age
    rim = np.clip(1 - np.abs(wet - 0.30) / 0.10, 0, 1) * (wet > 0.05) * age
    img = lerp(img, img * col(0.72, 0.62, 0.48), wet * 0.75)
    img = lerp(img, img * col(0.55, 0.42, 0.28), rim * 0.5)
    ru = runs(r, h, w, 16, int(2.0 * M), int(0.24 * M), 5)
    img = lerp(img, img * col(0.58, 0.50, 0.40), ru * 0.65 * age)
    # smoke and hands above the rail
    y0 = h - int(1.18 * M)
    img = mul(img, 1 - 0.24 * smooth(y, y0 - 0.8 * M, y0) - 0.20 * (1 - smooth(y, 0.2 * M, 1.1 * M)))
    img, ht = panelling(r, h, w, wood, y0, h, img, ht)
    img, ht = crown(r, h, w, crown_tone, img, ht)
    img = ao(img, ht, 9, 0.05)
    img = ao(img, ht, 26, 0.022)
    img = relief(img, ht, 0.11)
    img = dirt_down(img, 0.15 + 0.40 * age, 0.86)
    if gilt:
        pass
    return img, ht


# ------------------------------------------------------------------ stone, brick, rock

def ashlar(r, h, w, course, lo, hi, joint, rough, wander=2.0):
    """Coursed stone: (height, block id, inside distance). Blocks wrap round the texture."""
    y, x = grid(h, w)
    wy = (noise(r, h, w, 60) - 0.5) * wander * 2
    wx = (noise(r, h, w, 60) - 0.5) * wander * 2
    yy, xx = (y + wy) % h, (x + wx) % w
    rows = max(1, round(h / course))
    edges = np.linspace(0, h, rows + 1)
    if rows > 2:
        edges[1:-1] += r.uniform(-0.10, 0.10, rows - 1) * course
    ids = np.zeros((h, w), int)
    d = np.zeros((h, w))
    n = 0
    for i in range(rows):
        y0, y1 = edges[i], edges[i + 1]
        cuts = [0.0]
        while cuts[-1] < w - lo:
            cuts.append(cuts[-1] + r.uniform(lo, hi))
        cuts = np.array(cuts) * (w / cuts[-1])
        off = r.uniform(0, w)
        inrow = (yy >= y0) & (yy < y1)
        for j in range(len(cuts) - 1):
            wide = cuts[j + 1] - cuts[j]
            local = (xx - off - cuts[j]) % w
            m = inrow & (local < wide)
            sd = box_sdf(yy, local, y0 + joint / 2, joint / 2, y1 - joint / 2, wide - joint / 2, r.uniform(2, 7))
            d = np.where(m, sd, d)
            ids = np.where(m, n, ids)
            n += 1
    return d, ids, n


def masonry(key, stone, mortar, course=0.40, lo=0.45, hi=0.95, joint=7, vary=0.16, rough=1.0, moss=0.0, wet=0.0, soot=0.0, hue=0.03):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    d, ids, n = ashlar(r, h, w, course * M, lo * M, hi * M, joint, rough, 3.0 * rough)
    chip = (fbm(r, h, w, 26, 4) - 0.5) * 9 * rough
    inside = smooth(d + chip, 0, 9)
    pits = fbm(r, h, w, 10, 4)
    big = fbm(r, h, w, 90, 5)
    lean = r.uniform(-1, 1, (n, 2))
    face = pits * 6 * rough + big * 10 * rough + r.uniform(0, 9, n)[ids]
    ht = inside * (22 + face)
    tone = 1 + r.uniform(-vary, vary, n)[ids]
    warm = r.uniform(-hue, hue, n)[ids]
    c = mul(fill(h, w, stone), tone)
    c[..., 0] *= 1 + warm
    c[..., 2] *= 1 - warm
    c = mul(c, 0.70 + 0.34 * big + 0.22 * pits)
    speck = smooth(noise(r, h, w, 5), 0.78, 0.95)
    c = mul(c, 1 - 0.22 * speck)
    mo = mul(fill(h, w, mortar), 0.75 + 0.45 * fbm(r, h, w, 8, 3))
    img = lerp(mo, c, inside)
    img = ao(img, ht, 7, 0.05)
    img = ao(img, ht, 20, 0.022)
    img = relief(img, ht, 0.085)
    if soot:
        s = stains(r, h, w, 5, 0.4 * M, 1.1 * M) * soot
        img = lerp(img, img * 0.35, s)
    ru = runs(r, h, w, 12, int(2.6 * M), 0, 8)
    img = lerp(img, img * col(0.50, 0.48, 0.44), ru * 0.7)
    lime = runs(r, h, w, 4, int(1.6 * M), int(0.9 * M), 4)
    img = lerp(img, fill(h, w, stone * 1.35), lime * 0.35)
    if moss:
        m = smooth(fbm(r, h, w, 60, 5) + (y / h - 0.62) * 0.9 - inside * 0.15, 0.60, 0.85) * moss
        mc = mul(fill(h, w, (0.20, 0.25, 0.11)), 0.6 + 0.8 * fbm(r, h, w, 6, 2))
        img = lerp(img, mc, m * 0.85)
        ht = ht + m * 4
    img = dirt_down(img, 0.5, 0.70, (0.45, 0.42, 0.36))
    return np.clip(img, 0, 1), ht


def brick(key, tone, mortar):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    ch = h / 48
    row = np.floor(y / ch).astype(int)
    bw = w / 16
    off = (row % 2) * bw / 2
    xx = (x + off + (noise(r, h, w, 40) - 0.5) * 3) % w
    c = np.floor(xx / bw).astype(int)
    sd = box_sdf(y % ch, xx % bw, 2.2, 2.2, ch - 2.2, bw - 2.2, 2)
    inside = smooth(sd + (fbm(r, h, w, 12, 3) - 0.5) * 5, 0, 3.4)
    ids = (row * 17 + c) % 811
    t = 1 + r.uniform(-0.20, 0.17, 811)[ids]
    burnt = r.random(811)[ids] < 0.13
    img = mul(fill(h, w, tone), t * (0.78 + 0.36 * fbm(r, h, w, 9, 4)))
    img = np.where(burnt[..., None], img * col(0.55, 0.52, 0.62), img)
    ht = inside * (10 + r.uniform(0, 5, 811)[ids]) + fbm(r, h, w, 6, 2) * 2.5
    mo = mul(fill(h, w, mortar), 0.7 + 0.5 * fbm(r, h, w, 6, 2))
    img = lerp(mo, img, inside)
    img = ao(img, ht, 5, 0.06)
    img = relief(img, ht, 0.12)
    big = fbm(r, h, w, 200, 5)
    img = mul(img, 0.80 + 0.32 * big)
    eff = smooth(fbm(r, h, w, 110, 5), 0.68, 0.95)       # salt bloom
    img = lerp(img, fill(h, w, (0.62, 0.58, 0.54)), eff * 0.26)
    ru = runs(r, h, w, 14, int(2.4 * M), 0, 7)
    img = lerp(img, img * 0.45, ru * 0.65)
    img = dirt_down(img, 0.6, 0.72, (0.40, 0.44, 0.36))
    return img, ht


def rock(key, tone):
    r = rng(key)
    h = w = W4
    d1, d2, ids = cells(r, h // 2, w // 2, 46)
    up = lambda a: np.kron(a, np.ones((2, 2)))
    e = blur(up(d2 - d1), 2)
    ids = up(ids).astype(int)
    big = fbm(r, h, w, 170, 6)
    fine = fbm(r, h, w, 22, 5)
    ht = big * 60 + smooth(e, 0, 26) * 16 + fine * 16
    img = mul(fill(h, w, tone), (0.62 + 0.55 * big) * (0.75 + 0.5 * fine) * (1 + r.uniform(-0.12, 0.12, 60)[ids]))
    img = ao(img, ht, 14, 0.035)
    img = relief(img, ht, 0.10)
    ru = runs(r, h, w, 12, int(3.0 * M), 0, 9)
    img = lerp(img, img * col(0.5, 0.52, 0.5), ru * 0.7)
    img = dirt_down(img, 0.4, 0.7)
    return img, ht


# ------------------------------------------------------------------ plaster, tile, boards

def plaster(key, paint, wood, rail, age=1.0, dado=(0.60, 0.62, 0.58)):
    """Old paint over plaster, blown off in places, a darker dado and a thin rail."""
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    big = fbm(r, h, w, 220, 5)
    trowel = fbm(r, h, w, 40, 4, (0.6, 1.8))
    top = h - int(rail * M)
    img = mul(fill(h, w, paint), 0.78 + 0.12 * (1 - age) + (0.12 + 0.18 * age) * big + 0.10 * trowel)
    low = mul(fill(h, w, np.asarray(paint) * col(*dado)), 0.80 + 0.12 * (1 - age) + (0.10 + 0.18 * age) * big + 0.1 * trowel)
    img = np.where((y > top)[..., None], low, img)
    ht = trowel * (1.5 + 3.5 * age)
    # blown paint: pale plaster under a dark lip
    f = fbm(r, h, w, 120, 6) + 0.10 * smooth(y / h, 0.55, 1.0) + 0.06 * (1 - smooth(y / h, 0, 0.25))
    cut = 0.745 + 0.30 * (1 - age)   # less of the paint has blown on a younger wall
    off = smooth(f, cut - 0.01, cut + 0.01) * (age > 0)
    lip = np.clip(1 - np.abs(f - cut) / 0.014, 0, 1) * (age > 0)
    raw = mul(fill(h, w, (0.50, 0.46, 0.38)), 0.72 + 0.5 * fbm(r, h, w, 14, 4))
    img = lerp(img, raw, off)
    img = mul(img, 1 - 0.35 * lip)
    ht = ht - off * 7
    ck = np.zeros((h, w))
    for k in range(5):
        c = crack(r, h, w, int(r.uniform(0.8, 2.4) * M), wander=0.8, branch=0.012)
        if k < round(5 * age ** 1.5):
            ck = np.maximum(ck, c)
    img = mul(img, 1 - 0.6 * ck)
    ht = ht - ck * 5
    wet = stains(r, h, w, 6, 0.3 * M, 0.9 * M) * (1 - smooth(y / h, 0.25, 0.75))
    img = lerp(img, img * col(0.62, 0.54, 0.40), wet * 0.7 * age)
    ru = runs(r, h, w, 22, int(2.6 * M), 0, 6)
    img = lerp(img, img * col(0.52, 0.48, 0.40), ru * 0.75 * age)
    # rail and skirting
    t = (y - top) / (0.07 * M)
    g = woodgrain(r, h, w, True, 26)
    on = (t >= 0) & (t < 1)
    wd = mul(fill(h, w, wood), 0.75 + 0.5 * g)
    img = np.where(on[..., None], wd, img)
    ht = np.where(on, 14 + 8 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)), ht)
    sk = y > h - 0.24 * M
    img = np.where(sk[..., None], wd * 0.75, img)
    ht = np.where(sk, 14, ht)
    img = ao(img, ht, 12, 0.03)
    img = relief(img, ht, 0.12)
    img = dirt_down(img, 0.15 + 0.45 * age, 0.80)
    return img, ht


def tiled(key, tile, band, paint, tall, size=0.25, grout=0.55, broken=0.05):
    """Glazed tile to `tall` metres with a coloured band, sweating paint above."""
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    big = fbm(r, h, w, 200, 5)
    img = mul(fill(h, w, paint), 0.80 + 0.26 * big + 0.08 * fbm(r, h, w, 12, 3))
    ht = fbm(r, h, w, 30, 4) * 5
    wet = stains(r, h, w, 8, 0.25 * M, 0.9 * M)
    img = lerp(img, img * col(0.66, 0.64, 0.50), wet * 0.6)
    ru = runs(r, h, w, 24, int(2.4 * M), 0, 6)
    img = lerp(img, img * col(0.56, 0.54, 0.44), ru * 0.75)
    flake = smooth(fbm(r, h, w, 60, 6), 0.80, 0.82)
    if tall < 4:
        img = lerp(img, mul(fill(h, w, (0.48, 0.44, 0.38)), 0.7 + 0.5 * fbm(r, h, w, 10, 3)), flake)
        ht = ht - flake * 6
    top = h - int(tall * M)
    s = size * M
    ty = (y - top) % s
    tx = x % s
    ids = (np.floor((y - top) / s).astype(int) * 31 + np.floor(x / s).astype(int)) % 997
    sd = box_sdf(ty, tx, 2.4, 2.4, s - 2.4, s - 2.4, 5)
    inn = smooth(sd, 0, 4)
    t = 1 + r.uniform(-0.09, 0.05, 997)[ids]
    dull = r.random(997)[ids] < 0.10
    c = mul(fill(h, w, tile), t * (0.90 + 0.14 * noise(r, h, w, 40)))
    c = np.where(dull[..., None], c * col(0.84, 0.80, 0.68), c)
    crz = np.zeros((h, w))
    for _ in range(int(20 * tall / 4)):
        crz = np.maximum(crz, crack(r, h, w, int(0.3 * M), wander=0.9, down=0.0, branch=0.03, y0=r.uniform(top, h)))
    c = mul(c, 1 - 0.5 * crz)
    g = mul(fill(h, w, np.asarray(tile) * grout * col(1.0, 0.94, 0.82)), 0.6 + 0.6 * fbm(r, h, w, 20, 3))
    c = lerp(g, c, inn)
    z = inn * (12 + r.uniform(0, 2.5, 997)[ids])
    gone = (r.random(997)[ids] < broken * 0.35)
    bare = mul(fill(h, w, (0.36, 0.33, 0.28)), 0.6 + 0.7 * fbm(r, h, w, 10, 3))
    c = np.where((gone & (sd > 0))[..., None], bare, c)
    z = np.where(gone & (sd > 0), 2, z)
    low = y >= top
    img = np.where(low[..., None], c, img)
    ht = np.where(low, z, ht)
    if tall < 4:
        t = (y - (top - 0.10 * M)) / (0.10 * M)
        on = (t >= 0) & (t < 1)
        bs = x % (s * 0.5)
        bc = mul(fill(h, w, band), (0.82 + 0.25 * noise(r, h, w, 20)) * (0.55 + 0.45 * smooth(np.minimum(bs, s * 0.5 - bs), 0, 3)))
        img = np.where(on[..., None], bc, img)
        ht = np.where(on, 12 + 6 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)), ht)
    # a dirty film low down and rust from the fixings
    film = smooth(y / h, 0.72, 1.0) * (0.35 + 0.65 * fbm(r, h, w, 80, 4))
    img = lerp(img, img * col(0.62, 0.56, 0.42), film * 0.7)
    ru2 = runs(r, h, w, 5, int(1.0 * M), max(top, 0) + int(0.2 * M), 5)
    img = lerp(img, img * col(0.66, 0.42, 0.24), ru2 * 0.75)
    if tall >= 4:
        img = lerp(img, img * col(0.66, 0.66, 0.56), ru * 0.5)
    img = ao(img, ht, 5, 0.04)
    img = relief(img, ht, 0.07)
    return img, ht


def acoustic(key):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    s = M
    ty, tx = y % s, x % s
    sd = box_sdf(ty, tx, 3, 3, s - 3, s - 3, 3)
    ids = (np.floor(y / s) * 7 + np.floor(x / s)).astype(int) % 97
    img = mul(fill(h, w, (0.46, 0.48, 0.47)), (1 + r.uniform(-0.10, 0.06, 97)[ids]) * (0.85 + 0.2 * fbm(r, h, w, 60, 4)))
    ht = smooth(sd, 0, 9) * 16
    p = 0.0625 * M
    hx = (tx + p / 2) % p - p / 2
    hy = (ty + p / 2) % p - p / 2
    hole = (1 - smooth(np.hypot(hx, hy), 2.0, 3.6)) * (sd > 0.07 * M)
    img = mul(img, 1 - 0.75 * hole)
    ht = ht - hole * 7
    for _ in range(9):   # corner screws
        pass
    scr = np.hypot(np.minimum(tx, s - tx) - 13, np.minimum(ty, s - ty) - 13)
    img = np.where((scr < 4)[..., None], fill(h, w, (0.62, 0.62, 0.58)) * (0.7 + 0.3 * smooth(scr, 0, 3))[..., None], img)
    dado = y > h - 0.88 * M
    ply = mul(fill(h, w, (0.22, 0.23, 0.24)), 0.75 + 0.4 * fbm(r, h, w, 30, 4))
    img = np.where(dado[..., None], ply, img)
    ht = np.where(dado, 12, ht)
    t = (y - (h - 0.94 * M)) / (0.06 * M)
    on = (t >= 0) & (t < 1)
    img = np.where(on[..., None], fill(h, w, (0.40, 0.41, 0.42)), img)
    ht = np.where(on, 24, ht)
    img = lerp(img, img * col(0.70, 0.62, 0.46), stains(r, h, w, 5, 0.3 * M, 0.7 * M) * 0.5)
    img = ao(img, ht, 8, 0.05)
    img = relief(img, ht, 0.10)
    img = dirt_down(img, 0.5, 0.8)
    return img, ht


def panelled(key, wood, upper, boards=0.125, frieze=0.78, deco=True, age=1.0):
    """Tongue-and-groove to the picture rail, a papered or painted frieze above."""
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    b = boards * M
    ids = np.floor(x / b).astype(int) % 64
    g = np.zeros((h, w))
    big = woodgrain(r, h, w * 1, False, 40)
    roll = r.integers(0, h, 64)
    for i in range(64):
        m = ids[0] == i
        g[:, m] = np.roll(big[:, m], roll[i], 0)
    lx = x % b
    e = np.minimum(lx, b - lx)
    groove = smooth(e, 0, 5)
    img = mul(fill(h, w, wood), (1 + r.uniform(-0.16, 0.14, 64)[ids]) * (0.62 + 0.62 * g))
    ht = groove * 9 + g * 1.5
    img = mul(img, 0.45 + 0.55 * groove)
    top = int(frieze * M)
    fr = y < top
    c = mul(fill(h, w, upper), 0.80 + 0.26 * fbm(r, h, w, 90, 5))
    if deco:
        fg = damask(h, w, M * 0.5)
        c = mul(c, 1 - 0.18 * fg)
    ru = runs(r, h, w, 14, int(1.2 * M), 0, 7)
    c = lerp(c, c * col(0.58, 0.48, 0.34), ru * 0.8 * age)
    img = np.where(fr[..., None], c, img)
    ht = np.where(fr, 2, ht)
    gx = woodgrain(r, h, w, True, 26)
    rail = mul(fill(h, w, wood), 0.8 + 0.5 * gx)
    for a, bb, z in ((top, top + 0.12 * M, 22), (0, 0.12 * M, 22), (h - 0.30 * M, h, 18)):
        t = (y - a) / (bb - a)
        on = (t >= 0) & (t < 1)
        img = np.where(on[..., None], rail, img)
        ht = np.where(on, z + 7 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)), ht)
    img = ao(img, ht, 10, 0.035)
    img = relief(img, ht, 0.11)
    img = mul(img, 0.86 + 0.24 * fbm(r, h, w, 260, 4))
    img = dirt_down(img, 0.15 + 0.40 * age, 0.82)
    return img, ht


def boards_wall(key, tone):
    img, ht = planks(key, tone, 0.20, along_x=True, gap=5, nails=True, worn=0.4)
    return dirt_down(img, 0.6, 0.72), ht


def hedge(key):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    ht = fbm(r, h, w, 170, 3) * 60
    img = mul(fill(h, w, (0.045, 0.075, 0.035)), 0.7 + 0.5 * fbm(r, h, w, 30, 3))
    # leaves, laid back to front, each a small lit almond
    n = 5200
    depth = np.sort(r.random(n))
    for k in range(n):
        cy, cx = r.random() * h, r.random() * w
        L = r.uniform(9, 17)
        a = r.random() * np.pi
        R = int(L) + 2
        ys = (np.arange(-R, R + 1) + int(cy)) % h
        xs = (np.arange(-R, R + 1) + int(cx)) % w
        yy, xx = np.mgrid[-R:R + 1, -R:R + 1]
        p = xx * np.cos(a) + yy * np.sin(a)
        q = -xx * np.sin(a) + yy * np.cos(a)
        m = (np.abs(p) < L) & (np.abs(q) < L * 0.42 * (1 - (p / L) ** 2))
        c = np.array([0.13, 0.22, 0.085]) * (0.35 + 1.05 * depth[k]) * r.uniform(0.75, 1.2)
        if r.random() < 0.04:
            c = np.array([0.24, 0.19, 0.08]) * (0.4 + 0.8 * depth[k])
        sub = img[np.ix_(ys, xs)]
        sh = 1.12 - 0.35 * (q > 0) - 0.12 * (np.abs(q) < 1.2)
        sub[m] = (c[None] * sh[m][:, None])
        img[np.ix_(ys, xs)] = sub
        hs = ht[np.ix_(ys, xs)]
        hs[m] = 20 + 46 * depth[k] + (q[m] < 0) * 4
        ht[np.ix_(ys, xs)] = hs
    img = mul(img, 0.55 + 0.75 * fbm(r, h, w, 180, 4))
    img = dirt_down(img, 0.75, 0.62, (0.35, 0.33, 0.30))
    return img, ht * 0.35


# ------------------------------------------------------------------ floors

def planks(key, tone, wide=0.16, along_x=True, gap=4, nails=True, worn=0.5, vary=0.17, polish=0.0, age=1.0):
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    rows = int(round(4 / wide / 2) * 2)
    bh = h / rows
    row = np.floor(y / bh).astype(int)
    ly = y - row * bh
    img = np.zeros((h, w, 3))
    ht = np.zeros((h, w))
    tone = np.asarray(tone, float)
    for i in range(rows):
        y0, y1 = int(round(i * bh)), int(round((i + 1) * bh))
        cuts = [0]
        while cuts[-1] < w - 1.0 * M:
            cuts.append(cuts[-1] + int(r.uniform(1.0, 2.2) * M))
        cuts = (np.array(cuts) * w / cuts[-1]).astype(int)
        off = r.integers(0, w)
        for j in range(len(cuts) - 1):
            n = cuts[j + 1] - cuts[j]
            g = woodgrain(r, y1 - y0, n, True, r.uniform(16, 40), r.uniform(0.6, 1.5))
            yy, xx = np.mgrid[0:y1 - y0, 0:n].astype(float)
            ed = np.minimum(yy, y1 - y0 - 1 - yy)
            en = np.minimum(xx, n - 1 - xx)
            e = np.minimum(ed, en)
            prof = smooth(e, 0, gap)
            cup = -((yy / (y1 - y0) - 0.5) ** 2) * 6
            c = tone * (1 + r.uniform(-vary, vary)) * col(1 + r.uniform(-0.03, 0.03), 1, 1 + r.uniform(-0.05, 0.05))
            p = fill(y1 - y0, n, c)
            p = mul(p, (0.60 + 0.62 * g) * (0.22 + 0.78 * prof))
            z = prof * 12 + g * 1.6 + cup + r.uniform(0, 2.5)
            if nails:
                for nx in (9, n - 10):
                    for ny in (0.25, 0.75):
                        dd = np.hypot(yy - ny * (y1 - y0), xx - nx)
                        p = np.where((dd < 3.0)[..., None], col(0.10, 0.09, 0.085)[None, None], p)
                        p = mul(p, 1 - 0.3 * np.exp(-(dd / 7) ** 2))
            xs = (np.arange(n) + cuts[j] + off) % w
            img[y0:y1, xs] = p
            ht[y0:y1, xs] = z
    big = fbm(r, h, w, 210, 5)
    img = mul(img, 0.78 + 0.34 * big)
    pale = smooth(fbm(r, h, w, 150, 4), 0.55, 0.9)
    grey = img.mean(2, keepdims=True) * col(1.10, 1.02, 0.92)[None, None]
    img = lerp(img, grey * 1.12, pale * worn * 0.6 * age)
    st = stains(r, h, w, 6, 0.10 * M, 0.45 * M)
    img = lerp(img, img * 0.42, st * 0.7 * age)
    scr = smooth(noise(r, h, w, 1.6, (0.8, 22)), 0.90, 0.99)
    img = mul(img, 1 + 0.22 * scr * age)
    img = ao(img, ht, 5, 0.05)
    img = relief(img, ht, 0.10)
    if not along_x:
        img, ht = np.transpose(img, (1, 0, 2)), ht.T
    return img, ht


def flagstones(key, stone, wet=0.0, moss=0.0, size=(0.55, 0.60, 1.25), joint=8):
    r = rng(key)
    h = w = W4
    d, ids, n = ashlar(r, h, w, size[0] * M, size[1] * M, size[2] * M, joint, 1.0, 5.0)
    chip = (fbm(r, h, w, 30, 4) - 0.5) * 10
    inn = smooth(d + chip, 0, 8)
    big, fine = fbm(r, h, w, 120, 5), fbm(r, h, w, 12, 4)
    tilt = r.uniform(0, 9, n)[ids]
    ht = inn * (16 + tilt + big * 7 + fine * 5)
    img = mul(fill(h, w, stone), (1 + r.uniform(-0.17, 0.15, n)[ids]) * (0.66 + 0.40 * big + 0.24 * fine))
    warm = r.uniform(-0.04, 0.04, n)[ids]
    img[..., 0] *= 1 + warm
    img[..., 2] *= 1 - warm
    # the middle of each stone is worn pale
    img = mul(img, 0.92 + 0.14 * smooth(d, 0, 40))
    ck = np.zeros((h, w))
    for _ in range(7):
        ck = np.maximum(ck, crack(r, h, w, int(r.uniform(0.3, 1.0) * M), wander=0.7, down=0.0, branch=0.02))
    ck *= inn
    img = mul(img, 1 - 0.55 * ck)
    ht -= ck * 8
    mud = mul(fill(h, w, (0.13, 0.115, 0.09)), 0.6 + 0.7 * fbm(r, h, w, 8, 3))
    if moss:
        mud = lerp(mud, mul(fill(h, w, (0.15, 0.19, 0.08)), 0.6 + 0.8 * fine), smooth(big, 0.4, 0.8) * moss)
    img = lerp(mud, img, inn)
    st = stains(r, h, w, 6, 0.2 * M, 0.7 * M)
    img = lerp(img, img * 0.45, st * 0.65)
    img = ao(img, ht, 6, 0.05)
    img = relief(img, ht, 0.09)
    return img, ht


def checker(key, a, b, size=0.5):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    s = size * M
    ty, tx = y % s, x % s
    cy, cx = np.floor(y / s).astype(int), np.floor(x / s).astype(int)
    ids = (cy * 13 + cx) % 101
    sd = box_sdf(ty, tx, 1.8, 1.8, s - 1.8, s - 1.8, 2)
    inn = smooth(sd, 0, 3)
    vein = fbm(r, h, w, 44, 5, (1.0, 1.6))
    v2 = np.clip(1 - np.abs(vein - 0.5) / 0.05, 0, 1)
    A = mul(fill(h, w, a), 0.88 + 0.2 * vein) * (1 - 0.18 * v2)[..., None]
    B = lerp(mul(fill(h, w, b), 0.80 + 0.4 * vein), fill(h, w, np.asarray(b) * 1.7), v2 * 0.30)
    img = np.where((((cy + cx) % 2) == 0)[..., None], A, B)
    img = mul(img, 1 + r.uniform(-0.09, 0.06, 101)[ids])
    ht = inn * (9 + r.uniform(0, 2.2, 101)[ids])
    img = mul(img, 0.40 + 0.60 * inn)
    scuff = smooth(noise(r, h, w, 2.0, (0.9, 14)), 0.86, 0.99)
    img = mul(img, 1 - 0.18 * scuff)
    ck = np.zeros((h, w))
    for _ in range(6):
        ck = np.maximum(ck, crack(r, h, w, int(0.7 * M), wander=0.7, down=0.0))
    img = mul(img, 1 - 0.45 * ck)
    walk = fbm(r, h, w, 180, 5)
    img = lerp(img, img * col(0.62, 0.56, 0.44), smooth(walk, 0.45, 0.95) * 0.7)
    st = stains(r, h, w, 5, 0.10 * M, 0.4 * M)
    img = lerp(img, img * col(0.45, 0.38, 0.28), st * 0.7)
    img = relief(img, ht, 0.08)
    return img, ht


def tiles_floor(key, base, size=0.25, grout=0.5, vary=0.07, dirt=0.7, chips=False, rnd=4, odd=None, stain=1.0):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    s = size * M
    ty, tx = y % s, x % s
    ids = (np.floor(y / s) * 37 + np.floor(x / s)).astype(int) % 1021
    sd = box_sdf(ty, tx, 2.2, 2.2, s - 2.2, s - 2.2, rnd)
    inn = smooth(sd, 0, 3.4)
    c = mul(fill(h, w, base), (1 + r.uniform(-vary, vary * 0.7, 1021)[ids]))
    if odd is not None:
        m = r.random(1021)[ids] < 0.10
        c = np.where(m[..., None], fill(h, w, odd), c)
    if chips:
        for tone, amt in ((0.62, 0.80), (1.18, 0.80), (0.45, 0.90)):
            c = lerp(c, c * tone, smooth(noise(r, h, w, 5), amt, amt + 0.05))
    c = mul(c, 0.86 + 0.2 * fbm(r, h, w, 70, 4))
    g = mul(fill(h, w, np.asarray(base) * grout * col(1, 0.93, 0.80)), 0.6 + 0.6 * fbm(r, h, w, 24, 3))
    img = lerp(g, c, inn)
    ht = inn * (9 + r.uniform(0, 1.6, 1021)[ids])
    walk = fbm(r, h, w, 190, 5)
    img = lerp(img, img * col(0.60, 0.55, 0.44), smooth(walk, 0.4, 0.95) * dirt)
    st = stains(r, h, w, 7, 0.08 * M, 0.4 * M)
    img = lerp(img, img * col(0.50, 0.44, 0.34), st * 0.7 * stain)
    scuff = smooth(noise(r, h, w, 2.0, (0.9, 14)), 0.88, 0.99)
    img = mul(img, 1 - 0.22 * scuff)
    img = relief(img, ht, 0.08)
    return img, ht


def rubber(key):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    p = 0.0625 * M * 1.0
    dx, dy = (x % p) - p / 2, (y % p) - p / 2
    stud = 1 - smooth(np.hypot(dx, dy), p * 0.26, p * 0.36)
    s = M
    e = np.minimum(np.minimum(x % s, s - x % s), np.minimum(y % s, s - y % s))
    seam = smooth(e, 0, 5)
    big = fbm(r, h, w, 150, 5)
    img = mul(fill(h, w, (0.17, 0.185, 0.19)), 0.75 + 0.5 * big)
    img = mul(img, (1 + 0.35 * stud) * (0.35 + 0.65 * seam))
    ht = stud * 7 * (e > 8) + seam * 6
    dust = smooth(fbm(r, h, w, 120, 4), 0.55, 0.95) * (1 - stud)
    img = lerp(img, fill(h, w, (0.30, 0.29, 0.26)), dust * 0.4)
    img = relief(img, ht, 0.12)
    return img, ht


def carpet(key, base, gold, kind="lattice", age=1.0):
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    s = M
    u, v = (x % s) / s - 0.5, (y % s) / s - 0.5
    d = np.abs(u) + np.abs(v)
    f = np.zeros((h, w))
    f = np.maximum(f, 1 - smooth(np.abs(d - 0.40), 0.016, 0.028))
    f = np.maximum(f, (1 - smooth(np.abs(d - 0.34), 0.005, 0.012)) * 0.7)
    a = np.arctan2(v, u)
    rr = np.hypot(u, v)
    f = np.maximum(f, 1 - smooth(rr - (0.115 + 0.055 * np.cos(4 * a)), 0.0, 0.014))
    f = np.minimum(f, smooth(np.abs(rr - 0.06), 0.004, 0.014) + (rr > 0.09))
    uu, vv = ((x + s / 2) % s) / s - 0.5, ((y + s / 2) % s) / s - 0.5
    r2, a2 = np.hypot(uu, vv), np.arctan2(vv, uu)
    f = np.maximum(f, 1 - smooth(r2 - (0.055 + 0.03 * np.cos(4 * a2 + np.pi)), 0.0, 0.012))
    inside = (d < 0.34)
    img = mul(fill(h, w, base), np.where(inside, 0.72, 1.0))
    img = lerp(img, fill(h, w, gold), f * 0.88)
    pile = noise(r, h, w, 3)
    img = mul(img, 0.72 + 0.5 * pile)
    wear = smooth(fbm(r, h, w, 170, 5), 0.5, 0.95)
    g = img.mean(2, keepdims=True)
    img = lerp(img, img * 0.75 + g * 0.35, wear * 0.7 * age)
    st = stains(r, h, w, 6, 0.12 * M, 0.5 * M)
    img = lerp(img, img * 0.45, st * 0.7 * age)
    img = mul(img, 0.84 + 0.26 * fbm(r, h, w, 240, 4))
    return img, pile * 4 + f * 2


def shag(key, base, age=1.0):
    r = rng(born(key))
    h = w = W4
    pile = noise(r, h, w, 6, (1.6, 1.0))
    p2 = noise(r, h, w, 14)
    img = mul(fill(h, w, base), 0.45 + 0.62 * pile + 0.28 * p2)
    st = stains(r, h, w, 8, 0.15 * M, 0.6 * M)
    img = lerp(img, img * 0.45, st * 0.65 * age)
    img = mul(img, 0.80 + 0.32 * fbm(r, h, w, 220, 4))
    ht = pile * 12
    return relief(img, ht, 0.05), ht


def concrete(key, base, cracks=6, puddle=0.0, joints=0.0, stony=0.0):
    r = rng(key)
    h = w = W4
    y, x = grid(h, w)
    big, mid, fine = fbm(r, h, w, 230, 6), fbm(r, h, w, 50, 4), fbm(r, h, w, 6, 2)
    img = mul(fill(h, w, base), 0.62 + 0.42 * big + 0.18 * mid + 0.12 * fine)
    ht = big * 10 + mid * 4 + fine * 2
    pit = smooth(noise(r, h, w, 6), 0.90, 0.97)
    img = mul(img, 1 - 0.4 * pit)
    ht -= pit * 5
    if stony:
        d1, d2, ids = cells(r, h // 2, w // 2, 260)
        up = lambda a: np.kron(a, np.ones((2, 2)))
        rad = r.uniform(3, 11, 260)[ids]
        st = up(np.clip(1 - d1 / rad, 0, 1))
        img = lerp(img, mul(fill(h, w, np.asarray(base) * 1.5), 0.7 + 0.5 * fine), (st > 0.02) * stony)
        ht += np.sqrt(st) * 12
    if joints:
        s = joints * M
        e = np.minimum(np.minimum(x % s, s - x % s), np.minimum(y % s, s - y % s))
        j = smooth(e, 0, 5)
        img = mul(img, 0.4 + 0.6 * j)
        ht = ht * j + j * 5
    ck = np.zeros((h, w))
    for _ in range(cracks):
        ck = np.maximum(ck, crack(r, h, w, int(r.uniform(0.8, 2.6) * M), wander=0.7, down=0.0, branch=0.012))
    img = mul(img, 1 - 0.6 * ck)
    ht -= ck * 8
    st = stains(r, h, w, 7, 0.2 * M, 0.9 * M)
    img = lerp(img, img * col(0.46, 0.43, 0.38), st * 0.6)
    img = ao(img, ht, 6, 0.05)
    img = relief(img, ht, 0.09)
    return img, ht


def grass(key, base, tuft=1.0):
    r = rng(key)
    h = w = W4
    big = fbm(r, h, w, 200, 5)
    img = mul(fill(h, w, (0.10, 0.085, 0.055)), 0.7 + 0.5 * fbm(r, h, w, 12, 3))
    ht = big * 10
    n = 15000
    lit = r.random(n)
    for k in range(n):
        cy, cx = r.random() * h, r.random() * w
        if big[int(cy), int(cx)] < 0.22 and r.random() < 0.8:
            continue
        L = int(r.uniform(9, 24) * tuft)
        lean = r.normal(0, 0.45)
        c = np.asarray(base) * (0.55 + 0.95 * k / n) * (0.8 + 0.4 * lit[k])
        if lit[k] > 0.93:
            c = np.array([0.30, 0.26, 0.13]) * (0.5 + 0.6 * k / n)
        i = np.arange(L)
        ys = (int(cy) - i) % h
        xs = (cx + lean * i + lean * 0.03 * i * i).astype(int) % w
        s = (0.6 + 0.7 * i / L)[:, None]
        img[ys, xs] = c[None] * s
        img[ys, (xs + 1) % w] = c[None] * s * 0.8
        ht[ys, xs] = 8 + 12 * i / L
    img = mul(img, 0.68 + 0.55 * big)
    return img, ht


def gravel(key, base):
    r = rng(key)
    h = w = W4
    out = np.zeros((h, w))
    img = fill(h, w, np.asarray(base) * 0.35)
    for n, lo, hi in ((1500, 3, 6), (900, 5, 9)):
        d1, d2, ids = cells(r, h // 2, w // 2, min(n, 900))
        up = lambda a: np.kron(a, np.ones((2, 2)))
        e = up(d2 - d1)
        i = up(ids).astype(int)
        m = smooth(e, 0.6, 3.0)
        t = r.uniform(0.6, 1.25, 1600)[i]
        hue = r.uniform(-0.06, 0.06, 1600)[i]
        c = mul(fill(h, w, base), t)
        c[..., 0] *= 1 + hue
        c[..., 2] *= 1 - hue
        pick = r.random(1600)[i] < 0.75
        img = np.where((pick & (m > 0.2))[..., None], c * (0.35 + 0.65 * m)[..., None], img)
        out = np.where(pick & (m > 0.2), m * r.uniform(7, 16, 1600)[i], out)
    big = fbm(r, h, w, 200, 5)
    img = lerp(img, mul(fill(h, w, (0.16, 0.13, 0.09)), 0.6 + 0.6 * fbm(r, h, w, 9, 3)), smooth(big, 0.62, 0.92) * 0.75)
    img = ao(img, out, 5, 0.05)
    img = relief(img, out, 0.09)
    return mul(img, 0.78 + 0.35 * big), out


def water(key, deep=(0.045, 0.065, 0.062)):
    r = rng(key)
    h = w = W4
    n = fbm(r, h, w, 60, 5, (0.6, 1.6))
    s = fbm(r, h, w, 170, 4)
    img = lerp(fill(h, w, deep), fill(h, w, np.asarray(deep) * 2.0), n * 0.5)
    scum = smooth(s, 0.66, 0.9)
    img = lerp(img, mul(fill(h, w, (0.13, 0.13, 0.075)), 0.6 + 0.6 * n), scum * 0.6)
    return img, n * 16


# ------------------------------------------------------------------ ceilings

def ceiling_plaster(key, tone, beam, age=1.0):
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    big = fbm(r, h, w, 240, 5)
    img = mul(fill(h, w, tone), 0.76 + 0.14 * (1 - age) + (0.14 + 0.20 * age) * big + 0.08 * fbm(r, h, w, 14, 3))
    ht = fbm(r, h, w, 40, 4) * 4
    wet = stains(r, h, w, 6, 0.3 * M, 0.9 * M)
    rim = np.clip(1 - np.abs(wet - 0.28) / 0.09, 0, 1) * (wet > 0.04)
    img = lerp(img, img * col(0.72, 0.60, 0.42), wet * 0.7 * age)
    img = lerp(img, img * col(0.55, 0.40, 0.24), rim * 0.55 * age)
    ck = np.zeros((h, w))
    for k in range(7):
        c = crack(r, h, w, int(r.uniform(1, 3) * M), wander=0.7, down=0.0, branch=0.015)
        if k < round(7 * age ** 1.5):
            ck = np.maximum(ck, c)
    img = mul(img, 1 - 0.5 * ck)
    fl = smooth(fbm(r, h, w, 80, 6), 0.80, 0.82) * (age > 0.7)   # holes down to the lath: the deep rooms only
    lath = mul(fill(h, w, (0.24, 0.17, 0.11)), 0.5 + 0.6 * ((y % 14) < 10) * woodgrain(r, h, w, True, 20))
    img = lerp(img, lath, fl)
    ht -= fl * 10
    g = woodgrain(r, h, w, True, 30)
    for c in (0.5, 1.5, 2.5, 3.5) if beam == 1 else (0.5, 2.5):
        d = np.abs(y - (c * 2 % 4 if beam != 1 else c) * M)
        t = d / (0.13 * M)
        on = t < 1
        bw = mul(fill(h, w, (0.20, 0.125, 0.08)), 0.65 + 0.55 * g)
        img = np.where(on[..., None], bw, img)
        ht = np.where(on, 26 - 8 * smooth(t, 0.7, 1.0), ht)
    img = ao(img, ht, 16, 0.03)
    img = relief(img, ht, 0.08)
    return img, ht


def ceiling_drop(key, age=1.0):
    r = rng(born(key))
    h = w = W4
    y, x = grid(h, w)
    s = M
    ty, tx = y % s, x % s
    e = np.minimum(np.minimum(tx, s - tx), np.minimum(ty, s - ty))
    ids = (np.floor(y / s) * 5 + np.floor(x / s)).astype(int) % 23
    worm = smooth(fbm(r, h, w, 9, 3, (1, 1.5)), 0.70, 0.84)
    img = mul(fill(h, w, (0.74, 0.74, 0.69)), (1 + r.uniform(-0.10, 0.04, 23)[ids] * (0.35 + 0.65 * age)) * (1 - (0.12 + 0.20 * age) * worm))
    ht = 6 - worm * 4
    bar = e < 6
    img = np.where(bar[..., None], fill(h, w, (0.60, 0.61, 0.60)), img)
    ht = np.where(bar, 14, ht)
    img = mul(img, 1 - 0.55 * np.exp(-((e - 8) / 5) ** 2) * (e >= 6))
    wet = stains(r, h, w, 5, 0.3 * M, 0.8 * M)
    rim = np.clip(1 - np.abs(wet - 0.28) / 0.09, 0, 1) * (wet > 0.04)
    img = lerp(img, img * col(0.74, 0.62, 0.42), wet * 0.65 * age)
    img = lerp(img, img * col(0.58, 0.42, 0.25), rim * 0.6 * age)
    gone = (ids == 9) & (age > 0.7)
    img = np.where((gone & ~bar)[..., None], img * 0.07, img)
    img = relief(img, ht, 0.08)
    return img, ht
