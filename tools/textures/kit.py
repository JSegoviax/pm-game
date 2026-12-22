"""The brushes behind paint.py: noise that wraps at the edges, height fields, relief light and wear.

Every surface is built the way a real one is: a height field first (boards, blocks, tiles), then
colour, then light from the top left baked in softly, then dirt that settles where it would. All
of it wraps, so a texture can repeat. Work is done at SS times the final size and shrunk.
"""
import numpy as np

SS = 4  # painted this many times larger than it ships, then shrunk


def rng(key):
    h = 2166136261
    for ch in key.encode():
        h = ((h ^ ch) * 16777619) & 0xFFFFFFFF
    return np.random.default_rng(h)


def col(*c):
    return np.array(c, dtype=np.float64)


def _gauss(n, s):
    """A gaussian of `s` pixels that wraps round n of them, ready to multiply in frequency."""
    if s <= 0:
        return np.ones(n)
    reach = int(4.0 * s + 0.5)
    k = np.exp(-0.5 * (np.arange(-reach, reach + 1) / s) ** 2)
    line = np.zeros(n)
    np.add.at(line, np.arange(-reach, reach + 1) % n, k / k.sum())
    return np.fft.fft(line).real


def blur(a, s):
    """Gaussian blur that wraps at the edges."""
    if np.isscalar(s):
        s = (s, s)
    if a.ndim == 3:
        return np.dstack([blur(a[..., i], s) for i in range(a.shape[2])])
    h, w = a.shape
    f = np.fft.rfft2(a) * _gauss(h, s[0])[:, None] * _gauss(w, s[1])[None, : w // 2 + 1]
    return np.fft.irfft2(f, s=(h, w))


def norm(a):
    lo, hi = np.percentile(a, 1), np.percentile(a, 99)
    return np.clip((a - lo) / max(hi - lo, 1e-9), 0, 1)


def noise(r, h, w, size, stretch=(1.0, 1.0)):
    """Smooth wrapped noise, 0 to 1, with features about `size` pixels across."""
    return norm(blur(r.standard_normal((h, w)), (size * stretch[0] / 2.4, size * stretch[1] / 2.4)))


def fbm(r, h, w, size, octaves=4, stretch=(1.0, 1.0), gain=0.55):
    out = np.zeros((h, w))
    amp = 1.0
    for _ in range(octaves):
        out += amp * (noise(r, h, w, max(size, 1.0), stretch) - 0.5)
        size /= 2.0
        amp *= gain
    return norm(out)


def grid(h, w):
    return np.mgrid[0:h, 0:w].astype(np.float64)


def cells(r, h, w, n, jitter=1.0):
    """Wrapped Worley cells: distance to nearest, to second nearest, and which cell."""
    pts = r.random((n, 2)) * [h, w]
    y, x = grid(h, w)
    d = np.full((n, h, w), 1e9)
    for i, (py, px) in enumerate(pts):
        dy = np.abs(y - py)
        dx = np.abs(x - px)
        d[i] = np.hypot(np.minimum(dy, h - dy), np.minimum(dx, w - dx))
    o = np.sort(d, axis=0)[:2]
    return o[0], o[1], np.argmin(d, axis=0)


def lerp(a, b, t):
    if isinstance(t, np.ndarray) and (np.ndim(a) == 3 or np.ndim(b) == 3 or np.ndim(a) == 1):
        t = t[..., None]
    return a + (b - a) * t


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def fill(h, w, c):
    return np.ones((h, w, 1)) * np.asarray(c)[None, None, :3]


def mul(img, f):
    return img * f[..., None]


def slope(height):
    """Slope in x and y of a wrapped height field (in pixels of height per pixel)."""
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    return gx, gy


def relief(img, height, strength=0.5, light=(-0.55, -0.83)):
    """Light from the top left over the height field: edges catch it, far edges lose it."""
    gx, gy = slope(height)
    lit = -(gx * light[0] + gy * light[1])
    # light[] points where the light comes from: a slope facing it brightens
    return mul(img, np.clip(1.0 - lit * strength * -1.0, 0.35, 1.7))


def hollow(height, size):
    """How sunk each spot is against what's round it: 0 on top, 1 in a deep joint."""
    return np.clip((blur(height, size) - height), 0, None)


def ao(img, height, size, strength):
    return mul(img, np.clip(1.0 - hollow(height, size) * strength, 0.15, 1.0))


def stains(r, h, w, count, lo, hi, soft=0.45):
    """Blotches with a ragged edge: 0 clean, 1 dirty."""
    y, x = grid(h, w)
    out = np.zeros((h, w))
    rag = fbm(r, h, w, hi * 0.8, 6, gain=0.7)
    for _ in range(count):
        cy, cx, rad = r.random() * h, r.random() * w, r.uniform(lo, hi)
        dy = np.abs(y - cy)
        dx = np.abs(x - cx)
        d = np.hypot(np.minimum(dy, h - dy), np.minimum(dx, w - dx)) / rad
        out = np.maximum(out, (1 - smooth(d + (rag - 0.5) * 1.9, 1 - soft, 1.0)) * r.uniform(0.4, 1.0))
    return out


def runs(r, h, w, count, longest, top=0, width=2.0):
    """Water run down from `top`: 0 clean, 1 wet dark."""
    out = np.zeros((h, w))
    for _ in range(count):
        x = r.random() * w
        n = int(r.uniform(0.25, 1.0) * longest)
        wd = width * r.uniform(0.6, 2.2)
        xs = np.arange(w)
        for i in range(n):
            y = top + i
            if y >= h:
                break
            x += r.normal(0, 0.18)
            d = np.abs(xs - x)
            d = np.minimum(d, w - d)
            f = (1 - i / n) ** 0.7
            out[y] = np.maximum(out[y], np.exp(-(d / wd) ** 2) * f)
    return blur(out, (3.0, 0.8))


def crack(r, h, w, steps, y0=None, x0=None, wander=0.5, down=1.0, branch=0.02, width=1.0):
    out = np.zeros((h, w))

    def walk(y, x, ang, n, wd):
        for i in range(n):
            ang += r.normal(0, wander * 0.13)
            ang += (np.pi / 2 - ang) * 0.02 * down
            y += np.sin(ang)
            x += np.cos(ang)
            iy, ix = int(y) % h, int(x) % w
            out[iy, ix] = 1
            if wd > 1:
                out[iy, (ix + 1) % w] = 1
            if r.random() < branch and n - i > 8:
                walk(y, x, ang + r.choice([-1, 1]) * r.uniform(0.4, 1.0), int((n - i) * 0.5), 1)

    walk(r.random() * h if y0 is None else y0, r.random() * w if x0 is None else x0, np.pi / 2 + (r.normal(0, 0.5) if down else r.uniform(-np.pi, np.pi)), steps, width)
    return np.clip(blur(out, 0.7) * 2.2, 0, 1)


def woodgrain(r, h, w, along_x=True, ring=26.0, wild=1.0):
    """Long grain, 0 to 1: bands pulled along the board, pores and the odd knot."""
    H, W = (h, w) if along_x else (w, h)
    y, x = grid(H, W)
    warp = (noise(r, H, W, 60, (0.5, 3.0)) - 0.5) * ring * 1.4 * wild
    warp += (noise(r, H, W, 18, (0.6, 5.0)) - 0.5) * ring * 0.35 * wild
    bands = 0.5 + 0.5 * np.sin((y + warp) * 2 * np.pi / ring)
    fibre = noise(r, H, W, 2.2, (0.7, 16.0))
    pore = smooth(noise(r, H, W, 2.0, (0.6, 7.0)), 0.66, 0.9)
    g = bands * 0.45 + fibre * 0.55 - pore * 0.35
    g = norm(g)
    return g if along_x else g.T


def bevel(d, size):
    """Height profile from distance to an edge: rises over `size` pixels, then flat."""
    return smooth(d, 0, size)


def box_sdf(y, x, y0, x0, y1, x1, rnd=0.0):
    """Distance inside a rectangle (positive inside)."""
    cy, cx = (y0 + y1) / 2, (x0 + x1) / 2
    qy = np.abs(y - cy) - (y1 - y0) / 2 + rnd
    qx = np.abs(x - cx) - (x1 - x0) / 2 + rnd
    out = np.hypot(np.maximum(qy, 0), np.maximum(qx, 0)) + np.minimum(np.maximum(qy, qx), 0) - rnd
    return -out


def shrink(a, f=SS):
    h, w = a.shape[:2]
    if a.ndim == 2:
        return a.reshape(h // f, f, w // f, f).mean((1, 3))
    return a.reshape(h // f, f, w // f, f, a.shape[2]).mean((1, 3))


def normal_map(height, strength):
    """Godot's way up: green points up the picture."""
    gx, gy = slope(height)
    n = np.dstack([-gx * strength, gy * strength, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5
