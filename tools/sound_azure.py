"""Свои звуки Azure Slash (Tolm, Q) и Celestial Annihilation (Tolm, F, файлы sun_*: то же, но ниже, длиннее и тяжелее): считаются с нуля, чужих записей внутри нет.

python3 tools/sound_azure.py [папка]   (нужны numpy, scipy и ffmpeg, по умолчанию пишет в assets/sounds)

charge: заряд на мече, 0.8 с до удара. swing: удар и отрыв полумесяца. fly: полёт, играет по кругу. blast: удар в конце.
Номера после загрузки в Roblox впиши в Sounds.Own (src/shared/Sounds.luau).
"""
import subprocess, sys, tempfile, os
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile

R = 44100
rng = np.random.default_rng(77)


def T(sec):
    return np.arange(int(sec * R)) / R


def band(x, lo, hi, n=2):
    kind, f = ("bandpass", [lo, hi]) if lo and hi else ("lowpass", hi) if hi else ("highpass", lo)
    return sosfilt(butter(n, f, kind, fs=R, output="sos"), x)


def noise(n):
    return rng.standard_normal(n)


def tone(f, t):  # f: частота в каждый миг
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / R)


def sweep(n, f0, f1, curve=1.0, q=0.5):
    """шум, у которого полоса едет от f0 к f1: куски внахлёст"""
    out, win = np.zeros(n + 4096), 2048
    w = np.hanning(win)
    for i in range(0, n, win // 2):
        f = f0 * (f1 / f0) ** ((i / n) ** curve)
        out[i:i + win] += band(noise(win + 400), f * (1 - q), min(f * (1 + q), 20000))[400:] * w
    return out[:n]


def sparks(t, rate, loud, lo=1800, hi=11000, size=(0.002, 0.016)):
    """электрический треск: короткие сухие разряды. rate: сколько в секунду, loud: громкость, оба от времени"""
    out = np.zeros(len(t) + R)
    i = 0
    while i < len(t):
        at = t[i]
        d = rng.uniform(*size)
        n = int(d * 7 * R)
        e = np.exp(-np.arange(n) / (d * R))
        c = rng.uniform(lo, hi * 0.6)
        z = band(noise(n + 200), c * 0.6, min(hi, c * 2))[200:] * e
        out[i:i + n] += z * loud(at) * rng.uniform(0.25, 1) ** 2
        i += max(1, int(rng.exponential(1 / max(rate(at), 0.1)) * R))
    return out[:len(t)]


def arc(t, f):
    """гудение дуги: шум рвётся f раз в секунду"""
    ph = np.cumsum(np.broadcast_to(f, t.shape) * (1 + 0.03 * band(noise(len(t)), None, 30) * 20)) / R
    gate = np.clip(1 - (ph % 1) * 3.2, 0, 1) ** 1.5
    z = band(noise(len(t)), 700, 6500) * gate
    return z + 0.5 * band(np.sign((ph % 1) - 0.5) * 0.6, 90, 2400)


def crack(sec, tail):
    """сухой щелчок молнии: сначала удар по всем частотам, потом рваный хвост вниз"""
    t = T(sec)
    z = noise(len(t)) * np.exp(-t / 0.006) * 1.6
    rip = np.repeat(rng.uniform(0, 1, len(t) // 380 + 1) ** 2.2, 380)[:len(t)]
    rip = band(rip, None, 900)
    z += sweep(len(t), 7000, 700, 0.5, 0.7) * rip * np.exp(-t / tail) * 3
    return z


def room(x, sec, k, hi=5000):
    t = T(sec)
    ir = band(noise(len(t)) * np.exp(-t / (sec * 0.22)), 90, hi)
    ir /= np.sqrt((ir ** 2).sum())
    return x + k * fftconvolve(x, ir)[:len(x)]


def drive(x, k):
    return np.tanh(x * k) / np.tanh(k)


def ends(x, a=0.002, b=0.06):
    n, m = int(a * R), int(b * R)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m) ** 2
    return x


def norm(x, peak):
    return x / np.abs(x).max() * peak


def soft(x, hi, loud):
    """мягко: режущий верх срезан дважды, самые острые пики придавлены, средняя громкость одна и та же (владелец: «уши вырубают»)"""
    x = band(band(x, None, hi), None, hi * 1.5)
    x = x / np.sqrt((x ** 2).mean()) * loud
    return np.tanh(x / 0.5) * 0.5


def charge():
    t = T(0.84)
    k = np.clip(t / 0.74, 0, 1)
    gap = np.where(t < 0.74, 1, np.exp(-(t - 0.74) / 0.012))  # миг тишины перед ударом: от неё удар кажется тяжелее
    low = drive(tone(42 + 46 * k ** 2, t) + 0.5 * tone(84 + 92 * k ** 2, t), 2.2) * (0.15 + 0.85 * k ** 1.5)
    buzz = arc(t, 55 + 150 * k ** 2) * 0.55 * k ** 1.6
    tick = sparks(t, lambda a: 14 + 130 * (a / 0.74) ** 2, lambda a: 0.35 + 1.1 * (a / 0.74))
    air = sweep(len(t), 260, 2600, 1.4) * k ** 3 * 1.5
    return ends(norm(drive(room((0.8 * low + buzz + tick + air) * gap, 0.4, 0.2), 1.2), 0.75), 0.01, 0.03)


def swing():
    t = T(0.95)
    hump = np.where(t < 0.07, (t / 0.07) ** 2, np.exp(-(t - 0.07) / 0.13))
    air = sweep(len(t), 2600, 260, 0.7, 0.6) * hump * 3.2
    body = drive(tone(48 + 95 * np.exp(-t / 0.05), t), 2.5) * np.exp(-t / 0.17) * 1.1
    steel = sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t / d) for f, a, d, p in
                [(1467, .07, .05, 1), (2383, .08, .05, 2), (3709, .07, .04, 3), (5231, .05, .03, 4)])  # лязг короткий: долгий звенит колоколом
    rip = crack(0.95, 0.1) * 0.75 + arc(t, 190 - 90 * np.clip(t / 0.5, 0, 1)) * 0.5 * np.exp(-t / 0.2)
    tick = sparks(t, lambda a: 90 * np.exp(-a / 0.25) + 4, lambda a: 1.6 * np.exp(-a / 0.35))
    return ends(norm(drive(room(air + body + steel + rip + tick, 0.7, 0.3), 1.5), 0.9))


