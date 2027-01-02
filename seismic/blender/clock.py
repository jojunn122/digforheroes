"""ВРЕМЯ. SEISMIC DEVASTATION, 1-й скилл Hodrek. Имя -> (секунд, повторяется ли, стоят ли ступни на земле).
Ground и Air это удар в игре: кулак встал на 0.60, шар ушёл на 0.68. Cine: полная сцена, 2400 кадров, 240 в секунду."""
FPS, HEAVY = 240, False
NAME, BLEND = "Seismic", "Seismic_Hero.blend"
HIT, RELEASE = .60, .68
CLIPS = {"Ground": (1.45, False, True), "Air": (1.45, False, False), "Cine": (10.0, False, True)}
MARKS = {"SPHERE": .05, "COCK": .20, "PUNCH": .45, "SPACE_FRACTURE": .60, "PROJECTILE_RELEASE": .68, "FREE": 1.05}
CINE_MARKS = {"QUAKE_ENERGY": 0, "QUAKE_BUBBLE": .75, "STRAIGHT_PUNCH": 2.2, "SPACE_FRACTURE": 2.55, "PROJECTILE_RELEASE": 3.46, "EXPLOSION": 5.70, "PULSE_1": 7.40, "PULSE_2": 8.35, "PULSE_3": 9.20}
ARM, BALL = 2.142, (0, -.45, -.5)  # рука Hodrek от плеча до кулака; подушечка стопы от лодыжки
SPINE = [(-1.37, 0, 1.86)]
CUT = [(-1.37, -.1, 1.86), (-1.37, -.2, 1.86)]
SOFT = {"coatS": (55, 6, 30), "coatL": (48, 5, 34), "coatR": (48, 5, 34)}
# секунда удара -> секунда сцены
LINE = [(0, 0), (.06, .55), (.12, 1.05), (.20, 1.62), (.30, 2.02), (.38, 2.22), (.45, 2.36), (.52, 2.47), (.60, 2.55), (.62, 2.72), (.655, 3.22), (.68, 3.46), (.72, 3.53), (.80, 3.72), (.92, 4.2), (1.05, 4.9), (1.25, 6.0), (1.45, 7.0)]


def release(name):
    return 3.46 if name == "Cine" else RELEASE


def hit(name):
    return 2.55 if name == "Cine" else HIT


def wind(name, t):
    r, h = release(name), hit(name)
    return 3 + (26 * 2.718 ** (-(t - h) * 7) if t > h else 0) + (20 * 2.718 ** (-(t - r) * 5) if t > r else 0), 3


def warp(name, t):
    if name != "Cine":
        return t
    for (a, x), (b, y) in zip(LINE, LINE[1:]):
        if t <= b + 1e-9:
            return x + (y - x) * (t - a) / (b - a)
    return 7.0 + (t - 1.45)
