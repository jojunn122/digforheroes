"""Бисенто Hodrek: рисует его и пишет src/shared/BisentoMesh.luau. Sculta не нужна, только Python.
python3 tools/model/bisento.py            пишет сетку
Оси как в игре: Y вдоль древка (хват в нуле), -Z лезвие, X толщина. Единицы модели, в игре умножаются на рост героя.
Клинок задан кривыми EDGE (лезвие), HAMON (граница закалки) и SPINE (обух). По ним же строятся запасная модель в Titan и реликвия в Regalia: build.blade."""
import base64, math, os, struct

BUTT, TIP = 2.2609, 5.4     # пята и кончик клинка от хвата
BASE = 2.42                 # где клинок выходит из оправы
SHADES = [
    ("Lacquer", "2B1A20", "0D070A"), ("LacquerB", "3A222A", "140A0E"),
    ("Cord", "7A2338", "2E0A14"), ("CordB", "A33A50", "46121F"),
    ("Gold", "E9B24A", "6E4212"), ("GoldB", "C98F2C", "5A340E"),
    ("Steel", "93A3B3", "3F4B58"), ("SteelB", "76869A", "333D4B"), ("Groove", "4A5868", "1E2630"),
    ("Edge", "EDF3F7", "9AA8B6"),
]
P = {n: i for i, (n, _, _) in enumerate(SHADES)}


def spline(pts, y):
    """гладкая кривая z(y) через точки (y, z), монотонная по y"""
    if y <= pts[0][0]:
        return pts[0][1]
    for i in range(len(pts) - 1):
        (y0, a), (y1, b) = pts[i], pts[i + 1]
        if y <= y1:
            pa = pts[i - 1] if i else (2 * y0 - y1, a)
            pb = pts[i + 2] if i + 2 < len(pts) else (2 * y1 - y0, b)
            m0, m1 = (b - pa[1]) / (y1 - pa[0]), (pb[1] - a) / (pb[0] - y0)
            h = y1 - y0
            u = (y - y0) / h
            return (2 * u**3 - 3 * u**2 + 1) * a + (u**3 - 2 * u**2 + u) * h * m0 + (3 * u**2 - 2 * u**3) * b + (u**3 - u**2) * h * m1
    return pts[-1][1]


# лезвие: у пятки клинка уступ, дальше тяжёлый живот, к кончику уходит назад. Обух чуть вогнут и загибается за кончиком
EDGE = [(2.42, -0.2), (2.56, -0.3), (2.68, -0.6), (2.86, -0.74), (3.3, -0.86), (3.8, -0.95), (4.25, -0.92), (4.65, -0.72), (4.98, -0.36), (5.24, 0.1), (5.4, 0.62)]
SPINE = [(2.42, 0.22), (2.8, 0.21), (3.3, 0.17), (3.8, 0.16), (4.3, 0.21), (4.75, 0.33), (5.1, 0.48), (5.4, 0.64)]


def edge(y):
    return spline(EDGE, y)


def spine(y):
    return max(spline(SPINE, y), edge(y) + 0.012)


def hamon(y):
    """граница закалённой кромки: волны, как на настоящем клинке"""
    w = spine(y) - edge(y)
    wave = 0.035 * math.sin(y * 13) + 0.018 * math.sin(y * 29 + 1)
    return edge(y) + min(w * 0.62, 0.27 + 0.05 * math.sin((y - BASE) * 1.1) + wave) * min(1, w / 0.5)


class Piece:
    def __init__(self, finish):
        self.finish, self.v, self.f = finish, [], []

    def vert(self, x, y, z, shade):
        self.v.append((x, y, z, max(0, min(1, shade))))
        return len(self.v) - 1

    def tri(self, paint, a, b, c):
        if len({self.v[a][:3], self.v[b][:3], self.v[c][:3]}) == 3:
            self.f.append((P[paint], a, b, c))

    def quad(self, paint, a, b, c, d):
        self.tri(paint, a, b, c)
        self.tri(paint, a, c, d)

    def lathe(self, rows, n, paint, squash=(1, 1), turn=0.0, caps=True):
        """тело вращения. rows: (y, радиус, свет). paint: имя краски или функция (ряд, грань)"""
        rings = []
        for y, r, s in rows:
            ring = []
            for k in range(n):
                a = (k / n) * math.tau + turn
                ring.append(self.vert(math.cos(a) * r * squash[0], y, math.sin(a) * r * squash[1], s + 0.1 * math.cos(a - 0.6)))
            rings.append(ring)
        name = paint if callable(paint) else (lambda i, k: paint)
        for i in range(len(rings) - 1):
            for k in range(n):
                q = (k + 1) % n
                self.quad(name(i, k), rings[i][k], rings[i + 1][k], rings[i + 1][q], rings[i][q])
        if caps:
            for ring, (y, _, s), top in ((rings[0], rows[0], False), (rings[-1], rows[-1], True)):
                mid = self.vert(0, y, 0, s)
                for k in range(n):
                    q = (k + 1) % n
                    self.tri(name(0, k), mid, *((ring[q], ring[k]) if top else (ring[k], ring[q])))


