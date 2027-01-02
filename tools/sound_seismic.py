"""Свои звуки Seismic Devastation (Hodrek, Q): считаются с нуля, чужих записей внутри нет. Помощники те же, что в sound_azure.py.

python3 tools/sound_seismic.py [папка]   (нужны numpy, scipy и ffmpeg, по умолчанию пишет в assets/sounds)
python3 tools/sound_seismic.py mix файл.wav game|cine секунд секунда_взрыва   дорожка к ролику: звуки в свои секунды, громкость около -20 LUFS

charge: воздух сжимается. punch: удар и раскол пространства. fly: полёт, по кругу. blast: взрыв давления. pulse: волна земли. rumble: гул пластов, по кругу.
Громкость и резкий верх держим низко нарочно (владелец, 2027-01-01). Номера после загрузки в Roblox впиши в Sounds.Own."""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_azure import R, T, band, drive, ends, noise, norm, room, soft, sparks, sweep, tone  # noqa: E402


def glass(t, n, life, lo, hi, late=0.0):
    """толстое стекло трескается: короткие глухие звоны вразнобой"""
    r, out = np.random.default_rng(n), np.zeros(len(t) + R)
    for _ in range(n):
        i = int((late + r.exponential(life)) * R)
        if i >= len(t):
            continue
        f, d = r.uniform(lo, hi), r.uniform(.012, .06)
        m = int(d * 6 * R); q = np.arange(m) / R
        out[i:i + m] += (np.sin(2 * np.pi * f * q) + .5 * np.sin(2 * np.pi * f * 1.63 * q + 1)) * np.exp(-q / d) * r.uniform(.2, 1) ** 2
    return out[:len(t)]


def stones(t, rate, loud):
    return sparks(t, rate, loud, 90, 900, (.012, .05))


def charge():
    t = T(.68); k = np.clip(t / .58, 0, 1)
    hold = np.where(t < .58, 1, np.exp(-(t - .58) / .02))  # перед ударом миг тишины
    low = drive(tone(34 + 30 * k ** 2, t) + .5 * tone(68 + 62 * k ** 2, t), 2) * (.2 + .8 * k ** 1.4)
    shiver = tone(210 + 240 * k ** 2, t) * (1 + np.sin(2 * np.pi * (14 + 30 * k) * t)) * .10 * k ** 2
    return ends((low + shiver + sweep(len(t), 180, 900, 1.4) * k ** 2 * 1.2 + glass(t, 26, .3, 900, 2300) * .22 * k) * hold, .02, .03)


