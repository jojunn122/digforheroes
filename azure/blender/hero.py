#!/usr/bin/env python3
"""ТЕЛО. Контрольный риг героя и анимации удара Azure Slash, ключами в Blender.
python hero.py папка [Korrag] [--fbx]  (в папке уже лежит Имя.blend от tools/model/blend.py) -> Azure_Hero.blend (все действия), clips.npz, FBX и отчёт.
Анимации: Ground (удар с земли), Air (из прыжка), Idle, Run, Fall. Длины в clock.py, ключи в moves.py.
Риг: таз, корпус, взгляд, ступни и две «качели» от плеч это контрольные кости с кривыми; локти и колени решает IK.
Качели = FK-дуга вокруг плеча, на конце её IK-цель кисти, поэтому меч идёт дугой.
Оси: в ключах (вперёд, вправо, вверх). В Blender герой смотрит в -Y, его право это -X. Единица = 1 стад."""
import math, os, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Matrix, Quaternion, Vector
HOME = Path(os.environ.get("MOVES", Path(__file__).parent)).resolve()  # MOVES=папка: другой удар, свои clock.py и moves.py
sys.path.insert(0, str(HOME))
import clock as T

out, who = Path(sys.argv[1]).resolve(), (sys.argv[2:] + ["Korrag"])[0]
bpy.ops.wm.open_mainfile(filepath=str(out / f"{who}.blend"))
NAME = getattr(T, "NAME", "AzureSlash")
S, rig = bpy.context.scene, bpy.data.objects["Rig"]
S.render.fps, S.render.fps_base, S.frame_start, S.frame_end = 240, 1, 1, 420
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
    if n in E:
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
rig.animation_data_create()
last, marks = {}, {}


def put(name, t, loc=None, quat=None, kind="S"):
    b, f = P[name], T.warp(CLIP, t) * FPS + 1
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
    if T.HEAVY:  # глубже присед в замахе и в отдаче, таз закручен сильнее
        load, sink = T.bump(t, .06, .22, .34, .46), T.bump(t, .50, .62, .76, .92)
        deep = 1 if CLIP == "Ground" else 0
        f, u, yaw, lean = f - .10 * load * deep, u - (.13 * load + .10 * sink) * deep + .10 * load * (1 - deep), yaw - 7 * load + 6 * sink, lean + 4 * sink
    put("C_pelvis", t, shift("C_pelvis", W(f, r, u)), local("C_pelvis", turn(yaw, lean, roll)), kind)


def chest(t, yaw, lean, roll=0, kind="S"):
    if T.HEAVY:
        load, sink = T.bump(t, .06, .22, .34, .44), T.bump(t, .50, .62, .76, .92)
        yaw, lean = yaw - 9 * load + 8 * sink, lean + (8 * load if CLIP == "Ground" else -6 * load) + 7 * sink
    put("C_chest", t, None, local("C_chest", turn(yaw, lean, roll)), kind)


def head(t, yaw, lean, roll=0, kind="S"):
    put("C_head", t, None, local("C_head", turn(yaw, lean, roll)), kind)


BALL = Vector(getattr(T, "BALL", (0, -0.42, -0.32)))
ARM = getattr(T, "ARM", 1.33)  # длина прямой руки: у Hodrek своя


def foot(s, t, f, r, u=0, yaw=0, toe=0, kind="S"):  # f r: где подушечка стопы, toe: пятка поднята
    q = turn(yaw, toe)
    ankle = W(f, r, u) - q @ BALL
    put("C_foot" + s, t, shift("C_foot" + s, ankle - rest["foot" + s]), local("C_foot" + s, q), kind)


def knee(s, t, f, r):  # куда смотрит колено, от корня
    put("C_knee" + s, t, shift("C_knee" + s, W(f, r, 1.0) - REST["C_knee" + s].translation))


