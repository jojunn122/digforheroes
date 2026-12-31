"""Порт мира 2 для map_forms.py: страшная таверна (зал, крыша, рогатый череп), три места торговцев, храм вместо корабля, башня вместо маяка.
Каждая модель стоит точно там же, где пиратская (map_tavern), и держится за ту же невидимую опору: столбы, стол и прилавки не двигать.
Ставит их client/Haunt. Формы с именем на glow светятся (Neon), цвет им даёт игра."""
from math import sqrt
from map_tavern import *
import map_hueco                    # краски кости и камня

PAINTS.update({
    "Nite": ("4A5F7A", "141E2C"), "NiteB": ("3A4D66", "101824"), "NiteC": ("5B728F", "1C2838"),
    "Rag": ("3C4860", "10151F"), "RagB": ("2A3448", "0B0F18"), "Gore": ("B02A44", "3E0A18"), "GoreB": ("8A1D34", "2C0712"),
    "Soul": ("D8FFF6", "38E8C4"), "Rust2": ("8C93A2", "2E3644"), "Coin2": ("DCE6F0", "5E7088"),
})
BONES = ("Skull2", "Skull2B")
CRYPT, CROWN, LORD, CULT, SHOP, FANE = "MapCryptMesh", "MapCrownMesh", "MapLordMesh", "MapCultMesh", "MapMaskMesh", "MapFaneMesh"


def skull(f, at, k=1.0, m=None, jaw=True):
    """череп размером около 1. Смотрит в -Z своего поворота. Мелкие проще"""
    m = np.eye(3) if m is None else m
    P = lambda x, y, z: vec(*at) + m @ vec(x, y, z) * k
    big = k > 1.4
    f.ball(P(0, 0.62, 0.05), 0.5 * k if big else 0.54 * k, "Skull2", 1 if big else 0, 0.04, 2, (0.94, 0.92, 1.08), m)
    if jaw:
        f.box(P(0, 0.2, -0.2), (0.52 * k, 0.34 * k, 0.5 * k), "Skull2B", m, 0.06 * k if big else 0)
    for s in (-1, 1):
        if big:
            f.ball(P(s * 0.2, 0.55, -0.42), 0.15 * k, "Socket", 0, 0, 1, (1, 1, 0.6), m)
        else:
            f.poly([P(s * 0.2 + x, 0.55 + y, -0.52) for x, y in ((-0.13, 0.02 + s * 0.05), (0.13, 0.02 - s * 0.05), (0.09, 0.17), (-0.09, 0.17))][::-1], "Socket", True)
            f.poly([P(s * 0.2 + x, 0.55 + y, -0.52) for x, y in ((-0.13, 0.04), (-0.08, -0.12), (0.08, -0.12), (0.13, 0.04))][::-1], "Socket", True)
    f.poly([P(-0.07, 0.3, -0.52), P(0.07, 0.3, -0.52), P(0, 0.44, -0.52)][::-1], "Socket", True)
    if jaw:
        for x in (-0.13, 0.0, 0.13):
            f.poly([P(x - 0.03, 0.05, -0.465), P(x + 0.03, 0.05, -0.465), P(x + 0.03, 0.22, -0.465), P(x - 0.03, 0.22, -0.465)][::-1], "Socket", True)


def bone(f, a, b, w, paint="Skull2"):
    """кость с головками на концах, тонкая просто с утолщениями"""
    a, b = np.asarray(a, dtype=float), np.asarray(b, dtype=float)
    if w < 0.22:
        f.tube([a, mix(a, b, 0.18), mix(a, b, 0.82), b], [w * 1.7, w * 0.8, w * 0.8, w * 1.7], 4, paint)
        return
    f.tube([a, mix(a, b, 0.25), mix(a, b, 0.75), b], [w * 1.25, w * 0.75, w * 0.75, w * 1.25], 5, paint)
    s = unit(np.cross(b - a, vec(0.3, 1, 0.2)))
    for p in (a, b):
        for q in (-1, 1):
            f.ball(p + s * q * w * 0.8, w * 1.05, paint, 0)


def horn(f, pts, r, paint="Skull2", n=7, seg=10):
    f.tube(smooth(pts, seg), lambda t: r * max(0.0, 1 - t) ** 0.75 + 0.03, n, lambda i, j: paint if i % 2 else "Skull2B")


def spine(f, at, h, r, step, paint="Skull2", sides=6):
    """столб из позвонков"""
    n = max(2, round(h / step))
    prof = []
    for i in range(n):
        y = h * i / n
        prof += [(r * 0.72, y), (r * 1.1, y + h / n * 0.25), (r * 1.1, y + h / n * 0.72)]
    f.lathe(prof + [(r * 0.72, h)], sides, lambda i, j: paint if i % 3 != 2 else "NiteB", at=at)


def flame(f, at, h, w=0.4):
    f.lathe([(w * 0.5, 0), (w, h * 0.28), (w * 0.5, h * 0.62), (0.01, h)], 6, "Soul", at=at, caps=False)


def wick(f, g, at, h=0.7):
    f.lathe([(0.2, 0), (0.15, h * 0.4), (0.16, h)], 6, "Skull2", at=at)
    flame(g, vec(*at) + UP * h, 0.5, 0.13)


face_in = lambda a: np.stack([vec(-sin(rd(a)), 0, cos(rd(a))), UP, vec(-cos(rd(a)), 0, -sin(rd(a)))], 1)      # Z к центру, -Z наружу

# ============================================================= ЗАЛ
f, g = form(CRYPT, "crypthall1", reach=6.0), form(CRYPT, "crypthall1glow", dim=0.0)
f.rows([[pol(j * 15, r, y) for j in range(24)] for r, y in ((21.0, -0.7), (20.7, 0.0), (20.1, 0.02), (20.0, -0.12))], lambda i, j: ("Lime2", "Lime2B")[(j + i) % 2], caps=False, flip=True)
f.poly([pol(-j * 15, 20.05, -0.1) for j in range(24)], "Void2")
r = random.Random(3)
edges = [1.0, 3.6, 6.4, 9.0, 11.6, 14.0, 16.0, 18.2, 20.0]
for i in range(len(edges) - 1):                             # чёрные плиты, между ними костяные кольца
    n = (12, 12, 18, 24, 24, 36, 36, 36)[i]
    for j in range(n):
        g0 = 0.05 / edges[i + 1] * 57
        a0, a1, e0, e1 = j / n * 360 + g0, (j + 1) / n * 360 - g0, edges[i] + 0.05, edges[i + 1] - 0.05
        y = r.uniform(-0.04, 0.0)
        paint = ("Skull2B" if j % 2 else "Lime2B") if i in (2, 5) and j % 3 == 0 else ("Nite", "NiteB", "NiteC")[r.randrange(3)]
        f.quad(pol(a0, e0, y), pol(a1, e0, y), pol(a1, e1, y), pol(a0, e1, y), paint)
for i in range(8):                                          # трещины светятся
    a, q = i * 45 + 9, 6.8
    pts = [pol(a, q, 0.03)]
    for k in range(3):
        a += r.uniform(-7, 7); q += r.uniform(1.0, 2.2)
        pts.append(pol(a, q, 0.03))
    for p, q2 in zip(pts, pts[1:]):
        s = unit(np.cross(q2 - p, UP)) * 0.07
        g.quad(p - s, p + s, q2 + s, q2 - s, "Soul", True)
for a in SIDES:                                             # большие столбы: позвонки, на середине череп, вверху когти
    p = pol(a, 18.5)
    f.lathe([(1.05, -0.1), (1.05, 0.7), (0.75, 1.0)], 8, "NiteC", at=p)
    spine(f, p + UP * 0.9, 8.6, 0.66, 0.95)
    m = face_in(a)
    skull(f, p + m @ vec(0, 4.4, -0.55), 1.5, m)
    side = unit(vec(-p[2], 0, p[0]))
    for s in (-1, 1):
        horn(f, [p + UP * 6.4, p + side * s * 1.3 + UP * 7.4, p + side * s * 2.3 + UP * 8.6, p + side * s * 2.6 + UP * 9.9], 0.36, n=6, seg=6)
    q = pol(a, 10.9)
    f.lathe([(0.62, -0.1), (0.5, 0.6), (0.42, 7), (0.5, 15.0)], 6, "Nite", at=q)
for i in range(24):                                         # балки
    f.beam(pol(i * 15, 18.5, 9.9), pol(i * 15 + 15, 18.5, 9.9), 0.6, "NiteB", h=0.5)
    f.beam(pol(i * 15, 10.9, 14.0), pol(i * 15 + 15, 10.9, 14.0), 0.5, "NiteB", h=0.5)
for i in range(12):                                         # стропила: рёбра
    a = i * 30 + 15
    f.tube([pol(a, 21.9, 9.2), pol(a, 18.4, 10.6), pol(a, 14.4, 12.6), pol(a, 10.7, 13.9)], [0.2, 0.34, 0.34, 0.26], 5, BONES[i % 2])
for i in range(24):                                         # верхний ярус: камень и окна-глаза
    arc(f, pol, i * 15 + 0.2, i * 15 + 14.8, 10.7, 11.0, 14.2, 17.0, ("Nite", "NiteB", "NiteC")[i * 5 % 3])
    if i % 2 == 0:
        c, n = pol(i * 15 + 7.5, 10.98, 15.6), pol(i * 15 + 7.5, 1)
        x = vec(-n[2], 0, n[0])
        eye = lambda k, d: [c + n * d + x * cos(t) * 1.25 * k + UP * sin(t) * 0.72 * k * abs(sin(t)) ** 0.35 for t in (q / 12 * TAU for q in range(12))]
        f.rows([eye(1.15, 0), eye(1.15, 0.24), eye(0.8, 0.24), eye(0.8, 0.06)], "Skull2", caps=False)
        g.poly(eye(0.82, 0.1)[::-1], "Soul", True)
        f.box(c + n * 0.16, (0.2, 1.0, 0.12), "Void2", face_in(i * 15 + 7.5))
