"""Пиратский лагерь и постройки для map_forms.py: палатки, бочки, сундук, гора золота, флаг, костёр, таверна, вышка."""
from map_forms import *

STRIPE = lambda n, a="Red", b="Cream": lambda u, v: a if int(u * n) % 2 == 0 else b


def pennant(f, at, long, high, paint, wave=0.5, n=8):
    f.sheet(lambda u, v: vec(at[0] + u * long, at[1] + (v - 0.5) * high * (1 - u * 0.92), at[2] + sin(u * 7) * wave * u), n, 1, paint)


def thatch(f, rows, paint=("Thatch", "ThatchB"), seed=1, drop=0.55):
    """крыша из листьев: ряды точек от края к коньку, у каждого слоя рваная бахрома"""
    r = random.Random(seed)
    for i in range(len(rows) - 1):
        a, b = rows[i], rows[i + 1]
        n = len(a)
        for j in range(n - 1):
            q = paint[(i + j) % 2]
            out = unit(np.cross(b[j] - a[j], a[j + 1] - a[j]))
            out = out if out[1] > 0 else -out
            lift = out * 0.28
            f.quad(a[j] + lift, a[j + 1] + lift, b[j + 1], b[j], q, True)
            for k in range(3):                              # бахрома
                p0, p1 = mix(a[j], a[j + 1], k / 3) + lift, mix(a[j], a[j + 1], (k + 1.12) / 3) + lift
                dn = unit(a[j] - b[j])
                f.tri(p0, p1, (p0 + p1) / 2 + dn * drop * r.uniform(0.7, 1.5) - UP * 0.12, q, True)


# ------------------------------------------------------------- палатка: полосатая ткань провисает между колышками, полы распахнуты
f = form("MapCampMesh", "tent1", reach=4.5)
W, H, L0 = 4.6, 6.6, 4.8


def slope(s):
    def fn(u, v):
        z = mix(-L0, L0, u)
        ridge = H - 0.45 * sin(u * pi) ** 0.8
        x = W * (v ** 0.92) * (1 + 0.05 * sin(u * 4 * TAU + 1.5) * v)
        y = ridge * (1 - v) ** 1.22 + 0.12 * (1 - v) + abs(sin(u * 4 * pi)) * 0.4 * v ** 6
        return vec(s * x, y + 0.02, z + (0.22 * sin(v * 3)) * (1 if u > 0.5 else -1) * (abs(u - 0.5) * 2) ** 3)
    return fn


for s in (-1, 1):
    f.sheet(slope(s), 16, 7, STRIPE(8))
    # кайма внизу
    f.sheet(lambda u, v, s=s: slope(s)(u, 0.93 + v * 0.07) + vec(s * 0.05, 0.03, 0), 16, 1, "GoldD")
    # пола откинута и подвязана верёвкой
    flap = lambda u, v, s=s: vec(s * mix(0.1 + 3.9 * v ** 0.95, 1.35 + 2.95 * v, u) + 0, (H - 0.1) * (1 - v) ** 1.2 * mix(1, 0.97, u), -L0 - 0.05 - sin(u * pi) * 0.55 * sin(v * pi) - u * 0.25 * v)
    f.sheet(lambda u, v, s=s: vec(s * mix(4.45 * v ** 0.94, 4.45 * v ** 0.94 * (0.52 + 0.4 * v ** 3), u), H * (1 - v) ** 1.22 + 0.1, -L0 - 0.02 - sin(u * TAU * 1.5) * 0.22 * v - u * 0.35 * sin(v * pi)), 5, 7, lambda u, v: "Cream" if u < 0.8 else "GoldD")
    f.ball((s * 2.45, 2.35, -L0 - 0.35), 0.2, "Gold", 0)
    # опоры: две жерди крест-накрест выходят над коньком
    for z in (-L0 - 0.12, L0 + 0.12):
        f.tube([(s * (W + 0.35), -0.3, z), (s * -0.75, H + 1.15, z)], [0.19, 0.14], 6, "Dark")
    for i in range(3):                                      # растяжки и колышки
        z = (-0.72, 0.0, 0.72)[i] * L0
        f.tube([slope(s)((z / L0 + 1) / 2, 0.62) + vec(s * 0.05, 0, 0), (s * (W + 2.0), 0.35, z * 1.08)], 0.045, 3, "Rope", caps=False)
        f.beam((s * (W + 2.12), -0.3, z * 1.08), (s * (W + 1.9), 0.62, z * 1.08), 0.2, "Dark")
