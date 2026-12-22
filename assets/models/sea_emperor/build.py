#!/usr/bin/env python3
"""Sculta -> скрипт для Blender.

  python3 build.py [путь к sculta]

Считает sea_emperor.sculta, раскладывает оболочки по деталям, запекает затенение
и пишет sea_emperor_blender.py: он работает сам по себе, без Sculta и этого файла.
Нужен модуль mathutils: запускать питоном, где стоит bpy (pip install bpy).
"""
import math, re, subprocess, sys, tempfile
from pathlib import Path

import bpy  # noqa: F401  без него mathutils не найдётся
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
SCULTA = sys.argv[1] if len(sys.argv) > 1 else "sculta"

# точки поворота деталей: формулы Sculta, поэтому двигаются вместе с моделью
ORIGINS = {
    "Head": "(0, -0.05, 10.35)", "UpperTorso": "(0, 0, 5.9)", "LowerTorso": "(0, 0, 5.2)",
    "LeftUpperArm": "(sh_x, sh_y, sh_z)", "LeftLowerArm": "(el_x, sh_y, el_z)", "LeftHand": "(wr_x, wr_y, wr_z)",
    "LeftUpperLeg": "(hip_x, 0, 4.6)", "LeftLowerLeg": "(hip_x + 0.05, 0, 2.85)", "LeftFoot": "(hip_x + 0.1, 0, 1.15)",
    "HeadAccessory": "(0, -0.05, 10.35)", "ChestStrap": "(0, 0, 5.9)", "WaistSash": "(0, 0, 5.2)",
    "CaptainCoat": "(0, 0.12, 10.3)", "CoatSleeveL": "(3.9, 1.0, 9.55)", "CoatEmblem": "(0, bk(6.3), 6.3)",
    "TitanBisento": "(wp_x, 0, wp_z)", "TitanBisento_Gem": "(wp_x, 0, wp_z)",
}


def evaluate(text):
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "m.obj"
        r = subprocess.run([SCULTA, "eval", "--scene", "--out", str(out), "-"], input=text, capture_output=True, text=True)
        if r.returncode or not r.stdout.startswith("OK"):
            sys.exit(r.stdout + r.stderr)
        verts, shells = [], []
        for line in out.read_text().splitlines():
            if line.startswith("o "):
                shells.append((line[2:].strip(), []))
            elif line.startswith("v "):
                verts.append(tuple(map(float, line.split()[1:4])))
            elif line.startswith("f "):
                shells[-1][1].append([int(t.split("/")[0]) - 1 for t in line.split()[1:]])
        return verts, shells


def split_ngon(face, verts):
    """Крышки лофтов приходят многоугольниками. Roblox просит без них: режем на четырёхугольники, новых вершин не добавляем."""
    if len(face) <= 4:
        return [face]
    n = Vector()
    pts = [Vector(verts[i]) for i in face]
    for a, b in zip(pts, pts[1:] + pts[:1]):
        n += a.cross(b)
    n.normalize()
    convex = all((pts[(i + 1) % len(pts)] - pts[i]).cross(pts[(i + 2) % len(pts)] - pts[(i + 1) % len(pts)]).dot(n) > -1e-6 for i in range(len(pts)))
    if convex:  # полосами: треугольники не вытягиваются в иглы
        out, a, b = [], 0, len(face) - 1
        while b - a >= 3:
            out.append([face[a], face[a + 1], face[b - 1], face[b]])
            a, b = a + 1, b - 1
        if b - a == 2:
            out.append([face[a], face[a + 1], face[b]])
        return out
    from mathutils.geometry import tessellate_polygon
    tris = [list(t) for t in tessellate_polygon([pts])]
    fixed = []
    for t in tris:
        a, b, c = (pts[i] for i in t)
        fixed.append([face[i] for i in (t if (b - a).cross(c - a).dot(n) > 0 else t[::-1])])
    return fixed


source = (HERE / "sea_emperor.sculta").read_text()
verts, shells = evaluate(source)
marks = "\n".join(f"J__{k} = box(0.01, 0.01, 0.01) | move({v[1:-1]})" for k, v in ORIGINS.items())
jv, js = evaluate(source + "\n" + marks)
origin = {}
for name, faces in js:
    if name.startswith("J__"):
        ids = {i for f in faces for i in f}
        origin[name[3:]] = tuple(sum(jv[i][k] for i in ids) / len(ids) for k in range(3))
