#!/usr/bin/env python3
"""3D-модель героя: от текста до игры. Порядок работы: .claude/skills/hero-model/SKILL.md

  python3 tools/model/model.py setup             поставить Sculta, Rojo, Lune (один раз на компьютер)
  python3 tools/model/model.py new Имя           заготовка героя в assets/models/имя (--like warden: латы, плащ, оружие)
  python3 tools/model/model.py build Имя         модель -> src/shared/ИмяMesh.luau, проверка размеров
  python3 tools/model/model.py look Имя          build и картинка с восьми сторон (--skin: вещи на скине игрока)
  python3 tools/model/model.py shot Имя ВИД      одна сторона крупно, без сборки игры: front back left right iso top

Инструменты лежат в ~/.cache/dig-tools (или в папке из переменной DIG_TOOLS). Нужны git, cargo и gcc.
"""
import argparse, json, math, os, re, shutil, struct, subprocess, sys, tempfile, urllib.request, zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from pack import FINISH, FLAT, MAX_CHARS, cross, dot, rig, simple, sub, write  # noqa: E402

HEAVY = Path("E:/DigForHeroes_files")      # компьютер владельца: тяжёлое только на диск E
TOOLS = Path(os.environ.get("DIG_TOOLS") or (HEAVY / "tools" if os.name == "nt" and HEAVY.exists() else Path.home() / ".cache/dig-tools"))
EXE = ".exe" if os.name == "nt" else ""
SCULTA = "9a2e4cae299dc2794b34b282cd5c72e62dec73b4"     # проверенная версия Sculta (0.4.8-dev)

# суставы обычного героя в осях модели (1 = единица Rig, ступни на z=0, левая рука в +X). Числа те же, что в Rig.luau
JOINTS = {"root": (0, 0, 0), "torso": (0, 0, 2.95), "head": (0, 0, 4.6), "hat": (0, 0, 4.6),
          "armL": (1.4, 0, 3.55), "armR": (-1.4, 0, 3.55), "pick": (-1.4, 0, 3.55), "legL": (0.5, 0, 2), "legR": (-0.5, 0, 2)}
# тело из 15 частей R15: таз отдельно, руки гнутся в локте и кисти, ноги в колене и ступне. Числа те же, что в Crew.luau
LIMBS = {"pelvis": (0, 0, 2.95), "foreL": (1.4, 0, 2.85), "fistL": (1.4, 0, 2.22), "shinL": (0.5, 0, 1.08), "footL": (0.5, 0, 0.32)}
JOINTS.update(LIMBS)
JOINTS.update({k[:-1] + "R": (-v[0], v[1], v[2]) for k, v in LIMBS.items() if k.endswith("L")})
PAIRS = ("armL", "legL", "foreL", "fistL", "shinL", "footL", "fingL", "tipL", "thumbL", "toeL")       # левое, которое само зеркалится вправо
BODY15 = ("head", "torso", "pelvis", "armL", "armR", "foreL", "foreR", "fistL", "fistR", "legL", "legR", "shinL", "shinR", "footL", "footR")
MAX_SIMPLE = 170    # деталей в запасном теле
MAX_TRIS, MAX_PIECES = 11000, 60


def stop(text):
    sys.exit("ОШИБКА: " + text)


def tool(name):
    for p in (TOOLS / "bin" / (name + EXE), shutil.which(name)):
        if p and Path(p).exists():
            return str(p)
    stop(f"нет {name}. Сначала: python3 tools/model/model.py setup")


