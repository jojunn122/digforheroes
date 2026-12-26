"""Снимки карты без Studio: порт, острова и окружение мира.
python3 tools/map.py папка/имя --world 3 --views top,bridge,spawn      имя_top.png, имя_bridge.png...
Виды: top, wide, far, bridge, square, inn, smith, navigator, merchant, hall, kraken, ship, light, gate, dock, deck, spawn, isle, sea, pit (см. tests/mapshot.luau).
--sheet 2: ещё и общая картинка в два столбца. Окружение: BUSY, DIG, TOUCH, NOMESH (без гладких моделей), HAZE. Текстур Roblox тут нет, тени и дымка свои, примерные.
Нужны lune, gcc и Pillow."""
import argparse, os, subprocess, tempfile
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("out"); ap.add_argument("--world", default="1"); ap.add_argument("--views", default="top,bridge,square,spawn")
ap.add_argument("--size", default="1280x720"); ap.add_argument("--ss", default="2"); ap.add_argument("--sheet", type=int, default=0)
a = ap.parse_args()
W, H = map(int, a.size.split("x"))
here = os.path.dirname(os.path.abspath(__file__))
with tempfile.TemporaryDirectory() as tmp:
    exe, raw = os.path.join(tmp, "film"), os.path.join(tmp, "a.bin")
    subprocess.run(["gcc", "-O3", "-march=native", "-fopenmp", "-o", exe, os.path.join(here, "film.c"), "-lm"], check=True)
    subprocess.run(["lune", "run", "tests/mapshot.luau", raw, a.world, a.views], check=True, cwd=os.path.dirname(here))
    names, shots = a.views.split(","), []
    env = dict(os.environ, SS=a.ss, SUN="1", HAZE=os.environ.get("HAZE", "0.0004"))
    b = subprocess.run([exe, raw, str(W), str(H)], stdout=subprocess.PIPE, env=env, check=True).stdout
    n = W * H * 3
    for i, name in enumerate(names):
        im = Image.frombytes("RGB", (W, H), b[i * n:(i + 1) * n])
        im.save(f"{a.out}_{name}.png"); shots.append(im)
    if a.sheet:
        c = a.sheet; tw, th = W // 4 * 3, H // 4 * 3
        sheet = Image.new("RGB", (tw * c, th * ((len(shots) + c - 1) // c)))
        for i, im in enumerate(shots):
            sheet.paste(im.resize((tw, th), Image.LANCZOS), (i % c * tw, i // c * th))
        sheet.save(a.out + "_sheet.png")
print("saved", a.out)
