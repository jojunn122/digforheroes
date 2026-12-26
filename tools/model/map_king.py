"""Галеон Morrow, the Crimson King для map_forms.py: приходит в сцене выхода и таранит в скилле. Строим носом в +X, в конце поворачиваем носом в -Z.
Длина 124 стада, палуба на высоте 18, y = 0 вода. Король стоит на палубе у x = -6, поэтому нижний край парусов там выше его головы."""
from map_forms import *
import map_fort
from map_fort import body, beast

PAINTS.update({
    "KHull": ("8A5636", "2E170E"), "KHullB": ("744628", "26120B"), "KHullC": ("9E6740", "3A1F12"), "KDark": ("4A2C1E", "170B08"), "KRed": ("D8303A", "5E0A18"), "KRedB": ("B8222E", "4A0713"),
    "KGold": ("FFCB4E", "9A5A12"), "KSail": ("DE3440", "6A0C1C"), "KSailB": ("B3202C", "4E0816"), "KInk": ("2A1418", "0C0507"), "KDeck": ("C99A66", "5E3B22"), "KDeckB": ("B68654", "50311B"),
})
FILE, SAILS = "MapKingMesh", "MapSailMesh"
f = form(FILE, "kingship1", reach=9.0)
r = random.Random(41)
LEV = [(-5, 0.16), (-2.5, 0.48), (0, 0.68), (2.2, 0.82), (4.3, 0.92), (6.3, 0.985), (8.0, 1.02), (8.7, 1.06), (10.4, 1.03), (12.2, 1.02), (14, 1.0), (14.7, 1.04), (16.4, 0.965), (18, 0.95), (19.6, 0.94), (21.2, 0.94), (21.9, 0.97)]
BAND = ["KDark", "KDark", "KDark", "KHullB", "KHull", "KHullB", "KGold", "KRed", "KRed", "KRedB", "KGold", "KHull", "KHullB", "KHull", "KHullC", "KGold"]


def shape(x):
    t = clamp((x - 4) / 40)
    w = 14.6 * (1 - t ** 2.0) ** 0.72 * (1 - 0.16 * clamp((-20 - x) / 32))
    return max(w, 0.25), 6.4 * clamp((x - 4) / 40) ** 1.7 + 4.6 * clamp((-14 - x) / 38) ** 1.4       # полуширина, подъём борта


def rib(x):
    w, up = shape(x)
    bow = clamp((x - 18) / 26)
    return [vec(x + bow * 5.5 * clamp((y + 5) / 27) ** 1.4, y + up * clamp((y + 5) / 23) + bow * 2.2 * clamp((3 - y) / 8), w * mix(k, k ** 2.6, bow)) for y, k in LEV]


XS = [-52, -48, -44, -40, -35, -30, -25, -20, -14, -8, -2, 4, 10, 15, 20, 25, 29.5, 33.5, 37, 40, 42.2, 43.8]
R = [rib(x) for x in XS]
flip = lambda p, s: vec(p[0], p[1], p[2] * s)
for s in (-1, 1):
    for i in range(len(XS) - 1):
        for j in range(len(LEV) - 1):
            q = [flip(R[i][j], s), flip(R[i + 1][j], s), flip(R[i + 1][j + 1], s), flip(R[i][j + 1], s)]
            p = BAND[j]
            if p in ("KHull", "KHullB", "KHullC") and r.random() < 0.3:
                p = ("KHull", "KHullB", "KHullC")[r.randrange(3)]
            f.quad(*(q if s > 0 else q[::-1]), p)
        a, b = R[i], R[i + 1]                               # борт изнутри
        q = [flip(a[13], s) * vec(1, 1, 0.97), flip(b[13], s) * vec(1, 1, 0.97), flip(b[16], s) * vec(1, 1, 0.94), flip(a[16], s) * vec(1, 1, 0.94)]
        f.quad(*(q[::-1] if s > 0 else q), "KHullC")
        f.beam(flip(a[16], s) + vec(0, 0.2, 0), flip(b[16], s) + vec(0, 0.2, 0), 1.3, "KGold", h=0.55)
        for c in range(3):                                  # доски палубы
            u, v = c / 3 * 0.97, (c + 1) / 3 * 0.97
            q = [vec(a[13][0], a[13][1], s * a[13][2] * u), vec(a[13][0], a[13][1], s * a[13][2] * v), vec(b[13][0], b[13][1], s * b[13][2] * v), vec(b[13][0], b[13][1], s * b[13][2] * u)]
            f.quad(*(q if s > 0 else q[::-1]), ("KDeck", "KDeckB")[(i + c) % 2])
