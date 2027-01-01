#!/usr/bin/env python3
"""СЦЕНА AzureCataclysm_Development: python stage.py папка -> .blend, camera.npz, camera.json.
Герой, земля, 291 твёрдое тело ключами, камера на риге (CameraRoot, CameraTarget, CameraRoll, CameraShake, CameraLens), свет, материалы, свечение в Compositor.
Ленты эффектов подставляет render.py (или обработчик внутри .blend) из папки fx."""
import json, math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, str(Path(__file__).parent))
import clock as T
out = Path(sys.argv[1]).resolve()
bpy.ops.wm.open_mainfile(filepath=str(out / "Azure_Hero.blend"))
S = bpy.context.scene
S.name = "AzureCataclysm_Development"
for o in list(bpy.data.objects):
    if o.type in ("LIGHT", "CAMERA") or o.name.startswith("Plane"):
        bpy.data.objects.remove(o)
L = np.load(out / "land.npz")
for m in bpy.data.materials:  # янтарь героя не слепит рядом с синим
    if m.name.startswith('Amber'):
        next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Emission Strength'].default_value = 1.6
HIT, BALL, BOOM = L["hit"], L["ball"], L["boom"]
W = lambda f, r, u: Vector((-r, -f, u))
fr = lambda t: t * 240 + 1

# ------------------------------------------------ материалы
def mat(name, build):
    m = bpy.data.materials.new(name); m.use_nodes = True
    n, k = m.node_tree.nodes, m.node_tree.links
    n.clear(); o = n.new("ShaderNodeOutputMaterial")
    build(n, k, o); return m


def stone(n, k, o):
    b, a, x, r = n.new("ShaderNodeBsdfPrincipled"), n.new("ShaderNodeAttribute"), n.new("ShaderNodeTexNoise"), n.new("ShaderNodeMapRange")
    a.attribute_name = "tint"; x.inputs["Scale"].default_value, x.inputs["Detail"].default_value = 1.7, 6
    mix = n.new("ShaderNodeMix"); mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    ramp = n.new("ShaderNodeValToRGB"); ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .3, .7
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (.55, .55, .6, 1), (1.25, 1.25, 1.2, 1)
    geo = n.new("ShaderNodeTexCoord"); k.new(geo.outputs["Object"], x.inputs["Vector"])
    k.new(x.outputs[0], ramp.inputs[0]); mix.inputs[0].default_value = 1
    k.new(a.outputs["Color"], mix.inputs[6]); k.new(ramp.outputs[0], mix.inputs[7]); k.new(mix.outputs[2], b.inputs["Base Color"])
    r.inputs[3].default_value, r.inputs[4].default_value = .18, .62
    k.new(x.outputs[0], r.inputs[0]); k.new(r.outputs[0], b.inputs["Roughness"])
    bump = n.new("ShaderNodeBump"); bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = .35, .08
    k.new(x.outputs[0], bump.inputs["Height"]); k.new(bump.outputs[0], b.inputs["Normal"]); k.new(b.outputs[0], o.inputs[0])


def skyer(n, k, o):
    a, e = n.new("ShaderNodeAttribute"), n.new("ShaderNodeEmission"); a.attribute_name = "tint"
    k.new(a.outputs["Color"], e.inputs[0]); k.new(e.outputs[0], o.inputs[0])


STONE, SKY = mat("Stone", stone), mat("Sky", skyer)


def mesh(name, v, f, c, m, col):
    d = bpy.data.meshes.new(name); d.from_pydata(v.tolist(), [], f.tolist())
    a = d.attributes.new("tint", "FLOAT_COLOR", "POINT" if len(c) == len(v) and name == "sky" else "FACE")
    a.data.foreach_set("color", np.c_[c, np.ones(len(c))].astype(np.float32).ravel())
    d.materials.append(m); o = bpy.data.objects.new(name, d); col.objects.link(o); return o


def coll(name):
    c = bpy.data.collections.new(name); S.collection.children.link(c); return c


land, solid, rigc = coll("Land"), coll("Destruction"), coll("CameraRig")
for n in ("near", "far", "crags", "bed", "sky"):
    o = mesh(n, L[n + "_v"], L[n + "_f"], L[n + "_c"], SKY if n == "sky" else STONE, land)
    if n == "sky":
        o.visible_diffuse = True; o.visible_shadow = False