f.sheet(lambda u, v: vec((u * 2 - 1) * W * v ** 0.93, H * (1 - v) ** 1.22 + 0.05, L0 - 0.1), 6, 7, "Cream")       # задняя стенка
f.tube([(0, H + 0.12, -L0 - 0.9), (0, H - 0.1, 0), (0, H + 0.12, L0 + 0.9)], 0.17, 6, "Dark")
for z in (-L0 - 0.9, L0 + 0.9):
    f.ball((0, H + 0.12, z), 0.28, "Gold", 1)
f.sheet(lambda u, v: vec((u - 0.5) * 5, 0.09, mix(-L0 - 1.6, 2.6, v)), 1, 9, lambda u, v: ("Navy", "Gold", "Navy", "Red")[int(v * 9) % 4])   # коврик
f.box((-1.9, 0.55, 1.4), (1.8, 0.7, 4.2), "Cream", cut=0.25)                                    # постель
f.box((-1.9, 0.98, 2.9), (1.5, 0.45, 1.0), "Red", cut=0.18)

# ------------------------------------------------------------- шатёр капитана: круглый, полосатая крыша с зубцами
f = form("MapCampMesh", "tent2", reach=6.0)
N, R0, E0, TOPY = 24, 8.4, 7.2, 14.6
roof = lambda u, v: vec(cos(u * TAU), 0, sin(u * TAU)) * mix(R0 * (1 + 0.035 * cos(u * TAU * 12)), 0.35, v) + UP * (E0 + (TOPY - E0) * (0.42 * v + 0.58 * v ** 2.6) - 0.35 * sin(v * pi) * (0.5 - 0.5 * cos(u * TAU * 12)))
f.sheet(roof, 48, 5, STRIPE(24))
for i in range(N):                                          # зубцы по краю
    pts = [roof((i + k / 4) / N, 0) for k in range(5)]
    low = [p - UP * (0.35 + 1.05 * sin(k / 4 * pi) ** 0.6) + vec(p[0], 0, p[2]) * 0.012 for k, p in enumerate(pts)]
    q = "Cream" if i % 2 == 0 else "Red"
    for k in range(4):
        f.quad(pts[k], pts[k + 1], low[k + 1], low[k], q, True)
        f.quad(low[k], low[k + 1], low[k + 1] - UP * 0.16, low[k] - UP * 0.16, "Gold", True)
wall = lambda u, v: (lambda a: vec(cos(a), 0, sin(a)) * (R0 - 0.75 + 0.2 * cos(u * 62)) + UP * mix(0, E0 + 0.1, v))(mix(-pi / 2 + 0.62, 1.5 * pi - 0.62, u))
f.sheet(wall, 42, 2, lambda u, v: "Cream" if int(u * 14) % 2 == 0 else "Red")
for s in (-1, 1):                                           # занавесы у входа собраны к столбам
    f.sheet(lambda u, v, s=s: (lambda a, k: vec(cos(a), 0, sin(a)) * (R0 - 0.6 + 0.25 * sin(u * 14)) + UP * mix(0.05, E0, v))(-pi / 2 + s * mix(0.64, 0.64 - 0.5 * (0.35 + 0.65 * abs(v - 0.35) ** 0.9 * 1.4), u), 0), 7, 7, "Navy")
    a = -pi / 2 + s * 0.66
    f.tube([vec(cos(a) * (R0 + 0.1), -0.3, sin(a) * (R0 + 0.1)), vec(cos(a) * (R0 + 0.1), E0 + 0.4, sin(a) * (R0 + 0.1))], 0.24, 7, "Dark")
    f.ball((cos(a) * (R0 + 0.1), E0 + 0.6, sin(a) * (R0 + 0.1)), 0.42, "Gold", 1)
