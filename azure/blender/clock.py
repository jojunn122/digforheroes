"""ВРЕМЯ. Анимации удара Azure Slash: имя -> (секунд, повторяется ли, стоят ли ступни на земле). Выпуск разреза на кадре 133 из 264."""
import os
FPS = 240
HEAVY = bool(os.environ.get("HEAVY"))  # тяжёлые удары для игры (Tolm): замах дольше, меч вязнет наверху, потом долгая отдача
RELEASE = 132 / FPS  # 0.55
CLIPS = {"Ground": (1.1, False, True), "Air": (1.1, False, False), "Idle": (2.4, True, True), "Run": (0.44, True, True), "Fall": (0.9, True, False)}
MARKS = {"ANTICIPATION": 0, "ACCELERATION": 48 / FPS, "POWER_SLASH": 96 / FPS, "PROJECTILE_RELEASE": RELEASE, "FOLLOW_THROUGH": 133 / FPS, "RECOVERY": 192 / FPS}


def wind(name, t):  # ветер назад и вбок: ткань, хвост, борода
    return {"Run": 11, "Fall": 5, "Idle": 2.5}.get(name, 4) + (26 * 2.718 ** (-(t - RELEASE) * 7) if name in ("Ground", "Air") and t > RELEASE else 0), 2.5

WARP = [(0, 0), (.10, .20), (.22, .41), (.30, .55), (.40, .675), (.455, .724), (.55, .80), (.585, .838), (.64, .90), (.72, 1.04), (.84, 1.28), (.96, 1.50), (1.1, 1.72)]
if HEAVY:
    RELEASE = .80
    CLIPS = {"Ground": (1.72, False, True), "Air": (1.72, False, False)}
    MARKS = {"ANTICIPATION": 0, "ACCELERATION": .41, "POWER_SLASH": .675, "PROJECTILE_RELEASE": RELEASE, "FOLLOW_THROUGH": .805, "RECOVERY": 1.28}


def warp(name, t):  # время ключа из moves.py -> время в записи
    if not HEAVY:
        return t
    for (a, x), (b, y) in zip(WARP, WARP[1:]):
        if t <= b + 1e-9:
            return x + (y - x) * (t - a) / (b - a)
    return t


def bump(t, a, b, c, d):  # 0 до a, 1 от b до c, 0 после d
    k = lambda x, lo, hi: (lambda u: u * u * (3 - 2 * u))(max(0, min(1, (x - lo) / (hi - lo))))
    return k(t, a, b) * (1 - k(t, c, d))
