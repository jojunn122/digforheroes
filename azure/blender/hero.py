#!/usr/bin/env python3
"""ТЕЛО. Контрольный риг героя и вся хореография удара Azure Cataclysm, ключами в Blender.
python hero.py папка [Korrag]  (в папке уже лежит Имя.blend от tools/model/blend.py) -> Azure_Hero.blend, hero.npz, FBX и отчёт о весе, ступнях и клинке.
Риг: таз, корпус, взгляд, ступни и две «качели» от плеч это контрольные кости с кривыми; локти и колени решает IK.
Качели = FK-дуга вокруг плеча, на конце её IK-цель кисти: удар идёт дугой, а в земле клинок стоит намертво.
Оси: в ключах (вперёд, вправо, вверх). В Blender герой смотрит в -Y, его право это -X. Единица = 1 стад."""
import math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Matrix, Quaternion, Vector
sys.path.insert(0, str(Path(__file__).parent))
import clock as T

out, who = Path(sys.argv[1]).resolve(), (sys.argv[2:] + ["Korrag"])[0]
bpy.ops.wm.open_mainfile(filepath=str(out / f"{who}.blend"))
S, rig = bpy.context.scene, bpy.data.objects["Rig"]
S.render.fps, S.render.fps_base, S.frame_start, S.frame_end = 240, 1, 1, 2400
FPS = 240
rad = math.radians


def W(f, r, u):
    return Vector((-r, -f, u))


def turn(yaw=0, lean=0, roll=0):  # влево, вперёд, на левый бок: градусы
    return (Matrix.Rotation(rad(yaw), 3, "Z") @ Matrix.Rotation(rad(lean), 3, "X") @ Matrix.Rotation(rad(roll), 3, "Y")).to_quaternion()


# ---------------------------------------------------------------- риг
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
E = rig.data.edit_bones
rest = {b.name: b.head.copy() for b in E}
for n in ("root", "hat", "pick"):
    E.remove(E[n])


def bone(name, head, tail, parent=None, spin=True):
    b = E.new(name)
    b.head, b.tail = head, tail
    if parent:
        b.parent = E[parent]
    b.use_inherit_rotation, b.use_deform = spin, False
    return b


Z, down = Vector((0, 0, 1)), Vector((0, 0, -0.5))
bone("C_root", (0, 0, 0), (0, -1, 0))
bone("C_pelvis", rest["pelvis"], rest["pelvis"] + Z * 0.8, "C_root")
bone("C_chest", rest["torso"], rest["torso"] + Z * 1.4, "C_pelvis")
bone("C_head", rest["head"], rest["head"] + Z * 0.8, "C_chest", False)
E["pelvis"].parent, E["torso"].parent, E["head"].parent = E["C_pelvis"], E["C_chest"], E["C_head"]
BACK, FRONT = Vector((0, 0.012, 0)), Vector((0, -0.012, 0))  # чуть согнуты: IK знает, куда гнуться
for s in "LR":
    sh, el, fi = rest["arm" + s], rest["fore" + s], rest["fist" + s]
    bone("C_swing" + s, sh, sh + down, "C_chest")
    bone("C_reach" + s, fi, fi + down, "C_swing" + s)
    bone("C_hand" + s, fi, fi + down * 0.7, "C_reach" + s, False)
    bone("K_upper" + s, sh, el + BACK, "C_chest")
    bone("K_lower" + s, el + BACK, fi, "K_upper" + s)
    bone("K_hand" + s, fi, fi + down * 0.6, "K_lower" + s)
    bone("C_elbow" + s, el + Vector((0.9 if s == 'L' else -0.9, 1.7, -0.9)), el + Vector((0.9 if s == 'L' else -0.9, 2.0, -0.9)), "C_chest")
    hi, kn, an = rest["leg" + s], rest["shin" + s], rest["foot" + s]
    bone("C_foot" + s, an, an + Vector((0, -0.6, 0)))
    bone("K_thigh" + s, hi, kn + FRONT, "C_pelvis")
    bone("K_shin" + s, kn + FRONT, an, "K_thigh" + s)
    bone("K_foot" + s, an, an + Vector((0, -0.5, 0)), "K_shin" + s)
    bone("C_knee" + s, kn + Vector((0, -2.5, 0)), kn + Vector((0, -2.8, 0)), "C_root")
    for d, k in (("arm", "K_upper"), ("fore", "K_lower"), ("fist", "K_hand"), ("leg", "K_thigh"), ("shin", "K_shin"), ("foot", "K_foot")):
        E[d + s].parent = E[k + s]