for i in range(8):                                          # растяжки
    a = -pi / 2 + (i + 0.5) / 8 * TAU
    p = vec(cos(a), 0, sin(a))
    f.tube([p * R0 + UP * (E0 + 0.05), p * (R0 + 3.4) + UP * 0.3], 0.05, 3, "Rope", caps=False)
    f.beam(p * (R0 + 3.6) - UP * 0.3, p * (R0 + 3.25) + UP * 0.7, 0.24, "Dark")
f.tube([(0, -0.2, 0), (0, TOPY + 4.6, 0)], 0.22, 7, "Dark")
f.lathe([(0.5, 0), (0.62, 0.3), (0.3, 0.7)], 8, "Gold", at=(0, TOPY - 0.2, 0))
pennant(f, (0.15, TOPY + 3.7, 0), 4.6, 1.7, "Red")
f.sheet(lambda u, v: vec(cos(u * TAU) * v * 5.4, 0.08, sin(u * TAU) * v * 5.4), 20, 4, lambda u, v: ("Gold", "Red", "Navy", "Gold")[int(v * 4)])

# ------------------------------------------------------------- бочка, ящик, сундук
f = form("MapLootMesh", "barrel1", reach=1.2)
prof = [(1.02, 0), (1.2, 0.45), (1.34, 1.2), (1.36, 1.6), (1.34, 2.0), (1.2, 2.75), (1.02, 3.2)]
f.lathe(prof + [(0.92, 3.2), (0.9, 3.05)], 11, lambda i, j: ("Wood", "WoodB", "WoodC", "WoodB")[j % 4] if i < 6 else "Dark")
for y, r in ((0.42, 1.2), (1.05, 1.32), (2.1, 1.33), (2.72, 1.21)):
    f.lathe([(r - 0.02, y - 0.13), (r + 0.075, y - 0.11), (r + 0.075, y + 0.11), (r - 0.02, y + 0.13)], 11, "Iron", caps=False)
f = form("MapLootMesh", "crate1", reach=1.0)
f.box((0, 1.33, 0), (2.3, 2.3, 2.3), "Dark")              # щели между досками тёмные
for ax in range(3):
    for s in (-1, 1):
        for i in range(4):                                  # доски стенок
            a, b = [(1, 2), (2, 0), (0, 1)][ax]
            q = []
            for e, g in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                m = [0, 1.32, 0]
                m[ax] += s * (1.24 - (i % 2) * 0.05); m[a] += -0.9 + i * 0.6 + e * 0.28; m[b] += g * 1.2
                q.append(vec(*m))
            f.quad(*(q if s > 0 else q[::-1]), ("WoodC", "Wood", "WoodC", "Wood")[(i + ax) % 4])
for x in (-1, 1):
    for y in (-1, 1):
        for c, sz in (((x, y, 0), (0.42, 0.42, 2.72)), ((x, 0, y), (0.42, 2.72, 0.42)), ((0, x, y), (2.72, 0.42, 0.42))):
            f.box((c[0] * 1.17, c[1] * 1.17 + 1.36, c[2] * 1.17), sz, "WoodB")
for s in (-1, 1):
    f.beam((-0.95, 0.4, s * 1.26), (0.95, 2.3, s * 1.26), 0.3, "WoodB", h=0.12, up=(0, 0, 1))


def coin(f, p, r, m, paint="Gold"):
    rows = [[vec(*p) + m @ vec(cos(a) * r, y, sin(a) * r) for a in (j / 6 * TAU for j in range(6))] for y in (-0.05, 0.05)]
    f.rows(rows, paint, flip=True, caps=False)
    f.poly(rows[1][::-1], paint, True)


