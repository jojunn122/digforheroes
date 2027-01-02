#!/usr/bin/env python3
"""ФОРМЫ SEISMIC DEVASTATION: трещины пространства, стекло, сфера, плиты земли, камни. Один источник и для Blender (scene.py), и для игры.
python forms.py -> src/shared/FxQuakeAir, FxQuakeShell, FxQuakeLand, FxQuakeFar + Mesh.luau. Середины плит лежат в таблице plates у FxQuakeLandMesh.
Оси сразу как в Roblox: X вправо, Y вверх, вперёд это -Z. Единица: у плоских трещин и сферы радиус 10, у плит один стад = 0.1. Нужны numpy и scipy."""
import math, random, sys
from pathlib import Path
import numpy as np
from scipy.spatial import ConvexHull, SphericalVoronoi, Voronoi
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/model")); sys.dont_write_bytecode = True
from pack import FLAT, write  # noqa: E402
TAU, V = math.tau, lambda *a: np.array(a, float)
unit = lambda v: v / max(1e-9, np.linalg.norm(v))
FORMS, LINES = {}, {}  # имя -> [((x,y,z,тень) * 3)]; имя -> отрезки для игры без Mesh API


def add(name, tris, lines=()):
    FORMS.setdefault(name, []).extend(tris)
    LINES.setdefault(name, []).extend(lines)


def strip(pts, wid, side_of, thick=.5):
    """рваная трещина: трёхгранная, к концам сходит в остриё. side_of(i): куда смотрит её ширина"""
    rows = []
    for i, p in enumerate(pts):
        go = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
        n = unit(side_of(i)); s = unit(np.cross(go, n)); n = np.cross(s, go); w = wid[i]
        rows.append([p + s * w, p + n * w * thick, p - s * w])
    out = [(rows[0][0], rows[0][1], rows[0][2]), (rows[-1][0], rows[-1][2], rows[-1][1])]
    for a, b in zip(rows, rows[1:]):
        for j in range(3):
            k = (j + 1) % 3
            out += [(a[j], b[j], b[k]), (a[j], b[k], a[k])]
    vol = sum(np.dot(x, np.cross(y, z)) for x, y, z in [[q - pts[0] for q in t] for t in out])
    if vol < 0:
        out = [t[::-1] for t in out]
    return [tuple((*map(float, q), 1.0) for q in t) for t in out]


def bars(pts, wid, step=2, thick=.5):
    ids = list(range(0, len(pts) - 1, step)) + [len(pts) - 1]
    return [(*pts[a], *pts[b], (wid[a] + wid[b]), (wid[a] + wid[b]) * thick) for a, b in zip(ids, ids[1:])]


def jag(a, b, n, amp, rnd, normal=None):
    """ломаная от a до b: n изломов, разной длины и в разные стороны"""
    d = b - a; L = np.linalg.norm(d)
    x = unit(np.cross(d, normal if normal is not None else V(0, 0, 1)))
    us = sorted([0, 1] + [min(.95, max(.05, (i + rnd.uniform(.2, .8)) / n)) for i in range(n)])
    return [a + d * u + x * (0 if u in (0, 1) else rnd.choice((-1, 1)) * rnd.uniform(.35, 1) * amp * L) for u in us]


# ------------------------------------------------------------------ ТРЕЩИНА ПРОСТРАНСТВА: плоскость XY, удар идёт в -Z, середина продавлена вперёд
def bend(p):
    r = math.hypot(p[0], p[1]) / 10
    return V(p[0], p[1], -3.2 * (1 - min(1, r)) ** 2.2)