# --------------------------------------------------------------------- setup
def setup(_):
    bin_ = TOOLS / "bin"
    bin_.mkdir(parents=True, exist_ok=True)
    have = lambda n: (bin_ / (n + EXE)).exists() or shutil.which(n)
    if not have("sculta"):
        for n in ("git", "cargo"):
            if not shutil.which(n):
                stop(f"нужен {n}: " + ("https://rustup.rs" if n == "cargo" else "https://git-scm.com"))
        with tempfile.TemporaryDirectory(dir=TOOLS) as tmp:
            print("собираю Sculta, это около минуты")
            run = lambda *a: subprocess.run(a, cwd=tmp, check=True)
            run("git", "init", "-q")
            run("git", "fetch", "-q", "--depth", "1", "https://github.com/wrong-nebula/sculta", SCULTA)
            run("git", "checkout", "-q", "FETCH_HEAD")
            run("cargo", "build", "--release", "-q")
            shutil.copy(Path(tmp) / "target/release" / ("sculta" + EXE), bin_)
    for name, repo, ver in re.findall(r'(\w+)\s*=\s*"([^@"]+)@([^"]+)"', (ROOT / "rokit.toml").read_text()):
        if have(name):
            continue
        if not sys.platform.startswith("linux"):
            print(f"{name}: поставь через rokit install")
            continue
        file = f"{name}-{ver}-linux-x86_64.zip"
        with tempfile.TemporaryDirectory() as tmp:
            z = Path(tmp) / file
            urllib.request.urlretrieve(f"https://github.com/{repo}/releases/download/v{ver}/{file}", z)
            zipfile.ZipFile(z).extract(name, bin_)
        (bin_ / name).chmod(0o755)
    try:
        import PIL  # noqa: F401
    except ImportError:
        print("нет Pillow, без неё не будет картинок: pip install pillow")
    for n in ("gcc", "ffmpeg"):
        if not shutil.which(n):
            print(f"нет {n}: " + ("без него не будет затенения и картинок" if n == "gcc" else "нужен только для видео в tools/film.py"))
    print("готово. Чтобы звать rojo и lune самому:")
    print(f'export PATH="{bin_}:$PATH"')


# ----------------------------------------------------------------------- new
def folder(name):
    if not re.fullmatch(r"[A-Z][A-Za-z0-9]*", name):
        stop("имя модели латиницей с большой буквы, например Marlow")
    return ROOT / "assets/models" / name.lower()


def new(a):
    d = folder(a.name)
    if d.exists():
        stop(f"{d.relative_to(ROOT)} уже есть")
    d.mkdir(parents=True)
    for kind in ("sculta", "json"):
        shutil.copy(HERE / f"{a.like}.{kind}", d / f"model.{kind}")
    print(f"готово: {d.relative_to(ROOT)}/model.sculta (формы) и model.json (краски и суставы)")


# --------------------------------------------------------------------- build
def source(d):
    """общие формы и модель одним текстом. Второе число: на сколько строк съехала модель"""
    forms = (HERE / "forms.sculta").read_text(encoding="utf-8").rstrip("\n") + "\n"
    return forms + (d / "model.sculta").read_text(encoding="utf-8"), forms.count("\n")


def sculta(d, *args):
    text, shift = source(d)
    r = subprocess.run([tool("sculta"), "eval", "--scene", *args, "-"], input=text, capture_output=True, text=True, encoding="utf-8")
    log = r.stdout + r.stderr
    if r.returncode or not r.stdout.startswith("OK"):
        def line(m):
            n = int(m[1])
            return f"model.sculta:{n - shift}" if n > shift else f"forms.sculta:{n}"
        stop(re.sub(r"line (\d+)", line, "\n".join(x for x in log.splitlines() if not x.startswith("OK"))[:1500]))
    for x in log.splitlines():
        if x.startswith("WARN"):
            print(x[:300])


def triangles(face, verts):
    """грань -> треугольники. Выпуклую режем полосами, чтобы не было игл, вогнутую по ушам"""
    if len(face) == 3:
        return [face]
    pts = [verts[i] for i in face]
    n = [0, 0, 0]
    for p, q in zip(pts, pts[1:] + pts[:1]):
        n = [x + y for x, y in zip(n, cross(p, q))]
    corner = lambda i, j, k: dot(cross(sub(verts[j], verts[i]), sub(verts[k], verts[j])), n)
    size = len(face)
    if all(corner(face[i], face[(i + 1) % size], face[(i + 2) % size]) > -1e-9 for i in range(size)):
        out, a, b = [], 0, size - 1
        while b - a >= 2:
            out.append([face[a], face[a + 1], face[b]])
            if b - a >= 3:
                out.append([face[a + 1], face[b - 1], face[b]])
            a, b = a + 1, b - 1
        return out
    left, out = list(face), []
    while len(left) > 3:
        for k in range(len(left)):
            i, j, l = left[k - 1], left[k], left[(k + 1) % len(left)]
            inside = lambda p: corner(i, j, p) >= 0 and corner(j, l, p) >= 0 and corner(l, i, p) >= 0
            if corner(i, j, l) > 1e-12 and not any(inside(p) for p in left if p not in (i, j, l)):
                out.append([i, j, l])
                left.pop(k)
                break
        else:
            break       # вырожденная грань: остаток веером
    return out + [[left[0], left[k], left[k + 1]] for k in range(1, len(left) - 1)]