def punch():
    t = T(1.5)
    body = drive(tone(40 + 130 * np.exp(-t / .035), t), 2.4) * np.exp(-t / .2) * 1.6
    thump = band(noise(len(t)), 40, 260) * np.exp(-t / .07) * 2.6
    tear = sweep(len(t), 2400, 240, .5, .6) * np.exp(-t / .16) * 1.5
    rip = np.repeat(np.random.default_rng(4).uniform(0, 1, len(t) // 900 + 1) ** 2.5, 900)[:len(t)]
    crack = band(noise(len(t)), 300, 2100) * band(rip, None, 500) * np.exp(-t / .22) * 2.2
    return ends(room(body + thump + tear + crack + glass(t, 90, .16, 700, 2600, .01) * .34 + glass(t, 46, .5, 420, 1500, .1) * .22, .9, .32, 2600), .001, .2)


def fly():
    full, over = 1.5, .3
    t = T(full + over)
    z = band(noise(len(t)), 160, 620) * (1 + .35 * np.sin(2 * np.pi * 7.33 * t)) * 1.1 + band(noise(len(t)), 620, 1500) * .28 + drive(tone(52, t) + .6 * tone(78, t), 1.6) * .5
    n, m = int(full * R), int(over * R); w = np.sqrt(np.linspace(0, 1, m))
    z[:m] = z[:m] * w + z[n:n + m] * w[::-1]
    return z[:n]


def blast():
    t = T(3.4)
    low = drive(tone(26 + 96 * np.exp(-t / .1), t) * 1.5, 2.8) * np.exp(-t / .62) * 1.8
    mass = band(noise(len(t)), 30, 300) * np.exp(-t / .42) * 3
    push = sweep(len(t), 1500, 90, .45, .6) * np.exp(-t / .4) * 1.6
    rock = stones(t, lambda a: 34 if a > .2 else 2, lambda a: 1.5 * np.exp(-a / 1.0))
    return ends(room(low + mass + push + rock + glass(t, 120, .3, 380, 1700, .03) * .3, 2, .42, 1900), .0008, .7)


def pulse():
    t = T(1.9)
    low = drive(tone(24 + 40 * np.exp(-t / .16), t) * 1.4, 2.4) * (1 - np.exp(-t / .012)) * np.exp(-t / .5) * 1.8
    roll = band(noise(len(t)), 28, 190) * np.exp(-((t - .22) / .34) ** 2) * 2.6
    return ends(room(low + roll + stones(t, lambda a: 30 * np.exp(-((a - .35) / .4) ** 2) + 1, lambda a: 1.3 * np.exp(-a / .9)), 1.4, .35, 1400), .006, .5)


def rumble():
    full, over = 3.0, .5
    t = T(full + over)
    z = band(noise(len(t)), 24, 130) * (1 + .5 * np.sin(2 * np.pi * 1.667 * t + 1)) * 2 + stones(t, lambda a: 15, lambda a: .5) + band(noise(len(t)), 130, 420) * .3
    n, m = int(full * R), int(over * R); w = np.sqrt(np.linspace(0, 1, m))
    z[:m] = z[:m] * w + z[n:n + m] * w[::-1]
    return z[:n]


LOUD = {"charge": (1700, .075), "punch": (2400, .12), "fly": (1500, .05), "blast": (2000, .125), "pulse": (1400, .12), "rumble": (900, .07)}  # верх, средняя громкость
# ролик: (звук, секунда, сила, сколько длится по кругу или None, во сколько раз ниже)
SHOW = {
    "game": [("charge", 0, 1, None, 1), ("punch", .60, 1, None, 1), ("fly", .68, 1, "hit", 1), ("blast", "hit", 1, None, 1), ("pulse", ("hit", .45), .7, None, .9), ("pulse", ("hit", 1.0), .9, None, 1.08), ("pulse", ("hit", 1.65), 1.2, None, 1.3), ("rumble", ("hit", .5), 1, 3.6, 1)],
    "cine": [("charge", .55, .8, None, 2.9), ("punch", 2.55, 1.05, None, 1.2), ("punch", 3.46, .35, None, .8), ("fly", 3.46, 1, 2.24, 1.1), ("blast", 5.70, 1.1, None, 1.15), ("pulse", 7.40, .8, None, .95), ("pulse", 8.35, 1, None, 1.15), ("pulse", 9.20, 1.25, None, 1.35), ("rumble", 7.3, 1, 2.7, 1)],
}


def slow(x, k):
    return np.interp(np.arange(0, len(x) - 1, 1 / k), np.arange(len(x)), x)


def made():
    out = {}
    for f in (charge, punch, fly, blast, pulse, rumble):
        x = soft(f(), *LOUD[f.__name__])
        out[f.__name__] = x if f in (fly, rumble) else ends(x, .004, .04)
    return out


def mix(path, kind, long, hit):
    got, z = made(), np.zeros(int(long * R) + R * 6)
    at = lambda s: hit if s == "hit" else hit + s[1] if isinstance(s, tuple) else s
    for name, s, k, last, low in SHOW[kind]:
        x, i = slow(got[name], low), int(at(s) * R)
        if last:
            d = (hit - at(s)) if last == "hit" else last
            x = np.tile(x, int(d * R / len(x)) + 2)[:int((d + .25) * R)].copy()
            m = min(len(x) // 3, int(.4 * R)); x[:m] *= np.linspace(0, 1, m); x[-m:] *= np.linspace(1, 0, m)
        z[i:i + len(x)] += (x * k)[:len(z) - i]
    z = np.tanh(z[:int(long * R)] * 1.1) / 1.1
    z[-int(.3 * R):] *= np.linspace(1, 0, int(.3 * R))
    wavfile.write(path, R, (z * 32767).astype(np.int16))


if __name__ == "__main__":
    if sys.argv[1:2] == ["mix"]:
        mix(sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5]))
        sys.exit()
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
    os.makedirs(out, exist_ok=True)
    for name, x in made().items():
        with tempfile.TemporaryDirectory() as d:
            wav = os.path.join(d, "a.wav")
            wavfile.write(wav, R, (x * 32767).astype(np.int16))
            path = os.path.join(out, f"quake_{name}.ogg")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", path], check=True)
        print(path, f"{len(x) / R:.2f} c пик {np.abs(x).max():.2f} средняя {np.sqrt((x ** 2).mean()):.3f}")
