# -*- coding: utf-8 -*-
"""
Морской император: рейд-босс для Roblox, 2.5 роста игрока (13 стадов).

Как запустить
  Blender: вкладка Scripting -> Open -> этот файл -> Run Script (Alt+P).
  Консоль: blender -b -P sea_emperor_blender.py -- /папка/для/файлов

Что получится
  Сцена с 15 деталями тела R15, аксессуарами и бисенто; у каждой детали точка поворота в суставе.
  Папка SeaEmperor_export рядом с .blend (или в домашней папке):
    SeaEmperor_Parts.fbx   отдельные детали с чистыми именами, без костей
    SeaEmperor_Rigged.fbx  то же на скелете R15, детали названы Head_Geo и так далее, как просит Roblox
    TitanBisento.fbx       оружие отдельно, хват в нуле координат
    SeaEmperor.obj         всё вместе
    SeaEmperor_*.png       карты: цвет, металл, шероховатость, свечение

Импорт в Studio: File -> Import, Scale Unit = Stud, World Forward = Front.
В Blender 1 единица = 1 стад, босс смотрит в -Y, его левая рука в +X.

Геометрия внизу файла (MESH) собрана build.py из sea_emperor.sculta. Форму правь там, краски и настройки здесь.
"""
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

# ------------------------------------------------------------------ настройки
SCALE = 1.0            # 1.0 = 13 стадов, 2.5 роста игрока; 0.4 = рост обычного игрока
SMOOTH_ANGLE = 38      # рёбра острее этого угла остаются гранёными
WITH_RIG = True        # собрать скелет R15
EXPORT = True          # записать файлы
CLEAR_OLD = True       # перед сборкой убрать прошлую сборку этого же скрипта

# краска: (светлый тон, тень, металл, шероховатость, свечение)
PALETTE = {
    "Skin":      ("E8AE8C", "8A4A3C", 0.0, 0.75, 0.0),
    "Scar":      ("C0695A", "7A322E", 0.0, 0.70, 0.0),
    "Hair":      ("F7F7F3", "9AA3B2", 0.0, 0.75, 0.0),
    "White":     ("F1F1EC", "8F94A3", 0.0, 0.90, 0.0),
    "Burgundy":  ("84243C", "360A1A", 0.0, 0.90, 0.0),
    "Gold":      ("EDB544", "7E4A14", 0.55, 0.38, 0.0),
    "Navy":      ("2F4160", "101626", 0.0, 0.85, 0.0),
    "Khaki":     ("BBA679", "5E4C32", 0.0, 0.95, 0.0),
    "Boot":      ("6B412B", "2A1610", 0.0, 0.70, 0.0),
    "Sole":      ("38261D", "160D0A", 0.0, 0.90, 0.0),
    "Leather":   ("8A5631", "3A2013", 0.0, 0.65, 0.0),
    "Wood":      ("6E3E26", "2C150D", 0.0, 0.75, 0.0),
    "Wrap":      ("96603C", "42241A", 0.0, 0.90, 0.0),
    "Steel":     ("AFBCC8", "4E5A68", 0.50, 0.38, 0.0),
    "SteelEdge": ("EDF3F7", "8896A4", 0.50, 0.28, 0.0),
    "Teal":      ("3D9AA0", "12444E", 0.25, 0.45, 0.0),
    "Gem":       ("6CF6FF", "18B6D8", 0.0, 0.15, 1.0),
    "Bone":      ("B4C0C4", "59666F", 0.0, 0.85, 0.0),
    "Dark":      ("1C1F2A", "0A0B10", 0.0, 0.60, 0.0),
}

BODY = ["Head", "UpperTorso", "LowerTorso"] + [
    side + p for side in ("Left", "Right")
    for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]
WEAPON = ["TitanBisento", "TitanBisento_Gem"]