def web(tag, seed, spokes):
    rnd = random.Random(seed)
    R = [0, 1.3, 2.9, 4.7, 6.7, 8.7, 10.6]
    arms = []
    for i in range(spokes):
        a = (i + rnd.uniform(-.3, .3)) / spokes * TAU
        last = 6 if i % 3 == 0 else 5 if i % 3 == 1 else 4
        row, ang = [V(0, 0, 0)], a
        for k in range(1, 7):
            ang += rnd.uniform(-.14, .14) * (1 if k > 1 else .3)
            r = R[k] * rnd.uniform(.9, 1.1)
            row.append(V(math.cos(ang) * r, math.sin(ang) * r, 0))
        arms.append((row, last))
    ring = lambda p: 1 if math.hypot(p[0], p[1]) < 3.4 else 2 if math.hypot(p[0], p[1]) < 7 else 3
    wide = lambda p, k: k * (.075 * (1 - min(1, math.hypot(p[0], p[1]) / 11)) ** 1.2 + .019)  # тонкие, как в стекле: толстые владелец принимал за молнии

    def crack(name, pts, k, end=True):
        pts = [bend(p) for p in pts]
        w = [wide(p, k) for p in pts]
        if end:
            w[-1] *= .12
        add(name, strip(pts, w, lambda i: V(0, 0, 1)), bars(pts, w))
    for row, last in arms:
        for k in range(last):
            seg = jag(row[k], row[k + 1], 2 if k else 1, .10, rnd)
            crack(f"q{tag}a{ring(row[k + 1])}", seg, 1, k == last - 1)
            if k >= 1:  # ветки: уходят вбок под острым углом, у каждой своя веточка
                for side in ((-1, 1) if rnd.random() < .45 else (rnd.choice((-1, 1)),)):
                    d = unit(row[k + 1] - row[k]); a = side * rnd.uniform(.4, .8)
                    d = V(d[0] * math.cos(a) - d[1] * math.sin(a), d[0] * math.sin(a) + d[1] * math.cos(a), 0)
                    o = seg[len(seg) // 2]; L = rnd.uniform(.9, 2.3) * (.6 + k * .2)
                    tw = jag(o, o + d * L, 2, .12, rnd)
                    crack(f"q{tag}b{min(2, ring(o))}", tw, .5)
    panes = []
    for i in range(spokes):  # поперечные: связывают соседние лучи, не все
        (a, la), (b, lb) = arms[i], arms[(i + 1) % spokes]
        links = {}
        for k in range(1, min(la, lb) + 1):
            if k > 1 and rnd.random() < .16:
                continue
            mid = (a[k] + b[k]) / 2 * rnd.uniform(.86, 1.06)
            seg = jag(a[k], mid, 1, .08, rnd)[:-1] + jag(mid, b[k], 1, .08, rnd)
            links[k] = seg
            crack(f"q{tag}b{min(2, ring(a[k]))}", seg, .42, False)
        ks = sorted(links)
        for p, q in zip(ks, ks[1:]):  # многоугольник между ними: кусок стекла
            poly = links[p] + [a_ for a_ in b[p + 1:q]] + links[q][::-1] + [a_ for a_ in a[p + 1:q]][::-1]
            panes.append(poly)
    return panes


def pane(name, poly, k=.96, thick=.05):
    c = sum(poly) / len(poly)
    # БЛИК: косые полосы света поперёк куска, как на настоящем стекле. Все блики одной формой, на телефоне это одна деталь
    flat = [V(p[0], p[1], 0) for p in poly]
    far = [float(np.dot(p - V(c[0], c[1], 0), unit(V(1, -.55, 0)))) for p in flat]
    for u, w in ((.30, .10), (.47, .035)):
        lo = min(far) + (max(far) - min(far)) * u; band = flat
        for s_, lim in ((1, lo), (-1, -(lo + (max(far) - min(far)) * w))):  # режем кусок двумя косыми линиями
            d = lambda p: s_ * float(np.dot(p - V(c[0], c[1], 0), unit(V(1, -.55, 0)))) - lim
            cut = []
            for a, b in zip(band, band[1:] + band[:1]):
                da, db = d(a), d(b)
                if da >= 0:
                    cut.append(a)
                if da * db < 0:
                    cut.append(a + (b - a) * da / (da - db))
            band = cut
        if len(band) >= 3:
            mid = sum(band) / len(band)
            band = [bend(mid + (p - mid) * .9) + V(0, 0, .09) for p in band]
            for a, b in zip(band[1:], band[2:]):
                t = (band[0], a, b)
                if np.cross(a - band[0], b - band[0])[2] < 0:
                    t = t[::-1]
                add("qglint", [tuple((*map(float, q), 1.0) for q in t), tuple((*map(float, q - V(0, 0, .2)), 1.0) for q in t[::-1])])
    top = [bend(c + (p - c) * k) for p in poly]; m = bend(c)
    up = V(0, 0, thick)
    out = []
    n = len(top)
    for i in range(n):
        a, b = top[i], top[(i + 1) % n]
        out += [(m + up, a + up, b + up), (m - up, b - up, a - up), (a + up, a - up, b - up), (a + up, b - up, b + up)]
    area = sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(top, top[1:] + top[:1]))
    if area < 0:
        out = [t[::-1] for t in out]
    add(name, [tuple((*map(float, q), 1.0) for q in t) for t in out])


