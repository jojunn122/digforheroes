#!/usr/bin/env python3
"""ФОРМЫ ЭФФЕКТОВ: полумесяцы, кристаллы, рваные кольца, осколки зеркала. python3 tools/model/fx_forms.py -> src/shared/FxFormsMesh.luau

Оси сразу как в Roblox: X вправо, Y вверх, вперёд это -Z. Размер у каждой формы около 1, игра растягивает её как хочет (client/Forms.luau).
Каждая форма замкнута: Roblox не рисует изнанку. Покрытие gem: форма одного цвета, красит игра. matte: у формы свой переход от тени к свету.
bones: та же форма из отрезков для игры без Mesh API: { ax, ay, az, bx, by, bz, ширина, толщина }.
"""
import math, random, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from pack import FLAT, write  # noqa: E402

PI, TAU = math.pi, math.pi * 2
sin, cos = math.sin, math.cos
shells, bones, joints = [], {}, {}
# краска: свет и тень
PAINTS = {"One": ("FFFFFF", "FFFFFF"), "Ice": ("E9FAFF", "0E4FC8"), "Mirror": ("D6F1FF", "0F3F9E"), "Fog": ("FFFFFF", "7F93B8")}


def add(name, tris, paint="One", simple=()):
    """tris: [((x, y, z[, тень]), ...)]. Вершины против часовой, если смотреть снаружи"""
    joints[name] = ((0, 0, 0), FLAT, (0, 0, 0))
    bones.setdefault(name, []).extend(simple)
    for t in tris:
        poly = [(-p[0], p[2], p[1], p[3] if len(p) > 3 else 1.0) for p in t]      # Roblox -> оси модели, их разворачивает pack
        shells.append((name, "gem" if paint == "One" else "matte", paint, poly))


def skin(rows, close=False, caps=True):
    """ряды точек (сечения против часовой, если смотреть с конца на начало) -> треугольники. close: ряды замкнуты в кольцо"""
    out, n = [], len(rows[0])
    for i in range(len(rows) if close else len(rows) - 1):
        a, b = rows[i], rows[(i + 1) % len(rows)]
        for j in range(n):
            k = (j + 1) % n
            out += [(a[j], a[k], b[k]), (a[j], b[k], b[j])]
    if caps and not close:
        out += [(rows[0][0], rows[0][j + 1], rows[0][j]) for j in range(1, n - 1)]
        out += [(rows[-1][0], rows[-1][j], rows[-1][j + 1]) for j in range(1, n - 1)]
    return solid(out)


def solid(tris):
    """вывернуть наизнанку, если объём вышел отрицательным, и выбросить пустые грани"""
    vol, keep = 0, []
    for a, b, c in tris:
        u, v = [q - p for p, q in zip(a[:3], b[:3])], [q - p for p, q in zip(a[:3], c[:3])]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        if n[0] ** 2 + n[1] ** 2 + n[2] ** 2 > 1e-14:
            keep.append((a, b, c))
            vol += a[0] * n[0] + a[1] * n[1] + a[2] * n[2]
    return keep if vol > 0 else [(a, c, b) for a, b, c in keep]