bpy.ops.object.mode_set(mode="POSE")
P = rig.pose.bones
for b in P:
    b.rotation_mode = "QUATERNION"
REST = {b.name: b.bone.matrix_local.copy() for b in P}
for s in "LR":
    for low, goal, pole, tip in (("K_lower", "C_hand", "C_elbow", "K_hand"), ("K_shin", "C_foot", "C_knee", "K_foot")):
        c = P[low + s].constraints.new("IK")
        c.target, c.subtarget, c.pole_target, c.pole_subtarget, c.chain_count, c.iterations = rig, goal + s, rig, pole + s, 2, 60
        c.use_stretch = False
        k = P[tip + s].constraints.new("COPY_ROTATION")
        k.target, k.subtarget = rig, goal + s
        up, pole_at = P[low.replace("lower", "upper").replace("shin", "thigh") + s], REST[pole + s].translation
        best = None
        for a in (0, 90, 180, -90):  # угол полюса: какой оставляет сустав со стороны полюса
            c.pole_angle = rad(a)
            P[goal + s].location = REST[goal + s].to_3x3().inverted() @ Vector((0, 0, 0.5))
            bpy.context.view_layer.update()
            d = (P[low + s].matrix.translation - pole_at).length
            best = min(best or (9, 0), (d, a))
        c.pole_angle = rad(best[1])
        P[goal + s].location = (0, 0, 0)
for g, pal in (("C_", "THEME04"), ("K_", "THEME09")):
    col = rig.data.collections.new({"C_": "Controls", "K_": "IK"}[g])
    for b in rig.data.bones:
        if b.name.startswith(g):
            col.assign(b)
            b.color.palette = pal
    col.is_visible = g == "C_"

# ---------------------------------------------------------------- ключи
act = bpy.data.actions.new("MASTER_240FPS")
rig.animation_data_create().action = act
last, marks = {}, {}


def put(name, t, loc=None, quat=None, kind="S"):
    b, f = P[name], t * FPS + 1
    if loc is not None:
        b.location = loc
        b.keyframe_insert("location", frame=f, group=name)
    if quat is not None:
        q = quat.copy()
        if name in last and q.dot(last[name]) < 0:
            q.negate()
        last[name] = q.copy()
        b.rotation_quaternion = q
        b.keyframe_insert("rotation_quaternion", frame=f, group=name)
    marks[(name, round(f, 2))] = kind


def local(name, q):  # поворот в осях мира -> в осях кости
    m = REST[name].to_3x3()
    return (m.inverted() @ q.to_matrix() @ m).to_quaternion()


def shift(name, v):
    return REST[name].to_3x3().inverted() @ Vector(v)


def root(t, f, kind="S"):
    put("C_root", t, shift("C_root", W(f, 0, 0)), kind=kind)


def pelvis(t, f, r, u, yaw, lean, roll=0, kind="S"):
    put("C_pelvis", t, shift("C_pelvis", W(f, r, u)), local("C_pelvis", turn(yaw, lean, roll)), kind)


def chest(t, yaw, lean, roll=0, kind="S"):
    put("C_chest", t, None, local("C_chest", turn(yaw, lean, roll)), kind)


def head(t, yaw, lean, roll=0, kind="S"):
    put("C_head", t, None, local("C_head", turn(yaw, lean, roll)), kind)


BALL = Vector((0, -0.42, -0.32))


def foot(s, t, f, r, u=0, yaw=0, toe=0, kind="S"):  # f r: где подушечка стопы, toe: пятка поднята
    q = turn(yaw, toe)
    ankle = W(f, r, u) - q @ BALL
    put("C_foot" + s, t, shift("C_foot" + s, ankle - rest["foot" + s]), local("C_foot" + s, q), kind)


def knee(s, t, f, r):  # куда смотрит колено, от корня
    put("C_knee" + s, t, shift("C_knee" + s, W(f, r, 1.0) - REST["C_knee" + s].translation))


