"""Таверна в центре порта для map_forms.py: зал с мачтой, крыша, кракен с якорем и три места NPC (кузня, стол карт, лавка).
Места: начало там, где стоит NPC, -Z наружу. Центр таверны от него в R0 стадах. Опоры и свет ставит сервер (Tavern.luau)."""
from map_forms import *

PAINTS.update({
    "Tile": ("3DB3A6", "0F4A4C"), "TileB": ("2F9A98", "0C3E44"), "TileC": ("59CBB6", "17605A"),
    "Krak": ("FF7B5A", "A0243A"), "KrakB": ("F2624A", "8A1C34"), "KrakD": ("C93E44", "5E1028"), "Suck": ("FFE6CC", "CC8C7C"),
    "Yolk": ("FFE15A", "D98A1E"), "Brick": ("9C948C", "3E3A42"), "BrickB": ("857D78", "34303A"), "BrickC": ("B3AAA0", "4A454C"),
    "Coal": ("3A3034", "120E12"), "Steel": ("C6D2E0", "56637A"), "Paper": ("FBEBC4", "B08E5C"), "Sea": ("6CC6E8", "2C6E9E"),
    "Teal": ("2FA8A0", "0E4A50"), "Orange": ("FF9A3E", "A8440F"), "Violet": ("A56BFF", "44208E"), "Pink": ("FF7FC0", "A02868"),
    "Lime": ("8CF05A", "2C8A2C"), "Aqua": ("5FE6FF", "1878A8"), "Glass": ("DFF6FF", "7FA8C0"), "Foamy": ("FFFFFF", "CFC4B4"),
    "Clay": ("D07A52", "6A2C20"), "ClayB": ("BC6844", "5A241C"), "ClayC": ("E08E62", "7A3626"), "Bread": ("F2B45E", "8E4E1C"), "Snowy": ("FFFFFF", "A8BEDA"),
})
R0 = 14.0           # где стоит NPC
EAVE, EY = 22.4, 9.4  # край крыши и его высота
rd = math.radians
pol = lambda a, r, y=0.0: vec(cos(rd(a)) * r, y, sin(rd(a)) * r)
loc = lambda a, r, y=0.0: vec(sin(rd(a)) * r, y, R0 - cos(rd(a)) * r)
WOODS = ("Wood", "WoodB", "WoodC", "WoodB")


def solid(f, rows, paint, caps=True):
    """замкнутое тело: сторону граней находим сами"""
    n = len(f.f)
    try:
        f.rows(rows, paint, caps)
    except ValueError:
        del f.f[n:]
        f.rows(rows, paint, caps, flip=True)


def arc(f, at, a0, a1, r0, r1, y0, y1, paint, n=1):
    """кусок стены по дуге"""
    solid(f, [[at(a, r, y) for r, y in ((r0, y0), (r1, y0), (r1, y1), (r0, y1))] for a in (mix(a0, a1, i / n) for i in range(n + 1))], paint)


