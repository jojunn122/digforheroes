#!/usr/bin/env python3
"""СЕТКИ: python land.py папка -> land.npz. Площадка тестового места, плиты кратера и камни. Кратер лежит в своих осях: центр 0, верх +Z,
в игре его разворачивает нормаль поверхности. Движение плит и камней считает src/AzureSlashDestruction.luau формулой от времени."""
import math, sys
from pathlib import Path
import numpy as np
from scipy.spatial import Voronoi, ConvexHull
out = Path(sys.argv[1]).resolve()
R = np.random.default_rng(11)


def cells(span, need, keep):
    pts = np.zeros((0, 2))
    for q in R.uniform(-span, span, (90000, 2)):
        if not len(pts) or np.min(np.hypot(*(pts - q).T)) > need(q):
            pts = np.vstack([pts, q])
    V = Voronoi(pts); res = []
    for reg in V.point_region:
        r = V.regions[reg]
        if -1 in r or not r:
            continue
        p = V.vertices[r]; c = p.mean(0)
        if keep(c, p):
            res.append((c, p[np.argsort(np.arctan2(*(p - c).T[::-1]))]))
    return res


def slab(c, poly, deep, lift, tint, gap):
    n = len(poly); d = poly - c; ln = np.linalg.norm(d, axis=1, keepdims=True)
    at = lambda g: c + d * (1 - np.minimum(g / ln, .4))
    v = np.concatenate([np.c_[at(gap + .07), np.full(n, lift)], np.c_[at(gap), np.full(n, lift - .07)], np.c_[at(gap + .1 * deep), np.full(n, -deep) + R.uniform(-.2, .2, n) * deep], [[*c, lift + R.uniform(-.01, .03)]]])
    f, col, base = [], [], np.array([0.050, 0.062, 0.078]) * tint
    for a in range(n):
        b = (a + 1) % n
        f += [(3 * n, a, b), (a, n + a, n + b), (a, n + b, b), (n + a, 2 * n + a, 2 * n + b), (n + a, 2 * n + b, n + b)]
        col += [base * R.uniform(.93, 1.07), base * 1.15, base * 1.15, base * .55, base * .5]
    return v, f, col


def hull(q, tone):
    h = ConvexHull(q); ids = h.vertices; m = {v: n for n, v in enumerate(ids)}; fs = []
    for t, e in zip(h.simplices, h.equations):
        a, b, c = (q[x] for x in t); t = [m[x] for x in t]
        fs.append(tuple(t) if np.dot(np.cross(b - a, c - a), e[:3]) > 0 else (t[0], t[2], t[1]))
    return q[ids], fs, [tone * R.uniform(.6, 1.4) for _ in fs]


def merge(items):
    v, f, c, o = [], [], [], 0
    for a, b, k in items:
        v.append(a); f += [tuple(q + o for q in t) for t in b]; c += list(k); o += len(a)
    return np.concatenate(v), np.array(f), np.array(c)


M = {}
near = lambda q: math.hypot(*q)
ground = cells(190, lambda q: (1.6 + 2.2 * R.random() ** 2) * (1 + max(0, near(q) - 25) / 30), lambda c, p: np.abs(p).max() < 210)
ground.sort(key=lambda e: near(e[0]))
M["ground"] = merge([slab(c, p, .7, R.uniform(-.05, .0), R.uniform(.72, 1.25), R.uniform(.015, .05) * (1 + near(c) / 60)) for c, p in ground])
crags = []
for k in range(54):
    a, r = k / 54 * math.tau + R.uniform(-.05, .05), R.uniform(178, 215); s = R.uniform(9, 24)
    q = R.normal(size=(26, 3)); q /= np.linalg.norm(q, axis=1, keepdims=True); q = q * [s * R.uniform(.8, 2), s * R.uniform(.6, 1.2), s * R.uniform(.5, 1.3)]; q[:, 0] += q[:, 2] * R.uniform(-.8, .8)
    v, f, c = hull(q, np.array([.02, .028, .038])); crags.append((v + [math.cos(a) * r, math.sin(a) * r, -3], f, c))
M["crags"] = merge(crags)


def noise(p, seed):
    g = np.random.default_rng(seed).random((32, 32, 32)); f = np.floor(p).astype(int); u = p - f; u = u * u * (3 - 2 * u); o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                o = o + g[(f[:, 0] + a) % 32, (f[:, 1] + b) % 32, (f[:, 2] + c) % 32] * (u[:, 0] if a else 1 - u[:, 0]) * (u[:, 1] if b else 1 - u[:, 1]) * (u[:, 2] if c else 1 - u[:, 2])
    return o


nu, nv = 120, 40
A, E = np.meshgrid(np.linspace(0, math.tau, nu, endpoint=False), np.linspace(-.1, math.pi / 2, nv))
D = np.stack([np.cos(A) * np.cos(E), np.sin(A) * np.cos(E), np.sin(E)], -1).reshape(-1, 3)
cl = np.clip((sum(noise(D * [3, 3, 9] * 2 ** k + k * 7, k) * .5 ** k for k in range(5)) / 1.94 - .36) * 2.6, 0, 1); hz = np.exp(-np.maximum(D[:, 2], 0) * 5)
sky = np.array([.0035, .006, .011]) + cl[:, None] * np.array([.016, .026, .042]) * (.5 + .9 * hz[:, None]) + hz[:, None] * np.array([.008, .016, .026])
sf = [t for a in range(nv - 1) for b in range(nu) for p, r, s, q in [(a * nu + b, a * nu + (b + 1) % nu, (a + 1) * nu + (b + 1) % nu, (a + 1) * nu + b)] for t in ((p, s, r), (p, q, s))]
M["sky"] = (D * 620, np.array(sf), sky)

crater = [e for e in cells(34, lambda q: 2.5 + 2.2 * R.random() + .05 * near(q), lambda c, p: 1.5 < near(c) < 24)]
plates = []
for c, p in crater:
    v, f, col = slab(c, p, R.uniform(1.3, 2.4), 0, R.uniform(.8, 1.3), R.uniform(.05, .15))
    plates.append((v - [*c, -.6], f, col, [*c, -.6]))
stones = []
for k in range(6):
    q = R.normal(size=(15, 3)); q /= np.linalg.norm(q, axis=1, keepdims=True); q *= [1, R.uniform(.55, .9), R.uniform(.45, .8)]
    stones.append(hull(q * .5, np.array([.06, .074, .092])))
np.savez_compressed(out / "land.npz", plates=len(plates), spots=np.array([e[3] for e in plates]),
                    **{f"{n}_{k}": np.array(a) for n, m in M.items() for k, a in zip("vfc", m)},
                    **{f"plate{j}_{k}": np.array(a) for j, e in enumerate(plates) for k, a in zip("vfc", e)}, **{f"stone{j}_{k}": np.array(a) for j, e in enumerate(stones) for k, a in zip("vfc", e)})
print("плит", len(plates), {k: len(m[1]) for k, m in M.items()})
