#!/usr/bin/env python3
"""Сверка FBX с мастером: python check_fbx.py папка_с_fbx hero.npz. Загружает каждый файл заново и меряет, на сколько стадов и градусов кость ушла от записи 240 к/с (и между ключами тоже)."""
import math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Quaternion
sys.path.insert(0, str(Path(__file__).parent))
import clock as T
H = np.load(sys.argv[2]); names = list(H["names"])
for f in sorted(Path(sys.argv[1]).glob("Azure_*.fbx")):
    fps = 240 if "240" in f.name else 120 if "120" in f.name or "2_8s" in f.name else 60
    play = "2_8s" in f.name
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = fps
    bpy.ops.import_scene.fbx(filepath=str(f))
    a = next(o for o in bpy.data.objects if o.type == "ARMATURE"); S = bpy.context.scene
    bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode="EDIT")
    for b in a.data.edit_bones:  # загрузчик Blender склеивает кости и прячет сдвиг таза, в самом файле он есть
        b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    r = a.animation_data.action.frame_range
    worst = worstr = 0
    base = {n: a.matrix_world.to_3x3().normalized() @ a.data.bones[n].matrix_local.to_3x3() for n in names}
    N = T.PLAY * 120 if play else 10 * fps - 1
    for k in np.linspace(0, N - 1, 60):
        t = k / fps
        m = T.warp(t) if play else t
        x = m * 240; i = min(int(x), 2399); u = x - i
        g = r[0] + k
        S.frame_set(int(g), subframe=g - int(g))
        for n in ("pelvis", "torso", "head", "handR", "footL", "footR", "fistL"):
            j = names.index(n)
            p = H["pos"][i, j] * (1 - u) + H["pos"][i + 1, j] * u
            if play:
                p = p + [0, H["root"][i] * (1 - u) + H["root"][i + 1] * u, 0]
            M = a.matrix_world @ a.pose.bones[n].matrix
            worst = max(worst, float(np.linalg.norm(np.array(M.translation) - p)))
            q = Quaternion(H["rot"][i, j] * (1 - u) + H["rot"][i + 1, j] * u).normalized(); R = M.to_3x3().normalized() @ base[n].inverted()
            d = math.degrees(R.to_quaternion().rotation_difference(q).angle) % 360; worstr = max(worstr, min(d, 360 - d))
    print(f.name, "кадров", round(r[1] - r[0] + 1), f"сдвиг не больше {worst:.4f} стада, поворот {worstr:.2f} град")
