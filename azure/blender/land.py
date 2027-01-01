#!/usr/bin/env python3
"""ЗЕМЛЯ И КАМНИ: python land.py папка -> land.npz + fx.json (данные для src/Core.luau).
Площадка из клеток Вороного. Трещины идут по настоящим швам между плитами. Плиты и камни считает своя физика (60 шагов в секунду):
толчок от точки удара с задержкой по расстоянию, тяжесть, отскок, захват вихрем, взрыв. Итог запечён: в Roblox ничего не симулируется."""
import json, math, sys
from pathlib import Path
import numpy as np
from scipy.spatial import Voronoi, ConvexHull
sys.path.insert(0, str(Path(__file__).parent))
import clock as T

out = Path(sys.argv[1]).resolve()
H = np.load(out / "hero.npz")
R = np.random.default_rng(11)
i = T.HIT_F - 1
HIT = H["edge"][i][H["edge"][i][:, 2].argmin()].copy(); HIT[2] = 0
BALL, RAD = np.array([0, HIT[1] - 5.0, 6.0]), 6.6       # сфера впереди точки удара, низом в земле
BOOM = np.array([0, BALL[1], 2.5])
STAND = np.array([0, -14.9])                               # где стоит герой: под ним земля цела
SEC = np.arange(601) / 60

# ------------------------------------------------ клетки
pts = []
for _ in range(60000):  # рваные плиты: у центра мельче, расстояния случайные
    q = np.array([R.uniform(-72, 72), R.uniform(-97, 50)])
    d = math.hypot(q[0] - BALL[0], q[1] - BALL[1])
    need = (1.15 + 1.9 * R.random() ** 2) * (1 + max(0, d - 16) / 26)
    if not pts or np.min(np.hypot(*(np.array(pts[-4000:]) - q).T)) > need:
        pts.append(q)
pts = np.array(pts)
V = Voronoi(pts)
cells = []
for k, reg in enumerate(V.point_region):
    r = V.regions[reg]
    if -1 in r or not r:
        continue
    poly = V.vertices[r]
    if np.abs(poly[:, 0]).max() > 80 or poly[:, 1].min() < -105 or poly[:, 1].max() > 58:
        continue
    c = poly.mean(0)
    o = np.argsort(np.arctan2(*(poly - c).T[::-1]))
    cells.append((c, poly[o]))


def slab(c, poly, deep, lift, tint):
    gap = R.uniform(0.015, 0.05)
    n = len(poly)
    d = poly - c
    ln = np.linalg.norm(d, axis=1, keepdims=True)
    top, rim, low = c + d * (1 - (gap + 0.07) / ln), c + d * (1 - gap / ln), c + d * (1 - (gap + 0.25) / ln) 
    v = np.concatenate([np.c_[top, np.full(n, lift)], np.c_[rim, np.full(n, lift - 0.07)], np.c_[low, np.full(n, -deep) + R.uniform(-.3, .3, n)], [[*c, lift + R.uniform(-.01, .03)]]])
    f, col = [], []
    base = np.array([0.050, 0.062, 0.078]) * tint
    for a in range(n):
        b = (a + 1) % n
        f += [(3 * n, a, b), (a, n + a, n + b), (a, n + b, b), (n + a, 2 * n + a, 2 * n + b), (n + a, 2 * n + b, n + b)]
        col += [base * R.uniform(.93, 1.07), base * 1.15, base * 1.15, base * .55, base * .5]
    return v, f, col


plates, still = [], []
for c, poly in cells:
    d = np.linalg.norm(c - BALL[:2])
    tint = R.uniform(0.72, 1.25)
    if d < 15.5:
        v, f, col = slab(c, poly, 1.3, R.uniform(-.03, .03), tint)
        plates.append((np.array([*c, -0.5]), v - [*c, -0.5], f, col))
    else:
        still.append(slab(c, poly, 0.7, R.uniform(-.06, .05) * min(3, d / 15), tint))