def heap(f, at, rx, rz, h, n, seed, coins=1.0):
    """горка золота: бугор, монеты, камни"""
    r = random.Random(seed)
    at = vec(*at)
    f.rows([[at + vec(cos(a) * rx * k, h * (1 - k * k) ** 0.9 * (1 + 0.16 * sin(a * 3 + k * 9 + seed)) - 0.02, sin(a) * rz * k) for a in (j / 12 * TAU for j in range(12))] for k in (1.0, 0.82, 0.58, 0.3, 0.08)], lambda i, j: "Gold" if (i * 5 + j * 3) % 4 else "GoldD", flip=True)
    for i in range(n):
        a, k = r.uniform(0, TAU), r.uniform(0.05, 1.06) ** 0.6
        y = h * max(0, 1 - k * k) ** 0.9
        coin(f, at + vec(cos(a) * rx * k, y + 0.1, sin(a) * rz * k), r.uniform(0.2, 0.3) * coins, rot(r.uniform(-0.8, 0.8), a, r.uniform(-0.8, 0.8)), "Gold" if i % 3 else "GoldD")


f = form("MapLootMesh", "chest1", reach=1.6)
for i in range(3):
    for s in (-1, 1):
        f.box((0, 0.3 + i * 0.56, s * 1.13), (3.5, 0.53, 0.2), ("Wood", "WoodB", "WoodC")[i])
        f.box((s * 1.7, 0.3 + i * 0.56, 0), (0.2, 0.53, 2.2), ("WoodB", "WoodC", "Wood")[i])
f.box((0, 0.08, 0), (3.6, 0.16, 2.4), "Dark")
for x in (-1.72, -0.62, 0.62, 1.72):
    for s in (-1, 1):
        f.box((x, 0.87, s * 1.22), (0.32, 1.78, 0.12), "GoldD", cut=0.03)
LID = rot(math.radians(-62))
lid = lambda x, a, r: vec(0, 1.75, 1.15) + LID.T @ vec(x, sin(a) * r * 0.95, -1.15 + cos(a) * r)
arc = [i / 7 * pi for i in range(8)]
f.rows([[lid(x, a, 1.24) for a in arc] + [lid(x, a, 1.02) for a in arc[::-1]] for x in (-1.8, 1.8)], lambda i, j: ("Wood", "WoodC", "WoodB")[j % 3] if j < 7 else "Dark", flip=True)
for x in (-1.72, -0.62, 0.62, 1.72):
    f.rows([[lid(x + e, a, 1.33) for a in arc] + [lid(x + e, a, 1.2) for a in arc[::-1]] for e in (-0.16, 0.16)], "GoldD", flip=True)
heap(f, (0, 1.15, 0), 1.6, 1.02, 1.0, 15, 3)
for i, (x, z, q) in enumerate(((-0.8, -0.3, "GemR"), (0.7, 0.2, "GemG"), (0.1, -0.6, "GemB"))):
    f.ball((x, 1.95, z), 0.3, q, 0)
f.box((0, 1.35, -1.3), (0.62, 0.72, 0.14), "Gold", cut=0.05)

f = form("MapLootMesh", "loot1", reach=2.4)                 # гора сокровищ
heap(f, (0, 0, 0), 5.2, 4.2, 3.4, 70, 7, 1.25)
heap(f, (4.2, 0, 1.2), 2.6, 2.4, 1.4, 22, 8, 1.1)
r = random.Random(4)
for i in range(12):
    a, k = r.uniform(0, TAU), r.uniform(0.2, 0.9)
    f.ball((cos(a) * 5 * k, 3.4 * (1 - k * k) ** 0.9 + 0.2, sin(a) * 4 * k), r.uniform(0.32, 0.5), ("GemR", "GemG", "GemB")[i % 3], 0)
for x, z, t in ((-2.2, -1.9, 0.3), (1.6, -2.4, -0.4)):      # кубки
    f.lathe([(0.55, 0), (0.5, 0.12), (0.14, 0.3), (0.14, 0.85), (0.5, 1.15), (0.68, 1.9), (0.58, 1.9), (0.4, 1.3)], 9, "Gold", at=(x, 1.7, z))
