"""ВРЕМЯ. Анимации удара Azure Slash: имя -> (секунд, повторяется ли, стоят ли ступни на земле). Выпуск разреза на кадре 133 из 264."""
FPS = 240
RELEASE = 132 / FPS  # 0.55
CLIPS = {"Ground": (1.1, False, True), "Air": (1.1, False, False), "Idle": (2.4, True, True), "Run": (0.44, True, True), "Fall": (0.9, True, False)}
MARKS = {"ANTICIPATION": 0, "ACCELERATION": 48 / FPS, "POWER_SLASH": 96 / FPS, "PROJECTILE_RELEASE": RELEASE, "FOLLOW_THROUGH": 133 / FPS, "RECOVERY": 192 / FPS}


def wind(name, t):  # ветер назад и вбок: ткань, хвост, борода
    return {"Run": 11, "Fall": 5, "Idle": 2.5}.get(name, 4) + (26 * 2.718 ** (-(t - RELEASE) * 7) if name in ("Ground", "Air") and t > RELEASE else 0), 2.5