def merge(items):
    v, f, c, o = [], [], [], 0
    for a, b, k in items:
        v.append(a); f += [tuple(q + o for q in t) for t in b]; c += k; o += len(a)
    return np.concatenate(v), np.array(f), np.array(c)


meshes = {}
still.sort(key=lambda s: np.hypot(*(s[0][-1][:2] - BALL[:2])))
half = len(still) // 2
meshes["near"], meshes["far"] = merge(still[:half]), merge(still[half:])
# скалы на горизонте
crag = []
for k in range(46):
    a = k / 46 * math.tau + R.uniform(-.06, .06)
    r = R.uniform(62, 92)
    p = np.array([math.cos(a) * r, math.sin(a) * r + BALL[1], -2])
    if abs(a - math.pi) < .16:
        continue
    s = R.uniform(3, 8) * (1 + (r - 62) / 30)
    q = R.normal(size=(26, 3)); q /= np.linalg.norm(q, axis=1, keepdims=True)
    q = q * [s * R.uniform(.8, 2.2), s * R.uniform(.6, 1.2), s * R.uniform(.5, 1.3)]
    q[:, 0] += q[:, 2] * R.uniform(-.8, .8)
    h = ConvexHull(q); ids = h.vertices; m = {v_: n_ for n_, v_ in enumerate(ids)}
    fs = []
    for t, e in zip(h.simplices, h.equations):
        t = [m[x] for x in t]; A_, B_, C_ = q[ids[t[0]]], q[ids[t[1]]], q[ids[t[2]]]
        fs.append(tuple(t) if np.dot(np.cross(B_ - A_, C_ - A_), e[:3]) > 0 else (t[0], t[2], t[1]))
    crag.append((q[ids] + p, fs, [np.array([.02, .028, .038]) * R.uniform(.7, 1.3) for _ in fs]))
meshes["crags"] = merge(crag)


# небо: купол с тучами в цветах точек
def noise(p, seed):
    g = np.random.default_rng(seed).random((32, 32, 32))
    f = np.floor(p).astype(int); u = p - f; u = u * u * (3 - 2 * u); o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                o = o + g[(f[:, 0] + a) % 32, (f[:, 1] + b) % 32, (f[:, 2] + c) % 32] * (u[:, 0] if a else 1 - u[:, 0]) * (u[:, 1] if b else 1 - u[:, 1]) * (u[:, 2] if c else 1 - u[:, 2])
    return o


nu, nv = 120, 40
A, E = np.meshgrid(np.linspace(0, math.tau, nu, endpoint=False), np.linspace(-0.06, math.pi / 2, nv))
D = np.stack([np.cos(A) * np.cos(E), np.sin(A) * np.cos(E), np.sin(E)], -1).reshape(-1, 3)
q = D * [3, 3, 9]
cl = sum(noise(q * 2 ** k + k * 7, k) * .5 ** k for k in range(5)) / 1.94
cl = np.clip((cl - .36) * 2.6, 0, 1)
hz = np.exp(-np.maximum(D[:, 2], 0) * 5)
sky = np.array([.0035, .006, .011]) + cl[:, None] * np.array([.016, .026, .042]) * (.5 + .9 * hz[:, None]) + hz[:, None] * np.array([.008, .016, .026])
sf = []
for a in range(nv - 1):
    for b in range(nu):
        p, r, s, t = a * nu + b, a * nu + (b + 1) % nu, (a + 1) * nu + (b + 1) % nu, (a + 1) * nu + b
        sf += [(p, s, r), (p, t, s)]
meshes["sky"] = (D * 260 + [0, BALL[1], -3], np.array(sf), sky)  # цвет на точку
v, f, c = [], [], []
g = 40
for a in range(g + 1):
    for b in range(g + 1):
        v.append((BALL[0] + (a / g - .5) * 44, BALL[1] + (b / g - .5) * 44, -1.15 + R.uniform(-.25, .15)))