for x, z, a in ((0.6, 0.4, 0.35), (-1.8, 0.9, -0.5)):       # сабли воткнуты в золото
    m = rot(0.25, a, a * 0.7)
    o = vec(x, 2.4, z)
    f.rows([[o + m @ vec(px * w + 0.35 * (y / 4) ** 2, y, pz * w) for px, pz in ((-0.22, 0), (0, 0.06), (0.22, 0), (0, -0.06))] for y, w in ((0, 0.6), (1.6, 1), (3.4, 1.15))], "Bone")
    f.box(o + m @ vec(0.24, 3.45, 0), (1.1, 0.2, 0.36), "Gold", m)
    f.box(o + m @ vec(0.3, 4.05, 0), (0.24, 1.0, 0.24), "Dark", m)

# ------------------------------------------------------------- флаг со своей эмблемой, костёр
f = form("MapCampMesh", "flag1", reach=1.0, dim=0.4)
cloth = lambda u, v: vec(0.1 + u * 7.4, (v - 0.5) * 5 - 0.5 * u * u + 0.12 * sin(u * 9), sin(u * 7.5 - v * 1.2) * 0.62 * u ** 0.7)
f.sheet(cloth, 16, 8, "Ink")
stamp(f, cloth, 0.5, 0.5, (0.27, 0.4), 16, 8, 0.035, both=True)
f = form("MapCampMesh", "fire1", reach=1.6)
for i in range(9):
    a = i / 9 * TAU
    f.ball((cos(a) * 1.75, 0.22, sin(a) * 1.75), 0.52, "Stone" if i % 2 else "StoneB", 1, 0.16, i, (1.1, 0.8, 0.9))
for i in range(6):
    a = i / 6 * TAU + 0.2
    f.tube([(cos(a) * 1.3, 0.12, sin(a) * 1.3), (cos(a + 2.7) * 0.32, 1.7, sin(a + 2.7) * 0.32)], [0.24, 0.17], 6, "Dark" if i % 2 else "WoodB")
f.lathe([(1.35, 0.03), (0.9, 0.16), (0.1, 0.24)], 10, "Ash")
# пламя: языки закручены и сужаются. Снаружи оранжевые, внутри жёлтые, игра делает их светящимися
PAINTS.update({"Fire": ("FFA63A", "F0481C"), "FireB": ("FFF0A0", "FFB52E")})
for name, paint, tongues in (("flame1", "Fire", ((0, 0, 0.95, 4.3), (0.62, 0.2, 0.6, 2.9), (-0.5, 0.45, 0.62, 3.3), (-0.15, -0.62, 0.55, 2.5))), ("flame2", "FireB", ((0.05, -0.25, 0.62, 2.7), (0.45, -0.4, 0.36, 1.7), (-0.42, -0.3, 0.36, 1.9)))):
    f = form("MapCampMesh", name, reach=1.0, dim=0.15)
    for k, (x, z, w, h) in enumerate(tongues):
        rows = []
        for i in range(8):
            t = i / 7
            q = w * (sin(clamp(0.16 + t * 0.84) ** 0.72 * pi) ** 0.9 + 0.02) * (1 - 0.25 * t)
            c = vec(x + sin(t * 4 + k * 2) * 0.24 * t * h * 0.4, 0.3 + t * h, z + cos(t * 3.4 + k) * 0.2 * t * h * 0.4)
            rows.append([c + vec(cos(a) * q, 0, sin(a) * q) for a in (j / 7 * TAU + t for j in range(7))])
            for p in rows[-1]:
                f.p(p, 0.35 + 0.75 * (1 - t))
        f.rows(rows, paint, flip=True)

# ------------------------------------------------------------- рыбацкая хижина (tavern1): доски, свайный помост, крыша из листьев, вывеска
f = form("MapTownMesh", "tavern1", reach=5.0)
r = random.Random(12)
for i in range(16):
    f.box((-8.25 + i * 1.1, 0.75, 0), (1.04, 0.36, 15.4), ("Wood", "WoodB", "WoodC")[i % 3], cut=0.05)
for x in (-7.8, 0, 7.8):
    for z in (-7, 0, 7):
        f.tube([(x, -0.6, z), (x, 0.7, z)], 0.42, 7, "Dark")