# кость: (родитель, где кончается). Начало кости совпадает с точкой поворота детали
BONES = {
    "LowerTorso": ("HumanoidRootNode", "UpperTorso"),
    "UpperTorso": ("LowerTorso", "Head"),
    "Head": ("UpperTorso", (0, 0, 2.4)),
}
for _s in ("Left", "Right"):
    BONES[_s + "UpperArm"] = ("UpperTorso", _s + "LowerArm")
    BONES[_s + "LowerArm"] = (_s + "UpperArm", _s + "Hand")
    BONES[_s + "Hand"] = (_s + "LowerArm", (0, 0, -1.2))
    BONES[_s + "UpperLeg"] = ("LowerTorso", _s + "LowerLeg")
    BONES[_s + "LowerLeg"] = (_s + "UpperLeg", _s + "Foot")
    BONES[_s + "Foot"] = (_s + "LowerLeg", (0, -1.4, -0.6))
# за какой костью ходит аксессуар
FOLLOW = {
    "HeadAccessory": "Head", "ChestStrap": "UpperTorso", "WaistSash": "LowerTorso",
    "CaptainCoat": "UpperTorso", "CoatSleeveL": "UpperTorso", "CoatSleeveR": "UpperTorso", "CoatEmblem": "UpperTorso",
}

TAG = "SeaEmperor"
ATLAS = 512                 # сторона картинки
COLS, ROWS = 8, 4           # клетки красок
CELL_W, CELL_H = ATLAS // COLS, ATLAS // ROWS
PAD = 10                    # отступ от края клетки, чтобы соседние краски не подтекали


