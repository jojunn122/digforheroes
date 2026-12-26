"""Общие приёмы для моделей карты (map_forms.py): трубы, тела вращения, ткань, листья, гладкие тела из шаров, эмблема на ткани.
Оси как в Roblox: Y вверх, перёд в -Z, единица = 1 стад. Вершины против часовой, если смотреть снаружи."""
import math, os, random, struct, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack import FLAT, write

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TAU = math.tau
sin, cos, pi = math.sin, math.cos, math.pi
vec = lambda *p: np.array(p, dtype=float)
unit = lambda v: v / (np.linalg.norm(v) + 1e-12)
mix = lambda a, b, t: a + (b - a) * t
clamp = lambda v, a=0.0, b=1.0: max(a, min(b, v))
UP = vec(0, 1, 0)
PAINTS = {}         # краска: (свет, тень)
SKY = None


def sky():
    global SKY
    if SKY is None:
        SKY = os.path.join(tempfile.mkdtemp(), "sky")
        subprocess.run(["gcc", "-O3", "-march=native", "-fopenmp", "-o", SKY, str(HERE / "sky.c"), "-lm"], check=True)
    return SKY


class Form:
    """одна модель: точки и грани с красками. dim: насколько темнеют углы, reach: как далеко они видят соседей"""
    def __init__(s, name, reach=3.0, dim=1.0):
        s.name, s.reach, s.dim, s.v, s.ids, s.f, s.tone, s.soft = name, reach, dim, [], {}, [], {}, False

    def p(s, a, tone=None):
        k = (round(float(a[0]), 3), round(float(a[1]), 3), round(float(a[2]), 3))
        if k not in s.ids:
            s.ids[k] = len(s.v)
            s.v.append(k)
        if tone is not None:
            s.tone[s.ids[k]] = tone
        return s.ids[k]

    def tri(s, a, b, c, paint, both=False):
        i, j, k = s.p(a), s.p(b), s.p(c)
        if i != j and j != k and i != k:
            s.f.append((i, j, k, paint))
            if both:
                s.f.append((i, k, j, paint))

    def quad(s, a, b, c, d, paint, both=False):
        s.tri(a, b, c, paint, both)
        s.tri(a, c, d, paint, both)

    def poly(s, pts, paint, both=False):
        for i in range(1, len(pts) - 1):
            s.tri(pts[0], pts[i], pts[i + 1], paint, both)

    def rows(s, rows, paint, caps=True, close=True, both=False, flip=False):
        """ряды точек -> стенка. close: ряд замкнут в кольцо. paint: краска или функция (ряд, номер)"""
        n, first = len(rows[0]), len(s.f)
        pick = paint if callable(paint) else lambda i, j: paint
        for i in range(len(rows) - 1):
            a, b = rows[i], rows[i + 1]
            for j in range(n if close else n - 1):
                k = (j + 1) % n
                q = pick(i, j)
                if q:
                    s.quad(*((a[j], b[j], b[k], a[k]) if flip else (a[j], a[k], b[k], b[j])), q, both)
        if caps and close:
            for r, i, t in ((rows[0], 0, flip), (rows[-1], len(rows) - 2, not flip)):
                mid = sum(r) / n
                for j in range(n):
                    k = (j + 1) % n
                    s.tri(mid, *((r[j], r[k]) if t else (r[k], r[j])), pick(i, j))
            # замкнутое тело: объём с минусом значит, что грани смотрят внутрь, и в игре будет видно изнанку
            c = np.array([[s.v[i] for i in q[:3]] for q in s.f[first:]])
            if len(c) and not both and np.einsum("ij,ij->i", c[:, 0], np.cross(c[:, 1], c[:, 2])).sum() < -1e-3:
                raise ValueError(f"{s.name}: грани вывернуты внутрь, поменяй flip")

    def tube(s, path, rad, n, paint, caps=True, turn=0.0, flat=1.0):
        path = [np.asarray(p, dtype=float) for p in path]
        rows, side = [], None
        for i, p in enumerate(path):
            t = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            if side is None:
                side = unit(np.cross(t, UP if abs(t[1]) < 0.9 else vec(1, 0, 0)))
            side = unit(side - t * side.dot(t))
            up = np.cross(side, t)
            r = rad(i / (len(path) - 1)) if callable(rad) else rad[i] if isinstance(rad, (list, tuple)) else rad
            rows.append([p + (side * cos(a) + up * sin(a) * flat) * r for a in (turn + j / n * TAU for j in range(n))])
        s.rows(rows, paint, caps, flip=True)

    def lathe(s, prof, n, paint, at=(0, 0, 0), caps=True, wob=None, turn=0.0):
        """тело вращения: prof это (радиус, высота) снизу вверх"""
        at = vec(*at)
        s.rows([[at + vec(cos(a) * r * (wob(a, i) if wob else 1), y, sin(a) * r * (wob(a, i) if wob else 1)) for a in (turn + j / n * TAU for j in range(n))] for i, (r, y) in enumerate(prof)], paint, caps, flip=True)

    def box(s, mid, size, paint, m=None, cut=0.0):
        """брусок. m: поворот 3x3, cut: срезанные рёбра"""
        mid, h = vec(*mid), vec(*size) / 2
        m = np.eye(3) if m is None else m
        c = min(cut, *(h * 0.9)) if cut else 0
        P = lambda x, y, z: mid + m @ vec(x, y, z)
        if not c:
            q = [P(h[0] * (1 if i & 1 else -1), h[1] * (1 if i & 2 else -1), h[2] * (1 if i & 4 else -1)) for i in range(8)]
            for f in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
                s.quad(*(q[i] for i in f), paint)
            return
        # срезаны рёбра вокруг самой длинной оси и чуть-чуть торцы
        ax = int(np.argmax(h))
        u, v = [(1, 2), (2, 0), (0, 1)][ax]
        ring = [(1, 1 - c / h[v]), (1 - c / h[u], 1), (-1 + c / h[u], 1), (-1, 1 - c / h[v]), (-1, -1 + c / h[v]), (-1 + c / h[u], -1), (1 - c / h[u], -1), (1, -1 + c / h[v])]
        rows = []
        for e in (-1, 1):
            r = []
            for a, b in ring:
                q = [0, 0, 0]
                q[ax], q[u], q[v] = e * h[ax], a * h[u], b * h[v]
                r.append(P(*q))
            rows.append(r)
        s.rows(rows, paint)

    def beam(s, a, b, w, paint, h=None, cut=0.0, up=UP):
        a, b = np.asarray(a, dtype=float), np.asarray(b, dtype=float)
        d = b - a
        z = unit(d)
        up = np.asarray(up, dtype=float)
        x = unit(np.cross(up if abs(z.dot(up)) < 0.97 else vec(1, 0, 0), z))
        s.box((a + b) / 2, (w, h or w, np.linalg.norm(d)), paint, np.stack([x, np.cross(z, x), z], 1), cut)

    def ball(s, mid, r, paint, times=1, wob=0.0, seed=1, sq=(1, 1, 1), m=None):
        v, f = ico(times)
        rng = random.Random(seed)
        k = [1 + rng.uniform(-wob, wob) for _ in v]
        mid = vec(*mid)
        q = [mid + (m if m is not None else np.eye(3)) @ (p * vec(*sq)) * r * e for p, e in zip(v, k)]
        for a, b, c in f:
            s.tri(q[a], q[b], q[c], paint)

    def sheet(s, fn, nu, nv, paint, both=True, us=(0, 1), vs=(0, 1), flip=False):
        """ткань: fn(u, v) даёт точку. paint: краска или функция (u, v)"""
        g = [[np.asarray(fn(mix(*us, i / nu), mix(*vs, j / nv)), dtype=float) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                q = paint(mix(*us, (i + 0.5) / nu), mix(*vs, (j + 0.5) / nv)) if callable(paint) else paint
                if q:
                    e = (g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])
                    s.quad(*(e[::-1] if flip else e), q, both)

    def join(s, other, m=None, at=(0, 0, 0), k=1.0):
        m = np.eye(3) if m is None else m
        q = [vec(*at) + m @ (vec(*p) * k) for p in other.v]
        for a, b, c, paint in other.f:
            s.tri(q[a], q[b], q[c], paint)

    def shade(s):
        V = np.array([(-x, z, y) for x, y, z in s.v], dtype=np.float32)
        data = struct.pack("<ii", len(V), len(s.f)) + V.tobytes() + b"".join(struct.pack("<iiii", 3, a, b, c) for a, b, c, _ in s.f)
        out = np.frombuffer(subprocess.run([sky(), str(s.reach)], input=data, stdout=subprocess.PIPE, check=True).stdout, dtype=np.float32)
        out = 1 - (1 - np.clip(out, 0, 1)) * s.dim
        return [clamp(float(o) * s.tone.get(i, 1.0)) for i, o in enumerate(out)]


def ico(times):
    t = (1 + 5 ** 0.5) / 2
    v = [unit(vec(*p)) for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(times):
        mid, out = {}, []
        def m(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                mid[k] = len(v)
                v.append(unit(v[a] + v[b]))
            return mid[k]
        for a, b, c in f:
            x, y, z = m(a, b), m(b, c), m(c, a)
            out += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = out
    return v, f


def rot(x=0.0, y=0.0, z=0.0):
    """как CFrame.Angles: сначала X, потом Y, потом Z"""
    cx, sx, cy, sy, cz, sz = cos(x), sin(x), cos(y), sin(y), cos(z), sin(z)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return X @ Y @ Z


# ------------------------------------------------------------- гладкое тело из поля расстояний: облака, скалы
def noise(seed, size=24):
    g = np.random.default_rng(seed).uniform(-1, 1, (size, size, size))

    def at(x, y, z):
        i, j, k = (np.floor(q).astype(int) for q in (x, y, z))
        u, v, w = x - i, y - j, z - k
        u, v, w = (q * q * (3 - 2 * q) for q in (u, v, w))
        out = 0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    out = out + g[(i + a) % size, (j + b) % size, (k + c) % size] * (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w)
        return out
    return at


def melt(field, lo, hi, step, relax=1):
    """field(x, y, z) < 0 внутри. Возвращает точки и грани (surface nets)"""
    ax = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    F = field(*np.meshgrid(*ax, indexing="ij"))
    S = F < 0
    nx, ny, nz = (n - 1 for n in F.shape)
    ids, pts = {}, []
    corners = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    edges = [(p, q) for p in corners for q in corners if p < q and sum(abs(m - n) for m, n in zip(p, q)) == 1]
    cnt = sum(S[a:nx + a, b:ny + b, c:nz + c].astype(int) for a, b, c in corners)
    for i, j, k in zip(*np.nonzero((cnt > 0) & (cnt < 8))):
        acc, n = np.zeros(3), 0
        for p, q in edges:
            fa, fb = F[i + p[0], j + p[1], k + p[2]], F[i + q[0], j + q[1], k + q[2]]
            if (fa < 0) != (fb < 0):
                acc += np.array(p) + (np.array(q) - np.array(p)) * (fa / (fa - fb))
                n += 1
        ids[(i, j, k)] = len(pts)
        pts.append(np.array([ax[0][i], ax[1][j], ax[2][k]]) + acc / n * step)
    faces = []
    for d in range(3):
        a, b = (d + 1) % 3, (d + 2) % 3
        sl0, sl1 = [slice(None)] * 3, [slice(None)] * 3
        sl0[d], sl1[d] = slice(0, -1), slice(1, None)
        for idx in zip(*np.nonzero(S[tuple(sl0)] != S[tuple(sl1)])):
            if idx[a] == 0 or idx[b] == 0:
                continue
            c = []
            for da, db in ((0, 0), (1, 0), (1, 1), (0, 1)):
                t = list(idx)
                t[a] -= da
                t[b] -= db
                c.append(ids.get(tuple(t)))
            if None in c:
                continue
            faces.append(tuple(c) if S[idx] else tuple(c[::-1]))
    pts = np.array(pts)
    for _ in range(relax):
        s, n = np.zeros_like(pts), np.zeros(len(pts))
        for f in faces:
            for x, y in zip(f, f[1:] + f[:1]):
                s[x] += pts[y]; n[x] += 1
        pts = pts * 0.45 + s / np.maximum(n, 1)[:, None] * 0.55
    return pts, faces


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


# ------------------------------------------------------------- эмблема: череп в каске шахтёра и две кирки. Свой знак игры
def emblem():
    """выпуклые куски (краска, высота слоя, точки) в квадрате от -1 до 1"""
    out = []
    oval = lambda x, y, a, b, n=14, t=0.0: [(x + cos(q) * a * cos(t) - sin(q) * b * sin(t), y + cos(q) * a * sin(t) + sin(q) * b * cos(t)) for q in (i / n * TAU for i in range(n))]
    for s in (-1, 1):                                                  # кирки крест-накрест
        d, n = unit(vec(s * 0.8, 0.86)), None
        n = vec(-d[1], d[0])
        P = lambda a, b: tuple(d * a + n * b + vec(0, -0.12))
        out.append(("Bone", 1, [P(-1.0, -0.06), P(0.98, -0.06), P(0.98, 0.06), P(-1.0, 0.06)]))
        arc = [(cos(a) * 0.95, sin(a) * 0.95) for a in (mix(-0.62, 0.62, i / 6) for i in range(7))]
        for i in range(6):
            w = [0.012 + 0.085 * (1 - abs(j / 3 - 1) ** 1.6) for j in (i, i + 1)]
            (a, b), (c, e) = arc[i], arc[i + 1]
            out.append(("Bone", 1, [P(a - w[0], b), P(a + w[0], b), P(c + w[1], e), P(c - w[1], e)]))
    out.append(("Ink", 2, oval(0, 0.05, 0.6, 0.6)))
    out.append(("Bone", 3, oval(0, 0.08, 0.5, 0.46)))
    out.append(("Bone", 3, [(-0.3, -0.56), (0.3, -0.56), (0.36, -0.2), (-0.36, -0.2)]))
    for s in (-1, 1):
        out.append(("Ink", 4, oval(s * 0.21, -0.02, 0.135, 0.155, 10, s * 0.2)))
        out.append(("Ink", 4, [(s * 0.13 - 0.018, -0.57), (s * 0.13 + 0.018, -0.57), (s * 0.13 + 0.018, -0.38), (s * 0.13 - 0.018, -0.38)]))
    out.append(("Ink", 4, [(0, -0.16), (-0.07, -0.29), (0.07, -0.29)]))
    out.append(("Ink", 4, [(-0.018, -0.57), (0.018, -0.57), (0.018, -0.38), (-0.018, -0.38)]))
    top = [(cos(a) * 0.55, 0.2 + sin(a) * 0.47) for a in (i / 10 * pi for i in range(11))]
    out.append(("Gold", 5, top))
    out.append(("GoldD", 6, [(-0.68, 0.14), (0.68, 0.14), (0.62, 0.27), (-0.62, 0.27)]))
    out.append(("Ink", 6, oval(0, 0.42, 0.17, 0.17)))
    out.append(("Glow", 7, oval(0, 0.42, 0.12, 0.12)))
    return out


def stamp(form, fn, u, v, size, nu, nv, lift, both=False, flip=1, art=None):
    """эмблема на ткани fn(u, v): середина в (u, v), size: половина по u и по v. Режем по клеткам ткани, чтобы легла по изгибу. art: свой рисунок вместо знака игры"""
    def side(poly, ax, at, keep):
        out = []
        for a, b in zip(poly, poly[1:] + poly[:1]):
            da, db = (a[ax] - at) * keep, (b[ax] - at) * keep
            if da >= 0:
                out.append(a)
            if (da >= 0) != (db >= 0):
                t = da / (da - db)
                out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        return out

    def place(q, h):
        e = 1e-3
        p = np.asarray(fn(*q), dtype=float)
        n = unit(np.cross(np.asarray(fn(q[0] + e, q[1])) - p, np.asarray(fn(q[0], q[1] + e)) - p))
        return p + n * h
    for paint, layer, pts in art or emblem():
        uv = [(u + x * size[0], v + y * size[1]) for x, y in pts]
        for i in range(int(min(p[0] for p in uv) * nu), int(max(p[0] for p in uv) * nu) + 1):
            for j in range(int(min(p[1] for p in uv) * nv), int(max(p[1] for p in uv) * nv) + 1):
                q = uv
                for ax, at, keep in ((0, i / nu, 1), (0, (i + 1) / nu, -1), (1, j / nv, 1), (1, (j + 1) / nv, -1)):
                    q = side(q, ax, at, keep) if len(q) > 2 else []
                if len(q) < 3:
                    continue
                for s in (1, -1) if both else (flip,):
                    w = [place(p, lift * (1 + layer * 0.55) * s) for p in q]
                    a = np.cross(w[1] - w[0], w[2] - w[0]).dot(place(q[0], 1) - place(q[0], 0)) * s
                    form.poly(w if a > 0 else w[::-1], paint)


# ------------------------------------------------------------- запись и просмотр
FILES = {}


def save(file, about, forms, more=""):
    shells, joints = [], {}
    for f in forms:
        tone = f.shade()
        joints[f.name] = ((0, 0, 0), FLAT, (0, 0, 0))
        P = [(-x, z, y) for x, y, z in f.v]
        for a, b, c, paint in f.f:
            shells.append((f.name, "matte", paint, [P[i] + (tone[i],) for i in (a, b, c)]))
    used = {q[2] for q in shells}
    head = f"-- МОДЕЛИ КАРТЫ: {about}. Файл пишет tools/model/map_forms.py, руками не править.\n-- {{pieces}} моделей, {{tris}} треугольников. Собирает их MeshKit, ставит Props."
    n, tris, size = write(ROOT / f"src/shared/{file}.luau", head, shells, joints, {k: PAINTS[k] for k in used}, more)
    print(f"{file}: {n} моделей, {tris} треугольников, {size // 1000} КБ", {f.name: len(f.f) for f in forms})
    assert size < 199000, f"{file} больше, чем откроет Studio"


def look(out, forms, exe, W=620, H=520, cols=4, yaw=0.6, pitch=0.22, fov=30):
    """крупные снимки моделей той же программой, что рисует карту"""
    from PIL import Image, ImageDraw
    hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, "a.bin")
        mesh, frames = [struct.pack("<f", len(forms))], []
        for i, f in enumerate(forms):
            tone, V = f.shade(), np.array(f.v)
            lo, hi = V.min(0), V.max(0)
            mid, half = (lo + hi) / 2, np.maximum((hi - lo) / 2, 1e-4)
            T = np.array([q[:3] for q in f.f])
            ar = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
            nn = ar / (np.linalg.norm(ar, axis=1, keepdims=True) + 1e-12)
            near = {}
            for t, q in enumerate(T):
                for a in q:
                    near.setdefault(a, []).append(t)
            mesh.append(struct.pack("<f", len(T)))
            for t, q in enumerate(T):
                li, sh = (hexc(c) for c in PAINTS[f.f[t][3]])
                m2 = li + (sh - li) * 0.14
                row = [((V[a] - mid) / half) for a in q]
                for a in q:
                    l = near[a]
                    s = ar[l][nn[l] @ nn[t] > (-2 if f.soft else 0.788)].sum(0)
                    row.append(s / (np.linalg.norm(s) + 1e-12))
                for a in q:
                    k = round(tone[a] * 11) / 11
                    row.append(sh + (m2 - sh) * (k / 0.7) ** 0.85 if k < 0.7 else m2 + (li - m2) * (k - 0.7) / 0.3)
                mesh.append(np.concatenate(row).astype(np.float32).tobytes())
            rad = np.linalg.norm(half)
            L = -vec(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
            eye = mid - L * rad / math.tan(math.radians(fov / 2)) * 1.02
            R = unit(np.cross(L, UP)); U = np.cross(R, L)
            head = [0, 2, 0, 0, 0, 0, *eye, *R, *U, *L, fov, 0, 0, 0.02, 0.05, 1, 1, 1, 0.8, 0.84, 0.92, 1, 0.75, 0.9, 1.0, 0.5]
            body = [9 + 1 + i, 5, *mid, 1, 0, 0, 0, 1, 0, 0, 0, 1, *(half * 2), 1, 1, 1, 1]
            floor = [0, 0, mid[0], min(0, lo[1] + 0.5) - 0.5, mid[2], 1, 0, 0, 0, 1, 0, 0, 0, 1, 900, 1, 900, 0.86, 0.76, 0.55, 1]
            frames.append(np.array(head + body + floor, dtype=np.float32).tobytes())
        open(raw, "wb").write(b"".join(frames)); open(raw + ".mesh", "wb").write(b"".join(mesh))
        b = subprocess.run([exe, raw, str(W), str(H)], stdout=subprocess.PIPE, env=dict(os.environ, SS="2", SUN="1"), check=True).stdout
    sheet = Image.new("RGB", (W * min(cols, len(forms)), H * ((len(forms) + cols - 1) // cols)))
    for i, f in enumerate(forms):
        im = Image.frombytes("RGB", (W, H), b[i * W * H * 3:(i + 1) * W * H * 3])
        ImageDraw.Draw(im).text((8, 6), f"{f.name}  {len(f.f)}", fill=(20, 30, 50))
        sheet.paste(im, (i % cols * W, i // cols * H))
    sheet.save(out)
