"""Рисует картинки для эффектов в assets/fx: python3 tools/fx_textures.py
Листы *_sheet: 4x4 кадра по 256 точек (Flipbook Grid4x4 в ParticleEmitter). Нужны numpy и Pillow."""
import os
import sys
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


# ---------- картинки для остальных героев. Белые красит код (Color у частиц, ImageColor3 у земли) ----------

ICE = [(0, "123A7A"), (0.3, "2F8FE0"), (0.6, "8FE0FF"), (0.85, "DDF8FF"), (1, "FFFFFF")]
SEA = [(0, "0E3E8C"), (0.3, "1B78D8"), (0.6, "45BFFF"), (0.82, "B4ECFF"), (1, "FFFFFF")]


def save(name, col, a, size):
    image(col, np.clip(a, 0, 1), size).save(os.path.join(OUT, name + ".png"), optimize=True)


def gray(v):
    return np.repeat(np.clip(v, 0, 1)[..., None], 3, -1)


def over(col, al, c, a):
    """Положить слой c с прозрачностью a поверх."""
    k = a[..., None]
    out = al + a - al * a
    return (col * al[..., None] * (1 - k) + c * k) / np.maximum(out, 1e-4)[..., None], out


def soft(im, r):
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)) if r else im, np.float32) / 255


def slash():
    """След клинка: острый внешний край, рваный хвост внутрь."""
    x, y = grid(1024 * SS)
    dx, dy = x, y - 0.62
    r, th = np.hypot(dx, dy), np.arctan2(dx, -dy)
    u = np.clip((th + 1.12) / 2.24, 0, 1)
    full = 0.62 * (u ** 0.95 * (1 - u) ** 0.42) / 0.482
    s = (1.12 - r) / np.maximum(full, 1e-3)
    run = fbm(r * 15 + 3, th * 1.1 + 4, 1.5)
    s = s + (run - 0.45) * 0.9 * np.clip(s, 0, 1)
    body = ss(-0.012, 0.012, 1.12 - r) * np.clip(1 - s, 0, 1) * (full > 0.004)
    lines = 0.5 + 0.5 * ss(0.38, 0.6, fbm(r * 26 + 9, th * 0.9 + 2, 6.0))
    core = ss(0.22, 0.03, s)
    v = np.maximum(body ** 1.15 * lines, core * ss(0, 0.012, 1.12 - r))
    v *= ss(0, 0.05, u) * ss(1, 0.985, u)
    save("slash", gray(0.62 + 0.38 * steps(v, 4) + core * 0.3), ss(0.02, 0.5, v), 1024)


def glow():
    """Мягкое свечение: ядро и ореол."""
    x, y = grid(256 * SS)
    r = np.hypot(x, y)
    save("soft_glow", gray(np.ones_like(r)), (np.exp(-(r / 0.16) ** 2) * 0.7 + np.exp(-r / 0.24) * 0.6) * ss(1, 0.55, r), 256)


def wave():
    """Белая ударная волна с рваным хвостом, вид сверху."""
    x, y = grid(1024 * SS)
    r = np.hypot(x, y) + 1e-5
    c, s = x / r, y / r
    edge = 0.93 + (fbm(c * 5 + 8, s * 5 + 8, r) - 0.5) * 0.06
    spike = fbm(c * 13 + 20, s * 13 + 20, r * 0.5 + 3)
    out = ss(edge + 0.008, edge - 0.012, r)
    tail = np.clip(1 - (edge - r) / (0.05 + 0.85 * np.clip(spike - 0.36, 0, 1) ** 1.1), 0, 1)
    v = out * tail
    save("shock_white", gray(0.66 + 0.34 * steps(v, 4)), ss(0.02, 0.5, v) * ss(1, 0.97, r), 1024)


