# ХОРЕОГРАФИЯ CELESTIAL ANNIHILATION. Читает azure/blender/hero.py (MOVES=эта папка). Числа (вперёд, вправо, вверх) в стадах, повороты в градусах: влево, вперёд, на левый бок.
# Сила идёт снизу вверх: стопа, таз, грудь, плечи, меч. Разворот вправо на 180 градусов, меч отстаёт; потом нога толкает, таз раскручивается первым, меч приходит последним.
DN = (0, 0, -1)
POSE = dict(pelvis=(0, .04, -.24, -10, 8, 1), chest=(-4, 12), head=(-3, 8), R=((.30, .38, -1.10), (.62, .62, -.34), DN), L=(.16, -.42, -1.18))
FEET = dict(L=(.55, -.52, 0, 12), R=(.05, .66, 0, -26))
AIR, CINE = CLIP == "Air", CLIP == "Cine"
duo, WORN = [], []
R = lambda t, at, aim, edge, kind="S", lift=0, fwd=0: hand("R", t, at, aim, edge, kind, lift, fwd)
L = lambda t, at, kind="S", lift=0: hand("L", t, at, None, None, kind, lift)


def swirl(yaw, f, r):  # точка (вперёд, вправо) в осях тела, повёрнутого на yaw
    a = rad(yaw)
    return f * math.cos(a) + r * math.sin(a), -f * math.sin(a) + r * math.cos(a)