CUT = [(-1.42, -y, z) for y, z in ((0.71, 1.25), (1.35, 1.17), (2.0, 1.12), (2.84, 1.1), (3.66, 1.1), (4.02, 1.1), (4.5, 1.26), (4.93, 1.41))]
later = []


def hand(s, t, at, aim=None, edge=None, kind="S", lift=0.0, fwd=0.0):
    later.append((t, s, at, aim, edge, kind, lift, fwd))


def look(aim, edge):  # поворот, при котором клинок смотрит aim, а лезвие edge
    d = W(*aim).normalized()
    e = W(*edge)
    e = (e - d * e.dot(d)).normalized()
    a = Matrix((Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((0, -1, 0)).cross(Vector((0, 0, -1))))).transposed()
    b = Matrix((d, e, d.cross(e))).transposed()
    return (b @ a.inverted()).to_quaternion()


def finish_hands():
    for t, s, at, aim, edge, kind, lift, fwd in sorted(later, key=lambda e: e[0]):
        f = t * FPS + 1
        S.frame_set(int(f), subframe=f - int(f))
        C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
        at = W(*at)
        d = (C.inverted() @ at)
        q = Vector((0, 0, -1)).rotation_difference(d)
        up = shift("C_swing" + s, W(fwd, 0, lift))
        put("C_swing" + s, t, up, local("C_swing" + s, q), kind)
        put("C_reach" + s, t, shift("C_reach" + s, Vector((0, 0, -(at.length - 1.33)))), kind=kind)
        if aim:  # клинок не уходит в землю, а в удар касается её ровно лезвием
            fist = C @ (rest["arm" + s] + W(fwd, 0, lift) - rest["torso"]) + P["C_chest"].matrix.translation + at.normalized() * min(at.length, 1.325)
            aim, strike = list(aim), -0.001 < t - T.HIT < 0.04
            goal = -0.03 if strike else 0.07 if t > T.HIT or t < 2.17 else 0.5
            for _ in range(400):
                q_ = look(aim, edge)
                low = min((fist + q_ @ (Vector(p) - rest["fistR"])).z for p in CUT)
                if abs(low - goal) < 0.01 or (not strike and low > goal):
                    break
                aim[2] += 0.004 if low < goal else -0.004
        W_ = look(aim, edge) if aim else Vector((0, 0, -1)).rotation_difference(at) @ turn(0, 0)
        put("C_hand" + s, t, None, local("C_hand" + s, W_), kind)


exec((Path(__file__).parent / "moves.py").read_text())
finish_hands()


def curves(a):
    return [c for l in a.layers for st in l.strips for bag in st.channelbags for c in bag.fcurves]


for c in curves(act):
    name = c.data_path.split('"')[1]
    c.auto_smoothing = "CONT_ACCEL"
    for k in c.keyframe_points:
        kind = marks.get((name, round(k.co.x, 2)), "S")
        k.interpolation = "BEZIER"
        k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED" if kind == "H" else "AUTO"
        if kind == "V":  # удар: влетает на полной скорости, дальше держит
            k.handle_left_type, k.handle_right_type = "VECTOR", "AUTO_CLAMPED"
    c.update()
for n, t in T.MARKS.items():
    S.timeline_markers.new(n, frame=round(t * FPS) + 1)

# ---------------------------------------------------------------- запись
N = 2401
BODY = [b.name for b in rig.data.bones if not b.name.startswith(("C_", "K_"))]
par = {n: rig.data.bones[n].parent.name for n in BODY}
SOFT = {"tail": (70, 7, 40), "beard": (120, 12, 18), "pelt": (55, 6, 34), "pelt2": (40, 5, 42), "flap": (60, 6, 46), "tassel": (50, 4, 80),
        "braid": (60, 6, 40), "braid2": (50, 5, 40), "braid3": (45, 5, 40), "front": (60, 6, 40), "rear": (60, 6, 40), "charm": (50, 4, 60)}