f.tube([(43.5, -4, 0), (47.5, 6, 0), (50.5, 18, 0), (52, 26, 0)], [0.9, 1.1, 1.1, 0.9], 6, "KGold")        # форштевень
side = lambda x: np.interp(x, XS, [shape(x)[0] for x in XS])
lift = lambda x, y: y + shape(x)[1] * clamp((y + 5) / 23)
for s in (-1, 1):                                           # пушечные порты
    for x in (-44, -36, -28, -20, -12, -4, 4, 12, 20, 27):
        w, y = side(x) * 1.03, lift(x, 11.3)
        slope = (side(x + 1) - side(x - 1)) / 2
        m = rot(0, math.atan2(-slope * s, 1), 0)
        f.box((x, y, s * (w + 0.05)), (3.7, 3.1, 0.5), "KGold", m); f.box((x, y, s * (w + 0.16)), (2.9, 2.3, 0.5), "KInk", m)
        f.box((x, y + 2.3, s * (w + 1.4)), (3.5, 0.35, 2.7), "KRedB", rot(-s * 0.35, 0, 0))
        f.box((x, y + 2.42, s * (w + 1.45)), (1.0, 0.4, 1.0), "KGold", rot(-s * 0.35, 0, 0))
        f.tube([(x, y, s * (w - 0.5)), (x, y + 0.1, s * (w + 2.3)), (x, y + 0.12, s * (w + 2.9))], [0.95, 0.75, 1.0], 7, "Iron")
        f.tube([(x, y + 0.12, s * (w + 2.86)), (x, y + 0.12, s * (w + 2.95))], 0.55, 8, "KInk")
    for x in (-32, -24, -16, 8, 16, 23):                    # круглые окна горят
        w, y = side(x), lift(x, 5.4)
        f.tube([(x, y, s * w * 0.93), (x, y, s * (w * 0.97 + 0.35))], 0.95, 8, "KGold"); f.tube([(x, y, s * w * 0.93), (x, y, s * (w * 0.97 + 0.42))], 0.62, 7, "Glow")


def castle(x0, x1, y0, y1, k, windows, seed):
    """надстройка: стенки из досок, окна в золоте, палуба, балясины"""
    q = random.Random(seed)
    n = max(3, round((x1 - x0) / 3))
    top = lambda x: shape(x)[0] * k
    ups = lambda x: shape(x)[1] * 0.55
    for s in (-1, 1):
        for i in range(n):
            a, b = mix(x0, x1, i / n), mix(x0, x1, (i + 1) / n)
            for j in range(4):
                u, v = mix(y0, y1, j / 4), mix(y0, y1, (j + 1) / 4)
                p = [vec(a, u + ups(a), s * top(a)), vec(b, u + ups(b), s * top(b)), vec(b, v + ups(b), s * top(b)), vec(a, v + ups(a), s * top(a))]
                f.quad(*(p if s > 0 else p[::-1]), ("KHull", "KHullB", "KHullC", "KHull")[(j + q.randrange(2)) % 4])
        for y, w in ((y0 + 0.4, 0.8), (y1, 1.0)):
            f.beam((x0, y + ups(x0), s * (top(x0) + 0.15)), (x1, y + ups(x1), s * (top(x1) + 0.15)), 0.9, "KGold", h=w)
        for i in range(windows):
            x = mix(x0, x1, (i + 0.6) / (windows + 0.2))
            y = (y0 + y1) / 2 + ups(x) + 0.2
            f.box((x, y, s * (top(x) + 0.1)), (3.0, 4.6, 0.5), "KGold"); f.box((x, y, s * (top(x) + 0.22)), (2.1, 3.7, 0.5), "Glow")
            f.box((x, y, s * (top(x) + 0.32)), (0.3, 3.7, 0.5), "KGold"); f.box((x, y + 0.5, s * (top(x) + 0.32)), (2.1, 0.3, 0.5), "KGold")
            f.box((x, y + 2.7, s * (top(x) + 0.3)), (3.6, 0.6, 0.9), "KRed")
        for i in range(n * 2 + 1):                          # балясины
            x = mix(x0, x1, i / (n * 2))
            f.beam((x, y1 + ups(x), s * top(x)), (x, y1 + ups(x) + 2.4, s * top(x)), 0.45, "KGold" if i % 4 == 0 else "KHullC")
        f.beam((x0, y1 + ups(x0) + 2.6, s * top(x0)), (x1, y1 + ups(x1) + 2.6, s * top(x1)), 0.8, "KDark", h=0.5)
    for i in range(n):
        a, b = mix(x0, x1, i / n), mix(x0, x1, (i + 1) / n)
        f.quad(vec(a, y1 + ups(a), -top(a)), vec(a, y1 + ups(a), top(a)), vec(b, y1 + ups(b), top(b)), vec(b, y1 + ups(b), -top(b)), ("KDeck", "KDeckB")[i % 2], True)
    w, u = top(x1), ups(x1)                                 # передняя стенка: дверь и окна
    f.quad(vec(x1, y0, -w), vec(x1, y1 + u, -w), vec(x1, y1 + u, w), vec(x1, y0, w), "KHullB", True)
    f.beam((x1 + 0.3, y1 + u, -w), (x1 + 0.3, y1 + u, w), 0.9, "KGold", h=1.0)
    f.beam((x1, y1 + u + 2.6, -w), (x1, y1 + u + 2.6, w), 0.8, "KDark", h=0.5)
    for i in range(11):
        z = mix(-w, w, i / 10)
        f.beam((x1, y1 + u, z), (x1, y1 + u + 2.4, z), 0.4, "KGold" if i % 5 == 0 else "KHullC")
    h = y1 + u - y0
    f.box((x1 + 0.3, y0 + h * 0.42, 0), (0.5, h * 0.8, 4.2), "KGold"); f.box((x1 + 0.45, y0 + h * 0.40, 0), (0.5, h * 0.72, 3.3), "KDark")
    for z in (-0.62, 0.62):
        f.box((x1 + 0.2, y0 + h * 0.52, z * w), (0.6, h * 0.5, 2.8), "KGold"); f.box((x1 + 0.35, y0 + h * 0.52, z * w), (0.6, h * 0.4, 2.0), "Glow")


