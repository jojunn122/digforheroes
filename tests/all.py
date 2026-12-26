#!/usr/bin/env python3
"""Все тесты из AGENTS.md сразу, по числу ядер. Запуск: python3 tests/all.py [часть имени или Герой...] [--bot]
Без слов гоняет всё, кроме бота. --bot добавляет бота. Хороший конец: строка ALL PASS."""
import concurrent.futures as cf, os, re, subprocess, sys, time

HEROES = [m for m in re.findall(r'id = "(\w+)"[^\n]*\n[^\n]*', open(os.path.join(os.path.dirname(__file__), "../src/shared/Heroes.luau"), encoding="utf-8").read())]

T = [
    "rejoin store", "rejoin nostore", "rejoin live", "gates", "TOUCH=1 gates", "relics", "TOUCH=1 relics", "heroes", "sprites", "burn",
    "magma fx", "magma server", "magma boss", "magma boss Selka", "magma boss Hodrek",
    "tide fx", "TOUCH=1 tide fx", "NOMESH=1 tide fx", "tide server", "tide skin",
    "quake fx", "TOUCH=1 quake fx", "quake server", "quake skin", "NOMESH=1 quake fx", "NOMESH=1 quake skin",
    "mesh", "crew", "skin", "motion", "life", "sword", "beast", "light", "aim",
    "den foes", "TOUCH=1 den foes", "den boss", "TOUCH=1 den boss Rukko", "NOMESH=1 den boss Hodrek",
    *(f"intro {h}" for h in HEROES), "TOUCH=1 intro Brannok", "TOUCH=1 intro Hodrek", "NOMESH=1 intro Skarn", "NOMESH=1 intro Rukko", "NOMESH=1 intro Brannok", "NOMESH=1 intro Selka",
]
args = sys.argv[1:]
if "--bot" in args:
    args.remove("--bot")
    T.insert(0, "bot 1500 dodge x 1")
if args and args[0] in HEROES:
    T = [f"crew {h}" for h in args if h in HEROES] + [t for t in T if any(a in t for a in args)]
elif args:
    T = [t for t in T if any(a in t for a in args)]
env0 = dict(os.environ, PATH=os.path.expanduser("~/.cache/dig-tools/bin") + os.pathsep + os.environ["PATH"])

def run(t):
    w, env = t.split(), dict(env0)
    while "=" in w[0]:
        k, v = w.pop(0).split("=")
        env[k] = v
    t0 = time.time()
    p = subprocess.run(["lune", "run", f"tests/{w[0]}.luau", *w[1:]], env=env, capture_output=True, text=True)
    out = p.stdout + p.stderr
    bad = p.returncode != 0 or re.search(r"\bERR(OR)?\b|\bBAD\b|\bFAIL", out)
    if w[0] == "bot":
        bad = bad or "errors 0" not in out or "WORLD 1 CLEAR" not in out
    return t, bad, out, time.time() - t0

fail = 0
with cf.ThreadPoolExecutor(os.cpu_count()) as ex:
    for f in cf.as_completed([ex.submit(run, t) for t in T]):
        t, bad, out, dt = f.result()
        print(f"{'BAD ' if bad else 'ok  '} {dt:5.0f}s  {t}", flush=True)
        if bad:
            fail += 1
            rows = [l for l in out.splitlines() if re.search(r"ERR|BAD|FAIL|error", l)] or out.splitlines()[-12:]
            print("\n".join("      " + l[:300] for l in rows[:14]), flush=True)
print("ALL PASS" if not fail else f"{fail} FAILED")
sys.exit(fail > 0)
