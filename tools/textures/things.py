"""Furniture, metal, cloth and the pictures that fit one face. Materials cover one metre at 64
texels (small patterns repeat); pictures are painted at the size the thing is seen."""
from walls import *
from PIL import Image, ImageDraw, ImageFont

SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"


def wood(key, tone, ring=30, vary=1.0, wear=0.15, m=1.0):
    r = rng(key)
    h = w = int(M * m)
    g = woodgrain(r, h, w, True, ring, vary)
    big = fbm(r, h, w, 110, 4)
    img = mul(fill(h, w, tone), 0.58 + 0.66 * g)
    img = mul(img, 0.84 + 0.28 * big)
    y, x = grid(h, w)
    for _ in range(2):      # knots
        ky, kx = r.random() * h, r.random() * w
        d = np.hypot((((y - ky) + h / 2) % h - h / 2) * 1.8, ((x - kx) + w / 2) % w - w / 2)
        ringy = 0.5 + 0.5 * np.sin(d * 0.9)
        k = np.exp(-(d / 11) ** 2)
        img = lerp(img, mul(fill(h, w, np.asarray(tone) * 0.45), 0.7 + 0.5 * ringy), k * 0.8)
    scr = smooth(noise(r, h, w, 1.6, (0.8, 18)), 0.90, 0.99)
    img = mul(img, 1 + wear * 1.6 * scr)
    ht = g * 3 - scr
    return relief(img, ht, 0.08), ht


def leather(key, tone, tuft=0.0):
    r = rng(key)
    h = w = M
    y, x = grid(h, w)
    d1, d2, _ = cells(r, h // 2, w // 2, 700)
    e = np.kron(d2 - d1, np.ones((2, 2)))
    grain = smooth(e, 0, 2.5)
    img = mul(fill(h, w, tone), 0.72 + 0.26 * grain + 0.22 * fbm(r, h, w, 60, 4))
    ht = grain * 2
    if tuft:
        s = tuft * M
        u, v = (x % s) / s - 0.5, (y % s) / s - 0.5
        d = np.abs(np.abs(u) + np.abs(v) - 0.5)
        fold = smooth(d, 0.0, 0.16)
        b = np.hypot(u, v)
        b2 = np.hypot(((x + s / 2) % s) / s - 0.5, ((y + s / 2) % s) / s - 0.5)
        fold = np.minimum(fold, smooth(np.minimum(b, b2), 0.02, 0.22))
        img = mul(img, 0.50 + 0.62 * fold)
        ht = ht + fold * 22
        btn = np.minimum(b, b2) < 0.045
        img = np.where(btn[..., None], fill(h, w, np.asarray(tone) * 0.9), img)
    worn = smooth(fbm(r, h, w, 60, 5), 0.62, 0.9)
    img = lerp(img, fill(h, w, np.asarray(tone) * 1.7 + 0.03), worn * 0.30)
    ck = np.zeros((h, w))
    for _ in range(7):
        ck = np.maximum(ck, crack(r, h, w, int(0.35 * M), down=0.0, wander=0.8))
    img = mul(img, 1 - 0.35 * ck)
    return relief(img, ht, 0.08), ht


def velvet(key, tone):
    r = rng(key)
    h = w = M
    nap = fbm(r, h, w, 70, 4, (1.5, 0.6))
    p = noise(r, h, w, 3)
    img = mul(fill(h, w, tone), 0.48 + 0.75 * nap + 0.16 * p)
    crush = np.clip(1 - np.abs(nap - 0.55) / 0.06, 0, 1)
    img = lerp(img, fill(h, w, np.asarray(tone) * 1.9), crush * 0.35)
    return img, nap * 10


def cloth(key, tone, stripes=(), dirt=0.3, folds=0.6, check=None):
    r = rng(key)
    h = w = M
    y, x = grid(h, w)
    weave = 0.5 + 0.5 * np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2)
    f = fbm(r, h, w, 60, 4, (0.5, 1.8))
    img = fill(h, w, tone)
    for y0, y1, c in stripes:
        t = (y % h) / h
        img = np.where(((t >= y0) & (t < y1))[..., None], fill(h, w, c), img)
    if check:
        period, width, c = check
        t = (x / w) % period
        img = np.where((t < width)[..., None], fill(h, w, c), img)
    img = mul(img, (0.84 + 0.14 * weave) * (1 - folds * 0.30 + folds * 0.45 * f))
    crease = np.clip(1 - np.abs(f - 0.5) / 0.03, 0, 1)
    img = mul(img, 1 - 0.16 * crease * folds)
    st = stains(r, h, w, 3, 0.1 * M, 0.35 * M)
    img = lerp(img, img * col(0.70, 0.56, 0.38), st * dirt)
    return img, f * 14 * folds + weave


def metal(key, tone, rust=0.0, brushed=True, scratch=0.3, dents=0.0, m=1.0):
    r = rng(key)
    h = w = int(M * m)
    big = fbm(r, h, w, 100, 5)
    b = noise(r, h, w, 1.8, (0.7, 26)) if brushed else noise(r, h, w, 4)
    img = mul(fill(h, w, tone), 0.70 + 0.28 * big + 0.24 * b)
    scr = smooth(noise(r, h, w, 1.5, (0.8, 24)), 0.92, 1.0)
    img = mul(img, 1 + scratch * 1.3 * scr)
    ht = big * 6 * dents + b
    if rust:
        f = fbm(r, h, w, 70, 6)
        m_ = smooth(f, 0.80 - rust * 0.45, 0.92 - rust * 0.30)
        rc = lerp(fill(h, w, (0.19, 0.095, 0.05)), fill(h, w, (0.42, 0.20, 0.085)), fbm(r, h, w, 9, 3))
        img = lerp(img, rc, m_ * 0.9)
        ht = ht + m_ * fbm(r, h, w, 6, 2) * 8
    return relief(img, ht, 0.05), ht


def enamel(key, tone, chip=0.15):
    r = rng(key)
    h = w = M
    img = mul(fill(h, w, tone), 0.84 + 0.22 * fbm(r, h, w, 90, 4) + 0.05 * noise(r, h, w, 5))
    f = fbm(r, h, w, 44, 6)
    c = smooth(f, 0.94 - chip, 0.955 - chip)
    lip = np.clip(1 - np.abs(f - (0.945 - chip)) / 0.02, 0, 1)
    img = lerp(img, mul(fill(h, w, (0.24, 0.14, 0.09)), 0.6 + 0.7 * fbm(r, h, w, 7, 2)), c)
    img = mul(img, 1 + 0.25 * lip * (1 - c))
    scr = smooth(noise(r, h, w, 1.5, (0.8, 18)), 0.93, 1.0)
    img = mul(img, 1 - 0.35 * scr)
    img = lerp(img, img * col(0.62, 0.55, 0.42), stains(r, h, w, 3, 0.1 * M, 0.4 * M) * 0.5)
    return img, -c * 5


def stone(key, tone, dark=0.0, moss=0.0):
    r = rng(key)
    h = w = M * 2
    big, mid, fine = fbm(r, h, w, 150, 5), fbm(r, h, w, 30, 4), noise(r, h, w, 4)
    img = mul(fill(h, w, tone), 0.62 + 0.40 * big + 0.22 * mid + 0.10 * fine)
    ht = big * 12 + mid * 9 + fine * 2
    pit = smooth(noise(r, h, w, 7), 0.86, 0.95)
    img = mul(img, 1 - 0.45 * pit)
    ht -= pit * 7
    ck = np.zeros((h, w))
    for _ in range(3):
        ck = np.maximum(ck, crack(r, h, w, int(1.0 * M), wander=0.8))
    img = mul(img, 1 - 0.5 * ck)
    if moss:
        img = lerp(img, mul(fill(h, w, (0.17, 0.21, 0.09)), 0.6 + 0.8 * mid), smooth(big, 0.6, 0.9) * moss)
    return relief(img, ht, 0.09), ht


def marble(key, tone=(0.66, 0.64, 0.58)):
    r = rng(key)
    h = w = M * 2
    a = fbm(r, h, w, 200, 6, (1.5, 0.9))
    b = fbm(r, h, w, 90, 5, (1.4, 0.8))
    v = np.clip(1 - np.abs(a - 0.5) / 0.022, 0, 1)
    v2 = np.clip(1 - np.abs(b - 0.45) / 0.014, 0, 1) * 0.6
    img = mul(fill(h, w, tone), 0.82 + 0.28 * a)
    img = lerp(img, fill(h, w, (0.30, 0.29, 0.29)), np.maximum(v * 0.75, v2 * 0.6))
    img = lerp(img, img * col(0.72, 0.62, 0.44), stains(r, h, w, 3, 0.2 * M, 0.6 * M) * 0.35)
    return img, a * 2


def paper_tex(key, tone=(0.80, 0.75, 0.62), h=96, w=72, lines=12, ink=(0.22, 0.20, 0.24), head=False):
    r = rng(key)
    H, W = h * SS, w * SS
    img = mul(fill(H, W, tone), 0.86 + 0.18 * fbm(r, H, W, 60, 4))
    y, x = grid(H, W)
    e = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    img = mul(img, 0.70 + 0.30 * smooth(e, 0, 18))
    img = write_lines(img, r, 0.10, 0.14 if not head else 0.24, 0.90, 0.92, lines, ink)
    if head:
        img = write_lines(img, r, 0.2, 0.08, 0.8, 0.16, 1, ink, 2.2)
    fold = np.exp(-((y - H / 2) / 3) ** 2)
    img = mul(img, 1 - 0.14 * fold)
    return img, None


def write_lines(img, r, x0, y0, x1, y1, n, ink, bold=1.0, amt=0.85):
    H, W = img.shape[:2]
    gap = (y1 - y0) * H / n
    m = np.zeros((H, W))
    for i in range(n):
        y = int(y0 * H + i * gap)
        x = x0 * W
        end = (x1 - (0 if i % 5 != 4 else r.uniform(0.1, 0.5) * (x1 - x0))) * W
        t = max(2, int(gap * 0.30 * bold))
        while x < end:
            n_ = r.uniform(0.9, 3.4) * gap * 0.55
            a, b = int(x), int(min(x + n_, end))
            if b > a:
                k = np.clip(noise(r, max(t, 2), max(b - a, 2), 3)[:t, :b - a], 0.2, 1)
                m[y:y + t, a:b] = np.maximum(m[y:y + t, a:b], 0.55 + 0.45 * k)
            x += n_ + gap * 0.28
    return lerp(img, fill(H, W, ink), m * amt)


def letters(H, W, text, box, size, font=SANS, spacing=0):
    """A mask with `text` centred in box (x0, y0, x1, y1 as fractions)."""
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(font, int(size))
    cx, cy = (box[0] + box[2]) / 2 * W, (box[1] + box[3]) / 2 * H
    d.text((cx, cy), text, fill=255, font=f, anchor="mm")
    return np.asarray(im, float) / 255


def fit(H, W, text, box, font=SANS):
    f = ImageFont.truetype(font, 200)
    l, t, r_, b = f.getbbox(text)
    s = min((box[2] - box[0]) * W / (r_ - l), (box[3] - box[1]) * H / (b - t)) * 200
    return letters(H, W, text, box, s, font)


# ------------------------------------------------------------------ doors (1.3 m by 2.5 m)

DH, DW = 192 * SS, 96 * SS