# ------------------------------------------------------------- полумесяц: дуга летит в -Z, концы острые
def crescent(name, spread, fat, seed, bite=0.0, gaps=(), n=30, thick=0.05):
    """bite: насколько изорван задний край. gaps: [(где 0..1, ширина)]: дуга порвана на куски"""
    rnd = random.Random(seed)
    parts, row = [], []
    for i in range(n + 1):
        u = i / n
        a = (u - 0.5) * 2 * spread
        body = max(0.0, 1 - abs(2 * u - 1) ** 2.2) ** 0.8
        for g, w in gaps:
            body *= min(1, max(0, (abs(u - g) - w) / 0.06))
        tooth = 1 - bite * (0.75 if i % 2 else rnd.uniform(-0.25, 0.25))
        w = fat * body * tooth
        if w < 0.004:
            if len(row) > 1:
                parts.append(row + [point(a, 1, 0)])
            row = [point(a, 1, 0)]
            continue
        ro, ri = 1.0, 1 - w
        rm = 1 - w * 0.34
        h = thick * body ** 0.5
        row.append([at(a, ro, 0), at(a, rm, h), at(a, ri, 0), at(a, rm, -h)])
    if len(row) > 1:
        parts.append(row)
    tris = []
    for r in parts:
        tris += skin(r, caps=False)
    m = 7
    seg = []
    for i in range(m):
        u0, u1 = (i + 0.04) / m, (i + 0.96) / m
        if any(abs((u0 + u1) / 2 - g) < w + 0.04 for g, w in gaps):
            continue
        a0, a1 = (u0 - 0.5) * 2 * spread, (u1 - 0.5) * 2 * spread
        w = fat * max(0.12, 1 - abs(u0 + u1 - 1) ** 2.2) * (1 - bite * 0.4)
        p, q = at(a0, 1 - w / 2, 0), at(a1, 1 - w / 2, 0)
        seg.append((*p, *q, w, thick * 1.4))
    add(name, tris, simple=seg)


def at(a, r, y):
    return (sin(a) * r, y, 0.45 - cos(a) * r)


def point(a, r, y):
    return [at(a, r, y)] * 4


crescent("crescent1", 1.75, 0.42, 3, 0.12)
crescent("crescent2", 1.6, 0.27, 5, 0.6)
crescent("crescent3", 1.45, 0.17, 8, 0.8, gaps=((0.2, 0.02), (0.44, 0.03), (0.7, 0.02)))


# ------------------------------------------------------------- игла: веретено вдоль Z, острый конец в -Z
def spindle(prof, n, ph=0.0, wob=0.0, seed=1):
    rnd = random.Random(seed)
    return skin([[(cos(ph + TAU * j / n) * r * (1 + rnd.uniform(-wob, wob)), sin(ph + TAU * j / n) * r * (1 + rnd.uniform(-wob, wob)), z) for j in range(n)] for z, r in prof])


add("needle", spindle([(-0.5, 0), (-0.2, 0.3), (0.05, 0.46), (0.2, 0.5), (0.36, 0.34), (0.5, 0)], 8), simple=[(0, 0, -0.5, 0, 0, 0.5, 0.7, 0.7)])


# ------------------------------------------------------------- звезда-блик: лежит в XY
def star():
    pts = []
    for i in range(16):
        r = (1.0 if i % 8 == 0 else 0.62 if i % 8 == 4 else 0.26 if i % 4 == 2 else 0.1) * 0.5
        pts.append((cos(TAU * i / 16 + PI / 2) * r, sin(TAU * i / 16 + PI / 2) * r, 0))
    f, b = (0, 0, 0.05), (0, 0, -0.05)
    return solid([(f, pts[i], pts[(i + 1) % 16]) for i in range(16)] + [(b, pts[(i + 1) % 16], pts[i]) for i in range(16)])


add("star", star(), simple=[(0, -0.5, 0, 0, 0.5, 0, 0.08, 0.08), (-0.32, 0, 0, 0.32, 0, 0, 0.08, 0.08)])


# ------------------------------------------------------------- ледяные кристаллы: растут вверх, низ синий, концы белые
def crystal(x, z, h, r, lean, turn, seed, n=6, low=0.0):
    rnd = random.Random(seed)
    rows = []
    dx, dz = cos(turn) * lean, sin(turn) * lean
    rad = [rnd.uniform(0.72, 1.12) for _ in range(n)]
    cut = [rnd.uniform(-0.13, 0.13) for _ in range(n)]         # скос граней у вершины: у настоящего кристалла он кривой
    for t, k, w in ((-0.06, 0.8, 0), (0.3, 1.0, 0), (0.7, 0.84, 1)):
        row = []
        for j in range(n):
            a = turn + TAU * j / n
            y = t + cut[j] * w
            sh = low + (1 - low) * max(0, min(1, y * 1.05)) ** 2.1
            row.append((x + dx * y * h + cos(a) * r * k * rad[j], y * h, z + dz * y * h + sin(a) * r * k * rad[j], sh))
        rows.append(row)
    tx, tz = x + dx * h + rnd.uniform(-0.25, 0.25) * r, z + dz * h + rnd.uniform(-0.25, 0.25) * r
    rows.append([(tx, h, tz, 1.0)] * n)
    return skin(rows)


