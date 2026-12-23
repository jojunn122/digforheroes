"""Звук катсцены: всё синтезировано здесь же, чужих записей нет. python3 sound.py выход.wav [-v]   (нужен numpy)"""
import sys, wave, json, os
import numpy as np
T = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'time.json')))
CUT1, CUT2, STRIKE, CUT3, CUT4, CUT5, CLAP, HIT, CUT6, CUT7, CUT8, END = (T[k] for k in ('cut1', 'cut2', 'strike', 'cut3', 'cut4', 'cut5', 'clap', 'hit', 'cut6', 'cut7', 'cut8', 'end'))
SR = 48000; N = int(SR * END); t = np.arange(N) / SR; rng = np.random.default_rng(11)
mix = np.zeros((N, 2)); wet = np.zeros((N, 2))

def env(points):  # ломаная громкости: [(секунда, значение), ...]
    x, y = zip(*points); return np.interp(t, x, y)
def noise(n=N): return rng.standard_normal(n)
def band(x, lo, hi, soft=0.35):  # полоса частот с мягкими краями
    f = np.fft.rfftfreq(len(x), 1 / SR); X = np.fft.rfft(x); lf = np.log2(np.maximum(f, 1)); a, b = np.log2(max(lo, 1)), np.log2(hi)
    return np.fft.irfft(X / (1 + np.exp(-(lf - a) / soft * 4)) / (1 + np.exp((lf - b) / soft * 4)), len(x))
def norm(x): return x / (np.abs(x).max() + 1e-9)
def sweep(freq): return np.sin(2 * np.pi * np.cumsum(freq) / SR)
def add(x, g=1.0, pan=0.0, rev=0.0):
    p = (np.asarray(pan) + 1) * np.pi / 4; s = np.stack([x * np.cos(p), x * np.sin(p)], 1) * g; mix[:] += s; wet[:] += s * rev
def put(sec, y, g=1.0, pan=0.0, rev=0.0):
    a = int(sec * SR); b = min(N, a + len(y)); z = np.zeros(N); z[a:b] = y[: b - a]; add(z, g, pan, rev)
def span(d): return np.arange(int(d * SR)) / SR
def bell(freqs, decay, dur, amps=None):
    u = span(dur); y = np.zeros_like(u)
    for i, f in enumerate(freqs): y += (amps[i] if amps else 1 / (i + 1)) * np.sin(2 * np.pi * f * u + i) * np.exp(-u * (decay * (1 + 0.35 * i)))
    return y * np.minimum(1, u / 0.002)
def boom(dur, f0, drop, dec):  # низкий удар: частота падает
    u = span(dur); return np.sin(2 * np.pi * np.cumsum(f0 + drop * np.exp(-u * 8)) / SR) * np.exp(-u * dec)

# МОРЕ: тихий плеск в начале и в конце, широкий по сторонам
for ch, ph in ((0, 0.0), (1, 1.9)):
    lap = norm(band(noise(), 260, 2600)) * (0.35 + 0.65 * np.clip(np.sin(t * 2.3 + ph) * np.sin(t * 0.9 + ph * 2) + 0.35, 0, 1) ** 1.5)
    s = lap * env([(0, 0), (0.5, 0.075), (CUT1, 0.06), (CUT1 + 0.05, 0.02), (STRIKE - 0.1, 0.0), (CUT8, 0.0), (CUT8 + 0.4, 0.07), (END - 0.8, 0.075), (END, 0)]); mix[:, ch] += s
wind = norm(band(noise(), 160, 640)) * (0.7 + 0.3 * np.sin(t * 1.3)); add(wind * env([(0, 0), (0.6, 0.09), (CUT1, 0.07), (CUT2, 0.03), (STRIKE - 0.06, 0), (CUT3, 0.0), (CUT4 - 0.3, 0.05), (CUT4, 0.03), (CUT5, 0.05), (HIT, 0), (CUT8, 0.04), (END, 0)]), 1, 0.4 * np.sin(t * 0.8), 0.2)
drone = norm(np.sin(2 * np.pi * 49 * t) + 0.6 * np.sin(2 * np.pi * 49.4 * t) + 0.4 * np.sin(2 * np.pi * 73.6 * t + 0.7) + 0.2 * np.sin(2 * np.pi * 98.3 * t)); add(drone * env([(0, 0), (0.8, 0.11), (CUT1, 0.15), (STRIKE - 0.12, 0.26), (STRIKE - 0.05, 0), (CUT3, 0.0), (CUT4 - 0.4, 0.05), (CUT4 + 0.3, 0.22), (CUT5, 0.25), (CLAP - 0.05, 0.34), (CLAP, 0), (END, 0)]))