def door_wood(key, tone):
    r = rng(key)
    y, x = grid(DH, DW)
    gv = woodgrain(r, DH, DW, False, 34)
    gh = woodgrain(r, DH, DW, True, 30)
    img = mul(fill(DH, DW, tone), 0.60 + 0.66 * gv)
    cross = mul(fill(DH, DW, tone), 0.62 + 0.62 * gh)
    st = 0.145 * DW
    rails = [(0, 0.085), (0.40, 0.49), (0.86, 1.0)]
    for a, b in rails:
        m = (y >= a * DH) & (y < b * DH) & (x > st) & (x < DW - st)
        img = np.where(m[..., None], cross, img)
    ht = np.full((DH, DW), 24.0)
    for y0, y1, cols in ((0.085, 0.40, 2), (0.49, 0.86, 2)):
        for c in range(cols):
            a = st + c * (DW - 2 * st + 0.10 * DW) / 2
            b = a + (DW - 2 * st - 0.10 * DW) / 2
            sd = box_sdf(y, x, y0 * DH, a, y1 * DH, b)
            z = 24 - 16 * smooth(sd, 0, 7) + 14 * smooth(sd, 16, 34)
            ht = np.where(sd > 0, z, ht)
    img = mul(img, 0.86 + 0.24 * fbm(r, DH, DW, 200, 4))
    img = ao(img, ht, 10, 0.045)
    img = relief(img, ht, 0.12)
    # hands have darkened it round the knob, boots at the foot
    d = np.hypot(x - 0.85 * DW, (y - 0.58 * DH) * 0.8)
    img = lerp(img, img * col(0.55, 0.48, 0.42), np.exp(-(d / (0.16 * DW)) ** 2) * 0.7)
    kick = smooth(y / DH, 0.90, 1.0) * fbm(r, DH, DW, 30, 4)
    img = lerp(img, img * 0.4, kick)
    scr = smooth(noise(r, DH, DW, 1.6, (12, 0.8)), 0.93, 1.0) * smooth(y / DH, 0.5, 0.8)
    img = mul(img, 1 + 0.5 * scr)
    e = np.minimum(np.minimum(x, DW - x), np.minimum(y, DH - y))
    img = mul(img, 0.45 + 0.55 * smooth(e, 0, 7))
    return img, ht


def door_steel(key, sealed=False):
    r = rng(key)
    y, x = grid(DH, DW)
    tone = (0.60, 0.64, 0.62)
    img = mul(fill(DH, DW, tone), 0.80 + 0.24 * fbm(r, DH, DW, 220, 5) + 0.05 * noise(r, DH, DW, 6))
    ht = np.full((DH, DW), 12.0)
    f = fbm(r, DH, DW, 60, 6) + 0.10 * smooth(y / DH, 0.75, 1) + 0.05 * smooth(np.abs(x / DW - 0.5), 0.42, 0.5)
    chip = smooth(f, 0.86, 0.875)
    img = lerp(img, mul(fill(DH, DW, (0.28, 0.17, 0.11)), 0.6 + 0.7 * fbm(r, DH, DW, 8, 2)), chip)
    ru = runs(r, DH, DW, 12, int(0.55 * DH), 0, 5)
    img = lerp(img, img * col(0.58, 0.50, 0.38), ru * 0.6)
    # wired glass in a steel frame
    gy0, gx0, gy1, gx1 = 0.12 * DH, 0.34 * DW, 0.36 * DH, 0.66 * DW
    sd = box_sdf(y, x, gy0, gx0, gy1, gx1, 6)
    fr = (sd > -13) & (sd <= 0)
    img = np.where(fr[..., None], fill(DH, DW, (0.42, 0.45, 0.45)), img)
    ht = np.where(fr, 22, ht)
    glass = fill(DH, DW, (0.045, 0.075, 0.085))
    glint = np.exp(-(((x + y * 0.6) - 0.62 * DW - 0.6 * 0.2 * DH) / 26) ** 2)
    glass = lerp(glass, fill(DH, DW, (0.22, 0.30, 0.32)), glint * 0.7)
    k = 15
    wire = np.minimum(np.abs(((x + y) % k) - k / 2), np.abs(((x - y) % k) - k / 2))
    glass = lerp(glass, fill(DH, DW, (0.30, 0.34, 0.33)), 1 - smooth(wire, 0.6, 1.7))
    img = np.where((sd > 0)[..., None], glass, img)
    ht = np.where(sd > 0, 6, ht)
    # kick plate, push plate
    for a, b, c, d, z in ((0.86, 0.06, 0.975, 0.94, 18), (0.44, 0.10, 0.545, 0.24, 18)):
        s2 = box_sdf(y, x, a * DH, b * DW, c * DH, d * DW, 3)
        pl = mul(fill(DH, DW, (0.50, 0.50, 0.47)), 0.68 + 0.42 * noise(r, DH, DW, 1.8, (0.7, 24)))
        img = np.where((s2 > 0)[..., None], pl, img)
        ht = np.where(s2 > 0, z, ht)
    if sealed:
        t = ((x + y) % (0.36 * DW)) < 0.18 * DW
        s2 = box_sdf(y, x, 0.42 * DH, 0, 0.60 * DH, DW)
        hz = np.where(t[..., None], fill(DH, DW, (0.66, 0.50, 0.09)), fill(DH, DW, (0.07, 0.07, 0.07)))
        hz = mul(hz, 0.65 + 0.45 * fbm(r, DH, DW, 24, 5))
        hz = lerp(hz, img, smooth(fbm(r, DH, DW, 40, 6), 0.74, 0.78))
        img = np.where((s2 > 0)[..., None], hz, img)
    img = ao(img, ht, 8, 0.05)
    img = relief(img, ht, 0.10)
    e = np.minimum(np.minimum(x, DW - x), np.minimum(y, DH - y))
    img = mul(img, 0.5 + 0.5 * smooth(e, 0, 6))
    img = lerp(img, img * col(0.55, 0.48, 0.36), smooth(y / DH, 0.80, 1.0) * 0.5)
    return img, ht


def door_lift(key):
    r = rng(key)
    y, x = grid(DH, DW)
    p = DH / 14
    t = (y % p) / p
    z = 14 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))
    img = mul(fill(DH, DW, (0.37, 0.39, 0.38)), (0.50 + 0.65 * (z / 14)) * (0.8 + 0.3 * fbm(r, DH, DW, 80, 5)))
    f = fbm(r, DH, DW, 60, 6)
    img = lerp(img, lerp(fill(DH, DW, (0.17, 0.085, 0.05)), fill(DH, DW, (0.40, 0.20, 0.09)), fbm(r, DH, DW, 9, 3)), smooth(f + 0.2 * smooth(y / DH, 0.6, 1), 0.66, 0.80) * 0.8)
    ru = runs(r, DH, DW, 14, int(0.7 * DH), 0, 5)
    img = lerp(img, img * 0.45, ru * 0.7)
    hz = y > 0.88 * DH
    c = np.where((((x + y) % 52) < 26)[..., None], fill(DH, DW, (0.68, 0.52, 0.09)), fill(DH, DW, (0.07, 0.07, 0.07)))
    c = lerp(mul(c, 0.7 + 0.35 * fbm(r, DH, DW, 20, 4)), img, smooth(fbm(r, DH, DW, 30, 6), 0.68, 0.74))
    img = np.where(hz[..., None], c, img)
    return relief(img, z, 0.12), z


def door_planked(key, tone, straps, yard=False):
    r = rng(key)
    y, x = grid(DH, DW)
    n = 5
    b = DW / n
    ids = np.floor(x / b).astype(int)
    lx = x % b
    e = np.minimum(lx, b - lx)
    g = woodgrain(r, DH, DW, False, 26, 1.5)
    for i in range(n):
        g[:, ids[0] == i] = np.roll(g[:, ids[0] == i], r.integers(0, DH), 0)
    img = mul(fill(DH, DW, tone), (0.52 + 0.72 * g) * (1 + r.uniform(-0.16, 0.16, n)[ids]))
    ht = smooth(e, 0, 7) * 14 + g * 3
    img = mul(img, 0.35 + 0.65 * smooth(e, 0, 6))
    if yard:
        for a in (0.14, 0.78):
            m = (y > a * DH) & (y < (a + 0.09) * DH) & (x > 6) & (x < DW - 6)
            gh = woodgrain(r, DH, DW, True, 24)
            img = np.where(m[..., None], mul(fill(DH, DW, tone), 0.68 + 0.6 * gh), img)
            ht = np.where(m, 26, ht)
        t = (0.78 * DH - y) / (0.55 * DH)
        cx = 0.12 * DW + t * 0.74 * DW
        m = (t > 0) & (t < 1) & (np.abs(x - cx) < 0.075 * DW)
        img = np.where(m[..., None], mul(fill(DH, DW, tone), 0.66 + 0.6 * g), img)
        ht = np.where(m, 24, ht)
    iron = mul(fill(DH, DW, (0.125, 0.12, 0.118)), 0.6 + 0.8 * fbm(r, DH, DW, 10, 3))
    iron = lerp(iron, fill(DH, DW, (0.30, 0.16, 0.08)), smooth(fbm(r, DH, DW, 24, 5), 0.6, 0.9) * 0.6)
    for a, hh in straps:
        m = (np.abs(y - a * DH) < hh * DH * (1 - 0.35 * x / DW)) & (x < (DW if not yard else 0.62 * DW))
        img = np.where(m[..., None], iron, img)
        ht = np.where(m, 32, ht)
        for k in range(n):
            d = np.hypot(y - a * DH, x - (k + 0.5) * b)
            on = (d < 6) & m
            img = np.where(on[..., None], fill(DH, DW, (0.30, 0.28, 0.26)), img)
            ht = np.where(on, 40 - d, ht)
    img = ao(img, ht, 9, 0.045)
    img = relief(img, ht, 0.10)
    img = lerp(img, img * col(0.42, 0.42, 0.34), smooth(y / DH + 0.12 * (fbm(r, DH, DW, 40, 4) - 0.5), 0.84, 1.0) * 0.8)
    if yard:
        img = lerp(img, img.mean(2, keepdims=True) * col(1.05, 1.02, 0.96)[None, None], 0.35)
    return img, ht


# ------------------------------------------------------------------ shelves and boxes

def spines(key, palette, tall=False, H=36, W=128):
    r = rng(key)
    h, w = H * SS, W * SS
    img = fill(h, w, (0.030, 0.024, 0.020))
    ht = np.zeros((h, w))
    x = 0
    while x < w - 8:
        bw = int(r.uniform(10, 26) * (1.25 if tall else 1.0))
        bw = min(bw, w - x)
        top = int(h * r.uniform(0.02, 0.14 if tall else 0.40))
        if r.random() < 0.05:
            x += int(r.uniform(18, 40))
            continue
        c = np.asarray(palette[r.integers(0, len(palette))]) * r.uniform(0.75, 1.25)
        t = (np.arange(bw) + 0.5) / bw
        roundy = 0.42 + 0.68 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)) + 0.10 * (t < 0.4)
        b = fill(h - top, bw, c) * roundy[None, :, None]
        b = mul(b, 0.80 + 0.35 * noise(r, h - top, bw, 6))
        gilt = np.array([0.62, 0.47, 0.19])
        if r.random() < 0.7:
            for f in (0.12, 0.16, 0.80, 0.84):
                y = int(f * (h - top))
                b[y:y + 3, 1:bw - 1] = gilt * roundy[1:bw - 1, None]
        if r.random() < 0.5 and bw > 12:
            y0, y1 = int(0.26 * (h - top)), int(0.48 * (h - top))
            lab = np.array([0.60, 0.54, 0.40]) if r.random() < 0.4 else c * 0.45
            b[y0:y1, 2:bw - 2] = lab * roundy[2:bw - 2, None]
            for q in range(y0 + 5, y1 - 4, 6):
                b[q:q + 2, 4:bw - 4] = gilt * 0.8 if lab[0] < 0.4 else np.array([0.2, 0.16, 0.12])
        img[top:h, x:x + bw] = b
        ht[top:h, x:x + bw] = 6 + 12 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))
        x += bw
    y = np.linspace(0, 1, h)
    img = mul(img, (0.45 + 0.55 * smooth(y, 0.0, 0.45))[:, None] * np.ones((1, w)))
    return img, ht


