"""Звук катсцены: всё синтезировано здесь же, чужих записей нет. python3 sound.py выход.wav   (нужен numpy)"""
import sys, wave
import numpy as np
SR = 48000; END = 12.0; N = int(SR * END); t = np.arange(N) / SR; rng = np.random.default_rng(7)
mix = np.zeros((N, 2)); wet = np.zeros((N, 2))
CLICK, CUT1, CUT2, LINE0, LINE1, OPEN0, SPARK, CUT4, PASS, CUT5, DARK0, DARK1, HIT, CUT6, CUT7, CUT8 = 2.62, 1.45, 2.95, 3.05, 3.38, 3.62, 4.66, 5.5, 6.22, 6.5, 7.08, 7.5, 7.6, 8.5, 9.1, 9.95

def env(points):  # ломаная громкости: [(секунда, значение), ...]
    x, y = zip(*points); return np.interp(t, x, y)
def noise(n=N): return rng.standard_normal(n)
def band(x, lo, hi, soft=0.35):  # полоса частот с мягкими краями
    f = np.fft.rfftfreq(len(x), 1 / SR); X = np.fft.rfft(x); lf = np.log2(np.maximum(f, 1)); a, b = np.log2(max(lo, 1)), np.log2(hi)
    m = 1 / (1 + np.exp(-(lf - a) / soft * 4)) * 1 / (1 + np.exp((lf - b) / soft * 4)); return np.fft.irfft(X * m, len(x))
def norm(x): return x / (np.abs(x).max() + 1e-9)
def sweep(freq): return np.sin(2 * np.pi * np.cumsum(freq) / SR)
def add(x, g=1.0, pan=0.0, rev=0.0):  # pan: -1 слева, 1 справа, можно кривой
    p = (np.asarray(pan) + 1) * np.pi / 4; s = np.stack([x * np.cos(p), x * np.sin(p)], 1) * g; mix[:] += s; wet[:] += s * rev
def at(sec, dur):  # окно события
    a = int(sec * SR); b = min(N, a + int(dur * SR)); return a, b, np.arange(b - a) / SR
def put(sec, y, g=1.0, pan=0.0, rev=0.0):
    a = int(sec * SR); b = min(N, a + len(y)); z = np.zeros(N); z[a:b] = y[: b - a]; add(z, g, pan, rev)
def bell(freqs, decay, dur, amps=None):
    u = np.arange(int(dur * SR)) / SR; y = np.zeros_like(u)
    for i, f in enumerate(freqs): y += (amps[i] if amps else 1 / (i + 1)) * np.sin(2 * np.pi * f * u + i) * np.exp(-u * (decay * (1 + 0.35 * i)))
    return y * np.minimum(1, u / 0.002)

# ТИШИНА В НАЧАЛЕ: ветер и низкий гул
wind = norm(band(noise(), 180, 620)) * (0.7 + 0.3 * np.sin(t * 1.3) * np.sin(t * 0.47 + 1)); wind2 = norm(band(noise(), 240, 800)) * (0.7 + 0.3 * np.sin(t * 1.1 + 2))
w = env([(0, 0), (0.6, 0.10), (2.5, 0.07), (CUT2, 0.03), (3.6, 0.03), (5, 0.05), (DARK0, 0.06), (DARK1, 0), (CUT7, 0), (9.6, 0.05), (10.6, 0.13), (11.5, 0.09), (12, 0)])
mix[:, 0] += wind * w; mix[:, 1] += wind2 * w
drone = np.sin(2 * np.pi * 55 * t) + 0.6 * np.sin(2 * np.pi * 55.4 * t) + 0.35 * np.sin(2 * np.pi * 82.4 * t + 0.7) + 0.2 * np.sin(2 * np.pi * 110.3 * t)
add(norm(drone), 1, 0, 0.2) if False else add(norm(drone) * env([(0, 0), (0.8, 0.14), (2.4, 0.17), (2.6, 0.10), (CUT2, 0.02), (3.5, 0.02), (4.4, 0.16), (6.6, 0.18), (DARK0, 0.2), (DARK1 - 0.05, 0), (12, 0)]))

# КЛИНОК: поднялся и зазвенел. Скользит в ножны, щелчок, блик
put(0.55, bell([2790, 4180, 5630, 7420], 2.2, 1.6, [1, 0.7, 0.5, 0.35]), 0.045, 0.25, 0.5)
a, b, u = at(CUT1, CLICK - 0.08 - CUT1); k = u / u[-1]
sl = norm(band(noise(b - a), 2300, 7800)) * (0.25 + 0.75 * np.sin(np.pi * np.minimum(1, k * 1.08)) ** 0.7) * (0.75 + 0.25 * np.sin(u * 190)) + 0.10 * np.sin(2 * np.pi * np.cumsum(3300 + 900 * k) / SR) * np.sin(np.pi * k) ** 2
put(CUT1, sl * np.minimum(1, u / 0.05), 0.085, -0.15 + 0.3 * env([(CUT1, 0), (CLICK, 1)]), 0.25)
u = np.arange(int(0.25 * SR)) / SR; tick = norm(band(noise(len(u)), 1800, 9000)) * np.exp(-u * 260) + 0.8 * bell([1180, 1930, 3170], 38, 0.25, [1, 0.8, 0.6]) + 0.9 * np.sin(2 * np.pi * (150 - 120 * u) * u) * np.exp(-u * 34)
put(CLICK, norm(tick), 0.55, 0, 0.55); put(CLICK - 0.045, norm(tick) * np.exp(-u * 60), 0.13, 0, 0.3)
put(CLICK + 0.03, bell([4186, 6272, 8372, 10548], 3.4, 1.2, [1, 0.6, 0.45, 0.25]), 0.085, env([(CLICK, -0.5), (CUT2, 0.8)]), 0.8)