PA = web("A", 5, 12)
PA = sorted(PA, key=lambda p: np.linalg.norm(sum(p) / len(p)))
PANES = PA[:36]
for i, p in enumerate(PANES):
    pane(f"qpane{i + 1}", p)

# ------------------------------------------------------------------ СФЕРА, радиус 10
for i, (a, b) in enumerate(((9.86, 10.0), (9.45, 9.86), (8.75, 9.45), (7.7, 8.75), (6.2, 7.7))):  # край, смотрит в +Z, игра держит его лицом к камере: снаружи белый, внутрь тает
    tri, N = [], 60
    for j in range(N):
        p, q = [(math.cos(t), math.sin(t)) for t in (j / N * TAU, (j + 1) / N * TAU)]
        f = lambda v, r, z: (v[0] * r, v[1] * r, z, 1.0)
        tri += [(f(p, a, 0), f(p, b, 0), f(q, b, 0)), (f(p, a, 0), f(q, b, 0), f(q, a, 0))]
    add(f"qrim{i + 1}", tri)


def ball_dirs(n, seed):
    r = random.Random(seed); out = []
    for i in range(n):
        y = 1 - 2 * (i + .5) / n; a = i * 2.39996 + r.uniform(-.25, .25); w = math.sqrt(1 - y * y)
        out.append(unit(V(math.cos(a) * w, y, math.sin(a) * w) + V(*[r.uniform(-.12, .12) for _ in range(3)])))
    return out


def core(name, seed, n):  # напряжение внутри: от кулака к стенке, с изломами и ветками
    rnd = random.Random(seed)
    for d in ball_dirs(n, seed):
        x = unit(np.cross(d, V(.3, 1, .2))); y = np.cross(d, x)
        pts, L = [], rnd.uniform(.72, 1.0) * 9.7
        m = 6
        for i in range(m + 1):
            u = i / m; e = (0 if i in (0, m) else 1) * .11 * L
            pts.append(d * (2.4 + (L - 2.4) * u) + x * rnd.uniform(-e, e) + y * rnd.uniform(-e, e))
        w = [.16 * (1 - .78 * i / m) * rnd.uniform(.7, 1.25) for i in range(m + 1)]; w[-1] = .012; w[0] *= .4
        add(name, strip(pts, w, lambda i: y, .8), bars(pts, w, 2, .8))
        for q in (2, 4):
            if rnd.random() < .7:
                o = pts[q]; g = unit(d * .7 + x * rnd.uniform(-1, 1) + y * rnd.uniform(-1, 1)); l = min(rnd.uniform(1.6, 3.6), 9.8 - np.linalg.norm(o))
                if l > .6:
                    tw = [o, o + g * l * .5 + x * rnd.uniform(-.3, .3), o + g * l]
                    ww = [.085, .055, .008]
                    add(name, strip(tw, ww, lambda i: y, .8), bars(tw, ww, 1, .8))


for i in range(3):
    core(f"qcore{i + 1}", 40 + i, 11)


