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


def flush(file, about, more="", paints=None):
    """всё, что накопилось, в один файл. Файл больше 195 000 знаков Studio не откроет, поэтому формы лежат в нескольких"""
    if file in ("FxRollerMesh", "FxGushMesh"):  # старые волны Hodrek: в игре их больше нет (2027-01-02), файлы не пишем
        for box in (shells, bones, joints):
            box.clear()
        return
    rows = "\n".join(f"\t{k} = {{ {', '.join('{ ' + num(s) + ' }' for s in v)} }}," for k, v in bones.items())
    text = f"mirror = {MIRROR},\n" if file == "FxFormsMesh" else ""
    text += f"-- те же формы из отрезков для игры без Mesh API: откуда, куда, ширина, толщина\nbones = {{\n{rows}\n}},"
    text += "\n" + more if more else ""
    head = f"-- ФОРМЫ ЭФФЕКТОВ: {about}. Файл пишет tools/model/fx_forms.py, руками не править.\n-- {{pieces}} форм, {{tris}} треугольников. Собирает их MeshKit, рисует client/Forms.luau."
    pieces, tris, size = write(ROOT / f"src/shared/{file}.luau", head, shells, joints, paints or PAINTS, text)
    print(f"{file}: {pieces} форм, {tris} треугольников, {size // 1000} КБ")
    assert size < 195000, f"{file}: {size} знаков, Studio такой файл не откроет. Раздели формы на два flush"
    for box in (shells, bones, joints):
        box.clear()


def add(name, tris, paint="One", simple=()):
    """tris: [((x, y, z[, тень]), ...)]. Вершины против часовой, если смотреть снаружи"""
    joints[name] = ((0, 0, 0), FLAT, (0, 0, 0))
    bones.setdefault(name, []).extend(simple)
    for t in tris:
        poly = [(-p[0], p[2], p[1], p[3] if len(p) > 3 else 1.0) for p in t]      # Roblox -> оси модели, их разворачивает pack
        shells.append((name, "gem" if paint == "One" else "matte", paint, poly))


SPARE = []


def spare(*names):
    """общая для нескольких героев форма: кладём её отдельно, в FxBallMesh"""
    for n in names:
        SPARE.append((n, joints.pop(n), bones.pop(n), [q for q in shells if q[0] == n]))
        shells[:] = [q for q in shells if q[0] != n]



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


# ------------------------------------------------------------- КЛОК ПЫЛИ: рваные пряди, загнуты ветром, летят по +Y (длина 1, середина в нуле). Вместо круглых клубов: владелец их забраковал
def wisp(name, seed, hook, strands, soft=False):
    rnd = random.Random(seed)
    n, pts, x, y = 40, [(0.0, 0.0)], 0.0, 0.0
    for i in range(n):
        u = i / n
        a = 0.35 * sin(u * 4.4 + seed) - 0.25 + hook * u ** 2.6
        x, y = x + sin(a) / n, y + cos(a) / n
        pts.append((x, y))
    lo, hi = min(q[1] for q in pts), max(q[1] for q in pts)
    mx = (min(q[0] for q in pts) + max(q[0] for q in pts)) / 2
    k = 1 / (hi - lo)
    pts = [((q[0] - mx) * k, (q[1] - lo) * k - 0.5) for q in pts]

    def spot(u):
        f = max(0, min(n - 1e-6, u * n))
        i = int(f)
        a, b = pts[i], pts[i + 1]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        return a[0] + (b[0] - a[0]) * (f - i), a[1] + (b[1] - a[1]) * (f - i), (b[1] - a[1]) / d, -(b[0] - a[0]) / d
    tris, seg = [], []

    def strand(u0, u1, off, w, z, m=13):
        rows = []
        for i in range(m + 1):
            q = i / m
            u = u0 + (u1 - u0) * q
            px, py, nx, ny = spot(u)
            o = off * (0.12 + 1.25 * u ** 1.3) + 0.03 * sin(q * 9 + seed + off * 40)
            t = w * sin(PI * (0.03 + 0.94 * q ** 0.85)) ** 1.1 + 0.002
            zz = z + 0.09 * sin(u * 5 + seed)
            lit = 0.55 + 0.45 * u                                           # к голове светлее
            c = lambda side, dz, shade: (px + nx * (o + side * t), py + ny * (o + side * t), zz + dz * t, shade)
            rows.append([c(-1, 0, lit * 0.62), c(0, -0.42, lit * 0.85), c(1, 0, lit), c(0, 0.42, lit * 0.85)])
        return skin(rows)
    # веер тонких прядей из одного места, разной длины: так летит земля из-под удара. Толстая прядь с крючком похожа на завиток волос
    if soft:                                                                    # полоса тучи: широкие мягкие пряди внахлёст, почти без зубцов
        for i in range(strands):
            u0 = rnd.uniform(0, 0.22)
            tris += strand(u0, u0 + rnd.uniform(0.62, 0.77), (i - (strands - 1) / 2) * 0.11, rnd.uniform(0.1, 0.17), rnd.uniform(-0.12, 0.12), 14)
        strands = 0
    else:
        tris += strand(0, 0.86, 0, 0.07, 0)
    for i in range(strands):
        side = (-1) ** i
        u0 = rnd.uniform(0, 0.3)
        tris += strand(u0, min(1, u0 + rnd.uniform(0.35, 0.8)), side * (0.05 + 0.3 * (i + 1) / strands) * rnd.uniform(0.8, 1.2), rnd.uniform(0.018, 0.055), rnd.uniform(-0.2, 0.2), 7)
    for i in range(2):                                                          # без сеток клок это два тонких куска: их бывает по 30 сразу
        a, b = spot(i / 2), spot((i + 1) / 2)
        seg.append((a[0], a[1], 0, b[0], b[1], 0, 0.15 - 0.05 * i, 0.09))
    add(name, tris, "Dust", seg)


wisp("wisp1", 3, 1.1, 9)
wisp("wisp2", 7, -0.9, 8)
wisp("wisp3", 12, 0.5, 10)
wisp("wisp4", 21, -1.5, 8)
wisp("scud1", 5, 0.7, 6, True)
wisp("scud2", 16, -0.6, 5, True)
flush("FxWispMesh", "рваные клочья пыли, снега и дыма", paints={"Dust": ("FFFFFF", "8C857E")})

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
# ------------------------------------------------------------- ВОЛНА РАЗРЕЗА: лежит в XZ, летит в -Z, радиус 1. Острый клин впереди, за ним рваные ленты ветра
def ribbon(r, a0, a1, w, thick, n=18, back=0.0, y=0.0):
    """серп на радиусе r от угла a0 до a1: снаружи острый край, внутрь сходит на нет. back: хвосты отстают"""
    rows = []
    for i in range(n + 1):
        u = i / n
        a = a0 + (a1 - a0) * u
        q = max(0.0, sin(PI * u)) ** 0.75
        def spot(k, h):
            return (sin(a) * (r - k), y + h, -cos(a) * (r - k) + back * a * a)
        rows.append([spot(0, 0)] * 4 if q < 0.02 else [spot(0, 0), spot(w * q * 0.35, thick * q), spot(w * q, 0), spot(w * q * 0.35, -thick * q)])
    return skin(rows, caps=False)


def wave(name, seed, spread, fat, streaks):
    rnd = random.Random(seed)
    tris, seg = ribbon(1, -spread, spread, fat, 0.045, 26, 0.1), []
    for i in range(streaks):
        mid, half = rnd.uniform(-0.5, 0.5) * spread, spread * rnd.uniform(0.25, 0.55)
        tris += ribbon(0.93 - fat - 0.09 * i - rnd.uniform(0, 0.03), mid - half, mid + half, rnd.uniform(0.02, 0.05), 0.014, 12, 0.1, rnd.uniform(-0.03, 0.03))
    for i in range(6):
        a, b = ((i + k) / 6 * 2 * spread - spread for k in (0, 1))
        w = fat * sin(PI * (i + 0.5) / 6)
        seg.append((sin(a) * (1 - w / 2), 0, -cos(a) * (1 - w / 2) + 0.1 * a * a, sin(b) * (1 - w / 2), 0, -cos(b) * (1 - w / 2) + 0.1 * b * b, max(0.03, w), 0.05))
    add(name, tris, simple=seg)


wave("gale1", 4, 1.25, 0.2, 5)
add("galeedge1", ribbon(1.012, -1.2, 1.2, 0.045, 0.06, 26, 0.1), simple=[(sin(a) * 1.0, 0, -cos(a) + 0.1 * a * a, sin(a + 0.4) * 1.0, 0, -cos(a + 0.4) + 0.1 * (a + 0.4) ** 2, 0.03, 0.07) for a in (-1.2, -0.8, -0.4, 0, 0.4, 0.8)])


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

flush("FxInkMesh", "волна разреза, разрез в воздухе, вихрь")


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

spare("ball1")
flush("FxFireMesh", "языки огня, колесо, цветок, ленты вихря, солнца")
for one in SPARE:
    joints[one[0]], bones[one[0]] = one[1:3]
    shells.extend(one[3])
flush("FxBallMesh", "гладкий шар, общий для нескольких героев")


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
def flat(tris):
    """плоское видно с двух сторон. Две стороны чуть разведены: у детали без толщины игра делит на ноль"""
    up = [tuple((x, 0.004, z) for x, _, z in t) for t in tris]
    low = [tuple((x, -0.004, z) for x, _, z in t) for t in tris]
    face = lambda t: (t[1][2] - t[0][2]) * (t[2][0] - t[0][0]) - (t[1][0] - t[0][0]) * (t[2][2] - t[0][2])
    return [t if face(t) > 0 else (t[0], t[2], t[1]) for t in up] + [t if face(t) < 0 else (t[0], t[2], t[1]) for t in low]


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

flush("FxVoidMesh", "кратер, воронка, трещины и взрыв")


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


# ------------------------------------------------------------- РУКА ИЗ НОЧНОГО НЕБА (Selka, Leaden Sky): огромная левая ладонь давит вниз
# Ладонь смотрит вниз, пальцы вперёд (-Z), большой палец справа (+X). Длина от запястья до кончиков около 1.8, ширина ладони около 1.
# Каждая фаланга своя форма, ноль в её суставе, тянется вперёд: игра сгибает пальцы сама. handcore: свет в щели сустава.
# sleeve: рваные полосы рукава, ноль в запястье, тянутся вверх (+Y) вокруг руки и сходят на нет, поэтому края у руки не видно
NIGHT = {"One": PAINTS["One"], "NightA": ("8C5BFF", "0D0626"), "NightB": ("D767F0", "14062C"), "NightC": ("5574FF", "070A28")}
# палец: где сустав на ладони (x, y, z), наклон вбок, половина ширины, длины фаланг. Те же числа в client/Leaden.luau
FINGERS = [((-0.415, 0.02, -0.12), 0.24, 0.122, (0.27, 0.18, 0.17)), ((-0.15, 0.035, -0.22), 0.09, 0.142, (0.34, 0.23, 0.2)),
           ((0.13, 0.04, -0.255), -0.05, 0.15, (0.37, 0.25, 0.21)), ((0.405, 0.03, -0.205), -0.21, 0.143, (0.33, 0.22, 0.2))]
THUMB = ((0.4, -0.03, 0.22), 0.165, (0.33, 0.29))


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