def dark(color):
    """тень к краске, если её не задали: темнее и чуть холоднее"""
    r, g, b = (int(color[i:i + 2], 16) for i in (0, 2, 4))
    return "%02X%02X%02X" % (int(r * 0.42), int(g * 0.4), min(255, int(b * 0.5 + 6)))


def shade(verts, faces):
    exe = TOOLS / "bin" / ("sky" + EXE)
    src = HERE / "sky.c"
    if not exe.exists() or exe.stat().st_mtime < src.stat().st_mtime:
        if not shutil.which("gcc"):
            stop("нужен gcc: он собирает затенение (sky.c)")
        exe.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["gcc", "-O3", "-fopenmp", "-o", str(exe), str(src), "-lm"], check=True)
    data = struct.pack("<ii", len(verts), len(faces)) + b"".join(struct.pack("<fff", *v) for v in verts)
    data += b"".join(struct.pack(f"<i{len(f)}i", len(f), *f) for f in faces)
    r = subprocess.run([str(exe), "1.4"], input=data, capture_output=True, check=True)
    return struct.unpack(f"<{len(verts)}f", r.stdout)


def build(a):
    dest = Path(a.out).resolve() if a.cmd == "build" and a.out else ROOT / "src/shared" / (a.name + "Mesh.luau")
    d = folder(a.name)
    if not (d / "model.json").exists():
        stop(f"нет {d.relative_to(ROOT)}/model.json. Заготовка: python3 tools/model/model.py new {a.name}")
    conf = json.loads((d / "model.json").read_text(encoding="utf-8"))
    paints, follow = conf["paints"], conf.get("follow", {})
    # free: существо не из 15 частей (дух из фонаря): свои места суставов в joints, низ не на земле, запасной вид делаем всегда
    free = conf.get("free", False)
    # links: полоса ткани из кусков. tail с links [a, b] даёт ещё суставы tail2 и tail3, каждый висит на предыдущем
    for name, f in list(follow.items()):
        for i, at in enumerate(f.get("links", [])):
            follow[f"{name}{i + 2}"] = {"of": name if i == 0 else f"{name}{i + 1}", "at": at, "link": True, **{k: f[k] for k in ("gear", "fit") if k in f}}
    joints = dict(JOINTS)
    for name, at in conf.get("joints", {}).items():
        joints[name] = tuple(at)
        if name in PAIRS:
            joints[name[:-1] + "R"] = (-at[0], at[1], at[2])
    for name, f in follow.items():
        if name in JOINTS:
            stop(f"follow: сустав {name} уже есть у обычного героя, назови свой иначе")
        if f["of"] not in joints:
            stop(f"follow: {name} ходит за {f['of']}, а такого сустава нет (или он описан ниже)")
        joints[name] = tuple(f["at"])
    for name, p in paints.items():
        if len(p) > 2 and p[2] not in FINISH:
            stop(f"краска {name}: покрытие {p[2]}, а бывает только {', '.join(FINISH)}")

    with tempfile.TemporaryDirectory() as tmp:
        obj = Path(tmp) / "m.obj"
        sculta(d, "--out", str(obj))
        verts, raw = [], []
        for line in obj.read_text().splitlines():
            if line.startswith("o "):
                raw.append((line[2:].strip(), []))
            elif line.startswith("v "):
                verts.append(tuple(map(float, line.split()[1:4])))
            elif line.startswith("f "):
                raw[-1][1].append([int(t.split("/")[0]) - 1 for t in line.split()[1:]])

    # оболочка: Сустав__Краска__что. Левую руку и ногу зеркалим сами, хвост _LR: пара на одном суставе
    shells, whats = [], []      # (сустав, краска, грани), (имя, сторона)
    names = {n.split("__")[0] for n, _ in raw if not n.endswith("_R")}

    def flip(faces):
        new = {}
        for i in {i for f in faces for i in f}:
            new[i] = len(verts)
            verts.append((-verts[i][0], verts[i][1], verts[i][2]))
        return [[new[i] for i in reversed(f)] for f in faces]
    for name, faces in raw:
        bits = name.split("__")
        if len(bits) != 3:
            stop(f"имя оболочки {name}: нужно Сустав__Краска__что. Вспомогательные начинай с _")
        joint, paint, what = bits
        if joint == "cape":
            stop(f"{name}: обычный cape на бегу уходит вперёд, в ноги. Заведи свой сустав с sway, как cloak в warden.json")
        if joint not in joints:
            stop(f"{name}: нет сустава {joint}. Есть: {', '.join(joints)}. Свой опиши в model.json, поле follow")
        kinds = paint.split("_")
        for p in kinds:
            if p not in paints:
                stop(f"{name}: нет краски {p}. Добавь её в model.json")
        if len(kinds) == 1:
            groups = [(paint, faces)]
        elif len(kinds) == 2:       # sheet без кромки: лицо и изнанка. Для полос внахлёст, где кромка видна тонкой чертой по шву
            first = min(i for f in faces for i in f)
            groups = [(kinds[k], [f for f in faces if {(i - first) % 2 for i in f} == {k}]) for k in (0, 1)]
            if not all(g for _, g in groups):
                stop(f"{name}: две краски бывают только у sheet без других операций, меняющих вершины")
        elif len(kinds) == 3:       # sheet: лицо, изнанка, кромка. Чётные вершины лежат на лице
            first = min(i for f in faces for i in f)
            side = lambda f: {(i - first) % 2 for i in f}
            groups = [(kinds[0], [f for f in faces if side(f) == {0}]), (kinds[1], [f for f in faces if side(f) == {1}]), (kinds[2], [f for f in faces if len(side(f)) == 2])]
            if not all(g for _, g in groups):
                stop(f"{name}: три краски бывают только у sheet без других операций, меняющих вершины")
        else:
            stop(f"{name}: красок одна, две (лицо и изнанка у sheet) или три (ещё и кромка)")
        for p, fs in groups:
            shells.append((joint, p, fs))
            whats.append((what, 1))
            if what.endswith("_LR"):
                shells.append((joint, p, flip(fs)))
                whats.append((what, -1))
            # правая часть своя, если в модели есть хоть одна такая оболочка. Хвост _L: только слева, остальное зеркалится
            elif joint in PAIRS and joint[:-1] + "R" not in names and not what.endswith("_L"):
                shells.append((joint[:-1] + "R", p, flip(fs)))
                whats.append((what, -1))

    sky = list(shade(verts, [f for _, _, fs in shells for f in fs]))
    out, near, low, high = [], {}, 1e9, -1e9
    # полосы ткани внахлёст: тень под каждым швом рисует ступеньки, поэтому у них она вчетверо слабее
    flowing = {j for j, f in follow.items() if f.get("links") or f.get("link")}
    for (joint, paint, fs), (what, _) in zip(shells, whats):
        if joint in flowing and what == "band":
            for i in {i for f in fs for i in f}:
                sky[i] = 1 - (1 - sky[i]) * 0.25
    for joint, paint, fs in shells:
        fin = paints[paint][2] if len(paints[paint]) > 2 else "matte"
        for f in fs:
            for i in f:
                v = verts[i]
                low, high = min(low, v[2]), max(high, v[2])
                near[joint] = min(near.get(joint, 1e9), math.dist(v, joints[joint]))
            for t in triangles(f, verts):
                out.append((joint, fin, paint, [verts[i] + (sky[i],) for i in t]))

    whole = "pelvis" in near or free        # тело из 15 частей
    if whole and not free:
        for j in BODY15:
            if j not in near:
                stop(f"у тела из 15 частей нет {j}")
    vec = lambda v: "Vector3.new(" + ", ".join(f"{c:.4g}" for c in v) + ")"
    rows = []
    for name, f in follow.items():
        at = sub(rig(joints[name]), rig(joints[f["of"]]))
        more = "".join(f", {k} = true" for k in ("gear", "own", "hat", "worn", "fit", "link") if f.get(k))
        # arm: эполет или пустой рукав у плеча. turn: на какую долю поворачивается за рукой
        if f.get("arm"):
            more += f', arm = "{f["arm"]}"' + (f', turn = {f["turn"]}' if f.get("turn") else "")
        if f.get("sway"):
            back, side_, length = f["sway"]
            more += f", sway = {{ {math.radians(back):.3f}, {math.radians(side_):.3f}, {length} }}"
        if f.get("links"):
            more += ", links = { " + ", ".join(f'"{name}{i + 2}"' for i in range(len(f["links"]))) + " }"
        rows.append(f'\t{{ name = "{name}", of = "{f["of"]}", at = {vec(at)}{more} }},')
    text = "-- свои суставы: за каким ходит, где стоит, видна ли вещь на скине (gear), качается ли (sway)\nbuild = { follow = {\n" + "\n".join(rows) + ("\n" if rows else "") + "} },"
    spare = 0
    if whole or conf.get("spare"):   # spare: запасные детали нужны и не человеку (декорации)
        # запасное тело: каждая оболочка становится бруском, шаром или клином. Поправки в model.json, поле simple
        fix, kinds = conf.get("simple", {}), sorted(paints)
        lines = []
        done = set()
        for (joint, paint, fs), (what, side) in zip(shells, whats):
            how = fix.get(f"{joint}__{what}", fix.get(what, ""))
            # у полотнища три краски (лицо, изнанка, кромка), а бруски из model.json одни на всех: берём их один раз, в цвет лица
            if isinstance(how, list) and (joint, what, side) in done:
                continue
            done.add((joint, what, side))
            for one in simple(fs, verts, joints[joint], how, side):
                lines.append(f'\t{{ "{joint}", "{paints[paint][2] if len(paints[paint]) > 2 else "matte"}", {kinds.index(paint) + 1}, {one} }},')
        spare = len(lines)
        text += "\n-- запасное тело, пока сетка не собралась или выключена: сустав, покрытие, краска, форма, размер, место\nsimple = {\n" + "\n".join(lines) + "\n},"
        for name in fix:
            if name.split("__")[-1] not in {w for w, _ in whats}:    # имя: "что" или "сустав__что"
                print(f"simple: нет оболочки {name}")
    head = f"-- МОДЕЛЬ {a.name}. Файл пишет tools/model/model.py из {d.relative_to(ROOT).as_posix()}, руками не править.\n-- {{pieces}} кусков, {{tris}} треугольников. Собирает их MeshKit, надевает MeshBody."
    count, tris, size = write(dest, head, out, {j: (at, FLAT, (0, 0, 0)) for j, at in joints.items()}, {k: (p[0], p[1] if len(p) > 1 and p[1] else dark(p[0])) for k, p in paints.items()}, text)
    print(f"{dest.name}: {count} кусков, {tris} треугольников, {size // 1000} КБ, рост {high - low:.2f}" + (f", запасных деталей {spare}" if spare else ""))

    if getattr(a, "fat", False):
        fat = {}
        for (joint, paint, fs), (what, _) in zip(shells, whats):
            fat[f"{joint}__{paint}__{what}"] = fat.get(f"{joint}__{paint}__{what}", 0) + sum(len(f) - 2 for f in fs)
        print("тяжелее всего:", ", ".join(f"{k} {v}" for k, v in sorted(fat.items(), key=lambda x: -x[1])[:14]))
    # что чаще всего выходит не так
    bad = []
    if size > MAX_CHARS:
        bad.append(f"файл {size} знаков, Studio не откроет скрипт длиннее 200 000: убери треугольники")
    if tris > MAX_TRIS:
        bad.append(f"треугольников больше {MAX_TRIS}: телефону тяжело. Меньше segs и rings у мелочей")
    if count > MAX_PIECES:
        bad.append(f"кусков больше {MAX_PIECES}: кусок это сустав и покрытие, объедини покрытия")
    if spare > MAX_SIMPLE:
        bad.append(f"запасное тело из {spare} деталей, больше {MAX_SIMPLE}: лишнее выключи в simple, \"имя\": null")
    if abs(low) > 0.06 and not free:
        bad.append(f"низ модели на высоте {low:.2f}, а ступни должны стоять на 0")
    for j, r in near.items():
        if r > 0.75 and j not in ("root", "pelvis"):
            bad.append(f"{j}: до сустава {joints[j]} ближе {r:.2f} ничего нет, часть оторвётся при повороте")
    for j in ("head", "torso", "armL", "armR", "legL", "legR"):
        if j not in near and not free:
            bad.append(f"у модели нет {j}")
    unused = [p for p in paints if p not in {s[1] for s in shells}]
    if unused:
        print("не используются краски:", ", ".join(unused))
    for b in bad:
        print("ВНИМАНИЕ:", b)
    return dest