def cluster(name, items):
    tris, seg = [], []
    for k, (x, z, h, r, lean, turn) in enumerate(items):
        tris += crystal(x, z, h, r, lean, turn, k * 7 + len(name) + ord(name[-1]))
        if k < 2:
            seg.append((x, -0.05, z, x + cos(turn) * lean * h, h, z + sin(turn) * lean * h, r * 1.7, r * 1.7))
    add(name, tris, "Ice", seg)


cluster("crystal1", [(0, 0, 1, 0.13, 0.1, 0.4), (0.15, 0.05, 0.56, 0.085, 0.5, 0.2), (-0.13, 0.08, 0.44, 0.075, 0.6, 2.6), (0.02, -0.14, 0.33, 0.06, 0.7, 4.6)])
cluster("crystal2", [(0, 0, 1, 0.1, 0.16, 2.2), (-0.1, -0.05, 0.72, 0.075, 0.34, 3.4), (0.12, -0.04, 0.4, 0.07, 0.7, 5.8)])
cluster("crystal3", [(0, 0, 1, 0.17, 0.06, 1.0), (0.2, -0.02, 0.4, 0.1, 0.55, 6.0)])


# ------------------------------------------------------------- осколки льда: плоские, кривые, острые
def plate(pts, y0, y1, inset=0.86, shade=1.0, edge=1.0, bow=0.0):
    """выпуклый многоугольник (x, z) -> пластина со скошенным краем"""
    cx, cz = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    ins = [(cx + (x - cx) * inset, cz + (z - cz) * inset) for x, z in pts]
    n, m = len(pts), (y0 + y1) / 2
    top, mid, bot = [(x, y1, z, shade) for x, z in ins], [(x, m, z, edge) for x, z in pts], [(x, y0, z, shade) for x, z in ins]
    t = [(top[0], top[j], top[j + 1]) for j in range(1, n - 1)] + [(bot[0], bot[j + 1], bot[j]) for j in range(1, n - 1)]
    for j in range(n):
        k = (j + 1) % n
        t += [(top[j], mid[j], mid[k]), (top[j], mid[k], top[k]), (mid[j], bot[j], bot[k]), (mid[j], bot[k], mid[k])]
    return solid(t)


add("shard1", plate([(-0.18, 0.42), (0.2, 0.3), (0.12, -0.12), (-0.04, -0.5), (-0.2, -0.05)], -0.05, 0.05, 0.6), simple=[(0, 0, 0.42, 0, 0, -0.5, 0.3, 0.08)])
add("shard2", plate([(-0.3, 0.26), (0.02, 0.4), (0.34, 0.12), (0.06, -0.5)], -0.05, 0.05, 0.6), simple=[(0, 0, 0.36, 0, 0, -0.5, 0.42, 0.08)])
add("shard3", plate([(-0.12, 0.5), (0.13, 0.2), (0.05, -0.5), (-0.1, -0.1)], -0.05, 0.05, 0.6), simple=[(0, 0, 0.5, 0, 0, -0.5, 0.18, 0.08)])


# ------------------------------------------------------------- ЗЕРКАЛО: полотно 26 x 8 и куски, на которые оно разбивается. Куски сходятся точно
LONG, WIDE = 26.0, 8.0
RIM = [(-0.4, 13), (-2.7, 9.2), (-3.9, 3), (-3.7, -4.6), (-2.2, -10), (0.3, -13), (2.6, -9.4), (3.8, -3.4), (4.0, 3.6), (2.4, 10)]


def clip(poly, nx, nz, d):
    """оставить часть, где nx*x + nz*z <= d"""
    out = []
    for (ax, az), (bx, bz) in zip(poly, poly[1:] + poly[:1]):
        da, db = nx * ax + nz * az - d, nx * bx + nz * bz - d
        if da <= 0:
            out.append((ax, az))
        if (da < 0) != (db < 0) and abs(da - db) > 1e-9:
            k = da / (da - db)
            out.append((ax + (bx - ax) * k, az + (bz - az) * k))
    return out


