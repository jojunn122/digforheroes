"""Видео и раскадровка скилла героя без Studio.
python3 tools/film.py Hodrek 1 out          скилл 1: out.mp4 и out.png (раскадровка)
python3 tools/film.py Hodrek scene out      катсцена
python3 tools/film.py Hodrek model out      герой со всех сторон
python3 tools/film.py Hodrek sheet out      восемь видов на одной картинке (--tiles 4x2 --novideo)
Нужны lune, gcc, ffmpeg и Pillow. Ещё можно: --from 1 --to 3 (секунды), --fps 30, --size 960x540, --tiles 5x4,
окружение SKIN, TOUCH, EYE, SIZE (см. tests/film.luau)."""
import argparse, atexit, json, os, shutil, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont

ap = argparse.ArgumentParser()
ap.add_argument("hero"); ap.add_argument("what"); ap.add_argument("out")
ap.add_argument("--from", dest="t0", default="0"); ap.add_argument("--to", dest="t1")
ap.add_argument("--fps", default="30"); ap.add_argument("--size", default="640x360")
ap.add_argument("--tiles", default="4x5"); ap.add_argument("--tw", type=int, default=480); ap.add_argument("--novideo", action="store_true"); ap.add_argument("--ss", type=int, default=1, help="2: ровные края, вчетверо дольше"); ap.add_argument("--times", help="кадры в эти секунды через запятую, h: момент удара (h-0.05,h,h+0.1)")
a = ap.parse_args()
W, H = map(int, a.size.split("x"))
here = os.path.dirname(os.path.abspath(__file__))
tmp = tempfile.mkdtemp()
atexit.register(shutil.rmtree, tmp, ignore_errors=True)  # одна съёмка это 100 МБ и больше: без уборки за день забивается диск
exe = os.path.join(tempfile.gettempdir(), "dig_film")
src = os.path.join(here, "film.c")
if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
    new = os.path.join(tmp, "film")  # сначала в сторону: рядом могут снимать ещё несколько film.py
    subprocess.run(["gcc", "-O3", "-march=native", "-fopenmp", "-fno-math-errno", "-ffinite-math-only", "-fno-signed-zeros", "-fno-trapping-math", "-o", new, src, "-lm"], check=True)
    shutil.move(new, exe + str(os.getpid())); os.replace(exe + str(os.getpid()), exe)
raw = os.path.join(tmp, "a.bin")
cmd = ["lune", "run", "tests/film.luau", a.hero, raw, a.what, a.t0] + ([a.t1] if a.t1 else [])
done = subprocess.run(cmd, check=True, cwd=os.path.dirname(here), env=dict(os.environ, FPS=a.fps, VIEW=f"{W}x{H}"), stdout=subprocess.PIPE, text=True).stdout
print("\n".join(x[:200] for x in done.splitlines()))
hit = next((float(x.split()[1]) for x in done.splitlines() if x.startswith("HIT")), 0.6)
texts = {}
for t in json.load(open(raw + ".json")):
    texts.setdefault(t["f"], []).append(t)
FONTS = "/usr/share/fonts/truetype/"
def font(name, size):
    f = "freefont/FreeSerifBold.ttf" if name in ("Merriweather", "Garamond", "Antique", "Bodoni", "Fondamento") else "dejavu/DejaVuSans-Bold.ttf"
    return ImageFont.truetype(FONTS + f, max(6, int(size)), layout_engine=ImageFont.Layout.BASIC)
ICONS = {}
def icon(name):
    # "ores:gold" или "relics:Bozzo": кусок листа из assets/icons, порядок как в Textures.icon
    sheet, key = name.split(":")
    if not ICONS:
        root = os.path.dirname(here)
        ICONS.update(json.loads(subprocess.run(["lune", "run", "tests/names.luau"], cwd=root, stdout=subprocess.PIPE, text=True).stdout))
    i = ICONS[sheet].index(key)
    x, y = i % 5 * 204, i // 5 * 204
    return Image.open(os.path.join(os.path.dirname(here), "assets/icons", sheet + ".png")).crop((x, y, x + 204, y + 204))
# шрифт меню как в игре, если заданы UIFONT=Montserrat-700.ttf (GothamBold) и UIHEAD=Montserrat-900.ttf (GothamBlack), значки берём из Noto Color Emoji, портреты героев из папки HEROPICS
UIFONT, EMOJI = os.environ.get("UIFONT"), FONTS + "noto/NotoColorEmoji.ttf"
import functools, re as _re
MARK = _re.compile("[\U0001F000-\U0001FFFF\u2600-\u27BF\u2B00-\u2BFF\u2190-\u21FF\u23E9-\u23FA]\uFE0F?")
@functools.lru_cache(None)
def emoji(ch, size):
    try:
        f = ImageFont.truetype(EMOJI, 109); im = Image.new("RGBA", (136, 128)); ImageDraw.Draw(im).text((0, 0), ch[0], font=f, embedded_color=True)
        return im.resize((int(size * 1.2), int(size * 1.13)), Image.LANCZOS) if im.getbbox() else None
    except OSError:
        return None
