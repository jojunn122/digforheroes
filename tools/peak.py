"""Сколько деталей эффектов и частиц видно в самый тяжёлый миг каждого скилла и катсцены: компьютер и телефон.
python3 tools/peak.py [Герой...] [--save файл.json] [--was файл.json]    --was: сравнить телефон с прошлым замером. Около минуты на всех."""
import json, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(root, "src/shared/Heroes.luau"), encoding="utf-8").read()
args = sys.argv[1:]
def opt(k):
    if k in args:
        i = args.index(k); v = args[i + 1]; del args[i:i + 2]; return v
save, was = opt("--save"), opt("--was")
jobs = []
for m in re.finditer(r'id = "(\w+)".*?skills = \{(.*?)\n', src, re.S):
    h, sk = m.group(1), re.findall(r'name = "([^"]+)", kind = "(\w+)"', m.group(2))
    if args and h not in args:
        continue
    for i, (name, kind) in enumerate(sk):
        jobs.append((h, name, str(i + 1)))
        if kind in ("forge", "moonfall", "tsunami", "reckon"):
            jobs.append((h, name + " (cutscene)", "scene"))
env0 = dict(os.environ, COUNT="1", FPS="15", PATH=os.path.expanduser("~/.cache/dig-tools/bin") + os.pathsep + os.environ["PATH"])
def run(j):
    (h, name, what), touch = j
    env = dict(env0, **({"TOUCH": "1"} if touch else {}))
    r = subprocess.run(["lune", "run", "tests/film.luau", h, os.path.join(tempfile.gettempdir(), "peak"), what], cwd=root, env=env, capture_output=True, text=True)
    m = re.search(r"PEAK (\d+) (\d+)", r.stdout)
    return [int(m[1]), int(m[2])] if m else (print(h, name, (r.stdout + r.stderr)[-300:]) or [0, 0])
with ThreadPoolExecutor(os.cpu_count()) as ex:
    res = list(ex.map(run, [(j, t) for j in jobs for t in (0, 1)]))
out, old, tot = {}, json.load(open(was)) if was else {}, [0] * 6
print("| Герой | Скилл | Компьютер: детали + частицы | Телефон |" + (" Телефон было | Меньше на |" if was else ""))
print("|---|---|---|---|" + ("---|---|" if was else ""))
for k, (h, name, _) in enumerate(jobs):
    pc, ph = res[2 * k], res[2 * k + 1]
    key = f"{h} {name}"; out[key] = [pc, ph]
    row = f"| {h} | {name} | {pc[0]} + {pc[1]} | {ph[0]} + {ph[1]} |"
    if was and key in old:
        o = old[key][1]; row += f" {o[0]} + {o[1]} | {100 - 100 * sum(ph) / max(1, sum(o)):.0f}% |"
    print(row)
if save:
    json.dump(out, open(save, "w"))
