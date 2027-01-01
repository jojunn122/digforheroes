#!/usr/bin/env python3
"""Рисует листы иконок для меню: assets/icons/ores.png, relics.png, gear.png и loot.png (сокровища мировых боссов), 1024x1024, по 5 в ряд, прозрачный фон.
Запуск после сборки: python3 tools/icons.py (все листы) или python3 tools/icons.py loot (только названные). Те же модели, что в шахте (src/shared/Trinkets.luau и Regalia.luau).
Снимаем дважды, на чёрном и на белом фоне: разница между ними и есть прозрачность. Потом у иконки обводка."""
import os, shutil, subprocess, sys, tempfile
from PIL import Image, ImageChops, ImageFilter
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = 204
tmp = tempfile.mkdtemp()
out = os.path.join(root, "assets/icons"); os.makedirs(out, exist_ok=True)
def shot(what, sky, rows):
    f = os.path.join(tmp, what + sky[0])
    subprocess.run([sys.executable, "tools/film.py", "Bozzo", what, f, "--size", f"{CELL * 10}x{CELL * 2 * rows}", "--tiles", "1x1", "--tw", str(CELL * 10), "--novideo", "--fps", "20", "--ss", "2"],
                   cwd=root, env=dict(os.environ, ICON="1", SKY=sky), check=True, stdout=subprocess.DEVNULL)
    im = Image.open(f + ".png").convert("RGB")
    im.paste((0, 0, 0) if sky[0] == "0" else (255, 255, 255), (0, 0, 60, 20))  # номер кадра в углу
    return im
for what, rows in (("ores", 5), ("relics", 3), ("gear", 4), ("loot", 2), ("wares", 5)):
    if sys.argv[1:] and what not in sys.argv[1:]:
        continue
    a, b = shot(what, "0,0,0", rows), shot(what, "1,1,1", rows)
    holes = ImageChops.subtract(b, a).split()
    alpha = ImageChops.invert(ImageChops.darker(ImageChops.darker(holes[0], holes[1]), holes[2]))
    if what == "wares":  # значки меню: дымка от света вокруг Neon не нужна
        alpha = alpha.point(lambda v: 0 if v < 120 else v)
    im = a.convert("RGBA"); im.putalpha(alpha)
    # цвет на чёрном уже умножен на прозрачность: делим обратно
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, bl, al = px[x, y]
            if 0 < al < 255:
                px[x, y] = tuple(min(255, v * 255 // al) for v in (r, g, bl)) + (al,)
    # тёмная обводка: иконка читается на любом фоне
    edge = alpha.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5))
    base = Image.new("RGBA", im.size, (24, 18, 38, 255)); base.putalpha(edge)
    base.alpha_composite(im)
    small = base.resize((CELL * 5, CELL * rows), Image.LANCZOS)
    sheet = Image.new("RGBA", (1024, 1024)); sheet.paste(small, (0, 0)); sheet.save(os.path.join(out, what + ".png"), optimize=True)
    print(what, os.path.getsize(os.path.join(out, what + ".png")) // 1024, "KB")
shutil.rmtree(tmp, ignore_errors=True)