def tapes(key):
    r = rng(key)
    h, w = 36 * SS, 128 * SS
    img = fill(h, w, (0.03, 0.03, 0.03))
    ht = np.zeros((h, w))
    n = 22
    bw = w // n
    for i in range(n):
        if r.random() < 0.06:
            continue
        x, top = i * bw + 1, int(h * 0.14)
        img[top:, x:x + bw - 2] = np.array([0.085, 0.085, 0.095]) * r.uniform(0.7, 1.3)
        img[top:, x:x + 3] *= 1.7
        y0, y1 = int(h * 0.30), int(h * 0.80)
        img[y0:y1, x + 4:x + bw - 5] = np.array([0.78, 0.75, 0.64]) * r.uniform(0.8, 1.0)
        for q in range(y0 + 6, y1 - 4, 9):
            img[q:q + 3, x + 7:x + bw - 8] = (0.24, 0.23, 0.26)
        if r.random() < 0.35:
            img[y0:y0 + 6, x + 4:x + bw - 5] = (0.55, 0.09, 0.07)
        ht[top:, x:x + bw - 2] = 10
    return relief(img, ht, 0.1), ht


def paper_stacks(key):
    r = rng(key)
    h, w = 36 * SS, 128 * SS
    img = fill(h, w, (0.035, 0.028, 0.022))
    ht = np.zeros((h, w))
    x = 0
    while x < w - 40:
        bw = int(r.uniform(90, 150))
        bw = min(bw, w - x)
        top = int(h * r.uniform(0.05, 0.5))
        y = h
        while y > top:
            t = int(r.uniform(4, 13))
            a, b = x + int(r.uniform(0, 8)), x + bw - int(r.uniform(0, 8))
            c = np.array([0.70, 0.63, 0.47]) * r.uniform(0.70, 1.08)
            img[max(y - t, 0):y, a:b] = c
            for q in range(max(y - t, 0), y, 2):
                img[q, a:b] *= 0.86
            img[y - 1, a:b] *= 0.4
            ht[max(y - t, 0):y, a:b] = r.uniform(4, 9)
            y -= t
        if r.random() < 0.6:     # string
            q = x + bw // 2
            img[top:h, q:q + 3] = (0.30, 0.22, 0.13)
        x += bw + int(r.uniform(2, 14))
    return mul(img, 0.8 + 0.3 * fbm(r, h, w, 20, 3)), ht


def drawers(key):
    r = rng(key)
    h, w = 160 * SS, 64 * SS
    y, x = grid(h, w)
    tone = (0.34, 0.39, 0.34)
    img = mul(fill(h, w, tone), 0.80 + 0.28 * fbm(r, h, w, 120, 5))
    ht = np.zeros((h, w))
    p = h / 4
    for i in range(4):
        sd = box_sdf(y, x, i * p + 7, 9, (i + 1) * p - 5, w - 9, 5)
        ht = np.where(sd > 0, 10 * smooth(sd, 0, 5), ht)
        s2 = box_sdf(y, x, (i + 0.20) * p, 0.30 * w, (i + 0.40) * p, 0.70 * w, 2)
        img = np.where(((s2 > -4) & (s2 <= 0))[..., None], fill(h, w, (0.52, 0.46, 0.30)), img)
        img = np.where((s2 > 0)[..., None], fill(h, w, (0.74, 0.70, 0.58)), img)
        q = (s2 > 5) & (((y - (i + 0.2) * p) % 13) < 4) & (x < (0.42 + r.uniform(0.1, 0.24)) * w)
        img = np.where(q[..., None], fill(h, w, (0.22, 0.20, 0.22)), img)
        s3 = box_sdf(y, x, (i + 0.58) * p, 0.34 * w, (i + 0.70) * p, 0.66 * w, 6)
        ht = np.where(s3 > 0, 26, ht)
        img = np.where((s3 > 0)[..., None], fill(h, w, (0.56, 0.55, 0.50)), img)
    f = fbm(r, h, w, 50, 6)
    img = lerp(img, fill(h, w, (0.26, 0.15, 0.09)), smooth(f + 0.12 * smooth(y / h, 0.7, 1), 0.84, 0.88))
    img = ao(img, ht, 7, 0.07)
    return relief(img, ht, 0.12), ht


def locker(key, tone, number):
    r = rng(key)
    h, w = 160 * SS, 48 * SS
    y, x = grid(h, w)
    img = mul(fill(h, w, tone), 0.78 + 0.30 * fbm(r, h, w, 120, 5))
    sd = box_sdf(y, x, 6, 6, h - 6, w - 6, 4)
    ht = 10 * smooth(sd, 0, 6)
    for i in range(5):
        a = (0.07 + i * 0.028) * h
        m = (np.abs(y - a) < 0.0085 * h) & (np.abs(x - w / 2) < 0.28 * w)
        img = np.where(m[..., None], img * 0.18, img)
        ht = np.where(m, 0, ht)
    s2 = box_sdf(y, x, 0.27 * h, 0.34 * w, 0.325 * h, 0.66 * w, 2)
    img = np.where((s2 > 0)[..., None], fill(h, w, (0.74, 0.70, 0.58)), img)
    img = lerp(img, fill(h, w, (0.10, 0.09, 0.09)), fit(h, w, number, (0.40, 0.278, 0.60, 0.318)))
    s3 = box_sdf(y, x, 0.47 * h, 0.76 * w, 0.565 * h, 0.86 * w, 3)
    ht = np.where(s3 > 0, 26, ht)
    img = np.where((s3 > 0)[..., None], fill(h, w, (0.55, 0.55, 0.50)), img)
    f = fbm(r, h, w, 44, 6)
    img = lerp(img, mul(fill(h, w, (0.34, 0.18, 0.09)), 0.5 + 0.8 * fbm(r, h, w, 8, 3)), smooth(f + 0.16 * smooth(y / h, 0.7, 1), 0.82, 0.88))
    ru = runs(r, h, w, 8, int(0.5 * h), int(0.2 * h), 4)
    img = lerp(img, img * 0.5, ru * 0.6)
    img = ao(img, ht, 7, 0.07)
    return relief(img, ht, 0.12), ht


def morgue(key):
    r = rng(key)
    h, w = 48 * SS, 96 * SS
    y, x = grid(h, w)
    b = noise(r, h, w, 1.8, (0.7, 26))
    img = mul(fill(h, w, (0.58, 0.61, 0.61)), 0.70 + 0.26 * fbm(r, h, w, 90, 5) + 0.2 * b)
    sd = box_sdf(y, x, 7, 7, h - 7, w - 7, 8)
    ht = 16 * smooth(sd, 0, 7) - 5 * smooth(sd, 14, 20)
    s = box_sdf(y, x, 0.44 * h, 0.26 * w, 0.56 * h, 0.62 * w, 8)
    img = np.where((s > 0)[..., None], mul(fill(h, w, (0.72, 0.73, 0.71)), 0.7 + 0.4 * b), img)
    ht = np.where(s > 0, 34, ht)
    s = box_sdf(y, x, 0.20 * h, 0.70 * w, 0.40 * h, 0.90 * w, 2)
    img = np.where((s > 0)[..., None], fill(h, w, (0.76, 0.72, 0.60)), img)
    img = np.where(((s > 4) & ((y % 12) < 4))[..., None], fill(h, w, (0.22, 0.20, 0.22)), img)
    for cy, cx in ((0.18, 0.05), (0.82, 0.05)):
        d = np.hypot(y - cy * h, x - cx * w)
        img = np.where((d < 7)[..., None], fill(h, w, (0.40, 0.42, 0.42)), img)
    img = lerp(img, img * col(0.62, 0.42, 0.28), runs(r, h, w, 6, int(0.6 * h), int(0.5 * h), 4) * 0.6)
    img = ao(img, ht, 7, 0.06)
    return relief(img, ht, 0.10), ht


def crate(key, tonic=False):
    r = rng(key)
    h = w = 64 * SS
    y, x = grid(h, w)
    n = 5
    b = h / n
    ids = np.floor(y / b).astype(int)
    ly = y % b
    e = np.minimum(ly, b - ly)
    g = woodgrain(r, h, w, True, 26, 1.4)
    tone = (0.50, 0.37, 0.21) if not tonic else (0.44, 0.34, 0.20)
    img = mul(fill(h, w, tone), (0.55 + 0.65 * g) * (1 + r.uniform(-0.18, 0.14, n)[ids]) * (0.25 + 0.75 * smooth(e, 0, 5)))
    ht = smooth(e, 0, 6) * 8
    f = 0.14 * w
    gv = woodgrain(r, h, w, False, 26)
    for m, gg in (((x < f) | (x > w - f), gv), ((y < f) | (y > h - f), g)):
        img = np.where(m[..., None], mul(fill(h, w, np.asarray(tone) * 1.10), 0.58 + 0.62 * gg), img)
        ht = np.where(m, 20, ht)
    seam = np.minimum(np.abs(x - f), np.abs(x - (w - f)))
    img = mul(img, 0.55 + 0.45 * smooth(seam, 0, 4))
    seam = np.minimum(np.abs(y - f), np.abs(y - (h - f)))
    img = mul(img, 0.55 + 0.45 * smooth(seam, 0, 4))
    if not tonic:
        d = np.abs((x - y)) / np.sqrt(2)
        m = (d < 0.075 * w) & (x > f) & (x < w - f) & (y > f) & (y < h - f)
        img = np.where(m[..., None], mul(fill(h, w, np.asarray(tone) * 1.05), 0.6 + 0.6 * g), img)
        ht = np.where(m, 17, ht)
        ink = fit(h, w, "PERENNIAL", (0.22, 0.70, 0.78, 0.80))
        c = (0.13, 0.20, 0.12)
    else:
        # A paper label pasted across the front: Perennial's green on cream, big enough to read
        lab = (x > 0.185 * w) & (x < 0.815 * w) & (y > 0.17 * h) & (y < 0.83 * h) & (fbm(r, h, w, 20, 4) + 0.35 * smooth(np.minimum(np.minimum(x - 0.185 * w, 0.815 * w - x), np.minimum(y - 0.17 * h, 0.83 * h - y)), 0, 14) > 0.42)
        paper = mul(fill(h, w, (0.70, 0.64, 0.46)), 0.72 + 0.4 * fbm(r, h, w, 30, 4))
        img = np.where(lab[..., None], paper, img)
        ht = np.where(lab, ht * 0.4 + 9, ht)
        ink = fit(h, w, "TONIC", (0.22, 0.56, 0.78, 0.78)) * lab
        at = np.dstack([(x / w - 0.5) * 32, (y / h - 0.37) * 32 / 0.62])
        ink = np.maximum(ink, seedling(at[..., 0] / 0.55, at[..., 1] / 0.62) * lab)
        c = (0.05, 0.25, 0.11)
    worn = smooth(fbm(r, h, w, 14, 4), 0.25, 0.6) if not tonic else 0.75 + 0.25 * fbm(r, h, w, 14, 4)
    img = lerp(img, fill(h, w, c), ink * worn * 0.9)
    for cy in (0.07, 0.93):
        for cx in (0.05, 0.10, 0.90, 0.95):
            d = np.hypot(y - cy * h, x - cx * w)
            img = np.where((d < 3.4)[..., None], fill(h, w, (0.16, 0.14, 0.13)), img)
    img = ao(img, ht, 7, 0.055)
    img = relief(img, ht, 0.11)
    return lerp(img, img * 0.5, stains(r, h, w, 3, 0.15 * h, 0.4 * h) * 0.6), ht


def seedling(ax, ay):
    """The Fellowship's mark on a 32 unit square, centre at 0: stem, two leaves, ground."""
    on = 1 - smooth(np.abs(ax) - (1.5 + 0.5 * smooth(ay, 4, 9)), -0.3, 0.3)
    on = on * (ay > -1) * (ay < 9)
    on = np.maximum(on, (1 - smooth(np.abs(ax) - (7.5 - np.maximum(0, ay - 9) * 1.6), -0.3, 0.3)) * (ay >= 8) * (ay < 11))
    for s in (-1, 1):
        px, py = ax - s * 6.2, ay + 4.2
        al = px * s * 0.80 - py * 0.60
        ac = px * s * 0.60 + py * 0.80
        wide = 3.5 * np.sqrt(np.clip(1 - (al / 7.0) ** 2, 0, 1)) ** 1.15
        leaf = (1 - smooth(np.abs(ac) - wide, -0.3, 0.3)) * (np.abs(al) < 7)
        leaf = leaf * (1 - 0.9 * (1 - smooth(np.abs(ac), 0.15, 0.5)) * (np.abs(al) < 5.6))
        on = np.maximum(on, leaf)
    return on