for a in range(g):
    for b in range(g):
        p = a * (g + 1) + b
        f += [(p, p + g + 1, p + g + 2), (p, p + g + 2, p + 1)]; c += [np.array([.012, .02, .034]) * R.uniform(.7, 1.4)] * 2
meshes["bed"] = (np.array(v), np.array(f), np.array(c))

# ------------------------------------------------ трещины по швам
adj = {}
for a, b in V.ridge_vertices:
    if a >= 0 and b >= 0 and np.linalg.norm(V.vertices[a] - V.vertices[b]) < 7:
        adj.setdefault(a, set()).add(b); adj.setdefault(b, set()).add(a)
VX = V.vertices
NP = 12
cracks = []


def crack(path, t, speed, w, kind, start=0.0):
    p = np.array(path)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    total = L[-1]
    if total < .5:
        return
    n = max(1, round(total / 7))
    for s in range(n):
        u = np.linspace(total * s / n, total * (s + 1) / n, NP)
        near = np.searchsorted(L, u)
        q = np.stack([np.interp(u, L, p[:, k]) for k in (0, 1)], 1)
        q[1:-1] += R.uniform(-.05, .05, (NP - 2, 2))
        tap = np.clip(1.15 - u / total, .0, 1) ** .7 * R.uniform(.65, 1.25, NP)
        cracks.append(dict(pts=[[-x, .06, y] for x, y in q], far=(u + start).tolist(), taper=tap.tolist(), w=w, t=t, speed=speed, set=kind))


def walk(at, ang, steps, used, wob=.5):
    k = min(adj, key=lambda q: np.linalg.norm(VX[q] - at))
    path, d = [at, VX[k]], np.array([math.cos(ang), math.sin(ang)])
    for _ in range(steps):
        best = [(np.dot((VX[b] - VX[k]) / (np.linalg.norm(VX[b] - VX[k]) + 1e-6), d) + R.uniform(-wob, wob) * .6 - (b in used) * .9, b) for b in adj[k]]
        s, b = max(best)
        if s < .1:
            break
        used.add(b); k = b; path.append(VX[b])
    return path


used = set()
fw = -math.pi / 2
main = [np.array([HIT[0] + .1 * math.sin(k * 2.1), HIT[1] + 3.4 - k]) for k in range(5)] + walk(HIT[:2] - [0, 1.2], fw, 14, used, .2)[1:]  # главный разрез идёт по линии клинка
crack(main, T.HIT, 75, .2, 1)
for k in range(9):
    a = fw + (k - 4) * .62 + R.uniform(-.15, .15)
    if math.cos(a - math.pi / 2) > .8:
        continue
    p = walk(HIT[:2] + [0, -.8 * R.random()], a, R.integers(6, 13), used)
    crack(p, T.HIT + .03, 48, .12, 1)
    for j in range(2, len(p) - 1, 3):
        crack(walk(p[j], a + R.choice([-1, 1]) * .9, 2, used), T.HIT + .06 + j * .03, 34, .07, 1)
used = set()
for k in range(17):
    a = k / 17 * math.tau + R.uniform(-.12, .12)
    p = walk(BALL[:2] + np.array([math.cos(a), math.sin(a)]) * 1.5, a, R.integers(13, 24), used, .3)
    if min(np.linalg.norm(np.array(q) - STAND) for q in p) < 1.6:
        p = p[:4]
    crack(p, T.COLLAPSE, 42, .27, 2)
    for j in range(2, len(p) - 1, 3):
        crack(walk(p[j], a + R.choice([-1, 1]) * .8, 3, used), T.COLLAPSE + .08 + j * .04, 30, .13, 2)


# ------------------------------------------------ движение твёрдых тел
def quat(ax, a):
    ax = np.asarray(ax, float); n = np.linalg.norm(ax)
    return np.r_[math.cos(a / 2), ax / (n + 1e-9) * math.sin(a / 2)]