def arcs(name, seed, n):  # трещины по самой стенке шара
    rnd = random.Random(seed)
    for d in ball_dirs(n, seed):
        x = unit(np.cross(d, V(rnd.uniform(-1, 1), rnd.uniform(-1, 1), .4))); y = np.cross(d, x)
        L, m = rnd.uniform(.5, 1.0), 6
        pts = []
        for i in range(m + 1):
            u = (i / m - .5) * L
            pts.append(unit(d + x * u + y * (rnd.uniform(-.09, .09) if 0 < i < m else 0)) * 10.02)
        w = [.11 * math.sin(math.pi * (.06 + .88 * i / m)) for i in range(m + 1)]
        add(name, strip(pts, w, lambda i, p=pts: p[i], .3), bars(pts, w, 2, .3))
        o = pts[3]; g = unit(y * rnd.choice((-1, 1)) + x * rnd.uniform(.3, .9))
        tw = [o, unit(o / 10 + g * .13 + x * .03) * 10.02, unit(o / 10 + g * .27) * 10.02]
        add(name, strip(tw, [.07, .045, .008], lambda i, p=tw: p[i], .3), bars(tw, [.07, .045, .008], 1, .3))


for i in range(3):
    arcs(f"qskin{i + 1}", 60 + i, 7)


def sphere(name, seed, n, lose, fat):  # сеть трещин по всей сфере: оболочка взрыва
    rnd = random.Random(seed)
    sv = SphericalVoronoi(np.array(ball_dirs(n, seed)), 1); sv.sort_vertices_of_regions()
    seen = set()
    for reg in sv.regions:
        for a, b in zip(reg, reg[1:] + reg[:1]):
            key = (min(a, b), max(a, b))
            if key in seen:
                continue
            seen.add(key)
            p, q = sv.vertices[a], sv.vertices[b]; L = np.linalg.norm(p - q)
            if L < .03 or rnd.random() < lose:
                continue
            nrm = unit(p + q); y = np.cross(nrm, unit(q - p)); m = 3
            pts = [unit(p + (q - p) * i / m + y * (rnd.uniform(-.13, .13) * L if 0 < i < m else 0)) * 10 for i in range(m + 1)]
            k = fat * rnd.choice((1, 1, .55, .35))
            w = [k * rnd.uniform(.75, 1.2) for _ in pts]
            add(name, strip(pts, w, lambda i, z=pts: z[i], .35), bars(pts, w, 3, .35))


sphere("qnet1", 7, 44, .12, .055)
sphere("qnet2", 19, 64, .30, .04)


def shells():  # куски оболочки: треть сферы, игра ставит её трижды
    s = []
    rnd = random.Random(3)
    for y, n in ((.9, 1), (.55, 2), (.1, 3), (-.35, 3)):
        for i in range(n):
            a = (i + .5 * (n % 2) + rnd.uniform(-.15, .15)) / n * TAU / 3; w = math.sqrt(1 - y * y)
            s.append((math.cos(a) * w, y + rnd.uniform(-.06, .06), math.sin(a) * w))
    full = []
    for t in range(3):
        c, e = math.cos(t * TAU / 3), math.sin(t * TAU / 3)
        full += [unit(V(x * c - z * e, y, x * e + z * c)) for x, y, z in s]
    sv = SphericalVoronoi(np.array(full), 1); sv.sort_vertices_of_regions()
    for i in range(len(s)):
        poly = [sv.vertices[j] for j in sv.regions[i]]; c = unit(sum(poly))
        fine = []
        for a, b in zip(poly, poly[1:] + poly[:1]):
            fine += [a, unit(a + b)]
        edge = [unit(c + (p - c) * .93) * 10 for p in fine]; mid = [unit(c + (p - c) * .5) * 10 for p in fine]; m = c * 10
        n, out = len(edge), []
        for j in range(n):
            k = (j + 1) % n
            for s_, r in ((1, 1.0), (-1, .99)):
                t = [(m * r, mid[j] * r, mid[k] * r), (mid[j] * r, edge[j] * r, edge[k] * r), (mid[j] * r, edge[k] * r, mid[k] * r)]
                good = np.dot(np.cross(t[0][1] - t[0][0], t[0][2] - t[0][0]), m) * s_ > 0
                out += t if good else [x[::-1] for x in t]
        add(f"qshell{i + 1}", [tuple((*map(float, q), 1.0) for q in t) for t in out])
    return len(s)


SHELLS = shells()