CUT = [(-1.42, -y, z) for y, z in ((0.71, 1.25), (1.35, 1.17), (2.0, 1.12), (2.84, 1.1), (3.66, 1.1), (4.02, 1.1), (4.5, 1.26), (4.93, 1.41))]
CUT = getattr(T, "CUT", CUT)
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
        f = T.warp(CLIP, t) * FPS + 1
        S.frame_set(int(f), subframe=f - int(f))
        C = P["C_chest"].matrix.to_3x3() @ REST["C_chest"].to_3x3().inverted()
        at = W(*at)
        d = (C.inverted() @ at)
        q = Vector((0, 0, -1)).rotation_difference(d)
        up = shift("C_swing" + s, W(fwd, 0, lift))
        put("C_swing" + s, t, up, local("C_swing" + s, q), kind)
        put("C_reach" + s, t, shift("C_reach" + s, Vector((0, 0, -(at.length - ARM)))), kind=kind)
        if aim:  # клинок не уходит в землю, а в удар касается её ровно лезвием
            fist = C @ (rest["arm" + s] + W(fwd, 0, lift) - rest["torso"]) + P["C_chest"].matrix.translation + at.normalized() * min(at.length, ARM - .005)
            aim = list(aim)
            goal = 0.08 if T.CLIPS[CLIP][2] else -9
            for _ in range(400):
                q_ = look(aim, edge)
                low = min((fist + q_ @ (Vector(p) - rest["fistR"])).z for p in CUT)
                if low > goal:
                    break
                aim[2] += 0.004
        W_ = look(aim, edge) if aim else Vector((0, 0, -1)).rotation_difference(at) @ turn(0, 0)
        put("C_hand" + s, t, None, local("C_hand" + s, W_), kind)


def curves(a):
    return [c for l in a.layers for st in l.strips for bag in st.channelbags for c in bag.fcurves]


# ---------------------------------------------------------------- запись
BODY = [b.name for b in rig.data.bones if not b.name.startswith(("C_", "K_"))]
par = {n: rig.data.bones[n].parent.name for n in BODY}
SOFT = {"tail": (70, 7, 40), "beard": (120, 12, 18), "pelt": (55, 6, 34), "pelt2": (40, 5, 42), "flap": (60, 6, 46), "tassel": (50, 4, 80),
        "braid": (60, 6, 40), "braid2": (50, 5, 40), "braid3": (45, 5, 40), "front": (60, 6, 40), "rear": (60, 6, 40), "charm": (50, 4, 60)}
ids = {n: j for j, n in enumerate(BODY)}
SPINE = getattr(T, "SPINE", [(-1.42, -y, z) for y, z in ((0.71, 2.3), (4.75, 2.0))])
SOFT.update(getattr(T, "SOFT", {}))
DT = 1 / FPS


def q2m(q):
    return Quaternion(q).to_matrix()


def points(n, pts, pos, rot):  # точки покоя на кости n во все кадры
    o = np.broadcast_to(np.array(pts) - np.array(rest[n]), (len(pos), len(pts), 3))
    q = rot[:, ids[n]]
    w, u = q[:, :1, None], np.broadcast_to(q[:, None, 1:], o.shape)
    c = np.cross(u, o)
    return pos[:, ids[n]][:, None] + o + 2 * (w * c + np.cross(u, c))