def pretty(im, t):
    size = t["size"] * t.get("k", 1); f = ImageFont.truetype(os.environ.get("UIHEAD", UIFONT) if t["font"] == "GothamBlack" else UIFONT, max(6, int(size)))
    plain = ImageFont.truetype(FONTS + "dejavu/DejaVuSans-Bold.ttf", max(6, int(size * 0.9)))
    def runs(line):
        out, at = [], 0
        for m in MARK.finditer(line):
            if m.start() > at: out.append((0, line[at:m.start()]))
            out.append((1, m.group())); at = m.end()
        if at < len(line): out.append((0, line[at:]))
        return out
    wide = lambda line: sum(size * 1.2 if e and x[0] not in "★☆◆→" else (plain if e else f).getlength(x) for e, x in runs(line))
    lines = []
    for para in t["s"].split("\n"):
        cur = ""
        for word in para.split(" "):
            if t.get("wrap") and cur and wide(cur + " " + word) > t["w"]: lines.append(cur); cur = word
            else: cur = cur + " " + word if cur else word
        lines.append(cur)
    lh = size * 1.1; y = t["y"] - t["h"] / 2 if t["ay"] == "Top" else t["y"] + t["h"] / 2 - lh * len(lines) if t["ay"] == "Bottom" else t["y"] - lh * len(lines) / 2
    lay = Image.new("RGBA", im.size); d = ImageDraw.Draw(lay); st = t.get("st"); al = int(255 * t["t"])
    rgb = lambda c: tuple(int(255 * max(0, min(1, v))) for v in c[:3]) + (al,)
    for line in lines:
        w = wide(line); x = t["x"] - t["w"] / 2 if t["ax"] == "Left" else t["x"] + t["w"] / 2 - w if t["ax"] == "Right" else t["x"] - w / 2
        for e, part in runs(line):
            pic = e and part[0] not in "★☆◆→" and emoji(part, size)
            if pic: lay.alpha_composite(pic, (max(0, int(x)), max(0, int(y)))); x += size * 1.2; continue
            g = plain if e else f
            d.text((x, y + lh / 2), part, font=g, anchor="lm", fill=rgb(t["c1"]), stroke_width=max(1, round(st[3] * size / t["size"] if size != t["size"] else st[3])) if st else 0, stroke_fill=rgb(st) if st else None)
            x += g.getlength(part)
        y += lh
    im.paste(lay, (0, 0), lay)
def write(im, t):
    if "pic" in t and t["pic"].startswith("hero:"):
        f = os.path.join(os.environ.get("HEROPICS", ""), t["pic"][5:] + ".png")
        if os.path.exists(f):
            p = Image.open(f).convert("RGBA"); k = min(t["w"] / p.width, t["h"] / p.height); p = p.resize((max(1, int(p.width * k)), max(1, int(p.height * k))), Image.LANCZOS)
            if t["dark"]: p = Image.composite(Image.new("RGBA", p.size, (0, 0, 0, 170)), Image.new("RGBA", p.size), p.getchannel("A"))
            im.paste(p, (int(t["x"] - p.width / 2), int(t["y"] - p.height / 2)), p)
        return
    if UIFONT and t.get("font") in ("GothamBold", "GothamBlack") and not t["fit"] and t["a"] == 0 and t["n"] < 0:
        return pretty(im, t) if t["s"].strip() else None
    if "pic" in t:
        p = icon(t["pic"]).resize((max(1, int(t["w"])), max(1, int(t["h"]))), Image.LANCZOS)
        if t["dark"]:
            p = Image.composite(Image.new("RGBA", p.size, (0, 0, 0, 150)), Image.new("RGBA", p.size), p.getchannel("A"))
        im.paste(p, (int(t["x"] - p.width / 2), int(t["y"] - p.height / 2)), p)
        return
    s = t["s"] if t["n"] < 0 else t["s"][: t["n"]]
    if not s.strip():
        return
    size = t["h"] * 0.9 if t["fit"] else t["size"]
    f = font(t["font"], size)
    full = f.getlength(t["s"])
    if t["fit"] and full > t["w"]:
        size *= t["w"] / full; f = font(t["font"], size); full = f.getlength(t["s"])
    if t.get("wrap") and not t["fit"] and t["a"] == 0:
        # строки меню: перенос по словам и выравнивание, как в Roblox
        lines = []
        for para in s.split("\n"):
            cur = ""
            for word in para.split(" "):
                if cur and f.getlength(cur + " " + word) > t["w"]:
                    lines.append(cur); cur = word
                else:
                    cur = (cur + " " + word).strip()
            lines.append(cur)
        dr = ImageDraw.Draw(im); lh = size * 1.05; st = t.get("st")
        y = t["y"] - t["h"] / 2 if t["ay"] == "Top" else t["y"] + t["h"] / 2 - lh * len(lines) if t["ay"] == "Bottom" else t["y"] - lh * len(lines) / 2
        c = tuple(int(255 * max(0, min(1, v))) for v in t["c1"])
        for i, line in enumerate(lines):
            lw = f.getlength(line)
            x = t["x"] - t["w"] / 2 if t["ax"] == "Left" else t["x"] + t["w"] / 2 - lw if t["ax"] == "Right" else t["x"] - lw / 2
            dr.text((x, y + i * lh), line, font=f, fill=c, stroke_width=int(min(st[3], size / 9)) if st else 0, stroke_fill=tuple(int(v * 255) for v in st[:3]) if st else None)
        return
    w, h = int(full + 40), int(size * 1.6)
    if w < 2 or h < 2 or w > 4000:
        return
    lay = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    col = lambda c: tuple(int(255 * max(0, min(1, v))) for v in c[:3])
    c1, c2 = col(t["c1"]), col(t["c2"])
    st = t.get("st")
    d.text((20, h * 0.18), s, font=f, fill=c1 + (255,), stroke_width=int(min(st[3], size / 8)) if st else 0, stroke_fill=col(st) + (255,) if st else None)
    if c1 != c2:
        top = Image.new("RGBA", (w, h)); td = ImageDraw.Draw(top)
        for y in range(h):
            k = y / h; td.line([(0, y), (w, y)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * k) for i in range(3)) + (255,))
        m = Image.new("L", (w, h)); ImageDraw.Draw(m).text((20, h * 0.18), s, font=f, fill=255); lay.paste(top, (0, 0), m)
    lay = lay.rotate(-t["a"], expand=True, resample=Image.BICUBIC)
    al = lay.getchannel("A").point(lambda v: int(v * t["t"])); lay.putalpha(al)
    side = 0 if t["fit"] or t["a"] else {"Left": full - t["w"], "Right": t["w"] - full}.get(t["ax"], 0) / 2
    im.paste(lay, (int(t["x"] + side - lay.width / 2), int(t["y"] - lay.height / 2)), lay)