pos, rot, born, size, kind = L["pos"], L["rot"], L["born"], L["size"], L["kind"]
np_ = int(L["plates"])
base = [mesh(f"stone{k}", L[f"stone{k}_v"], L[f"stone{k}_f"], L[f"stone{k}_c"], STONE, solid) for k in range(6)]
frames = fr(np.arange(601) / 60)
for j in range(pos.shape[1]):
    if j < np_:
        o = mesh(f"Plate_{j:03d}", L[f"plate{j}_v"], L[f"plate{j}_f"], L[f"plate{j}_c"], STONE, solid)
    else:
        o = bpy.data.objects.new(f"Rock_{j - np_:03d}", base[int(kind[j])].data); solid.objects.link(o)
        o.scale = [size[j]] * 3
    o.rotation_mode = "QUATERNION"
    a = bpy.data.actions.new(o.name); o.animation_data_create().action = a
    for path, V in (("location", pos[:, j]), ("rotation_quaternion", rot[:, j])):
        for c in range(V.shape[1]):
            fc = a.fcurve_ensure_for_datablock(o, path, index=c)
            fc.keyframe_points.add(601); fc.keyframe_points.foreach_set("co", np.stack([frames, V[:, c]], 1).ravel()); fc.keyframe_points.foreach_set("interpolation", [1] * 601); fc.update()
    if j >= np_:  # до своего мига камня нет
        for path in ("hide_render", "hide_viewport"):
            fc = a.fcurve_ensure_for_datablock(o, path)
            fc.keyframe_points.add(2); fc.keyframe_points.foreach_set("co", [0, 1, math.floor(fr(born[j])), 0]); fc.keyframe_points.foreach_set("interpolation", [0, 0]); fc.update()
for o in base:
    bpy.data.objects.remove(o)

# ------------------------------------------------ камера
mt = lambda n: bpy.data.objects.new(n, None)
root, target, roll, shake = (mt(n) for n in ("CameraRoot", "CameraTarget", "CameraRoll", "CameraShake"))
cam = bpy.data.objects.new("CameraLens", bpy.data.cameras.new("CameraLens"))
for o in (root, target, roll, shake, cam):
    rigc.objects.link(o)
c = root.constraints.new("TRACK_TO"); c.target, c.track_axis, c.up_axis = target, "TRACK_NEGATIVE_Z", "UP_Y"
roll.parent, shake.parent, cam.parent = root, roll, shake
S.camera = cam; cam.data.clip_end = 900; cam.data.sensor_width = 36
b, bb = -BALL[1], -BOOM[1]
# время, глаз (вперёд, вправо, вверх), цель, угол обзора по вертикали, крен, H: остановка, C: склейка
KEYS = [
    (0, (9.6, 2.4, 1.75), (0, .95, 3.0), 40, 0, "S"), (.95, (8.4, 3.7, 1.6), (0, .8, 3.0), 40, 0, "S"), (1.22, (5.2, 7.2, 1.7), (.3, .1, 3.0), 41, -1, "S"), (1.48, (2.0, 9.6, 1.7), (.3, 0, 3.0), 44, -2, "S"),
    (1.60, (2.6, 9.9, 1.8), (2.2, 0, 2.9), 48, -2, "S"), (1.72, (8.0, 10.4, 1.9), (9.2, 0, 2.8), 52, -1, "S"), (1.86, (14.2, 10.2, 2.0), (15.0, 0, 3.0), 54, 1, "S"), (2.06, (16.6, 10.6, 2.1), (16.9, 0, 3.6), 57, 3, "S"),
    (T.HIT, (18.0, 11.6, 2.0), (18.7, 0, 3.2), 57, 4, "S"), (2.34, (18.4, 14.6, 2.6), (19.6, 0, 4.0), 57, 2, "S"), (2.75, (19.9, 17.6, 3.6), (21.0, 0, 5.3), 55, 0, "S"), (3.4, (20.2, 19.0, 3.9), (21.6, 0, 5.9), 53, 0, "S"),
    (4.5, (21.0, 19.4, 3.3), (21.9, 0, 6.0), 52, 0, "S"), (T.COLLAPSE - .005, (21.8, 18.8, 2.8), (22.2, 0, 6.0), 54, 1, "H"),
    (T.COLLAPSE, (bb + 21.5, 5.0, 4.9), (bb, 0, 4.1), 50, 0, "C"), (5.72, (bb + 20.0, 4.6, 4.6), (bb, 0, 4.1), 48, 0, "S"), (T.PEAK + .03, (bb + 20.2, 4.6, 4.6), (bb, 0, 4.2), 50, 0, "S"), (6.2, (bb + 25.0, 5.0, 6.0), (bb, 0, 4.4), 52, 0, "S"),
    (6.7, (bb + 23.0, 4.6, 6.2), (bb - 3, 0, 3.8), 48, 0, "S"), (7.6, (bb + 7, 3.6, 5.6), (14.5, .1, 2.9), 42, 0, "S"), (8.6, (bb + .4, 3.0, 4.6), (13.9, .1, 2.75), 41, 0, "S"), (10, (bb - 1.0, 2.8, 4.2), (13.9, .1, 2.75), 40, 0, "H"),
]


