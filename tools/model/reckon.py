#!/usr/bin/env python3
"""Мастер-анимация пробуждения Korrag в Blender: python reckon.py папка (в ней уже лежит Korrag.blend от blend.py).
Движение берёт из игры (reckon_dump.luau, 240 раз в секунду), кладёт на скелет кватернионами и камеру. Пишет:
Korrag_Reckoning.blend (240 к/с, 2400 кадров, три действия в NLA) и три FBX: MASTER_240FPS, CINEMATIC_120FPS, GAMEPLAY_60FPS. Ошибку прореживания считает и печатает."""
import json, math, subprocess, sys
from pathlib import Path
import bpy
from mathutils import Matrix, Quaternion, Vector

out, root = Path(sys.argv[1]).resolve(), Path(__file__).resolve().parents[2]
if not (out / "reckon.json").exists() or "--fresh" in sys.argv:
    subprocess.run(["lune", "run", "tools/model/reckon_dump.luau", str(out / "reckon.json")], cwd=root, check=True)
data = json.loads((out / "reckon.json").read_text())
bpy.ops.wm.open_mainfile(filepath=str(out / "Korrag.blend"))
S, arm, cam = bpy.context.scene, bpy.data.objects["Rig"], bpy.data.objects["Cam"]
N = len(data["cam"])
C = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # оси Roblox -> оси модели


def world(r):
    m = C @ Matrix((r[3:6], r[6:9], r[9:12])) @ C.transposed()
    return Matrix.Translation(C @ Vector(r[:3])) @ m.to_4x4()


bones = [b for b in arm.data.bones if b.name in data["joints"]]
bones.sort(key=lambda b: len(b.parent_recursive))
pose = {b.name: [world(r) @ Matrix.Translation(-b.head_local) @ b.matrix_local for r in data["joints"][b.name]] for b in bones}
track = {}
for b in bones:
    up = b.parent if b.parent and b.parent.name in pose else None
    rest = (up.matrix_local.inverted() @ b.matrix_local) if up else b.matrix_local
    loc, rot, last = [], [], None
    for f in range(N):
        base = (pose[up.name][f] @ rest) if up else rest
        l, q, _ = (base.inverted() @ pose[b.name][f]).decompose()
        if last and q.dot(last) < 0:
            q.negate()  # знак кватерниона не скачет: иначе сустав провернётся
        last = q.copy()
        loc.append(l), rot.append(q)
    track[b.name] = (loc, rot)
eye, turn, lens, last = [], [], [], None
for r in data["cam"]:
    l, q, _ = (world(r) @ (C.to_4x4() @ Matrix.Identity(4))).decompose()
    if last and q.dot(last) < 0:
        q.negate()
    last = q.copy()
    eye.append(l), turn.append(q)
    lens.append(cam.data.sensor_width * 9 / 16 / 2 / math.tan(math.radians(r[12]) / 2))
arm.animation_data_create(), cam.animation_data_create(), cam.data.animation_data_create()
for b in arm.pose.bones:
    b.rotation_mode = "QUATERNION"
cam.rotation_mode = "QUATERNION"


def curve(act, owner, path, i, values, step, group=""):
    c = act.fcurve_ensure_for_datablock(owner, path, index=i, group_name=group)
    keep = values[::step] if (len(values) - 1) % step == 0 else values[::step] + [values[-1]]
    c.keyframe_points.add(len(keep))
    c.keyframe_points.foreach_set("co", [x for k, v in enumerate(keep) for x in (min(k * step, len(values) - 1) / step + 1, v)])
    for k in c.keyframe_points:
        k.interpolation, k.handle_left_type, k.handle_right_type = "BEZIER", "AUTO_CLAMPED", "AUTO_CLAMPED"
    c.update()


acts = {}
for name, step in (("MASTER_240FPS", 1), ("CINEMATIC_120FPS", 2), ("GAMEPLAY_60FPS", 4)):
    a, k, z = bpy.data.actions.new(name), bpy.data.actions.new(name + "_CAMERA"), bpy.data.actions.new(name + "_LENS")
    arm.animation_data.action, cam.animation_data.action, cam.data.animation_data.action = a, k, z
    for b, (loc, rot) in track.items():
        for i in range(3):
            curve(a, arm, f'pose.bones["{b}"].location', i, [v[i] for v in loc], step, b)
        for i in range(4):
            curve(a, arm, f'pose.bones["{b}"].rotation_quaternion', i, [v[i] for v in rot], step, b)
    for i in range(3):
        curve(k, cam, "location", i, [v[i] for v in eye], step)
    for i in range(4):
        curve(k, cam, "rotation_quaternion", i, [v[i] for v in turn], step)
    curve(z, cam.data, "lens", 0, lens, step)
    a.use_fake_user = k.use_fake_user = z.use_fake_user = True
    acts[name] = (a, k, z, 240 // step, (N + step - 1) // step)
    # сколько теряет прореживание: худшее отклонение положения сустава, в стадах
    worst = 0
    if step > 1:
        for b, (loc, _) in track.items():
            cs = [a.fcurve_ensure_for_datablock(arm, f'pose.bones["{b}"].location', index=i) for i in range(3)]
            worst = max(worst, max((Vector([c.evaluate(f / step + 1) for c in cs]) - loc[f]).length for f in range(0, N, 3)))
    bpy.context.view_layer.update()
    S.render.fps, S.frame_start, S.frame_end = 240 // step, 1, acts[name][4]
    for o in S.objects:
        o.select_set(o == arm or o.parent == arm or o == cam)
    bpy.ops.export_scene.fbx(filepath=str(out / f"Korrag_{name}.fbx"), use_selection=True, add_leaf_bones=False, bake_anim=True, bake_anim_step=1, bake_anim_simplify_factor=0, bake_anim_use_nla_strips=False, bake_anim_use_all_actions=False)
    print(f"{name}: {240 // step} к/с, {acts[name][4]} кадров, худшее отклонение {worst:.4f}", flush=True)
a, k, z, _, _ = acts["MASTER_240FPS"]
arm.animation_data.action, cam.animation_data.action, cam.data.animation_data.action = a, k, z
S.render.fps, S.render.fps_base, S.frame_start, S.frame_end = 240, 1, 1, N
S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = 3840, 2160, 100
for t, n in ((0, "STANCE"), (0.9, "EYES"), (1.5, "ROAR"), (2.05, "BURST"), (2.75, "ARMOR"), (3.35, "PROUD"), (5, "LIFT"), (6.6, "HELD"), (8.35, "COIL"), (9, "HIT")):
    S.timeline_markers.new(n, frame=round(t * 240) + 1)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Korrag_Reckoning.blend"))
if "--look" in sys.argv:
    S.render.resolution_x, S.render.resolution_y, S.cycles.samples = 640, 360, 8
    for f in (100, 420, 560, 1000, 1700, 2100, 2150, 2200):
        S.frame_set(f)
        S.render.filepath = str(out / f"look_{f}.png")
        bpy.ops.render.render(write_still=True)