hall, f = f, form(FANE, "cryptcore1", reach=6.0)           # середина зала отдельной моделью: файл не резиновый
spine(f, (0, -0.1, 0), 22.1, 1.12, 1.6, sides=8)                    # посередине хребет до самой крыши
for i in range(5):
    for s in (0, 1):
        a = i * 74 + s * 180
        horn(f, [pol(a, 0.8, 5.6 + i * 2.6), pol(a, 2.0, 6.2 + i * 2.6), pol(a + 10, 2.9, 5.6 + i * 2.6), pol(a + 16, 3.1, 4.5 + i * 2.6)], 0.26, n=5, seg=5)
f.lathe([(2.4, -0.1), (2.0, 0.5), (1.7, 1.6), (2.3, 2.6), (3.6, 2.95), (3.7, 3.22), (3.5, 3.3), (1.0, 3.3)], 16, lambda i, j: "Lime2" if (i + j) % 2 else "Lime2B", caps=False)   # алтарь
for i in range(8):                                          # черепа горкой вокруг хребта
    a, q, y = i * 45, (1.55 if i % 2 else 1.95), (3.3 if i % 2 else 3.25)
    skull(f, pol(a, q, y), 0.85 + 0.2 * (i % 3), face_in(a) @ rot(0, r.uniform(-0.5, 0.5), 0))
for i in range(6):
    wick(f, g, pol(i * 60 + 12, 2.95, 3.28), 0.4 + 0.3 * (i % 3))
    q = pol(i * 60 + 30, 5.3)                               # табурет: барабан из кости с красной подушкой
    f.lathe([(0.9, -0.05), (0.66, 0.35), (0.62, 1.2), (0.92, 1.6)], 9, lambda i, j: BONES[j % 2], at=q)
    f.lathe([(0.92, 1.6), (0.95, 1.85), (0.3, 1.98)], 9, "Gore", at=q)
    if i % 2:                                               # кубки
        c = pol(i * 60 + 38, 2.9, 3.3)
        f.lathe([(0.26, 0), (0.08, 0.1), (0.08, 0.4), (0.3, 0.55), (0.34, 0.95), (0.26, 0.95), (0.2, 0.7)], 7, "Rust2", at=c); f.lathe([(0.27, 0.84), (0.01, 0.85)], 7, "Gore", at=c, caps=False)
f.rows([[pol(j * 15, q * (1 + 0.05 * (j % 2)), 0.03) for j in range(24)] for q in (4.0, 6.3, 6.7)], lambda i, j: "Skull2B" if i else ("Gore" if j % 2 else "GoreB"), caps=False)
W0 = 9.0                                                    # люстра: кольцо из костей на цепях
for i in range(8):
    a = i * 45
    bone(f, pol(a, 3.2, W0), pol(a + 45, 3.2, W0), 0.17)
    skull(f, pol(a, 3.25, W0 - 0.25), 0.6, face_in(a))
    wick(f, g, pol(a + 22, 3.0, W0 + 0.1), 0.45)
for i in range(4):
    f.tube([pol(i * 90 + 45, 3.1, W0 + 0.3), pol(i * 90 + 45, 1.0, 12.6)], 0.07, 3, "Rust2", caps=False)
f = hall
for i, a in enumerate((30, 150, 270)):                       # у входов урны с духами и горы черепов
    for s in (-1, 1):
        q = pol(a + s * 20.5, 16.4)
        if (i + s) % 2:
            f.lathe([(0.6, -0.05), (0.75, 0.2), (1.18, 1.0), (1.1, 1.7), (0.6, 2.2), (0.55, 2.4), (0.8, 2.6)], 10, lambda i, j: "Gore" if i == 2 else "NiteC" if j % 2 else "Nite", at=q)
            flame(g, q + UP * 2.4, 1.1, 0.34)
        else:
            for k in range(6):
                skull(f, q + pol(k * 72, 0.72 if k < 5 else 0, 0 if k < 5 else 0.85), 1.1, face_in(a + s * 20.5 + k * 72 * (k < 5)), jaw=k >= 5)

# мелочи порта: белый куб вместо ящика, урна вместо бочки, гроб вместо сундука
f = form(FANE, "whitecube1", reach=2.0)
f.box((0, 1.35, 0), (2.7, 2.7, 2.7), "Lime2", None, 0.16)
for s in (-1, 1):
    f.box((0, 1.35, s * 1.33), (1.5, 1.5, 0.12), "Lime2B"); f.box((s * 1.33, 1.35, 0), (0.12, 1.5, 1.5), "Lime2B")
    f.box((0, 1.35, s * 1.39), (0.22, 1.0, 0.06), "Void2"); f.box((s * 1.39, 1.35, 0), (0.06, 1.0, 0.22), "Void2")
f = form(FANE, "urn1", reach=2.0)
f.lathe([(0.7, 0), (0.85, 0.2), (1.25, 1.2), (1.2, 1.9), (0.66, 2.6), (0.6, 2.8), (0.9, 3.1), (0.5, 3.3)], 10, lambda i, j: "Skull2B" if i in (0, 6) else "NiteC" if j % 2 else "Nite")
skull(f, (0, 1.05, -1.0), 0.95)
f = form(FANE, "tomb1", reach=2.0)
f.box((0, 0.8, 0), (3.7, 1.6, 2.4), "NiteC", None, 0.2); f.box((0, 1.62, 0.35), (3.9, 0.3, 2.3), "Lime2B", rot(0.12, 0.16, 0), 0.1)
for x in (-1.3, 0, 1.3):
    f.box((x, 0.85, -1.22), (0.3, 1.1, 0.1), "Skull2B")
for i in range(7):
    f.lathe([(0.3, 0), (0.3, 0.12)], 8, "Coin2", at=(-1.2 + i * 0.4, 1.55 + (i % 2) * 0.1, -0.85 - (i % 3) * 0.12))
skull(f, (0.9, 1.72, -0.3), 0.8, rot(0, 0.4))

# ============================================================= КРЫША: чёрные осколки, белые рёбра с когтями, рваные навесы
f = form(CROWN, "cryptroof1", reach=6.0)


def shards(prof, rows, n):
    """черепица острыми зубьями вниз"""
    q = random.Random(n)
    for i in range(rows):
        t0, t1 = i / rows, min(1, (i + 1.25) / rows)
        for j in range(n):
            a = lambda u: (j + u + (i % 2) * 0.5) / n * 360
            P = lambda u, t, h: pol(a(u), prof(max(0, t))[0] - min(0, t) * 9, prof(max(0, t))[1]) + UP * (h + min(0, t) * 6)
            low_, lift = t0 - q.uniform(0.0, 0.25) / rows, q.uniform(0.12, 0.34)
            f.poly([P(0.5, low_, lift), P(0.0, mix(t0, t1, 0.42), lift * 0.7), P(0.06, t1, 0.03), P(0.94, t1, 0.03), P(1.0, mix(t0, t1, 0.42), lift * 0.7)], ("Nite", "NiteB", "NiteC", "NiteB")[q.randrange(4)])


shards(low, 7, 32)
shards(high, 6, 20)
for prof, n in ((low, 24), (high, 16)):                     # изнанка и подложка под осколками
    f.rows([[pol(j / n * 360, *prof(t)) - UP * 0.1 for j in range(n)] for t in (0, 0.5, 1)], lambda i, j: ("NiteB", "Nite")[j % 2], caps=False)
    f.rows([[pol(j / n * 360, *prof(t)) - UP * 0.04 for j in range(n)] for t in (0, 0.33, 0.66, 1)], "Void2", caps=False, flip=True)
f.rows([[pol(j * 10, EAVE + 0.05 + dx, EY + 0.04 + dy) for j in range(36)] for dx, dy in ((0, -0.26), (0.24, -0.1), (0.24, 0.2), (0, 0.3))], lambda i, j: BONES[j % 2], caps=False, flip=True)
f.rows([[pol(j * 10, 13.45 + dx, 16.54 + dy) for j in range(36)] for dx, dy in ((0, -0.26), (0.24, -0.1), (0.24, 0.2), (0, 0.3))], lambda i, j: BONES[j % 2], caps=False, flip=True)
for i in range(12):                                         # рёбра обнимают крышу и свисают когтями за край
    a = i * 30 + 15
    if any(abs((a - s + 180) % 360 - 180) < 20 for s in (90, 210, 330)):
        tip = [pol(a, 23.4, 9.6), pol(a, 24.3, 10.6), pol(a, 24.6, 12.0)]       # над вывеской загнуты вверх
    else:
        tip = [pol(a, 23.6, 9.0), pol(a, 24.4, 7.6), pol(a, 24.0, 6.0)]
    f.tube(smooth([pol(a, 2.4, 22.6), pol(a, 7.4, 20.0), pol(a, 12.4, 17.6), pol(a, 14.2, 15.0), pol(a, 18.0, 12.2)] + tip, 15), lambda t: 0.62 * (1 - t ** 3) + 0.05, 6, lambda i, j: BONES[i % 2])
for i in range(24):                                         # зубья по верхнему ярусу
    a = i * 15 + 4
    horn(f, [pol(a, 13.5, 16.7), pol(a, 14.2, 17.4), pol(a, 14.4, 18.6)], 0.3, n=5, seg=3)