# ------------------------------------------------------------------ pictures and signs

def frame_edge(img, w=5, tone=(0.50, 0.37, 0.14)):
    h, W = img.shape[:2]
    y, x = grid(h, W)
    e = np.minimum(np.minimum(x, W - x), np.minimum(y, h - y))
    k = w * SS
    f = np.asarray(tone)[None, None] * (0.55 + 0.75 * np.abs(np.sin(e / k * np.pi)))[..., None]
    img = np.where((e < k)[..., None], f, img)
    return mul(img, 1 - 0.6 * np.exp(-((e - k) / (1.4 * SS)) ** 2) * (e >= k))


def varnish(img, r):
    h, w = img.shape[:2]
    y, x = grid(h, w)
    d = np.hypot((x / w - 0.5) * 1.5, (y / h - 0.45) * 1.4)
    img = mul(img, 1.12 - 0.75 * smooth(d, 0.25, 1.0))
    img = img * col(1.0, 0.92, 0.74)[None, None]
    d1, d2, _ = cells(r, max(h // 4, 8), max(w // 4, 8), 60)
    ck = 1 - smooth(np.kron(d2 - d1, np.ones((4, 4)))[:h, :w], 0, 1.2)
    return mul(img, 1 - 0.18 * ck)


def head(img, r, cx, cy, s, skin, age=0.0, hair=(0.1, 0.08, 0.06), long=False, beard=None, eyes=(0.03, 0.025, 0.02), sunk=0.4, smile=0.0, side=-1):
    """A face lit from the left, painted with broad soft strokes."""
    h, w = img.shape[:2]
    y, x = grid(h, w)
    u, v = (x - cx) / s, (y - cy) / s
    if long:
        m = 1 - smooth(np.hypot(u / 0.78, (v - 0.25) / 1.45), 0.90, 1.02)
        img = lerp(img, mul(fill(h, w, hair), 0.6 + 0.6 * noise(r, h, w, 5, (4, 0.6))), m)
    # neck
    m = (np.abs(u) < 0.32) & (v > 0.4) & (v < 1.12)
    img = np.where(m[..., None], np.asarray(skin)[None, None] * 0.45, img)
    jaw = 0.60 - 0.22 * smooth(v, 0.1, 1.0)
    d = np.hypot(u / jaw, v / 0.95)
    face = 1 - smooth(d, 0.93, 1.03)
    shade = 0.92 + 0.42 * side * u - 0.10 * v
    c = np.asarray(skin)[None, None] * np.clip(shade, 0.25, 1.25)[..., None]
    # brow, sockets, nose, cheek, mouth
    for sx in (-1, 1):
        q = np.hypot((u - sx * 0.23) / 0.17, (v + 0.10) / 0.115)
        c = mul(c, 1 - (0.35 + sunk * 0.5) * (1 - smooth(q, 0.35, 1.25)))
        c = lerp(c, fill(h, w, (0.62, 0.58, 0.50)), (1 - smooth(np.hypot((u - sx * 0.23) / 0.10, (v + 0.085) / 0.042), 0.8, 1.05)) * 0.75)
        c = lerp(c, fill(h, w, eyes), 1 - smooth(np.hypot((u - sx * 0.23) / 0.048, (v + 0.085) / 0.05), 0.8, 1.1))
        b = np.hypot((u - sx * 0.24) / 0.17, (v + 0.24 + 0.05 * np.abs(u - sx * 0.14)) / 0.035)
        c = lerp(c, fill(h, w, np.asarray(hair) * 0.8), (1 - smooth(b, 0.7, 1.2)) * 0.8)
        k = np.hypot((u - sx * 0.36) / 0.10, (v - 0.32) / 0.22)
        c = mul(c, 1 - 0.30 * (0.3 + age) * (1 - smooth(k, 0.2, 1.2)))
        if age:
            k = np.abs(u - sx * (0.17 + 0.30 * (v - 0.2))) / 0.02
            c = mul(c, 1 - 0.35 * age * (1 - smooth(k, 0.4, 1.4)) * (v > 0.2) * (v < 0.52))
    nose = (np.abs(u - 0.045 * -side) < 0.028) & (v > -0.10) & (v < 0.24)
    c = mul(c, 1 - 0.38 * blur(nose.astype(float), 0.03 * s))
    c = mul(c, 1 - 0.35 * (1 - smooth(np.hypot(u / 0.12, (v - 0.27) / 0.03), 0.6, 1.2)))
    wide = 0.20 + 0.14 * smile
    curve = v - 0.45 + smile * 0.45 * (np.abs(u) / 0.3) ** 2
    lip = (1 - smooth(np.abs(curve) / 0.030, 0.6, 1.3)) * (np.abs(u) < wide)
    c = lerp(c, fill(h, w, (0.20, 0.075, 0.06)), lip * 0.85)
    img = lerp(img, c, face)
    # hair over the crown
    line = -0.50 + 0.30 * (np.abs(u) / 0.55) ** 2 + 0.05 * np.sin(u * 9)
    m = (1 - smooth(np.hypot(u / 0.66, (v + 0.12) / 0.98), 0.94, 1.02)) * (v < line)
    img = lerp(img, mul(fill(h, w, hair), 0.55 + 0.75 * noise(r, h, w, 5, (3, 0.7))), np.clip(m, 0, 1))
    if beard is not None:
        m = (1 - smooth(np.hypot(u / (0.50 - 0.10 * smooth(v, 0.8, 1.7)), (v - 0.86) / 0.78), 0.9, 1.02)) * (v > 0.34 + 0.18 * (1 - np.abs(u) / 0.5))
        m = m * (1 - lip)
        img = lerp(img, mul(fill(h, w, beard), (0.45 + 0.7 * noise(r, h, w, 5, (4, 0.6))) * np.clip(1.05 + 0.35 * side * u, 0.5, 1.3)), m)
    return img


def shoulders(img, cx, cy, s, coat, collar=None, r=None):
    h, w = img.shape[:2]
    y, x = grid(h, w)
    u, v = (x - cx) / s, (y - cy) / s
    top = 0.95 + 0.45 * smooth(np.abs(u), 0.2, 1.5) ** 1.5
    m = smooth(v - top, -0.02, 0.05)
    m = m * (np.abs(u) < 1.75)
    c = mul(fill(h, w, coat), np.clip(1.0 - 0.30 * u, 0.5, 1.5) * (0.8 + 0.4 * fbm(r, h, w, 30, 3)))
    img = lerp(img, c, m)
    if collar is not None:
        k = (np.abs(u) < 0.26) & (v > 0.98) & (v < 1.14)
        img = np.where(k[..., None], np.asarray(collar)[None, None], img)
    return img


def portrait(key, bg, skin, hair, coat, h=128, w=96, **kw):
    r = rng(key)
    H, W = h * SS, w * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, bg), 0.55 + 0.8 * fbm(r, H, W, 120, 4))
    s = 0.24 * H
    cx, cy = 0.5 * W, 0.42 * H
    img = lerp(img, img * 2.0, np.exp(-(((x - cx * 0.7) / (0.5 * W)) ** 2 + ((y - cy) / (0.4 * H)) ** 2)) * 0.5)
    collar = kw.pop("collar", None)
    img = shoulders(img, cx, cy, s, coat, collar, r)
    img = head(img, r, cx, cy, s, skin, hair=hair, **kw)
    stroke = noise(r, H, W, 5, (0.7, 2.6))
    img = mul(img, 0.86 + 0.26 * stroke)
    return frame_edge(varnish(img, r), 4), None


def landscape(key):
    r = rng(key)
    H, W = 80 * SS, 112 * SS
    y, x = grid(H, W)
    t = y / H
    sky = lerp(fill(H, W, (0.20, 0.23, 0.27)), fill(H, W, (0.62, 0.50, 0.33)), smooth(t, 0.05, 0.56))
    cl = fbm(r, H, W, 60, 5, (0.5, 2.2))
    img = lerp(sky, fill(H, W, (0.16, 0.16, 0.18)), smooth(cl, 0.45, 0.9) * 0.7)
    far = 0.52 + 0.05 * np.sin(x / W * 5) + 0.02 * np.sin(x / W * 17)
    img = np.where((t > far)[..., None], fill(H, W, (0.17, 0.19, 0.19)) * (0.8 + 0.4 * cl)[..., None], img)
    hill = 0.60 - 0.15 * np.exp(-((x / W - 0.64) / 0.24) ** 2)
    ground = mul(fill(H, W, (0.19, 0.18, 0.085)), 0.6 + 0.8 * fbm(r, H, W, 16, 4, (0.6, 2)))
    img = np.where((t > hill)[..., None], ground, img)
    dark = np.array([0.075, 0.060, 0.055])

    def block(a, b, c, d, lit=()):
        nonlocal img
        m = (x / W > a) & (x / W < c) & (t > b) & (t < d)
        img = np.where(m[..., None], dark[None, None], img)
        for lx, ly in lit:
            q = (np.abs(x / W - lx) < 0.006) & (np.abs(t - ly) < 0.014)
            img = np.where(q[..., None], np.array([0.85, 0.60, 0.22])[None, None], img)
    block(0.52, 0.37, 0.76, 0.49, ((0.56, 0.42), (0.60, 0.42), (0.71, 0.42)))
    roof = (np.abs(x / W - 0.64) < 0.13) & (t > 0.31 + 0.4 * np.abs(np.abs(x / W - 0.64) - 0.05) * 0.8) & (t < 0.38)
    img = np.where(roof[..., None], dark[None, None] * 0.8, img)
    block(0.77, 0.26, 0.805, 0.512, ((0.787, 0.31),))
    spire = (np.abs(x / W - 0.787) < 0.02 * np.clip((t - 0.13) / 0.13, 0, 1)) & (t > 0.13) & (t < 0.27)
    img = np.where(spire[..., None], dark[None, None] * 0.8, img)
    road = np.abs(x / W - (0.62 - 0.35 * (t - 0.48) * 1.3 + 0.06 * np.sin(t * 16))) < 0.004 + 0.10 * np.clip(t - 0.47, 0, 1)
    img = np.where((road & (t > 0.48))[..., None], mul(fill(H, W, (0.38, 0.31, 0.20)), 0.7 + 0.4 * cl), img)
    for k in range(9):
        cx, base, s = r.uniform(0.02, 0.45), r.uniform(0.62, 0.95), r.uniform(0.06, 0.16)
        d = np.hypot((x / W - cx) / (s * 0.55), (t - base + s * 1.0) / s)
        m = smooth(d + 0.5 * (noise(r, H, W, 12) - 0.5), 0.8, 1.05)
        img = lerp(fill(H, W, (0.055, 0.065, 0.04)), img, m)
        tr = (np.abs(x / W - cx) < 0.005) & (t > base - s) & (t < base + 0.03)
        img = np.where(tr[..., None], np.array([0.05, 0.04, 0.03])[None, None], img)
    img = mul(img, 0.86 + 0.26 * noise(r, H, W, 5, (0.7, 2.4)))
    return frame_edge(varnish(img, r), 4), None


