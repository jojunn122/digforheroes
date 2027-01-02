"""Вход в данж под землёй (client/Gates): храм-святилище 6x6x6 вокруг портала, для map_forms.py. Середина блока в нуле, дверь смотрит в +Z.
Камень и отделка отдельными моделями и почти серые: цвет по редкости даёт игра (part.Color умножается на краску).
Вбок от середины ничего не вылезает дальше 4 стадов: соседний блок узкий."""
from map_crypt import *

PAINTS.update({
    "Sh": ("F4F0F6", "4A4454"), "ShB": ("DAD4E0", "3A3444"), "ShC": ("FFFFFF", "6A6274"), "ShD": ("8E8698", "1E1A26"),
    "Tr": ("FFFFFF", "5A4E48"), "TrB": ("E6DED6", "463C38"), "ShBone": ("FFF6E4", "6E5A4C"), "ShBoneB": ("E4D4BC", "54443A"), "ShHole": ("1A1018", "08040A"),
    "ShGem": ("FFFFFF", "B8B8D0"),
})
SHRINE = "MapShrineMesh"
STONE = ("Sh", "ShB", "ShC")
W, SPRING, R0 = 1.38, 0.25, 2.05                 # полуширина проёма, где начинается арка, её радиус


def gothic(o, n=7, low=-2.42):
    """стрельчатый контур на расстоянии o от края проёма: слева снизу через острый верх направо вниз"""
    c, r = R0 - W, R0 + o
    top = math.acos(c / r)
    left = [(-W - o, low), (-W - o, mix(low, SPRING, 0.5))] + [(c - r * cos(a), SPRING + r * sin(a)) for a in (top * i / n for i in range(n + 1))]
    return left + [(-x, y) for x, y in left[-2::-1]]


def safe(fn):
    """ряд может смотреть внутрь: пробуем обе стороны"""
    def go(f, rows, paint, **o):
        keep = (list(f.v), dict(f.ids), list(f.f))
        try:
            fn(f, rows, paint, **o)
        except ValueError:
            f.v, f.ids, f.f = keep
            fn(f, rows, paint, flip=True, **o)
    return go


solid = safe(Form.rows)


def sweep(f, prof, paint, n=7, low=-2.42):
    lines = [gothic(o, n, low) for o, _ in prof]
    solid(f, [[vec(lines[k][i][0], lines[k][i][1], prof[k][1]) for k in range(len(prof))] for i in range(len(lines[0]))], paint)


def prism(f, at, prof, n, paint, turn=pi / 8):
    f.lathe(prof, n, paint, at=at, turn=turn)


# ============================================================= КАРКАС: угловые столпы, пояса кладки, карниз
f = form(SHRINE, "shrineframe", reach=2.2)
for x in (-1, 1):
    for z in (-1, 1):
        at = (x * 2.46, 0, z * 2.46)
        prism(f, at, [(0.92, -3.0), (0.92, -2.62), (0.8, -2.5), (0.72, -2.3), (0.56, -2.14)], 8, "ShB")
        rng = random.Random(x * 3 + z)
        for i in range(5):                       # барабаны столпа, каждый чуть повёрнут, между ними шов
            y = -2.14 + i * 0.84
            prism(f, at, [(0.5, y), (0.6, y + 0.07), (0.6, y + 0.77), (0.5, y + 0.84)], 8, STONE[rng.randrange(3)], pi / 8 + rng.uniform(-0.06, 0.06))
        prism(f, at, [(0.5, 2.06), (0.66, 2.24), (0.82, 2.38), (0.9, 2.52), (0.9, 3.0)], 8, "ShC")
        for a in range(3):                       # тонкие колонки у столпа
            q = math.atan2(z, x) + (a - 1) * 0.62
            f.tube([vec(at[0] + cos(q) * 0.66, -2.3, at[2] + sin(q) * 0.66), vec(at[0] + cos(q) * 0.66, 2.3, at[2] + sin(q) * 0.66)], 0.13, 5, "ShD")
