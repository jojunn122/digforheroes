#!/usr/bin/env python3
"""ЗЕМЛЯ WORLD SPLITTER: плиты, стены каньона, шов. Один источник и для Blender (scene.py), и для игры.
python forms.py -> src/shared/FxSplitNear, FxSplitFar, FxSplitWall + Mesh.luau. Таблица plates лежит у FxSplitNearMesh.
Земля нарезана кусками длиной LONG вдоль трещины, край куска подходит к началу такого же: игра ставит их друг за другом, сколько нужно.
Оси как в Roblox: X вправо, Y вверх, трещина бежит в -Z. Единица формы 10 стадов. Нужны numpy и scipy."""
import math, random, sys
from pathlib import Path
import numpy as np
from scipy.spatial import Voronoi
ROOT = Path(__file__).resolve().parents[2]
src = (ROOT / "seismic/blender/forms.py").read_text()
NS = {"__file__": str(ROOT / "seismic/blender/forms.py"), "__name__": "quake_forms"}
head = src[:src.index("# ------------------------------------------------------------------ ТРЕЩИНА ПРОСТРАНСТВА")]
exec(compile(head, "seismic/blender/forms.py", "exec"), NS)
V, unit, strip, bars, jag, write, FLAT = (NS[k] for k in ("V", "unit", "strip", "bars", "jag", "write", "FLAT"))
FORMS, LINES, PLATES = {}, {}, []
LONG, HALF, DEEP = 72.0, 23.0, 65.0  # длина куска, половина ширины каньона, глубина


def add(name, tris, lines=()):
    FORMS.setdefault(name, []).extend(tris); LINES.setdefault(name, []).extend(lines)


def chip(tri, r, amp=.10):
    """грань камня: у каждого треугольника свой тон, тогда и нормали у соседей не сглаживаются, скол остаётся сколом"""
    k = max(0, min(1, sum(p[3] for p in tri) / 3 + r.uniform(-amp, amp)))
    return tuple((*p[:3], k) for p in tri)


def seam(s):  # где проходит главная трещина: прямая с изломами, на краях куска ноль
    k = s / LONG * math.tau
    return 1.9 * math.sin(k * 2) + 1.3 * math.sin(k * 5) + .7 * (math.sin(k * 11 + 1) - math.sin(1))