hard = [n for n in BODY if n not in SOFT]
pos, rot = np.zeros((N, len(BODY), 3)), np.zeros((N, len(BODY), 4))
ank, miss = {s: np.zeros((N, 3)) for s in "LR"}, 0
rootf = np.zeros(N)
com = np.zeros((N, 3))
for i in range(N):
    S.frame_set(i + 1)
    for j, n in enumerate(BODY):
        m = P[n].matrix
        pos[i, j], rot[i, j] = m.translation, (m.to_3x3() @ REST[n].to_3x3().inverted()).to_quaternion()
    rootf[i] = -P["C_root"].matrix.translation.y
    for s in "LR":
        ank[s][i] = P["K_foot" + s].matrix.translation
        miss = max(miss, (P["K_foot" + s].matrix.translation - P["C_foot" + s].matrix.translation).length)
ids = {n: j for j, n in enumerate(BODY)}


def q2m(q):
    return Quaternion(q).to_matrix()


# ткань, коса, хвост: маятник с пружиной. Тянет ускорение точки крепления и ветер сцены
DT = 1 / FPS
for n in BODY:
    if n not in SOFT:
        continue
    j, k = ids[n], ids[par[n]]
    stiff, damp, lim = SOFT[n]
    off = np.array(rest[n] - rest[par[n]])
    P0 = np.array([pos[i, k] + np.array(q2m(rot[i, k]) @ Vector(off)) for i in range(N)])
    acc = np.gradient(np.gradient(P0, DT, axis=0), DT, axis=0)
    ker = np.hanning(15); ker /= ker.sum()
    acc = np.stack([np.convolve(np.pad(acc[:, a], 7, mode="edge"), ker, "valid") for a in range(3)], 1)
    acc = np.clip(acc, -420, 420)
    a = np.zeros(2); v = np.zeros(2)
    seed = sum(map(ord, n))
    for i in range(N):
        t = i * DT
        R = q2m(rot[i, k])
        gust, side = T.wind(t)
        force = Vector(-acc[i]) * 0.16 + Vector((side * math.sin(t * 2.1 + seed), gust, 0)) * (1 + 0.35 * math.sin(t * 9.3 + seed) + 0.2 * math.sin(t * 15.1 + seed * 2))
        L = R.inverted() @ (force + Vector((0, 0, -14)))  # сила в осях родителя: висит вниз, относит назад и вбок
        goal = np.array([math.degrees(math.atan2(L.y, max(6, -L.z))), math.degrees(math.atan2(L.x, max(6, -L.z)))])
        goal = np.clip(goal, [-lim * 0.35, -lim * 0.5], [lim, lim * 0.5])
        for _ in range(2):
            v += ((goal - a) * stiff - v * damp * 2) * DT / 2
            a += v * DT / 2
        a = np.clip(a, -lim * 1.15, lim * 1.15)
        q = (Matrix.Rotation(rad(a[0]), 3, "X") @ Matrix.Rotation(rad(-a[1]), 3, "Y"))
        pos[i, j], rot[i, j] = P0[i], (R @ q).to_quaternion()
for j in range(len(BODY)):
    for i in range(1, N):
        if rot[i, j] @ rot[i - 1, j] < 0:
            rot[i, j] *= -1


def points(n, pts):  # точки покоя на кости n во все кадры
    j = ids[n]
    o = np.array(pts) - np.array(rest[n])
    q = rot[:, j]
    w, u = q[:, :1, None], q[:, None, 1:]
    o = np.broadcast_to(o, (N, *o.shape))
    u = np.broadcast_to(u, o.shape)
    c = np.cross(u, o)
    return pos[:, j][:, None] + o + 2 * (w * c + np.cross(u, c))


SPINE = [(-1.42, -y, z) for y, z in ((0.71, 2.3), (1.35, 2.3), (2.0, 2.3), (2.84, 2.32), (3.66, 2.33), (4.02, 2.32), (4.5, 2.2), (4.75, 2.0))]
edge, back = points("handR", CUT), points("handR", SPINE)

# ---------------------------------------------------------------- отчёт
ank = {s: points("foot" + s, [np.array(rest["foot" + s]) + np.array(BALL)])[:, 0] for s in "LR"}  # подушечка: на ней стопа и поворачивается
I = T.HIT_F - 1
low = edge[:, :, 2].min(1)
print("IK не достал максимум, стадов:", round(miss, 3))
for s in "LR":
    for a, b in T.PLANTED[s]:
        q = ank[s][int(a * FPS):int(b * FPS) + 1]
        print(f"ступня {s} стоит {a}-{b}: сдвиг {np.ptp(q, axis=0).max():.3f}")
