#!/usr/bin/env python3
"""Модель -> данные для игры: python3 to_luau.py

Берёт геометрию из sea_emperor_blender.py (Blender не нужен), режет её по суставам модели Hodrek
и пишет src/shared/HodrekMesh.luau. Собирает из этих данных детали src/shared/MeshKit.luau.
Числа скелета (BUILD) попадают в тот же файл, их читает Titan.luau.
"""
import ast, math, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "src/shared/HodrekMesh.luau"
U = 2 / 4.6      # таз модели на высоте таза игровой модели: 13 стадов -> 5.65
HINGE = 3.9      # ниже этой высоты плащ качается отдельно
LAP = 0.3        # нахлёст на шарнире, чтобы не было щели
sys.path.insert(0, str(HERE.parents[2] / "tools/model"))
from pack import FLAT, clip, rig, sub, turn, write  # noqa: E402

src = ast.parse((HERE / "sea_emperor_blender.py").read_text())
vals = {n.targets[0].id: ast.literal_eval(n.value) for n in src.body
        if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") in ("MESH", "PALETTE")}
MESH, PALETTE = vals["MESH"], vals["PALETTE"]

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


cut = []
def put(joint, fin, paint, poly):
    cut.append((joint, fin, paint, poly))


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

at, _, move = JOINTS["bis"]
JOINTS["bis"] = (at, turn((EDGE * -1.0, 0.0001, 0), (0, 0, -1)), move)
rows = [f"\t{k} = " + ("Vector3.new(" + ", ".join(map(str, v)) + ")" if isinstance(v, list) else f"{v:.4f}") + "," for k, v in BUILD.items()]
long = [float(z) / 1000 * U for z in MESH["TitanBisento"]["v"].split()[2::3]]
rows.append(f"\tbutt = {-min(long):.4f}, tip = {max(long):.4f}, -- от хвата до пяты и до кончика бисенто")
HEAD = """-- МОДЕЛЬ HODREK. Файл пишет assets/models/sea_emperor/to_luau.py, руками не править.
-- {pieces} кусков, {tris} треугольников. Собирает их MeshKit, на суставы ставит Titan."""
BUILD_TEXT = "-- скелет: плечи, локти, колени там же, где у модели\nbuild = {\n" + "\n".join(rows) + "\n},"
print("%d кусков, %d треугольников, %d байт" % write(OUT, HEAD, cut, JOINTS, PALETTE, BUILD_TEXT, U))
