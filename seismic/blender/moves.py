# ХОРЕОГРАФИЯ SEISMIC DEVASTATION. Читает azure/blender/hero.py (MOVES=эта папка). Числа (вперёд, вправо, вверх) в стадах, повороты в градусах: влево, вперёд, на левый бок.
# Один прямой удар правой. Сила идёт снизу: задняя стопа, таз, грудь, плечо, локоть. Кулак от замаха до цели едет по прямой, её держит after_hands, а не дуга плеча.
from scipy.interpolate import PchipInterpolator
AIR, CINE = CLIP == "Air", CLIP == "Cine"
WARP = T.warp
X = lambda t: WARP(CLIP, t)
COCK, HIT, REL = .45, T.HIT, T.RELEASE
BACK, GOAL = np.array((-1.05, 1.52, 2.62)), np.array((4.40, .36, 3.62))  # откуда и куда бьёт кулак, от точки между ступнями
WAY = (GOAL - BACK) / np.linalg.norm(GOAL - BACK)

# таз: t, вперёд, вправо, вверх, поворот, наклон, крен
BODY_ = [(0, 0, .02, -.05, -8, 3, 0), (.08, -.02, .08, -.13, -14, 5, 0), (.20, -.10, .14, -.22, -24, 3, 1), (.33, -.28, .18, -.32, -36, -1, 2), (.42, -.38, .18, -.38, -42, -2, 2), (.45, -.36, .17, -.39, -41, -1, 2),
         (.49, -.06, .10, -.38, -24, 3, 1), (.53, .42, .02, -.38, -2, 7, 0), (.565, .80, -.02, -.42, 16, 10, -1), (.60, 1.02, -.03, -.47, 27, 12, -1), (.64, 1.08, -.03, -.50, 29, 13, -1), (.68, 1.14, -.03, -.50, 31, 14, -1),
         (.72, 1.08, -.03, -.48, 30, 11, -1), (.80, .98, -.03, -.42, 26, 7, 0), (.92, .76, -.02, -.31, 18, 5, 0), (1.05, .42, 0, -.19, 8, 4, 0), (1.25, .06, .02, -.08, -4, 3, 0), (1.45, 0, .02, -.05, -8, 3, 0)]
# грудь от таза: t, поворот, наклон, крен
CHEST_ = [(0, -2, 4, 0), (.08, -6, 8, 0), (.20, -16, 5, 1), (.33, -20, -3, 2), (.42, -25, -6, 3), (.45, -27, -5, 3), (.49, -31, 0, 3), (.53, -24, 6, 2), (.565, 0, 9, 1), (.60, 24, 11, 0), (.64, 27, 12, 0), (.68, 30, 13, 0),
          (.72, 29, 10, 0), (.80, 24, 7, 0), (.92, 15, 6, 0), (1.05, 6, 5, 0), (1.25, -1, 4, 0), (1.45, -2, 4, 0)]
HEAD_ = [(0, 0, 4), (.08, 0, 14), (.20, -4, 12), (.33, -4, 2), (.45, -2, 2), (.53, 0, 8), (.60, 3, 12), (.68, 4, 11), (.80, 2, 4), (1.05, 0, 3), (1.45, 0, 4)]
# кулаки: место от точки между ступнями. Правый до 0.45 и после выпуска, между ними прямая
RIGHT = [(0, .72, 1.72, 2.28), (.06, .98, 1.50, 2.44), (.13, 1.22, 1.34, 2.82), (.20, 1.00, 1.50, 2.96), (.30, .10, 1.62, 2.84), (.39, -.86, 1.56, 2.66), (.45, *BACK)]
AFTER = [(.68, *(GOAL + WAY * .34)), (.72, *(GOAL + WAY * .10)), (.80, 3.70, .48, 3.50), (.92, 2.70, .86, 3.10), (1.05, 1.62, 1.28, 2.66), (1.25, .92, 1.62, 2.34), (1.45, .72, 1.72, 2.28)]
LEFT = [(0, .34, -1.72, 2.20), (.10, .62, -1.60, 2.52), (.20, 1.10, -1.16, 3.05), (.33, 1.58, -.72, 3.48), (.45, 1.66, -.70, 3.52), (.50, 1.46, -.98, 3.30), (.555, .50, -1.62, 2.86), (.60, -.34, -1.74, 2.72), (.66, -.62, -1.72, 2.74), (.72, -.60, -1.74, 2.68),
        (.80, -.42, -1.82, 2.56), (.95, .06, -1.84, 2.40), (1.2, .30, -1.74, 2.22), (1.45, .34, -1.72, 2.20)]


def curve(rows):
    return PchipInterpolator([X(r_[0]) for r_ in rows], np.array([r_[1:] for r_ in rows], float))


right1, right2, left_ = curve(RIGHT), curve(AFTER), curve(LEFT)
HX, CX, RX = X(HIT), X(COCK), X(REL)


