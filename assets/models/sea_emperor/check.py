"""Проверка собранных файлов: python3 check.py папка_экспорта. Нужен bpy."""
import re, sys
from collections import Counter
from pathlib import Path

import bpy
from mathutils import Vector

folder = Path(sys.argv[1])
R15 = {"Head", "UpperTorso", "LowerTorso"} | {s + p for s in ("Left", "Right") for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")}
EXTRA = {"HeadAccessory", "ChestStrap", "WaistSash", "CaptainCoat", "CoatSleeveL", "CoatSleeveR", "CoatEmblem"}
bad = 0


def ok(cond, text):
    global bad
    bad += not cond
    print("OK " if cond else "ERR", text)


def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(folder / name))
    bpy.context.view_layer.update()
    return {o.name: o for o in bpy.data.objects}


def world(objs):
    p = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    return [min(v[k] for v in p) for k in range(3)], [max(v[k] for v in p) for k in range(3)]


def topology(objs):
    """Каждая оболочка замкнута, вывернутых и пустых граней нет, развёртка внутри картинки."""
    holes = flat = far = ngon = tris = 0
    inside_out = []
    for o in objs:
        me = o.data
        edges = Counter()
        for p in me.polygons:
            ngon += len(p.vertices) > 4
            flat += p.area < 1e-7
            tris += len(p.vertices) - 2
            for a, b in zip(p.vertices, list(p.vertices[1:]) + [p.vertices[0]]):
                edges[(a, b)] += 1
        holes += sum(n != 1 or edges[(b, a)] != 1 for (a, b), n in edges.items())
        far += sum(not (0 <= c <= 1) for l in me.uv_layers.active.data for c in l.uv)
        link = list(range(len(me.vertices)))
        def root(i):
            while link[i] != i:
                link[i] = link[link[i]]; i = link[i]
            return i
        for a, b in edges:
            link[root(a)] = root(b)
        vol = Counter()
        for p in me.polygons:
            v = [me.vertices[i].co for i in p.vertices]
            for k in range(1, len(v) - 1):
                vol[root(p.vertices[0])] += v[0].dot(v[k].cross(v[k + 1]))
        inside_out += [o.name for x in vol.values() if x <= 0]
    ok(holes == 0, f"оболочки замкнуты (плохих рёбер {holes})")
    ok(not inside_out, f"нормали наружу {inside_out}")
    ok(ngon == 0 and flat == 0, f"нет многоугольников ({ngon}) и пустых граней ({flat})")
    ok(far == 0, "развёртка внутри картинки")
    return tris


print("== Parts")
o = load("SeaEmperor_Parts.fbx")
ok(set(o) == R15 | EXTRA, f"имена деталей {set(o) ^ (R15 | EXTRA) or ''}")
t = topology(o.values())
lo, hi = world(o.values())
ok(abs(hi[2] - 13) < 0.25 and abs(lo[2]) < 0.05, f"рост {hi[2] - lo[2]:.2f}, ширина {hi[0] - lo[0]:.2f}, глубина {hi[1] - lo[1]:.2f}")
ok((o["LeftUpperArm"].matrix_world.translation - Vector((3.15, -0.1, 9.2))).length < 0.02, "точка поворота плеча в суставе")
ok(all(abs(s - 1) < 1e-4 for x in o.values() for s in x.matrix_world.to_scale()), "масштаб деталей 1")
ok(all(len(x.data.materials) == 1 for x in o.values()), "по одному материалу на деталь")
ok(any(i.packed_file or i.has_data for i in bpy.data.images), f"картинки внутри FBX: {len(bpy.data.images)}")
print("== Bisento")
o = load("TitanBisento.fbx")
ok(set(o) == {"TitanBisento", "TitanBisento_Gem"}, "имена")
t += topology(o.values())
lo, hi = world(o.values())
ok(lo[2] < 0 < hi[2] and abs(o["TitanBisento"].matrix_world.translation.length) < 1e-4, f"длина {hi[2] - lo[2]:.2f}, хват в нуле")
ok(t < 10000, f"всего {t} треугольников")
print("== Rigged")
o = load("SeaEmperor_Rigged.fbx")
arm = next(x for x in o.values() if x.type == "ARMATURE")
bones = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
ok(set(bones) == R15 | {"Root", "HumanoidRootNode"}, f"кости R15: {len(bones)}")
ok(bones["LowerTorso"] == "HumanoidRootNode" and bones["LeftHand"] == "LeftLowerArm" and bones["Head"] == "UpperTorso", "порядок костей")
mesh = {n: x for n, x in o.items() if x.type == "MESH"}
ok(set(mesh) == {n + "_Geo" for n in R15} | EXTRA, "имена деталей с _Geo")
ok(all(len(v.groups) == 1 and abs(v.groups[0].weight - 1) < 1e-4 for x in mesh.values() for v in x.data.vertices), "каждая вершина на одной кости")
before = (mesh["LeftHand_Geo"].matrix_world @ mesh["LeftHand_Geo"].data.vertices[0].co).copy()
arm.pose.bones["LeftUpperArm"].rotation_mode = "XYZ"
arm.pose.bones["LeftUpperArm"].rotation_euler = (1, 0, 0)
dg = bpy.context.evaluated_depsgraph_get(); dg.update()
def moved(n):
    x = mesh[n].evaluated_get(dg)
    return (x.matrix_world @ x.data.vertices[0].co - mesh[n].matrix_world @ mesh[n].data.vertices[0].co).length
ok(moved("LeftHand_Geo") > 1 and moved("RightHand_Geo") < 1e-3 and moved("Head_Geo") < 1e-3, "плечо ведёт за собой кисть, остальное стоит")
print("== OBJ")
pos, cur = {}, None
pts = []
for line in (folder / "SeaEmperor.obj").read_text().splitlines():
    if line.startswith("o "):
        cur = pos.setdefault(line[2:], [])
    elif line.startswith("v "):
        cur.append(tuple(map(float, line.split()[1:4])))
c = {n: [sum(p[k] for p in v) / len(v) for k in range(3)] for n, v in pos.items()}
ok(len(c) == 24, f"объектов {len(c)}")
ok(c["CoatEmblem"][2] > 1 and c["HeadAccessory"][2] < 0 and c["LeftHand"][0] < 0 and c["Head"][1] > 10, "оси Roblox: Y вверх, лицом в -Z, левая рука в -X")
sys.exit(f"ошибок: {bad}" if bad else 0)
