#!/usr/bin/env python3
"""ФОРМЫ ЭФФЕКТОВ: полумесяцы, кристаллы, рваные кольца, осколки зеркала. python3 tools/model/fx_forms.py -> src/shared/Fx*Mesh.luau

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
PAINTS = {"One": ("FFFFFF", "FFFFFF"), "Ice": ("E9FAFF", "0E4FC8"), "Mirror": ("D6F1FF", "0F3F9E"), "Fog": ("FFFFFF", "7F93B8"), "Water": ("FFFFFF", "6F8FD8")}


num = lambda v: ", ".join(f"{c:.3f}".rstrip("0").rstrip(".") if abs(c) > 5e-4 else "0" for c in v)


def flush(file, about, more=""):
    """всё, что накопилось, в один файл. Файл больше 195 000 знаков Studio не откроет, поэтому формы лежат в нескольких"""
    rows = "\n".join(f"\t{k} = {{ {', '.join('{ ' + num(s) + ' }' for s in v)} }}," for k, v in bones.items())
    text = f"mirror = {MIRROR},\n" if file == "FxFormsMesh" else f"glass = {GLASS},\n" if file == "FxQuakeMesh" else ""
    text += f"-- те же формы из отрезков для игры без Mesh API: откуда, куда, ширина, толщина\nbones = {{\n{rows}\n}},"
    text += "\n" + more if more else ""
    head = f"-- ФОРМЫ ЭФФЕКТОВ: {about}. Файл пишет tools/model/fx_forms.py, руками не править.\n-- {{pieces}} форм, {{tris}} треугольников. Собирает их MeshKit, рисует client/Forms.luau."
    pieces, tris, size = write(ROOT / f"src/shared/{file}.luau", head, shells, joints, PAINTS, text)
    print(f"{file}: {pieces} форм, {tris} треугольников, {size // 1000} КБ")
    for box in (shells, bones, joints):
        box.clear()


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


flush("FxFormsMesh", "полумесяцы, кристаллы, волны, осколки зеркала")

# ------------------------------------------------------------- шарик: деление икосаэдра, push(точка на сфере) -> вершина
def sphere(push, times):
    t = (1 + 5 ** 0.5) / 2
    vs = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    unit = lambda p: tuple(c / math.sqrt(sum(q * q for q in p)) for c in p)
    vs = [unit(v) for v in vs]
    tri = [tuple(vs[i] for i in f) for f in fs]
    for _ in range(times):
        nxt = []
        for a, b, c in tri:
            ab, bc, ca = (unit([(p + q) / 2 for p, q in zip(u, v)]) for u, v in ((a, b), (b, c), (c, a)))
            nxt += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
        tri = nxt
    return solid([tuple(push(p) for p in f) for f in tri])


def dot(c, r):
    return sphere(lambda p: (c[0] + p[0] * r, c[1] + p[1] * r, c[2] + p[2] * r), 0)


# ------------------------------------------------------------- ВСПЛЕСК: водяная корона. Стенка внизу сплошная, вверху круглые пальцы с каплями
def splash(name, seed, k, wall, thin, gaps=0.0, m=8):
    """k: сколько пальцев. wall: высота сплошной стенки. thin: насколько палец узкий"""
    rnd = random.Random(seed)
    fin = [(rnd.uniform(0.7, 1.05) * (1 if i % 2 else 0.72), rnd.uniform(0.32, 0.55), rnd.uniform(-0.3, 0.3)) for i in range(k)]
    lost = [rnd.random() < gaps for _ in range(k)]
    tris, seg = [], []
    if wall:
        rows = []
        n = k * m
        for i in range(n):
            u = i / m
            j, f = int(u) % k, u - int(u)
            up = wall + (fin[j][0] - wall) * 0.55 * max(0, 1 - abs(f - 0.5) * 2 / 0.75) ** 1.4
            a = TAU * i / n
            c, s = cos(a), sin(a)
            r = lambda y: 0.42 + 0.42 * y ** 1.6
            rows.append([(c * r(0), 0, s * r(0)), (c * r(up * 0.5), up * 0.5, s * r(up * 0.5)), (c * r(up), up, s * r(up)), (c * (r(up * 0.5) - 0.07), up * 0.5, s * (r(up * 0.5) - 0.07)), (c * (r(0) - 0.09), 0, s * (r(0) - 0.09))])
        tris += skin(rows, close=True)
    for j, (h, out, skew) in enumerate(fin):
        if lost[j]:
            continue
        a = TAU * (j + 0.5) / k
        rows = []
        for t, w in ((0.0 if not wall else 0.25, 1.0), (0.45, 0.8), (0.7, 0.42), (0.88, 0.3), (1.0, 0.0)):
            y, b = h * t, a + skew * t * t * 0.5
            r = 0.4 + (0.3 + out) * t ** 1.7
            c, s = cos(b), sin(b)
            ww, d = 0.13 * thin * w, 0.06 * thin * w
            rows.append([(c * r - s * ww, y, s * r + c * ww), (c * (r + d), y - d * 0.4, s * (r + d)), (c * r + s * ww, y, s * r - c * ww), (c * (r - d), y + d * 0.2, s * (r - d))])
        tris += skin(rows)
        b = a + skew * 0.6
        r = 0.72 + out
        tris += dot((cos(b) * r, h * 1.06, sin(b) * r), 0.05 + 0.035 * thin * rnd.uniform(0.6, 1.2))
        if j % 2:
            seg.append((cos(a) * 0.42, 0, sin(a) * 0.42, cos(b) * r, h, sin(b) * r, 0.2 * thin, 0.1))
    add(name, tris, simple=seg)


splash("splash1", 4, 11, 0.36, 1.0)
splash("splash2", 9, 11, 0.16, 0.7)
splash("splash3", 14, 11, 0, 0.42, 0.25)


# ------------------------------------------------------------- МОЛНИЯ: ломаная из нуля в -Z, размах 1. halo: та же ломаная, толще
def bolt(k, seed):
    rnd = random.Random(seed)
    n = 9
    pts = [(0, 0, 0)]
    for i in range(1, n):
        a = rnd.uniform(0, TAU)
        r = rnd.uniform(0.25, 0.5) * (1 if i % 2 else 0.55)
        pts.append((cos(a) * r, sin(a) * r, -(i + rnd.uniform(-0.3, 0.3)) / n))
    pts.append((0, 0, -1))
    twigs = []
    for i in (2, 4, 6):
        p = pts[i]
        a, line = rnd.uniform(0, TAU), [p]
        for j in range(3):
            p = (p[0] + cos(a) * rnd.uniform(0.35, 0.7), p[1] + sin(a) * rnd.uniform(0.35, 0.7), p[2] - rnd.uniform(0.03, 0.07))
            a += rnd.uniform(-0.9, 0.9)
            line.append(p)
        twigs.append(line)
    for name, fat in (("bolt", 0.13), ("halo", 0.3)):
        tris = []
        for q, line in enumerate([pts] + twigs):
            rows = []
            for i, p in enumerate(line):
                u = i / (len(line) - 1)
                r = fat * (1 - 0.35 * u if q == 0 else 0.55 * (1 - u))
                rows.append([(p[0] + cos(TAU * j / 5) * r, p[1] + sin(TAU * j / 5) * r, p[2]) for j in range(5)])
            tris += skin(rows)
        add(f"{name}{k}", tris, simple=[(*pts[i], *pts[i + 1], fat * 2, fat * 2) for i in range(n)])


for k, seed in enumerate((3, 12, 21)):
    bolt(k + 1, seed)


# ------------------------------------------------------------- ЛЕНТА: вода закручена вокруг оси Y, концы острые
def swirl(name, turns, y1, fat, r0=1.0, r1=1.0, n=44):
    rows, seg = [], []
    P = lambda u: (cos(u * turns * TAU) * (r0 + (r1 - r0) * u), y1 * u, sin(u * turns * TAU) * (r0 + (r1 - r0) * u))
    for i in range(n + 1):
        u = i / n
        w = fat * max(0, sin(PI * min(1, u * 1.02))) ** 0.7 * (1 + 0.18 * sin(u * 31))
        c, s = cos(u * turns * TAU), sin(u * turns * TAU)
        x, y, z = P(u)
        rows.append([(x, y - w, z), (x + c * w * 0.3, y, z + s * w * 0.3), (x, y + w, z), (x - c * w * 0.3, y, z - s * w * 0.3)])
    m = 12
    for i in range(m):
        seg.append((*P(i / m), *P((i + 1) / m), 0.08, fat * 1.4))
    add(name, skin(rows, caps=False), simple=seg)


swirl("swirl1", 1.35, 0.7, 0.17)
swirl("swirl2", 1.7, 0.12, 0.1, 1.0, 0.25)


# ------------------------------------------------------------- СТОЛБ ВОДЫ: высота 1, внизу юбка, вверху раструб, бока жгутами
def jet(name, seed, twist):
    rows = []
    prof = [(0, 0.62), (0.06, 0.34), (0.2, 0.22), (0.45, 0.19), (0.7, 0.22), (0.88, 0.34), (0.97, 0.52), (1.0, 0.3)]
    for y, r in prof:
        rows.append([(cos(TAU * j / 20) * r * (1 + 0.16 * cos(5 * TAU * j / 20 + y * twist + seed)), y, sin(TAU * j / 20) * r * (1 + 0.16 * cos(5 * TAU * j / 20 + y * twist + seed))) for j in range(20)])
    add(name, skin(rows), simple=[(0, 0, 0, 0, 1, 0, 0.42, 0.42), (-0.4, 0.05, 0, 0.4, 0.05, 0, 0.7, 0.1), (-0.4, 0.95, 0, 0.4, 0.95, 0, 0.7, 0.1)])


jet("jet1", 0, 5.0)
jet("jet2", 1.9, 6.5)


# ------------------------------------------------------------- ГЛАДЬ ВОДЫ: круг радиуса 1 с кругами на воде. Край рваный
def pool(name, seed, waves):
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, TAU) for _ in range(4)]
    n, rs = 40, [0.001, 0.14, 0.24, 0.36, 0.46, 0.58, 0.68, 0.8, 0.9, 1.0]
    edge = lambda a: 1 + 0.05 * sin(5 * a + ph[0]) + 0.05 * sin(8 * a + ph[1]) + 0.03 * sin(13 * a + ph[2])
    top, low = [], []
    for i, r in enumerate(rs):
        y = waves * cos(i * PI) * (1 - r * 0.5)
        top.append([(cos(TAU * j / n) * r * edge(TAU * j / n), y, sin(TAU * j / n) * r * edge(TAU * j / n), 0.5 + 0.5 * cos(i * PI)) for j in range(n)])
        low.append([(x, y - waves * 1.2 - 0.02, z, q) for x, y, z, q in top[-1]])
    add(name, skin(top + low[::-1]), "Water", [(cos(PI * j / 6) * 0.95, 0, sin(PI * j / 6) * 0.95, -cos(PI * j / 6) * 0.95, 0, -sin(PI * j / 6) * 0.95, 0.5, 0.04) for j in range(6)])


pool("pool1", 5, 0.03)


# ------------------------------------------------------------- ВОДЯНОЙ ШАР: тяжёлый, мнётся, сверху свет
def orb(name, seed):
    rnd = random.Random(seed)
    lumps = [[rnd.gauss(0, 1) for _ in range(3)] for _ in range(5)]

    def push(p):
        w = 1 + 0.035 * sum(sin(2.6 * sum(a * b for a, b in zip(p, q)) + i) for i, q in enumerate(lumps))
        ring = 0.5 + 0.5 * sin(p[1] * 7 + 2.2 * sin(math.atan2(p[2], p[0]) * 2 + seed))
        return (p[0] * w / 2, p[1] * w / 2, p[2] * w / 2, max(0, min(1, 0.3 + 0.45 * p[1] + 0.4 * ring)))
    add(name, sphere(push, 3), "Water", [(0, -0.4, 0, 0, 0.4, 0, 0.8, 0.8)])


orb("orb1", 3)

flush("FxWaterMesh", "вода и гроза")


# ============================================================= САД (Bramble): цветы, корни, туннель в воздухе
def petal_rows(a, r0, l, w, rise, curl, n=6, thick=0.035, cup=0.35):
    """лепесток от середины наружу: rise: насколько поднят, curl: загиб кончика вниз. Возвращает замкнутую оболочку"""
    ca, sa = cos(a), sin(a)
    rows = []
    for i in range(n + 1):
        u = i / n
        out = r0 + l * (sin(min(1, u) * rise * 0.0) + u * cos(rise * (1 - u * 0.4)))
        y = l * u * sin(rise * (1 - u * 0.4)) - curl * u ** 3
        half = w * max(0.02, sin(PI * min(0.98, 0.12 + u * 0.88)) ** 0.75)
        shade = 0.35 + 0.65 * u
        ring = []
        for s, dy in ((-1, 0), (-0.5, -thick), (0, -thick * 1.4), (0.5, -thick), (1, 0), (0.5, thick * 0.6), (0, thick * 0.4), (-0.5, thick * 0.6)):
            x, yy = half * s, y + dy + cup * half * s * s
            ring.append((ca * out - sa * x, yy, sa * out + ca * x, shade if dy <= 0 else min(1, shade + 0.15)))
        rows.append(ring)
    return skin(rows)


PAINTS["Bloom"] = ("FFFFFF", "9A3F6A")
PAINTS["Bark"] = ("FFFFFF", "54483C")


def bloom(name, rows, seed):
    rnd = random.Random(seed)
    tris, seg = [], []
    for n, r0, l, w, rise, curl, ph in rows:
        for i in range(n):
            a = TAU * (i + ph) / n
            k = rnd.uniform(0.9, 1.08)
            tris += petal_rows(a, r0, l * k, w, rise + rnd.uniform(-0.06, 0.06), curl)
            e = r0 + l * cos(rise * 0.8)
            seg.append((cos(a) * r0, 0.02, sin(a) * r0, cos(a) * e, l * sin(rise * 0.8) - curl, sin(a) * e, w * 1.7, 0.06))
    add(name, tris, "Bloom", seg)


# бутон, раскрытый цветок, перезрелый (лепестки отогнуты вниз)
bloom("bloom1", [(5, 0.06, 0.95, 0.3, 1.32, -0.12, 0), (5, 0.03, 0.85, 0.26, 1.42, -0.1, 0.5)], 3)
bloom("bloom2", [(8, 0.1, 0.9, 0.3, 0.42, 0.1, 0), (6, 0.06, 0.62, 0.22, 0.95, 0.0, 0.5)], 4)
bloom("bloom3", [(8, 0.12, 0.95, 0.28, 0.12, 0.3, 0), (6, 0.08, 0.6, 0.2, 0.5, 0.05, 0.5)], 5)
add("petal1", [tuple((p[0] - 0.5, p[1], p[2], p[3]) for p in t) for t in petal_rows(0, 0, 1, 0.3, 0.3, 0.25)], "Bloom", [(-0.4, 0, 0, 0.4, 0, 0, 0.5, 0.06)])


# сердцевина: купол и тычинки, светится
def heart():
    tris = sphere(lambda p: (p[0] * 0.24, p[1] * 0.16 + 0.1, p[2] * 0.24), 1)
    for i in range(9):
        a = TAU * i / 9
        rows = []
        for t, r in ((0, 0.03), (0.6, 0.022), (0.85, 0.055), (1, 0.0)):
            c = (cos(a) * (0.14 + 0.3 * t), 0.12 + 0.42 * t - 0.1 * t * t, sin(a) * (0.14 + 0.3 * t))
            rows.append([(c[0] + r * cos(a + PI / 2) * cos(TAU * j / 5), c[1] + r * sin(TAU * j / 5), c[2] + r * sin(a + PI / 2) * cos(TAU * j / 5)) for j in range(5)])
        tris += skin(rows)
    add("heart1", tris, simple=[(0, 0, 0, 0, 0.3, 0, 0.45, 0.45)])


heart()


# корень: выныривает из земли в нуле, горбами ползёт в -Z, конец ныряет вниз. Длина 1, с шипами
def root(name, seed, humps):
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    line = lambda u: (sin(u * 7 + ph) * 0.05 * min(1, u * 5) , abs(sin(u * PI * humps)) ** 0.8 * (0.13 - 0.05 * u) - 0.02 - 0.05 * max(0, u - 0.94) * 8, -u)
    fat = lambda u: (0.075 * (1 - u) + 0.022) * (1 + 0.16 * sin(u * 34 + ph)) * (0.2 if u > 0.985 else 1)
    n, m = 34, 7
    rows = []
    for i in range(n + 1):
        u = i / n
        c, r = line(u), fat(u)
        rows.append([(c[0] + cos(TAU * j / m + u * 9) * r * (1.25 if j % 3 == 0 else 0.92), c[1] + sin(TAU * j / m + u * 9) * r * (1.25 if j % 3 == 0 else 0.92), c[2], 0.35 + 0.65 * (sin(TAU * j / m + u * 9) * 0.5 + 0.5)) for j in range(m)])
    tris = skin(rows)
    for i in range(9):
        u = 0.08 + i * 0.095
        c, r = line(u), fat(u)
        a = rnd.uniform(0.35, PI - 0.35)
        d = (cos(a), sin(a))
        L = r * rnd.uniform(1.6, 2.4)
        base = [(c[0] + d[0] * r * 0.7 + cos(TAU * j / 4) * r * 0.42 * d[1], c[1] + d[1] * r * 0.7 - cos(TAU * j / 4) * r * 0.42 * d[0], c[2] + sin(TAU * j / 4) * r * 0.42, 0.8) for j in range(4)]
        tip = (c[0] + d[0] * (r + L), c[1] + d[1] * (r + L), c[2] - L * 0.5, 1.0)
        tris += skin([base, [tip] * 4])
    seg = []
    for i in range(6):
        a, b = line(i / 6), line((i + 1) / 6)
        seg.append((*a, *b, fat(i / 6) * 2, fat(i / 6) * 2))
    add(name, tris, "Bark", seg)


root("root1", 2, 3)
root("root2", 7, 2)


# ------------------------------------------------------------- туннель: остриё в нуле, рваный раструб назад, в +Z
def cone(name, seed, n, tail, gaps=0.0):
    rnd = random.Random(seed)
    tris, seg = [], []
    lens = [tail * rnd.uniform(0.6, 1) if i % 2 else tail * rnd.uniform(0.25, 0.5) for i in range(n)]
    prof = lambda z: 0.5 * min(1, max(0, z + 0.02)) ** 0.62
    for i in range(n):
        if rnd.random() < gaps:
            continue
        a0, a1 = TAU * i / n, TAU * (i + 1) / n
        rows = []
        for t in (0, 0.25, 0.55, 0.8, 1):
            z = 0.02 + (0.98 * lens[i]) * t
            w = (1 - t ** 2.2) * 0.5 + 0.004
            am = (a0 + a1) / 2 + t * 0.5
            r, th = prof(z), 0.05 * (1 - t) + 0.006
            p = lambda s, q: (cos(am + (a1 - a0) * w * s) * (r - q), sin(am + (a1 - a0) * w * s) * (r - q), z)
            rows.append([p(-1, 0), p(1, 0), p(1, th), p(-1, th)])
        tris += skin(rows)
        if i % 2:
            am = (a0 + a1) / 2
            e = prof(lens[i])
            seg.append((cos(am) * 0.08, sin(am) * 0.08, 0.03, cos(am + 0.4) * e, sin(am + 0.4) * e, lens[i], 0.12, 0.04))
    add(name, tris, simple=seg)


cone("cone1", 3, 14, 1.0)
cone("cone2", 8, 14, 1.0, 0.45)


# рваное кольцо в воздухе: лежит в XY, хвосты тянутся в +Z
def hoop(name, seed, n, wisps):
    rnd = random.Random(seed)
    rows, seg = [], []
    for i in range(n):
        a = TAU * i / n
        f = 0.05 + 0.035 * sin(i * 1.9 + seed) + rnd.uniform(-0.01, 0.01)
        tail = 0.55 * rnd.uniform(0.5, 1) if wisps and i % 4 == 0 else 0.1
        c, s = cos(a), sin(a)
        rows.append([(c * (1 + f), s * (1 + f), 0), (c, s, -f * 1.4), (c * (1 - f), s * (1 - f), 0), (c * (1 - tail * 0.2), s * (1 - tail * 0.2), tail)])
        if i % (n // 10) == 0:
            b = a + TAU / 10
            seg.append((c, s, 0, cos(b), sin(b), 0, 0.12, 0.12))
    add(name, skin(rows, close=True), simple=seg)


hoop("hoop1", 2, 40, True)

flush("FxGardenMesh", "цветы, корни и туннель в воздухе")


# ============================================================= РЕЗИНА (Bozzo)
# ------------------------------------------------------------- ПРУЖИНА: длина 1 вдоль -Z, радиус 1. fat: толщина прута вдоль оси (длинной пружине нужен тонкий)
def coil(name, turns, r, fat, n=16):
    rows, seg, m = [], [], round(turns * n)
    for i in range(m + 1):
        u = i / m
        a, big = u * turns * TAU, 1 - 0.55 * max(0, 1 - min(u, 1 - u) * 9)
        c, q = cos(a) * big, sin(a) * big
        row = []
        for j in range(6):
            b = TAU * j / 6
            w = 1 + r * cos(b)
            row.append((c * w, q * w, -u + fat * sin(b), 0.62 + 0.38 * cos(b)))
        rows.append(row)
    for i in range(round(turns * 5)):
        a, b = [(cos(x / 5 * TAU) * 0.95, sin(x / 5 * TAU) * 0.95, -x / 5 / turns) for x in (i, i + 1)]
        seg.append((*a, *b, r * 2, r * 2))
    add(name, skin(rows), simple=seg)


coil("coil1", 9, 0.42, 0.02)
coil("coil2", 5, 0.34, 0.075)


# ------------------------------------------------------------- РУКА: выкрученная резина, длина 1 вдоль -Z, радиус около 1, посередине тоньше
def twist(name, lobes, turns, deep):
    rows = []
    for i in range(29):
        u = i / 28
        w = 1 - 0.34 * sin(PI * u) ** 1.4
        rows.append([(cos(b) * w * (1 + deep * cos(lobes * (b - u * turns * TAU))), sin(b) * w * (1 + deep * cos(lobes * (b - u * turns * TAU))), -u, 0.68 + 0.32 * cos(lobes * (b - u * turns * TAU))) for b in (TAU * j / 18 for j in range(18))])
    add(name, skin(rows), simple=[(0, 0, 0, 0, 0, -1, 1.7, 1.7)])


twist("twist1", 3, 1.6, 0.2)


# ------------------------------------------------------------- БАТУТ: круг радиуса 1, волны высотой 1. Две формы колеблются навстречу друг другу
def ripple(name, sign):
    n, rs = 36, [0.001] + [i / 16 for i in range(1, 17)]
    rows, low = [], []
    for r in rs:
        y = sign * cos(r * PI * 3.5) * (1 - r) ** 0.6 * 0.9
        rows.append([(cos(TAU * j / n) * r, y, sin(TAU * j / n) * r, max(0, min(1, 0.55 + 0.45 * y))) for j in range(n)])
        low.append([(x, y - 0.12, z, q) for x, y, z, q in rows[-1]])
    add(name, skin(rows + low[::-1]), simple=[(cos(TAU * j / 10) * r, sign * h, sin(TAU * j / 10) * r, cos(TAU * (j + 1) / 10) * r, sign * h, sin(TAU * (j + 1) / 10) * r, 0.26, 0.2) for r, h in ((0.3, -0.6), (0.6, 0.5), (0.88, -0.2)) for j in range(10)])


ripple("ripple1", 1)
ripple("ripple2", -1)


# ------------------------------------------------------------- ОТПЕЧАТКИ: ступня (тень и след) и костяшки. Лежат в XZ, перёд -Z, длина 2
def oval(cx, cz, rx, rz, n=14, wob=0.0):
    return [(cx + cos(TAU * j / n) * rx * (1 + wob * sin(3 * TAU * j / n)), cz + sin(TAU * j / n) * rz) for j in range(n)]


def stamp(name, spots, simple):
    tris = []
    for pts in spots:
        top, low = [(x, 0.5, z, 1.0) for x, z in pts], [(x, -0.5, z, 0.8) for x, z in pts]
        tris += skin([low, top])
    add(name, tris, simple=simple)


FOOT = []
for i in range(26):
    a = TAU * i / 26
    z = sin(a) * 0.82 + 0.16
    FOOT.append((cos(a) * (0.44 - 0.12 * sin(a) - 0.1 * max(0, 1 - abs(z - 0.25) * 2.2)), z))
stamp("sole1", [FOOT] + [oval(x, z, r, r * 1.2, 10) for x, z, r in ((0.3, -0.86, 0.17), (0.07, -0.9, 0.12), (-0.12, -0.84, 0.11), (-0.28, -0.74, 0.1), (-0.41, -0.6, 0.085))], [(0, 0, 0.95, 0, 0, -0.65, 0.8, 0.8), (-0.4, 0, -0.75, 0.4, 0, -0.85, 0.25, 0.8)])
stamp("knuckle1", [oval(x, z, 0.23, 0.36, 12, 0.06) for x, z in ((-0.75, -0.2), (-0.25, -0.32), (0.25, -0.32), (0.75, -0.2))] + [oval(0.15, 0.5, 0.62, 0.22, 14, 0.05)], [(-0.95, 0, -0.27, 0.95, 0, -0.27, 0.7, 0.8), (-0.4, 0, 0.5, 0.7, 0, 0.5, 0.4, 0.8)])


# ------------------------------------------------------------- КОМИКСНЫЙ УДАР: рваная звезда в плоскости XY, смотрит в -Z, радиус 1
def pow_(name, seed, k, low, tail):
    rnd = random.Random(seed)
    pts = []
    for i in range(k):
        a, r = TAU * (i + rnd.uniform(-0.14, 0.14)) / k, rnd.uniform(1 - tail, 1)
        d = TAU / k
        pts += [(cos(a) * r, sin(a) * r), (cos(a + d * 0.3) * low * 1.12, sin(a + d * 0.3) * low * 1.12), (cos(a + d * 0.5) * low, sin(a + d * 0.5) * low), (cos(a + d * 0.7) * low * 1.12, sin(a + d * 0.7) * low * 1.12)]
    front = [(x * 0.5, y * 0.5, -0.16, 1.0) for x, y in pts]
    rows = [[(x, y, 0.04, 0.8) for x, y in pts], [(x, y, 0.0, 1.0) for x, y in pts], front]
    add(name, skin(rows), simple=[(0, 0, 0, cos(TAU * j / 8) * 0.95, sin(TAU * j / 8) * 0.95, 0, 0.3, 0.1) for j in range(8)])


pow_("pow1", 3, 13, 0.5, 0.35)
pow_("pow2", 8, 17, 0.62, 0.3)


# ------------------------------------------------------------- ПЛИТА ЗЕМЛИ: скачет на батуте. Размер 1, низ рваный
def slab(name, seed):
    rnd = random.Random(seed)
    k = 7
    a = [TAU * (i + rnd.uniform(-0.25, 0.25)) / k for i in range(k)]
    r = [rnd.uniform(0.46, 0.6) for _ in range(k)]
    ring_ = lambda q, y, s: [(cos(b) * w * q, y + rnd.uniform(-0.05, 0.05) * (y < 0), sin(b) * w * q, s) for b, w in zip(a, r)]
    add(name, skin([ring_(0.35, -0.42, 0.35), ring_(0.8, -0.16, 0.55), ring_(1.0, 0.12, 0.8), ring_(0.94, 0.2, 1.0)]), simple=[(0, 0, -0.45, 0, 0, 0.45, 0.9, 0.35)])


slab("slab1", 1)
slab("slab2", 5)

flush("FxRubberMesh", "пружины, батут, отпечатки, плиты земли")


# ============================================================= ТУШЬ И ВЕТЕР (Tazo)
# ------------------------------------------------------------- МАЗОК: разрез кистью в плоскости XY, от -1 до 1 по X. Собран из волосков, хвост сухой
def stroke(name, seed, k, fat, dry, bow=0.1):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(k):
        v = (i + 0.5) / k * 2 - 1
        a, b = -1 + rnd.uniform(0, 0.12) + 0.1 * abs(v), 1 - rnd.uniform(0, dry) - 0.12 * abs(v)
        y0, w = v * fat * 0.62, fat / k * rnd.uniform(1.0, 1.5)
        rows = []
        for j in range(15):
            u = a + (b - a) * j / 14
            q = max(0.0, 1 - abs(2 * j / 14 - 1) ** 2.2) ** 0.7
            swell = 0.45 + 0.55 * math.exp(-((u + 0.35) / 0.6) ** 2)
            y = bow * (1 - u * u) + y0 * swell * (0.25 + 0.75 * q)
            h, t = w * q * swell + 0.0008, 0.05 * q * (1 - 0.5 * abs(v)) + 0.0008
            rows.append([(u, y - h, 0), (u, y, t), (u, y + h, 0), (u, y, -t)])
        tris += skin(rows)
    for j in range(6):
        u, u2 = -0.95 + j * 0.3, -0.95 + (j + 1) * 0.3
        seg.append((u, bow * (1 - u * u), 0, u2, bow * (1 - u2 * u2), 0, 0.04, fat * 1.5 * (1 - abs(j - 2) * 0.22)))
    add(name, tris, simple=seg)


stroke("stroke1", 2, 5, 0.12, 0.2)
stroke("stroke2", 7, 6, 0.15, 0.7)


# ------------------------------------------------------------- РАЗРЕЗ В ВОЗДУХЕ: длина 1 вдоль -Z, половина высоты 1, края рваные
def rift(name, seed, rag, n=26):
    rnd = random.Random(seed)
    rows, seg = [], []
    for i in range(n + 1):
        u = i / n
        q = sin(PI * u) ** 0.6 if 0 < i < n else 0.001
        a, b = (q * (1 - rag * (rnd.random() if (i + s) % 2 else 0)) for s in (0, 1))
        mid = 0.12 * sin(u * 9 + seed) * q
        rows.append([(0, mid - b, -u), (0.5 * q, mid, -u), (0, mid + a, -u), (-0.5 * q, mid, -u)])
    for i in range(6):
        seg.append((0, 0, -i / 6, 0, 0, -(i + 1) / 6, 0.6, 1.8 * sin(PI * (i + 0.5) / 6)))
    add(name, skin(rows), simple=seg)


rift("rift1", 1, 0.12)
rift("rift2", 4, 0.5)


# ------------------------------------------------------------- ВИХРЬ РАЗРЕЗОВ: серпы закручены к центру, лежит в XZ, радиус 1
def whirl(name, k, turns, seed):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(k):
        a0, far = TAU * i / k + rnd.uniform(-0.15, 0.15), rnd.uniform(0.85, 1)
        rows = []
        for j in range(17):
            u = j / 16
            r, a = far * (0.16 + 0.84 * u), a0 + u * turns * TAU
            q = sin(PI * min(1, 0.02 + u * 0.98)) ** 0.8
            w, y = 0.11 * q * (0.5 + u), 0.1 * (1 - u) * (i % 2 * 2 - 1) + 0.06 * sin(a * 2)
            c, s = cos(a), sin(a)
            rows.append([((r - w) * c, y, (r - w) * s), (r * c, y + 0.04 * q + 0.001, r * s), ((r + w) * c, y, (r + w) * s), (r * c, y - 0.04 * q - 0.001, r * s)])
            if j % 4 == 0 and j:
                seg.append((*last, r * c, y, r * s, 0.16, 0.05))
            if j % 4 == 0:
                last = (r * c, y, r * s)
        tris += skin(rows)
    add(name, tris, simple=seg)


whirl("whirl1", 5, 0.55, 3)
whirl("whirl2", 4, 0.8, 9)

flush("FxInkMesh", "мазки туши, разрез в воздухе, вихрь")


# ============================================================= ОГОНЬ RUKKO
def loft(path, prof, out=None, k=5, flat=0.45, n=8):
    """язык вдоль кривой. path(u) -> точка, prof(u) -> полуширина, out(u): нормаль листа, flat: толщина долей ширины"""
    rows = []
    for i in range(n + 1):
        u = i / n
        p, q = path(max(0, u - 0.02)), path(min(1, u + 0.02))
        t = [b - a for a, b in zip(p, q)]
        m = math.sqrt(sum(c * c for c in t)) or 1
        t = [c / m for c in t]
        o = out(u) if out else (0, 0, 1)
        d = sum(a * b for a, b in zip(o, t))
        o = [a - b * d for a, b in zip(o, t)]
        m = math.sqrt(sum(c * c for c in o)) or 1
        o = [c / m for c in o]
        s = (t[1] * o[2] - t[2] * o[1], t[2] * o[0] - t[0] * o[2], t[0] * o[1] - t[1] * o[0])
        w = max(0.0005, prof(u))
        c = path(u)
        rows.append([tuple(c[a] + s[a] * w * cos(TAU * j / k) + o[a] * w * flat * sin(TAU * j / k) for a in range(3)) for j in range(k)])
    return skin(rows)


# толщина языка: пузо внизу, острый кончик
belly = lambda u, w: w * (sin(PI * min(1, 0.2 + u * 0.8)) ** 0.8) * (1 - 0.25 * u)


# ------------------------------------------------------------- ЯЗЫК ПЛАМЕНИ: растёт вверх от нуля, кончик загнут, сбоку язычки поменьше
def lick(name, seed, k):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(k):
        side = 0 if i == 0 else (-1) ** i
        h = 1 if i == 0 else rnd.uniform(0.42, 0.68)
        x0, ph, turn = side * 0.12, rnd.uniform(0, TAU), rnd.uniform(0, 0.7) * (i > 0)
        amp = 0.1 * h
        def path(u, x0=x0, h=h, ph=ph, side=side, amp=amp, turn=turn):
            x = x0 + side * 0.2 * u ** 1.3 + amp * (sin(u * 5.2 + ph) - sin(ph)) * u ** 0.7
            return (x * cos(turn), h * u - 0.03, x * sin(turn) + 0.05 * i)
        tris += loft(path, lambda u, h=h: belly(u, 0.17 * h ** 0.8), flat=0.6)
        a, b = path(0.1), path(0.9)
        seg.append((*a, *b, 0.2 * h, 0.2 * h))
    add(name, tris, simple=seg)


lick("lick1", 2, 3)
lick("lick2", 8, 2)
lick("lick3", 13, 4)


# ------------------------------------------------------------- ОГНЕННОЕ КОЛЕСО: в XZ, радиус 1, крутится в +угол, пламя сдувает назад и в стороны
def wheel(name, n, fat, long, seed):
    rnd = random.Random(seed)
    m, rows = 40, []
    for j in range(m):
        a = TAU * j / m
        w = fat * (1 + 0.25 * sin(a * 5))
        rows.append([((0.8 + dr * w) * cos(a), dy * w, (0.8 + dr * w) * sin(a)) for dr, dy in ((-1, 0), (0, -0.8), (1, 0), (0, 0.8))])
    tris, seg = skin(rows, close=True), []
    for i in range(n):
        a0, l, up = TAU * i / n + rnd.uniform(-0.08, 0.08), long * rnd.uniform(0.6, 1.15), rnd.uniform(0.1, 0.34) * (-1) ** i
        path = lambda u, a0=a0, l=l, up=up: ((0.8 + 0.34 * l * u ** 1.5) * cos(a0 - l * u), up * l * u ** 1.3, (0.8 + 0.34 * l * u ** 1.5) * sin(a0 - l * u))
        tris += loft(path, lambda u: belly(u, fat * 1.25), out=lambda u: (0, 1, 0), flat=0.7)
        if i % 2:
            seg.append((*path(0), *path(0.8), fat * 2, fat))
    for j in range(12):
        a, b = TAU * j / 12, TAU * (j + 1) / 12
        seg.append((0.8 * cos(a), 0, 0.8 * sin(a), 0.8 * cos(b), 0, 0.8 * sin(b), fat * 2, fat * 2))
    add(name, tris, simple=seg)


wheel("wheel1", 15, 0.11, 0.95, 3)
wheel("wheel2", 11, 0.05, 0.7, 6)


# ------------------------------------------------------------- ОГНЕННЫЙ ЦВЕТОК: лепестки-языки от середины наружу и вверх, радиус и высота около 1
def fleur(name, sets, seed):
    rnd = random.Random(seed)
    tris, seg = [], []
    for n, far, tall, w, ph in sets:
        for i in range(n):
            a = TAU * (i + ph) / n + rnd.uniform(-0.07, 0.07)
            f, h, bend = far * rnd.uniform(0.88, 1.08), tall * rnd.uniform(0.85, 1.15), rnd.choice((-1, 1)) * 0.16
            def path(u, a=a, f=f, h=h, bend=bend):
                r, t = 0.05 + f * (0.25 * u + 0.75 * u ** 1.8), a + bend * sin(u * 4.6) * u
                return (cos(t) * r, h * sin(u * 1.9) / sin(1.57) * (1 - 0.18 * u ** 3), sin(t) * r)
            tris += loft(path, lambda u, w=w: belly(u, w), out=lambda u, a=a: (cos(a) * 0.8, 0.6, sin(a) * 0.8), flat=0.3)
            for q in (0, 0.5):
                seg.append((*path(q), *path(q + 0.5), w * (1.7 - q), w * 0.7))
    add(name, tris, simple=seg)


fleur("fleur1", [(9, 1.0, 0.5, 0.21, 0), (7, 0.62, 0.85, 0.18, 0.5)], 4)
fleur("fleur2", [(8, 0.72, 0.62, 0.13, 0.25), (5, 0.32, 1.0, 0.13, 0)], 9)


# ------------------------------------------------------------- ЛЕНТА ОГНЯ: виток вокруг Y, радиус 1, верхний край языками, концы острые
def sash(name, turns, y1, w, teeth, seed):
    rnd = random.Random(seed)
    n, rows, seg = 64, [], []
    tall = [rnd.uniform(0.6, 1.5) for _ in range(teeth + 2)]
    for i in range(n + 1):
        u = i / n
        a, q = u * turns * TAU, max(0.004, sin(PI * u)) ** 0.75
        saw = u * teeth
        top = w * q * (0.45 + tall[int(saw)] * (1 - saw % 1) ** 1.6)     # зубья сдувает назад
        low = w * q * 0.8 * (1 + 0.2 * sin(u * 17))
        y, r = y1 * u, 1 + 0.05 * sin(u * 9)
        c, s, f = cos(a), sin(a), 0.075 * q
        rows.append([(c * r, y - low, s * r), (c * (r + f), y, s * (r + f)), (c * (r + 0.05), y + top, s * (r + 0.05)), (c * (r - f), y, s * (r - f))])
    for i in range(12):
        a, b = i / 12, (i + 1) / 12
        seg.append((cos(a * turns * TAU), y1 * a, sin(a * turns * TAU), cos(b * turns * TAU), y1 * b, sin(b * turns * TAU), 0.12, w * 2 * sin(PI * (i + 0.5) / 12)))
    add(name, skin(rows), simple=seg)


sash("sash1", 0.95, 0.42, 0.16, 11, 5)
sash("sash2", 0.6, 0.3, 0.09, 7, 11)


# ------------------------------------------------------------- ЗАНАВЕС: половина воронки, выпуклой стороной в +Z. Низ у нуля уже, верх рваный
def veil(name, seed):
    rnd = random.Random(seed)
    m = 30
    tops = [0.86 + (0.3 * rnd.random() if j % 2 else -0.12 * rnd.random()) for j in range(m + 1)]
    outer, inner = [], []
    for i in range(7):
        v = i / 6
        ro, ri = [], []
        for j in range(m + 1):
            a = PI * j / m
            y = v * tops[j] * (0.35 + 0.65 * sin(a) ** 0.6)
            r = 0.34 + 0.6 * v ** 1.3
            ro.append((cos(a) * r, y, sin(a) * r * 0.8))
            ri.append((cos(a) * (r - 0.03), y, sin(a) * (r - 0.03) * 0.8))
        rows = ro + ri[::-1]
        outer.append(rows)
    add(name, skin(outer), simple=[(cos(PI * (j + 0.5) / 8) * 0.6, 0.45, sin(PI * (j + 0.5) / 8) * 0.5, cos(PI * (j + 0.5) / 8) * 0.62, 0.5, sin(PI * (j + 0.5) / 8) * 0.5, 0.3, 0.9) for j in range(8)])


veil("veil1", 3)


# ------------------------------------------------------------- КОРОНА СОЛНЦА: лучи-языки по кругу в плоскости XY, радиус диска 1
def corona(name, n, w, short, long, seed):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(n):
        a, l, bend = TAU * i / n + rnd.uniform(-0.06, 0.06), rnd.uniform(short, long) * (1.35 if i % 4 == 0 else 0.8), rnd.uniform(0.1, 0.35)
        def path(u, a=a, l=l, bend=bend):
            r, t = 0.86 + l * u, a + bend * sin(u * 3.4) * l
            return (cos(t) * r, sin(t) * r, 0.12 * sin(u * 5 + a * 3) * l)
        tris += loft(path, lambda u: belly(u, w), flat=0.8)
        if i % 2 == 0:
            seg.append((*path(0), *path(0.9), w * 2, w * 2))
    add(name, tris, simple=seg)


corona("corona1", 24, 0.16, 0.32, 0.8, 2)
corona("corona2", 17, 0.09, 0.4, 1.1, 7)


# ------------------------------------------------------------- ДУГА: петля огня встаёт из земли и падает обратно. Концы в (+-0.5, 0), высота 1
def prom(name, seed):
    tris, seg = [], []
    for q in (0, 1):
        def path(u, q=q):
            a = PI * u
            return (-0.5 * cos(a) * (1 - 0.18 * q), sin(a) ** 0.8 * (1 - 0.2 * q) - 0.03, 0.1 * sin(a * 3 + q * 2 + seed) * sin(a))
        tris += loft(path, lambda u, q=q: (0.075 - 0.03 * q) * (0.5 + 0.9 * (1 - u) * sin(PI * min(1, u + 0.15))) * (1 if u < 0.92 else 0.4), flat=0.9)
        if q == 0:
            for i in range(6):
                seg.append((*path(i / 6), *path((i + 1) / 6), 0.12, 0.12))
    add(name, tris, simple=seg)


prom("prom1", 1)


# ------------------------------------------------------------- ПОВЕРХНОСТЬ СОЛНЦА: рваные полосы вокруг шара радиуса 0.5
def plasma(name, seed):
    rnd = random.Random(seed)
    tris, seg = [], []
    for i in range(9):
        lat, a0, l = -1.15 + 2.3 * i / 8, rnd.uniform(0, TAU), rnd.uniform(1.6, 3.4)
        def path(u, lat=lat, a0=a0, l=l, ph=rnd.uniform(0, TAU)):
            la, a = lat + 0.16 * sin(u * 7 + ph), a0 + l * u
            return (0.51 * cos(la) * cos(a), 0.51 * sin(la), 0.51 * cos(la) * sin(a))
        tris += loft(path, lambda u: 0.07 * sin(PI * min(1, u + 0.02)) ** 0.6 * (1 + 0.3 * sin(u * 19)), out=path, flat=0.4)
        seg.append((*path(0.2), *path(0.8), 0.1, 0.1))
    add(name, tris, simple=seg)


plasma("plasma1", 5)
add("ball1", sphere(lambda p: tuple(c * 0.5 for c in p[:3]), 2), simple=[(0, -0.4, 0, 0, 0.4, 0, 0.8, 0.8)])

flush("FxFireMesh", "языки огня, колесо, цветок, ленты вихря, солнца")


# ============================================================= МАГМА BRANNOK: каменная корка плитами, под ней светится лава
def plated(surface, seeds, gap, thick, seed, drop=0.0, times=2, keep=None):
    """корка на теле surface(p на единичной сфере) -> точка. Плиты по ближайшему зерну, между ними щели. drop: доля плит, которых нет"""
    rnd = random.Random(seed)
    pts = []
    for i in range(seeds):
        y = 1 - 2 * (i + 0.5) / seeds
        a, r = i * 2.39996 + rnd.uniform(-0.4, 0.4), math.sqrt(1 - y * y)
        pts.append((cos(a) * r, y, sin(a) * r))
    gone = {i for i in range(seeds) if rnd.random() < drop}
    cells = {}
    for t in sphere(lambda p: tuple(p[:3]), times):
        c = [sum(v[k] for v in t) / 3 for k in range(3)]
        i = max(range(seeds), key=lambda q: sum(a * b for a, b in zip(pts[q], c)))
        if i not in gone and (not keep or keep(c)):
            cells.setdefault(i, []).append(t)
    out, seg = [], []
    for i, tris in cells.items():
        mid = [sum(v[k] for t in tris for v in t) / (3 * len(tris)) for k in range(3)]
        lift = 1 + thick * rnd.uniform(0.6, 1.5)
        P = lambda v, h: tuple(c * h for c in surface(tuple(m + (a - m) * (1 - gap) for a, m in zip(v, mid))))
        edges = {}
        key = lambda v: tuple(round(c, 4) for c in v)
        for t in tris:
            out.append(tuple(P(v, lift) for v in t))
            out.append(tuple(P(v, 0.9) for v in t[::-1]))
            for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                e = (key(a), key(b))
                if e[::-1] in edges:
                    del edges[e[::-1]]
                else:
                    edges[e] = (a, b)
        for a, b in edges.values():
            out += [(P(a, 0.9), P(b, 0.9), P(b, lift)), (P(a, 0.9), P(b, lift), P(a, lift))]
        m = surface(tuple(mid))
        seg.append((*(c * 0.8 for c in m), *(c * 1.05 for c in m), 0.42, 0.42))
    return out, seg


def lump(seed, amp=0.12):
    rnd = random.Random(seed)
    q = [[rnd.gauss(0, 1) for _ in range(3)] for _ in range(4)]
    return lambda p: 1 + amp * sum(sin(2.3 * sum(a * b for a, b in zip(p, w)) + i) for i, w in enumerate(q)) / 2


# ------------------------------------------------------------- КОМ: корка целая, треснула, почти облетела. Радиус 0.5
bump = lump(4)
clod = lambda p: tuple(c * 0.5 * bump(p) for c in p)
for i, (gap, gone, th) in enumerate(((0.1, 0, 0.06), (0.24, 0.12, 0.16), (0.38, 0.45, 0.34))):
    tris, seg = plated(clod, 15, gap, th, 7, gone)
    add(f"crust{i + 1}", tris, simple=seg)


# ------------------------------------------------------------- ЛАВОВЫЙ ЗВЕРЬ, смотрит в -Z. Голова: клин с надбровьями
def skull(p, up=1.0):
    x, y, z = p
    k = 0.5 * (1 + 0.55 * max(0, -z) ** 1.5)
    wide = 1 - 0.38 * max(0, -z) + 0.12 * sin(z * 5)
    brow = 0.16 * max(0, y) * math.exp(-((z + 0.15) / 0.3) ** 2) * (abs(x) > 0.22)
    return (x * k * wide * 1.05, max(-0.07, y * 0.42 + brow) * up, z * k * 1.2)


tris, seg = plated(skull, 17, 0.2, 0.09, 3)
for sx in (-1, 1):      # рога назад и вверх
    path = lambda u, sx=sx: (sx * (0.3 + 0.3 * sin(u * 2.2)), 0.16 + 0.5 * u ** 1.4, 0.12 + 0.62 * u - 0.25 * u * u)
    tris += loft(path, lambda u: 0.11 * (1 - u) ** 0.8 + 0.004, flat=0.9)
    seg.append((*path(0), *path(0.9), 0.14, 0.14))
    for z in (-0.72, -0.5, -0.3):       # клыки верхней челюсти
        fang = lambda u, sx=sx, z=z: (sx * (0.2 - z * 0.05 - 0.09 * (z < -0.6)), -0.03 - 0.2 * u, z)
        tris += loft(fang, lambda u: 0.045 * (1 - u) + 0.003, flat=0.9, n=2, k=4)
add("skull1", tris, simple=seg)
tris, seg = plated(lambda p: (skull(p)[0] * 0.86, min(0.05, p[1] * 0.2), skull(p)[2] * 0.95), 9, 0.08, 0.08, 5)
for sx in (-1, 1):
    for z in (-0.74, -0.54, -0.36):
        fang = lambda u, sx=sx, z=z: (sx * (0.17 - 0.08 * (z < -0.6)), 0.03 + 0.17 * u, z)
        tris += loft(fang, lambda u: 0.04 * (1 - u) + 0.003, flat=0.9, n=2, k=4)
add("maw1", tris, simple=seg)
add("face1", sphere(lambda p: tuple(c * 0.93 for c in skull(p)), 2), simple=[(0, 0.02, 0.4, 0, 0.02, -0.8, 0.6, 0.3)])


# звено спины: лавовый горб в корке и каменный гребень. Длина и ширина 1
def hump(p):
    x, y, z = p
    return (x * 0.5, max(0, y) * 0.42 - 0.02, z * 0.56)


tris, seg = plated(hump, 14, 0.24, 0.12, 8, keep=lambda c: c[1] > 0.05)
for i, (x, h, z) in enumerate(((0, 0.62, 0.05), (-0.2, 0.36, 0.16), (0.2, 0.36, -0.08))):
    path = lambda u, x=x, h=h, z=z: (x * (1 + 0.6 * u), 0.3 + h * u, z + 0.34 * u * u)
    tris += loft(path, lambda u, h=h: 0.26 * h * (1 - u) ** 0.7 + 0.004, out=lambda u: (1, 0, 0), flat=0.42, n=5)
    seg.append((*path(0), *path(0.9), 0.1, 0.2))
add("hump1", tris, simple=seg)
add("lard1", sphere(lambda p: (p[0] * 0.48, max(-0.02, p[1] * 0.4), p[2] * 0.6), 2), simple=[(0, 0.1, -0.5, 0, 0.1, 0.5, 0.8, 0.4)])

# лапа: из нуля вперёд, три когтя
tris, seg = [], []
arm = lambda u: (0.1 * sin(u * 3), 0.34 * sin(PI * min(1, u * 1.1)) - 0.06 * u, -u * 0.72)
tris += loft(arm, lambda u: 0.15 + 0.05 * sin(u * 8), flat=0.85, n=7, k=6)
seg.append((*arm(0), *arm(1), 0.3, 0.26))
for x in (-0.16, 0, 0.16):
    claw = lambda u, x=x: (x * (1 + u), 0.1 * sin(PI * u) - 0.02 - 0.05 * u, -0.66 - 0.34 * u)
    tris += loft(claw, lambda u: 0.07 * (1 - u) ** 0.7 + 0.003, flat=0.9, n=4)
    seg.append((*claw(0), *claw(1), 0.07, 0.07))
add("paw1", tris, simple=seg)


# ------------------------------------------------------------- БОРОЗДА: два отвала земли, между ними лава. Вдоль Z, длина 1, ширина 1
rnd = random.Random(12)
tris, seg = [], []
for sx in (-1, 1):
    rows = []
    for i in range(12):
        z, h, w = 0.55 - 1.1 * i / 11, rnd.uniform(0.16, 0.42), rnd.uniform(0.1, 0.17)
        if i in (0, 11):
            h, w = 0.02, 0.05
        x = sx * (0.36 + rnd.uniform(-0.03, 0.03))
        rows.append([(x - w, -0.03, z), (x - sx * w * 0.2, h, z + rnd.uniform(-0.02, 0.02)), (x + w, -0.03, z)][::1])
    tris += skin(rows)
    seg.append((sx * 0.36, 0.08, 0.5, sx * 0.36, 0.08, -0.5, 0.2, 0.26))
add("bank1", tris, simple=seg)
add("vein1", sphere(lambda p: (p[0] * 0.3 * (1 + 0.2 * sin(p[2] * 9)), p[1] * 0.06, p[2] * 0.6), 2), simple=[(0, 0, 0.5, 0, 0, -0.5, 0.6, 0.08)])


# ------------------------------------------------------------- ЖЕРЛО: каменный кратер вверх по Y, высота 1. И лава в нём
def vent():
    r = random.Random(5)
    n = 11
    prof = [(0, 0.5), (0.35, 0.42), (0.72, 0.33), (1.0, 0.31), (0.94, 0.2), (0.5, 0.12)]
    rough = [[r.uniform(0.88, 1.14) for _ in range(n)] for _ in prof]
    rows = [[(cos(TAU * j / n) * q * rough[i][j], y * (1 + 0.12 * (rough[i][j] - 1) * 3 * (i > 1)), sin(TAU * j / n) * q * rough[i][j]) for j in range(n)] for i, (y, q) in enumerate(prof)]
    add("vent1", skin(rows), simple=[(0.3 * cos(a), 0, 0.3 * sin(a), 0.26 * cos(a), 1, 0.26 * sin(a), 0.3, 0.16) for a in (0, 1.26, 2.51, 3.77, 5.03)])
    add("lake1", sphere(lambda p: (p[0] * 0.24, 0.86 + p[1] * 0.1, p[2] * 0.24), 1), simple=[(0, 0.8, 0, 0, 0.92, 0, 0.42, 0.42)])


vent()

flush("FxMagmaMesh", "каменная корка, лавовый зверь, борозда, жерло")


# ============================================================= ГРАВИТАЦИЯ SELKA: гранёный тёмный камень, всё падает внутрь
def rock(seed, sx=1.0, sy=0.8, sz=0.9, times=1):
    r = random.Random(seed)
    seen = {}

    def push(p):
        key = tuple(round(c, 4) for c in p)
        k = seen.setdefault(key, r.uniform(0.74, 1.1))
        return (p[0] * 0.5 * sx * k, p[1] * 0.5 * sy * k, p[2] * 0.5 * sz * k)
    return sphere(push, times)


for i, (sx, sy, sz) in enumerate(((1, 0.8, 0.9), (0.8, 1.1, 0.75), (1.1, 0.6, 0.9))):
    add(f"rock{i + 1}", rock(20 + i, sx, sy, sz), simple=[(0, 0, -0.3 * sz, 0, 0, 0.3 * sz, 0.75 * sx, 0.75 * sy)])


def flat(tris):
    """плоское видно с двух сторон. Две стороны чуть разведены: у детали без толщины игра делит на ноль"""
    up = [tuple((x, 0.004, z) for x, _, z in t) for t in tris]
    low = [tuple((x, -0.004, z) for x, _, z in t) for t in tris]
    face = lambda t: (t[1][2] - t[0][2]) * (t[2][0] - t[0][0]) - (t[1][0] - t[0][0]) * (t[2][2] - t[0][2])
    return [t if face(t) > 0 else (t[0], t[2], t[1]) for t in up] + [t if face(t) < 0 else (t[0], t[2], t[1]) for t in low]




# тонкий диск: дуги разного радиуса, концы острые. Лежит в XZ, радиус 1
def disk(name, arcs):
    tris, seg = [], []
    for a0, a1, r0, r1, w in arcs:
        path = lambda u: (cos(a0 + (a1 - a0) * u) * (r0 + (r1 - r0) * u), 0, sin(a0 + (a1 - a0) * u) * (r0 + (r1 - r0) * u))
        out = lambda u: (0, 1, 0)
        n = int(abs(a1 - a0) * 6) + 3
        tris += loft(path, lambda u: w * sin(PI * min(1, 0.04 + u * 0.96)) ** 0.6, out=out, flat=0.3, n=n, k=4)
        m = max(3, int(abs(a1 - a0) * 1.6))
        seg += [(*path(j / m), *path((j + 1) / m), w * 1.6, 0.03) for j in range(m)]
    add(name, tris, simple=seg)


disk("disk1", ((0, 4.6, 1.0, 0.9, 0.05), (3.4, 6.9, 0.84, 0.94, 0.03), (1.2, 4.1, 1.12, 1.08, 0.018)))
disk("disk2", ((0, 2.3, 1.0, 1.05, 0.02), (2.7, 4.2, 1.02, 0.96, 0.016), (4.6, 6.0, 1.0, 1.03, 0.022)))


# ------------------------------------------------------------- СМЯТАЯ ЗЕМЛЯ: плиты по кругу наклонены ВНУТРЬ, к середине ниже. Радиус 1, высота 1
def pit(name, seed, n, r0, r1, low):
    r = random.Random(seed)
    tris, seg = [], []
    for i in range(n):
        a0, a1 = TAU * (i + r.uniform(0.02, 0.1)) / n, TAU * (i + r.uniform(0.84, 0.98)) / n
        o, h, q = r1 * r.uniform(0.88, 1.1), r.uniform(0.55, 1.0), r0 * r.uniform(0.85, 1.2)
        am = (a0 + a1) / 2
        top = [(cos(a0) * q, low, sin(a0) * q), (cos(a1) * q, low * 0.6, sin(a1) * q), (cos(a1) * o, h * r.uniform(0.7, 1), sin(a1) * o), (cos(am) * o * 1.06, h, sin(am) * o * 1.06), (cos(a0) * o, h * r.uniform(0.6, 1), sin(a0) * o)]
        bot = [(x * 1.09, y - 0.42, z * 1.09) for x, y, z in top]
        tris += skin([bot[::-1], top[::-1]])
        seg.append((cos(am) * q, low, sin(am) * q, cos(am) * o, h * 0.8, sin(am) * o, (a1 - a0) * (q + o) / 2, 0.16))
    add(name, tris, simple=seg)


pit("pit1", 4, 13, 0.62, 1.0, 0.02)
pit("pit2", 7, 9, 0.24, 0.64, -0.02)


# ------------------------------------------------------------- ЛЕТУЧИЙ ОСТРОВ: сверху ровно, y = 0. Радиус 1, глубина 1.5
def isle():
    r = random.Random(17)
    n = 16
    side = [r.uniform(0.86, 1.1) for _ in range(n)]
    prof = [(-0.02, 0.5), (-0.03, 0.97), (-0.2, 1.0), (-0.27, 0.84), (-0.5, 0.88), (-0.6, 0.66), (-0.86, 0.6), (-0.98, 0.38), (-1.26, 0.26), (-1.55, 0.02)]
    rows = []
    for i, (y, q) in enumerate(prof):
        rows.append([(cos(TAU * j / n) * q * (side[j] if i > 0 else 1) * r.uniform(0.92, 1.08), y + (r.uniform(-0.07, 0.07) if i > 1 else 0), sin(TAU * j / n) * q * (side[j] if i > 0 else 1) * r.uniform(0.92, 1.08)) for j in range(n)])
    tris = skin(rows)
    seg = [(0, -0.12, -0.8, 0, -0.12, 0.8, 1.5, 0.24), (0, -0.4, -0.6, 0, -0.4, 0.6, 1.2, 0.35), (0, -0.75, -0.4, 0, -0.75, 0.4, 0.8, 0.4), (0, -1.0, 0, 0, -1.5, 0, 0.4, 0.4)]
    for i in range(8):          # висячие клыки
        a, d, h = i * 2.4, r.uniform(0.35, 0.8), r.uniform(0.35, 0.65)
        top = -0.3 - 0.9 * (0.8 - d)
        path = lambda u, a=a, d=d, h=h, top=top: (cos(a) * d * (1 - 0.15 * u), top - h * u, sin(a) * d * (1 - 0.15 * u))
        tris += loft(path, lambda u: 0.12 * (1 - u) + 0.003, out=lambda u: (1, 0, 0), flat=0.8, n=3)
        seg.append((*path(0), *path(0.9), 0.13, 0.13))
    add("isle1", tris, simple=seg)
    # дёрн сверху с рваным краем
    turf = [[(cos(TAU * j / n) * side[j] * q * (1 + 0.05 * (-1) ** j * e), y - 0.1 * e * (j % 3 == 0), sin(TAU * j / n) * side[j] * q * (1 + 0.05 * (-1) ** j * e)) for j in range(n)] for y, q, e in ((-0.13, 0.99, 1), (-0.02, 1.01, 0), (0.0, 0.9, 0))]
    add("turf1", skin(turf), simple=[(0, -0.04, -0.85, 0, -0.04, 0.85, 1.6, 0.1), (-0.85, -0.05, 0, 0.85, -0.05, 0, 1.1, 0.1)])
    # раскалённые жилы по бокам, сходятся к низу
    tris, seg = [], []
    for i in range(9):
        a, q = TAU * i / 9 + r.uniform(-0.2, 0.2), [r.uniform(-0.16, 0.16) for _ in range(6)]
        R = lambda y: 1.03 - 0.12 * (-y) - 0.42 * y * y if y > -0.9 else max(0.03, 0.62 - (-y - 0.9) * 0.9)
        def path(u, a=a, q=q):
            f = u * 4.99
            j = int(f)
            b = a + (q[j] + (q[j + 1] - q[j]) * (f - j)) * (1 - u)
            y = -0.22 - 1.24 * u
            return (cos(b) * R(y), y, sin(b) * R(y))
        tris += loft(path, lambda u: 0.022 + 0.035 * u * (1 - u) * 4, out=lambda u, a=a: (cos(a), 0, sin(a)), flat=1.0, n=10, k=4)
        seg += [(*path(0), *path(0.45), 0.07, 0.07), (*path(0.45), *path(0.95), 0.07, 0.07)]
    add("seam1", tris, simple=seg)
    # корни свисают с краёв
    tris, seg = [], []
    for i in range(11):
        a, h, s = TAU * i / 11 + r.uniform(-0.2, 0.2), r.uniform(0.5, 1.15), r.uniform(-0.3, 0.3)
        path = lambda u, a=a, h=h, s=s: (cos(a + s * u) * (0.98 + 0.12 * sin(u * 3)), -0.1 - h * u, sin(a + s * u) * (0.98 + 0.12 * sin(u * 3)))
        tris += loft(path, lambda u: 0.034 * (1 - u) + 0.004, out=lambda u, a=a: (cos(a), 0, sin(a)), flat=0.9, n=6, k=4)
        seg.append((*path(0), *path(1), 0.05, 0.05))
    add("fibre1", tris, simple=seg)


isle()

# ------------------------------------------------------------- КРАТЕР от иглы, четыре детали: вал, воронка, трещины со светом, взрыв. Радиус у всех 1, лежат на y = 0
def crater(name, seed, n):
    """вал: рваные плиты встали дыбом и смотрят наружу. К середине пологий скат, снаружи обрыв. Высота самых больших около 0.6"""
    r = random.Random(seed)
    tris, seg = [], []
    cut = [TAU * (i + r.uniform(-0.2, 0.2)) / n for i in range(n)]
    for i in range(n):
        a0, a1 = cut[i] + 0.03, (cut[(i + 1) % n] + (TAU if i == n - 1 else 0)) - 0.03
        am = a0 + (a1 - a0) * r.uniform(0.3, 0.7)
        h = r.uniform(0.42, 0.62) if i % 2 else r.uniform(0.2, 0.34)
        q, o = r.uniform(0.44, 0.54), r.uniform(0.86, 1.04)
        P = lambda a, d, y: (cos(a) * d, y, sin(a) * d)
        low = [P(a0, q, 0.0), P(a1, q, 0.0), P(a1, o * 1.02, 0.0), P(am, o * 1.1, 0.0), P(a0, o * 1.02, 0.0)]
        top = [P(a0, q + 0.02, 0.03), P(a1, q + 0.02, 0.03), P(a1, o * 0.96, h * r.uniform(0.45, 0.7)), P(am, o * 1.12, h), P(a0, o * 0.96, h * r.uniform(0.45, 0.7))]
        tris += skin([low, top])
        seg.append((*P(am, q, 0.02), *P(am, o, h * 0.7), (a1 - a0) * 0.75, 0.12))
    add(name, tris, simple=seg)


crater("crater1", 11, 11)
crater("crater2", 23, 9)


def star(name, seed, rays, r0, r1, wide):
    """плоское пятно с рваным краем: чёрная воронка"""
    r = random.Random(seed)
    pts = []
    for i in range(rays * 2):
        d = r.uniform(*r1) if i % 2 else r.uniform(*r0)
        a = TAU * (i + r.uniform(-0.25, 0.25)) / (rays * 2)
        pts.append((cos(a) * d, 0, sin(a) * d))
    add(name, flat([((0, 0, 0), pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]), simple=wide)


star("hole1", 5, 9, (0.6, 0.7), (0.84, 1.0), [(-0.62, 0, 0, 0.62, 0, 0, 0.8, 0.02), (0, 0, -0.62, 0, 0, 0.62, 0.8, 0.02)])


def web(name, seed, rays, wide):
    """трещины: ровные острые лучи с изломом, у каждого по отростку. Гребень чуть приподнят"""
    r = random.Random(seed)
    tris, seg = [], []

    def crack(x, z, a, l, w, k):
        """клинышек от точки: у начала толще, дальше тоньше"""
        for j in range(k):
            w1 = w * (1 - (j + 1) / k) ** 0.8
            nx, nz = x + cos(a) * l / k, z + sin(a) * l / k
            s, c = sin(a), cos(a)
            A, B, C, D = (x - s * w, 0, z + c * w), (x + s * w, 0, z - c * w), (nx + s * w1, 0, nz - c * w1), (nx - s * w1, 0, nz + c * w1)
            m0, m1 = (x, 0.02, z), (nx, 0.02, nz)
            for t in ((A, m0, m1), (A, m1, D), (B, C, m1), (B, m1, m0)):
                u, v = [q - p for p, q in zip(t[0], t[1])], [q - p for p, q in zip(t[0], t[2])]
                if abs(u[0] * v[2] - u[2] * v[0]) > 1e-9:
                    tris.append(t if u[2] * v[0] - u[0] * v[2] > 0 else (t[0], t[2], t[1]))
            if j == 0:
                seg.append((x, 0, z, nx, 0, nz, w * 1.6, 0.02))
            x, z, w = nx, nz, w1
            yield x, z, a
            a += r.uniform(-0.55, 0.55)

    for i in range(rays):
        a = TAU * (i + r.uniform(-0.2, 0.2)) / rays
        l = r.uniform(0.82, 1.0) if i % 2 else r.uniform(0.55, 0.72)
        for j, (x, z, b) in enumerate(crack(cos(a) * 0.05, sin(a) * 0.05, a, l, wide, 3)):
            if j == 0:
                list(crack(x, z, b + r.choice((-0.8, 0.8)), l * 0.38, wide * 0.5, 2))
    add(name, tris, simple=seg)


web("web1", 3, 7, 0.05)
web("web2", 9, 11, 0.022)


def burst():
    """взрыв: ёж из тонких острых лучей в верхнюю половину. Длины разные, самые длинные почти вверх"""
    r = random.Random(8)
    tris, seg = [], []
    for ring, (up, n, lo, hi) in enumerate(((0.22, 9, 0.6, 0.95), (0.75, 7, 0.7, 1.0), (1.2, 4, 0.75, 1.0))):
        for i in range(n):
            a, e, l = TAU * (i + 0.5 * ring + r.uniform(-0.22, 0.22)) / n, up + r.uniform(-0.12, 0.12), r.uniform(lo, hi)
            d = (cos(a) * cos(e), sin(e), sin(a) * cos(e))
            u = (-sin(a), 0, cos(a))
            v = (d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0])
            w = 0.05
            rows = [[tuple(d[c] * q + (u[c] * cos(TAU * j / 3) + v[c] * sin(TAU * j / 3)) * f for c in range(3)) for j in range(3)] for q, f in ((0.02, w * 0.5), (l * 0.3, w), (l, 0.0008))]
            tris += skin(rows)
            if i % 2 == 0:
                seg.append((0, 0, 0, *[c * l for c in d], 0.05, 0.05))
    add("burst1", tris, simple=seg)


burst()

flush("FxVoidMesh", "камни, кратер, смятая земля, летучий остров")


# ------------------------------------------------------------- SELKA, ВТОРОЙ ФАЙЛ (первый полон)
def halves(faces, n, d):
    """выпуклое тело (список граней) режем плоскостью n*p = d. Отдаёт часть, где n*p < d"""
    side = lambda p: sum(a * b for a, b in zip(n, p)) - d
    out, cut = [], []
    for f in faces:
        q = []
        for a, b in zip(f, f[1:] + f[:1]):
            sa, sb = side(a), side(b)
            if abs(sa) < 1e-9:
                # разрез прошёл ровно по углу: без этой точки в крышке осталась бы дыра
                q.append(a)
                cut.append(a)
                continue
            if sa < 0:
                q.append(a)
            if sa * sb < 0 and abs(sb) >= 1e-9:
                m = tuple(a[c] + (b[c] - a[c]) * sa / (sa - sb) for c in range(3))
                q.append(m)
                cut.append(m)
        if len(q) > 2:
            out.append(q)
    cut = [p for i, p in enumerate(cut) if all(math.dist(p, q) > 1e-7 for q in cut[:i])]
    if len(cut) > 2:
        # крышка: точки среза по кругу
        mid = [sum(p[c] for p in cut) / len(cut) for c in range(3)]
        u = [cut[0][c] - mid[c] for c in range(3)]
        v = (n[1] * u[2] - n[2] * u[1], n[2] * u[0] - n[0] * u[2], n[0] * u[1] - n[1] * u[0])
        dot = lambda p, w: sum((p[c] - mid[c]) * w[c] for c in range(3))
        out.append(sorted(cut, key=lambda p: math.atan2(dot(p, v), dot(p, u))))
    return out


# ------------------------------------------------------------- КАМЕННЫЙ МЕЧ: остриё в нуле, тело вдоль +Z, длина 1, широкая сторона по X. Узкий и прямой, как клинок из трости. Круглая гарда это обод вокруг чёрной точки (z = HEART)
# stone1..22: куски, каждый вокруг своей середины (середины лежат в slots). 1-9 рукоять, муфта и обод гарды, 10-22 лезвие от гарды к острию
# bladecore1: световое лезвие внутри, ноль у гарды, растёт к острию (-Z). swordrim1: ровный светлый контур всего меча
HEART = 0.75
unit3 = lambda v: tuple(c / math.sqrt(sum(q * q for q in v)) for c in v)
tris_of = lambda faces: solid([(f[0], f[i], f[i + 1]) for f in faces for i in range(1, len(f) - 1)])


def box3(x0, x1, y0, y1, z0, z1):
    C = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    return [[C[i] for i in f] for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]

# ------------------------------------------------------------- UNDERTOW THROW: камни, которые сбиваются в куб
# gem1..14: тёсаный куб со стороной 1, расколотый на куски. Ноль у всех в середине куба: поставил все в одно место, и вышел куб.
# cobble1..3: отдельные гранёные камни. flag1..3: плиты земли, верх на y = 0. cube1: гладкий кубик со снятой кромкой
UNIT = lambda v: tuple(c / math.sqrt(sum(q * q for q in v)) for c in v)
BOX6 = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))


def block(x, y0, y1, z):
    C = [(a, b, c) for a in (-x, x) for b in (y0, y1) for c in (-z, z)]
    return [[C[i] for i in f] for f in BOX6]


def mesh(faces):
    return solid([(f[0], f[i], f[i + 1]) for f in faces for i in range(1, len(f) - 1)])


def middle(faces):
    pts = {tuple(round(c, 5) for c in p) for f in faces for p in f}
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3)), pts


def bone(faces):
    """тот же кусок одним бруском, для игры без Mesh API"""
    c, pts = middle(faces)
    d = [max(abs(p[i] - c[i]) for p in pts) * 0.82 for i in range(3)]
    return [(c[0], c[1], c[2] - d[2], c[0], c[1], c[2] + d[2], d[0] * 2, d[1] * 2)]


def gems(n, seed):
    r = random.Random(seed)
    # тёсаный куб: у рёбер и углов сняты неровные куски
    body = block(0.5, -0.5, 0.5, 0.5)
    for _ in range(16):
        v = [r.choice((-1, 1)) * r.uniform(0.55, 1) for _ in range(3)]
        if r.random() < 0.6:
            v[r.randrange(3)] *= 0.12       # это ребро, а не угол
        v = UNIT(v)
        far = sum(abs(c) for c in v) / 2
        body = halves(body, v, far - r.uniform(0.02, 0.07))
    pts = [tuple(r.uniform(-0.5, 0.5) for _ in range(3)) for _ in range(n)]

    def cell(i):
        c = body
        for j, q in enumerate(pts):
            if j != i:
                d = tuple(b - a for a, b in zip(pts[i], q))
                c = halves(c, d, sum(d[k] * (pts[i][k] + q[k]) / 2 for k in range(3)))
        return c
    for _ in range(3):      # куски примерно одного размера
        pts = [middle(cell(i))[0] for i in range(n)]
    for i in range(n):
        c = cell(i)
        m = middle(c)[0]
        q, out = r.uniform(0.93, 0.965), r.uniform(-0.02, 0.05)
        c = [[tuple(m[k] * (1 + out) + (p[k] - m[k]) * q for k in range(3)) for p in f] for f in c]
        add(f"gem{i + 1}", mesh(c), simple=bone(c))


gems(14, 31)


def cobble(k, seed, x, y, z):
    r = random.Random(seed)
    body = block(x / 2, -y / 2, y / 2, z / 2)
    for i in range(15):
        h = 1 - 2 * (i + 0.5) / 15
        a, w = i * 2.4 + r.uniform(-0.35, 0.35), math.sqrt(1 - h * h)
        v = UNIT((cos(a) * w, h, sin(a) * w))
        far = math.sqrt((v[0] * x / 2) ** 2 + (v[1] * y / 2) ** 2 + (v[2] * z / 2) ** 2)
        body = halves(body, v, far * r.uniform(0.9, 1.16))
    add(f"cobble{k}", mesh(body), simple=bone(body))


cobble(1, 3, 1.0, 0.84, 0.92)
cobble(2, 8, 0.78, 1.1, 0.8)
cobble(3, 21, 1.15, 0.62, 0.86)


def flag(k, seed):
    r = random.Random(seed)
    body = block(0.55, -0.34, 0.0, 0.55)
    for i in range(6):
        a = TAU * (i + r.uniform(-0.25, 0.25)) / 6
        v = UNIT((cos(a), -r.uniform(0.15, 0.6), sin(a)))      # книзу сужается, как выломанная
        body = halves(body, v, 0.5 * v[0] * cos(a) + 0.5 * v[2] * sin(a) - r.uniform(0, 0.07))
    for _ in range(2):
        a = r.uniform(0, TAU)
        v = UNIT((cos(a) * 0.5, -1, sin(a) * 0.5))
        body = halves(body, v, 0.3 + r.uniform(0, 0.05))
    add(f"flag{k}", mesh(body), simple=bone(body))


for i, q in enumerate((2, 12, 33)):
    flag(i + 1, q)


def tile(x, z, w, h, b, y=0.0):
    """ровный кубик со снятой кромкой"""
    ring = lambda q, v: [(x - q, v, z - q), (x - q, v, z + q), (x + q, v, z + q), (x + q, v, z - q)]
    r = w / 2
    return skin([ring(r - b, y - h / 2), ring(r, y - h / 2 + b), ring(r, y + h / 2 - b), ring(r - b, y + h / 2)])


add("cube1", tile(0, 0, 1, 1, 0.05), simple=[(0, 0, -0.5, 0, 0, 0.5, 1, 1)])

def shave(body, n, p):
    """срезать всё, что за плоскостью через точку p в сторону n"""
    return halves(body, n, sum(a * b for a, b in zip(n, p)))


def steelstone(w, h, end, fat=0.0):
    """лезвие: четыре скоса к краям, косое остриё. w, h: полуширина и полутолщина"""
    w, h = w + fat, h + fat
    body = box3(-w, w, -h, h, -fat * 2, end)
    for sx in (-1, 1):
        for sy in (-1, 1):
            body = shave(body, unit3((sx / w, sy / (h * 1.9), 0)), (sx * w, 0, 0))
            # остриё: длинный скос со стороны лезвия (+X), короткий со спинки
            z = 0.17 if sx > 0 else 0.05
            body = shave(body, unit3((sx * z, sy * 0.09, -(w + sx * 0.042))), (-0.042, 0, -fat * 2))
    return body


def swordparts():
    r = random.Random(11)
    out = []
    grip = lambda z0, z1, w, h: box3(-w, w, -h, h, z0, z1)
    tilt = lambda b, z, q: shave(shave(b, unit3((q, 0.1, 1)), (0, 0, z[1] - 0.004)), unit3((-q, 0.1, -1)), (0, 0, z[0] + 0.004))
    # рукоять: два куска и навершие ромбом
    out.append(tilt(grip(0.84, 0.92, 0.037, 0.03), (0.858, 0.905), 0.35))
    out.append(tilt(grip(0.885, 0.985, 0.037, 0.03), (0.9, 0.965), 0.35))
    # навершие: косой срез, как у трости
    cap = shave(box3(-0.043, 0.043, -0.035, 0.035, 0.955, 1.02), unit3((-0.2, -0.05, -1)), (0, 0, 0.967))
    out.append(shave(cap, unit3((0.2, 0.05, 1)), (0, 0, 1.012)))
    # муфта между лезвием и гардой: две половины
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.002, sx * 0.084))
        out.append(shave(box3(x0, x1, -0.042, 0.042, 0.618, 0.672), unit3((sx * 0.5, 0, 1)), (sx * 0.06, 0, 0.672)))
    parts = [tris_of(b) for b in out]
    # кольцо гарды: четыре дуги
    for q in range(4):
        rows = []
        for i in range(7):
            a = TAU * (q + 0.02 + 0.96 * i / 6) / 4 + TAU / 8
            c, d = cos(a), sin(a)
            rows.append([(c * R, y, HEART + d * R) for R, y in ((0.086, 0.02), (0.097, 0.038), (0.112, 0.024), (0.112, -0.024), (0.097, -0.038), (0.086, -0.02))])
        parts.append(skin(rows))
    # лезвие: семь поясов косыми трещинами, шесть из них ещё пополам
    body, cuts = steelstone(0.074, 0.032, 0.618), []
    for i in range(6):
        z = 0.618 - 0.08 * (i + 1) + r.uniform(-0.008, 0.008)
        cuts.append((unit3((r.uniform(0.25, 0.55) * (-1) ** i, r.uniform(-0.15, 0.15), 1)), z))
    rest = body
    gap = 0.0032
    for i, (n, z) in enumerate(cuts):
        d = n[2] * z
        belt, rest = halves(rest, tuple(-c for c in n), -d - gap), halves(rest, n, d - gap)
        m = unit3((1, r.uniform(-0.2, 0.2), r.uniform(0.35, 0.7) * (-1) ** (i // 2)))
        e = sum(a * b for a, b in zip(m, (r.uniform(-0.022, 0.022), 0, z + 0.04)))
        two = [halves(belt, m, e - gap), halves(belt, tuple(-c for c in m), -e - gap)]
        parts += [tris_of(b) for b in (two if i % 2 else two[::-1])]
    parts.append(tris_of(rest))
    return parts


SLOTS = []
for i, tris in enumerate(swordparts()):
    pts = [p for t in tris for p in t]
    lo, hi = [min(p[c] for p in pts) for c in range(3)], [max(p[c] for p in pts) for c in range(3)]
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    SLOTS.append(mid)
    w, h, l = (b - a for a, b in zip(lo, hi))
    add(f"stone{i + 1}", [tuple(tuple(p[c] - mid[c] for c in range(3)) for p in t) for t in tris], simple=[(0, 0, -l / 2, 0, 0, l / 2, w * 0.86, h * 0.9)])

glow = [[(p[0] * 0.86, p[1] * 0.72, 0.012 + p[2] * 0.985 - 0.618) for p in f] for f in steelstone(0.074, 0.032, 0.618)]
add("bladecore1", tris_of(glow), simple=[(0, 0, -0.45, 0, 0, 0, 0.125, 0.04), (-0.02, 0, -0.58, 0, 0, -0.45, 0.07, 0.035)])


def rimring(fat):
    rows = []
    for i in range(28):
        a = TAU * i / 28
        rows.append([(cos(a) * R, y, HEART + sin(a) * R) for R, y in ((0.086 - fat, 0.02 + fat), (0.097, 0.038 + fat), (0.112 + fat, 0.024 + fat), (0.112 + fat, -0.024 - fat), (0.097, -0.038 - fat), (0.086 - fat, -0.02 - fat))])
    return skin(rows, close=True)


F = 0.0075
hull = tris_of(steelstone(0.074, 0.032, 0.618, F)) + rimring(F) + tris_of(box3(-0.037 - F, 0.037 + F, -0.03 - F, 0.03 + F, 0.85, 1.0))
for t in swordparts()[2:5]:
    pts = [p for q in t for p in q]
    c = [(min(p[i] for p in pts) + max(p[i] for p in pts)) / 2 for i in range(3)]
    e = [max(p[i] for p in pts) - c[i] for i in range(3)]
    hull += [tuple(tuple(c[i] + (p[i] - c[i]) * (1 + F / e[i]) for i in range(3)) for p in q) for q in t]
add("swordrim1", [(a, c, b) for a, b, c in hull], simple=[(0.08, 0, 0.17, 0.08, 0, 0.6, 0.012, 0.012), (-0.08, 0, 0.06, -0.08, 0, 0.6, 0.012, 0.012), (-0.05, 0, -0.01, 0.08, 0, 0.17, 0.012, 0.012), (-0.05, 0, -0.01, -0.08, 0, 0.06, 0.012, 0.012)])

flush("FxGravityMesh", "камни и куски куба, плиты, каменный меч", "-- середины кусков каменного меча в долях его длины\nslots = { " + ", ".join("{ " + num(m) + " }" for m in SLOTS) + " },")


# ============================================================= SLAG SHOT (Brannok): рука-пушка из гранёных пластин, ядро, вздутая земля, лужа с коркой
def cells(rim, pts):
    """многоугольник rim, разбитый на куски вокруг точек pts. Куски сходятся точно"""
    out = []
    for i, (px, pz) in enumerate(pts):
        poly = rim[:]
        for j, (qx, qz) in enumerate(pts):
            if i != j and poly:
                poly = clip(poly, qx - px, qz - pz, (qx * qx + qz * qz - px * px - pz * pz) / 2)
        clean = [p for a, p in enumerate(poly) if math.dist(p, poly[a - 1]) > 0.03]
        out.append(clean)
    return out


def wound(poly):
    """обход, при котором нормаль (вдоль, поперёк) смотрит наружу: дальше объём чинит solid"""
    return poly if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])) > 0 else poly[::-1]


def slate(poly, lay, inset, top, waist, low, peak=0.0):
    """гранёная пластина. lay(u, v, высота) -> точка. Верх уже краёв, середина чуть выше: грани ловят свет по-разному"""
    poly = wound(poly)
    n = len(poly)
    cu, cv = sum(p[0] for p in poly) / n, sum(p[1] for p in poly) / n
    to = lambda k, h: [lay(cu + (u - cu) * k, cv + (v - cv) * k, h) for u, v in poly]
    a, b, c = to(inset, top), to(1, waist), to(0.97, low)
    ca, cc = lay(cu, cv, top + peak), lay(cu, cv, low)
    t = []
    for j in range(n):
        k = (j + 1) % n
        t += [(ca, a[j], a[k]), (cc, c[k], c[j]), (a[j], b[j], b[k]), (a[j], b[k], a[k]), (b[j], c[j], c[k]), (b[j], c[k], b[k])]
    return solid(t)


def bar(tris, lift=0.0):
    """один брусок по размеру куска: вид без Mesh API"""
    lo, hi = [min(p[i] for t in tris for p in t) for i in range(3)], [max(p[i] for t in tris for p in t) for i in range(3)]
    x, y = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2 + lift
    return [(x, y, hi[2] - (hi[2] - lo[2]) * 0.06, x, y, lo[2] + (hi[2] - lo[2]) * 0.06, (hi[0] - lo[0]) * 0.8, (hi[1] - lo[1]) * 0.85)]


# ------------------------------------------------------------- ПУШКА: ноль в кисти, ствол вдоль -Z до -7.2, казённик до 1.5. Толще героя: читается с игровой камеры. Кольца плит: казённик, ствол, пояс, ствол, раструб, заглушка сзади
BARREL = [(1.5, 1.0), (1.15, 1.5), (0.2, 1.72), (-0.75, 1.5), (-0.95, 1.22), (-2.5, 1.16), (-2.6, 1.62), (-3.4, 1.62), (-3.5, 1.18), (-5.0, 1.28), (-5.9, 1.6), (-7.0, 2.3)]


def barrel(z):
    for (z0, r0), (z1, r1) in zip(BARREL, BARREL[1:]):
        if z >= z1:
            return r0 + (r1 - r0) * min(1, max(0, (z0 - z) / (z0 - z1)))
    return BARREL[-1][1]


def cannon():
    rnd, k = random.Random(23), 0
    #        от    до    плит поворот толщина горб
    rings = ((1.4, -0.72, 5, 0.1, 0.42, 0.16), (-0.98, -2.42, 5, 0.6, 0.3, 0.08), (-2.62, -3.38, 6, 0.25, 0.5, 0.1), (-3.52, -4.95, 5, 0.05, 0.3, 0.08), (-5.1, -7.0, 7, 0.4, 0.42, 0.06))
    for z0, z1, n, ph, thick, hump in rings:
        cut = [(TAU * (i + ph + rnd.uniform(-0.13, 0.13)) / n, TAU * (i + ph + rnd.uniform(-0.13, 0.13)) / n) for i in range(n)]
        cut.append((cut[0][0] + TAU, cut[0][1] + TAU))
        for i in range(n):
            (a0, b0), (a1, b1) = cut[i], cut[i + 1]
            jaw = z1 < -6
            e0, e1 = z0 + rnd.uniform(-0.1, 0.06), z1 + (rnd.uniform(-0.55, 0.15) if jaw else rnd.uniform(-0.06, 0.1))
            fat = rnd.uniform(-0.03, 0.12)
            # контур плиты в развёртке: угол в радиусах, чтобы зазоры были ровными
            poly = [(a0 + (a1 - a0) * q, e0) for q in (0, 0.33, 0.67, 1)] + ([(((a1 + b1) / 2) + 0.0, (e0 + e1) / 2)] if jaw else []) + [(b1 + (b0 - b1) * q, e1 - (0.32 * math.sin(q * math.pi) if jaw else 0)) for q in (0, 0.33, 0.67, 1)] + ([((a0 + b0) / 2, (e0 + e1) / 2)] if jaw else [])
            cu, cv = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
            gap = 0.075
            poly = [(cu + (u - cu) * (1 - 2 * gap / max(0.5, (a1 - a0) * 1.3)), v) for u, v in poly]

            def lay(a, z, h, thick=thick, fat=fat):
                r = barrel(z) + fat - thick * (1 - h)
                return (cos(a) * r, sin(a) * r, z)
            tris = slate(poly, lay, 0.84, 1.0, 0.72, 0.0, hump / thick)
            k += 1
            add(f"gun{k}", tris, simple=bar(tris))
    # заглушка казённика: чёрный шестигранник, вокруг неё кольцо жара
    hexa = lambda r, z: [(cos(TAU * j / 6 + 0.3) * r, sin(TAU * j / 6 + 0.3) * r, z) for j in range(6)]
    k += 1
    add(f"gun{k}", skin([hexa(0.62, 1.2), hexa(0.78, 1.35), hexa(0.78, 1.72), hexa(0.5, 1.9)]), simple=[(0, 0, 1.3, 0, 0, 1.85, 1.2, 1.2)])
    return k


GUN = cannon()
# жар внутри: повторяет ствол чуть тоньше плит, сзади открыт казённик, спереди пустое раскалённое жерло
ring_ = lambda r, z, n=12, wob=0.0: [(cos(TAU * j / n) * r * (1 + wob * sin(j * 2.6 + z * 5)), sin(TAU * j / n) * r * (1 + wob * sin(j * 2.6 + z * 5)), z) for j in range(n)]
add("bore1", skin([ring_(0.3, 1.3), ring_(0.92, 1.32)] + [ring_(barrel(z) - 0.2, z, wob=0.02) for z in (1.1, 0.2, -0.7, -1.0, -2.45, -2.7, -3.3, -3.55, -5.0, -5.9, -6.85)] + [ring_(1.62, -6.85), ring_(1.05, -5.7), ring_(0.9, -4.6), ring_(0.05, -4.5)]), simple=[(0, 0, 1.2, 0, 0, -0.7, 2.3, 2.3), (0, 0, -0.6, 0, 0, -5.0, 1.8, 1.8), (0, 0, -4.9, 0, 0, -6.7, 2.7, 2.7)])

# рука оплыла: комковатый наплыв от локтя до кисти, снизу тяжелее
add("melt1", skin([[(cos(TAU * j / 10) * r * (1 + 0.13 * sin(j * 1.9 + z * 4)), (sin(TAU * j / 10) - 0.18 * sin(-z * 2.4)) * r * (1 + 0.11 * sin(j * 2.7 - z * 5)), z) for j in range(10)]
                   for z, r in ((0.3, 0.42), (0.05, 0.62), (-0.3, 0.74), (-0.65, 0.6), (-1.0, 0.72), (-1.35, 0.82), (-1.7, 0.66), (-2.0, 0.42), (-2.15, 0.1))]), simple=[(0, 0, 0.2, 0, 0, -1.9, 1.35, 1.35)])


# ------------------------------------------------------------- ЯДРО: чёрный гранёный камень, каждая грань отдельной плитой, в щелях жар. Диаметр 1
def shot(seed):
    r = random.Random(seed)
    body = block(0.5, -0.5, 0.5, 0.5)
    for i in range(16):
        h = 1 - 2 * (i + 0.5) / 16
        a, w = i * 2.4 + r.uniform(-0.3, 0.3), math.sqrt(1 - h * h)
        body = halves(body, UNIT((cos(a) * w, h, sin(a) * w)), 0.45 + r.uniform(-0.02, 0.03))
    out, seg = [], []
    for f in body:
        if len(f) < 3:
            continue
        m = [sum(p[i] for p in f) / len(f) for i in range(3)]
        far = max(math.dist(p, m) for p in f)
        if far < 0.12:
            continue
        lift, n = r.uniform(1.0, 1.07), len(f)
        to = lambda k, h: [tuple((m[i] + (p[i] - m[i]) * k) * h for i in range(3)) for p in f]
        a, b, c = to(0.72, lift), to(0.86, lift * 0.955), to(0.78, 0.8)
        ma, mc = tuple(q * lift * 1.02 for q in m), tuple(q * 0.8 for q in m)
        t = []
        for j in range(n):
            q = (j + 1) % n
            t += [(ma, a[j], a[q]), (mc, c[q], c[j]), (a[j], b[j], b[q]), (a[j], b[q], a[q]), (b[j], c[j], c[q]), (b[j], c[q], b[q])]
        out += solid(t)
        seg.append((*(q * 0.78 for q in m), *(q * 1.02 for q in m), far * 1.35, far * 1.35))
    core = [[tuple(q * 0.95 for q in p) for p in f] for f in body if len(f) >= 3]
    add("ironcore", mesh(core), simple=[(-0.38, 0, 0, 0.38, 0, 0, 0.78, 0.78)])
    return out, seg


tris, seg = shot(6)
add("iron1", tris, simple=[(-0.44, 0, 0, 0.44, 0, 0, 0.66, 0.7), (0, -0.44, 0, 0, 0.44, 0, 0.7, 0.66), (0, 0, -0.44, 0, 0, 0.44, 0.68, 0.68)])


# ------------------------------------------------------------- ПУЗЫРЬ: гранёный шар, радиус 1. Каждая грань отдельной чёрной плитой cystN, внутри yolk1 с теми же гранями: плиты расходятся, и свет идёт по швам
def cyst(seed, n):
    r = random.Random(seed)
    # грани вразнобой, большие рядом с мелкими: ровные пятиугольники читались футбольным мячом
    body, dirs = block(1.1, -1.1, 1.1, 1.1), []
    while len(dirs) < n:
        h, a = r.uniform(-1, 1), r.uniform(0, TAU)
        w = math.sqrt(1 - h * h)
        d = (cos(a) * w, h, sin(a) * w)
        if all(math.dist(d, q) > 0.42 for q in dirs):
            dirs.append(d)
            body = halves(body, d, r.uniform(0.84, 1.0))
    k = 0
    for f in body:
        if len(f) < 3:
            continue
        m = [sum(p[i] for p in f) / len(f) for i in range(3)]
        # нижние плиты всегда под землёй
        if m[1] < -0.42 or max(math.dist(p, m) for p in f) < 0.16:
            continue
        lift, c = r.uniform(0.98, 1.14), len(f)
        to = lambda z, h: [tuple((m[i] + (p[i] - m[i]) * z) * h for i in range(3)) for p in f]
        A, B, C = to(0.7, lift * 1.04), to(0.95, lift * 0.97), to(0.88, 0.84)
        ma, mc = tuple(q * lift * 1.05 for q in m), tuple(q * 0.84 for q in m)
        t = []
        for j in range(c):
            q = (j + 1) % c
            t += [(ma, A[j], A[q]), (mc, C[q], C[j]), (A[j], B[j], B[q]), (A[j], B[q], A[q]), (B[j], C[j], C[q]), (B[j], C[q], B[q])]
        k += 1
        far = max(math.dist(p, m) for p in f)
        add(f"cyst{k}", solid(t), simple=[(*(q * 0.84 for q in m), *(q * 1.02 for q in m), far * 1.3, far * 1.3)])
    core = [[tuple(q * 0.95 for q in p) for p in f] for f in body if len(f) >= 3]
    add("yolk1", mesh(core), simple=[(-0.8, 0, 0, 0.8, 0, 0, 1.3, 1.3), (0, -0.4, 0, 0, 0.85, 0, 1.3, 1.3)])
    return k


CYST = cyst(12, 36)


# лава под плитами: пологий бугор, высота 1 - r * r, как у вздутой земли
add("dome1", skin([[(cos(TAU * j / 14) * r, (1 - r * r) * (1 + 0.05 * sin(j * 2.6 + r * 9)), sin(TAU * j / 14) * r) for j in range(14)] for r in (1.0, 0.86, 0.66, 0.42, 0.16)]), simple=[(-0.7, 0.2, 0, 0.7, 0.2, 0, 1.2, 0.4), (-0.4, 0.55, 0, 0.4, 0.55, 0, 0.8, 0.6)])


# ------------------------------------------------------------- ЛУЖА: контур кляксой, корка кусками. Радиус 1, куски лежат на нуле
def puddle():
    r = random.Random(77)
    rim = [(cos(TAU * i / 18) * q, sin(TAU * i / 18) * q) for i, q in enumerate([0.88 + 0.1 * sin(i * 1.05 + 1) + r.uniform(-0.05, 0.05) for i in range(18)])]
    flat2 = lambda u, v, h: (u, h, v)
    tris = slate(rim, flat2, 0.93, 0.5, 0.2, -0.5, 0.0)
    add("pud1", tris, simple=[(-0.78, 0, 0, 0.78, 0, 0, 1.1, 1), (0, 0, -0.78, 0, 0, 0.78, 1.1, 0.9)])
    pts = [(0.04, -0.05)] + [(cos(TAU * (i + r.uniform(-0.2, 0.2)) / 5) * r.uniform(0.58, 0.68), sin(TAU * (i + r.uniform(-0.2, 0.2)) / 5) * 0.62) for i in range(5)]
    k, whole, seg, mids_ = 0, [], [], []
    for poly in cells(rim, pts):
        cu, cv = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
        poly = [(cu + (a - cu) * 0.9, cv + (b - cv) * 0.9) for a, b in poly]
        tris = slate(poly, flat2, 0.8, 0.5 + r.uniform(-0.12, 0.3), 0.1, -0.5, 0.12)
        k += 1
        add(f"scab{k}", tris, simple=bar(tris))
        whole += tris
        seg += bar(tris)
    add("scabs", whole, simple=seg)
    return k


SCAB = puddle()


# ------------------------------------------------------------- ВСПЛЕСК: лава густая, низкие толстые пальцы с каплей на конце, валятся наружу. Радиус 1, высота 1
def gush(name, seed, n, thin):
    r = random.Random(seed)
    tris, seg = [], []
    wall = []
    for i in range(24):
        a, h = TAU * i / 24, 0.2 + 0.1 * sin(i * 1.7) * (1 - thin)
        wall.append([(cos(a) * q, y, sin(a) * q) for q, y in ((0.62, -0.05), (0.7, h), (0.84, h * 1.15), (0.92, -0.05))])
    tris += skin(wall, close=True)
    for i in range(n):
        a, h, o = TAU * (i + r.uniform(-0.25, 0.25)) / n, r.uniform(0.5, 1.0), r.uniform(0.16, 0.42)
        side = r.uniform(-0.12, 0.12)
        def path(u, a=a, h=h, o=o, side=side):
            q = 0.76 + o * u * u
            return (cos(a + side * u * u) * q, h * (1 - (1 - u) ** 1.8), sin(a + side * u * u) * q)
        w = r.uniform(0.13, 0.19) * (1 - 0.35 * thin)
        out = lambda u, a=a: (cos(a), 0.3, sin(a))
        # снизу широко, посередине шея, на конце тяжёлая капля
        tris += loft(path, lambda u, w=w: w * (1.35 * (1 - u) ** 1.4 + 0.42 + 0.62 * math.exp(-((u - 0.86) / 0.13) ** 2)) * (1 if u < 0.97 else 0.35), out=out, flat=0.8, n=7, k=6)
        seg.append((*path(0), *path(0.95), w * 2, w * 1.7))
    for i in range(8):
        a, b = TAU * i / 8, TAU * (i + 1) / 8
        seg.append((cos(a) * 0.78, 0.08, sin(a) * 0.78, cos(b) * 0.78, 0.08, sin(b) * 0.78, 0.26, 0.3))
    add(name, tris, simple=seg)


gush("gush1", 5, 10, 0.0)
gush("gush2", 9, 8, 0.7)

# ------------------------------------------------------------- ТЯЖЁЛАЯ КАПЛЯ: голова впереди (-Z), хвост тянется назад. Длина 1, толщина 1
add("gob1", spindle([(-0.5, 0.0), (-0.44, 0.26), (-0.3, 0.45), (-0.14, 0.48), (0.04, 0.32), (0.22, 0.15), (0.5, 0.0)], 7), simple=[(0, 0, -0.46, 0, 0, 0.0, 0.8, 0.8), (0, 0, 0, 0, 0, 0.45, 0.3, 0.3)])

flush("FxSlagMesh", "рука-пушка, ядро, пузырь из плит, лужа с коркой", f"-- сколько плит у пушки (последняя: заглушка сзади), у пузыря и у корки лужи\ngun = {GUN}, cyst = {CYST}, scab = {SCAB},")


# ============================================================= MOLTEN CRAWL (Brannok): борозда за плавником и земля, которую взломала акула
# ------------------------------------------------------------- БОРОЗДА, одно звено. Поперёк X от -1 до 1, вдоль Z длина 1 (концы с нахлёстом). scale: корка плитами, flow1: лава под ней, heap: вывороченные плиты по краям
def furrow(k, seed):
    r = random.Random(seed)
    edge = [r.uniform(0.86, 1.04) for _ in range(8)]
    rim = [(edge[i], -0.56 + 1.12 * i / 3) for i in range(4)] + [(0.3, 0.62), (-0.35, 0.54)] + [(-edge[4 + i], 0.56 - 1.12 * i / 3) for i in range(4)] + [(-0.3, -0.52), (0.35, -0.6)]
    pts = [(x + r.uniform(-0.13, 0.13), z + r.uniform(-0.09, 0.09)) for x, z in ((-0.72, -0.32), (-0.66, 0.24), (-0.2, -0.05), (0.12, 0.42), (0.2, -0.42), (0.62, 0.1), (0.74, -0.38), (0.7, 0.46), (-0.25, 0.5))]
    # лава течёт посередине: там щели шире, у краёв корка сомкнулась
    tris, seg = [], []
    for poly in cells(rim, pts):
        cu, cv = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
        q = 0.8 + 0.13 * min(1, abs(cu) / 0.7)
        poly = [(cu + (a - cu) * q, cv + (b - cv) * q) for a, b in poly]
        t = slate(poly, lambda u, v, h: (u, h, v), 0.86, 0.5 + r.uniform(-0.1, 0.4), 0.2, -0.5, 0.14)
        tris += t
        seg += bar(t)
    add(f"scale{k}", tris, simple=seg)


furrow(1, 4)
furrow(2, 19)
add("flow1", slate([(0.9, -0.55), (0.82, -0.2), (0.92, 0.15), (0.84, 0.55), (-0.88, 0.55), (-0.8, 0.2), (-0.93, -0.12), (-0.85, -0.55)], lambda u, v, h: (u, h, v), 0.97, 0.5, 0.2, -0.5), simple=[(0, 0, -0.52, 0, 0, 0.52, 1.75, 1)])


def slabrock(r, w, h, d, lean):
    """вывороченная плита: стоит в нуле, клонится в +X, высота h. Гранёная, верх обломан"""
    body = box3(-d / 2, d / 2, -0.3 * h, h, -w / 2, w / 2)
    for _ in range(5):
        a = r.uniform(-1.2, 1.2)
        n = unit3((r.uniform(-0.5, 0.5), math.cos(a) * 0.9, math.sin(a)))
        body = halves(body, n, n[1] * h * r.uniform(0.7, 0.86) + abs(n[2]) * w * r.uniform(0.2, 0.36) + 0.06)
    for sz in (-1, 1):
        body = halves(body, unit3((r.uniform(0.3, 0.9), 0.15, sz)), w * r.uniform(0.4, 0.5))
    c, s_ = cos(lean), sin(lean)
    return [[(x * c + y * s_, y * c - x * s_, z) for x, y, z in f] for f in body]


def heap(k, seed):
    r = random.Random(seed)
    tris, seg = [], []
    for side in (-1, 1):
        for i in range(3):
            z = -0.34 + 0.34 * i + r.uniform(-0.07, 0.07)
            hh = r.uniform(0.55, 1.0)
            faces = slabrock(r, r.uniform(0.36, 0.5), hh, r.uniform(0.2, 0.3), r.uniform(0.45, 0.85))
            t = [tuple((side * (0.86 + p[0]), p[1], p[2] + z) for p in tr) for tr in mesh(faces)]
            tris += solid(t)
            seg.append((side * 0.86, -0.1, z, side * (0.86 + 0.6 * hh), 0.7 * hh, z, 0.36, 0.22))
    add(f"heap{k}", tris, simple=seg)


heap(1, 3)
heap(2, 11)
# ------------------------------------------------------------- ПЛИТА ВЗЛОМА: одна, стоит в нуле, клонится в +X, высота 1. spallhot: раскалённый скол на её внутренней стороне
for i, q in enumerate((5, 8, 21)):
    r = random.Random(q)
    faces = slabrock(r, r.uniform(0.75, 0.95), 1.0, r.uniform(0.3, 0.4), 0.0)
    add(f"spall{i + 1}", mesh(faces), simple=[(0, -0.2, 0, 0, 0.85, 0, 0.75, 0.32)])

flush("FxSharkMesh", "борозда за плавником, вывороченные плиты")


# ============================================================= DOZEN CINDERS (Brannok): вулкан растёт ярусами, каждый выходит из жерла прошлого. Радиус подошвы 1, высота 1
CONE = lambda y: 0.2 + 0.8 * max(0.0, 1 - y) ** 1.7 if y >= 0 else 1.0 - 0.5 * y
STAGES = ((-0.1, 0.36, (9, 9)), (0.28, 0.69, (7, 7)), (0.62, 1.0, (6, 6)))


def stage(k, seed):
    """ярус: volcK корка плитами, hearthK лава под ней с озером наверху"""
    r = random.Random(seed)
    y0, y1, rows = STAGES[k - 1]
    wide = CONE((y0 + y1) / 2)
    round_ = TAU * wide
    pts = []
    for q, n in enumerate(rows):
        y = y0 + (y1 - y0) * (q + 0.5) / len(rows)
        for i in range(n):
            pts.append((wide * TAU * (i + 0.5 * q + r.uniform(-0.2, 0.2)) / n, y + r.uniform(-0.05, 0.05)))
    tris, seg = [], []
    for i, (u, v) in enumerate(pts):
        rim = [(u - round_ / 5, y0), (u + round_ / 5, y0), (u + round_ / 5, y1), (u - round_ / 5, y1)]
        near = [(u, v)] + [(q + s * round_, w) for j, (q, w) in enumerate(pts) for s in (-1, 0, 1) if (j != i or s) and abs(q + s * round_ - u) < round_ / 2.5]
        poly = cells(rim, near)[0]
        cu, cv = sum(a for a, _ in poly) / len(poly), sum(b for _, b in poly) / len(poly)
        poly = [(cu + (a - cu) * 0.9, cv + (b - cv) * 0.92) for a, b in poly]
        fat, tip = r.uniform(0.045, 0.12) * (0.55 + 0.6 * wide), r.uniform(-0.25, 0.35)
        # верхний край яруса рваный: плиты разной высоты
        jag = r.uniform(-0.03, 0.09) if cv > (y0 + y1) / 2 else 0

        def lay(a, y, h):
            up = y + jag * max(0, (y - cv) / (y1 - y0)) * 2
            q = CONE(min(y, 1)) - 0.03 + (fat + 0.03) * h * (1 + tip * (y - cv) / (y1 - y0) * 2)
            return (cos(a / wide) * q, up, sin(a / wide) * q)
        t = slate(poly, lay, 0.8, 1.0, 0.55, 0.0, 0.25)
        tris += t
        mid = lay(cu, cv, 0.5)
        lo, hi = lay(cu, min(b for _, b in poly), 0.5), lay(cu, max(b for _, b in poly), 0.5)
        seg.append((*lo, *hi, (max(a for a, _ in poly) - min(a for a, _ in poly)) * 0.8, 0.09))
    add(f"volc{k}", tris, simple=seg)
    ring = lambda y, q: [(cos(TAU * j / 12) * q * (1 + 0.03 * sin(j * 2.6 + y * 9)), y, sin(TAU * j / 12) * q * (1 + 0.03 * sin(j * 2.6 + y * 9))) for j in range(12)]
    top = y1 - 0.06
    add(f"hearth{k}", skin([ring(y0 + (top - y0) * i / 3, CONE(y0 + (top - y0) * i / 3) + 0.012) for i in range(4)] + [ring(top + 0.012, CONE(top) * 0.7)]),
        simple=[(cos(a) * CONE(y0) * 0.45, y0, sin(a) * CONE(y0) * 0.45, cos(a) * CONE(top) * 0.4, top, sin(a) * CONE(top) * 0.4, CONE((y0 + top) / 2) * 0.62, CONE((y0 + top) / 2) * 0.62) for a in (0.4, 2.5, 4.6)])


for i, q in enumerate((3, 12, 7)):
    stage(i + 1, q)


# ------------------------------------------------------------- ПОТОКИ по склону. runA1..5 и runB1..5: куски сверху вниз, у последнего лава расползлась по земле
def runs(name, seed, n):
    r = random.Random(seed)
    parts, bone = [[] for _ in range(5)], [[] for _ in range(5)]
    for i in range(n):
        a0, ph, w0 = TAU * (i + r.uniform(-0.18, 0.18)) / n + seed, r.uniform(0, 6), r.uniform(0.05, 0.075)

        def at(u):
            # u: 0 жерло, 1 подошва, дальше по земле
            y = 1.0 - min(u, 1) * 1.0
            q = CONE(y) + 0.075 * (0.55 + 0.6 * CONE(y)) + max(0, u - 1) * 0.55
            a = a0 + 0.16 * sin(u * 5 + ph) + 0.05 * sin(u * 13 + ph)
            return (cos(a) * q, max(0.02, y), sin(a) * q)
        cuts = (0.0, 0.2, 0.42, 0.64, 0.86, 1.3)
        for k in range(5):
            u0, u1 = cuts[k] - (0.03 if k else 0), cuts[k + 1] + (0.02 if k < 4 else 0)
            wide = lambda t, u0=u0, u1=u1, k=k: w0 * (0.8 + 1.1 * (u0 + (u1 - u0) * t)) * (1 + 0.16 * sin((u0 + (u1 - u0) * t) * 21 + ph)) * ((1 + 0.9 * t) * (1 if t < 0.95 else 0.4) if k == 4 else 1)
            out = lambda t, u0=u0, u1=u1: (cos(a0), 0.7, sin(a0))
            parts[k] += loft(lambda t, u0=u0, u1=u1: at(u0 + (u1 - u0) * t), wide, out=out, flat=0.42, n=5, k=6)
            bone[k].append((*at(u0), *at(u1), w0 * 2.4, 0.05))
    for k in range(5):
        add(f"{name}{k + 1}", parts[k], simple=bone[k])


runs("runA", 2, 4)
runs("runB", 5, 3)


# ------------------------------------------------------------- ГЛЫБА С НЕБА: неровный гранёный камень, крупные грани отдельными плитами, в щелях жар. Диаметр около 1
def bomb(name, seed, n):
    r = random.Random(seed)
    body = block(0.5, -0.5, 0.5, 0.5)
    for i in range(n):
        h = 1 - 2 * (i + 0.5) / n
        a, w = i * 2.4 + r.uniform(-0.5, 0.5), math.sqrt(1 - h * h)
        body = halves(body, UNIT((cos(a) * w, h, sin(a) * w)), r.uniform(0.33, 0.5))
    out, seg = [], []
    for f in body:
        if len(f) < 3:
            continue
        m = [sum(p[i] for p in f) / len(f) for i in range(3)]
        far = max(math.dist(p, m) for p in f)
        if far < 0.1:
            continue
        lift, k = r.uniform(0.98, 1.12), len(f)
        to = lambda z, h: [tuple((m[i] + (p[i] - m[i]) * z) * h for i in range(3)) for p in f]
        a, b, c = to(0.7, lift), to(0.92, lift * 0.94), to(0.84, 0.74)
        ma, mc = tuple(q * lift * 1.04 for q in m), tuple(q * 0.74 for q in m)
        t = []
        for j in range(k):
            q = (j + 1) % k
            t += [(ma, a[j], a[q]), (mc, c[q], c[j]), (a[j], b[j], b[q]), (a[j], b[q], a[q]), (b[j], c[j], c[q]), (b[j], c[q], b[q])]
        out += solid(t)
        seg.append((*(q * 0.74 for q in m), *(q * 1.02 for q in m), far * 1.35, far * 1.35))
    # без сеток глыба это три бруска крест-накрест: их на экране бывает по дюжине
    add(name, out, simple=[(-0.42, 0.05, 0, 0.42, -0.05, 0.05, 0.62, 0.7), (0, -0.42, 0.04, 0.06, 0.42, 0, 0.7, 0.6), (0.04, 0, -0.42, 0, 0.05, 0.42, 0.6, 0.66)])
    # жар внутри повторяет те же грани: шар торчал бы сквозь ближние плиты круглым глазом
    k = 0.9
    core = [[tuple(q * k for q in p) for p in f] for f in body if len(f) >= 3]
    add(name.replace("bomb", "ember"), mesh(core), simple=[(-0.36, 0, 0, 0.36, 0, 0, 0.74, 0.74)])


bomb("bomb1", 3, 11)
bomb("bomb2", 14, 9)
bomb("bomb3", 27, 13)

flush("FxVolcanoMesh", "вулкан ярусами, потоки по склону, глыбы с неба")


# ============================================================= ЗЕМЛЕТРЯСЕНИЯ HODREK: расколотое небо, туча, смерч, плиты земли
# ------------------------------------------------------------- НЕБО: паутина в плоскости XY, радиус 1, середина продавлена в -Z. glass1..N: осколки, rent1: темнота за ними, net1: светлые трещины
def sky():
    r = random.Random(41)
    n, RAD = 11, (0.15, 0.4, 0.68, 1.0)
    ang = [[TAU * (i + r.uniform(-0.18, 0.18)) / n + r.uniform(-0.07, 0.07) for _ in RAD] for i in range(n)]
    rad = [[q * r.uniform(0.86, 1.14) * (1 if j < 3 else r.choice((0.8, 1.0, 1.25))) for j, q in enumerate(RAD)] for i in range(n)]
    deep = lambda q: -0.38 * max(0, 1 - q) ** 2
    P = [[(cos(ang[i][j]) * rad[i][j], sin(ang[i][j]) * rad[i][j], deep(rad[i][j])) for j in range(4)] for i in range(n)]
    k = 0
    for i in range(n):
        for j in range(3):
            if j == 2 and i % 4 == 3:
                continue
            quad = [P[i][j], P[i][j + 1], P[(i + 1) % n][j + 1], P[(i + 1) % n][j]]
            # большие куски колются ещё раз
            polys = [quad] if j < 1 or i % 3 == 0 else [quad[:3], [quad[0], quad[2], quad[3]]]
            for poly in polys:
                k += 1
                mid = [sum(p[a] for p in poly) / len(poly) for a in range(3)]
                inn = [tuple(m + (c - m) * 0.93 for c, m in zip(p, mid)) for p in poly]
                th = 0.022
                add(f"glass{k}", skin([[(x, y, z - th) for x, y, z in inn], [(x, y, z + th) for x, y, z in inn]]),
                    simple=[(*[a + (b - a) * 0.1 for a, b in zip(inn[0], inn[len(inn) // 2])], *[a + (b - a) * 0.9 for a, b in zip(inn[0], inn[len(inn) // 2])], 0.17, 0.03)])
    rows = [[(cos(TAU * i / 22) * q * z_, sin(TAU * i / 22) * q * z_, deep(q) - 0.07) for i in range(22) for z_ in (1 if q < 0.9 else (1.12 if i % 2 else 0.74),)] for q in (0.02, 0.4, 0.75, 1.0)]
    back = [[(x, y, z - 0.05) for x, y, z in row] for row in rows]
    add("rent1", skin(back + rows[::-1], close=True), simple=[(cos(a) * -0.8, sin(a) * -0.8, -0.2, cos(a) * 0.8, sin(a) * 0.8, -0.2, 0.55, 0.05) for a in (0, PI / 3, 2 * PI / 3)])
    tris, seg = [], []

    def line(a, b, w):
        tris.extend(loft(lambda u: tuple(p + (q - p) * u for p, q in zip(a, b)), lambda u: w * (1.15 - 0.7 * u), n=1, k=3, flat=0.9))
    for i in range(n):
        tip = tuple(c * r.uniform(1.25, 1.6) for c in P[i][3][:2]) + (0.05,)
        chain = [(0, 0, -0.36)] + P[i] + [tip]
        for j in range(5):
            line(chain[j], chain[j + 1], 0.02 - 0.0025 * j)
        seg += [(*chain[0], *chain[3], 0.03, 0.03), (*chain[3], *chain[5], 0.02, 0.02)]
        for j in range(4):
            if j < 3 or i % 3:
                line(P[i][j], P[(i + 1) % n][j], 0.012)
    add("net1", tris, simple=seg)
    return k


GLASS = sky()


# ------------------------------------------------------------- ТУЧА: один клуб из шаров, вытянут по ходу (вдоль Z), снизу плоский. Радиус около 1
def storm(name, seed, n):
    r = random.Random(seed)
    tris, seg = [], []
    for i in range(n):
        u = i / (n - 1) * 2 - 1
        w = (0.62 - 0.34 * u * u) * r.uniform(0.85, 1.15)
        c = (r.uniform(-0.22, 0.22), 0.25 * w + r.uniform(0, 0.14), u * 0.85)
        tris += sphere(lambda p: (c[0] + p[0] * w, c[1] + p[1] * w * (0.95 if p[1] > 0 else 0.55), c[2] + p[2] * w), 1)
        seg.append((c[0], c[1], c[2] - w * 0.7, c[0], c[1], c[2] + w * 0.7, w * 1.5, w * 1.2))
    add(name, tris, simple=seg)


storm("storm1", 3, 6)
storm("storm2", 8, 5)


# ------------------------------------------------------------- СМЕРЧ: лопасти ветра на воронке. Внизу узко, вверху широко, радиус вверху 1, высота 1
def gyre(name, blades, turns, w, n, seed):
    r = random.Random(seed)
    R = lambda y: 0.36 + 0.64 * max(0, y) ** 1.7
    tris, seg = [], []
    for b in range(blades):
        a0, y0, y1 = TAU * b / blades, r.uniform(-0.02, 0.12), r.uniform(0.86, 1.03)
        path = lambda u: (cos(a0 + turns * TAU * u) * R(y0 + (y1 - y0) * u), y0 + (y1 - y0) * u, sin(a0 + turns * TAU * u) * R(y0 + (y1 - y0) * u))
        out = lambda u: (cos(a0 + turns * TAU * u), -0.5 * u, sin(a0 + turns * TAU * u))
        tris += loft(path, lambda u: w * (0.35 + 0.9 * u) * sin(PI * (0.03 + 0.94 * u)) ** 0.5 * (1 + 0.22 * sin(u * 31 + b)), out=out, flat=0.14, n=n, k=5)
        m = 7
        seg += [(*path(i / m), *path((i + 1) / m), w * (0.6 + 1.2 * i / m), 0.03) for i in range(m)]
    add(name, tris, simple=seg)


gyre("gyre1", 1, 0.62, 0.1, 16, 5)
gyre("gyre2", 1, 0.8, 0.024, 16, 9)


# ------------------------------------------------------------- ПЛИТЫ ЗЕМЛИ. tooth: одна, стоит в нуле, клонится в -Z, высота 1. berm: кольцо таких, радиус 1
def tooth(r):
    w0, w1, d, lean = r.uniform(0.34, 0.5), r.uniform(0.16, 0.34), r.uniform(0.13, 0.2), r.uniform(0.3, 0.55)
    a, b, c = r.uniform(-0.12, 0.12), r.uniform(0.7, 0.95), r.uniform(0.85, 1.08)
    f = lambda y, w, q, sx: [(-w + sx, y * 1.0, -lean * y * y - q), (w + sx, y * 1.0, -lean * y * y - q), (w * 0.9 + sx, y, -lean * y * y + q), (-w * 0.9 + sx, y, -lean * y * y + q)]
    top = [(-w1 + a, b, -lean * b - d * 0.7), (w1 + a, c, -lean * c - d * 0.7), (w1 * 0.85 + a, c * 0.97, -lean * c + d * 0.5), (-w1 * 0.85 + a, b * 0.97, -lean * b + d * 0.5)]
    return [f(-0.25, w0, d, 0), f(0.4, w0 * 0.96, d * 0.95, a * 0.4), top]


for i in (1, 2):
    rows = tooth(random.Random(i * 7))
    add(f"tooth{i}", skin(rows), simple=[(0, -0.1, 0, rows[2][0][0] + 0.2, 0.9, rows[2][0][2], 0.8, 0.3)])
for i, n in ((1, 12), (2, 10)):
    r = random.Random(30 + i)
    tris, seg = [], []
    for j in range(n):
        a, h, z = TAU * (j + r.uniform(-0.2, 0.2)) / n, r.uniform(0.6, 1.08), 6.9 / n * r.uniform(0.85, 1.15)
        c, s = cos(a), sin(a)
        place = lambda p: (c * (1 - p[2] * z) - s * p[0] * z, p[1] * h, s * (1 - p[2] * z) + c * p[0] * z)
        tris += skin([[place(p) for p in row] for row in tooth(r)])
        seg.append((c, -0.1, s, c * (1 + 0.4 * z), h * 0.95, s * (1 + 0.4 * z), 0.8 * z, 0.3 * z))
    add(f"berm{i}", tris, simple=seg)

flush("FxQuakeMesh", "расколотое небо, туча, смерч, плиты земли")