th = a.tw * H // W
total = next(int(x.split()[1].rstrip(",")) for x in done.splitlines() if x.startswith("frames"))
cols, rows = map(int, a.tiles.split("x"))
n = min(cols * rows, total)
sheet = Image.new("RGB", (cols * a.tw, rows * th))
picks = [round(k * (total - 1) / max(1, n - 1)) for k in range(n)]
if a.times:
    when = [eval(t, {"__builtins__": {}}, {"h": hit}) for t in a.times.split(",")]
    picks = [max(0, min(total - 1, round((t - float(a.t0)) * float(a.fps)))) for t in when][:cols * rows]
# картинки эффектов одним файлом: порядок по имени ключа, как в film.luau
import re
lib = re.findall(r'^\t(\w+) = "\d*",', open(os.path.join(os.path.dirname(here), "src/shared/Textures.luau"), encoding="utf-8").read(), re.M)
OLD = {"flame": "flame_sheet", "burst": "burst_sheet", "smoke": "smoke_sheet", "ring": "shock_ring", "cracks": "lava_cracks", "flare": "hit_flare"}
texfile = os.path.join(tmp, "tex")
with open(texfile, "wb") as f:
    f.write(len(lib).to_bytes(4, "little"))
    for k in sorted(lib):
        im = Image.open(os.path.join(os.path.dirname(here), "assets/fx", OLD.get(k, k) + ".png")).convert("RGBA")
        f.write(im.width.to_bytes(4, "little") + im.height.to_bytes(4, "little") + im.tobytes())
env = dict(os.environ, TEX=texfile, SS=str(a.ss))
if a.ss > 1:
    env.setdefault("OMP_NUM_THREADS", "2")  # вчетверо больше точек на кадр: иначе не хватит памяти
if a.novideo:
    env["KEEP"] = ",".join(map(str, picks))  # без видео рисуем только кадры раскадровки
p = subprocess.Popen([exe, raw, str(W), str(H)], stdout=subprocess.PIPE, env=env)
ff = None if a.novideo else subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", a.fps, "-i", "-", "-c:v", "libx264", "-preset", "fast", "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart", a.out + ".mp4"], stdin=subprocess.PIPE)
frames, i = [], 0
while True:
    b = p.stdout.read(W * H * 3)
    if len(b) < W * H * 3:
        break
    if i in texts:
        im = Image.frombytes("RGB", (W, H), b)
        for t in texts[i]:
            write(im, t)
        b = im.tobytes()
    if ff:
        ff.stdin.write(b)
    frames.append(b); i += 1
if ff:
    ff.stdin.close(); ff.wait()
for k, j in enumerate(picks):
    im = Image.frombytes("RGB", (W, H), frames[j]).resize((a.tw, th), Image.LANCZOS)
    ImageDraw.Draw(im).text((5, 3), f"{float(a.t0) + j / float(a.fps):.2f}", fill=(255, 60, 60), font=font("", 13))
    sheet.paste(im, ((k % cols) * a.tw, (k // cols) * th))
sheet.save(a.out + ".png")
print("saved", a.out, len(frames), "frames")
