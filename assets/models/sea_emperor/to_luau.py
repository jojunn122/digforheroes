#!/usr/bin/env python3
"""Модель -> данные для игры: python3 to_luau.py

Берёт геометрию из sea_emperor_blender.py (Blender не нужен), режет её по суставам модели Hodrek
и пишет src/shared/HodrekMesh.luau. Собирает из этих данных детали src/shared/MeshKit.luau.
Числа скелета (BUILD) попадают в тот же файл, их читает Titan.luau.
"""
import ast, base64, math, struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "src/shared/HodrekMesh.luau"
U = 2 / 4.6      # таз модели на высоте таза игровой модели: 13 стадов -> 5.65
HINGE = 3.9      # ниже этой высоты плащ качается отдельно
LAP = 0.3        # нахлёст на шарнире, чтобы не было щели
GRAIN = 12       # ступеней от тени к свету у каждой краски

src = ast.parse((HERE / "sea_emperor_blender.py").read_text())
vals = {n.targets[0].id: ast.literal_eval(n.value) for n in src.body
        if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") in ("MESH", "PALETTE")}
MESH, PALETTE = vals["MESH"], vals["PALETTE"]

sub = lambda a, b: [p - q for p, q in zip(a, b)]
dot = lambda a, b: sum(p * q for p, q in zip(a, b))
cross = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
norm = lambda a: [p / math.sqrt(dot(a, a)) for p in a]
rig = lambda p: [-p[0], p[2], p[1]]       # Blender (вверх Z, лицо в -Y) -> Roblox (вверх Y, лицо в -Z)


def turn(a, b):
    """матрица, которая поворачивает направление a в b"""
    a, b = norm(a), norm(b)
    v, c = cross(a, b), dot(a, b)
    k = 1 / (1 + c)
    return [[v[0] * v[0] * k + c, v[0] * v[1] * k - v[2], v[0] * v[2] * k + v[1]],
            [v[1] * v[0] * k + v[2], v[1] * v[1] * k + c, v[1] * v[2] * k - v[0]],
            [v[2] * v[0] * k - v[1], v[2] * v[1] * k + v[0], v[2] * v[2] * k + c]]


FLAT = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
O = {k: v["origin"] for k, v in MESH.items()}
JOINTS = {}     # сустав: (точка в Blender, поворот, где эта точка стоит относительно сустава игры)
JOINTS["head"] = ((0, 0, 0), FLAT, (0, -4.6, 0))
JOINTS["torso"] = JOINTS["coat"] = ((0, 0, 0), FLAT, (0, -2.95, 0))
back = O["CoatEmblem"][1] + (O["CoatEmblem"][2] - HINGE) * 0.13
JOINTS["coatS"] = ((0, back, HINGE), FLAT, (0, 0, 0))
BUILD = {}
size = lambda a, b: math.dist(a, b) * U
for s, name in (("L", "Left"), ("R", "Right")):
    sh, el, wr = O[name + "UpperArm"], O[name + "LowerArm"], O[name + "Hand"]
    hip, knee, ankle = O[name + "UpperLeg"], O[name + "LowerLeg"], O[name + "Foot"]
    down = (0, -1, 0)
    JOINTS["arm" + s] = (sh, turn(rig(sub(el, sh)), down), (0, 0, 0))
    JOINTS["fore" + s] = (el, turn(rig(sub(wr, el)), down), (0, 0, 0))
    JOINTS["leg" + s] = (hip, turn(rig(sub(knee, hip)), down), (0, 0, 0))
    JOINTS["shin" + s] = (knee, turn(rig(sub(ankle, knee)), down), (0, 0, 0))
    JOINTS["foot" + s] = (ankle, FLAT, (0, 0, 0))
    JOINTS["coat" + s] = (O["CoatSleeve" + s], FLAT, (0, 0, 0))
    JOINTS["coatE" + s] = (sh, FLAT, (0, 0, 0))
    if s == "R":
        BUILD.update(shoulderX=-sh[0] * U, shoulderY=sh[2] * U - 2.95, shoulderZ=sh[1] * U, upper=size(sh, el), hipX=-hip[0] * U,
                     thigh=size(hip, knee), shin=size(knee, ankle), ankle=ankle[2] * U,
                     sleeve=[round(c, 3) for c in (-O["CoatSleeveR"][0] * U, O["CoatSleeveR"][2] * U - 2.95, O["CoatSleeveR"][1] * U)],
                     hinge=[0, round(HINGE * U - 2.95, 3), round(back * U, 3)])
JOINTS["bis"] = (O["TitanBisento"], None, (0, 0, 0))
HOME = {"Head": "head", "HeadAccessory": "head", "UpperTorso": "torso", "LowerTorso": "torso", "ChestStrap": "torso", "WaistSash": "torso",
        "CaptainCoat": "coat", "CoatEmblem": "coat", "CoatSleeveL": "coatL", "CoatSleeveR": "coatR", "TitanBisento": "bis", "TitanBisento_Gem": "bis"}
for s, name in (("L", "Left"), ("R", "Right")):
    HOME.update({name + "UpperArm": "arm" + s, name + "LowerArm": "fore" + s, name + "Hand": "fore" + s,
                 name + "UpperLeg": "leg" + s, name + "LowerLeg": "shin" + s, name + "Foot": "foot" + s})


def finish(part, paint):
    """чем покрыта деталь: от этого зависит материал в Roblox"""
    if paint in ("Gold", "Steel", "Teal"):
        return "metal"
    if part == "Head" and paint == "Navy":
        return "eye"
    return {"SteelEdge": "edge", "Scar": "scar", "Gem": "gem"}.get(paint, "matte")


def clip(poly, keep, above):
    """отрезать многоугольник по высоте. Точка: (x, y, z, тень)"""
    out = []
    side = lambda p: (p[2] - keep) * (1 if above else -1)
    for a, b in zip(poly, poly[1:] + poly[:1]):
        da, db = side(a), side(b)
        if da >= 0:
            out.append(a)
        if (da >= 0) != (db >= 0):
            k = da / (da - db)
            out.append(tuple(p + (q - p) * k for p, q in zip(a, b)))
    return out


pieces = {}
def put(joint, fin, paint, poly):
    for i in range(1, len(poly) - 1):
        pieces.setdefault((joint, fin), []).append((paint, (poly[0], poly[i], poly[i + 1])))


# лезвие бисенто смотрит вперёд (-Z): сторону берём по светлой кромке
def middle(paint):
    d = MESH["TitanBisento"]
    v = [float(x) / 1000 for x in d["v"].split()]
    ids = [int(i) for p, t in d["f"] if p == paint for f in t.split(",") for i in f.split()]
    return sum(v[i * 3] for i in ids) / len(ids)
EDGE = 1 if middle("SteelEdge") > middle("Steel") else -1

for part, d in MESH.items():
    nums = [float(x) / 1000 for x in d["v"].split()]
    shade = [int(x) / 99 for x in d["shade"].split()]
    pts = [tuple(nums[i * 3 + c] + d["origin"][c] for c in range(3)) + (shade[i],) for i in range(len(nums) // 3)]
    faces = [(paint, [int(i) for i in f.split()]) for paint, text in d["f"] for f in text.split(",")]
    home = {}
    if part == "CaptainCoat":
        # погоны это отдельные оболочки на плечах: они поднимаются вместе с рукой
        up = list(range(len(pts)))
        def root(i):
            while up[i] != i:
                up[i] = up[up[i]]
                i = up[i]
            return i
        for _, f in faces:
            for i in f[1:]:
                up[root(i)] = root(f[0])
        shells = {}
        for i in range(len(pts)):
            shells.setdefault(root(i), []).append(pts[i])
        for r, ps in shells.items():
            x = sum(p[0] for p in ps) / len(ps)
            if min(p[2] for p in ps) > 8.4 and min(abs(p[0]) for p in ps) > 1.9 and min(p[1] for p in ps) > -1.6:
                home[r] = "coatEL" if x > 0 else "coatER"
    for paint, f in faces:
        poly, fin, joint = [pts[i] for i in f], finish(part, paint), HOME[part]
        if home:
            joint = home.get(root(f[0]), joint)
        if part == "CaptainCoat" and joint == "coat":
            put("coat", fin, paint, clip(poly, HINGE - LAP, True))
            put("coatS", fin, paint, clip(poly, HINGE + LAP, False))
        else:
            put(joint, fin, paint, poly)

PLAIN = {"scar", "eye", "gem", "edge"}      # их красит сама игра: одним цветом, в скиллах он разгорается
names = sorted(PALETTE)
blob, index, tris = b"", [], 0
ALPHA = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for (joint, fin), list_ in sorted(pieces.items()):
    at, m, move = JOINTS[joint]
    spin = turn((EDGE * -1.0, 0.0001, 0), (0, 0, -1)) if m is None else m
    def local(p):
        q = [c * U for c in rig(sub(p, at))]
        return [dot(row, q) + o for row, o in zip(spin, move)]
    seen, vs, idx, fs = {}, [], {}, []
    for paint, tri in list_:
        ids = []
        for p in tri:
            key = tuple(round(c, 3) for c in p[:3]) + (round(p[3] * (GRAIN - 1)),)
            if key not in seen:
                seen[key] = len(vs)
                vs.append((local(p), key[3]))
            ids.append(seen[key])
        if len(set(ids)) == 3 and len({tuple(round(c, 3) for c in vs[i][0]) for i in ids}) == 3:
            fs.append((names.index(paint), ids))
    lo = [min(v[0][c] for v in vs) for c in range(3)]
    hi = [max(v[0][c] for v in vs) for c in range(3)]
    mid, half = [(a + b) / 2 for a, b in zip(lo, hi)], [(b - a) / 2 for a, b in zip(lo, hi)]
    data = b""
    for p, sh in vs:
        data += struct.pack("<HHHB", *(round((c - o) / (h or 1) * 32767 + 32768) for c, o, h in zip(p, mid, half)), sh)
    for paint, ids in fs:
        data += struct.pack("<BHHH", paint, *ids)
    f3 = lambda v: "{ " + ", ".join(f"{c:.4f}" for c in v) + " }"
    index.append(f'\t{{ joint = "{joint}", finish = "{fin}", at = {f3(mid)}, size = {f3([h * 2 for h in half])}, verts = {len(vs)}, faces = {len(fs)}, from = {len(blob)} }},')
    blob += data
    tris += len(fs)

text = base64.b64encode(blob).decode().rstrip("=")
rows = "\n".join(text[i:i + 160] for i in range(0, len(text), 160))
paints = "\n".join(f'\t{{ "{v[0]}", "{v[1]}" }}, -- {k}' for k, v in sorted(PALETTE.items()))
build = "\n".join(f"\t{k} = " + ("Vector3.new(" + ", ".join(map(str, v)) + ")" if isinstance(v, list) else f"{v:.4f}") + "," for k, v in BUILD.items())
grip = [min(float(z) for z in MESH["TitanBisento"]["v"].split()[2::3]) / 1000 * -U, max(float(z) for z in MESH["TitanBisento"]["v"].split()[2::3]) / 1000 * U]
OUT.write_text(f"""-- МОДЕЛЬ HODREK. Файл пишет assets/models/sea_emperor/to_luau.py, руками не править.
-- {len(index)} кусков, {tris} треугольников. Собирает их MeshKit, на суставы ставит Titan.
return {{
-- скелет: плечи, локти, колени там же, где у модели
build = {{
{build}
\tbutt = {grip[0]:.4f}, tip = {grip[1]:.4f}, -- от хвата до пяты и до кончика бисенто
}},
grain = {GRAIN},
-- краска: свет и тень
paints = {{
{paints}
}},
pieces = {{
{chr(10).join(index)}
}},
data = [[
{rows}
]],
}}
""")
print(f"{len(index)} кусков, {tris} треугольников, {OUT.stat().st_size} байт")
