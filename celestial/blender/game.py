#!/usr/bin/env python3
"""Записи для игры: python game.py папка -> src/shared/CelestialClipData.luau (Ground, Air, 120 кадров в секунду) и celestial/data/Cine.luau (сцена на 10 секунд, 60).
Читает их src/shared/AzureClip.luau."""
import base64, sys
from pathlib import Path
import numpy as np
H = np.load(Path(sys.argv[1]) / "clips.npz")
ROOT = Path(__file__).resolve().parents[2]
names = list(H["names"])
JOINTS = ["pelvis", "torso", "head", "armL", "foreL", "fistL", "armR", "foreR", "fistR", "legL", "shinL", "footL", "legR", "shinR", "footR", "handR"]
at = [names.index(j) for j in JOINTS]
i16 = lambda a, s: np.round(np.clip(a / s, -1, 1) * 32767).astype("<i2")


def write(f, title, clips):
    out = ["--!nocheck", f"-- {title}. Руками не правится: пишет celestial/blender/game.py, читает src/shared/AzureClip.luau", "return {"]
    for n, name, step, release, length in clips:
        p, q = H[n + "_pos"][::step][:, at], H[n + "_rot"][::step][:, at]
        q = np.stack([q[..., 0], -q[..., 1], q[..., 3], q[..., 2]], -1)
        p = np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1)
        for j in ("footL", "footR"):
            k = JOINTS.index(j); p[:, k, 1] = np.maximum(p[:, k, 1], .28)
        raw = np.concatenate([i16(q, 1), i16(p, 16)], -1).tobytes()
        out.append(f'\t{name} = {{ frames = {len(p)}, rate = {240 // step}, release = {release}, length = {length}, text = "{base64.b64encode(raw).decode()}" }},')
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text("\n".join(out + ["}"]) + "\n"); print(f, len(f.read_text()) // 1000, "КБ")


write(ROOT / "src/shared/CelestialClipData.luau", "ЗАПИСЬ УДАРА Celestial Annihilation из Blender", [("Ground", "SunGround", 2, 1.25, 2.1), ("Air", "SunAir", 2, 1.25, 2.1)])
write(ROOT / "celestial/data/Cine.luau", "СЦЕНА Celestial Annihilation на 10 секунд", [("Cine", "SunCine", 4, 4.375, 10)])