# ------------------------------------------------------------------ картинки
def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def cell(name):
    i = list(PALETTE).index(name)
    return (i % COLS) * CELL_W, (i // COLS) * CELL_H


def make_images(folder):
    """Каждая краска: клетка с переходом от тени (низ) к свету (верх). Развёртка выбирает высоту по затенению вершины."""
    maps = {k: np.zeros((ATLAS, ATLAS, 4), np.float32) for k in ("Color", "Metalness", "Roughness", "Emissive")}
    for m in maps.values():
        m[..., 3] = 1
    t = np.clip((np.arange(CELL_H) - PAD) / (CELL_H - 2 * PAD), 0, 1)[:, None]
    for name, (light, shadow, metal, rough, glow) in PALETTE.items():
        x, y = cell(name)
        box = (slice(y, y + CELL_H), slice(x, x + CELL_W))
        mid = rgb(light) * 0.86 + rgb(shadow) * 0.14
        ramp = np.where(t < 0.7, rgb(shadow) + (mid - rgb(shadow)) * (t / 0.7) ** 0.85, mid + (rgb(light) - mid) * (t - 0.7) / 0.3)
        maps["Color"][box][..., :3] = ramp[:, None, :]
        maps["Metalness"][box][..., :3] = metal
        maps["Roughness"][box][..., :3] = rough
        maps["Emissive"][box][..., :3] = glow
    images = {}
    for key, px in maps.items():
        name = f"{TAG}_{key}"
        old = bpy.data.images.get(name)
        if old:
            bpy.data.images.remove(old)
        img = bpy.data.images.new(name, ATLAS, ATLAS, alpha=False)
        img.colorspace_settings.name = "sRGB" if key == "Color" else "Non-Color"
        img.pixels.foreach_set(px.ravel())
        img.update()
        if folder:
            img.filepath_raw = os.path.join(folder, name + ".png")
            img.file_format = "PNG"
            img.save()
        img.pack()
        images[key] = img
    return images


def make_material(images):
    """Один материал и один атлас на всю модель: в Roblox у MeshPart может быть только одна картинка."""
    mat = bpy.data.materials.new(TAG + "_Palette")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    links = {"Color": "Base Color", "Metalness": "Metallic", "Roughness": "Roughness"}
    for i, (key, socket) in enumerate(links.items()):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image, n.location, n.label = images[key], (-500, 300 - i * 280), key
        nt.links.new(n.outputs["Color"], bsdf.inputs[socket])
    return mat


def make_gem_material(images):
    """Камень отдельным материалом: он светится."""
    mat = make_material(images)
    mat.name = TAG + "_Gem"
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    color = next(n for n in mat.node_tree.nodes if n.label == "Color")
    socket = bsdf.inputs.get("Emission Color") or bsdf.inputs["Emission"]
    mat.node_tree.links.new(color.outputs["Color"], socket)
    bsdf.inputs["Emission Strength"].default_value = 1.6
    return mat


# ------------------------------------------------------------------ детали
def build_part(name, data, material, collection):
    co = np.array(data["v"].split(), np.float64).reshape(-1, 3) / 1000 * SCALE
    shade = np.array(data["shade"].split(), np.float64) / 99
    faces, paints = [], []
    for paint, text in data["f"]:
        for f in text.split(","):
            faces.append([int(i) for i in f.split()])
            paints.append(paint)

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(co.tolist(), [], faces)
    mesh.materials.append(material)

    uv = mesh.uv_layers.new(name="UVMap")
    lo, size = co.min(0), np.maximum(np.ptp(co, axis=0), 1e-6)
    for poly, paint in zip(mesh.polygons, paints):
        x, y = cell(paint)
        axis = max(range(3), key=lambda k: abs(poly.normal[k]))
        along = 0 if axis != 0 else 1
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            u = 0.25 + 0.5 * (co[vi][along] - lo[along]) / size[along]   # по ширине клетка одного цвета
            uv.data[li].uv = ((x + u * CELL_W) / ATLAS, (y + PAD + shade[vi] * (CELL_H - 2 * PAD)) / ATLAS)

    mesh.polygons.foreach_set("use_smooth", [True] * len(faces))
    if hasattr(mesh, "set_sharp_from_angle"):            # Blender 4.1 и новее
        mesh.set_sharp_from_angle(angle=np.radians(SMOOTH_ANGLE))
    else:
        mesh.use_auto_smooth = True
        mesh.auto_smooth_angle = np.radians(SMOOTH_ANGLE)
    mesh.validate()
    mesh.update()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(data["origin"]) * SCALE
    collection.objects.link(obj)
    return obj


def build_rig(objects, collection):
    arm = bpy.data.armatures.new(TAG + "_Rig")
    rig = bpy.data.objects.new(TAG + "_Rig", arm)
    rig.show_in_front = True
    collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    root = arm.edit_bones.new("Root")
    root.head, root.tail = (0, 0, 0), (0, 0, 0.6 * SCALE)
    hrn = arm.edit_bones.new("HumanoidRootNode")
    hrn.head, hrn.tail, hrn.parent = Vector((0, 0, 4.4)) * SCALE, Vector((0, 0, 5.0)) * SCALE, root
    for name in BONES:
        b = arm.edit_bones.new(name)
        start = Vector(MESH[name]["origin"])
        end = BONES[name][1]
        b.head = start * SCALE
        b.tail = (Vector(MESH[end]["origin"]) if isinstance(end, str) else start + Vector(end)) * SCALE
    for name, (parent, _) in BONES.items():
        arm.edit_bones[name].parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for name, obj in objects.items():
        if name in WEAPON:
            continue
        group = obj.vertex_groups.new(name=name if name in BONES else FOLLOW[name])   # деталь целиком на одной кости
        group.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
        obj.parent = rig
        obj.modifiers.new("Rig", "ARMATURE").object = rig
    return rig


# ------------------------------------------------------------------ экспорт
def select(objs):
    for o in bpy.context.view_layer.objects:
        o.select_set(o in objs)
    bpy.context.view_layer.objects.active = objs[0]


def save_fbx(path, objs, rig=False):
    select(objs)
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"MESH", "ARMATURE"} if rig else {"MESH"},
        apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y",   # так просит документация Roblox
        use_mesh_modifiers=False, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False,
        path_mode="COPY", embed_textures=True)