for s, paint in ((90, "Gore"), (210, "Rag"), (330, "Rag")):  # навесы: рваные полосы разной длины
    n = 18
    q = random.Random(s)
    for i in range(n):
        a0, a1 = s - 33 + 66 * i / n, s - 33 + 66 * (i + 0.94) / n
        h = q.uniform(0.9, 2.1) * (0.7 if 6 <= i <= 11 else 1)
        w = lambda u, v: pol(mix(a0, a1, u), EAVE + 0.12 + 0.35 * v ** 0.7, EY - 0.05 - h * v)
        p = paint if i % 2 else "RagB"
        f.quad(w(0, 0), w(1, 0), w(0.92, 0.6), w(0.06, 0.55), p, True)
        f.tri(w(0.06, 0.55), w(0.92, 0.6), w(q.uniform(0.2, 0.8), 1.0), p, True)
    for i in (1, 4, 14, 17):                                # косточки и черепки на верёвках
        c = pol(s - 33 + 66 * i / n, EAVE + 0.4, EY)
        f.tube([c, c - UP * 1.6], 0.04, 3, "Rust2", caps=False)
        skull(f, c - UP * 2.4, 0.75, face_in(s - 33 + 66 * i / n))
c = pol(210, R0 - 0.6) + 4.9 * vec(cos(rd(300)), 0, sin(rd(300)))      # труба кузни: горло с зубами
f.lathe([(1.25, 9.4), (1.05, 12), (0.95, 17), (1.05, 21), (1.5, 22.6), (1.35, 23.0), (0.9, 22.4)], 9, lambda i, j: ("Nite", "NiteC")[(i + j) % 2], at=(c[0], 0, c[2]))
for j in range(9):
    a = j * 40
    horn(f, [c + pol(a, 1.35, 22.7), c + pol(a, 1.5, 23.5), c + pol(a, 1.0, 24.4)], 0.24, n=4, seg=3)

# ============================================================= ХОЗЯИН: рогатый череп на крыше, костяные руки держат фонари
f, g = form(LORD, "cryptlord1", reach=5.0, dim=0.9), form(LORD, "cryptlord1glow", dim=0.0)


def lord(x, y, z):
    q = lambda cx, cy, cz, a, b, c: (np.sqrt(((x - cx) / a) ** 2 + ((y - cy) / b) ** 2 + ((z - cz) / c) ** 2) - 1) * min(a, b, c)
    d = smin(q(0, 5.6, 0, 4.9, 4.2, 4.6), q(0, 1.6, 2.6, 2.9, 3.6, 3.0), 1.8)          # лоб и длинная морда вниз
    d = smin(d, q(0, -1.4, 3.6, 1.9, 1.9, 2.2), 1.2)
    for s in (-1, 1):
        d = smin(d, q(s * 2.7, 5.9, 3.1, 2.3, 0.8, 1.5), 0.6)                          # злые брови
        d = smin(d, q(s * 3.0, 2.2, 2.0, 1.4, 1.1, 2.2), 0.7)                          # скулы
        ex, ey = x - s * 2.2, y - 4.3
        d = -smin(-d, (np.sqrt((ex / 1.5) ** 2 + ((ey - s * ex * 0.36) / 0.95) ** 2 + ((z - 4.6) / 3.0) ** 2) - 1) * 0.95, 0.3)
        d = -smin(-d, (np.sqrt(((x - s * 0.7) / 0.42) ** 2 + ((y - 0.6) / 0.9) ** 2 + ((z - 5.8) / 1.7) ** 2) - 1) * 0.42, 0.15)
    d = smin(d, q(0, 8.8, 0.8, 0.7, 1.9, 3.2), 0.8)
    return np.maximum(d, -2.6 - y)


L0 = vec(0, 22.6, 0.4)                                      # лицо в +Z, как у кракена
pts, faces = melt(lord, (-6.4, -4, -6), (6.4, 11.4, 7), 0.8, 0)
for q in faces:
    c = sum(pts[i] for i in q) / 4
    hole = any(abs(c[0] - s * 2.2) < 1.35 and abs(c[1] - 4.3 - s * (c[0] - s * 2.2) * 0.36) < 0.9 and 1.2 < c[2] < 4.0 for s in (-1, 1))
    f.quad(*(pts[i] + L0 for i in q), "Socket" if hole else "Skull2")
for s in (-1, 1):
    horn(f, [L0 + vec(s * 3.6, 7.0, -0.6), L0 + vec(s * 6.8, 8.4, -1.4), L0 + vec(s * 9.6, 11.6, -1.0), L0 + vec(s * 9.6, 15.6, 0.8), L0 + vec(s * 7.4, 18.4, 2.2)], 1.45, n=8, seg=14)
    horn(f, [L0 + vec(s * 2.0, 8.9, 0.4), L0 + vec(s * 3.2, 11.0, 0.2), L0 + vec(s * 3.4, 13.4, 1.0)], 0.75, n=6, seg=7)
    horn(f, [L0 + vec(s * 4.2, 3.0, 0.6), L0 + vec(s * 6.2, 2.4, 1.0), L0 + vec(s * 7.2, 0.6, 2.6)], 0.7, n=6, seg=7)
    g.ball(L0 + vec(s * 2.15, 4.25, 2.5), 0.72, "Soul", 1, sq=(1.1, 0.8, 0.7))
for i in range(10):                                         # зубы: два ряда, клыки длиннее
    u = (i - 4.5) / 4.5
    c = L0 + vec(u * 2.3, -1.6, 5.4 - u * u * 2.2)
    h = 2.4 if i in (1, 8) else 1.3
    f.lathe([(0.05, -h), (0.3, -h * 0.4), (0.34, 0.5)], 5, BONES[i % 2], at=c)
for i in range(9):                                          # пламя над темечком между рогами
    a = i * 40
    flame(g, L0 + vec(cos(rd(a)) * 1.5, 8.3 + (i % 3) * 0.3, -1.2 + sin(rd(a)) * 1.5), 2.6 + (i * 7 % 4) * 0.8, 0.6)
q = random.Random(4)
for i in range(16):                                         # рваная накидка сзади и по бокам
    a0, a1 = 180 + i * 180 / 16 - 6, 180 + (i + 1) * 180 / 16 + 3
    h = q.uniform(5.0, 8.0)
    P = lambda a, t: vec(cos(rd(a)) * mix(4.4, 9.4, t), 27.2 - h * t ** 0.8 + (0.4 if t else 0), 0.2 + sin(rd(a)) * mix(4.0, 9.0, t))
    f.quad(P(a0, 0), P(a1, 0), P(a1, 0.7), P(a0, 0.62), ("Rag", "RagB", "GoreB")[i % 3], True)
    f.tri(P(a0, 0.62), P(a1, 0.7), P((a0 + a1) / 2 + q.uniform(-4, 4), 1.0), ("Rag", "RagB", "GoreB")[i % 3], True)
for a in (30, 150, 270):                                    # руки: плечо, локоть, кисть с пятью пальцами на краю крыши
    P = lambda da, r2, y: pol(a + da, r2, y)
    bone(f, P(0, 3.6, 22.8), P(8, 11.6, 20.6), 0.62)
    for s in (-0.42, 0.42):
        bone(f, P(8 + s * 3, 11.8, 20.4 + s * 0.3), P(1 + s * 2.4, 20.4, 12.6 + s * 0.3), 0.36, "Skull2B")
    f.ball(P(1, 20.9, 12.2), 0.85, "Skull2", 1, sq=(1, 0.6, 1))
    for k in range(5):
        d = (k - 2) * 4.4 + 1
        pts2 = [P(1 + (k - 2) * 1.4, 21.2, 12.2), P(d, 22.9, 11.8), P(d, 24.0, 10.7), P(d * 0.92, 23.9, 8.9 + abs(k - 2) * 0.35)]
        for i in range(3):
            bone(f, pts2[i], pts2[i + 1], 0.24 - i * 0.04, BONES[i % 2])
    c = P(-1.0, 24.3, 7.6)                                  # фонарь-клетка с духом
    f.tube([P(-1.0, 24.1, 10.4), c + UP * 1.5], 0.08, 4, "Rust2", caps=False)
    f.lathe([(0.95, 0.9), (0.95, 1.05), (0.2, 1.6)], 6, "Rust2", at=c); f.lathe([(0.2, -1.5), (0.95, -0.95), (0.95, -0.76)], 6, "Rust2", at=c)
    for k in range(6):
        w = pol(k * 60, 0.86)
        f.beam(c + w - UP * 0.8, c + w + UP * 0.95, 0.12, "Skull2B")
    flame(g, c - UP * 0.7, 1.6, 0.5)


