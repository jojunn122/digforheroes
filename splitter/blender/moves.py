# ХОРЕОГРАФИЯ WORLD SPLITTER. Читает azure/blender/hero.py (MOVES=эта папка). Числа (вперёд, вправо, вверх) в стадах, повороты в градусах: влево, вперёд, на левый бок.
# Один удар сверху вниз. Древко ведёт кривая: где правый кулак, куда смотрит клинок (up: 0 вперёд, 90 вверх, 180 назад), g: за какое место древка держит правая рука.
# Левая стоит на том же древке ниже на APART, её каждый кадр ставит after_hands, поэтому руки не скользят.
from scipy.interpolate import PchipInterpolator
AIR, CINE = CLIP == "Air", CLIP == "Cine"
WARP = T.warp
X = lambda t: WARP(CLIP, t)
END = 2.1

# таз: t, вперёд, вправо, вверх, поворот, наклон, крен
BODY_ = [(0, 0, .02, -.05, -8, 3, 0), (.12, .02, .06, -.12, -10, 6, 0), (.25, .04, .06, -.20, -6, 7, 0), (.40, -.04, .10, -.34, -12, 5, 1), (.55, -.20, .16, -.50, -22, 2, 2), (.66, -.34, .18, -.44, -28, -5, 2),
         (.78, -.40, .16, -.24, -27, -12, 2), (.84, -.34, .14, -.20, -24, -13, 1), (.89, -.02, .08, -.24, -13, -7, 0), (.93, .44, .02, -.32, 0, 0, 0), (.965, .88, -.02, -.50, 8, 11, 0), (1.0, 1.22, -.04, -.70, 13, 20, 0),
         (1.045, 1.30, -.04, -.84, 14, 22, 0), (1.09, 1.30, -.04, -.88, 14, 22, 0), (1.20, 1.26, -.04, -.80, 13, 20, 0), (1.35, 1.18, -.03, -.72, 11, 18, 0), (1.55, .70, 0, -.40, 3, 12, 0), (1.75, .22, .02, -.14, -5, 4, 0), (2.1, 0, .02, -.05, -8, 3, 0)]
# грудь от таза: t, поворот, наклон, крен
CHEST_ = [(0, -2, 4, 0), (.12, -4, 8, 0), (.25, 2, 8, 0), (.40, -4, 8, 1), (.55, -12, 4, 2), (.66, -16, -6, 2), (.78, -14, -15, 1), (.84, -13, -17, 1), (.89, -10, -13, 0), (.93, -3, -4, 0), (.965, 4, 9, 0), (1.0, 9, 21, 0),
          (1.045, 10, 25, 0), (1.09, 10, 25, 0), (1.20, 9, 22, 0), (1.35, 8, 19, 0), (1.55, 2, 12, 0), (1.75, -2, 4, 0), (2.1, -2, 4, 0)]
HEAD_ = [(0, 0, 4), (.14, 3, 10), (.25, 2, 8), (.40, 0, 2), (.55, -2, 8), (.78, 2, 10), (.89, 2, 14), (1.0, 2, 10), (1.09, 2, 6), (1.25, 0, -2), (1.45, 0, -2), (1.75, 0, 1), (2.1, 0, 4)]
# древко: t, правый кулак (вперёд, вправо, вверх от точки между ступнями), up, увод клинка вправо, крен лезвия, g
POLE = [(0, .72, 1.72, 2.28, 88, 0, 0, 0), (.10, .92, 1.58, 2.62, 86, 3, 0, .22), (.18, 1.22, 1.16, 2.94, 82, 6, 0, .55), (.25, 1.56, .44, 3.10, 74, 4, 0, .80), (.40, 1.50, .46, 3.16, 78, 6, 0, .9),
        (.55, 1.06, .56, 3.52, 90, 7, 0, .9), (.66, .42, .70, 4.82, 112, 10, 0, .9), (.75, -.10, .36, 5.46, 142, 7, 0, .9), (.82, -.34, .16, 5.62, 164, 5, 0, .9), (.86, -.30, .12, 5.66, 168, 4, 0, .9),
        (.90, .42, .10, 5.80, 146, 3, 0, .9), (.935, 1.86, .06, 5.46, 104, 2, 0, .9), (.965, 2.98, .06, 4.36, 56, 1, 0, .9), (.985, 3.36, .12, 3.10, 15, 0, 0, .9), (1.0, 3.38, .16, 1.98, -17.5, 0, 0, .9),
        (1.045, 3.40, .16, 1.90, -18.5, 0, 0, .9), (1.085, 3.36, .16, 2.10, -14, 0, 0, .9), (1.14, 3.38, .16, 1.93, -17.5, 0, 0, .9), (1.25, 3.36, .16, 1.94, -17.5, 0, 0, .9), (1.36, 3.24, .20, 2.06, -14, 0, 0, .9),
        (1.50, 2.70, .52, 2.62, 18, 4, 0, .8), (1.62, 1.90, 1.06, 2.80, 54, 6, 0, .5), (1.76, 1.12, 1.52, 2.50, 80, 3, 0, .15), (1.90, .78, 1.70, 2.30, 88, 0, 0, 0), (2.1, .72, 1.72, 2.28, 88, 0, 0, 0)]