out_data, clips = {}, {}
for CLIP, (length, loop, grounded) in T.CLIPS.items():
    act = bpy.data.actions.new(NAME + "_" + CLIP); act.use_fake_user = True
    rig.animation_data.action = act
    last.clear(); marks.clear(); later.clear()
    for b in P:
        b.location, b.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
    exec((HOME / "moves.py").read_text())
    finish_hands()
    if "after_hands" in globals():
        after_hands()
    for c in curves(act):
        name = c.data_path.split('"')[1]
        c.auto_smoothing = "CONT_ACCEL"
        if loop:
            c.modifiers.new("CYCLES")
        for k in c.keyframe_points:
            kind = marks.get((name, round(k.co.x, 2)), "S")
            k.interpolation = "BEZIER"
            k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED" if kind == "H" else "AUTO"
            if kind == "V":
                k.handle_left_type, k.handle_right_type = "VECTOR", "AUTO_CLAMPED"
        c.update()
    N = round(length * FPS) + 1
    pos, rot, miss = np.zeros((N, len(BODY), 3)), np.zeros((N, len(BODY), 4)), (0, "")
    for i in range(N):
        S.frame_set(i + 1)
        for j, n in enumerate(BODY):
            m = P[n].matrix
            pos[i, j], rot[i, j] = m.translation, (m.to_3x3() @ REST[n].to_3x3().inverted()).to_quaternion()
        for s in "LR":
            miss = max(miss, ((P["K_foot" + s].matrix.translation - P["C_foot" + s].matrix.translation).length, s + f" {i / FPS:.2f}"))
    # ткань, коса, хвост: маятник с пружиной. Тянет ускорение точки крепления и ветер. Повторы гоняем трижды, чтобы шов сошёлся
    for n in BODY:
        if n not in SOFT:
            continue
        j, k = ids[n], ids[par[n]]
        stiff, damp, lim = SOFT[n]
        P0 = np.array([pos[i, k] + np.array(q2m(rot[i, k]) @ Vector(rest[n] - rest[par[n]])) for i in range(N)])
        ext = np.concatenate([P0[-9:-1], P0, P0[1:9]]) if loop else np.pad(P0, ((8, 8), (0, 0)), mode="edge")
        acc = np.gradient(np.gradient(ext, DT, axis=0), DT, axis=0)
        ker = np.hanning(15); ker /= ker.sum()
        acc = np.clip(np.stack([np.convolve(acc[:, a], ker, "same") for a in range(3)], 1)[8:-8], -420, 420)
        a, v, seed = np.zeros(2), np.zeros(2), sum(map(ord, n))
        for turn_ in range(4 if loop else 2):
            for i in range(N if loop or turn_ else 1):
                for _ in range(1 if loop or turn_ else 400):
                    t = i * DT
                    gust, side = T.wind(CLIP, t)
                    w = math.tau / length * (round(9 * length / math.tau) or 1)
                    force = Vector(-acc[i]) * 0.16 + Vector((side * math.sin(w * t + seed), gust, 0)) * (1 + .3 * math.sin(w * t * 2 + seed))
                    G = q2m(rot[i, k]).inverted() @ (force + Vector((0, 0, -14)))
                    goal = np.clip([math.degrees(math.atan2(G.y, max(6, -G.z))), math.degrees(math.atan2(G.x, max(6, -G.z)))], [-lim * .35, -lim * .5], [lim, lim * .5])
                    for _ in range(2):
                        v += ((goal - a) * stiff - v * damp * 2) * DT / 2; a += v * DT / 2
                    a = np.clip(a, -lim * 1.15, lim * 1.15)
                pos[i, j], rot[i, j] = P0[i], (q2m(rot[i, k]) @ (Matrix.Rotation(rad(a[0]), 3, "X") @ Matrix.Rotation(rad(-a[1]), 3, "Y"))).to_quaternion()
    for j in range(len(BODY)):
        for i in range(1, N):
            if rot[i, j] @ rot[i - 1, j] < 0:
                rot[i, j] *= -1
    clips[CLIP] = (pos, rot)
    out_data[CLIP + "_pos"], out_data[CLIP + "_rot"] = pos, rot
    edge = points("handR", CUT, pos, rot)
    print(f"== {CLIP}: {N - 1} кадров, IK не достал {miss[0]:.2f} ({miss[1]}), лезвие над землёй {edge[:, :, 2].min():.2f}")
    if loop:
        print("   шов:", round(float(np.abs(pos[0] - pos[-1]).max()), 3))
    else:
        for n in ("pelvis", "torso", "armR", "foreR", "handR"):
            q = rot[:, ids[n]]
            w = 2 * np.degrees(np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(1)), 0, 1)))
            print(f"   {n}: пик поворота {w.max() * FPS:.0f} град/с на {w.argmax() / FPS:.3f} c")
        spd = np.linalg.norm(np.gradient(edge[:, -1], DT, axis=0), axis=1)
        r = round((T.release(CLIP) if hasattr(T, "release") else T.RELEASE) * FPS)
        print("   конец клинка, стад/с: замах", spd[:r // 2].max().round(), "перед выпуском", spd[r - 22:r + 1].max().round(), "после 0.1 с", spd[r + 24].round())
    for n in BODY:
        if n in SOFT:
            continue
        q = rot[:, ids[n]]
        w = 2 * np.degrees(np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(1)), 0, 1)))
        if w.max() > 12:
            print("   РЫВОК", n, f"{w.max():.1f} град за кадр на {w.argmax() / FPS:.3f}")
    blade = np.concatenate([points("handR", [(-1.42, -y, z) for y in np.linspace(0.8, 4.7, 16) for z in (1.3, 1.9)], pos, rot)], 1)
    for n, lo, hi in (("torso", (-1, -.5, 2.2), (1, .5, 4.1)), ("head", (-.6, -.6, 4.1), (.6, .7, 5.8)), ("legL", (.1, -.4, 1.1), (.9, .4, 2)), ("legR", (-.9, -.4, 1.1), (-.1, .4, 2)), ("shinL", (.1, -.4, .3), (.9, .4, 1.1)), ("shinR", (-.9, -.4, .3), (-.1, .4, 1.1))):
        bad = [i / FPS for i in range(0, N, 2) if any(all(l < x < h for l, x, h in zip(lo, (Quaternion(rot[i, ids[n]]).inverted() @ Vector(p - pos[i, ids[n]])) + rest[n], hi)) for p in blade[i])]
        if bad:
            print("   КЛИНОК СКВОЗЬ", n, f"{bad[0]:.2f}..{bad[-1]:.2f}")