print("лезвие над землёй: до удара", low[:I].min().round(3), "в удар", low[I].round(3), "после", low[I + 1:].min().round(3), "точка", edge[I, edge[I, :, 2].argmin()].round(2))
first = np.argmax(low[400:] <= 0.02) + 400
print("первое касание: кадр", first + 1, "нужен", T.HIT_F)
spd = np.linalg.norm(np.gradient(edge[:, -1], DT, axis=0), axis=1)
print("конец клинка, стад/с: замах", spd[240:360].max().round(), "перед ударом", spd[I - 12:I].max().round(), "через 5 кадров", spd[I + 5].round(1))
for n in ("pelvis", "torso", "armR", "foreR", "handR"):
    q = rot[:, ids[n]]
    w = 2 * np.degrees(np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(1)), 0, 1))) * FPS
    k = w[456:I].argmax() + 456
    print(f"  {n}: пик поворота {w[456:I].max():.0f} град/с на {k / FPS:.3f} c; самый резкий кадр за сцену {w.max() / FPS:.1f} град на {w.argmax() / FPS:.2f} c")
for n in hard:
    q = rot[:, ids[n]]
    w = 2 * np.degrees(np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(1)), 0, 1)))
    for k in np.flatnonzero(w > 9)[:1]:
        print("  РЫВОК", n, f"{w.max():.1f} град за кадр, первый на {k / FPS:.3f}")
# клинок сквозь тело: точки клинка в осях корпуса, таза, головы и бёдер
blade = np.concatenate([points("handR", [(-1.42, -y, z) for y in np.linspace(0.8, 4.7, 16) for z in (1.3, 1.9)])], 1)
for n, lo, hi in (("torso", (-1, -.5, 2.2), (1, .5, 4.1)), ("head", (-.6, -.6, 4.1), (.6, .7, 5.8)), ("legL", (.1, -.4, 1.1), (.9, .4, 2)), ("legR", (-.9, -.4, 1.1), (-.1, .4, 2)), ("shinL", (.1, -.4, .3), (.9, .4, 1.1)), ("shinR", (-.9, -.4, .3), (-.1, .4, 1.1))):
    j = ids[n]
    bad = []
    for i in range(0, N, 4):
        q = np.array([(Quaternion(rot[i, j]).inverted() @ Vector(p - pos[i, j])) + rest[n] for p in blade[i]])
        if ((q > lo) & (q < hi)).all(1).any():
            bad.append(i / FPS)
    if bad:
        print("  КЛИНОК СКВОЗЬ", n, f"{bad[0]:.2f}..{bad[-1]:.2f}", len(bad))
np.savez_compressed(out / "hero.npz", names=BODY, rest=np.array([rest[n] for n in BODY]), pos=pos, rot=rot, edge=edge, back=back, root=rootf, parent=[par[n] if par[n] in ids else "" for n in BODY])