# ============================================================= МЕСТА ТОРГОВЦЕВ
def booth(name):
    file = SHOP if "shop" in name else CULT
    f, g = form(file, name, reach=4.0), form(file, name + "glow", dim=0.0)
    r = random.Random(len(name) * 7)
    for i in range(13):                                     # задняя стена: каменные плиты-надгробия разной высоты
        a0, a1 = -34 + 68 * i / 13, -34 + 68 * (i + 1) / 13
        h = 6.6 + 0.8 * sin(i * 2.4)
        p = ("Nite", "NiteB", "NiteC")[r.randrange(3)]
        arc(f, loc, a0 + 0.2, a1 - 0.2, 10.6, 10.95, 0, h, p)
        m = (a0 + a1) / 2
        solid(f, [[loc(a0 + 0.2, q, h), loc(m, q, h + 1.1), loc(a1 - 0.2, q, h)] for q in (10.62, 10.93)], p)
    for s in (-1, 1):                                       # борта: рёбра
        a, b = loc(s * 34.6, 11.0), loc(s * 35.6, 17.9)
        d = unit(b - a); m = np.stack([np.cross(UP, d), UP, d], 1)
        f.box((a + b) / 2 + UP * 1.4, (0.3, 2.8, 6.9), "NiteB", m)
        for i in range(5):
            c = mix(a, b, (i + 0.5) / 5)
            horn(f, [c + UP * 0.1, c + UP * 2.4 + m @ vec(0.25, 0, 0), c + UP * 4.0], 0.24, n=5, seg=3)
    f.box((0, 0.3, 0.1), (4.4, 0.6, 3.8), "NiteC", None, 0.08)
    c, m = loc(0, 23.2, 11.6), rot(-0.1)                    # рама вывески из костей, по углам черепа
    f.box(c + m @ vec(0, 0, 0.32), (9.6, 2.5, 0.3), "RagB", m, 0.08)
    for y in (-1.3, 1.3):
        bone(f, c + m @ vec(-4.8, y, 0), c + m @ vec(4.8, y, 0), 0.26)
    for s in (-1, 1):
        bone(f, c + m @ vec(s * 4.75, -1.2, 0), c + m @ vec(s * 4.75, 1.2, 0), 0.24, "Skull2B")
        skull(f, c + m @ vec(s * 4.75, 1.1, -0.1), 1.05, m)
        horn(f, [c + m @ vec(s * 4.9, 1.9, 0), c + m @ vec(s * 6.0, 2.6, 0), c + m @ vec(s * 6.1, 4.0, 0)], 0.3, n=5, seg=4)
        f.beam(c + m @ vec(s * 3.6, -1.2, 0.3), loc(s * 9, 21.6, 9.8), 0.3, "NiteB")
    # прилавок: чёрная плита на черепах и костях
    for i in range(12):
        a0, a1 = -29 + 58 * i / 12, -29 + 58 * (i + 1) / 12
        arc(f, loc, a0 + 0.1, a1 - 0.1, 16.7, 17.7, 0, TOPY - 0.34, ("NiteB", "Nite")[i % 2])
        a = (a0 + a1) / 2
        w = np.stack([vec(cos(rd(a)), 0, sin(rd(a))), UP, vec(-sin(rd(a)), 0, cos(rd(a)))], 1)
        skull(f, loc(a, 17.95, 0.75), 1.25, w)
        if i % 2:
            bone(f, loc(a0, 18.0, 0.15), loc(a1, 18.0, 0.65), 0.15, "Skull2B"); bone(f, loc(a0, 18.0, 0.65), loc(a1, 18.0, 0.15), 0.15)
    arc(f, loc, -30, 30, 16.3, 18.35, TOPY - 0.34, TOPY, "NiteC", 10)
    arc(f, loc, -30.1, 30.1, 18.3, 18.45, TOPY - 0.31, TOPY - 0.03, "Skull2B", 10)
    for a in (-27, 27):
        wick(f, g, put(a, 16.9), 0.8); wick(f, g, put(a * 0.93, 17.3), 0.5)
    return f, g


# --------------------- кузня: печь это череп, огонь горит в пасти
f, g = booth("cryptsmith1")
F = vec(4.9, 0, 0.8)


def oven(x, y, z):
    q = lambda cx, cy, cz, a, b, c: (np.sqrt(((x - cx) / a) ** 2 + ((y - cy) / b) ** 2 + ((z - cz) / c) ** 2) - 1) * min(a, b, c)
    d = smin(q(0, 4.2, 0, 2.5, 2.7, 2.4), q(0, 1.2, -0.1, 2.1, 2.2, 2.3), 0.9)
    for s in (-1, 1):
        d = smin(d, q(s * 1.05, 4.9, -1.9, 1.05, 0.42, 0.7), 0.35)
        d = -smin(-d, (np.sqrt(((x - s * 0.95) / 0.66) ** 2 + ((y - 4.2 - s * (x - s * 0.95) * 0.3) / 0.46) ** 2 + ((z + 2.3) / 1.3) ** 2) - 1) * 0.46, 0.15)
    d = -smin(-d, (np.sqrt((x / 1.45) ** 2 + ((y - 1.7) / 1.15) ** 2 + ((z + 2.2) / 2.0) ** 2) - 1) * 1.1, 0.2)
    return np.maximum(d, -0.1 - y)


pts, faces = melt(oven, (-3.4, -0.8, -3.4), (3.4, 7.8, 3.2), 0.5, 0)
for q in faces:
    c = sum(pts[i] for i in q) / 4
    f.quad(*(pts[i] + F for i in q), "Socket" if c[2] > -1.9 and c[2] < 0.1 and abs(c[0]) < 1.5 and c[1] < 4.7 and np.hypot(c[0] / 2.5, (c[1] - 2.6) / 3.6) < 0.72 else "Skull2")
f.lathe([(1.3, 6.2), (1.0, 7.2), (1.05, 9.8)], 9, lambda i, j: ("Nite", "NiteC")[j % 2], at=F, caps=False)
for i in range(7):
    u = (i - 3) / 3
    f.lathe([(0.2, 0.4), (0.16, 0), (0.02, -0.85 if i in (1, 5) else -0.5)][::-1], 4, "Skull2B", at=F + vec(u * 1.2, 2.75 - u * u * 0.35, -2.15 + u * u * 0.3))
    if i % 2 == 0:
        f.lathe([(0.2, 0), (0.02, 0.6)], 4, "Skull2B", at=F + vec(u * 1.1, 0.72, -2.2 + u * u * 0.3))
for x, z, h in ((0, -1.4, 1.7), (-0.6, -1.2, 1.2), (0.6, -1.2, 1.35), (-0.95, -1.5, 0.8), (0.95, -1.5, 0.9)):
    flame(g, F + vec(x, 0.75, z), h, 0.34)
for s in (-1, 1):
    g.ball(F + vec(s * 0.92, 4.2, -1.55), 0.24, "Soul", 1)
P0 = vec(-3.7, 0, -0.5)                                     # наковальня на позвонке
spine(f, P0, 2.0, 0.95, 1.0)
f.box(P0 + UP * 2.4, (0.9, 0.8, 0.7), "Rust2"); f.box(P0 + UP * 2.98, (2.4, 0.56, 1.05), "NiteC", None, 0.08)
horn(f, [P0 + vec(1.1, 2.98, 0), P0 + vec(2.0, 3.0, 0), P0 + vec(2.8, 3.3, 0)], 0.4, "NiteC", 6, 4)
solid(f, [[P0 + vec(x, 3.3 + dy, z) for x, z in ((-1.7, -0.12), (0.6, -0.3), (1.6, 0.05), (0.5, 0.26), (-1.7, 0.16))] for dy in (0, 0.14)], "Coin2")     # клинок куётся
g.box(P0 + vec(0.1, 3.46, 0), (1.9, 0.05, 0.12), "Soul", rot(0, -0.05))
for i, a in enumerate((-29, -24, -19, -14)):                 # на стене тесаки и крюки на цепях
    c, m = loc(a, 11.2, 5.4), rot(0, rd(-a))
    f.tube([c + UP * 0.9, c - UP * 0.2], 0.06, 3, "Rust2", caps=False)
    if i % 2:
        solid(f, [[c + m @ vec(x, y, z) for x, y in ((-0.5, -0.5), (0.5, -0.4), (0.62, -2.2), (0.1, -2.7), (-0.42, -2.3))] for z in (-0.05, 0.06)], "Coin2")
        f.box(c + m @ vec(0.35, -1.3, 0.09), (0.5, 0.9, 0.04), "Gore", m); f.box(c + m @ vec(0, -0.1, 0), (0.2, 0.9, 0.2), "Skull2B", m)
    else:
        f.tube(smooth([c + vec(0, -0.2, 0), c + m @ vec(0, -1.6, 0.1), c + m @ vec(0.5, -2.2, 0.1), c + m @ vec(0.8, -1.5, 0.1)], 6), lambda t: 0.13 * (1 - t) + 0.03, 5, "Rust2")
q = put(21, 17.3)                                           # око на подставке из когтей
for k in range(5):
    horn(f, [q + pol(k * 72, 0.3), q + pol(k * 72, 0.85, 0.6), q + pol(k * 72, 0.62, 1.6)], 0.16, n=4, seg=4)
f.ball(q + UP * 1.15, 0.56, "Gore", 1); f.box(q + vec(0, 1.15, 0) + unit(loc(21, 18) - loc(21, 16)) * 0.5, (0.12, 0.7, 0.2), "Void2", rot(0, rd(-21)))
for i in range(3):
    skull(f, put(-22 + i * 5, 17.3), 0.8 + 0.15 * (i % 2), rot(0, rd(22 - i * 5)))
f.lathe([(0.9, 0), (1.2, 0.8), (1.15, 1.8), (0.95, 2.3), (0.8, 2.1)], 10, lambda i, j: ("Nite", "NiteC")[j % 2], at=(-6.6, 0, 1.6)); g.lathe([(0.82, 2.12), (0.02, 2.14)], 10, "Soul", at=(-6.6, 0, 1.6), caps=False)

# --------------------- штурман: чёрная луна вместо глобуса, карта ночи, подзорная труба из кости
f, g = booth("cryptnav1")
G0 = vec(5, 0, 0.4)
spine(f, G0, 2.0, 0.72, 0.7)
f.ball(G0 + UP * 4.0, 1.7, "Void2", 2)
arcs = [G0 + UP * 4.0 + vec(cos(t) * 2.05, sin(t) * 2.05, 0) for t in (mix(-0.4 * pi, 1.45 * pi, i / 18) for i in range(19))]
f.tube(arcs, lambda t: 0.12 + 0.16 * sin(t * pi), 6, "Skull2")
for i in range(12):                                         # светлый серп на луне
    t0, t1 = mix(0.6 * pi, 1.5 * pi, i / 12), mix(0.6 * pi, 1.5 * pi, (i + 1) / 12)
    w = lambda t, k: G0 + UP * 4.0 + unit(vec(cos(t) * k, sin(t) * k, -sqrt(max(0.02, 1 - k * k)))) * 1.74
    k0, k1 = 0.96 - 0.5 * sin(i / 12 * pi), 0.96 - 0.5 * sin((i + 1) / 12 * pi)
    g.quad(w(t0, 0.97), w(t1, 0.97), w(t1, k1), w(t0, k0), "Soul", True)