def plates(seed=5):
    rnd = random.Random(seed)
    pts = []  # x, s, размер
    far = lambda q, size: min((math.hypot(q[0] - p[0], (q[1] - p[1] + LONG / 2) % LONG - LONG / 2) / ((p[2] + size) / 2) for p in pts), default=9)
    n = 9
    for i in range(n):  # пары по обе стороны шва: граница между ними и есть трещина
        s = (i + .5 + rnd.uniform(-.28, .28)) / n * LONG; w = rnd.uniform(3.0, 4.3)
        pts += [(seam(s) - w, s, 7.4), (seam(s) + w, s, 7.4)]
    for lo, hi, size, many in ((8, 22, 11.5, 11), (23, 45, 21, 5)):
        for side in (-1, 1):
            got = 0
            for _ in range(6000):
                if got >= many:
                    break
                q = (side * rnd.uniform(lo + size * .28, hi - size * .24), rnd.uniform(0, LONG))
                if far(q, size) > .70:
                    pts.append((*q, size)); got += 1
    rim = [(side * (55 + 2.5 * math.sin(i * 2.3 + side)), (i + .5) / 6 * LONG, 0) for side in (-1, 1) for i in range(6)]
    all_ = [(x, s + d * LONG) for d in (0, -1, 1) for x, s, _ in pts + rim]
    vo = Voronoi(np.array(all_))

    def edge(a, b):  # общий рваный край: одинаковый с обеих сторон и у соседнего куска
        fore = (round(a[0], 3), round(a[1] % LONG, 3)) < (round(b[0], 3), round(b[1] % LONG, 3))
        p, q = (a, b) if fore else (b, a)
        r = random.Random(round(p[0] * 40) * 7919 + round(q[0] * 40) * 31 + round((p[1] % LONG) * 40) % 9973)
        L = np.linalg.norm(q - p); m = max(1, round(L / 4.5)); y = V(-(q - p)[1], (q - p)[0]) / max(L, 1e-6)
        row = [p] + [p + (q - p) * ((i + r.uniform(.25, .75)) / m) + y * r.uniform(-1, 1) * min(2.0, L * .15) for i in range(m)] + [q]
        return row if fore else row[::-1]
    rows = []
    for (i, j), ridge in zip(vo.ridge_points, vo.ridge_vertices):  # шов: рёбра между левой и правой стороной
        a, b = all_[i], all_[j]
        if -1 not in ridge and len(pts) + len(rim) > min(i, j) and abs(a[0] - seam(a[1])) < 5 and abs(b[0] - seam(b[1])) < 5 and (a[0] < seam(a[1])) != (b[0] < seam(b[1])):
            p, q = vo.vertices[ridge[0]], vo.vertices[ridge[1]]
            if 0 <= (p[1] + q[1]) / 2 < LONG:
                rows.append(edge(p, q) if p[1] < q[1] else edge(q, p))
    rows.sort(key=lambda r: (r[0][1] + r[-1][1]) / 2)
    line = [p for r in rows for p in r[:-1]] + [rows[-1][-1]]
    N = 6
    for k in range(N):
        a, b = k * (len(line) - 1) // N, (k + 1) * (len(line) - 1) // N
        p3 = [V(p[0], 0, -p[1]) / 10 for p in line[a:b + 1]]
        rr = random.Random(40 + k)
        for name, w, y in ((f"wseam{k + 1}", .085, .012), (f"wglow{k + 1}", .026, .024)):
            w_ = [w * rr.uniform(.6, 1.35) for _ in p3]
            q3 = [p + V(0, y, 0) for p in p3]
            add(name, strip(q3, w_, lambda i: V(0, 1, 0), .2), bars(q3, w_, 3, .2))
    for i, (px, ps, size) in enumerate(pts):
        poly = [vo.vertices[j] for j in vo.regions[vo.point_region[i]]]
        if sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(poly, poly[1:] + poly[:1])) < 0:
            poly = poly[::-1]
        out_ = []
        for a, b in zip(poly, poly[1:] + poly[:1]):
            out_ += edge(a, b)[:-1]
        c = sum(out_) / len(out_)
        thick = (4.6 if size < 9 else 8.5 if size < 15 else 27) * rnd.uniform(.85, 1.2)
        r = random.Random(900 + i)
        lean = V(r.uniform(-1, 1), r.uniform(-1, 1)) * size * .07
        # бок плиты: дёрн, под ним слои породы уступами, светлый и тёмный вперемешку
        lay = [(.985, -.12, .95, .1), (.99, -.9, .62, .5)]
        cnt = 3 if size < 15 else 6
        for q in range(1, cnt + 1):
            u = q / cnt
            lay.append((1.0 - .05 * u - (.10 if q % 2 else 0) - (.30 * u ** 3 if size < 15 else .16 * u ** 4), -.9 - (thick - .9) * u, (.80 if q % 2 else .20) * (1 - .35 * u), 2.0))
        ring = [[(c + (p - c) * .97, 0, 1.0) for p in out_]]
        for k, y, sh, wob in lay:
            ring.append([(c + (p - c) * (k + r.uniform(-.045, .035) * wob) + V(r.uniform(-1, 1), r.uniform(-1, 1)) * size * .022 * wob + lean * (-y / thick) ** 2, y + .45 * wob * r.uniform(-1, 1) * min(1, thick / 8), max(0, min(1, sh + r.uniform(-.08, .08)))) for p in out_])
        P = lambda q: (float(q[0][0]) / 10, float(q[1]) / 10, -float(q[0][1]) / 10, q[2])
        tri, m = [], len(out_)
        top, low = (c, 0, .97), (c + lean, -thick * 1.05, .08)
        for j in range(m):
            k = (j + 1) % m
            tri.append((P(top), P(ring[0][k]), P(ring[0][j])))
            for a, b in zip(ring, ring[1:]):
                pair = [(P(a[j]), P(a[k]), P(b[k])), (P(a[j]), P(b[k]), P(b[j]))]
                tri += [chip(t, r) for t in pair]
            tri.append((P(low), P(ring[-1][j]), P(ring[-1][k])))
        if sum(np.dot(V(*a[:3]), np.cross(V(*b[:3]), V(*d[:3]))) for a, b, d in tri) < 0:
            tri = [t[::-1] for t in tri]
        w = float(np.mean([np.linalg.norm(p - c) for p in out_]))
        x, z = c[0] / 10, -c[1] / 10
        add(f"wplate{i + 1}", tri, [(x - w * .088, -thick * .05, z, x + w * .088, -thick * .05, z, w * .14, thick * .1)])
        PLATES.append([float(c[0]), float(c[1]), w, float(thick), 0])
    g = 0
    for i, p in enumerate(PLATES):  # большие плиты по две идут одним массивом, пока не сломаются
        if p[4]:
            continue
        g += 1; p[4] = g
        if pts[i][2] < 10:
            continue
        mates = sorted((math.hypot(p[0] - q[0], p[1] - q[1]), j) for j, q in enumerate(PLATES) if not q[4] and pts[j][2] == pts[i][2] and p[0] * q[0] > 0)
        if mates and mates[0][0] < pts[i][2] * 1.3 and rnd.random() < .7:
            PLATES[mates[0][1]][4] = g