def key(o, path, t, v, kind):
    setattr(o, path, v)
    o.keyframe_insert(path, frame=fr(t) - (.5 if kind == "C" else 0))


def fcs(o):
    return [c for l in o.animation_data.action.layers for s in l.strips for g in s.channelbags for c in g.fcurves]


for t, e, at, fov, rl, kind in KEYS:
    key(root, "location", t, W(*e), kind); key(target, "location", t, W(*at), kind)
    key(roll, "rotation_euler", t, (0, 0, math.radians(rl)), kind)
    key(cam.data, "lens", t, 36 * 9 / 16 / 2 / math.tan(math.radians(fov) / 2), kind)
cut = fr(T.COLLAPSE)
for o in (root, target, roll, cam.data):
    for c in fcs(o):
        c.auto_smoothing = "CONT_ACCEL"
        for k in c.keyframe_points:
            k.interpolation = "BEZIER"; k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
            if cut - 3 < k.co.x < cut - .6:
                k.interpolation = "CONSTANT"
        c.update()
# независимые импульсы: шаг, удар (вниз), сфера, взрыв, отголосок. Затухают по времени, не по кадрам
IMP = [(T.LAND, .07, 9, 30), (T.HIT, .55, 6, 24), (T.COLLAPSE, .35, 5, 26), (T.PEAK, .4, 5, 30), (T.BLAST, 1.0, 3.2, 21), (6.9, .07, 2, 15)] + [(p, .12, 7, 20) for p in T.PULSES]
ts = np.arange(0, 2401)
off = np.zeros((2401, 3)); ang = np.zeros(2401)
for n, (t0, amp, damp, fq) in enumerate(IMP):
    u = ts / 240 - t0
    e = np.where(u >= 0, amp * np.exp(-damp * np.clip(u, 0, 9)) * np.clip(u * 60, 0, 1), 0)
    off[:, 1] -= e * np.cos(u * fq) * .6  # главный толчок вниз
    off[:, 0] += e * np.sin(u * fq * 1.31 + n) * .28
    ang += e * np.sin(u * fq * .83 + n * 2) * .022
lo = np.clip((ts / 240 - T.LOAD) / .6, 0, 1) * (ts / 240 < T.COLLAPSE)
off[:, 1] += lo * .025 * np.sin(ts / 240 * 75); off[:, 0] += lo * .02 * np.sin(ts / 240 * 61)
a = bpy.data.actions.new("CameraShake"); shake.animation_data_create().action = a
for path, V in (("location", off[:, :2]), ("rotation_euler", np.stack([0 * ang, 0 * ang, ang], 1))):
    for c in range(V.shape[1]):
        fc = a.fcurve_ensure_for_datablock(shake, path, index=c)
        fc.keyframe_points.add(2401); fc.keyframe_points.foreach_set("co", np.stack([ts + 1, V[:, c]], 1).ravel()); fc.keyframe_points.foreach_set("interpolation", [1] * 2401); fc.update()

# ------------------------------------------------ свет: силой управляет время
def lamp(name, kind_, p, color, size_, keys, aim=None):
    d = bpy.data.lights.new(name, kind_); d.color = color
    if kind_ == "AREA":
        d.size = size_
    elif kind_ != "SUN":
        d.shadow_soft_size = size_
    o = bpy.data.objects.new(name, d); o.location = p; S.collection.objects.link(o)
    if aim is not None:
        o.rotation_euler = (Vector(aim) - o.location).to_track_quat("-Z", "Y").to_euler()
    for t, e in keys:
        d.energy = e; d.keyframe_insert("energy", frame=fr(t))
    for c in fcs(d):
        for k in c.keyframe_points:
            k.interpolation = "LINEAR"
    return o


BLUE, CY = (.05, .42, 1), (.25, .75, 1)
lamp("Moon", "SUN", (0, 0, 20), (.42, .58, .9), .2, [(0, .5), (10, .5)], (6, -7, 0))
key_ = lamp("Key", "AREA", (0, 0, 0), (.7, .85, 1), 5, [(0, 900), (1.2, 620), (5.1, 330), (T.COLLAPSE, 330), (6.6, 420), (8, 1100), (10, 1200)])
rim = lamp("Rim", "AREA", (0, 0, 0), BLUE, 3, [(0, 60), (.4, 200), (1, 900), (1.9, 1100), (2.3, 700), (5.1, 900), (5.2, 300), (7, 260), (8.2, 800), (9.6, 420)])
for t in np.arange(0, 10.01, .05):
    f = -float(np.load(out / "hero.npz")["root"][min(2400, int(t * 240))]) if False else 0
