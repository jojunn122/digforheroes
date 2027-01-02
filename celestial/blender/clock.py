"""ВРЕМЯ. CELESTIAL ANNIHILATION, 4-й скилл Tolm. Имя -> (секунд, повторяется ли, стоят ли ступни на земле).
Ground и Air это удар в игре, выпуск на 1.25 с. Cine: полная сцена, 2400 кадров, выпуск на кадре 1051."""
FPS, HEAVY = 240, False
NAME, BLEND = "Celestial", "Celestial_Hero.blend"
RELEASE = 1.25
CLIPS = {"Ground": (2.1, False, True), "Air": (2.1, False, False), "Cine": (10.0, False, True)}
MARKS = {"GRIP": .2, "CHARGE": .45, "ROTATION_180": .75, "POWER_SWING": 1.05, "PROJECTILE_RELEASE": 1.25, "RECOVERY": 1.65}
CINE_MARKS = {"STORM_AWAKENING": 0, "TWO_HANDED_GRIP": .8, "THUNDER": 1.5, "ORB": 2.5, "ROTATION_180": 3.3, "POWER_SWING": 3.9, "PROJECTILE_RELEASE": 4.375, "EXPLOSION": 5.5, "AFTERMATH": 7, "RECOVERY": 8}
# лезвие Tolm в покое: вдоль -Y от кисти (-1.36, 0, 1.87)
CUT = [(-1.36, -y, z) for y, z in ((1.0, 1.50), (2.0, 1.45), (3.0, 1.45), (4.0, 1.50), (4.9, 1.70))]
SPINE = [(-1.36, -y, 1.9) for y in (1.0, 4.9)]
SOFT = {"tie": (60, 6, 60), "tie2": (48, 5, 50), "tie3": (40, 5, 50)}
# секунда удара -> секунда сцены
LINE = [(0, .15), (.12, .80), (.24, 1.125), (.33, 1.33), (.42, 1.52), (.50, 1.9), (.62, 2.6), (.72, 3.22), (.75, 3.30), (.83, 3.45), (.93, 3.62), (1.05, 3.90), (1.11, 4.06), (1.15, 4.16), (1.18, 4.235), (1.215, 4.305), (1.25, 4.375), (1.285, 4.43), (1.34, 4.55), (1.45, 4.95), (1.60, 7.6), (1.80, 8.5), (2.1, 9.5)]


def release(name):
    return 4.375 if name == "Cine" else RELEASE


def wind(name, t):
    r = release(name)
    return 4 + (30 * 2.718 ** (-(t - r) * 6) if t > r else 0), 3


def warp(name, t):
    if name != "Cine" or t < 0:
        return t
    for (a, x), (b, y) in zip(LINE, LINE[1:]):
        if t <= b + 1e-9:
            return x + (y - x) * (t - a) / (b - a)
    return 9.5 + (t - 2.1)
