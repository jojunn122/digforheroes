#!/usr/bin/env python3
"""Hodrek из игры в Blender: python model.py папка -> Hodrek.blend (кости Titan, краски, камера).
Читает src/shared/HodrekMesh.luau и BisentoMesh.luau, облик не меняет. Скелет у него свой (Titan), поэтому celestial/blender/model.py тут не годится."""
import base64, re, struct, sys
from pathlib import Path
import bpy
ROOT = Path(__file__).resolve().parents[2]
out = Path(sys.argv[1]).resolve(); out.mkdir(parents=True, exist_ok=True)
read = lambda n: (ROOT / f"src/shared/{n}.luau").read_text()
text = read("HodrekMesh")
B = {k: float(v) for k, v in re.findall(r"(\w+) = ([-\d.]+),", text[:1500])}
GRIP = 1.12  # как в Titan: от локтя до середины кулака
up = lambda x, y, z: (-x, z, y)  # Roblox -> Blender: лицом в -Y
sh, el = 2.95 + B["shoulderY"], 2.95 + B["shoulderY"] - B["upper"]
J = {"pelvis": (0, 0, 2.95), "torso": (0, 0, 2.95), "head": (0, 0, 4.6), "coat": (0, 0, 2.95), "coatS": (0, 1.11, 2.95 - 1.254)}
PAR = {"torso": "pelvis", "head": "torso", "coat": "torso", "coatS": "torso"}
for s, k in (("L", 1), ("R", -1)):
    x = B["shoulderX"] * k
    J.update({"arm" + s: (x, 0, sh), "fore" + s: (x, 0, el), "fist" + s: (x, 0, el - GRIP), "leg" + s: (B["hipX"] * k, 0, 2), "shin" + s: (B["hipX"] * k, 0, 2 - B["thigh"]),
              "foot" + s: (B["hipX"] * k, 0, B["ankle"]), "coatE" + s: (x, B["shoulderZ"], sh), "coat" + s: (1.696 * k, .435, 2.95 + 1.202)})
    PAR.update({"arm" + s: "torso", "fore" + s: "arm" + s, "fist" + s: "fore" + s, "leg" + s: "pelvis", "shin" + s: "leg" + s, "foot" + s: "shin" + s, "coatE" + s: "torso", "coat" + s: "torso"})
J["handR"], PAR["handR"] = J["fistR"], "fistR"
lin = lambda h: [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))] + [1]
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig")); S.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for k, at in J.items():
    e = arm.data.edit_bones.new(k); e.head, e.tail = at, (at[0], at[1], at[2] + .35)
for k, p in PAR.items():
    arm.data.edit_bones[k].parent = arm.data.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")
num = r"([-\d.]+)"


def wear(src, only=None, skip=()):
    raw = base64.b64decode("".join(re.search(r"data = \[\[(.*?)\]\]", src, re.S).group(1).split()) + "==")
    mats = []
    for light, _, title in re.findall(r'\{ "(\w{6})", "(\w{6})" \}, -- (\w+)', src):
        m = bpy.data.materials.get(title) or bpy.data.materials.new(title); m.use_nodes = True; m.diffuse_color = lin(light)
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = lin(light)
        b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = (.25, .85) if title in ("Steel", "SteelEdge", "Gold") else (.7, 0)
        mats.append(m)
    made = []
    for i, p in enumerate(re.findall(rf'joint = "(\w+)", finish = "(\w+)", at = \{{ {num}, {num}, {num} \}}, size = \{{ {num}, {num}, {num} \}}, verts = (\d+), faces = (\d+), from = (\d+)', src)):
        joint, at, size, nv, nf, o = p[0], [float(x) for x in p[2:5]], [float(x) for x in p[5:8]], int(p[8]), int(p[9]), int(p[10])
        if joint in skip:
            continue
        base = J.get(joint, (0, 0, 0))
        verts, faces, ink = [], [], []
        for k in range(nv):
            q = struct.unpack_from("<HHHB", raw, o); o += 7
            verts.append(tuple(a + b for a, b in zip(base, up(*[(q[c] - 32768) / 32767 * size[c] / 2 + at[c] for c in range(3)]))))
        for k in range(nf):
            q = struct.unpack_from("<BHHH", raw, o); o += 7
            faces.append(q[1:]); ink.append(q[0])
        mesh = bpy.data.meshes.new(f"{joint}_{i}"); mesh.from_pydata(verts, [], faces)
        for m in mats:
            mesh.materials.append(m)
        mesh.polygons.foreach_set("material_index", ink)
        ob = bpy.data.objects.new(mesh.name, mesh); S.collection.objects.link(ob)
        if joint in J:
            ob.vertex_groups.new(name=joint).add(range(nv), 1, "REPLACE"); ob.parent = arm
            ob.modifiers.new("Rig", "ARMATURE").object = arm
        made.append(ob)
    return made


wear(text, skip=("bis",))
# бисенто стоит отдельно, воткнутое рядом: в ударе его никто не держит
stick = bpy.data.objects.new("Bisento", None); S.collection.objects.link(stick)
for o in wear(read("BisentoMesh")):
    o.parent = stick
stick.location = (-2.5, .7, 1.84)
S.world = bpy.data.worlds.new("Sky"); S.world.use_nodes = True
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); S.collection.objects.link(cam); S.camera = cam
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Hodrek.blend"))
print("готово", len(J), "костей")