def mirror():
    rnd = random.Random(12)
    pts = []
    for i in range(12):
        z = -11.6 + i * 2.1
        half = 3.6 * (1 - (abs(z) / 13) ** 2.4)
        m = 1 if half < 1.6 else 2
        for j in range(m):
            x = 0 if m == 1 else (j - 0.5) * half
            pts.append((x + rnd.uniform(-0.75, 0.75), z + rnd.uniform(-0.8, 0.8) + (0.6 if j else -0.6)))
    norm = lambda poly: [(x / WIDE, z / LONG) for x, z in poly]
    add("pane", plate(norm(RIM), -0.5, 0.5, 0.97), simple=[(0, 0, 0.47, 0, 0, -0.47, 0.8, 1)])
    k = 0
    for i, (px, pz) in enumerate(pts):
        poly = RIM[:]
        for j, (qx, qz) in enumerate(pts):
            if i != j:
                nx, nz = qx - px, qz - pz
                poly = clip(poly, nx, nz, (qx * qx + qz * qz - px * px - pz * pz) / 2)
        clean = [p for a, p in enumerate(poly) if math.dist(p, poly[a - 1]) > 0.12]
        if len(clean) < 3:
            continue
        k += 1
        xs, zs = [p[0] for p in clean], [p[1] for p in clean]
        # каждый кусок отражает своё: одни светлые, другие синие
        add(f"mirror{k}", plate(norm(clean), -0.5, 0.5, 0.9, rnd.choice((0.12, 0.3, 0.5, 0.7, 0.9)), 1.0), "Mirror",
            [(sum(xs) / len(xs) / WIDE, 0, max(zs) / LONG * 0.96 + min(zs) / LONG * 0.04, sum(xs) / len(xs) / WIDE, 0, min(zs) / LONG, (max(xs) - min(xs)) / WIDE * 0.75, 1)])
    return k


MIRROR = mirror()


# ------------------------------------------------------------- МОРОЗНЫЙ УЗОР: ветка папоротника, лежит на земле, растёт в -Z
def fern(name, seed, n=9, curve=0.12):
    rnd = random.Random(seed)
    tris = []

    def leaf(x, z, a, l, w):
        """тонкий лист с гребнем посередине"""
        dx, dz = sin(a), -cos(a)
        sx, sz = cos(a), sin(a)
        p = [(x, 0, z), (x + dx * l * 0.3 + sx * w, 0, z + dz * l * 0.3 + sz * w), (x + dx * l, 0, z + dz * l), (x + dx * l * 0.3 - sx * w, 0, z + dz * l * 0.3 - sz * w)]
        t, b = (x + dx * l * 0.3, 0.5, z + dz * l * 0.3), (x + dx * l * 0.3, -0.5, z + dz * l * 0.3)
        tris.extend(solid([(t, p[j], p[(j + 1) % 4]) for j in range(4)] + [(b, p[(j + 1) % 4], p[j]) for j in range(4)]))
    mid = lambda u: (sin(u * PI * 0.9) * curve, -u)
    ang = lambda u: math.atan2(mid(u + 0.02)[0] - mid(u)[0], 0.02)
    for i in range(4):              # стебель
        u = i / 4
        x, z = mid(u)
        leaf(x, z, ang(u + 0.1), 0.36, 0.02 * (1.25 - u))
    for i in range(n):
        u = 0.08 + 0.84 * i / n
        x, z = mid(u)
        l = 0.42 * (1 - u) ** 0.75 * (0.55 + 0.9 * min(1, u * 3.2)) * rnd.uniform(0.8, 1.15)
        for side in (-1, 1):
            a = ang(u) + side * 1.02
            leaf(x, z, a, l, 0.017)
            for q in (0.4, 0.66):   # иголки на ветке
                bx, bz = x + sin(a) * l * q, z - cos(a) * l * q
                leaf(bx, bz, a - side * 0.95, l * 0.42 * (1.2 - q), 0.012)
                leaf(bx, bz, a + side * 0.85, l * 0.3 * (1.2 - q), 0.011)
    add(name, tris, simple=[(0, 0, 0, curve * 0.7, 0, -0.5, 0.05, 1), (curve * 0.7, 0, -0.5, 0, 0, -1, 0.04, 1), (0, 0, -0.25, 0.26, 0, -0.45, 0.03, 1), (0, 0, -0.25, -0.26, 0, -0.45, 0.03, 1), (curve * 0.6, 0, -0.6, 0.3, 0, -0.78, 0.03, 1)])