def shaft():
    p = Piece("matte")
    # лакированное древко: тёмные и чуть светлее грани через одну
    p.lathe([(-1.98, 0.112, 0.5), (-1.0, 0.118, 0.78), (0.0, 0.12, 0.85), (1.0, 0.118, 0.8), (1.95, 0.115, 0.6)], 10, lambda i, k: "LacquerB" if k % 2 else "Lacquer")
    # шнур крест-накрест: ромбы, как на рукояти меча. Два хвата
    for lo, hi in ((-1.52, -0.52), (0.42, 1.34)):
        n = 10
        rows = [(lo + (hi - lo) * i / n, 0.152 + (0.006 if i % 2 else 0), 0.55 + 0.4 * (i % 2)) for i in range(n + 1)]
        p.lathe(rows, 8, lambda i, k: "CordB" if (i + k) % 4 == 0 or (i - k) % 4 == 0 else "Cord", caps=False)
    return p


def fittings():
    p = Piece("metal")
    # кольца по краям обмотки
    for y in (-1.56, -0.48, 0.38, 1.38):
        p.lathe([(y - 0.05, 0.14, 0.4), (y - 0.03, 0.18, 0.8), (y + 0.03, 0.18, 1), (y + 0.05, 0.14, 0.5)], 8, "Gold", caps=False)
    # пята: оправа, шар и шип
    p.lathe([(-1.84, 0.12, 0.5), (-1.86, 0.17, 0.95), (-1.96, 0.17, 0.8), (-1.98, 0.135, 0.5), (-2.02, 0.19, 0.95), (-2.1, 0.205, 0.8), (-2.18, 0.15, 0.55), (-BUTT, 0.03, 0.4)][::-1], 8, lambda i, k: "Gold" if i != 3 else "GoldB")
    # оправа клинка: раструб, широкий диск гарды и муфта
    p.lathe([(1.78, 0.12, 0.4), (1.8, 0.17, 0.95), (1.88, 0.17, 0.8), (1.9, 0.14, 0.5), (2.06, 0.165, 0.8), (2.14, 0.2, 0.95)], 8, lambda i, k: "GoldB" if i == 3 else "Gold")
    p.lathe([(2.14, 0.2, 0.35), (2.15, 0.36, 0.45), (2.18, 0.4, 0.95), (2.23, 0.4, 1), (2.26, 0.36, 0.85), (2.27, 0.2, 0.6)], 12, "Gold", squash=(0.62, 1.12))
    p.lathe([(2.24, 0.24, 0.5), (2.4, 0.235, 0.9), (2.5, 0.225, 1), (2.52, 0.16, 0.6)], 8, lambda i, k: "GoldB" if i == 0 else "Gold", squash=(0.52, 1.12), turn=math.pi / 8)
    return p


ROWS = 24
GRAIN = 12               # ступеней света у точки


def ys():
    # к пятке и к кончику ряды чаще: там кривая круче
    out = []
    for i in range(ROWS + 1):
        u = i / ROWS
        out.append(BASE + (TIP - BASE) * (u + 0.075 * math.sin(u * math.tau) * -1 * 0.9))
    return out


