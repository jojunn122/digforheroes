"""Модели карты: пальмы, палатки, облака, корабль, дальние острова. Пишет src/shared/Map*Mesh.luau.
python3 tools/model/map_forms.py                       всё заново
python3 tools/model/map_forms.py only MapHallMesh       только эти файлы
python3 tools/model/map_forms.py look папка/имя.png palm tent     посмотреть модели, чьи имена начинаются так, файлы не трогать"""
import random, sys, subprocess, os, tempfile
from map_kit import *

PAINTS.update({
    "Bark": ("D9B383", "6B4426"), "BarkB": ("BE9263", "573520"), "Husk": ("8A5A30", "3A2212"),
    "Leaf": ("9BDC4A", "1B6B34"), "LeafB": ("6CC845", "13572F"), "LeafC": ("C4EA5E", "2F8537"), "Dry": ("DDB566", "7B5027"),
    "Fern": ("7FD052", "17603A"), "FernB": ("A9DE58", "23763C"), "Bloom": ("FF6A5E", "A81E3C"), "Pollen": ("FFE27A", "D08A22"),
    "Red": ("EE4A40", "7F1522"), "Cream": ("FFF4DC", "A98A6A"), "Navy": ("3E66B8", "16244F"),
    "Wood": ("C98F56", "56331B"), "WoodB": ("AE7643", "472A17"), "WoodC": ("DDA66C", "68401F"), "Dark": ("7C5030", "2E1A0F"),
    "Rope": ("EBD7AC", "8A6A40"), "Iron": ("6E7683", "23272F"), "Gold": ("FFD84A", "A8640F"), "GoldD": ("F0AE2C", "8A4A0C"),
    "Thatch": ("E8C878", "7E5626"), "ThatchB": ("D2AC5C", "6B4620"), "Ink": ("2C2C38", "0C0C14"), "Bone": ("FFF8EA", "B8A68E"),
    "Glow": ("FFF6B8", "FFD860"), "GemR": ("FF5468", "8E1030"), "GemG": ("4CF0A8", "0E7A58"), "GemB": ("5CB8FF", "1A3FA8"),
    "Cloud": ("FFFFFF", "8CA8D2"), "Stone": ("A59C90", "4A4550"), "StoneB": ("8D857C", "3D3944"), "Ash": ("6A625C", "221E20"),
})
ALL = {}


def form(file, name, **o):
    f = Form(name, **o)
    ALL.setdefault(file, []).append(f)
    return f


# ============================================================= ПАЛЬМЫ
TOPS = {}