# СЖИМАЕТ КУЛАКИ: два удара сердца, треск силы, нарастающий гул
for s, g in ((CUT1 + 0.05, 0.42), (CUT1 + 0.24, 0.26), (CUT1 + 0.62, 0.5), (CUT1 + 0.81, 0.32)): put(s, boom(0.4, 42, 46, 13), g, 0, 0.15)
k = np.clip((t - CUT1 + 0.4) / (STRIKE - 0.06 - CUT1 + 0.4), 0, 1); on = (t < STRIKE - 0.06) * k
add(sweep(90 + 420 * k ** 2.4) * on ** 2.5 * (0.7 + 0.3 * np.sin(t * 2 * np.pi * (11 + 16 * k))), 0.085, 0, 0.3); add(norm(band(noise(), 900, 7000)) * on ** 3, 0.10, 0, 0.3)
def crackle(a, b, n, g, wide=0.8):
    z = np.zeros(N)
    for _ in range(n):
        s = a + (b - a) * rng.random(); L = int((0.006 + 0.03 * rng.random()) * SR); u = np.arange(L) / SR; j = int(s * SR); e = min(N, j + L); z[j:e] += (norm(band(noise(L), 1300, 9500)) * np.exp(-u * (90 + 300 * rng.random())) * rng.random() ** 2)[: e - j]
    add(z, g, wide * np.sin(t * 23 + 1), 0.3)
crackle(CUT1, STRIKE - 0.08, 90, 0.22)

# УДАР КУЛАКАМИ: воздух лопается, как стекло. Два отголоска слабее, осколки сыплются
def shatter(s, g, seed):
    r = np.random.default_rng(seed); u = span(1.6); y = np.tanh(2.2 * boom(1.6, 31, 74, 2.4)) * 0.75 + 2.6 * norm(band(noise(len(u)), 500, 12000)) * np.exp(-u * 26) + 1.7 * norm(band(noise(len(u)), 160, 1500)) * np.exp(-u * 6.5) + 0.9 * norm(band(noise(len(u)), 1800, 9000)) * np.exp(-u * 4.5); put(s, y, 0.62 * g, 0, 0.45)
    for i in range(int(46 * g)):
        d = 0.02 + 0.9 * r.random() ** 2.2; f = 2100 + 6200 * r.random(); put(s + d, bell([f, f * 1.51, f * 2.27], 13 + 22 * r.random(), 0.32, [1, 0.6, 0.4]), 0.16 * g * (1 - 0.6 * d) * r.random(), r.uniform(-0.95, 0.95), 0.6)
shatter(STRIKE, 1.0, 1); shatter(STRIKE + 0.42, 0.55, 2); shatter(STRIKE + 0.86, 0.42, 3)
crackle(STRIKE + 0.02, CUT3 - 0.1, 260, 0.55, 0.95); add((np.sign(np.sin(2 * np.pi * 59 * t)) * 0.4 + np.sin(2 * np.pi * 118 * t)) * norm(band(noise(), 20, 90)) * env([(STRIKE, 0), (STRIKE + 0.03, 0.7), (CUT3 - 0.2, 0.18), (CUT3, 0), (END, 0)]), 0.16, 0, 0.2)
for i in range(38): d = rng.random(); f = 2600 + 5200 * rng.random(); put(CUT3 - 0.42 + 0.55 * d, bell([f, f * 1.47], 22, 0.25, [1, 0.5]), 0.030 * rng.random(), rng.uniform(-0.9, 0.9), 0.7)

# СИЛА УХОДИТ К ГОРИЗОНТАМ: два порыва, влево и вправо, потом тихо, вода отступает
wh = env([(CUT3 - 0.01, 0), (CUT3 + 0.02, 1), (CUT3 + 0.45, 0.4), (CUT4, 0.06), (CUT4 + 0.05, 0), (END, 0)])
for sd in (-1, 1): add(norm(band(noise(), 120, 2600)) * wh, 0.30, sd * env([(CUT3, 0.15), (CUT3 + 0.5, 1), (END, 1)]), 0.35)
add(sweep(env([(CUT3, 210), (CUT4, 62), (END, 60)])) * wh, 0.20, 0, 0.5)