def bump01(x, a, b):
    k = max(0, min(1, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


def knees2(t, yaw, f=0, r=0, wide=.9):  # колени смотрят туда же, куда таз
    for s, k in (("L", -1), ("R", 1)):
        a, b = swirl(yaw, 2.8, k * wide)
        knee(s, t, f + a, r + b)


def both(t, yaw, at, aim, edge, kind="S"):  # обе руки: at это середина рукояти от точки между плечами, в осях груди; yaw сколько она уже повёрнута
    duo.append((t, yaw, at, aim, edge, kind))


GAP, ARM_ = .36, 1.30  # полрасстояния между кистями, докуда достаёт рука


def shoulder(s, C, want):  # рука не достаёт: плечо подаётся за ней. Возвращает сдвиг плеча в осях груди и вектор руки в мире
    sh = rest["arm" + s] - MID
    v = C.inverted() @ want - sh
    push = v.normalized() * max(0, v.length - ARM_ * .97)
    if push.length > .6:
        WORN.append((round((S.frame_current - 1) / FPS, 2), s, round(push.length, 2)))
    return push, C @ (v - push)


MID = (rest["armL"] + rest["armR"]) / 2


def chest_at(t):
    f = T.warp(CLIP, t) * FPS + 1 if t is not None else None
    S.frame_set(int(f), subframe=f - int(f))
    return P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()


def arm_key(s, t, push, at, quat, kind):
    C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
    put("C_swing" + s, t, shift("C_swing" + s, push), local("C_swing" + s, Vector((0, 0, -1)).rotation_difference(C.inverted() @ at)), kind)
    put("C_reach" + s, t, shift("C_reach" + s, Vector((0, 0, -(at.length - 1.33)))), kind=kind)
    put("C_hand" + s, t, None, local("C_hand" + s, quat), kind)


def after_hands():
    """двуручный хват: правая ведёт меч, левая каждые 1/60 секунды стоит ровно на рукояти"""
    for t, yaw, at, aim, edge, kind in sorted(duo):
        C = chest_at(t)
        d = W(*aim).normalized()
        g = Matrix.Rotation(rad(yaw), 3, "Z") @ W(*at)
        if CLIP != "Air":  # клинок не уходит в землю
            base = C @ (MID - rest["torso"]) + P["C_chest"].matrix.translation + g
            a = list(aim)
            for _ in range(300):
                q = look(a, edge)
                if min((base + q @ (Vector(p) - rest["fistR"])).z for p in CUT) > .12:
                    break
                a[2] += .006
            d = W(*a).normalized()
            aim = a
        quat = look(aim, edge)
        push, v = shoulder("R", C, g + d * GAP)
        arm_key("R", t, push, v, quat, kind)
    t0, t1 = duo[0][0], duo[-1][0]
    n = round((T.warp(CLIP, t1) - T.warp(CLIP, t0)) * 60)
    a, rows = P["C_swingR"], []
    grip = rest["handR"] - rest["fistR"]
    for i in range(n + 1):
        x = T.warp(CLIP, t0) + (T.warp(CLIP, t1) - T.warp(CLIP, t0)) * i / n
        f = x * FPS + 1
        S.frame_set(int(f), subframe=f - int(f))
        C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
        q = P["K_handR"].matrix.to_3x3() @ REST["K_handR"].to_3x3().inverted()
        blade = (q @ Vector((0, -1, 0))).normalized()
        palm = P["K_handR"].matrix.translation - blade * (2 * GAP)
        mid = C @ (MID - rest["torso"]) + P["C_chest"].matrix.translation
        push, v = shoulder("L", C, palm - mid)
        rows.append((x, push, v, q.to_quaternion()))
    keep = T.warp
    T.warp = lambda name, t: t
    try:
        for i, (x, push, v, q) in enumerate(rows):
            f = x * FPS + 1
            S.frame_set(int(f), subframe=f - int(f))
            arm_key("L", x, push, v, q, "S")
    finally:
        T.warp = keep
    if WORN:
        print("   плечо сдвинуто больше 0.6:", CLIP, *[f"{s}{t}:{v}" for t, s, v in WORN[::max(1, len(WORN) // 14)]])


# СЦЕНА НА 10 СЕКУНД: до удара он дышит и дрожит от веса энергии, после смотрит на взрыв и медленно встаёт. Это добавка поверх ключей
def alive_(x):  # x: секунда сцены -> (вверх, грудь наклон, грудь поворот, голова)
    calm = bump01(x, .1, .4) * (1 - bump01(x, .7, 1.2))
    load = bump01(x, 1.5, 2.8) * (1 - bump01(x, 3.2, 3.4))
    after = bump01(x, 5.0, 5.6) * (1 - bump01(x, 9.2, 9.9))
    br = math.sin(x * math.tau / 1.5)
    tired = math.sin((x - 5) * math.tau / 1.25)
    shake = math.sin(x * 61) * .6 + math.sin(x * 97 + 1) * .4
    return .03 * br * calm + .012 * shake * load - .05 * load + .03 * tired * after, -1.6 * br * calm + .7 * shake * load - 2.2 * tired * after, .5 * shake * load, 1.2 * br * calm + 1.5 * tired * after


def unwarp(x):
    return float(np.interp(x, [b for _, b in T.LINE], [a for a, _ in T.LINE]))


if CINE:
    from scipy.interpolate import PchipInterpolator
    def dense(rows):  # тихие места получают свои ключи поверх плавной кривой
        xs = [T.warp("Cine", r_[0]) for r_ in rows]
        f = PchipInterpolator(xs, np.array([r_[1:] for r_ in rows]))
        quiet = [*np.arange(.3, 1.05, .12), *np.arange(1.95, 3.2, .03), *np.arange(5.0, 9.3, .12)]
        got = [r_ for r_ in rows if not any(abs(T.warp("Cine", r_[0]) - q) < .05 for q in quiet)]
        return sorted(got + [(unwarp(q), *map(float, f(q))) for q in quiet])


# ------------------------------------------------ таз: f r u поворот наклон крен. Один рисунок на все три записи, в воздухе ноги подобраны
LOW = 0 if AIR else 1
BODY_ = [  # t, f, r, u, yaw, lean, roll
    (.10, -.04, .08, -.34, -16, 9, 1), (.24, .02, .02, -.32, -8, 8, 0), (.34, .02, 0, -.24, 0, 2, 0), (.45, -.02, 0, -.20, 2, -5, 0), (.60, -.04, 0, -.30, 2, -6, 0), (.72, -.05, .02, -.42, 0, -5, 0),
    (.78, -.05, .03, -.60, -12, 3, -2), (.83, -.04, .02, -.66, -34, 8, -4), (.885, -.06, -.06, -.56, -76, 9, -5), (.94, -.12, -.20, -.52, -118, 8, -4), (.99, -.20, -.32, -.60, -144, 9, -3), (1.03, -.26, -.38, -.68, -156, 12, -2),
    (1.065, -.24, -.38, -.72, -150, 13, -1), (1.10, -.08, -.32, -.68, -126, 13, 2), (1.14, .22, -.22, -.58, -84, 11, 5), (1.175, .52, -.14, -.58, -40, 12, 6), (1.21, .78, -.10, -.66, -4, 15, 5), (1.25, .96, -.08, -.76, 18, 20, 4),
    (1.30, 1.06, -.08, -.86, 30, 25, 3), (1.38, 1.05, -.08, -.90, 34, 26, 3), (1.50, .98, -.07, -.84, 30, 23, 2), (1.62, .76, -.04, -.66, 18, 17, 2), (1.80, .34, .02, -.40, 0, 11, 1)]
CHEST_ = [  # t, yaw, lean, roll: от таза
    (.10, -8, 10, 0), (.24, 2, 8, 0), (.34, 0, -2, 0), (.45, 0, -11, 0), (.60, 0, -13, 0), (.72, 0, -12, 0), (.79, 5, -4, 2), (.85, 12, 0, 3), (.91, 7, 3, 2), (.97, -10, 5, 0), (1.03, -25, 8, -2),
    (1.07, -33, 9, -2), (1.11, -40, 8, 0), (1.15, -40, 4, 3), (1.185, -26, 4, 4), (1.22, -4, 11, 3), (1.25, 10, 18, 2), (1.30, 26, 27, 1), (1.38, 32, 30, 0), (1.50, 27, 27, 0), (1.62, 15, 19, 0), (1.80, 2, 12, 0)]
# тяжелее: скручивается ниже и туже, бьёт глубже
def deep_(t):
    return (.2 if AIR else 1) * bump01(t, .78, .99) * (1 - bump01(t, 1.08, 1.15))


def land_(t):
    return bump01(t, 1.18, 1.28) * (1 - bump01(t, 1.5, 1.75))


BODY_ = [(t, f + (0 if AIR else .22 * land_(t)), r, u - (0 if AIR else .36 * deep_(t) + .26 * land_(t)), yaw, lean + 7 * deep_(t) + 6 * land_(t), roll) for t, f, r, u, yaw, lean, roll in BODY_]
CHEST_ = [(t, yaw - 15 * deep_(t) + 11 * land_(t), lean + 6 * deep_(t) + 7 * land_(t), roll) for t, yaw, lean, roll in CHEST_]
if CINE:
    b0, c0 = POSE["pelvis"], POSE["chest"]
    BODY_ = [(t, f, r, u + alive_(T.warp("Cine", t))[0], yaw, lean, roll) for t, f, r, u, yaw, lean, roll in dense([(0, *b0)] + BODY_ + [(2.1, *b0)])[1:-1]]
    CHEST_ = [(t, yaw + alive_(T.warp("Cine", t))[2], lean + alive_(T.warp("Cine", t))[1], roll) for t, yaw, lean, roll in dense([(0, *c0, 0)] + CHEST_ + [(2.1, *c0, 0)])[1:-1]]
root(0, 0)
base = (0, 0, 0, -12, 12, 2) if AIR else POSE["pelvis"]
pelvis(0, *base, "H"); chest(0, *POSE["chest"], kind="H")
for t, f, r, u, yaw, lean, roll in BODY_:
    if AIR:
        k = bump_(t, .2, .5, 1.0, 1.2) if "bump_" in globals() else 0
        f, r, u = f * .18, r * .3, -.02 + .10 * math.sin(min(1, t / 1.25) * math.pi)
        lean = lean * .8 + (8 if t > 1.2 else 0)
    pelvis(t, f, r, u, yaw, lean, roll)
for t, yaw, lean, roll in CHEST_:
    chest(t, yaw, lean + (4 if AIR and t > 1.2 else 0), roll)
pelvis(2.1, *base, "H"); chest(2.1, *POSE["chest"], kind="H")
# голова: держит цель глазами, сколько может, и первой к ней возвращается
for t, yaw, lean in ((0, -3, 8), (.12, -10, 14), (.24, -4, 12), (.36, 0, 2), (.5, 0, -10), (.72, 0, -8), (.80, -4, 4), (.86, -28, 6), (.92, -72, 6), (.98, -106, 6), (1.03, -118, 6), (1.07, -104, 7), (1.11, -66, 8), (1.15, -26, 9), (1.19, -4, 11), (1.25, 2, 13), (1.33, 5, 17), (1.5, 4, 12), (1.7, 0, 9), (2.1, -3, 8)):
    head(t, yaw, lean)
# ------------------------------------------------ ступни
if AIR:
    LEGS = [(0, -12, (.85, -.52, .50, 14), (-.55, .58, .34, 48)), (.16, -12, (.80, -.50, .74, 20), (-.50, .58, .62, 56)), (.45, 0, (.62, -.50, .92, 30), (-.62, .56, .80, 74)), (.74, 0, (.60, -.48, .96, 32), (-.70, .54, .88, 80))]
    for t in (.83, .885, .94, .99, 1.03, 1.065, 1.10, 1.14, 1.175, 1.21):
        yaw = next(b[4] for b in BODY_ if b[0] == t)
        k = (t - .83) / .38
        LEGS.append((t, yaw * .9, (.66, -.48, 1.02 - .1 * k, 34), (-.62, .5, 1.0 - .2 * k, 84)))
    LEGS += [(1.25, 6, (1.0, -.5, .50, 4), (-.70, .56, .52, 60)), (1.34, 12, (1.08, -.5, .42, 0), (-.86, .56, .48, 62)), (1.55, 8, (1.0, -.5, .50, 6), (-.72, .58, .42, 54)), (2.1, -12, (.85, -.52, .50, 14), (-.55, .58, .34, 48))]
    for t, yaw, l, r in LEGS:
        knees2(t, yaw, 0, 0, 1.0)
        for s, e in (("L", l), ("R", r)):
            a, b = swirl(yaw, e[0], e[1])
            foot(s, t, a, b, e[2], yaw + (4 if s == "L" else -14), e[3])
else:
    for t, f, r, u, yaw, lean, roll in [(0, 0, 0, 0, -6, 0, 0)] + BODY_ + [(2.1, 0, 0, 0, -6, 0, 0)]:
        knees2(t, yaw * (1 if t < 1.07 or t > 1.2 else .9), f * .5, r * .5)
    # левая: сначала стоит, в развороте крутится на подушечке, потом длинный шаг в удар
    foot("L", 0, *FEET["L"], 0, "H"); foot("L", .25, *FEET["L"], 0, "H"); foot("L", .31, .66, -.62, .12, 10, 8); foot("L", .37, .74, -.66, 0, 10, 0, "H")
    foot("L", .78, .74, -.66, 0, 8, 2); foot("L", .84, .73, -.60, 0, -20, 16); foot("L", .90, .70, -.50, 0, -66, 24); foot("L", .96, .66, -.40, 0, -104, 24); foot("L", 1.03, .62, -.34, 0, -126, 18, "H")
    foot("L", 1.07, .64, -.34, .01, -118, 26); foot("L", 1.115, 1.05, -.44, .34, -66, 16); foot("L", 1.155, 1.58, -.52, .26, -22, -8); foot("L", 1.185, 2.08, -.56, 0, -2, -10, "V"); foot("L", 1.205, 2.08, -.56, 0, 2, 0, "H")
    foot("L", 1.62, 2.08, -.56, 0, 2, 0, "H"); foot("L", 1.74, 1.2, -.56, .2, 8, 8); foot("L", 1.86, *FEET["L"], 0, "H")
    # правая: отшаг под заряд, в развороте проносится за спиной по дуге, ставится сзади, толкает и волочится носком
    foot("R", 0, *FEET["R"], 0, "H"); foot("R", .32, *FEET["R"], 0, "H"); foot("R", .385, -.18, .74, .14, -28, 12); foot("R", .45, -.42, .80, 0, -30, 0, "H")
    foot("R", .80, -.42, .80, 0, -36, 10, "H"); foot("R", .85, -.68, .74, .16, -62, 26); foot("R", .90, -1.04, .36, .26, -96, 20); foot("R", .95, -1.16, -.18, .18, -130, 8); foot("R", .99, -1.06, -.58, 0, -152, 0, "V"); foot("R", 1.01, -1.06, -.58, 0, -156, 0, "H")
    foot("R", 1.065, -1.06, -.58, 0, -150, 10); foot("R", 1.11, -1.02, -.54, 0, -112, 34); foot("R", 1.155, -.86, -.30, 0, -64, 46); foot("R", 1.20, -.62, .10, 0, -32, 50); foot("R", 1.25, -.44, .36, 0, -18, 52); foot("R", 1.33, -.34, .46, 0, -14, 52, "H")
    foot("R", 1.60, -.34, .46, 0, -14, 46, "H"); foot("R", 1.72, -.18, .56, .10, -20, 20); foot("R", 1.84, *FEET["R"], 0, "H")
# ------------------------------------------------ меч. Кромка смотрит туда, куда пойдёт последний взмах, поэтому кисть не выворачивается
if AIR:
    R(0, (-.10, .98, -.40), (-.10, .86, .40), (.6, 0, -1), "H"); L(0, (.34, -1.06, .02), "H"); L(.12, (.62, -.66, -.70)); L(.20, (.78, .10, -.78))
else:
    R(0, *POSE["R"], "H"); L(0, POSE["L"], "H"); L(.10, (.50, -.28, -1.12)); L(.19, (.78, .30, -.95))
R(.10, (.34, .46, -1.04), (.46, .80, -.36), (.2, 0, -1))
yaw_of = lambda t: np.interp(t, [b[0] for b in BODY_], [b[4] for b in BODY_]) + np.interp(t, [b[0] for b in CHEST_], [b[1] for b in CHEST_])
two = lambda t, at, aim, edge, kind="S": both(t, yaw_of(t), at, aim, edge, kind)
two(.27, (.80, .08, -.58), (.84, .44, .28), (.2, -.1, -1)); two(.33, (.86, .05, -.14), (.58, .26, .80), (.8, 0, -.6)); two(.42, (.72, .02, .58), (-.06, .10, 1), (1, 0, 0))
two(.48, (.62, .02, .76), (-.16, .05, 1), (1, 0, 0)); two(.60, (.62, 0, .80), (-.14, .04, 1), (1, 0, 0)); two(.73, (.74, .06, .74), (-.02, .06, 1), (1, 0, 0))
two(.79, (.82, .12, .70), (.06, .08, 1), (1, .1, 0)); two(.85, (.90, .18, .56), (.04, .36, .94), (1, .1, .1)); two(.90, (.94, .20, .34), (-.06, .74, .66), (1, .2, 0)); two(.945, (1.02, .22, .14), (-.18, .90, .40), (.9, .5, 0))
two(.99, (1.06, .22, .04), (-.24, .88, .28), (.8, .6, 0)); two(1.035, (1.08, .22, -.06), (-.34, .88, .22), (.6, .8, -.1)); two(1.07, (1.08, .22, -.10), (-.38, .86, .20), (.5, .85, -.15))
two(1.11, (1.04, .22, -.10), (-.40, .86, .18), (.6, .75, -.2)); two(1.145, (.84, .18, -.10), (-.52, .84, .17), (.85, .5, -.2)); two(1.175, (.88, .24, -.10), (-.14, 1, .08), (1, .1, -.25)); two(1.205, (1.0, .18, -.10), (.50, .86, .03), (.85, -.5, -.25))
two(1.23, (1.0, .08, -.10), (.86, .50, .03), (.5, -.85, -.25)); two(1.25, (1.02, .0, -.12), (1, .06, .04), (.05, -1, -.25)); two(1.275, (.98, -.10, -.20), (.86, -.52, -.05), (-.5, -.85, -.25)); two(1.31, (.90, -.20, -.36), (.34, -.95, -.14), (-.95, -.35, -.2))
two(1.37, (.82, -.24, -.50), (-.12, -1, -.20), (-1, .1, -.2)); two(1.48, (.80, -.24, -.56), (-.16, -1, -.24), (-1, .1, -.25)); two(1.58, (.80, -.18, -.62), (.06, -1, -.26), (-.9, 0, -.5))
if AIR:
    R(1.70, (.60, -.20, -.95), (.50, -.60, -.35), (-.5, -.2, -1)); R(1.84, (.40, .40, -.95), (.40, .50, -.20), (.1, 0, -1)); R(2.1, (-.10, .98, -.40), (-.10, .86, .40), (.6, 0, -1), "H"); L(1.72, (.45, -.55, -.95)); L(1.88, (.35, -1.0, -.45)); L(2.1, (.34, -1.06, .02), "H")
else:
    R(1.69, (.66, -.36, -.90), (.50, -.80, -.30), (-.5, -.2, -1)); R(1.80, (.58, -.02, -1.02), (.80, -.18, -.29), (0, -.1, -1)); R(1.93, (.48, .22, -1.06), (.80, .32, -.30), DN); R(2.1, *POSE["R"], "H"); L(1.70, (.62, -.30, -1.02)); L(1.86, (.34, -.48, -1.14)); L(2.1, POSE["L"], "H")