def fist(x):  # где правый кулак в секунду записи x
    if x < CX:
        return right1(x)
    if x < HX:  # прямая: разгон до самого конца, последняя треть пролетает быстрее всего
        k = (x - CX) / (HX - CX)
        return BACK + (GOAL - BACK) * (.16 * k + .84 * k ** 2.3)
    if x < RX:  # упёрся в воздух: почти стоит, продавливает
        k = (x - HX) / (RX - HX)
        return GOAL + WAY * .34 * (.28 * min(1, k * 5) + .22 * k + .5 * k ** 5)
    return right2(x)


def bump01(x, a, b):
    k = max(0, min(1, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


PULSES = (7.40, 8.35, 9.20)


def alive(x):
    """сцена: дышит, дрожит от силы, после взрыва его трижды встряхивает земля -> вверх, грудь наклон, грудь поворот, голова"""
    if not CINE:
        k = bump01(x, X(.10), X(.40)) * (1 - bump01(x, X(.5), X(.56))) + 1.4 * bump01(x, HX, HX + .01) * (1 - bump01(x, RX - .01, RX + .05))
        sh = math.sin(x * 83) * .6 + math.sin(x * 131 + 1) * .4
        return .008 * sh * k, .55 * sh * k, .5 * math.sin(x * 97) * k, .5 * sh * k
    br = math.sin(x * math.tau / 2.1)
    calm = 1 - bump01(x, 1.7, 2.2) + bump01(x, 4.4, 5.2)
    load = bump01(x, .6, 2.1) * (1 - bump01(x, 2.4, 2.5)) + 1.6 * bump01(x, HX, HX + .03) * (1 - bump01(x, RX - .02, RX + .12))
    sh = math.sin(x * 61) * .6 + math.sin(x * 97 + 1) * .4
    u, lean_, yaw_ = .025 * br * calm + .012 * sh * load, -1.5 * br * calm + .8 * sh * load, .6 * math.sin(x * 73) * load
    for i, p in enumerate((5.95, 7.40 + .5, 8.35 + .45, 9.20 + .38)):  # волна дошла до него
        d, k = x - p, (.5, .7, 1.0, 1.35)[i]
        if d > 0:
            e = math.exp(-d * 4.2) * min(1, d * 14)
            u -= .15 * k * e * math.cos(d * 13); lean_ += 5.5 * k * e * math.cos(d * 9); yaw_ += 3.4 * k * e * math.sin(d * 11)
    return u, lean_, yaw_, .7 * sh * load + 1.2 * br * calm


def dense(rows, step):  # ключи ложатся на плавную кривую чаще, поверх идёт дрожь и дыхание
    f, n = curve(rows), round(T.CLIPS[CLIP][0] / step)
    return [(i * step, f(min(i * step, X(1.45)))) for i in range(n + 1)]


def grounded(x, v):  # в прыжке таз не ездит, тело вытянуто за кулаком
    f, r, u, yaw, lean, roll = v
    return (f * .45, r * .5, .04, yaw, lean * 1.15 + 3, roll) if AIR else (f, r, u, yaw, lean, roll)


keep_warp, T.warp = T.warp, lambda name, t: t  # дальше времена уже в секундах записи
STEP = 1 / 30 if CINE else 1 / 80
root(0, 0)
if CINE:
    for i in range(41):
        root(i * .25, 0)
for x, v in dense(BODY_, STEP):
    a = alive(x)
    f, r, u, yaw, lean, roll = grounded(x, v)
    pelvis(x, f, r, u + a[0], yaw, lean, roll)
for x, v in dense(CHEST_, STEP):
    a = alive(x)
    chest(x, v[0] + a[2], v[1] + a[1], v[2])
for x, v in dense(HEAD_, STEP):
    head(x, v[0], v[1] + alive(x)[3])
# ------------------------------------------------ ступни
K = keep_warp
W_ = lambda t: K(CLIP, t)
if AIR:
    for t, l, r in ((0, (.45, -.62, .55, 10), (-.25, .66, .40, 40)), (.20, (.60, -.62, .72, 16), (-.35, .66, .55, 52)), (.45, (.72, -.60, .80, 18), (-.50, .66, .66, 62)), (.60, (.30, -.62, .42, 8), (-1.0, .62, .44, 58)),
                    (.72, (.26, -.62, .38, 6), (-1.05, .62, .42, 58)), (1.0, (.35, -.62, .44, 8), (-.6, .64, .38, 46)), (1.45, (.45, -.62, .55, 10), (-.25, .66, .40, 40))):
        t = W_(t)
        foot("L", t, l[0], l[1], l[2], 4, l[3]); foot("R", t, r[0], r[1], r[2], -12, r[3])
        knee("L", t, 2.6, -.9); knee("R", t, 2.4, 1.1)
else:
    L0, R0, L1, R1 = (.50, -.66), (.28, .74), (1.84, -.62), (-.34, .86)
    foot("L", W_(0), *L0, 0, 10, 0, "H"); foot("L", W_(.34), *L0, 0, 8, 0, "H"); foot("L", W_(.41), .62, -.66, .12, 8, 8); foot("L", W_(.475), 1.24, -.64, .24, 6, -4); foot("L", W_(.525), *L1, .02, 4, -6, "V"); foot("L", W_(.545), *L1, 0, 4, 0, "H")
    foot("L", W_(.96), *L1, 0, 4, 0, "H"); foot("L", W_(1.08), 1.1, -.66, .14, 6, 8); foot("L", W_(1.19), *L0, 0, 10, 0, "H"); foot("L", T.CLIPS[CLIP][0], *L0, 0, 10, 0, "H")
    foot("R", W_(0), *R0, 0, -26, 0, "H"); foot("R", W_(.12), *R0, 0, -26, 0, "H"); foot("R", W_(.19), -.02, .80, .10, -32, 10); foot("R", W_(.27), *R1, 0, -40, 0, "H")
    foot("R", W_(.44), *R1, 0, -40, 4); foot("R", W_(.50), *R1, 0, -32, 26); foot("R", W_(.56), -.26, .84, 0, -18, 44); foot("R", W_(.60), -.16, .80, 0, -12, 52); foot("R", W_(.70), -.06, .80, 0, -10, 54, "H")
    foot("R", W_(.90), -.06, .82, 0, -12, 44); foot("R", W_(1.02), .06, .80, .06, -18, 24); foot("R", W_(1.16), *R0, 0, -26, 0, "H"); foot("R", T.CLIPS[CLIP][0], *R0, 0, -26, 0, "H")
    for x, v in dense(BODY_, .05):
        for s, k in (("L", -1), ("R", 1)):
            a = rad(v[3]) * (.35 if s == "L" else .8)
            knee(s, x, v[0] * .5 + 2.8 * math.cos(a) - k * .95 * math.sin(a) * .5, 2.8 * -math.sin(a) + k * .95)


def after_hands():
    """кулаки едут по заданным линиям: плечо каждый раз решаем заново от того, где сейчас грудь"""
    far = [0, 0]
    N_ = round(T.CLIPS[CLIP][0] * 240)
    for i in range(0, N_ + 1):
        x = i / 240
        quick = CX - .02 < x < RX + .08
        if not quick and i % (8 if CINE else 3) and i != N_:
            continue
        S.frame_set(i + 1)
        C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
        base = P["C_chest"].matrix.translation
        for s, at in (("R", fist(min(x, X1))), ("L", left_(min(x, X1)))):
            at = np.array(at, float)
            if AIR:
                at = at + np.array((-.45, 0, .12)) * bump01(x, X(.47), HX)
            u = alive(x)[0] * .6
            want = W(at[0], at[1], at[2] + u)
            sh = base + C @ (rest["arm" + s] - rest["torso"])
            v = want - sh
            over = max(0, v.length - T.ARM * .995)
            push = C.inverted() @ (v.normalized() * min(.42, over))
            if s == "R" and abs(x - HX) < .001 or s == "R" and abs(x - RX) < .003:
                print(f"   рука вытянута на {v.length / T.ARM:.2f}, плечо", [round(float(c), 2) for c in (-sh.y, -sh.x, sh.z)])
            far["LR".index(s)] = max(far["LR".index(s)], over)
            v = want - (sh + C @ push)
            put("C_swing" + s, x, shift("C_swing" + s, push), local("C_swing" + s, Vector((0, 0, -1)).rotation_difference(C.inverted() @ v)), "S")
            put("C_reach" + s, x, shift("C_reach" + s, Vector((0, 0, -(v.length - T.ARM)))), kind="S")
            # локоть: у правой в замахе сзади, в ударе проходит низом вдоль рёбер, поэтому рука не перекидывается за один кадр, у левой наружу
            k = bump01(x, X(.12), X(.30)) * (1 - bump01(x, X(.80), X(1.10)))
            side = 1 if s == "R" else -1
            pole = sh + (W(-2.6, .7 * side, -.5).lerp(W(-.3, .9 * side, -2.6), bump01(x, CX, CX + (HX - CX) * .62)) if s == "R" else W(-.9, 2.5 * side, -.7)) * k + (C @ W(-1.7, .9 * side, -.9)) * (1 - k)
            put("C_elbow" + s, x, shift("C_elbow" + s, C.inverted() @ (pole - base) + rest["torso"] - REST["C_elbow" + s].translation), kind="S")
            put("C_hand" + s, x, None, local("C_hand" + s, Vector((0, 0, -1)).rotation_difference(v)), "S")
    print("   плечо тянулось за кулаком, стад: L", round(far[0], 2), "R", round(far[1], 2))
    # насколько ровно едет кулак
    worst = 0
    for i in range(round(CX * 240), round(HX * 240) + 1):
        S.frame_set(i + 1)
        q = P["K_handR"].matrix.translation
        q = np.array((-q.y, -q.x, q.z)) - BACK
        if not AIR:
            worst = max(worst, float(np.linalg.norm(q - WAY * q.dot(WAY))))
    print("   кулак ушёл от прямой не больше, стад:", round(worst, 3))
    T.warp = keep_warp


X1 = keep_warp(CLIP, 1.45)
