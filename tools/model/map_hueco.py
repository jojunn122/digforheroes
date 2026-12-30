"""Модели мира 2 (Hueco Mundo) для map_forms.py: голые деревья, дюны, дворец, месяц, белые ворота, маска, рёбра и развалины.
Вид по картинке владельца: белая пустыня ночью, у дюн тёмный склон, дворец с куполом и столбами светлеет к земле, как в тумане."""
from map_forms import *
import map_ship                     # краски Pale

PAINTS.update({
    "Husk2": ("D3E4F2", "4B6C8A"), "Husk2B": ("B4CCE0", "3A5872"),            # кора: бледная, в складках синяя
    "DuneL": ("E2EEF8", "A9BFD4"), "DuneM": ("CFDFEE", "95AEC6"), "DuneD": ("34516E", "1B3048"), "DuneE": ("486A8A", "253D57"),
    "Keep": ("2C5A72", "9CCFE0"), "KeepB": ("244E66", "8CC2D5"), "KeepD": ("1F465D", "6FA9BF"),     # свет тут внизу: tone 0 у земли
    "Lime2": ("F1F6FB", "7F97B0"), "Lime2B": ("DAE5F0", "6A829C"), "Void2": ("1A2A3C", "0A131E"),
    "Skull2": ("FBF8EE", "94A0AE"), "Skull2B": ("E6E3DA", "7C8A9B"), "Socket": ("1B2433", "080C14"), "Mark2": ("7E9AB4", "33485E"),
})
FILE, FAR = "MapHuecoMesh", "MapPalaceMesh"     # то, что рядом, и то, что на горизонте


# ------------------------------------------------------------- голое дерево: ствол изгибается, ветки делятся и тянутся вверх
def bare(name, seed, tall, lean, deep, sides):
    f, r = form(FILE, name, reach=2.0, dim=0.7), random.Random(seed)

    def limb(p, d, l, w, left):
        n = 4 if left == deep else 3 if left > 1 else 2
        pts, q = [p], p
        side = unit(np.cross(d, vec(r.uniform(-1, 1), 0.2, r.uniform(-1, 1))))
        curl = r.uniform(-0.34, 0.34)
        for i in range(n):
            d = unit(d + side * curl * (1 if i % 2 else -0.7) + UP * 0.10)
            q = q + d * l / n
            pts.append(q)
        end = w * (0.62 if left else 0.25)
        f.tube(pts, lambda t: mix(w, end, t), max(3, sides - (deep - left)), "Husk2" if left % 2 else "Husk2B", caps=left == 0)
        if not left:
            return
        turn = r.uniform(0, TAU)
        kids = 3 if left >= deep - 1 else 2
        s = unit(np.cross(d, vec(0.31, 0.1, 1)))
        u = np.cross(d, s)
        for i in range(kids):
            a = turn + i * TAU / kids + r.uniform(-0.3, 0.3)
            wide = (r.uniform(0.75, 1.15) if i else r.uniform(0.3, 0.55)) * (1.15 if left == deep else 1)
            limb(q, unit(d + (s * cos(a) + u * sin(a)) * wide + UP * 0.12), l * (r.uniform(0.8, 1.0) if left == deep else r.uniform(0.62, 0.8)), end * (0.92 if i == 0 else 0.76), left - 1)
        if left >= 2:                                       # тонкий сучок сбоку
            a = r.uniform(0, TAU)
            limb(pts[-2], unit(d * 0.5 + (s * cos(a) + u * sin(a))), l * 0.42, w * 0.3, 0)

    limb(vec(0, -0.6, 0), unit(vec(lean, 1, lean * 0.4)), tall, 0.78, deep)
    for i in range(5):                                      # корни держатся за песок
        a = i / 5 * TAU + 0.4
        c = vec(cos(a), 0, sin(a))
        f.tube([c * 0.35 + UP * 1.0, c * 1.1 + UP * 0.32, c * 2.1 - UP * 0.35], [0.36, 0.26, 0.08], 4, "Husk2B", caps=False)


