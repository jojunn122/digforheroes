"""Рисует картинки для эффектов в assets/fx: python3 tools/fx_textures.py
Листы *_sheet: 4x4 кадра по 256 точек (Flipbook Grid4x4 в ParticleEmitter). Нужны numpy и Pillow."""
import os
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fx")
RNG = np.random.default_rng(7)
SS = 2  # рисуем вдвое крупнее, потом уменьшаем


def lattice(p):
    return RNG.random((p, p, p)).astype(np.float32)


def noise(g, x, y, z):
    """Плавный шум 0..1, повторяется через len(g) по каждой оси."""
    p = len(g)
    x, y, z = np.broadcast_arrays(x, y, z)
    i = [np.floor(v).astype(int) for v in (x, y, z)]
    f = [v - w for v, w in zip((x, y, z), i)]
    f = [v * v * (3 - 2 * v) for v in f]
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[0] if a else 1 - f[0]) * (f[1] if b else 1 - f[1]) * (f[2] if c else 1 - f[2])
                r = r + w * g[(i[0] + a) % p, (i[1] + b) % p, (i[2] + c) % p]
    return r


G = [lattice(8), lattice(16), lattice(32)]


def fbm(x, y, z):
    return (noise(G[0], x, y, z) * 0.55 + noise(G[1], x * 2, y * 2, z * 2) * 0.3 + noise(G[2], x * 4, y * 4, z * 4) * 0.15)


