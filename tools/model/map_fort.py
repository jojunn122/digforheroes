"""Крепость мирового босса Ironclad Fortress для map_forms.py: мозаика пола, стены, башни, ворота, пушки, знамёна, скалы и кости левиафана.
Куски стены стоят по кругу: перёд (-Z) смотрит в середину площади, y = 0 это пол, начало на внутренней грани стены (радиус RI)."""
from map_forms import *

PAINTS.update({
    "Fort": ("CDC6C2", "544E6A"), "FortB": ("B7B0B2", "484460"), "FortC": ("E0D9D0", "645D78"), "FortD": ("8B8899", "33314A"), "Mortar": ("5A566C", "242238"),
    "Floor": ("A3A6BA", "4C4D66"), "FloorB": ("9195AB", "43455E"), "FloorC": ("B5B7C6", "585A72"), "FloorD": ("7F849C", "3A3C55"), "Grout": ("3F425A", "23253A"),
    "Deep": ("3D4C74", "161C36"), "DeepB": ("4D5E8A", "1C2444"), "Inlay": ("F2C257", "8E5C1A"), "Aqua": ("35DCC8", "0C6A70"), "AquaB": ("1FA9A6", "0A4A58"),
    "Roof": ("4F72A8", "18254A"), "RoofB": ("42629A", "141F42"), "Plate": ("626B7C", "1D212C"), "PlateB": ("4C5463", "161922"), "Moss": ("7E9274", "34463C"),
    "Cloth": ("2C4B8C", "0E1838"), "ClothB": ("243F7C", "0B1430"), "Flame": ("FFD75A", "FF8A24"), "FlameB": ("FFF6C4", "FFD75A"),
    "Reef": ("A79E98", "3E3A4C"), "ReefB": ("8E8688", "343144"), "Weed": ("7FA05A", "2C4636"), "Skel": ("F4EBD6", "7C6A66"), "SkelB": ("DDD0B8", "685858"), "Gum": ("5B4A52", "1E1824"),
})
RI = 71.0                                                   # внутренняя грань стены
STEP = math.radians(10)                                     # один кусок стены это 10 градусов
WALL, GATE, YARD, REEF, ARMS = "MapFortMesh", "MapGateMesh", "MapKeepMesh", "MapReefMesh", "MapArmsMesh"
ring = lambda u, y, d: vec(sin(u) * (RI + d), y, cos(u) * (RI + d) - RI)       # u: угол, d: насколько дальше внутренней грани


def body(f, rows, paint, caps=True, both=False, flip=None):
    """замкнутое тело из рядов: сторону граней выбирает само, по объёму"""
    t = Form("_")
    try:
        t.rows(rows, "Fort", True)
        side = False
    except ValueError:
        side = True
    f.rows(rows, paint, caps, flip=side, both=both)


def slab(f, P, a0, a1, b0, b1, lift, paint, cut=0.09, low=0.0):
    """камень со скошенными краями на поверхности P(a, b, высота): лицо 2 треугольника, скосы 8"""
    lo = [P(a0, b0, low), P(a1, b0, low), P(a1, b1, low), P(a0, b1, low)]
    ka, kb = cut / max(1e-6, np.linalg.norm(lo[1] - lo[0])) * (a1 - a0), cut / max(1e-6, np.linalg.norm(lo[3] - lo[0])) * (b1 - b0)
    hi = [P(a0 + ka, b0 + kb, lift), P(a1 - ka, b0 + kb, lift), P(a1 - ka, b1 - kb, lift), P(a0 + ka, b1 - kb, lift)]
    out = P((a0 + a1) / 2, (b0 + b1) / 2, 1.0) - P((a0 + a1) / 2, (b0 + b1) / 2, 0.0)

    def face(*q):
        n = np.cross(q[1] - q[0], q[2] - q[0])
        return q if n.dot(out + (sum(q) / 4 - sum(lo) / 4) * 0.2) > 0 else q[::-1]
    f.quad(*face(*hi), paint)
    for i in range(4):
        j = (i + 1) % 4
        f.quad(*face(lo[i], lo[j], hi[j], hi[i]), paint)


def course(f, P, a0, a1, ys, long, r, paints, gap=0.05, hole=None, wide=1.0, lift=0.22):
    """кладка: ряды камней вразбежку. hole(y0, y1) -> полуширина проёма вокруг a = 0. wide: стадов в единице a, long: длина камня"""
    for i, (y0, y1) in enumerate(zip(ys, ys[1:])):
        h = hole(y0, y1) if hole else 0
        for s0, s1 in (((a0, -h), (h, a1)) if h else ((a0, a1),)):
            n = max(1, round((s1 - s0) * wide / long))
            cuts = [0] + [(k + (0.5 if i % 2 else 0) + r.uniform(-0.12, 0.12)) / n for k in range(0 if i % 2 else 1, n)] + [1]
            for q0, q1 in zip(cuts, cuts[1:]):
                if (q1 - q0) * (s1 - s0) * wide < 0.35:
                    continue
                slab(f, P, mix(s0, s1, q0) + gap / wide, mix(s0, s1, q1) - gap / wide, y0 + gap, y1 - gap, lift * r.uniform(0.7, 1.3), paints[r.randrange(len(paints))], 0.1, -0.05)


def bolt(f, at, r, paint="Inlay", m=None):
    f.ball(at, r, paint, 0, sq=(1, 1, 1), m=m)


def sweep(f, prof, u0, u1, n, paint, P=ring):
    """карниз: сечение (вынос к середине, высота) тянется вдоль стены"""
    pick = paint if callable(paint) else lambda i, j: paint
    for i in range(n):
        a, b = mix(u0, u1, i / n), mix(u0, u1, (i + 1) / n)
        for j in range(len(prof) - 1):
            (d0, y0), (d1, y1) = prof[j], prof[j + 1]
            f.quad(P(b, y0, -d0), P(a, y0, -d0), P(a, y1, -d1), P(b, y1, -d1), pick(i, j))


STONE = ("Fort", "Fort", "FortB", "FortC", "FortB", "Fort", "FortC")
front = lambda u, y, h: ring(u, y, -h)


def crest_top(f, r, n=2):
    """верх стены: карниз на кронштейнах, дорожка, зубцы с крышками, наружная сторона"""
    H = STEP / 2
    sweep(f, [(0.0, 11.6), (0.55, 11.9), (0.6, 12.4), (1.35, 12.9), (1.4, 13.5), (0.2, 13.5)], -H, H, 4, lambda i, j: "Inlay" if j == 1 else "FortC")
    for i in range(6):                                      # кронштейны
        u = mix(-H, H, (i + 0.5) / 6)
        for (d0, y0), (d1, y1) in (((0.0, 10.7), (1.1, 12.7)),):
            a, b = u - 0.0055, u + 0.0055
            q = [ring(a, y0, 0), ring(b, y0, 0), ring(b, y1, -d1), ring(a, y1, -d1)]
            f.quad(*q[::-1], "FortB")
            f.tri(ring(a, y0, 0), ring(a, y1, -d1), ring(a, y1, 0), "FortB", True)
            f.tri(ring(b, y0, 0), ring(b, y1, -d1), ring(b, y1, 0), "FortB", True)
    f.quad(ring(-H, 13.5, -0.2), ring(H, 13.5, -0.2), ring(H, 13.5, 6), ring(-H, 13.5, 6), "FortB", True)
    f.quad(ring(-H, -8, 6), ring(H, -8, 6), ring(H, 13.5, 6), ring(-H, 13.5, 6), "FortD")
    for i in range(n):                                      # зубцы
        c = mix(-H, H, (i + 0.5) / n)
        w = H / n * 0.62
        for d0, d1, k in ((-1.15, 0.55, 1.0), (5.0, 6.1, 0.8)):
            P = lambda x, y, z: ring(c + w * x, 13.5 + y, mix(d0, d1, z))
            top = 3.1 * k
            body(f, [[P(-1, y, 0), P(1, y, 0), P(1, y, 1), P(-1, y, 1)] for y in (0, top)], "Fort" if (i + r.randrange(2)) % 2 else "FortB", caps=False)
            body(f, [[P(-1.12, y, -0.1), P(1.12, y, -0.1), P(1.12, y, 1.1), P(-1.12, y, 1.1)] for y in (top, top + 0.35)], "FortC")
            body(f, [[P(-1.12 * q, y, 0.5 - 0.6 * q), P(1.12 * q, y, 0.5 - 0.6 * q), P(1.12 * q, y, 0.5 + 0.6 * q), P(-1.12 * q, y, 0.5 + 0.6 * q)] for y, q in ((top + 0.35, 0.92), (top + 1.0, 0.12))], "FortD")


