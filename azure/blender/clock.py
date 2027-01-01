"""ВРЕМЯ. Все моменты сцены в одном месте: их читают тело, эффекты, камера и упаковка для Roblox."""
import math
FPS, LENGTH, HIT_F = 240, 10.0, 531
HIT = (HIT_F - 1) / FPS            # 2.2083: лезвие касается земли
STEP, LEAP, LAND = 1.50, 1.575, 1.79  # толчок, отрыв, передняя ступня в земле
SPHERE, LOAD = 3.10, 4.50          # сфера собралась, перегрузка
COLLAPSE = 1240 / FPS              # 5.1667: кадр 124 ролика
PEAK, BLAST = 5.80, 6.05           # белое ядро, оболочка лопнула
PULSES = (3.55, 4.05, 4.50)
MARKS = {"ENERGY": 0, "ANTICIPATION": 1.0, "LUNGE": STEP, "STEP_IMPULSE": LAND, "SLASH": 1.9, "IMPACT": HIT, "SPHERE": SPHERE, "OVERLOAD": LOAD, "COLLAPSE": COLLAPSE, "PEAK": PEAK, "BLAST": BLAST, "AFTERMATH": 6.5, "RECOVERY": 7.5}
PLANTED = {"L": ((0.0, 1.0), (1.2, 1.52), (1.8, 5.75), (6.25, 7.5), (8.0, 10.0)), "R": ((0.0, 1.05), (1.26, 1.5), (1.97, 3.5), (6.2, 7.2), (7.8, 10.0))}
# игровая версия 2.8 с: время игры -> время мастера. Фазы сжаты по-разному, у удара скорость почти настоящая
PLAY = 2.8
WARP = [(0, 0.55), (0.25, 1.06), (0.45, 1.50), (0.65, 1.90), (0.85, HIT), (1.20, 2.95), (1.85, COLLAPSE), (2.02, PEAK), (2.20, 6.40), (2.80, 8.20)]


def _slopes():
    x, y = zip(*WARP)
    h = [x[i + 1] - x[i] for i in range(len(x) - 1)]
    d = [(y[i + 1] - y[i]) / h[i] for i in range(len(h))]
    m = [d[0]]
    for i in range(1, len(d)):
        w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
        m.append((w1 + w2) / (w1 / d[i - 1] + w2 / d[i]))
    return m + [d[-1]]


SLOPES = _slopes()


def warp(t):  # монотонная гладкая кривая (Fritsch-Carlson): назад время не идёт, рывков скорости нет
    t = min(max(t, 0), PLAY)
    i = max(k for k in range(len(WARP) - 1) if WARP[k][0] <= t)
    (x0, y0), (x1, y1) = WARP[i], WARP[i + 1]
    h, u = x1 - x0, (t - x0) / (x1 - x0)
    return y0 * (1 + 2 * u) * (1 - u) ** 2 + h * SLOPES[i] * u * (1 - u) ** 2 + y1 * u * u * (3 - 2 * u) + h * SLOPES[i + 1] * u * u * (u - 1)


def smooth(a, c, x):
    k = min(max((x - a) / (c - a), 0), 1)
    return k * k * (3 - 2 * k)


def wind(t):  # ветер: назад (в лицо герою, +Y) и вбок
    g = 3 + 5 * smooth(0.3, 1.2, t) + 9 * smooth(HIT, HIT + 0.1, t) * (1 - smooth(5.0, 5.3, t))
    g += 26 * math.exp(-max(0, t - HIT) * 5) * (t >= HIT) + sum(12 * math.exp(-max(0, t - p) * 5) * (t >= p) for p in PULSES)
    g += 22 * (t >= COLLAPSE) * math.exp(-max(0, t - COLLAPSE) * 2) + 55 * (t >= PEAK) * math.exp(-max(0, t - PEAK) * 2.2)
    return g, 3 + 2 * smooth(7, 8, t)