def smooth(pts, n):
    """плавная кривая через точки"""
    p = [np.asarray(q, dtype=float) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(p) - 3)
        k = min(int(t), len(p) - 4); t -= k
        a, b, c, d = p[k:k + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def tiles(f, prof, rows, n, lift=0.2, ends=True):
    """черепица чешуёй: prof(t) это (радиус, высота) от края к верху"""
    r = random.Random(n)
    for i in range(rows):
        t0, t1 = i / rows, min(1, (i + 1.12) / rows)
        tb = mix(t0, t1, 0.3)
        for j in range(n):
            a = lambda u: (j + u + (i % 2) * 0.5) / n * 360
            P = lambda u, t, h: pol(a(u), *prof(t)) + UP * h
            q = ("Tile", "TileB", "TileC", "TileB", "Tile")[(j * 2 + i * 3 + r.randrange(2)) % 5]
            lo = [P(0.02, tb, lift * 0.8), P(0.2, t0, lift), P(0.8, t0, lift), P(0.98, tb, lift * 0.8)]
            f.poly([lo[0], P(0.02, t1, 0.02), P(0.98, t1, 0.02), lo[3], lo[2], lo[1]], q)
            f.quad(lo[1], lo[2], lo[2] - UP * lift, lo[1] - UP * lift, "Tile")


def mug(f, at, k=1.0, turn=0.0, tilt=None):
    """кружка с пеной"""
    m = tilt if tilt is not None else np.eye(3)
    P = lambda x, y, z: vec(*at) + m @ vec(x, y, z) * k
    ring = lambda r, y: [P(cos(a) * r, y, sin(a) * r) for a in (j / 7 * TAU for j in range(7))]
    solid(f, [ring(0.36, 0), ring(0.38, 0.14), ring(0.42, 0.14), ring(0.42, 0.26), ring(0.39, 0.26), ring(0.41, 0.8)], lambda i, j: "GoldD" if i == 2 else "WoodC" if j % 2 else "Wood")
    for j in range(3):
        a = j * 2.1
        f.ball(P(cos(a) * 0.2, 0.86, sin(a) * 0.2), 0.24 * k, "Foamy", 0)
    h = [P(cos(turn) * x, y, sin(turn) * x) for x, y in ((0.38, 0.66), (0.72, 0.6), (0.72, 0.24), (0.38, 0.18))]
    f.tube(h, 0.07 * k, 4, "GoldD")


def candle(f, at, h=0.7):
    f.lathe([(0.15, 0), (0.15, h)], 6, "Cream", at=at)
    f.lathe([(0.02, h), (0.11, h + 0.16), (0.0, h + 0.5)], 5, "Glow", at=at)


def bottle(f, at, k, paint, slim=0.0):
    f.lathe([(0.2 * k, 0), (0.36 * k * (1 - slim), 0.12 * k), (0.38 * k * (1 - slim), 0.5 * k), (0.13 * k, 0.86 * k), (0.12 * k, 1.1 * k)], 6, paint, at=at, caps=False)
    f.lathe([(0.15 * k, 1.08 * k), (0.02, 1.32 * k)], 5, "Dark", at=at, caps=False)


def keg(f, at, r, long, m, tap=True):
    """бочка на боку: ось вдоль Z места"""
    P = lambda x, y, z: vec(*at) + m @ vec(x, y, z)
    ring = lambda q, z: [P(cos(a) * q, sin(a) * q, z) for a in (j / 12 * TAU for j in range(12))]
    solid(f, [ring(r * 0.84, -long / 2), ring(r, -long * 0.18), ring(r, long * 0.18), ring(r * 0.84, long / 2)], lambda i, j: WOODS[j % 4])
    for z, q in ((-long * 0.4, 0.92), (-long * 0.16, 1.03), (long * 0.16, 1.03), (long * 0.4, 0.92)):
        solid(f, [ring(r * q, z - 0.1), ring(r * q, z + 0.1)], "Iron")
    if tap:
        f.box(P(0, -r * 0.45, -long / 2 - 0.2), (0.16, 0.16, 0.5), "Gold", m)
        f.box(P(0, -r * 0.3, -long / 2 - 0.32), (0.4, 0.12, 0.12), "Gold", m)


def hang(f, *pts):
    """верёвки к стропилам"""
    for p in pts:
        f.tube([p, vec(p[0] * 0.94, 13.6, p[2] + 0.2)], 0.05, 3, "Rope", caps=False)


def shelf(f, a0, a1, r, y):
    arc(f, loc, a0, a1, r, r + 1.0, y, y + 0.18, "WoodC", 4)
    for a in (a0 + 2, a1 - 2):
        f.beam(loc(a, r + 0.1, y - 0.6), loc(a, r + 0.9, y), 0.16, "Dark")


# ============================================================= ЗАЛ: помост, столбы, мачта со столом, люстра-штурвал
f = form("MapHallMesh", "tavern2", reach=6.0)
f.rows([[pol(j * 15, r, y) for j in range(24)] for r, y in ((21.0, -0.7), (20.7, 0.0), (20.1, 0.02), (20.0, -0.12))], lambda i, j: ("Brick", "BrickB", "BrickC")[(j * 2 + i) % 3], caps=False, flip=True)
f.poly([pol(-j * 15, 20.05, -0.1) for j in range(24)], "Dark")
r = random.Random(3)
edges = [1.0, 3.2, 5.4, 7.5, 9.6, 11.6, 13.6, 15.5, 17.4, 18.9, 20.0]
for i in range(len(edges) - 1):                             # пол паутинкой: доски поперёк лучей
    for j in range(12):
        a0, a1 = j * 30 + 0.0, j * 30 + 30
        k = 1 if i < 3 else 2 if i < 6 else 3
        for q in range(k):
            b0, b1 = mix(a0, a1, q / k) + 14 / edges[i + 1] * 0.12, mix(a0, a1, (q + 1) / k) - 14 / edges[i + 1] * 0.12
            y = r.uniform(-0.03, 0.0)
            c = cos(rd(15 / k)); e0, e1 = edges[i] + 0.05, edges[i + 1] - 0.05
            f.quad(pol(b0, e0, y), pol(b1, e0, y), pol(b1, e1, y), pol(b0, e1, y), WOODS[r.randrange(4)])
SIDES = [s + d for s in (90, 210, 330) for d in (-36, 36)]
for a in SIDES:                                             # большие столбы с верёвкой и золотом
    p = pol(a, 18.5)
    f.lathe([(0.95, -0.1), (0.95, 0.9), (0.68, 1.15), (0.6, 5.0), (0.62, 8.8), (0.95, 9.3), (0.95, 9.7)], 8, lambda i, j: "GoldD" if i in (0, 5) else "Dark", at=p)
    f.lathe([(0.64, 2.8), (0.78, 2.95), (0.68, 3.12), (0.78, 3.3), (0.68, 3.48), (0.78, 3.65), (0.64, 3.82)], 8, "Rope", at=p, caps=False)
    side = unit(vec(-p[2], 0, p[0]))
    for s in (-1, 1):
        f.beam(p + UP * 6.6, p + side * s * 2.5 + UP * 9.3, 0.42, "WoodB", cut=0.08)
    q = pol(a, 10.9)                                        # внутренние столбы держат верхний ярус
    f.lathe([(0.55, -0.1), (0.48, 6), (0.48, 15.0)], 7, "Dark", at=q)
for i in range(24):                                         # балки кругом
    f.beam(pol(i * 15, 18.5, 9.9), pol(i * 15 + 15, 18.5, 9.9), 0.6, "WoodB" if i % 2 else "Wood", h=0.5)
    f.beam(pol(i * 15, 10.9, 14.0), pol(i * 15 + 15, 10.9, 14.0), 0.5, "Dark", h=0.5)
for i in range(12):                                         # стропила
    f.beam(pol(i * 30 + 15, 10.7, 13.7), pol(i * 30 + 15, 21.9, 9.3), 0.36, "Dark", h=0.5)
for i in range(24):                                         # верхний ярус: доски и круглые окна
    b0, b1 = i * 15 + 0.2, i * 15 + 14.8
    arc(f, pol, b0, b1, 10.7, 11.0, 14.2, 17.0, WOODS[(i * 3) % 4])
    if i % 2 == 0:
        c, n = pol(i * 15 + 7.5, 10.98, 15.6), pol(i * 15 + 7.5, 1)
        x = vec(-n[2], 0, n[0])
        ring = lambda q, d: [c + n * d + x * cos(t) * q + UP * sin(t) * q for t in (k / 10 * TAU for k in range(10))]
        f.rows([ring(0.95, 0), ring(0.95, 0.2), ring(0.66, 0.2), ring(0.66, 0.06)], "GoldD", caps=False)
        f.poly(ring(0.68, 0.08)[::-1], "Glow", True)
f.lathe([(1.35, -0.1), (1.2, 1.2), (1.05, 8), (0.95, 22)], 10, lambda i, j: "Wood" if j % 3 else "WoodB")   # мачта
for y in (4.9, 7.4, 11.0):
    f.lathe([(1.2, y - 0.2), (1.32, y - 0.16), (1.32, y + 0.16), (1.2, y + 0.2)], 10, "Iron", caps=False)
f.lathe([(3.5, 2.95), (3.7, 3.02), (3.7, 3.22), (3.5, 3.3), (1.0, 3.3)], 18, lambda i, j: "GoldD" if i in (0, 1, 2) else WOODS[j % 4], caps=False)  # круглый стол
f.lathe([(0.6, 2.96), (3.5, 2.95)], 18, "Dark", caps=False)
for i in range(6):
    p = pol(i * 60, 2.7)
    f.tube([p + UP * -0.05, p + UP * 2.96], 0.2, 6, "Dark")
    q = pol(i * 60 + 30, 5.3)                               # табуреты из бочонков
    f.lathe([(0.78, -0.05), (0.95, 0.5), (0.95, 1.2), (0.8, 1.7), (0.7, 1.72)], 9, lambda i, j: WOODS[j % 4], at=q)
    f.lathe([(0.96, 0.4), (1.03, 0.5), (0.96, 0.6)], 9, "Iron", at=q, caps=False)
    f.lathe([(0.84, 1.7), (0.86, 1.9), (0.3, 2.0)], 9, "Red", at=q)
    if i % 3 != 2:
        mug(f, pol(i * 60 + 24, 2.75, 3.3), 1.0, i)
    if i % 2:
        candle(f, pol(i * 60 + 50, 2.2, 3.3))
f.lathe([(0.95, 3.3), (1.0, 3.42)], 10, "Steel", at=pol(150, 2.3))                    # блюдо с хлебом и сыром
f.ball(pol(150, 2.3, 3.8), 0.6, "Bread", 1, 0.05, 1, (1.2, 0.7, 0.8))
solid(f, [[pol(262, 2.4, y) + vec(x, 0, z) for x, z in ((-0.6, -0.4), (0.6, 0), (-0.6, 0.4))] for y in (3.32, 3.9)], "Yolk")
WHEEL = 9.0                                                 # люстра: штурвал на цепях
ring = lambda q, y: [pol(j * 18, q, y) for j in range(20)]
f.rows([ring(3.0, WHEEL), ring(3.5, WHEEL), ring(3.5, WHEEL + 0.36), ring(3.0, WHEEL + 0.36), ring(3.0, WHEEL)], "WoodB", caps=False, flip=False)
for i in range(8):
    f.beam(pol(i * 45, 1.0, WHEEL + 0.18), pol(i * 45, 4.4, WHEEL + 0.18), 0.24, "GoldD" if i % 2 else "Wood")
    candle(f, pol(i * 45 + 22, 3.25, WHEEL + 0.36), 0.5)
for i in range(4):
    f.tube([pol(i * 90 + 45, 3.2, WHEEL + 0.3), pol(i * 90 + 45, 1.0, 12.6)], 0.06, 3, "Iron", caps=False)
f.rows([[pol(j * 15, q, 0.03) for j in range(24)] for q in (4.3, 6.3, 6.6)], lambda i, j: "Gold" if i else ("Red" if j % 2 else "KrakD"), caps=False)   # ковёр
face = lambda a, r: np.stack([vec(-sin(rd(a)), 0, cos(rd(a))), UP, vec(-cos(rd(a)), 0, -sin(rd(a)))], 1)   # Z смотрит в центр
for s, a0 in enumerate((90, 210, 330)):                     # спины прилавков: большие бочки и листовки «разыскивается»
    if s == 1:
        for da, y in ((-15, 1.4), (15, 1.4), (0, 3.7)):
            keg(f, pol(a0 + da, 9.4, y), 1.25, 2.2, face(a0 + da, 0) @ rot(0, pi))
        continue
    for i, da in enumerate((-20, -5, 11, 24)):
        m = face(a0 + da, 0) @ rot(0, 0, (0.06, -0.05, 0.08, -0.07)[i])
        c = pol(a0 + da, 10.42, 4.0 + (i % 2) * 0.5)
        f.box(c, (1.7, 2.3, 0.05), "Paper", m)
        f.box(c + m @ vec(0, 0.85, 0.04), (1.3, 0.24, 0.03), "Ink", m); f.box(c + m @ vec(0, -0.85, 0.04), (1.0, 0.2, 0.03), "Red", m)
        f.poly([c + m @ vec(cos(t) * 0.5, 0.05 + sin(t) * 0.55, 0.05) for t in (k / 8 * TAU for k in range(8))], ("Krak", "Teal", "GoldD", "Violet")[(i + s) % 4], True)
        for e in (-0.18, 0.18):
            f.box(c + m @ vec(e, 0.12, 0.06), (0.14, 0.16, 0.03), "Ink", m)
for i, a in enumerate((30, 150, 270)):                       # у входов бочки и бухты каната
    for s in (-1, 1):
        q = pol(a + s * 20.5, 16.4)
        if (i + s) % 2:
            f.lathe([(0.95, -0.05), (1.2, 0.9), (1.2, 1.7), (0.95, 2.6), (0.8, 2.6), (0.8, 2.45)], 10, lambda i, j: WOODS[j % 4] if i < 4 else "Dark", at=q)
            for y in (0.5, 2.1):
                f.lathe([(1.12, y - 0.12), (1.2, y), (1.12, y + 0.12)], 10, "Iron", at=q, caps=False)
            mug(f, q + UP * 2.6, 1.0, a)
        else:
            for k in range(4):
                f.lathe([(0.62, k * 0.42), (1.08, k * 0.42 + 0.02), (1.14, k * 0.42 + 0.22), (1.08, k * 0.42 + 0.42), (0.62, k * 0.42 + 0.42)], 12, "Rope", at=q, caps=False)

# ============================================================= КРЫША: два яруса чешуи, полосатые навесы, труба
f = form("MapRoofMesh", "tavroof1", reach=6.0)
low = lambda t: (mix(EAVE, 10.8, t), EY + 5.2 * t ** 1.25)
high = lambda t: (mix(13.4, 1.0, t), 16.5 + 6.6 * t ** 1.35)
tiles(f, low, 8, 44)
tiles(f, high, 7, 28)
for prof, n in ((low, 24), (high, 16)):                     # изнанка из досок
    f.rows([[pol(j / n * 360, *prof(t)) - UP * 0.1 for j in range(n)] for t in (0, 0.5, 1)], lambda i, j: WOODS[j % 4], caps=False)
for q, y in ((EAVE + 0.05, EY + 0.04), (13.45, 16.54)):     # золотой кант по краю
    f.rows([[pol(j * 10, q + dx, y + dy) for j in range(36)] for dx, dy in ((0, -0.26), (0.24, -0.1), (0.24, 0.2), (0, 0.3))], "GoldD", caps=False, flip=True)
for s, (a, b) in ((90, ("Red", "Yolk")), (210, ("Orange", "Ink")), (330, ("Teal", "Cream"))):   # навес у каждого места своего цвета
    n = 14
    for i in range(n):
        a0, a1 = s - 33 + 66 * i / n, s - 33 + 66 * (i + 1) / n
        top = [pol(mix(a0, a1, k / 4), EAVE + 0.12, EY - 0.05) for k in range(5)]
        bot = [pol(mix(a0, a1, k / 4), EAVE + 0.5, EY - 1.15 - 0.6 * sin(k / 4 * pi) ** 0.7) for k in range(5)]
        for k in range(4):
            f.quad(top[k], top[k + 1], bot[k + 1], bot[k], a if i % 2 else b, True)
            f.quad(bot[k], bot[k + 1], bot[k + 1] - UP * 0.16, bot[k] - UP * 0.16, "Gold", True)
c = pol(210, R0 - 0.6) + 4.9 * vec(cos(rd(300)), 0, sin(rd(300)))      # труба кузни
for i in range(10):
    w, y = (1.0 if i < 9 else 1.3), 9.6 + i * 1.32
    f.box(c + UP * (y + 0.62), (w * 2, 1.26, w * 2), ("Brick", "BrickB", "BrickC")[i % 3], rot(0, i * 0.06, 0), 0.12)
f.box(c + UP * 23.1, (1.7, 0.3, 1.7), "Coal")

# ============================================================= КРАКЕН обнял якорь. Лицо в +Z
f = form("MapKrakenMesh", "kraken1", reach=5.0)
A0 = vec(0, 21.0, -1.9)                                     # якорь за головой
f.lathe([(1.0, 0), (0.85, 3), (0.72, 15.4)], 8, "Gold", at=A0)
arm = [A0 + vec(sin(t) * 7.6, 8.4 - cos(t) * 8.2, 0) for t in (mix(-1.22, 1.22, i / 12) for i in range(13))]
f.tube(arm, [0.45 + 0.75 * (1 - abs(i / 6 - 1) ** 1.5) for i in range(13)], 7, lambda i, j: "Gold" if j % 3 else "GoldD")
for s in (-1, 1):                                           # лапы
    e, d = arm[0 if s < 0 else -1], unit(arm[0 if s < 0 else -1] - arm[1 if s < 0 else -2])
    x = vec(-d[1], d[0], 0)
    solid(f, [[e + d * u + x * v + vec(0, 0, z) for u, v in ((-1.7, -1.5), (1.7, 0), (-1.7, 1.5), (-0.9, 0))] for z in (-0.55, 0.55)], "Gold")
f.box(A0 + UP * 13.0, (9.0, 1.2, 1.2), "WoodB", None, 0.2)
for x in (-4.4, -1.4, 1.4, 4.4):
    f.box(A0 + vec(x, 13.0, 0), (0.7, 1.5, 1.5), "GoldD", None, 0.12)
f.tube([A0 + vec(cos(t) * 1.7, 17.0 + sin(t) * 1.7, 0) for t in (i / 14 * TAU for i in range(15))], 0.42, 6, "GoldD", caps=False)
H0 = vec(0, 26.2, 1.6)                                      # голова: купол чуть откинут назад
v, faces = ico(3)
tilt = rot(-0.22)
def skin(p):
    k = 1 + 0.05 * sin(p[0] * 7 + 1) * sin(p[1] * 6) * sin(p[2] * 7 + 2)
    w = 3.9 * k * (1 - 0.16 * math.exp(-((p[1] + 0.32) / 0.28) ** 2)) * (1 + 0.12 * clamp(-p[1] - 0.5) * 2)
    return H0 + tilt @ vec(p[0] * w, p[1] * (5.0 if p[1] > 0 else 4.3), p[2] * w * 0.98)
S = [skin(p) for p in v]
for a, b, c in faces:
    m = (v[a] + v[b] + v[c]) / 3
    spot = sin(m[0] * 9 + 2) * sin(m[1] * 8 + m[2] * 5) > 0.62 and m[1] > 0.1
    f.tri(S[a], S[b], S[c], "KrakD" if spot else "Krak")
for s in (-1, 1):                                           # глаза: один под повязкой
    e = H0 + tilt @ vec(s * 2.0, -0.55, 3.15)
    n = unit(vec(s * 0.42, 0.04, 1))
    if s < 0:
        x = unit(np.cross(UP, n)); y = np.cross(n, x)
        ring = lambda q, d: [e + n * d + (x * cos(t) + y * sin(t)) * q for t in (k / 12 * TAU for k in range(12))]
        solid(f, [ring(1.5, 0.1), ring(1.45, 0.62), ring(0.9, 0.86)], "Ink")
        f.box(e + n * 0.9, (0.95, 0.22, 0.12), "Bone", np.stack([unit(x + y), unit(y - x), n], 1)); f.box(e + n * 0.92, (0.95, 0.22, 0.12), "Bone", np.stack([unit(x - y), unit(y + x), n], 1))
    else:
        f.ball(e, 1.42, "Cream", 2, m=None)
        f.ball(e + n * 0.62, 1.0, "Yolk", 2)
        f.ball(e + n * 1.22, 0.56, "Ink", 1, sq=(0.62, 1.35, 0.8))
        f.ball(e + n * 1.52 + vec(0.24, 0.42, 0), 0.2, "Foamy", 0)
    f.tube([e + vec(-1.5, 1.25 - s * 0.35, 0.5), e + n * 0.95 + vec(0, 1.65, 0), e + vec(1.5, 1.25 + s * 0.35, 0.5)], [0.3, 0.62, 0.3], 6, "KrakD")
strap = [H0 + tilt @ vec(cos(t) * 4.02, -0.1 + 0.62 * sin(t + 0.4) * 0 - cos(t) * 1.15, sin(t) * 3.95) for t in (i / 28 * TAU for i in range(29))]
f.tube(strap, 0.16, 4, "Ink", caps=False)
f.tube([H0 + tilt @ vec(x, -2.25 - 0.45 * (1 - (x / 1.5) ** 2), 3.62 - abs(x) * 0.12) for x in (-1.5, -0.8, 0, 0.8, 1.5)], 0.14, 4, "KrakD")   # ухмылка


def tentacle(pts, r0, r1, seg=18, cup=None, n=8):
    way = smooth(pts, seg)
    rad = lambda t: mix(r0, r1, t ** 0.85)
    f.tube(way, rad, n, lambda i, j: "KrakB" if i % 3 == 0 else "Krak")
    for i in range(3, seg):                                 # присоски: cup(t) куда смотрят
        t = i / seg
        d = unit(way[min(i + 1, seg)] - way[i - 1])
        for w in cup(t, d):
            w = unit(w - d * w.dot(d))
            x = np.cross(d, w)
            q = rad(t)
            c = way[i] + w * q * 0.9
            ring = [c + (d * cos(a) + x * sin(a)) * q * 0.42 for a in (k / 6 * TAU for k in range(6))]
            top = c + w * q * 0.24
            for k in range(6):
                p, q2 = ring[k], ring[(k + 1) % 6]
                f.tri(*((top, p, q2) if np.cross(p - top, q2 - top).dot(w) > 0 else (top, q2, p)), "Suck")


flat = lambda t, d: [np.cross(d, UP) - UP * 0.25, -np.cross(d, UP) - UP * 0.25]
LAMPS = []
for a in (30, 150, 270):                                    # три лежат на крыше до самого края и держат фонари над входами
    P = lambda da, r, y: pol(a + da, r, y)
    tentacle([P(-20, 2.0, 23.6), P(-14, 6.0, 21.6), P(6, 9.8, 19.5), P(12, 13.0, 17.9), P(6, 14.9, 15.0), P(-6, 17.6, 12.9), P(-9, 20.4, 11.5), P(-4, 23.2, 10.7), P(3, 25.2, 11.9), P(5, 25.6, 13.9), P(2.6, 24.4, 14.9), P(1.2, 23.6, 14.0)], 1.5, 0.3, 26, flat)
    c = P(-1.0, 24.3, 7.6)                                  # фонарь на цепи
    f.tube([P(-1.0, 24.1, 10.6), c + UP * 1.5], 0.09, 4, "Iron", caps=False)
    f.lathe([(0.95, 0.9), (0.95, 1.05), (0.2, 1.55)], 6, "GoldD", at=c)
    f.lathe([(0.25, -1.35), (0.95, -0.95), (0.95, -0.76)], 6, "GoldD", at=c)
    f.lathe([(0.62, -0.78), (0.74, 0), (0.62, 0.92)], 6, "Glow", at=c)
    for k in range(6):
        q = pol(k * 60, 0.84)
        f.beam(c + q - UP * 0.8, c + q + UP * 0.95, 0.12, "GoldD")
spin = lambda t, d: [vec(cos(t * 14), 0.2, sin(t * 14))]
for s in (-1, 1):                                           # два обвили якорь
    way = [vec(s * 2.2, 23.4, 1.0), vec(s * 4.6, 23.9, 0.6), vec(s * 6.6, 26.2, -0.6), vec(s * 6.4, 29.6, -1.2)]
    for i in range(6 if s > 0 else 5):
        t = i * 1.5 + 0.2
        way.append(vec(s * cos(t) * (2.6 - i * 0.16), 31.0 + i * 0.75 + (0.9 if s < 0 else 0), -1.9 + sin(t) * (2.2 - i * 0.12)))
    tentacle(way, 1.3, 0.24, 26, lambda t, d: [vec(0, -0.3, 1), vec(-s, 0.4, 0.2)])
way = [vec(-2.0, 23.4, 3.4), vec(-5.0, 22.9, 5.4), vec(-8.2, 23.6, 6.0), vec(-10.0, 26.0, 5.6), vec(-9.6, 28.6, 5.2), vec(-8.6, 30.0, 5.4), vec(-7.8, 29.8, 6.2), vec(-7.9, 28.8, 6.5)]
tentacle(way, 1.35, 0.32, 20, lambda t, d: [vec(0.5, 0, 1)])                       # поднял кружку
mug(f, vec(-8.7, 28.6, 6.6), 3.0, 2.6, rot(0.0, 0, 0.2))
for a, k in ((62, 1), (222, -1)):                           # ещё два развалились на верхней крыше
    P = lambda da, r, y: pol(a + da * k, r, y)
    tentacle([P(0, 2.2, 23.4), P(8, 5.6, 21.8), P(26, 9.0, 19.9), P(46, 11.8, 18.5), P(62, 13.6, 18.0), P(70, 14.6, 19.2), P(66, 14.2, 20.6), P(59, 13.2, 20.4)], 1.3, 0.26, 20, flat)

# праздничный колпак: ставит Tavern.luau, пока включён праздник
f = form("MapRoofMesh", "xmas1", reach=2.0)
T0 = H0 + tilt @ vec(0.9, 4.3, 0.2)
way = smooth([T0 + vec(-0.1, 0, 0), T0 + vec(0.3, 1.7, 0), T0 + vec(1.4, 3.0, 0.2), T0 + vec(3.0, 3.1, 0.5), T0 + vec(3.9, 2.0, 0.7)], 9)
f.tube(way, lambda t: 2.35 * (1 - t) ** 0.8 + 0.2, 12, "Red")
q = rot(-0.1, 0, -0.2)
f.rows([[T0 + q @ vec(cos(a) * u * (1 + 0.05 * sin(a * 9)), h, sin(a) * u * (1 + 0.05 * sin(a * 9))) for a in (j / 18 * TAU for j in range(18))] for u, h in ((2.1, -0.5), (2.7, -0.35), (2.8, 0.2), (2.5, 0.6), (2.0, 0.6))], "Snowy", flip=True)
f.ball(way[-1] - UP * 0.4, 0.85, "Snowy", 1, 0.1)

# ёлка с подарками, тоже праздничная
PAINTS.update({"Pine": ("3FAE58", "0E4A34"), "PineB": ("55C268", "15593A")})
f = form("MapRoofMesh", "pine1", reach=3.0)
f.lathe([(0.55, -0.1), (0.42, 1.6)], 7, "Dark")
f.lathe([(1.0, -0.05), (1.25, 0.9), (1.1, 0.9)], 10, "Red", caps=False); f.lathe([(1.22, 0.62), (1.32, 0.76), (1.24, 0.92)], 10, "Gold", caps=False)
g = random.Random(12)
for i in range(5):                                          # ярусы с зубчатым краем, на концах снег
    w, y, h, n = 2.9 - i * 0.5, 1.5 + i * 1.35, 2.3 - i * 0.14, 16 - i * 2
    rim = [pol((j + i * 0.5) / n * 360, w * (1.0 if j % 2 else 0.74), y + (-0.22 if j % 2 else 0.12)) for j in range(n)]
    mid = [pol((j + i * 0.5) / n * 360, w * (0.56 if j % 2 else 0.44), y + h * 0.42) for j in range(n)]
    top = vec(0, y + h, 0)
    for j in range(n):
        k = (j + 1) % n
        f.quad(rim[j], mid[j], mid[k], rim[k], "Pine" if j % 4 < 2 else "PineB")
        f.tri(mid[j], top, mid[k], "PineB" if j % 4 < 2 else "Pine")
        f.tri(rim[j], rim[k], vec(0, y + 0.3, 0), "Pine")
        if j % 2:
            a, b = mix(rim[j], rim[j - 1], 0.45) + UP * 0.08, mix(rim[j], rim[k], 0.45) + UP * 0.08
            c = mix(rim[j], mid[j], 0.5) + UP * 0.12
            f.tri(rim[j] + UP * 0.05, a, c, "Snowy", True); f.tri(rim[j] + UP * 0.05, c, b, "Snowy", True)
    for j in range(1, n, 4 if i % 2 else 2):                # шары на концах веток
        if (j + i) % 3:
            f.ball(rim[j] - UP * 0.2, 0.26 - i * 0.015, ("Red", "Gold", "GemB", "Violet")[(j // 2 + i) % 4], 1)
line = [pol(t * 360 * 3.4, mix(2.45, 0.5, t), mix(1.95, 7.9, t)) for t in (i / 44 for i in range(45))]
f.tube(line, 0.08, 4, "Gold")                               # мишура
S0 = vec(0, 9.55, 0)
for s in (-1, 1):
    pts = [S0 + vec(sin(i * pi / 5) * (0.85 if i % 2 == 0 else 0.36), cos(i * pi / 5) * (0.85 if i % 2 == 0 else 0.36), 0) for i in range(10)]
    for i in range(10):
        f.tri(S0 + vec(0, 0, s * 0.26), pts[i], pts[(i + 1) % 10], "Yolk", True)
for x, z, w, h, t, a, b in ((-2.9, -1.4, 1.6, 1.4, 0.4, "Red", "Gold"), (2.7, -1.6, 1.3, 1.7, -0.3, "Navy", "Cream"), (-1.5, -3.0, 1.1, 0.9, 0.9, "Violet", "Yolk"), (1.0, -3.0, 1.5, 0.8, 0.1, "Teal", "Red")):
    c, m = vec(x, h / 2, z), rot(0, t)                      # подарки с бантами
    f.box(c, (w, h, w), a, m); f.box(c + UP * (h / 2 - 0.12), (w + 0.12, 0.28, w + 0.12), a, m)
    f.box(c, (w + 0.16, h + 0.06, 0.26), b, m); f.box(c, (0.26, h + 0.06, w + 0.16), b, m)
    for s in (-1, 1):
        f.tube([c + UP * (h / 2 + 0.03), c + m @ vec(s * 0.42, h / 2 + 0.5, 0), c + m @ vec(s * 0.6, h / 2 + 0.16, 0), c + UP * (h / 2 + 0.03)], [0.08, 0.13, 0.12, 0.06], 4, b)

# ============================================================= МЕСТА NPC
def stall(name, cloth, back=True):
    """общее: задняя стена из досок, боковые борта, рама вывески"""
    f = form("MapShopMesh" if name == "stallshop" else "MapStallMesh", name, reach=4.0)
    r = random.Random(len(name) * 7)
    n = 13
    tall = 2.2 if name == "stallnav" else 0.0                # за штурманом стена выше: на ней большая карта
    for i in range(n):                                      # задняя стена: доски разной высоты
        a0, a1 = -34 + 68 * i / n, -34 + 68 * (i + 1) / n
        arc(f, loc, a0 + 0.15, a1 - 0.15, 10.6, 10.95, 0, 6.6 + 0.35 * sin(i * 2.4) + (tall if abs(i - 6) < 5 else 0), WOODS[r.randrange(4)])
    arc(f, loc, -34, 34, 10.5, 11.1, 6.05, 6.35, "Dark", 6)
    for s in (-1, 1):                                       # борта до больших столбов
        a, b = loc(s * 34.6, 11.0), loc(s * 35.6, 17.9)
        d = unit(b - a); m = np.stack([np.cross(UP, d), UP, d], 1)
        for i in range(6):
            f.box(mix(a, b, (i + 0.5) / 6) + UP * 1.6, (0.3, 3.2, 1.1), WOODS[(i + (s > 0)) % 4], m)
        f.beam(a + UP * 3.3, b + UP * 3.3, 0.55, "Dark", h=0.3)
    for i in range(4):                                      # помост, на котором стоит NPC
        f.box((0, 0.3, -1.35 + i * 0.95), (4.4, 0.6, 0.9), WOODS[i % 4], None, 0.05)
    c, m = loc(0, 23.2, 11.6), rot(-0.1)                    # рама вывески: сама доска с надписью стоит на сервере
    f.box(c + m @ vec(0, 0, 0.32), (9.6, 2.5, 0.3), "Dark", m, 0.08)
    for y in (-1.2, 1.2):
        f.box(c + m @ vec(0, y, 0), (9.9, 0.36, 0.62), "WoodC", m, 0.08)
    for s in (-1, 1):
        f.box(c + m @ vec(s * 4.75, 0, 0), (0.42, 2.8, 0.7), "WoodB", m, 0.08)
        for y in (-1.2, 1.2):
            f.ball(c + m @ vec(s * 4.75, y, -0.3), 0.3, "Gold", 1)
        f.beam(c + m @ vec(s * 3.6, -1.2, 0.3), loc(s * 9, 21.6, 9.8), 0.3, "Dark")
    return f


def bar(f, a, y, body, top="WoodC", h=0.34):
    """прилавок дугой: body рисует перед, сверху толстая доска"""
    n = 12
    for i in range(n):
        body(f, i, -a + 2 * a * i / n, -a + 2 * a * (i + 1) / n)
    arc(f, loc, -a - 1, a + 1, 16.3, 18.35, y, y + h, top, 10)
    arc(f, loc, -a - 1.1, a + 1.1, 18.3, 18.45, y + 0.03, y + h - 0.03, "Dark", 10)


TOPY = 2.3          # верх прилавка
put = lambda a, r, y=TOPY: loc(a, r, y)

# --------------------- кузня
f = stall("stallsmith", "Orange")


def bricks(f, i, a0, a1):
    for k in range(2):
        o = (a1 - a0) / 2 * (k % 2)
        arc(f, loc, a0 + 0.12 - o / 2, a1 - 0.12 - o / 2, 16.6, 18.0 + (i * 7 + k * 3) % 4 * 0.05, k * 0.99, k * 0.99 + 0.94, ("Brick", "BrickB", "BrickC", "BrickB")[(i + k * 2) % 4])


bar(f, 29, TOPY - 0.34, bricks, "WoodB")
F = vec(4.9, 0, 0.8)                                        # печь: кирпичный купол, жерло к покупателю
prof = [(2.45, 0), (2.5, 0.8), (2.5, 1.6), (2.5, 2.4), (2.48, 3.2), (2.42, 4.0), (2.25, 4.8), (1.9, 5.6), (1.45, 6.4), (1.2, 7.2), (1.15, 8.4), (1.1, 9.8)]
CL = ("Clay", "ClayB", "ClayC", "ClayB")
mouth = lambda i, j: 2 <= i <= 4 and j in (12, 13, 14)      # 18 кирпичей в ряду, жерло смотрит в -Z
f.lathe(prof, 18, lambda i, j: None if mouth(i, j) else CL[(j * 3 + i * 2 + i // 3) % 4], at=F, caps=False)
g = random.Random(2)
for i in range(1, 7):                                       # выпуклые кирпичи
    for j in range(18):
        if g.random() < 0.3 and not mouth(i, j) and not mouth(i, (j + 1) % 18) and not mouth(i, (j - 1) % 18):
            q = [pol((j + u) * 20, prof[i + v][0] + 0.13, mix(prof[i][1], prof[i + 1][1], 0.08 + v * 0.84)) + F for u, v in ((0.06, 0), (0.94, 0), (0.94, 1), (0.06, 1))]
            n = unit(vec(*(q[0] + q[1] - F * 2)) * vec(1, 0, 1))
            solid(f, [[p - n * 0.2 for p in q], q], CL[(j + i) % 4])
f.lathe([(1.7, 1.7), (1.75, 3.8), (0.2, 4.4)][::-1], 10, "Coal", at=F, caps=False)
f.poly([F + pol(-k * 36, 2.3, 1.62) for k in range(10)], "Coal")
for i in range(11):                                         # каменная арка вокруг жерла
    t = mix(-0.25, pi + 0.25, i / 10)
    c = F + vec(cos(t) * 1.42, 2.5 + sin(t) * 1.5 if 0 <= t <= pi else 1.95, -2.42)
    f.box(c, (0.62, 0.56, 0.6), ("Brick", "BrickC")[i % 2], rot(0, 0, t), 0.06)
f.box(F + vec(0, 1.4, -2.5), (3.9, 0.36, 1.1), "Iron", None, 0.06)
for i in range(12):                                         # угли и языки огня
    f.ball(F + vec(g.uniform(-1.1, 1.1), 1.7 + g.uniform(0, 0.25), g.uniform(-2.2, 0.2)), g.uniform(0.24, 0.42), ("Coal", "Fire", "Coal", "FireB")[i % 4], 0)
for x, z, h, q in ((0, -1.3, 1.7, "FireB"), (-0.6, -1.0, 1.4, "Fire"), (0.62, -1.05, 1.5, "Fire"), (-0.95, -1.5, 0.8, "Fire"), (0.95, -1.6, 0.9, "FireB")):
    f.lathe([(0.2, 0), (0.36, h * 0.3), (0.16, h * 0.7), (0.01, h)], 6, q, at=F + vec(x, 1.75, z), caps=False)
P0 = vec(-3.7, 0, -0.5)                                     # колода и наковальня
f.lathe([(1.05, 0), (0.95, 0.4), (0.95, 2.0)], 9, lambda i, j: "Dark" if j % 2 else "WoodB", at=P0)
f.box(P0 + UP * 2.15, (1.5, 0.3, 1.1), "Iron", None, 0.06); f.box(P0 + UP * 2.5, (0.8, 0.5, 0.7), "Iron")
f.box(P0 + UP * 2.98, (2.4, 0.56, 1.05), "Steel", None, 0.08)
solid(f, [[P0 + vec(1.2 + x, 2.98 + y * k, z * k) for y, z in ((-0.24, -0.45), (0.26, -0.45), (0.26, 0.45), (-0.24, 0.45))] for x, k in ((0, 1), (0.6, 0.7), (1.3, 0.12))], "Steel")
f.box(P0 + vec(-0.1, 3.32, 0), (2.7, 0.12, 0.34), "Fire", rot(0, 0.25)); f.box(P0 + vec(-1.5, 3.32, 0.4), (0.7, 0.16, 0.24), "Dark", rot(0, 0.25))
for a, paint in ((-24, "Gold"), (-19.5, "Steel")):          # слитки на прилавке
    for i, (x, y) in enumerate(((-0.42, 0), (0.42, 0), (0, 0.42))):
        solid(f, [[put(a, 17.4) + vec(x + u * k, y + h, w * k2) for u, w in ((-0.4, -0.75), (0.4, -0.75), (0.4, 0.75), (-0.4, 0.75))] for h, k, k2 in ((0.0, 1, 1), (0.4, 0.72, 0.88))], paint)
q = put(23, 17.3)                                           # реликвия на подставке: самоцвет в золотых лапах
f.lathe([(0.75, 0), (0.7, 0.2), (0.25, 0.4), (0.3, 0.8)], 8, "GoldD", at=q)
f.ball(q + UP * 1.35, 0.62, "GemR", 0, sq=(0.8, 1.25, 0.8))
for k in range(4):
    f.tube([q + pol(k * 90, 0.28, 0.7), q + pol(k * 90, 0.72, 1.1), q + pol(k * 90, 0.55, 1.7)], [0.11, 0.1, 0.04], 4, "Gold")
f.lathe([(0.95, 0), (1.2, 0.8), (1.2, 1.7), (1.0, 2.4), (0.86, 2.4), (0.86, 2.1)], 10, lambda i, j: WOODS[j % 4] if i < 4 else "Dark", at=(-6.6, 0, 1.6))   # закалочная бочка
f.lathe([(0.9, 2.12), (0.02, 2.14)], 10, "Aqua", at=(-6.6, 0, 1.6), caps=False)
f.beam((-6.9, 1.6, 1.5), (-6.2, 4.6, 1.9), 0.18, "Steel", h=0.5); f.beam((-6.25, 4.5, 1.88), (-6.05, 5.3, 1.98), 0.24, "Dark")
W = lambda a, y, d=0.0: loc(a, 11.0 + d, y)                  # на стене: молоты, клещи, сабли
for a, y, kind in ((-29, 4.4, 0), (-24, 4.4, 1), (-19, 4.4, 2), (-14, 4.4, 0)):
    c = W(a, y, 0.15)
    m = rot(0, rd(-a))
    f.box(c + UP * 0.6, (0.4, 0.14, 0.3), "Iron", m)
    if kind == 0:
        f.box(c - UP * 0.6, (0.2, 2.3, 0.2), "WoodC", m); f.box(c + vec(0, -1.7, 0), (1.2, 0.62, 0.55), "Steel", m, 0.08)
    elif kind == 1:
        for s in (-1, 1):
            f.box(c + m @ vec(s * 0.12, -0.7, 0), (0.13, 2.4, 0.14), "Iron", m @ rot(0, 0, s * 0.16))
    else:
        f.box(c - UP * 0.75, (0.44, 2.2, 0.1), "Steel", m); f.box(c + UP * 0.36, (1.0, 0.18, 0.24), "Gold", m); f.box(c + UP * 0.72, (0.2, 0.6, 0.2), "Dark", m)
c = W(0, 9.6, 0.6)                                          # акулья пасть над местом: челюсти раскрыты, зубы в два ряда
jaw = lambda t, q, z: c + vec(cos(t) * 2.8 * q, (sin(t) * (1.4 if sin(t) > 0 else 1.75) + 0.35 * cos(2 * t)) * q, z)
f.tube([jaw(i / 22 * TAU, 1, 0) for i in range(23)], [0.24 + 0.3 * abs(cos(i / 22 * TAU)) ** 3 for i in range(23)], 7, "Bone", caps=False)
for s0 in (0, pi):
    for i in range(9):
        for back in (0, 1):
            t = s0 + mix(0.42, pi - 0.42, (i + 0.5 * back + 0.25) / 9.2)
            w, long = (0.17, 0.52 + 0.2 * sin((i + 0.5) / 9 * pi)) if not back else (0.13, 0.4)
            z = -0.2 + back * 0.3
            p0, p1, p2 = jaw(t - w, 0.95, z), jaw(t + w, 0.95, z), jaw(t, 0.95, z + 0.24)
            tip = jaw(t, 0.95, z - 0.14) + vec(0, -1 if s0 == 0 else 1, 0) * long
            solid(f, [[p0, p1, p2], [tip, tip, tip]], "Foamy")
hang(f, jaw(0.5, 1, 0), jaw(pi - 0.5, 1, 0))
B0 = vec(2.1, 0, 2.0)                                       # мехи
f.box(B0 + vec(-0.4, 1.3, 0.1), (0.24, 2.6, 0.24), "Dark")
solid(f, [[B0 + vec(-0.4 + x, 2.6 + y * k, z * k * 0.9) for y, z in ((-0.62, -0.7), (0.62, -0.7), (0.62, 0.7), (-0.62, 0.7))] for x, k in ((-1.0, 1), (0.2, 0.9), (0.9, 0.2))], "Red")

# --------------------- штурман
f = stall("stallnav", "Teal")


def draped(f, i, a0, a1):
    arc(f, loc, a0, a1, 16.6, 17.8, 0, TOPY - 0.34, "Dark")
    wave = lambda u: 18.05 + 0.16 * sin(u * 0.62)
    f.sheet(lambda u, v: loc(mix(a0, a1, u), wave(mix(a0, a1, u) * 4) + v * 0.1, mix(TOPY - 0.2, 0.3, v)), 3, 1, "Navy", True)
    f.sheet(lambda u, v: loc(mix(a0, a1, u), wave(mix(a0, a1, u) * 4) + 0.1 + v * 0.03, mix(0.62, 0.3, v)), 3, 1, "Gold", True)


bar(f, 29, TOPY - 0.34, draped)
c, m = loc(0, 18.42, 1.2), np.eye(3)                       # роза ветров на скатерти
for i in range(8):
    t, long = i * pi / 4, (0.98 if i % 2 == 0 else 0.6)
    d, x = vec(sin(t), cos(t), 0), vec(cos(t), -sin(t), 0)
    for s, q in ((-1, "Gold"), (1, "Cream")):
        f.tri(c + vec(0, 0, -0.16), c + d * long, c + unit(d + x * s) * 0.3, q, True)
f.sheet(lambda u, v: put(mix(-11, 12, u), mix(16.7, 18.0, v), TOPY + 0.03 + 0.5 * max(0, abs(u - 0.5) - 0.43) * 6), 10, 1, "Paper")     # карта на столе
for a, q, w in ((-6, 17.2, 0.5), (1, 17.5, 0.62), (7, 17.1, 0.45)):
    f.lathe([(w, 0.05), (w * 0.7, 0.09)], 7, ("LeafB", "Dry", "LeafB")[int(a) % 3], at=put(a, q))
for s in (-1, 1):
    f.box(put(3.4, 17.3) + UP * 0.12, (0.62, 0.05, 0.13), "Red", rot(0, s * pi / 4))
q = put(-22, 17.3)                                          # песочные часы, книги, свечи
for y in (0, 1.5):
    f.lathe([(0.5, y), (0.5, y + 0.16)], 8, "GoldD", at=q)
f.lathe([(0.36, 0.16), (0.4, 0.5), (0.08, 0.83), (0.4, 1.16), (0.36, 1.5)], 8, lambda i, j: "Yolk" if i in (0, 2) else "Glass", at=q)
for k in range(3):
    f.tube([q + pol(k * 120, 0.42, 0.1), q + pol(k * 120, 0.42, 1.55)], 0.05, 4, "Gold")
for i, (paint, t) in enumerate((("Red", 0.1), ("Teal", -0.2), ("Violet", 0.25))):
    f.box(put(20, 17.3) + UP * (0.22 + i * 0.42), (1.5, 0.36, 1.1), paint, rot(0, t), 0.05); f.box(put(20, 17.3) + rot(0, t) @ vec(0.06, 0, -0.05) + UP * (0.22 + i * 0.42), (1.5, 0.26, 1.08), "Paper", rot(0, t))
candle(f, put(20, 17.3) + UP * 1.24, 0.5); candle(f, put(-15, 17.6), 0.9)
G = vec(5.0, 0, 0.4)                                        # глобус пяти миров в латунном кольце
f.lathe([(1.3, 0), (1.3, 0.25), (0.35, 0.6), (0.3, 1.5), (0.7, 1.9)], 9, "Dark", at=G)
gc, axis = G + UP * 4.0, rot(0, 0, 0.4)
v2, f2 = ico(3)
for a, b, d in f2:
    p = (v2[a] + v2[b] + v2[d]) / 3
    land = sin(p[0] * 4 + 1) * sin(p[1] * 3.4 + 0.6) + sin(p[2] * 4.2 + p[0] * 2) * 0.6
    f.tri(*(gc + axis @ (v2[i] * 1.72) for i in (a, b, d)), ("LeafB", "Dry", "Violet", "Orange")[int((math.atan2(p[2], p[0]) + pi) / TAU * 3.99)] if land > 0.42 else "Sea")
ringm = [gc + axis @ vec(cos(t) * 2.05, sin(t) * 2.05, 0) for t in (i / 24 * TAU for i in range(25))]
f.tube(ringm, 0.13, 5, "Gold", caps=False)
f.tube([gc + axis @ vec(cos(t) * 2.05, 0, sin(t) * 2.05) for t in (i / 24 * TAU for i in range(25))], 0.1, 4, "GoldD", caps=False)
for s in (-1, 1):
    f.ball(gc + axis @ vec(0, s * 2.05, 0), 0.24, "Gold", 1)
T = vec(-4.9, 3.6, -0.4)                                    # подзорная труба на треноге смотрит в небо
for k in range(3):
    f.tube([T, vec(T[0] + cos(k * TAU / 3 + 0.5) * 1.5, 0, T[2] + sin(k * TAU / 3 + 0.5) * 1.5)], 0.13, 5, "Dark")
d = unit(vec(-0.1, 0.5, -0.86))
for a, b, q, paint in ((-1.9, -0.5, 0.26, "Dark"), (-0.5, 1.0, 0.36, "GoldD"), (1.0, 2.6, 0.46, "Teal"), (2.5, 2.95, 0.56, "Gold")):
    f.tube([T + d * a + UP * 0.3, T + d * b + UP * 0.3], q, 9, paint)
cw = lambda x, y, d=0.0: loc(x * 6.4, 11.25 + d + 0.04 * sin(x * 3), 3.3 + (y - 2.2) * 1.14)               # большая карта пяти миров на стене
f.sheet(lambda u, v: cw(mix(-3.4, 3.4, u), mix(2.2, 6.9, v)), 14, 1, "Paper")
for y in (2.1, 7.0):
    f.tube([cw(x, y, 0.06) for x in (-3.7, -1.8, 0, 1.8, 3.7)], 0.2, 6, "Dark")
isles = [(-2.7, 3.4, "Yolk"), (-1.5, 5.6, "Teal"), (0.1, 6.2, "Orange"), (1.4, 5.1, "Violet"), (2.7, 5.9, "Ink")]
for i, (x, y, paint) in enumerate(isles):
    ring = [cw(x + cos(t) * 0.52 * (1 + 0.2 * sin(t * 3 + i)), y + sin(t) * 0.42 * (1 + 0.2 * cos(t * 2 + i)), 0.07) for t in (k / 9 * TAU for k in range(9))]
    f.poly(ring, paint, True)
    if i < 4:
        for k in range(1, 6):                               # путь пунктиром
            x1, y1, _ = isles[i + 1]
            if k % 2 or k > 1:
                f.box(cw(mix(x, x1, (k + 0.5) / 7), mix(y, y1, (k + 0.5) / 7), 0.09), (0.16, 0.16, 0.05), "Red")
for s in (-1, 1):                                           # тубусы с картами по бокам
    a = s * 27
    arc(f, loc, a - 5, a + 5, 10.95, 12.2, 0, 2.6, "WoodB")
    for i in range(6):
        p = loc(a - 3.6 + (i % 3) * 3.6, 11.4 + (i // 3) * 0.5, 2.2)
        f.tube([p, p + vec((i % 3 - 1) * 0.3, 2.0 + (i * 7 % 4) * 0.3, 0.1)], 0.24, 6, ("Paper", "Cream", "Paper", "Red")[i % 4])
c = loc(0, 11.5, 10.9)                                      # штурвал над местом
f.tube([c + vec(cos(t) * 1.35, sin(t) * 1.35, 0) for t in (i / 18 * TAU for i in range(19))], 0.2, 5, "WoodB", caps=False)
for i in range(8):
    t = i * pi / 4
    f.tube([c, c + vec(cos(t) * 2.05, sin(t) * 2.05, 0)], [0.13, 0.1], 5, "Gold" if i % 2 else "Dark")
f.ball(c, 0.42, "Gold", 1)
hang(f, c + vec(-0.95, 0.95, 0), c + vec(0.95, 0.95, 0))

# --------------------- торговец
f = stall("stallshop", "Red")


def kegs(f, i, a0, a1):                                     # прилавок из бочек под скатертью
    c = loc((a0 + a1) / 2, 17.2)
    f.lathe([(0.62, 0), (0.86, 0.7), (0.86, 1.3), (0.72, 1.96)], 8, lambda k, j: WOODS[(j + i) % 4], at=c, caps=False)
    f.lathe([(0.8, 0.55), (0.92, 0.65), (0.86, 0.8)], 8, "Iron", at=c, caps=False)
    top = [loc(mix(a0, a1, k / 4), 18.42, TOPY - 0.05) for k in range(5)]
    bot = [loc(mix(a0, a1, k / 4), 18.5, TOPY - 0.75 - 0.62 * sin(k / 4 * pi) ** 0.8) for k in range(5)]
    for k in range(4):
        f.quad(top[k], top[k + 1], bot[k + 1], bot[k], "Red" if i % 2 else "Yolk", True)


bar(f, 29, TOPY - 0.34, kegs)
BOT = ("Lime", "Pink", "Aqua", "Violet", "Orange", "GemR", "GemB", "Yolk")
for i, a in enumerate((-27, -24, -21, -25.6, -22.4)):        # зелья из лавки на прилавке
    bottle(f, put(a, 17.0 if i < 3 else 17.9), 1.25 if i < 3 else 0.95, ("Lime", "Pink", "Lime", "Pink", "Aqua")[i])
for i in range(6):                                          # столбики монет
    a, h = 17 + (i % 3) * 2.6, (0.5, 0.9, 0.35, 0.7, 0.3, 0.55)[i]
    f.lathe([(0.34, 0), (0.36, h * 0.5), (0.34, h)], 8, "Gold" if i % 2 else "GoldD", at=put(a, 17.0 + (i // 3) * 0.8))
q = put(26, 17.3)                                           # весы
f.lathe([(0.6, 0), (0.5, 0.16), (0.1, 0.3), (0.08, 2.1), (0.2, 2.2)], 7, "Gold", at=q)
f.beam(q + vec(-1.0, 1.9, 0.1), q + vec(1.0, 2.15, -0.1), 0.12, "GoldD")
for s, y in ((-1, 0.8), (1, 1.05)):
    f.lathe([(0.12, 0), (0.5, 0.2), (0.46, 0.22)], 8, "Gold", at=q + vec(s * 1.0, y, -s * 0.1))
    for k in range(3):
        f.tube([q + vec(s, y + 0.2, -s * 0.1) + pol(k * 120, 0.45), q + vec(s, y + 1.08, -s * 0.1)], 0.03, 3, "Iron", caps=False)
g = random.Random(6)
for y in (3.4, 5.3):                                        # полки: зелья всех цветов
    shelf(f, -31, 31, 11.0, y)
    for i in range(19):
        a = -28.5 + i * 3.15
        if g.random() < 0.08:
            continue
        bottle(f, loc(a, 11.5, y + 0.18), g.uniform(0.85, 1.2), BOT[g.randrange(8)], g.uniform(0, 0.4))
arc(f, loc, -31, 31, 11.0, 12.0, 0, 0.3, "Dark", 6)
for i in range(6):                                          # ящички под полками
    a = -27 + i * 10.8
    arc(f, loc, a - 4.6, a + 4.6, 10.9, 11.9, 0.35, 2.7, WOODS[i % 4])
    for k in (1.0, 2.1):
        f.ball(loc(a, 11.98, k), 0.13, "Gold", 0)
c = loc(0, 11.7, 8.3)                                       # золотая кирка и пиратская шляпа: то, что продаётся
f.tube([c + vec(-1.6, -1.5, 0), c + vec(1.4, 1.3, 0)], 0.14, 6, "WoodC")
f.tube([c + vec(1.4, 1.3, -0.05) + vec(x * 0.72 + y * 0.7, -x * 0.72 + y * 0.7, 0) for x, y in ((-2.1, -0.7), (-1.1, 0.0), (0, 0.22), (1.1, 0.0), (2.1, -0.7))], [0.05, 0.26, 0.32, 0.26, 0.05], 6, "Gold")
hang(f, c + vec(-1.3, -1.2, 0), c + vec(0.9, 0.85, 0))
H = loc(-22, 11.6, 7.2)
f.lathe([(0.95, 0.1), (0.9, 0.7), (0.55, 1.1)], 9, "Ink", at=H)
for s in (-1, 1):
    f.sheet(lambda u, v, s=s: H + vec((u - 0.5) * 4.0, v * (1.75 - 1.5 * abs(u - 0.5) ** 1.3 * 2) , s * (0.95 - 0.7 * abs(u - 0.5) * 2 + 0.25 * v)), 8, 1, "Ink", True)
    f.tube([H + vec((u - 0.5) * 4.0, 1.75 - 1.5 * abs(u - 0.5) ** 1.3 * 2, s * (1.2 - 0.7 * abs(u - 0.5) * 2)) for u in (i / 8 for i in range(9))], 0.09, 4, "Gold")
hang(f, H + vec(-1.5, 0.5, 0), H + vec(1.5, 0.5, 0))
f.ball(H + vec(0, 0.85, -1.25), 0.36, "Bone", 1, sq=(1, 1, 0.5))
keg(f, (-5.4, 2.0, 0.6), 1.7, 3.4, rot(0, 0.25))            # бочка с краном на козлах
for z in (-0.9, 0.9):
    f.box(vec(-5.4, 0.35, 0.6) + rot(0, 0.25) @ vec(0, 0, z), (3.0, 0.7, 0.4), "Dark", rot(0, 0.25))
C = vec(5.2, 0, 0.6)                                        # открытый сундук на ящике
f.box(C + UP * 0.75, (3.4, 1.5, 2.4), "WoodB", rot(0, -0.25), 0.08)
box = next(q for q in ALL["MapLootMesh"] if q.name == "chest1")
f.join(box, rot(0, -0.25), C + UP * 1.5, 0.86)
for i, (a, q, paint) in enumerate(((-33, 13.4, "Teal"), (-32, 14.4, "Red"), (33, 13.0, "Violet"))):      # рулоны ковров
    p = loc(a, q)
    f.tube([p, p + vec(0.15, 4.6 + i * 0.4, 0.2)], 0.5, 9, lambda k, j, paint=paint: paint if j % 3 else "Gold")
for i, x in enumerate((-6.4, 6.6)):                         # рыба вялится под навесом
    p = loc(0, 18.6, 8.7) + vec(x, 0, 0)
    f.tube([p + UP * 0.9, p], 0.04, 3, "Rope", caps=False)
    solid(f, [[p + vec(cos(t) * w * 0.28, -y, sin(t) * w) for t in (k / 8 * TAU for k in range(8))] for y, w in ((0, 0.06), (0.4, 0.34), (1.1, 0.46), (1.8, 0.24), (2.1, 0.1))], lambda k, j: "Sea" if j in (0, 1, 2, 7) else "Steel")
    solid(f, [[p + vec(e, -y, z) for y, z in ((1.95, 0), (2.7, -0.5), (2.5, 0), (2.7, 0.5))] for e in (-0.05, 0.05)], "Sea")