def ss(a, b, v):
    k = np.clip((v - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


FIRE = [(0, "7A0C2E"), (0.22, "C2183F"), (0.45, "FF5A32"), (0.66, "FFA02E"), (0.84, "FFD95C"), (1, "FFF8D8")]


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def ramp(v, stops=FIRE):
    xs = [s[0] for s in stops]
    cs = np.array([rgb(s[1]) for s in stops])
    return np.stack([np.interp(v, xs, cs[:, i]) for i in range(3)], -1)


def grid(n):
    a = (np.arange(n) + 0.5) / n * 2 - 1
    return np.meshgrid(a, a)


def image(col, a, size):
    # уменьшаем с учётом прозрачности, чтобы по краям не было тёмной каймы
    k = col.shape[0] // size
    a = a[..., None]
    pre = (col * a).reshape(size, k, size, k, 3).mean((1, 3))
    al = a.reshape(size, k, size, k, 1).mean((1, 3))
    raw = col.reshape(size, k, size, k, 3).mean((1, 3))
    c = np.where(al > 1e-3, pre / np.maximum(al, 1e-3), raw)
    return Image.fromarray((np.clip(np.concatenate([c, al], -1), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def frame(job):
    fn, i = job
    x, y = grid(256 * SS)
    # край кадра всегда пустой: соседний кадр не просвечивает
    edge = ss(1, 0.9, np.maximum(abs(x), abs(y)))
    col, a = globals()[fn](x, y, i)
    return image(col, a * edge, 256)


def sheet(pool, name, fn):
    out = Image.new("RGBA", (1024, 1024))
    for i, im in enumerate(pool.imap(frame, [(fn, i) for i in range(16)])):
        out.paste(im, (i % 4 * 256, i // 4 * 256))
    out.save(os.path.join(OUT, name + ".png"), optimize=True)


def flame(x, y, i):
    """Язык пламени, повторяется по кругу: шум за 16 кадров проходит ровно период."""
    t = i / 16
    up = (0.86 - y) / 1.72  # 0 внизу, 1 вверху
    u = np.clip(up, 0, 1)
    warp = fbm(x * 1.1 + 3, y * 1.1 + t * 8, 2.0) - 0.5
    fine = fbm(x * 2.1 + 9, y * 1.5 + t * 8, 5.0)
    xx = x + warp * 1.25 * u ** 1.1
    # капля: широкая внизу, острая вверху
    w = 0.6 * np.sqrt(np.clip(u / 0.2, 0, 1)) * (1 - u) ** 0.72 + 1e-3
    body = 1 - abs(xx) / w
    v = body - (fine - 0.36) * (0.5 + 2.3 * u)
    v = np.where((up <= 0) | (up >= 1), -1, v)
    a = ss(0.0, 0.16, v) * ss(0, 0.1, up) * ss(1, 0.9, up)
    heat = np.clip(v * 0.95 + 0.22 - 0.42 * u, 0, 1)
    # ступеньки цвета, как в мультике, но с мягкой границей
    q = heat * 5
    heat = (np.floor(q) + ss(0.3, 0.7, q % 1)) / 5
    return ramp(heat), a


def puffs(seed, n):
    """Набор клубов: угол, как далеко улетит, размер, задержка, свой шум."""
    r = np.random.default_rng(seed)
    out = []
    for k in range(n):
        far = np.sqrt((k + 0.5) / n)
        out.append((k * 2.39996 + r.uniform(-0.3, 0.3), far, r.uniform(0.24, 0.36) * (1.15 - 0.35 * far), r.uniform(0, 0.12), r.uniform(0, 8)))
    return out[::-1]  # дальние рисуем первыми, центр сверху


def cloud(x, y, i, seed, n, paint, spread, rise):
    """Клубы друг на друге, у каждого свой объём и тень. paint(d, lit, t) -> цвет."""
    t = i / 15
    col, al = np.zeros(x.shape + (3,)), np.zeros(x.shape)
    warp = fbm(x * 2.4 + seed, y * 2.4 + t * 1.5, t + 1) - 0.5
    for ang, far, size, late, ph in puffs(seed, n):
        k = np.clip((t - late * 0.5) / (1 - late * 0.5), 0, 1)
        go = 1 - (1 - k) ** 3.2
        cx, cy = np.cos(ang) * far * spread * go, np.sin(ang) * far * spread * go - rise * k * k
        # растёт быстро, потом съёживается: дальние исчезают раньше
        die = ss(0.5 + 0.2 * (1 - far), 1.03, t + late * 0.4)
        R = size * (0.42 + 0.75 * go) * (1 - die) + 1e-3
        dx, dy = (x - cx) / R, (y - cy) / R
        d = 1 - np.hypot(dx, dy) + warp * 0.75
        a = ss(0.0, 0.1, d) * (R > 0.012)
        z = np.sqrt(np.clip(d * (2 - np.clip(d, 0, 1)), 0, 1))
        lit = np.clip(0.42 * z - 0.5 * dy - 0.25 * dx + 0.3 + warp * 0.5, 0, 1)
        col = col * (1 - a[..., None]) + paint(d, lit, t + (far - 0.5) * 0.22) * a[..., None]
        al = al + a * (1 - al)
    return col, al


def steps(v, n):
    q = np.clip(v, 0, 1) * n
    return (np.floor(q) + ss(0.3, 0.7, q % 1)) / n


def burst(x, y, i):
    """Взрыв за 16 кадров: вспышка, огненные клубы, тёмный дым с жаром внутри."""
    def paint(d, lit, t):
        heat = steps(1.12 - t * 1.75 + (1 - lit) * 0.3 * ss(0.1, 0.4, t) - (0.35 - np.clip(d, 0, 0.35)) * 0.9, 5)
        dark = np.array(rgb("2C1A22")) * (1 - lit[..., None]) + np.array(rgb("8A6260")) * lit[..., None]
        k = ss(0.02, 0.2, heat)[..., None]
        return ramp(heat) * k + dark * (1 - k)
    return cloud(x, y, i, 11, 17, paint, 0.58, 0.1)


def smoke(x, y, i):
    """Клуб дыма: почти белый, цвет даёт Color у частиц."""
    def paint(d, lit, t):
        return np.repeat((0.5 + 0.5 * steps(lit, 4))[..., None], 3, -1)
    col, a = cloud(x, y, i, 23, 11, paint, 0.42, 0.22)
    return col, a * 0.92


def ring():
    """Огненная ударная волна, вид сверху."""
    x, y = grid(512 * SS)
    r, c, s = np.hypot(x, y), x / np.hypot(x, y), y / np.hypot(x, y)
    n = fbm(c * 6 + 8, s * 6 + 8, r * 1.2)
    streak = fbm(c * 7 + 20, s * 7 + 20, r * 0.6 + 3)
    edge = 0.88 + (n - 0.5) * 0.07
    out = ss(edge + 0.02, edge - 0.03, r)
    tail = np.clip(1 - (edge - r) / (0.12 + 0.75 * np.clip(streak - 0.3, 0, 1)), 0, 1)
    v = out * tail
    image(ramp(np.clip(v ** 1.5 * 1.1, 0, 1)), ss(0.03, 0.55, v) * ss(1, 0.96, r), 512).save(os.path.join(OUT, "shock_ring.png"), optimize=True)


def cracks():
    """Раскалённые трещины и гарь, вид сверху."""
    RNG = np.random.default_rng(4)
    n = 1024
    wide = Image.new("L", (n * 2, n * 2))
    thin = Image.new("L", (n * 2, n * 2))
    dw, dt = ImageDraw.Draw(wide), ImageDraw.Draw(thin)

    def line(px, py, way, left, w, depth):
        while left > 0:
            step = RNG.uniform(60, 130)
            ang = way + RNG.uniform(-0.6, 0.6)
            qx, qy = px + np.cos(ang) * step, py + np.sin(ang) * step
            w2 = max(1.5, w * 0.84)
            for d, k in ((dw, 1.0), (dt, 0.42)):
                a, b = w * k / 2, w2 * k / 2
                nx, ny = -np.sin(ang), np.cos(ang)
                d.polygon([(px + nx * a, py + ny * a), (qx + nx * b, qy + ny * b), (qx - nx * b, qy - ny * b), (px - nx * a, py - ny * a)], fill=255)
                d.ellipse([qx - b, qy - b, qx + b, qy + b], fill=255)
            if depth < 1 and RNG.random() < 0.3:
                line(qx, qy, ang + RNG.choice([-1, 1]) * RNG.uniform(0.5, 1), left * 0.55, w2 * 0.7, depth + 1)
            px, py, w, left = qx, qy, w2, left - step

    for i in range(9):
        a = i / 9 * 2 * np.pi + RNG.uniform(-0.2, 0.2)
        line(n, n, a, RNG.uniform(620, 940), 78, 0)
    arr = lambda im: np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
    W, T = arr(wide), arr(thin)
    glow = arr(wide.filter(ImageFilter.GaussianBlur(26)))
    x, y = grid(n)
    r = np.hypot(x, y)
    soot = ss(0.95, 0.15, r + (fbm(x * 3 + 5, y * 3 + 5, 1.0) - 0.5) * 0.7) * 0.82
    cool = 1 - 0.55 * ss(0.15, 0.9, r)
    heat = np.clip((W * 0.62 + T * 0.4) * cool, 0, 1)
    col = np.ones((n, n, 3)) * np.array(rgb("1A1012"))
    g = np.clip(glow * 1.5, 0, 1)[..., None] * 0.75
    col = col * (1 - g) + np.array(rgb("E8401F")) * g
    col = col * (1 - W[..., None]) + ramp(heat) * W[..., None]
    a = np.maximum(np.maximum(soot, W), glow * 0.9) * ss(1, 0.93, r)
    image(col, a, n).save(os.path.join(OUT, "lava_cracks.png"), optimize=True)


def flare():
    """Острая вспышка в момент удара."""
    RNG = np.random.default_rng(5)
    x, y = grid(512 * SS)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    v = np.exp(-(r / 0.17) ** 2) * 1.3
    for k in range(18):
        ang = k / 18 * 2 * np.pi + RNG.uniform(-0.13, 0.13)
        L = RNG.uniform(0.45, 0.95) if k % 3 else 0.97
        d = np.abs((a - ang + np.pi) % (2 * np.pi) - np.pi)
        w = 0.05 * np.clip(1 - r / L, 0, 1)
        v = np.maximum(v, np.clip(1 - np.sin(np.minimum(d, 1.5)) * r / (w + 1e-4), 0, 1) * np.clip(1 - r / L, 0, 1) ** 0.5)
    v += np.exp(-r / 0.2) * 0.35
    v = np.clip(v, 0, 1) * ss(1, 0.85, r)
    image(ramp(np.clip(0.4 + v * 0.75, 0, 1)), ss(0.02, 0.6, v), 512).save(os.path.join(OUT, "hit_flare.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    # процессов не больше, чем ядер; случайные числа у каждого потомка одинаковые, рисунок не меняется
    with Pool(min(4, os.cpu_count() or 1)) as pool:
        flat = [pool.apply_async(f) for f in (ring, cracks, flare)]
        for kind in ("flame", "burst", "smoke"):
            sheet(pool, kind + "_sheet", kind)
        for f in flat:
            f.get()