for x in (-3.8, 3.8):                                       # карта на стене: ночь, месяц, дворец, путь
    bone(f, (x, 1.6, 2.5), (x, 7.4, 2.5), 0.2)
f.box((0, 4.6, 2.62), (7.4, 5.0, 0.12), "RagB")
f.box((0, 2.9, 2.54), (7.2, 1.4, 0.06), "Skull2B")
for x, w, h in ((-1.7, 0.3, 2.0), (-1.2, 0.36, 2.6), (1.2, 0.36, 2.5), (1.7, 0.3, 1.8)):
    f.box((x, 3.4 + h / 2, 2.5), (w, h, 0.06), "Lime2B")
f.poly([vec(cos(t) * 1.05, 3.5 + sin(t) * 0.95, 2.49) for t in (i / 10 * pi for i in range(11))][::-1], "Lime2", True)
moon = [vec(-2.6 + cos(t) * 0.6, 6.2 + sin(t) * 0.6, 2.5) for t in (mix(0.3 * pi, 1.7 * pi, i / 10) for i in range(11))]
inn = [vec(-2.36 + cos(t) * 0.42, 6.2 + sin(t) * 0.5, 2.5) for t in (mix(0.36 * pi, 1.64 * pi, i / 10) for i in range(11))]
for i in range(10):
    g.quad(moon[i], moon[i + 1], inn[i + 1], inn[i], "Soul", True)
for i in range(6):
    f.box((-3 + i * 1.1, 2.7 + 0.25 * sin(i * 1.7), 2.48), (0.5, 0.12, 0.05), "Gore", rot(0, 0, 0.3 * cos(i * 1.7)))
E0 = vec(-4.9, 0, -0.8)                                     # труба на трёх костях
for k in range(3):
    bone(f, E0 + UP * 3.9, E0 + pol(k * 120 + 30, 1.3), 0.13)
d = unit(vec(0, 0.48, -0.88))
f.tube([E0 + UP * 4.1 - d * 2.2, E0 + UP * 4.1 - d * 0.7], 0.36, 8, "Skull2"); f.tube([E0 + UP * 4.1 - d * 0.7, E0 + UP * 4.1 + d * 1.0], 0.48, 8, "NiteC"); f.tube([E0 + UP * 4.1 + d * 1.0, E0 + UP * 4.1 + d * 2.3], [0.55, 0.72], 8, "Skull2B")
g.ball(E0 + UP * 4.1 + d * 2.28, 0.5, "Soul", 1, sq=(1, 1, 0.6))
arc(f, loc, -11, 11, 16.6, 18.0, TOPY, TOPY + 0.05, "Skull2B", 6)       # свиток на прилавке
for i in range(7):
    f.box(put(-8 + i * 2.6, 17.2 + 0.3 * sin(i * 1.4), TOPY + 0.08), (0.4, 0.05, 0.12), "Gore", rot(0, i))
for i, a in enumerate((-21, -20, -21.5)):                    # чёрные книги, сверху череп
    f.box(put(a, 17.3, TOPY + 0.22 + i * 0.42), (1.9 - i * 0.2, 0.36, 1.3), ("GoreB", "NiteC", "Rag")[i], rot(0, 0.2 * i))
skull(f, put(-21, 17.3, TOPY + 1.25), 0.95, rot(0, 0.3))
q = put(17, 17.3)                                           # песочные часы с красным песком
for y in (0, 1.5):
    f.lathe([(0.55, y), (0.55, y + 0.14)], 8, "Skull2", at=q)
f.lathe([(0.42, 0.14), (0.1, 0.8), (0.42, 1.5)], 8, "Gore", at=q)
for k in range(3):
    f.tube([q + pol(k * 120, 0.48, 0.1), q + pol(k * 120, 0.48, 1.55)], 0.06, 4, "Skull2B")

# --------------------- лавка: маски на стене, банки с глазами, гроб с монетами
f, g = booth("cryptshop1")


def mask(at, k, m, i):
    P = lambda x, y, z=0.0: vec(*at) + m @ vec(x, y, z) * k
    out = [(0, 1.0), (0.62, 0.78), (0.8, 0.15), (0.55, -0.62), (0.2, -1.05), (-0.2, -1.05), (-0.55, -0.62), (-0.8, 0.15), (-0.62, 0.78)]
    solid(f, [[P(x, y, 0) for x, y in out], [P(x * 0.8, y * 0.84, -0.28) for x, y in out], [P(x * 0.4, y * 0.44, -0.4) for x, y in out]], BONES[i % 2])
    for s in (-1, 1):
        g.poly([P(s * 0.34 + s * x, 0.16 + y + s * 0, -0.4) for x, y in ((-0.2, -0.08), (0.24, 0.12), (0.2, -0.1), (0.0, -0.18))], "Soul", True)
        if i % 3 == 0:
            horn(f, [P(s * 0.5, 0.75, -0.1), P(s * 0.95, 1.2, -0.1), P(s * 0.9, 1.75, -0.1)], 0.18 * k, n=4, seg=3)
    for j in range(5):
        f.box(P(-0.28 + j * 0.14, -0.58, -0.36), (0.07 * k, 0.26 * k, 0.05 * k), "Socket", m)
    if i % 3 == 1:
        f.box(P(-0.36, 0.1, -0.385), (0.14 * k, 1.1 * k, 0.03 * k), "Gore", m @ rot(0, 0, 0.12))


for i, a in enumerate((-27, -18, -9, 9, 18, 27)):
    mask(loc(a, 11.15, 5.5 + 0.35 * (i % 2)), 0.95, rot(0, rd(-a)), i)
for a0, a1, y in ((-31, -7, 3.4), (7, 31, 3.4)):              # полки с банками: в каждой что-то смотрит
    arc(f, loc, a0, a1, 11.0, 12.0, y, y + 0.18, "NiteC", 4)
    for i in range(5):
        c = loc(mix(a0 + 2.5, a1 - 2.5, i / 4), 11.5, y + 0.18)
        k = 0.8 + 0.25 * (i % 2)
        f.lathe([(0.4 * k, 0), (0.46 * k, 0.1), (0.46 * k, 0.3)], 7, "Rust2", at=c); f.lathe([(0.44 * k, 1.05 * k), (0.4 * k, 1.25 * k)], 7, "Skull2B", at=c)
        if i % 2:
            f.ball(c + UP * 0.68 * k, 0.38 * k, "Skull2", 1); f.ball(c + UP * 0.68 * k + unit(loc(0, 18) - loc(0, 11)) * 0.26 * k, 0.2 * k, "Gore", 0)
        else:
            g.lathe([(0.4 * k, 0.3), (0.4 * k, 1.05 * k)], 7, "Soul", at=c)
C0 = vec(5.2, 0, 0.6)                                       # открытый гроб с монетами
solid(f, [[C0 + vec(x * w, y, z * w) for x, z in ((-1.7, -0.7), (-0.8, -1.2), (1.7, -0.8), (1.7, 0.8), (-0.8, 1.2), (-1.7, 0.7))] for y, w in ((0, 0.9), (1.7, 1.0))], "GoreB")
solid(f, [[C0 + vec(x, 2.3, z + 1.5) + rot(1.1) @ vec(0, y, 0) + vec(0, z * 0.7, 0) for x, z in ((-1.7, -0.7), (-0.8, -1.2), (1.7, -0.8), (1.7, 0.8), (-0.8, 1.2), (-1.7, 0.7))] for y in (0, 0.2)], "Gore")
r = random.Random(6)
for i in range(26):
    f.lathe([(0.32, 0), (0.32, 0.1)], 7, "Coin2" if i % 4 else "Skull2B", at=C0 + vec(r.uniform(-1.3, 1.4), 1.65 + r.uniform(0, 0.45), r.uniform(-0.7, 0.6)))
skull(f, C0 + vec(0.3, 2.0, -0.2), 0.9, rot(0, -0.3))
B0 = vec(-5.4, 0, 0.6)                                      # котёл с зелёным огнём
f.lathe([(0.9, 0.3), (1.6, 1.0), (1.75, 2.2), (1.45, 3.2), (1.6, 3.5), (1.35, 3.5), (1.2, 3.0)], 12, lambda i, j: ("Nite", "NiteB")[j % 2], at=B0)
g.lathe([(1.25, 3.1), (0.02, 3.2)], 12, "Soul", at=B0, caps=False)
for k in range(3):
    bone(f, B0 + pol(k * 120, 1.2, 0.9), B0 + pol(k * 120, 1.9, 0.0), 0.2)
for k in range(5):
    g.ball(B0 + vec(cos(k * 2.3) * 0.7, 3.35 + 0.25 * (k % 3), sin(k * 2.3) * 0.7), 0.2 + 0.07 * (k % 2), "Soul", 0)
S0 = put(-20, 17.2)                                         # весы: череп против монет
f.tube([S0, S0 + UP * 2.4], 0.1, 5, "Skull2"); f.lathe([(0.6, 0), (0.2, 0.25)], 7, "Skull2B", at=S0); bone(f, S0 + vec(-1.1, 2.1, 0), S0 + vec(1.1, 2.5, 0), 0.1)
for s, y in ((-1, 0.8), (1, 1.2)):
    c = S0 + vec(s * 1.1, y, 0)
    f.lathe([(0.1, 0), (0.55, 0.2)], 8, "Rust2", at=c)
    for k in range(3):
        f.tube([c + pol(k * 120, 0.5, 0.2), S0 + vec(s * 1.1, 2.3 + s * 0.2, 0)], 0.03, 3, "Rust2", caps=False)