# ---------------------------------------------------------------- чистый скелет для FBX и для рендера: те же кости без контролов
if "--fbx" in sys.argv or "--blend" in sys.argv:
    hero_objs = [o for o in bpy.data.objects if o.parent == rig]
    clean = bpy.data.objects.new("Hero", bpy.data.armatures.new("Hero"))
    S.collection.objects.link(clean)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.objects.active = clean
    bpy.ops.object.mode_set(mode="EDIT")
    ce = clean.data.edit_bones
    rb = ce.new("HumanoidRootPart"); rb.head, rb.tail = (0, 0, 0), (0, 0, 0.35)
    UP = {"torso": "pelvis", "head": "torso", **{a + s: b + (s if b not in ("torso", "pelvis") else "") for s in "LR" for a, b in (("arm", "torso"), ("fore", "arm"), ("fist", "fore"), ("leg", "pelvis"), ("shin", "leg"), ("foot", "shin"))}}
    for n in BODY:
        b = ce.new(n); b.head, b.tail = rest[n], rest[n] + Vector((0, 0, 0.35))
    for n in BODY:
        up = UP.get(n) or (par[n] if par[n] in ids else "HumanoidRootPart")
        UP[n] = up; ce[n].parent = ce[up]
    bpy.ops.object.mode_set(mode="POSE")
    for b in clean.pose.bones:
        b.rotation_mode = "QUATERNION"
    clean.animation_data_create()

    def bake(name, times, root_motion):
        a = bpy.data.actions.new(name); a.use_fake_user = True
        clean.animation_data.action = a
        n_ = len(times)
        idx = np.clip(np.array(times) * FPS, 0, N - 1.001)
        i0 = idx.astype(int); u = (idx - i0)[:, None, None]
        p = pos[i0] * (1 - u) + pos[i0 + 1] * u
        r = rot[i0] * (1 - u) + rot[i0 + 1] * u
        r /= np.linalg.norm(r, axis=2, keepdims=True)
        rf = rootf[i0] * (1 - u[:, 0, 0]) + rootf[i0 + 1] * u[:, 0, 0]
        if not root_motion:
            p = p.copy(); p[:, :, 1] += rf[:, None]
        B = {n: clean.data.bones[n].matrix_local for n in UP}
        for n in ["HumanoidRootPart"] + BODY:
            L, Q, prev = np.zeros((n_, 3)), np.zeros((n_, 4)), None
            for f in range(n_):
                if n == "HumanoidRootPart":
                    L[f], Q[f] = (0, 0, 0), (1, 0, 0, 0)
                    if root_motion:
                        L[f] = clean.data.bones[n].matrix_local.to_3x3().inverted() @ Vector((0, -rf[f], 0))
                    continue
                def world(m):
                    j = ids[m]
                    return Matrix.Translation(p[f, j]) @ (Quaternion(r[f, j]).to_matrix() @ B[m].to_3x3()).to_4x4()
                up = UP[n]
                if up == "HumanoidRootPart":
                    base = Matrix.Translation((0, -rf[f] if root_motion else 0, 0)) @ B[n]
                else:
                    base = world(up) @ B[up].inverted() @ B[n]
                l, q, _ = (base.inverted() @ world(n)).decompose()
                if prev and q.dot(prev) < 0:
                    q.negate()
                prev = q.copy(); L[f], Q[f] = l, q
            for path, V in (("location", L), ("rotation_quaternion", Q)):
                for c in range(V.shape[1]):
                    fc = a.fcurve_ensure_for_datablock(clean, f'pose.bones["{n}"].{path}', index=c, group_name=n)
                    fc.keyframe_points.add(n_)
                    fc.keyframe_points.foreach_set("co", np.stack([np.arange(1, n_ + 1), V[:, c]], 1).ravel())
                    fc.keyframe_points.foreach_set("interpolation", [1] * n_)
                    fc.update()
        return a

    sets = {}
    for name, fps in (("MASTER_240FPS", 240), ("CINEMATIC_120FPS", 120), ("GAMEPLAY_60FPS", 60)):
        sets[name] = (bake("Azure_" + name, np.arange(0, 10, 1 / fps), True), fps, 10 * fps)
    g = np.arange(0, T.PLAY + 1e-6, 1 / 120)
    sets["GAMEPLAY_2_8s"] = (bake("Azure_GAMEPLAY_2_8s", [T.warp(x) for x in g], False), 120, len(g))
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in hero_objs:  # сетка теперь ходит за чистым скелетом
        o.parent = clean
        for m in o.modifiers:
            if m.type == "ARMATURE":
                m.object = clean
    for o in bpy.data.objects:
        o.select_set(o == clean or o.parent == clean)
    for name, (a, fps, n_) in sets.items():
        clean.animation_data.action = a
        S.render.fps, S.frame_start, S.frame_end = fps, 1, n_
        if "--fbx" in sys.argv:
            bpy.ops.export_scene.fbx(filepath=str(out / f"Azure_{name}.fbx"), use_selection=True, add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0)
    clean.animation_data.action = sets["MASTER_240FPS"][0]
    S.render.fps, S.frame_start, S.frame_end = 240, 1, 2400
    rig.hide_render = True
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Azure_Hero.blend"))
print("готово")
