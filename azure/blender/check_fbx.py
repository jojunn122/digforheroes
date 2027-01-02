#!/usr/bin/env python3
"""Сверка FBX с записью: python check_fbx.py папка. Загружает каждый AzureSlash_*.fbx заново и меряет, на сколько стадов и градусов кости ушли от clips.npz."""
import math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Quaternion
D = Path(sys.argv[1]); H = np.load(D / "clips.npz"); names = list(H["names"])
for f in sorted(D.glob("AzureSlash_*.fbx")):
    clip = f.stem.split("_")[1]; P, R = H[clip + "_pos"], H[clip + "_rot"]
    bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = 240
    bpy.ops.import_scene.fbx(filepath=str(f))
    a = next(o for o in bpy.data.objects if o.type == "ARMATURE"); bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode="EDIT")
    for b in a.data.edit_bones:  # загрузчик Blender склеивает кости и прячет сдвиг таза, в самом файле он есть
        b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT"); first = a.animation_data.action.frame_range[0]
    w = wr = 0
    for i in np.linspace(0, len(P) - 1, 40).astype(int):
        S.frame_set(int(first) + int(i))
        for n in ("pelvis", "torso", "head", "handR", "footL", "footR", "fistL"):
            j = names.index(n); M = a.matrix_world @ a.pose.bones[n].matrix
            w = max(w, float(np.linalg.norm(np.array(M.translation) - P[i, j])))
            b = a.matrix_world.to_3x3().normalized() @ a.data.bones[n].matrix_local.to_3x3()
            d = math.degrees((M.to_3x3().normalized() @ b.inverted()).to_quaternion().rotation_difference(Quaternion(R[i, j])).angle) % 360; wr = max(wr, min(d, 360 - d))
    print(f.name, "кадров", len(P) - 1, f"сдвиг {w:.4f} стада, поворот {wr:.2f} град")
