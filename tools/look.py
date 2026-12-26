#!/usr/bin/env python3
"""Скилл со всех нужных сторон на одной картинке, по строке на вид. Готовое видео снимает tools/film.py.
python3 tools/look.py Hodrek 3 папка/имя                     вперёд, прямо вниз, наискосок, сбоку, скин игрока, телефон
python3 tools/look.py Hodrek 3 папка/имя --was c909dc6       под каждой строкой тот же миг «было» (коммит, ветка или путь к .rbxl)
Ещё: --times "h-0.1,h,h+0.2,h+0.6" (h: миг удара), --views вперёд,вниз, --tw 480 (ширина кадра), --place путь.rbxl (что снимать, по умолчанию свежая сборка src).
Последняя строка каждого вида: PEAK детали частицы."""
import argparse, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont

VIEWS = {
    "вперёд": {}, "вниз": {"DOWN": "1", "EYE": "dive", "DEPTH": "3"}, "наискосок": {"DOWN": "2", "DEPTH": "2"},
    "сбоку": {"EYE": "side"}, "скин": {"SKIN": "1"}, "скин6": {"SKIN": "6"}, "телефон": {"TOUCH": "1"}, "nomesh": {"NOMESH": "1"},
}
ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("hero"); ap.add_argument("skill"); ap.add_argument("out")
ap.add_argument("--was"); ap.add_argument("--place"); ap.add_argument("--times", default="h-0.1,h+0.05,h+0.25,h+0.7")
ap.add_argument("--views", default="вперёд,вниз,наискосок,сбоку,скин,телефон"); ap.add_argument("--tw", type=int, default=480)
a = ap.parse_args()
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tmp = tempfile.mkdtemp()
views = a.views.split(",")
for v in views:
    if v not in VIEWS:
        sys.exit(f"нет вида {v}, есть: {', '.join(VIEWS)}")

def build(what, name):
    """путь к .rbxl как есть, коммит собираем в стороне: рабочую папку не трогаем"""
    if what and what.endswith(".rbxl"):
        return os.path.abspath(what)
    src, out = root, os.path.join(tmp, name + ".rbxl")
    if what:
        src = os.path.join(tmp, name); os.mkdir(src)
        tar = subprocess.run(["git", "archive", what], cwd=root, check=True, stdout=subprocess.PIPE).stdout
        subprocess.run(["tar", "x", "-C", src], input=tar, check=True)
    subprocess.run(["rojo", "build", "-o", out], cwd=src, check=True, stdout=subprocess.DEVNULL)
    return out

n = len(a.times.split(","))
sides = [("стало" if a.was else "", build(a.place, "new"))] + ([("было", build(a.was, "old"))] if a.was else [])
jobs = [(v, s, p) for v in views for s, p in sides]

def shoot(j):
    k, (v, side, place) = j
    out = os.path.join(tmp, f"s{k}")
    env = dict(os.environ, PLACE=place, OMP_NUM_THREADS="1", **VIEWS[v])
    r = subprocess.run([sys.executable, "tools/film.py", a.hero, a.skill, out, "--size", "960x540", "--tiles", f"{n}x1", "--tw", str(a.tw), "--novideo", "--times", a.times],
                       cwd=root, env=env, capture_output=True, text=True)
    log = r.stdout + r.stderr
    bad = [l[:200] for l in log.splitlines() if re.search(r"\bERR|Error|error", l)]
    peak = re.search(r"PEAK \d+ \d+", log)
    return out + ".png", bad, peak and peak[0]

with ThreadPoolExecutor(os.cpu_count()) as ex:
    res = list(ex.map(shoot, enumerate(jobs)))
rows = [(j, Image.open(f).convert("RGB")) if os.path.exists(f) else (j, None) for j, (f, _, _) in zip(jobs, res)]
h = a.tw * 540 // 960 + 26
sheet = Image.new("RGB", (n * a.tw, len(rows) * h), (18, 20, 28)); d = ImageDraw.Draw(sheet)
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
fail = 0
for k, (((v, side, _), im), (_, bad, peak)) in enumerate(zip(rows, res)):
    d.text((8, k * h + 3), f"{a.hero} {a.skill}, {v} {side.upper()}  {peak or ''}", font=font, fill="white")
    if im:
        sheet.paste(im, (0, k * h + 26))
    print(v, side, peak or "НЕ СНЯЛОСЬ", *bad[:4])
    fail += im is None or len(bad) > 0
os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
sheet.save(a.out + ".png")
print("saved", a.out + ".png")
sys.exit(fail > 0)
