#!/usr/bin/env python3
"""Видео сцены без Studio: python3 awakening/tools/film.py место.rbxl папка/имя [--times 1.3,2.2 --cols 4] [--fps 60 --ss 2]. Вид примерный, не Studio."""
import argparse, os, subprocess, sys, tempfile, shutil
from PIL import Image, ImageDraw
a = argparse.ArgumentParser(); a.add_argument("place"); a.add_argument("out"); a.add_argument("--times"); a.add_argument("--cols", type=int, default=4); a.add_argument("--fps", default="30"); a.add_argument("--ss", type=int, default=1); a.add_argument("--w", type=int, default=1280); a.add_argument("--h", type=int, default=720); a.add_argument("--tw", type=int, default=640); a.add_argument("--keep"); a.add_argument("--reuse"); a = a.parse_args()
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here)); tmp = a.reuse or a.keep or tempfile.mkdtemp(dir=os.environ.get("TMPDIR"))
exe = os.path.join(os.environ.get("BIN", tempfile.gettempdir()), "awfilm"); src = os.path.join(here, "film.c")
if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src): subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fno-finite-math-only", "-fopenmp", "-w", "-o", exe, src, "-lm"])
if not a.reuse:
    env = dict(os.environ, FPS=a.fps); env.update({} if "GAME" in env else {"OWNMESH": "1"}); env.update({"TIMES": a.times} if a.times else {})
    subprocess.check_call(["lune", "run", os.path.join(here, "film.luau"), a.place, tmp], env=env, cwd=root)
tex = os.path.join(tmp, "tex")
with open(tex, "wb") as f:
    for n in ("burst_sheet", "dirt", "flame_sheet", "jet", "smoke_ring", "soft_glow"):
        im = Image.open(os.path.join(root, "assets/fx", n + ".png")).convert("RGBA"); f.write(im.width.to_bytes(4, "little") + im.height.to_bytes(4, "little") + im.tobytes())
p = subprocess.Popen([exe, tmp, tex, str(a.w), str(a.h), str(a.ss)], stdout=subprocess.PIPE); size = a.w * a.h * 3; frames = []; ff = None
if not a.times: ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{a.w}x{a.h}", "-r", a.fps, "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", a.out + ".mp4"], stdin=subprocess.PIPE)
while True:
    b = p.stdout.read(size)
    if len(b) < size: break
    if ff: ff.stdin.write(b)
    else: frames.append(Image.frombytes("RGB", (a.w, a.h), b))
if ff: ff.stdin.close(); ff.wait()
else:
    T = a.times.split(","); th = a.tw * a.h // a.w; R = -(-len(frames) // a.cols); S = Image.new("RGB", (a.cols * a.tw, R * th))
    for i, im in enumerate(frames): im = im.resize((a.tw, th), Image.LANCZOS); ImageDraw.Draw(im).text((6, 4), T[i], fill=(255, 255, 0)); S.paste(im, (i % a.cols * a.tw, i // a.cols * th))
    S.save(a.out + ".png")
if not (a.keep or a.reuse): shutil.rmtree(tmp)
