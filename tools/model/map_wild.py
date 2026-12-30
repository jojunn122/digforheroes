"""Камни миров 3-5 для map_forms.py (мир 2 в map_hueco.py): кристаллы, обелиск, осколки, воронка, валуны.
Серые модели (Pale) игра красит сама: у каждого мира свой цвет."""
from map_forms import *
import map_ship                     # краски Pale

PAINTS.update({"Night": ("5A4590", "120B24"), "NightB": ("3F2F6C", "0C0719")})
FILE = "MapWildMesh"


def gem(f, at, az, lean, h, w, seed, tip=None):
    """гранёный кристалл. tip: форма, в которую уходит только верхушка (она светится)"""
    m = rot(0, az, 0) @ rot(lean)
    rr = random.Random(seed)
    ring = [w * rr.uniform(0.82, 1.12) for _ in range(6)]
    R = lambda y, k: [vec(*at) + m @ vec(cos(j / 6 * TAU) * ring[j] * k, y, sin(j / 6 * TAU) * ring[j] * k) for j in range(6)]
    if tip is None:
        rows = [R(-0.6, 0.72), R(h * 0.72, 1.0), R(h, 0.06)]
        f.rows(rows, lambda i, j: ("Pale", "PaleB", "PaleC")[j % 3], flip=True)
        for q, t in zip(rows, (0.5, 0.95, 1.1)):
            for p in q:
                f.p(p, t)
    else:
        tip.rows([R(h * 0.8, 0.76), R(h * 1.015, 0.08)], "Pale", flip=True)


f, t = form(FILE, "crystal1", reach=2.5, dim=0.6), form(FILE, "crystal1tip", reach=1.0, dim=0.2)
f2, t2 = form(FILE, "crystal2", reach=2.5, dim=0.6), form(FILE, "crystal2tip", reach=1.0, dim=0.2)
for i, (az, lean, h, w) in enumerate([(0.3, 0.07, 10.5, 1.35), (2.4, 0.42, 6.4, 0.95), (4.6, 0.5, 5.4, 0.85), (1.2, 0.72, 3.4, 0.6), (3.5, 0.2, 7.6, 0.8)]):
    gem(f, (0, 0, 0), az, lean, h, w, i); gem(f, (0, 0, 0), az, lean, h, w, i, t)
for i, (az, lean, h, w) in enumerate([(1.0, 0.46, 6.0, 0.9), (3.1, 0.4, 5.2, 0.8), (5.4, 0.38, 7.2, 0.95), (0.1, 0.85, 3.0, 0.55), (4.1, 0.9, 2.8, 0.5)]):
    gem(f2, (0, 0, 0), az, lean, h, w, i + 9); gem(f2, (0, 0, 0), az, lean, h, w, i + 9, t2)

f, g = form(FILE, "obelisk1", reach=2.5), form(FILE, "obelisk1glow", reach=1.0, dim=0.1)      # обелиск с рунами
f.box((0, 0.3, 0), (5.0, 1.2, 5.0), "NightB", cut=0.2); f.box((0, 1.2, 0), (3.9, 0.9, 3.9), "Night", cut=0.2)
tw = lambda y: rot(0, y * 0.045, 0)
sq = lambda y, w: [vec(0, y, 0) + tw(y) @ vec(a * w, 0, b * w) for a, b in ((1, 0.72), (0.72, 1), (-0.72, 1), (-1, 0.72), (-1, -0.72), (-0.72, -1), (0.72, -1), (1, -0.72))]
f.rows([sq(y, w) for y, w in ((1.4, 1.5), (4.4, 1.28), (4.6, 1.42), (7.6, 1.2), (7.8, 1.34), (10.8, 1.1), (11.2, 1.3), (12.6, 0.4))], lambda i, j: ("Night", "NightB")[(i + j) % 2], flip=True)
for i in range(3):
    for j in range(4):
        y = 2.9 + i * 3.2
        m = tw(y) @ rot(0, j * TAU / 4, 0)
        w = 1.38 - i * 0.09
        P = lambda a, b: vec(0, y, 0) + m @ vec(w + 0.02, b, a)
        for a, b, c, e in (((0, -0.8), (0.34, 0), (0, 0.8), (-0.34, 0)),) if (i + j) % 2 else (((-0.12, -0.9), (0.12, -0.9), (0.12, 0.9), (-0.12, 0.9)), ((-0.5, 0.2), (-0.5, -0.05), (0.5, -0.05), (0.5, 0.2))):
            g.quad(P(*a), P(*b), P(*c), P(*e), "Pale", True)
for s in (1, -1):
    g.rows([[vec(0, 15 + s * y, 0) + vec(cos(q) * r2, 0, sin(q) * r2) for q in (j / 6 * TAU for j in range(6))] for y, r2 in ((0, 1.05), (1.9, 0.05))], "Pale", flip=s > 0, caps=False)

f, g = form(FILE, "shards1", reach=2.5), form(FILE, "shards1glow", reach=1.0, dim=0.1)       # парящие осколки
for i in range(5):
    c = vec(sin(i * 2.2) * 1.8, 1.6 + i * 2.9, cos(i * 2.2) * 1.8)
    s, m = 2.0 - i * 0.25, rot(i * 0.9, i * 1.7, i * 0.5)
    f.ball(c, s, "Night" if i % 2 else "NightB", 1, 0.22, i + 3, (0.8, 1.35, 0.8), m)
    for k in range(2):
        d = m @ rot(0, k * 2.6 + i, 0) @ vec(1, 0, 0)
        p = [c + d * s * 0.86 + m @ vec(0, y * s, 0) + vec(sin(y * 9 + i), 0, cos(y * 7)) * 0.16 for y in (-0.8, -0.35, 0.1, 0.55)]
        g.tube(p, [0.06, 0.17, 0.15, 0.04], 4, "Pale")

f = form(FILE, "crater1", reach=3.0)                        # воронка радиусом 1
n1 = noise(17)
wob = lambda a, i: 1 + 0.07 * sin(a * 5 + i * 0.4) + 0.05 * sin(a * 11 + i)
f.lathe([(1.5, -0.12), (1.26, 0.06), (1.1, 0.27), (0.98, 0.3), (0.84, 0.12), (0.7, 0.03), (0.2, 0.02)], 30, lambda i, j: ("Pale", "PaleB", "PaleC")[(i + j // 5) % 3], wob=wob)


def boulders(x, y, z):
    d = np.full(x.shape, 1e9)
    for bx, by, bz, br in ((0, 1.0, 0, 2.3), (2.6, 0.4, 0.8, 1.6), (-1.3, 0.3, 2.2, 1.35), (-2.1, 0.1, -1.2, 1.0)):
        q = np.maximum.reduce([np.abs((x - bx) * c + (y - by) * a + (z - bz) * s) for c, a, s in ((0.92, 0.2, 0.33), (-0.36, 0.1, 0.93), (0.1, 0.97, -0.2), (0.66, 0.6, -0.45), (-0.6, 0.62, 0.5))]) - br * 0.92
        d = np.minimum(d, q)
    return d + 0.16 * a_(x / 1.3 + 50, y / 1.3 + 50, z / 1.3 + 50)


a_ = noise(5)
f = form(FILE, "rocks1", reach=3.0)
pts, faces = melt(boulders, (-4, -1.4, -3.4), (5.2, 4.2, 4.6), 0.8, 0)
for q in faces:
    f.quad(*(pts[i] for i in q), "Pale")
