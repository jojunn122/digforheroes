"""Шатёр мастера чернил для map_forms.py: круглый навес с потёками краски, стойка с банками, полки, кресло и чёрный кулак-вывеска.
Начало там, где стоит NPC, -Z к гостю. Опоры, свет и вывеску с надписью ставит сервер (InkDen.luau)."""
from map_forms import *
from map_tavern import solid, bottle, candle, rd

PAINTS.update({
    "Tent": ("6B3FB8", "24104E"), "TentB": ("3A2A66", "150C2C"), "TentC": ("8A5AD8", "30186A"), "Lac": ("34313F", "0B0A10"), "LacB": ("4A4658", "15131C"),
    "InkA": ("2BE0FF", "1390C8"), "InkB": ("FF4FA8", "B01E70"), "InkY": ("FFD23F", "D88A14"), "InkG": ("5CFF7A", "1E9E48"), "InkR": ("FF4B3E", "A8161E"),
    "InkO": ("FF9A3E", "C2520F"), "InkV": ("B36BFF", "6A24C8"), "InkW": ("FFFFFF", "B8C6DA"), "Rim": ("FFFFFF", "FFFFFF"),
})
COLORS = ("InkA", "InkB", "InkY", "InkG", "InkR", "InkO", "InkV", "InkW")
WD = ("Wood", "WoodB", "WoodC", "WoodB")
around = lambda a, r, y=0.0: vec(sin(rd(a)) * r, y, -cos(rd(a)) * r)    # 0 к гостю (-Z), углы по кругу

H = 2.6     # насколько навес поднят: иначе с камеры за спиной игрока край закрывает мастеру голову
f = form("MapInkMesh", "inkden1", reach=3.6)
g = random.Random(11)
# ---- помост: доски по кругу и каменный бордюр
f.lathe([(6.7, -0.3), (6.9, 0.12), (6.6, 0.34), (6.2, 0.36)], 18, lambda i, j: "Stone" if j % 2 else "StoneB")
for i in range(11):
    x = -5.7 + i * 1.14
    z = math.sqrt(max(0.1, 6.1 ** 2 - x * x))
    f.box((x, 0.36, 0), (1.06, 0.3, 2 * z), WD[(i * 3) % 4])
f.box((0, 0.5, 0.1), (3.6, 0.5, 3.0), "Dark", None, 0.06)               # ступенька, на которой стоит мастер
# ---- столбы и круглый навес: полосы двух цветов, край фестонами, с края течёт краска
POLES = (-62, 62, 118, 180, 242)
for a in POLES:
    p = around(a, 5.7)
    f.tube([p, p + UP * (8.2 + H)], [0.26, 0.2], 7, "Dark")
    f.lathe([(0.42, 0.3), (0.46, 0.7), (0.3, 0.95)], 8, "Gold", at=p)
    f.lathe([(0.3, 7.6 + H), (0.36, 7.8 + H), (0.24, 8.0 + H)], 8, "Gold", at=p)
N = 16
prof = [(7.3, 7.9 + H), (5.6, 8.75 + H), (3.6, 9.9 + H), (1.7, 11.6 + H), (0.45, 13.5 + H)]
strip = lambda j: "Tent" if j % 2 else "TentB"
rows = []
for k, (r, y) in enumerate(prof):
    rows.append([around(j * 360 / N, r * (1 if j % 2 == 0 else 0.97), y - (0.0 if j % 2 == 0 else 0.14)) for j in range(N)])
f.rows(rows, lambda i, j: strip(j), caps=False, both=True)
for j in range(N):                                                      # фестоны и золотой кант
    a0, a1 = j * 360 / N, (j + 1) * 360 / N
    top = [mix(rows[0][j], rows[0][(j + 1) % N], t) for t in (0, 0.25, 0.5, 0.75, 1)]
    low = [around(mix(a0, a1, t), 7.42, 7.51 + H - 0.62 * sin(t * pi)) for t in (0, 0.25, 0.5, 0.75, 1)]
    for t in range(4):
        f.quad(top[t], low[t], low[t + 1], top[t + 1], "TentC" if j % 2 else "Lac", True)
    f.tube(low, 0.075, 4, "Gold", caps=False)
    if g.random() < 0.8 or 6 < j < 10:                                  # потёки: капля на нити, у каждой свой цвет
        for q in range(g.randint(1, 2)):
            t = g.uniform(0.2, 0.8)
            c, l, w = COLORS[(j * 3 + q) % 7], g.uniform(0.7, 1.7), g.uniform(0.13, 0.22)
            p = around(mix(a0, a1, t), 7.5, 7.75 + H)
            f.tube([p, p - UP * l * 0.5, p - UP * l * 0.86, p - UP * l, p - UP * (l + 0.22)], [w * 1.5, w * 0.6, w * 0.7, w * 1.25, w * 0.3], 6, c)
            f.ball(p + vec(0, 0.08, 0), w * 2.0, c, 1, sq=(1, 0.6, 1))