def fly():
    full, over = 1.5, 0.3
    t = T(full + over)
    z = 0.9 * arc(t, 118) + 0.8 * sparks(t, lambda a: 75, lambda a: 0.9) + 0.35 * drive(tone(59, t) + tone(118.5, t), 2)
    z += band(noise(len(t)), 250, 1300) * 0.5 * (1 + 0.5 * np.sin(2 * np.pi * 9 * t))
    n, m = int(full * R), int(over * R)
    w = np.sqrt(np.linspace(0, 1, m))
    z[:m] = z[:m] * w + z[n:n + m] * w[::-1]  # конец переходит в начало: стыка по кругу нет
    return norm(drive(z[:n], 0.8), 0.7)


def blast():
    t = T(2.7)
    low = drive(tone(31 + 105 * np.exp(-t / 0.09), t) * 1.4, 2.6) * np.exp(-t / 0.42) * 1.5
    mass = band(noise(len(t)), 45, 420) * np.exp(-t / 0.3) * 2.4
    rip = crack(2.7, 0.24) * 1.5
    for at, k in (0.07, 0.7), (0.16, 0.5), (0.31, 0.35):  # молния бьёт не один раз, а рвётся
        i = int(at * R)
        rip[i:] += (crack(2.7, 0.12) * k)[:len(t) - i]
    buzz = arc(t, 72 + 120 * np.exp(-t / 0.3)) * 0.7 * np.exp(-t / 0.45)
    tick = sparks(t, lambda a: 150 * np.exp(-a / 0.5) + 5, lambda a: 2.1 * np.exp(-a / 0.9))
    rock = sparks(t, lambda a: 28 if a > 0.25 else 1, lambda a: 1.6 * np.exp(-a / 0.6), 180, 1500, (0.006, 0.03))
    return ends(norm(drive(room(low + mass + rip + buzz + tick + rock, 1.6, 0.4, 3500), 1.7), 0.97), 0.0005, 0.5)


# до какой частоты звук яркий и насколько громкий в среднем
# во сколько раз ниже и длиннее звучит F
SUN = {"charge": 0.68, "swing": 0.72, "fly": 0.66, "blast": 0.6}
LOUD = {"charge": (2500, 0.07), "swing": (3000, 0.105), "fly": (2300, 0.05), "blast": (2700, 0.11)}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")
    os.makedirs(out, exist_ok=True)
    for f, sun in [(f, s) for s in (False, True) for f in (charge, swing, fly, blast)]:
        x = f()
        if sun:
            x = np.interp(np.arange(0, len(x) - 1, SUN[f.__name__]), np.arange(len(x)), x)
        x = soft(x, *LOUD[f.__name__])
        x = x if f is fly else ends(x, 0.004, 0.03)
        with tempfile.TemporaryDirectory() as d:
            wav = os.path.join(d, "a.wav")
            wavfile.write(wav, R, (x * 32767).astype(np.int16))
            path = os.path.join(out, ("sun_" if sun else "azure_") + f.__name__ + ".ogg")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", path], check=True)
        print(path, "%.2f c" % (len(x) / R), "peak %.2f rms %.2f" % (np.abs(x).max(), np.sqrt((x ** 2).mean())))