castle(-52, -27, 18, 28, 0.94, 4, 1)
castle(-52, -40, 28, 36.5, 0.86, 2, 2)
castle(32, 40, 23.5, 26.5, 0.9, 0, 3)
rear = lambda y, u: vec(-52.2 - 2.6 * clamp((y - 6) / 32), y + shape(-52)[1] * clamp((y + 5) / 23, 0, 1) * (1 if y < 18 else 0.8), u * mix(shape(-52)[0] * 1.0, shape(-52)[0] * 0.84, clamp((y - 18) / 20)))
for y0, y1, p in ((4, 9, "KHullB"), (9, 15, "KRed"), (15, 19, "KHull"), (19, 28, "KRedB"), (28, 37, "KRed"), (37, 41, "KGold")):       # корма
    k = 1 if y1 < 40 else 0.72
    f.quad(rear(y0, -1), rear(y0, 1), rear(y1, k), rear(y1, -k), p, True)
    f.beam(rear(y0, -1.02) - vec(0.2, 0, 0), rear(y0, 1.02) - vec(0.2, 0, 0), 1.0, "KGold", h=0.9)
for y, n in ((11.9, 5), (23.4, 5), (32.4, 4)):
    for i in range(n):
        p = rear(y, (i - (n - 1) / 2) * 2 / n * 0.88) - vec(0.25, 0, 0)
        f.box(p, (0.5, 5.4 if y > 20 else 4.2, 3.2), "KGold"); f.box(p - vec(0.15, 0, 0), (0.5, 4.4 if y > 20 else 3.3, 2.3), "Glow"); f.box(p - vec(0.25, 0, 0), (0.5, 0.3, 2.3), "KGold"); f.box(p - vec(0.25, 0, 0), (0.5, 4.4 if y > 20 else 3.3, 0.3), "KGold")
for z in (-8.4, 0, 8.4):                                    # кормовые фонари
    y = 41 if z else 45
    f.tube([(-53, y - 5, z), (-55.8, y - 1.5, z), (-56, y, z)], 0.35, 6, "KGold")
    f.lathe([(0.5, 0), (1.5, 0.6), (1.8, 3.4), (0.9, 4.8), (0.25, 6.4)], 7, lambda i, j: "Glow" if i == 1 else "KGold", at=(-56, y, z))

# нос: золотая голова морского змея с короной
raw = Form("_")
pts, faces = melt(beast, (-19, -4, -40), (19, 34, 29), 3.1, 1)
K, AT = 0.36, vec(50, 17.5, 0)
turn = rot(0, -pi / 2, 0) @ rot(-0.12, 0, 0)                # морда смотрит вперёд
for q in faces:
    f.quad(*(AT + turn @ (pts[i] - vec(0, 12, 14)) * K for i in q), "KGold")