# ЛИНИЯ ПО НЕБУ, потом небо расходится: низкий стон и хор
d = LINE1 - LINE0 + 0.5; a, b, u = at(LINE0, d); k = np.clip(u / (LINE1 - LINE0), 0, 1)
z = (0.6 * np.sin(2 * np.pi * np.cumsum(700 * (9.5 ** k)) / SR) + 0.8 * norm(band(noise(b - a), 3000, 12000))) * np.where(u < LINE1 - LINE0, k ** 0.6, np.exp(-(u - LINE1 + LINE0) * 13))
put(LINE0, z, 0.11, env([(LINE0, -0.9), (LINE1, 0.9)]), 0.9)
o = env([(OPEN0 - 0.02, 0), (OPEN0 + 0.05, 1), (4.3, 0.55), (5.6, 0)]); f = env([(OPEN0, 118), (4.2, 44), (12, 36)])
gro = np.tanh(2.2 * (sweep(f) + 0.5 * sweep(f * 1.503) + 0.35 * sweep(f * 2.01 + 3 * np.sin(t * 31)))); add(gro * o, 0.34, 0, 0.5)
add(norm(band(noise(), 60, 420)) * o ** 1.5, 0.42, 0, 0.5); add(norm(band(noise(), 1400, 6000)) * env([(OPEN0, 0), (OPEN0 + 0.03, 1), (OPEN0 + 0.5, 0.18), (4.6, 0)]), 0.10, 0, 0.9)
pad = np.zeros((N, 2))
for i, fr in enumerate([73.4, 110.0, 146.8, 174.6, 220.0, 261.6, 349.2, 440.0]):
    for det, pn in ((-0.0035, 0), (0.0035, 1)):
        ph = 2 * np.pi * fr * (1 + det) * t + i; y = sum(np.sin(ph * h) / h ** 1.7 for h in range(1, 6)); pad[:, pn] += y / (1 + 0.28 * i) * (0.8 + 0.2 * np.sin(t * (0.9 + 0.13 * i) + i))
pad /= np.abs(pad).max(); pe = env([(OPEN0, 0), (4.6, 0.20), (5.6, 0.24), (6.4, 0.17), (DARK0, 0.16), (DARK1 - 0.08, 0), (9.6, 0), (10.4, 0.075), (11.2, 0.06), (11.95, 0)])[:, None]; mix += pad * pe; wet += pad * pe * 0.7
# ТОЧКА: чистый звон
put(SPARK, bell([1318.5, 1975.5, 2637, 3951], 1.6, 2.4, [1, 0.6, 0.35, 0.2]) * 1.0, 0.13, 0.05, 1.0)

# ПОЛЁТ: рёв растёт, проходит мимо, уходит вниз
ro = env([(SPARK + 0.2, 0), (CUT4, 0.10), (6.0, 0.42), (PASS, 1), (6.36, 0.62), (CUT5, 0.30), (7.0, 0.40), (7.4, 0.78), (DARK1, 0.45), (DARK1 + 0.05, 0), (12, 0)])
pn = env([(CUT4, -0.25), (6.1, -0.3), (6.34, 0.55), (CUT5, 0.2), (CUT5 + 0.01, -0.3), (HIT, 0.15)])
low, mid, hi = norm(band(noise(), 35, 170)), norm(band(noise(), 170, 900)), norm(band(noise(), 900, 5200)); add(np.tanh(1.7 * (low * 1.1 + mid * 0.6 * ro)) * ro, 0.62, pn * 0.6, 0.25); add(hi * ro ** 2.4, 0.22, pn, 0.3)
dop = env([(CUT4, 175), (6.05, 190), (6.38, 92), (CUT5, 84), (7.5, 150)]); add(np.tanh(3 * (sweep(dop) + 0.6 * sweep(dop * 1.49))) * ro ** 1.6, 0.15, pn, 0.3)
rise = env([(6.6, 0), (7.4, 1), (DARK1, 0.6), (DARK1 + 0.04, 0), (12, 0)]); add(sweep(env([(6.6, 220), (7.5, 1250)])) * rise ** 2 * (0.7 + 0.3 * np.sin(t * 60)), 0.05, 0, 0.6)