Y0, WH, X1, Z0, Z1 = 0.93, 6.6, 6.4, -2.6, 6.4
for side in (("x", -X1), ("x", X1), ("z", Z1), ("z", Z0)):  # стены из досок разной ширины
    a0, a1 = (Z0, Z1) if side[0] == "x" else (-X1, X1)
    n = 11 if side[0] == "x" else 15
    for i in range(n):
        q = mix(a0, a1, (i + 0.5) / n)
        w = (a1 - a0) / n - 0.05
        door = side == ("z", Z0) and abs(q) < 1.75
        win = side == ("z", Z0) and 2.6 < abs(q) < 5.3 or side[0] == "x" and abs(q - 1.9) < 1.5
        for lo, hi in ((5.1, WH),) if door else ((0, 1.9), (4.6, WH)) if win else ((0, WH),):
            m = (side[1], Y0 + (lo + hi) / 2, q) if side[0] == "x" else (q, Y0 + (lo + hi) / 2, side[1])
            f.box(m, (0.34, hi - lo, w) if side[0] == "x" else (w, hi - lo, 0.34), ("Wood", "WoodB", "WoodC", "WoodB")[r.randrange(4)])
for x in (-X1, X1):
    for z in (Z0, Z1):
        f.tube([(x, 0.6, z), (x, Y0 + WH + 0.4, z)], 0.4, 7, "Dark")
for s in (-1, 1):                                           # ставни и рамы
    f.box((s * 3.95, Y0 + 3.25, Z0 - 0.02), (3.1, 0.24, 0.5), "Dark")
    f.box((s * 3.95, Y0 + 3.25, Z0 - 0.02), (0.24, 2.8, 0.5), "Dark")
    for y in (1.82, 4.68):
        f.box((s * 3.95, Y0 + y, Z0 - 0.1), (3.5, 0.3, 0.66), "Dark")
    f.box((s * 1.85, Y0 + 2.6, Z0 - 0.1), (0.36, 5.3, 0.66), "Dark")
    f.tube([(s * 7.9, 0.7, -7.2), (s * 7.9, 6.2, -7.2)], 0.3, 7, "Dark")
    f.beam((s * 7.9, 4.6, -7.2), (s * 5.9, 6.2, -7.0), 0.24, "Dark")
f.box((0, Y0 + 5.3, Z0 - 0.1), (4.1, 0.36, 0.66), "Dark")
f.beam((-8.4, 6.3, -7.2), (8.4, 6.3, -7.2), 0.4, "Dark")
for s in (-1, 1):                                           # крыша: длинные скаты, спереди навес
    e = (-8.6, 5.6) if s < 0 else (8.2, 6.0)
    rows = [[vec(x, mix(e[1], 13.4, k) + 0.5 * sin(k * pi) * -1 + 0.12 * sin(x * 2.1 + k * 7), mix(e[0], 0.9, k)) for x in (mix(-9.2, 9.2, j / 14) * mix(1.0, 0.9, k) for j in range(15))] for k in (0, 0.27, 0.52, 0.76, 1.0)]
    thatch(f, rows if s < 0 else rows, seed=20 + s)
for x in (-1, 1):                                           # фронтоны
    f.tri(vec(x * X1, Y0 + WH, Z0), vec(x * X1, Y0 + WH, Z1), vec(x * X1, 12.6, 1.1), "WoodB", True)
f.tube([(-9.2, 13.5, 0.9), (9.2, 13.5, 0.9)], 0.42, 7, "Dark")
for s in (-1, 1):                                           # перила помоста
    for x in (3.0, 5.4, 7.8):
        f.tube([(s * x, 0.9, -7.5), (s * x, 2.9, -7.5)], 0.16, 6, "Dark")
    f.beam((s * 2.9, 2.9, -7.5), (s * 8.0, 2.9, -7.5), 0.3, "WoodC")
