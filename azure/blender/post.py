#!/usr/bin/env python3
"""СБОРКА РОЛИКА: python post.py папка_кадров куда.mp4 [к/с]. Кадр удара: за миг до касания темнее, потом бело-синий силуэт 0.045 с, потом цвет возвращается. Длится по времени, не по кадрам."""
import math, subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).parent))
import clock as T
fs, fps = sorted(Path(sys.argv[1]).glob("*.png")), (sys.argv[3:] + ["30"])[0]
w, h = Image.open(fs[0]).size
ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", fps, "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sys.argv[2]], stdin=subprocess.PIPE)
for f in fs:
    a = np.asarray(Image.open(f).convert("RGB")).astype(np.float32) / 255
    u = (int(f.stem) - 1) / 240 - T.HIT
    if -0.07 < u < 0:
        a = a * (1 - .45 * T.smooth(-.07, -.015, u))
    elif 0 <= u < .35:
        k = 1 if u < .045 else math.exp(-(u - .045) * 16)
        g = np.clip((a @ [.3, .59, .11] - .22) * 2.6, 0, 1)[..., None]
        a = a * (1 - k) + k * (g * np.array([.9, 1, 1]) + (1 - g) * np.array([.01, .04, .13]))
    ff.stdin.write((np.clip(a, 0, 1) * 255).astype(np.uint8).tobytes())
ff.stdin.close(); sys.exit(ff.wait())