bare("bare1", 4, 4.9, 0.16, 4, 7)
bare("bare2", 21, 4.4, -0.24, 4, 7)
bare("bare3", 13, 5.4, 0.2, 3, 6)
bare("barelow", 9, 5.0, 0.14, 2, 5)                         # телефон и горизонт

f, r = form(FILE, "twig1", reach=1.0, dim=0.6), random.Random(5)        # сухой кустик
for i in range(9):
    a, l = i * 2.4, r.uniform(1.3, 2.5)
    d = vec(cos(a) * 0.7, 1, sin(a) * 0.7)
    m = d * l * 0.5
    f.tube([vec(0, -0.2, 0), m, m + vec(cos(a + 0.6), 1.1, sin(a + 0.6)) * l * 0.36], [0.1, 0.07, 0.02], 3, "Husk2B" if i % 2 else "Husk2", caps=False)
    f.tube([m, m + vec(cos(a - 0.9), 0.8, sin(a - 0.9)) * l * 0.3], [0.06, 0.015], 3, "Husk2", caps=False)


# ------------------------------------------------------------- дюна: к ветру пологий светлый склон, за острым гребнем крутой тёмный
def dune(name, crest, tall, wide, steep, nu=34, seed=1):
    f = form(FAR, name, reach=4.0, dim=0.0)
    n = noise(seed)
    front = [0, 0.2, 0.42, 0.62, 0.8, 0.92, 1]
    back = [0.18, 0.45, 0.75, 1]
    rows, tone = [], []
    for i in range(nu + 1):
        u = i / nu
        x, z = crest(u)
        h = tall(u)
        row, tn = [], []
        for t in front:
            y = h * (t * t * (3 - 2 * t) * 0.55 + t * 0.45)
            w = float(n(np.array(u * 9 + 40.0), np.array(t * 4 + 40.0), np.array(3.3)))
            row.append(vec(x, y - 1.5 * (1 - t), z - wide(u) * (1 - t)) + UP * w * 0.05 * h)
            tn.append(0.55 + 0.45 * t + 0.12 * w)
        for t in back:
            row.append(vec(x, h * (1 - t ** 0.85) - 1.5 * t, z + steep(u) * t))
            tn.append(0.25 + 0.75 * t)
        rows.append(row); tone.append(tn)
    m = len(front)
    f.rows(rows, lambda i, j: "DuneL" if j < m - 1 else "DuneD" if j < m + 2 else "DuneE", close=False, caps=False, flip=False)
    for a, b in zip(rows, tone):
        for p, q in zip(a, b):
            f.p(p, q)
    c = np.array([[f.v[i] for i in q[:3]] for q in f.f])
    if np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])[:, 1].sum() < 0:      # склоны должны смотреть вверх
        f.f = [(a, c2, b, q) for a, b, c2, q in f.f]


bump = lambda u, k=0.8: max(0.0, sin(u * pi)) ** k
dune("dune1", lambda u: (mix(-60, 60, u), 26 * (2 * u - 1) ** 2 + 4 * sin(u * 9)), lambda u: 17 * bump(u, 1.1), lambda u: 12 + 40 * bump(u), lambda u: 5 + 13 * bump(u), seed=3)
dune("dune2", lambda u: (mix(-100, 100, u), 17 * sin(u * TAU * 1.15 + 0.5)), lambda u: (15 + 5 * sin(u * 8)) * bump(u, 0.7), lambda u: 14 + 38 * bump(u), lambda u: 6 + 15 * bump(u), 46, seed=8)


# ------------------------------------------------------------- дворец на горизонте. Внизу тонет в светлом тумане
f = form(FAR, "palace1", dim=0.0)


def tower(x, z, r2, h, paint="Keep"):
    f.lathe([(r2 * 1.12, 0), (r2 * 1.12, h * 0.05), (r2, h * 0.06), (r2 * 0.985, h * 0.35), (r2 * 0.97, h * 0.7), (r2 * 0.97, h - r2 * 0.42), (r2 * 0.86, h - r2 * 0.14), (r2 * 0.5, h)], 20, paint, at=(x, 0, z))