# ВОЛНЫ РАСТУТ: рокот снизу, шум воды с двух сторон, всё громче до хлопка
ro = env([(CUT4 - 0.35, 0), (CUT4, 0.12), (CUT5, 0.40), (CUT5 + 0.6, 0.62), (CLAP - 0.08, 1.0), (CLAP + 0.02, 0.5), (HIT - 0.09, 0), (END, 0)])
add(np.tanh(2.0 * norm(band(noise(), 24, 130)) * 1.6) * ro, 0.52, 0, 0.2)
for sd in (-1, 1): add(norm(band(noise(), 180, 1500)) * ro ** 1.3 * (0.8 + 0.2 * np.sin(t * 5.1 + sd)), 0.40, sd * 0.85, 0.25); add(norm(band(noise(), 1800, 8000)) * ro ** 2.2, 0.13, sd * 0.9, 0.25)
# ЛЕВИАФАН: низкий протяжный зов, как у кита, с хрипом
def call(s, d, f0, f1, f2, g, pan, rev):
    u = span(d); q = u / d; f = np.where(q < 0.45, f0 + (f1 - f0) * (q / 0.45) ** 0.8, f1 + (f2 - f1) * np.clip((q - 0.45) / 0.55, 0, 1) ** 1.4) * (1 + 0.012 * np.sin(u * 31)); ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(ph * h + 0.4 * h) / h ** 0.9 * np.exp(-((h * f1 - 330) / 420) ** 2) for h in range(1, 14)) + 0.5 * np.sin(ph * 0.5); y *= (1 + 0.35 * norm(band(noise(len(u)), 18, 60))) * np.sin(np.pi * np.clip(q, 0, 1)) ** 0.7
    put(s, np.tanh(1.6 * norm(y)), g, pan, rev)
call(CUT4 + 0.30, 1.25, 58, 104, 47, 0.42, 0.25, 0.9); call(CUT5 + 0.25, 1.15, 66, 92, 118, 0.20, -0.6, 0.9)
put(CUT4 + 0.62, bell([98, 147, 196, 294], 2.4, 1.6, [1, 0.8, 0.5, 0.3]), 0.20, 0, 0.6)
# хор: держит аккорд, пока стены сходятся. В конце светлый аккорд
def choir(notes, e, g):
    pad = np.zeros((N, 2))
    for i, fr in enumerate(notes):
        for det, pn in ((-0.004, 0), (0.004, 1)): ph = 2 * np.pi * fr * (1 + det) * t + i + 0.05 * np.sin(t * 31 + i); pad[:, pn] += sum(np.sin(ph * h) / h ** 1.6 for h in range(1, 7)) / (1 + 0.22 * i) * (0.85 + 0.15 * np.sin(t * (0.9 + 0.13 * i) + i))
    pad = pad / np.abs(pad).max() * np.asarray(e)[:, None] * g; mix[:] += pad; wet[:] += pad * 0.8
choir([73.4, 110, 146.8, 174.6, 220, 293.7, 349.2], env([(CUT4 + 0.2, 0), (CUT5, 0.35), (CLAP - 0.1, 1), (CLAP + 0.02, 0.5), (HIT - 0.09, 0), (END, 0)]), 0.27)
choir([73.4, 110, 146.8, 185, 220, 277.2, 370], env([(CUT8 - 0.3, 0), (CUT8 + 0.6, 1), (END - 0.7, 0.8), (END - 0.05, 0), (END, 0)]), 0.10)
choir([97.9, 146.8, 196], env([(0, 0), (0.7, 1), (CUT1 - 0.1, 0.8), (CUT1 + 0.1, 0), (END, 0)]), 0.06)
kk = np.clip((t - CUT5 - 0.3) / (CLAP - CUT5 - 0.3), 0, 1) * (t < CLAP + 0.02); add(sweep(160 + 900 * kk ** 1.8) * kk ** 3 * (0.7 + 0.3 * np.sin(t * 55)), 0.06, 0, 0.5)