fern("fern1", 4)
fern("fern2", 9, 8, -0.16)


# ------------------------------------------------------------- РВАНАЯ ВОЛНА: кольцо радиуса 1, гребень зубьями, летит наружу
def surge(name, seed, n, height, lean, gaps=0.0, fat=0.2):
    rnd = random.Random(seed)
    tops = [(1.0 if i % 3 == 0 else 0.34 if i % 3 == 1 else 0.6) * rnd.uniform(0.7, 1.15) for i in range(n)]
    if gaps:
        for i in range(n):
            if rnd.random() < gaps:
                tops[i] *= 0.12
    rows, seg = [], []
    for i in range(n):
        a = TAU * i / n
        h = tops[i]
        f = fat * (0.35 + 0.65 * min(1, h * 1.4))
        c, s = cos(a), sin(a)
        skew = 0.05 * (1 if i % 3 == 0 else 0)
        cs, ss = cos(a + skew), sin(a + skew)
        r = 1 + lean * h
        rows.append([(c, 0, s), (cs * r, h * height, ss * r), (c * (1 - f), 0, s * (1 - f)), (c * (1 - f * 0.4), -0.02 * height, s * (1 - f * 0.4))])
    tris = skin(rows, close=True)
    m = 14
    for i in range(m):
        a, b = TAU * i / m, TAU * (i + 1) / m
        if gaps and i % 3 == 0:
            continue
        y = height * (0.45 if i % 2 else 0.25)
        seg.append((cos(a), y / 2, sin(a), cos(b), y / 2, sin(b), 0.07, y))
    add(name, tris, simple=seg)


surge("surge1", 2, 54, 0.3, 0.16)
surge("surge2", 6, 54, 0.26, 0.24, 0.35, 0.1)
surge("surge3", 9, 54, 0.2, 0.3, 0.62, 0.05)


# ------------------------------------------------------------- КОРОНА: языки растут вверх и наружу
def crown(name, seed, n, slim, r0=0.42, tall=1.0, skip=0):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(n):
        if skip and i % skip == 0:
            continue
        a = TAU * (i + rnd.uniform(-0.25, 0.25)) / n
        h = tall * (1 if i % 2 else 0.6) * rnd.uniform(0.75, 1.1)
        w = 0.17 * slim * rnd.uniform(0.8, 1.2)
        out = rnd.uniform(0.35, 0.6)
        c, s = cos(a), sin(a)
        rows = []
        for t, k in ((0, 0.75), (0.3, 1.0), (0.62, 0.62), (1.0, 0)):
            r = r0 + out * (t ** 1.7) + (0.0 if t else 0)
            y = h * t ** 0.85
            ww, d = w * k, w * k * 0.55
            rows.append([(c * r - s * ww, y, s * r + c * ww), (c * (r + d), y - d * 0.4, s * (r + d)), (c * r + s * ww, y, s * r - c * ww), (c * (r - d), y + d * 0.2, s * (r - d))])
        tris += skin(rows)
        if i % 2:
            seg.append((c * r0, 0, s * r0, c * (r0 + out), h, s * (r0 + out), w * 1.6, w))
    add(name, tris, simple=seg)


crown("crown1", 3, 15, 1.0)
crown("crown2", 5, 15, 0.5, 0.5, 1.05)
crown("crown3", 7, 15, 0.26, 0.58, 1.1, 3)