skull(f, S0 + vec(-1.1, 0.95, 0), 0.62)
for i in range(4):                                          # зелья в черепах
    c = put(12 + i * 4.4, 17.3 - 0.3 * (i % 2))
    skull(f, c, 0.95, rot(0, rd(-14 - i * 4))); f.lathe([(0.16, 0.95), (0.13, 1.35)], 6, "Rust2", at=c); g.ball(c + UP * 1.5, 0.2, "Soul", 0)
for i, x in enumerate((-6.6, -2.8, 2.8, 6.6)):               # под крышей качаются маски на цепях
    p = vec(x, 7.4 - (i % 2) * 0.5, -3.4)
    f.tube([p + UP * 0.8, vec(x * 0.94, 13.0, -3.2)], 0.05, 3, "Rust2", caps=False)
    mask(p, 0.8, rot(0, 0.2 * (i - 1.5)), i)

# ============================================================= ХРАМ на месте корабля: та же палуба, борта и каюта, вместо мачт столбы
f, g = form(FANE, "fane1", reach=6.0), form(FANE, "fane1glow", dim=0.0)
for y0, y1, x0, x1, z, p in ((-4, 0.2, -27, 32, 10.4, "Lime2B"), (0.2, 2.0, -25, 30.5, 9.0, "Lime2"), (2.0, 4.02, -23.6, 29, 7.0, "Lime2B")):    # ступени
    f.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, z * 2), p, None, 0.15)
for i in range(11):                                         # колонны снаружи, высота как у башен дворца
    x = -24 + i * 5.3
    for s in (-1, 1):
        if s > 0 and 3 <= i <= 6:
            continue                                        # тут трап
        h = (13, 17, 24, 15, 20, 30, 16, 22, 14, 26, 18)[(i * 3 + (s > 0) * 5) % 11]
        f.lathe([(1.35, 1.9), (1.35, 2.7), (0.98, 3.0), (0.94, h - 0.7), (0.78, h - 0.2), (0.3, h)], 9, lambda i, j: "Lime2" if j % 2 else "Lime2B", at=(x, 0, s * 8.0))
        g.lathe([(0.96, h - 2), (1.03, h - 1.92), (0.96, h - 1.84)], 9, "Soul", at=(x, 0, s * 8.0), caps=False)
for s in (-1, 1):                                           # по бокам носа два куба
    f.box((25.5, 6.2, s * 7.0), (7, 8.4, 6.4), "Lime2", None, 0.2); f.box((25.5, 10.6, s * 7.0), (7.8, 0.7, 7.2), "Lime2B", None, 0.12)
    f.box((25.5, 7.6, s * 10.25), (2.4, 0.4, 0.12), "Void2"); f.box((25.5, 6.8, s * 10.25), (1.2, 0.4, 0.12), "Void2")
for s in (-1, 1):                                           # ограда с клыками
    for x0, x1 in (((-21, -1.6), (4.6, 17)) if s > 0 else ((-21, 17),)):
        f.box(((x0 + x1) / 2, 5.0, s * 6.4), (x1 - x0, 2.0, 0.7), "Lime2")
        n = int((x1 - x0) / 2.4)
        for i in range(n):
            horn(f, [vec(x0 + (i + 0.5) * (x1 - x0) / n, 5.9, s * 6.4), vec(x0 + (i + 0.5) * (x1 - x0) / n, 7.0, s * 6.6), vec(x0 + (i + 0.5) * (x1 - x0) / n, 7.8, s * 6.3)], 0.32, n=5, seg=3)
    f.beam(vec(17, 5, s * 6.4), vec(27.6, 5, s * 0.4), 0.7, "Lime2", h=2.0)
f.box((-17.2, 6.5, 0), (10.6, 5.2, 13.4), "Lime2", None, 0.25); f.box((-17.2, 9.3, 0), (11.6, 0.7, 14.2), "Lime2B", None, 0.15)   # белый куб с чёрным входом
f.box((-11.85, 5.9, 0), (0.12, 3.8, 3.2), "Void2")
for s in (-1, 1):
    f.box((-11.8, 6.4, s * 4), (0.12, 0.5, 1.8), "Void2"); g.box((-11.75, 6.4, s * 4), (0.08, 0.16, 1.4), "Soul")
skull(f, (-11.7, 7.6, 0), 2.6, rot(0, -pi / 2))
for x, h in ((9, 27.5), (-6, 34.5)):                         # столбы, как на горизонте
    f.lathe([(1.7, 3.9), (1.7, 5.0), (1.25, 5.4), (1.2, h - 1.0), (1.0, h - 0.3), (0.5, h)], 14, lambda i, j: "Lime2" if j % 2 else "Lime2B", at=(x, 0, 0))
    for y in (h * 0.45, h * 0.7, h - 2.2):
        g.lathe([(1.24, y), (1.32, y + 0.1), (1.24, y + 0.2)], 14, "Soul", at=(x, 0, 0), caps=False)

# ============================================================= БАШНЯ на месте маяка
f, g = form(FANE, "spire1", reach=6.0), form(FANE, "spire1glow", dim=0.0)
f.lathe([(6.6, 3.8), (6.6, 5.4), (5.9, 6.0), (5.2, 18), (4.7, 32), (4.6, 45), (5.3, 46.5), (5.3, 48), (4.2, 51), (2.2, 53), (0.4, 53.8)], 24, lambda i, j: "Lime2B" if i in (0, 6, 7) or j % 6 == 0 else "Lime2")
f.box((0, 6.9, -6.0), (3.2, 5.6, 0.7), "Void2"); skull(f, (0, 9.6, -5.9), 3.0)
for s in (-1, 1):
    f.box((s * 2.1, 6.9, -6.1), (0.9, 5.8, 1.0), "Lime2B", None, 0.1)
for i in range(3):                                          # щели окон по кругу
    for j in range(6):
        a, y = j * 60 + 30 + i * 30, 16 + i * 10
        q = mix(5.35, 4.62, i / 2) + 0.06
        g.box(pol(a, q, y), (0.42, 3.2, 0.3), "Soul", face_in(a))
        f.box(pol(a, q - 0.02, y + 1.9), (1.0, 0.4, 0.5), "Lime2B", face_in(a))
for j in range(8):                                          # корона из клыков
    a = j * 45
    horn(f, [pol(a, 5.0, 47.4), pol(a, 6.6, 49.4), pol(a, 6.2, 52.6)], 0.62, n=6, seg=5)
N = 20                                                      # месяц на макушке
for i in range(N):
    q = []
    for k in (i, i + 1):
        t = mix(0.62, TAU - 0.62, k / N) - 0.45 * pi
        w = 0.42 * max(0.0, sin(k / N * pi)) ** 0.9
        q.append((vec(cos(t), sin(t), 0) * 4.2 + UP * 57.6, vec(cos(t), sin(t), 0) * 4.2 * (1 - w) + UP * 57.6))
    for z in (-0.3, 0.3):
        g.quad(q[0][0] + vec(0, 0, z), q[1][0] + vec(0, 0, z), q[1][1] + vec(0, 0, z), q[0][1] + vec(0, 0, z), "Soul", True)
    g.quad(q[0][0] - vec(0, 0, 0.3), q[1][0] - vec(0, 0, 0.3), q[1][0] + vec(0, 0, 0.3), q[0][0] + vec(0, 0, 0.3), "Soul", True)

# ============================================================= НАРЯД ТОРГОВЦЕВ (shared/Dread): размеры как у игрока, перёд в -Z
MAW = "MapDreadMesh"
f, g = form(MAW, "dreadmask1", reach=1.0, dim=0.8), form(MAW, "dreadmask1glow", dim=0.0)       # половина маски: начало в глазнице
NU, NV = 14, 18
def plate(x, y):                                            # плита облегает голову: к краям уходит назад
    return vec(x, y, 0.62 * max(0, -x - 0.05) ** 1.7 + 0.22 * max(0, y - 0.25) ** 1.6 + 0.12 * max(0, -y - 0.3) ** 1.5 - 0.1 * math.exp(-((y - 0.2) / 0.1) ** 2) * (1 if -0.42 < x < 0.36 else 0.3))
def edge(y):                                                # внутренний край отколот зубцами, внешний плавный
    return 0.34 + 0.07 * sin(y * 17) + 0.05 * sin(y * 31 + 1) - 0.2 * max(0, -y - 0.25), -0.62 + 0.28 * max(0, abs(y - 0.1) - 0.3) ** 1.3 + 0.25 * max(0, -y - 0.35)
G = [[None] * (NV + 1) for _ in range(NU + 1)]
for j in range(NV + 1):
    y = mix(-0.92, 0.95, j / NV)
    a, b = edge(y)
    for i in range(NU + 1):
        G[i][j] = plate(mix(b, a, i / NU), y)
for i in range(NU):
    for j in range(NV):
        q = [G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]]
        c = sum(q) / 4
        if (c[0] / 0.25) ** 2 + ((c[1] - c[0] * 0.35) / 0.135) ** 2 < 1:
            continue                                        # глазница: сквозь неё смотрит сам торговец
        crack = abs(c[0] + 0.12 + 0.3 * (c[1] - 0.2)) < 0.035 and c[1] > 0.25
        f.quad(*q, "Socket" if crack else "Skull2" if c[1] > -0.35 else "Skull2B", True)
ring = [vec(cos(t) * 0.27, sin(t) * 0.155 + cos(t) * 0.095, -0.03 + 0.62 * max(0, -cos(t) * 0.27 - 0.05) ** 1.7) for t in (i / 18 * TAU for i in range(19))]
f.tube(ring, 0.045, 5, "Skull2", caps=False)
g.tube([p + vec(0, 0, 0.03) for p in ring], 0.032, 4, "Soul", caps=False)
for i in range(5):                                          # клыки
    x = -0.36 + i * 0.13
    p = plate(x, -0.86)
    f.lathe([(0.01, -0.34 + 0.12 * (i % 2)), (0.055, -0.1), (0.06, 0.06)], 5, "Skull2", at=p + vec(0, 0, 0.02))