for k in range(4):                               # карниз и цоколь с зубчиками
    m = rot(y=k * pi / 2)
    for y, h, d, p in ((2.74, 0.52, 0.72, "Sh"), (2.4, 0.18, 0.5, "ShD"), (-2.78, 0.44, 0.66, "ShB")):
        f.box(m @ vec(0, y, 2.58 - (0.72 - d) / 2), (3.9, h, d), p, m, 0.1)
    for i in range(7):
        f.box(m @ vec(-1.5 + i * 0.5, 2.36, 2.82), (0.24, 0.24, 0.22), "ShC", m, 0.05)

# ============================================================= ДВЕРЬ: камень арки, ступени
f = form(SHRINE, "shrinedoor", reach=2.0)
sweep(f, [(0.0, 2.42), (0.0, 2.72), (0.2, 2.86), (0.2, 2.42)], lambda i, j: "ShD")
sweep(f, [(0.16, 2.42), (0.16, 3.02), (0.26, 3.12), (0.5, 3.12), (0.6, 3.0), (0.6, 2.42)], lambda i, j: STONE[i % 3])
for s in (-1, 1):                                # плечи стены над аркой
    c = gothic(0.58)
    half = [p for p in c if p[0] * s >= -1e-6 and p[1] >= SPRING - 0.01]
    half = sorted(half, key=lambda p: abs(p[0]))
    edge = [(s * 1.98, y) for y in np.linspace(2.5, SPRING, len(half))]
    for i in range(len(half) - 1):
        q = [vec(*half[i], 2.66), vec(*half[i + 1], 2.66), vec(*edge[i + 1], 2.66), vec(*edge[i], 2.66)]
        f.poly(q if s < 0 else q[::-1], "ShB", True)
for i, (y, d, w) in enumerate(((-2.56, 0.72, 3.0), (-2.74, 1.06, 3.5), (-2.91, 1.4, 4.0))):
    f.box((0, y, 2.5 + d / 2), (w, 0.2, d), STONE[i], None, 0.06)

# ============================================================= ОТДЕЛКА ДВЕРИ: золотая жила по арке, шипы, фонари на кованых крюках
f = form(SHRINE, "shrinetrim", reach=1.4)
sweep(f, [(0.28, 3.1), (0.3, 3.2), (0.44, 3.2), (0.46, 3.1)], "Tr")
c = gothic(0.58, 4)
for i, p in enumerate(c[2:-2]):                  # листья-крабы по внешнему краю
    if abs(p[0]) > 0.5:
        out = unit(vec(p[0] * 1.2, p[1] - SPRING + 0.3, 0))
        a = vec(p[0], p[1], 2.95)
        f.tube([a, a + out * 0.14, a + out * 0.4 + vec(0, 0.1, 0.12)], [0.13, 0.15, 0.01], 4, "Tr")
for s in (-1, 1):
    f.tube(smooth([vec(s * 2.3, 1.55, 3.0), vec(s * 2.3, 1.75, 3.45), vec(s * 2.3, 1.45, 3.62), vec(s * 2.3, 1.2, 3.56)], 8), 0.06, 5, "TrB")
    prism(f, (s * 2.3, 0.98, 3.56), [(0.05, 0.3), (0.1, 0.24), (0.32, 0.1), (0.3, 0.02), (0.05, 0.02)][::-1], 6, "Tr", 0)
    prism(f, (s * 2.3, 0.3, 3.56), [(0.03, -0.2), (0.12, -0.08), (0.28, 0.04), (0.28, 0.12), (0.05, 0.12)], 6, "Tr", 0)
    for k in range(4):                           # прутья
        q = k / 4 * TAU + pi / 4
        f.beam(vec(s * 2.3 + cos(q) * 0.25, 0.4, 3.56 + sin(q) * 0.25), vec(s * 2.3 + cos(q) * 0.25, 1.02, 3.56 + sin(q) * 0.25), 0.045, "TrB")
