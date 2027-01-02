#!/usr/bin/env python3
"""Записи для игры: python game.py папка -> src/shared/SplitterClipData.luau (Ground, Air, 120 кадров в секунду) и splitter/data/Cine.luau (сцена на 10 секунд, 60).
Формат общий с celestial/blender/game.py, читает src/shared/AzureClip.luau. Сустав handR здесь это само бисенто."""
import re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
src = (ROOT / "celestial/blender/game.py").read_text()
src = re.sub(r'\nwrite\(ROOT.*', "", src, flags=re.S).replace("celestial/blender/game.py, читает", "splitter/blender/game.py, читает").replace("__file__", repr(str(ROOT / "celestial/blender/game.py")))
src = src.replace("np.maximum(p[:, k, 1], .28)", "np.maximum(p[:, k, 1], .44)")
exec(src)
write(ROOT / "src/shared/SplitterClipData.luau", "ЗАПИСЬ УДАРА World Splitter из Blender", [("Ground", "SplitGround", 2, 1.0, 2.1), ("Air", "SplitAir", 2, 1.0, 2.1)])
write(ROOT / "splitter/data/Cine.luau", "СЦЕНА World Splitter на 10 секунд", [("Cine", "SplitCine", 4, 4.083, 10)])