def crt(key, rec):
    r = rng(key)
    H, W = 72 * SS, 96 * SS
    y, x = grid(H, W)
    u, v = x / W - 0.5, y / H - 0.5
    glow = np.clip(1.15 - 2.6 * (u * u + v * v), 0, 1)
    img = mul(fill(H, W, (0.09, 0.20, 0.14)), (0.6 + 0.6 * noise(r, H, W, 4)) * glow)
    room = np.zeros((H, W))
    for a, b, c, d in ((-0.5, -0.5, -0.2, -0.16), (0.5, -0.5, 0.2, -0.16), (-0.5, 0.5, -0.2, 0.18), (0.5, 0.5, 0.2, 0.18),
                       (-0.2, -0.16, 0.2, -0.16), (-0.2, 0.18, 0.2, 0.18), (-0.2, -0.16, -0.2, 0.18), (0.2, -0.16, 0.2, 0.18),
                       (0.02, -0.02, 0.02, 0.18), (0.13, -0.02, 0.13, 0.18), (0.02, -0.02, 0.13, -0.02)):
        L = np.hypot(c - a, d - b)
        t = np.clip(((u - a) * (c - a) + (v - b) * (d - b)) / L ** 2, 0, 1)
        room = np.maximum(room, 1 - smooth(np.hypot(u - a - t * (c - a), v - b - t * (d - b)), 0.002, 0.010))
    img += mul(fill(H, W, (0.20, 0.42, 0.29)), room * glow * 0.8)
    fig = np.hypot((u + 0.07) / 0.028, (v - 0.075) / 0.10) < 1
    fig |= np.hypot((u + 0.07) / 0.022, (v + 0.05) / 0.030) < 1
    img = np.where(fig[..., None], img * 0.2, img)
    if rec:
        img += mul(fill(H, W, (0.55, 0.80, 0.62)), fit(H, W, "REC", (0.16, 0.10, 0.36, 0.20)))
        d = np.hypot(x - 0.115 * W, y - 0.15 * H)
        img = lerp(img, fill(H, W, (0.95, 0.12, 0.08)), 1 - smooth(d, 0.028 * W, 0.034 * W))
    img = mul(img, 0.72 + 0.28 * ((y // (SS * 1)) % 2))
    glint = np.exp(-(((u * 0.8 + v) + 0.42) / 0.05) ** 2)
    img += mul(fill(H, W, (0.16, 0.20, 0.18)), glint * 0.35)
    e = -np.maximum(np.abs(u) * 2 - 0.94, np.abs(v) * 2 - 0.93)
    return mul(img, smooth(e, -0.03, 0.05)), None


def console(key):
    r = rng(key)
    H, W = 32 * SS, 96 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.17, 0.185, 0.19)), 0.75 + 0.4 * fbm(r, H, W, 60, 4))
    ht = np.zeros((H, W))
    cs = [(0.40, 0.40, 0.38), (0.62, 0.12, 0.08), (0.16, 0.50, 0.24), (0.72, 0.56, 0.14), (0.20, 0.21, 0.22)]
    for i in range(16):
        for j in range(4):
            cy, cx = (j + 0.5) / 4 * H, (i + 0.5) / 16 * W
            k = r.integers(0, 6)
            if k < 5:
                sd = box_sdf(y, x, cy - 9, cx - 8, cy + 9, cx + 8, 3)
                img = np.where((sd > 0)[..., None], mul(fill(H, W, cs[k]), 0.8 + 0.4 * smooth(-(y - cy), -8, 8)), img)
                ht = np.where(sd > 0, 12, ht)
            else:
                d = np.hypot(y - cy, x - cx)
                img = np.where((d < 10)[..., None], fill(H, W, (0.70, 0.67, 0.56)), img)
                img = np.where(((d < 9) & (np.abs((x - cx) - (y - cy) * 0.6) < 1.3) & (y < cy))[..., None], fill(H, W, (0.5, 0.06, 0.04)), img)
    img = ao(img, ht, 5, 0.06)
    return relief(img, ht, 0.12), ht


def keys(key, base):
    r = rng(key)
    H, W = 24 * SS, 60 * SS
    y, x = grid(H, W)
    img = fill(H, W, np.asarray(base) * 0.55)
    ht = np.zeros((H, W))
    for j in range(4):
        n = 11 - (1 if j == 3 else 0)
        for i in range(n):
            cy, cx = (j + 0.5) / 4 * H, (i + 0.7 + (j % 2) * 0.4) / 11.8 * W
            d = np.hypot(y - cy, x - cx)
            img = np.where((d < 8.4)[..., None], fill(H, W, (0.44, 0.42, 0.37)), img)
            img = np.where((d < 6.6)[..., None], fill(H, W, (0.78, 0.74, 0.62)) * (0.8 + 0.2 * smooth(cy - y, -6, 6))[..., None], img)
            img = np.where((np.abs(y - cy) < 2.8)[..., None] & (np.abs(x - cx) < 2)[..., None], fill(H, W, (0.12, 0.11, 0.11)), img)
            ht = np.where(d < 8.4, 12, ht)
    img = ao(img, ht, 5, 0.06)
    return img, ht


def grille(key):
    r = rng(key)
    H, W = 48 * SS, 32 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.17, 0.155, 0.13)), 0.7 + 0.5 * fbm(r, H, W, 40, 4))
    sd = box_sdf(y, x, 9, 9, H - 9, W - 9, 5)
    weave = (np.sin(x * np.pi / 5) * np.sin(y * np.pi / 5))
    cl = mul(fill(H, W, (0.105, 0.09, 0.07)), 0.7 + 0.5 * weave)
    img = np.where((sd > 0)[..., None], cl, img)
    d = np.hypot(x - W / 2, y - H * 0.42)
    cone = np.exp(-((d - 0.34 * W) / 3) ** 2)
    img = mul(img, 1 - 0.55 * cone)
    img = mul(img, 1 - 0.4 * (d < 0.33 * W) * (sd > 0))
    ht = 10 * (1 - smooth(sd, 0, 5))
    return relief(img, ht, 0.1), ht


def sigil(key, plate):
    r = rng(key)
    n = 96
    H = W = n * SS
    y, x = grid(H, W)
    ax, ay = (x / W - 0.5) * 32, (y / H - 0.5) * 32
    d = np.hypot(ax, ay)
    red = np.array([0.46, 0.045, 0.035])
    paint = mul(fill(H, W, red), 0.66 + 0.5 * fbm(r, H, W, 12, 4))
    if plate:
        bone = mul(fill(H, W, (0.74, 0.66, 0.49)), 0.76 + 0.34 * fbm(r, H, W, 90, 5))
        ck = np.zeros((H, W))
        for _ in range(6):
            ck = np.maximum(ck, crack(r, H, W, int(0.6 * H), down=0.0, wander=0.7))
        bone = mul(bone, 1 - 0.45 * ck)
        img = lerp(bone, bone * 0.66, smooth(d, 12.0, 15.6))
        ring = 1 - smooth(np.abs(d - 12.6), 0.25, 0.55)
        img = lerp(img, paint, ring * 0.85)
        wear = smooth(fbm(r, H, W, 26, 5), 0.12, 0.35)
        img = lerp(img, paint, seedling(ax * 1.12, ay * 1.12) * (0.55 + 0.45 * wear))
        a = 1 - smooth(d, 15.5, 15.7)
        return np.dstack([np.clip(img, 0, 1), a]), None
    ring = 1 - smooth(np.abs(d - 13.75 + 0.5 * (noise(r, H, W, 30) - 0.5)), 1.0, 1.45)
    on = np.maximum(ring, seedling(ax, ay))
    drip = np.zeros((H, W))
    for k in range(11):
        a = r.uniform(0.15, 0.85) * np.pi
        cx, cy = 13.7 * np.cos(a), 13.7 * np.sin(a)
        L = r.uniform(0.6, 15.8 - cy)
        drip = np.maximum(drip, (np.abs(ax - cx) < 0.32) & (ay > cy) & (ay < cy + L))
    on = np.maximum(on, drip)
    on = on * (smooth(noise(r, H, W, 7), 0.10, 0.22))
    return np.dstack([np.clip(paint, 0, 1), on]), None


def heavy(H, W, text, box, font=SERIF, weight=0.0):
    """Lettering to be read from far off: `fit`, with every stroke fattened by `weight` of the
    line's height, so the thin ones survive being shown a few pixels tall."""
    m = fit(H, W, text, box, font)
    if weight:
        s = weight * (box[3] - box[1]) * H
        m = smooth(blur(m, s), 0.18, 0.42)
    return m


def nameboard(key, h, w, bg, lines, frame=None, grain=0.10, gilt=False):
    """A sign-painter's board: a sound coat of paint, a moulding round it and bold lettering.
    `lines`: (text, box, colour, font, weight)."""
    r = rng(key)
    H, W = h * SS, w * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, bg), 1 - grain + 2 * grain * fbm(r, H, W, 50, 4, (0.6, 2.4)))
    for text, box, tone, font, weight in lines:
        m = heavy(H, W, text, box, font, weight)
        c = fill(H, W, tone)
        if gilt:   # gold leaf: brighter along the top of each letter
            c = mul(c, 1.12 - 0.34 * np.clip((y / H - box[1]) / (box[3] - box[1]), 0, 1))
        img = lerp(img * (1 - 0.45 * np.roll(m, (SS, SS), (0, 1)))[..., None] if gilt else img, c, m)
    if frame is not None:
        e = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) / SS
        lit = np.where((x < y * W / H) == (x < W - y * W / H), 0.85, np.where(y < H / 2, 1.25, 0.6))
        img = np.where((e < 4)[..., None], fill(H, W, frame) * (lit * (0.75 + 0.35 * np.sin(np.clip(e / 4, 0, 1) * np.pi)))[..., None], img)
        img = np.where((np.abs(e - 5.5) < 0.8)[..., None], img * 0.55, img)
    return img, None


def cork(key):
    """Corkboard: pressed granules, light and dark, with the odd old pin hole."""
    r = rng(key)
    H = W = 64 * SS
    img = mul(fill(H, W, (0.60, 0.42, 0.25)), 0.88 + 0.22 * fbm(r, H, W, 60, 4))
    n = noise(r, H, W, 9)
    img = lerp(img, img * col(0.62, 0.55, 0.48), smooth(n, 0.66, 0.80) * 0.8)
    img = lerp(img, img * col(1.32, 1.30, 1.22), smooth(noise(r, H, W, 8), 0.70, 0.84) * 0.8)
    img = lerp(img, img * 0.35, smooth(noise(r, H, W, 4), 0.96, 1.0) * 0.9)
    return img, noise(r, H, W, 6) * 3


def press_photo(key):
    """Walter Penn's staff photograph, 1964: a black and white print of a young man in a hat, with
    a white border and his name on the strip below."""
    r = rng(key)
    H, W = 128 * SS, 96 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.62, 0.62, 0.62)), 0.75 + 0.35 * fbm(r, H, W, 160, 3))
    s = 0.225 * H
    cx, cy = 0.5 * W, 0.44 * H
    img = lerp(img, img * 1.35, np.exp(-(((x - cx * 0.6) / (0.5 * W)) ** 2 + ((y - cy) / (0.4 * H)) ** 2)))
    img = shoulders(img, cx, cy, s, (0.16, 0.16, 0.17), (0.86, 0.86, 0.86), r)
    img = head(img, r, cx, cy, s, (0.74, 0.74, 0.74), hair=(0.10, 0.10, 0.10), smile=0.12, sunk=0.35)
    u, v = (x - cx) / s, (y - cy) / s
    tie = (np.abs(u) < 0.10 + 0.05 * (v - 1.2)) & (v > 1.12)
    img = np.where(tie[..., None], fill(H, W, (0.10, 0.10, 0.11)), img)
    # a trilby, tipped a little
    q = v + 0.07 * u
    brim = np.hypot(u / 1.22, (q + 0.60) / 0.13) < 1
    crown = (np.abs(u) < 0.80 - 0.16 * np.clip(-q - 0.6, 0, 1)) & (q < -0.60) & (q > -1.28 + 0.10 * np.cos(u * 5))
    band = crown & (q > -0.82)
    img = np.where(crown[..., None], fill(H, W, (0.36, 0.36, 0.37)) * (1.15 - 0.35 * (u + 0.8) / 1.6)[..., None], img)
    img = np.where(band[..., None], fill(H, W, (0.09, 0.09, 0.09)), img)
    img = np.where(brim[..., None], fill(H, W, (0.30, 0.30, 0.31)) * (1.1 - 0.5 * smooth(q, -0.66, -0.48))[..., None], img)
    img = mul(img, 1 - 0.32 * np.exp(-((q + 0.40) / 0.12) ** 2) * (np.abs(u) < 0.75))   # its shadow on his forehead
    img = np.clip(img.mean(2, keepdims=True) * col(1.02, 1.0, 0.95)[None, None], 0, 1)
    img = mul(img, 0.94 + 0.12 * noise(r, H, W, 3))
    e = np.minimum(np.minimum(x, W - x), np.minimum(y, H * 0.86 - y))
    img = np.where((e < 5 * SS)[..., None], fill(H, W, (0.88, 0.86, 0.80)), img)
    img = lerp(img, fill(H, W, (0.10, 0.10, 0.16)), fit(H, W, "W. PENN  1964", (0.10, 0.875, 0.90, 0.955), SANS))
    return img, None