# СТОЛКНОВЕНИЕ. До него 0.1 секунды полной тишины (её ставит gate ниже)
u = span(4.4); y = np.tanh(2.1 * boom(4.4, 29, 66, 1.3)) * 0.8 + 2.6 * norm(band(noise(len(u)), 300, 11000)) * np.exp(-u * 15) + 2.0 * norm(band(noise(len(u)), 90, 900)) * np.exp(-u * 1.9) + 1.5 * norm(band(noise(len(u)), 500, 6500)) * np.exp(-u * 1.7) * np.minimum(1, u / 0.10); put(HIT, y, 0.80, 0, 0.6)
shatter(HIT + 0.03, 0.6, 9); put(HIT + 0.11, boom(2.5, 33, 50, 1.6), 0.5, 0, 0.3)
add(norm(band(noise(), 500, 4200)) * env([(CUT6 - 0.02, 0), (CUT6 + 0.03, 0.85), (CUT7 - 0.05, 0.45), (CUT7 + 0.08, 0), (END, 0)]) * (0.7 + 0.3 * np.sin(t * 21)), 0.20, 0.5 * np.sin(t * 7), 0.2)
# вода рушится обратно, потом дождь
add(norm(band(noise(), 90, 1400)) * env([(CUT7 - 0.05, 0), (CUT7 + 0.05, 0.8), (CUT8 - 0.1, 0.55), (CUT8 + 0.5, 0.12), (12.2, 0), (END, 0)]), 0.34, 0.2 * np.sin(t * 3), 0.4); add(norm(band(noise(), 2400, 9500)) * env([(CUT7, 0), (CUT7 + 0.2, 0.7), (CUT8, 0.6), (CUT8 + 1.1, 0.22), (END - 0.3, 0.02), (END, 0)]), 0.10, 0.3 * np.sin(t * 2), 0.3)
for i in range(120): d = rng.random() ** 1.6; f = 900 + 2600 * rng.random(); v = span(0.05); put(CUT8 + 1.8 * d, np.sin(2 * np.pi * (f * v + 9000 * v * v)) * np.exp(-v * 95), 0.05 * rng.random() * (1 - 0.7 * d), rng.uniform(-0.9, 0.9), 0.4)
call(CUT8 + 0.55, 1.5, 88, 132, 74, 0.075, -0.6, 1.0); call(CUT8 + 0.95, 1.0, 104, 148, 98, 0.05, 0.7, 1.0)

# ЭХО и общий уровень
def reverb(x, sec, lo, hi):
    n = int(sec * SR); u = np.arange(n) / SR; out = np.zeros_like(x)
    for c in range(2): h = band(noise(n), lo, hi) * np.exp(-u * 6.2 / sec) * np.minimum(1, u / 0.012); h /= np.sqrt((h ** 2).sum()); m = 2 ** int(np.ceil(np.log2(N + n))); out[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], m) * np.fft.rfft(h, m), m)[:N]
    return out
gate = env([(0, 1), (STRIKE - 0.07, 1), (STRIKE - 0.04, 0.05), (STRIKE - 0.002, 0.05), (STRIKE - 0.001, 1), (HIT - 0.11, 1), (HIT - 0.085, 0), (HIT - 0.003, 0), (HIT - 0.001, 1), (END, 1)])[:, None]
tail = env([(0, 1), (END - 0.6, 1), (END - 0.02, 0), (END, 0)])[:, None]
def shelf(x):  # поднимаем середину и верх, самый низ убираем: динамик телефона его не играет
    f = np.fft.rfftfreq(N, 1 / SR); lf = np.log2(np.maximum(f, 1)); g = 10 ** ((-9 / (1 + np.exp((lf - np.log2(38)) * 7)) + 8.5 / (1 + np.exp(-(lf - np.log2(260)) * 2.6))) / 20); return np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * g, N) for c in range(2)], 1)
s = np.tanh(shelf(mix + reverb(wet, 2.8, 140, 6500) * 0.42) * gate * tail * 1.0) * 0.97; s *= 0.93 / np.abs(s).max()
with wave.open(sys.argv[1], 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((s * 32767).astype('<i2').tobytes())
if '-v' in sys.argv:
    small = np.stack([band(s[:, c], 250, 12000) for c in range(2)], 1)  # что слышно на телефоне
    for i in range(int(END * 4)): j = slice(int(i * SR / 4), int((i + 1) * SR / 4)); r, m = (20 * np.log10(np.sqrt((x[j] ** 2).mean()) + 1e-6) for x in (s, small)); print(f"{i/4:5.2f}  all {r:6.1f} dB  phone {m:6.1f} dB  peak {np.abs(s[j]).max():.2f} " + '#' * max(0, int(60 + m)))