for k in range(3):                                          # тёмные полосы под глазом
    p = [plate(-0.3 + k * 0.17, y) - vec(0, 0, 0.015) for y in (-0.26, -0.42 - 0.05 * k, -0.62)]
    f.tube(p, [0.03, 0.035, 0.01], 4, "Gore", caps=False)

f = form(MAW, "dreadhorns1", reach=1.0, dim=0.8)            # рога на обруче из костей
for s in (-1, 1):
    way = [vec(s * 0.42, -0.1, 0.05), vec(s * 0.72, 0.28, 0.1), vec(s * 1.2, 0.62, 0.1), vec(s * 1.42, 1.15, 0.0), vec(s * 1.2, 1.75, -0.2)]
    f.tube(smooth(way, 14), lambda t: 0.23 * max(0, 1 - t) ** 0.7 * (1 + 0.09 * sin(t * 60)) + 0.015, 8, lambda i, j: BONES[i % 2])
    horn(f, [vec(s * 0.3, 0.02, -0.12), vec(s * 0.36, 0.34, -0.2), vec(s * 0.3, 0.68, -0.16)], 0.1, n=5, seg=5)
for i in range(7):
    a = mix(200, 340, i / 6)
    f.ball((cos(rd(a)) * 0.62, -0.06, sin(rd(a)) * 0.42), 0.13, BONES[i % 2], 0)

f, g = form(MAW, "dreadbody1", reach=1.5, dim=0.8), form(MAW, "dreadbody1glow", dim=0.0)       # рёбра поверх одежды, наплечники, рваный воротник
for i in range(4):
    for s in (-1, 1):
        y, w = 0.5 - i * 0.27, 1.04 - i * 0.08
        f.tube(smooth([vec(s * 0.07, y - 0.12, -0.8), vec(s * w * 0.5, y - 0.02, -0.82), vec(s * w * 0.95, y + 0.08, -0.62), vec(s * w * 1.06, y + 0.2, -0.2)], 8), lambda t: 0.09 - 0.045 * t, 6, BONES[i % 2])
f.tube([vec(0, 0.62, -0.78), vec(0, 0.1, -0.86), vec(0, -0.55, -0.8)], [0.13, 0.1, 0.05], 6, "Skull2")
heart = lambda k, z: [vec(cos(t) * 0.24 * k, 0.72 + sin(t) * 0.24 * k, z) for t in (i / 10 * TAU for i in range(10))]
f.rows([heart(1.25, -0.8), heart(1.25, -0.9), heart(0.85, -0.9), heart(0.85, -0.8)], "Skull2", caps=False, flip=False)
f.poly(heart(0.9, -0.81)[::-1], "Void2", True)
g.ball((0, 0.72, -0.84), 0.13, "Soul", 1)
for s in (-1, 1):
    skull(f, (s * 1.2, 0.78, 0.0), 0.62, rot(0, -s * 0.5, -s * 0.1))
    for k in range(3):
        horn(f, [vec(s * (1.0 + k * 0.22), 1.08 - k * 0.1, 0.18), vec(s * (1.12 + k * 0.3), 1.4 - k * 0.12, 0.2), vec(s * (1.08 + k * 0.42), 1.72 - k * 0.2, 0.1)], 0.13, n=5, seg=4)
q = random.Random(8)
for i in range(15):                                         # воротник и лохмотья за спиной
    a = mix(-15, 195, i / 14)
    d = vec(cos(rd(a)), 0, sin(rd(a)))
    top, l = d * vec(0.78, 0, 0.6) + UP * 0.98, q.uniform(0.7, 1.7)
    side = unit(vec(-d[2], 0, d[0])) * 0.17
    m = d * vec(1.0, 0, 0.82) + UP * (0.98 - l * 0.6)
    p = ("Rag", "RagB", "GoreB")[i % 3]
    f.quad(top - side, top + side, m + side * 0.9, m - side * 0.9, p, True); f.tri(m - side * 0.9, m + side * 0.9, d * vec(1.08, 0, 0.92) + UP * (0.98 - l), p, True)

q = random.Random(15)                                       # длинный рваный плащ за спиной, хребет с шипами
for i in range(13):
    a = mix(8, 172, i / 12)
    d = vec(cos(rd(a)), 0, sin(rd(a)))
    side = unit(vec(-d[2], 0, d[0])) * 0.24
    L = q.uniform(2.4, 3.3)
    P = lambda t, w: d * vec(0.86 + 0.5 * t, 0, 0.72 + 0.62 * t) + UP * (0.9 - L * t) + side * w
    p = ("RagB", "Rag", "GoreB", "RagB")[i % 4]
    f.quad(P(0, -1), P(0, 1), P(0.45, 1.05), P(0.45, -1.05), p, True); f.quad(P(0.45, -1.05), P(0.45, 1.05), P(0.78, 0.8), P(0.74, -0.9), p, True)
    f.tri(P(0.74, -0.9), P(0.78, 0.8), P(1.0, q.uniform(-0.6, 0.6)), p, True)
for i in range(5):
    y = 0.95 - i * 0.42
    horn(f, [vec(0, y, 0.72), vec(0, y + 0.12, 1.12), vec(0, y + 0.42 - i * 0.03, 1.4)], 0.13, n=5, seg=4)
for s in (-1, 1):                                           # две лишние руки: костяные, торчат из-за спины и тянутся вперёд
    J = [vec(s * 0.5, 0.5, 0.78), vec(s * 1.55, 1.95, 1.0), vec(s * 2.15, 2.05, -0.35), vec(s * 2.05, 1.72, -0.85)]
    f.tube([J[0], mix(J[0], J[1], 0.2), mix(J[0], J[1], 0.8), J[1]], [0.15, 0.1, 0.1, 0.16], 6, "Skull2B")
    f.ball(J[1], 0.19, "Skull2", 1)
    for k in (-0.07, 0.07):
        f.tube([J[1] + UP * k, mix(J[1], J[2], 0.5) + UP * k * 1.6, J[2] + UP * k], [0.08, 0.065, 0.08], 5, "Skull2")
    f.ball(mix(J[2], J[3], 0.3), 0.2, "Skull2B", 1, sq=(1, 0.6, 1))
    for k in range(4):
        e = (k - 1.5) * 0.17
        a0 = J[2] + vec(e * 0.8, -0.02, -0.12)
        a1 = J[3] + vec(e * 1.7, 0.16 - abs(e) * 0.3, 0.02)
        a2 = a1 + vec(e * 0.5, -0.12, -0.3)
        a3 = a2 + vec(e * 0.2 - s * 0.05, -0.36, -0.06)
        f.tube([a0, a1], [0.06, 0.05], 4, "Skull2"); f.tube([a1, a2], [0.055, 0.045], 4, "Skull2B"); f.tube([a2, a3], [0.05, 0.004], 4, "Void2")
for s in (-1, 1):                                           # цепи крест-накрест
    for i in range(9):
        t = i / 8
        c = vec(mix(-0.85, 0.85, t) * s, mix(0.75, -0.75, t), -0.74 - 0.13 * sin(t * pi))
        f.box(c, (0.2, 0.09, 0.05) if i % 2 else (0.16, 0.05, 0.1), "Rust2", rot(0, 0, -s * 0.72))

# горящий глаз: чёрная глазница, огонь языками вверх, чёрные слёзы. Начало в зрачке
f, g = form(MAW, "dreadeye1", reach=1.0, dim=0.4), form(MAW, "dreadeye1glow", dim=0.0)
f.ball((0, 0, 0.05), 0.2, "Void2", 1, sq=(1.15, 0.85, 0.5))
for k, l in ((-0.07, 0.75), (0.02, 1.0), (0.1, 0.6)):
    f.tube([vec(k, -0.12, -0.04), vec(k * 1.2, -0.12 - l * 0.4, -0.03), vec(k * 1.3, -0.12 - l * 0.8, 0.02)], [0.035, 0.028, 0.006], 4, "Void2", caps=False)
g.ball((0, 0, -0.07), 0.085, "Soul", 1, sq=(1.2, 0.9, 0.7))
for x, h, lean in ((0, 0.62, 0.05), (-0.09, 0.4, -0.12), (0.1, 0.46, 0.16)):
    g.tube([vec(x, 0.0, -0.05), vec(x * 1.4, h * 0.45, -0.07), vec(x + lean, h, 0.02)], [0.07, 0.055, 0.004], 5, "Soul")

# ============================================================= ПОРТАЛ К МИРОВОМУ БОССУ в мире 2: разорванная пасть. Середина прохода на высоте 15.6
f, g = form("MapMawMesh", "mawgate1", reach=5.0), form("MapMawMesh", "mawgate1glow", dim=0.0)
for i, (r2, y) in enumerate(((15, 0.8), (13, 1.6), (11, 2.4))):       # те же три ступени
    f.lathe([(r2, y - 1.2), (r2, y - 0.12), (r2 - 0.15, y)], 26, lambda a, b, i=i: ("Lime2", "Nite", "Lime2B")[i] if b % 5 else "Lime2B")
MID = 15.6
P = lambda t, r2, z=0.0: vec(cos(t) * r2, MID + sin(t) * r2, z)
n = 30
q = random.Random(21)
wob = [q.uniform(-0.5, 0.9) for _ in range(n)]              # рваный чёрный край: толстое кольцо неровной кожи
rows = []
for i in range(n + 1):
    t, k = i / n * TAU, wob[i % n]
    rows.append([P(t, 10.4 + k * 0.4, -1.5), P(t, 12.6 + k, -2.1), P(t, 15.0 + k * 1.6, -0.6), P(t, 14.6 + k * 1.4, 1.6), P(t, 11.6 + k, 2.0), P(t, 10.3 + k * 0.3, 0.9)])