def export_all(objects, rig, folder):
    bpy.context.view_layer.update()
    figure = [o for n, o in objects.items() if n not in WEAPON]
    weapon = [objects[n] for n in WEAPON]

    # детали без костей: на время экспорта снимаем их со скелета
    mods = []
    if rig:
        for o in figure:
            m = o.modifiers["Rig"]
            mods.append(m)
            m.show_viewport = m.show_render = False
            o.parent = None
        bpy.context.view_layer.update()
    save_fbx(os.path.join(folder, TAG + "_Parts.fbx"), figure)

    select(figure + weapon)
    if hasattr(bpy.ops.wm, "obj_export"):
        bpy.ops.wm.obj_export(filepath=os.path.join(folder, TAG + ".obj"), export_selected_objects=True,
                              forward_axis="Z", up_axis="Y", path_mode="RELATIVE", export_materials=True)
    else:
        bpy.ops.export_scene.obj(filepath=os.path.join(folder, TAG + ".obj"), use_selection=True, axis_forward="Z", axis_up="Y")

    # оружие: хват в нуле координат
    home = [o.location.copy() for o in weapon]
    for o in weapon:
        o.location = (0, 0, 0)
    bpy.context.view_layer.update()
    save_fbx(os.path.join(folder, WEAPON[0] + ".fbx"), weapon)
    for o, p in zip(weapon, home):
        o.location = p

    if rig:
        for o, m in zip(figure, mods):
            o.parent = rig
            m.show_viewport = m.show_render = True
        body = [objects[n] for n in BODY]
        for o in body:
            o.name += "_Geo"
        bpy.context.view_layer.update()
        save_fbx(os.path.join(folder, TAG + "_Rigged.fbx"), [rig] + figure, rig=True)
        for o in body:
            o.name = o.name[:-4]


# ------------------------------------------------------------------ сборка
def clear_old():
    top = bpy.data.collections.get(TAG)
    if top:
        for c in [top, *top.children_recursive]:
            for o in list(c.objects):
                bpy.data.objects.remove(o, do_unlink=True)
        for c in [*top.children_recursive, top]:
            bpy.data.collections.remove(c)
    for block in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials):
        for d in list(block):
            if d.users == 0 and (d.name.split(".")[0] in MESH or d.name.startswith(TAG)):
                block.remove(d)


def output_folder():
    if "--" in sys.argv and sys.argv.index("--") + 1 < len(sys.argv):
        base = sys.argv[sys.argv.index("--") + 1]
    else:
        base = os.path.join(os.path.dirname(bpy.data.filepath) or os.path.expanduser("~"), TAG + "_export")
    os.makedirs(base, exist_ok=True)
    return os.path.abspath(base)


def main():
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    if CLEAR_OLD:
        clear_old()
    folder = output_folder() if EXPORT else None
    top = bpy.data.collections.new(TAG)
    bpy.context.scene.collection.children.link(top)
    groups = {}
    for g in ("Body", "Accessories", "Weapon"):
        groups[g] = bpy.data.collections.new(f"{TAG}_{g}")
        top.children.link(groups[g])

    images = make_images(folder)
    palette, gem = make_material(images), make_gem_material(images)
    objects = {}
    for name, data in MESH.items():
        g = "Body" if name in BODY else "Weapon" if name in WEAPON else "Accessories"
        objects[name] = build_part(name, data, gem if name.endswith("_Gem") else palette, groups[g])
    taken = [n for n, o in objects.items() if o.name != n]
    if taken:
        print("ВНИМАНИЕ: в сцене уже есть объекты с такими именами, детали получили номера:", taken)
    rig = build_rig(objects, top) if WITH_RIG else None

    total = 0
    for name, o in objects.items():
        o.data.calc_loop_triangles()
        n = len(o.data.loop_triangles)
        total += n
        print(f"  {name:18} {n:5} треугольников")
    print(f"Всего {total} треугольников, деталей {len(objects)}")
    if EXPORT:
        export_all(objects, rig, folder)
        print("Файлы:", folder)
    select(list(objects.values()))
    return objects, rig


# ------------------------------------------------------------------ геометрия
# v: вершины в тысячных стада от точки поворота, shade: затенение 0-99, f: (краска, грани)
MESH = {}

if __name__ == "__main__":
    main()
