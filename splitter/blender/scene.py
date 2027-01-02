#!/usr/bin/env python3
"""МАСТЕР-СЦЕНА WORLD SPLITTER в Blender: 2400 кадров, 240 в секунду, 3840 x 2160.
python scene.py папка            -> Splitter_Master.blend (в папке уже лежит Splitter_Hero.blend от run.sh)
python scene.py папка --shot 600,990,1500 [ширина]      кадры картинкой
python scene.py папка --film от до шаг ширина           кадры подряд (шаг 10: 24 кадра в секунду)
Материалы, помощники и настройки рендера берём из seismic/blender/scene.py, чтобы не держать две копии. Формы те же, что в игре (forms.py), плиты идут по той же формуле,
что client/Splitter/Plates, время и камера из splitter/film.luau. Гравий на земле: Geometry Nodes (путь вдоль трещины, расстояние до неё, когда дошла). Глыбы: Rigid Body, записаны в ключи.
Единица = 1 стад, герой смотрит в -Y."""
import importlib.util, math, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.dont_write_bytecode = True


def load(name, path):
    s = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
    return m


G, Q = load("split_forms", HERE / "forms.py"), load("quake_all", ROOT / "seismic/blender/forms.py")
src = (ROOT / "seismic/blender/scene.py").read_text()
cut = lambda a, b: src[src.index(a):src.index(b)]
MARK = "    # ------------------------------------------------ "
head = src[:src.index("def build():")].replace("import forms as F\n", "").replace("__file__", repr(str(HERE / "scene.py")))
kit = cut("def build():", MARK + "01 герой")
kit = re.sub(r"for n, t in \(\(\"QUAKE_ENERGY\".*?\)\):\n", 'for n, t in MARKS:\n', kit, flags=re.S)
kit = re.sub(r"for n in \(\"01_Char.*?\"\):\n", 'for n in ("01_CharacterAnimation", "02_QuakeSphere", "03_SpaceFractures", "04_WeaponTrail", "05_AirDistortion", "06_Impact", "07_RunningFracture", "08_TectonicPlates", "09_RockDestruction", "10_DustSimulation", "11_Atmosphere", "12_CinematicCamera", "13_Lighting", "14_Canyon"):\n', kit)
kit = kit.replace("(0, a > 0)", "(0, bool(a > 0))")
kit = kit.replace("Seismic_Hero.blend", "Splitter_Hero.blend").replace('"SeismicDevastation"', '"Whitebeard_WorldSplitter_Development"')
glassy = cut(MARK + "03 раскол", MARK + "05 кольца").replace("hit_at", "web_at")
for a, b in (("(4.5, Rw * 1.07", "(5.2, Rw * 1.07"), ("(3.5 + .1 * (5 - i), 1), (4.0 + .1 * (5 - i), 0)", "(4.55 + .05 * (5 - i), 1), (4.95 + .05 * (5 - i), 0)"), ("seen_(o, a, 4.5)", "seen_(o, a, 5.2)"), ("(HIT + .5, .7), (3.45, .6), (3.6, 0)", "(HIT + .3, .7), (4.55, .5), (4.7, 0)"),
             ("seen_(o, HIT + .08, 3.6)", "seen_(o, HIT + .08, 4.7)"), ("3.5 + .28 * far", "4.5 + .25 * far"), ("np.arange(a, 4.8, 1 / 40)", "np.arange(a, 5.8, 1 / 40)"), ("(4.7, Rw * .5", "(5.7, Rw * .5"), ("min(4.8, fall + .9)", "min(5.8, fall + .9)")):
    assert glassy.count(a) == 1, a
    glassy = glassy.replace(a, b)
rings = cut("    def ring(name", "    way = Vector((0, -1, 0))\n")
dust = cut('    m, N, L = mat("DustVolume")', "    puffs = [")
sky = cut("    w = S.world;", "    dark = [")
lamps = cut("    def lamp(name", "    sun = lamp(")
camera = cut("    cam = next(o for o", MARK + "рендер")
camera = re.sub(r"    shakes = \[.*?\n", "    shakes = [(3.93, .18, .2), (HIT, 1.5, .55), (HIT + .5, .5, 1.2), (5.9, .9, 1.3), (6.9, .9, 1.2), (7.9, .6, 1.5)]\n", camera).replace("* (t < HIT)", "* (t < 3.8)")
render = cut(MARK + "рендер", "F_WEB = ").replace("Seismic_Master", "Splitter_Master")
tail = src[src.index("def draft("):].replace("Seismic_Master", "Splitter_Master")