def clipping(key, head_, h, w, picture=False):
    """A cutting from the Courier: a headline big enough to read, columns under it."""
    r = rng(key)
    H, W = h * SS, w * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.78, 0.74, 0.62)), 0.88 + 0.16 * fbm(r, H, W, 50, 4))
    ink = (0.10, 0.09, 0.10)
    n = len(head_)
    for i, t in enumerate(head_):
        img = lerp(img, fill(H, W, ink), heavy(H, W, t, (0.07, 0.11 + 0.15 * i, 0.93, 0.23 + 0.15 * i), SERIF, 0.03))
    top = 0.15 + 0.15 * n
    left = 0.07
    if picture:
        p = (x > 0.07 * W) & (x < 0.55 * W) & (y > top * H) & (y < (top + 0.34) * H)
        water = 0.5 + 0.5 * np.sin(y / H * 90 + 3 * noise(r, H, W, 20))
        ph = np.where(y / H < top + 0.15, 0.62 - 0.4 * (noise(r, H, W, 14) > 0.5), 0.22 + 0.25 * water)
        img = np.where(p[..., None], fill(H, W, (1, 0.98, 0.92)) * ph[..., None], img)
        img = write_lines(img, r, 0.60, top, 0.93, 0.94, max(5, int(0.10 * h)), ink, amt=0.55)
        img = write_lines(img, r, 0.07, top + 0.38, 0.55, 0.94, max(3, int(0.05 * h)), ink, amt=0.55)
    else:
        for a, b in ((0.07, 0.47), (0.53, 0.93)):
            img = write_lines(img, r, a, top, b, 0.94, max(5, int(0.10 * h)), ink, amt=0.55)
    return img, None


def poster(key):
    """Perennial's poster: the seedling, and LIVE ON in letters that carry across a room."""
    r = rng(key)
    H, W = 120 * SS, 80 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.80, 0.75, 0.60)), 0.88 + 0.16 * fbm(r, H, W, 90, 5))
    green = np.array([0.10, 0.29, 0.15])
    cy = 0.24
    d = np.hypot(x - 0.5 * W, y - cy * H)
    img = lerp(img, fill(H, W, green), 1 - smooth(d, 0.29 * W, 0.298 * W))
    s = 0.56 * W / 32
    img = lerp(img, fill(H, W, (0.86, 0.82, 0.68)), seedling((x - 0.5 * W) / s * 1.15, (y - cy * H) / s * 1.15))
    img = lerp(img, fill(H, W, green), heavy(H, W, "LIVE", (0.08, 0.47, 0.92, 0.655), SANS, 0.02))
    img = lerp(img, fill(H, W, green), heavy(H, W, "ON", (0.20, 0.685, 0.80, 0.865), SANS, 0.02))
    img = lerp(img, fill(H, W, (0.46, 0.08, 0.06)), fit(H, W, "PERENNIAL", (0.10, 0.89, 0.90, 0.955), SANS))
    for c in (H / 2,):
        img = mul(img, 1 - 0.14 * np.exp(-((y - c) / 3) ** 2))
    e = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    return mul(img, 0.7 + 0.3 * smooth(e, 0, 16)), None


def chart(key):
    r = rng(key)
    H, W = 72 * SS, 52 * SS
    y, x = grid(H, W)
    g = woodgrain(r, H, W, False, 22)
    img = mul(fill(H, W, (0.33, 0.22, 0.13)), 0.65 + 0.5 * g)
    s = box_sdf(y, x, 0.10 * H, 0.08 * W, 0.96 * H, 0.92 * W, 2)
    img = np.where((s > 0)[..., None], fill(H, W, (0.80, 0.77, 0.66)), img)
    k = (s > 6) & (y > 0.16 * H) & (y < 0.40 * H)
    line = 0.28 + 0.05 * np.sin(x / W * 26) * (x / W < 0.55) + 0.10 * np.exp(-((x / W - 0.66) / 0.03) ** 2) * -1
    img = np.where((k & (np.abs(y / H - line) < 0.007))[..., None], fill(H, W, (0.62, 0.10, 0.07)), img)
    grid_ = k & (((x % 16) < 1.6) | ((y % 16) < 1.6))
    img = np.where(grid_[..., None], img * 0.82, img)
    img = write_lines(img, r, 0.16, 0.46, 0.84, 0.92, 7, (0.20, 0.20, 0.27))
    s = box_sdf(y, x, 0.0, 0.32 * W, 0.12 * H, 0.68 * W, 5)
    img = np.where((s > 0)[..., None], mul(fill(H, W, (0.60, 0.60, 0.56)), 0.7 + 0.4 * noise(r, H, W, 2, (0.7, 12))), img)
    return img, None


def newspaper(key):
    r = rng(key)
    H, W = 112 * SS, 84 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.70, 0.66, 0.54)), 0.82 + 0.24 * fbm(r, H, W, 70, 4))
    ink = (0.13, 0.12, 0.12)
    img = lerp(img, fill(H, W, ink), fit(H, W, "COURIER", (0.08, 0.035, 0.92, 0.135), SERIF))
    img = np.where((np.abs(y / H - 0.165) < 0.004)[..., None], fill(H, W, ink), img)
    img = lerp(img, fill(H, W, ink), fit(H, W, "QUIET HOUR", (0.08, 0.20, 0.92, 0.28), SANS))
    p = (x > 0.08 * W) & (x < 0.52 * W) & (y > 0.33 * H) & (y < 0.58 * H)
    ph = mul(fill(H, W, (0.40, 0.38, 0.34)), 0.4 + 0.9 * fbm(r, H, W, 40, 4))
    img = np.where(p[..., None], ph, img)
    for a, b, c, d, n in ((0.56, 0.33, 0.92, 0.95, 16), (0.08, 0.62, 0.30, 0.95, 9), (0.33, 0.62, 0.52, 0.95, 9)):
        img = write_lines(img, r, a, b, c, d, n, ink, amt=0.6)
    return img, None


def skulls(key):
    r = rng(key)
    H, W = 56 * SS, 96 * SS
    y, x = grid(H, W)
    img = fill(H, W, (0.030, 0.025, 0.022))
    ht = np.zeros((H, W))
    spots = [(row, i) for row in range(3) for i in range(5)]
    for row, i in spots:
        s = 0.17 * H * r.uniform(0.92, 1.08)
        cx = (i + 0.5 + (row % 2) * 0.35 - 0.15) / 5 * W + r.normal(0, 3)
        cy = (0.20 + row * 0.31) * H
        a = r.normal(0, 0.12)
        u = ((x - cx) * np.cos(a) + (y - cy) * np.sin(a)) / s
        v = (-(x - cx) * np.sin(a) + (y - cy) * np.cos(a)) / s
        cr = np.hypot(u / 1.0, (v + 0.12) / 0.92)
        jaw = (np.abs(u) < 0.52) & (v > 0.3) & (v < 1.05)
        m = (cr < 1) | jaw
        c = np.array([0.66, 0.57, 0.42]) * r.uniform(0.72, 1.12)
        sh = np.clip(1.05 - 0.40 * u - 0.32 * (v + 0.1) - 0.55 * smooth(cr, 0.55, 1.0) * (v < 0.4), 0.15, 1.3)
        f = c[None, None] * sh[..., None]
        for sx in (-1, 1):
            f = lerp(f, fill(H, W, (0.025, 0.02, 0.018)), 1 - smooth(np.hypot((u - sx * 0.38) / 0.25, (v - 0.10) / 0.24), 0.75, 1.1))
        f = lerp(f, fill(H, W, (0.03, 0.025, 0.02)), 1 - smooth(np.hypot(u / 0.10, (v - 0.42) / 0.15), 0.7, 1.1))
        teeth = (v > 0.66) & (v < 0.92) & (np.abs(u) < 0.42)
        f = np.where((teeth & ((np.abs((u * 9) % 1 - 0.5) > 0.36) | (np.abs(v - 0.79) < 0.03)))[..., None], f * 0.25, f)
        img = np.where(m[..., None], f, img)
        ht = np.where(m, 24 * np.sqrt(np.clip(1 - cr ** 2, 0, 1)), ht)
    img = mul(img, 0.75 + 0.4 * fbm(r, H, W, 16, 4))
    return img, ht


def cornerstone(key):
    r = rng(key)
    H, W = 88 * SS, 104 * SS
    y, x = grid(H, W)
    img, ht = concrete_like(r, H, W, (0.47, 0.44, 0.38))
    e = box_sdf(y, x, 0, 0, H, W, 5)
    ht = ht + 14 * smooth(e, 0, 14) - 5 * ((e > 22) & (e < 28))
    m = np.maximum(fit(H, W, "FOUNDED", (0.16, 0.18, 0.84, 0.34), SERIF), fit(H, W, "1931", (0.22, 0.44, 0.78, 0.80), SERIF))
    m = blur(m, 1.2)
    ht = ht - m * 16
    img = mul(img, 1 - 0.90 * m)
    img = ao(img, ht, 7, 0.05)
    return relief(img, ht, 0.12), ht


def concrete_like(r, H, W, tone):
    big, mid, fine = fbm(r, H, W, 120, 5), fbm(r, H, W, 26, 4), noise(r, H, W, 4)
    return mul(fill(H, W, tone), 0.62 + 0.38 * big + 0.24 * mid + 0.10 * fine), big * 9 + mid * 7 + fine * 2


def drain(key):
    H = W = 48 * SS
    y, x = grid(H, W)
    d = np.hypot(x - W / 2, y - H / 2) / (W / 2)
    r = rng(key)
    img = mul(fill(H, W, (0.30, 0.30, 0.29)), 0.6 + 0.6 * fbm(r, H, W, 20, 4))
    slot = (np.abs(((x / W) * 9) % 1 - 0.5) < 0.24) & (d < 0.82)
    img = np.where(slot[..., None], fill(H, W, (0.012, 0.012, 0.012)), img)
    img = mul(img, 1 + 0.5 * np.exp(-((d - 0.9) / 0.05) ** 2))
    return np.dstack([np.clip(img, 0, 1), (d < 0.98).astype(float)]), None


def flame(key):
    H, W = 32 * SS, 16 * SS
    y, x = grid(H, W)
    t = 1 - y / H
    wide = 0.40 * np.sin(np.pi * np.clip(t, 0, 1) ** 0.55) ** 1.1 * (1 - 0.35 * t)
    d = np.abs(x / W - 0.5)
    core = 1 - smooth(d / np.maximum(wide, 1e-3), 0.3, 1.0)
    img = lerp(fill(H, W, (1.0, 0.42, 0.10)), fill(H, W, (1.0, 0.90, 0.58)), core)
    img = lerp(img, fill(H, W, (0.35, 0.42, 0.75)), (1 - smooth(t, 0.02, 0.16)) * 0.6)
    return np.dstack([img, (d < wide).astype(float)]), None