# ------------------------------------------------------------------ ПЛИТЫ: разбиение Вороного с тройной симметрией, 1 = 10 стадов, верх на нуле
AIR = list(FORMS)
ZONES = ((0, 20, 8.0), (20, 50, 12.5), (50, 100, 20.0), (100, 150, 26.0))  # от, до, поперечник куска в стадах
PLATES = []


def plates(seed=11):
    rnd = random.Random(seed)
    pts = []
    for lo, hi, size in ZONES:
        n = round(math.pi * (hi * hi - lo * lo) / (size * size * .9) / 3)
        for _ in range(n * 400):
            if sum(1 for p in pts if p[2] == size) >= n:
                break
            r, a = math.sqrt(rnd.uniform(max(lo, 3.2) ** 2, hi * hi)), rnd.uniform(0, TAU / 3)
            q = V(math.cos(a) * r, math.sin(a) * r)
            far = min((np.linalg.norm(q - rot(p[:2], t)) / ((p[2] + size) / 2) for p in pts for t in range(3)), default=9)
            far = min(far, np.linalg.norm(q - rot(q, 1)) / size)
            if far > .72:
                pts.append((*q, size))
    n = len(pts)
    full = [rot(p[:2], t) for t in range(3) for p in pts]
    rim = [V(math.cos(i / 44 * TAU) * 172, math.sin(i / 44 * TAU) * 172) for i in range(45) if i < 45]
    rim = [V(math.cos(a) * 170, math.sin(a) * 170) for a in np.arange(0, TAU - 1e-6, TAU / 45)]
    vo = Voronoi(np.array(full + rim))

    def edge(a, b):  # общий рваный край: одинаковый с обеих сторон и во всех трёх поворотах
        fore = np.linalg.norm(a) < np.linalg.norm(b)
        p, q = (a, b) if fore else (b, a)
        r = random.Random(round(np.linalg.norm(p) * 50) * 7919 + round(np.linalg.norm(q) * 50))
        L = np.linalg.norm(q - p); m = max(1, round(L / 5)); y = V(-(q - p)[1], (q - p)[0]) / max(L, 1e-6)
        row = [p] + [p + (q - p) * ((i + r.uniform(.25, .75)) / m) + y * r.uniform(-1, 1) * min(1.5, L * .12) for i in range(m)] + [q]
        return row if fore else row[::-1]
    for i in range(n):
        reg = vo.regions[vo.point_region[i]]
        poly = [vo.vertices[j] for j in reg]
        if sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(poly, poly[1:] + poly[:1])) < 0:
            poly = poly[::-1]
        line = []
        for a, b in zip(poly, poly[1:] + poly[:1]):
            line += edge(a, b)[:-1]
        c = sum(line) / len(line)
        size = pts[i][2]
        thick = (3.4 if size < 9 else 5.2 if size < 14 else 7.4 if size < 21 else 9) * rnd.uniform(.8, 1.25)
        r = random.Random(900 + i)
        lean = V(r.uniform(-1, 1), r.uniform(-1, 1)) * size * .10
        rows = [(.975, -.16, .9, .1), (.985, -1.0, .55, .8), (.90, -thick * .55, .38, 1.5), (.60, -thick, .18, 1.6)]
        ring = [[(c + (p - c) * .955, 0, 1.0) for p in line]]
        for k, y, sh, wob in rows:
            ring.append([(c + (p - c) * (k + ((-.055 if (j_ + int(k * 20)) % 2 else .05) + r.uniform(-.03, .03)) * wob) + lean * (-y / thick) ** 2, y * (1 + .22 * wob * r.uniform(-.6, .6)), max(0, min(1, sh + r.uniform(-.1, .1)))) for j_, p in enumerate(line)])
        P = lambda q: (float(q[0][0]) / 10, float(q[1]) / 10, float(q[0][1]) / 10, q[2])
        out, m = [], len(line)
        top, low = (c, 0, .96), (c + lean, -thick * 1.08, .1)
        for j in range(m):
            k = (j + 1) % m
            out.append((P(top), P(ring[0][k]), P(ring[0][j])))
            for a, b in zip(ring, ring[1:]):
                out += [(P(a[j]), P(a[k]), P(b[k])), (P(a[j]), P(b[k]), P(b[j]))]
            out.append((P(low), P(ring[-1][j]), P(ring[-1][k])))
        vol = sum(np.dot(V(*a[:3]), np.cross(V(*b[:3]), V(*d[:3]))) for a, b, d in out)
        if vol < 0:
            out = [t[::-1] for t in out]
        w = float(np.mean([np.linalg.norm(p - c) for p in line]))
        # без Mesh API плита это два бруска накрест
        x, z = c / 10
        add(f"qplate{i + 1}", out, [(x - w * .088, -thick * .05, z, x + w * .088, -thick * .05, z, w * .125, thick * .1), (x, -thick * .052, z - w * .088, x, -thick * .052, z + w * .088, w * .125, thick * .098)])
        PLATES.append([float(c[0]), float(c[1]), w, thick, 0])
    # соседние крупные куски до третьего толчка едут одной плитой
    g = 0
    for i in range(n):
        if PLATES[i][4]:
            continue
        g += 1; PLATES[i][4] = g
        if pts[i][2] < 12:
            continue
        mates = sorted((np.linalg.norm(V(*PLATES[i][:2]) - V(*PLATES[j][:2])), j) for j in range(n) if not PLATES[j][4] and pts[j][2] == pts[i][2])
        for d, j in mates[:rnd.choice((1, 1, 2))]:
            if d < pts[i][2] * 1.35:
                PLATES[j][4] = g