for q in range(7):                                                      # лужицы краски на крыше, от них и течёт
    a, t = q * 51 + 14, g.uniform(0.15, 0.55)
    i = 0 if t < 0.4 else 1
    r, y = mix(prof[i][0], prof[i + 1][0], t), mix(prof[i][1], prof[i + 1][1], t)
    p = around(a, r, y)
    n = unit(around(a, 0.55, 0.84))
    s, u = unit(np.cross(UP, n)), None
    u = np.cross(n, s)
    k = g.uniform(0.6, 1.0)
    ring = [p + n * 0.1 + (s * cos(b) + u * sin(b)) * k * (1 + 0.28 * sin(b * 3 + q)) for b in (e / 12 * TAU for e in range(12))]
    for e in range(12):
        f.tri(p + n * 0.22, ring[e], ring[(e + 1) % 12], COLORS[q % 7], True)
# ---- шпиль: большая капля чернил в золотой оправе
f.lathe([(0.55, 13.3), (0.62, 13.55), (0.4, 13.8), (0.26, 14.0)], 9, "Gold", at=UP * H)
f.lathe([(0.3, 13.9), (0.78, 14.4), (0.86, 14.8), (0.6, 15.4), (0.24, 16.1), (0.02, 16.8)], 10, "InkA", at=UP * H)
for i in range(3):
    a = i * 120
    f.tube([around(a, 0.4, 13.8 + H), around(a, 1.02, 14.5 + H), around(a, 0.92, 15.0 + H)], [0.1, 0.09, 0.03], 5, "Gold")
for s in (-1, 1):                                                       # золотые кронштейны держат вывеску (сама доска на сервере)
    f.tube([vec(s * 2.4, 11.7, -5.2), vec(s * 2.5, 12.3, -6.6), vec(s * 2.5, 11.95, -7.5)], [0.12, 0.13, 0.1], 5, "Gold")
    f.ball(vec(s * 2.5, 12.0, -7.5), 0.2, "Gold", 1)
# ---- задняя стенка из ткани, на ней полки с банками всех цветов
wall = lambda a, r, y: around(a, r, y)
f.sheet(lambda u, v: wall(mix(100, 260, u), 5.75 + 0.16 * sin(u * 34), mix(0.4, 7.9 + H, v)), 26, 1, lambda u, v: "Tent" if int(u * 13) % 2 else "TentB")
for y in (2.7, 4.7, 6.7):
    a0, a1, n = 124, 236, 9
    solid(f, [[around(a, r, h) for r, h in ((4.5, y), (5.5, y), (5.5, y + 0.2), (4.5, y + 0.2))] for a in (mix(a0, a1, i / n) for i in range(n + 1))], "WoodB")
    for i in range(12):
        if g.random() < 0.1:
            continue
        a = mix(a0 + 4, a1 - 4, i / 11)
        bottle(f, around(a, 5.0, y + 0.2), g.uniform(0.85, 1.15), COLORS[(i + int(y * 2)) % 8], g.uniform(0, 0.35))
# ---- стойка полукругом: лак, кант, сверху банки и образцы красок
TOP = 2.5
for i in range(10):
    a0, a1 = -48 + 9.6 * i, -48 + 9.6 * (i + 1)
    solid(f, [[around(a, r, h) for r, h in ((3.6, 0.4), (4.5, 0.4), (4.5, TOP), (3.6, TOP))] for a in (a0 + 0.25, a1 - 0.25)], "Lac" if i % 2 else "LacB")
    m = around((a0 + a1) / 2, 4.54, 1.45)
    n = unit(around((a0 + a1) / 2, 1))
    s = np.cross(UP, n)
    ring = [m + (s * cos(b) + UP * sin(b)) * 0.27 for b in (e / 10 * TAU for e in range(10))]
    f.poly(ring, COLORS[i % 8], True)
    f.tube([m + (s * cos(b) + UP * sin(b)) * 0.31 for b in (e / 10 * TAU for e in range(11))], 0.05, 4, "Gold", caps=False)
n = 12
solid(f, [[around(a, r, h) for r, h in ((3.35, TOP), (4.85, TOP), (4.85, TOP + 0.26), (3.35, TOP + 0.26))] for a in (mix(-50, 50, i / n) for i in range(n + 1))], "WoodC")
f.tube([around(mix(-50, 50, i / n), 4.88, TOP + 0.13) for i in range(n + 1)], 0.09, 5, "Gold")
f.tube([around(mix(-48, 48, i / n), 4.58, 0.6) for i in range(n + 1)], 0.09, 5, "Gold")
T = TOP + 0.26


