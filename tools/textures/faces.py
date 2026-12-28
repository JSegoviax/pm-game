"""People for the close-ups (closeups.py): the sitters of the compound's portraits, big enough to
stand in front of. A head is a height field (skull, brow, nose, cheeks, lips) lit from the upper
left like clay, then coloured, so it turns from the light the way a painted head does.

The small versions that hang on the walls are things.py portrait(). These are the same people.
"""
import numpy as np

from kit import blur, fbm, fill, grid, lerp, mul, noise, smooth

LIGHT = np.array([-0.52, -0.48, 0.70])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


def bump(u, v, cu, cv, ru, rv, h, turn=0.0):
    a, b = u - cu, v - cv
    if turn:
        c, s = np.cos(turn), np.sin(turn)
        a, b = a * c + b * s, -a * s + b * c
    return h * np.exp(-(a / ru) ** 2 - (b / rv) ** 2)


def spot(u, v, cu, cv, ru, rv, soft=0.25):
    """1 inside an ellipse, 0 outside, with an edge `soft` of its size."""
    return 1 - smooth(np.hypot((u - cu) / ru, (v - cv) / rv), 1 - soft, 1 + soft)


def seg(u, v, a, b, w, soft=0.5):
    """1 along a stroke from a to b, `w` wide."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((u - ax) * dx + (v - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
    d = np.hypot(u - ax - t * dx, v - ay - t * dy)
    return 1 - smooth(d / w, 1 - soft, 1 + soft)


def person(img, r, cx, cy, s, skin, hair, coat, *, age=0.0, long=False, beard=None, smile=0.0, sunk=0.4,
           look=(0.0, 0.0), wide=0.0, tired=0.0, lips=0.0, green=0.0, collar=None, big_collar=False,
           iris=(0.20, 0.15, 0.09), bare_eyes=False, old_mouth=False, tears=False, side=1.0, hand=None, new_smile=False):
    """Paints one sitter over `img`. (cx, cy) is between the eyes and the mouth, `s` half a head."""
    H, W = img.shape[:2]
    y, x = grid(H, W)
    u, v = (x - cx) / s * side, (y - cy) / s
    skin, hair = np.asarray(skin), np.asarray(hair)
    skin = skin * (1 - 0.6 * green) + skin * np.array([0.70, 0.98, 0.66]) * 0.6 * green

    # Shoulders and coat, with folds
    top = 1.10 + 0.52 * smooth(np.abs(u), 0.22, 1.7) ** 1.4
    body = smooth(v - top, -0.02, 0.05)
    folds = noise(r, H, W, 26, (3.0, 0.8))
    fold2 = noise(r, H, W, 9, (4.0, 0.8))
    lit = np.clip(1.02 - 0.42 * u - 0.16 * (v - 1.3), 0.25, 1.7)
    c = mul(fill(H, W, coat), lit * (0.55 + 0.75 * folds + 0.25 * fold2))
    rim = np.exp(-((v - top - 0.045) / 0.035) ** 2) * smooth(-u, 0.1, 0.8)
    c = c + rim[..., None] * np.asarray(coat) * 1.4
    lap = np.maximum(seg(u, v, (-0.30, 1.08), (-0.05, 1.85), 0.018), seg(u, v, (0.30, 1.08), (0.05, 1.85), 0.018))
    c = mul(c, 1 - 0.55 * lap)
    for k in range(3):
        b = spot(u, v, 0.0, 1.66 + 0.20 * k, 0.030, 0.030)
        c = lerp(c, fill(H, W, np.asarray(coat) * 2.6 + 0.03), b)
    # behind the head: long hair
    if long:
        back = 1 - smooth(np.hypot(u / 0.80, (v - 0.22) / 1.40), 0.92, 1.03)
        st = strands(r, H, W)
        img = lerp(img, mul(fill(H, W, hair), (0.32 + 0.75 * st) * np.clip(0.95 - 0.45 * u, 0.4, 1.4)), back)
    img = lerp(img, c, body)

    # Neck
    if beard is None:
        neck = (1 - smooth(np.abs(u) / 0.36, 0.92, 1.06)) * smooth(v, 0.45, 0.55) * (1 - smooth(v - 1.20 - 0.10 * (1 - (np.abs(u) / 0.36) ** 2), -0.02, 0.03))
        nc = mul(fill(H, W, skin), np.clip(0.62 - 0.70 * u + 0.25 * smooth(v, 0.9, 1.2), 0.16, 0.95))
        nc = mul(nc, 1 - 0.35 * seg(u, v, (-0.05, 0.98), (0.02, 1.22), 0.03))
        img = lerp(img, nc, neck)
    if collar is not None:
        g = 1.55 if big_collar else 1.0
        for q in (-1, 1):
            a = (np.abs(u - q * 0.20 * g) < 0.17 * g) & (v > 1.02 - 0.10 * (g - 1) + 0.30 * np.abs(u - q * 0.36 * g)) & (v < 1.24 + 0.15 * (g - 1) - 0.22 * np.abs(u - q * 0.10 * g))
            k = blur(a.astype(float), 1.5)
            img = lerp(img, mul(fill(H, W, collar), np.clip(0.80 - 0.45 * u, 0.35, 1.15) * (0.85 + 0.2 * fold2)), k)
            img = mul(img, 1 - 0.35 * blur(a.astype(float), 5) * (1 - k))
        if big_collar:   # the gap where a bigger neck was
            img = mul(img, 1 - 0.60 * spot(u, v, 0.0, 1.13, 0.38, 0.070))

    # The head as a height field
    jaw = 0.625 - 0.20 * smooth(v, 0.05, 1.0) - 0.05 * smooth(-v, 0.3, 1.0)
    d = np.hypot(u / jaw, v / 0.97)
    face = 1 - smooth(d, 0.965, 1.015)
    z = 0.62 * np.sqrt(np.clip(1.06 - d ** 2, 0.0, 1.1))
    ey = -0.10
    ex = 0.245
    for q in (-1, 1):
        z += bump(u, v, q * ex, ey, 0.15, 0.10, -0.085 - 0.045 * sunk)            # socket
        z += bump(u, v, q * ex, ey + 0.005, 0.085, 0.058, 0.055)                    # the ball
        z += bump(u, v, q * 0.26, -0.255, 0.19, 0.055, 0.050, q * 0.12)            # brow
        z += bump(u, v, q * 0.36, 0.17, 0.13, 0.11, 0.050 + 0.045 * smile)         # cheekbone
        z += bump(u, v, q * 0.33, 0.44, 0.10, 0.16, -0.050 * (sunk + 0.5 * age))   # hollow cheek
        z += bump(u, v, q * 0.085, 0.265, 0.050, 0.040, 0.050)                      # nostril wings
    z += bump(u, v, 0.0, 0.02, 0.070, 0.22, 0.080) + bump(u, v, 0.0, 0.215, 0.085, 0.075, 0.085)   # nose
    z += bump(u, v, 0.0, 0.80, 0.16, 0.10, 0.060)                                   # chin
    z += bump(u, v, 0.0, -0.55, 0.40, 0.22, 0.03)
    my = 0.485
    half = 0.215 + 0.125 * smile
    curve = my + 0.045 * smile - smile * 0.200 * (np.abs(u) / half) ** 2.0 + 0.012 * np.cos(u * 30) * (np.abs(u) < 0.07)
    inside = 1 - smooth(np.abs(u) / half, 0.80, 1.02)
    if beard is None or lips:
        z += 0.036 * np.exp(-((v - curve + 0.030) / 0.026) ** 2) * inside
        z += 0.046 * np.exp(-((v - curve - 0.040) / 0.032) ** 2) * inside
    for q in (-1, 1):
        if smile:
            z += -0.050 * smile * seg(u, v, (q * 0.135, 0.235), (q * (half + 0.055), my - 0.10 * smile + 0.02), 0.030, 0.9)
            z += bump(u, v, q * (half + 0.02), my - 0.155 * smile, 0.055, 0.055, -0.022)
        if age:
            z += -0.040 * age * seg(u, v, (q * 0.13, 0.25), (q * 0.27, 0.52), 0.022, 0.9)
            for k in range(3):
                z += -0.014 * age * seg(u, v, (q * (0.36 + 0.02 * k), -0.10 + 0.04 * k), (q * (0.48 + 0.02 * k), -0.17 + 0.085 * k), 0.010, 0.9)
            z += -0.024 * age * seg(u, v, (q * 0.15, 0.005), (q * 0.33, 0.035), 0.020, 0.9)
    if age:
        for k in range(4):
            z += -0.018 * age * np.exp(-((v + 0.40 + 0.085 * k + 0.02 * np.sin(u * 7 + k)) / 0.011) ** 2) * (np.abs(u) < 0.36 - 0.03 * k)
        for q in (-1, 1):
            z += -0.022 * age * seg(u, v, (q * 0.045, -0.30), (q * 0.055, -0.17), 0.012, 0.9)
    if tired or sunk > 0.6:
        for q in (-1, 1):
            z += -0.026 * max(tired, sunk - 0.5) * seg(u, v, (q * 0.15, 0.015), (q * 0.35, 0.015), 0.022, 0.9)
    z += 0.006 * (noise(r, H, W, 6) - 0.5)   # the brush
    z = blur(z, 1.3)
    gy, gx = np.gradient(z * s)
    nz = 1.0 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    lam = np.clip((-gx * LIGHT[0] * side - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1.3) if side > 0 else np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1.3)
    tone = 0.27 + 0.88 * lam
    c = fill(H, W, skin)
    warm = sum(spot(u, v, q * 0.36, 0.22, 0.20, 0.17, 0.9) for q in (-1, 1)) + spot(u, v, 0, 0.22, 0.12, 0.10, 0.9)
    c = c * (1 + warm[..., None] * np.array([0.10, -0.02, -0.06]) * (1 - green))
    for q in (-1, 1):   # shadow round the eyes
        c = mul(c, 1 - (0.20 + 0.42 * sunk + 0.25 * tired) * spot(u, v, q * ex, ey + 0.015, 0.175, 0.125, 0.8))
    if beard is None:
        c = lerp(c, c * np.array([0.80, 0.84, 0.90]), 0.45 * spot(u, v, 0, 0.66, 0.42, 0.30, 0.6))
    shadow = tone[..., None] ** np.array([0.92, 1.05, 1.18])   # cool light, warm shadow
    c = c * shadow
    # Mouth
    red = np.array([0.46, 0.19, 0.15]) * (1 - 0.3 * green)
    if old_mouth:
        o = spot(u, v, 0.01, 0.52, 0.125, 0.155, 0.25)
        c = lerp(c, fill(H, W, (0.12, 0.05, 0.04)), 0.62 * o)
        c = lerp(c, fill(H, W, (0.50, 0.42, 0.30)), 0.38 * spot(u, v, 0.01, 0.415, 0.085, 0.022, 0.4))
    if beard is None or lips:
        up = np.exp(-((v - curve + 0.022) / 0.026) ** 2) * inside
        lo = np.exp(-((v - curve - 0.034) / 0.030) ** 2) * (1 - smooth(np.abs(u) / half, 0.62, 0.95))
        k = 1.0 if new_smile else 0.72
        c = lerp(c, (red * (1.35 if new_smile else 1.0))[None, None] * np.clip(tone, 0.25, 1.1)[..., None] * 1.25, np.clip(up + lo, 0, 1) * k)
        gap = np.exp(-((v - curve) / (0.010 + 0.020 * lips)) ** 2) * inside
        c = lerp(c, fill(H, W, (0.07, 0.025, 0.02)), np.clip(gap * 1.1, 0, 1))
        if lips:
            c = lerp(c, fill(H, W, (0.62, 0.56, 0.42)), 0.55 * spot(u, v, 0, my - 0.012, 0.085, 0.010, 0.4))
    # Nostrils
    for q in (-1, 1):
        c = mul(c, 1 - 0.70 * spot(u, v, q * 0.048, 0.288, 0.026, 0.015, 0.6))
    # Eyes
    for q in (-1, 1):
        eu, ev = u - q * ex, v - ey
        op = 0.050 + 0.022 * wide - 0.016 * tired
        upper = -op * np.clip(1 - (eu / 0.108) ** 2, 0, 1) ** 0.75
        lower = 0.62 * (op - 0.008 * smile) * np.clip(1 - (eu / 0.108) ** 2, 0, 1) ** 0.9
        ball = smooth(ev - upper, -0.004, 0.006) * (1 - smooth(ev - lower, -0.006, 0.004)) * (np.abs(eu) < 0.108)
        if bare_eyes:   # the canvas shows where the eyes should be
            c = lerp(c, mul(fill(H, W, (0.60, 0.52, 0.38)), 0.85 + 0.25 * noise(r, H, W, 3)), spot(u, v, q * ex, ey, 0.125, 0.070, 0.18))
            ring = np.abs(np.hypot(eu / 0.050, ev / 0.044) - 1)
            c = lerp(c, fill(H, W, (0.25, 0.19, 0.13)), 0.55 * (1 - smooth(ring, 0.08, 0.24)))
            c = lerp(c, fill(H, W, (0.25, 0.19, 0.13)), 0.55 * np.exp(-((ev - upper) / 0.008) ** 2) * (np.abs(eu) < 0.11))
            continue
        white = fill(H, W, (0.70, 0.65, 0.54)) * np.clip(0.78 - 0.55 * eu / 0.10 * 0.6 - 0.35 * np.exp(-((ev - upper) / 0.018) ** 2), 0.2, 1)[..., None]
        iu, iv = eu * side - look[0] * 0.045 * 1.0, ev - look[1] * 0.02 + 0.004
        rr = np.hypot(iu, iv)
        ir = fill(H, W, iris) * (0.65 + 0.9 * smooth(rr, 0.012, 0.045))[..., None]
        white = lerp(white, ir, 1 - smooth(rr, 0.040, 0.048))
        white = lerp(white, fill(H, W, (0.015, 0.012, 0.01)), 1 - smooth(rr, 0.017, 0.024))
        white = lerp(white, fill(H, W, (0.95, 0.92, 0.80)), 1 - smooth(np.hypot(iu + 0.016, iv + 0.017), 0.006, 0.012))
        c = lerp(c, white, ball)
        lid = np.exp(-((ev - upper) / 0.0095) ** 2) * (np.abs(eu) < 0.116)
        c = lerp(c, fill(H, W, (0.055, 0.035, 0.028)), np.clip(lid * 0.95, 0, 1))
        c = mul(c, 1 - 0.40 * np.exp(-((ev - lower - 0.004) / 0.008) ** 2) * (np.abs(eu) < 0.10))
        c = mul(c, 1 - 0.38 * np.exp(-((ev - upper + 0.034) / 0.009) ** 2) * (np.abs(eu) < 0.12))   # the fold over it
        bw = noise(r, H, W, 3, (0.8, 3.0))
        by = ev + 0.150 + 0.055 * ((eu * q) / 0.17) ** 2 - 0.030 * (eu * q) / 0.17
        brow = np.exp(-(by / 0.022) ** 2) * (1 - smooth(np.abs(eu * q - 0.01) / 0.165, 0.75, 1.05))
        c = lerp(c, mul(fill(H, W, hair * 0.72), 0.7 + 0.6 * bw), np.clip(brow * (0.65 + 0.5 * bw), 0, 0.92))
        if tears:
            k = seg(u, v, (q * (ex + 0.085), ey + 0.030), (q * (ex + 0.10), 0.22), 0.013, 0.6)
            c = lerp(c, fill(H, W, (0.16, 0.10, 0.07)), 0.62 * k)
            c = lerp(c, fill(H, W, (0.16, 0.10, 0.07)), 0.45 * seg(u, v, (q * (ex + 0.05), ey + 0.04), (q * (ex + 0.05), 0.11), 0.009, 0.6))
    # Ears
    if not long:
        for q in (-1, 1):
            e = spot(u, v, q * 0.625, 0.02, 0.060, 0.155, 0.12)
            ec = mul(fill(H, W, skin * np.array([0.98, 0.82, 0.74])), np.clip(0.60 - 0.45 * u, 0.14, 0.95) * (0.70 + 0.35 * smooth(np.hypot((u - q * 0.62) / 0.035, (v - 0.02) / 0.10), 0.5, 1.2)))
            img = lerp(img, ec, e)
    img = lerp(img, c, face)

    st = strands(r, H, W)
    if beard is not None:
        b = np.asarray(beard)
        edge = 0.30 + 0.24 * (1 - smooth(np.abs(u) / 0.52, 0.0, 1.0)) + 0.035 * noise(r, H, W, 7)
        m = (1 - smooth(np.hypot(u / (0.60 - 0.16 * smooth(v, 0.8, 1.9)), (v - 0.86) / 0.98), 0.90, 1.03)) * smooth(v - edge, -0.02, 0.06)
        mst = np.exp(-((v - 0.405 - 0.32 * np.abs(u) ** 1.4) / 0.052) ** 2) * (1 - smooth(np.abs(u) / 0.34, 0.8, 1.05)) * (np.abs(u) > 0.012)
        m = np.maximum(m, np.clip(mst * 1.3, 0, 1))
        hole = spot(u, v + 0.075 * smile * (np.abs(u) / 0.135) ** 2 - 0.02 * smile, 0, my + 0.005, 0.135 + 0.035 * smile, 0.020 + 0.018 * lips, 0.35)
        bc = mul(fill(H, W, b), (0.30 + 0.80 * st) * np.clip(1.02 - 0.55 * u - 0.10 * (v - 0.8), 0.35, 1.45))
        bc = mul(bc, 1 - 0.35 * np.exp(-((v - 0.565) / 0.045) ** 2) * (np.abs(u) < 0.2))
        img = lerp(img, bc, m * (1 - hole))
        if not lips:
            img = lerp(img, fill(H, W, (0.26, 0.11, 0.09)), hole * 0.85)
    # Hair over the crown
    line = -0.60 + 0.42 * (np.abs(u) / 0.60) ** 2.2 + 0.035 * np.sin(u * 8 + 1) + 0.03 * noise(r, H, W, 6)
    if not long:
        line = np.where(u < 0.12, -0.50 + 0.55 * np.abs(u - 0.12) ** 1.7 - 0.03, -0.50 + 0.95 * np.abs(u - 0.12) ** 1.9 - 0.03) + 0.025 * noise(r, H, W, 5)
    cap = (1 - smooth(np.hypot(u / 0.700, (v + 0.10) / 1.03), 0.94, 1.01)) * (1 - smooth(v - line, -0.015, 0.03))
    hl = 0.34 + 0.80 * st + 0.55 * np.exp(-((v + 0.80 + 0.35 * u ** 2) / 0.09) ** 2) * smooth(-u, -0.35, 0.3)
    img = lerp(img, mul(fill(H, W, hair), hl * np.clip(1.0 - 0.50 * u, 0.4, 1.5)), np.clip(cap, 0, 1))
    img = mul(img, 1 - 0.30 * np.exp(-((v - line - 0.035) / 0.035) ** 2) * face * (v < 0.0))
    if hand is not None:
        img = hands(img, r, cx + hand[0] * s, cy + hand[1] * s, s * hand[2], skin, worn=hand[3] if len(hand) > 3 else 0)
    return img


def strands(r, H, W):
    a = noise(r, H, W, 5, (6.0, 0.55))
    b = noise(r, H, W, 11, (5.0, 0.7))
    return np.clip(0.55 * a + 0.55 * b, 0, 1)


def hands(img, r, cx, cy, s, skin, worn=0.0):
    """One hand laid over a closed book, fingers toward the left."""
    H, W = img.shape[:2]
    y, x = grid(H, W)
    u, v = (x - cx) / s, (y - cy) / s
    book = (np.abs(u + 0.05) < 1.25) & (v > -0.10) & (v < 0.95)
    b = blur(book.astype(float), 1.5)
    img = lerp(img, mul(fill(H, W, (0.17, 0.055, 0.045)), np.clip(0.9 - 0.25 * u, 0.4, 1.3) * (0.8 + 0.4 * noise(r, H, W, 12))), b)
    page = (np.abs(u + 0.05) < 1.22) & (v > 0.74) & (v < 0.90)
    img = lerp(img, mul(fill(H, W, (0.62, 0.54, 0.38)), 0.65 + 0.4 * noise(r, H, W, 4, (0.4, 6))), blur(page.astype(float), 1.0))
    z = 0.42 * np.sqrt(np.clip(1 - (((u - 0.35) / 0.62) ** 2 + ((v - 0.02) / 0.40) ** 2), 0, 1))
    m = spot(u, v, 0.35, 0.02, 0.62, 0.40, 0.06)
    for k in range(4):
        y0 = -0.27 + 0.175 * k
        a, bb = (0.10, y0 * 0.9), (-0.62 + 0.10 * abs(k - 1.3), y0 * 1.25 + 0.05)
        f = seg(u, v, a, bb, 0.092, 0.10)
        dist = np.sqrt(np.clip(1 - f, 0, 1))
        z = np.maximum(z, 0.26 * seg(u, v, a, bb, 0.10, 0.85) + 0.03 * bump(u, v, -0.22, y0 * 1.1, 0.06, 0.07, 1))
        m = np.maximum(m, f)
    th = seg(u, v, (0.30, 0.25), (-0.12, 0.52), 0.10, 0.12)
    z = np.maximum(z, 0.28 * seg(u, v, (0.30, 0.25), (-0.12, 0.52), 0.11, 0.85))
    m = np.maximum(m, th)
    z = blur(z, 1.0)
    gy, gx = np.gradient(z * s)
    nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    lam = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1.2)
    tone = 0.14 + 0.95 * lam
    img = mul(img, 1 - 0.55 * blur(m, 5) * (1 - m) * b)
    sleeve = seg(u, v, (0.85, 0.02), (2.3, 0.35), 0.46, 0.06)
    img = lerp(img, mul(fill(H, W, (0.045, 0.040, 0.042)), 0.7 + 0.8 * noise(r, H, W, 14, (1, 2))), sleeve)
    cuff = seg(u, v, (0.86, -0.36), (0.80, 0.42), 0.055, 0.2)
    c = fill(H, W, skin) * (tone[..., None] ** np.array([0.92, 1.05, 1.18]))
    if worn:
        c = lerp(c, c * 1.25 + 0.05, np.full((H, W), worn))
    img = lerp(img, c, m)
    return lerp(img, fill(H, W, (0.60, 0.56, 0.46)), cuff * 0.9)