def mul(a, b):
    w, x, y, z = a; W, X, Y, Z = b
    return np.array([w * W - x * X - y * Y - z * Z, w * X + x * W + y * Z - z * Y, w * Y - x * Z + y * W + z * X, w * Z + x * Y - y * X + z * W])


def kick(u, over=.35, k=26):  # вылетела, чуть перелетела, осела
    return 0 if u <= 0 else 1 - math.exp(-k * u) * math.cos(k * .55 * u) + over * math.exp(-7 * u) * (1 - math.exp(-k * u))


P, Q = np.zeros((601, len(plates), 3)), np.zeros((601, len(plates), 4))
for j, (c, *_) in enumerate(plates):
    y = np.clip(c[1], HIT[1] - 5.5, HIT[1] + 2.5)
    near = np.array([HIT[0], y]); dv = c[:2] - near; d1 = np.linalg.norm(dv); n1 = dv / (d1 + 1e-6)
    dv = c[:2] - BALL[:2]; d2 = np.linalg.norm(dv); n2 = dv / (d2 + 1e-6)
    safe = T.smooth(1.9, 7.5, math.hypot((c[0] - STAND[0]) * .8, c[1] - STAND[1]))
    a1 = math.exp(-(d1 / 3.3) ** 2) * safe * R.uniform(.7, 1.3)
    up1 = (-.55 if d1 < 1.5 else .55) * a1
    a2 = math.exp(-((d2 - 6.6) / 2.6) ** 2) * safe * R.uniform(.6, 1.3)
    deep = (1 - T.smooth(2.5, 5.2, d2)) * safe
    a3 = math.exp(-((d2 - 9.5) / 3.4) ** 2) * safe * R.uniform(.5, 1.3)
    jit = R.normal(size=3); spin = R.uniform(-.25, .25)
    for f, t in enumerate(SEC):
        k1, k2, k3 = kick(t - T.HIT - .012 - d1 / 75), kick(t - T.COLLAPSE - d2 / 60, .25, 20), kick(t - T.BLAST - d2 / 55, .4, 18)
        pos = c + np.array([*(n1 * .35 * a1 * k1 + n2 * (.5 * a2 * k2 + .7 * a3 * k3)), up1 * k1 + (.75 * a2 - 1.0 * deep) * k2 + (.55 * a3 - .35 * deep) * k3])
        for p in T.PULSES:
            if t > p:
                pos[2] += .16 * math.exp(-(t - p) * 7) * math.sin(min((t - p) * 24, math.pi)) * math.exp(-d2 / 7) * safe
        if T.LOAD < t < T.COLLAPSE:
            pos[2] += .03 * math.sin(t * 70 + j) * T.smooth(T.LOAD, 5.1, t) * safe * math.exp(-d2 / 9)
        q = quat([-n1[1], n1[0], 0], -.42 * a1 * k1)  # наружный край вверх
        q = mul(quat([-n2[1], n2[0], 0], -(.55 * a2 * k2 + .38 * a3 * k3)), q)
        q = mul(quat(jit, spin * (a1 * k1 + deep * 1.6 * k2)), q)
        P[f, j], Q[f, j] = pos, q

# камни: пять пород
stones = []
for k in range(6):
    q = R.normal(size=(15, 3)); q /= np.linalg.norm(q, axis=1, keepdims=True); q *= [1, R.uniform(.55, .9), R.uniform(.45, .8)]
    h = ConvexHull(q); ids = h.vertices; m = {v_: n_ for n_, v_ in enumerate(ids)}; fs = []
    for t, e in zip(h.simplices, h.equations):
        t = [m[x] for x in t]; a, b, c = (q[ids[x]] for x in t)
        fs.append(tuple(t) if np.dot(np.cross(b - a, c - a), e[:3]) > 0 else (t[0], t[2], t[1]))
    stones.append((q[ids] * .5, np.array(fs), np.array([np.array([.055, .068, .085]) * R.uniform(.6, 1.5) for _ in fs])))