# ------------------------------------------------------------- КРИК: рваная воронка, узкий конец в нуле, раструб в -Z
def cry(name, seed, n, teeth):
    rnd = random.Random(seed)
    rows = [[], [], [], []]
    for j in range(n):
        a = TAU * j / n
        c, s = cos(a), sin(a)
        far = 1 - teeth * 0.6 * (0 if j % 3 == 0 else rnd.uniform(0.5, 1))
        for k, (z, r) in enumerate(((0, 0.06), (0.45, 0.24), (far, 0.24 + 0.76 * (max(0.05, far - 0.45) / 0.55) ** 1.5), (0.4, 0.17))):
            rows[k].append((c * r, s * r, -z))
    out = []
    for i in range(3):
        for j in range(n):
            k = (j + 1) % n
            out += [(rows[i][j], rows[i][k], rows[i + 1][k]), (rows[i][j], rows[i + 1][k], rows[i + 1][j])]
    out += [(rows[0][0], rows[0][j + 1], rows[0][j]) for j in range(1, n - 1)] + [(rows[3][0], rows[3][j], rows[3][j + 1]) for j in range(1, n - 1)]
    seg = [(cos(TAU * j / 8) * 0.1, sin(TAU * j / 8) * 0.1, -0.1, cos(TAU * j / 8) * 0.85, sin(TAU * j / 8) * 0.85, -0.95, 0.16, 0.06) for j in range(8)]
    add(name, solid(out), simple=seg)


cry("cry1", 3, 30, 0.35)
cry("cry2", 8, 30, 0.75)


# ------------------------------------------------------------- КЛУБ: снежная пыль и дым, комковатый шар. Снизу тень
def cloud(name, seed):
    rnd = random.Random(seed)
    t = (1 + 5 ** 0.5) / 2
    vs = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    unit = lambda p: tuple(c / math.sqrt(sum(q * q for q in p)) for c in p)
    vs = [unit(v) for v in vs]
    tri = [tuple(vs[i] for i in f) for f in fs]
    for _ in range(2):
        nxt = []
        for a, b, c in tri:
            ab, bc, ca = (unit([(p + q) / 2 for p, q in zip(u, v)]) for u, v in ((a, b), (b, c), (c, a)))
            nxt += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
        tri = nxt
    lumps = [(unit([rnd.gauss(0, 1) for _ in range(3)]), rnd.uniform(0.75, 1)) for _ in range(17)]

    def push(p):
        best = max(max(0, sum(a * b for a, b in zip(p, q)) - 0.72) / 0.28 * k for q, k in lumps)
        r = 0.27 + 0.23 * best ** 0.55
        return (p[0] * r, p[1] * r, p[2] * r, max(0, min(1, 0.15 + 0.45 * p[1] + 0.7 * best)))
    add(name, solid([tuple(push(p) for p in f) for f in tri]), "Fog", [(0, -0.36, 0, 0, 0.36, 0, 0.7, 0.7)])


cloud("cloud1", 4)
cloud("cloud2", 11)

# ------------------------------------------------------------- запись
num = lambda v: ", ".join(f"{c:.3f}".rstrip("0").rstrip(".") if abs(c) > 5e-4 else "0" for c in v)
rows = "\n".join(f"\t{k} = {{ {', '.join('{ ' + num(s) + ' }' for s in v)} }}," for k, v in bones.items())
text = f"-- на сколько кусков бьётся зеркало\nmirror = {MIRROR},\n-- те же формы из отрезков для игры без Mesh API: откуда, куда, ширина, толщина\nbones = {{\n{rows}\n}},"
out = ROOT / "src/shared/FxFormsMesh.luau"
head = "-- ФОРМЫ ЭФФЕКТОВ. Файл пишет tools/model/fx_forms.py, руками не править.\n-- {pieces} форм, {tris} треугольников. Собирает их MeshKit, рисует client/Forms.luau."
pieces, tris, size = write(out, head, shells, joints, PAINTS, text)
print(f"{out.name}: {pieces} форм, {tris} треугольников, {size // 1000} КБ, кусков зеркала {MIRROR}")