def star():
    """Белая вспышка удара: большая четырёхлучевая звезда и тонкие искры."""
    rng = np.random.default_rng(15)
    x, y = grid(512 * SS)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    v = np.clip(1.25 - (np.sqrt(abs(x) / 0.95) + np.sqrt(abs(y) / 0.95)) * 1.25, 0, 1) ** 0.55
    p, q = (x + y) * 0.7071, (x - y) * 0.7071
    v = np.maximum(v, np.clip(1.2 - (np.sqrt(abs(p) / 0.58) + np.sqrt(abs(q) / 0.58)) * 1.2, 0, 1) ** 0.6)
    for k in range(22):
        ang, L, back = rng.uniform(-np.pi, np.pi), rng.uniform(0.5, 0.95), rng.uniform(0.2, 0.4)
        d = abs((a - ang + np.pi) % (2 * np.pi) - np.pi)
        along = np.clip((r - back) / (L - back), 0, 1)
        v = np.maximum(v, np.clip(1 - np.sin(np.minimum(d, 1.5)) * r / (0.013 * np.sin(along * np.pi) + 1e-4), 0, 1) * 0.9 * ((r > back) & (r < L)))
    v = np.clip(v + np.exp(-(r / 0.2) ** 2) + np.exp(-r / 0.17) * 0.3, 0, 1) * ss(1, 0.9, r)
    save("star_white", gray(0.7 + 0.3 * v), ss(0.02, 0.6, v), 512)


def vortex():
    """Воронка сверху: рукава закручены к пустой середине."""
    x, y = grid(1024 * SS)
    r = np.hypot(x, y) + 1e-4
    a = np.arctan2(y, x) + 2.3 * np.log(r + 0.05)
    c, s = np.cos(a), np.sin(a)
    n = fbm(c * 2.6 + 9, s * 2.6 + 9, r * 1.4)
    fine = fbm(c * 9 + 20, s * 9 + 20, r * 1.1 + 4)
    arm = 0.5 + 0.5 * np.cos(3 * a + (n - 0.5) * 5)
    v = arm * 0.75 + (fine - 0.42) * 1.5
    v = v * ss(0.1, 0.3, r) * ss(1, 0.6, r + (n - 0.5) * 0.35)
    save("vortex", gray(0.45 + 0.55 * steps(v * 1.15, 4)), ss(0.12, 0.5, v) * ss(1, 0.94, r), 1024)


def zigzag(rng, p, q, rough, deep=6):
    pts = [np.array(p, float), np.array(q, float)]
    for _ in range(deep):
        out = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            d = b - a
            out += [(a + b) / 2 + np.array([-d[1], d[0]]) * rng.uniform(-rough, rough), b]
        pts = out
    return pts