BODY = '''
    # ------------------------------------------------ герой и бисенто: облик не тронут, только запись удара
    rig = bpy.data.objects["Rig"]
    rig.animation_data.action = bpy.data.actions["Splitter_Cine"]
    hero = bpy.data.objects.new("Hero_Scale", None); C[1].objects.link(hero); hero.scale = (SIZE,) * 3
    for o in list(bpy.data.objects):
        if o.name == "Hero" or o.parent and o.parent.name == "Hero" or o.type in ("LIGHT",) or o.name.startswith("Plane"):
            bpy.data.objects.remove(o)
    for o in list(bpy.data.objects):
        if o is not hero and o.type != "CAMERA" and C[1].objects.get(o.name) is None:
            move(o, 1)
    rig.parent = hero
    hero.update_tag(); bpy.context.view_layer.update()
    for s, g in (("R", "GripPrimary"), ("L", "GripSecondary")):  # две точки хвата на древке: за них держатся кисти
        e = bpy.data.objects.new(g, None); C[1].objects.link(e); e.empty_display_size = .3
        c_ = e.constraints.new("COPY_LOCATION"); c_.target, c_.subtarget = rig, "K_hand" + s
    rows = []
    for i in range(0, round((HIT + .6) * FPS) + 1, 4 ):
        S.frame_set(i + 1)
        m = rig.matrix_world @ rig.pose.bones["handR"].matrix @ rig.pose.bones["handR"].bone.matrix_local.to_3x3().inverted().to_4x4()
        rows.append((i / FPS, *(m @ Vector((0, -4.5, -.2))), *(m @ Vector((0, -6.2, .5))), *(m @ Vector((0, -3.2, -.3)))))
    K = np.array(rows)
    on = lambda t, j=0: Vector([float(np.interp(t, K[:, 0], K[:, 1 + j * 3 + c])) for c in range(3)])
    hit_at = on(HIT); hit_at.z = 0
    S0 = -hit_at.y  # отсюда бежит трещина
    web_at = hit_at + Vector((0, -2, 4.4))
    print("клинок встал в", [round(c, 2) for c in on(HIT)])

    # ------------------------------------------------ сфера сидит на лезвии
    R0 = 2.35 * SIZE
    orb = bpy.data.objects.new("QuakeOrb", None); C[2].objects.link(orb)
    curve(orb, "location", [(t, *on(t)) for t in np.arange(0, HIT + .001, 1 / 60)], 3, "LINEAR")

    def radius(t):
        return .05 if t < FORM else R0 * (.35 + .65 * (1 - (1 - min(1, (t - FORM) / 1.0)) ** 3)) * (1 - .1 * ss(3.3, 3.8, t))
    times = [*np.arange(FORM, 3.0, .05), *np.arange(3.0, HIT, .08), HIT]
    for name, k, m, big in (("Sphere_Fresnel", 2, BUBBLE, 1), ("Sphere_Distortion", 5, BUBBLE, .93), ("Sphere_ExternalPressure", 2, OUTER, 1.16)):
        o = ball(name, k, m); o.parent = orb
        curve(o, "scale", [(t, *(radius(t) * big,) * 3) for t in times], 3)
        alpha(o, [(0, 0), (FORM, 0), (2.8, 1 if big == 1 else .55), (HIT - .01, 1 if big == 1 else .7), (HIT, 0)]); seen_(o, FORM, HIT)
    rnd = random.Random(5)
    keys = {f: ([], []) for f in ("qcore1", "qcore2", "qcore3", "qskin1", "qskin2", "qskin3")}
    for i in range(int((HIT - FORM) / .085)):
        t = FORM + i * .085
        for f in keys:
            lit = f in (f"qcore{i % 3 + 1}", f"qskin{i % 3 + 1}")
            keys[f][0].append((t, (.35 + .65 * ss(FORM, 3.2, t)) * (1 if "core" in f else .8) if lit else 0))
            if lit:
                keys[f][1].append((t, *(rnd.uniform(0, 6.28) for _ in range(3))))
    for f, (a_, r_) in keys.items():
        o, _ = obj(f, f"Tension_{f}", 2, CRACK if "core" in f else CRACK2); o.parent = orb
        curve(o, "scale", [(t, *(radius(t) * .0985,) * 3) for t in times], 3)
        alpha(o, [(0, 0)] + a_ + [(HIT, 0)], "CONSTANT"); curve(o, "rotation_euler", r_, 3, "CONSTANT"); seen_(o, FORM, HIT)

    # ------------------------------------------------ след клинка: лента между кончиком и серединой, живёт 0.1 с
    import bmesh
    ts = np.arange(3.86, HIT + .002, 1 / 120)
    for i, (a, b) in enumerate(zip(ts, ts[1:])):
        me = bpy.data.meshes.new(f"Trail_{i}"); me.from_pydata([on(a, 1), on(a, 2), on(b, 2), on(b, 1)], [], [(0, 1, 2, 3)]); me.materials.append(PRESS)
        o = bpy.data.objects.new(f"Trail_{i}", me); C[4].objects.link(o)
        alpha(o, [(b - .004, .42 * (i + 4) / (len(ts) + 4)), (b + .11, 0)]); seen_(o, b - .004, b + .11)
@@GLASS@@
@@RINGS@@
    for i in range(3):
        ring(f"ImpactRing_{i}", hit_at + Vector((0, 0, .6)), Vector((0, 0, 1)), HIT + .03 * i, .5, 2, 30 - 7 * i, .14 - .03 * i, a0=.4)

    # ------------------------------------------------ ЗЕМЛЯ. Кадр трещины в осях Roblox: X вправо, Y вверх, вперёд -Z
    B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    LONG, HALF, DEEP, L_, SPEED, SLOW = G.LONG, G.HALF, G.DEEP, G.LONG * 3, 150.0, 2.1
    base = Matrix.Translation(hit_at)
    hash_ = lambda n, k: (lambda v: v - math.floor(v))(math.sin(n * 127.1 + k * 311.7) * 43758.5453)

    def depth(c, s):
        e = -s / 11 if s < 0 else (s - L_) / 11 if s > L_ else 0
        return math.sqrt((c / HALF) ** 2 + e * e)

    def heave(u):
        return 0 if u <= 0 else 1 - math.exp(-3.6 * u) * (math.cos(5.2 * u) + .5 * math.sin(5.2 * u))
    mix_ = lambda r, k: r[0] + (r[1] - r[0]) * k
    units, groups = [], {}
    for m_ in range(-1, 5):
        for i, p in enumerate(G.PLATES):
            c, s = p[0], p[1] + m_ * LONG; D = depth(c, s)
            live = D < .98 or 0 < s < L_ and D < 2.3
            u = dict(i=i, m=m_, c=c, s=s, D=D, w=p[2] * 2, n=i * 7 + 7 + m_ * 131, side=-1 if c < 0 else 1, live=live)
            units.append(u)
            if live:
                g = groups.setdefault(p[4] + (m_ + 2) * 1000, dict(n=0, c=0, s=0)); g["n"] += 1; g["c"] += c; g["s"] += s; u["g"] = g; g["seed"] = (p[4] + (m_ + 2) * 1000) * 3 + 1
    for g in groups.values():
        g["c"] /= g["n"]; g["s"] /= g["n"]; g["D"] = depth(g["c"], g["s"]); g["arr"] = max(0, g["s"]) / SPEED; g["h"] = hash_(g["seed"], 1)

    def move_(u, t):
        """то же, что Plates.step: вернёт сдвиг наружу, вверх, наклон, поворот, крен, место оси; None: упала на дно"""
        g = u["g"]; lt, glt = t - max(0, u["s"]) / SPEED, t - g["arr"]
        h1, h2, h3 = hash_(g["seed"], 2), hash_(g["seed"], 3), hash_(u["n"], 4)
        y = out_ = tilt = yaw = roll = 0.0
        hum = math.sin(t * (34 + 15 * h3) + u["n"]) if lt > 0 else 0
        if g["D"] < 1:
            inner = g["D"] < .44
            wait, open_, tl = ((.55, .7), 1.3, (6, 14)) if inner else ((1.35, 1.1), 1.6, (10, 22))
            go = wait[0] + wait[1] * g["h"] + .22 * g["D"] + .06 * h3; k = ss(0, go, glt)
            y = -1.1 * k + .13 * hum * (1 - k * .5); out_ = open_ * k * (.6 + .8 * h1) * (1 if inner else .4); tilt = -math.radians(mix_(tl, h2)) * k ** 1.6
            f = glt - go
            if f > 0:
                own = ss(.12, .6, f)
                y -= .5 * 40 * f * f * (.8 + .4 * h1); out_ -= (4 + 7 * h2) * f + own * 3 * (h3 - .5); tilt -= (1 + 1.5 * h1) * f + own * (h3 - .3) * f
                yaw, roll = (h3 - .5) * 1.6 * f * own, (hash_(u["n"], 6) - .5) * 2.4 * f * own
        else:
            reach = ss(-4, 30, g["s"]) * (1 - .75 * ss(L_ - 34, L_, g["s"])) * (1.25 - .32 * (g["D"] - 1))
            k = heave((glt / SLOW - .26 - .3 * g["h"] - .2 * (g["D"] - 1)) / 1.15) * reach; more = heave((glt / SLOW - 1.7 - 1.3 * h1) / .8) * reach
            y = .1 * hum * math.exp(-max(0, lt) * .7)
            if u["side"] < 0:
                y += mix_((5, 15), h1) * k - 1.8 * more; out_ = mix_((3, 9), h2) * k; tilt = math.radians(mix_((12, 34), h3 * .3 + h1 * .7)) * (k + .18 * more)
            else:
                y -= mix_((6, 18), h1) * (k * .8 + .3 * more); out_ = -mix_((1, 4), h2) * k; tilt = -math.radians(mix_((14, 36), h3 * .3 + h2 * .7)) * (k * .85 + .25 * more)
                f = glt - (1.55 + 1.2 * g["h"]) * SLOW
                if g["h"] > .66 and g["D"] < 1.75 and f > 0 and reach > .5:
                    y -= .42 * 40 * f * f; out_ -= 9 * f; tilt -= 1.1 * f
            roll = (h3 - .5) * .3 * k
        if y < -DEEP - 12:
            return None
        gc = g["c"] if g["D"] < 1 else g["c"] + u["side"] * u["w"] * .45
        pv = Matrix.Translation((gc, 0, -g["s"]))
        return Matrix.Translation((out_ * u["side"], y, 0)) @ pv @ Matrix.Rotation(-tilt * u["side"], 4, "Z") @ Matrix.Rotation(roll, 4, "X") @ Matrix.Rotation(yaw, 4, "Y") @ pv.inverted()
    fell = 0
    for u in units:
        o, c = obj(f"wplate{u['i'] + 1}", f"Plate_{u['m']}_{u['i'] + 1}", 8, ROCK, 10, mid=True)
        home = Matrix.Translation(Vector((0, -u["m"] * LONG, 0)) + c * 10)
        o["DistanceAlongCrack"], o["DistanceFromCenter"], o["FractureArrivalTime"], o["Mass"] = u["s"], abs(u["c"]), HIT + max(0, u["s"]) / SPEED, u["w"] ** 2
        if not u["live"]:
            o.matrix_world = base @ home @ Matrix.Scale(10, 4); continue
        o.rotation_mode = "QUATERNION"; loc, rot, end = [(0, *(hit_at + home.translation))], [(0, 1, 0, 0, 0)], None
        for t in np.arange(HIT + max(0, u["s"]) / SPEED - .02, 10.001, 1 / 40):
            M = move_(u, t - HIT)
            if M is None:
                end = t; fell += 1; break
            M = base @ B @ M @ B.inverted() @ home; q = M.to_quaternion()
            if sum(a * b for a, b in zip(rot[-1][1:], q)) < 0:
                q.negate()
            loc.append((t, *M.translation)); rot.append((t, *q))
        o["CollapseTime"] = end or -1.0
        curve(o, "location", loc, 3, "LINEAR"); curve(o, "rotation_quaternion", rot, 4, "LINEAR"); o.scale = (10, 10, 10)
        if end:
            seen_(o, 0, end)
    print("плит:", len(units), "упало в каньон:", fell)

    def sheet(name, verts, faces, k, material):
        me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.materials.append(material)
        me.color_attributes.new("Col", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.ones(len(me.vertices) * 4))
        o = bpy.data.objects.new(name, me); C[k].objects.link(o); o.location = hit_at
        return o
    # равнина вокруг полосы плит, и целая земля поверх них: её край отступает вместе с бегущей трещиной
    n0, n1, far = LONG, -5 * LONG, 1500
    sheet("Plain", [(-far, far, -.1), (far, far, -.1), (far, -far, -.1), (-far, -far, -.1), (-41, n0 - 4, -.1), (41, n0 - 4, -.1), (41, n1 + 4, -.1), (-41, n1 + 4, -.1)], [(1, 0, 4, 5), (2, 1, 5, 6), (3, 2, 6, 7), (0, 3, 7, 4)], 8, PLAIN)
    FRONT = PLAIN.copy(); FRONT.name = "Ground_Intact"; N, L = FRONT.node_tree.nodes, FRONT.node_tree.links
    out_ = next(x for x in N if x.type == "OUTPUT_MATERIAL"); body = out_.inputs[0].links[0].from_socket
    geo, sep_, cut_, edge_, mx, tr = (N.new("ShaderNode" + x) for x in ("NewGeometry", "SeparateXYZ", "Math", "Value", "MixShader", "BsdfTransparent")); cut_.operation = "LESS_THAN"
    L.new(geo.outputs["Position"], sep_.inputs[0]); L.new(sep_.outputs["Y"], cut_.inputs[0]); L.new(edge_.outputs[0], cut_.inputs[1]); L.new(cut_.outputs[0], mx.inputs[0]); L.new(tr.outputs[0], mx.inputs[1]); L.new(body, mx.inputs[2]); L.new(mx.outputs[0], out_.inputs[0])
    for t, v_ in ((0, 900), (HIT, 900), (HIT + .01, hit_at.y + 14), (HIT + (L_ + 40) / SPEED, hit_at.y - L_ - 40)):
        edge_.outputs[0].default_value = v_; edge_.outputs[0].keyframe_insert("default_value", frame=round(frame(t)))
    for fc in curves(FRONT.node_tree.animation_data.action):
        for p in fc.keyframe_points:
            p.interpolation = "LINEAR"
    sheet("Ground_Intact", [(-60, n0, .03), (60, n0, .03), (60, n1, .03), (-60, n1, .03)], [(1, 0, 3, 2)], 8, FRONT)

    # ------------------------------------------------ каньон: стены, торцы, шов
    DEEPROCK = rock_mat("CanyonRock", "4A443C", "8A7E6D", .22)
    for m_ in range(3):
        for s_ in "LR":
            o, _ = obj("wwall" + s_, f"CanyonWall_{s_}{m_}", 14, DEEPROCK, 10); o.location = hit_at + Vector((0, -m_ * LONG, 0)); seen_(o, HIT + m_ * LONG / SPEED, 10.1)
        for i in range(6):
            t0 = HIT + (m_ + i / 6) * LONG / SPEED
            for form, m, a_ in (("wseam", None, 1), ("wglow", CRACK, .9)):
                o, _ = obj(f"{form}{i + 1}", f"Seam_{form}_{m_}_{i}", 7, m or DEEPROCK, 10); o.location = hit_at + Vector((0, -m_ * LONG, .05))
                if m:
                    alpha(o, [(t0, .9), (t0 + .35, 0)])
                seen_(o, t0, t0 + (.35 if m else .9))
    for side in (-1, 1):  # обрыв за внешним краем плит: справа они осели, и под равниной видно породу
        v_, f_ = [], []
        for i in range(61):
            y_ = n0 + (n1 - n0) * i / 60
            for z_, x_ in ((-.1, 41.4), (-4, 41 + rnd.uniform(-1.6, .4)), (-11, 40 + rnd.uniform(-2, 1)), (-20, 37 + rnd.uniform(-2, 2)), (-34, 30)):
                v_.append((side * x_, y_, z_))
        for i in range(60):
            for j in range(4):
                a = i * 5 + j; f_.append((a, a + 1, a + 6, a + 5))
        sheet(f"OuterScarp_{side}", v_, f_, 14, DEEPROCK)
    for a_, s_ in ((0, 0), (math.pi, L_)):
        o, _ = obj("wcap", f"CanyonEnd_{int(s_)}", 14, DEEPROCK, 10); o.location = hit_at + Vector((0, -s_, 0)); o.rotation_euler = (0, 0, a_); seen_(o, HIT, 10.1)
    for i in range(12):  # боковые разломы
        side = -1 if i % 2 else 1; s_ = L_ * (i + .5) / 12; t0 = HIT + s_ / SPEED + .2; long_ = rnd.uniform(22, 55)
        o, _ = obj(f"qrift{i % 3 + 1}", f"SecondaryFracture_{i}", 7, DEEPROCK, 1); o.location = hit_at + Vector((side * -rnd.uniform(44, 52), -s_, .06)); o.rotation_euler = (0, 0, side * rnd.uniform(.5, 1.15))
        curve(o, "scale", [(t0, .01, .01, 1), (t0 + .5, long_ / 10 * .7, long_ / 10, 1), (t0 + 2, long_ / 10, long_ / 10, 1)], 3); seen_(o, t0, 10.1)

    # ------------------------------------------------ GEOMETRY NODES: гравий подпрыгивает, когда трещина дошла. Всё от времени сцены
    import bmesh
    STONES, N_, L_2 = mat("Gravel"); b_ = N_.new("ShaderNodeBsdfPrincipled"); b_.inputs["Base Color"].default_value, b_.inputs["Roughness"].default_value = lin("6F685C"), .95; L_2.new(b_.outputs[0], N_.new("ShaderNodeOutputMaterial").inputs[0])
    grid = sheet("Gravel_GeometryNodes", [(-95, 4, 0), (95, 4, 0), (95, -L_ - 20, 0), (-95, -L_ - 20, 0)], [(1, 0, 3, 2)], 9, ROCK)
    pebble, _ = obj("qrock2", "Gravel_Source", 9, ROCK, 1, mid=True); pebble.location = (0, 400, -50); pebble.hide_render = True
    T = bpy.data.node_groups.new("CrackArrival", "GeometryNodeTree"); T.interface.new_socket("Geometry", in_out="INPUT", socket_type="NodeSocketGeometry"); T.interface.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    n_, lk = (lambda x: T.nodes.new(x)), T.links.new

    def calc(op, a, b=None, c=None):
        q = n_("ShaderNodeMath"); q.operation = op
        for s_, v in zip(q.inputs, (a, b, c)):
            if v is not None:
                lk(v, s_) if hasattr(v, "is_output") else setattr(s_, "default_value", v)
        return q.outputs[0]
    gi, go_, pts, pos, xyz, sec = n_("NodeGroupInput"), n_("NodeGroupOutput"), n_("GeometryNodeDistributePointsOnFaces"), n_("GeometryNodeInputPosition"), n_("ShaderNodeSeparateXYZ"), n_("GeometryNodeInputSceneTime")
    pts.inputs["Density"].default_value = .05
    r1, r2, r3 = (n_("FunctionNodeRandomValue") for _ in range(3))
    for k, (q, t_) in enumerate(((r1, "FLOAT"), (r2, "FLOAT"), (r3, "FLOAT_VECTOR"))):
        q.data_type = t_; q.inputs["Seed"].default_value = k
    fl = lambda q: next(x for x in q.outputs if x.enabled)
    lk(pos.outputs[0], xyz.inputs[0])
    along, aside = calc("MULTIPLY", xyz.outputs["Y"], -1.0), calc("ABSOLUTE", xyz.outputs["X"])
    arrive = calc("ADD", calc("ADD", calc("DIVIDE", along, SPEED), calc("MULTIPLY", aside, .004)), calc("MULTIPLY", fl(r2), .5))
    lt = calc("MAXIMUM", calc("SUBTRACT", sec.outputs["Seconds"], calc("ADD", arrive, HIT)), 0.0)
    push = calc("MULTIPLY", calc("SUBTRACT", 30.0, calc("MULTIPLY", aside, .26)), calc("ADD", .4, calc("MULTIPLY", fl(r1), .8)))
    high = calc("MAXIMUM", calc("SUBTRACT", calc("MULTIPLY", push, lt), calc("MULTIPLY", calc("MULTIPLY", lt, lt), 39.0)), 0.0)
    near_ = calc("GREATER_THAN", aside, 48.0)
    vec, place, inst, info, rotv = n_("ShaderNodeCombineXYZ"), n_("GeometryNodeSetPosition"), n_("GeometryNodeInstanceOnPoints"), n_("GeometryNodeObjectInfo"), n_("ShaderNodeVectorMath")
    info.inputs[0].default_value = pebble; lk(high, vec.inputs["Z"])
    lk(gi.outputs[0], pts.inputs["Mesh"]); lk(pts.outputs["Points"], place.inputs["Geometry"]); lk(vec.outputs[0], place.inputs["Offset"]); lk(place.outputs[0], inst.inputs["Points"]); lk(near_, inst.inputs["Selection"])
    lk(info.outputs["Geometry"], inst.inputs["Instance"]); lk(calc("ADD", .25, calc("MULTIPLY", fl(r1), 1.1)), inst.inputs["Scale"])
    rotv.operation = "SCALE"; lk(fl(r3), rotv.inputs[0]); lk(calc("ADD", 5.0, calc("MULTIPLY", high, .5)), rotv.inputs["Scale"]); lk(rotv.outputs[0], inst.inputs["Rotation"])
    sm = n_("GeometryNodeSetMaterial"); sm.inputs["Material"].default_value = STONES; lk(inst.outputs[0], sm.inputs[0]); lk(sm.outputs[0], go_.inputs[0])
    grid.modifiers.new("CrackArrival", "NODES").node_group = T

    # ------------------------------------------------ ГЛЫБЫ: Rigid Body, разгон задан движением до отрыва, часть падает в каньон
    up = Vector((0, 0, 1))
    bpy.ops.rigidbody.world_add(); W = S.rigidbody_world
    W.collection = bpy.data.collections.new("RigidBodyWorld"); W.substeps_per_frame, W.solver_iterations = 3, 8
    S.gravity = (0, 0, -60); W.point_cache.frame_start, W.point_cache.frame_end = round(frame(HIT)) - 24, END
    hard = [sheet("Collider_Left", [(HALF, 300, 0), (400, 300, 0), (400, -500, 0), (HALF, -500, 0)], [(0, 3, 2, 1)], 9, PLAIN), sheet("Collider_Right", [(-400, 300, 0), (-HALF, 300, 0), (-HALF, -500, 0), (-400, -500, 0)], [(0, 3, 2, 1)], 9, PLAIN)]
    for o in hard:
        bpy.context.view_layer.objects.active = o; bpy.ops.rigidbody.object_add(type="PASSIVE"); o.rigid_body.collision_shape, o.rigid_body.friction, o.rigid_body.restitution = "MESH", .9, .15
    rocks = []
    for i in range(90):
        size = rnd.uniform(.6, 2.2) if i % 3 == 0 else rnd.uniform(5, 9) if i < 14 else rnd.uniform(2, 5) if i < 48 else rnd.uniform(.7, 2.2)
        o, _ = obj(f"qrock{i % 6 + 1}", f"Rock_{i}", 9, ROCK, size, mid=True); o.data = o.data.copy(); o.data.transform(Matrix.Scale(size, 4)); o.scale = (1, 1, 1)
        if i % 3 == 0:  # из места удара
            t0, s_, c_ = HIT + .01, rnd.uniform(-2, 8), rnd.uniform(-5, 5); v = Vector((c_ * 4 + rnd.uniform(-8, 8), -rnd.uniform(4, 30), rnd.uniform(26, 58)))
        else:  # из трещины, пока она бежит и раскрывается
            s_, c_ = rnd.uniform(8, L_ - 10), rnd.uniform(-16, 16); t0 = HIT + s_ / SPEED + rnd.uniform(.05, 2.2); v = Vector((c_ * rnd.uniform(.2, 1.4), rnd.uniform(-8, 8), rnd.uniform(14, 40)))
        at = hit_at + Vector((c_, -s_, size * .6 + .5)); f0 = round(frame(t0)); o.rotation_euler = [rnd.uniform(0, 6) for _ in range(3)]
        for f, p in ((f0 - 12, at - v * (12 / FPS)), (f0, at)):
            o.location = p; o.keyframe_insert("location", frame=f); o.keyframe_insert("rotation_euler", frame=f); o.rotation_euler[i % 3] += .28
        for fc in curves(o.animation_data.action):
            for p in fc.keyframe_points:
                p.interpolation = "LINEAR"
        bpy.context.view_layer.objects.active = o; bpy.ops.rigidbody.object_add(type="ACTIVE"); rb = o.rigid_body
        rb.mass, rb.collision_shape, rb.friction, rb.restitution = max(1, size ** 3 * .4), "CONVEX_HULL", .8, .2
        rb.kinematic = True; rb.keyframe_insert("kinematic", frame=f0 - 12); rb.keyframe_insert("kinematic", frame=f0); rb.kinematic = False; rb.keyframe_insert("kinematic", frame=f0 + 1)
        rocks.append((o, t0))
    tracks = {o.name: [] for o, _ in rocks}
    for f in range(W.point_cache.frame_start, END + 1):
        S.frame_set(f)
        if f % 4 == 1:
            dg = bpy.context.evaluated_depsgraph_get()
            for o, t0 in rocks:
                if f >= frame(t0) - 2:
                    M = o.evaluated_get(dg).matrix_world; tracks[o.name].append(((f - 1) / FPS, *M.translation, *M.to_quaternion()))
    deep_ = 0
    for o, t0 in rocks:
        for x in bpy.context.selected_objects:
            x.select_set(False)
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.rigidbody.objects_remove(); o.animation_data_clear(); o.rotation_mode = "QUATERNION"
        rows = [r_ for r_ in tracks[o.name] if r_[3] > -DEEP - 20]
        for j in range(1, len(rows)):
            if sum(x * y for x, y in zip(rows[j - 1][4:], rows[j][4:])) < 0:
                rows[j] = (*rows[j][:4], *(-x for x in rows[j][4:]))
        curve(o, "location", [r_[:4] for r_ in rows], 3, "LINEAR"); curve(o, "rotation_quaternion", [(r_[0], *r_[4:]) for r_ in rows], 4, "LINEAR")
        gone = rows[-1][3] < -DEEP; deep_ += gone; seen_(o, t0, rows[-1][0] if gone else 10.1)
    for o in hard:
        bpy.data.objects.remove(o)
    bpy.ops.rigidbody.world_remove(); print("глыб:", len(rocks), "упало в каньон:", deep_)

    # ------------------------------------------------ пыль: пять слоёв объёмов
@@DUST@@
    puffs = [(HIT + .03, Vector((rnd.uniform(-9, 9), -rnd.uniform(-4, 12), 2)), Vector((rnd.uniform(-9, 9), -6, 6)), 10, 1.7, .5) for _ in range(7)]  # 1: удар
    for i in range(16):  # 2: вдоль трещины
        s_ = L_ * (i + .5) / 16; puffs.append((HIT + s_ / SPEED + .03, Vector((rnd.uniform(-3, 3), -s_, 1)), Vector((rnd.uniform(-12, 12), 0, 9)), 8, 1.5, .38))
    for i in range(10):  # 3: из щелей между плитами
        s_ = L_ * (i + .5) / 10; puffs.append((HIT + s_ / SPEED + 1.5, Vector(((-1) ** i * rnd.uniform(14, 26), -s_, -4)), Vector((0, 0, 22)), 9, 2.2, .3))
    for i in range(13):  # 4: со дна каньона
        s_ = L_ * (i + .5) / 13; puffs.append((HIT + s_ / SPEED + 2.7 + rnd.uniform(0, .8), Vector((rnd.uniform(-7, 7), -s_, -40)), Vector((0, 0, 26)), 17, 3.4, .34))
    for i, (t0, at, drift, size, life, a_) in enumerate(puffs):
        o = ball(f"Dust_{i}", 10, DUST); life = min(life, 10.05 - t0)
        if life < .3:
            bpy.data.objects.remove(o); continue
        o.rotation_euler = (0, 0, i * 1.7)
        curve(o, "location", [(t0, *(hit_at + at)), (t0 + life, *(hit_at + at + drift))], 3)
        curve(o, "scale", [(t0, 1, 1, 1), (t0 + life * .35, size * .8, size * .8, size * .6), (t0 + life, size * 1.25, size * 1.25, size)], 3)
        alpha(o, [(t0, 0), (t0 + .14, a_), (t0 + life * .5, a_ * .6), (t0 + life, 0)]); seen_(o, t0, t0 + life)

    # ------------------------------------------------ небо, свет, камера
@@SKY@@
    c.elements[0].color, c.elements[1].color = lin("7E8C93"), lin("1E2A33")
    cl, clr, mxc = N.new("ShaderNodeTexNoise"), N.new("ShaderNodeValToRGB"), N.new("ShaderNodeMix")  # грозовые тучи, медленно плывут
    cl.noise_dimensions = "4D"; cl.inputs["Scale"].default_value, cl.inputs["Detail"].default_value, cl.inputs["Distortion"].default_value = 3.2, 9, .6
    cl.inputs["W"].driver_add("default_value").driver.expression = f"frame / {FPS} * .05"
    stretch = N.new("ShaderNodeMapping"); stretch.inputs["Scale"].default_value = (1, 1, 3.4); L.new(tc.outputs["Generated"], stretch.inputs[0]); L.new(stretch.outputs[0], cl.inputs["Vector"])
    clr.color_ramp.elements[0].position, clr.color_ramp.elements[1].position = .38, .68; clr.color_ramp.elements[0].color, clr.color_ramp.elements[1].color = (.16, .16, .18, 1), (1, 1, 1, 1)
    mxc.data_type, mxc.blend_type = "RGBA", "MULTIPLY"; mxc.inputs[0].default_value = 1; L.new(cl.outputs[0], clr.inputs[0]); L.new(ramp.outputs[0], mxc.inputs[6]); L.new(clr.outputs[0], mxc.inputs[7]); L.new(mxc.outputs[2], bg.inputs[0])
    for t, v_ in ((0, .75), (2.4, .5), (HIT, .45), (HIT + 2, .75), (10, .85)):
        bg.inputs[1].default_value = v_; bg.inputs[1].keyframe_insert("default_value", frame=max(1, round(frame(t))))
@@LAMPS@@
    sun = lamp("Sun", "SUN", (0, 0, 50), [(0, 2.2), (2.6, 1.2), (HIT, 1.2), (HIT + 1.6, 2.6), (10, 2.9)], color=WARM); sun.rotation_euler = (.85, .55, .6); sun.data.angle = .03
    rim = lamp("Rim", "SUN", (0, 0, 50), [(0, 1.5), (10, 1.2)], color=CYAN); rim.rotation_euler = (-1.05, .3, 2.6)
    o = lamp("Sphere_Light", "POINT", (0, 0, 0), [(0, 0), (FORM, 0), (3.0, 1200), (HIT - .01, 2200), (HIT, 0)], 2); o.parent = orb
    lamp("Impact_Flash", "POINT", hit_at + up * 4, [(HIT - .005, 0), (HIT + .004, 2.2e5), (HIT + .05, 9e4), (HIT + .2, 1e4), (HIT + .5, 0)], 3)
    o = lamp("Crack_Light", "POINT", hit_at + up * 3, [(HIT, 0), (HIT + .05, 1.6e4), (HIT + L_ / SPEED, 1.2e4), (HIT + L_ / SPEED + .2, 0)], 3)
    curve(o, "location", [(HIT, *(hit_at + up * 3)), (HIT + L_ / SPEED, *(hit_at + up * 3 + Vector((0, -L_, 0))))], 3, "LINEAR")
'''
BODY = BODY.replace("@@GLASS@@", glassy).replace("@@RINGS@@", rings).replace("@@DUST@@", dust).replace("@@SKY@@", sky).replace("@@LAMPS@@", lamps)
full = head + kit + BODY + camera + "\n" + render + "\n\n" + tail
env = {"__name__": "splitter_scene", "__file__": str(HERE / "scene.py"), "G": G}
# времена и имена подменяем до разбора
full = re.sub(r"\nFORM, HIT, REL, BOOM = .*", "\nFORM, HIT, REL, BOOM = 1.9, 4.083, 4.2, 5.0", full)
full = full.replace("\nSIZE, FAR, ORB, BLAST = 1.7, 190, 5.5, 64", "\nSIZE, FAR, ORB, BLAST = 1.7, 190, 5.5, 64\nF_WEB = 15 * math.sqrt(1.7 / 1.5) * 1.1\nMARKS = (('STANCE', 0), ('TWO_HANDED_GRIP', 1.5), ('WINDUP', 3.0), ('STRIKE', 3.75), ('IMPACT', HIT), ('RUNNING_FRACTURE', 4.167), ('SECONDARY', 5.0), ('TECTONIC', 6.0), ('CANYON', 7.0), ('AFTERMATH', 8.5))")
full = full.replace('if __name__ == "__main__":', "def main():")
code = compile(full, "splitter/scene(собрано)", "exec")
if __name__ == "__main__":
    Q.FORMS.update(G.FORMS)
    env["F"] = Q
    exec(code, env)
    env["main"]()
