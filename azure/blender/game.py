#!/usr/bin/env python3
"""ДЛЯ ИГРЫ: HEAVY=1 python hero.py папка, потом python game.py папка -> src/shared/AzureClipData.luau (удары Ground и Air, 120 кадров в секунду).
Кадр x кость x (wxyz, xyz) в int16. Суставы те же, что у Rig. Оси Blender -> Roblox: (x, y, z) -> (-x, z, y)."""
import base64, sys
from pathlib import Path
import numpy as np
src = Path(sys.argv[1])
H = np.load(src / "clips.npz")
names = list(H["names"])
JOINTS = ["pelvis", "torso", "head", "armL", "foreL", "fistL", "armR", "foreR", "fistR", "legL", "shinL", "footL", "legR", "shinR", "footR", "handR"]
at = [names.index(j) for j in JOINTS]
i16 = lambda a, s: np.round(np.clip(a / s, -1, 1) * 32767).astype("<i2")
out = ["--!nocheck", "-- ЗАПИСЬ УДАРА Azure Slash из Blender. Руками не правится: пишет azure/blender/game.py, читает AzureClip.luau", "return {", "\tjoints = { " + ", ".join(f'"{j}"' for j in JOINTS) + " },"]
for n in ("Ground", "Air"):
    p, q = H[n + "_pos"][::2][:, at], H[n + "_rot"][::2][:, at]
    q = np.stack([q[..., 0], -q[..., 1], q[..., 3], q[..., 2]], -1)
    p = np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1)
    for j in ("footL", "footR"):  # щиколотка не ниже 0.28: пятка не тонет в полу
        k = JOINTS.index(j); p[:, k, 1] = np.maximum(p[:, k, 1], .28)
    raw = np.concatenate([i16(q, 1), i16(p, 16)], -1).tobytes()
    out.append(f'\t{n} = {{ frames = {len(p)}, text = "{base64.b64encode(raw).decode()}" }},')
out.append("}")
f = Path(__file__).resolve().parents[2] / "src/shared/AzureClipData.luau"
f.write_text("\n".join(out) + "\n")
print(f, len(f.read_text()) // 1000, "КБ")