np.savez_compressed(out / "clips.npz", names=BODY, rest=np.array([rest[n] for n in BODY]), parent=[par[n] if par[n] in ids else "" for n in BODY], **out_data)

# ---------------------------------------------------------------- чистый скелет для FBX: те же кости без контролов
if "--fbx" in sys.argv:
    meshes = [o for o in bpy.data.objects if o.parent == rig]
    clean = bpy.data.objects.new("Hero", bpy.data.armatures.new("Hero"))
    S.collection.objects.link(clean)
    bpy.ops.object.mode_set(mode="OBJECT"); bpy.context.view_layer.objects.active = clean; bpy.ops.object.mode_set(mode="EDIT")
    ce = clean.data.edit_bones
    rb = ce.new("HumanoidRootPart"); rb.head, rb.tail = (0, 0, 0), (0, 0, 0.35)
    UP = {"torso": "pelvis", "head": "torso", **{a + s: b + (s if b not in ("torso", "pelvis") else "") for s in "LR" for a, b in (("arm", "torso"), ("fore", "arm"), ("fist", "fore"), ("leg", "pelvis"), ("shin", "leg"), ("foot", "shin"))}}
    for n in BODY:
        b = ce.new(n); b.head, b.tail = rest[n], rest[n] + Vector((0, 0, 0.35))
    for n in BODY:
        UP[n] = UP.get(n) or (par[n] if par[n] in ids else "HumanoidRootPart")
        ce[n].parent = ce[UP[n]]
    bpy.ops.object.mode_set(mode="POSE")
    for b in clean.pose.bones:
        b.rotation_mode = "QUATERNION"
    clean.animation_data_create()
    B = {n: clean.data.bones[n].matrix_local for n in UP}
    for CLIP, (pos, rot) in clips.items():
        a = bpy.data.actions.new(f"{NAME}_{CLIP}_baked"); a.use_fake_user = True; clean.animation_data.action = a
        N = len(pos)
        world = lambda n, f: Matrix.Translation(pos[f, ids[n]]) @ (Quaternion(rot[f, ids[n]]).to_matrix() @ B[n].to_3x3()).to_4x4()
        for n in BODY:
            V = np.zeros((N, 7)); prev = None
            for f in range(N):
                base = B[n] if UP[n] == "HumanoidRootPart" else world(UP[n], f) @ B[UP[n]].inverted() @ B[n]
                l, q, _ = (base.inverted() @ world(n, f)).decompose()
                if prev and q.dot(prev) < 0:
                    q.negate()
                prev = q.copy(); V[f] = [*l, *q]
            for c in range(7):
                fc = a.fcurve_ensure_for_datablock(clean, f'pose.bones["{n}"].' + ("location" if c < 3 else "rotation_quaternion"), index=c if c < 3 else c - 3, group_name=n)
                fc.keyframe_points.add(N); fc.keyframe_points.foreach_set("co", np.stack([np.arange(1, N + 1), V[:, c]], 1).ravel()); fc.keyframe_points.foreach_set("interpolation", [1] * N); fc.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in meshes:
        o.parent = clean
        for m in o.modifiers:
            if m.type == "ARMATURE":
                m.object = clean
    for o in bpy.data.objects:
        o.select_set(o == clean or o.parent == clean)
    for CLIP, (pos, _) in clips.items():
        clean.animation_data.action = bpy.data.actions[f"{NAME}_{CLIP}_baked"]
        S.frame_start, S.frame_end = 1, len(pos)
        bpy.ops.export_scene.fbx(filepath=str(out / f"{NAME}_{CLIP}.fbx"), use_selection=True, add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0)
    for o in meshes:  # в .blend сетка снова за контрольным ригом
        o.parent = rig
        for m in o.modifiers:
            if m.type == "ARMATURE":
                m.object = rig
    clean.hide_viewport = clean.hide_render = True
for n, t in T.MARKS.items():
    S.timeline_markers.new(n, frame=round(t * FPS) + 1)
rig.animation_data.action = bpy.data.actions[NAME + "_Ground"]
S.frame_start, S.frame_end = 1, round(T.CLIPS["Ground"][0] * FPS)
bpy.ops.wm.save_as_mainfile(filepath=str(out / getattr(T, "BLEND", "Azure_Hero.blend")))
print("готово")