def pier(f, u, r):
    """пилястра на стыке кусков: камень, железный пояс с заклёпками, золотое кольцо"""
    w = 1.25 / RI
    for y0, y1, d, q in ((-0.3, 1.9, 1.9, "FortD"), (1.9, 4.6, 1.25, "Fort"), (4.6, 7.3, 1.25, "FortB"), (7.3, 10.2, 1.25, "Fort")):
        k = 1.25 if d > 1.5 else 1
        slab(f, lambda a, y, h: ring(u + a * w * k, y, -h), -1, 1, y0 + 0.04, y1 - 0.04, d, q, 0.16, 0)
    slab(f, lambda a, y, h: ring(u + a * w * 1.2, y, -h), -1, 1, 10.2, 11.7, 1.6, "FortC", 0.3, 0)
    for y in (3.5, 8.1):
        slab(f, lambda a, y, h: ring(u + a * w * 1.12, y, -h), -1, 1, y, y + 0.85, 1.48, "Plate", 0.08, 0)
        for s in (-0.7, 0.7):
            bolt(f, ring(u + s * w, y + 0.42, -1.5), 0.17)


def arch(f, w, spring, r, deep, frame="FortC", key="Inlay", back="Mortar", n=9, at=0.0, thick=1.0, out=0.55, P=None, side="FortD"):
    """арка: ниша глубиной deep, вокруг клинчатые камни, в замке золотой. w: полуширина в стадах"""
    P = P or (lambda x, y, d: ring(at + x / RI, y, d))
    edge = [(-w, 0)] + [(-w * cos(i / n * pi), spring + w * sin(i / n * pi)) for i in range(n + 1)] + [(w, 0)]
    for (x0, y0), (x1, y1) in zip(edge, edge[1:]):
        f.quad(P(x0, y0, -0.2), P(x1, y1, -0.2), P(x1, y1, deep), P(x0, y0, deep), side)
    if back:
        c = P(0, spring * 0.6, deep)
        for a, b in zip(edge, edge[1:]):
            f.tri(c, P(b[0], b[1], deep), P(a[0], a[1], deep), back)
        f.tri(c, P(-w, 0, deep), P(w, 0, deep), back)
    for i in range(n):                                      # клинья
        a0, a1 = pi * (i + 0.03) / n, pi * (i + 0.97) / n
        big = i == n // 2
        slab(f, lambda a, q, h: P(-cos(a) * (w + q), spring + sin(a) * (w + q), -h), a0, a1, -0.06, thick * (1.35 if big else 1), out * (1.4 if big else 1), key if big else (frame, "Fort")[i % 2], 0.12, -0.1)
    for s in (-1, 1):                                       # стойки
        m = max(2, round(spring / 1.6))
        for i in range(m):
            slab(f, lambda x, y, h: P(s * (w + x), y, -h), -0.06, thick * (1.0 if i % 2 else 1.25), spring * i / m + 0.03, spring * (i + 1) / m - 0.03, out, (frame, "Fort")[i % 2], 0.1, -0.1)


def fill(f, w, spring, W, top, P, n=9):
    """раствор вокруг арки до прямоугольника W x top"""
    edge = [(-w, 0)] + [(-w * cos(i / n * pi), spring + w * sin(i / n * pi)) for i in range(n + 1)] + [(w, 0)]

    def out(x, y):
        if y <= spring:
            return (W if x > 0 else -W, y)
        k = min(W / max(1e-6, abs(x)), (top - spring) / (y - spring + 1e-9))
        return (x * k, spring + (y - spring) * k)
    for a, b in zip(edge, edge[1:]):
        c, d = out(*a), out(*b)
        f.quad(P(*a), P(*c), P(*d), P(*b), "Mortar", True)


ROWS = [0, 1.45, 2.9, 4.35, 5.8, 7.25, 8.7, 10.15, 11.6]


def gap(w, spring):
    def fn(y0, y1):
        y = max(0, y0 - spring)
        if y >= w + 0.9:
            return 0
        return (math.sqrt(max(0, (w + 0.75) ** 2 - y * y))) / RI
    return fn


for n in (1, 2, 3):                                         # 1: ниша с горящим окном, 2: место под знамя, 3: железные плиты
    f, r = form(WALL, f"fortwall{n}", reach=3.0), random.Random(100 + n)
    H = STEP / 2
    for i in range(8):                                      # раствор за камнями: в швах темно
        a, b = mix(-H, H, i / 8), mix(-H, H, (i + 1) / 8)
        for y0, y1 in ((0, 8.7), (8.7, 11.7)):
            if n != 1 or y0 > 1 or abs(a + b) / 2 * RI > 3.0:
                f.quad(ring(a, y0, 0.02), ring(a, y1, 0.02), ring(b, y1, 0.02), ring(b, y0, 0.02), "Mortar")
    if n == 1:
        course(f, front, -H, H, ROWS, 2.5, r, STONE, 0.05, gap(2.6, 5.4), RI)
        arch(f, 2.6, 5.4, r, 1.7)
        fill(f, 2.6, 5.4, 3.5, 8.75, lambda x, y: ring(x / RI, y, 0.02))
        f.box(ring(0, 0.4, 0.6) + vec(0, 0, 0), (5.0, 0.8, 2.2), "FortD", cut=0.1)
        for q in range(5):                                  # окно в глубине: свет и решётка
            x = (q - 2) * 0.86
            y1 = 5.4 + math.sqrt(max(0, 2.0 ** 2 - x * x)) * 0.92
            f.quad(ring((x - 0.44) / RI, 1.7, 1.62), ring((x + 0.44) / RI, 1.7, 1.62), ring((x + 0.44) / RI, y1, 1.62), ring((x - 0.44) / RI, y1, 1.62), "Glow", True)
            f.beam(ring((x + 0.43) / RI, 1.4, 1.35), ring((x + 0.43) / RI, y1 + 0.2, 1.35), 0.16, "PlateB")
        for y in (2.9, 4.5, 6.1):
            f.beam(ring(-2.4 / RI, y, 1.3), ring(2.4 / RI, y, 1.3), 0.2, "PlateB")
    elif n == 2:
        course(f, front, -H, H, ROWS, 2.6, r, STONE, 0.05, None, RI)
        f.tube([ring(-3.2 / RI, 11.05, -1.15), ring(3.2 / RI, 11.05, -1.15)], 0.17, 6, "Plate")      # перекладина знамени
        for s in (-1, 1):
            f.ball(ring(s * 3.3 / RI, 11.05, -1.15), 0.32, "Inlay", 1)
            f.beam(ring(s * 2.4 / RI, 11.05, -1.1), ring(s * 2.4 / RI, 10.6, 0.1), 0.2, "Plate")
    else:
        course(f, front, -H, H, ROWS, 2.5, r, STONE, 0.05, lambda y0, y1: 0.0545 if 1.4 < y1 and y0 < 9.9 else 0, RI)
        for y0, y1, q in ((1.45, 4.3, "Plate"), (4.3, 7.2, "PlateB"), (7.2, 10.1, "Plate")):
            for a0, a1 in ((-0.054, 0.0), (0.0, 0.054)):
                slab(f, front, a0 + 0.0005, a1 - 0.0005, y0 + 0.03, y1 - 0.03, 0.5, q if a0 < 0 else ("PlateB" if q == "Plate" else "Plate"), 0.12, -0.1)
                for u in (a0 + 0.007, a1 - 0.007):
                    for y in (y0 + 0.45, y1 - 0.45):
                        bolt(f, front(u, y, 0.52), 0.15, "FortD")
        c = ring(0, 5.8, -0.6)                              # щит: круг с перекрещенными гарпунами
        body(f, [[c + vec(cos(a) * k, sin(a) * k, -e) for a in (i / 16 * TAU for i in range(16))] for k, e in ((2.5, -0.1), (2.5, 0.25), (2.1, 0.42), (2.0, 0.3), (0.9, 0.5), (0.75, 0.85))], lambda i, j: ("Inlay", "Inlay", "Inlay", "Cloth" if j % 4 < 2 else "Aqua", "Inlay")[i])
        for s in (-1, 1):
            a, b = c + vec(s * 3.3, -3.3, -0.15), c + vec(-s * 3.1, 3.1, -0.15)
            f.tube([a, b], 0.13, 5, "Wood")
            d = unit(b - a)
            body(f, [[b + d * t + (vec(-d[1], d[0], 0) * cos(q) + vec(0, 0, 1) * sin(q) * 0.5) * k for q in (i / 4 * TAU for i in range(4))] for t, k in ((0, 0.14), (0.2, 0.5), (1.5, 0.02))], "FortC")
    sweep(f, [(0, 0), (0.75, 0.0), (0.7, 0.9), (0.25, 1.35)], -H, H, 4, "FortD")       # цоколь
    crest_top(f, r)
    pier(f, H, r)

