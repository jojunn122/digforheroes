"""Лист кадров: python sheet.py папка_кадров куда.jpg столбцов [секунды]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw
src, to, n = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3])
fs = sorted(src.glob("*.png")) if len(sys.argv) < 5 else [src / f"{round(float(x) * 240) + 1:05d}.png" for x in sys.argv[4].split(",")]
ims = [Image.open(f).convert("RGB") for f in fs]
w, h = ims[0].size
o = Image.new("RGB", (w * n, h * -(-len(ims) // n)))
for i, (f, im) in enumerate(zip(fs, ims)):
    ImageDraw.Draw(im).text((6, 4), f"{(int(f.stem) - 1) / 240:.2f}", fill=(255, 200, 60)); o.paste(im, (i % n * w, i // n * h))
o.save(to, quality=88)