def slab(x, z, w, h, d, paint="KeepB"):
    c = [(1, 1), (-1, 1), (-1, -1), (1, -1)]               # ряды по высоте, чтобы туман у земли лёг плавно
    f.rows([[vec(x + a * w / 2, h * k / 4, z + b * d / 2) for a, b in c] for k in range(5)], paint, flip=True)


f.lathe([(128, 0), (128, 14), (124, 18), (121, 18.5), (118, 34), (108, 54), (92, 70), (72, 83), (48, 92), (24, 97), (10, 98.5)], 44, lambda i, j: "KeepD" if i > 3 and j % 4 == 0 else "Keep", at=(0, 0, 30))
for q in range(3):                                          # венец купола
    f.lathe([(3.4, 94), (3.4, 110 + (q == 1) * 5), (2.2, 112 + (q == 1) * 5)], 8, "KeepB", at=((q - 1) * 9.5, 0, 30))
f.lathe([(20, 94), (20, 100), (17, 102)], 20, "KeepB", at=(0, 0, 30))
for x, z, r2, h in ((-104, 10, 17, 178), (-152, 34, 11.5, 140), (-166, 60, 14, 92), (104, 6, 16.5, 176), (150, 30, 12, 130), (172, 66, 13, 84), (-58, 176, 11, 158), (66, 180, 11, 146)):
    tower(x, z, r2, h)
for x, z, w, h, d in ((-134, 40, 44, 88, 34), (132, 40, 40, 78, 34), (-112, -16, 60, 26, 26), (112, -18, 58, 24, 26), (0, -74, 44, 40, 24), (-190, 40, 50, 30, 40), (196, 44, 44, 26, 40)):
    slab(x, z, w, h, d)
for s in (-1, 1):                                           # длинная стена с зубцами
    for i in range(6):
        slab(s * (40 + i * 30), -80 + i * 7, 27, 17 + (i % 2) * 7, 12, "Keep" if i % 2 else "KeepB")
f.box((0, 14, -86.4), (17, 28, 1.2), "KeepD")
for i, p in enumerate(f.v):
    f.tone[i] = clamp((p[1] - 4) / 105) ** 0.75
body = f
f = form(FAR, "palace1rim", dim=0.0)                       # светлый край по силуэту: та же форма чуть больше, вывернутая наружу
V0 = np.array(body.v); T0 = np.array([q[:3] for q in body.f])
nrm = np.zeros_like(V0)
fn = np.cross(V0[T0[:, 1]] - V0[T0[:, 0]], V0[T0[:, 2]] - V0[T0[:, 0]])
for a in range(3):
    np.add.at(nrm, T0[:, a], fn)
nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
big = V0 + nrm * 0.9
for a, b, c in T0:
    f.tri(big[a], big[c], big[b], "Pale")

f = form(FAR, "moon1", dim=0.0)                            # тонкий месяц радиусом 1, рога вправо
N = 40
rim, inn = [], []
for i in range(N + 1):
    a = mix(0.62, TAU - 0.62, i / N)
    p = vec(cos(a), sin(a), 0)
    k = 0.40 * sin(i / N * pi) ** 0.9                       # толщина серпа
    rim.append(p); inn.append(p * (1 - k) + vec(0.05 * sin(i / N * pi), 0, 0))
for i in range(N):
    for z, turn in ((0.03, False), (-0.03, True)):
        q = [rim[i], rim[i + 1], inn[i + 1], inn[i]]
        q = [p + vec(0, 0, z) for p in q]
        f.quad(*(q[::-1] if turn else q), "Pale")