f.box((0, -2.43, 3.0), (2.7, 0.09, 0.16), "Tr", None, 0.02)
f = form(SHRINE, "shrineband", reach=1.4)
for x in (-1, 1):                                # пояски на столпах
    for z in (-1, 1):
        for y in (-2.1, 2.1):
            prism(f, (x * 2.46, y, z * 2.46), [(0.6, -0.08), (0.7, -0.05), (0.7, 0.05), (0.6, 0.08)], 8, "Tr")

# ============================================================= ЧЕРЕП над аркой (мир 1) и маска пустого (остальные), рога редких
f = form(SHRINE, "shrineskull", reach=1.2)
big = Form("big")
skull(big, (0, 0, 0), 1.6, rot(y=pi), True)
f.join(big, None, (0, 1.98, 3.3), 0.68)
f2 = form(SHRINE, "shrinemask", reach=1.2)
m = rot(y=pi)


def face2(x, y):                                 # выпуклая маска: лоб широкий, подбородок острый
    w = 0.66 * (1 - 0.62 * clamp((0.35 - y) / 1.1) ** 1.4)
    return vec(x * w, 2.35 + y, 3.62 - 0.42 * x * x - 0.18 * (y - 0.1) ** 2)


f2.sheet(lambda u, v: face2(u * 2 - 1, mix(-0.85, 0.68 - 0.2 * (u * 2 - 1) ** 2, v)), 8, 8, lambda u, v: "ShBone" if (v < 0.62 or abs(u - 0.5) > 0.06) else "ShBoneB", both=True)
for s in (-1, 1):
    eye = [(0.2, 0.02), (0.72, 0.28), (0.66, 0.06), (0.36, -0.1)]
    q = [face2(s * a, b) + vec(0, 0, 0.03) for a, b in eye]
    f2.poly(q, "ShHole", True)
    for k in range(3):                           # полосы
        q = [face2(s * a, b) + vec(0, 0, 0.025) for a, b in ((0.3 + k * 0.2, -0.2), (0.38 + k * 0.2, -0.2), (0.34 + k * 0.2, -0.6 + k * 0.1))]
        f2.poly(q, "ShHole", True)
for i in range(6):                               # зубы
    x = -0.5 + i * 0.2
    f2.poly([face2(x - 0.07, -0.42) + vec(0, 0, 0.03), face2(x + 0.07, -0.42) + vec(0, 0, 0.03), face2(x, -0.68) + vec(0, 0, 0.03)], "ShHole", True)
f = form(SHRINE, "shrinehorns", reach=1.4)
for s in (-1, 1):
    horn(f, [vec(s * 0.36, 2.72, 3.1), vec(s * 0.95, 3.0, 3.25), vec(s * 1.5, 3.1, 3.3), vec(s * 1.86, 3.5, 3.2), vec(s * 1.84, 4.1, 3.05)], 0.27, "Skull2", 7, 12)

