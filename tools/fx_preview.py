"""Черновой просмотр удара Q картинками: python3 tools/fx_preview.py -> docs/fx_rukko_q.gif и .png
Это приблизительная картинка из тех же файлов и размеров, что в Bonfire.luau. Не кадр из игры: героя, света и физики частиц нет."""
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
W, H, PX, TILT = 640, 440, 23, 0.5  # точек на студ, наклон камеры
R, WAVE, TILL = 6, 9, 3.2
rng = np.random.default_rng(3)
IMG = {n: Image.open(f"{ROOT}/assets/fx/{f}.png").convert("RGBA") for n, f in dict(flame="flame_sheet", burst="burst_sheet", smoke="smoke_sheet", ring="shock_ring", cracks="lava_cracks", flare="hit_flare").items()}
CELL = {n: [IMG[n].crop((i % 4 * 256, i // 4 * 256, i % 4 * 256 + 256, i // 4 * 256 + 256)) for i in range(16)] for n in ("flame", "burst", "smoke")}


def ease(k):
    return 1 - (1 - np.clip(k, 0, 1)) ** 2


def paste(im, pic, x, y, z, w, h, a=1.0, tint=None):
    w, h = int(w * PX), int(h * PX)
    if a <= 0.01 or w < 2 or h < 2:
        return
    pic = pic.resize((w, h), Image.BILINEAR)
    if a < 1 or tint:
        v = np.asarray(pic).astype(float)
        v[..., 3] *= a
        if tint:
            v[..., :3] *= np.array(tint) / 255
        pic = Image.fromarray(v.astype(np.uint8), "RGBA")
    im.paste(pic, (int(W / 2 + x * PX - w / 2), int(H * 0.68 + z * PX * TILT - y * PX - h / 2)), pic)


parts = []  # t0, жизнь, вид, x, y, z, vx, vy, размер, поворот
def add(t0, life, kind, x, y, z, size, vx=0, vy=0, rot=0):
    parts.append((t0, life, kind, x, y, z, size, vx, vy, rot))


add(0, 0.75, "burst", 0, R * 0.45, 0.1, R * 2.7, rot=30)
for i in range(5):
    a = i / 5 * 6.28
    add(0, 0.65, "burst", 0, R * 0.32, 0, R * 1.3, np.cos(a) * 14, 4 + np.sin(a) * 9, i * 70)
for i in range(6):
    a = i / 6 * 6.28 + 0.4
    add(0, 1.3, "smoke", 0, R * 0.25, -0.1, R * 1.1, np.cos(a) * 13, 4 + np.sin(a) * 6, i * 50)
for i in range(14):
    a = i / 14 * 6.28
    add(0.16, 0.5, "flame", np.cos(a) * WAVE * 0.85, 4.6 * 0.36, np.sin(a) * WAVE * 0.85, 4.6)
for size, area, rate in ((7, 0.45, 9), (4.4, 0.87, 15)):
    t = 0.3
    while t < TILL:
        a, d = rng.uniform(0, 6.28), R * area * np.sqrt(rng.random())
        add(t, rng.uniform(0.7, 0.95), "flame", np.cos(a) * d, size * 0.34, np.sin(a) * d, size * rng.uniform(0.8, 1.2), rot=rng.uniform(-7, 7))
        t += 1 / rate


def draw(t):
    im = Image.new("RGBA", (W, H), (96, 128, 150, 255))
    ImageDraw.Draw(im).rectangle([0, int(H * 0.3), W, H], fill=(122, 106, 78, 255))
    def flat(name, t0, r0, r1, grow, hold, fade):
        u = t - t0
        if 0 <= u < hold + fade:
            r = r0 + (r1 - r0) * ease(u / grow)
            paste(im, IMG[name], 0, 0, 0, r * 2, r * 2 * TILT, 1 - ease((u - hold) / fade))
    flat("cracks", 0, R * 0.5, R * 1.55, 0.14, 1.6, 1.4)
    flat("ring", 0, R * 0.3, R * 1.9, 0.5, 0.14, 0.36)
    flat("ring", 0.16, R * 0.6, WAVE * 1.25, 0.45, 0.1, 0.35)
    for t0, life, kind, x, y, z, size, vx, vy, rot in sorted(parts, key=lambda p: p[5]):
        k = (t - t0) / life
        if not 0 <= k < 1:
            continue
        slow = (1 - np.exp(-2 * (t - t0))) / 2
        x, y = x + vx * slow, y + vy * slow
        a = min(1, (1 - k) / 0.3)
        if kind == "flame":
            pic = CELL[kind][int(t * 21 + t0 * 97) % 16]
            size *= np.interp(k, [0, 0.2, 0.65, 1], [0.35, 1, 0.9, 0.3])
        else:
            pic = CELL[kind][int(k * 16)]
        tint = (150, 124, 118) if kind == "smoke" else None
        paste(im, pic.rotate(rot), x, y, z, size, size, a * (0.8 if kind == "smoke" else 1), tint)
    if 0 <= t < 0.16:
        s = R * 3.4 * (0.4 + 0.6 * t / 0.16)
        paste(im, IMG["flare"], 0, R * 0.45, 0, s, s)
    return im.convert("RGB")


if __name__ == "__main__":
    fr = [draw(i / 20 - 0.1) for i in range(84)]
    fr[0].save(f"{ROOT}/docs/fx_rukko_q.gif", save_all=True, append_images=fr[1:], duration=50, loop=0, optimize=True)
    big = Image.new("RGB", (W * 3, H * 2))
    for i, t in enumerate((0.05, 0.15, 0.3, 0.55, 1.2, 2.4)):
        big.paste(draw(t), (i % 3 * W, i // 3 * H))
    big.save(f"{ROOT}/docs/fx_rukko_q.png", optimize=True)
