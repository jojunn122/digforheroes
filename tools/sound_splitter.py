"""Свои звуки World Splitter (Hodrek, E): считаются с нуля. Помощники те же, что в sound_seismic.py.

python3 tools/sound_splitter.py [папка]   (нужны numpy, scipy и ffmpeg, по умолчанию пишет в assets/sounds)
python3 tools/sound_splitter.py mix файл.wav game|cine секунд   дорожка к ролику

charge: воздух сжимается вокруг клинка. strike: лезвие в землю, камень лопнул. run: трещина бежит, по кругу. heave: плиты пошли. fall: плита упала на дно.
Громкость и резкий верх держим низко нарочно (владелец, 2027-01-01). Номера после загрузки в Roblox впиши в Sounds.Own."""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_azure import R, T, band, drive, ends, noise, room, soft, sweep, tone  # noqa: E402
from sound_seismic import glass, slow, stones  # noqa: E402


def charge():
    t = T(1.0); k = np.clip(t / .84, 0, 1)
    low = drive(tone(28 + 20 * k ** 2, t) + .5 * tone(56 + 44 * k ** 2, t), 2) * (.2 + .8 * k ** 1.3)
    whoosh = band(noise(len(t)), 120, 900) * np.exp(-((t - .95) / .05) ** 2) * 2.2  # клинок пошёл вниз
    return ends(low * np.where(t < .84, 1, np.exp(-(t - .84) / .04)) + sweep(len(t), 140, 700, 1.4) * k ** 2 * np.where(t < .84, 1, 0) + whoosh + glass(t, 20, .35, 700, 1900) * .18 * k, .03, .02)


def strike():
    t = T(2.4)
    body = drive(tone(24 + 120 * np.exp(-t / .05), t) * 1.4, 2.8) * np.exp(-t / .42) * 1.9
    thump = band(noise(len(t)), 30, 240) * np.exp(-t / .12) * 3.2
    steel = (np.sin(2 * np.pi * 311 * t) + .6 * np.sin(2 * np.pi * 487 * t + 1)) * np.exp(-t / .16) * .16
    rip = np.repeat(np.random.default_rng(9).uniform(0, 1, len(t) // 1100 + 1) ** 2.5, 1100)[:len(t)]
    crack = band(noise(len(t)), 180, 1500) * band(rip, None, 400) * np.exp(-t / .38) * 2.6
    return ends(room(body + thump + steel + crack + glass(t, 60, .2, 500, 1900, .01) * .26 + stones(t, lambda a: 26, lambda a: 1.1 * np.exp(-a / .8)), 1.6, .38, 1900), .001, .4)


def run():
    full, over = 2.4, .5
    t = T(full + over)
    rip = np.repeat(np.random.default_rng(3).uniform(0, 1, len(t) // 1500 + 1) ** 2, 1500)[:len(t)]
    z = band(noise(len(t)), 24, 140) * (1 + .4 * np.sin(2 * np.pi * 2.5 * t)) * 2 + band(noise(len(t)), 160, 800) * band(rip, None, 200) * 1.1 + stones(t, lambda a: 24, lambda a: .7)
    n, m = int(full * R), int(over * R); w = np.sqrt(np.linspace(0, 1, m))
    z[:m] = z[:m] * w + z[n:n + m] * w[::-1]
    return z[:n]


def heave():
    t = T(3.2)
    swell = np.exp(-((t - .5) / .55) ** 2)
    low = drive(tone(22 + 9 * np.sin(2 * np.pi * .8 * t), t) * 1.5, 2.2) * swell * 1.6
    grind = band(noise(len(t)), 40, 360) * (1 + .6 * np.sin(2 * np.pi * (5 + 3 * t) * t)) * np.exp(-((t - .7) / .7) ** 2) * 2.2
    return ends(room(low + grind + stones(t, lambda a: 42 * np.exp(-((a - .9) / .8) ** 2) + 2, lambda a: 1.3 * np.exp(-a / 1.5)), 2, .4, 1300), .02, .7)


def fall():
    t = T(1.6)
    low = drive(tone(26 + 50 * np.exp(-t / .07), t) * 1.3, 2.2) * np.exp(-t / .3) * 1.5
    return ends(room(low + band(noise(len(t)), 30, 260) * np.exp(-t / .16) * 2 + stones(t, lambda a: 20 * np.exp(-a / .5), lambda a: np.exp(-a / .5)), 2.2, .5, 900), .002, .4)


LOUD = {"charge": (1500, .07), "strike": (2000, .13), "run": (1100, .075), "heave": (1100, .11), "fall": (800, .08)}
SHOW = {  # звук, секунда, сила, сколько длится по кругу, во сколько раз ниже
    "game": [("charge", 0, 1, None, 1), ("strike", 1.0, 1.1, None, 1), ("run", 1.05, .9, 3.3, 1), ("heave", 1.45, 1, None, 1)] + [("fall", t, k, None, 1) for t, k in ((2.3, .7), (2.7, .6), (3.15, .9), (3.6, .6), (3.95, .8))],
    "cine": [("charge", 1.35, .85, None, 2.75), ("strike", 4.083, 1.15, None, 1.3), ("run", 4.2, 1, 5.2, 1.1), ("heave", 5.3, .9, None, 1.2), ("heave", 6.9, .9, None, 1.35)] + [("fall", t, k, None, 1.15) for t, k in ((6.3, .8), (6.9, .7), (7.5, 1), (8.0, .8), (8.5, .9), (9.1, .6), (9.5, .5))],
}


def made():
    return {f.__name__: (x if f is run else ends(x, .004, .04)) for f in (charge, strike, run, heave, fall) for x in (soft(f(), *LOUD[f.__name__]),)}


if __name__ == "__main__":
    if sys.argv[1:2] == ["mix"]:
        got, long = made(), float(sys.argv[4]); z = np.zeros(int(long * R) + R * 9)
        for name, at, k, last, low in SHOW[sys.argv[3]]:
            x, i = slow(got[name], low), int(at * R)
            if last:
                x = np.tile(x, int(last * R / len(x)) + 2)[:int(last * R)].copy(); m = int(.5 * R); x[:m // 4] *= np.linspace(0, 1, m // 4); x[-m:] *= np.linspace(1, 0, m)
            z[i:i + len(x)] += (x * k)[:len(z) - i]
        z = np.tanh(z[:int(long * R)] * 1.1) / 1.1; m = int(.3 * R); z[-m:] *= np.linspace(1, 0, m)
        wavfile.write(sys.argv[2], R, (z * 32767).astype(np.int16)); sys.exit()
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
    for name, x in made().items():
        with tempfile.TemporaryDirectory() as d:
            wav = os.path.join(d, "a.wav"); wavfile.write(wav, R, (x * 32767).astype(np.int16))
            path = os.path.join(out, f"split_{name}.ogg"); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", path], check=True)
        print(path, f"{len(x) / R:.2f} c пик {np.abs(x).max():.2f} средняя {np.sqrt((x ** 2).mean()):.3f}")