def blade():
    """body: тело клинка с долом, cut: закалённая кромка (загорается, когда герой копит силу)"""
    body, cut = Piece("metal"), Piece("edge")
    B, C = [], []
    for y in ys():
        e, h, s = edge(y), hamon(y), spine(y)
        w = s - e
        thin = min(1, w / 0.45)
        end = max(0, 1 - ((y - BASE) / (TIP - BASE)) ** 6)
        t = 0.068 * (0.35 + 0.65 * thin)       # половина толщины
        g0, g1 = s - w * 0.16, s - w * 0.29    # дол вдоль обуха
        deep = 0.022 * thin * (1 if 2.7 < y < 4.75 else 0)
        lit = 0.62 + 0.3 * (y - BASE) / (TIP - BASE)
        B.append([[body.vert(x * k, y, z, lit + d) for z, k, d in (
            (s, t * 0.55, 0.3), (s - 0.02 * thin, t, 0.12), (g0, t, 0.05), (g0 - 0.02 * thin, t - deep, -0.35), (g1 + 0.02 * thin, t - deep, -0.3), (g1, t, 0.0), (h, t * (0.86 * end + 0.14), 0.22))] for x in (1, -1)])
        C.append([cut.vert(t * (0.86 * end + 0.14), y, h, 0.8), cut.vert(-t * (0.86 * end + 0.14), y, h, 0.8), cut.vert(0.004, y, e, 1), cut.vert(-0.004, y, e, 1)])
    paints = ("Steel", "Steel", "SteelB", "Groove", "SteelB", "Steel")
    for i in range(len(B) - 1):
        for side in (0, 1):
            a, b = B[i][side], B[i + 1][side]
            for k in range(6):
                q = (a[k], a[k + 1], b[k + 1], b[k])
                body.quad(paints[k], *(q if side == 0 else q[::-1]))
        # обух
        a, b = B[i], B[i + 1]
        body.quad("Steel", a[1][0], a[0][0], b[0][0], b[1][0])
        a, b = C[i], C[i + 1]
        cut.quad("Edge", a[0], a[2], b[2], b[0])
        cut.quad("Edge", a[3], a[1], b[1], b[3])
        cut.quad("Edge", a[2], a[3], b[3], b[2])
    # низ клинка закрыт
    for k in range(6):
        body.quad("SteelB", B[0][1][k], B[0][1][k + 1], B[0][0][k + 1], B[0][0][k])
    return body, cut


def check(p):
    """нормали наружу: объём замкнутого тела должен быть больше нуля"""
    vol = 0
    for _, a, b, c in p.f:
        a, b, c = p.v[a], p.v[b], p.v[c]
        vol += (a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6
    return vol


def write(path):
    body, cut = blade()
    metal = fittings()
    print("volume", {n: round(check(q), 4) for n, q in (("shaft", shaft()), ("fittings", metal), ("blade", body), ("edge", cut))})
    base = len(metal.v)
    metal.v += body.v
    metal.f += [(p, a + base, b + base, c + base) for p, a, b, c in body.f]
    raw, lines, tris = b"", [], 0
    for p in (cut, shaft(), metal):
        lo = [min(v[i] for v in p.v) for i in range(3)]
        hi = [max(v[i] for v in p.v) for i in range(3)]
        mid, size = [(a + b) / 2 for a, b in zip(lo, hi)], [b - a for a, b in zip(lo, hi)]
        lines.append('\t{ joint = "bis", finish = "%s", at = { %.4f, %.4f, %.4f }, size = { %.4f, %.4f, %.4f }, verts = %d, faces = %d, from = %d },' % (p.finish, *mid, *size, len(p.v), len(p.f), len(raw)))
        for v in p.v:
            raw += struct.pack("<3HB", *(max(0, min(65535, round((v[i] - mid[i]) / (size[i] / 2) * 32767) + 32768)) for i in range(3)), round(v[3] * (GRAIN - 1)))
        for f in p.f:
            raw += struct.pack("<B3H", *f)
        tris += len(p.f)
    rows = []
    for i in range(11):
        y = BASE + (TIP - BASE) * i / 10
        rows.append("\t\t{ %.3f, %.3f, %.3f, %.3f }," % (y, edge(y), hamon(y), spine(y)))
    text = base64.b64encode(raw).decode()
    out = ["-- БИСЕНТО Hodrek. Файл пишет tools/model/bisento.py, руками не править.", "-- %d куска, %d треугольников. Собирает их MeshKit, на сустав bis надевает Titan." % (len(lines), tris), "return {", "build = {",
           "\tbutt = %.4f, tip = %.4f, base = %.4f, -- от хвата до пяты, до кончика и до начала клинка" % (BUTT, TIP, BASE),
           "\t-- профиль клинка снизу вверх: высота, лезвие, граница закалки, обух. По нему строятся запасная модель и реликвия", "\tblade = {", *rows, "\t},", "},", "grain = %d," % GRAIN, "-- краска: свет и тень", "paints = {"]
    out += ['\t{ "%s", "%s" }, -- %s' % (a, b, n) for n, a, b in SHADES]
    out += ["},", "pieces = {", *lines, "},", "data = [["]
    out += [text[i:i + 160] for i in range(0, len(text), 160)]
    out += ["]],", "}", ""]
    open(path, "w", encoding="utf-8").write("\n".join(out))
    print("wrote", path, tris, "triangles")


if __name__ == "__main__":
    write(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/shared/BisentoMesh.luau"))