f.rows(rows, lambda i, j: ("NiteB", "Void2", "Nite", "RagB")[(i + j) % 4], caps=False, flip=True)
for i in range(30):                                         # зубы в два ряда смотрят внутрь, сверху и снизу клыки длиннее
    t = i / 30 * TAU
    long_ = 2.2 + 2.6 * abs(sin(t)) ** 3 + (0.9 if i % 2 else 0)
    z = -1.5 if i % 2 else 0.3
    f.tube(smooth([P(t, 11.6, z), P(t + 0.02, 10.6, z - 0.4), P(t + 0.05, 11.2 - long_, z - 0.9)], 3), lambda u: 0.72 * (1 - u) + 0.02, 5, BONES[i % 2])
for i in range(14):                                         # наружу торчат рёбра-шипы
    t = 0.12 * pi + i / 13 * 0.76 * pi
    horn(f, [P(t, 14.6, 0), P(t + 0.05 * (6.5 - i) / 6.5, 17.4, 0.4), P(t + 0.1 * (6.5 - i) / 6.5, 19.6 + 1.6 * (i % 2), -0.6)], 0.85, n=6, seg=5)
skull(f, (0, MID + 13.2, -1.6), 6.4)                        # череп вместо замкового камня, с рогами
for s in (-1, 1):
    horn(f, [vec(s * 2.4, MID + 18, -1.2), vec(s * 6.4, MID + 20.2, -1.4), vec(s * 8.8, MID + 23.6, -1.0), vec(s * 7.8, MID + 27, 0)], 1.3, n=8, seg=12)
    g.ball((s * 1.28, MID + 16.7, -4.6), 0.55, "Soul", 1)
    c = vec(s * 14.6, 0, -1)                                # огромные костяные руки раздвигают разрыв
    bone(f, c + vec(s * 3.6, 1.0, 2.4), c + vec(s * 2.6, 8.6, 1.6), 0.95, "Skull2B")
    f.ball(c + vec(s * 2.3, 9.6, 1.0), 1.5, "Skull2", 1, sq=(1, 0.9, 1))
    for k in range(4):
        y = 8.2 + k * 1.5
        a0, a1, a2, a3 = c + vec(s * 1.8, y + 0.4, 0.2), c + vec(s * 0.4, y + 1.0, -1.6), c + vec(-s * 1.5, y + 0.9, -1.9), c + vec(-s * 3.0, y + 0.3, -1.2)
        for u, v, w in ((a0, a1, 0.42), (a1, a2, 0.36), (a2, a3, 0.3)):
            bone(f, u, v, w, BONES[k % 2])
    f.lathe([(1.5, 2.2), (1.5, 3.0), (0.9, 3.4), (0.8, 6.2), (1.7, 7.2), (1.2, 7.2)], 9, lambda i, j: "Nite" if i > 2 else "Lime2B", at=(s * 8.6, 0, -8.0))   # чаши с огнём
    flame(g, (s * 8.6, 6.8, -8.0), 3.4, 1.0); flame(g, (s * 8.6 + 0.5, 6.8, -8.3), 2.2, 0.6); flame(g, (s * 8.6 - 0.5, 6.8, -7.7), 2.4, 0.6)
for k in range(5):                                          # в глубине закручены серпы света
    pts = [P(k / 5 * TAU + u * 1.9, 1.4 + u * 8.4, 0.5) for u in (i / 12 for i in range(13))]
    g.tube(pts, lambda u: 0.34 * sin(min(1, u * 1.05 + 0.02) * pi) + 0.02, 4, "Soul", caps=False)
for i in range(18):                                         # по полу бегут трещины
    a = i * 20 + q.uniform(-6, 6)
    p0 = pol(a, 11.3, 2.43)
    p1 = pol(a + q.uniform(-7, 7), 8.0, 2.43)
    s_ = unit(np.cross(p1 - p0, UP)) * 0.08
    g.quad(p0 - s_, p0 + s_, p1 + s_, p1 - s_, "Soul", True)

# ============================================================= МАСКА TOLM: именная реликвия на лице. Размер головы 1.2, начало в середине лица, перёд в -Z
PAINTS.update({"Dusk": ("FF5A86", "8E1238"), "DuskB": ("FFB35C", "B0481C")})
f, g = form("TolmMaskMesh", "tolmmask1", reach=1.0, dim=0.75), form("TolmMaskMesh", "tolmmask1glow", dim=0.0)
NU, NV = 26, 26
def skin(x, y):                                             # лицо маски: выпуклое, к вискам уходит назад
    r3 = (x / 0.74) ** 2
    return vec(x, y, -0.2 + 0.5 * r3 + 0.1 * max(0, y - 0.3) ** 2 + 0.16 * max(0, -y - 0.45) ** 1.4 - 0.13 * math.exp(-((y - 0.2) / 0.08) ** 2) * (1 - 0.4 * r3) - 0.1 * math.exp(-(x / 0.09) ** 2) * (1 if -0.3 < y < 0.2 else 0.25))
wide = lambda y: 0.72 * (1 - 0.42 * max(0, -y - 0.15) ** 1.3 - 0.3 * max(0, y - 0.35) ** 1.5)
G = [[skin(mix(-1, 1, i / NU) * wide(mix(-0.88, 0.82, j / NV)), mix(-0.88, 0.82, j / NV)) for j in range(NV + 1)] for i in range(NU + 1)]
for i in range(NU):
    for j in range(NV):
        f.quad(G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1], "Skull2", True)


def decal(pts, paint, lift=0.012, n=5):
    """гладкая фигура на поверхности маски: режем веером на кольца, чтобы легла по изгибу"""
    c = sum(vec(x, y, 0) for x, y in pts) / len(pts)
    ringk = lambda k: [skin(mix(c[0], x, k), mix(c[1], y, k)) - vec(0, 0, lift) for x, y in pts]
    rr = [ringk(k / n) for k in range(1, n + 1)]
    mid = skin(c[0], c[1]) - vec(0, 0, lift)
    for a in range(len(pts)):
        b = (a + 1) % len(pts)
        f.tri(mid, rr[0][a], rr[0][b], paint, True)
        for u, v in zip(rr, rr[1:]):
            f.quad(u[a], v[a], v[b], u[b], paint, True)


for y0, y1, w in ((0.74, 0.62, 0.1), (0.55, 0.42, 0.13), (0.36, 0.24, 0.15), (-0.12, -0.24, 0.13), (-0.31, -0.42, 0.1)):       # закатные полосы через один глаз
    decal([(-0.31 - w, y0 - 0.03), (-0.31 + w, y0 + 0.03), (-0.31 + w * 0.9, y1 + 0.03), (-0.31 - w * 0.9, y1 - 0.03)], "Dusk" if w > 0.1 else "DuskB", 0.012, 3)
for s in (-1, 1):                                           # злые глазницы: острые к вискам
    e = [(0.13, -0.02), (0.2, -0.09), (0.33, -0.08), (0.45, 0.02), (0.55, 0.19), (0.42, 0.16), (0.27, 0.09), (0.16, 0.04)]
    decal([(s * x, y + 0.02) for x, y in e][::s], "Socket", 0.022, 4)
decal([(mix(-0.5, 0.5, i / 10), -0.49 + 0.35 * mix(-0.5, 0.5, i / 10) ** 2) for i in range(11)] + [(mix(0.5, -0.5, i / 10), -0.565 + 0.3 * mix(0.5, -0.5, i / 10) ** 2) for i in range(11)], "Socket", 0.016, 2)
f.tube([skin(x, y) - vec(0, 0, 0.012) for x, y in ((0.36, 0.76), (0.3, 0.62), (0.4, 0.5), (0.33, 0.36))], [0.012, 0.022, 0.018, 0.005], 4, "Socket", caps=False)
for s in (-1, 1):
    g.ball(skin(s * 0.31, 0.06) + vec(0, 0, -0.02), 0.06, "Pale", 1, sq=(1.5, 0.9, 0.7))
    g.tube([skin(s * 0.36, 0.1) - vec(0, 0, 0.03), skin(s * 0.52, 0.26) - vec(0, 0, 0.06), vec(s * 0.8, 0.5, -0.02)], [0.05, 0.035, 0.004], 4, "Pale")      # огонь уходит из глаз к вискам
for i in range(9):                                          # зубы
    x = (i - 4) * 0.115
    p = skin(x, -0.52 + 0.35 * x * x)
    for d in (1, -1):
        f.lathe([(0.004, -0.13 * d), (0.045, -0.03 * d), (0.05, 0.03 * d)][::d], 4, "Skull2", at=p + vec(0, 0.055 * d, -0.02))
horn(f, [vec(-0.5, 0.62, 0.0), vec(-0.78, 0.92, 0.02), vec(-0.82, 1.32, -0.08), vec(-0.6, 1.66, -0.2)], 0.17, n=8, seg=10)      # длинный рог слева, справа обломан
f.tube([vec(0.5, 0.62, 0.0), vec(0.68, 0.8, 0.02), vec(0.74, 0.96, 0.0)], [0.16, 0.13, 0.1], 7, "Skull2B")
for i in range(5):                                          # чёрная бахрома по краю
    a = mix(-0.7, 0.7, i / 4)
    f.tube([skin(a * 0.6, -0.84), skin(a * 0.6, -0.84) + vec(a * 0.06, -0.2 - 0.12 * (i % 2), 0.05)], [0.06, 0.004], 4, "Dusk" if i % 2 else "Socket")
