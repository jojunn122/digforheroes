#!/usr/bin/env python3
"""Герой в Blender: python blend.py Имя папка -> Имя.blend, Имя.fbx и снимок Имя.png. Скелет из суставов игры, краски из model.json.
Нужен bpy: python3 -m venv env && env/bin/pip install bpy, потом env/bin/python tools/model/blend.py Korrag папка
Это копия для правок и показа: в игру модель идёт из model.sculta через model.py."""
import json, math, sys, tempfile
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).parent))
import model as M

name, out = sys.argv[1], Path(sys.argv[2]).resolve()
out.mkdir(parents=True, exist_ok=True)
d = M.folder(name)
conf = json.loads((d / "model.json").read_text(encoding="utf-8"))
joints, parent = dict(M.JOINTS), {"torso": "pelvis", "head": "torso", **{f"{a}{s}": f"{b}{s}" if b not in ("torso", "pelvis") else b for s in "LR" for a, b in (("arm", "torso"), ("fore", "arm"), ("fist", "fore"), ("leg", "pelvis"), ("shin", "leg"), ("foot", "shin"))}}
for k, f in conf.get("follow", {}).items():
    joints[k], parent[k] = tuple(f["at"]), f["of"]
    for i, at in enumerate(f.get("links", [])):
        joints[f"{k}{i + 2}"], parent[f"{k}{i + 2}"] = tuple(at), k if i == 0 else f"{k}{i + 1}"

with tempfile.TemporaryDirectory() as tmp:
    M.sculta(d, "--out", str(Path(tmp) / "m.obj"))
    verts, raw = [], []
    for line in (Path(tmp) / "m.obj").read_text().splitlines():
        if line.startswith("o "):
            raw.append((line[2:].strip(), []))
        elif line.startswith("v "):
            verts.append(tuple(map(float, line.split()[1:4])))
        elif line.startswith("f "):
            raw[-1][1].append([int(t.split("/")[0]) - 1 for t in line.split()[1:]])

bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene


def lin(h):
    return [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))] + [1]


mats = {}
for k, p in conf["paints"].items():
    m = bpy.data.materials.new(k)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    fin = p[2] if len(p) > 2 else "matte"
    b.inputs["Base Color"].default_value = lin(p[0])
    b.inputs["Metallic"].default_value = {"metal": 0.85, "edge": 1.0}.get(fin, 0)
    b.inputs["Roughness"].default_value = {"metal": 0.38, "edge": 0.15}.get(fin, 0.65)
    if fin == "gem":
        b.inputs["Emission Color"].default_value = lin(p[0])
        b.inputs["Emission Strength"].default_value = 6
    m.diffuse_color = lin(p[0])
    mats[k] = m

arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
S.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for k, at in joints.items():
    e = arm.data.edit_bones.new(k)
    e.head, e.tail = at, (at[0], at[1], at[2] + 0.35)
for k in joints:
    if parent.get(k) in joints:
        arm.data.edit_bones[k].parent = arm.data.edit_bones[parent[k]]
bpy.ops.object.mode_set(mode="OBJECT")


def shell(title, joint, paint, faces, mirror):
    ids = sorted({i for f in faces for i in f})
    at = {i: n for n, i in enumerate(ids)}
    mesh = bpy.data.meshes.new(title)
    mesh.from_pydata([((-verts[i][0] if mirror else verts[i][0]), *verts[i][1:]) for i in ids], [], [[at[i] for i in (reversed(f) if mirror else f)] for f in faces])
    mesh.materials.append(mats[paint])
    o = bpy.data.objects.new(title, mesh)
    S.collection.objects.link(o)
    o.vertex_groups.new(name=joint).add(range(len(ids)), 1, "REPLACE")
    o.parent = arm
    o.modifiers.new("Rig", "ARMATURE").object = arm


have = {n for n, _ in raw}
for title, faces in raw:
    bits = title.split("__")
    if len(bits) != 3 or not faces:
        continue
    joint, paint, what = bits
    paint = paint.split("_")[0]
    shell(title, joint, paint, faces, False)
    if what.endswith("_LR"):
        shell(title + "_m", joint, paint, faces, True)
    if joint in M.PAIRS and not what.endswith(("_L", "_LR")) and not any(n.startswith(joint[:-1] + "R__") for n in have):
        shell(joint[:-1] + "R__" + paint + "__" + what, joint[:-1] + "R", paint, faces, True)

bpy.ops.export_scene.fbx(filepath=str(out / f"{name}.fbx"), add_leaf_bones=False)
# студия для снимка
bpy.ops.mesh.primitive_plane_add(size=80)
floor = bpy.data.materials.new("Floor"); floor.use_nodes = True
fb = next(n for n in floor.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
fb.inputs["Base Color"].default_value, fb.inputs["Roughness"].default_value = (0.03, 0.05, 0.055, 1), 0.35
bpy.context.object.data.materials.append(floor)
w = bpy.data.worlds.new("Sky"); S.world = w; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value, bg.inputs[1].default_value = (0.05, 0.09, 0.1, 1), 0.7


def aim(o, at):
    o.rotation_euler = (Vector(at) - o.location).to_track_quat("-Z", "Y").to_euler()


for pos, power, size, color in (((-5, -7, 8), 900, 4, (1, 0.93, 0.84)), ((7, -3, 4), 260, 5, (0.6, 0.9, 1)), ((3, 7, 7), 1300, 3, (0.45, 1, 0.85))):
    L = bpy.data.lights.new("Key", "AREA"); L.energy, L.size, L.color = power, size, color
    o = bpy.data.objects.new("Key", L); o.location = pos; S.collection.objects.link(o); aim(o, (0, 0, 3))
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); cam.data.lens = 55
cam.location = (-5.5, -12.5, 3.6); aim(cam, (-0.4, -0.9, 2.75)); S.collection.objects.link(cam); S.camera = cam
S.render.engine, S.cycles.samples, S.cycles.use_denoising = "CYCLES", 48, True
S.render.resolution_x, S.render.resolution_y, S.render.filepath = 900, 1000, str(out / f"{name}.png")
S.view_settings.view_transform = "AgX"
bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{name}.blend"))
bpy.ops.render.render(write_still=True)
print("готово:", *(p.name for p in sorted(out.iterdir())))