LEFT0 = [(0, .34, -1.72, 2.20), (.10, .74, -1.40, 2.30), (.18, 1.10, -.50, 2.30), (1.55, 1.9, -.9, 2.3), (1.70, 1.10, -1.5, 2.25), (1.90, .44, -1.72, 2.20), (2.1, .34, -1.72, 2.20)]
HOLD_ = ((.13, .29), (1.46, 1.60))  # когда левая легла на древко и когда отпустила


def curve(rows):
    return PchipInterpolator([X(r_[0]) for r_ in rows], np.array([r_[1:] for r_ in rows], float))


pole_, left_ = curve(POLE), curve(LEFT0)
HX = X(T.HIT)
X1 = X(END)


def bump01(x, a, b):
    k = max(0, min(1, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


def alive(x):
    """дышит, дрожит от силы на замахе, после удара его качает земля -> вверх, грудь наклон, грудь поворот, голова"""
    load = bump01(x, X(.28), X(.60)) * (1 - bump01(x, X(.85), X(.90)))
    sh = math.sin(x * 61) * .6 + math.sin(x * 97 + 1) * .4
    if not CINE:
        k = load + 1.6 * bump01(x, HX, HX + .01) * (1 - bump01(x, HX + .04, HX + .30))
        return .010 * sh * k, .6 * sh * k, .5 * math.sin(x * 83) * k, .5 * sh * k
    br = math.sin(x * math.tau / 2.3)
    calm = 1 - bump01(x, 2.4, 3.0) + bump01(x, 5.0, 6.0)
    u, lean_, yaw_ = .035 * br * calm + .012 * sh * load, -1.9 * br * calm + .8 * sh * load, 1.1 * math.sin(x * math.tau / 3.7) * calm + .6 * math.sin(x * 73) * load
    for p, k in ((HX, .8), (5.35, .45), (6.1, .8), (6.75, .6), (7.35, 1.1), (8.1, .7), (8.9, .35)):  # падают большие плиты: его встряхивает
        d = x - p
        if d > 0:
            e = math.exp(-d * 4.5) * min(1, d * 14)
            u -= .11 * k * e * math.cos(d * 13); lean_ += 4 * k * e * math.cos(d * 9); yaw_ += 2.4 * k * e * math.sin(d * 11)
    return u, lean_, yaw_, .6 * sh * load + 1.6 * br * calm


def dense(rows, step):
    f, n = curve(rows), round(T.CLIPS[CLIP][0] / step)
    return [(i * step, f(min(i * step, X1))) for i in range(n + 1)]


def grounded(v):  # в прыжке таз не ездит, тело складывается за клинком
    f, r, u, yaw, lean, roll = v
    return (f * .45, r * .5, .05 + .25 * u, yaw, lean * 1.1 + 2, roll) if AIR else (f, r, u, yaw, lean, roll)


keep_warp, T.warp = T.warp, lambda name, t: t  # дальше времена уже в секундах записи
STEP = 1 / 30 if CINE else 1 / 80
for i in range(41 if CINE else 1):
    root(i * .25, 0)
for x, v in dense(BODY_, STEP):
    a = alive(x)
    f, r, u, yaw, lean, roll = grounded(v)
    pelvis(x, f, r, u + a[0], yaw, lean, roll)
for x, v in dense(CHEST_, STEP):
    a = alive(x)
    chest(x, v[0] + a[2], v[1] + a[1], v[2])
for x, v in dense(HEAD_, STEP):
    head(x, v[0], v[1] + alive(x)[3])
# ------------------------------------------------ ступни
W_ = lambda t: keep_warp(CLIP, t)
LAST = T.CLIPS[CLIP][0]
if AIR:
    for t, l, r in ((0, (.45, -.62, .55, 10), (-.25, .66, .40, 40)), (.30, (.60, -.62, .80, 18), (-.35, .66, .62, 54)), (.62, (.55, -.60, .95, 26), (-.55, .66, .82, 70)), (.84, (.40, -.60, .90, 26), (-.80, .64, .90, 78)),
                    (.96, (.95, -.62, .55, 4), (-.75, .62, .55, 60)), (1.04, (1.05, -.62, .42, 0), (-.80, .62, .44, 56)), (1.40, (.80, -.62, .44, 6), (-.5, .64, .42, 48)), (2.1, (.45, -.62, .55, 10), (-.25, .66, .40, 40))):
        t = W_(t)
        foot("L", t, l[0], l[1], l[2], 4, l[3]); foot("R", t, r[0], r[1], r[2], -12, r[3])
        knee("L", t, 2.6, -.9); knee("R", t, 2.4, 1.1)
else:
    L0, R0, L1, R1 = (.50, -.66), (.28, .74), (2.02, -.66), (-.44, .88)
    foot("L", W_(0), *L0, 0, 10, 0, "H"); foot("L", W_(.79), *L0, 0, 8, 0, "H"); foot("L", W_(.85), .66, -.66, .26, 8, 12); foot("L", W_(.90), 1.26, -.66, .42, 6, -4); foot("L", W_(.942), *L1, .03, 4, -8, "V"); foot("L", W_(.955), *L1, 0, 4, 0, "H")
    foot("L", W_(1.46), *L1, 0, 4, 0, "H"); foot("L", W_(1.58), 1.2, -.68, .16, 6, 8); foot("L", W_(1.70), *L0, 0, 10, 0, "H"); foot("L", LAST, *L0, 0, 10, 0, "H")
    foot("R", W_(0), *R0, 0, -26, 0, "H"); foot("R", W_(.36), *R0, 0, -26, 0, "H"); foot("R", W_(.44), -.08, .82, .12, -32, 10); foot("R", W_(.52), *R1, 0, -40, 0, "H")
    foot("R", W_(.84), *R1, 0, -40, 2); foot("R", W_(.89), *R1, 0, -32, 24); foot("R", W_(.95), -.36, .86, 0, -18, 46); foot("R", W_(1.0), -.28, .84, 0, -12, 54); foot("R", W_(1.1), -.24, .84, 0, -12, 56, "H")
    foot("R", W_(1.40), -.24, .84, 0, -12, 52, "H"); foot("R", W_(1.54), 0, .82, .08, -18, 26); foot("R", W_(1.68), *R0, 0, -26, 0, "H"); foot("R", LAST, *R0, 0, -26, 0, "H")
    for x, v in dense(BODY_, .05):
        for s, k in (("L", -1), ("R", 1)):
            a = rad(v[3]) * (.35 if s == "L" else .8)
            knee(s, x, v[0] * .5 + 2.8 * math.cos(a) - k * .95 * math.sin(a) * .5, 2.8 * -math.sin(a) + k * .95)


def shaft(x):  # где правый кулак, куда смотрит клинок и лезвие, место хвата
    f, r, u, p, yaw, roll, g = pole_(min(x, X1))
    p, yaw = rad(p), rad(yaw)
    d = np.array((math.cos(p), 0, math.sin(p))); e = np.array((math.sin(p), 0, -math.cos(p)))
    c, s = math.cos(yaw), math.sin(yaw)
    turn_ = lambda v: np.array((v[0] * c - v[1] * s, v[0] * s + v[1] * c, v[2]))
    return np.array((f, r, u)) + np.array((-.45, 0, .18)) * (1 if AIR else 0) * bump01(x, X(.9), HX), turn_(d), turn_(e), g


def after_hands():
    far, N_ = [0, 0], round(LAST * 240)
    worst = 0
    for i in range(0, N_ + 1):
        x = i / 240
        if CINE and not (X(.5) < x < X(1.25)) and i % 4 and i != N_:
            continue
        S.frame_set(i + 1)
        C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
        base = P["C_chest"].matrix.translation
        at, d, e, g = shaft(x)
        two = bump01(x, X(HOLD_[0][0]), X(HOLD_[0][1])) * (1 - bump01(x, X(HOLD_[1][0]), X(HOLD_[1][1])))
        lift = np.array((0, 0, alive(x)[0] * (0 if X(.97) < x < X(1.4) else .8)))
        goal = {"R": at + lift, "L": (at - d * T.APART) * two + np.array(left_(min(x, X1))) * (1 - two) + lift}
        for s in "RL":
            want = W(*goal[s])
            sh = base + C @ (rest["arm" + s] - rest["torso"])
            v = want - sh
            over = max(0, v.length - T.ARM * .985)
            push = C.inverted() @ (v.normalized() * min(.62, over))
            if over > far["LR".index(s)]:
                far["LR".index(s)] = over; worst = x
            v = want - (sh + C @ push)
            put("C_swing" + s, x, shift("C_swing" + s, push), local("C_swing" + s, Vector((0, 0, -1)).rotation_difference(C.inverted() @ v)), "S")
            put("C_reach" + s, x, shift("C_reach" + s, Vector((0, 0, -(v.length - T.ARM)))), kind="S")
            side = 1 if s == "R" else -1
            # локоть всегда наружу: рука ходит вперёд-назад через верх, и только такой полюс ни разу не перекидывается
            pole = sh + C @ W(-.55, 2.2 * side, -.55)
            put("C_elbow" + s, x, shift("C_elbow" + s, C.inverted() @ (pole - base) + rest["torso"] - REST["C_elbow" + s].translation), kind="S")
            put("C_hand" + s, x, None, local("C_hand" + s, Vector((0, 0, -1)).rotation_difference(v)), "S")
    # бисенто: ключи после рук, потому что кость сидит на кулаке
    gap = {"R": 0, "L": 0}
    back = REST["fistR"].inverted() @ REST["handR"]
    low = (9, 0)
    for i in range(0, N_ + 1):
        x = i / 240
        if CINE and not (X(.5) < x < X(1.25)) and i % 2 and i != N_:
            continue
        S.frame_set(i + 1)
        at, d, e, g = shaft(x)
        fist = {s: P["K_hand" + s].matrix.translation for s in "RL"}
        fR = np.array((-fist["R"].y, -fist["R"].x, fist["R"].z))
        o = W(*(fR - d * g))  # древко проходит ровно через настоящий правый кулак
        q = look(tuple(d), tuple(e))
        M = Matrix.Translation(o) @ (q.to_matrix() @ REST["handR"].to_3x3()).to_4x4()
        b = (P["fistR"].matrix @ back).inverted() @ M
        put("handR", x, b.translation, b.to_quaternion(), "S")
        if X(HOLD_[0][1]) < x < X(HOLD_[1][0]):
            fL = np.array((-fist["L"].y, -fist["L"].x, fist["L"].z)) - (fR - d * g)
            off_ = float(np.linalg.norm(fL - d * fL.dot(d)))
            if off_ > gap["L"]:
                gap["L"], gap["t"] = off_, round(x, 2)
            gap["R"] = max(gap["R"], abs(float(fL.dot(d)) - g + T.APART))
        for y, z in ((6.3, .72), (4.86, -.754), (3.4, -.63), (-2.26, 0)):  # кончик, лезвие, пята
            h = float((fR - d * g + d * y - e * z)[2])
            if h < low[0] and not AIR:
                low = (h, x)
    print("   плечо тянулось, стад: L", round(far[0], 2), "R", round(far[1], 2), "на", round(worst, 2), "| левая рука от древка не дальше", round(gap["L"], 3), "на", gap.get("t"), "скользит", round(gap["R"], 3), "| бисенто ниже всего", round(low[0], 2), "на", round(low[1], 3))
    T.warp = keep_warp