def wall(name, side, seed):
    """стена каньона: слои, уступы, выступы скал. Сверху полка уходит под плиты, снизу темно"""
    r = random.Random(seed)
    cols = 20
    #      глубина, отступ от середины, тень
    lay = [(-7.5, 45, .16), (-7.0, HALF + 2.5, .30), (-9.5, HALF + 1.2, .62), (-14, HALF - .2, .40), (-15, HALF - 2.6, .66), (-23, HALF - 3.2, .34), (-24.2, HALF - 6.2, .50), (-34, HALF - 7, .24), (-35.5, HALF - 10, .34), (-47, HALF - 11, .13), (-49, HALF - 14, .16), (-60, HALF - 15.5, .04), (-DEEP, 0, .0)]
    big = [r.uniform(-1, 1) for _ in range(cols)]
    rows = []
    for k, (y, x, sh) in enumerate(lay):
        row = []
        for i in range(cols):
            j = r.uniform(-1, 1)
            out_ = 0 if k in (0, len(lay) - 1) else 2.1 * big[(i + k // 3) % cols] + 1.1 * j
            row.append((side * (x + out_), y + (0 if k in (0, 1) else 1.1 * r.uniform(-1, 1)), (i + (0 if k < 2 else .3 * r.uniform(-1, 1))) / cols * LONG, max(0, min(1, sh + r.uniform(-.07, .07) * (1 if k < 9 else .2)))))
        rows.append(row + [(row[0][0], row[0][1], row[0][2] + LONG, row[0][3])])
    P = lambda q: (q[0] / 10, q[1] / 10, -q[2] / 10, q[3])
    tri = []
    for a, b in zip(rows, rows[1:]):
        for i in range(cols):
            t = [(P(a[i]), P(a[i + 1]), P(b[i + 1])), (P(a[i]), P(b[i + 1]), P(b[i]))]
            tri += [chip(q, r, .07 if a[i][1] > -40 else .02) for q in t]
    add(name, tri, [(side * HALF / 10, -3.2, -i * LONG / 30 - .1, side * HALF / 10, -3.2, -(i + 1) * LONG / 30 - .1, .3, 5.2) for i in range(3)])


def cap(name, seed):
    """торец каньона: дуга от левой стены к правой, выгнута к герою (+Z)"""
    r = random.Random(seed)
    n = 14
    lay = [(-7.5, 1.9, .16), (-7, 1.1, .30), (-9.5, 1.05, .62), (-14, 1, .40), (-15, .9, .66), (-23, .86, .34), (-24.2, .74, .5), (-34, .70, .24), (-35.5, .58, .34), (-47, .52, .13), (-49, .4, .16), (-60, .33, .04), (-DEEP, .02, 0)]
    rows = []
    for k, (y, m, sh) in enumerate(lay):
        rows.append([(math.cos(i / n * math.pi) * HALF * m * (1 + .07 * r.uniform(-1, 1) * (0 < k < 12)), y + (r.uniform(-1, 1) if k > 1 else 0), math.sin(i / n * math.pi) * 11 * m * (1 + .09 * r.uniform(-1, 1) * (0 < k < 12)) - .4, max(0, min(1, sh + r.uniform(-.07, .07) * (1 if k < 9 else .2)))) for i in range(n + 1)])
    P = lambda q: (q[0] / 10, q[1] / 10, q[2] / 10, q[3])
    tri = []
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            tri += [chip(q, r, .07 if a[i][1] > -40 else .02) for q in ((P(a[i]), P(a[i + 1]), P(b[i + 1])), (P(a[i]), P(b[i + 1]), P(b[i])))]
    add(name, tri, [(-1.6, -3.2, .8, 1.6, -3.2, .8, .3, 5.2)])


def inward(name):
    """лицом внутрь каньона и вверх: проверяем каждый треугольник, а не верим порядку точек"""
    out = []
    for t in FORMS[name]:
        a, b, c = (V(*p[:3]) for p in t)
        n, m = np.cross(b - a, c - a), (a + b + c) / 3
        aim = V(-m[0], 1.2, -m[2] - 1.5 if name == "wcap" else 0)
        out.append(t if n.dot(aim) > 0 else t[::-1])
    FORMS[name] = out


def bow(name):
    """волна давления бежит вместе с трещиной: два низких крыла клином, тонкие к краям"""
    n = 12
    for side in (-1, 1):
        pts = [V(side * 1.9 * (i / n) ** .8, .10 + .34 * math.sin(i / n * math.pi) ** .7, 2.6 * (i / n) ** 1.3) for i in range(n + 1)]
        w = [.30 * math.sin(min(1, i / n + .06) * math.pi) ** .8 + .004 for i in range(n + 1)]
        add(name, strip(pts, w, lambda i: V(side * .9, -.5, .5), .10), bars(pts, w, 3, .1))


plates()
wall("wwallL", -1, 21); wall("wwallR", 1, 22); cap("wcap", 23); bow("wbow")
for n in ("wwallL", "wwallR", "wcap"):
    inward(n)
solid = lambda tris: [t for t in tris if np.linalg.norm(np.cross(V(*t[1][:3]) - V(*t[0][:3]), V(*t[2][:3]) - V(*t[0][:3]))) > 1e-7]


def save(file, names, about, more=""):
    shells, joints = [], {}
    num = lambda v: ", ".join(f"{c:.3f}".rstrip("0").rstrip(".") if abs(c) > 5e-4 else "0" for c in v)
    for n in names:
        joints[n] = ((0, 0, 0), FLAT, (0, 0, 0))
        own = "One" if n.startswith(("wseam", "wglow", "wbow")) else "Stone"
        for t in solid(FORMS[n]):
            shells.append((n, "gem" if own == "One" else "matte", own, [(-p[0], p[2], p[1], p[3]) for p in t]))
    rows = "\n".join(f"\t{n} = {{ {', '.join('{ ' + num(s) + ' }' for s in LINES[n])} }}," for n in names)
    head = f"-- ЗЕМЛЯ WORLD SPLITTER (Hodrek, E): {about}. Файл пишет splitter/blender/forms.py, руками не править.\n-- {{pieces}} форм, {{tris}} треугольников. Собирает их MeshKit, рисует client/Splitter"
    got = write(ROOT / f"src/shared/{file}.luau", head, shells, joints, {"One": ("FFFFFF", "FFFFFF"), "Stone": ("FFFFFF", "1E1B1F")}, f"bones = {{\n{rows}\n}}," + more)
    print(file, got); assert got[2] < 195000


if __name__ == "__main__":
    names = [n for n in FORMS if n.startswith("wplate")]
    table = f"\n-- кусок земли: длина вдоль трещины, половина ширины каньона, глубина\nlong = {LONG:.0f}, half = {HALF:.0f}, deep = {DEEP:.0f},\n-- плиты: вбок от трещины, вдоль неё, поперечник, толщина (стады), номер большой плиты\nplates = {{\n" + "\n".join("\t{ " + ", ".join(f"{c:.2f}".rstrip("0").rstrip(".") for c in p) + " }," for p in PLATES) + "\n},"
    save("FxSplitNearMesh", names[:29], "плиты у трещины", table)
    save("FxSplitFarMesh", names[29:], "большие плиты")
    save("FxSplitWallMesh", [n for n in FORMS if n not in names], "стены каньона, шов, волна давления")
    print("плит в куске:", len(PLATES))