def bolt(x, y, i):
    """Четыре разные молнии, каждая за 4 кадра: тонкая, полная, полная с ветками, рваный остаток."""
    n, st = x.shape[0], i % 4
    rng = np.random.default_rng(40 + i // 4)
    wide, thin = Image.new("L", (n, n)), Image.new("L", (n, n))
    dw, dt = ImageDraw.Draw(wide), ImageDraw.Draw(thin)
    main = zigzag(rng, (n * (0.5 + rng.uniform(-0.1, 0.1)), n * 0.05), (n * 0.5, n * 0.93), 0.17)
    forks = []
    for _ in range(6):
        k = int(rng.uniform(0.12, 0.75) * len(main))
        side, L = rng.choice([-1, 1]), rng.uniform(0.14, 0.32) * n
        forks.append(zigzag(rng, main[k], main[k] + np.array([side * L * 0.8, L]), 0.2, 5))
    size = [0.45, 1.0, 1.25, 0.5][st]
    gaps = np.random.default_rng(90 + i)

    def draw(pts, w):
        m = len(pts) - 1
        for k in range(m):
            if st == 3 and gaps.random() < 0.45:
                continue
            t = w * size * (1 - 0.6 * k / m)
            for d, f in ((dw, 1.0), (dt, 0.45)):
                b = t * f
                d.line([tuple(pts[k]), tuple(pts[k + 1])], fill=255, width=max(1, int(b)))
                d.ellipse([pts[k][0] - b / 2, pts[k][1] - b / 2, pts[k][0] + b / 2, pts[k][1] + b / 2], fill=255)
    draw(main, n * 0.042)
    for f in forks[: [2, 4, 6, 4][st]]:
        draw(f, n * 0.02)
    W, T, halo = soft(wide, 1.5), soft(thin, 1), soft(wide, n * 0.03)
    return gray(0.62 + 0.2 * W + 0.3 * T), np.clip(np.maximum(W, halo * 1.3), 0, 1)


def splash(x, y, i):
    """Водяная корона сбоку: струи вверх и наружу, капли отрываются, вода падает и растекается."""
    n = x.shape[0]
    rng = np.random.default_rng(64)
    t = (i + 0.8) / 16
    rise = 1 - (1 - np.clip(t / 0.36, 0, 1)) ** 2.4
    drop = np.clip((t - 0.42) / 0.5, 0, 1)
    thin = 1 - 0.95 * ss(0.4, 0.95, t)
    masks = [Image.new("L", (n, n)) for _ in range(3)]  # тёмный край, тело, блик
    d0, d1, d2 = [ImageDraw.Draw(m) for m in masks]
    base, wide = 0.7, 0.16 + 0.36 * rise + 0.12 * drop

    def blob(px, py, R, shine=True):
        if R < 0.004:
            return
        for d, f, off in ((d0, 1.0, 0), (d1, 0.76, 0.05), (d2, 0.36, 0.34)):
            if f < 0.5 and not shine:
                continue
            q, cx, cy = R * f, px - R * off, py - R * off
            d.ellipse([(cx - q + 1) / 2 * n, (cy - q + 1) / 2 * n, (cx + q + 1) / 2 * n, (cy + q + 1) / 2 * n], fill=255)

    jets = []
    for k in range(11):
        back = k % 2 == 0
        side = (k - 5) / 5 + rng.uniform(-0.06, 0.06)
        jets.append((back, side, rng.uniform(0.85, 1.15) * (1.2 if back else 0.72) * (1 - 0.3 * abs(side)), rng.uniform(0.09, 0.125), rng.uniform(0.2, 0.42), rng.uniform(0, 6.28)))
    # край воды на земле
    rim = 0.075 * rise * thin + 0.012 * (1 - ss(0.8, 1, t))
    for a in np.linspace(0, 2 * np.pi, 160):
        blob(np.cos(a) * wide, base + np.sin(a) * wide * 0.2, rim * (1 + 0.35 * np.sin(a * 7 + 1)), np.sin(a) > -0.2)
    for back, side, tall, w, lean, ph in sorted(jets, key=lambda q: not q[0]):
        h = tall * rise * (1 - drop ** 1.6)
        foot = base + (-0.1 if back else 0.14) * wide
        for u in np.linspace(0, 1, 60):
            px = side * wide * 0.96 + side * lean * rise * u ** 1.7 + 0.014 * np.sin(u * 9 + ph)
            py = foot - h * (u - 0.13 * u * u * abs(side))
            R = w * ((1 - u) ** 0.75 * 0.95 + 0.2 + 0.24 * np.exp(-((u - 0.96) / 0.06) ** 2)) * thin * (0.5 + 0.5 * rise)
            if t > 0.45 and np.sin(u * 17 + ph) < ss(0.45, 0.85, t) * 2 - 1:
                continue  # струя рвётся
            blob(px, py, R)
        # капли с кончика
        for m in range(4):
            q = t - 0.16 - m * 0.05
            if q <= 0:
                continue
            vx, vy = side * (0.75 + 0.3 * m) + rng.uniform(-0.2, 0.2), rng.uniform(0.8, 1.6)
            px, py = side * wide + side * lean * 0.6 + vx * q, foot - tall * 0.8 * min(1, rise + 0.1) - vy * q + 2.6 * q * q
            if py < base + 0.1:
                blob(px, py, rng.uniform(0.035, 0.065) * (1 - 0.55 * t))
        rng.uniform(size=2)
    D, B, S = soft(masks[0], 0.8), soft(masks[1], 0.8), soft(masks[2], 0.8)
    up = np.clip((base - y) / 1.2, 0, 1)
    col = ramp(np.full_like(x, 0.22), SEA) * (1 - B[..., None]) + ramp(0.5 + 0.22 * up, SEA) * B[..., None]
    col = col * (1 - S[..., None]) + np.ones_like(col) * S[..., None]
    return col, D * (1 - ss(0.9, 1.02, t) * 0.5)


def crystals(x, y, i):
    """Ледяные кристаллы: вырастают, блестят, лопаются осколками."""
    n = x.shape[0]
    rng = np.random.default_rng(71)
    im = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(im)
    P = lambda *q: [((a + 1) / 2 * n, (b + 1) / 2 * n) for a, b in q]
    H = lambda h, a=255: tuple(int(h[j:j + 2], 16) for j in (0, 2, 4)) + (int(a),)
    spikes = [(k, (k - 4) / 4 * 1.0 + rng.uniform(-0.08, 0.08), rng.uniform(0.75, 1.0) * (1.42 - 0.6 * abs(k - 4) / 4), rng.uniform(0.1, 0.15)) for k in range(9)]
    if i < 10:
        for k, ang, L, w in sorted(spikes, key=lambda q: q[2]):
            g = np.clip((i + 1 - abs(k - 4) * 0.45) / 3.2, 0, 1)
            if g <= 0:
                continue
            L = L * (1 - (1 - g) ** 2) * (1.05 if i == 4 else 1)
            ux, uy = np.sin(ang), -np.cos(ang)
            nx, ny = -uy, ux
            bx, by = ang * 0.2, 0.76
            at = lambda f, side: (bx + ux * L * f + nx * w * side, by + uy * L * f + ny * w * side)
            tip = at(1, 0.1)
            d.polygon(P(at(0, -0.7), at(0.72, -1), tip, at(0.62, 0.1), at(0, 0.1)), fill=H("D6F6FF"))
            d.polygon(P(at(0, 0.1), at(0.62, 0.1), tip, at(0.78, 1), at(0, 0.7)), fill=H("3E9BE8"))
            d.polygon(P(at(0, -0.7), at(0.3, -0.85), at(0.16, 0.1), at(0, 0.1)), fill=H("8AD6FA"))
            d.polygon(P(at(0, 0.1), at(0.16, 0.1), at(0.34, 0.8), at(0, 0.7)), fill=H("1F63B8"))
            d.line(P(at(0, 0.1), at(0.62, 0.1), tip), fill=H("FFFFFF"), width=max(1, n // 110))
            # блик бежит снизу вверх
            f = (i - 3) / 6
            if 0 < f < 0.7:
                d.polygon(P(at(f, -0.9), at(f + 0.12, -0.95), at(f + 0.04, 0.1), at(f - 0.08, 0.1)), fill=H("FFFFFF"))
    else:
        q = (i - 9) / 6.5
        for k in range(46):
            c, ang, L, w = spikes[k % 9]
            f = rng.uniform(0.1, 1)
            px, py = ang * 0.2 + np.sin(ang) * L * f, 0.76 - np.cos(ang) * L * f
            go = 1 - (1 - q) ** 2
            px += (np.sin(ang) * 0.35 + px * 0.55 + rng.uniform(-0.15, 0.15)) * go
            py += rng.uniform(-0.45, 0.1) * go + 0.55 * q * q
            R, turn = rng.uniform(0.08, 0.2) * (1 - 0.8 * q), rng.uniform(0, 6.28) + rng.uniform(-4, 4) * q
            v = [(px + R * m * np.cos(turn + b), py + R * m * np.sin(turn + b)) for b, m in ((0, 1.7), (2.0, 0.7), (3.3, 1.0), (4.6, 0.6))]
            shade = [("D6F6FF", "5FB8F2"), ("8AD6FA", "2F80D0"), ("FFFFFF", "8AD6FA")][k % 3]
            d.polygon(P(v[0], v[1], v[2]), fill=H(shade[0]))
            d.polygon(P(v[0], v[2], v[3]), fill=H(shade[1]))
    arr = np.asarray(im, np.float32) / 255
    al = arr[..., 3]
    halo = soft(im.getchannel("A"), n * 0.018) * (0.55 if i < 10 else 0.3)
    return over(np.ones_like(arr[..., :3]) * np.array(rgb("6FD0FF")), halo, arr[..., :3], al)


def frost():
    """Морозный узор, как на окне: перья льда из середины."""
    rng = np.random.default_rng(81)
    n = 1024 * SS
    im, fine = Image.new("L", (n, n)), Image.new("L", (n, n))
    dm, df = ImageDraw.Draw(im), ImageDraw.Draw(fine)

    def fern(px, py, way, L, w, depth):
        m = max(4, int(L / (n * (0.024 if depth == 0 else 0.017))))
        bend = rng.uniform(-0.45, 0.45) / m
        for k in range(m):
            st = L / m
            qx, qy = px + np.cos(way) * st, py + np.sin(way) * st
            (dm if depth < 1 else df).line([(px, py), (qx, qy)], fill=255, width=max(2, int(w * (1 - 0.75 * k / m))))
            if depth < 2 and k > 1:
                for side in (-1, 1):
                    fern(qx, qy, way + side * rng.uniform(0.8, 1.0), L * (0.42 if depth == 0 else 0.3) * np.sin(np.pi * (k + 1.5) / (m + 2)) ** 0.8 * rng.uniform(0.6, 1.25), w * 0.62, depth + 1)
            px, py, way = qx, qy, way + bend
    for k in range(9):
        fern(n / 2, n / 2, k / 9 * 2 * np.pi + rng.uniform(-0.15, 0.15), n * rng.uniform(0.36, 0.47), n * 0.0095, 0)
    M, F, halo = soft(im, 1.2), soft(fine, 0.8), soft(im, n * 0.012)
    x, y = grid(n)
    r = np.hypot(x, y)
    mist = ss(0.95, 0.1, r + (fbm(x * 3 + 4, y * 3 + 4, 2.0) - 0.5) * 0.6) * 0.42
    line = np.clip(M + F * 0.85, 0, 1)
    col = ramp(np.clip(0.42 + halo * 0.5, 0, 1), ICE)
    col = col * (1 - line[..., None]) + ramp(0.8 + 0.2 * M, ICE) * line[..., None]
    save("frost", col, np.maximum(np.maximum(mist, halo * 0.7), line) * ss(1, 0.88, r), 1024)


def glass():
    """Небо треснуло, как стекло: чёрная дыра в середине, осколки и светлые трещины."""
    rng = np.random.default_rng(92)
    n = 1024 * SS
    rays, rings = 15, 7
    ang = np.array([k / rays * 2 * np.pi + rng.uniform(-0.2, 0.2) for k in range(rays)])
    reach = rng.uniform(0.6, 0.98, rays)
    pt = np.zeros((rays, rings, 2))
    for k in range(rays):
        for j in range(rings):
            f = 0.15 + (reach[k] - 0.15) * (j / (rings - 1)) ** 1.25 * (1 if j in (0, rings - 1) else rng.uniform(0.7, 1.3))
            a = ang[k] + rng.uniform(-0.16, 0.16) * (1 - 0.5 * j / rings)
            pt[k, j] = [n / 2 * (1 + np.cos(a) * f), n / 2 * (1 + np.sin(a) * f)]
    body = Image.new("RGBA", (n, n))
    line = Image.new("L", (n, n))
    db, dl = ImageDraw.Draw(body), ImageDraw.Draw(line)
    T = lambda p: (float(p[0]), float(p[1]))
    db.polygon([T(pt[k, 0]) for k in range(rays)], fill=(5, 6, 22, 255))
    for k in range(rays):
        m = (k + 1) % rays
        for j in range(rings - 1):
            quad = [pt[k, j], pt[k, j + 1], pt[m, j + 1], pt[m, j]]
            tris = [(0, 1, 2), (0, 2, 3)] if rng.random() < 0.5 else [(0, 1, 3), (1, 2, 3)]
            for tri in tris:
                lit = rng.random()
                far = j / (rings - 1)
                if rng.random() < (0.72 if j == rings - 2 else 0.06 + 0.3 * far ** 2):
                    continue  # осколок уже выпал
                dark, lite = np.array([16, 26, 74]), np.array([150, 215, 255])
                c = dark + (lite - dark) * (lit ** 2.2)
                db.polygon([T(quad[q]) for q in tri], fill=tuple(int(v) for v in c) + (int(235 - 120 * far),))
                if rng.random() < 0.7:
                    dl.line([T(quad[tri[0]]), T(quad[tri[1]])], fill=255, width=int(n * 0.0022 + 1))
            w = int(n * (0.0085 * (1 - j / rings) ** 1.2 + 0.0015))
            dl.line([T(pt[k, j]), T(pt[k, j + 1])], fill=255, width=max(2, w))
            if rng.random() < (1 if j == 0 else 0.45):
                dl.line([T(pt[k, j]), T(pt[m, j])], fill=255, width=max(2, int(w * 0.75)))
    # длинные ломаные трещины уходят за осколки
    for k in range(11):
        a, f0, f1 = k / 11 * 2 * np.pi + rng.uniform(-0.2, 0.2), rng.uniform(0.2, 0.45), rng.uniform(0.86, 0.97)
        P = lambda f, b: (n / 2 * (1 + np.cos(b) * f), n / 2 * (1 + np.sin(b) * f))
        pts = zigzag(rng, P(f0, a), P(f1, a + rng.uniform(-0.2, 0.2)), 0.13, 4)
        for q in range(len(pts) - 1):
            dl.line([T(pts[q]), T(pts[q + 1])], fill=255, width=max(2, int(n * 0.008 * (1 - q / len(pts)) ** 1.3)))
            if q in (5, 9) or rng.random() < 0.1:
                b = a + rng.choice([-1, 1]) * rng.uniform(0.5, 0.9)
                end = pts[q] + np.array([np.cos(b), np.sin(b)]) * n * rng.uniform(0.06, 0.14)
                tw = zigzag(rng, pts[q], end, 0.15, 2)
                for u, v in zip(tw, tw[1:]):
                    dl.line([T(u), T(v)], fill=255, width=int(n * 0.0022))
    B = np.asarray(body, np.float32) / 255
    L, halo = soft(line, 1), soft(line, n * 0.007)
    col, al = over(np.ones(B.shape[:2] + (3,)) * np.array(rgb("4FD8F0")), np.clip(halo * 1.1, 0, 0.8), B[..., :3], B[..., 3])
    g = np.clip(halo, 0, 1)[..., None] * 0.6
    col = col * (1 - g) + np.array(rgb("7FF0FF")) * g
    col, al = over(col, al, np.ones_like(col), L)
    x, y = grid(n)
    save("sky_glass", col, al * ss(1, 0.95, np.hypot(x, y)), 1024)


def bloom(x, y, i):
    """Цветок сверху: бутон раскрывается, потом лепестки улетают."""
    rng = np.random.default_rng(101)
    col, al = np.zeros(x.shape + (3,)), np.zeros(x.shape)
    t = i / 15
    fly = ss(0.55, 1.05, t)

    def petal(cx, cy, ang, L, W, light, a0):
        nonlocal col, al
        dx, dy = x - cx, y - cy
        u = (dx * np.cos(ang) + dy * np.sin(ang)) / L
        v = (-dx * np.sin(ang) + dy * np.cos(ang)) / W
        w = np.sqrt(np.clip(u, 0, 1)) * (1 - np.clip(u, 0, 1) ** 3.2) * 1.25
        notch = 0.14 * np.exp(-(v / 0.22) ** 2) * ss(0.7, 1, u)
        d = np.where((u < 0) | (u > 1), -1, w - abs(v) - notch * 3)
        a = ss(0, 0.07, d) * a0
        vein = 0.16 * ss(0.09, 0.0, abs(v)) * ss(0.85, 0.3, u)
        lit = np.clip(light + 0.42 * u - vein - 0.25 * ss(0.22, 0.0, d), 0, 1)
        c = ramp(steps(lit, 5), [(0, "8E1250"), (0.35, "E8357F"), (0.65, "FF7DB0"), (0.88, "FFC4DC"), (1, "FFF2F7")])
        col, al = over(col, al, c, a)

    for layer, (m, L, W, late) in enumerate([(8, 0.84, 0.27, 0.0), (7, 0.62, 0.23, 0.1), (5, 0.4, 0.17, 0.2)]):
        op = np.clip((t - late * 0.6) / 0.3, 0, 1)
        op = 1 - (1 - op) ** 3 + 0.1 * np.sin(np.pi * op)
        for k in range(m):
            ang = k / m * 2 * np.pi + layer * 0.4 + (1 - op) * 1.3 + rng.uniform(-0.06, 0.06)
            far, turn = rng.uniform(0.35, 0.75), rng.uniform(-2.2, 2.2)
            go = fly * far
            petal(np.cos(ang + fly * 0.7) * go, np.sin(ang + fly * 0.7) * go, ang + turn * fly, L * (0.22 + 0.78 * op) * (1 - 0.62 * fly) + 1e-3, W * (0.3 + 0.7 * op) * (1 - 0.55 * fly) + 1e-3, 0.18 + 0.14 * layer, 1 - ss(0.86, 1.05, t))
    r = np.hypot(x, y)
    R = 0.15 * ss(0.05, 0.3, t) * (1 - ss(0.55, 0.8, t)) + 1e-4
    c = ramp(steps(np.clip(1.1 - r / R * 0.6 + (fbm(x * 9, y * 9, 1.0) - 0.5) * 0.8, 0, 1), 4), [(0, "C85A00"), (0.5, "FFB020"), (1, "FFF3A8")])
    return over(col, al, c, ss(R, R * 0.86, r) * (R > 0.01))


def void():
    """Чёрная линза гравитации: тьма и согнутый вокруг неё свет."""
    x, y = grid(512 * SS)
    r = np.hypot(x, y) + 1e-4
    a = np.arctan2(y, x)
    sw = a + 1.6 * np.log(r)
    n = fbm(np.cos(sw) * 4 + 9, np.sin(sw) * 4 + 9, r * 2)
    side = 0.72 + 0.28 * np.cos(a + 2.3)
    rim = np.exp(-((r - 0.5) / 0.022) ** 2) * 1.2
    disk = np.clip(1 - (r - 0.5) / (0.1 + 0.62 * np.clip(n - 0.25, 0, 1)), 0, 1) * (r > 0.5) * side
    thin = 0.6 * np.exp(-((r - 0.44) / 0.008) ** 2)
    v = np.clip(rim + disk ** 1.4 * 0.85 + thin, 0, 1)
    col = ramp(np.clip(v, 0, 1), [(0, "14062E"), (0.3, "4A1FA8"), (0.6, "9A6BFF"), (0.85, "DCCBFF"), (1, "FFFFFF")])
    dark = ss(0.51, 0.49, r)
    col = col * (1 - (dark * (1 - v))[..., None]) + np.array(rgb("06020F")) * (dark * (1 - v))[..., None]
    save("void", col, np.maximum(dark, ss(0.02, 0.4, v)) * ss(1, 0.9, r), 512)


SHEETS = {"flame": "flame_sheet", "burst": "burst_sheet", "smoke": "smoke_sheet", "bolt": "bolt_sheet", "splash": "splash_sheet", "crystals": "ice_sheet", "bloom": "bloom_sheet"}
FLAT = [ring, cracks, flare, slash, glow, wave, star, vortex, frost, glass, void]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]  # python3 tools/fx_textures.py slash bolt: только эти
    want = lambda name: not only or name in only
    # процессов не больше, чем ядер; случайные числа у каждого потомка одинаковые, рисунок не меняется
    with Pool(min(4, os.cpu_count() or 1)) as pool:
        flat = [pool.apply_async(f) for f in FLAT if want(f.__name__)]
        for fn, name in SHEETS.items():
            if want(fn):
                sheet(pool, name, fn)
        for f in flat:
            f.get()
