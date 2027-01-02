#!/usr/bin/env python3
"""Все тесты из AGENTS.md сразу, по числу ядер. Запуск: python3 tests/all.py [часть имени или Герой...] [--bot] [--hero Герой]
Без слов гоняет всё, кроме бота. --bot добавляет бота. --hero: ещё босс с этим героем и бот им на сидах 1-3, время против notes/WORLD1_TIMES.md. Хороший конец: строка ALL PASS."""
import concurrent.futures as cf, os, re, subprocess, sys, time

HEROES = [m for m in re.findall(r'id = "(\w+)"[^\n]*\n[^\n]*', open(os.path.join(os.path.dirname(__file__), "../src/shared/Heroes.luau"), encoding="utf-8").read())]

T = [
    "rejoin store", "rejoin nostore", "rejoin live", "gates", "TOUCH=1 gates", "relics", "TOUCH=1 relics", "heroes", "sprites", "burn",
    "magma fx", "magma server", "magma boss", "magma boss Selka", "magma boss Hodrek",
    "tide fx", "TOUCH=1 tide fx", "NOMESH=1 tide fx", "tide server", "tide skin",
    "toll server", "toll fx", "TOUCH=1 toll fx", "NOMESH=1 toll fx",
    "toll server Neva", "toll fx Neva", "TOUCH=1 toll fx Neva", "NOMESH=1 toll fx Neva",
    "toll server Korrag", "toll fx Korrag", "TOUCH=1 toll fx Korrag", "NOMESH=1 toll fx Korrag",
    "reckon", "TOUCH=1 reckon", "NOMESH=1 reckon", "SKIN=1 reckon", "reckon live", "fury", "TOUCH=1 fury", "NOMESH=1 fury", "fury server", "evolve", "TOUCH=1 evolve",
    "seismic fx", "TOUCH=1 seismic fx", "NOMESH=1 seismic fx", "seismic server",
    "splitter fx", "TOUCH=1 splitter fx", "NOMESH=1 splitter fx", "splitter server",
    "quake fx", "TOUCH=1 quake fx", "quake server", "quakeshow", "TOUCH=1 quakeshow", "SKIN=1 quakeshow", "SKIN=6 quakeshow", "quakeshow live", "quake skin", "NOMESH=1 quake fx", "NOMESH=1 quake skin",
    "morrow fx", "TOUCH=1 morrow fx", "NOMESH=1 morrow fx", "morrow server", "morrow live",
    "colossus fx", "TOUCH=1 colossus fx", "NOMESH=1 colossus fx", "colossus server", "colossus live", "colossus arena", "TOUCH=1 colossus arena", "NOMESH=1 colossus arena",
    "fort", "TOUCH=1 fort", "NOMESH=1 fort", "NOMESH=1 TOUCH=1 fort",
    "mesh", "crew common", "skin", "motion", "life", "sword", "beast", "light", "wind", "TOUCH=1 wind", "NOMESH=1 wind", "drake", "TOUCH=1 drake", "NOMESH=1 drake", "nine", "TOUCH=1 nine", "NOMESH=1 TOUCH=1 nine", "aim", "TOUCH=1 aim", "dash",
    "den foes", "TOUCH=1 den foes", "den boss", "TOUCH=1 den boss Rukko", "NOMESH=1 den boss Hodrek",
    *(f"intro {h}" for h in HEROES), "TOUCH=1 intro Brannok", "TOUCH=1 intro Hodrek", "NOMESH=1 intro Skarn", "NOMESH=1 intro Rukko", "NOMESH=1 intro Brannok", "NOMESH=1 intro Selka",
    "outline", "wills ink", "TOUCH=1 wills ink", "NOMESH=1 wills ink", "wills seer", "wills look", "TOUCH=1 wills look", "NOMESH=1 wills look", "treasures solo", "treasures raid", "TOUCH=1 treasures raid", "NOMESH=1 treasures raid",
    "worlds", "fall", "TOUCH=1 fall", "NOMESH=1 fall", "gate", "NOFIXED=1 gate", "shop", "TOUCH=1 shop", "awaken", "TOUCH=1 awaken", "NOMESH=1 awaken", "map", "TOUCH=1 map", "NOMESH=1 map", "NOMESH=1 TOUCH=1 map", "haunt", "TOUCH=1 haunt", "NOMESH=1 haunt",
]
T = [f"crew {h}" for h in HEROES if h != "Hodrek"] + T  # самый долгий тест, поэтому по герою на ядро и первым
args = sys.argv[1:]
hero, mins = None, []
if "--hero" in args:
    i = args.index("--hero")
    hero = args[i + 1] if i + 1 < len(args) else None
    if hero not in HEROES:
        sys.exit(f"--hero: нет героя {hero}, есть {', '.join(HEROES)}")
    del args[i:i + 2]
if "--bot" in args:
    args.remove("--bot")
    T.insert(0, "bot 5400 dodge x 1") # мир 1 идёт 30-60 минут игры
if args and args[0] in HEROES:
    T = [f"crew {h}" for h in args if h in HEROES] + [t for t in T if any(a in t for a in args) and not t.startswith("crew ")]
elif args:
    T = [t for t in T if any(a in t for a in args)]
if hero:
    T = [f"bot 5400 dodge x {k} x {hero}" for k in (1, 2, 3)] + [t for t in T if t != f"magma boss {hero}"] + [f"magma boss {hero}"]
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
        m = hero and t.startswith("bot") and t.endswith(hero) and re.search(r"\(([\d.]+) min\) WORLD 1 CLEAR", out)
        if m:
            mins.append(float(m[1]))
        print(f"{'BAD ' if bad else 'ok  '} {dt:5.0f}s  {t}", flush=True)
        if bad:
            fail += 1
            rows = [l for l in out.splitlines() if re.search(r"ERR|BAD|FAIL|error", l)] or out.splitlines()[-12:]
            print("\n".join("      " + l[:300] for l in rows[:14]), flush=True)
if len(mins) == 3:
    row = re.search(rf"^\| {hero} \|.*?([\d.]+) мин", open(os.path.join(os.path.dirname(__file__), "../notes/WORLD1_TIMES.md"), encoding="utf-8").read(), re.M)
    now, was = sum(mins) / 3, row and float(row[1])
    print(f"мир 1, {hero}: {now:.1f} мин {sorted(mins)}" + (f", в заметках {was} ({100 * now / was - 100:+.0f}%, можно до 15%; больше при том же уроне бывает от разброса, проверь сиды 1-7)" if was else ", в заметках его нет: допиши"))
print("ALL PASS" if not fail else f"{fail} FAILED")
sys.exit(fail > 0)