def smooth(a, b, x):
    k = min(1, max(0, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


def nebula(p):
    """свет туманности в точке руки (в осях всей ладони): два млечных пути наискосок, в них клочья"""
    x, y, z = p
    band = lambda c, w, kx, kz: math.exp(-((kx * x + kz * z + 0.5 * y - c) / w) ** 2)
    torn = 0.6 + 0.4 * sin(9 * x + 5 * z) * cos(7 * z - 6 * x + 3 * y)
    return max(band(0.12, 0.16, 0.8, 0.6), 0.9 * band(-0.62, 0.17, 0.5, 0.85), 0.7 * band(0.72, 0.13, 0.9, 0.5)) * torn


def ink(p):
    h = sin(5.1 * p[0] + 3.7 * p[2] + 0.6) + 0.5 * sin(8 * p[2] - 4 * p[0])
    return "NightB" if h > 0.62 else "NightC" if h < -0.62 else "NightA"


def put(name, tris, place, simple=(), glow=0.0, side=0.55):
    """тело фаланги: краска по месту на всей ладони. place: из осей детали в оси ладони (примерно, для узора)"""
    flip = solid(tris)[0] != tris[0]
    box = {"NightA": [], "NightB": [], "NightC": []}
    for t in tris:
        if flip:
            t = (t[0], t[2], t[1])
        mid = place([sum(p[i] for p in t) / 3 for i in range(3)])
        u, v = [t[1][i] - t[0][i] for i in range(3)], [t[2][i] - t[0][i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        m = math.sqrt(sum(c * c for c in n))
        if m < 1e-7:
            continue
        up = n[1] / m
        out = []
        for p in t:
            q = place(p[:3])
            own = p[3] if len(p) > 3 else 0
            lit = 0.1 + 0.16 * max(0, up) + 0.8 * nebula(q) * (side + (1 - side) * max(0, up)) + glow + own
            out.append((p[0], p[1], p[2], min(1, max(0, lit))))
        box[ink(mid)].append(tuple(out))
    first = True
    for k, list_ in box.items():
        if list_:
            add(name, list_, k, simple if first else ())
            first = False


def cut(w, up, down, z, y=0.0, n=10, flat=0.72, own=0.0):
    """сечение пальца: сверху круглее, снизу подушечка площе"""
    ring = []
    for q in range(n):
        a = TAU * (q + 0.5) / n
        c, s = cos(a), sin(a)
        c, s = math.copysign(abs(c) ** flat, c), math.copysign(abs(s) ** flat, s)
        ring.append((c * w, y + s * (up if s > 0 else down), z, own * max(0, s)))
    return ring


def phalanx(name, r, l, kind, place):
    """фаланга: у суставов толще, посередине уже, концы скруглены и прячутся друг в друга. kind: base | mid | tip | thumb"""
    if kind in ("tip", "thumb"):
        rows = [cut(0.6 * r, 0.6 * r, 0.6 * r, 0.42 * r), cut(0.93 * r, 0.92 * r, 0.86 * r, 0.16 * r), cut(1.0 * r, 1.04 * r, 0.92 * r, -0.12 * r, own=0.12), cut(0.92 * r, 0.86 * r, 0.96 * r, -0.4 * l),
                cut(0.96 * r, 0.8 * r, 1.06 * r, -0.66 * l), cut(0.84 * r, 0.62 * r, 0.96 * r, -0.92 * l, own=0.06), cut(0.52 * r, 0.32 * r, 0.62 * r, -1.1 * l, -0.05 * r, own=0.1)]
        tris = skin(rows)
        # ноготь: приподнятая пластина, светлее пальца
        w, z0, z1, y0, y1 = 0.56 * r, -0.44 * l, -1.1 * l, 0.92 * r, 0.52 * r
        top = [(-0.8 * w, y0, z0, 0.32), (0.8 * w, y0, z0, 0.32), (w, (y0 + y1) / 2 + 0.06 * r, (z0 + z1) / 2, 0.42), (0.62 * w, y1, z1, 0.55), (-0.62 * w, y1, z1, 0.55), (-w, (y0 + y1) / 2 + 0.06 * r, (z0 + z1) / 2, 0.42)]
        low = [(p[0], p[1] - 0.4 * r, p[2], 0) for p in top]
        tris += solid([(top[0], top[i], top[i + 1]) for i in range(1, 5)] + [(low[0], low[i + 1], low[i]) for i in range(1, 5)]
                      + [t for i in range(6) for t in ((top[i], low[i], low[(i + 1) % 6]), (top[i], low[(i + 1) % 6], top[(i + 1) % 6]))])
    else:
        rows = [cut(0.62 * r, 0.62 * r, 0.62 * r, 0.42 * r), cut(0.95 * r, 0.98 * r, 0.88 * r, 0.16 * r, own=0.06), cut(1.02 * r, 1.12 * r, 0.93 * r, -0.12 * r, own=0.16), cut(0.95 * r, 0.96 * r, 1.0 * r, -0.4 * l),
                cut(0.92 * r, 0.9 * r, 1.03 * r, -0.66 * l), cut(0.95 * r, 0.96 * r, 0.9 * r, -l + 0.3 * r, own=0.05), cut(0.88 * r, 0.9 * r, 0.83 * r, -l + 0.06 * r), cut(0.55 * r, 0.55 * r, 0.55 * r, -l - 0.2 * r)]
        tris = skin(rows)
    put(name, tris, place, [(0, 0, 0.1 * r, 0, 0, -l - (0.1 * r if kind in ("tip", "thumb") else 0), 1.9 * r, 1.8 * r)])


def palm():
    """ладонь: сетка поперёк u и вдоль v. Сверху косточки и сухожилия, снизу подушечки и впадина"""
    U, V_ = [-1, -0.93, -0.78, -0.56, -0.3, -0.05, 0.22, 0.48, 0.72, 0.9, 1], [0, 0.14, 0.32, 0.5, 0.68, 0.84, 0.95, 1]
    at_ = [f[0][0] / 0.55 for f in FINGERS]
    knee = [f[0][2] for f in FINGERS]

    def end(u):
        x = u * 0.55
        if x <= FINGERS[0][0][0]:
            return knee[0] + 0.05
        for i in range(3):
            a, b = FINGERS[i][0][0], FINGERS[i + 1][0][0]
            if x <= b:
                return knee[i] + (knee[i + 1] - knee[i]) * (x - a) / (b - a)
        return knee[3] + 0.05
    half = lambda v: 0.31 + 0.15 * smooth(0, 0.45, v) + 0.1 * smooth(0.4, 0.95, v)
    edge = lambda u: max(0.0, 1 - abs(u) ** 3.2) ** 0.55

    def top(u, v):
        bump = sum(math.exp(-((u - c) / 0.14) ** 2) for c in at_)
        h = 0.165 + 0.035 * sin(PI * min(1, v * 1.1)) + bump * (0.06 * smooth(0.6, 0.95, v) + 0.024 * smooth(0.1, 0.5, v)) - 0.05 * smooth(0.93, 1, v)
        return h * edge(u) * (1 - 0.12 * u * u)

    def low(u, v):
        ball = 0.075 * math.exp(-((u - 0.62) / 0.36) ** 2 - ((v - 0.36) / 0.3) ** 2) + 0.05 * math.exp(-((u + 0.66) / 0.34) ** 2 - ((v - 0.34) / 0.36) ** 2)
        pad = 0.035 * smooth(0.6, 0.85, v)
        return (0.11 + ball + pad - 0.03 * math.exp(-((u + 0.02) / 0.3) ** 2 - ((v - 0.5) / 0.3) ** 2)) * edge(u)
    pos = lambda u, v, y: (u * half(v), y, 0.62 + (end(u) - 0.62) * v)
    bone = lambda u, v: 0.16 * sum(math.exp(-((u - c) / 0.1) ** 2) for c in at_) * smooth(0.7, 0.95, v)
    a = [[(*pos(u, v, top(u, v)), bone(u, v)) for u in U] for v in V_]
    b = [[(*pos(u, v, -low(u, v)), 0) for u in U] for v in V_]
    # ряд: сверху слева направо, снизу обратно. Крайние точки у верха и низа общие
    rows = [r + s[-2:0:-1] for r, s in zip(a, b)]
    put("handpalm", skin(rows), lambda p: p, [(-0.24, 0, 0.6, -0.26, 0, -0.2, 0.5, 0.26), (0.2, 0, 0.6, 0.24, 0, -0.24, 0.5, 0.27)])
    # СВЕТ В ТРЕЩИНАХ: по тыльной стороне от запястья к косточкам, снизу три линии ладони
    r, tris, seg = random.Random(7), [], []

    def crack(way, w, y):
        """ломаная по точкам (u, v): гранёная полоска, к концам острая"""
        pts = [pos(u, v, y(u, v)) for u, v in way]
        m = len(pts) - 1
        for i in range(m):
            p, q = pts[i], pts[i + 1]
            d = math.hypot(q[0] - p[0], q[2] - p[2]) or 1
            nx, nz = (q[2] - p[2]) / d, -(q[0] - p[0]) / d
            wa, wb = w * sin(PI * (i + 0.12) / (m + 0.24)), w * sin(PI * (i + 1.12) / (m + 0.24))
            s = 0.012
            f = lambda c, k, dy: (c[0] + nx * k, c[1] + dy, c[2] + nz * k)
            ra, rb = [f(p, wa, 0), f(p, 0, s), f(p, -wa, 0), f(p, 0, -s)], [f(q, wb, 0), f(q, 0, s), f(q, -wb, 0), f(q, 0, -s)]
            tris.extend(skin([ra, rb]))
        seg.append((*pts[0], *pts[-1], w * 2, 0.02))
    for c in at_:
        way = [(c * 0.45 + r.uniform(-0.05, 0.05), 0.12)] + [(c * (0.45 + 0.55 * v) + r.uniform(-0.1, 0.1), v + r.uniform(-0.03, 0.03)) for v in (0.3, 0.46, 0.62, 0.78)] + [(c, 0.93)]
        crack(way, 0.013, top)
    for way in ([(0.86, 0.8), (0.5, 0.66), (0.15, 0.58), (-0.3, 0.5), (-0.7, 0.36)], [(-0.86, 0.74), (-0.5, 0.78), (-0.1, 0.8), (0.3, 0.9)], [(0.84, 0.76), (0.4, 0.6), (0.16, 0.4), (0.12, 0.16)]):
        crack(way, 0.02, lambda u, v: -low(u, v))
    add("handvein", tris, simple=seg)
    # звёзды на ладони
    spots = [(r.uniform(-0.85, 0.85), r.uniform(0.08, 0.95), q % 3 != 2) for q in range(26)]
    stars = [(pos(u, v, top(u, v) if s else -low(u, v)), r.uniform(0.007, 0.013) * (1.9 if q % 9 == 0 else 1)) for q, (u, v, s) in enumerate(spots)]
    add("handstar", solid([t for c, z in stars for t in grain(c, z, z)]), simple=[(c[0] - z, c[1], c[2], c[0] + z, c[1], c[2], 2 * z, 0.02) for c, z in stars[:4]])


def bones_():
    for i, (at0, yaw, r, ls) in enumerate(FINGERS):
        z = 0.0
        for j, l in enumerate(ls):
            place = lambda p, z=z: (at0[0] - sin(yaw) * (z - p[2]) + cos(yaw) * p[0], p[1], at0[2] - cos(yaw) * (z - p[2]) - sin(yaw) * p[0])
            phalanx(f"hand{i + 1}{'abc'[j]}", r * (1, 0.93, 0.87)[j], l, ("base", "mid", "tip")[j], place)
            z += l
    at0, r, ls = THUMB
    for j, l in enumerate(ls):
        place = lambda p, j=j: (at0[0] + 0.7 * (j * ls[0] - p[2]) + 0.7 * p[0], p[1], at0[2] - 0.7 * (j * ls[0] - p[2]) + 0.7 * p[0])
        phalanx(f"hand5{'ab'[j]}", r * (1, 0.9)[j], l, ("base", "thumb")[j], place)
    # свет в щели сустава: гранёный диск чуть уже пальца, половина ширины пальца = 1
    add("handcore", skin([cut(0.6, 0.6, 0.6, 0.16, n=8), cut(0.965, 0.98, 0.92, 0.0, n=8), cut(0.6, 0.6, 0.6, -0.16, n=8)]), simple=[(0, 0, 0.1, 0, 0, -0.1, 1.9, 1.9)])


def sleeve():
    """РУКАВ: манжета у запястья и четыре рваные полосы, игра ставит их по кругу внахлёст"""
    turn = lambda a, d, y: (cos(a) * d, y, sin(a) * d)
    n = 14
    row = lambda d, y, own: [(*turn(-TAU * q / n, d * (1.0 if q % 2 else 0.95), y), own) for q in range(n)]
    here = lambda p: (0.9 * p[0], 0.6 * p[1], 0.6 + 0.5 * p[2] + 0.8 * p[1])
    put("handcuff", skin([row(0.33, -0.02, 0), row(0.44, -0.05, 0.5), row(0.49, 0.01, 0.6), row(0.47, 0.1, 0.08), row(0.51, 0.17, 0.5), row(0.46, 0.22, 0.35), row(0.35, 0.32, 0)]), here,
        [(-0.4, 0.05, 0, 0.4, 0.05, 0, 0.8, 0.2)])
    # само предплечье внутри рукава
    arm = lambda d, y: [(*turn(-TAU * q / 10, d * (1 if q % 2 else 0.96), y), 0) for q in range(10)]
    put("handarm", skin([arm(0.2, -0.16), arm(0.28, -0.06), arm(0.29, 0.1), arm(0.31, 0.6), arm(0.27, 1.2), arm(0.1, 1.9)]), here, [(0, -0.1, 0, 0, 1.5, 0, 0.52, 0.52)])
    for s in range(4):
        r = random.Random(90 + s)
        tall, w0 = (2.7, 2.1, 3.1, 2.4)[s], TAU / 8 * 0.66
        m, k = 11, 4
        rows = []
        for j in range(m + 1):
            v = j / m
            y = 0.1 + tall * v ** 1.15
            # расходится от манжеты, перехвачен у локтя и снова шире. К верху полоса сужается и рвётся
            d = 0.46 + 0.16 * smooth(0, 0.3, v) - 0.1 * smooth(0.3, 0.55, v) + 0.42 * v * v
            body = w0 * (1 - smooth(0.35, 1.0, v) ** 1.2) * (1 + 0.14 * sin(9 * v + s * 2) + r.uniform(-0.1, 0.1) * v) + 0.012
            lean = 0.34 * v * v * (1 if s % 2 else -0.7) + 0.05 * sin(6 * v + s)
            line = []
            for q in range(k + 1):
                f = q / k * 2 - 1
                fold = 0.035 * (1 if q % 2 else -1) * (0.4 + v)
                own = 0.4 * math.exp(-(v / 0.05) ** 2) + 0.3 * smooth(0.5, 1, v) + (0.14 if q % 2 else -0.03)
                line.append((f * body + lean, d + fold, y + (0.05 * r.uniform(-1, 1) if 0 < q < k else 0) * v, own))
            rows.append([(*turn(a, dd, yy), o) for a, dd, yy, o in line] + [(*turn(a, dd - 0.03, yy), o) for a, dd, yy, o in reversed(line)])
        ang = [(0.0, rows[j][k // 2]) for j in (0, 3, 6, 9, m)]
        put(f"sleeve{s + 1}", skin(rows), lambda p, s=s: (p[0] - 0.55 + 0.35 * s, 0.0, 0.55 * p[1] - 0.75 + 0.2 * s),
            glow=0.05, side=1.0, simple=[(*ang[i][1][:3], *ang[i + 1][1][:3], (0.62, 0.6, 0.45, 0.2)[i], 0.05) for i in range(4)])


def mark():
    """плоский след: ладонь (handmark1) и палец (handmark2, длина 1 от сустава, половина ширины 1). Сначала это тень руки, потом светлый отпечаток"""
    def flat(pts):
        n, up, low = len(pts), [(x, 0.5, z) for x, z in pts], [(x, -0.5, z) for x, z in pts]
        out = [t for i in range(1, n - 1) for t in ((up[0], up[i], up[i + 1]), (low[0], low[i + 1], low[i]))]
        for i in range(n):
            k = (i + 1) % n
            out += [(up[i], low[i], low[k]), (up[i], low[k], up[k])]
        return solid(out)
    add("handmark1", flat([(-0.3, 0.62), (-0.46, 0.4), (-0.52, 0.1), (-0.5, -0.14), (-0.3, -0.2), (0.0, -0.25), (0.28, -0.24), (0.5, -0.2), (0.54, 0.05), (0.5, 0.36), (0.3, 0.62)]), simple=[(0, 0, 0.62, 0, 0, -0.22, 0.95, 0.9)])
    add("handmark2", flat([(-0.95, 0.12), (-0.98, -0.3), (-0.9, -0.75), (-0.66, -0.94), (-0.24, -1.0), (0.24, -1.0), (0.66, -0.94), (0.9, -0.75), (0.98, -0.3), (0.95, 0.12)]), simple=[(0, 0, 0.1, 0, 0, -1, 1.9, 0.9)])


def grain(c, z, h):
    """звезда: крупинка с восемью гранями, z половина ширины, h половина высоты"""
    rim = [(c[0] + z, c[1], c[2]), (c[0], c[1], c[2] + z), (c[0] - z, c[1], c[2]), (c[0], c[1], c[2] - z)]
    top, low = (c[0], c[1] + h, c[2]), (c[0], c[1] - h, c[2])
    return [t for q in range(4) for t in ((rim[q], top, rim[(q + 1) % 4]), (rim[(q + 1) % 4], low, rim[q]))]


palm()
bones_()
sleeve()
mark()

# небо, которое легло на землю: звёзды на одном блоке, квадрат со стороной 1
for i in range(3):
    r = random.Random(70 + i)
    spots = [((r.uniform(-0.44, 0.44), 0, r.uniform(-0.44, 0.44)), 0.035 if q == 0 else r.uniform(0.01, 0.02)) for q in range(9)]
    add(f"starbed{i + 1}", solid([t for c, z in spots for t in grain(c, z, 0.012)]), simple=[(c[0] - z, 0, c[2], c[0] + z, 0, c[2], z * 2, 0.02) for c, z in spots[:3]])

flush("FxSkyMesh", "рука из ночного неба по частям и небо на земле", paints=NIGHT)


# ============================================================= MAELSTROM CROWN (Hodrek): торнадо от бисенто
# funnel1..3: ярус воронки. Стена ветра складками, как скрученная ткань: складка светлая по краю и тёмная у корня. Радиус 1 в середине, высота от -0.5 до 0.5, кверху шире, края рваные.
# Видна только изнутри (лицо к оси): поэтому стена стоит за спиной героя и никогда его не закрывает, с какой стороны ни смотри. Складки закручены так, что при вращении влево ползут вверх.
# husk1..3 и huskedge1..3: та же стена, но лицом наружу и со складками глубже. Стоит спереди, выше головы героя: с ней вихрь круглый, а не половинка.
# funneledge1..3: светлые края тех же складок, острые ленты. Крутить вместе с ярусом. Красит игра.
WIND = {"One": PAINTS["One"], "Wind": ("FFFFFF", "6478A4")}


def funnel(j, folds, twist, seed, name="funnel", out=False, hair=2, rib=1.0, cut=1.0):
    r = random.Random(seed)
    US = (0.0, 0.14, 0.36, 0.62, 0.84)                                  # точки поперёк складки: корень, склон, край
    NY = 7
    start = [(k + r.uniform(-0.16, 0.16)) / folds * TAU for k in range(folds)]
    deep = [r.uniform(0.75, 1.25) * (1.35 if out else 1) * cut for _ in range(folds)]
    ph = [r.uniform(0, TAU) for _ in range(folds)]
    edge = lambda k, y: start[k % folds] + TAU * (k // folds) + twist * y + 0.07 * sin(y * 5 + ph[k % folds])
    flare = lambda y: 1 + 0.3 * y + 0.1 * y * y
    cols = []
    for k in range(folds):
        for u in US:
            cols.append((k, u, r.uniform(-0.1, 0.1)))
    lift = [(r.uniform(-0.05, 0.16) if i % 2 else r.uniform(-0.12, 0.02)) for i in range(len(cols))]
    drop = [(r.uniform(-0.12, 0.04) if i % 2 else r.uniform(0.0, 0.1)) for i in range(len(cols))]

    def dot(i, q):
        k, u, w = cols[i % len(cols)]
        y = -0.5 + drop[i % len(cols)] * (1 - q) ** 3 + q + lift[i % len(cols)] * q ** 3
        a = edge(k, y) * (1 - u) + edge(k + 1, y) * u
        a += TAU * (i // len(cols))
        d = 0.11 * deep[k]
        rad = flare(y) * (1 + d * (u - 0.5 if out else 0.5 - u))                            # от корня (дальше от оси) к краю (ближе к оси), потом скачок
        lit = 0.02 + 0.98 * u ** 1.25
        lit *= 0.82 + 0.18 * q + w * 0.6
        return (-sin(a) * rad, y, -cos(a) * rad, max(0.0, min(1.0, lit)))

    tris = []
    for i in range(len(cols)):
        for m in range(NY):
            q0, q1 = m / NY, (m + 1) / NY
            A, B, C, D = dot(i, q0), dot(i + 1, q0), dot(i + 1, q1), dot(i, q1)
            for t in ((A, B, C), (A, C, D)):
                tris.append(t if out else (t[0], t[2], t[1]))                         # лицом к оси. Обход у всех один: у корня складки грань почти боковая, и по направлению её не угадать
    # без сеток: восемь досок по кругу, игра гасит те, что перед героем
    slabs = []
    for i in range(8):
        a = i / 8 * TAU
        p = [(-sin(a + twist * y * 0.5) * flare(y), y, -cos(a + twist * y * 0.5) * flare(y)) for y in (-0.55, 0.55)]
        slabs.append((*p[0], *p[1], 0.55, 0.02))
    add(f"{name}{j}", tris, "Wind", slabs)

    band, seg = [], []
    for i in range(folds * (1 + hair if out else 1)):                           # снаружи ещё по две тонкие нити на каждой складке: видно, что это ветер
        k, thin = i // (1 + hair) if out else i, out and i % (1 + hair) > 0
        side = r.uniform(0.2, 0.75) if thin else 0
        y0 = r.uniform(-0.6 if thin else -0.55, 0.1 if thin else -0.2)
        y1 = min(0.6, y0 + (r.uniform(0.3, 0.7) if thin else r.uniform(0.5, 1.0)))
        w = r.uniform(0.006, 0.013) * rib if thin else r.uniform(0.016, 0.042) * rib
        rows = []
        for m in range(13):
            q = m / 12
            y = y0 + (y1 - y0) * q
            body = w * (sin(PI * q ** 0.7) ** 0.8) + 0.0006
            a = edge(k, y) * (1 - side) + edge(k + 1, y) * side
            rad = flare(y) * (1 + 0.11 * deep[k % folds] * (side - 0.5)) + 0.012 if thin else flare(y) * (1 + 0.05 * deep[(k - 1) % folds] * (0.75 if out else -1)) + (0.014 if out else -0.012)
            rows.append([(-sin(a + e) * rad, y, -cos(a + e) * rad) for e in (-body, body, 0)])
        for m in range(12):                                             # тоже только лицом к оси: перед героем лент нет
            A, B, C, D = rows[m][0], rows[m][1], rows[m + 1][1], rows[m + 1][0]
            band += [(A, B, C), (A, C, D)] if out else [(A, C, B), (A, D, C)]
        if k % 2 == 0 and not thin:
            for m in (0, 4, 8):
                p, q = rows[m][2], rows[m + 4][2]
                seg.append((*p, *q, w * 1.6, 0.02))
    add(f"{name}edge{j}", band, simple=seg)


for j in range(3):
    funnel(j + 1, (7, 6, 8)[j], (-1.7, -1.45, -1.9)[j], 700 + j * 13)
    funnel(j + 1, (9, 8, 10)[j], (-1.9, -1.65, -2.1)[j], 760 + j * 13, "husk", True)
flush("FxTwisterMesh", "стена ветра, из которой собрано торнадо Hodrek, и светлые края её складок", paints=WIND)


# ============================================================= TWIN LEVIATHANS (Hodrek): две круглые волны и всплеск
# Язык тот же, что у торнадо: вода лежит складками, как скрученная ткань, по краям складок светлые нити, пена рваная. Без обводки и шаров: владелец назвал их слишком мультяшными.
# Все размеры в долях высоты, ставь одним числом по всем осям. Волна идёт к -Z, длина по X 2.8.
# roller: толща волны с завитком, губа рваная. rolleredge: светлые нити по складкам. rollerfoam: рваная белая кромка губы и подошвы.
# clash, clashedge, clashfoam: стена воды от их столкновения. surf, surfedge, surffoam: кольцо волны от подножия. drip: осколок воды.
def spline(pts, n):
    """гладкая кривая через точки (Катмулл-Ром), n кусков на каждый отрезок"""
    out = []
    for i in range(len(pts) - 1):
        p = [pts[max(0, min(len(pts) - 1, i + k))] for k in (-1, 0, 1, 2)]
        for m in range(n):
            t = m / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)))
    return out + [tuple(pts[-1])]


def facing(t):
    u, v = [t[1][k] - t[0][k] for k in range(3)], [t[2][k] - t[0][k] for k in range(3)]
    return u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]


def cover(grid, up):
    """ряды замкнутых сечений -> грани наружу. up: точка внутри первой пары рядов, от неё и смотрим"""
    out, N = [], len(grid[0])
    for a, b in zip(grid, grid[1:]):
        for j in range(N):
            k = (j + 1) % N
            out += [(a[j], b[k], a[k]), (a[j], b[j], b[k])]
    good = sum(1 if sum(n * (t[0][k] - up(t)[k]) for k, n in enumerate(facing(t))) > 0 else -1 for t in out)
    return out if good > 0 else [(a, c, b) for a, b, c in out]


def thread(path, w):
    """светлая нить: тонкая трёхгранная, острая с двух концов"""
    rows, n = [], len(path) - 1
    for m, c in enumerate(path):
        a, b = path[max(0, m - 1)], path[min(n, m + 1)]
        d = UNIT3(tuple(b[k] - a[k] for k in range(3)))
        side = UNIT3((d[2] + 1e-4, 0.0, -d[0]))
        up = (d[1] * side[2] - d[2] * side[1], d[2] * side[0] - d[0] * side[2], d[0] * side[1] - d[1] * side[0])
        q = w * sin(PI * (0.03 + 0.94 * m / n)) ** 0.8
        rows.append([tuple(c[k] + (side[k] * sin(e) + up[k] * cos(e)) * q for k in range(3)) for e in (0, TAU / 3, 2 * TAU / 3)])
    return cover(rows, lambda t: [sum(p[k] for row in rows[:2] for p in row) / 6 for k in range(3)]) if n == 1 else skin(rows)


UNIT3 = lambda v: tuple(c / (math.sqrt(sum(q * q for q in v)) or 1) for c in v)
# сечение завитка: (z, y) от задней подошвы вверх по спине, через гребень к губе и обратно по внутренней стороне
BACK = [(1.0, 0.0), (0.74, 0.12), (0.5, 0.38), (0.28, 0.72), (0.0, 0.95), (-0.32, 0.97), (-0.6, 0.79), (-0.72, 0.55)]
FACE = [(-0.72, 0.55), (-0.57, 0.68), (-0.4, 0.8), (-0.16, 0.76), (0.0, 0.6), (0.05, 0.4), (-0.03, 0.2), (-0.26, 0.07), (-0.62, 0.0)]
back, face = spline(BACK, 2), spline(FACE, 2)
SECT, LIP, HALF = back + face[1:], len(back) - 1, 1.4
r = random.Random(41)
FOLDS = 17
US = (0.0, 0.16, 0.42, 0.7, 0.93)
start = [(k + r.uniform(-0.36, 0.36)) / FOLDS * 2 - 1 for k in range(FOLDS + 1)]
start[0], start[-1] = -1.0, 1.0
deep = [r.uniform(0.45, 1.6) for _ in range(FOLDS)]
tongue = [r.uniform(0.04, 0.3) * (1.35 if k % 3 == 1 else 0.8) for k in range(FOLDS)]   # насколько складка вытянула губу языком
ph = [r.uniform(0, TAU) for _ in range(FOLDS + 1)]


def rollerdot(k, u, j, lift=0.0):
    """складка k, место поперёк складки u, точка сечения j -> точка волны и свет"""
    z, y = SECT[j]
    q = j / LIP if j <= LIP else (len(SECT) - 1 - j) / (len(SECT) - 1 - LIP)                # 0 у подошвы, 1 на губе
    line = lambda i: start[i] + (0 if i in (0, FOLDS) else (0.17 * (q - 0.5) + 0.022 * sin(q * 5 + ph[i])) * (1 - start[i] ** 4))
    x = line(k) * (1 - u) + line(k + 1) * u
    (z0, y0), (z1, y1) = SECT[max(0, j - 1)], SECT[min(len(SECT) - 1, j + 1)]
    d = math.hypot(z1 - z0, y1 - y0) or 1
    n = ((y1 - y0) / d, -(z1 - z0) / d)                                                       # поперёк толщи
    if j == LIP:
        n = (-0.35, -0.94)
    out = NSIGN * (0.075 * deep[k] * (u - 0.5) * (0.35 + 0.65 * q) * (0.6 if j < LIP - 3 else 1) + lift)
    ripple = sin(j * 1.7 + ph[k] * 2 + u * 2.4) * 0.6 + sin(j * 0.8 + ph[k + 1] * 3 - u * 3.1) * 0.4       # рябь: гладкая вода смотрится пустой (владелец, 2026-12-24)
    out += NSIGN * 0.013 * ripple * (0 if j in (0, LIP, len(SECT) - 1) else 1)
    pull = max(0.0, 1 - abs(j - LIP) / 2.6) * tongue[k] * max(0.0, 1 - abs(u - 0.62) / 0.62) ** 1.2
    z, y = z + n[0] * out - 0.45 * pull, y + n[1] * out - 0.9 * pull
    s = max(0.0, 1 - abs(x) ** 2.7) ** 0.55 * (1 + 0.05 * sin(x * 5 + 0.6) + 0.035 * sin(x * 11))
    curl = 0.55 + 0.45 * s
    lit = (0.03 + 0.97 * u ** 1.25) * (0.35 + 0.65 * min(1, y * 1.15)) * (0.84 + 0.2 * ripple) + 0.07 * ripple
    return (x * HALF, y * s, (z * curl if z < 0 else z) * (0.35 + 0.65 * s) + 0.06 * sin(x * 4.2), max(0.0, min(1.0, lit)))


NSIGN = 1
if rollerdot(8, 0.9, 8, 0.1)[1] < rollerdot(8, 0.9, 8, 0)[1]:
    NSIGN = -1                                                                                # наружу у спины это вверх
grid = [[rollerdot(k, u, j) for j in range(len(SECT))] for k in range(FOLDS) for u in US] + [[rollerdot(FOLDS - 1, 1.0, j) for j in range(len(SECT))]]
body = cover(grid, lambda t: (t[0][0], 0.3, 0.45))
crest = max(body, key=lambda t: sum(p[1] for p in t))
body = body if facing(crest)[1] > 0 else [(a, c, b) for a, b, c in body]
add("roller", body, "Wind", [(0, SECT[q][1], SECT[q][0], 0, SECT[q + 3][1], SECT[q + 3][0], 2.3, 0.09) for q in range(0, len(SECT) - 3, 3)])

lines, seg = [], []
END = len(SECT) - 1
for k in range(1, FOLDS):
    for side in (0, 1):                                                                       # спина и внутренняя сторона
        a, b = (1, LIP - 1) if side == 0 else (LIP + 1, END - 1)
        for thin in ((False,) if k % (3 if side else 5) == 1 else ()):                                   # нитей мало: от частых ярких полос рябит в глазах (владелец, 2026-12-24)
            lo = a + (r.uniform(0, 0.45) if thin or not side else r.uniform(0, 0.2)) * (b - a)
            hi = b - (r.uniform(0, 0.4) if thin else r.uniform(0, 0.12)) * (b - a)
            u, path = (r.uniform(0.2, 0.75) if thin else 0.93), []
            for m in range(9):
                f = lo + (hi - lo) * m / 8
                i = min(END - 1, int(f))
                p, p2 = rollerdot(k, u, i, 0.008), rollerdot(k, u, i + 1, 0.008)
                path.append(tuple(p[e] + (p2[e] - p[e]) * (f - i) for e in range(3)))
            w = r.uniform(0.0022, 0.0042) if thin else r.uniform(0.005, 0.0095)
            lines += thread(path, w)
            if not thin:
                seg += [(*path[0], *path[4], w * 3, 0.02), (*path[4], *path[8], w * 3, 0.02)]
add("rolleredge", lines, simple=seg)

# струи воды внутри складок: их много, но они почти того же цвета, что вода, и не светятся. Вода живая, а глаза не режет
lines = []
for k in range(FOLDS):
    for side, m in ((0, 2), (1, 4)):
        a, b = (1, LIP - 1) if side == 0 else (LIP + 1, END - 1)
        for e in range(m):
            lo = a + r.uniform(0, 0.6) * (b - a)
            hi = min(b, lo + r.uniform(0.22, 0.6) * (b - a))
            u, slip, path = r.uniform(0.12, 0.8), r.uniform(-0.12, 0.12), []
            for q in range(6):
                f = lo + (hi - lo) * q / 5
                i = min(END - 1, int(f))
                v = max(0.05, min(0.95, u + slip * (q / 5 - 0.5)))
                p, p2 = rollerdot(k, v, i, 0.004), rollerdot(k, v, i + 1, 0.004)
                path.append(tuple(p[c] + (p2[c] - p[c]) * (f - i) for c in range(3)))
            lines += thread(path, r.uniform(0.003, 0.009))
add("rollervein", lines, simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])

torn, seg = [], []
cols = [(k, u) for k in range(FOLDS) for u in US]
for at, reach, base in ((LIP, 0.55, 0), (END, 2.0, 1)):
    edge = [(r.uniform(0.1, 0.45) if r.random() < 0.72 else r.uniform(0.6, 1.0)) * reach for _ in cols]
    for c in range(len(cols) - 1):
        for sign in ((-1, 1) if not base else (-1,)):
            def spot(c, f):
                j = max(0.0, min(END, at + sign * f))
                i = min(END - 1, int(j))
                p, p2 = rollerdot(*cols[c], i, 0.012), rollerdot(*cols[c], i + 1, 0.012)
                return tuple(p[e] + (p2[e] - p[e]) * (j - i) for e in range(3))
            back = 0.5 if sign < 0 and not base else 1                                         # на спину пены заходит меньше
            A = [spot(c, edge[c] * back * h) for h in (0, 0.5, 1)]
            B = [spot(c + 1, edge[c + 1] * back * h) for h in (0, 0.5, 1)]
            for h in range(2):
                for t in ((A[h], B[h], B[h + 1]), (A[h], B[h + 1], A[h + 1])):
                    torn += [t, (t[0], t[2], t[1])]                                           # с двух сторон: рваный край виден отовсюду
        if c % 12 == 6:
            seg.append((*spot(c, 0), *spot(min(len(cols) - 1, c + 9), 0), 0.1, 0.05))
add("rollerfoam", torn, simple=seg)
# по чему бегут светлые мазки: внутренняя сторона завитка от подошвы к губе (y, z)
track = [face[len(face) - 1 - int(q * (len(face) - 1) / 12)] for q in range(13)]
flush("FxRollerMesh", "круглая волна Hodrek: вода складками, светлые нити, рваная пена", more="track = { " + ", ".join(f"{{ {y:.3f}, {z:.3f} }}" for z, y in track) + " },", paints=WIND)

# кольцо волны от подножия: та же волна, только по кругу
def around(name, folds, prof, lipat, fold, twist, tongue, bumps, us, foam, wild=0.0, hats=0):
    """prof: (радиус, высота) по кругу сечения, lipat: номер точки губы в prof. fold: глубина складок, tongue: насколько язык стекает с губы.
    wild: насколько разные гребни у соседних складок (далеко и высоко или коротко), hats: сколько нитей сверху на гребне"""
    sect = spline(prof, 2)
    lip, last = lipat * 2, len(sect) - 1
    begin = [(k + r.uniform(-0.34, 0.34)) / folds * TAU for k in range(folds)]
    begin.append(begin[0] + TAU)
    deep = [r.uniform(0.45, 1.6) for _ in range(folds)]
    tong = [r.uniform(0.15, 1.0) * tongue * (1.4 if k % 3 == 1 else 0.7) for k in range(folds)]
    wob = [r.uniform(0, TAU) for _ in range(folds)]
    wob.append(wob[0])
    # гребень собран в несколько больших струй: соседние складки летят вместе, дальше и выше или короче и ниже
    turn3, turn5 = r.uniform(0, TAU), r.uniform(0, TAU)
    swell = lambda a: 0.6 * sin(3 * a + turn3) + 0.4 * sin(5 * a + turn5)
    own = [r.uniform(-0.25, 0.3) for _ in range(folds)]
    gap = [r.uniform(0.12, 0.3) for _ in range(folds)]
    gap.append(gap[0])

    def at(k, u, j, lift=0.0):
        R, y = sect[j]
        q = j / lip if j <= lip else 1 - 0.6 * (j - lip) / (last - lip)
        a = begin[k] * (1 - u) + begin[k + 1] * u + twist * q + 0.045 * sin(6 * q + wob[k] * (1 - u) + wob[k + 1] * u)
        (r0, y0), (r1, y1) = sect[max(0, j - 1)], sect[min(last, j + 1)]
        d = math.hypot(r1 - r0, y1 - y0) or 1
        n = ((y1 - y0) / d, -(r1 - r0) / d) if j != lip else (0.94, -0.35)
        out = fold * deep[k] * (u - 0.5) * (0.35 + 0.65 * q) + lift
        pull = max(0.0, 1 - abs(j - lip) / 2.6) * tong[k] * max(0.0, 1 - abs(u - 0.62) / 0.62) ** 1.2
        wide = 1 + bumps * q * (0.6 * sin(3 * a + 1.1) + 0.4 * sin(7 * a))
        tall = 1 + bumps * (0.7 * sin(2 * a + 0.4) + 0.45 * sin(5 * a + 2))
        R, y = (R + n[0] * out + 0.35 * pull) * wide, (y + n[1] * out) * tall - 0.9 * pull
        if wild:
            peak = max(0.0, 1 - abs(u - 0.55) / 0.55) ** 0.7
            go = max(0.0, 1 - abs(j - lip) / (lip * 0.5 if j < lip else last - lip)) ** 0.8
            big = swell(a)
            reach = 1 + wild * (big + own[k] * peak) - (gap[k] * (1 - u) + gap[k + 1] * u) * (1 - peak)
            neck = sect[int(lip * 0.6)][0]
            R = neck + (R - neck) * (1 + go * (reach - 1)) if R > neck else R
            y *= 1 + go * wild * 0.42 * (big + 0.6 * own[k] * peak)
        R = max(0.0, R)
        return -sin(a) * R, y, -cos(a) * R, max(0.0, min(1.0, (0.03 + 0.97 * u ** 1.25) * (0.4 + 0.6 * q)))

    cols = [(k, u) for k in range(folds) for u in us]
    grid = [[at(k, u, j) for j in range(last + 1)] for k, u in cols] + [[at(folds - 1, 1.0, j) for j in range(last + 1)]]
    tris = []
    for a, b in zip(grid, grid[1:]):
        for j in range(last):
            tris += [(a[j], b[j + 1], a[j + 1]), (a[j], b[j], b[j + 1])]
    low = [t for t in tris if max(p[1] for p in t) < 0.6 * max(p[1] for p in prof)][: folds * 6]
    good = sum(1 if facing(t)[0] * t[0][0] + facing(t)[2] * t[0][2] > 0 else -1 for t in low if math.hypot(t[0][0], t[0][2]) > 0.05)
    tris = tris if good > 0 else [(a, c, b) for a, b, c in tris]
    lines, torn, seg, seg2 = [], [], [], []
    for k in range(folds):
        for thin in (False,) if k % 3 == 1 else ():
            lo, hi = (1 + r.uniform(0, 0.4 if thin else 0.12) * lip), lip - 1 - r.uniform(0, 0.4 if thin else 0.08) * lip
            u, path = (r.uniform(0.2, 0.75) if thin else 0.93), []
            for m in range(9):
                f = lo + (hi - lo) * m / 8
                i = min(last - 1, int(f))
                p, p2 = at(k, u, i, 0.006), at(k, u, i + 1, 0.006)
                path.append(tuple(p[e] + (p2[e] - p[e]) * (f - i) for e in range(3)))
            w = r.uniform(0.0022, 0.0042) if thin else r.uniform(0.005, 0.0095)
            lines += thread(path, w)
            if not thin:
                seg2 += [(*path[0], *path[4], w * 3, 0.02), (*path[4], *path[8], w * 3, 0.02)]
        for q0, q1 in ((0, lip // 2), (lip // 2, lip)):
            a, b = at(k, 0.5, q0)[:3], at(k, 0.5, q1)[:3]
            seg.append((*a, *b, TAU / folds * max(0.12, math.hypot(b[0], b[2])) * 1.25, 0.06))
    for k in range(folds):
        for _ in range(hats):
            u, path = r.uniform(0.1, 0.95), []
            lo, hi = lip + 1 + r.uniform(0, 1.5), last - r.uniform(1.5, 4)
            for m in range(7):
                f = lo + (hi - lo) * m / 6
                i = min(last - 1, int(f))
                p, p2 = at(k, u, i, 0.007), at(k, u, i + 1, 0.007)
                path.append(tuple(p[e] + (p2[e] - p[e]) * (f - i) for e in range(3)))
            lines += thread(path, r.uniform(0.0025, 0.007))
    for mark, reach in foam:
        edge = [(r.uniform(0.1, 0.45) if r.random() < 0.72 else r.uniform(0.6, 1.0)) * reach for _ in cols]
        edge.append(edge[0])
        ring = cols + [(folds - 1, 1.0)]
        for c in range(len(cols)):
            for sign in (-1, 1):
                def spot(c, f):
                    j = max(0.0, min(last, mark * 2 + sign * f))
                    i = min(last - 1, int(j))
                    p, p2 = at(*ring[c], i, 0.01), at(*ring[c], i + 1, 0.01)
                    return tuple(p[e] + (p2[e] - p[e]) * (j - i) for e in range(3))
                A = [spot(c, edge[c] * h) for h in (0, 0.5, 1)]
                B = [spot(c + 1, edge[c + 1] * h) for h in (0, 0.5, 1)]
                for h in range(2):
                    for t in ((A[h], B[h], B[h + 1]), (A[h], B[h + 1], A[h + 1])):
                        torn += [t, (t[0], t[2], t[1])]
    add(name, tris, "Wind", seg)
    add(name + "edge", lines, simple=seg2)
    add(name + "foam", torn, simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])


# стена от столкновения: две волны врезались друг в друга, воду между ними выдавило вверх и разорвало в обе стороны. Длина по Z от -1 до 1, волны пришли с +X и -X
def clash(folds, half, valley, fold, wild, us):
    """half: (в сторону, вверх) от подошвы к губе и обратно к середине, вторая половина такая же. valley: номер губы"""
    side = spline(half, 2)
    lip, mid = valley * 2, len(side) - 1
    last = 2 * mid
    begin = [(k + r.uniform(-0.36, 0.36)) / folds * 2 - 1 for k in range(folds + 1)]
    begin[0], begin[-1] = -1.0, 1.0
    deep = [[r.uniform(0.45, 1.6) for _ in range(folds)] for _ in (0, 1)]
    tong = [[r.uniform(0.12, 0.42) * (1.5 if (k + e) % 3 == 1 else 0.7) for k in range(folds)] for e in (0, 1)]
    jets = [r.uniform(0.35, 1.05) if k % 2 == 1 else r.uniform(0.05, 0.3) for k in range(folds)]                # струи из середины, выше всего
    bend = [r.uniform(-0.3, 0.3) for _ in range(folds)]                                                        # каждую рвёт в свою сторону
    ph = [[r.uniform(0, TAU) for _ in range(4)] for _ in (0, 1)]
    wob = [r.uniform(0, TAU) for _ in range(folds + 1)]
    swell = lambda z, e: 0.6 * sin(3.4 * z + ph[e][0]) + 0.4 * sin(7.3 * z + ph[e][1])

    def at(k, u, j, lift=0.0):
        e, i = (0, j) if j <= mid else (1, last - j)
        way = 1 if e == 0 else -1
        x, y = side[i]
        q = i / lip if i <= lip else 1 - 0.4 * (i - lip) / (mid - lip)
        line = lambda c: begin[c] + (0 if c in (0, folds) else 0.14 * (q - 0.5) + 0.03 * sin(q * 6 + wob[c])) * (1 - begin[c] ** 4)
        z = line(k) * (1 - u) + line(k + 1) * u
        (x0, y0), (x1, y1) = side[max(0, i - 1)], side[min(mid, i + 1)]
        d = math.hypot(x1 - x0, y1 - y0) or 1
        n = ((y1 - y0) / d, -(x1 - x0) / d) if i != lip else (0.75, -0.66)
        uu = u if e == 0 else 1 - u
        out = fold * deep[e][k] * (uu - 0.5) * (0.35 + 0.65 * q) + lift
        ripple = sin(i * 1.6 + wob[k] * 2 + u * 2.6) * 0.6 + sin(i * 0.75 + wob[k + 1] * 3 - u * 3) * 0.4
        out += 0.016 * ripple * (0 if i in (0, lip, mid) else 1)
        peak = max(0.0, 1 - abs(uu - 0.6) / 0.6) ** 1.1
        near = max(0.0, 1 - abs(i - lip) / 2.6)
        pull = near * tong[e][k] * peak
        end = max(0.0, 1 - abs(z) ** 3) ** 0.6                                                   # к концам стена ниже и уже
        big = swell(z, e)
        go = max(0.0, 1 - abs(i - lip) / (lip * 0.75 if i < lip else mid - lip)) ** 0.8
        x = (x + n[0] * out) * (1 + go * wild * big) + pull * 0.95
        y = (y + n[1] * out) * (1 + go * wild * 0.55 * swell(z + 0.35, e)) + pull * (0.75 - 0.9 * abs(big))
        core = max(0.0, 1 - (mid - i) / (0.6 * (mid - lip))) ** 1.2
        jet = core * jets[k] * max(0.0, 1 - abs(u - 0.5) / 0.5) ** 0.8
        y += jet
        lit = (0.03 + 0.97 * uu ** 1.25) * (0.4 + 0.6 * min(1, y * 1.1)) * (0.84 + 0.2 * ripple) + 0.07 * ripple
        return way * max(0.0, x) * (0.35 + 0.65 * end) + bend[k] * jet, max(0.0, y) * end, z, max(0.0, min(1.0, lit))

    cols = [(k, u) for k in range(folds) for u in us] + [(folds - 1, 1.0)]
    grid = [[at(k, u, j) for j in range(last + 1)] for k, u in cols]
    tris = []
    for a, b in zip(grid, grid[1:]):
        for j in range(last):
            tris += [(a[j], b[j + 1], a[j + 1]), (a[j], b[j], b[j + 1])]
    good = sum(1 if facing(t)[0] * t[0][0] > 0 else -1 for t in tris if 0.08 < t[0][1] < 0.35 and abs(t[0][0]) > 0.05)
    tris = tris if good > 0 else [(a, c, b) for a, b, c in tris]
    lines, torn, seg, seg2 = [], [], [], []

    def road(k, u, lo, hi, lift=0.006, n=8):
        out = []
        for m in range(n + 1):
            f = lo + (hi - lo) * m / n
            i = min(last - 1, int(f))
            p, p2 = at(k, u, i, lift), at(k, u, i + 1, lift)
            out.append(tuple(p[c] + (p2[c] - p[c]) * (f - i) for c in range(3)))
        return out
    for k in range(folds):
        for e in (0, 1):
            for thin in (False,) if (k + e) % 3 == 1 else ():
                lo, hi = 1 + r.uniform(0, 0.4 if thin else 0.12) * lip, lip - r.uniform(0.2, 0.35 * lip if thin else 1)
                u = r.uniform(0.2, 0.75) if thin else (0.93 if e == 0 else 0.07)
                way = road(k, u, lo, hi) if e == 0 else road(k, u, last - lo, last - hi)
                lines += thread(way, r.uniform(0.0025, 0.0045) if thin else r.uniform(0.006, 0.011))
                if not thin:
                    seg2 += [(*way[0], *way[4], 0.022, 0.018), (*way[4], *way[8], 0.022, 0.018)]
            a, b, c = (at(k, 0.5, j if e == 0 else last - j)[:3] for j in (0, lip // 2, lip))
            seg += [(*a, *b, 2 / folds * 1.3, 0.05), (*b, *c, 2 / folds * 1.3, 0.05)]
        if jets[k] > 0.25 and k % 4 == 1:
            lines += thread(road(k, 0.5, lip + 1, mid, n=6), r.uniform(0.004, 0.007))
    for mark in (lip, last - lip, mid):                                                          # рваная светлая кромка по губам и по верхушкам струй
        edge = [(r.uniform(0.1, 0.45) if r.random() < 0.72 else r.uniform(0.6, 1.0)) * (0.5 if mark != mid else 0.8) for _ in cols]
        for c in range(len(cols) - 1):
            if mark == mid and jets[cols[c][0]] < 0.25:
                continue
            for sign in (-1, 1):
                def spot(c, f):
                    j = max(0.0, min(last, mark + sign * f))
                    i = min(last - 1, int(j))
                    p, p2 = at(*cols[c], i, 0.008), at(*cols[c], i + 1, 0.008)
                    return tuple(p[q] + (p2[q] - p[q]) * (j - i) for q in range(3))
                A, B, C2, D2 = spot(c, 0), spot(c + 1, 0), spot(c + 1, edge[c + 1]), spot(c, edge[c])
                for t in ((A, B, C2), (A, C2, D2)):
                    torn += [t, (t[0], t[2], t[1])]
    add("clash", tris, "Wind", seg)
    add("clashedge", lines, simple=seg2)
    lines = []
    for k in range(folds):
        for e in (0, 1):
            for _ in range(5):
                lo = 1 + r.uniform(0, 0.6) * lip
                hi = min(mid - 1, lo + r.uniform(0.25, 0.7) * lip)
                u = r.uniform(0.12, 0.88)
                lines += thread(road(k, u, lo, hi, 0.004, 5) if e == 0 else road(k, u, last - lo, last - hi, 0.004, 5), r.uniform(0.004, 0.012))
    add("clashvein", lines, simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])
    add("clashfoam", torn, simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])


clash(11, [(0.6, 0.0), (0.33, 0.06), (0.19, 0.2), (0.17, 0.38), (0.25, 0.56), (0.45, 0.7), (0.7, 0.68), (0.58, 0.82), (0.36, 0.84), (0.14, 0.74), (0.0, 0.76)], 6, 0.17, 0.5, (0.0, 0.16, 0.36, 0.6, 0.8, 0.94))
flush("FxGushMesh", "стена воды от столкновения двух волн Hodrek: рвётся вверх и в обе стороны", paints=WIND)
around("surf", 27, [(0.5, 0.0), (0.6, 0.06), (0.65, 0.19), (0.77, 0.24), (0.87, 0.15), (0.85, 0.28), (0.7, 0.33), (0.5, 0.2), (0.3, 0.0)], 4, 0.045, 0.1, 0.07, 0.05, (0.0, 0.55, 0.92), ((4, 0.6),), 0.12, 1)
# осколок воды: шесть граней, острый с двух концов, тяжёлый конец внизу
ring = [(0.17 * sin(k / 6 * TAU), -0.12 + 0.05 * (k % 2), 0.17 * cos(k / 6 * TAU)) for k in range(6)]
drop = []
for k in range(6):
    A, B = ring[k], ring[(k + 1) % 6]
    drop += [(A, B, (0, 0.5, 0)), (B, A, (0, -0.4, 0))]
drop = drop if facing(drop[0])[2] * drop[0][0][2] + facing(drop[0])[0] * drop[0][0][0] > 0 else [(a, c, b) for a, b, c in drop]
add("drip", drop, simple=[(0, -0.35, 0, 0, 0.45, 0, 0.26, 0.26)])
flush("FxSurfMesh", "кольцо волны от подножия всплеска Hodrek и осколок воды", paints=WIND)


# ============================================================= ТРЕЩИНА HODREK: воздух и камень ломаются одинаково во всех его скиллах
# Лежит в плоскости XZ, толщина по Y. Рваная, с острыми изломами: на изломе ветка идёт прямо, а сама трещина сворачивает, как у стекла. Кончается иглой.
# rib1..5: луч от нуля до -Z, длина 1. slit1..4: щель между блоками от -Z 0.5 до +Z 0.5, острая с двух концов.
# ribrim, slitrim: тёмный контур, вывернут наизнанку. На нём белое читается и ночью, и на песке.
# pane1..6: осколок стекла около 1 в поперечнике, paneline: светлая кромка вокруг него
def crackstrip(pts, fat=0.0):
    """точки (x, z, ширина влево, вправо) по ходу. Сечение ромбом: сбоку трещина не пропадает"""
    rows = []
    for i, (x, z, a, b) in enumerate(pts):
        p, q = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dz = q[0] - p[0], q[1] - p[1]
        n = math.hypot(dx, dz) or 1
        dx, dz = dx / n, dz / n
        f = fat
        if a + b < 0.004 and i in (0, len(pts) - 1):                    # остриё: контур тоже сходится в точку
            f, e = 0.0004, fat * (2.2 if i else -2.2)
            x, z = x + dx * e, z + dz * e
        th = (a + b) * 0.32 + f
        rows.append([(x + dz * (a + f), 0, z - dx * (a + f)), (x, th, z), (x - dz * (b + f), 0, z + dx * (b + f)), (x, -th, z)])
    return skin(rows)


def crackline(r, n, wide, both=False, twigs=4, reach=0.4):
    """вернуть [главная линия, ветки...]. Длинный почти прямой кусок, потом короткий резкий скачок вбок: так колется стекло. Плавные изгибы похожи на ветку дерева. both: острая с двух концов"""
    zs, xs, x = [0.0], [0.0], 0.0
    side = r.choice((-1, 1))
    for i in range(n):
        zs.append(zs[-1] + r.uniform(1.0, 2.2))                         # длинный кусок уводит в одну сторону
        x += side * r.uniform(0.01, 0.035)
        xs.append(x)
        if i < n - 1:
            zs.append(zs[-1] + r.uniform(0.12, 0.4))                    # скачок обратно
            x -= side * r.uniform(0.035, 0.085)
            xs.append(x)
            side = -side if r.random() < 0.45 else side
    zs = [z / zs[-1] for z in zs]
    xs = [v - xs[-1] * q for v, q in zip(xs, zs)]
    m, main = len(zs) - 1, []
    for i, (q, x) in enumerate(zip(zs, xs)):
        body = (1 - abs(2 * q - 1) ** 1.7) if both else (1 - q) ** 1.05
        w = wide * max(0.0, body)
        a, b = w * r.uniform(0.75, 1.15), w * r.uniform(0.75, 1.15)
        if (both and i == 0) or i == m:
            a = b = 0.001
        main.append((x, -q, a, b))
    out = [main]
    spots = [i for i in range(1, m - 1, 2)]
    r.shuffle(spots)
    for k, i in enumerate(sorted(spots[:twigs])):
        # ветка: прямая игла, продолжает длинный кусок туда, куда трещина шла до скачка
        x1, z1, a, b = main[i]
        x2 = main[i + 1][0]
        d = (1 if x1 > x2 else -1) * r.uniform(0.32, 0.75)
        long, w = reach * r.uniform(0.35, 1.0) * (1 - 0.55 * zs[i]), (a + b) * 0.3
        jog = r.uniform(0.4, 0.6)
        mx, mz = x1 + sin(d) * long * jog, z1 - cos(d) * long * jog
        e = d * r.uniform(0.35, 0.7)
        ex, ez = mx + sin(e) * long * (1 - jog), mz - cos(e) * long * (1 - jog)
        out.append([(x1 - sin(d) * w, z1 + cos(d) * w, w, w), (mx, mz, w * 0.5, w * 0.5), (ex, ez, 0.001, 0.001)])
        if r.random() < 0.6:                                            # волосок от излома ветки
            h = d * r.uniform(1.5, 2.1)
            out.append([(mx, mz, w * 0.34, w * 0.34), (mx + sin(h) * long * 0.4, mz - cos(h) * long * 0.4, 0.001, 0.001)])
        # короткий шип на другой стороне скачка: откололся уголок
        x3, z3, a3, b3 = main[i + 1]
        g = -(1 if d > 0 else -1) * r.uniform(0.9, 1.7)
        c = (a3 + b3) * r.uniform(0.9, 1.9)
        out.append([(x3, z3, (a3 + b3) * 0.4, (a3 + b3) * 0.4), (x3 + sin(g) * c, z3 - cos(g) * c, 0.001, 0.001)])
    return out


def crackform(name, lines, fat, shift=0.0):
    lines = [[(x, z + shift, a, b) for x, z, a, b in pts] for pts in lines]
    add(name, [t for pts in lines for t in crackstrip(pts)],
        # без сеток: пять длинных кусков и две ветки
        simple=[(a[0], 0, a[1], b[0], 0, b[1], (a[2] + a[3] + b[2] + b[3]) / 2 + 0.004, 0.01) for a, b in zip(lines[0][::2], lines[0][2::2] + lines[0][-1:]) if a != b]
        + [(p[0][0], 0, p[0][1], p[-1][0], 0, p[-1][1], p[0][2] + 0.003, 0.008) for p in [p for p in lines[1:] if len(p) > 2][:2]])
    rim = [(a, c, b) for pts in lines for a, b, c in crackstrip(pts, fat)]
    add(name[:-1] + "rim" + name[-1], rim, simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])


for j in range(5):
    r = random.Random(300 + j * 7)
    crackform(f"rib{j + 1}", crackline(r, 5 + j % 2, 0.03, twigs=3 + j % 3), 0.007)
for j in range(4):
    r = random.Random(420 + j * 5)
    crackform(f"slit{j + 1}", crackline(r, 4, 0.032, both=True, twigs=2, reach=0.3), 0.009, 0.5)


def panes():
    for j in range(6):
        r = random.Random(510 + j)
        n = (3, 4, 4, 5, 3, 5)[j]
        long = (1.0, 0.8, 1.15, 0.9, 0.75, 1.05)[j]
        ang = sorted((i + r.uniform(-0.3, 0.3)) / n * TAU for i in range(n))
        poly = [(cos(a) * 0.5 * r.uniform(0.6, 1.0) / long ** 0.5, sin(a) * 0.5 * long * r.uniform(0.8, 1.15)) for a in ang]
        inn = [(x * 0.88, z * 0.88) for x, z in poly]
        add(f"pane{j + 1}", skin([[(x, -0.012, z) for x, z in poly], [(x, 0.012, z) for x, z in poly]]), simple=[(0, 0, -0.4 * long, 0, 0, 0.4 * long, 0.5, 0.03)])
        edge = []
        for i in range(n):
            k = (i + 1) % n
            a, b, c, d = poly[i], poly[k], inn[k], inn[i]
            edge += skin([[(p[0], y, p[1]) for p in (a, b, c, d)] for y in (-0.02, 0.02)])
        add(f"paneline{j + 1}", edge, simple=[(*(poly[i][0], 0, poly[i][1]), *(poly[(i + 1) % n][0], 0, poly[(i + 1) % n][1]), 0.05, 0.03) for i in range(n)])


panes()
# ------------------------------------------------------------- дуга за бисенто Hodrek: у клинка широкая, к хвосту сходит на нет. Центр круга в нуле
def sweep(name, spread, fat, n=34, thick=0.02):
    """хвост на угле -spread, голова (у клинка) на нуле, смотрит в -Z"""
    def spot(a, r, y):
        return (sin(a) * r, y, -cos(a) * r)
    def body(u):
        return u ** 1.25 * min(1.0, (1 - u) / 0.07) ** 0.5
    rows, seg = [], []
    for i in range(n + 1):
        u = i / n
        a, w = (u - 1) * spread, fat * body(u)
        h = thick * body(u) ** 0.5
        rows.append([spot(a, 1, 0)] * 4 if w < 0.002 else [spot(a, 1, 0), spot(a, 1 - w * 0.3, h), spot(a, 1 - w, 0), spot(a, 1 - w * 0.3, -h)])
    for i in range(6):
        u0, u1 = i / 6, (i + 1) / 6
        w = max(0.015, fat * body((u0 + u1) / 2))
        seg.append((*spot((u0 - 1) * spread, 1 - w / 2, 0), *spot((u1 - 1) * spread, 1 - w / 2, 0), w, thick * 1.4))
    add(name, skin(rows, caps=False), simple=seg)


sweep("sweep1", 2.1, 0.34)
sweep("sweep2", 1.9, 0.1, thick=0.03)
flush("FxRiftMesh", "трещины Hodrek в воздухе и в камне, осколки битого воздуха")


# webA, webB: стекло от удара кулаком, радиус 1, плоскость XZ, середина продавлена в -Y. webA1..3: трещины кольцами от середины, ими сеть вылетает наружу.
# webA2t, webA3t: те же, но истончились. webrimA1, 2: тёмная кромка. glassA1..3: куски стекла между трещинами трёх видов (светлые, яркие, тёмные): без них трещины похожи на паутину
def shatter(tag, seed):
    r = random.Random(seed)
    n, RAD = 12, (0.0, 0.11, 0.25, 0.44, 0.68)
    M = len(RAD) - 1
    ring = (0, 0, 1, 2)                                                 # какому кольцу сети достаётся ступень луча
    deep = lambda x, z: -0.2 * max(0.0, 1 - math.hypot(x, z)) ** 2
    base = [(i + r.uniform(-0.26, 0.26)) / n * TAU for i in range(n)]
    reach = [r.uniform(0.92, 1.0) if i % 3 == 0 else r.uniform(0.66, 0.84) for i in range(n)]
    P = [[(0, 0)] + [(sin(base[i] + o) * q * k, cos(base[i] + o) * q * k) for q, o, k in ((q, r.uniform(-0.1, 0.1), r.uniform(0.82, 1.16)) for q in RAD[1:])] for i in range(n)]
    wide = [r.uniform(1.0, 1.35) if i % 3 == 0 else r.uniform(0.45, 0.85) for i in range(n)]     # лучи разной толщины: главные и волосяные
    cross = set()                                                       # какие линии перемычки
    lines = [[], [], []]                                                # (точки, ширина в начале, в конце, на луче ли)
    for i in range(n):
        for j in range(M):
            a, b = P[i][j], P[i][j + 1]
            q = r.uniform(0.35, 0.65)
            off = r.uniform(0.008, 0.024) * r.choice((-1, 1))
            dx, dz = b[0] - a[0], b[1] - a[1]
            m = math.hypot(dx, dz)
            mid = (a[0] + dx * q - dz / m * off, a[1] + dz * q + dx / m * off)
            w0, w1 = ((0.021, 0.019, 0.016, 0.012, 0.0075)[j + o] * wide[i] for o in (0, 1))
            lines[ring[j]].append([(*a, w0), (*mid, (w0 + w1) * r.uniform(0.32, 0.62)), (*b, w1)])
            if j and r.random() < 0.8:                                 # игла от узла: продолжает излом мимо луча
                e = math.atan2(b[0], b[1]) + r.choice((-1, 1)) * r.uniform(0.35, 0.8)
                long = r.uniform(0.07, 0.16)
                lines[ring[j]].append([(*mid, w1 * 0.7), (mid[0] + sin(e) * long, mid[1] + cos(e) * long, 0.0006)])
        # дальше колец луч уходит иглой с одним скачком
        a = P[i][M]
        ang, far = math.atan2(*a), reach[i]
        x = r.uniform(0.5, 0.7)
        rr = math.hypot(*a)
        k1 = ang + r.uniform(-0.09, 0.09)
        k2 = k1 + r.choice((-1, 1)) * r.uniform(0.03, 0.06)
        q1, q2 = rr + (far - rr) * x, rr + (far - rr) * (x + 0.07)
        e = wide[i]
        lines[2].append([(*a, 0.0075 * e), (sin(k1) * q1, cos(k1) * q1, 0.005 * e), (sin(k2) * q2, cos(k2) * q2, 0.004 * e), (sin(k2) * far, cos(k2) * far, 0.0006)])
        if i % 2:
            e = k1 + r.choice((-1, 1)) * r.uniform(0.4, 0.7)
            lines[2].append([(sin(k1) * q1, cos(k1) * q1, 0.004), (sin(k1) * q1 + sin(e) * 0.13, cos(k1) * q1 + cos(e) * 0.13, 0.0006)])
        for j in range(1, M + 1):                                       # перемычка: где-то толстая, где-то обрывается
            b, c = P[i][j], P[(i + 1) % n][j]
            u = r.random()
            if u < (0.3, 0.1, 0.18, 0.4)[j - 1]:
                continue
            cut = r.uniform(0.45, 0.75) if u < (0.4, 0.28, 0.4, 0.65)[j - 1] else 1
            c = (b[0] + (c[0] - b[0]) * cut, b[1] + (c[1] - b[1]) * cut)
            w = (0.009, 0.0085, 0.007, 0.0055)[j - 1] * r.uniform(0.6, 1.4)
            cross.add((ring[j - 1], len(lines[ring[j - 1]])))
            lines[ring[j - 1]].append([(*b, w), ((b[0] + c[0]) / 2 * 0.97, (b[1] + c[1]) / 2 * 0.97, w * 0.55), (*c, w * 0.9 if cut == 1 else 0.0006)])
    bend = lambda tris: [tuple((x, y + deep(x, z), z) for x, y, z in t) for t in tris]
    for j in range(3):
        for suf, k in (("", 1.0), ("t", 0.42)):
            if suf and not j:
                continue                                                # середина не истончается, а лопается первой
            pts = [[(x, z, w * k * r.uniform(0.85, 1.15), w * k * r.uniform(0.85, 1.15)) for x, z, w in l] for l in lines[j]]
            add(f"web{tag}{j + 1}{suf}", bend([t for l in pts for t in crackstrip(l)]),
                # без сеток: изломы лучей и каждая четвёртая перемычка. Все перемычки прямыми брусками выглядят как паутина
                simple=[(a[0], deep(a[0], a[1]), a[1], b[0], deep(b[0], b[1]), b[1], (a[2] + b[2]) * k + 0.004, 0.01)
                        for q, l in enumerate(lines[j]) if len(l) > 2 and ((j, q) not in cross or q % 4 == 0)
                        for a, b in (zip(l, l[1:]) if j < 2 and (j, q) not in cross else [(l[0], l[-1])])])
        if j == 2:
            continue                                                    # у тонких внешних линий кромка не видна
        rim = [(a, c, b) for l in lines[j] for a, b, c in crackstrip([(x, z, w, w) for x, z, w in l], 0.0042)]
        add(f"webrim{tag}{j + 1}", bend(rim), simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])
    bag = [[], [], []]
    for i in range(n):
        m = (i + 1) % n
        for j in range(M + 1):
            if j == 0:
                polys = [[P[i][0], P[i][1], P[m][1]]]
            elif j < M:
                quad = [P[i][j], P[i][j + 1], P[m][j + 1], P[m][j]]
                polys = [quad] if r.random() < 0.45 else [quad[:3], [quad[0], quad[2], quad[3]]]
            else:
                q = r.uniform(0.2, 0.55)
                polys = [[P[i][M], tuple(v * (1 + q * (reach[i] / math.hypot(*P[i][M]) - 1)) for v in P[i][M]), P[m][M]]]
            for poly in polys:
                u = r.random()
                if u > (1.0, 1.0, 0.95, 0.85, 0.6)[j]:
                    continue
                kind = 0 if u < 0.42 else 1 if u < 0.6 else 2
                cx, cz = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
                tilt = [r.uniform(-0.12, 0.12), r.uniform(-0.12, 0.12)]  # каждый кусок повёрнут чуть по-своему
                pts = [(cx + (x - cx) * 0.97, deep(x, z) + (x - cx) * tilt[0] + (z - cz) * tilt[1], cz + (z - cz) * 0.97) for x, z in poly]
                bag[kind] += skin([[(x, y - 0.004, z) for x, y, z in pts], [(x, y + 0.004, z) for x, y, z in pts]])
    for k in range(3):
        add(f"glass{tag}{k + 1}", bag[k], simple=[(0, 0, 0, 0, 0, 0.001, 0.001, 0.001)])


# два рисунка в разных файлах: вместе Studio их не откроет
shatter("A", 77)
flush("FxWebAMesh", "воздух, разбитый кулаком Hodrek: сеть трещин и куски стекла между ними")
shatter("B", 91)
flush("FxWebBMesh", "воздух, разбитый кулаком Hodrek: второй рисунок")


# ============================================================= MORROW, THE CRIMSON KING: чёрные молнии с горящим краем, режущая волна сабли, его галеон
# thorn1..3: осколок чёрной молнии вдоль +Y от 0 до 1, плоский, лицом к -Z и +Z. thornrim: тот же осколок шире и тоньше, из-под чёрного виден горящий край
def thorn(k, seed, kinks, spurs):
    rnd = random.Random(seed)
    path = [(0.0, 0.0)]
    for i in range(kinks):
        u = (i + 1) / (kinks + 1)
        x = (0.075 if i % 2 else -0.075) * rnd.uniform(0.7, 1.35)
        path += [(x, u - 0.045), (x - (0.15 if i % 2 else -0.15) * rnd.uniform(0.5, 0.9), u + 0.03)]
    path.append((0.0, 1.0))
    fat = lambda u: 0.088 * sin(PI * min(1, max(0, u)) ** 0.72) ** 0.8 * (1 - 0.35 * u)
    def body(line, grow, z, wide):
        n = len(line)
        rows = []
        for i, (x, y) in enumerate(line):
            p, q = line[max(0, i - 1)], line[min(n - 1, i + 1)]
            dx, dy = q[0] - p[0], q[1] - p[1]
            l = math.hypot(dx, dy)
            nx, ny = dy / l, -dx / l
            tip = i in (0, n - 1)
            w = 0.002 if tip else wide(i / (n - 1), y) + grow
            y += (-1 if i == 0 else 1) * grow * 1.5 if tip else 0
            d = 0.002 if tip else z
            rows.append([(x - nx * w, y - ny * w, -d), (x + nx * w, y + ny * w, -d), (x + nx * w, y + ny * w, d), (x - nx * w, y - ny * w, d)])
        return skin(rows)
    lines = [(path, lambda u, y: fat(y))]
    for at_, side, up in spurs:         # отростки из изломов
        x, y = path[at_]
        lines.append(([(x, y - 0.02), (x + side * 0.09, y + up * 0.4), (x + side * 0.07, y + up * 0.55), (x + side * 0.2, y + up)], lambda u, y: 0.026 * (1 - u * 0.7)))
    core, rim = [], []
    for line, wide in lines:
        core += body(line, 0, 0.05, wide)
        rim += body(line, 0.026, 0.022, wide)
    seg = lambda w: [(p[0], p[1], 0, q[0], q[1], 0, w * (1.2 if 0.15 < p[1] < 0.6 else 0.7), 0.05) for p, q in zip(path[::2], path[2::2] + [path[-1]]) if q[1] - p[1] > 0.02]
    add(f"thorn{k}", core, simple=seg(0.13))
    add(f"thornrim{k}", rim, simple=[(*q[:7], 0.03) for q in seg(0.2)])


thorn(1, 3, 3, [(2, 1, 0.2), (5, -1, 0.16)])
thorn(2, 8, 4, [(3, 1, 0.18), (4, -1, 0.2)])
thorn(3, 21, 2, [(1, -1, 0.24), (4, 1, 0.2)])


# slash1: режущая волна сабли, дуга летит в -Z (как crescent), задний край рваный. slashrim1: её горящий край с зубцами, как у лезвия
arc = lambda a, r, y: (sin(a) * r, y, 0.45 - cos(a) * r)     # как at у crescent


def slashform():
    n, spread = 34, 1.62
    rnd = random.Random(9)
    rag = [rnd.uniform(0.0, 0.16) if i % 2 else rnd.uniform(0.3, 0.75) for i in range(n + 1)]
    def body(out_, in_, z):
        rows = []
        for i in range(n + 1):
            u = i / n
            a = (u - 0.5) * 2 * spread
            b = max(0.0, 1 - abs(2 * u - 1) ** 2.4) ** 0.8
            w = 0.36 * b * (1 - 0.55 * rag[i])
            ro, ri = 1 + out_(i) * min(1, b * 3), 1 - w - in_ * min(1, b * 3)
            if i in (0, n):
                rows.append([arc(a, 1, 0)] * 4)
            else:
                rows.append([arc(a, ro, 0), arc(a, (ro + ri) / 2, z * b ** 0.5), arc(a, ri, 0), arc(a, (ro + ri) / 2, -z * b ** 0.5)])
        return skin(rows, caps=False)
    seg = lambda w, h, o: [(*arc((i / 7 - 0.5) * 2 * spread * 0.98, 1 - w * 0.5 + o, 0), *arc(((i + 1) / 7 - 0.5) * 2 * spread * 0.98, 1 - w * 0.5 + o, 0), w * (0.55 if i in (0, 6) else 1), h) for i in range(7)]
    add("slash1", body(lambda i: 0.0, 0.0, 0.06), simple=seg(0.26, 0.09, 0))
    add("slashrim1", body(lambda i: 0.085 if i % 2 else 0.025, 0.035, 0.03), simple=seg(0.36, 0.05, 0.05))


slashform()


# galleon1: корпус и мачты, galtrim1: золото (планширь, окна кормы, рамы портов, фонарь), galsail1: паруса. Нос к -Z, длина корпуса 1, вода на y = 0
HULL = [(0.5, 0.115, 0.27, 0.0), (0.42, 0.13, 0.25, -0.05), (0.3, 0.14, 0.185, -0.075), (0.1, 0.15, 0.15, -0.085), (-0.12, 0.146, 0.15, -0.085), (-0.3, 0.115, 0.175, -0.07), (-0.42, 0.06, 0.215, -0.03), (-0.52, 0.008, 0.265, 0.1)]
MASTS = ((0.24, 0.72), (-0.02, 0.86), (-0.27, 0.66))


def beam(a, b, r0, r1, sh=0.85, k=6):
    out = loft(lambda u: tuple(p + (q - p) * u for p, q in zip(a, b)), lambda u: r0 + (r1 - r0) * u, out=lambda u: (1, 0, 0) if abs(a[0] - b[0]) < 0.05 else (0, 0, 1), flat=1.0, n=1, k=k)
    return [tuple((*p[:3], sh) for p in t) for t in out]


def galleon():
    rows = []
    for z, w, deck, keel in HULL:
        mid = deck * 0.45
        ring_ = [(0, keel), (w * 0.62, keel * 0.55), (w * 1.04, mid), (w, deck), (w * 0.86, deck), (w * 0.8, deck - 0.03), (-w * 0.8, deck - 0.03), (-w * 0.86, deck), (-w, deck), (-w * 1.04, mid), (-w * 0.62, keel * 0.55)]
        rows.append([(x, y, z, min(1, max(0.1, 0.25 + (y - keel) * 2.6))) for x, y in ring_])
    tris = skin(rows)
    for z, h in MASTS:
        tris += beam((0, 0.1, z), (0.012, h, z + 0.03), 0.013, 0.006)
        for y, w in ((h * 0.55, 0.2), (h * 0.86, 0.13)):
            tris += beam((-w, y + 0.01, z), (w, y - 0.012, z), 0.007, 0.005)
    tris += beam((0, 0.24, -0.46), (0, 0.4, -0.76), 0.013, 0.004)
    add("galleon1", tris, "Fog", [(0, 0.08, 0.5, 0, 0.08, -0.4, 0.28, 0.2), (0, 0.22, -0.4, 0, 0.36, -0.74, 0.03, 0.03), (0, 0.1, 0.24, 0, 0.72, 0.24, 0.03, 0.03), (0, 0.1, -0.02, 0, 0.86, -0.02, 0.03, 0.03), (0, 0.1, -0.27, 0, 0.66, -0.27, 0.03, 0.03)])
    gold = []
    for s in (-1, 1):
        for (z0, w0, d0, _), (z1, w1, d1, _) in zip(HULL, HULL[1:]):
            gold += beam((s * w0 * 0.97, d0 + 0.008, z0), (s * w1 * 0.97, d1 + 0.008, z1), 0.012, 0.012, 0.95, 4)
        for i in range(5):              # рамы пушечных портов
            z = 0.32 - i * 0.14
            w = 0.146 if i > 0 else 0.142
            gold += tris_of([[(s * (w + 0.004) + x * 0.012, 0.075 + y * 0.022, z + q * 0.024, 0.8) for x, y, q in f] for f in box3(-1, 1, -1, 1, -1, 1)])
    for x in (-0.07, 0, 0.07):          # окна кормы и фонарь
        gold += tris_of([[(x + a * 0.024, 0.18 + y * 0.03, 0.503 + q * 0.01, 1) for a, y, q in f] for f in box3(-1, 1, -1, 1, -1, 1)])
    gold += tris_of([[(a * 0.03, 0.3 + y * 0.08, 0.5 + q * 0.03, 1) for a, y, q in f] for f in box3(-1, 1, 0, 1, -1, 1)])
    add("galtrim1", gold, "Fog", [(s * 0.14, 0.19, 0.5, s * 0.14, 0.19, -0.3, 0.02, 0.03) for s in (-1, 1)] + [(0, 0.3, 0.5, 0, 0.4, 0.5, 0.06, 0.06)])


def galsail():
    rnd = random.Random(12)
    tris, seg = [], []
    for z, h in MASTS:
        for top, low, w0, w1 in ((h * 0.55, h * 0.24, 0.185, 0.21), (h * 0.86, h * 0.6, 0.115, 0.16)):
            n, m = 8, 4
            grid = []
            for i in range(m + 1):
                v = i / m
                row = []
                for j in range(n + 1):
                    u = j / n
                    y = top + (low - top) * v - (rnd.uniform(0, 0.03) if i == m else 0) + 0.03 * sin(u * PI) * v
                    x = (2 * u - 1) * (w0 + (w1 - w0) * v)
                    row.append((x, y, z - 0.02 - 0.085 * sin(u * PI) * sin(min(1, v * 1.15) * PI * 0.62), 1 - 0.65 * v * (0.6 + 0.4 * (j % 2))))
                grid.append(row)
            for i in range(m):
                for j in range(n):
                    a, b, c, d = grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]
                    back = lambda p: (p[0], p[1], p[2] + 0.005, p[3])
                    tris += [(a, b, c), (a, c, d), (back(a), back(c), back(b)), (back(a), back(d), back(c))]
            mid = (w0 + w1) / 2
            for s in (-0.5, 0.5):
                seg.append((mid * s, top, z - 0.05, mid * s, low, z - 0.06, mid * 0.9, 0.01))
    add("galsail1", tris, "Fog", seg)


# kingblade1: клинок до неба для Edge of the World: сабля вдоль +Y от 0 до 1, лезвием к -X, толстая, чтобы читалась и с ребра. kingrim1: горящая кромка
# с редкими языками, шире и тоньше клинка: её видно с любой стороны
def kingblade():
    n = 26
    rnd = random.Random(5)
    tongue = [rnd.uniform(0.012, 0.03) if i % 3 == 1 else 0.004 for i in range(n + 1)]
    bend = lambda u: -0.05 * sin(u * PI * 0.55) + 0.075 * u ** 3
    wide = lambda u: (0.036 + 0.016 * sin(u * PI)) * min(1, (1 - u) * 5.5) ** 0.7
    def body(front, back, thick):
        rows = []
        for i in range(n + 1):
            u = i / n
            y = u * (1 if front is None else 1.012)
            w = max(0.0012, wide(u))
            f, b = w + (front(i) if front else 0), w * 0.8 + back
            t = max(0.0012, thick * min(1, (1 - u) * 4))
            c = bend(u)
            rows.append([(c - f, y, 0), (c + b * 0.35, y, -t), (c + b, y, 0), (c + b * 0.35, y, t)])
        return skin(rows)
    seg = lambda w, d, o: [(bend(i / 6) + o, i / 6, 0, bend((i + 1) / 6) + o, (i + 1) / 6, 0, w * (0.5 if i == 5 else 1), d) for i in range(6)]
    add("kingblade1", body(None, 0, 0.026), simple=seg(0.085, 0.05, 0))
    add("kingrim1", body(lambda i: tongue[i] + 0.008, 0.007, 0.012), simple=seg(0.03, 0.03, -0.045))


kingblade()
galleon()
galsail()
flush("FxKingMesh", "чёрная молния, режущая волна, клинок до неба и галеон Morrow, the Crimson King")


# ============================================================= ТРИ ВОЛИ: ветвистые молнии, дуги давления, разрывы воздуха
# volt1..4: молния вдоль +Y от 0 до 1, у корня толстая, к концу сходит в иглу, с ветками. Плоская, лицом к -Z и +Z. voltrim: тот же рисунок шире и тоньше, горящий край
def ribbon2(line, wide, grow, z):
    """плавная полоса по ломаной (x, y): углы срезаны под скос, поэтому на изломах нет щелей. wide(u): половина ширины"""
    n, rows = len(line), []
    long = [0.0]
    for p, q in zip(line, line[1:]):
        long.append(long[-1] + math.dist(p, q))
    for i, (x, y) in enumerate(line):
        a, b = line[max(0, i - 1)], line[min(n - 1, i + 1)]
        d0 = (x - a[0], y - a[1]) if i else (b[0] - x, b[1] - y)
        d1 = (b[0] - x, b[1] - y) if i < n - 1 else d0
        l0, l1 = math.hypot(*d0) or 1, math.hypot(*d1) or 1
        tx, ty = d0[0] / l0 + d1[0] / l1, d0[1] / l0 + d1[1] / l1
        l = math.hypot(tx, ty) or 1
        nx, ny = ty / l, -tx / l
        miter = min(1.7, 1 / max(0.3, abs(nx * d1[1] / l1 - ny * d1[0] / l1)))
        u = long[i] / long[-1]
        end = i == n - 1
        w = (wide(u) + grow) * miter if not end else 0.0015
        d = max(0.0015, z * (1 - 0.75 * u)) if not end else 0.0015
        if end and grow:
            x, y = x + tx / l * grow * 1.8, y + ty / l * grow * 1.8
        rows.append([(x - nx * w, y - ny * w, 0), (x, y, -d), (x + nx * w, y + ny * w, 0), (x, y, d)])
    return skin(rows)


def voltpath(rnd, a, b, jumps, wild):
    """длинный почти прямой кусок и короткий резкий скачок вбок: так молния не похожа на ветку"""
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy)
    nx, ny = -dy / l, dx / l
    out, side, off = [a], rnd.choice((-1, 1)), 0.0
    for i in range(jumps):
        u = (i + 1 + rnd.uniform(-0.22, 0.22)) / (jumps + 1)
        lean = off + side * wild * rnd.uniform(0.35, 0.8)
        fall = side * -wild * rnd.uniform(0.5, 1.15)
        env = 1 - 0.35 * u
        for v, o in ((u - 0.022, lean * env), (u + 0.03, fall * env)):
            out.append((a[0] + dx * v + nx * o * l, a[1] + dy * v + ny * o * l))
        off, side = fall, -side
    out.append(b)
    return out


def volt(k, seed, jumps, twigs):
    rnd = random.Random(seed)
    path = voltpath(rnd, (0, 0), (0, 1), jumps, 0.042)
    fat = lambda u: 0.0165 * (1 - u) ** 0.8 + 0.0022
    lines = [(path, fat)]
    for i, reach in twigs:
        x, y = path[i]
        side = 1 if 2 * x > path[i - 1][0] + path[i + 1][0] else -1      # из внешнего угла, чтобы не пересечь ствол
        tip = (x + side * reach * rnd.uniform(0.6, 0.85), min(1.02, y + reach * rnd.uniform(0.75, 1.0)))
        w0 = fat(y) * 0.62
        twig = voltpath(rnd, (x, y), tip, 2, 0.085)
        lines.append((twig, lambda u, w0=w0: w0 * (1 - u) ** 0.9 + 0.002))
        if reach > 0.22:
            p = twig[2]
            lines.append((voltpath(rnd, p, (p[0] + side * 0.02, p[1] + reach * 0.55), 1, 0.12), lambda u, w0=w0: w0 * 0.55 * (1 - u) + 0.0015))
    core, rim, seg = [], [], []
    for line, wide in lines:
        core += ribbon2(line, wide, 0, 0.016)
        rim += ribbon2(line, wide, 0.0075, 0.007)
        seg += [(p[0], p[1], 0, q[0], q[1], 0, 2 * wide((p[1] + q[1]) / 2 if line is path else 0.4), 0.05) for p, q in zip(line, line[1:])]
    add(f"volt{k}", core, simple=seg)
    add(f"voltrim{k}", rim, simple=[(*s[:6], s[6] + 0.02, 0.02) for s in seg])


volt(1, 4, 6, [(3, 0.34), (6, 0.27), (9, 0.18)])
volt(2, 11, 7, [(2, 0.3), (5, 0.36), (10, 0.18)])
volt(3, 27, 5, [(3, 0.38), (6, 0.25)])
volt(4, 40, 6, [(1, 0.4), (6, 0.3), (9, 0.15)])


# awe1, awe2: дуга давления в плоскости XY, радиус 1, оба конца сходят в иглу. awe1 на 150 градусов, awe2 на 70
def awe(k, spread, fat, z):
    n, rows = 40, []
    for i in range(n + 1):
        u = i / n
        a = (u - 0.5) * spread
        w = max(0.0008, fat * sin(PI * u) ** 1.3)
        d = max(0.0008, z * sin(PI * u))
        rows.append([(sin(a) * (1 + w), cos(a) * (1 + w), 0), (sin(a), cos(a), -d), (sin(a) * (1 - w), cos(a) * (1 - w), 0), (sin(a), cos(a), d)])
    at = lambda i: ((i / 8 - 0.5) * spread)
    add(f"awe{k}", skin(rows), simple=[(sin(at(i)), cos(at(i)), 0, sin(at(i + 1)), cos(at(i + 1)), 0, 2 * fat * sin(PI * (i + 0.5) / 8), z) for i in range(8)])


awe(1, math.radians(150), 0.032, 0.02)
awe(2, math.radians(70), 0.045, 0.025)


# riptear1, 2: разрыв воздуха. Рваная линза в плоскости XY вдоль Y от -0.5 до 0.5, оба конца сходят в иглу. riprim: горящая кайма по обоим краям.
# Игра растягивает её по X из нитки: воздух раскрылся и снова сомкнулся
def riptear(k, seed, n):
    rnd = random.Random(seed)
    sides = []
    for sg in (-1, 1):
        line, out = [(0.0, -0.5)], rnd.random() < 0.5
        for i in range(1, n):
            u = (i + rnd.uniform(-0.28, 0.28)) / n
            w = 0.15 * sin(PI * u) ** 0.75
            line.append((sg * w * (rnd.uniform(1.02, 1.2) if out else rnd.uniform(0.62, 0.78)), u - 0.5))     # зубец наружу, зубец внутрь
            out = not out
        line.append((0.0, 0.5))
        sides.append(line)
    at = lambda line, y: next(p[0] + (q[0] - p[0]) * (y - p[1]) / (q[1] - p[1]) for p, q in zip(line, line[1:]) if y <= q[1] + 1e-9)
    ys = sorted({round(p[1], 5) for line in sides for p in line})
    rows = []
    for y in ys:
        l, r = at(sides[0], y), at(sides[1], y)
        z = 0.012 * sin(PI * (y + 0.5)) + 0.0008
        m = (l + r) / 2
        rows.append([(l - 0.0008, y, 0), (m, y, -z), (r + 0.0008, y, 0), (m, y, z)])
    add(f"riptear{k}", skin(rows), simple=[(0, ys[i], 0, 0, ys[i + 2], 0, max(0.03, at(sides[1], ys[i + 1]) - at(sides[0], ys[i + 1])), 0.02) for i in range(0, len(ys) - 2, 2)])
    rim, seg = [], []
    for line in sides:
        rim += ribbon2(line, lambda u: 0.004 + 0.011 * sin(PI * u) ** 0.6, 0, 0.018)
        seg += [(*p, 0, *q, 0, 0.022, 0.03) for p, q in zip(line, line[1:])]
    add(f"riprim{k}", rim, simple=seg)


riptear(1, 5, 9)
riptear(2, 16, 11)
flush("FxWillMesh", "ветвистые молнии, дуги давления и разрывы воздуха трёх воль")


# ============================================================= TAZO: четыре скилла трёх мечей (Gale, Wyrm, Ninefold)
# ------------------------------------------------------------- МАЗОК КИСТЬЮ: разрез длиной 1 вдоль -Z, половина высоты 1. Острое начало, хвост рвётся на волоски
def brush(name, seed, hairs, bend=0.16, fat=1.0, core=False):
    rnd = random.Random(seed)
    tris, seg = [], []
    arc = lambda u: bend * 4 * u * (1 - u)
    def strand(z0, z1, y, h, lift, n):
        rows = []
        for i in range(n + 1):
            q = i / n
            u = z0 + (z1 - z0) * q
            w = h * (sin(PI * min(1, 0.5 * q / 0.42)) if q < 0.42 else (1 - ((q - 0.42) / 0.58) ** 1.7)) + 0.002
            mid = arc(u) + y * min(1, q * 2.4) + 0.05 * y * sin(q * 7 + seed)
            rows.append([(0, mid - w, -u), (0.5 * w + 0.01, mid, -u), (0, mid + w, -u), (-0.5 * w - 0.01, mid, -u)])
        return skin(rows)
    tris += strand(0, 0.86 if not core else 1, 0, 0.42 * fat, 0, 20)
    for i in range(hairs):
        side = (i % 2) * 2 - 1
        y = side * rnd.uniform(0.22, 0.62) * fat
        z0, z1 = rnd.uniform(0.02, 0.4), rnd.uniform(0.72, 1.0)
        tris += strand(z0, z1, y, rnd.uniform(0.05, 0.17) * fat, 0, 10)
    for i in range(5):
        u, v = i / 5, (i + 1) / 5
        seg.append((0, arc(u), -u, 0, arc(v), -v, 0.4, 0.9 * fat * sin(PI * (i + 0.6) / 5.4)))
    add(name, tris, simple=seg)


brush("brush1", 5, 11)
brush("brush2", 12, 9, -0.13)
brush("brushcore1", 7, 3, 0.16, 0.5, True)
brush("brushcore2", 8, 3, -0.13, 0.5, True)


# ------------------------------------------------------------- ВИТОК ВИХРЯ: мазок по кругу, лежит в XZ, радиус 1, к хвосту отстаёт по Y и тает волосками
def gyre(name, seed, turns, hairs, w, pitch):
    rnd = random.Random(seed)
    tris, seg = [], []
    def strand(a0, a1, dr, h, y, n):
        rows = []
        for i in range(n + 1):
            q = i / n
            a = a0 + (a1 - a0) * q
            r = 1 + dr - 0.1 * q
            t = h * min(1, (1 - q) / 0.1) ** 0.7 * (0.06 + 0.94 * q ** 1.2) + 0.0015
            z = y - pitch * (1 - q)
            rows.append([(sin(a) * (r - t), z, -cos(a) * (r - t)), (sin(a) * r, z + t * 0.45, -cos(a) * r), (sin(a) * (r + t * 0.6), z, -cos(a) * (r + t * 0.6)), (sin(a) * r, z - t * 0.45, -cos(a) * r)])
        return skin(rows)
    far = turns * TAU
    tris += strand(-far, 0, 0, w, 0, 34)
    for i in range(hairs):
        a1 = -rnd.uniform(0.05, 0.5) * far
        a0 = max(-far * 1.12, a1 - rnd.uniform(0.35, 0.8) * far)
        tris += strand(a0, a1, rnd.uniform(-1, 0.7) * w * 1.7, w * rnd.uniform(0.12, 0.34), rnd.uniform(-0.05, 0.07), 16)
    for i in range(8):
        a, b = -far * i / 8, -far * (i + 1) / 8
        seg.append((sin(a), -pitch * i / 8, -cos(a), sin(b), -pitch * (i + 1) / 8, -cos(b), w * 1.4 * (1 - i / 9), 0.05))
    add(name, tris, simple=seg)


gyre("gyre1", 21, 0.8, 7, 0.1, 0.16)
gyre("gyre2", 22, 0.62, 5, 0.06, 0.24)


# ------------------------------------------------------------- ДУША: язык тёмного пламени снизу вверх (высота 1, ширина около 0.5), кончик закручен
def soul(name, seed, hook):
    rnd = random.Random(seed)
    tris, seg = [], []
    def tongue(x0, y0, h, w, k):
        rows = []
        for i in range(13):
            q = i / 12
            x = x0 * (1 - 0.5 * q) + k * (0.1 * sin(q * 5.2 + seed) + 0.24 * q ** 3)
            y = y0 + h * q
            t = w * (sin(PI * min(1, 0.22 + q * 0.78)) ** 0.9) * (1 - 0.35 * q) + 0.002
            rows.append([(x - t, y, 0), (x, y, t * 0.5), (x + t, y, 0), (x, y, -t * 0.5)])
        return skin(rows)
    tris += tongue(0, 0, 1, 0.17, hook)
    for i in range(3):
        side = (i % 2) * 2 - 1
        tris += tongue(side * rnd.uniform(0.1, 0.17), rnd.uniform(0, 0.12), rnd.uniform(0.4, 0.72), rnd.uniform(0.06, 0.1), side * 0.8)
    add(name, tris, simple=[(0, 0, 0, hook * 0.1, 0.5, 0, 0.3, 0.1), (hook * 0.1, 0.5, 0, hook * 0.2, 0.95, 0, 0.16, 0.06)])


soul("soul1", 3, 1)
soul("soul2", 11, -1)


# ------------------------------------------------------------- ЯРОСТЬ: чёрная ломаная молния вдоль +Y, длина 1, и красная кайма шире неё
def fury(k, seed):
    rnd = random.Random(seed)
    line = voltpath(rnd, (0, 0), (0, 1), 7, 0.13)
    twigs = []
    for i in range(3):
        p = line[rnd.randrange(1, len(line) - 2)]
        side = rnd.choice((-1, 1))
        twigs.append(voltpath(rnd, p, (p[0] + side * rnd.uniform(0.14, 0.26), min(1, p[1] + rnd.uniform(0.1, 0.26))), 3, 0.05))
    for name, grow in (("fury", 0.0), ("furyrim", 0.013)):
        tris = ribbon2(line, lambda u: 0.022 * (1 - 0.75 * u) + 0.004, grow, 0.02 if grow else 0.03)
        for t in twigs:
            tris += ribbon2(t, lambda u: 0.011 * (1 - 0.8 * u) + 0.002, grow * 0.8, 0.012 if grow else 0.02)
        seg = [(*a, 0, *b, 0, 0.03 + grow * 2, 0.03) for a, b in zip(line[::2], line[2::2])]
        add(f"{name}{k}", tris, simple=seg)


fury(1, 4)
fury(2, 9)
fury(3, 15)
flush("FxFangMesh", "Tazo: мазки кистью, витки вихря, бур, языки душ, чёрные молнии")

# ------------------------------------------------------------- СМЕРЧ WYRMSPIRE: стена из множества острых складок, скручена туго. gale: видна изнутри, storm: снаружи
STORM = {"One": PAINTS["One"], "Wind": ("FFFFFF", "6F9483")}
for j in range(2):
    # складок мало и они глубокие: издалека это мазки ветра, а не проволока
    funnel(j + 1, (5, 6)[j], (-1.5, -1.7)[j], 910 + j * 7, "spirein", cut=2.2)
    funnel(j + 1, (5, 6)[j], (-1.6, -1.8)[j], 940 + j * 7, "spireout", True, 1, 2.6, 2.4)
flush("FxSpireMesh", "стены смерча Wyrmspire с драконом внутри и светлые края складок", paints=STORM)

# ============================================================= РАЗРУШЕНИЯ (Havoc): земля раскалывается и встаёт дыбом
# Плиты дыбом Havoc берёт готовые: spall из FxSharkMesh
# ------------------------------------------------------------- РАЗЛОМ: звено рваной щели на земле вдоль -Z, от 0 до -1, полуширина около 0.5. Звенья ставят внахлёст
def chasm(k, seed):
    r = random.Random(seed)
    n, mid = 5, []
    for i in range(n + 1):                                                   # ломаная: крупные углы то влево, то вправо, концы на оси, чтобы звенья сошлись
        off = 0 if i in (0, n) else ((-1) ** i) * r.uniform(0.16, 0.42)
        mid.append((off, -i / n + (0 if i in (0, n) else r.uniform(-0.05, 0.05)), 0.24 if i in (0, n) else r.uniform(0.2, 0.44)))
    tris = []
    for (x0, z0, w0), (x1, z1, w1) in zip(mid, mid[1:]):
        a, b, c, d = (x0 - w0, 0, z0), (x0 + w0, 0, z0), (x1 + w1, 0, z1), (x1 - w1, 0, z1)
        tris += [(a, b, c), (a, c, d)]
    for i in (2, 3):                                                         # две ветки из углов, длинные и пологие
        x, z, w = mid[i]
        side = -1 if x < 0 else 1
        tip = (x + side * r.uniform(1.1, 1.7), 0, z - r.uniform(0.25, 0.45))
        tris += [((x + side * w * 0.6, 0, z + 0.07), tip, (x + side * w * 0.6, 0, z - 0.09))]
    add(f"chasm{k}", flat(tris), simple=[(0, 0, 0.02, 0, 0, -1.02, 0.8, 0.02)])


chasm(1, 6)
chasm(2, 15)


flush("FxHavocMesh", "звенья разлома", paints={"One": PAINTS["One"]})

# ============================================================= ПАДАЮЩАЯ ЗВЕЗДА (Comet Fang у Tazo): клинки с дом, вспышка-звезда, оболочка кометы
# ------------------------------------------------------------- НЕБЕСНЫЙ КЛИНОК: катана вдоль -Z от 0 (навершие) до -1 (остриё), лезвием к -Y, изогнута. Толще настоящей: её смотрят издалека
# skyblade: тело клинка, skyedge: горящая кромка с волной закалки и блик по спинке, skyhilt: рукоять с ромбами и гарда
def skyblade():
    n, start = 22, 0.23
    bend = lambda u: 0.05 * sin(PI * u) - 0.03 * u
    rows, edge, spine = [], [], []
    for i in range(n + 1):
        u = i / n
        z = -(start + (1 - start) * u)
        tip = max(0.0, (u - 0.86) / 0.14)
        w = 0.043 * (1 - 0.18 * u)
        c = bend(u)
        up, low = c + w, c - w + 2 * w * tip ** 1.5 * 0.98    # остриё: кромка поднимается к спинке
        th = 0.014 * (1 - 0.35 * u) * (1 - 0.8 * tip)
        ridge = low + (up - low) * 0.62
        rows.append([(-th, ridge, z), (0, low, z), (th, ridge, z), (th * 0.7, up, z), (-th * 0.7, up, z)])
        wave = low + (up - low) * (0.3 + 0.1 * sin(u * 34) + 0.05 * sin(u * 71))
        t2 = th * 0.78 + 0.0022
        edge.append([(-t2, wave, z), (0, low - 0.009, z), (t2, wave, z)])
        spine.append([(-th * 0.7 - 0.002, up - 0.006, z), (th * 0.7 + 0.002, up - 0.006, z), (0, up + 0.006, z)])
    seg = lambda w, dy: [(0, bend(i / 4) + dy, -(start + (1 - start) * i / 4), 0, bend((i + 1) / 4) + dy, -(start + (1 - start) * (i + 1) / 4), 0.024, w) for i in range(4)]
    add("skyblade1", skin(rows), simple=seg(0.075, 0))
    add("skyedge1", skin(edge) + skin(spine), simple=seg(0.022, -0.045))
    tris, m = [], 10
    grip = [[(cos(TAU * j / 6) * 0.015, sin(TAU * j / 6) * 0.022, -z) for j in range(6)] for z in (0, 0.012, 0.2, 0.225)]
    tris += skin(grip)
    for i in range(m):                                                       # обмотка ромбами
        z = -(0.018 + 0.18 * (i + 0.5) / m)
        tris += skin([[(cos(TAU * j / 6) * 0.0185 * f, sin(TAU * j / 6) * 0.026 * f, z + dz) for j in range(6)] for dz, f in ((0.006, 0.8), (0, 1), (-0.006, 0.8))])
    k = 16                                                                  # гарда волной
    ring = lambda z, f: [(cos(TAU * j / k) * f * (0.05 + 0.006 * cos(TAU * j / k * 4)), sin(TAU * j / k) * f * (0.066 + 0.008 * cos(TAU * j / k * 4)), z) for j in range(k)]
    tris += skin([ring(-0.212, 0.9), ring(-0.219, 1.0), ring(-0.229, 1.0), ring(-0.236, 0.85)])
    add("skyhilt1", tris, simple=[(0, 0, 0, 0, 0, -0.23, 0.035, 0.05), (0, 0, -0.21, 0, 0, -0.24, 0.1, 0.13)])


skyblade()


# ------------------------------------------------------------- ВСПЫШКА-ЗВЕЗДА: плоская, лицом к +-Z, радиус 1. Четыре длинных луча, между ними короткие вразнобой
def nova(name, seed, n, fat, low):
    rnd = random.Random(seed)
    pts, seg = [], []
    for i in range(n):
        a = TAU * i / n + PI / 2
        long = 1.0 if i % (n // 4) == 0 else 0.62 if i % (n // 8) == 0 else rnd.uniform(low, 0.46)
        r0 = 0.16 + rnd.uniform(-0.02, 0.02)
        h = PI / n
        pts.append((cos(a) * long, sin(a) * long, 0))
        pts.append((cos(a + h) * r0, sin(a + h) * r0, 0))
        if i % 2 == 0:
            seg.append((0, 0, 0, cos(a) * long * 0.9, sin(a) * long * 0.9, 0, 0.09, 0.04))
    tris = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        tris += [((0, 0, fat), a, b), ((0, 0, -fat), b, a)]
    add(name, tris, simple=seg)


nova("nova1", 3, 24, 0.07, 0.2)
nova("nova2", 8, 16, 0.09, 0.26)


# ------------------------------------------------------------- КОМЕТА: летит в -Z, нос у -0.3, хвост до +1.2, радиус около 0.5. comet: рваные языки, закручены вокруг тела. cometcore: горячая капля внутри
def comet(name, k, seed, twist):
    rnd = random.Random(seed)
    tris, seg = [], []
    prof = lambda z: 0.5 * max(0.02, min(1, (z + 0.3) / 0.34)) ** 0.55 * (1 - 0.5 * max(0, z - 0.1) / 1.1)
    for i in range(k):
        a0, tail = TAU * (i + rnd.uniform(-0.22, 0.22)) / k, rnd.uniform(0.62, 1.2)
        wide = rnd.uniform(0.055, 0.1) * (1.25 if i % 3 == 0 else 0.8)
        out = rnd.uniform(0.7, 1.16)
        rows, n = [], 15
        for j in range(n + 1):
            q = j / n
            z = -0.3 + (tail + 0.3) * q
            a = a0 + twist * q ** 1.2 + 0.1 * sin(q * 9 + i)
            r = prof(z) * out
            w = wide * (sin(PI * min(1, 0.5 * q / 0.3)) if q < 0.3 else (1 - (q - 0.3) / 0.7) ** 0.85) + 0.002
            c, s = cos(a), sin(a)
            t = 0.028 * min(1, w / 0.08)
            x, y = -s * w, c * w
            rows.append([(c * r - x, s * r - y, z), (c * (r + t), s * (r + t), z), (c * r + x, s * r + y, z), (c * (r - t), s * (r - t), z)])
        tris += skin(rows)
        if i % 2 == 0:
            for q0, q1 in ((0.12, 0.5), (0.5, 0.95)):
                p = []
                for q in (q0, q1):
                    z = -0.3 + (tail + 0.3) * q
                    a = a0 + twist * q ** 1.2
                    p += [cos(a) * prof(z), sin(a) * prof(z), z]
                seg.append((*p, wide * 1.4 * (1.2 - q0), 0.06))
    add(name, tris, simple=seg)


comet("comet1", 20, 4, 1.3)
comet("comet2", 14, 12, 1.9)
rows = []
for j in range(17):
    q = j / 16
    z = -0.26 + 1.16 * q
    r = 0.36 * min(1, (q + 0.004) / 0.24) ** 0.5 * max(0, 1 - max(0, q - 0.18) / 0.82) ** 1.15 + 0.002
    rows.append([(cos(TAU * i / 14 + q) * r * (1 + 0.12 * sin(3 * TAU * i / 14 + q * 4)), sin(TAU * i / 14 + q) * r * (1 + 0.12 * sin(3 * TAU * i / 14 + q * 4)), z) for i in range(14)])
add("cometcore1", skin(rows), simple=[(0, 0, -0.26, 0, 0, 0.3, 0.6, 0.6), (0, 0, 0.3, 0, 0, 0.85, 0.3, 0.3)])
flush("FxCometMesh", "Comet Fang у Tazo: небесные клинки, вспышка-звезда, оболочка кометы")
# ------------------------------------------------------------- КЛИНКИ TOLM. Ось Z, от рукояти в нуле до острия в -1, ширина по Y, толщина по X
# sabercore1: белая жила и гарда, ею раскаляется клинок duskblade1. tollcut1: линза разреза от нуля до -Z
def leaf(rows, k=1.0, t=1.0):
    return skin([[(w * t, 0, -z), (0, h * k, -z), (-w * t, 0, -z), (0, -h * k, -z)] for z, h, w in rows])


SABER = [(0.17, 0.05, 0.02), (0.2, 0.2, 0.034), (0.4, 0.15, 0.036), (0.6, 0.19, 0.036), (0.76, 0.25, 0.032), (0.88, 0.16, 0.022), (1.0, 0.002, 0.002)]
wings = []
for sg in (-1, 1):
    wings += skin([[(w, y * sg, z + h), (0, y * sg, z + 2 * h), (-w, y * sg, z + h), (0, y * sg, z)] for y, z, h, w in ((0.0, -0.2, 0.03, 0.04), (0.2, -0.17, 0.028, 0.034), (0.38, -0.1, 0.018, 0.022), (0.5, 0.0, 0.002, 0.002))])
hilt = leaf([(-0.02, 0.03, 0.026), (0.02, 0.045, 0.036), (0.06, 0.03, 0.026), (0.18, 0.03, 0.028)])
add("sabercore1", leaf([(z, h * 0.34, w * 1.25) for z, h, w in SABER[1:]]) + wings + hilt,
    simple=[(0, 0, 0, 0, 0, -0.95, 0.045, 0.06), (0, 0, -0.17, 0, 0.46, -0.03, 0.04, 0.05), (0, 0, -0.17, 0, -0.46, -0.03, 0.04, 0.05)])
rows = []
for i in range(15):
    u = i / 14
    h, w = 0.5 * sin(PI * min(1, u * 0.985 + 0.008)) ** 0.62, 0.02 * sin(PI * min(1, u * 0.985 + 0.008)) + 0.001
    rows.append([(w, 0, -u), (0, h, -u), (-w, 0, -u), (0, -h, -u)])
add("tollcut1", skin(rows), simple=[(0, 0, -i / 4, 0, 0, -(i + 1) / 4, 0.02, 0.9 * sin(PI * (i + 0.5) / 4)) for i in range(4)])


flush("FxTollMesh", "белая жила клинка и линза разреза Tolm")


# --- МОЛНИИ И БИТАЯ ЗЕМЛЯ TOLM (по роликам владельца): земля лопается по горящей сети
# duskvolt1..4: ветвистая молния вдоль +Y от 0 до 1, веток больше, чем у воль, и они тоньше. duskvoltrim: горящий край
def duskvolt(k, seed, jumps):
    rnd = random.Random(seed)
    path = voltpath(rnd, (0, 0), (0, 1), jumps, 0.05)
    fat = lambda u: 0.0085 * (1 - 0.55 * u) + 0.001
    lines = [(path, fat)]
    for i in range(1, len(path) - 1, 2):
        x, y = path[i]
        side, reach = 1 if 2 * x > path[i - 1][0] + path[i + 1][0] else -1, rnd.uniform(0.1, 0.27)
        tip = (x + side * reach * rnd.uniform(0.5, 0.95), min(1.05, y + reach * rnd.uniform(0.5, 1.0)))
        twig = voltpath(rnd, (x, y), tip, 2, 0.1)
        lines.append((twig, lambda u: 0.0042 * (1 - u) + 0.0008))
        p = twig[3]
        lines.append((voltpath(rnd, p, (p[0] + side * reach * 0.1, p[1] + reach * 0.55), 1, 0.12), lambda u: 0.0026 * (1 - u) + 0.0007))
    core, rim = [], []
    for line, wide in lines:
        core += ribbon2(line, wide, 0, 0.008)
        rim += ribbon2(line, wide, 0.0055, 0.0035)
    main = [path[0], path[len(path) // 3], path[2 * len(path) // 3], path[-1]]
    seg = [(*a, 0, *b, 0, 0.015, 0.015) for a, b in zip(main, main[1:])]
    add(f"duskvolt{k}", core, simple=seg)
    add(f"duskvoltrim{k}", rim, simple=[(*main[0], 0, *main[-1], 0, 0.01, 0.01)])


for i, (sd, j) in enumerate(((6, 6), (13, 7), (31, 5), (44, 6))):
    duskvolt(i + 1, sd, j)

# duskweb и dusktile: земля радиуса 1 разбита на 19 плит. Сеть горит по их границам, потом плиты расходятся ровно по ней
rnd = random.Random(12)
SEEDS = [(0.03, -0.02)]
for n, r, w in ((6, 0.4, 0.05), (12, 0.8, 0.055)):
    for i in range(n):
        a, q = (i + rnd.uniform(-0.22, 0.22)) / n * TAU + r, r + rnd.uniform(-w, w)
        SEEDS.append((cos(a) * q, sin(a) * q))
EDGE = [(cos(i / 24 * TAU) * q, sin(i / 24 * TAU) * q) for i in range(24) for q in [1.0 if i % 2 else 0.93]]


def cut2(poly, p, n):
    """оставить часть многоугольника, где (x - p) * n <= 0"""
    out, side = [], [(x - p[0]) * n[0] + (z - p[1]) * n[1] for x, z in poly]
    for i, a in enumerate(poly):
        j = (i + 1) % len(poly)
        if side[i] <= 0:
            out.append(a)
        if side[i] * side[j] < 0:
            t = side[i] / (side[i] - side[j])
            out.append((a[0] + (poly[j][0] - a[0]) * t, a[1] + (poly[j][1] - a[1]) * t))
    return out


CELLS = []
for i, a in enumerate(SEEDS):
    poly = EDGE
    for j, b in enumerate(SEEDS):
        if i != j:
            poly = cut2(poly, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), (b[0] - a[0], b[1] - a[1]))
    clean = []
    for p in poly:                                      # слипшиеся углы убираем
        if not clean or math.dist(p, clean[-1]) > 0.02:
            clean.append(p)
    CELLS.append(clean)


def bar(a, b, w0, w1, h):
    """полоса на полу от a до b (x, z): сечение ромбом"""
    l = math.dist(a, b) or 1
    nx, nz = -(b[1] - a[1]) / l, (b[0] - a[0]) / l
    return skin([[(p[0] - nx * w, 0, p[1] - nz * w), (p[0], h, p[1]), (p[0] + nx * w, 0, p[1] + nz * w), (p[0], -h, p[1])] for p, w in ((a, w0), (b, w1))])


webs, segs, seen = {1: [], 2: [], 3: []}, {1: [], 2: [], 3: []}, set()
for poly in CELLS:
    for a, b in zip(poly, poly[1:] + poly[:1]):
        key = tuple(sorted(((round(a[0], 1), round(a[1], 1)), (round(b[0], 1), round(b[1], 1)))))
        ra, rb = math.hypot(*a), math.hypot(*b)
        if key in seen or min(ra, rb) > 0.9 or math.dist(a, b) < 0.03:
            continue
        seen.add(key)
        ring, w = 1 if (ra + rb) / 2 < 0.42 else 2, lambda r: 0.02 * (1 - 0.62 * min(1, r))
        webs[ring] += bar(a, b, w(ra), w(rb), 0.012)
        if len(segs[ring]) < 7:
            segs[ring].append((a[0], 0, a[1], b[0], 0, b[1], 0.03, 0.02))
for i in range(15):                                     # наружу уходят рваные волоски
    a, r = (i + rnd.uniform(-0.3, 0.3)) / 15 * TAU, 0.9
    p, w = (cos(a) * r, sin(a) * r), 0.0085
    long = rnd.uniform(0.16, 0.5)
    for j in range(3):
        a += rnd.uniform(-0.1, 0.1)
        r += long / 3
        q = (cos(a) * r, sin(a) * r)
        webs[3] += bar(p, q, w, w * 0.6 if j < 2 else 0.001, 0.008)
        p, w = q, w * 0.6
    if i % 3 == 0:
        segs[3].append((cos(a) * 0.9, 0, sin(a) * 0.9, *(p[0], 0, p[1]), 0.012, 0.012))
for i in webs:
    add(f"duskweb{i}", webs[i], simple=segs[i])
for i, poly in enumerate(CELLS):
    cx, cz = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
    thick = rnd.uniform(0.11, 0.17)
    ring = lambda k, y: [(cx + (x - cx) * k, y, cz + (z - cz) * k) for x, z in poly]
    span = [max(p[j] for p in poly) - min(p[j] for p in poly) for j in (0, 1)]
    add(f"dusktile{i + 1}", skin([ring(0.93, 0.0), ring(0.98, -0.018), ring(0.94, -thick * 0.7), ring(0.6, -thick)]),
        simple=[(cx, -thick / 2, cz - span[1] * 0.42, cx, -thick / 2, cz + span[1] * 0.42, span[0] * 0.84, thick)])


flush("FxRiftDuskMesh", "молнии, сеть трещин и битая земля Tolm")


# duskburst1: искра-ёж, тонкие иглы разной длины во все стороны
def ways(n, seed):
    r = random.Random(seed)
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        a, q = i * 2.39996 + r.uniform(-0.35, 0.35), math.sqrt(1 - y * y)
        yield unit3((cos(a) * q, y, sin(a) * q)), r


def cross3(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def thorn(d, l, w, bend, back=0.0):
    e = unit3(cross3(d, (0.31, 0.9, 0.2)))
    f = cross3(d, e)
    rows = []
    for u in (0.0, 0.3, 0.65, 1.0):
        k = w * (1 - u) ** 0.8 + (0.0008 if u == 1 else 0)
        o = [d[j] * (l + back * 2) * u - d[j] * back + e[j] * bend * u * u * l for j in range(3)]
        rows.append([tuple(o[j] + (e[j] * cos(a) + f[j] * sin(a)) * (k + back * (1 - u * 0.7)) for j in range(3)) for a in (0, TAU / 3, 2 * TAU / 3)])
    return skin(rows)


tris, seg = [], []
for i, (d, r) in enumerate(ways(26, 5)):
    l = 1.0 if i % 5 == 0 else r.uniform(0.3, 0.72)
    tris += thorn(d, l, 0.026 if i % 5 == 0 else 0.018, 0)
    if i % 7 == 0:
        seg.append((0, 0, 0, *(c * l for c in d), 0.03, 0.03))
add("duskburst1", tris, simple=seg)
# duskarc1: след клинка из волокон, дуга радиуса 1 в плоскости XY на 170 градусов: передний конец (+X) острый, хвост разлохмачен. duskarcrim1: редкие волокна по краям
for name, n, sd, spread, fat in (("duskarc1", 15, 2, 0.2, 0.0125), ("duskarcrim1", 9, 7, 0.34, 0.009)):
    r, tris, seg = random.Random(sd), [], []
    for i in range(n):
        f = (i + 0.5) / n
        a0, a1 = -math.radians(85 - 60 * r.random() * (0.3 + abs(f - 0.6))), math.radians(85 - 16 * abs(f - 0.7) - 6 * r.random())
        rows = []
        for j in range(23):
            u = j / 22
            a = a0 + (a1 - a0) * u
            q = 1 - spread * (1 - f) * sin(PI * (a + PI / 2) / PI) ** 0.9 * (0.45 + 0.55 * u)
            w = fat * sin(PI * min(1, u * 0.98 + 0.01)) ** 0.7 * (0.7 + 0.6 * f) + 0.0006
            rows.append([(sin(a) * (q - w), cos(a) * (q - w), 0), (sin(a) * q, cos(a) * q, -w * 0.8), (sin(a) * (q + w), cos(a) * (q + w), 0), (sin(a) * q, cos(a) * q, w * 0.8)])
        tris += skin(rows)
        if i == 2:
            seg += [(sin(b) * (1 - spread * (1 - f) * 0.6), cos(b) * (1 - spread * (1 - f) * 0.6), 0, sin(c) * (1 - spread * (1 - f) * 0.6), cos(c) * (1 - spread * (1 - f) * 0.6), 0, 0.05, 0.03) for b, c in ((-1.2, -0.4), (-0.4, 0.4), (0.4, 1.2))]
    add(name, tris, simple=seg)
# duskrays1: клинья от краёв к середине для кадра тушью (Cine.frames). Плоскость XY, снаружи радиус 1
r, tris, seg = random.Random(17), [], []
for i in range(58):
    a, w, q = (i + r.uniform(-0.4, 0.4)) / 58 * TAU, r.uniform(0.008, 0.042), r.uniform(0.16, 0.55)
    tris += skin([[(cos(a - k) * 1.0, sin(a - k) * 1.0, z) for k, z in ((w, 0), (0, -0.002), (-w, 0), (0, 0.002))], [(cos(a + k) * q, sin(a + k) * q, z) for k, z in ((-0.0008, 0), (0, -0.001), (0.0008, 0), (0, 0.001))]])
    if i % 5 == 0:
        seg.append((cos(a), sin(a), 0, cos(a) * q, sin(a) * q, 0, 0.02, 0.004))
add("duskrays1", tris, simple=seg)
flush("FxDuskMesh", "искра, след клинка и лучи для кадра тушью Tolm")


# ============================================================= ЗАКАТНОЕ ПЛАМЯ Tolm: круглые закрученные языки вместо шипов, и вал пыли вместо комков
def tongues(seed, m, low, wild=0.35, skew=0.62, soft=1.5):
    """высота края по кругу: m языков разной силы, каждый поднимается полого, а падает круто. low: сколько остаётся между ними"""
    rnd = random.Random(seed)
    cut = [0.0]
    for _ in range(m):
        cut.append(cut[-1] + rnd.uniform(1 - wild, 1 + wild))
    cut = [c / cut[-1] for c in cut]
    amp = [rnd.uniform(1 - wild * 1.5, 1.0) for _ in range(m)]
    amp[rnd.randrange(m)] = 1.0

    def h(u):
        u %= 1.0
        k = next(i for i in range(m) if u <= cut[i + 1] + 1e-9)
        x = (u - cut[k]) / (cut[k + 1] - cut[k])
        x = 0.5 * x / skew if x < skew else 0.5 + 0.5 * (x - skew) / (1 - skew)
        return low + (1 - low) * amp[k] * sin(PI * x) ** soft
    return h


# Tolm весь КРАСНЫЙ (слово владельца, 2026-12-31): край белый, дальше алый, к хвосту почти чёрный. Два отрезка краски
SCARLET = {"One": PAINTS["One"], "Hot": ("FFFFFF", "FF1C30"), "Cool": ("FF1C30", "26000A")}


def scarlet(name, tris, seg):
    """tris с жаром 1..0 в четвёртой координате -> два куска одной формы"""
    box = {"Hot": [], "Cool": []}
    for t in tris:
        hot = sum(p[3] for p in t) / 3 > 0.5
        box["Hot" if hot else "Cool"].append(tuple((*p[:3], min(1.0, max(0.0, p[3] * 2 - 1 if hot else p[3] * 2))) for p in t))
    add(name, box["Hot"], "Hot", simple=seg)
    add(name, box["Cool"], "Cool")


def tongue_ring(name, seed, m, low, prof, twist, n=108, back=0.05, paint="Dust", bars=12, wild=0.35, skew=0.62, soft=1.5, fold=0.0):
    """кольцо языков. prof(v, h) -> (радиус, высота) для доли высоты v, twist(v, h): на сколько радиан язык уводит вбок. back: толщина у земли
    fold: складки по кругу, доля радиуса"""
    h_ = tongues(seed, m, low, wild, skew, soft)
    steps = [0, 0.2, 0.42, 0.64, 0.84, 1.0]
    rows, shade = [], paint != "One"
    for i in range(n):
        u = i / n
        h = h_(u)
        crest = (h - low) / (1 - low)
        wave = cos(u * TAU * (m * 2 + 1) + seed)
        row = []
        for side in (1, -1):                              # снаружи вверх, внутри вниз
            for v in steps if side > 0 else steps[-2::-1]:
                r, y = prof(v, h)
                r = r * (1 + fold * wave * (0.4 + 0.6 * v)) + side * back * (1 - v) ** 0.8 * 0.5
                a = u * TAU + twist(v, h)
                sh = (0.2 + 0.8 * v ** 0.8 if side > 0 else 0.35 + 0.65 * v) + 0.14 * wave - 0.15 * (1 - crest)
                sh = min(1.0, max(0.0, sh))
                row.append((sin(a) * r, y, cos(a) * r, sh) if shade else (sin(a) * r, y, cos(a) * r))
        rows.append(row)
    seg = []
    for i in range(bars):
        u = (i + 0.5) / bars
        h = h_(u)
        (r0, y0), (r1, y1) = prof(0.05, h), prof(0.85, h)
        a0, a1 = u * TAU, u * TAU + twist(0.85, h)
        seg.append((sin(a0) * r0, y0, cos(a0) * r0, sin(a1) * r1, y1, cos(a1) * r1, 0.16, 0.08))
    add(name, skin(rows, close=True), paint, simple=seg)


# duskroll1-2: песок сдувает от удара одной волной: гладкий подол поднимается и тянется косыми языками, без круглых клубов
# (их владелец назвал «пупырышками»). Радиус 1, высота около 0.3
tongue_ring("duskroll1", 5, 12, 0.3, lambda v, h: (0.66 + 0.36 * v ** 0.75 * (0.5 + 0.5 * h), 0.30 * h * v ** 1.5), lambda v, h: 0.75 * v ** 1.2 * h, n=132, back=0.03, paint="Dust", bars=14, soft=0.9, skew=0.74, fold=0.012)
tongue_ring("duskroll2", 9, 8, 0.24, lambda v, h: (0.60 + 0.42 * v ** 0.7 * (0.45 + 0.55 * h), 0.24 * h * v ** 1.3), lambda v, h: 1.05 * v ** 1.2 * h, n=112, back=0.03, paint="Dust", bars=10, soft=0.9, skew=0.76, fold=0.014)
flush("FxDuskDustMesh", "волна песка Tolm: гладкий подол, который сдувает от удара", more="soft = true,", paints={"One": PAINTS["One"], "Dust": ("FFFFFF", "A07E62")})


# ============================================================= АЛЫЙ ЗАКАТ Tolm: лента с огненным краем и чёрным хвостом. Из неё всё: взмах, вихрь, купол, волна
def band(path, wide, thick, heat, tip=0.06, rag=0.0, seed=0):
    """лента. path: [(точка, куда ширина, куда толщина)], горящий край в сторону ширины. wide, thick, heat: доли по длине 0..1. Концы круглые
    rag: насколько изорван тёмный край"""
    rows, n = [], len(path) - 1
    for j, (p, w, d) in enumerate(path):
        v = j / n
        end = max(0.0, 1 - max(0.0, 1 - min(v, 1 - v) / tip) ** 2) ** 0.5 if tip else 1
        a, t, h = wide(v) * end + 5e-4, thick(v) * (0.3 + 0.7 * end) + 2e-4, heat(v)
        back = 1 + rag * (sin(11 * v + seed * 2.1) + 0.7 * sin(23 * v + seed * 3.7)) * (1 - 0.4 * v)
        q = lambda x, y, k: (*(p[i] + w[i] * a * x + d[i] * t * y for i in range(3)), min(1.0, max(0.0, h * k)))
        rows.append([q(1, 0, 1.0), q(0.70, 1, 0.50), q(-0.20, 0.9, 0.13), q(-back, 0, 0.0), q(-0.20, -0.9, 0.13), q(0.70, -1, 0.50)])
    return skin(rows)


def unit3(v):
    m = math.sqrt(sum(c * c for c in v)) or 1
    return tuple(c / m for c in v)


# duskslash1: большой взмах кистью, дуга радиуса 1 в плоскости XY: нос в +X острый, край белый, тело алое, к хвосту расходится на пряди.
# duskslash2: то же уже и длиннее, для быстрых ударов
def brushcut(name, seed, spread, fat, hairs, tail):
    rnd, out, seg = random.Random(seed), [], []
    arc = lambda a, r, z=0.0: (sin(a) * r, cos(a) * r, z)
    fan = lambda u: sin(PI * min(1, 0.04 + 0.95 * u)) ** 0.75 * (0.4 + 0.6 * u)      # насколько разошлись пряди: у носа сходятся в точку
    for i in range(hairs):
        f = i / (hairs - 1)                                # 0 наружный край, 1 внутренний
        a0 = -spread * (0.75 - (0.25 + 0.9 * f) * tail * rnd.random())
        a1 = spread * (1.0 - 0.30 * f * rnd.uniform(0.5, 1.2))
        w = fat * (0.12 if i else 0.10) * rnd.uniform(0.6, 1.25) * (1 - 0.45 * f)
        hot = 1.0 if i < 2 else 0.80 - 0.72 * f ** 0.8 + rnd.uniform(-0.1, 0.1)
        n = 15 if f < 0.5 else 11
        path = []
        for j in range(n + 1):
            u = j / n
            a = a0 + (a1 - a0) * u
            q = (a / spread + 0.75) / 1.75
            r = 1 - fat * f * fan(q) * (1 + 0.12 * sin(5 * u + i)) + 0.012 * sin(4 * u + i * 1.7) * (1 - u)
            path.append((arc(a, r, 0.012 * sin(i * 2.4)), (sin(a), cos(a), 0), (0, 0, 1)))
        out += band(path, lambda v, w=w: w * sin(PI * min(1, 0.02 + 0.97 * v)) ** 0.7 * (0.7 + 0.5 * v), lambda v, w=w: w * 0.5 * sin(PI * v) ** 0.5, lambda v, hot=hot: hot * (0.45 + 0.55 * v ** 0.6), tip=0)
    for b, c in ((-0.6, -0.2), (-0.2, 0.2), (0.2, 0.6), (0.6, 0.95)):
        seg.append((*arc(b * spread, 1 - fat * 0.5), *arc(c * spread, 1 - fat * 0.5), fat * (1.0 if abs(b + c) < 0.5 else 0.6), 0.04))
    scarlet(name, out, seg)


brushcut("duskslash1", 5, 1.45, 0.36, 24, 0.75)
brushcut("duskslash2", 9, 1.2, 0.2, 15, 0.8)


# duskshock1-2: ударная волна кистью, кольцо радиуса 1 плашмя: длинные мазки внахлёст закручены в одну сторону, наружу смотрит горящий край
def shockring(name, seed, m, wide, drift):
    rnd, out, seg = random.Random(seed), [], []
    for i in range(m):
        a0, span, r0 = (i + rnd.uniform(-0.35, 0.35)) / m * TAU, rnd.uniform(0.7, 1.5), 1 - drift * rnd.uniform(0.35, 1.0)
        r1, w, y0 = rnd.uniform(0.93, 1.0), wide * rnd.uniform(0.4, 1.0), 0.02 * rnd.random()
        path = []
        for j in range(12):
            v = j / 11
            a, r = a0 + span * v, r0 + (r1 - r0) * v ** 0.8
            path.append(((sin(a) * r, y0 + 0.05 * v * w / wide, cos(a) * r), (sin(a), 0, cos(a)), (0, 1, 0)))
        out += band(path, lambda v, w=w: w * sin(PI * min(1, 0.03 + 0.97 * v)) ** 0.7, lambda v, w=w: w * 0.22, lambda v: 0.3 + 0.7 * v ** 0.7, tip=0, rag=0.28, seed=i)
        if i % 2 == 0:
            seg.append((*path[2][0], *path[8][0], w * 1.4, w * 0.4))
            seg.append((*path[7][0], *path[11][0], w * 1.2, w * 0.4))
    scarlet(name, out, seg)


shockring("duskshock1", 3, 26, 0.042, 0.30)
shockring("duskshock2", 8, 15, 0.026, 0.46)
flush("FxDuskCutMesh", "взмахи кистью и ударные волны Tolm: край белый, тело алое, хвост чёрный", paints=SCARLET)


# duskblade1: клинок из света. Ось Z, от навершия в нуле до острия в -1, ширина по Y, толщина по X. Лезвие белое, скос алый, доля почти чёрная, по середине тлеет жила
def blade(name, seed):
    rnd = random.Random(seed)
    tris = []

    def tube(rows):
        for a, b in zip(rows, rows[1:]):
            m = len(a)
            for i in range(m):
                j = (i + 1) % m
                tris.extend([(a[i], b[i], b[j]), (a[i], b[j], a[j])])
    prof = [(0.2, 0.075), (0.225, 0.15), (0.28, 0.142), (0.36, 0.13), (0.44, 0.134), (0.52, 0.142), (0.6, 0.156), (0.68, 0.172), (0.75, 0.184), (0.81, 0.182), (0.87, 0.155), (0.92, 0.112), (0.965, 0.055), (1.0, 0.002)]
    rows = []
    for i, (z, h) in enumerate(prof):
        t = 0.03 * min(1, h / 0.1)
        n = rnd.uniform(-0.1, 0.1)
        half = [(0, h, 1.0), (t * 0.5, h * 0.76, 0.66 + n), (t, h * 0.44, 0.16 + n), (t * 0.72, h * 0.1, 0.1), (t * 0.72, 0, 0.62 + n), (t * 0.72, -h * 0.1, 0.1), (t, -h * 0.44, 0.16 - n), (t * 0.5, -h * 0.76, 0.66 - n), (0, -h, 1.0)]
        ring = [(x, y, -z, q) for x, y, q in half] + [(-x, y, -z, q) for x, y, q in half[-2:0:-1]]
        rows.append(ring)
    tube(rows)
    # гарда: два тонких серпа назад, к рукояти
    for sg in (-1, 1):
        rows = []
        for y, z, h, w, q in ((0.0, -0.225, 0.034, 0.042, 0.25), (0.12, -0.215, 0.034, 0.038, 0.4), (0.23, -0.18, 0.028, 0.03, 0.6), (0.32, -0.12, 0.018, 0.02, 0.85), (0.36, -0.05, 0.002, 0.002, 1.0)):
            rows.append([(w, y * sg, z + h, q * 0.6), (0, y * sg, z + 2 * h, q * 0.4), (-w, y * sg, z + h, q * 0.6), (0, y * sg, z, min(1, q + 0.4))])
        tube(rows)
    # рукоять с обмоткой и навершие
    rows = []
    for z, r, q in ((-0.03, 0.004, 0.9), (-0.012, 0.04, 0.8), (0.012, 0.042, 0.35), (0.03, 0.026, 0.1), (0.06, 0.03, 0.32), (0.075, 0.025, 0.05), (0.105, 0.03, 0.32), (0.12, 0.025, 0.05), (0.15, 0.03, 0.32), (0.165, 0.025, 0.05), (0.2, 0.034, 0.3)):
        rows.append([(cos(i * TAU / 8) * r, sin(i * TAU / 8) * r * 1.6, -z, q) for i in range(8)])
    tube(rows)
    scarlet(name, tris, [(0, 0, 0, 0, 0, -0.2, 0.045, 0.06), (0, 0, -0.2, 0, 0, -0.78, 0.03, 0.3), (0, 0, -0.78, 0, 0, -1, 0.02, 0.17), (0, 0, -0.2, 0, 0.32, -0.1, 0.04, 0.05), (0, 0, -0.2, 0, -0.32, -0.1, 0.04, 0.05)])


blade("duskblade1", 3)
flush("FxDuskCoilMesh", "клинок из света Tolm", paints=SCARLET)


# ============================================================= МОЩЬ Tolm (2026-12-31, владелец: «мало мощи»): сплошные широкие тела вместо пучков ниток
# duskmoon1: один цельный полумесяц в плоскости XY, радиус 1, нос в +X. Снаружи белое лезвие, внутри алое тело, изнанка рваная и почти чёрная.
def moon(name, seed, back, front, fat, tails):
    rnd, out, seg = random.Random(seed), [], []

    def arm(a0, a1, r0, w, hot, n, rag, z=0.0, drift=0.0):
        path = []
        for j in range(n + 1):
            v = j / n
            a, r = a0 + (a1 - a0) * v, r0 - drift * (1 - v) ** 1.6
            path.append(((sin(a) * r, cos(a) * r, z), (sin(a), cos(a), 0), (0, 0, 1)))
        wide = lambda v: w * sin(PI * min(1, 0.015 + 0.98 * v ** 1.25)) ** 0.85
        out.extend(band(path, wide, lambda v: 0.16 * wide(v) + 0.004, lambda v: hot * (0.5 + 0.5 * v ** 0.5), tip=0, rag=rag, seed=seed))
        return path
    main = arm(-back, front, 1 - fat * 0.5, fat * 0.5, 1.0, 34, 0.16)
    for i in range(tails):                                 # хвосты отстают внутрь и расходятся
        f = (i + 1) / tails
        arm(-back * (1.0 + 0.1 * rnd.random()), front * (0.62 - 0.55 * f * rnd.uniform(0.7, 1.1)), 1 - fat * (0.75 + 0.75 * f), fat * rnd.uniform(0.10, 0.2) * (1.2 - 0.5 * f), 0.62 - 0.4 * f, 14, 0.2, 0.02 * (-1) ** i, 0.10 * f)
    for j in (3, 10, 17, 24):
        seg.append((*main[j][0], *main[j + 7][0], fat * (1.0 if 9 < j < 20 else 0.62), 0.05))
    scarlet(name, out, seg)


moon("duskmoon1", 4, 1.45, 1.3, 0.42, 3)


# duskfang1: чистый разрез. Полумесяц радиуса 1 в плоскости XY, горбом в +Y, оба конца острые. Снаружи белое лезвие, внутрь темнеет. За ним две тонкие дуги
out, seg = [], []
for r0, w0, spread, hot in ((1.0, 0.17, 1.38, 1.0), (0.70, 0.022, 1.05, 0.75), (0.60, 0.013, 0.8, 0.5)):
    path, n = [], 32 if w0 > 0.1 else 16
    for j in range(n + 1):
        a = -spread + 2 * spread * j / n
        w = w0 * max(0.0, cos(a / spread * PI / 2)) ** 0.8
        path.append(((sin(a) * (r0 - w), cos(a) * (r0 - w), 0), (sin(a), cos(a), 0), (0, 0, 1)))
    wide = lambda v, w0=w0: w0 * max(0.0, sin(PI * v)) ** 0.8
    out += band(path, wide, lambda v, wide=wide: 0.12 * wide(v) + 0.002, lambda v, hot=hot: hot, tip=0)
    if w0 > 0.1:
        seg = [(*path[j][0], *path[j + 8][0], w, 0.05) for j, w in ((0, 0.16), (8, 0.32), (16, 0.32), (24, 0.16))]
scarlet("duskfang1", out, seg)
# duskwall1: свет из разреза в земле. Стена вдоль -Z от 0 до 1, высота 1 в середине, к концам сходит на нет, низ уходит под пол. Ширина по X
rows = []
for j in range(29):
    u = j / 28
    h = sin(PI * min(1, 0.012 + 0.976 * u)) ** 0.7
    h *= 1 + 0.05 * sin(u * 37) + 0.04 * sin(u * 61 + 1)
    half = [(0.5, -0.12, 1.0), (0.46, 0.10 * h, 1.0), (0.34, 0.34 * h, 0.72), (0.20, 0.66 * h, 0.40), (0.0, h, 0.10)]
    rows.append([(x * (0.25 + 0.75 * h), y, -u, q) for x, y, q in half] + [(-x * (0.25 + 0.75 * h), y, -u, q) for x, y, q in half[-2::-1]])
scarlet("duskwall1", skin(rows), [(0, 0.22, -i / 4, 0, 0.22, -(i + 1) / 4, 0.08, 0.75 * sin(PI * (i + 0.5) / 4)) for i in range(4)])


# duskring1: удар по земле: три цельных полумесяца плашмя друг за другом, край снаружи приподнят. Радиус 1
rnd, out, seg = random.Random(31), [], []
for i in range(3):
    a0, span, w = i / 3 * TAU + rnd.uniform(-0.2, 0.2), rnd.uniform(2.3, 2.9), 0.10 * rnd.uniform(0.85, 1.2)
    path = []
    for j in range(25):
        v = j / 24
        a, r = a0 + span * v, 0.80 + 0.12 * v
        lift = 0.42
        path.append(((sin(a) * r, 0.03 + 0.03 * v, cos(a) * r), unit3((sin(a), lift, cos(a))), unit3((-lift * sin(a), 1, -lift * cos(a)))))
    out += band(path, lambda v, w=w: w * sin(PI * min(1, 0.02 + 0.97 * v ** 1.3)) ** 0.8, lambda v, w=w: w * 0.14, lambda v: 0.45 + 0.55 * v ** 0.6, tip=0, rag=0.25, seed=i)
    for j in (4, 12):
        seg.append((*path[j][0], *path[j + 10][0], w * 1.7, 0.04))
scarlet("duskring1", out, seg)
flush("FxDuskMightMesh", "удары мечом Tolm: полумесяц, чистый разрез, свет из раскола, кольцо по земле", paints=SCARLET)


# duskrend1-3: рваный кусок энергии в плоскости XY, длинный по X (радиус 1), белая середина, алые рваные края. Из них складывается полумесяц, который потом разрывает
def rend(name, seed, m, tall):
    h, n = tongues(seed, m, 0.42, wild=0.4, skew=0.5, soft=1.2), 40
    rows = []
    for k, z, q in ((0.0, 0.20, 1.0), (0.45, 0.17, 1.0), (0.72, 0.09, 0.86), (1.0, 0.0, 0.42)):
        row = []
        for i in range(n):
            a = i / n * TAU
            r = (0.62 + (h(i / n) - 0.62) * k) * max(k, 0.002)
            row.append((cos(a) * r, sin(a) * r * tall, z, q))
        rows.append(row)
    back = [[(x, y, -z, q) for x, y, z, q in row] for row in rows[-2::-1]]
    ring = rows + back
    tris = []
    for a, b in zip(ring, ring[1:]):
        for i in range(n):
            j = (i + 1) % n
            tris += [(a[i], b[i], b[j]), (a[i], b[j], a[j])]
    scarlet(name, tris, [(-0.8, 0, 0, 0.8, 0, 0, tall * 0.8, 0.2), (-0.35, -tall * 0.5, 0, 0.3, tall * 0.6, 0, 0.3, 0.12)])


rend("duskrend1", 3, 9, 0.62)
rend("duskrend2", 8, 11, 0.5)
rend("duskrend3", 13, 8, 0.75)
# duskband1: дуга давления: тонкая полоса на 230 градусов, ось X, радиус 1, к концам сужается
rows = []
for j in range(37):
    v = j / 36
    a, w = (v - 0.5) * math.radians(230), 0.17 * sin(PI * min(1, 0.02 + 0.96 * v)) ** 0.7
    rows.append([(x, cos(a) * r, sin(a) * r) for x, r in ((w, 0.985), (w, 1.0), (-w, 1.0), (-w, 0.985))])
add("duskband1", skin(rows), simple=[(0, cos(a) , sin(a), 0, cos(a + 0.6), sin(a + 0.6), 0.3, 0.02) for a in (-1.8, -1.2, -0.6, 0.0, 0.6, 1.2)])
flush("FxDuskRendMesh", "рваный полумесяц энергии и дуга давления Tolm", paints=SCARLET)


# ============================================================= ЛЁД Neva: белый край, голубое тело, синяя глубина. Грани разной яркости, поэтому лёд похож на стекло без настоящего стекла
RIME = {"One": PAINTS["One"], "Hot": ("FFFFFF", "46A6FF"), "Cool": ("46A6FF", "061A78")}


def icicles(seed, parts, glow=1.0):
    """кристаллы: (x, z, высота, радиус, наклон в x, наклон в z) -> (треугольники с жаром, отрезки). Низ синий, остриё белое"""
    rnd, tris, seg = random.Random(seed), [], []
    for x, z, h, r, lx, lz in parts:
        n, turn, tx, tz = 6, rnd.uniform(0, 1), rnd.uniform(-0.3, 0.3) * r, rnd.uniform(-0.3, 0.3) * r
        fat = [rnd.uniform(0.82, 1.15) for _ in range(n)]
        cut = [rnd.uniform(-0.08, 0.08) for _ in range(n)]
        rows = []
        for y, k in ((-0.14, 0.72), (0.0, 0.95), (0.3, 1.06), (0.64, 0.82)):
            rows.append([(x + lx * y * h + cos(turn + i / n * TAU) * r * fat[i] * k, (y + (cut[i] if y > 0.5 else 0)) * h, z + lz * y * h + sin(turn + i / n * TAU) * r * fat[i] * k) for i in range(n)])
        tip = (x + lx * h + tx, h, z + lz * h + tz)
        heat = lambda p, f, s: min(1.0, max(0.0, glow * (0.12 + 0.72 * max(0, p[1] / h) ** 1.2) + f + s))
        for i in range(n):
            j, f = (i + 1) % n, rnd.choice((-0.16, -0.05, 0.08, 0.24))
            for a, b in zip(rows, rows[1:]):
                q = [(*a[i], heat(a[i], f, 0.10)), (*b[i], heat(b[i], f, 0.10)), (*b[j], heat(b[j], f, -0.08)), (*a[j], heat(a[j], f, -0.08))]
                tris += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
            a = rows[-1]
            tris.append(((*a[i], heat(a[i], f, 0.12)), (*tip, 1.0), (*a[j], heat(a[j], f, 0))))
        seg += [(x, 0, z, x + lx * h * 0.6, h * 0.6, z + lz * h * 0.6, r * 1.25, r * 1.25), (x + lx * h * 0.6, h * 0.6, z + lz * h * 0.6, *tip, r * 0.6, r * 0.6)]
    return tris, seg


def marble(p, k=1.0):
    """прожилки внутри льда: светлые жилы по тёмно-синему, 0..1"""
    x, y, z = (c * k for c in p)
    a = sin(9 * x + 4.1 * y + 2.3 * sin(7 * z + 3 * y)) + 0.6 * sin(17 * z - 7 * y + 2 * sin(11 * x))
    return max(0.0, 1 - abs(a)) ** 1.6


def facet(q, lit, edge, rim=0.1):
    """грань с тонкой светлой кромкой и мраморной серединой. q: углы, lit(точка) -> жар внутри, edge: жар кромки"""
    n = len(q)
    c = tuple(sum(p[i] for p in q) / n for i in range(3))
    inn = [tuple(p[i] + (c[i] - p[i]) * rim for i in range(3)) for p in q]
    out = []
    for i in range(n):
        j = (i + 1) % n
        g = edge[i] if isinstance(edge, (list, tuple)) else edge        # у каждого ребра своя яркость
        a, b, d, e = (*q[i], g), (*q[j], g), (*inn[j], lit(inn[j])), (*inn[i], lit(inn[i]))
        out += [(a, b, d), (a, d, e), (e, d, (*c, lit(c)))]
    return out


def crag(seed, parts, glow=1.0, fine=1):
    """рваные глыбы льда по роликам владельца: длинное остриё, сколы, светлые рёбра разной силы, внутри прожилки. parts как у icicles, первая самая подробная"""
    rnd, tris = random.Random(seed), []
    for num, (x, z, h, r, lx, lz) in enumerate(parts):
        big = num < fine
        n, ys = (6, ((-0.14, 0.66), (0.0, 0.92), (0.14, 1.1), (0.31, 1.0), (0.48, 0.84), (0.66, 0.57), (0.83, 0.31))) if big else (5, ((-0.14, 0.7), (0.05, 1.05), (0.36, 0.9), (0.68, 0.5)))
        turn, rows = rnd.uniform(0, 1), []
        for y, k in ys:
            ox, oz, tw = rnd.uniform(-0.1, 0.1) * r, rnd.uniform(-0.1, 0.1) * r, rnd.uniform(-0.12, 0.12)
            row = []
            for i in range(n):
                a, w = turn + tw + i / n * TAU, r * k * rnd.uniform(0.8, 1.18)
                v = (y + (rnd.uniform(-0.05, 0.05) if y > 0.05 else 0)) * h
                row.append((x + lx * v + ox + cos(a) * w, v, z + lz * v + oz + sin(a) * w))
            rows.append(row)
        tip = (x + lx * h + rnd.uniform(-0.2, 0.2) * r, h, z + lz * h + rnd.uniform(-0.2, 0.2) * r)
        body = []
        for i in range(n):
            j = (i + 1) % n
            tone = rnd.uniform(-0.1, 0.14)
            lit = lambda p: min(0.93, max(0.0, glow * (0.03 + tone + 0.66 * max(0, p[1] / h) ** 2.3 + 0.5 * marble(p, 1.0 / max(0.4, h)))))
            for a, b in zip(rows, rows[1:]):
                t2 = rnd.uniform(-0.08, 0.1)
                dim = lambda p: min(0.95, max(0.0, lit(p) + t2))
                q = [a[i], b[i], b[j], a[j]]
                up = max(0, sum(p[1] for p in q) / 4 / h)
                edge = min(1.0, rnd.choice((0.38, 0.55, 0.72, 0.9)) + 0.35 * up)
                cross = lambda: rnd.choice((0.1, 0.18, 0.3, 0.62)) + 0.3 * up
                body += facet(q, dim, [edge, cross(), edge * rnd.uniform(0.7, 1), cross()], 0.08) if big else [((*q[0], dim(q[0])), (*q[1], edge), (*q[2], dim(q[2]))), ((*q[0], dim(q[0])), (*q[2], dim(q[2])), (*q[3], dim(q[3])))]
            a = rows[-1]
            body.append(((*a[i], 0.8), (*tip, 1.0), (*a[j], 0.62)))
        tris += solid(body)
        if big:                                                         # сколы торчат из бока вперёд, как у льдины
            for _ in range(6):
                k, i = rnd.randrange(1, 5), rnd.randrange(n)
                b, c = rows[k][i], rows[k][(i + 1) % n]
                o = unit3((b[0] - x - lx * b[1], 0, b[2] - z - lz * b[1]))
                l = r * rnd.uniform(0.9, 1.7)
                t = (b[0] + o[0] * l * 0.45 + lx * l, b[1] + l * 1.25, b[2] + o[2] * l * 0.45 + lz * l)
                m = tuple((b[i2] + c[i2]) / 2 - o[i2] * r * 0.25 for i2 in range(3))
                d = (b[0], b[1] - r * 0.5, b[2])
                tris += solid([((*b, 0.3), (*t, 0.95), (*m, 0.2)), ((*m, 0.2), (*t, 0.95), (*d, 0.12)), ((*d, 0.12), (*t, 0.95), (*b, 0.3)), ((*b, 0.3), (*m, 0.2), (*d, 0.12))])
    return tris


def ice(name, seed, parts, white=True, glow=1.0, fine=1):
    """кристалл и его белый двойник name + 'w' (простой, чуть толще): проступает за миг до того, как лёд лопнет"""
    hull, seg = icicles(seed, [(x, z, h * 1.01, r * 1.16, lx, lz) for x, z, h, r, lx, lz in parts])
    scarlet(name, crag(seed, parts, glow, fine), seg)
    if white:
        add(name + "w", [tuple(p[:3] for p in t) for t in hull], simple=seg[:2])


# rimegem1-3: кристалл высотой 1 с двумя-тремя маленькими у подножия. rimetower1: столб до неба
ice("rimegem1", 3, [(0, 0, 1, 0.125, 0.02, 0), (0.13, 0.05, 0.42, 0.055, 0.5, 0.1), (-0.11, 0.07, 0.3, 0.05, -0.6, 0.2), (0.02, -0.12, 0.36, 0.055, 0.05, -0.5)])
ice("rimegem2", 8, [(0, 0, 1, 0.1, -0.03, 0.02), (-0.1, -0.04, 0.62, 0.066, -0.24, -0.05), (0.11, 0.02, 0.34, 0.05, 0.55, 0.1)])
ice("rimegem3", 14, [(0, 0, 1, 0.155, 0, 0.03), (0.16, -0.04, 0.4, 0.07, 0.4, -0.1), (-0.05, 0.16, 0.3, 0.065, -0.1, 0.55)])
ice("rimetower1", 21, [(0, 0, 1, 0.105, 0.0, 0.0), (0.1, 0.03, 0.72, 0.07, 0.05, 0.02), (-0.09, 0.05, 0.6, 0.075, -0.06, 0.04), (0.03, -0.1, 0.5, 0.07, 0.03, -0.09), (-0.05, -0.09, 0.8, 0.055, -0.02, -0.03),
                       (0.17, -0.06, 0.3, 0.06, 0.3, -0.12), (-0.18, -0.03, 0.26, 0.06, -0.34, 0), (0.04, 0.18, 0.24, 0.06, 0.1, 0.38)], glow=0.85, fine=5)
# rimeshard1-3: осколок, острый с обоих концов, грани разной яркости
for k, (seed, w, t) in enumerate(((2, 0.42, 0.2), (7, 0.3, 0.26), (11, 0.55, 0.13)), 1):
    rnd, n, tris = random.Random(seed), 5, []
    mid = [(cos(i / n * TAU) * w * rnd.uniform(0.7, 1.2), rnd.uniform(-0.25, 0.3), sin(i / n * TAU) * t * rnd.uniform(0.8, 1.2)) for i in range(n)]
    up, low = (rnd.uniform(-0.1, 0.1), 1.0, 0), (rnd.uniform(-0.1, 0.1), -0.75, 0)
    for i in range(n):
        j, f = (i + 1) % n, rnd.uniform(0.15, 0.95)
        g_ = lambda p, f=f: min(0.9, 0.06 + 0.4 * f + 0.4 * marble(p, 1.3))
        tris += facet([mid[i], up, mid[j]], g_, 0.55 + 0.45 * f, 0.13) + facet([mid[j], low, mid[i]], g_, 0.4 + 0.5 * f, 0.13)
    scarlet(f"rimeshard{k}", solid(tris), [(0, -0.6, 0, 0, 0.9, 0, w * 1.2, t * 1.6)])


flush("FxRimeIceMesh", "лёд Neva: кристаллы, столб, осколки", paints=RIME)
# rimedome1: купол из граней, радиус 1. rimedome2: светлая сетка по его рёбрам. Половина икосаэдра, разбитая один раз и смятая
def dome():
    g = (1 + 5 ** 0.5) / 2
    v = [unit3(p) for p in ((-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    out = []
    for a, b, c in f:
        a, b, c = v[a], v[b], v[c]
        ab, bc, ca = (unit3(tuple((p[i] + q[i]) / 2 for i in range(3))) for p, q in ((a, b), (b, c), (c, a)))
        out += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    return out


rnd, faces, bump = random.Random(5), [], {}
for t in dome():
    if sum(p[1] for p in t) / 3 < -0.02:
        continue
    q = []
    for p in t:
        key = tuple(round(c, 4) for c in p)
        k = bump.setdefault(key, rnd.uniform(0.93, 1.06))
        q.append((p[0] * k, max(-0.08, p[1] * k), p[2] * k))
    faces.append(q)
tris, bars, edges = [], [], set()
for q in faces:
    f = rnd.choice((0.1, 0.22, 0.4, 0.62))
    lit = lambda p: min(1.0, f + 0.35 * (1 - max(0, p[1])) ** 3)
    a, b, c = ((*p, lit(p)) for p in q)
    nx = [(q[1][(i + 1) % 3] - q[0][(i + 1) % 3]) * (q[2][(i + 2) % 3] - q[0][(i + 2) % 3]) - (q[1][(i + 2) % 3] - q[0][(i + 2) % 3]) * (q[2][(i + 1) % 3] - q[0][(i + 1) % 3]) for i in range(3)]
    if sum(nx[i] * q[0][i] for i in range(3)) < 0:
        b, c = c, b
    pane = facet([a[:3], b[:3], c[:3]], lambda p, f=f: min(0.85, 0.4 * f + 0.35 * marble(p, 0.8) + 0.3 * (1 - max(0, p[1])) ** 3), 0.8, 0.07)
    tris += pane + [(p, r_, q_) for p, q_, r_ in pane]                # видно и изнутри
    for i in range(3):
        edges.add(tuple(sorted((tuple(round(c, 4) for c in q[i]), tuple(round(c, 4) for c in q[(i + 1) % 3])))))
scarlet("rimedome1", tris, [(cos(a) * 0.95, 0, sin(a) * 0.95, cos(a) * 0.55, 0.8, sin(a) * 0.55, 0.12, 0.05) for a in (i / 8 * TAU for i in range(8))])
for a, b in sorted(edges):
    d = unit3(tuple(b[i] - a[i] for i in range(3)))
    o = unit3(tuple((a[i] + b[i]) / 2 for i in range(3)))
    w = (d[1] * o[2] - d[2] * o[1], d[2] * o[0] - d[0] * o[2], d[0] * o[1] - d[1] * o[0])
    path = [(tuple(a[i] + (b[i] - a[i]) * k / 4 for i in range(3)), w, o) for k in range(5)]
    bars += band(path, lambda v: 0.011 + 0.012 * abs(2 * v - 1) ** 2, lambda v: 0.008, lambda v: 1.0, tip=0)
add("rimedome2", [tuple(p[:3] for p in t) for t in bars], simple=[(cos(a) * 1.0, 0, sin(a) * 1.0, cos(a) * 0.6, 0.78, sin(a) * 0.6, 0.025, 0.025) for a in (i / 8 * TAU + 0.4 for i in range(8))])
# rimefloor1: корка льда на земле, радиус 1. Битые плиты кольцами от середины, наружу острые языки, между плитами светлые трещины
rnd, tris, seg = random.Random(33), [], []
N, RR = 20, (0.0, 0.17, 0.36, 0.57, 0.78)
pt = [[(RR[k] * (1 + (rnd.uniform(-0.12, 0.12) if k else 0)), (i + (0.5 if k % 2 else 0) + rnd.uniform(-0.28, 0.28)) / N * TAU) for i in range(N)] for k in range(5)]
P2 = lambda q, y: (cos(q[1]) * q[0], y, sin(q[1]) * q[0])
for k in range(5):
    for i in range(N):
        if k < 2 and i % 2:
            continue
        step = 2 if k < 2 else 1
        j, y, t = (i + step) % N, 0.012 + rnd.uniform(0, 0.016), rnd.uniform(-0.05, 0.16)
        lit = lambda p, t=t: min(0.95, 0.02 + t + 0.6 * marble(p, 1.1) + 0.16 * (p[0] ** 2 + p[2] ** 2) ** 0.5)
        if k < 4:
            q = [P2(pt[k][i], y), P2(pt[k][j], y), P2(pt[k + 1][j], y), P2(pt[k + 1][i], y)] if k else [P2(pt[1][j], y), P2(pt[1][i], y), (0, y, 0)]
        else:                                                           # края языками
            a = (pt[4][i][1] + (pt[4][j][1] if j > i else pt[4][j][1] + TAU)) / 2 + rnd.uniform(-0.08, 0.08)
            q = [P2(pt[4][i], y), P2(pt[4][j], y), (cos(a) * rnd.uniform(0.86, 1.06), 0.004, sin(a) * rnd.uniform(0.86, 1.06))]
        up = facet(q, lit, [rnd.choice((0.2, 0.45, 0.7, 1.0)) for _ in q], 0.055)
        nrm = sum((t3[1][2] - t3[0][2]) * (t3[2][0] - t3[0][0]) - (t3[1][0] - t3[0][0]) * (t3[2][2] - t3[0][2]) for t3 in up)
        tris += up if nrm > 0 else [(a_, c_, b_) for a_, b_, c_ in up]
scarlet("rimefloor1", tris, [(0, 0.01, 0, cos(i / 9 * TAU) * 0.92, 0.01, sin(i / 9 * TAU) * 0.92, 0.2, 0.01) for i in range(9)])
flush("FxRimeDomeMesh", "купол и ледяная корка Neva", paints=RIME)

# rimestar1: вспышка-звезда: острые клинья разной длины во все стороны, внизу короче. Радиус 1
rnd, tris, seg = random.Random(12), [], []
for i in range(17):
    y = 1 - (i + 0.5) / 17 * 1.45
    a, k = i * 2.39996, (1 - y * y) ** 0.5
    d = unit3((cos(a) * k, y, sin(a) * k))
    l = (1.0 if i % 4 == 1 else rnd.uniform(0.42, 0.74)) * (0.6 if y < -0.15 else 1)
    s = unit3((-d[2], 0.001, d[0]))
    u = (d[1] * s[2] - d[2] * s[1], d[2] * s[0] - d[0] * s[2], d[0] * s[1] - d[1] * s[0])
    w, p = rnd.uniform(0.026, 0.06), lambda r, x, y_: tuple(d[c] * r + s[c] * x + u[c] * y_ for c in range(3))
    base = [p(0.12, w, 0), p(0.12, 0, w * 0.5), p(0.12, -w, 0), p(0.12, 0, -w * 0.5)]
    for j in range(4):
        tris.append(((*base[j], 1.0), (*p(l, 0, 0), 0.62), (*base[(j + 1) % 4], 1.0)))
        tris.append(((*base[j], 1.0), (*base[(j + 1) % 4], 1.0), (*p(-0.02, 0, 0), 1.0)))
    seg.append((0, 0, 0, *p(l, 0, 0), w, w * 0.6))
scarlet("rimestar1", tris, seg[:9])
shockring("rimering1", 5, 17, 0.075, 0.26)
shockring("rimering2", 11, 9, 0.02, 0.42)
# rimestreak1: белые росчерки по полу лучами из середины, с изломом. Радиус 1, лежат плашмя
rnd, out, seg = random.Random(9), [], []
for i in range(11):
    a = i / 11 * TAU + rnd.uniform(-0.18, 0.18)
    r0, r1, w = rnd.uniform(0.16, 0.34), (1.0 if i % 3 == 0 else rnd.uniform(0.5, 0.85)), rnd.uniform(0.018, 0.036)
    bend = rnd.uniform(-0.09, 0.09)
    path = []
    for j in range(9):
        v = j / 8
        r, b = r0 + (r1 - r0) * v, a + bend * (abs((v * 2.5) % 1 * 2 - 1) - 0.5)
        path.append(((sin(b) * r, 0.004, cos(b) * r), (cos(b), 0, -sin(b)), (0, 1, 0)))
    out += band(path, lambda v, w=w: w * (1 - v) ** 0.7 * min(1, 0.2 + 6 * v), lambda v, w=w: w * 0.25, lambda v: 1.9 - 0.7 * v, tip=0)
    seg.append((*path[0][0], *path[-1][0], w * 1.4, 0.01))
scarlet("rimestreak1", out, seg)
# rimeflake1: большая снежинка, плоскость XY, радиус 1. rimeflake2: простая, для снега
def flake(name, arms, w):
    out, seg = [], []
    for i in range(6):
        a = i / 6 * TAU
        c, s = cos(a), sin(a)
        for x0, y0, x1, y1, k in arms:
            p, q = (x0 * c - y0 * s, x0 * s + y0 * c, 0), (x1 * c - y1 * s, x1 * s + y1 * c, 0)
            t = unit3(tuple(q[j] - p[j] for j in range(3)))
            path = [(tuple(p[j] + (q[j] - p[j]) * v / 3 for j in range(3)), (-t[1], t[0], 0), (0, 0, 1)) for v in range(4)]
            out += band(path, lambda v, k=k: w * k * (1 - 0.75 * v), lambda v, k=k: w * k * 0.4, lambda v: 1, tip=0)
        seg.append((0, 0, 0, c, s, 0, w * 1.6, w * 0.6))
    add(name, [tuple(p[:3] for p in t) for t in out], simple=seg)


flake("rimeflake1", [(0, 0, 1, 0, 1.2)] + [e for x, l in ((0.3, 0.2), (0.52, 0.3), (0.74, 0.18)) for e in ((x, 0, x + l * 0.6, l, 0.8), (x, 0, x + l * 0.6, -l, 0.8))] + [(0.22, 0, 0.11, 0.19, 0.7)], 0.042)
flake("rimeflake2", [(0, 0, 1, 0, 1.2), (0.5, 0, 0.8, 0.32, 1), (0.5, 0, 0.8, -0.32, 1)], 0.09)
# rimecoil1: холод вьётся вокруг летящего заряда: три нитки спиралью вдоль -Z (от -0.5 до 0.5), радиус 1, к хвосту шире
out, seg = [], []
for i in range(3):
    path = []
    for j in range(43):
        v = j / 42
        a, r = i / 3 * TAU + v * TAU * 1.5, 0.45 + 0.55 * v ** 0.8
        path.append(((cos(a) * r, sin(a) * r, v - 0.5), unit3((cos(a) * 0.3, sin(a) * 0.3, 1)), (cos(a), sin(a), 0)))
    out += band(path, lambda v: 0.06 * sin(PI * min(1, 0.02 + 0.97 * v)) ** 0.7, lambda v: 0.02, lambda v: 1 - 0.75 * v, tip=0)
    seg += [(*path[j][0], *path[j + 7][0], 0.08, 0.04) for j in range(0, 42, 7)]
scarlet("rimecoil1", out, seg)
moon("rimemoon1", 6, 1.5, 1.35, 0.24, 2)
flush("FxRimeColdMesh", "холод Neva: звезда, кольца, росчерки, снежинки, спираль, взмах", paints={"One": PAINTS["One"], "Hot": ("FFFFFF", "A6E6FF"), "Cool": ("A6E6FF", "3A8CFF")})


# ============================================================= ЛУЧ MORTHUL (по видео владельца, 2026-12-31): сноп рваных клинков из одной точки
# Ось луча -Z, длина 1, радиус на конце 1. raydark: тёмная оболочка, rayred: рваные красные полосы, rayhot: белый жар по середине, raystar: звезда у пасти
def blade(rnd, a, r1, u0, u1, wide, jag, bend, n=9, thick=0.3):
    """один клинок: от оси наружу под углом a. Рваный край: ширина прыгает от ряда к ряду"""
    c, s = cos(a), sin(a)
    rows, mid = [], []
    for i in range(n + 1):
        v = i / n
        u = u0 + (u1 - u0) * v
        r = r1 * (0.03 + 0.97 * u ** 0.72) + bend * sin(PI * v) * 0.12
        q = sin(PI * min(1, max(0, v * 0.985 + 0.008))) ** 0.5 * (0.5 + 0.5 * u)
        wl, wr = (wide * q * (1 - jag * rnd.random() * (1 if (i + k) % 2 else 0.25)) + 0.0008 for k in (0, 1))
        th = wide * q * thick + 0.0006
        x, y = c * r, s * r
        rows.append([(x + s * wl, y - c * wl, -u), (x + c * th, y + s * th, -u), (x - s * wr, y + c * wr, -u), (x - c * th, y - s * th, -u)])
        mid.append((x, y, -u))
    return skin(rows), (*mid[1], *mid[-2], wide * 1.1, wide * 0.35)


def sheaf(name, seed, n, r, wide, start, end, jag, bend=1.0, bare=8, thick=0.3, nseg=9):
    rnd, tris, seg = random.Random(seed), [], []
    for i in range(n):
        a = TAU * (i + rnd.uniform(-0.35, 0.35)) / n
        t, q = blade(rnd, a, rnd.uniform(*r), rnd.uniform(*start), rnd.uniform(*end), wide * rnd.uniform(0.5, 1.45), jag, rnd.uniform(-bend, bend), nseg, thick)
        tris += t
        if i % max(1, round(n / bare)) == 0:
            seg.append(q)
    add(name, tris, simple=seg)


for k in (1, 2):
    sheaf(f"raydark{k}", 40 + k, 10, (0.72, 1.0), 0.12, (0, 0.05), (0.8, 1.0), 0.45, bare=7, thick=0.16)
for k in (1, 2, 3):
    sheaf(f"rayred{k}", 50 + k, 24, (0.34, 1.06), 0.1, (0, 0.42), (0.55, 1.0), 0.75, bare=9)
for k in (1, 2, 3):
    sheaf(f"rayhot{k}", 60 + k, 7, (0.02, 0.5), 0.16, (0.0, 0.45), (0.6, 1.0), 0.3, bend=0.5, bare=4, thick=0.5, nseg=10)


# звезда у пасти: рваные клинки во все стороны, кроме прямо вперёд. Радиус 1
def raystar(k, seed, n):
    rnd, tris, seg = random.Random(seed), [], []
    for i in range(n):
        a, z = TAU * (i + rnd.uniform(-0.3, 0.3)) / n, rnd.uniform(-0.5, 0.75)
        far, w = rnd.uniform(0.45, 1.0), rnd.uniform(0.035, 0.085)
        d = (cos(a) * math.sqrt(1 - z * z), sin(a) * math.sqrt(1 - z * z), z)
        t = (-sin(a), cos(a), 0)
        o = (d[1] * t[2] - d[2] * t[1], d[2] * t[0] - d[0] * t[2], d[0] * t[1] - d[1] * t[0])
        rows = []
        for j in range(8):
            v = j / 7
            q = w * sin(PI * min(1, 0.04 + v * 0.95)) ** 0.8 * (1 - 0.6 * rnd.random() * (j % 2)) + 0.0008
            m = [c * far * (0.06 + 0.94 * v) for c in d]
            rows.append([tuple(m[x] + t[x] * q for x in range(3)), tuple(m[x] + o[x] * q * 0.4 for x in range(3)), tuple(m[x] - t[x] * q for x in range(3)), tuple(m[x] - o[x] * q * 0.4 for x in range(3))])
        tris += skin(rows)
        if i % 2 == 0:
            seg.append((d[0] * 0.08, d[1] * 0.08, d[2] * 0.08, d[0] * far, d[1] * far, d[2] * far, w * 1.4, w * 0.5))
    add(f"raystar{k}", tris, simple=seg)


raystar(1, 5, 17)
raystar(2, 12, 13)
flush("FxRayMesh", "луч Morthul: сноп рваных клинков, белый жар и звезда у пасти")
# ============================================================= МЕЧ Korrag: великанский клинок, кольца, каменные зубы. Край белый, тело нефритовое, глубина тёмно-зелёная
AMBER = {"One": PAINTS["One"], "Hot": ("FFF8E0", "DDA01C"), "Cool": ("DDA01C", "6E4702")}


def flamelet(base, way, l, w, hot=0.95):
    """язык огня: гранёный клин от base по way"""
    d = unit3(way)
    s = unit3((d[2], 0.0001, -d[0])) if abs(d[1]) < 0.95 else (1, 0, 0)
    u = (d[1] * s[2] - d[2] * s[1], d[2] * s[0] - d[0] * s[2], d[0] * s[1] - d[1] * s[0])
    at = lambda k, x, y: tuple(base[i] + d[i] * l * k + s[i] * w * x + u[i] * w * y for i in range(3))
    rows = [[(*at(k, x * f, y * f), h) for x, y in ((1, 0), (0, 0.6), (-1, 0), (0, -0.6))] for k, f, h in ((0, 0.7, 0.3), (0.35, 1.0, 0.55), (0.75, 0.5, 0.8), (1.0, 0.02, hot))]
    return skin(rows)


# ruinblade1: призрачный великанский меч: от гарды в нуле до обломанного острия в -Z=1, ширина по Y (лезвие вниз), толщина по X. Зазубрины по лезвию, светлая кромка
prof = [(0.0, 0.05, -0.05), (0.03, 0.085, -0.10), (0.14, 0.09, -0.115), (0.2, 0.09, -0.095), (0.27, 0.095, -0.125), (0.42, 0.1, -0.135), (0.47, 0.1, -0.11), (0.55, 0.1, -0.142), (0.68, 0.105, -0.15), (0.73, 0.105, -0.125), (0.82, 0.105, -0.155), (0.9, 0.06, -0.14), (1.0, -0.05, -0.09)]
rows = []
for k, (z, a, b) in enumerate(prof):
    t, m = 0.022 * (1 - 0.6 * z), (a + b) / 2
    q = 0.12 + 0.16 * (k % 3 == 1) + 0.25 * z ** 3
    half = [(0, a, 0.62), (t, a * 0.6 + m * 0.4, q), (t, m, q + 0.12), (t * 0.8, b * 0.6 + m * 0.4, q + 0.3)]
    rows.append([(x, y, -z, h) for x, y, h in half] + [(0, b, -z, 1.0)] + [(-x, y, -z, h) for x, y, h in half[:0:-1]])
scarlet("ruinblade1", skin(rows), [(0, 0, 0, 0, -0.01, -0.86, 0.05, 0.22), (0, -0.01, -0.86, 0, -0.06, -1, 0.04, 0.12)])
shockring("ruinring1", 14, 15, 0.075, 0.24)
brushcut("ruinmoon1", 17, 1.5, 0.42, 20, 0.7)
moon("ruinedge1", 5, 1.35, 1.3, 0.11, 0)
rnd, tris, seg = random.Random(23), [], []
for i in range(13):
    y = 1 - (i + 0.5) / 13 * 1.3
    a, k = i * 2.39996, (1 - y * y) ** 0.5
    d = (cos(a) * k, y, sin(a) * k)
    l = 1.0 if i % 4 == 1 else rnd.uniform(0.4, 0.7)
    tris += flamelet((0, 0, 0), d, l, rnd.uniform(0.022, 0.05), 0.75)
    seg.append((0, 0, 0, d[0] * l, d[1] * l, d[2] * l, 0.08, 0.05))
scarlet("ruinstar1", tris, seg[:8])
flush("FxRuinMesh", "меч Korrag: великанский клинок, кольцо, взмах, вспышка", paints=AMBER)


# ruintooth1-3: каменный зуб: рваная скала, крашенная кодом в цвет блока, вершина загнута в -Z. herdcrack1-3: светящиеся жилы той же скалы
for k in range(1, 4):
    rnd, n = random.Random(40 + k), 7
    rows = []
    for y, r in ((-0.15, 0.34), (0.05, 0.33), (0.3, 0.27), (0.55, 0.2), (0.78, 0.12), (1.0, 0.03)):
        off = -0.26 * max(0, y) ** 2
        rows.append([(cos(i / n * TAU) * r * rnd.uniform(0.75, 1.2), y + rnd.uniform(-0.05, 0.05) * (0 < y < 0.9), off + sin(i / n * TAU) * r * rnd.uniform(0.75, 1.2)) for i in range(n)])
    add(f"ruintooth{k}", skin(rows), simple=[(0, 0, 0, 0, 0.5, -0.07, 0.5, 0.5), (0, 0.5, -0.07, 0, 1, -0.26, 0.24, 0.24)])
    glow, seg = [], []
    for i in range(0, n, 2):
        path = []
        for j in range(5):
            p = rows[j][(i + (j + k) % 2) % n]
            c = (sum(q[0] for q in rows[j]) / n, sum(q[2] for q in rows[j]) / n)
            o = unit3((p[0] - c[0], 0, p[2] - c[1]))
            path.append(((p[0] + o[0] * 0.012, p[1], p[2] + o[2] * 0.012), (-o[2], 0, o[0]), o))
        glow += band(path, lambda v: 0.026 * (1 - 0.6 * v), lambda v: 0.014, lambda v: 1, tip=0.1)
        seg.append((*path[0][0], *path[4][0], 0.05, 0.05))
    add(f"ruincrack{k}", [tuple(p[:3] for p in t) for t in glow], simple=seg[:2])
flush("FxRuinRockMesh", "каменные зубы Korrag и светящиеся жилы на них")


# ============================================================= ПРОБУЖДЕНИЕ Korrag (кнопка G): алое пламя, чёрные шипы, каменная броня, выжженная равнина
RAGE = {"One": PAINTS["One"], "Hot": ("FFE2DA", "FF2436"), "Cool": ("FF2436", "1C0206"), "Stone": ("8A7C7A", "1A1416"), "Dust": ("FFFFFF", "6A5A5A")}


def curl(base, way, side, l, w, bend, seed, hot=0.9, lift=(0, 0, 1), n=12):
    """язык пламени лентой: из base по way, клонится к side и завивается на конце"""
    path = []
    for j in range(n + 1):
        v = j / n
        s = bend * (v ** 1.6) + 0.13 * sin(v * 6.5 + seed) * v ** 0.6
        p = tuple(base[i] + way[i] * l * v * (1 - 0.18 * abs(bend) * v) + side[i] * l * s for i in range(3))
        path.append(p)
    rows = []
    for j, p in enumerate(path):
        a, b = path[max(0, j - 1)], path[min(n, j + 1)]
        t = unit3(tuple(b[i] - a[i] for i in range(3)))
        rows.append((p, unit3(cross3(t, lift)), lift))
    # раскалённая середина, края и конец краснеют
    out, m = [], len(rows) - 1
    for j, (p, x, d) in enumerate(rows):
        v = j / m
        a, t, h = w * sin(PI * min(1, 0.16 + 0.84 * v ** 0.75)) ** 0.8 + 5e-4, w * 0.3 * (1 - v) + 3e-4, hot * (1 - 0.62 * v ** 1.3)
        back = 1 + 0.22 * (sin(11 * v + seed * 2.1) + 0.6 * sin(23 * v + seed * 3.7))
        q = lambda i, y, k: (*(p[c] + x[c] * a * i + d[c] * t * y for c in range(3)), min(1.0, max(0.0, h * k)))
        out.append([q(1, 0, 0.5), q(0.45, 1, 1.0), q(-0.45, 1, 0.95), q(-back, 0, 0.42), q(-0.45, -1, 0.95), q(0.45, -1, 1.0)])
    return skin(out)


# rageflame1-3: пламя на клинке: корень в нуле, растёт вверх (+Y), плоскость XY, высота 1
for k, (seed, items) in enumerate(((3, [(0, 1, 0.15, 0.3), (0.12, 0.62, 0.1, 0.55), (-0.13, 0.7, 0.11, -0.4)]), (8, [(0, 1, 0.13, -0.38), (0.14, 0.5, 0.09, 0.3), (-0.1, 0.46, 0.09, -0.6), (0.05, 0.78, 0.08, 0.2)]),
                                   (15, [(0, 1, 0.12, 0.5), (-0.15, 0.55, 0.12, -0.2), (0.16, 0.4, 0.08, 0.7)])), 1):
    tris, seg = [], []
    for i, (x, l, w, b) in enumerate(items):
        tris += curl((x, -0.05, 0.02 * i), (0, 1, 0), (1, 0, 0), l, w, b, seed + i * 2.3)
        seg.append((x, 0, 0, x + b * l * 0.8, l * 0.9, 0, w * 1.4, w * 0.5))
    scarlet(f"rageflame{k}", tris, seg)
# ragewisp1: пламя из глаза: тянется в +X и чуть вверх, длина 1
tris = curl((0, 0, 0), (1, 0.18, 0), (0, 1, 0), 1, 0.075, 0.34, 1.0, 1.0) + curl((0.1, 0.02, 0.01), (1, 0.05, 0), (0, 1, 0), 0.55, 0.045, 0.6, 3.1, 0.95)
scarlet("ragewisp1", tris, [(0, 0, 0, 0.6, 0.18, 0, 0.12, 0.05), (0.6, 0.18, 0, 1, 0.45, 0, 0.07, 0.04)])


# ragespikes1: взрыв чёрных шипов: у корня раскалены, концы чёрные. Полусфера радиуса 1. ragespikes2: реже и длиннее, веером в плоскости XY
def shard(d, l, w, hot):
    s = unit3((d[2], 0.0001, -d[0])) if abs(d[1]) < 0.95 else (1, 0, 0)
    u = cross3(d, s)
    at = lambda k, x, y: tuple(d[i] * (0.06 + l * k) + s[i] * w * x + u[i] * w * y for i in range(3))
    rows = [[(*at(k, x * f, y * f), h * (1 if y == 0 else 0.55)) for x, y in ((1, 0), (0, 0.5), (-1, 0), (0, -0.5))] for k, f, h in ((0, 0.45, hot), (0.22, 1.0, hot * 0.62), (0.45, 0.72, 0.16), (1.0, 0.015, 0.0))]
    return skin(rows)


rnd, tris, seg = random.Random(77), [], []
for i in range(30):
    y = 0.04 + 0.92 * ((i * 0.618) % 1) ** 1.2
    a, k = i * 2.39996, (1 - y * y) ** 0.5
    d = unit3((cos(a) * k, y, sin(a) * k))
    l = 0.94 if i % 5 == 0 else rnd.uniform(0.4, 0.75)
    tris += shard(d, l, rnd.uniform(0.045, 0.095), rnd.uniform(0.75, 1.0))
    seg.append((*(c * 0.1 for c in d), *(c * l for c in d), 0.08, 0.05))
scarlet("ragespikes1", tris, seg[:10])
tris, seg = [], []
for i in range(15):
    a = -0.25 + i / 14 * (PI + 0.5) + rnd.uniform(-0.08, 0.08)
    l = 0.94 if i % 4 == 1 else rnd.uniform(0.45, 0.78)
    d = unit3((cos(a), sin(a), rnd.uniform(-0.15, 0.15)))
    tris += shard(d, l, rnd.uniform(0.04, 0.08), 0.6)
    seg.append((*(c * 0.1 for c in d), *(c * l for c in d), 0.07, 0.04))
scarlet("ragespikes2", tris, seg[:8])

# rageveil1: чёрная паутина силы: рваные жилы от середины наружу с перемычками. Плоскость XY, радиус 1, середина пустая
rnd, tris, seg = random.Random(5), [], []
knots = []
for i in range(17):
    a, row = i / 17 * TAU + rnd.uniform(-0.1, 0.1), []
    for j in range(5):
        r = 0.3 + 0.7 * (j / 4) ** 0.9 * rnd.uniform(0.82, 1.0)
        row.append((cos(a + rnd.uniform(-0.12, 0.12)) * r, sin(a + 0.1 * j * rnd.uniform(-1, 1)) * r, rnd.uniform(-0.06, 0.06)))
    knots.append(row)


def strand(pts, w):
    path = []
    for j in range(9):
        v = j / 8 * (len(pts) - 1)
        q = min(int(v), len(pts) - 2)
        f = v - q
        p = tuple(pts[q][c] + (pts[q + 1][c] - pts[q][c]) * f for c in range(3))
        d = unit3(tuple(pts[q + 1][c] - pts[q][c] for c in range(3)))
        path.append((p, (-d[1], d[0], 0), (0, 0, 1)))
    return band(path, lambda v: w * (0.45 + 0.75 * abs(sin(v * PI * (len(pts) - 1)))) * (1 - 0.8 * v), lambda v: w * 0.4, lambda v: 1, tip=0)


for i, row in enumerate(knots):
    tris += strand(row, 0.034)
    seg.append((*row[0], *row[3], 0.05, 0.03))
    nxt = knots[(i + 1) % 17]
    for j in (1, 2, 3):
        if rnd.random() < 0.62:
            m = tuple((row[j][c] + nxt[j][c]) / 2 * (0.93 if c < 2 else 1) for c in range(3))
            tris += strand([row[j], m, nxt[j]], 0.02)
add("rageveil1", [tuple(p[:3] for p in t) for t in tris], simple=seg)

flush("FxRageMesh", "пробуждение Korrag: пламя, шипы, паутина силы", paints=RAGE)

# ragehoop1: чёрно-алый обруч вокруг героя: длинные ленты по кругу, радиус 1, плоскость XZ. ragehoop2: дымный, тоньше
def hoop(name, seed, m, wide, wave, paint=None):
    rnd, out, seg = random.Random(seed), [], []
    for i in range(m):
        a0, span, r0, y0 = i / m * TAU + rnd.uniform(-0.3, 0.3), rnd.uniform(1.6, 3.0), rnd.uniform(0.88, 1.0), rnd.uniform(-wave, wave)
        w, path = wide * rnd.uniform(0.45, 1.0), []
        for j in range(16):
            v = j / 15
            a, r = a0 + span * v, r0 + 0.035 * sin(v * 5 + i)
            path.append(((sin(a) * r, y0 + wave * sin(a * 2 + i), cos(a) * r), (sin(a) * 0.5, 0.86, cos(a) * 0.5), (sin(a) * 0.86, -0.5, cos(a) * 0.86)))
        out += band(path, lambda v, w=w: w * sin(PI * min(1, 0.02 + 0.98 * v)) ** 0.6, lambda v, w=w: w * 0.3, lambda v: 0.95 - 0.5 * abs(2 * v - 1), tip=0, rag=0.4, seed=i)
        seg += [(*path[j][0], *path[j + 5][0], w * 1.3, w * 0.5) for j in (0, 5, 10)]
    if paint:
        add(name, out, paint, simple=seg)
    else:
        scarlet(name, out, seg)


hoop("ragehoop1", 4, 7, 0.05, 0.03)
hoop("ragehoop2", 9, 6, 0.045, 0.05, "Dust")
shockring("ragering1", 31, 9, 0.06, 0.16)
# rageorb1: край сферы давления: тонкий обод и язычки пламени от него внутрь. Плоскость XY, радиус 1
rnd, tris, seg = random.Random(41), [], []
ring = [((cos(i / 60 * TAU), sin(i / 60 * TAU), 0), (cos(i / 60 * TAU), sin(i / 60 * TAU), 0), (0, 0, 1)) for i in range(61)]
tris += band(ring, lambda v: 0.022, lambda v: 0.016, lambda v: 1.0, tip=0)
for i in range(46):
    a, l = i / 46 * TAU + rnd.uniform(-0.05, 0.05), rnd.uniform(0.08, 0.3)
    tris += curl((cos(a), sin(a), 0), (-cos(a), -sin(a), 0), (-sin(a), cos(a), 0), l, rnd.uniform(0.018, 0.04), rnd.uniform(-0.5, 0.5), i, 0.62, n=6)
for i in range(12):
    a, b = i / 12 * TAU, (i + 1) / 12 * TAU
    seg.append((cos(a), sin(a), 0, cos(b), sin(b), 0, 0.03, 0.03))
scarlet("rageorb1", tris, seg)
flush("FxRageRingMesh", "пробуждение Korrag: обручи и край сферы", paints=RAGE)


# КАМЕННАЯ БРОНЯ. Координаты сразу в суставах героя: плечо, локоть, голова, грудь в нуле. Между плитами светится раскалённое ядро
def chunk(c, r, seed, turn=0.0, tilt=0.0, n=7):
    """глыба: рваный многогранник"""
    rnd, rows = random.Random(seed), []
    for y, k in ((-1, 0.5), (-0.45, 0.95), (0.3, 1.0), (0.8, 0.66), (1.0, 0.3)):
        row = []
        for i in range(n):
            a, q = i / n * TAU, k * rnd.uniform(0.82, 1.12)
            x, yy, z = cos(a) * q * r[0], (y + rnd.uniform(-0.1, 0.1) * (abs(y) < 1)) * r[1], sin(a) * q * r[2]
            x, yy = x * cos(tilt) - yy * sin(tilt), x * sin(tilt) + yy * cos(tilt)
            x, z = x * cos(turn) + z * sin(turn), -x * sin(turn) + z * cos(turn)
            row.append((c[0] + x, c[1] + yy, c[2] + z, min(1, max(0, 0.34 + 0.3 * y + rnd.uniform(-0.16, 0.16)))))
        rows.append(row)
    return skin(rows)


def horn(base, way, side, l, w, bend, seed, n=6):
    rnd, rows = random.Random(seed), []
    for j in range(8):
        v = j / 7
        p = tuple(base[i] + way[i] * l * v + side[i] * l * bend * v * v for i in range(3))
        t = unit3(tuple(way[i] + side[i] * bend * 2 * v for i in range(3)))
        x = unit3(cross3(t, (0.21, 0.13, 0.97)))
        y = cross3(t, x)
        r = w * (1 - v) ** 0.75 * (1 + 0.14 * (j % 2)) + 0.004
        rows.append([(*(p[i] + (x[i] * cos(q / n * TAU) + y[i] * sin(q / n * TAU)) * r for i in range(3)), min(1, 0.25 + 0.65 * v + rnd.uniform(-0.08, 0.08))) for q in range(n)])
    return skin(rows)


def ball3(c, r, n=9, m=6):
    return skin([[(c[0] + cos(i / n * TAU) * sin(PI * k / m) * r[0], c[1] - cos(PI * k / m) * r[1], c[2] + sin(i / n * TAU) * sin(PI * k / m) * r[2]) for i in range(n)] for k in range(m + 1)])


mirrorx = lambda tris: [tuple((-p[0], *p[1:]) for p in t[::-1]) for t in tris]
# левое плечо (наружу это -X): четыре плиты внахлёст и три рога
pad = chunk((-0.02, 0.42, 0), (0.62, 0.26, 0.62), 1, 0.3, 0.32) + chunk((-0.34, 0.2, -0.02), (0.44, 0.24, 0.6), 2, 0.1, 0.72) + chunk((-0.5, -0.12, 0.02), (0.34, 0.2, 0.54), 3, 0.0, 1.05) + chunk((-0.05, 0.3, -0.44), (0.42, 0.3, 0.2), 4, 0.1, 0.3) + chunk((-0.4, 0.0, -0.42), (0.26, 0.3, 0.18), 5, 0.1, 0.5) + chunk((0.1, 0.36, 0.42), (0.38, 0.24, 0.26), 6, 0.2, 0.2)
pad += horn((-0.24, 0.52, 0), unit3((-0.45, 1, 0.1)), (1, 0.1, 0.1), 1.05, 0.2, 0.28, 3) + horn((-0.5, 0.26, -0.3), unit3((-1, 0.7, -0.25)), (0.4, 0.8, 0), 0.62, 0.14, 0.3, 5) + horn((-0.5, 0.24, 0.32), unit3((-1, 0.65, 0.4)), (0.4, 0.8, 0), 0.7, 0.15, 0.3, 7)
core = ball3((-0.14, 0.14, 0), (0.44, 0.36, 0.5))
seg = [(0.2, 0.45, 0, -0.6, 0.05, 0, 0.9, 0.3), (-0.24, 0.5, 0, -0.5, 1.4, 0.1, 0.22, 0.22), (-0.5, 0.26, -0.3, -1.0, 0.75, -0.4, 0.16, 0.16)]
add("ragepadL", pad, "Stone", seg)
add("ragepadLglow", core, simple=[(-0.1, 0.0, -0.4, -0.1, 0.0, 0.4, 0.8, 0.5)])
flipseg = lambda s: [(-a, b, c, -d, e, f, g, h) for a, b, c, d, e, f, g, h in s]
pad2 = chunk((-0.05, 0.26, -0.42), (0.4, 0.26, 0.18), 14, 0.1, 0.3) + chunk((-0.36, -0.02, -0.4), (0.24, 0.26, 0.16), 15, 0.1, 0.5) + chunk((-0.02, 0.4, 0), (0.56, 0.22, 0.56), 11, 0.3, 0.3) + chunk((-0.36, 0.14, 0), (0.42, 0.22, 0.52), 12, 0.1, 0.8) + horn((-0.4, 0.34, 0), unit3((-0.9, 0.8, 0.15)), (0.5, 0.7, 0), 0.6, 0.16, 0.25, 13)
add("ragepadR", mirrorx(pad2), "Stone", flipseg(seg[:1]))
add("ragepadRglow", mirrorx(ball3((-0.12, 0.12, 0), (0.42, 0.3, 0.46))), simple=[(0.1, 0.0, -0.4, 0.1, 0.0, 0.4, 0.7, 0.4)])
# наруч: плиты кругом предплечья, сустав локтя в нуле, кисть внизу
arm, seg = [], []
for k in range(3):
    for i in range(5):
        a = i / 5 * TAU + k * 0.6
        arm += chunk((cos(a) * 0.4, -0.12 - 0.27 * k, sin(a) * 0.42), (0.13, 0.15, 0.25), 20 + i + 7 * k, -a, 0.1, 5)
arm += horn((0.0, -0.05, 0.42), unit3((0, 0.55, 1)), (0, 1, 0), 0.62, 0.13, 0.35, 31) + horn((0.0, -0.4, 0.44), unit3((0, 0.4, 1)), (0, 1, 0), 0.42, 0.11, 0.3, 32)
add("ragearm1", arm, "Stone", [(0, 0, 0, 0, -0.75, 0, 1.0, 1.0)])
add("ragearm1glow", ball3((0, -0.44, 0), (0.42, 0.36, 0.44)), simple=[(0, -0.05, 0, 0, -0.72, 0, 0.9, 0.9)])
# корона из каменных рогов: растёт из висков назад и вверх, голова в нуле
crown = []
for s in (1, -1):
    crown += horn((0.58 * s, 0.2, 0.02), unit3((0.75 * s, 0.5, 0.35)), (-0.35 * s, 1, 0.1), 0.95, 0.17, 0.55, 41) + horn((0.5 * s, 0.42, 0.3), unit3((0.55 * s, 0.7, 0.7)), (-0.2 * s, 0.9, 0), 0.62, 0.13, 0.4, 42) + chunk((0.6 * s, 0.14, 0.04), (0.14, 0.24, 0.28), 43, 0, 0, 6)
add("ragecrown1", crown, "Stone", [(0.58, 0.2, 0, 1.0, 1.1, 0.4, 0.2, 0.2), (-0.58, 0.2, 0, -1.0, 1.1, 0.4, 0.2, 0.2)])


# трещины на груди, животе и лице: светящиеся ломаные. Плоскость XY, лицом в -Z
def zig(pts, w):
    path = []
    for j, p in enumerate(pts):
        a, b = pts[max(0, j - 1)], pts[min(len(pts) - 1, j + 1)]
        d = unit3((b[0] - a[0], b[1] - a[1], 0))
        path.append(((*p, 0), (-d[1], d[0], 0), (0, 0, 1)))
    return band(path, lambda v: w * (1 - 0.8 * abs(2 * v - 1) ** 1.5), lambda v: 0.02, lambda v: 1, tip=0)


cr = [([(0.0, 0.42), (-0.1, 0.22), (0.02, 0.05), (-0.08, -0.16), (0.03, -0.34), (-0.02, -0.6)], 0.035), ([(-0.1, 0.22), (-0.34, 0.3), (-0.46, 0.16), (-0.74, 0.24)], 0.028), ([(0.02, 0.05), (0.26, 0.16), (0.4, 0.02), (0.72, 0.12)], 0.028),
      ([(-0.08, -0.16), (-0.3, -0.12), (-0.42, -0.28), (-0.58, -0.24)], 0.024), ([(0.03, -0.34), (0.24, -0.28), (0.36, -0.44)], 0.022), ([(0.4, 0.02), (0.46, -0.16), (0.38, -0.24)], 0.018), ([(-0.46, 0.16), (-0.5, 0.0)], 0.018)]
tris, seg = [], []
for pts, w in cr:
    tris += zig(pts, w)
    seg.append((*pts[0], 0, *pts[-1], 0, w * 2, 0.03))
add("ragecracks1", [tuple(p[:3] for p in t) for t in tris], simple=seg)
# глаз: злой раскосый огонёк, внутренний угол ниже. Плоскость XY, ширина 1. рот: тёмная пасть и два ряда зубов
eye_ = [(-0.5, -0.16), (-0.1, -0.2), (0.35, 0.0), (0.5, 0.2), (0.1, 0.18), (-0.35, 0.06)]
add("rageeye1", skin([[(x, y, 0.08) for x, y in eye_], [(x, y, -0.08) for x, y in eye_]]), simple=[(-0.45, -0.06, 0, 0.45, 0.1, 0, 0.12, 0.1)])
gape = [(cos(i / 14 * TAU) * 0.5 * (1.0 + 0.1 * abs(sin(i / 14 * TAU))), sin(i / 14 * TAU) * 0.5) for i in range(14)]
add("ragemouth1", skin([[(x, y, 0.1) for x, y in gape], [(x, y, -0.05) for x, y in gape]]), simple=[(-0.4, 0, 0, 0.4, 0, 0, 0.9, 0.1)])
tris, seg = [], []
for i in range(6):
    x, w = -0.36 + i * 0.144, 0.066
    h = 0.3 if i in (1, 4) else 0.2
    q = [(x - w, 0.0), (x + w, 0.0), (x + w * 0.8, -h), (x - w * 0.8, -h)]
    tris += skin([[(a, b, 0.04) for a, b in q], [(a, b, -0.05) for a, b in q]])
add("rageteeth1", tris, simple=[(-0.42, -0.1, 0, 0.42, -0.1, 0, 0.2, 0.08)])
flush("FxRageStoneMesh", "каменная броня пробуждения Korrag, трещины, глаза, пасть", paints=RAGE)


# РАВНИНА: битая земля, горы, руины. Красятся тёмным прямо в игре
rnd, tris, seg = random.Random(64), [], []
N, RR = 26, (0.0, 0.07, 0.15, 0.25, 0.38, 0.55, 0.76, 1.0)
pt = [[(RR[k] * (1 + (rnd.uniform(-0.1, 0.1) if k else 0)), (i + (0.5 if k % 2 else 0) + rnd.uniform(-0.3, 0.3)) / N * TAU) for i in range(N)] for k in range(8)]
for k in range(7):
    step = 4 if k < 1 else 2 if k < 4 else 1
    for i in range(0, N if step < 4 else N - 1, step):
        j = (i + step) % N
        q = [pt[k][i], pt[k][j], pt[k + 1][j], pt[k + 1][i]] if k else [pt[1][i], pt[1][min(i + 4, N - 1) if i + 4 < N else 0], (0, 0)]
        p = [(cos(a) * r, sin(a) * r) for r, a in q]
        cx, cz = sum(x for x, _ in p) / len(p), sum(z for _, z in p) / len(p)
        gap = 1 - 0.07 / (0.6 + k * 0.5)
        y, t = rnd.uniform(-0.004, 0.006) * (1 + k * 0.5), rnd.uniform(0.25, 0.95)
        top = [(cx + (x - cx) * gap, y + rnd.uniform(-0.002, 0.003) * k, cz + (z - cz) * gap, t) for x, z in p]
        low = [(cx + (x - cx) * (gap + 0.02), -0.03, cz + (z - cz) * (gap + 0.02), 0.0) for x, z in p]
        tris += skin([low, top])
add("rageland1", tris, "Stone", [(-0.9, -0.01, 0, 0.9, -0.01, 0, 1.8, 0.02)])
for k, (seed, m) in enumerate(((2, 20), (9, 16)), 1):               # гряда гор: длина 1 по X, высота до 0.3
    rnd, rows = random.Random(seed), []
    for i in range(m + 1):
        x = i / m - 0.5
        h = 0.3 * (0.25 + 0.75 * abs(sin(i * 1.9 + seed) * sin(i * 0.7 + seed * 2))) * (1 - abs(2 * x) ** 4) * rnd.uniform(0.75, 1.1) + 0.01
        d = 0.09 + h * 0.25
        rows.append([(x, -0.03, d, 0.0), (x + rnd.uniform(-0.01, 0.01), h * 0.45, d * 0.5, 0.25), (x + rnd.uniform(-0.015, 0.015), h, rnd.uniform(-0.02, 0.02), 0.6), (x + rnd.uniform(-0.01, 0.01), h * 0.4, -d * 0.55, rnd.uniform(0.3, 0.8)), (x, -0.03, -d, 0.1)])
    add(f"ragehill{k}", skin(rows), "Stone", [(-0.45, 0.05, 0, 0.45, 0.05, 0, 0.14, 0.16)])
# руины башни: обломанный столб с проломом и осыпь. Высота 1
tow = []
for i, (x, w, h, t) in enumerate(((-0.17, 0.2, 1.0, 0.03), (0.14, 0.22, 0.72, -0.05), (0.0, 0.3, 0.42, 0.0), (0.42, 0.18, 0.5, 0.1), (0.7, 0.16, 0.24, 0.2), (-0.45, 0.2, 0.2, -0.15))):
    rows, rn = [], random.Random(90 + i)
    for y in (-0.05, 0.3, 0.62, 0.86, 1.0):
        k = 1 - 0.18 * y + rn.uniform(-0.07, 0.07)
        rows.append([(x + t * y * h + sx * w / 2 * k * rn.uniform(0.9, 1.1), y * h + (rn.uniform(-0.12, 0.05) if y == 1.0 else 0), sz * w / 2 * k * rn.uniform(0.9, 1.1), 0.2 + 0.45 * y) for sx, sz in ((-1, -1), (0.1, -1.1), (1, -1), (1.1, 0), (1, 1), (0, 1.1), (-1, 1))])
    tow += skin(rows)
add("ragetower1", tow, "Stone", [(-0.17, 0, 0, -0.14, 1, 0, 0.2, 0.2), (0.14, 0, 0, 0.1, 0.72, 0, 0.22, 0.22), (0.42, 0, 0, 0.47, 0.5, 0, 0.18, 0.18)])
flush("FxRageLandMesh", "равнина пробуждения Korrag: земля, горы, руины", paints=RAGE)
