#!/usr/bin/env python3
"""Записи для игры: python game.py папка -> src/shared/SeismicClipData.luau (Ground, Air, 120 кадров в секунду) и seismic/data/Cine.luau (сцена на 10 секунд, 60).
Формат общий с celestial/blender/game.py, читает src/shared/AzureClip.luau."""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
src = (ROOT / "celestial/blender/game.py").read_text()
src = re.sub(r'\nwrite\(ROOT.*', "", src, flags=re.S).replace("celestial/blender/game.py, читает", "seismic/blender/game.py, читает").replace("__file__", repr(str(ROOT / "celestial/blender/game.py")))
src = src.replace("np.maximum(p[:, k, 1], .28)", "np.maximum(p[:, k, 1], .44)")
exec(src)
write(ROOT / "src/shared/SeismicClipData.luau", "ЗАПИСЬ УДАРА Seismic Devastation из Blender", [("Ground", "QuakeGround", 2, .68, 1.45), ("Air", "QuakeAir", 2, .68, 1.45)])
write(ROOT / "seismic/data/Cine.luau", "СЦЕНА Seismic Devastation на 10 секунд", [("Cine", "QuakeCine", 4, 3.46, 10)])