# ============================================================= КРЫША: колодец портала, шпили по углам, дуги над ним
f = form(SHRINE, "shrinewell", reach=1.8)
f.rows([[vec(cos(a) * r, y, sin(a) * r) for a in (i / 20 * TAU for i in range(20))] for r, y in ((1.5, 2.6), (1.5, 2.98), (1.62, 3.12), (2.0, 3.12), (2.1, 3.0), (2.1, 2.6))], lambda i, j: STONE[(j // 2) % 3], caps=False, flip=False)
for k in range(4):                               # кровля между кольцом и карнизом
    m = rot(y=k * pi / 2)
    q = [m @ vec(-2.5, 2.92, 2.5), m @ vec(2.5, 2.92, 2.5)]
    for i in range(6):
        a0, a1 = [pi / 4 + pi / 2 * t / 6 for t in (i, i + 1)]
        b0, b1 = [mix(q[1], q[0], t / 6) for t in (i, i + 1)]
        p0, p1 = [m @ vec(cos(a) * 2.06, 2.92, sin(a) * 2.06) for a in (a0, a1)]
        f.quad(p0, p1, b1, b0, "ShB", True)
f = form(SHRINE, "shrinespire", reach=1.4)          # шпиль стоит на своём нуле: его ставят по углам
prism(f, (0, 0, 0), [(0.62, 0), (0.62, 0.22), (0.46, 0.34)], 8, "ShC")
prism(f, (0, 0, 0), [(0.36, 0.34), (0.36, 1.1), (0.5, 1.22), (0.5, 1.34), (0.34, 1.46), (0.04, 2.5)], 8, lambda i, j: "ShB" if i < 2 else STONE[j % 3])
for k in range(4):
    a = k * pi / 2 + pi / 4
    f.tube([vec(cos(a) * 0.44, 1.3, sin(a) * 0.44), vec(cos(a) * 0.62, 1.55, sin(a) * 0.62), vec(cos(a) * 0.5, 1.95, sin(a) * 0.5)], [0.12, 0.12, 0.01], 4, "ShC")
f = form(SHRINE, "shrinefinial", reach=1.0)         # золотая верхушка шпиля
prism(f, (0, 0, 0), [(0.1, 2.3), (0.2, 2.4), (0.1, 2.5)], 6, "Tr", 0)
for k in range(4):
    a = k * pi / 2
    f.tube([vec(0, 2.5, 0), vec(cos(a) * 0.3, 2.72, sin(a) * 0.3), vec(cos(a) * 0.2, 3.02, sin(a) * 0.2)], [0.07, 0.08, 0.01], 4, "Tr")
prism(f, (0, 0, 0), [(0.64, 0.2), (0.7, 0.27), (0.64, 0.34)], 8, "TrB")
f = form(SHRINE, "shrinearcs", reach=1.6)           # четыре кованых дуги сходятся над колодцем
for k in range(4):
    a = k * pi / 2 + pi / 4
    d = vec(cos(a), 0, sin(a))
    f.tube(smooth([d * 3.0 + UP * 4.1, d * 2.3 + UP * 5.3, d * 1.2 + UP * 6.2, d * 0.35 + UP * 6.45], 10), lambda t: 0.16 - 0.07 * t, 6, lambda i, j: "Tr" if i % 3 else "TrB")
f.lathe([(0.3, 6.3), (0.5, 6.42), (0.3, 6.54)], 10, "Tr")

# ============================================================= ПОРТАЛ: рукава спирали. Лежат в XY, середина в нуле, радиус 1
f = form(SHRINE, "shrineswirl", reach=1.0, dim=0.0)
for k in range(5):
    n, A, B = 16, [], []
    for i in range(n + 1):
        t = i / n
        r, a = 0.1 + 0.9 * t, k / 5 * TAU + 3.1 * t ** 0.8
        w = 0.17 * sin(pi * t ** 0.75) + 0.004
        A.append(vec(cos(a - w / (r + 0.25)) * r, sin(a - w / (r + 0.25)) * r, 0.02 * (1 - t)))
        B.append(vec(cos(a + w / (r + 0.25)) * r, sin(a + w / (r + 0.25)) * r, 0.02 * (1 - t)))
    for i in range(n):
        f.quad(A[i], A[i + 1], B[i + 1], B[i], "ShGem", True)
f = form(SHRINE, "shrinefill", reach=1.0, dim=0.0)  # тьма в проёме по форме арки
p = [vec(x, y, 2.45) for x, y in gothic(0.06)]
for i in range(len(p) - 1):
    f.tri(vec(0, -0.2, 2.45), p[i + 1], p[i], "ShGem")
f.tri(vec(0, -0.2, 2.45), p[0], p[-1], "ShGem")
f = form(SHRINE, "shrinecluster", reach=1.0)        # друза у порога
for x, z, h, w, lean in ((0, 0, 1.5, 0.24, 0.0), (0.3, 0.12, 0.95, 0.17, -0.35), (-0.28, 0.1, 1.05, 0.18, 0.32), (0.06, 0.3, 0.6, 0.14, 0.1)):
    m = rot(z=lean, x=z * 0.8)
    rows = [[vec(x, 0, z) + m @ vec(cos(a) * r, y, sin(a) * r) for a in (i / 6 * TAU for i in range(6))] for r, y in ((w * 0.75, -0.1), (w, h * 0.3), (w * 0.86, h * 0.78), (0.01, h))]
    solid(f, rows, lambda i, j: "ShGem")