f, r = form(WALL, "fortrail1", reach=2.0), random.Random(7)  # балюстрада у моря: там, где стоит корабль
H = STEP / 2
sweep(f, [(0.0, -0.2), (0.75, -0.2), (0.7, 0.75), (0.3, 1.05), (-1.1, 1.05), (-1.5, 0.75), (-1.55, -8)], -H, H, 4, lambda i, j: "FortD" if j != 3 else "FortB")
for i in range(6):
    u = mix(-H, H, (i + 0.5) / 6)
    p = ring(u, 0, 0.4)
    f.lathe([(0.42, 1.05), (0.42, 1.3), (0.2, 1.5), (0.46, 2.15), (0.2, 3.0), (0.4, 3.25)], 7, ("FortC", "Fort")[i % 2], at=(p[0], 0, p[2]), caps=False)
sweep(f, [(0.1, 3.2), (0.42, 3.35), (0.42, 3.85), (0.1, 4.1), (-0.9, 4.1), (-1.22, 3.85), (-1.22, 3.35), (-0.9, 3.2)], -H, H, 4, lambda i, j: "Inlay" if j == 1 else "FortC")
p = ring(H, 0, 0.4)
body(f, [[p + vec(x * k, y, z * k) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, k in ((-0.3, 1.25), (0.9, 1.2), (1.1, 0.95), (4.1, 0.9), (4.3, 1.15), (4.75, 1.15), (5.1, 0.75))], lambda i, j: ("FortD", "FortC", "Fort", "FortC", "FortC", "FortB")[i])
for q in (1, 3.3):
    body(f, [[p + vec(x * 1.02, y, z * 1.02) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (q + 0.35, q + 0.75)], "Plate", caps=False)


# ------------------------------------------------------------- пол: сектор 45 градусов, таких восемь. Верх плиток на 0.07, звезда выше
flr = lambda a, q, h: vec(sin(a) * q, h, cos(a) * q)         # a: угол, q: расстояние от середины
S8 = TAU / 16
for n in (1, 2):
    f, r = form(WALL, f"fortfloor{n}", reach=0.6, dim=0.5), random.Random(200 + n)
    g = 10
    for i in range(g):                                      # подложка: тёмные швы
        a, b = mix(-S8, S8, i / g), mix(-S8, S8, (i + 1) / g)
        f.quad(flr(a, 11, 0.0), flr(a, 71.6, 0.0), flr(b, 71.6, 0.0), flr(b, 11, 0.0), "Grout")
    LIGHT, MID = ("Floor", "FloorB", "FloorC", "Floor", "FloorB"), ("FloorB", "FloorD", "FloorB", "FloorD")
    for q0, q1, m, paints, shift in ((11.5, 14.4, 4, ("Deep", "DeepB"), 0), (14.4, 18, 3, LIGHT, 1), (18, 21.8, 4, LIGHT, 0), (21.8, 25.6, 5, MID, 1), (25.6, 29.4, 5, LIGHT, 0), (29.4, 33.2, 6, LIGHT, 1), (33.2, 37, 7, MID, 0), (37, 40.8, 7, LIGHT, 1),
                                     (41.7, 45.7, 4, ("Deep",), 0), (46.6, 50.6, 8, LIGHT, 0), (50.6, 54.6, 8, MID, 1), (54.6, 58.6, 9, LIGHT, 0), (58.6, 62.6, 10, LIGHT, 1), (63.4, 65.4, 6, ("Deep", "DeepB"), 0), (65.4, 68.4, 13, MID, 1), (68.4, 71.5, 13, MID, 0)):
        cuts = [-S8] + [mix(-S8, S8, (k + (0.5 if shift else 0) + (r.uniform(-0.1, 0.1) if q0 > 14.4 else 0)) / m) for k in range(0 if shift else 1, m)] + [S8]
        for a, b in zip(cuts, cuts[1:]):
            e = 0.09
            paint = paints[r.randrange(len(paints))] if len(paints) != 2 else paints[cuts.index(a) % 2]
            if q0 > 60 and q0 != 63.4 and r.random() < 0.12:
                paint = "Moss"
            h = 0.07 if q0 < 63 else 0.07 + r.uniform(0, 0.05)
            if paint != "Moss" and q0 > 14.4 and len(paints) > 2 and r.random() < 0.09:      # плитка треснула пополам
                c, d = r.uniform(0.3, 0.7), r.uniform(0.3, 0.7)
                p0, p1 = a + e / q0, b - e / q0
                top, bot = mix(p0, p1, c), mix(p0, p1, d)
                w = 0.07 / q0
                f.quad(flr(p0, q0 + e, h), flr(p0, q1 - e, h), flr(top - w, q1 - e, h), flr(bot - w, q0 + e, h), paint)
                f.quad(flr(bot + w, q0 + e, h * 0.8), flr(top + w, q1 - e, h * 0.8), flr(p1, q1 - e, h * 0.8), flr(p1, q0 + e, h * 0.8), paint)
                continue
            slab(f, flr, a + e / q0, b - e / q0, q0 + e, q1 - e, h, paint, 0.1)
    for q0, q1, m in ((40.9, 41.6, 10), (45.8, 46.5, 10), (62.7, 63.3, 12)):                # золотые кольца
        for i in range(m):
            a, b = mix(-S8, S8, i / m), mix(-S8, S8, (i + 1) / m)
            f.quad(flr(a, q0, 0.08), flr(a, q1, 0.08), flr(b, q1, 0.08), flr(b, q0, 0.08), "Inlay")
    for i in range(4):                                      # ромбы на тёмном поясе
        a = mix(-S8, S8, (i + 0.5) / 4)
        c = 43.7
        for k, h, q in ((1.25, 0.1, "Inlay"), (0.8, 0.12, "Aqua" if i % 2 else "Cream")):
            f.quad(flr(a, c - k, h), flr(a - k * 0.72 / c, c, h), flr(a, c + k, h), flr(a + k * 0.72 / c, c, h), q)
    # роза ветров: длинный луч посередине сектора, по краям половинки коротких
    for a, q1, w, h, L, D in ((0, 40.2, 0.36, 0.13, "Inlay", "Deep"), (-S8, 27.5, 0.3, 0.1, "Aqua", "DeepB"), (S8, 27.5, 0.3, 0.1, "Aqua", "DeepB")):
        q0 = 11.6
        for s in (-1, 1):
            if abs(a + s * 0.01) > S8:
                continue
            e = a + s * w * 0.5
            # золотая кромка и сам луч поверх
            f.poly([flr(a, q0, h), flr(e, q0 + 2.4, h), flr(a, q1, h)][::-1 if s > 0 else 1], "Cream" if a else "FloorC")
            f.poly([flr(a, q0 + 0.6, h + 0.02), flr(a + (e - a) * 0.78, q0 + 2.7, h + 0.02), flr(a, q1 - 2.4, h + 0.02)][::-1 if s > 0 else 1], L if s > 0 else D)

f = form(WALL, "fortseal1", reach=0.6, dim=0.4)             # середина: знак игры в золотом кольце
f.poly([vec(cos(-a) * 11.6, 0.09, sin(-a) * 11.6) for a in (i / 40 * TAU for i in range(40))], "Deep")
for q0, q1, h, p in ((10.7, 11.6, 0.16, "Inlay"), (9.9, 10.5, 0.13, "Aqua")):
    for i in range(48):
        a, b = i / 48 * TAU, (i + 1) / 48 * TAU
        f.quad(flr(a, q0, h), flr(a, q1, h), flr(b, q1, h), flr(b, q0, h), p)
for i in range(16):
    a = i / 16 * TAU
    f.quad(flr(a, 8.6, 0.12), flr(a - 0.055, 9.2, 0.12), flr(a, 9.8, 0.12), flr(a + 0.055, 9.2, 0.12), "Inlay")
for paint, layer, pts in emblem():
    f.poly([vec(x * 8.1, 0.11 + layer * 0.012, -y * 8.1) for x, y in pts], {"Bone": "Skel", "Gold": "Inlay"}.get(paint, paint), False) if np.cross(vec(pts[1][0] - pts[0][0], 0, -pts[1][1] + pts[0][1]), vec(pts[2][0] - pts[0][0], 0, -pts[2][1] + pts[0][1]))[1] > 0 else f.poly([vec(x * 8.1, 0.11 + layer * 0.012, -y * 8.1) for x, y in pts[::-1]], {"Bone": "Skel", "Gold": "Inlay"}.get(paint, paint))


# ------------------------------------------------------------- башни, ворота, дома за стеной, маяк
def drum(f, r, rows, R0, R1, n, long, paints=STONE, y0=0.0, inner=0.5):
    """круглая кладка. К середине площади (перёд) камни выпуклые, сзади гладкие"""
    for i in range(rows):
        a0, a1 = y0 + i * long, y0 + (i + 1) * long
        q = lambda y: mix(R0, R1, (y - y0) / (rows * long))
        for j in range(n):
            u0, u1 = (j + (0.5 if i % 2 else 0)) / n * TAU, (j + 1 + (0.5 if i % 2 else 0)) / n * TAU
            P = lambda u, y, h: vec(sin(u) * (q(y) + h), y, -cos(u) * (q(y) + h))
            paint = paints[r.randrange(len(paints))]
            if cos((u0 + u1) / 2) > -0.15:
                g = 0.05 / q(a0)
                slab(f, P, u0 + g, u1 - g, a0 + 0.05, a1 - 0.05, 0.2, paint, 0.11, -0.08)
            else:
                f.quad(P(u0, a0, 0), P(u0, a1, 0), P(u1, a1, 0), P(u1, a0, 0), paint)
        body(f, [[vec(sin(u) * (q(y) - 0.08), y, -cos(u) * (q(y) - 0.08)) for u in (j / n * TAU for j in range(n))] for y in (a0, a1)], "Mortar", caps=False)


def window(f, R, y, u, w=0.75, h=2.6):
    """стрельчатое окно на круглой стене: свет в золотой раме"""
    P = lambda x, y_, d: vec(sin(u) * (R + d) + cos(u) * x, y_, -cos(u) * (R + d) + sin(u) * x)
    pts = [(-w, y), (w, y), (w, y + h * 0.65), (0, y + h), (-w, y + h * 0.65)]
    c = P(0, y + h * 0.45, 0.32)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        f.tri(c, P(b[0], b[1], 0.32), P(a[0], a[1], 0.32), "Glow", True)
        f.beam(P(a[0], a[1], 0.36), P(b[0], b[1], 0.36), 0.28, "FortC", h=0.5, up=P(0, 0, 1) - P(0, 0, 0))
    f.beam(P(0, y, 0.4), P(0, y + h, 0.4), 0.13, "PlateB")
    f.beam(P(-w, y + h * 0.42, 0.4), P(w, y + h * 0.42, 0.4), 0.13, "PlateB")


def crown_ring(f, R, y, n, h=2.6, paint="Fort"):
    """выступ с кронштейнами и зубцами вокруг башни"""
    for i in range(n * 2):
        u = (i + 0.5) / (n * 2) * TAU
        d, s = vec(sin(u), 0, -cos(u)), vec(cos(u), 0, sin(u)) * 0.33
        a, b = d * (R - 1.0) + UP * (y - 2.0), d * (R + 0.1) + UP * y
        f.quad(a - s, a + s, b + s, b - s, "FortB", True)
        f.tri(a - s, b - s, d * (R - 1.0) - s + UP * y, "FortB", True); f.tri(a + s, b + s, d * (R - 1.0) + s + UP * y, "FortB", True)
    f.lathe([(R - 1.1, y - 0.1), (R + 0.3, y), (R + 0.35, y + 0.5), (R, y + 0.6), (R, y + 1.6), (R - 1.2, y + 1.6), (R - 1.3, y + 0.7), (0.1, y + 0.7)], 24, lambda i, j: ("FortC", "Inlay", "FortC", "Fort", "FortC", "FortB", "FortB")[i], caps=False, turn=0.13)
    for i in range(n):
        u = i / n * TAU
        w = pi / n * 0.56
        q = lambda x, e, z: vec(sin(u + x * w) * mix(R - 1.25, R + 0.06, z), y + e, -cos(u + x * w) * mix(R - 1.25, R + 0.06, z))
        body(f, [[q(-1, e, 1), q(-1, e, 0), q(1, e, 0), q(1, e, 1)] for e in (1.6, 1.6 + h)], paint, caps=False)
        body(f, [[q(-k, e, 0.5 + 0.5 * z), q(-k, e, 0.5 - 0.5 * z), q(k, e, 0.5 - 0.5 * z), q(k, e, 0.5 + 0.5 * z)] for e, k, z in ((1.6 + h, 1.12, 1.2), (1.95 + h, 1.12, 1.2), (2.7 + h, 0.12, 0.1))], lambda i, j: "FortC" if i == 0 else "FortD")


def cone(f, R, y, h, n=16, flare=1.1, paint=("Roof", "RoofB")):
    """черепичная крыша: ряды чешуи"""
    k = 7
    rows = []
    for i in range(k):
        t0, t1 = i / k, (i + 1) / k
        q = lambda t: (R + flare) * (1 - t) ** 1.18 + 0.12
        rows += [[vec(cos(a) * (q(t0) + 0.2), y + h * t0 - 0.15, sin(a) * (q(t0) + 0.2)) for a in (j / n * TAU for j in range(n))], [vec(cos(a) * q(t1), y + h * t1, sin(a) * q(t1)) for a in (j / n * TAU for j in range(n))]]
    body(f, rows, lambda i, j: paint[(i // 2 + j) % 2] if i % 2 == 0 else paint[1])
    f.lathe([(0.35, y + h - 0.3), (0.7, y + h + 0.2), (0.3, y + h + 0.7), (0.62, y + h + 1.5), (0.05, y + h + 3.6)], 8, "Inlay")
    f.lathe([(R + flare + 0.25, y - 0.5), (R + flare + 0.35, y - 0.1), (R + flare, y)], n, "Inlay", caps=False)


f, r = form(GATE, "forttower1", reach=5.0), random.Random(11)          # большая башня: две у моря, две у ворот. Середина в центре башни
f.lathe([(10.4, -8), (10.2, 0.6), (9.9, 2.4), (8.9, 3.0), (8.4, 3.05)], 24, lambda i, j: "FortD" if i < 2 else "FortC", caps=False)
drum(f, r, 12, 8.7, 8.0, 18, 1.95, y0=3.0)
for y in (8.2, 17.8):
    f.lathe([(8.85, y), (9.1, y + 0.1), (9.0, y + 1.1), (8.7, y + 1.2)], 24, "Plate", caps=False)
    for i in range(-5, 6):
        u = i / 24 * TAU
        bolt(f, vec(sin(u) * 9.1, y + 0.6, -cos(u) * 9.1), 0.26)
for u in (-0.95, 0.95):
    window(f, 8.3, 11.2, u, 0.8, 3.6); window(f, 8.2, 20.6, u, 0.8, 3.4)
crown_ring(f, 9.8, 27.4, 12)
drum(f, r, 6, 5.7, 5.5, 14, 1.8, y0=28.0)
for i in range(6):
    window(f, 5.55, 32.0, i / 6 * TAU, 0.8, 3.4)
cone(f, 5.8, 39.0, 13.5)

f, r = form(GATE, "forttower2", reach=4.5), random.Random(12)          # бастион в стене: на нём пушка
f.lathe([(9.6, -8), (9.4, 0.6), (9.1, 2.2), (8.2, 2.8), (7.8, 2.85)], 24, lambda i, j: "FortD" if i < 2 else "FortC", caps=False)
drum(f, r, 7, 8.0, 7.5, 17, 1.95, y0=2.8)
f.lathe([(8.2, 9.2), (8.45, 9.3), (8.4, 10.3), (8.1, 10.4)], 24, "Plate", caps=False)
for i in range(-5, 6):
    u = i / 24 * TAU
    bolt(f, vec(sin(u) * 8.45, 9.8, -cos(u) * 8.45), 0.24)
for u in (-0.8, 0.8):
    window(f, 7.85, 5.2, u, 0.7, 3.0)
crown_ring(f, 9.2, 17.4, 11)

f, r = form(GATE, "fortgate1", reach=4.0), random.Random(13)           # ворота на юге: арка с поднятой решёткой, над ней щит со знаком игры
P = lambda x, y, h: vec(x, y, -h)
hole = lambda y0, y1: 0 if max(0, y0 - 9.6) >= 8.3 else math.sqrt(max(0, 8.1 ** 2 - max(0, y0 - 9.6) ** 2))
course(f, P, -15, 15, [i * 1.55 for i in range(16)], 2.7, r, STONE, 0.05, hole)
f.quad(vec(-15, 0, 0), vec(-15, 24, 0), vec(-7.4, 24, 0), vec(-7.4, 0, 0), "Mortar"); f.quad(vec(7.4, 0, 0), vec(7.4, 24, 0), vec(15, 24, 0), vec(15, 0, 0), "Mortar"); f.quad(vec(-7.4, 17.4, 0), vec(-7.4, 24, 0), vec(7.4, 24, 0), vec(7.4, 17.4, 0), "Mortar")
fill(f, 7.2, 9.6, 7.5, 17.5, lambda x, y: vec(x, y, 0), 13)
arch(f, 7.2, 9.6, r, 9.0, back=None, n=13, thick=1.7, out=0.9, P=lambda x, y, d: vec(x, y, d))
f.quad(vec(-15, -8, 9), vec(-7.2, -8, 9), vec(-7.2, 24, 9), vec(-15, 24, 9), "FortD"); f.quad(vec(7.2, -8, 9), vec(15, -8, 9), vec(15, 24, 9), vec(7.2, 24, 9), "FortD"); f.quad(vec(-7.2, 16.8, 9), vec(7.2, 16.8, 9), vec(7.2, 24, 9), vec(-7.2, 24, 9), "FortD")
f.quad(vec(-15, 24, 0), vec(-15, 24, 9), vec(15, 24, 9), vec(15, 24, 0), "FortB", True)
for i in range(7):                                          # решётка поднята, видны зубья
    x = (i - 3) * 2.0
    top = 9.6 + math.sqrt(max(0, 7.2 ** 2 - x * x))
    f.beam((x, 11.4, 3.2), (x, top + 0.3, 3.2), 0.42, "Plate")
    body(f, [[vec(x + a * k, y, 3.2 + b * k) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, k in ((11.4, 0.34), (10.2, 0.03))], "Inlay")
for y in (12.4, 14.2):
    w = math.sqrt(7.2 ** 2 - (y - 9.6) ** 2)
    f.beam((-w, y, 3.2), (w, y, 3.2), 0.4, "PlateB")
f.box((0, 24.3, -0.3), (31, 0.9, 2.2), "FortC", cut=0.2); f.box((0, 23.5, -0.2), (30.4, 0.5, 1.4), "Inlay")
for i in range(6):
    x = -12.5 + i * 5
    if abs(x) > 3:
        f.box((x, 26.3, 0.0), (2.9, 3.2, 1.7), ("Fort", "FortB")[i % 2], cut=0.1); f.box((x, 28.0, 0.0), (3.3, 0.45, 2.1), "FortC", cut=0.1)
c = vec(0, 23.3, -1.3)                                      # щит
edge = [(-4.4, 4.4), (0, 5.3), (4.4, 4.4), (4.6, 0.6), (3.3, -2.9), (0, -5.3), (-3.3, -2.9), (-4.6, 0.6)]
body(f, [[c + vec(x * k, y * k, -e) for x, y in edge[::-1]] for k, e in ((1.08, -1.0), (1.08, 0.35), (0.96, 0.55), (0.92, 0.3), (0.2, 0.42))], lambda i, j: ("Plate", "Inlay", "Inlay", "Cloth")[i])
stamp(f, lambda u, v: c + vec((u - 0.5) * 9, (v - 0.5) * 9, -0.42), 0.5, 0.53, (0.4, 0.4), 1, 1, 0.06, both=True)
for s in (-1, 1):                                           # фонари у арки
    f.tube([(s * 9.9, 11.4, 0), (s * 9.9, 12.2, -1.7), (s * 9.9, 11.6, -2.4)], 0.17, 5, "Plate")
    f.lathe([(0.15, 0), (0.62, 0.25), (0.72, 1.6), (0.35, 2.1), (0.08, 2.7)], 6, lambda i, j: "Glow" if i == 1 else "Inlay", at=(s * 9.9, 8.9, -2.4))


def house(f, r, at, size, roof, turn=0.0, lit=0.55):
    """дом за стеной: каменный низ, сверху балки, острая крыша, окна горят"""
    m = rot(0, turn, 0)
    at = vec(*at)
    w, h, d = size
    B = lambda x, y, z: at + m @ vec(x, y, z)
    body(f, [[B(x * w / 2, y, z * d / 2) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (0, h * 0.55, h)], lambda i, j: "FortB" if i == 0 else "Cream", caps=False)
    f.beam(B(-w / 2 - 0.2, h * 0.55, -d / 2 - 0.1), B(w / 2 + 0.2, h * 0.55, -d / 2 - 0.1), 0.6, "Dark", h=0.7)
    for i in range(5):
        x = mix(-w / 2, w / 2, i / 4)
        f.beam(B(x, h * 0.55, -d / 2 - 0.08), B(x, h, -d / 2 - 0.08), 0.42, "Dark")
        if i < 4:
            f.beam(B(x, h * 0.56, -d / 2 - 0.05), B(x + w / 4, h, -d / 2 - 0.05), 0.3, "Dark")
    n = 5                                                   # крыша рядами черепицы, конёк вдоль X
    for s in (-1, 1):
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            q = lambda t, x, e: B(x * (w / 2 + 0.9), h - 0.4 + roof * t + e, s * (d / 2 + 1.0) * (1 - t))
            for j in range(6):
                x0, x1 = -1 + j / 3, -1 + (j + 1) / 3
                g = (q(t0, x0, 0.3), q(t0, x1, 0.3), q(t1, x1, 0), q(t1, x0, 0))
                f.quad(*g, ("Roof", "RoofB")[(i + j) % 2], True)
                f.quad(q(t0, x0, 0.3), q(t0, x1, 0.3), q(t0, x1, -0.3), q(t0, x0, -0.3), "RoofB", True)
    for s in (-1, 1):                                       # щипцы
        f.tri(B(s * w / 2, h, -d / 2), B(s * w / 2, h, d / 2), B(s * w / 2, h + roof - 0.6, 0), "Cream", True)
        f.beam(B(s * (w / 2 + 0.9), h - 0.4, -d / 2 - 1.0), B(s * (w / 2 + 0.9), h - 0.4 + roof, 0), 0.4, "Dark"); f.beam(B(s * (w / 2 + 0.9), h - 0.4, d / 2 + 1.0), B(s * (w / 2 + 0.9), h - 0.4 + roof, 0), 0.4, "Dark")
    for y, k in ((h * 0.66, 3), (h * 0.24, 2)):
        for i in range(k):
            x = mix(-w / 2, w / 2, (i + 0.5) / k)
            on = r.random() < lit
            f.box(B(x, y + 1.1, -d / 2 - 0.15), (1.5, 2.2, 0.3), "Glow" if on else "Deep", m); f.box(B(x, y - 0.1, -d / 2 - 0.3), (2.1, 0.3, 0.7), "Dark", m)
            f.box(B(x, y + 1.1, -d / 2 - 0.32), (0.16, 2.2, 0.1), "Dark", m); f.box(B(x, y + 1.1, -d / 2 - 0.32), (1.5, 0.16, 0.1), "Dark", m)
    f.box(B(w * 0.3, h + roof * 0.8, d * 0.14), (1.7, roof * 0.9, 1.7), "FortD", m); f.box(B(w * 0.3, h + roof * 1.28, d * 0.14), (2.2, 0.5, 2.2), "FortC", m)


f, r = form(YARD, "fortkeep1", reach=6.0), random.Random(21)           # цитадель за стеной: дома и острая башня
body(f, [[vec(x * 15 * k, y, z * 7 * k + 1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, k in ((-9, 1.05), (13, 1.0))], "FortB")
house(f, r, (-7.5, 13, 0), (12, 11, 10), 8, 0.05)
house(f, r, (6.5, 13, 1), (11, 16, 10), 9, -0.06)
o = (0.2, 0, 4)
g = Form("_")
drum(g, r, 14, 4.2, 3.9, 12, 2.6, y0=6)
g.lathe([(4.6, 42.3), (5.0, 42.8), (4.9, 43.4), (4.2, 43.6)], 14, "Inlay", caps=False)
for i in range(5):
    window(g, 3.85, 37.0, (i - 2) / 6 * TAU, 0.75, 3.6)
window(g, 4.0, 27, 0.2, 0.7, 3.0)
cone(g, 4.3, 43.2, 13, 12)
f.join(g, at=o)

f, r = form(YARD, "fortlight1", reach=6.0), random.Random(22)          # маяк. y = 0 это вода
f.lathe([(17, -4), (15, 1), (12.5, 5), (11.8, 9), (9, 10.5), (0.1, 10.8)], 13, lambda i, j: ("ReefB", "Reef", "ReefB", "Reef", "Weed")[i], caps=False, wob=lambda a, i: 1 + 0.12 * sin(a * 3 + i * 1.7) + 0.08 * sin(a * 7 + i))
rows = []
for i in range(13):
    t = i / 12
    rows.append((5.6 - 2.2 * t ** 0.8, 10 + 44 * t))
f.lathe(rows, 18, lambda i, j: "Cream" if (i // 2) % 2 else "Cloth", caps=False)
for y, R in ((22, 5.0), (36, 4.3)):
    window(f, R - 0.35, y, 0.1, 0.8, 3.4)
f.lathe([(3.6, 53), (5.6, 54.2), (5.7, 55), (3.2, 55)], 18, lambda i, j: "Inlay" if i == 1 else "FortC", caps=False)
for i in range(12):
    a = i / 12 * TAU
    f.beam((cos(a) * 5.4, 55, sin(a) * 5.4), (cos(a) * 5.4, 57, sin(a) * 5.4), 0.18, "Plate")
f.lathe([(5.3, 57), (5.5, 57.1), (5.3, 57.25)], 18, "Plate", caps=False)
f.lathe([(2.7, 55), (2.7, 60.5)], 10, "Glow", caps=False)
for i in range(6):
    a = i / 6 * TAU
    f.beam((cos(a) * 2.85, 55, sin(a) * 2.85), (cos(a) * 2.85, 60.5, sin(a) * 2.85), 0.24, "Plate")
f.lathe([(3.9, 60.4), (3.7, 61.0), (2.4, 63), (0.5, 64.6), (0.35, 66), (0.05, 68)], 12, lambda i, j: "Inlay" if i in (0, 4) else ("Roof", "RoofB")[j % 2])


# ------------------------------------------------------------- скалы под крепостью и кости левиафана
nz, nz2 = noise(31), noise(32)


def skirt(x, y, z):
    """обрыв вокруг острова. Сектор 45 градусов, узор повторяется, поэтому куски сходятся"""
    a, q = np.arctan2(x, z), np.sqrt(x * x + z * z)
    c, s = np.cos(a * 8), np.sin(a * 8)
    c2, s2 = np.cos(a * 24), np.sin(a * 24)
    edge = 93 - 0.45 * np.clip(y + 2, -12, 3) + 3.6 * nz(c * 1.7 + 50, y / 7 + 50, s * 1.7 + 50) + 1.8 * nz2(c2 * 1.6 + 50, y / 4 + 50, s2 * 1.6 + 50)
    top = y + 1.1 + 1.0 * nz2(c * 3 + 50, q / 6 + 50, s * 3 + 50) - 2.0 * np.clip((q - 90) / 6, 0, 1) * nz(c2 + 50, 50 + 0 * y, s2 + 50)
    d = -smin(-(q - edge), -top, 1.2)
    for k, (da, dq, R) in enumerate(((0.21, 101, 3.8), (-0.12, 104, 2.6), (0.03, 99.5, 3.2), (-0.3, 100, 3.0))):       # валуны в прибое
        px, pz = np.sin(da) * dq, np.cos(da) * dq
        d = smin(d, np.sqrt((x - px) ** 2 + ((y + 7.4) * 1.1) ** 2 + (z - pz) ** 2) - R * (1 + 0.25 * nz(x / 3 + 50, y / 3 + 50, z / 3 + 50)), 1.0)
    return np.maximum(d, 84 - q)


f = form(REEF, "fortrock1", reach=5, dim=0.9)
pts, faces = melt(skirt, (-42, -11, 74), (42, 4, 109), 2.0, 1)
for q in faces:
    p = [pts[i] for i in q]
    m = sum(p) / 4
    a = math.atan2(m[0], m[2])
    if abs(a) > TAU / 16 + 0.012 or m[1] < -10 or np.hypot(m[0], m[2]) < 85.5:
        continue
    n = unit(np.cross(p[1] - p[0], p[2] - p[0]) + np.cross(p[2] - p[0], p[3] - p[0]))
    paint = "Weed" if m[1] > -3 and n[1] > 0.86 and nz(m[0] / 5 + 50, 50.0, m[2] / 5 + 50) > -0.1 else "Weed" if m[1] < -6.2 and n[1] > 0.4 else ("Reef", "ReefB")[int((m[1] + 20) / 2.6) % 2]
    f.quad(*(p - vec(0, 0, 90) for p in p), paint)          # начало модели на радиусе 90


def bone(f, path, rad, n=8, seed=1):
    r = random.Random(seed)
    k = len(path)
    wob = [r.uniform(-0.08, 0.08) for _ in range(k)]
    f.tube(path, lambda t: rad(t) * (1 + wob[min(k - 1, int(t * (k - 1) + 0.5))]), n, lambda i, j: "Skel" if (i + j // 3) % 3 else "SkelB", flat=0.72)


f = form(REEF, "fortrib1", reach=6)                         # ребро: из скалы наружу, вверх и к середине. Начало на радиусе 96, y = 0 пол
way = lambda t: vec(1.6 * sin(t * 5), -8 + 74 * sin(min(1.0, t * 1.02) * pi * 0.56) * 0.98 - 0, 9 * sin(t * pi * 0.9) - 40 * t ** 2.6)
bone(f, [way(i / 20) for i in range(21)], lambda t: 3.0 * (1 - t) ** 0.6 * (1 + 0.25 * math.exp(-t * 9)) + 0.18, 9, 4)
for i, t in enumerate((0.2, 0.42, 0.6)):                    # трещины и ракушки
    p = way(t)
    f.ball(p + vec(0, 0, -2.2 * (1 - t) - 0.4), 0.6, "Weed", 1, 0.2, i)

f = form(REEF, "fortspine1", reach=3)                       # позвонок: торчит из воды
f.lathe([(2.6, -3.2), (3.4, -2.6), (2.5, 0), (3.4, 2.6), (2.6, 3.2)], 10, lambda i, j: "Skel" if i in (0, 3) else "SkelB")
f.v = [(x, z, y) for x, y, z in f.v]; f.f = [(a, c, b, q) for a, b, c, q in f.f]; f.ids = {v: i for i, v in enumerate(f.v)}
f.tube([(0, 1.5, 0), (0, 6, 0.6), (0, 11, 2.4)], [1.5, 1.0, 0.2], 6, "Skel", flat=0.5)
for s in (-1, 1):
    f.tube([(s * 1.8, 0.5, 0), (s * 5, 1.6, 0.3), (s * 8.4, 0.4, 1.4)], [1.2, 0.8, 0.15], 6, "SkelB", flat=0.6)


def beast(x, y, z):
    """череп морского змея: длинная морда к -Z, глазницы, ноздри, гребень. y = 0 вода"""
    ax = np.abs(x)
    brain = np.sqrt((x / 13) ** 2 + ((y - 19) / 11.5) ** 2 + ((z - 10) / 15) ** 2) * 12 - 12
    t = np.clip((z + 34) / 40, 0, 1)
    snout = np.sqrt((x / (5.4 + 5.0 * t)) ** 2 + ((y - 15 - 3 * t) / (4.0 + 4.0 * t)) ** 2 + (np.maximum(0, np.abs(z + 14) - 19) / 5) ** 2) * 6 - 6
    d = smin(brain, snout, 4)
    brow = np.sqrt((ax - 9.4) ** 2 + ((y - 25) * 1.5) ** 2 + ((z + 1) * 0.55) ** 2) - 4.4
    d = smin(d, brow, 2.5)
    cheek = np.sqrt(((ax - 10.8) * 1.3) ** 2 + ((y - 13) * 1.1) ** 2 + ((z - 6) * 0.5) ** 2) - 4.4
    d = smin(d, cheek, 2)
    eye = np.sqrt(((ax - 11.2) / 6.2) ** 2 + ((y - 19.6) / 4.7) ** 2 + ((z + 1.5) / 5.6) ** 2) * 5 - 5
    d = -smin(-d, eye, 1.0)
    nose = np.sqrt(((ax - 2.6) / 1.8) ** 2 + ((y - 19.4) / 2.2) ** 2 + ((z + 30) / 3.4) ** 2) * 2 - 2
    d = -smin(-d, nose, 0.8)
    fen = np.sqrt(((ax - 9) / 3) ** 2 + ((y - 24) / 6) ** 2 + ((z - 14) / 6) ** 2) * 4 - 4
    d = -smin(-d, fen, 1.0)
    under = np.sqrt((x / 8) ** 2 + ((y - 7) / 6) ** 2 + ((z + 6) / 26) ** 2) * 7 - 7
    d = -smin(-d, under, 1.2)
    jaw = np.maximum(np.abs(np.sqrt((x / 9.5) ** 2 + (np.maximum(0, -(z + 12)) / 21) ** 2) - 1) * 9 - 1.7, np.abs(y - 1.2 - 0.10 * (z + 30)) - 2.6)
    jaw = np.maximum(jaw, z - 12)
    d = np.minimum(d, jaw - 0.4)
    return d + 0.5 * nz(x / 4 + 50, y / 4 + 50, z / 4 + 50) + 0.25 * np.abs(nz2(x / 2 + 50, y / 2 + 50, z / 2 + 50))


f = form(REEF, "fortskull1", reach=8)
pts, faces = melt(beast, (-19, -4, -40), (19, 34, 29), 1.55, 1)
for q in faces:
    p = [pts[i] for i in q]
    m = sum(p) / 4
    a, b, c = abs(m[0]), m[1], m[2]
    hole = ((a - 11.2) / 5.4) ** 2 + ((b - 19.6) / 4.0) ** 2 + ((c + 1.5) / 4.8) ** 2 < 1.0 or ((a - 2.6) / 1.7) ** 2 + ((b - 19.4) / 2) ** 2 + ((c + 30) / 3.2) ** 2 < 1.1
    f.quad(*p, "Gum" if hole else "Weed" if b < 1.4 else ("Skel", "Skel", "SkelB")[int((b + c * 0.6 + 60) / 3) % 3])
for s in (-1, 1):
    for i in range(9):                                      # зубы сверху и снизу
        z = -33 + i * 3.7
        w = 5.0 + 4.2 * clamp((z + 34) / 40) - (2.2 if i == 0 else 0)
        l = (4.6, 6.2, 4.0, 5.4, 3.6, 4.4, 3.2, 3.4, 2.4)[i]
        y = 12.0 + 2.0 * clamp((z + 34) / 40)
        f.tube([(s * w, y + 1.6, z), (s * (w + 0.5), y - l * 0.5, z - 0.5), (s * (w + 0.1), y - l, z - 1.4)], [0.95, 0.75, 0.05], 5, "Cream")
        jx = 9.5 * math.sqrt(max(0, 1 - (max(0, -(z + 12)) / 21) ** 2))
        if i % 2 and jx > 1:
            jy = 1.2 + 0.1 * (z + 30)
            f.tube([(s * jx, jy + 1.8, z), (s * (jx + 0.4), jy + 4.0, z - 0.3), (s * jx, jy + 6.0, z - 1.0)], [0.85, 0.65, 0.05], 5, "Cream")
    f.tube([(s * 8, 27, 8), (s * 13, 33, 15), (s * 15.5, 41, 25), (s * 13, 50, 33)], [3.0, 2.4, 1.5, 0.15], 8, lambda i, j: "SkelB" if i % 2 else "Skel")   # рога
    f.tube([(s * 11, 22, 14), (s * 17, 23, 22), (s * 21, 27, 31)], [2.0, 1.3, 0.1], 7, "SkelB")
for i in range(5):                                          # гребень
    z = -20 + i * 8
    y = 21.5 + 9.5 * clamp((z + 24) / 30)
    f.tube([(0, y - 1.5, z), (0, y + 3.2, z + 1.2), (0, y + 5.4 + i * 0.4, z + 4)], [1.7, 1.0, 0.1], 5, "Skel", flat=0.5)


# ------------------------------------------------------------- вещи на площади
f = form(ARMS, "brazier1", reach=2.0)                       # жаровня: каменный столб, железная чаша, угли
body(f, [[vec(cos(a) * k, y, sin(a) * k) for a in (i / 8 * TAU + TAU / 16 for i in range(8))] for y, k in ((-0.3, 1.75), (0.7, 1.7), (0.95, 1.3), (2.9, 1.05), (3.15, 1.4), (3.5, 1.4))], lambda i, j: ("FortD", "FortC", "Fort" if j % 2 else "FortB", "FortC", "Inlay")[i])
f.lathe([(0.6, 3.5), (1.1, 3.8), (1.95, 4.7), (2.15, 5.3), (1.95, 5.3), (1.6, 4.9), (0.1, 4.9)], 12, lambda i, j: ("PlateB", "Plate", "Plate", "Inlay", "PlateB", "Flame")[i], caps=False)
for i in range(6):
    a = i / 6 * TAU
    p = vec(cos(a), 0, sin(a))
    f.tube([p * 1.2 + UP * 3.7, p * 2.35 + UP * 4.6, p * 2.6 + UP * 6.1], [0.16, 0.2, 0.05], 4, "Plate")
    f.ball(p * 0.9 + UP * 5.0, 0.6, "Gum" if i % 2 else "Flame", 0)


def tongue(f, at, h, w, bend, paint, turn):
    n, rows = 7, []
    for i in range(n):
        t = i / (n - 1)
        R = w * (sin(clamp(t * 0.86 + 0.16) * pi) ** 0.8) * (1 - t * 0.45) + 0.01
        c = vec(*at) + vec(cos(turn), 0, sin(turn)) * bend * sin(t * pi * 1.1) * t + UP * h * t
        rows.append([c + vec(cos(a) * R, 0, sin(a) * R) for a in (j / 7 * TAU + t * 1.4 for j in range(7))])
    body(f, rows, paint)


f = form(ARMS, "fortflame1", reach=0.5, dim=0.0)                # пламя: игра качает его и меняет цвет
for i in range(5):
    a = i / 5 * TAU
    tongue(f, (cos(a) * 0.75, 0, sin(a) * 0.75), (2.7, 3.4, 2.4, 3.1, 2.2)[i], 0.62, 0.7, "Cream", a + 1)
tongue(f, (0, 0, 0), 5.0, 1.1, 0.5, "Cream", 0.4)

f = form(ARMS, "cannon1", reach=1.6)                        # пушка смотрит в -Z
f.lathe([(0.12, 0), (0.5, 0.15), (0.62, 0.55), (1.12, 0.8), (1.2, 1.3), (1.02, 1.5), (0.98, 3.2), (1.12, 3.3), (1.12, 3.7), (0.92, 3.8), (0.78, 7.2), (1.05, 7.5), (1.08, 8.1), (0.72, 8.15), (0.6, 7.2)], 12, lambda i, j: "Inlay" if i in (3, 7, 11) else "PlateB" if i == 13 else "Plate", caps=False)
m = rot(-pi / 2 + 0.1, 0, 0)
f.v = [tuple(m @ vec(x, y - 3.4, z) + vec(0, 2.5, 0)) for x, y, z in f.v]
f.ids = {v: i for i, v in enumerate(f.v)}
for s in (-1, 1):
    body(f, [[vec(s * 1.45 + e, y, z) for y, z in ((0.7, -2.0), (2.5, -1.6), (2.5, 0.2), (1.9, 0.6), (1.9, 1.6), (1.3, 2.0), (1.3, 3.0), (0.7, 3.2))] for e in (-0.28, 0.28)], "Wood")
    for z in (-1.2, 2.2):
        body(f, [[vec(s * 1.95 + e, 0.85 + cos(a) * k, z + sin(a) * k) for a in (i / 12 * TAU for i in range(12))] for e, k in ((-0.22, 0.85), (0.22, 0.85), (0.24, 0.6), (0.3, 0.3))], lambda i, j: ("Dark", "Plate", "Wood")[i])
f.box((0, 1.0, 0.6), (2.6, 0.5, 4.6), "WoodB", cut=0.1)
f.tube([(-2.2, 2.3, 0), (2.2, 2.3, 0)], 0.3, 7, "Plate")

f = form(ARMS, "balls1", reach=1.4)                         # пирамида ядер
for k, y in ((3, 0.75), (2, 1.85), (1, 2.95)):
    for i in range(k):
        for j in range(k):
            f.ball(((i - (k - 1) / 2) * 1.5, y, (j - (k - 1) / 2) * 1.5), 0.77, "PlateB" if (i + j) % 2 else "Plate", 1)
for x, z, a, b in ((0, -2.35, 5, 0.4), (0, 2.35, 5, 0.4), (-2.35, 0, 0.4, 5), (2.35, 0, 0.4, 5)):
    f.box((x, 0.25, z), (a, 0.6, b), "Wood", cut=0.08)

f = form(ARMS, "anchor1", reach=2.0)                        # якорь прислонён к стене: верх уходит в +Z
f.tube([(0, 0.6, 0), (0, 12, 0)], [0.85, 0.6], 8, "Plate")
arc = [vec(sin(a) * 5.0, 5.0 - cos(a) * 4.9, 0) for a in (mix(-1.35, 1.35, i / 12) for i in range(13))]
f.tube(arc, lambda t: 0.35 + 0.62 * sin(t * pi), 8, "Plate")
for s in (-1, 1):
    e = arc[-1 if s > 0 else 0]
    body(f, [[e + vec(s * x * 1.0, y, z) for x, z in ((-0.2, -0.9), (0.55, -0.9), (0.55, 0.9), (-0.2, 0.9))] for y in (-1.6, 0.4)], "PlateB")
    f.tri(e + vec(-s * 1.5, 0.4, 0), e + vec(s * 0.6, -1.4, 1.0), e + vec(s * 0.8, 2.0, 0), "Plate", True); f.tri(e + vec(-s * 1.5, 0.4, 0), e + vec(s * 0.6, -1.4, -1.0), e + vec(s * 0.8, 2.0, 0), "Plate", True)
f.beam((-3.6, 10.6, 0), (3.6, 10.6, 0), 0.75, "WoodB", h=0.9, cut=0.12)
for x in (-2.6, -1.0, 1.0, 2.6):
    f.beam((x, 10.6, -0.02), (x + 0.4, 10.6, -0.02), 0.9, "Inlay", h=1.05)
body(f, [[vec(cos(a) * k, 13.2 + sin(a) * k, z) for k, z in ((1.35, -0.2), (1.35, 0.2), (0.95, 0.2), (0.95, -0.2))] for a in (i / 12 * TAU for i in range(13))], "Inlay", caps=False, both=True)
for i in range(9):                                          # цепь свисает на пол
    t = i / 8
    c = vec(0.6 + 4.2 * t, 12.6 * (1 - t) ** 1.7 + 0.35, -0.9 - 1.4 * t)
    d = unit(vec(4.2, -12.6 * 1.7 * (1 - t) ** 0.7, -1.4))
    s = unit(np.cross(d, vec(0, 0, 1))) if i % 2 else vec(0, 0, 1)
    f.tube([c + d * cos(a) * 0.95 + s * sin(a) * 0.52 for a in (q / 8 * TAU for q in range(9))], 0.2, 4, "Plate", caps=False)

f = form(ARMS, "crest1", reach=2.0, dim=0.7)                # знамя со знаком игры: висит от y = 0 вниз
fn = lambda u, v: vec((u - 0.5) * 5.6, -v * (9.4 + 1.5 * abs(2 * u - 1)), -0.14 * sin(u * 9 + 1) * (0.3 + v) - 0.25 * sin(v * 5))
f.sheet(fn, 8, 9, lambda u, v: "Inlay" if u < 0.06 or u > 0.94 or v > 0.94 else "Aqua" if u < 0.17 or u > 0.83 or v > 0.88 or v < 0.05 else "Cloth" if int(v * 5) % 2 else "ClothB", us=(0, 1))
for e in (0.0, 0.94):
    f.sheet(lambda u, v, e=e: fn(e + u * 0.06, v) - vec(0, 0, 0.05), 1, 9, "Inlay")
stamp(f, lambda u, v: fn(u, 1 - v), 0.5, 0.56, (0.3, 0.17), 8, 9, 0.05, both=True)
for i in range(9):                                          # кисти
    p = fn((i + 0.5) / 9, 1)
    f.ball(p - UP * 0.25, 0.2, "Inlay", 0, sq=(1, 1.7, 1))

f = form(ARMS, "rack1", reach=1.6)                          # стойка с оружием: гарпуны, кирка, сабля, щит
for s in (-1, 1):
    f.beam((s * 2.6, -0.1, 0.5), (s * 2.6, 5.2, 0.1), 0.45, "Wood"); f.beam((s * 2.6, 0.2, -1.0), (s * 2.6, 0.2, 1.3), 0.5, "Dark"); f.beam((s * 2.6, 0.3, -0.8), (s * 2.6, 2.4, 0.3), 0.3, "WoodB")
for y in (1.4, 4.2):
    f.beam((-2.8, y, 0.1), (2.8, y, 0.1), 0.35, "WoodB", h=0.5)
for x, k in ((-1.9, 0), (-0.95, 1), (0.95, 0), (1.9, 2)):
    b, t = vec(x, 0.1, -0.7), vec(x * 0.96, 7.4 - k * 0.7, 0.1)
    d = unit(t - b)
    f.tube([b, t], 0.12, 5, "WoodC")
    if k == 1:                                              # кирка
        f.tube([t + vec(s, -0.45 * s * s, 0) * 1.3 for s in (-1, -0.5, 0, 0.5, 1)], lambda q: 0.05 + 0.24 * sin(q * pi), 5, "FortC")
    else:
        body(f, [[t + d * e + vec(cos(q) * w, 0, sin(q) * w * 0.35) for q in (i / 4 * TAU for i in range(4))] for e, w in ((-0.1, 0.16), (0.15, 0.46), (1.6, 0.02))], "FortC")
c = vec(0, 2.9, -0.45)
body(f, [[c + vec(cos(a) * k, sin(a) * k, -e) for a in (i / 14 * TAU for i in range(14))] for k, e in ((1.45, 0), (1.45, 0.2), (1.15, 0.32), (0.45, 0.4), (0.35, 0.65))], lambda i, j: ("Inlay", "Inlay", "Cloth" if j % 2 else "Aqua", "Inlay")[i])