hr = np.load(out / "hero.npz")["root"]
for o, d in ((key_, W(5.5, 6.5, 8)), (rim, W(-4.5, -3, 4.5))):  # едут за героем
    for t in np.arange(0, 10.01, 1 / 30):
        p = Vector((0, -hr[min(2400, int(round(t * 240)))], 3))
        o.location = p + d; o.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        o.keyframe_insert("location", frame=fr(t))
ring = lamp("RingLight", "POINT", (0, -.3, .5), BLUE, 2.5, [(0, 0), (.6, 10), (1.1, 260), (1.6, 300), (2.1, 0), (10, 0)])
hit = lamp("ImpactLight", "POINT", HIT + [0, 0, 1.4], CY, .8, [(0, 0), (T.HIT - .005, 0), (T.HIT, 12000), (T.HIT + .1, 5000), (T.HIT + .5, 900), (3.2, 120), (5.1, 120), (5.2, 0), (10, 0)])
sph = lamp("SphereLight", "POINT", BALL - [0, 0, .6], CY, 2.6, [(0, 0), (2.25, 0), (2.9, 2600), (3.5, 3000), (3.58, 4500), (3.8, 3000), (4.5, 3400), (5.1, 5000), (T.COLLAPSE, 6000), (5.5, 6500), (5.72, 14000), (T.PEAK, 26000), (T.BLAST, 20000), (6.3, 4200), (6.8, 900), (7.6, 200), (8.6, 0), (10, 0)])
S.world = bpy.data.worlds.new("Night"); S.world.use_nodes = True
S.world.node_tree.nodes["Background"].inputs[0].default_value = (.03, .05, .085, 1); S.world.node_tree.nodes["Background"].inputs[1].default_value = .35

# ------------------------------------------------ запись камеры: по ней считаются ленты и её повторяет Roblox
S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = 3840, 2160, 50
S.frame_start, S.frame_end, S.render.fps = 1, 2400, 240
eye, q, fov = np.zeros((2401, 3)), np.zeros((2401, 4)), np.zeros(2401)
hide = [o for o in bpy.data.objects if o.name.startswith(("Plate_", "Rock_", "pelvis", "torso", "head", "hair"))]
# считаем риг сами, без перерисовки сотен тел
curve = lambda o, p, i: next(c for c in fcs(o) if c.data_path == p and c.array_index == i)
for i in range(2401):
    f = i + 1
    e = Vector([curve_(f) for curve_ in [lambda f, c=curve(root, "location", k): c.evaluate(f) for k in range(3)]]) if i == 0 else Vector([c.evaluate(f) for c in EC])
    if i == 0:
        EC = [curve(root, "location", k) for k in range(3)]; TC = [curve(target, "location", k) for k in range(3)]; RC = curve(roll, "rotation_euler", 2); LC = curve(cam.data, "lens", 0)
    tg = Vector([c.evaluate(f) for c in TC])
    m = (tg - e).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    m = Matrix.Translation(e) @ m @ Matrix.Rotation(RC.evaluate(f), 4, "Z") @ Matrix.Translation((off[i, 0], off[i, 1], 0)) @ Matrix.Rotation(ang[i], 4, "Z")
    eye[i], q[i] = m.translation, m.to_quaternion()
    fov[i] = math.degrees(2 * math.atan(36 * 9 / 16 / 2 / LC.evaluate(f)))
    if i and q[i] @ q[i - 1] < 0:
        q[i] *= -1
for i in (0, 400, 1000, 2000):  # сверка с настоящим ригом
    S.frame_set(i + 1)
    assert (cam.matrix_world.translation - Vector(eye[i])).length < 2e-3, (i, cam.matrix_world.translation, eye[i])
np.savez_compressed(out / "camera.npz", eye=eye, rot=q, fov=fov)
step = 240 // int((sys.argv[2:] + ["30"])[0])
json.dump([[i / 240, -eye[i, 0], eye[i, 2], eye[i, 1]] for i in range(0, 2400, step)], open(out / "camera.json", "w"))

# обработчик: в Blender ленты подгружаются сами, пока листаешь время
txt = bpy.data.texts.new("azure_fx.py"); txt.write((Path(__file__).parent / "ribbons.py").read_text().replace("FOLDER = None", 'FOLDER = bpy.path.abspath("//fx")')); txt.use_module = True
import ribbons
ribbons.setup(S)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "AzureCataclysm_Development.blend"), compress=True)
print("сцена готова, кадров камеры", len(range(0, 2400, step)))