for s in (-1, 1):
    f.tube([AT + turn @ (vec(*p) - vec(0, 12, 14)) * K for p in ((s * 8, 27, 8), (s * 13, 33, 15), (s * 15.5, 41, 25), (s * 13, 50, 33))], [1.1, 0.9, 0.55, 0.06], 6, "KDark")
    f.ball(AT + turn @ (vec(s * 9.6, 20, -1) - vec(0, 12, 14)) * K, 1.35, "KRed", 1)
    for i in range(5):
        z = -31 + i * 6
        a = AT + turn @ (vec(s * (5.4 + i * 0.7), 13, z) - vec(0, 12, 14)) * K
        f.tube([a, a - vec(0, 1.9, 0)], [0.4, 0.03], 4, "Cream")
f.tube([(38, 25, 0), (52, 32, 0), (68, 41, 0)], [1.4, 1.1, 0.5], 7, "KDark")                                    # бушприт
for t in (0.3, 0.55, 0.8):
    p = mix(vec(44, 28, 0), vec(68, 41, 0), t)
    f.ball(p, 1.25 - t * 0.5, "KGold", 1, sq=(0.5, 1, 1))

MASTS = ((30, 82, 1.7), (7, 98, 2.0), (-33, 80, 1.6))
for x, h, w in MASTS:
    f.tube([(x, 16, 0), (x, h * 0.55, 0), (x - 0.6, h, 0)], [w, w * 0.78, w * 0.4], 8, "KHullB")
    for y in (22, h * 0.36, h * 0.6, h * 0.8):
        f.lathe([(w * 1.12, 0), (w * 1.12, 1.1)], 8, "KGold", at=(x, y, 0), caps=False)
    y = h * 0.86                                            # марс: площадка дозорного
    f.lathe([(1.2, 0), (3.4, 1.0), (3.9, 3.2), (3.5, 3.2), (3.2, 1.2)], 10, lambda i, j: "KGold" if i == 2 else ("KHull", "KHullB")[j % 2], at=(x - 0.4, y, 0))
    f.ball((x - 0.7, h + 0.4, 0), 0.9, "KGold", 1)
    for s in (-1, 1):                                       # ванты лестницей
        b = side(x) * 0.98 if x > -27 else side(x) * 0.95
        y0 = lift(x, 21.5) if x > -27 else 30.5 + shape(x)[1] * 0.55
        top = vec(x - 0.3, h * 0.84, s * 1.2)
        feet = [vec(x + (i - 1) * 3.6 - 1.5, y0, s * b) for i in range(3)]
        for p in feet:
            f.tube([p, top], 0.15, 3, "Rope", caps=False)
        for i in range(1, 7):
            t = i / 8
            f.tube([mix(feet[0], top, t), mix(feet[2], top, t)], 0.1, 3, "Rope", caps=False)
for a, b in (((66, 40, 0), (29.6, 78, 0)), ((56, 34, 0), (29.8, 58, 0)), ((29.5, 79, 0), (6.6, 92, 0)), ((6.4, 93, 0), (-33.5, 77, 0)), ((-33.6, 78, 0), (-52, 40, 0)), ((30, 60, 0), (7, 60, 0))):
    f.tube([a, b], 0.16, 3, "Rope", caps=False)
f.box((-14, 18.3, 0), (8, 0.8, 8), "KDark", cut=0.2)        # люк
for i in range(5):
    f.box((-17 + i * 1.5, 18.75, 0), (0.45, 0.3, 7.2), "KHullC"); f.box((-14, 18.75, -3 + i * 1.5), (7.2, 0.3, 0.45), "KHullC")

# ------------------------------------------------------------- паруса отдельно: игра их надувает
g = form(SAILS, "kingsail1", reach=6.0, dim=0.8)
CROWN = [("KGold", 1, [(-0.62, -0.34), (0.62, -0.34), (0.62, -0.12), (-0.62, -0.12)]), ("KGold", 1, [(-0.62, -0.08), (-0.2, -0.08), (-0.72, 0.52)]), ("KGold", 1, [(-0.36, -0.08), (0.36, -0.08), (0, 0.74)]), ("KGold", 1, [(0.2, -0.08), (0.62, -0.08), (0.72, 0.52)])]
CROWN += [("KGold", 2, [(x + cos(a) * 0.11, y + sin(a) * 0.11) for a in (i / 8 * TAU for i in range(8))]) for x, y in ((-0.72, 0.56), (0, 0.78), (0.72, 0.56))] + [("KInk", 3, [(x - 0.07, -0.23), (x, -0.31), (x + 0.07, -0.23), (x, -0.15)]) for x in (-0.36, 0, 0.36)]
for s in (-1, 1):                                           # две сабли под короной
    CROWN.append(("Cream", 1, [(s * -0.86, -0.92), (s * -0.8, -1.0), (s * 0.55, -0.46), (s * 0.66, -0.36), (s * 0.45, -0.42)]))
