#!/usr/bin/env python3
"""Герой игры в Blender прямо из его сетки: python model.py Tolm папка -> Tolm.blend (кости игры, краски, свет, камера).
Читает src/shared/ИмяMesh.luau, поэтому модель та же, что в игре. Нужен bpy."""
import base64, re, struct, sys
from pathlib import Path
import bpy
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/model"))
import model as M
name, out = sys.argv[1], Path(sys.argv[2]).resolve(); out.mkdir(parents=True, exist_ok=True)
text = (ROOT / f"src/shared/{name}Mesh.luau").read_text()
up = lambda x, y, z: (-x, z, y)  # Roblox -> Blender: лицом в -Y
joints = {k: tuple(v) for k, v in M.JOINTS.items()}
parent = {"torso": "pelvis", "head": "torso", **{f"{a}{s}": f"{b}{s}" if b not in ("torso", "pelvis") else b for s in "LR" for a, b in (("arm", "torso"), ("fore", "arm"), ("fist", "fore"), ("leg", "pelvis"), ("shin", "leg"), ("foot", "shin"))}}
for n, of, x, y, z in re.findall(r'name = "(\w+)", of = "(\w+)", at = Vector3\.new\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)', text):
    joints[n], parent[n] = tuple(a + b for a, b in zip(joints[of], up(float(x), float(y), float(z)))), of
raw = base64.b64decode("".join(re.search(r"data = \[\[(.*?)\]\]", text, re.S).group(1).split()) + "==")
lin = lambda h: [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))] + [1]
paints = re.findall(r'\{ "(\w{6})", "(\w{6})" \}, -- (\w+)', text)
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
mats = []
for light, _, title in paints:
    m = bpy.data.materials.new(title); m.use_nodes = True; m.diffuse_color = lin(light)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(light)
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = (.2, .9) if title == "Steel" else (.7, 0)
    mats.append(m)
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig")); S.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for k, at in joints.items():
    e = arm.data.edit_bones.new(k); e.head, e.tail = at, (at[0], at[1], at[2] + .35)
for k in joints:
    if parent.get(k) in joints:
        arm.data.edit_bones[k].parent = arm.data.edit_bones[parent[k]]
bpy.ops.object.mode_set(mode="OBJECT")
num = r"([-\d.]+)"
for i, p in enumerate(re.findall(rf'joint = "(\w+)", finish = "(\w+)", at = \{{ {num}, {num}, {num} \}}, size = \{{ {num}, {num}, {num} \}}, verts = (\d+), faces = (\d+), from = (\d+)', text)):
    joint, at, size, nv, nf, o = p[0], [float(x) for x in p[2:5]], [float(x) for x in p[5:8]], int(p[8]), int(p[9]), int(p[10])
    verts, faces, ink = [], [], []
    for k in range(nv):
        q = struct.unpack_from("<HHHB", raw, o); o += 7
        verts.append(tuple(a + b for a, b in zip(joints[joint], up(*[(q[c] - 32768) / 32767 * size[c] / 2 + at[c] for c in range(3)]))))
    for k in range(nf):
        q = struct.unpack_from("<BHHH", raw, o); o += 7
        faces.append(q[1:]); ink.append(q[0])
    mesh = bpy.data.meshes.new(f"{joint}_{i}"); mesh.from_pydata(verts, [], faces)
    for m in mats:
        mesh.materials.append(m)
    mesh.polygons.foreach_set("material_index", ink)
    ob = bpy.data.objects.new(mesh.name, mesh); S.collection.objects.link(ob)
    ob.vertex_groups.new(name=joint).add(range(nv), 1, "REPLACE"); ob.parent = arm
    ob.modifiers.new("Rig", "ARMATURE").object = arm
S.world = bpy.data.worlds.new("Sky"); S.world.use_nodes = True
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); S.collection.objects.link(cam); S.camera = cam
bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{name}.blend"))
print("готово", len(joints), "костей")