# УДАР. До него 0.1 секунды полной тишины (её ставит gate ниже)
u = np.arange(int(4.2 * SR)) / SR; boom = np.sin(2 * np.pi * np.cumsum(27 + 62 * np.exp(-u * 7)) / SR) * np.exp(-u * 1.25); crack = band(noise(len(u)), 300, 9000) * np.exp(-u * 26)
body = band(noise(len(u)), 30, 520) * np.exp(-u * 2.3); fire = band(noise(len(u)), 90, 1500) * np.exp(-u * 1.5) * np.minimum(1, u / 0.12)
y = np.tanh(1.9 * boom + 1.5 * norm(body) * 1.4) + 0.85 * norm(crack) + 0.42 * norm(fire) * (0.75 + 0.25 * np.sin(u * 43) * np.sin(u * 17)); put(HIT, y, 0.80, 0, 0.55)
for i in range(70):  # камни: глухие удары вразброс
    s = HIT + 0.35 + 2.0 * rng.random() ** 1.3; u = np.arange(int(0.22 * SR)) / SR; f0 = 60 + 210 * rng.random(); q = np.sin(2 * np.pi * f0 * u * (1 - 0.8 * u)) * np.exp(-u * (22 + 30 * rng.random())) + 0.35 * norm(band(noise(len(u)), 300, 2600)) * np.exp(-u * 60)
    put(s, q, (0.05 + 0.13 * rng.random() ** 2) * (1.15 - (s - HIT) / 2.6), rng.uniform(-0.9, 0.9), 0.35)
rush = norm(band(noise(), 500, 3600)); add(rush * env([(CUT6 - 0.02, 0), (CUT6 + 0.03, 0.75), (CUT7, 0.35), (CUT7 + 0.1, 0), (12, 0)]) * (0.7 + 0.3 * np.sin(t * 21)), 0.17, 0.4 * np.sin(t * 7), 0.2)

# ОСТЫВАЕТ: треск корки, шипение. ПЕПЕЛ: тихий песок по ветру
cr = np.zeros(N)
for i in range(190):
    s = CUT7 - 0.2 + 2.0 * rng.random() ** 1.2; j = int(s * SR); L = int(0.03 * SR); u = np.arange(L) / SR; e = min(N, j + L); cr[j:e] += (norm(band(noise(L), 900, 7000)) * np.exp(-u * (180 + 300 * rng.random())) * rng.random() ** 2)[: e - j]
add(cr, 0.34, 0.25 * np.sin(t * 9), 0.3); add(norm(band(noise(), 2600, 9500)) * env([(CUT7 - 0.1, 0), (9.2, 0.5), (10.0, 0.10), (10.6, 0), (12, 0)]), 0.055, 0.1, 0.2)
grain = norm(band(noise(), 3800, 11000)) * (0.45 + 0.55 * np.clip(norm(band(noise(), 3, 14)) * 1.6, 0, 1)); add(grain * env([(9.55, 0), (10.1, 0.8), (10.8, 1), (11.5, 0.35), (11.95, 0), (12, 0)]), 0.075, env([(9.6, 0.5), (11.6, -0.5)]), 0.4)
put(11.05, bell([880, 1318.5, 1760], 1.9, 0.95, [1, 0.45, 0.2]) * 1.0, 0.035, -0.1, 0.9)

# ЭХО: короткое в начале, огромное после удара
def reverb(x, sec, lo, hi):
    n = int(sec * SR); u = np.arange(n) / SR; out = np.zeros_like(x)
    for c in range(2): h = band(noise(n), lo, hi) * np.exp(-u * 6.2 / sec) * np.minimum(1, u / 0.012); h /= np.sqrt((h ** 2).sum()); m = 2 ** int(np.ceil(np.log2(N + n))); out[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], m) * np.fft.rfft(h, m), m)[:N]
    return out
gate = env([(0, 1), (DARK1 - 0.02, 1), (DARK1 + 0.02, 0), (HIT - 0.003, 0), (HIT - 0.001, 1), (12, 1)])[:, None]
tail = env([(0, 1), (CUT2 - 0.03, 1), (CUT2 + 0.02, 0.45), (LINE0, 1), (11.3, 1), (11.97, 0), (12, 0)])[:, None]
s = (mix + reverb(wet, 2.8, 140, 6500) * 0.42) * gate * tail
s = np.tanh(s * 1.15) * 0.97; s *= 0.93 / np.abs(s).max(); s[-int(0.02 * SR):] *= np.linspace(1, 0, int(0.02 * SR))[:, None]
with wave.open(sys.argv[1], 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((s * 32767).astype('<i2').tobytes())
if '-v' in sys.argv:
    for i in range(0, 48): q = s[int(i * SR / 4):int((i + 1) * SR / 4)]; print(f"{i/4:5.2f}  rms {20*np.log10(np.sqrt((q**2).mean())+1e-6):6.1f} dB  peak {np.abs(q).max():.2f} " + '#' * int(60 + 20*np.log10(np.sqrt((q**2).mean())+1e-6)))