def rot(p, t):
    c, s = math.cos(t * TAU / 3), math.sin(t * TAU / 3)
    return V(p[0] * c - p[1] * s, p[0] * s + p[1] * c)


plates()


def rock(name, seed, sx, sy, sz):  # глыба с острыми сколами: мало точек, грани крупные
    r = random.Random(seed)
    pts = []
    for d in ball_dirs(13, seed):
        k = r.uniform(.78, 1.08)
        pts.append(V(d[0] * sx, d[1] * sy, d[2] * sz) * k * .5)
    for i in range(3):
        pts.append(V(r.choice((-1, 1)) * sx * .5, r.uniform(-.3, .5) * sy, r.uniform(-.5, .5) * sz))
    h = ConvexHull(np.array(pts)); out = []
    for s, eq in zip(h.simplices, h.equations):
        a, b, c = (pts[i] for i in s)
        if np.dot(np.cross(b - a, c - a), eq[:3]) < 0:
            b, c = c, b
        sh = .55 + .4 * eq[1] + r.uniform(-.06, .06)
        out.append(tuple((*map(float, q), max(0, min(1, sh))) for q in (a, b, c)))
    add(name, out, [(0, 0, -sz * .45, 0, 0, sz * .45, sx * .8, sy * .8)])


for i, q in enumerate(((1, .8, .9), (.75, 1.15, .7), (1.25, .55, .95), (1.1, .38, .8), (.6, .9, 1.3), (1.35, .3, 1.0))):
    rock(f"qrock{i + 1}", 71 + i, *q)


def fissure(k, seed):  # разлом в земле, длина 10 вдоль -Z: тёмная щель и свет в глубине
    rnd = random.Random(seed)
    main = jag(V(0, 0, 0), V(rnd.uniform(-.8, .8), 0, -10), 9, .05, rnd, V(0, 1, 0))
    for name, fat, y in ((f"qrift{k}", 1.0, 0), (f"qriftin{k}", .30, .035)):
        rr = random.Random(seed + 1)
        w = [fat * (.46 * (1 - i / (len(main) - 1)) ** .7 + .05) * rr.uniform(.65, 1.3) for i in range(len(main))]; w[-1] = .01
        p = [q + V(0, y, 0) for q in main]
        add(name, strip(p, w, lambda i: V(0, 1, 0), .12), bars(p, w, 2, .12))
        for i in (2, 4, 6, 8):
            d = unit(main[i + 1] - main[i]); a = rr.choice((-1, 1)) * rr.uniform(.5, .95)
            g = V(d[0] * math.cos(a) - d[2] * math.sin(a), 0, d[0] * math.sin(a) + d[2] * math.cos(a)); L = rr.uniform(1.2, 2.8)
            tw = [q + V(0, y, 0) for q in jag(main[i], main[i] + g * L, 3, .1, rr, V(0, 1, 0))]
            ww = [fat * .2 * (1 - j / (len(tw) - 1)) + .01 for j in range(len(tw))]
            add(name, strip(tw, ww, lambda i: V(0, 1, 0), .12), bars(tw, ww, 2, .12))