def lampshade(key):
    r = rng(key)
    H, W = 24 * SS, 64 * SS
    y, x = grid(H, W)
    pl = 0.5 + 0.5 * np.cos(x / W * 2 * np.pi * 16)
    img = mul(fill(H, W, (0.84, 0.66, 0.40)), (0.72 + 0.32 * pl) * (0.82 + 0.28 * y / H))
    band = (y < 0.12 * H) | (y > 0.88 * H)
    img = np.where(band[..., None], fill(H, W, (0.42, 0.26, 0.12)), img)
    return img, None


def fluoro(key):
    H, W = 24 * SS, 96 * SS
    y, x = grid(H, W)
    img = fill(H, W, (0.50, 0.52, 0.51)) * (0.8 + 0.3 * np.abs(y / H - 0.5))[..., None]
    for c in (0.33, 0.67):
        t = np.abs(y / H - c) / 0.11
        on = (t < 1) & (x > 0.04 * W) & (x < 0.96 * W)
        tube = 0.74 + 0.26 * np.sqrt(np.clip(1 - t ** 2, 0, 1))
        img = np.where(on[..., None], fill(H, W, (0.94, 1.0, 0.97)) * tube[..., None], img)
        end = on & ((x < 0.075 * W) | (x > 0.925 * W))
        img = np.where(end[..., None], fill(H, W, (0.42, 0.40, 0.40)), img)
    return img, None


def persian(key, h, w, runner=False):
    r = rng(key)
    H, W = h * SS, w * SS
    y, x = grid(H, W)
    red, navy, gold, cream = (0.34, 0.055, 0.05), (0.060, 0.075, 0.150), (0.56, 0.38, 0.14), (0.62, 0.52, 0.36)
    img = fill(H, W, red)
    u = H if not runner else W
    ex = np.minimum(x, W - x) / u
    e = ex if runner else np.minimum(ex, np.minimum(y, H - y) / u)
    a = lambda t, lo, hi: smooth(t, lo - 0.004, lo + 0.004) * (1 - smooth(t, hi - 0.004, hi + 0.004))
    s = 0.090 * u if not runner else H / 8
    if runner:
        band = [(0.0, 0.015, navy), (0.015, 0.035, gold), (0.035, 0.150, navy), (0.150, 0.168, gold), (0.168, 0.185, cream), (0.185, 0.200, red)]
        mid = 0.0925
    else:
        band = [(0.0, 0.010, navy), (0.010, 0.028, gold), (0.028, 0.140, navy), (0.140, 0.155, gold), (0.155, 0.168, cream), (0.168, 0.185, navy)]
        mid = 0.084
    for lo, hi, c in band:
        img = lerp(img, fill(H, W, c), a(e, lo, hi))
    # rosettes round the border
    if runner:
        n = max(1, round(H / (0.15 * u)))
        ty = ((y / H * n) % 1 - 0.5) * (H / n) / u
        rr, th = np.hypot(e - mid, ty), np.arctan2(ty, e - mid)
    else:
        ny, nx = round(H * 0.83 / (0.12 * u)), round(W * 0.83 / (0.12 * u))
        side = (np.minimum(x, W - x) < np.minimum(y, H - y))
        ty = np.where(side, ((y / H * (ny + 1)) % 1 - 0.5) * H / (ny + 1), ((x / W * (nx + 1)) % 1 - 0.5) * W / (nx + 1)) / u
        rr, th = np.hypot(e - mid, ty), np.arctan2(ty, e - mid)
    ro = 1 - smooth(rr - (0.030 + 0.011 * np.cos(6 * th)), -0.003, 0.004)
    inb = (e > 0.03) & (e < 0.15)
    img = lerp(img, fill(H, W, gold), ro * inb)
    img = lerp(img, fill(H, W, red), (1 - smooth(rr, 0.010, 0.015)) * inb)
    field = e > (0.200 if runner else 0.185)
    if runner:
        p = W * 1.0
        q = max(1, round(H / (0.55 * W)))
        uu, vv = (x - W / 2) / u, (((y / H * q) % 1) - 0.5) * (H / q) / u
        d = np.abs(uu) * 1.05 + np.abs(vv)
        layers = [(0.225, navy), (0.205, gold), (0.185, red), (0.120, navy), (0.100, cream), (0.080, navy)]
    else:
        uu, vv = (x - W / 2) / u, (y - H / 2) / u
        d = np.abs(uu) * 0.72 + np.abs(vv) + 0.012 * np.cos(np.arctan2(vv, uu) * 16)
        layers = [(0.300, navy), (0.280, gold), (0.265, navy), (0.190, red), (0.172, gold), (0.160, red), (0.085, cream), (0.070, navy)]
    for t, c in layers:
        img = np.where((field & (d < t))[..., None], fill(H, W, c), img)
    rr, th = np.hypot(uu, vv), np.arctan2(vv, uu)
    img = lerp(img, fill(H, W, gold), (1 - smooth(rr - (0.040 + 0.016 * np.cos(8 * th)), -0.003, 0.004)) * field)
    if not runner:      # sprigs over the field, and quartered corners
        g = 0.105 * u
        sx, sy = ((x - W / 2) % g) / g - 0.5, ((y - H / 2) % g) / g - 0.5
        rr2, t2 = np.hypot(sx, sy), np.arctan2(sy, sx)
        fl = 1 - smooth(rr2 - (0.17 + 0.08 * np.cos(4 * t2)), -0.02, 0.03)
        img = lerp(img, fill(H, W, gold), fl * (field & (d > 0.315)) * 0.75)
        cx, cy = (W / 2 - np.abs(x - W / 2)) / u - 0.185, (H / 2 - np.abs(y - H / 2)) / u - 0.185
        q = cx * 0.72 + cy
        for t, c in ((0.155, gold), (0.140, navy), (0.090, red)):
            img = np.where((field & (q < t))[..., None], fill(H, W, c), img)
    knots = ((x // 2 + y // 2) % 2) * 0.10
    img = mul(img, 0.80 + knots + 0.22 * noise(r, H, W, 3))
    abr = noise(r, H, W, 60, (0.25, 3.0))
    img = mul(img, 0.86 + 0.24 * abr)
    wear = smooth(fbm(r, H, W, 90, 5), 0.55, 0.95)
    g_ = img.mean(2, keepdims=True) * col(1.15, 1.02, 0.82)[None, None]
    img = lerp(img, g_ * 1.15, wear * 0.55)
    img = lerp(img, img * 0.45, stains(r, H, W, 3, 0.05 * u, 0.22 * u) * 0.6)
    return img, noise(r, H, W, 3) * 3


def clock(key):
    r = rng(key)
    H = W = 64 * SS
    y, x = grid(H, W)
    u, v = (x / W - 0.5) * 2, (y / H - 0.5) * 2
    d = np.hypot(u, v)
    img = mul(fill(H, W, (0.76, 0.70, 0.55)), 0.80 + 0.25 * fbm(r, H, W, 60, 4))
    rim = d > 0.80
    img = np.where(rim[..., None], fill(H, W, (0.24, 0.14, 0.075)) * (0.5 + 0.9 * np.exp(-((d - 0.88) / 0.05) ** 2))[..., None], img)
    th = np.arctan2(u, -v)
    for i in range(12):
        a = i * np.pi / 6
        dd = np.abs((th - a + np.pi) % (2 * np.pi) - np.pi)
        m = (dd * d < (0.030 if i % 3 == 0 else 0.018)) & (d > (0.54 if i % 3 == 0 else 0.62)) & (d < 0.74)
        img = np.where(m[..., None], fill(H, W, (0.09, 0.075, 0.06)), img)
    for a, L, t in ((np.radians(356), 0.42, 0.040), (np.radians(312), 0.62, 0.027)):      # 11:52, where the Founder stopped them
        p = u * np.sin(a) - v * np.cos(a)
        q = u * np.cos(a) + v * np.sin(a)
        m = (p > -0.10) & (p < L) & (np.abs(q) < t)
        img = np.where(m[..., None], fill(H, W, (0.07, 0.06, 0.05)), img)
    img = np.where((d < 0.06)[..., None], fill(H, W, (0.45, 0.33, 0.13)), img)
    return np.dstack([np.clip(img, 0, 1), (d < 0.985).astype(float)]), None


def altar_cloth(key):
    r = rng(key)
    H, W = 48 * SS, 192 * SS
    y, x = grid(H, W)
    f = 0.5 + 0.5 * np.sin(x / W * 2 * np.pi * 15 + 2.2 * noise(r, H, W, 160))
    img = mul(fill(H, W, (0.72, 0.68, 0.57)), 0.70 + 0.34 * f)
    band = y > 0.70 * H
    img = np.where(band[..., None], mul(fill(H, W, (0.42, 0.05, 0.05)), 0.66 + 0.42 * f), img)
    g = np.array([0.62, 0.46, 0.17])
    for a in (0.70, 0.955):
        img = np.where((np.abs(y / H - a) < 0.018)[..., None], g[None, None] * (0.7 + 0.4 * f)[..., None], img)
    s = H * 0.24
    k = seedling((((x % s) / s) - 0.5) * 32 * 1.05, (y / H - 0.825) * H / s * 32 * 1.05)
    img = lerp(img, g[None, None] * (0.7 + 0.4 * f)[..., None], k * band * 0.9)
    q = seedling((x - W / 2) / (0.56 * H) * 32, (y / H - 0.34) * H / (0.56 * H) * 32)
    img = lerp(img, g[None, None] * (0.75 + 0.4 * f)[..., None], q * 0.95)
    img = lerp(img, img * col(0.62, 0.48, 0.30), stains(r, H, W, 4, 0.1 * H, 0.5 * H) * 0.6)
    return img, f * 16


def hazard(key):
    r = rng(key)
    H, W = 32 * SS, 64 * SS
    y, x = grid(H, W)
    m = ((x + y * 0.9) % (W / 2)) < W / 4
    img = np.where(m[..., None], fill(H, W, (0.66, 0.50, 0.10)), fill(H, W, (0.065, 0.065, 0.065)))
    img = mul(img, 0.70 + 0.4 * fbm(r, H, W, 20, 4))
    return lerp(img, fill(H, W, (0.30, 0.28, 0.25)), smooth(fbm(r, H, W, 26, 6), 0.74, 0.80) * 0.9), None


def shutter(key):
    r = rng(key)
    h = w = M
    y, x = grid(h, w)
    p = h / 8
    t = (y % p) / p
    z = 13 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))
    img = mul(fill(h, w, (0.32, 0.37, 0.34)), (0.45 + 0.05 * z) * (0.82 + 0.3 * fbm(r, h, w, 70, 5)))
    img = lerp(img, lerp(fill(h, w, (0.18, 0.09, 0.05)), fill(h, w, (0.38, 0.19, 0.09)), fbm(r, h, w, 8, 3)), smooth(fbm(r, h, w, 50, 6), 0.70, 0.84) * 0.85)
    return relief(img, z, 0.10), z


def dock_face(key):
    img, ht = concrete(key, (0.33, 0.315, 0.29), 4)
    h, w = ht.shape
    y, x = grid(h, w)
    r = rng(key)
    e = np.abs((y / h * 6) % 1 - 0.5) * h / 6
    img = mul(img, 0.62 + 0.38 * smooth(h / 12 - e, 0, 7))
    ru = runs(r, h, w, 16, h, 0, 8)
    img = lerp(img, img * 0.45, ru * 0.7)
    return img, ht


def bottle(key):
    r = rng(key)
    H, W = 32 * SS, 32 * SS
    y, x = grid(H, W)
    img = mul(fill(H, W, (0.13, 0.46, 0.20)), 0.55 + 0.7 * (0.5 + 0.5 * np.cos(x / W * 2 * np.pi * 2)))
    img += mul(fill(H, W, (0.45, 0.75, 0.5)), np.exp(-(((x / W) % 0.5 - 0.12) / 0.03) ** 2) * 0.5)
    m = (y > 0.36 * H) & (y < 0.80 * H)
    lab = mul(fill(H, W, (0.74, 0.69, 0.52)), 0.8 + 0.25 * fbm(r, H, W, 20, 3))
    s = W / 2
    k = seedling((((x % s) / s) - 0.5) * 32 * 1.3, (y / H - 0.55) * H / s * 32 * 1.3)
    lab = lerp(lab, fill(H, W, (0.12, 0.28, 0.15)), k)
    return np.where(m[..., None], lab, img), None