rocks = []
G = 42
for k in range(64):  # A: вылетели из разреза
    a, h = R.uniform(0, math.tau), R.uniform(.35, 1.2)
    sp = R.uniform(6, 21)
    v = np.array([math.cos(a) * .9, math.sin(a) * .7 - .55, h]) * sp
    s = R.choice([R.uniform(.12, .3), R.uniform(.35, .8)], p=[.6, .4])
    if s < .3:
        v *= 1.25  # крошка быстрее глыб
    rocks.append(dict(t=T.HIT + .008 + .04 * R.random() * (s > .3), p=HIT + [R.uniform(-.5, .5), R.uniform(-2, 1), .1], v=v, s=s, hold=k % 3 == 0))
for k in range(40):  # B: земля отрывается под сферой
    a, r = R.uniform(0, math.tau), R.uniform(1.5, 7.5)
    rocks.append(dict(t=R.uniform(2.75, 4.9), p=np.array([BALL[0] + math.cos(a) * r, BALL[1] + math.sin(a) * r, -.3]), v=np.array([0, 0, 2.]), s=R.uniform(.18, .62), hold=True))
for k in range(38):  # C: кольцо глыб в коллапсе
    a, r = k / 38 * math.tau + R.uniform(-.08, .08), R.uniform(4.2, 7.3)
    rocks.append(dict(t=T.COLLAPSE + R.uniform(0, .08), p=np.array([BALL[0] + math.cos(a) * r, BALL[1] + math.sin(a) * r, -.6]), v=np.array([0, 0, R.uniform(5, 11)]), s=R.uniform(.55, 1.55), hold=True, float=R.uniform(.9, 3.6)))
for k in range(58):  # D: взрыв
    a, h = R.uniform(0, math.tau), R.uniform(.15, 1.3)
    d = np.array([math.cos(a), math.sin(a), h]); sp = R.uniform(14, 36)
    if d[1] > .75 and abs(d[0]) < .4:
        d[0] += .8 * np.sign(d[0] + 1e-6)  # в героя не летят
    rocks.append(dict(t=T.PEAK + R.uniform(0, .3), p=BOOM + d * 2 - [0, 0, 1.6], v=d * sp, s=R.uniform(.16, .95), hold=False))
RP, RQ = np.zeros((601, len(rocks), 3)), np.zeros((601, len(rocks), 4))
for j, e in enumerate(rocks):
    p, v, q, w = e["p"].astype(float).copy(), e["v"].astype(float).copy(), quat(R.normal(size=3), R.uniform(0, 6)), R.normal(size=3) * R.uniform(3, 11)
    orb, hgt, sp = R.uniform(.75, 1.3) * RAD, R.uniform(.6, 10), R.uniform(.8, 1.8)
    blown = False
    RP[:, j], RQ[:, j] = p, q
    for f in range(601):
        t = SEC[f]
        if t < e["t"]:
            continue
        for _ in range(4):
            dt = 1 / 240
            c = p - BALL; rr = np.hypot(c[0], c[1]) + 1e-6
            hold = e["hold"] and not blown and ((t > 2.85 and t < T.COLLAPSE) or ("float" in e and t < T.PEAK))
            if hold and "float" in e:
                acc = np.array([0, 0, (e["float"] - p[2]) * 30 - v[2] * 7]) + np.array([-c[1], c[0], 0]) / rr * 4 - np.r_[v[:2], 0] * 2
            elif hold:  # вихрь: держит на круге, тянет вверх
                tang = np.array([-c[1], c[0], 0]) / rr
                wild = 1 + 1.6 * T.smooth(T.LOAD, 5.1, t)
                acc = (tang * sp * 4.5 * wild - v) * 2.2 + np.array([c[0], c[1], 0]) / rr * (orb - rr) * 5 + np.array([0, 0, (hgt - p[2]) * 3.2])
            else:
                acc = np.array([0, 0, -G]) - v * (.25 + .5 * (e["s"] < .3))
            if e["hold"] and not blown and t >= (T.PEAK if "float" in e else T.COLLAPSE):
                blown = True
                d = p - BOOM; d /= np.linalg.norm(d) + 1e-6
                if d[1] > .8 and abs(d[0]) < .35:
                    d[0] += .7 * np.sign(d[0] + 1e-6)
                v = d * R.uniform(16, 30) + [0, 0, R.uniform(4, 12)]; w = R.normal(size=3) * 9
            v = v + acc * dt; p = p + v * dt
            if p[2] < e["s"] * .32 and v[2] < 0 and not hold:
                p[2] = e["s"] * .32
                v = v * [.55, .55, -.3] if abs(v[2]) > 2.5 else v * [.9, .9, 0]
                w = w * (.55 if abs(v[2]) > .5 else .9)
            n = np.linalg.norm(w)
            if n > .02:
                q = mul(quat(w, n * dt * (.35 if hold else 1)), q); q /= np.linalg.norm(q)
        RP[f, j], RQ[f, j] = p, q