# ---------------------------------------------------------------------- look
def look(a):
    build(a)
    env = dict(os.environ, PATH=str(TOOLS / "bin") + os.pathsep + os.environ["PATH"])
    if a.skin:
        env["SKIN"] = "1"
    if a.simple:
        env["NOMESH"] = "1"
    tool("lune")
    subprocess.run([tool("rojo"), "build", "-o", "DigForHeroes.rbxl"], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
    out = Path(a.out or TOOLS / "out" / (a.name + ("_skin" if a.skin else "") + ("_simple" if a.simple else ""))).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    known = f'mesh = "{a.name}Mesh"' in (ROOT / "src/shared/Heroes.luau").read_text(encoding="utf-8")
    npc = f'mesh = "{a.name}Mesh"' in (ROOT / "src/shared/Npcs.luau").read_text(encoding="utf-8") # NPC снимаем по его id
    subprocess.run([sys.executable, "tools/film.py", a.name if known else a.name.lower() if npc else a.name + "Mesh", "sheet", str(out), "--fps", "8", "--size", "920x1040", "--tiles", "4x2", "--tw", "460", "--novideo"], cwd=ROOT, env=env, check=True)
    print(f"картинка: {out}.png")


def shot(a):
    d = folder(a.name)
    out = Path(a.out or TOOLS / "out" / f"{a.name}_{a.view}").resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    sculta(d, "--render", f"{out}.png", "--view", a.view, "--size", "1000", "--aa")
    print(f"картинка: {out}.png (цвета условные, парные части видны только слева)")


ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
cmds = ap.add_subparsers(dest="cmd", required=True)
cmds.add_parser("setup").set_defaults(run=setup)
for name, fn in (("new", new), ("build", build), ("look", look), ("shot", shot)):
    p = cmds.add_parser(name)
    p.add_argument("name")
    p.set_defaults(run=fn)
    if name == "shot":
        p.add_argument("view", choices=["front", "back", "left", "right", "iso", "top"])
    if name == "new":
        p.add_argument("--like", choices=["base", "warden"], default="base", help="base: простой герой, warden: латы, плащ, оружие")
    if name != "new":
        p.add_argument("--out", help="куда положить: картинку без .png, модель вместе с .luau")
    if name in ("build", "look"):
        p.add_argument("--fat", action="store_true", help="какие оболочки самые тяжёлые")
    if name == "look":
        p.add_argument("--skin", action="store_true")
        p.add_argument("--simple", action="store_true", help="запасное тело из обычных деталей")
if __name__ == "__main__":     # blend.py берёт отсюда суставы и сборку, команду при этом не запускаем
    args = ap.parse_args()
    args.run(args)
