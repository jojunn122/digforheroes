"""Корабль, лодка, обломки, дальние острова для map_forms.py. Нос корабля смотрит в +X, палуба на высоте 4 (по ней ходят, опору ставит сервер)."""
from map_forms import *
from map_camp import thatch, pennant

HULL = ["Dark", "Dark", "WoodB", "Wood", "Gold", "Red", "WoodB", "Wood", "Gold"]     # пояса обшивки снизу вверх


def shape(x):
    """половина ширины палубы и подъём борта к носу и корме"""
    t = clamp((x - 9) / 18.6)
    w = 6.75 * (1 - t ** 2.1) ** 0.78 * (1 - 0.1 * clamp((-14 - x) / 9))
    up = 1.9 * clamp((x - 8) / 19) ** 1.8 + 1.0 * clamp((-9 - x) / 13) ** 1.5
    return max(w, 0.16), up


def ribs(x):
    w, up = shape(x)
    bow = clamp((x - 14) / 13)
    lev = [(-4.6, 0.22), (-3.0, 0.62), (-1.4, 0.86), (0.4, 0.985), (1.7, 1.03), (2.15, 1.04), (3.35, 1.03), (4.1, 1.01), (5.75, 0.985), (6.3, 1.0)]
    out = []
    for i, (y, k) in enumerate(lev):
        k = mix(k, k ** 2.2, bow)
        out.append((w * k + (0.1 if HULL[min(i, 8)] == "Gold" else 0), y + up * clamp((y - 1) / 5) + bow * 0.6 * clamp((1 - y) / 5)))
    return out


f = form("MapShipMesh", "ship1", reach=5.0)
XS = [-22, -19, -15.5, -12.5, -9, -5.5, -1.6, 1.5, 4.6, 8, 11, 14, 17, 19.5, 22, 24, 25.8, 27.2]
R = [ribs(x) for x in XS]
for s in (-1, 1):
    for i in range(len(XS) - 1):
        gap = s > 0 and -1.7 <= XS[i] < 4.5                 # проём в борту под трап
        for j in range(9 if not gap else 7):
            q = [vec(XS[i], R[i][j][1], s * R[i][j][0]), vec(XS[i + 1], R[i + 1][j][1], s * R[i + 1][j][0]), vec(XS[i + 1], R[i + 1][j + 1][1], s * R[i + 1][j + 1][0]), vec(XS[i], R[i][j + 1][1], s * R[i][j + 1][0])]
            f.quad(*(q if s > 0 else q[::-1]), HULL[j] if (i + j) % 5 or HULL[j] in ("Gold", "Red") else "WoodC")
        if not gap:                                         # борт изнутри и планширь
            a, b = R[i], R[i + 1]
            q = [vec(XS[i], 4.0, s * (a[8][0] - 0.45)), vec(XS[i + 1], 4.0, s * (b[8][0] - 0.45 * min(1, b[8][0]))), vec(XS[i + 1], b[9][1], s * (b[8][0] - 0.45 * min(1, b[8][0]))), vec(XS[i], a[9][1], s * (a[8][0] - 0.45))]
            f.quad(*(q[::-1] if s > 0 else q), "Wood" if i % 2 else "WoodB")
            f.beam((XS[i], a[9][1] + 0.12, s * (a[9][0] - 0.2)), (XS[i + 1], b[9][1] + 0.12, s * (b[9][0] - 0.2)), 0.85, "Dark", h=0.36)