Q_ = np.concatenate([Q, RQ], 1)
for f in range(1, 601):
    s = (Q_[f] * Q_[f - 1]).sum(1) < 0
    Q_[f, s] *= -1
np.savez_compressed(out / "land.npz", pos=np.concatenate([P, RP], 1), rot=Q_, born=np.array([0] * len(plates) + [e["t"] for e in rocks]), size=np.array([1.] * len(plates) + [e["s"] for e in rocks]),
                    kind=np.array([-1] * len(plates) + [j % 6 for j in range(len(rocks))]),
                    **{f"{n}_{k}": a for n, m in meshes.items() for k, a in zip("vfc", m)},
                    **{f"plate{j}_{k}": np.array(a) for j, e in enumerate(plates) for k, a in zip("vfc", e[1:])},
                    **{f"stone{j}_{k}": a for j, e in enumerate(stones) for k, a in zip("vfc", e)}, plates=len(plates), hit=HIT, ball=BALL, boom=BOOM, radius=RAD)

# ------------------------------------------------ данные для Core.luau (оси Roblox)
RB = lambda a: np.stack([-a[..., 0], a[..., 2], a[..., 1]], -1)
names = list(H["names"]); pos, rot = H["pos"], H["rot"]


def turned(n, v):
    q = rot[:, names.index(n)]; w, u = q[:, :1], q[:, 1:]; o = np.broadcast_to(np.array(v, float), u.shape); c = np.cross(u, o)
    return o + 2 * (w * c + np.cross(u, c))


J = lambda n, v=(0, 0, 0): pos[:, names.index(n)] + turned(n, v)
tr = dict(base=H["edge"][:, 0], mid=H["edge"][:, 3], tip=H["edge"][:, -1], grip=J("handR"), chest=J("torso", (0, 0, .8)), hip=pos[:, names.index("pelvis")], head=J("head", (0, 0, .6)),
          back=turned("torso", (0, 1, 0)), side=turned("torso", (-1, 0, 0)), fistL=pos[:, names.index("fistL")], fistR=pos[:, names.index("fistR")], footL=pos[:, names.index("footL")], footR=pos[:, names.index("footR")],
          root=np.stack([0 * H["root"], -H["root"], 0 * H["root"]], 1))
json.dump(dict(tracks={k: RB(v).round(4).tolist() for k, v in tr.items()}, cracks=cracks, hit=RB(HIT).tolist(), ball=RB(BALL).tolist(), boom=RB(BOOM).tolist(), R=RAD,
               T={k: getattr(T, k) for k in ("HIT", "STEP", "LAND", "SPHERE", "LOAD", "COLLAPSE", "PEAK", "BLAST", "PULSES")}), open(out / "fx.json", "w"))
print("плит", len(plates), "камней", len(rocks), "трещин", len(cracks), {k: len(m[1]) for k, m in meshes.items()}, "удар", HIT.round(2))