def bone(key):
    r = rng(key)
    h = w = M
    img = mul(fill(h, w, (0.70, 0.62, 0.46)), 0.70 + 0.30 * fbm(r, h, w, 40, 4, (0.5, 2)) + 0.12 * noise(r, h, w, 4))
    pit = smooth(noise(r, h, w, 6), 0.84, 0.95)
    img = mul(img, 1 - 0.5 * pit)
    return lerp(img, img * col(0.55, 0.45, 0.32), stains(r, h, w, 3, 0.1 * M, 0.4 * M) * 0.6), -pit * 6


def wax(key, tone):
    r = rng(key)
    h = w = 32 * SS
    ru = runs(r, h, w, 14, int(0.9 * h), 0, 4)
    img = mul(fill(h, w, tone), 0.82 + 0.25 * ru)
    return img, ru * 14


def card(key):
    r = rng(key)
    h = w = M
    y, x = grid(h, w)
    fl = 0.5 + 0.5 * np.sin(x * np.pi / 4)
    img = mul(fill(h, w, (0.48, 0.355, 0.21)), 0.78 + 0.05 * fl + 0.26 * fbm(r, h, w, 60, 5))
    return lerp(img, img * 0.55, stains(r, h, w, 3, 0.1 * M, 0.4 * M) * 0.6), None


# ------------------------------------------------------------------ marks laid over walls and floors

def over(key, kind):
    """Dirt and damage laid on a wall or floor once, so no two stretches of wall look alike."""
    r = rng(key)
    n = 128
    H = W = n * 2
    y, x = grid(H, W)
    e = smooth(np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)), 0, 40)
    if kind == "damp2":
        return over(key, "damp")
    if kind in ("leaves", "ivy"):
        img, a = np.zeros((H, W, 3)), np.zeros((H, W))
        n_leaves = 150 if kind == "leaves" else 520
        for k in range(n_leaves):
            if kind == "leaves":
                rd, an = abs(r.normal(0, 0.23)), r.random() * 6.28
                cx, cy = 0.5 + rd * np.cos(an), 0.5 + rd * np.sin(an)
                c = [(0.30, 0.17, 0.06), (0.22, 0.12, 0.05), (0.36, 0.25, 0.09), (0.16, 0.10, 0.05)][r.integers(4)]
            else:           # climbs from the foot of the wall, thinner toward the top
                cy = 1 - abs(r.normal(0, 0.42))
                cx = 0.5 + r.normal(0, 0.10 + 0.14 * max(cy, 0))
                c = [(0.075, 0.13, 0.05), (0.10, 0.17, 0.06), (0.05, 0.09, 0.04), (0.14, 0.17, 0.07)][r.integers(4)]
            if not (0.03 < cx < 0.97 and 0.03 < cy < 0.99):
                continue
            t, s_ = r.random() * 6.28, r.uniform(0.022, 0.040)
            u0, v0 = x / W - cx, y / H - cy
            u, v = (u0 * np.cos(t) + v0 * np.sin(t)) / s_, (-u0 * np.sin(t) + v0 * np.cos(t)) / s_
            leaf = (np.abs(u) < 1) & (np.abs(v) < 0.55 * (1 - u * u))
            shade_ = 0.75 + 0.5 * r.random()
            img[leaf] = np.array(c) * shade_ * (1.0 - 0.3 * (np.abs(v[leaf]) < 0.1))[:, None]
            a[leaf] = 1
        return np.dstack([img, a]), None
    if kind == "damp":
        f = fbm(r, H, W, 100, 6, gain=0.65)
        d = np.hypot((x / W - 0.5) * 2, (y / H) * 1.15)
        m = smooth(1.05 - d + (f - 0.5) * 0.9, 0.0, 0.25)
        rim = np.clip(1 - np.abs((1.05 - d + (f - 0.5) * 0.9) - 0.09) / 0.07, 0, 1)
        ru = runs(r, H, W, 16, int(0.95 * H), 0, 4)
        a = np.maximum(m * 0.42 + rim * 0.30, ru * 0.62 * (1 - smooth(np.abs(x / W - 0.5), 0.36, 0.5)))
        img = lerp(fill(H, W, (0.16, 0.11, 0.06)), fill(H, W, (0.07, 0.065, 0.04)), f)
    elif kind == "mold":
        f = fbm(r, H, W, 60, 6, gain=0.75)
        d = np.hypot((x / W - 0.5) * 2, (y / H - 0.5) * 2)
        sp = smooth(noise(r, H, W, 7), 0.62, 0.75)
        a = smooth(f - d * 0.55, 0.10, 0.45) * (0.45 + 0.5 * sp)
        img = mul(fill(H, W, (0.045, 0.055, 0.035)), 0.6 + 0.9 * noise(r, H, W, 9))
    elif kind == "blood":
        f = fbm(r, H, W, 60, 5)
        a = np.zeros((H, W))
        for k in range(34):
            an, rd = r.random() * 6.28, abs(r.normal(0, 0.24))
            cx, cy, s = 0.5 + rd * np.cos(an), 0.5 + rd * np.sin(an), r.uniform(0.008, 0.05) * (1.4 - rd)
            a = np.maximum(a, 1 - smooth(np.hypot(x / W - cx, y / H - cy) + (f - 0.5) * 0.05, s * 0.8, s))
        d = np.hypot((x / W - 0.5) * 2.4, (y / H - 0.5) * 3.2) + (f - 0.5) * 1.1
        a = np.maximum(a, 1 - smooth(d, 0.50, 0.58)) * (0.80 + 0.2 * f)
        img = lerp(fill(H, W, (0.105, 0.012, 0.010)), fill(H, W, (0.20, 0.022, 0.016)), smooth(d, 0.2, 0.55))
    elif kind == "drag":
        a = np.zeros((H, W))
        for k in range(26):
            cx, wd = 0.5 + r.normal(0, 0.10), r.uniform(0.004, 0.02)
            y0, y1 = r.uniform(0.0, 0.3), r.uniform(0.6, 1.0)
            c = cx + 0.05 * np.sin(y / H * 3 + k)
            a = np.maximum(a, (1 - smooth(np.abs(x / W - c), wd * 0.6, wd)) * smooth(y / H, y0, y0 + 0.1) * (1 - smooth(y / H, y1 - 0.2, y1)) * r.uniform(0.4, 0.9))
        a = a * (0.4 + 0.7 * noise(r, H, W, 9, (3, 0.7)))
        img = fill(H, W, (0.14, 0.016, 0.012))
    elif kind == "hands":
        a = np.zeros((H, W))
        for hx, hy, s, tilt in ((0.34, 0.35, 0.17, -0.2), (0.64, 0.48, 0.17, 0.25)):
            u0, v0 = x / W - hx, y / H - hy
            u = (u0 * np.cos(tilt) + v0 * np.sin(tilt)) / s
            v = (-u0 * np.sin(tilt) + v0 * np.cos(tilt)) / s
            palm = np.hypot(u / 0.42, (v - 0.35) / 0.46) < 1
            a = np.maximum(a, palm)
            for fx, ang, L in ((-0.34, -0.22, 0.62), (-0.12, -0.07, 0.80), (0.11, 0.05, 0.78), (0.33, 0.2, 0.62), (0.56, 0.85, 0.42)):
                bx, by = fx, (0.05 if abs(ang) < 0.5 else 0.38)
                px, py = np.sin(ang), -np.cos(ang)
                t = np.clip((u - bx) * px + (v - by) * py, 0, L)
                a = np.maximum(a, np.hypot(u - bx - t * px, v - by - t * py) < 0.095)
            smear = (np.abs(u) < 0.45) & (v > 0.4) & (v < 2.6)
            a = np.maximum(a, smear * 0.55 * (1 - smooth(v, 0.8, 2.6)) * (noise(r, H, W, 5, (5, 0.6)) > 0.45))
        a = blur(a.astype(float), 0.9) * (0.45 + 0.6 * smooth(noise(r, H, W, 8), 0.2, 0.7))
        img = fill(H, W, (0.17, 0.018, 0.014))
    elif kind == "dust":
        f = fbm(r, H, W, 60, 5)
        a = smooth(f, 0.35, 0.9) * 0.42 * e
        img = fill(H, W, (0.46, 0.41, 0.32))
    elif kind == "puddle":
        f = fbm(r, H, W, 90, 4)
        d = np.hypot((x / W - 0.5) * 2, (y / H - 0.5) * 2)
        a = (1 - smooth(d + (f - 0.5) * 0.9, 0.62, 0.74)) * 0.58
        img = lerp(fill(H, W, (0.035, 0.040, 0.042)), fill(H, W, (0.07, 0.07, 0.065)), f)
    elif kind == "tear":         # paper hanging off the wall, plaster and lath behind it
        f = fbm(r, H, W, 70, 6, gain=0.7)
        d = np.maximum(np.abs(x / W - 0.5) * 2.2, np.abs(y / H - 0.5) * 1.75)
        v = d + (f - 0.5) * 0.9
        a = 1 - smooth(v, 0.70, 0.715)
        img = mul(fill(H, W, (0.47, 0.42, 0.32)), 0.66 + 0.45 * fbm(r, H, W, 16, 4))
        lath = v < 0.40
        g = woodgrain(r, H, W, True, 14)
        la = mul(fill(H, W, (0.24, 0.17, 0.11)), (0.5 + 0.6 * g) * (((y % 13) < 10) * 0.9 + 0.1))
        img = np.where(lath[..., None], la, img)
        img = mul(img, 1 - 0.65 * np.clip(1 - np.abs(v - 0.41) / 0.03, 0, 1))
        lip = np.clip(1 - np.abs(v - 0.67) / 0.045, 0, 1)
        img = lerp(img, fill(H, W, (0.72, 0.66, 0.52)), lip * 0.9)
        img = mul(img, 1 - 0.55 * np.clip(1 - np.abs(v - 0.60) / 0.045, 0, 1))
    elif kind == "web":
        a = np.zeros((H, W))
        u, v = x / W, y / H
        rr, th = np.hypot(u, v), np.arctan2(v, u)
        for k in range(8):
            t0 = k / 7 * np.pi / 2
            a = np.maximum(a, (1 - smooth(np.abs(th - t0) * rr * W, 0.5, 1.5)) * (rr < 0.95 - 0.12 * (k % 3)))
        for k in range(1, 9):
            s = k * 0.105
            sag = s - 0.03 * np.abs(np.sin(th * 14))
            a = np.maximum(a, (1 - smooth(np.abs(rr - sag) * W, 0.4, 1.4)) * (rr < 0.92) * 0.8)
        a = np.maximum(a, 0.30 * smooth(1 - rr * 2.4, 0, 0.6))
        a = a * (0.45 + 0.6 * noise(r, H, W, 30)) * 0.7
        img = fill(H, W, (0.50, 0.49, 0.45))
    elif kind == "scorch":
        f = fbm(r, H, W, 60, 6)
        d = np.hypot((x / W - 0.5) * 2, (y / H - 0.5) * 2)
        a = smooth(1 - d + (f - 0.5) * 0.7, 0.05, 0.75) * 0.88
        img = fill(H, W, (0.022, 0.018, 0.016))
    else:
        raise KeyError(kind)
    if kind in ("damp", "mold", "scorch"):
        a = a * smooth(np.minimum(np.minimum(x, W - x) + 26 * (noise(r, H, W, 26) - 0.5), H - y), 6, 76)
        a = a * (1 - smooth(np.abs(x / W - 0.5) * 2 + 0.5 * (fbm(r, H, W, 50, 4) - 0.5), 0.35, 0.95)) ** 1.3
    return np.dstack([np.clip(img, 0, 1), np.clip(a, 0, 1)]), None