def jar(at, k, paint):                                                  # банка чернил с крышкой
    f.lathe([(0.3 * k, 0), (0.42 * k, 0.1 * k), (0.42 * k, 0.62 * k), (0.26 * k, 0.8 * k)], 9, paint, at=at)
    f.lathe([(0.3 * k, 0.78 * k), (0.32 * k, 0.84 * k), (0.32 * k, 0.98 * k), (0.1 * k, 1.04 * k)], 9, "Gold", at=at)


for i, a in enumerate((-45, -37, -40.5, 45, 37.5, 41)):
    jar(around(a, 4.1 + (0.35 if i % 3 == 2 else -0.15), T), 1.15 - 0.12 * (i % 3), COLORS[i])
for i in range(5):                                                      # образцы: пять капель на дощечке
    f.ball(around(-14 + i * 7, 4.35, T + 0.1), 0.24, COLORS[(i * 2 + 1) % 7], 1, sq=(1, 0.5, 1))
f.box(around(0, 4.35, T + 0.03), (2.9, 0.08, 0.72), "Paper" if "Paper" in PAINTS else "Cream")
candle(f, around(-27, 4.2, T), 0.6); candle(f, around(27, 4.2, T), 0.5)
# ---- кресло для гостя сбоку: латунная ножка, красная кожа
C = around(-86, 3.9)
f.lathe([(0.9, 0.45), (0.8, 0.62), (0.2, 0.8), (0.18, 1.5), (0.5, 1.7)], 10, "Gold", at=C)
f.box(C + UP * 1.95, (1.9, 0.5, 1.9), "Red", rot(0, 0.3), 0.16)
f.box(C + rot(0, 0.3) @ vec(0, 3.2, 0.95), (1.8, 2.3, 0.45), "Red", rot(0, 0.3) @ rot(0.16), 0.16)
f.box(C + rot(0, 0.3) @ vec(0, 4.55, 1.2), (1.1, 0.6, 0.4), "Red", rot(0, 0.3) @ rot(0.16), 0.14)
for s in (-1, 1):
    f.beam(C + rot(0, 0.3) @ vec(s * 1.05, 2.75, 0.85), C + rot(0, 0.3) @ vec(s * 1.05, 2.75, -0.8), 0.32, "WoodB", h=0.2)
B = around(88, 4.0)                                                     # бочка чернил с черпаком
f.lathe([(0.95, 0.4), (1.15, 1.2), (1.15, 1.9), (0.98, 2.7)], 12, lambda k, j: WD[j % 4], at=B, caps=False)
for y in (0.85, 2.2):
    f.lathe([(1.1, y), (1.2, y + 0.08), (1.1, y + 0.2)], 12, "Iron", at=B, caps=False)
f.lathe([(0.02, 2.5), (0.98, 2.5)], 12, "InkV", at=B, caps=False)
f.lathe([(0.98, 2.5), (0.02, 2.52)], 12, "InkV", at=B, caps=False)
f.tube([B + vec(0.2, 2.5, 0.1), B + vec(0.7, 4.0, 0.4)], 0.08, 5, "WoodC")



def fist(name, a, b, gold, grow=0.0):
    """кулак. grow: насколько толще каждая деталь"""
    f = form("MapInkMesh", name, reach=2.4)
    g = grow
    f.lathe([(1.0 + g, -2.6 - g), (0.92 + g, -1.9), (0.8 + g, -1.1), (0.92 + g, -0.7)], 10, a)
    f.lathe([(1.14 + g, -2.7 - g), (1.2 + g, -2.5), (1.14 + g, -2.3 + g)], 10, gold)
    f.box((0, 0.25, 0.1), (2.3 + 2 * g, 2.0 + 2 * g, 1.7 + 2 * g), a, None, 0.4)
    for i in range(4):
        x = -0.84 + i * 0.56
        f.box((x, 0.5 + (0.08 if i in (1, 2) else 0), -0.72), (0.52 + 2 * g, 1.25 + 2 * g, 1.0 + 2 * g), b if i % 2 else a, rot(0.12), 0.17)
        f.box((x, -0.18, -0.98), (0.5 + 2 * g, 0.62 + 2 * g, 0.6 + 2 * g), a if i % 2 else b, rot(-0.2), 0.14)
    f.tube([vec(1.2, -0.5, 0.0), vec(1.28, 0.0, -0.75), vec(0.8, 0.08, -1.32), vec(0.05 - g, 0.02, -1.42)], [0.36 + g, 0.38 + g, 0.34 + g, 0.24 + g], 7, b)


# ---- чёрный кулак над входом и в окне палитры. Белый чуть толще: в окне он стоит позади чёрного и выходит обводкой любого цвета
fist("inkfist1", "Lac", "LacB", "Gold")
fist("inkrim1", "Rim", "Rim", "Rim", 0.1)