f.box((0, 7.9, -8.6), (6.6, 2.7, 0.36), "WoodC", rot(0.12), 0.1)
for y in (-1.25, 1.25):
    f.box(vec(0, 7.9, -8.62) + rot(0.12) @ vec(0, y, 0), (7.0, 0.32, 0.5), "Dark", rot(0.12))
q = rot(0.12)                                               # на вывеске рыба: таверна теперь в центре порта, тут рыбацкая хижина
P = lambda x, y, z: vec(0, 7.9, -8.86) + q @ vec(x, y, z)
f.ball(P(-0.2, 0, 0), 1.0, "Navy", 1, sq=(1.15, 0.62, 0.2), m=q)
f.poly([P(0.7, 0, -0.12), P(1.55, 0.7, -0.12), P(1.3, 0, -0.12), P(1.55, -0.7, -0.12)], "Gold", True)
f.poly([P(-0.5, 0.5, -0.1), P(0.1, 1.0, -0.1), P(0.4, 0.45, -0.1)], "Gold", True)
f.ball(P(-0.85, 0.16, -0.16), 0.14, "Cream", 0)
for s in (-1, 1):
    f.box(P(s * 2.1, 0, 0), (0.24, 1.5, 0.2), "Dark", rot(0.12, 0, s * 0.7)); f.box(P(s * 2.1, 0, 0), (0.24, 1.5, 0.2), "Dark", rot(0.12, 0, -s * 0.7))

# ------------------------------------------------------------- дозорная вышка
f = form("MapTownMesh", "tower1", reach=5.0)
for x in (-1, 1):
    for z in (-1, 1):
        f.tube([(x * 4.0, -0.8, z * 4.0), (x * 3.3, 7, z * 3.3), (x * 2.8, 14, z * 2.8)], [0.5, 0.42, 0.38], 7, "Dark")
        f.tube([(x * 3.7, 14, z * 3.7), (x * 3.6, 20.4, z * 3.6)], 0.24, 6, "Dark")
    for y0, y1, a, b in ((1.5, 7, 3.85, 3.3), (7, 13, 3.3, 2.85)):
        for t in (-1, 1):
            f.beam((x * a, y0, t * a), (x * b, y1, -t * b), 0.34, "WoodB")
            f.beam((t * a, y0, x * a), (-t * b, y1, x * b), 0.34, "WoodB")
    for e in (0, 1):
        f.beam(*(((x * 3.32, 7, -3.4), (x * 3.32, 7, 3.4)) if e else ((-3.4, 7, x * 3.32), (3.4, 7, x * 3.32))), 0.4, "Dark")
for i in range(9):
    f.box((-3.95 + i * 0.99, 14.1, 0), (0.94, 0.4, 8.8), ("Wood", "WoodB", "WoodC")[i % 3], cut=0.05)
for s in (-1, 1):                                           # борта, у лестницы проём
    for i in range(9):
        h = 1.9 + 0.25 * sin(i * 2.3)
        f.box((s * 4.2, 14.2 + h / 2, -3.9 + i * 0.97), (0.26, h, 0.86), ("WoodB", "Wood", "WoodC")[i % 3])
        if s > 0 or abs(i - 4) > 1:
            f.box((-3.9 + i * 0.97, 14.2 + h / 2, s * 4.2), (0.86, h, 0.26), ("Wood", "WoodC", "WoodB")[i % 3])
rows = [[vec(cos(a) * q, y, sin(a) * q) for a in (j / 12 * TAU for j in range(13))] for q, y in ((6.6, 19.6), (4.5, 21.6), (2.4, 23.4), (0.3, 24.8))]
thatch(f, rows, seed=5, drop=0.8)
f.tube([(0, 24, 0), (0, 31.4, 0)], 0.17, 6, "Dark")
for s in (-1, 1):                                           # лестница
    f.tube([(s * 0.95, -0.4, -6.4), (s * 0.95, 15.8, -4.4)], 0.17, 6, "Dark")
for i in range(11):
    f.beam((-1, 0.9 + i * 1.3, -6.24 + i * 0.16), (1, 0.9 + i * 1.3, -6.24 + i * 0.16), 0.24, "WoodC")