def trunk(name, bend, tall, seed):
    f, r = form("MapPalmMesh", name, reach=2.5), random.Random(seed)
    n = 13
    way = lambda t: vec(bend[0] * t ** 1.9 + bend[2] * sin(t * pi) * 0.9, -0.8 + (tall + 0.8) * (t - 0.05 * abs(bend[0]) / 6 * t * t), bend[1] * t ** 1.7)
    rows, tone = [], []
    fat = lambda t: 0.62 - 0.26 * t + 0.62 * math.exp(-t * 11)
    for i in range(n):              # ствол из «чашек»: каждая расширяется кверху, следующая выходит из неё
        for t, k in ((i / n, 0.93), ((i + 0.86) / n, 1.17)):
            p, q = way(t), way(min(1, t + 0.02))
            d = unit(q - p) if t < 1 else unit(p - way(t - 0.02))
            x = unit(np.cross(d, vec(0, 0, 1))); z = np.cross(x, d)
            turn = i * 0.4
            rows.append([p + (x * cos(a) + z * sin(a)) * fat(t) * k * (1 + 0.05 * sin(a * 3 + i)) for a in (turn + j / 7 * TAU for j in range(7))])
    f.rows(rows, lambda i, j: "BarkB" if (i // 2 + j // 3) % 3 == 0 else "Bark", flip=True)
    for j in range(5):              # корни
        a = j / 5 * TAU + 0.3
        f.tube([vec(cos(a) * 0.7, 0.9, sin(a) * 0.7), vec(cos(a) * 1.35, 0.25, sin(a) * 1.35), vec(cos(a) * 2.0, -0.35, sin(a) * 2.0)], [0.34, 0.26, 0.1], 4, "BarkB")
    TOPS[name] = way(1.0)
    return way(1.0)


def frond(f, at, az, e0, long, droop, paint, stations=11, twist=0.0, wide=1.0, segs=9, rachis=True):
    """лист: жилка изгибается дугой, от неё в обе стороны узкие листочки, концы свисают"""
    d, side = vec(cos(az), 0, sin(az)), vec(-sin(az), 0, cos(az))
    pts, dirs, p = [np.array(at)], [], np.array(at)
    for i in range(24):
        t = i / 24
        e = e0 - droop * t ** 1.15
        g = unit(d * cos(e) + UP * sin(e) + side * twist * t)
        dirs.append(g)
        p = p + g * long / 24
        pts.append(p)
    way = lambda t: pts[min(23, int(t * 24))] + (pts[min(23, int(t * 24)) + 1] - pts[min(23, int(t * 24))]) * (min(1, t) * 24 - min(23, int(t * 24)))
    if rachis:
        f.tube([way(i / segs) for i in range(segs + 1)], lambda t: 0.13 * (1 - t) + 0.03, 3, "LeafC" if paint != "Dry" else "Dry", caps=False)
    for k in range(stations):
        t = 0.1 + 0.9 * (k + 0.3) / stations
        g = dirs[min(23, int(t * 24))]
        n = unit(np.cross(side, g)); n = n if n[1] > 0 or abs(n[1]) < 0.2 else -n
        n = np.cross(side, g) * (1 if np.cross(side, g)[1] >= 0 or e0 - droop * t < -1.2 else -1)
        w = 0.45 / stations * 1.15
        l = wide * 2.75 * (sin(clamp(0.18 + t * 0.86) * pi) ** 0.62) * (1 - 0.25 * t) + 0.25
        for s in (-1, 1):
            q = mix(0.35, 1.05, t)                          # к концу листочки смотрят вперёд
            u = unit(side * s * cos(q) + g * sin(q))
            b0, b1 = way(max(0, t - w)), way(min(1, t + w))
            m = (b0 + b1) / 2 + u * l * 0.52 + n * l * 0.13
            tip = (b0 + b1) / 2 + u * l * 0.98 - UP * l * 0.34 + g * l * 0.12
            h = g * 0.24 * wide * (11 / stations) ** 0.7
            f.quad(b0, b1, m + h, m - h, paint, True)
            f.tri(m - h, m + h, tip, paint, True)


def crown(name, at, seed, count=11, stations=11, low=False):
    f, r = form("MapPalmMesh", name, reach=4.0, dim=0.8), random.Random(seed)
    for i in range(count):
        ring = i % 3                                        # верхние торчат, средние дугой, нижние свисают
        az = i / count * TAU * 2 + r.uniform(-0.18, 0.18) + ring * 0.4
        e0 = (1.12, 0.66, 0.24)[ring] + r.uniform(-0.1, 0.1)
        frond(f, at + UP * 0.1, az, e0, r.uniform(7.6, 9.2) * (0.86, 1.0, 0.95)[ring], (1.5, 1.75, 1.55)[ring] + r.uniform(-0.15, 0.2), ("LeafC", "Leaf", "LeafB")[ring], stations, r.uniform(-0.25, 0.25), segs=4 if low else 8, rachis=not low)
    if not low:
        for i in range(3):
            frond(f, at - UP * 0.2, i * 2.2 + 0.7, -0.75, 5.2, 0.75, "Dry", 7, 0.1, 0.62, segs=4)
        for i in range(5):
            a = i / 5 * TAU
            f.ball(at + vec(cos(a) * 0.62, -0.5 - i % 2 * 0.3, sin(a) * 0.62), 0.46, "Husk", 1, sq=(1, 1.15, 1))
    f.ball(at + UP * 0.05, 0.5, "Fern", 0, sq=(1, 1.3, 1))


for i, (bend, tall, seed) in enumerate([((6.0, 0.6, -0.8), 16.5, 3), ((-3.4, 2.2, 1.0), 19.0, 5), ((8.6, -1.6, 0.9), 13.5, 8)], 1):
    top = trunk(f"palm{i}", bend, tall, seed)
    crown(f"crown{i}", top, seed + 20)
crown("crownlow", vec(0, 0, 0), 40, 8, 5, True)             # телефон и дальние острова


def blade(f, at, az, e0, long, droop, wide, paint, n=4, fold=0.22):
    """широкий лист: две половинки с жилкой посередине"""
    d, side = vec(cos(az), 0, sin(az)), vec(-sin(az), 0, cos(az))
    p, rows = vec(*at), []
    for i in range(n + 1):
        t = i / n
        e = e0 - droop * t
        g = d * cos(e) + UP * sin(e)
        w = wide * sin(clamp(0.12 + t * 0.88) * pi) ** 0.7
        up = unit(np.cross(side, g)); up = up if up[1] >= 0 else -up
        rows.append((p - side * w + up * w * fold * 2, p, p + side * w + up * w * fold * 2))
        p = p + g * long / n
    for a, b in zip(rows, rows[1:]):
        for j in (0, 1):
            f.quad(a[j], a[j + 1], b[j + 1], b[j], paint, True)


f, r = form("MapPalmMesh", "bush1", reach=2.0, dim=0.85), random.Random(2)
for i in range(15):
    blade(f, (r.uniform(-0.3, 0.3), 0, r.uniform(-0.3, 0.3)), i * 2.4, r.uniform(0.7, 1.35), r.uniform(2.6, 3.7), r.uniform(0.9, 1.7), r.uniform(0.46, 0.66), ("Fern", "FernB", "LeafB")[i % 3], 2)
for i in range(4):
    c = vec(cos(i * 1.7) * 1.2, 2.3 + i % 2 * 0.5, sin(i * 1.7) * 1.2)
    f.tube([(0, 0.6, 0), c * vec(0.6, 0.6, 0.6), c], 0.07, 3, "Fern")
    for j in range(5):
        blade(f, c, j / 5 * TAU, 0.6, 0.62, 0.8, 0.26, "Bloom", 1)
    f.ball(c + UP * 0.22, 0.13, "Pollen", 0)
f, r = form("MapPalmMesh", "bush2", reach=2.0, dim=0.85), random.Random(6)
for i in range(9):
    frond(f, vec(0, 0.1, 0), i * 2.4, r.uniform(0.75, 1.25), r.uniform(3.0, 4.2), r.uniform(1.2, 1.8), ("FernB", "Fern", "Leaf")[i % 3], 5, 0.1, 0.5, segs=3, rachis=False)
f, r = form("MapPalmMesh", "grass1", reach=1.0, dim=0.7), random.Random(9)
for i in range(9):
    a, l = i * 2.4, r.uniform(0.9, 1.9)
    o, d = vec(cos(a), 0, sin(a)) * r.uniform(0, 0.55), vec(cos(a * 1.3), 0, sin(a * 1.3))
    s = vec(-d[2], 0, d[0]) * 0.11
    m, t = o + d * l * 0.18 + UP * l * 0.6, o + d * l * 0.62 + UP * l
    f.quad(o - s, o + s, m + s * 0.8, m - s * 0.8, ("FernB", "Fern", "LeafC")[i % 3], True)
    f.tri(m - s * 0.8, m + s * 0.8, t, ("FernB", "Fern", "LeafC")[i % 3], True)


# ============================================================= ОБЛАКА: клубы на клубах, снизу плоские, сверху как цветная капуста
def cloud(name, seed, balls, step, file="MapSkyMesh"):
    f, r = form(file, name, reach=15, dim=0.85), random.Random(seed)
    f.soft = True
    puffs = [tuple(b) for b in balls]
    level = list(puffs)
    for n, k0, k1, out in ((10, 0.42, 0.62, 0.8), (5, 0.36, 0.52, 0.86)):     # на каждом клубе клубы поменьше, на тех ещё мельче
        nxt = []
        for bx, by, bz, br in level:
            for i in range(n):
                a, e = i * 2.4 + r.uniform(-0.4, 0.4), r.uniform(-0.05, 1.3)
                q = (bx + cos(a) * cos(e) * br * out, by + sin(e) * br * out, bz + sin(a) * cos(e) * br * out, br * r.uniform(k0, k1))
                if q[3] > step * 0.85:
                    nxt.append(q)
        puffs += nxt
        level = nxt
    n = noise(seed)

    def field(x, y, z):
        d = np.full(x.shape, 1e9)
        for bx, by, bz, br in puffs:
            d = np.minimum(d, np.sqrt((x - bx) ** 2 + (y - by) ** 2 + (z - bz) ** 2) - br)
        return -smin(-d, y - 2.0 * n(x / 12 + 50, 50 + 0 * y, z / 12 + 50), 4)        # плоское дно с мягким краем
    lo = [min(b[i] - b[3] for b in puffs) - 2 * step for i in range(3)]
    hi = [max(b[i] + b[3] for b in puffs) + 2 * step for i in range(3)]
    lo[1] = -3 * step
    pts, faces = melt(field, lo, hi, step, 0)
    top = pts[:, 1].max()
    for q in faces:
        f.quad(*(pts[i] for i in q), "Cloud")
    for p in pts:
        f.p(p, 0.45 + 0.62 * clamp(p[1] / top * 1.8) ** 0.7)


cloud("cloud1", 11, [(0, 16, 0, 20), (-27, 9, 4, 14), (25, 12, -3, 16), (47, 6, 2, 10), (-46, 5, 0, 9), (8, 36, 1, 14), (-10, 30, -4, 13)], 3.7)
cloud("cloud2", 23, [(0, 9, 0, 14), (-22, 6, 3, 11), (22, 8, 2, 12), (42, 4, -2, 9), (-42, 4, -3, 8), (57, 2, 0, 6)], 3.2)
cloud("cloud3", 37, [(0, 18, 0, 22), (12, 44, 0, 18), (4, 64, 2, 13), (-24, 12, -4, 15), (34, 12, 4, 16), (-42, 5, 2, 9), (54, 5, 0, 9)], 4.6, "MapSkiesMesh")
cloud("cloud4", 51, [(0, 5, 0, 9), (-13, 4, 2, 7), (14, 4, 0, 8), (26, 2, 0, 5)], 2.1, "MapSkiesMesh")

if __name__ == "__main__":
    sys.modules["map_forms"] = sys.modules["__main__"]  # лагерь, корабль и острова лежат отдельно: файл стал бы слишком длинным
    import map_camp, map_ship, map_wild, map_hueco, map_tavern, map_crypt, map_ink, map_fort, map_king, map_shrine
    if sys.argv[1:2] == ["look"]:
        exe = os.path.join(tempfile.mkdtemp(), "film")
        subprocess.run(["gcc", "-O3", "-march=native", "-fopenmp", "-w", "-o", exe, str(ROOT / "tools/film.c"), "-lm"], check=True)
        want = sys.argv[3:]
        look(sys.argv[2], [f for l in ALL.values() for f in l if not want or any(f.name.startswith(w) for w in want)], exe)
    else:
        tops = "-- верхушки пальм: вокруг них качается крона\ntops = { " + ", ".join(f"{k} = Vector3.new({v[0]:.3f}, {v[1]:.3f}, {v[2]:.3f})" for k, v in TOPS.items()) + " },"
        ABOUT = {"MapShrineMesh": "вход в данж под землёй", "MapMawMesh": "портал к мировому боссу в мире 2", "TolmMaskMesh": "именная маска Tolm на лице", "MapDreadMesh": "маска, рога и рёбра торговцев мира 2", "MapCryptMesh": "порт мира 2: зал страшной таверны, урна, куб, гроб", "MapCrownMesh": "порт мира 2: крыша таверны", "MapLordMesh": "порт мира 2: рогатый череп на крыше", "MapCultMesh": "порт мира 2: кузня и стол штурмана", "MapMaskMesh": "порт мира 2: лавка масок", "MapFaneMesh": "порт мира 2: храм и башня", "MapHuecoMesh": "мир 2: голые деревья, ворота, маска, рёбра, развалины", "MapPalaceMesh": "горизонт мира 2: дюны, дворец, месяц", "MapInkMesh": "шатёр мастера чернил", "MapPalmMesh": "пальмы, кусты, трава", "MapSkyMesh": "облака", "MapSkiesMesh": "облака", "MapCampMesh": "палатки, флаг, костёр", "MapLootMesh": "бочка, ящик, сундук, гора сокровищ", "MapTownMesh": "рыбацкая хижина, вышка, лодка, обломки", "MapShipMesh": "пиратский корабль", "MapIsleMesh": "дальний остров с водопадом", "MapIslesMesh": "остров-столб и остров-череп", "MapLandMesh": "горы и летающий остров для других миров", "MapWildMesh": "растения, кристаллы и камни миров 2-5", "MapHallMesh": "зал таверны в центре порта", "MapRoofMesh": "крыша таверны и праздничный колпак", "MapKrakenMesh": "кракен с якорем на крыше таверны", "MapStallMesh": "места NPC: кузня и стол карт", "MapShopMesh": "место торговца", "MapFortMesh": "стены и пол крепости мирового босса", "MapGateMesh": "башни и ворота крепости", "MapKeepMesh": "дома за стеной крепости и маяк", "MapKingMesh": "галеон Morrow: корпус и мачты", "MapSailMesh": "паруса галеона Morrow и пена за ним", "MapReefMesh": "скалы под крепостью и кости левиафана", "MapArmsMesh": "жаровня, пушка, якорь, знамя, оружие крепости"}
        for file, forms in ALL.items():
            if sys.argv[2:] and file not in sys.argv[2:]:
                continue
            save(file, ABOUT[file], forms, tops if file == "MapPalmMesh" else "soft = true, -- без граней: общая нормаль у всех соседей" if "Sk" in file else "")
