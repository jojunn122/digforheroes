"""ВРЕМЯ. WORLD SPLITTER, 2-й скилл Hodrek. Имя -> (секунд, повторяется ли, стоят ли ступни на земле).
Ground и Air это удар в игре: лезвие встало в землю на 1.0. Cine: полная сцена, 2400 кадров, 240 в секунду, контакт на кадре 981."""
FPS, HEAVY = 240, False
NAME, BLEND = "Splitter", "Splitter_Hero.blend"
HIT = RELEASE = 1.0
CLIPS = {"Ground": (2.1, False, True), "Air": (2.1, False, False), "Cine": (10.0, False, True)}
MARKS = {"TWO_HANDED_GRIP": .25, "QUAKE_INFUSION": .30, "WINDUP": .55, "PEAK": .82, "GROUND_STRIKE": 1.0, "FREE": 1.65}
CINE_MARKS = {"STANCE": 0, "TWO_HANDED_GRIP": 1.5, "WINDUP": 3.0, "STRIKE": 3.75, "IMPACT": 4.083, "RUNNING_FRACTURE": 4.167, "SECONDARY": 5.0, "TECTONIC": 6.0, "CANYON": 7.0, "AFTERMATH": 8.5}
ARM, BALL = 2.142, (0, -.45, -.5)  # рука Hodrek от плеча до кулака; подушечка стопы от лодыжки
SPINE = [(-1.37, 0, 1.86)]
CUT = [(-1.37, -.1, 1.86), (-1.37, -.2, 1.86)]
SOFT = {"coatS": (55, 6, 30), "coatL": (48, 5, 34), "coatR": (48, 5, 34)}
APART = 1.35  # между кулаками на древке
# секунда ключа -> секунда сцены
LINE = [(0, 0), (.05, 1.42), (.25, 2.25), (.40, 2.75), (.55, 3.05), (.72, 3.50), (.80, 3.72), (.86, 3.86), (.925, 3.97), (.965, 4.03), (1.0, 4.083), (1.045, 4.14), (1.09, 4.24), (1.20, 4.75), (1.35, 6.5), (1.55, 7.5), (1.75, 8.6), (2.1, 9.8)]


def release(name):
    return 4.083 if name == "Cine" else 1.0


hit = release


def wind(name, t):
    h = hit(name)
    return 4 + (34 * 2.718 ** (-(t - h) * 5) if t > h else 0), 3


def warp(name, t):
    if name != "Cine":
        return t
    for (a, x), (b, y) in zip(LINE, LINE[1:]):
        if t <= b + 1e-9:
            return x + (y - x) * (t - a) / (b - a)
    return LINE[-1][1] + (t - 2.1)