# ------------------------------------------------------------- белые ворота-куб
f = form(FILE, "whitegate1", reach=4.0)
f.box((-4.2, 3.6, 0), (3.0, 8.4, 8.6), "Lime2", cut=0.18); f.box((4.2, 3.6, 0), (3.0, 8.4, 8.6), "Lime2", cut=0.18)
f.box((0, 9.2, 0), (12.4, 3.2, 9.2), "Lime2B", cut=0.22); f.box((0, 11.1, 0), (10.6, 0.7, 7.6), "Lime2", cut=0.12)
f.box((0, 3.6, 2.6), (5.6, 8.2, 0.6), "Void2")
for s in (-1, 1):
    f.box((s * 2.55, 3.4, -4.42), (0.34, 7.8, 0.34), "Lime2B"); f.box((s * 4.2, 6.6, -4.42), (1.9, 0.3, 0.3), "Void2")
    f.box((s * 4.2, 5.9, -4.42), (0.9, 0.3, 0.3), "Void2")
f.box((0, -0.05, -5.6), (8.6, 0.8, 3.4), "Lime2B", cut=0.12)
f.ball((0, 9.2, -4.6), 0.85, "Void2", 1, sq=(1, 1, 0.35))

# ------------------------------------------------------------- развалины: колонны с желобками и упавшие барабаны
f, r = form(FILE, "ruin1", reach=3.0), random.Random(12)
flute = lambda a, i: 1 - 0.07 * (0.5 + 0.5 * cos(a * 9))


def column(x, z, h, k, broken=True):
    f.box((x, 0.2, z), (3.9 * k, 1.3, 3.9 * k), "Lime2B", cut=0.15)
    prof = [(1.62 * k, 0.8), (1.62 * k, 1.3), (1.28 * k, 1.5)] + [(1.28 * k * (1 - 0.02 * j), 1.5 + (h - 1.5) * j / 4) for j in range(1, 5)]
    f.lathe(prof, 18, lambda i, j: "Lime2" if j % 2 else "Lime2B", at=(x, 0, z), wob=flute)
    if broken:                                              # скол: клинья разной высоты
        for j in range(5):
            a = j / 5 * TAU + x
            f.ball((x + cos(a) * 0.62 * k, h, z + sin(a) * 0.62 * k), 0.62 * k, "Lime2", 0, 0.3, j + 3, (1, r.uniform(0.6, 1.7), 1))
    else:
        f.box((x, h + 0.35, z), (3.5 * k, 0.8, 3.5 * k), "Lime2", cut=0.15)


column(-4.4, 1.6, 12.5, 1.0, False); column(3.8, 2.4, 7.2, 1.0); column(0.4, 4.6, 3.6, 0.95)
f.box((-1.6, 13.4, 1.9), (9.6, 1.6, 2.8), "Lime2B", rot(0, 0.05, -0.05), 0.16)
for x, y, z, a, t, l in ((1.4, 0.95, -2.6, 0.5, 0.05, 3.6), (-3.4, 0.8, -3.8, 2.0, -0.06, 2.4)):
    d = vec(cos(a), t, sin(a))
    f.tube([vec(x, y, z) - d * l / 2, vec(x, y, z) + d * l / 2], 1.22, 14, lambda i, j: "Lime2" if j % 2 else "Lime2B")
for i in range(6):
    f.ball((r.uniform(-6, 6), 0.1, r.uniform(-5, 0)), r.uniform(0.35, 0.8), "Lime2B", 0, 0.3, i + 30)

# ------------------------------------------------------------- рёбра древнего зверя из песка
f = form(FILE, "ribs1", reach=3.0, dim=0.8)
for i in range(6):
    z, k = -7 + i * 2.9, (0.62, 0.86, 1.0, 0.96, 0.8, 0.56)[i]
    for s in (-1, 1):
        if (i, s) == (4, 1):                                # одно сломано
            f.tube([vec(s * 4.3 * k, -0.8, z), vec(s * 4.7 * k, 1.6, z), vec(s * 4.5 * k, 3.1, z + 0.2)], [0.5, 0.44, 0.2], 6, "Skull2B")
            continue
        pts = [vec(s * (4.3 + 0.7 * sin(t * pi)) * k * cos(t * 1.38) ** 0.55, -0.8 + 9.2 * k * sin(t * pi / 2), z - 1.6 * t * t) for t in (j / 8 for j in range(9))]
        f.tube(pts, lambda t: 0.5 - 0.26 * t, 6, "Skull2" if i % 2 else "Skull2B")
