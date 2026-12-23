"""Раскадровка движения: сверху в цвете, снизу чёрным силуэтом. По ней ставят оценки (см. .claude/skills/hero-animation).
python3 tools/strip.py Rukko 1 2 3 out_папка        скиллы 1, 2 и 3: out_папка/Rukko_1.png ... Ещё jab (ЛКМ) и life (прыжок, боль, выход, победа)
Кадры: замах, миг перед ударом, удар, стоп-кадр, возврат. --times "0,h*0.5,h,h+0.1": свои (h: удар). LEFT=1: с другой стороны, SKIN=1 или 6: скин."""
import argparse, os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("hero"); ap.add_argument("skills", nargs="+"); ap.add_argument("out")
ap.add_argument("--times", default="0,h*0.3,h*0.55,h*0.8,h-0.07,h-0.03,h,h+0.06,h+0.12,h+0.25,h+0.42,h+0.7")
ap.add_argument("--fps", default="30"); ap.add_argument("--px", type=int, default=165)
a = ap.parse_args()
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.makedirs(a.out, exist_ok=True)
tmp = tempfile.mkdtemp()
end = a.times.split(",")[-1]

def one(job):
    i, black = job
    env = dict(os.environ, EYE="body")
    if black:
        env["BLACK"] = "1"
    f = os.path.join(tmp, f"{i}{black}")
    times = {"jab": "0,0.03,0.05,0.07,0.1,0.14,0.2,0.27,0.31,0.35,0.4,0.48", "life": "0.2,0.6,0.85,1.36,1.85,2.0,2.2,2.4,2.7,3.1,4.3,4.5,4.75,5.1,5.4,5.8"}.get(i, a.times)
    n = len(times.split(","))
    to = {"jab": "0.7", "life": "7"}.get(i, "3.2")  # длинным скиллам: TO=6
    r = subprocess.run([sys.executable, "tools/film.py", a.hero, i, f, "--novideo", "--fps", {"jab": "60", "life": "20"}.get(i, a.fps), "--size", "330x330", "--tiles", f"{n}x1", "--tw", str(a.px), "--times", times, "--to", os.environ.get("TO", to)], cwd=root, env=env, capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stdout + r.stderr)
    for x in r.stdout.splitlines():
        if x.startswith("ERR"):
            print(x)
    return f + ".png"

jobs = [(i, b) for i in a.skills for b in (("",) if i == "life" else ("", "b"))]
with ThreadPoolExecutor(os.cpu_count()) as ex:
    done = dict(zip(jobs, ex.map(one, jobs)))
for i in a.skills:
    if i == "life":
        Image.open(done[(i, "")]).save(os.path.join(a.out, f"{a.hero}_life.png"))
        continue
    p, q = Image.open(done[(i, "")]), Image.open(done[(i, "b")])
    im = Image.new("RGB", (p.width, p.height + q.height)); im.paste(p, (0, 0)); im.paste(q, (0, p.height))
    im.save(os.path.join(a.out, f"{a.hero}_{i}.png"))
    print(os.path.join(a.out, f"{a.hero}_{i}.png"))