TURN = -0.8
CC, SS = cos(TURN), sin(TURN)
yard = lambda x, y, a, b: vec(x + a * CC - b * SS, y, a * -SS + b * CC)
rag = random.Random(5)


def sail(x, top, bot, w0, w1, belly, mark=False):
    tear = [rag.uniform(0.0, 1.0) for _ in range(18)]

    def fn(u, v):
        low = 0.10 * tear[int(clamp(u) * 16.99)] * clamp((v - 0.8) / 0.2)
        return yard(x, mix(top, bot, v * (1 - low)) + 2.6 * v ** 4 * (1 - (2 * u - 1) ** 2), 1.6 + belly * (sin(clamp(v * 0.93 + 0.05) * pi) ** 0.8) * (1 - abs(2 * u - 1) ** 2.4), (u - 0.5) * mix(w0, w1, v) * (1 - 0.07 * sin(v * pi)))
    g.sheet(fn, 16, 9, lambda u, v: "KInk" if v < 0.05 else "KSailB" if int(u * 8) % 2 else "KSail")
    if mark:
        stamp(g, lambda u, v: fn(u, 1 - v), 0.5, 0.52, (0.3, 0.3 * mix(w0, w1, 0.5) / (top - bot)), 16, 9, 0.09, both=True, art=CROWN)
    g.tube([yard(x, top + 0.6, 1.6, -w0 / 2 - 3), yard(x, top + 0.6, 1.6, 0), yard(x, top + 0.6, 1.6, w0 / 2 + 3)], [0.4, 0.75, 0.4], 6, "KDark")
    for s in (-1, 1):
        g.ball(yard(x, top + 0.6, 1.6, s * (w0 / 2 + 3)), 0.7, "KGold", 0)
        g.tube([fn(0.5 + s * 0.5, 1), yard(x, max(26, bot - 14), -3, s * 11)], 0.13, 3, "Rope", caps=False)


sail(30, 58, 36, 29, 33, 5.6)
sail(30, 75, 60, 21, 27, 4.2)
sail(7, 74, 53, 31, 35, 6.4, True)
sail(7, 90, 76, 21, 28, 4.4)
sail(-33, 73, 55, 20, 27, 4.6)
for a, b, c, z in (((63, 38.5, 0), (30, 76, 0), (42, 32, 3), 3.2), ((53, 33, -1), (30, 56, -1.6), (38, 29, -4), -2.6)):          # косые у носа
    a, b, c = (vec(*p) for p in (a, b, c))
    g.sheet(lambda u, v: mix(mix(a, b, u), c, v) + vec(0, 0, z) * sin(u * pi) * sin(clamp(v * 1.2) * pi), 9, 6, lambda u, v: "KSailB" if int(v * 6) % 2 else "KSail")
for x, h in ((29.4, 82), (6.4, 98), (-33.6, 80)):           # вымпелы
    g.sheet(lambda u, v: vec(x - 1 - u * 15, h - 1 + (v - 0.5) * 3.4 * (1 - 0.9 * u) - 1.6 * u * u, 1.7 * sin(u * 7) * u), 10, 2, lambda u, v: "KInk" if v > 0.5 else "KSail")

w = form(SAILS, "kingwake1", reach=0.6, dim=0.2)             # пена у бортов: усы от носа
for s in (-1, 1):
    way = lambda t: vec(47 - 112 * t, 0, s * (side(min(43.5, 47 - 112 * t)) * 0.75 * (1 if t < 0.88 else 1) + 1.2 + 15 * t ** 1.3))
    for i in range(18):
        t0, t1 = i / 18, (i + 1) / 18
        k = lambda t: (2.6 + 7.5 * sin(clamp(t * 1.1) * pi) ** 0.7) * (1 + 0.24 * sin(t * 31))
        a, b = way(t0), way(t1)
        for u0, u1, h0, h1, p in ((0, 0.45, 0.2, 0.9 * (1 - t0), "Cloud"), (0.45, 1, 0.9 * (1 - t0), 0.05, "FallB")):
            f0, f1 = vec(0, h0, s * k(t0) * u0), vec(0, h1, s * k(t0) * u1)
            g0, g1 = vec(0, h0, s * k(t1) * u0), vec(0, h1, s * k(t1) * u1)
            w.quad(*((a + f0, a + f1, b + g1, b + g0) if s < 0 else (a + f0, b + g0, b + g1, a + f1)), p, True)
for q in (f, g, w):                                         # нос в -Z
    q.v = [(z, y, -x) for x, y, z in q.v]
    q.ids = {p: i for i, p in enumerate(q.v)}