f.tube([vec(0, 8.4 * k, z) for z, k in ((-9.4, 0.42), (-7.8, 0.72), (-4, 0.95), (-0.5, 1.03), (3, 0.95), (6, 0.72), (8.4, 0.3))], [0.3, 0.55, 0.7, 0.74, 0.66, 0.5, 0.2], 7, "Skull2B")
for i in range(7):
    z = -7 + i * 2.2
    f.box((0, 8.4 * (1.03 - 0.006 * (z + 0.5) ** 2) + 0.75, z), (0.42, 1.2, 0.9), "Skull2", rot(0.3))

# ------------------------------------------------------------- огромная маска, наполовину в песке. Рисунок свой: гребень, клыки, трещина
f = form(FILE, "bonemask1", reach=3.0)


def face(x, y, z):
    q = lambda cx, cy, cz, a, b, c: (np.sqrt(((x - cx) / a) ** 2 + ((y - cy) / b) ** 2 + ((z - cz) / c) ** 2) - 1) * min(a, b, c)
    d = smin(q(0, 6.2, 0.4, 5.6, 5.6, 4.0), q(0, 2.0, -1.0, 3.9, 3.6, 3.3), 1.6)
    for s in (-1, 1):
        d = smin(d, q(s * 3.0, 7.7, -2.0, 2.2, 0.85, 1.7), 0.7)             # надбровья
        d = smin(d, q(s * 3.7, 3.9, -1.2, 1.7, 1.2, 1.8), 0.7)              # скулы
    d = smin(d, q(0, 10.6, -0.9, 0.75, 2.6, 2.6), 0.8)                       # гребень
    for s in (-1, 1):
        ex, ey = x - s * 2.35, y - 5.9
        eye = (np.sqrt((ex / 1.55) ** 2 + ((ey + s * ex * -0.32) / 1.0) ** 2 + ((z + 3.6) / 2.6) ** 2) - 1) * 1.0
        d = -smin(-d, eye, 0.35)
        d = -smin(-d, (np.sqrt(((x - s * 0.6) / 0.36) ** 2 + ((y - 3.9) / 0.75) ** 2 + ((z + 4.2) / 1.6) ** 2) - 1) * 0.36, 0.15)
    d = np.maximum(d, z - 1.9)                                              # сзади ровный скол
    return np.maximum(d, -1.2 - y)


pts, faces = melt(face, (-7, -2, -6), (7, 14, 3), 0.62, 0)
SO = [np.array(p) for p in ((-2.35, 5.9, -2.0), (2.35, 5.9, -2.0))]
for q in faces:
    c = sum(pts[i] for i in q) / 4
    hole = any(abs(c[0] - o[0]) < 1.4 and abs(c[1] - o[1]) < 0.95 and c[2] > -3.05 and c[2] < 0 for o in SO)
    mark = c[2] < 0.6 and not hole and abs(c[0] + 2.7 + (c[1] - 6) * 0.12) < 0.42 and (c[1] > 7.0 or c[1] < 4.6)
    f.quad(*(pts[i] for i in q), "Socket" if hole else "Mark2" if mark else "Skull2")
for i in range(8):                                          # зубы и два клыка
    u = (i - 3.5) / 3.5
    fang = i in (1, 6)
    h = 2.3 if fang else 1.25
    c = vec(u * 2.7, 1.75, -4.05 + u * u * 1.1)
    f.lathe([(0.1, -h), (0.36, -h * 0.5), (0.42, 0.25)], 5, "Skull2" if i % 2 else "Skull2B", at=c)