for i in range(3):
    fissure(i + 1, 130 + i)


def band(name, n=72):  # стена волны давления: кольцо радиуса 10, высота 1, верх чуть волнистый. Игра ставит несколько разной высоты, и край тает сам
    f = lambda q, top: (math.cos(q / n * TAU) * 10, (1 + .07 * math.sin(q / n * TAU * 7) + .05 * math.sin(q / n * TAU * 17 + 1)) if top else 0, math.sin(q / n * TAU) * 10, 1.0)
    add(name, [t for i in range(n) for a, b, c, d in [(f(i, 0), f(i + 1, 0), f(i + 1, 1), f(i, 1))] for t in ((a, b, c), (a, c, d), (a, c, b), (a, d, c))])


band("qband")
LAND = [n for n in FORMS if n not in AIR]


def solid(tris):
    return [t for t in tris if np.linalg.norm(np.cross(V(*t[1][:3]) - V(*t[0][:3]), V(*t[2][:3]) - V(*t[0][:3]))) > 1e-7]


def save(file, names, about, paints, paint, more=""):
    shells, joints = [], {}
    num = lambda v: ", ".join(f"{c:.3f}".rstrip("0").rstrip(".") if abs(c) > 5e-4 else "0" for c in v)
    for n in names:
        joints[n] = ((0, 0, 0), FLAT, (0, 0, 0))
        own = paint(n)
        for t in solid(FORMS[n]):
            shells.append((n, "gem" if own == "One" else "matte", own, [(-p[0], p[2], p[1], p[3]) for p in t]))
    rows = "\n".join(f"\t{n} = {{ {', '.join('{ ' + num(s) + ' }' for s in LINES[n])} }}," for n in names)
    head = f"-- ФОРМЫ SEISMIC DEVASTATION (Hodrek, Q): {about}. Файл пишет seismic/blender/forms.py, руками не править.\n-- {{pieces}} форм, {{tris}} треугольников. Собирает их MeshKit, рисует client/Seismic"
    pieces, tris, size = write(ROOT / f"src/shared/{file}.luau", head, shells, joints, paints, f"bones = {{\n{rows}\n}}," + more)
    print(f"{file}: {pieces} форм, {tris} треугольников, {size // 1000} КБ")
    assert size < 195000, size


if __name__ == "__main__":
    one = {"One": ("FFFFFF", "FFFFFF")}
    both = {**one, "Stone": ("FFFFFF", "2E2B30")}
    kind = lambda n: "One" if n.startswith(("qrift", "qband")) or n in AIR else "Stone"
    shell = [n for n in AIR if n.startswith(("qnet", "qshell"))]
    flat = [n for n in LAND if n.startswith("qplate")]
    save("FxQuakeAirMesh", [n for n in AIR if n not in shell], "разбитый воздух, стекло и сфера", one, kind)
    save("FxQuakeShellMesh", shell + [n for n in LAND if n not in flat], "оболочка взрыва, глыбы и разломы", both, kind)
    table = "\n-- плиты: x, z (от эпицентра, стады), поперечник, толщина, номер большой плиты. Их треть круга, игра ставит три раза по кругу\nplates = {\n" + "\n".join("\t{ " + ", ".join(f"{c:.2f}".rstrip("0").rstrip(".") for c in p) + " }," for p in PLATES) + "\n},"
    half = len(flat) * 11 // 20
    save("FxQuakeLandMesh", flat[:half], "плиты земли у эпицентра", both, kind, table)
    save("FxQuakeFarMesh", flat[half:], "плиты земли дальше от эпицентра", both, kind)
    print("плит в трети:", len(PLATES), "кусков оболочки:", SHELLS, "стёкол:", len(PANES))