f.poly([vec(-22, R[0][j][1], -R[0][j][0]) for j in range(10)] + [vec(-22, R[0][j][1], R[0][j][0]) for j in range(9, -1, -1)], "WoodB", True)
for i in range(len(XS) - 1):                                # палуба досками вдоль
    a, b = R[i][8][0] - 0.3, R[i + 1][8][0] - 0.3
    for j in range(12):
        u, v = -1 + j / 6, -1 + (j + 1) / 6
        f.quad(vec(XS[i], 4.03, a * u), vec(XS[i], 4.03, a * v), vec(XS[i + 1], 4.03, b * v), vec(XS[i + 1], 4.03, b * u), ("WoodC", "Wood", "WoodC", "WoodB")[(i // 3 * 2 + j) % 4])

# корма: каюта, балкон, окна горят
for i in range(12):
    z = -6.05 + i * 1.1
    f.box((-12.6, 6.5, z), (0.4, 5.0, 1.04), ("Wood", "WoodB", "WoodC")[i % 3])
for s in (-1, 1):
    f.beam((-22, 7.4, s * 6.15), (-12.6, 7.4, s * 6.35), 0.5, "Wood", h=3.4)
    for x in (-20, -16.6, -13.6):
        f.box((x, 7.4, s * 6.55), (1.7, 1.9, 0.25), "Glow"); f.box((x, 7.4, s * 6.62), (0.2, 1.9, 0.3), "Gold"); f.box((x, 7.4, s * 6.62), (1.7, 0.2, 0.3), "Gold")
        for e in (-1, 1):
            f.box((x + e * 0.95, 7.4, s * 6.6), (0.25, 2.4, 0.4), "Gold"); f.box((x, 7.4 + e * 1.05, s * 6.6), (2.1, 0.25, 0.4), "Gold")
f.box((-12.35, 6.1, 0), (0.3, 4.0, 2.6), "Dark"); f.box((-12.2, 6.1, 0.8), (0.3, 0.4, 0.3), "Gold")
for s in (-1, 1):
    f.box((-12.35, 6.7, s * 3.6), (0.3, 1.8, 1.8), "Glow"); f.box((-12.25, 6.7, s * 3.6), (0.3, 0.2, 1.8), "Gold"); f.box((-12.25, 6.7, s * 3.6), (0.3, 1.8, 0.2), "Gold")
for i in range(12):                                         # верхняя палуба
    f.box((-17.6, 9.2, -6.27 + i * 1.14), (11.4, 0.36, 1.08), ("WoodC", "Wood", "WoodB")[i % 3], cut=0.05)
for x0, x1, z0, z1 in ((-23.2, -12.1, -6.7, -6.7), (-23.2, -12.1, 6.7, 6.7), (-23.2, -23.2, -6.7, 6.7), (-12.1, -12.1, -6.7, 6.7)):
    f.beam((x0, 9.2, z0), (x1, 9.2, z1), 0.42, "GoldD", h=0.5)
    f.beam((x0, 11.3, z0), (x1, 11.3, z1), 0.42, "Dark", h=0.32)
    for i in range(9):
        t = i / 8
        f.lathe([(0.12, 0), (0.24, 0.7), (0.12, 1.5), (0.2, 1.8)], 5, "Cream", at=(mix(x0, x1, t), 9.4, mix(z0, z1, t)), caps=False)
rear = lambda y, z: vec(-22.4 - 0.9 * clamp((y - 3) / 6), y, z)    # кормовая стенка с окнами и эмблемой
f.poly([rear(1.4, -5.6), rear(1.4, 5.6), rear(9.2, 6.7), rear(9.2, -6.7)][::-1], "Red", True)
for y in (1.5, 4.4, 9.1):
    f.beam(rear(y, -6.7) - vec(0.1, 0, 0), rear(y, 6.7) - vec(0.1, 0, 0), 0.55, "Gold", h=0.5)
for i in range(5):
    z = -4.6 + i * 2.3
    f.box(rear(6.7, z) - vec(0.12, 0, 0), (0.25, 3.0, 1.5), "Glow")
    for e in (-1, 1):
        f.box(rear(6.7, z + e * 0.8) - vec(0.2, 0, 0), (0.35, 3.4, 0.2), "Gold")
    f.box(rear(6.7, z) - vec(0.25, 0, 0), (0.3, 0.2, 1.5), "Gold")
stamp(f, lambda u, v: rear(1.4 + v * 3.2, (0.5 - u) * 10) - vec(0.1, 0, 0), 0.5, 0.5, (0.15, 0.45), 6, 2, 0.05, flip=-1)
for s in (-1, 1):                                           # кормовые фонари
    f.tube([(-23, 9.3, s * 5.4), (-23.6, 12.6, s * 5.4)], 0.17, 6, "Iron")
    f.lathe([(0.3, 0), (0.62, 0.25), (0.7, 1.4), (0.3, 1.9), (0.08, 2.5)], 6, lambda i, j: "Glow" if i == 1 else "Gold", at=(-23.7, 12.5, s * 5.4))

# нос: золотой бур вместо фигуры. Это корабль копателей
B0, DIR = vec(26.0, 5.7, 0), unit(vec(1, 0.24, 0))
bx = np.stack([DIR, np.cross(vec(0, 0, 1), DIR), vec(0, 0, 1)], 1)
rows, N = [], 30
for i in range(N + 1):
    t = i / N
    r = 2.5 * (1 - t) ** 0.85 + 0.02
    # ряды закручены ровно на одну грань, поэтому полосы идут чистой спиралью
    rows.append([B0 + bx @ vec(1.0 + t * 9.6, cos(a) * r * k, sin(a) * r * k) for a, k in (((j + i) / 14 * TAU, 1 + 0.17 * max(0, cos((j - 1) / 14 * TAU * 2)) ** 2 * (1 if i else 0)) for j in range(14))])
f.rows(rows, lambda i, j: "Gold" if j % 7 < 3 else "Iron", flip=True)
for a, b, r in ((-1.8, 0.2, 2.2), (0.1, 1.15, 2.95)):
    rows = [[B0 + bx @ vec(x, cos(q) * k, sin(q) * k) for q in (j / 14 * TAU for j in range(14))] for x, k in ((a, r * 0.86), (a + 0.2, r), (b - 0.2, r), (b, r * 0.86))]
    f.rows(rows, "Red" if r < 2.5 else "GoldD", flip=True)
for j in range(10):
    q = j / 10 * TAU
    f.ball(B0 + bx @ vec(0.62, cos(q) * 2.98, sin(q) * 2.98), 0.3, "Gold", 0)
f.tube([(17, 8.4, 0), (27.5, 11.4, 0), (37, 14.6, 0)], [0.55, 0.42, 0.2], 7, "Dark")     # бушприт над буром

TURN = -0.52                                                # реи повёрнуты: парус видно и с берега
C, S = cos(TURN), sin(TURN)
yard = lambda x, y, a, b: vec(x + a * C - b * S, y, a * -S + b * C)


def sail(x, top, bot, w0, w1, belly, mark, stripes):
    fn = lambda u, v: yard(x, mix(top, bot, v) + 0.9 * v ** 4 * (1 - (2 * u - 1) ** 2), 0.7 + belly * (sin(clamp(v * 0.93 + 0.05) * pi) ** 0.8) * (1 - abs(2 * u - 1) ** 2.4), (u - 0.5) * mix(w0, w1, v) * (1 - 0.06 * sin(v * pi)))
    f.sheet(fn, 14, 10, (lambda u, v: "Red" if int(u * 7) % 2 == 0 else "Cream") if stripes else "Cream")
    if mark:
        stamp(f, lambda u, v: fn(u, 1 - v), 0.5, 0.5, (0.25, 0.25 * mix(w0, w1, 0.5) / (top - bot)), 14, 10, 0.045, both=True)
    f.tube([yard(x, top + 0.25, 0.7, -w0 / 2 - 1.3), yard(x, top + 0.25, 0.7, 0), yard(x, top + 0.25, 0.7, w0 / 2 + 1.3)], [0.2, 0.34, 0.2], 6, "Dark")
    for s in (-1, 1):                                       # шкоты
        f.tube([fn(0.5 + s * 0.5, 1), yard(x, max(6.4, bot - 7), -1.2, s * 6.2)], 0.06, 3, "Rope", caps=False)


def mast(x, h):
    f.tube([(x, 3.6, 0), (x, h * 0.55, 0), (x - 0.4, h, 0)], [0.85, 0.62, 0.3], 9, "Wood")
    for y in (6, h * 0.36, h * 0.6):
        f.lathe([(0.95, 0), (0.95, 0.5)], 9, "GoldD", at=(x, y, 0), caps=False)


mast(9, 29); mast(-6, 37)
sail(9, 26, 18.6, 9, 11, 2.0, False, True)
sail(9, 17.6, 8.4, 12.4, 14, 2.9, False, False)
sail(-6, 33.2, 25.6, 9.6, 12, 2.1, False, False)
sail(-6, 24.4, 12.4, 14, 16.4, 3.2, True, False)
for a, b, c, q in (((36, 14.2, 0), (10.5, 26, 0), (20, 9.6, 1.6), "Cream"), ((29, 11.8, -0.5), (10, 19, -0.9), (15.5, 8.0, -2.2), "Red")):     # косые паруса у носа
    a, b, c = (vec(*p) for p in (a, b, c))
    fn = lambda u, v: mix(mix(a, b, u), c, v) + vec(0, 0, 1.35 if q == "Cream" else -1.0) * sin(u * pi) * sin(clamp(v * 1.2) * pi)
    f.sheet(fn, 7, 5, q)
f.lathe([(1.0, 0), (1.9, 0.5), (2.1, 2.3), (1.95, 2.3), (1.8, 0.7)], 10, lambda i, j: ("Wood", "WoodB")[j % 2] if i != 2 else "Gold", at=(-6.2, 34.2, 0))       # гнездо дозорного
for p in (((36.6, 14.4, 0), (9, 28.4, 0)), ((9, 28.4, 0), (-6, 34, 0)), ((-6.3, 36, 0), (-22.5, 11.6, 0)), ((27, 7.6, 0), (9, 18, 0))):
    f.tube(p, 0.08, 3, "Rope", caps=False)
f.tube([(-6.4, 36.2, 0), (-6.5, 45.5, 0)], [0.24, 0.14], 6, "Dark")   # флагшток: флаг вешает игра, он качается
f.ball((-6.5, 45.6, 0), 0.36, "Gold", 1)
for x, h in ((9, 18), (-6, 25)):                            # ванты: верёвочные лестницы
    for s in (-1, 1):
        w = shape(x)[0]
        top = vec(x - 0.2, h, s * 0.5)
        feet = [vec(x + (i - 1.5) * 1.5 - 1.2, 6.3 + shape(x)[1], s * (w + 0.1)) for i in range(4)]
        for p in feet:
            f.tube([p, top], 0.07, 3, "Rope", caps=False)
        for i in range(1, 11):
            t = i / 12.5
            f.tube([mix(feet[0], top, t), mix(feet[3], top, t)], 0.045, 3, "Rope", caps=False)
for s in (-1, 1):                                           # пушки в красных портах
    for x in (-10.4, -6.6, 7.4, 11.2):
        w = shape(x)[0]
        f.box((x, 2.75, s * (w * 1.03 + 0.02)), (2.0, 1.7, 0.3), "Ink")
        f.box((x, 3.95, s * (w * 1.03 + 0.7)), (2.1, 0.22, 1.5), "Red", rot(-s * 0.3))
        f.tube([(x, 2.7, s * (w - 0.6)), (x, 2.75, s * (w + 1.5)), (x, 2.78, s * (w + 1.9))], [0.62, 0.48, 0.62], 9, "Iron")
        f.tube([(x, 2.78, s * (w + 1.86)), (x, 2.78, s * (w + 1.92))], 0.36, 9, "Ink")
W0 = vec(-14.2, 11.6, 0)                                    # штурвал на верхней палубе
f.box((-14.6, 10.3, 0), (0.6, 2.2, 0.8), "Dark", cut=0.1)
f.rows([[W0 + vec(x, cos(a) * r, sin(a) * r) for x, r in ((-0.14, 1.3), (0.14, 1.3), (0.14, 1.62), (-0.14, 1.62))] for a in (i / 14 * TAU for i in range(15))], "WoodC", caps=False)
for i in range(4):
    a = i / 4 * pi
    f.beam(W0 - vec(0, cos(a), sin(a)) * 2.15, W0 + vec(0, cos(a), sin(a)) * 2.15, 0.17, "Wood")
f.ball(W0, 0.36, "Gold", 1)
f.box((1.5, 4.2, 0), (4.4, 0.36, 4.4), "Dark", cut=0.1)     # люк с решёткой
for i in range(4):
    f.box((1.5, 4.4, -1.5 + i), (3.8, 0.14, 0.24), "WoodC"); f.box((0 + i, 4.42, 0), (0.24, 0.14, 3.8), "WoodC")

# ------------------------------------------------------------- лодка
f = form("MapTownMesh", "boat1", reach=2.0)
boat = lambda t: (1.75 * (1 - abs(t * 1.02 - 0.12) ** 2.6) ** 0.75 if abs(t * 1.02 - 0.12) < 1 else 0.05, 1.5 + 0.75 * abs(t) ** 2.4)
ZS = [mix(-1, 0.86, i / 10) for i in range(11)]
prof = lambda t, k: [(boat(t)[0] * w * k, mix(-0.5 * (1 - abs(t) ** 3), boat(t)[1], h)) for w, h in ((0.25, 0.0), (0.72, 0.18), (0.94, 0.52), (1.0, 0.8), (1.05, 1.0))]
for s in (-1, 1):
    for i in range(10):
        for k, flip in ((1, False), (0.88, True)):
            a, b = prof(ZS[i], k), prof(ZS[i + 1], k)
            for j in range(4):
                q = [vec(s * a[j][0], a[j][1], ZS[i] * 5), vec(s * b[j][0], b[j][1], ZS[i + 1] * 5), vec(s * b[j + 1][0], b[j + 1][1], ZS[i + 1] * 5), vec(s * a[j + 1][0], a[j + 1][1], ZS[i] * 5)]
                f.quad(*(q if (s < 0) != flip else q[::-1]), ("Dark", "WoodB", "Wood", "Red")[j] if not flip else "WoodC")
        a, b = prof(ZS[i], 1)[4], prof(ZS[i + 1], 1)[4]
        f.beam((s * a[0], a[1], ZS[i] * 5), (s * b[0], b[1], ZS[i + 1] * 5), 0.26, "Dark")
        a, b = prof(ZS[i], 1)[0], prof(ZS[i + 1], 1)[0]
        f.quad(vec(-a[0], a[1], ZS[i] * 5), vec(a[0], a[1], ZS[i] * 5), vec(b[0], b[1], ZS[i + 1] * 5), vec(-b[0], b[1], ZS[i + 1] * 5), "WoodB", True)
f.box((0, 0.7, 4.25), (1.7, 1.9, 0.24), "Wood")
for z in (-2.2, 0.3, 2.6):
    f.box((0, 1.05, z), (3.1, 0.2, 0.9), "WoodC", cut=0.05)
for s in (-1, 1):
    a, b = vec(s * 0.6, 1.4, 1.2), vec(s * 4.6, 1.0, -1.2)
    f.tube([a, b], 0.1, 5, "WoodC")
    f.beam(mix(a, b, 0.85), mix(a, b, 1.2), 0.62, "WoodC", h=0.1)

# ------------------------------------------------------------- обломки корабля: рёбра торчат из песка
f = form("MapTownMesh", "wreck1", reach=3.0)
r = random.Random(31)
for i in range(8):
    z = -8.2 + i * 2.35
    w = 4.4 * (1 - abs((i - 3.2) / 6.2) ** 2)
    for s in (-1, 1):
        cutoff = r.uniform(0.62, 1.0)
        pts = [vec(s * w * sin(a) * 1.1, 4.6 - 5.6 * cos(a) + 0.4 * i * 0.1, z + 0.2 * a) for a in (mix(0.35, 2.15, k / 6 * cutoff) for k in range(7))]
        f.tube(pts, [0.42, 0.42, 0.4, 0.38, 0.34, 0.3, 0.2], 6, "Dark" if i % 2 else "WoodB")
    if i < 7:
        for s in (-1, 1):
            for k in range(4):
                if r.random() < 0.72:
                    a = 0.55 + k * 0.3
                    w2 = 4.4 * (1 - abs((i - 2.2) / 6.2) ** 2)
                    p, q = vec(s * w * sin(a) * 1.18, 4.6 - 5.6 * cos(a), z - 0.5), vec(s * w2 * sin(a) * 1.18, 4.6 - 5.6 * cos(a) + r.uniform(-0.2, 0.2), z + 2.8)
                    f.beam(p, q, 0.24, ("Wood", "WoodB", "WoodC")[r.randrange(3)], h=1.15, up=(s * cos(a) + 0.01, sin(a), 0))
f.tube([(0, -0.5, -9), (0.2, 0.2, 0), (0, -0.4, 9.2)], 0.5, 6, "Dark")
f.tube([(0.6, 0, 1), (3.2, 6.4, 0.4), (5.4, 11.6, -0.4)], [0.5, 0.42, 0.34], 7, "Wood")
f.tube([(1.6, 10.6, 3.2), (4.8, 10.0, -0.2), (7.4, 9.5, -3.2)], [0.16, 0.28, 0.16], 6, "Dark")
f.sheet(lambda u, v: vec(mix(1.9, 7.2, u) - 0.5 * v, mix(10.4, 9.4, u) - v * (4.2 + 1.8 * sin(u * 9) * v), mix(3.0, -3.0, u) + 0.7 * sin(v * 3 + u * 5) * v), 9, 5, lambda u, v: "Cream" if int(u * 5) % 2 else "Red")

# ------------------------------------------------------------- дальние острова: горы с зеленью наверху, обрывы, пляж. y = 0 это вода
def isle(name, seed, hills, beach, step, trees, extra=None, falls=(), high=0, file="MapIsleMesh"):
    f = form(file, name, reach=16, dim=0.8)
    n1, n2 = noise(seed), noise(seed + 5)

    def field(x, y, z):
        d = np.full(x.shape, 1e9)
        for hx, hz, hr, hh, flat in hills:                  # столб: кверху чуть уже, верх плоский, с карнизом
            t = np.clip(y / hh, 0, 1.2)
            q = np.sqrt((x - hx) ** 2 + (z - hz) ** 2) - hr * (1.18 - flat * t - 0.2 * np.exp(-((t - 0.34) / 0.2) ** 2))
            q = q - hr * 0.2 * n1(x / hr * 2.2 + 50, y / hh * 1.6 + 50, z / hr * 2.2 + 50) - hr * 0.1 * np.abs(n2(x / hr * 6 + 50, y / hh * 1.2 + 50, z / hr * 6 + 50))
            top = y - hh * (1 + 0.1 * n1(x / hr * 1.7 + 50, 50 + 0 * y, z / hr * 1.7 + 50))
            d = smin(d, -smin(-q, -top, hr * 0.22), hr * 0.12)
        a = np.arctan2(z, x)
        r = np.sqrt(x * x + (z * 1.12) ** 2)
        shore = beach * (1 + 0.09 * np.sin(a * 3 + seed) + 0.06 * np.sin(a * 5 + 1))
        sand = y - np.clip((shore - r) * 0.17, -9, 5.5) - 0.8 * n1(x / 14 + 50, 50 + 0 * y, z / 14 + 50)
        d = smin(d, sand, 5)
        if extra is not None:
            d = extra(d, x, y, z)
        return np.maximum(d, -y - 2.6)
    ext = beach * 1.1
    hi = max(high, max(h[3] for h in hills) * 1.25 + 6)
    pts, faces = melt(field, (-ext, -2.6 - 1.5 * step, -ext), (ext, hi, ext), step, 1)
    for q in faces:
        p = [pts[i] for i in q]
        n = unit(np.cross(p[1] - p[0], p[2] - p[0]) + np.cross(p[2] - p[0], p[3] - p[0]))
        y = sum(a[1] for a in p) / 4
        mid = sum(p) / 4
        if y < 2.6 or y < 6 and n[1] > 0.9 and np.linalg.norm(mid[[0, 2]]) > beach * 0.72:
            paint = "Sand"
        elif n[1] > 0.52:
            paint = "Meadow"
        else:
            paint = ("Cliff", "CliffB")[int(y / hi * 11) % 2]
        f.quad(*p, paint)
    r = random.Random(seed)
    P = pts
    for i in range(trees):                                  # пальмы и деревья на ровных местах
        for _ in range(60):
            q = P[r.randrange(len(P))]
            if q[1] > 3.2:
                near = P[(np.abs(P[:, 0] - q[0]) < step * 1.3) & (np.abs(P[:, 2] - q[2]) < step * 1.3)]
                if near[:, 1].max() < q[1] + 3:
                    break
        k = beach / 60
        if i % 3 == 0:
            top = q + vec(r.uniform(-4, 4), r.uniform(10, 14), r.uniform(-4, 4)) * k
            f.tube([q - UP, mix(q, top, 0.5) + vec(0.6, 0, 0.4), top], [0.9 * k, 0.65 * k, 0.5 * k], 4, "Bark", caps=False)
            for j in range(7):
                blade(f, top, j / 7 * TAU + i, 0.5, 8.5 * k, 1.7, 1.25 * k, ("Leaf", "LeafC")[j % 2], 3)
        else:
            f.ball(q + UP * 2.2 * k, r.uniform(3.4, 5.4) * k, ("Tree", "TreeB", "TreeC")[i % 3], 1, 0.13, i, (1, 0.86, 1))
    for (x0, z0, y0), (x1, z1, y1), w in falls:             # водопад
        a, b = vec(x0, y0, z0), vec(x1, y1, z1)
        s = unit(np.cross(UP, vec(x1 - x0 + 1e-3, 0, z1 - z0))) * w
        f.sheet(lambda u, v: mix(a, b, v ** 0.6) * vec(1, 0, 1) + UP * mix(y0, y1, v ** 1.5) + s * (u - 0.5) * (1 + v * 0.5), 5, 8, lambda u, v: "Fall" if int(u * 5) % 2 else "FallB")
    return f


PAINTS.update({"Sand": ("FFEBB4", "B98F5C"), "Meadow": ("8FDC52", "2C7A3A"), "MeadowB": ("74CB4A", "246B38"), "Cliff": ("F0DCB2", "80685E"), "CliffB": ("DCC49A", "725C56"),
               "Tree": ("6CCB4C", "1B5F33"), "TreeB": ("93DB55", "26703A"), "TreeC": ("4DB052", "134C30"), "Fall": ("FFFFFF", "9CD8F4"), "FallB": ("CDF1FF", "6DBDE8")})
isle("isle1", 4, [(0, 0, 24, 62, 0.26), (20, 12, 15, 34, 0.1), (-22, 9, 13, 24, 0.05)], 60, 5.0, 30, falls=[((11, -22, 40), (13, -30, 1), 6)])
isle("isle2", 9, [(-10, 0, 17, 92, 0.3), (15, -4, 13, 64, 0.24), (2, 18, 16, 30, 0.02), (33, 10, 8, 40, 0.2)], 58, 5.2, 26, file="MapIslesMesh")


def skull(d, x, y, z):                                      # остров-череп: глазницы, нос, пасть-пещера
    head = np.sqrt((x / 31) ** 2 + ((y - 44) / 30) ** 2 + ((z - 2) / 29) ** 2) * 29 - 29
    jaw = np.sqrt((x / 20) ** 2 + ((y - 16) / 20) ** 2 + ((z + 8) / 20) ** 2) * 20 - 20
    q = smin(head, jaw, 6)
    cheek = np.minimum(np.sqrt((x - 21) ** 2 + ((y - 27) * 1.3) ** 2 + (z + 12) ** 2), np.sqrt((x + 21) ** 2 + ((y - 27) * 1.3) ** 2 + (z + 12) ** 2)) - 9
    q = smin(q, cheek, 5)
    for s in (-1, 1):
        eye = np.sqrt(((x - s * 12) / 8.6) ** 2 + ((y - 41) / 9.4) ** 2 + ((z + 30) / 15) ** 2) * 8.6 - 8.6
        q = -smin(-q, eye, 2)
    nose = np.sqrt((x / 4) ** 2 + ((y - 27.5) / 5.5) ** 2 + ((z + 29) / 9) ** 2) * 4 - 4
    q = -smin(-q, nose, 1.5)
    mouth = np.sqrt((x / 12) ** 2 + ((y - 5) / 11) ** 2 + ((z + 24) / 20) ** 2) * 11 - 11
    d = smin(d, q, 4)
    return -smin(-d, np.maximum(mouth, 1.0 - y), 1.5)


isle("isle3", 14, [(0, 34, 16, 24, 0.0)], 58, 4.4, 22, extra=skull, high=84, file="MapIslesMesh")


# ------------------------------------------------------------- горы и летающие острова для других миров. Серые: игра красит их под мир
PAINTS.update({"Pale": ("FFFFFF", "6E6878"), "PaleB": ("DCD6D6", "5C5668"), "PaleC": ("EFEAE8", "645E70")})


def land(name, seed, lo, hi, step, field, bands=9.0, reach=16):
    f = form("MapLandMesh", name, reach=reach, dim=0.85)
    pts, faces = melt(field, lo, hi, step, 1)
    for q in faces:
        y = sum(pts[i][1] for i in q) / 4
        f.quad(*(pts[i] for i in q), ("Pale", "PaleB", "PaleC")[int((y + 100) / bands) % 3])


a1, a2 = noise(61), noise(62)


def mesa(x, y, z):                                          # столовая гора: слои, карнизы, осыпь внизу
    d = np.full(x.shape, 1e9)
    for hx, hz, hr, hh in ((0, 0, 27, 58), (31, 9, 15, 38), (-30, -7, 12, 27), (12, 31, 9, 20)):
        t = np.clip(y / hh, 0, 1.2)
        ledge = np.sin(y * 0.42 + hx) * 0.06 + np.abs(np.sin(y * 0.17 + hz)) * 0.07
        q = np.sqrt((x - hx) ** 2 + (z - hz) ** 2) - hr * (1.02 - 0.18 * t + 0.5 * np.exp(-t * 6) + ledge)
        q = q - hr * 0.22 * a1(x / hr * 1.9 + 50, y / hh * 0.7 + 50, z / hr * 1.9 + 50) - hr * 0.12 * np.abs(a2(x / hr * 5 + 50, y / hh + 50, z / hr * 5 + 50))
        d = smin(d, -smin(-q, hh * (1 + 0.05 * a1(x / 9 + 50, 50 + 0 * y, z / 9 + 50)) - y, 3), 2)
    return np.maximum(d, -y - 2.6)


def peak(x, y, z):                                          # острые вершины
    d = np.full(x.shape, 1e9)
    for hx, hz, hr, hh in ((0, 0, 46, 74), (34, 14, 28, 44), (-36, -10, 27, 38), (8, -34, 22, 30)):
        r = np.sqrt((x - hx) ** 2 + (z - hz) ** 2)
        ridge = np.abs(a1(x / 17 + 50, y / 40 + 50, z / 17 + 50)) * 17 + np.abs(a2(x / 7 + 50, y / 14 + 50, z / 7 + 50)) * 5
        d = smin(d, (y - hh * (1 - np.clip(r / hr, 0, 1.4)) ** 1.0 - ridge * np.clip(1.2 - r / hr, 0, 1) + 6) * 0.6, 3)
    return np.maximum(d, -y - 2.6)


def drift(x, y, z):                                         # летающий остров: сверху плоский, снизу сосульки
    r = np.sqrt(x * x + z * z)
    rim = 30 * (1 + 0.16 * a1(x / 13 + 50, 50 + 0 * y, z / 13 + 50))
    deep = np.clip(-y / 46, 0, 1)
    q = r - rim * (1 - deep ** 0.62) - 6 * np.abs(a2(x / 9 + 50, y / 26 + 50, z / 9 + 50)) * (deep > 0.02)
    return -smin(-q * 0.75, 2.2 + 1.6 * a1(x / 8 + 50, 50 + 0 * y, z / 8 + 50) - y, 2)


land("mesa1", 1, (-52, -9, -48), (56, 68, 52), 4.6, mesa, 6.5)
land("peak1", 2, (-66, -9, -62), (66, 84, 48), 5.2, peak, 13)
land("float1", 3, (-42, -54, -42), (42, 10, 42), 4.2, drift, 10)