for k in list(origin):  # правая сторона зеркальна левой
    if k.startswith("Left"):
        origin["Right" + k[4:]] = (-origin[k][0], *origin[k][1:])
origin["CoatSleeveR"] = (-origin["CoatSleeveL"][0], *origin["CoatSleeveL"][1:])

# --- части: { деталь: [(краска, [грани])] } ---
parts = {}
for name, faces in shells:
    part, paint, _ = name.split("__")
    paints = paint.split("_")
    if len(paints) == 1:
        groups = {paint: faces}
    else:  # sheet: лицо, изнанка и кромка в разные краски
        base = min(i for f in faces for i in f)
        side = lambda f: {(i - base) % 2 for i in f}  # чётные вершины лежат на лице, нечётные на изнанке
        groups = {paints[0]: [f for f in faces if side(f) == {0}], paints[1]: [f for f in faces if side(f) == {1}], paints[2]: [f for f in faces if len(side(f)) == 2]}
        assert all(groups.values()), name
    for p, fs in groups.items():
        parts.setdefault(part, []).append((p, [q for f in fs for q in split_ngon(f, verts)]))

# --- затенение: доля неба, которую видит вершина ---
allf = [f for g in parts.values() for _, fs in g for f in fs]
tree = BVHTree.FromPolygons(verts, allf, epsilon=0.0)
RAYS, REACH = 48, 3.2
golden = math.pi * (3 - math.sqrt(5))
disk = [(math.sqrt((k + 0.5) / RAYS), k * golden) for k in range(RAYS)]


def sky(point, n):
    t = n.orthogonal().normalized()
    b = n.cross(t)
    o = point + n * 0.02
    lit = 0.0
    for r, a in disk:
        d = t * (r * math.cos(a)) + b * (r * math.sin(a)) + n * math.sqrt(max(0.0, 1 - r * r))
        hit = tree.ray_cast(o, d, REACH)[3]
        lit += (1.0 if hit is None else (hit / REACH) ** 0.7) * (0.75 + 0.25 * d.z)
    return min(1.0, lit / RAYS / 0.95)


# Меряем не в самой вершине, а чуть внутри каждой её грани: вершина часто спрятана под соседней деталью.
# Грани, утопленные целиком, в среднем не участвуют.
samples = [[] for _ in verts]
for f in allf:
    pts = [Vector(verts[i]) for i in f]
    n = Vector()
    for a, b in zip(pts, pts[1:] + pts[:1]):
        n += a.cross(b)
    if n.length < 1e-9:
        continue
    n.normalize()
    mid = sum(pts, Vector()) / len(pts)
    for i, q in zip(f, pts):
        samples[i].append(sky(q.lerp(mid, 0.3), n))
shade = []
for s in samples:
    s = [x for x in s if x > 0.06]
    shade.append(max(0.12, sum(s) / len(s)) if s else 0.3)

# --- запись ---
ORDER = ["Head", "UpperTorso", "LowerTorso"] + [s + p for s in ("Left", "Right") for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]
ORDER += ["HeadAccessory", "ChestStrap", "WaistSash", "CaptainCoat", "CoatSleeveL", "CoatSleeveR", "CoatEmblem", "TitanBisento", "TitanBisento_Gem"]
assert set(ORDER) == set(parts), set(ORDER) ^ set(parts)
rows, tris = [], 0
for part in ORDER:
    o = origin[part]
    used, vs, sh, fs = {}, [], [], []
    for paint, faces in parts[part]:
        packed = []
        for f in faces:
            tris += len(f) - 2
            for i in f:
                if i not in used:
                    used[i] = len(used)
                    vs += [str(round((verts[i][k] - o[k]) * 1000)) for k in range(3)]
                    sh.append(str(round(shade[i] * 99)))
            packed.append(" ".join(str(used[i]) for i in f))
        fs.append((paint, ",".join(packed)))
    rows.append(f'    "{part}": {{\n        "origin": {tuple(round(c, 3) for c in o)},\n        "v": "{" ".join(vs)}",\n        "shade": "{" ".join(sh)}",\n        "f": [\n'
                + "".join(f'            ("{p}", "{t}"),\n' for p, t in fs) + "        ],\n    },\n")
template = (HERE / "blender_template.py").read_text()
assert template.count("MESH = {}") == 1
(HERE / "sea_emperor_blender.py").write_text(template.replace("MESH = {}", "MESH = {\n" + "".join(rows) + "}"))
print(f"готово: {len(ORDER)} деталей, {tris} треугольников")
