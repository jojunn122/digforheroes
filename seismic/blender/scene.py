#!/usr/bin/env python3
"""МАСТЕР-СЦЕНА SEISMIC DEVASTATION в Blender: 2400 кадров, 240 в секунду, 3840 x 2160, тринадцать коллекций из задания владельца.
python scene.py папка            -> Seismic_Master.blend (в папке уже лежит Seismic_Hero.blend от run.sh)
python scene.py папка --shot 600,1380,2050 [ширина]     кадры картинкой
python scene.py папка --film от до шаг ширина           кадры подряд (шаг 10: 24 кадра в секунду)
Формы те же, что в игре (forms.py), время то же, что в seismic/film.luau. Плиты и сфера двигаются по тем же формулам, что client/Seismic. Глыбы: Rigid Body, запечены в ключи.
Поле волн и частицы вокруг кулака: Geometry Nodes от времени сцены. Единица = 1 стад, герой смотрит в -Y."""
import math, os, random, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import forms as F
out = Path(sys.argv[1]).resolve()
FPS, END = 240, 2400
FORM, HIT, REL, BOOM = .72, 2.55, 3.46, 5.70
PULSE = [dict(at=1.70, radius=100, speed=125, lift=4, tilt=(8, 15), gap=(.5, 1.5)), dict(at=2.65, radius=150, speed=145, lift=8, tilt=(15, 35), gap=(2, 5)), dict(at=3.50, radius=210, speed=175, lift=15, tilt=(25, 65), gap=(5, 12))]
SIZE, FAR, ORB, BLAST = 1.7, 190, 5.5, 64
EPI = Vector((0, -FAR, 0))
frame = lambda t: t * FPS + 1
ss = lambda a, b, x: (lambda k: k * k * (3 - 2 * k))(max(0, min(1, (x - a) / (b - a))))


def build():
    bpy.ops.wm.open_mainfile(filepath=str(out / "Seismic_Hero.blend"))
    S = bpy.context.scene
    S.name = "SeismicDevastation"
    S.render.fps, S.render.fps_base, S.frame_start, S.frame_end = FPS, 1, 1, END
    S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = 3840, 2160, 100
    S.timeline_markers.clear()
    for n, t in (("QUAKE_ENERGY", 0), ("QUAKE_BUBBLE", .75), ("STRAIGHT_PUNCH", 2.2), ("SPACE_FRACTURE", HIT), ("PROJECTILE_RELEASE", REL), ("EXPLOSION", BOOM), ("PULSE_1", 7.40), ("PULSE_2", 8.35), ("PULSE_3", 9.20)):
        S.timeline_markers.new(n, frame=round(frame(t)))
    C = {}
    for n in ("01_CharacterAnimation", "02_QuakeFist", "03_SpaceFractures", "04_QuakeProjectile", "05_AirDistortion", "06_ImpactExplosion", "07_SeismicWaves", "08_GroundDeformation", "09_RockDestruction", "10_DustSimulation", "11_Atmosphere", "12_CinematicCamera", "13_Lighting"):
        C[int(n[:2])] = bpy.data.collections.new(n); S.collection.children.link(C[int(n[:2])])

    def move(o, k):
        for c in list(o.users_collection):
            c.objects.unlink(o)
        C[k].objects.link(o)
        return o

    # ------------------------------------------------ материалы
    def mat(name):
        m = bpy.data.materials.new(name); m.use_nodes = True; m.node_tree.nodes.clear()
        return m, m.node_tree.nodes, m.node_tree.links

    def lin(h):
        return [(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))] + [1]
    WHITE, ICE, SILVER, CYAN, BLUE, WARM, STONE = map(lin, ("FFFFFF", "ECFAFF", "C9E5EF", "BDEFFF", "A6DFEF", "FFF1D5", "34383D"))

    def fading(name, color, power):  # светится и гаснет: прозрачность берём из цвета объекта (альфа), её и анимируем
        m, N, L = mat(name)
        o, mix, t, e, info = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeEmission"), N.new("ShaderNodeObjectInfo")
        e.inputs[0].default_value, e.inputs[1].default_value = color, power
        L.new(info.outputs["Alpha"], mix.inputs[0]); L.new(t.outputs[0], mix.inputs[1]); L.new(e.outputs[0], mix.inputs[2]); L.new(mix.outputs[0], o.inputs[0])
        return m
    CRACK, CRACK2, PRESS = fading("Crack_White", WHITE, 7), fading("Crack_Ice", ICE, 4), fading("Pressure", CYAN, 1.3)

    def bubble(name, rim, edge, body):  # край по Layer Weight через Color Ramp, середина прозрачная, по краю лёгкое преломление с живым шумом
        m, N, L = mat(name)
        o, add_, mix, t, e, r = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeEmission"), N.new("ShaderNodeBsdfRefraction")
        lw, ramp, info, mul = N.new("ShaderNodeLayerWeight"), N.new("ShaderNodeValToRGB"), N.new("ShaderNodeObjectInfo"), N.new("ShaderNodeMath")
        noise, bump, tc = N.new("ShaderNodeTexNoise"), N.new("ShaderNodeBump"), N.new("ShaderNodeTexCoord")
        noise.noise_dimensions = "4D"; noise.inputs["Scale"].default_value = 1.1
        w = noise.inputs["W"].driver_add("default_value").driver; w.expression = f"frame / {FPS} * 2.2"
        bump.inputs["Strength"].default_value = .25
        L.new(tc.outputs["Object"], noise.inputs["Vector"]); L.new(noise.outputs[0], bump.inputs["Height"]); L.new(bump.outputs[0], r.inputs["Normal"])
        lw.inputs[0].default_value = .5
        c = ramp.color_ramp; c.elements[0].position, c.elements[0].color = .55, (body, body, body, 1); c.elements[1].position, c.elements[1].color = .985, (1, 1, 1, 1)
        q = c.elements.new(.86); q.color = (edge, edge, edge, 1)
        e.inputs[0].default_value, e.inputs[1].default_value = ICE, rim
        r.inputs["IOR"].default_value, r.inputs["Roughness"].default_value = 1.07, 0
        mul.operation = "MULTIPLY"
        L.new(lw.outputs["Facing"], ramp.inputs[0]); L.new(ramp.outputs[0], mul.inputs[0]); L.new(info.outputs["Alpha"], mul.inputs[1])
        L.new(t.outputs[0], mix.inputs[1]); L.new(r.outputs[0], mix.inputs[2]); L.new(info.outputs["Alpha"], mix.inputs[0])
        L.new(mul.outputs[0], add_.inputs[0]); L.new(mix.outputs[0], add_.inputs[1]); L.new(e.outputs[0], add_.inputs[2]); L.new(add_.outputs[0], o.inputs[0])
        return m
    BUBBLE, OUTER, DOME = bubble("Bubble", 2.6, .22, .012), bubble("OuterPressure", .8, .03, 0), bubble("BlastShell", 3.0, .28, .03)

    def glass(name, color, k):  # кусок пространства: преломляет фон и ловит свет
        m, N, L = mat(name)
        o, mix, mix2, t, r, g, info = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeBsdfRefraction"), N.new("ShaderNodeBsdfAnisotropic"), N.new("ShaderNodeObjectInfo")
        r.inputs["IOR"].default_value, r.inputs["Color"].default_value = 1.16, color; g.inputs["Roughness"].default_value = .12
        mix2.inputs[0].default_value = k
        L.new(r.outputs[0], mix2.inputs[1]); L.new(g.outputs[0], mix2.inputs[2]); L.new(t.outputs[0], mix.inputs[1]); L.new(mix2.outputs[0], mix.inputs[2]); L.new(info.outputs["Alpha"], mix.inputs[0]); L.new(mix.outputs[0], o.inputs[0])
        return m
    PANE, PANE2 = glass("SpacePane", CYAN, .10), glass("SpacePane_Bright", WHITE, .34)

    def rock_mat(name, a, b, scale):
        m, N, L = mat(name)
        o, p, n, n2, ramp, bump, at, mul, tc = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeBsdfPrincipled"), N.new("ShaderNodeTexNoise"), N.new("ShaderNodeTexVoronoi"), N.new("ShaderNodeValToRGB"), N.new("ShaderNodeBump"), N.new("ShaderNodeVertexColor"), N.new("ShaderNodeMix"), N.new("ShaderNodeTexCoord")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value, n2.inputs["Scale"].default_value = scale, 8, scale * .8
        ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = lin(a), lin(b); ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .32, .7
        p.inputs["Roughness"].default_value = .93; bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = .55, .5
        at.layer_name = "Col"; mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"; mul.inputs[0].default_value = 1
        L.new(tc.outputs["Object"], n.inputs["Vector"]); L.new(tc.outputs["Object"], n2.inputs["Vector"]); L.new(n.outputs[0], ramp.inputs[0]); L.new(n.outputs[0], bump.inputs["Height"])
        L.new(ramp.outputs[0], mul.inputs[6]); L.new(at.outputs[0], mul.inputs[7]); L.new(mul.outputs[2], p.inputs["Base Color"]); L.new(bump.outputs[0], p.inputs["Normal"]); L.new(p.outputs[0], o.inputs[0])
        return m
    ROCK, PLAIN = rock_mat("Rock", "6F685C", "B9AE9B", .34), rock_mat("Plain", "857C6E", "B3A896", .12)

    # ------------------------------------------------ объекты из форм игры
    flip = lambda p: (-p[0], p[2], p[1])  # Roblox -> Blender
    made = {}

    def obj(form, name, k, material, scale=1.0, mid=False):
        key = (form, mid)
        if key not in made:
            tris, seen, V_, T_, col = F.FORMS[form], {}, [], [], []
            for t in tris:
                ids = []
                for p in t:
                    q = tuple(round(c, 4) for c in flip(p))
                    if (q, p[3]) not in seen:
                        seen[(q, p[3])] = len(V_); V_.append(q); col.append(p[3])
                    ids.append(seen[(q, p[3])])
                if len(set(ids)) == 3:
                    T_.append(ids)
            c = np.mean(V_, 0) if mid else np.zeros(3)
            me = bpy.data.meshes.new(form); me.from_pydata([tuple(np.array(v) - c) for v in V_], [], T_)
            a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.repeat(np.array(col)[:, None], 4, 1).clip(.15, 1).ravel())
            made[key] = (me, Vector(c))
        me, c = made[key]
        if not me.materials:
            me.materials.append(None)
        o = bpy.data.objects.new(name, me); C[k].objects.link(o)
        o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = material
        o.scale = (scale,) * 3
        return o, c

    def curve(o, path, rows, n, kind="BEZIER"):  # rows: [(секунда, значения...)]
        if not o.animation_data:
            o.animation_data_create()
        if not o.animation_data.action:
            o.animation_data.action = bpy.data.actions.new(o.name)
        for c in range(n):
            fc = o.animation_data.action.fcurve_ensure_for_datablock(o, path, index=c)
            fc.keyframe_points.add(len(rows))
            fc.keyframe_points.foreach_set("co", np.array([(frame(r[0]), r[1 + c]) for r in rows], float).ravel())
            for p in fc.keyframe_points:
                p.interpolation = kind
                p.handle_left_type = p.handle_right_type = "AUTO_CLAMPED"
            fc.update()

    def alpha(o, rows, kind="LINEAR"):
        o.color = (1, 1, 1, 0)
        fc_rows = [(t, 1, 1, 1, a) for t, a in rows]
        curve(o, "color", fc_rows, 4, kind)

    def seen_(o, a, b):  # вне своего времени объекта нет и рендер на него не тратится
        for p in ("hide_render", "hide_viewport"):
            for t, v in ((0, a > 0), (a, False), (b, True)):
                setattr(o, p, v); o.keyframe_insert(p, frame=max(1, round(frame(t))))
        for fc in curves(o.animation_data.action):
            if fc.data_path.startswith("hide"):
                for p in fc.keyframe_points:
                    p.interpolation = "CONSTANT"

    def curves(a):
        return [c for l in a.layers for st in l.strips for bag in st.channelbags for c in bag.fcurves]

    def ball(name, k, material, seg=64):
        me = bpy.data.meshes.get("UnitSphere")
        if not me:
            import bmesh
            bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=48, radius=1)
            me = bpy.data.meshes.new("UnitSphere"); bm.to_mesh(me); bm.free()
            for p in me.polygons:
                p.use_smooth = True
            me.materials.append(None)
        o = bpy.data.objects.new(name, me); C[k].objects.link(o)
        o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = material
        return o

    # ------------------------------------------------ 01 герой: облик не тронут, только запись удара
    rig = bpy.data.objects["Rig"]
    rig.animation_data.action = bpy.data.actions["Seismic_Cine"]
    hero = bpy.data.objects.new("Hero_Scale", None); C[1].objects.link(hero); hero.scale = (SIZE,) * 3
    for o in list(bpy.data.objects):
        if o.name == "Hero" or o.parent and o.parent.name == "Hero" or o.type in ("LIGHT",) or o.name.startswith("Plane"):
            bpy.data.objects.remove(o)
    for o in list(bpy.data.objects):
        if o is not hero and o.type != "CAMERA" and o.name not in ("Hero_Scale",) and C[1].objects.get(o.name) is None:
            move(o, 1)
        if o in (rig, bpy.data.objects["Bisento"]):
            o.parent = hero
    bis = bpy.data.objects["Bisento"]; bis.location, bis.rotation_euler = (2.5, 1.15, 1.84), (0, 0, .35)
    hero.update_tag(); bpy.context.view_layer.update()
    # где кулак на каждом двенадцатом кадре: сфера держится за него, а не за кость, поэтому отрывается ровно на выпуске
    knuckles = []
    for i in range(0, round(REL * FPS) + 1, 4):
        S.frame_set(i + 1)
        m = rig.matrix_world @ rig.pose.bones["K_handR"].matrix
        knuckles.append((i / FPS, *(m.translation + (m.to_3x3() @ Vector((0, 0, -1))).normalized() * 0)))
    K = np.array(knuckles)
    fist = lambda t: Vector([float(np.interp(t, K[:, 0], K[:, 1 + c])) for c in range(3)])
    hit_at = fist(HIT) + Vector((0, -1.3, 0))
    rel_at = fist(REL) + Vector((0, -1.2, 0))
    goal = Vector((0, -FAR, 2.6))

    # ------------------------------------------------ 02 и 04 сфера: один и тот же шар у кулака и в полёте
    R0 = 2 * SIZE
    orb = bpy.data.objects.new("QuakeOrb", None); C[4].objects.link(orb)
    rows = [(t, *fist(t)) for t in np.arange(0, REL - .05, 1 / 60)]
    curve(orb, "location", rows, 3, "LINEAR")
    for c in range(3):  # полёт: два ключа и прямая между ними. Дрожать нечему
        fc = next(f for f in curves(orb.animation_data.action) if f.data_path == "location" and f.array_index == c)
        for t, v in ((REL, rel_at[c]), (BOOM, goal[c])):
            p = fc.keyframe_points.insert(frame(t), v); p.interpolation = "LINEAR"
        fc.update()

    def radius(t):
        if t < FORM:
            return .05
        grow = 1 - (1 - min(1, (t - FORM) / .65)) ** 3
        return R0 * (.35 + .65 * grow) * (1 - .14 * ss(2.2, 2.5, t) * (1 - ss(HIT, REL, t))) + (ORB - R0) * (.55 * ss(HIT, REL, t) + .45 * ss(REL, REL + .1, t))
    times = [*np.arange(FORM, 1.5, .05), *np.arange(1.5, REL + .2, .08), BOOM]
    for name, k, m, big in (("Bubble_Fresnel", 2, BUBBLE, 1), ("Bubble_Distortion", 5, BUBBLE, .93), ("Bubble_ExternalPressure", 2, OUTER, 1.16)):
        o = ball(name, k, m); o.parent = orb
        curve(o, "scale", [(t, *(radius(t) * big,) * 3) for t in times], 3)
        alpha(o, [(0, 0), (FORM, 0), (1.35, 1 if big == 1 else .55), (REL, 1 if big == 1 else .7), (BOOM - .01, 1 if big == 1 else .7), (BOOM, 0)])
        seen_(o, FORM, BOOM)
    rnd = random.Random(5)
    lines = []
    for form, n in (("qcore1", 3), ("qcore2", 3), ("qcore3", 3), ("qskin1", 2), ("qskin2", 2), ("qskin3", 2)):  # линии напряжения меняются по очереди каждые 0.085 с
        o, _ = obj(form, f"Tension_{form}", 2, CRACK if "core" in form else CRACK2); o.parent = orb; lines.append((form, o))
        curve(o, "scale", [(t, *(radius(t) * (.0985 if "core" in form else .1),) * 3) for t in times], 3)
    step = .085
    keys = {f: ([], []) for f, _ in lines}
    for i in range(int((BOOM - FORM) / step)):
        t = FORM + i * step
        core, skin = f"qcore{i % 3 + 1}", f"qskin{i % 3 + 1}"
        k = .35 + .65 * ss(FORM, 2.2, t)
        for f, _ in lines:
            on = f in (core, skin)
            keys[f][0].append((t, k * (1 if "core" in f else .8) if on else 0))
            if on:
                keys[f][1].append((t, rnd.uniform(0, 6.28), rnd.uniform(0, 6.28), rnd.uniform(0, 6.28)))
    for f, o in lines:
        alpha(o, [(0, 0)] + keys[f][0] + [(BOOM, 0)], "CONSTANT")
        curve(o, "rotation_euler", keys[f][1], 3, "CONSTANT")
        seen_(o, FORM, BOOM)

    # ------------------------------------------------ Geometry Nodes: частицы вокруг сферы и поле сейсмических волн
    def nodes(name):
        g = bpy.data.node_groups.new(name, "GeometryNodeTree"); g.interface.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
        return g, g.nodes, g.links

    def host(name, k, g, material):
        me = bpy.data.meshes.new(name); me.materials.append(material); o = bpy.data.objects.new(name, me); C[k].objects.link(o)
        o.modifiers.new(name, "NODES").node_group = g
        return o

    def math_(N, L, op, a, b=None, c=None, clamp=False):
        n = N.new("ShaderNodeMath"); n.operation = op; n.use_clamp = clamp
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L.new(v, n.inputs[i])
        return n.outputs[0]
    g, N, L = nodes("QuakeMicroParticles")
    sp, dist, ico, inst, pos, noise, scale_, time, sp2, rand, setm, og = (N.new(x) for x in ("GeometryNodeMeshUVSphere", "GeometryNodeDistributePointsOnFaces", "GeometryNodeMeshIcoSphere", "GeometryNodeInstanceOnPoints", "GeometryNodeInputPosition", "ShaderNodeTexNoise", "ShaderNodeVectorMath", "GeometryNodeInputSceneTime", "GeometryNodeSetPosition", "FunctionNodeRandomValue", "GeometryNodeSetMaterial", "NodeGroupOutput"))
    sp.inputs["Radius"].default_value = 1; dist.inputs["Density"].default_value = 22
    ico.inputs["Radius"].default_value, ico.inputs["Subdivisions"].default_value = .016, 1
    noise.noise_dimensions = "4D"; noise.inputs["Scale"].default_value = 1.7
    L.new(time.outputs["Seconds"], noise.inputs["W"]); L.new(pos.outputs[0], noise.inputs["Vector"])
    scale_.operation = "SCALE"; L.new(pos.outputs[0], scale_.inputs[0]); L.new(math_(N, L, "MULTIPLY_ADD", noise.outputs[0], .55, -.2), scale_.inputs["Scale"])
    L.new(sp.outputs["Mesh"], dist.inputs["Mesh"]); L.new(dist.outputs["Points"], sp2.inputs["Geometry"]); L.new(scale_.outputs[0], sp2.inputs["Offset"])
    L.new(sp2.outputs[0], inst.inputs["Points"]); L.new(ico.outputs["Mesh"], inst.inputs["Instance"])
    rand.data_type = "FLOAT"; L.new(rand.outputs[0], inst.inputs["Scale"])
    setm.inputs["Material"].default_value = CRACK2
    L.new(inst.outputs[0], setm.inputs["Geometry"]); L.new(setm.outputs[0], og.inputs[0])
    o = host("MicroParticles", 2, g, CRACK2); o.parent = orb
    curve(o, "scale", [(t, *(radius(t) * 1.04,) * 3) for t in times], 3)
    alpha(o, [(0, 0), (.3, 0), (1.2, .9), (BOOM - .01, .9), (BOOM, 0)]); seen_(o, .3, BOOM)

    # та же формула, что у плит: затухающая синусоида от расстояния и скорости волны, сложенная из трёх импульсов
    g, N, L = nodes("SeismicField")
    grid, pos, sep, time, setp, comb, setm, og, ln, sh = (N.new(x) for x in ("GeometryNodeMeshGrid", "GeometryNodeInputPosition", "ShaderNodeSeparateXYZ", "GeometryNodeInputSceneTime", "GeometryNodeSetPosition", "ShaderNodeCombineXYZ", "GeometryNodeSetMaterial", "NodeGroupOutput", "ShaderNodeVectorMath", "GeometryNodeSetShadeSmooth"))
    grid.inputs["Size X"].default_value = grid.inputs["Size Y"].default_value = 460; grid.inputs["Vertices X"].default_value = grid.inputs["Vertices Y"].default_value = 230
    ln.operation = "LENGTH"; L.new(pos.outputs[0], ln.inputs[0]); r = ln.outputs["Value"]
    total = None
    for p in PULSE:
        lt = math_(N, L, "SUBTRACT", math_(N, L, "SUBTRACT", time.outputs["Seconds"], BOOM + p["at"] + 1 / FPS), math_(N, L, "DIVIDE", r, p["speed"]))
        live = math_(N, L, "GREATER_THAN", lt, 0)
        wave = math_(N, L, "MULTIPLY", math_(N, L, "EXPONENT", math_(N, L, "MULTIPLY", lt, -3.6)), math_(N, L, "SINE", math_(N, L, "MULTIPLY", lt, 7.2)))
        reach = math_(N, L, "SUBTRACT", 1, math_(N, L, "DIVIDE", r, p["radius"]), None, True)
        h = math_(N, L, "MULTIPLY", math_(N, L, "MULTIPLY", wave, reach), math_(N, L, "MULTIPLY", live, p["lift"] * 1.5))
        total = h if total is None else math_(N, L, "ADD", total, h)
    L.new(total, comb.inputs["Z"]); L.new(grid.outputs["Mesh"], setp.inputs["Geometry"]); L.new(comb.outputs[0], setp.inputs["Offset"])
    setm.inputs["Material"].default_value = PLAIN
    L.new(setp.outputs[0], sh.inputs[0]); L.new(sh.outputs[0], setm.inputs["Geometry"]); L.new(setm.outputs[0], og.inputs[0])
    o = host("SeismicField_Depth", 8, g, ROCK); o.location = EPI + Vector((0, 0, -10.5)); setm.inputs["Material"].default_value = ROCK

    # ------------------------------------------------ 03 раскол пространства
    Rw = F_WEB / 10
    turn_ = Matrix.Rotation(rnd.uniform(0, 6), 4, "Y")
    for i, (form, late, m) in enumerate((("qAa1", 0, CRACK), ("qAb1", .03, CRACK2), ("qAa2", .05, CRACK), ("qAb2", .09, CRACK2), ("qAa3", .12, CRACK2))):
        o, _ = obj(form, f"SpaceCrack_{form}", 3, m); o.matrix_world = Matrix.Translation(hit_at) @ turn_
        a = HIT + late
        curve(o, "scale", [(a, .01, .01, .01), (a + .07, Rw * 1.08, Rw * 1.08, Rw * 1.08), (a + .16, Rw, Rw, Rw), (4.5, Rw * 1.07, Rw * 1.07, Rw * 1.07)], 3)
        alpha(o, [(a, 1), (3.5 + .1 * (5 - i), 1), (4.0 + .1 * (5 - i), 0)]); seen_(o, a, 4.5)
    o, _ = obj("qglint", "SpaceGlint", 3, PANE2); o.matrix_world = Matrix.Translation(hit_at) @ turn_  # блики на стекле
    curve(o, "scale", [(HIT + .08, .01, .01, .01), (HIT + .14, Rw, Rw, Rw)], 3); alpha(o, [(HIT + .08, 1), (HIT + .5, .7), (3.45, .6), (3.6, 0)]); seen_(o, HIT + .08, 3.6)
    for i in range(len(F.PANES)):
        o, c = obj(f"qpane{i + 1}", f"SpacePane_{i + 1}", 3, PANE2 if i % 4 == 1 else PANE, mid=True)
        o.rotation_mode = "QUATERNION"
        base = (turn_ @ c) * Rw; far = base.length / F_WEB; a = HIT + .04 + .14 * far
        slip = Vector([rnd.uniform(-.34, .34) for _ in range(3)]); tilt = Euler([rnd.uniform(-.17, .17) for _ in range(3)]).to_quaternion() @ turn_.to_quaternion()
        fall, go, spin = 3.5 + .28 * far, rnd.uniform(.25, 1), Vector([rnd.uniform(-1, 1) for _ in range(3)]).normalized()
        loc, rot = [], []
        for t in np.arange(a, 4.8, 1 / 40):
            u = max(0, t - fall)
            shiver = .09 * math.sin(t * 47 + i * 9) * ss(a, a + .1, t)
            p = hit_at + base + slip * (ss(a, a + .12, t) + .5 * ss(a, fall, t)) + Vector((shiver, 0, shiver)) + (base.normalized() * 9 + Vector((0, -46 * go, 0))) * u + Vector((0, 0, -24 * u * u))
            loc.append((t, *p)); rot.append((t, *(Quaternion(spin, 4.2 * u) @ tilt)))
        curve(o, "location", loc, 3, "LINEAR"); curve(o, "rotation_quaternion", rot, 4, "LINEAR")
        curve(o, "scale", [(a, .01, .01, .01), (a + .06, Rw, Rw, Rw), (fall, Rw, Rw, Rw), (4.7, Rw * .5, Rw * .5, Rw * .5)], 3)
        alpha(o, [(a, .9), (fall, .8), (fall + .9, 0)]); seen_(o, a, min(4.8, fall + .9))

    # ------------------------------------------------ 05 кольца давления
    def ring(name, at, normal, t0, life, r0, r1, w, k=5, m=PRESS, a0=.8):
        import bmesh
        me = bpy.data.meshes.get("UnitRing")
        if not me:
            bpy.ops.mesh.primitive_torus_add(major_radius=1, minor_radius=.02, major_segments=128, minor_segments=8)
            t_ = bpy.context.object; me = t_.data; me.name = "UnitRing"; bpy.data.objects.remove(t_); me.materials.append(None)
        o = bpy.data.objects.new(name, me); C[k].objects.link(o); o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = m
        o.location = at; o.rotation_euler = normal.to_track_quat("Z", "Y").to_euler()
        curve(o, "scale", [(t0 + life * q / 8, *(r0 + (r1 - r0) * (1 - (1 - q / 8) ** 2),) * 2, w * 50 * (1 - q / 8) + .01) for q in range(9)], 3)
        alpha(o, [(t0, a0), (t0 + life, 0)]); seen_(o, t0, t0 + life)
    way = Vector((0, -1, 0))
    for i in range(3):
        ring(f"PunchRing_{i}", hit_at, way, HIT + .03 * i, .45, 1, 20 - 5 * i, .4 - .1 * i)
    for i in range(16):
        q = (i + .5) / 16; ring(f"WakeRing_{i}", rel_at.lerp(goal, q), way, REL + (BOOM - REL) * q, .4, ORB * .9, ORB * 1.9, .12, a0=.45)
    for i, (a, b) in enumerate(((75, 1.4), (55, .7))):
        ring(f"BlastRing_{i}", EPI + Vector((0, 0, 1)), Vector((0, 0, 1)), BOOM + .05 * i, .7, 3, a, b, 6, CRACK2)

    # ------------------------------------------------ 06 взрыв давления
    heart = EPI + Vector((0, 0, BLAST * .1))
    shell_r = lambda t: BLAST * (.06 + .94 * (1 - math.exp(-t * 17))) * (1 + .1 * max(0, t - .15))
    ts = [*np.arange(0, .3, .012), *np.arange(.3, 1.5, .06)]
    o = ball("Blast_Shell", 6, DOME); o.location = heart
    curve(o, "scale", [(BOOM + t, *(shell_r(t),) * 3) for t in ts], 3); alpha(o, [(BOOM, 1), (BOOM + .4, .9), (BOOM + .85, 0)]); seen_(o, BOOM, BOOM + .85)
    o = ball("Blast_PressureShell", 5, OUTER); o.location = heart
    curve(o, "scale", [(BOOM + t, *(BLAST * 1.5 * (1 - math.exp(-t * 7.5)) + .5,) * 3) for t in ts], 3); alpha(o, [(BOOM, 1), (BOOM + .25, .8), (BOOM + .8, 0)]); seen_(o, BOOM, BOOM + .8)
    for form, m, a, b, big in (("qnet1", CRACK, .42, .7, 1), ("qnet2", CRACK2, .55, 1.0, 1.006)):
        o, _ = obj(form, f"Blast_{form}", 6, m); o.location, o.rotation_euler = heart, (.1, .2, 1.1 if form == "qnet1" else 2.2)
        curve(o, "scale", [(BOOM + t, *(shell_r(t) * big / 10,) * 3) for t in ts], 3); alpha(o, [(BOOM, 1), (BOOM + a, 1), (BOOM + b, 0)]); seen_(o, BOOM, BOOM + b)
    for i, k in enumerate((1, 1.35, .72)):
        o, _ = obj(f"qcore{i + 1}", f"Blast_RadialCrack_{i}", 6, CRACK if i == 0 else CRACK2); o.location, o.rotation_euler = heart, [rnd.uniform(0, 6) for _ in range(3)]
        curve(o, "scale", [(BOOM + t, *(BLAST * k * (.1 + .9 * (1 - math.exp(-t * 30))) * (1 + .22 * t) / 10,) * 3) for t in ts], 3); alpha(o, [(BOOM, 1), (BOOM + .2, 1), (BOOM + .62, 0)]); seen_(o, BOOM, BOOM + .62)
    for t3 in range(3):
        for i in range(F.SHELLS):
            o, c = obj(f"qshell{i + 1}", f"Blast_Fragment_{t3}_{i}", 6, PANE2 if i % 3 == 0 else PANE, mid=True)
            spin = Matrix.Rotation(t3 * math.tau / 3 + 1.1, 3, "Z"); mid = spin @ c; late, axis = rnd.uniform(0, .28), Vector([rnd.uniform(-1, 1) for _ in range(3)]).normalized()
            o.rotation_mode = "QUATERNION"; loc, rot, big = [], [], []
            for t in np.arange(0, 1.9, 1 / 30):
                u = max(0, t - .46 - late)
                loc.append((BOOM + t, *(heart + mid * (shell_r(t) / 10) + mid.normalized() * 26 * u + Vector((0, 0, -24 * u * u)))))
                rot.append((BOOM + t, *(Quaternion(axis, 2.4 * u) @ spin.to_quaternion()))); big.append((BOOM + t, *(shell_r(t) / 10 * (1 - .35 * ss(.1, 1, u)),) * 3))
            curve(o, "location", loc, 3, "LINEAR"); curve(o, "rotation_quaternion", rot, 4, "LINEAR"); curve(o, "scale", big, 3, "LINEAR")
            alpha(o, [(BOOM, 0), (BOOM + .1, .35), (BOOM + .5, .6), (BOOM + 1.5 + late, 0)]); seen_(o, BOOM, BOOM + 1.5 + late)

    # ------------------------------------------------ 07 фронты трёх волн
    for i, p in enumerate(PULSE):
        for j in range(5):
            o, _ = obj("qband", f"Pulse{i + 1}_Pressure_{j}", 7, PRESS)
            o.location, o.rotation_euler = EPI + Vector((0, 0, .2)), (0, 0, j * 1.3)
            life = min(p["radius"] / p["speed"], 10 - BOOM - p["at"]); tall = (4 + 3.4 * (i + 1)) * ((j + 1) / 5) ** 1.3
            curve(o, "scale", [(BOOM + p["at"] + life * q / 12, *(max(.05, p["speed"] * life * q / 12 - .5 * j) / 10,) * 2, tall * ss(0, .15, life * q / 12) + .01) for q in range(13)], 3, "LINEAR")
            a = .2 + .03 * i; alpha(o, [(BOOM + p["at"], a), (BOOM + p["at"] + life * .55, a), (BOOM + p["at"] + p["radius"] / p["speed"], 0)]); seen_(o, BOOM + p["at"], min(10, BOOM + p["at"] + life) + .01)

    # ------------------------------------------------ 08 земля: плиты Вороного по формуле из client/Seismic/Ground
    import bmesh
    bm = bmesh.new()  # равнина вокруг: кольцо с дырой под плиты
    a = [bm.verts.new((math.cos(q / 96 * math.tau) * 142, math.sin(q / 96 * math.tau) * 142, -.06)) for q in range(96)]
    b = [bm.verts.new((math.cos(q / 96 * math.tau) * 1500, math.sin(q / 96 * math.tau) * 1500, -.06)) for q in range(96)]
    for q in range(96):
        bm.faces.new((a[q], b[q], b[(q + 1) % 96], a[(q + 1) % 96]))
    me = bpy.data.meshes.new("Plain"); bm.to_mesh(me); bm.free(); me.materials.append(PLAIN)
    me.color_attributes.new("Col", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.ones(len(me.vertices) * 4))
    o = bpy.data.objects.new("Plain", me); C[8].objects.link(o); o.location = EPI
    # целая земля поверх плит: там, куда волна ещё не дошла, трещин нет. Дыра в ней растёт вместе с первой волной
    m, N, L = mat("Ground_Intact")
    src = PLAIN.node_tree; PLAIN_COPY = PLAIN.copy(); PLAIN_COPY.name = "Ground_Intact"; bpy.data.materials.remove(m)
    N, L = PLAIN_COPY.node_tree.nodes, PLAIN_COPY.node_tree.links
    out_ = next(x for x in N if x.type == "OUTPUT_MATERIAL"); body = out_.inputs[0].links[0].from_socket
    geo, far_, cut, edge_, mix, tr = N.new("ShaderNodeNewGeometry"), N.new("ShaderNodeVectorMath"), N.new("ShaderNodeMath"), N.new("ShaderNodeValue"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeBsdfTransparent")
    far_.operation, cut.operation = "DISTANCE", "GREATER_THAN"; far_.inputs[1].default_value = EPI
    L.new(geo.outputs["Position"], far_.inputs[0]); L.new(far_.outputs["Value"], cut.inputs[0]); L.new(edge_.outputs[0], cut.inputs[1]); L.new(cut.outputs[0], mix.inputs[0]); L.new(tr.outputs[0], mix.inputs[1]); L.new(body, mix.inputs[2]); L.new(mix.outputs[0], out_.inputs[0])
    for t, v_ in ((0, 0), (BOOM, 0), (BOOM + .18, 44), (BOOM + PULSE[0]["at"] + .34, 44), (BOOM + PULSE[0]["at"] + .8, 100), (BOOM + PULSE[1]["at"] + .69, 100), (BOOM + PULSE[1]["at"] + 1.04, 152)):
        edge_.outputs[0].default_value = v_; edge_.outputs[0].keyframe_insert("default_value", frame=round(frame(t)))
    for fc in curves(PLAIN_COPY.node_tree.animation_data.action):
        for p in fc.keyframe_points:
            p.interpolation = "LINEAR"
    bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, radius=150, segments=96)
    me = bpy.data.meshes.new("Ground_Intact"); bm.to_mesh(me); bm.free(); me.materials.append(PLAIN_COPY)
    me.color_attributes.new("Col", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.ones(len(me.vertices) * 4))
    o = bpy.data.objects.new("Ground_Intact", me); C[8].objects.link(o); o.location = EPI + Vector((0, 0, .03))
    hash_ = lambda n, k: (lambda v: v - math.floor(v))(math.sin(n * 127.1 + k * 311.7) * 43758.5453)
    R = 27.5

    def pose(r, w, n, t, lo, hi):
        y = tilt = push = side = roll = 0
        for i in range(lo, hi + 1):
            p = PULSE[i - 1]; lt = t - p["at"] - r / p["speed"]
            if lt < -.1 or r > p["radius"]:
                continue
            n1, n2, n3 = hash_(n, i), hash_(n, i + 10), hash_(n, i + 20)
            reach, mass = 1 - ss(p["radius"] * .62, p["radius"], r), max(.6, min(1.1, 1.15 - w / 46))
            A = p["lift"] * reach * mass * (.6 + .6 * n1); T = math.radians(p["tilt"][0] + (p["tilt"][1] - p["tilt"][0]) * n2) * reach * mass
            if lt < 0:
                y -= .07 * A * ss(-.1, 0, lt); continue
            y += A * (1.5 * math.exp(-3.6 * lt) * math.sin(7.2 * lt) - .07 * math.exp(-20 * lt))
            tilt += T * (1.15 * math.exp(-3 * lt) * math.sin(8 * lt + .5) - .55 * math.exp(-16 * lt))
            rest, kind = ss(.05, .5, lt), hash_(n, i + 30)
            if kind < .16 and i > 1:
                y -= rest * 4.6 * reach; roll += rest * T * .5 * (n3 - .5)
            elif kind > .84 and i > 1 and w < 15:
                y += rest * reach * w * .34; tilt += rest * reach * (.75 + .4 * n3)
            else:
                y += rest * A * (n3 - .3) * .34; tilt += rest * T * (n3 - .42) * .75; roll += rest * T * (n1 - .5) * .7
            g_ = (p["gap"][0] + (p["gap"][1] - p["gap"][0]) * n1) * reach * rest
            push += g_ * (.25 + .75 * n2); side += g_ * (n3 - .5) * 1.5
        return y, tilt, push, side, roll

    def crater(r, t, n):
        lt = t - r / 240
        if lt <= 0 or r > R * 1.6:
            return 0, 0, 0
        k, bump = ss(0, .14, lt), math.exp(-5 * lt) * math.sin(9 * lt)
        down, rim = 1 - ss(R * .45, R * .95, r), math.exp(-((r - R * 1.08) / (R * .26)) ** 2)
        return -down * 4.4 * k + rim * (4.6 + 2.5 * hash_(n, 5)) * (k + .9 * bump) + (1 - down) * 2.2 * bump * (1 - ss(R, R * 1.6, r)), rim * (.42 + .3 * hash_(n, 6)) * k - down * .3 * (hash_(n, 7) - .3) * k, rim * 2.5 * k
    groups, units = {}, []
    for t3 in range(3):
        spin = Matrix.Rotation(-t3 * math.tau / 3, 3, "Z")
        for i, p in enumerate(F.PLATES):
            mid = spin @ Vector((-p[0], p[1], 0)); units.append((i, t3, mid, p)); groups.setdefault(p[4] + t3 * 1000, []).append((mid, p[2]))
    up = Vector((0, 0, 1))
    for i, t3, mid, p in units:
        o, c = obj(f"qplate{i + 1}", f"Plate_{t3}_{i + 1}", 8, ROCK, 10, mid=True)
        spin = Matrix.Rotation(-t3 * math.tau / 3, 3, "Z"); home = spin @ (c * 10)
        mates = groups[p[4] + t3 * 1000]; gm = sum((m for m, _ in mates), Vector()) / len(mates); gw = max(w for _, w in mates) * 2 * len(mates) ** .6
        gr = gm.length; go = gm.normalized() if gr > .5 else Vector((1, 0, 0)); d = mid.normalized(); r, n, seed = mid.length, i * 3 + t3 + 40, gm.x * 3.1 + gm.y * 1.7
        gs, ds = go.cross(up), d.cross(up)
        o.rotation_mode = "QUATERNION"; loc, rot, born = [(0, *(EPI + home))], [(0, *spin.to_quaternion())], BOOM + (r / 240 if r < R * 1.6 else PULSE[0]["at"] + r / PULSE[0]["speed"] if r < 100 else PULSE[1]["at"] + r / PULSE[1]["speed"]) - .12
        for t in np.arange(max(BOOM, born), 10.001, 1 / 40):
            u = t - BOOM
            y1, a1, o1, s1, r1 = pose(gr, gw, seed, u, 1, 2); y2, a2, o2, s2, r2 = pose(r, p[2] * 2, n, u, 3, 3); yc, ac, oc = crater(r, u, n)
            hum = .16 * math.sin(u * (17 + 9 * hash_(n, 51)) + n) if u > 4 else 0
            whole = Matrix.Translation(gm + go * o1 + gs * s1 + up * (y1 + yc + hum)) @ Matrix.Rotation(a1, 4, gs) @ Matrix.Rotation(r1, 4, go) @ Matrix.Translation(-gm)
            own = Matrix.Translation(mid + d * (o2 + oc) + ds * s2 + up * y2) @ Matrix.Rotation(a2 + ac, 4, ds) @ Matrix.Rotation(r2, 4, d) @ Matrix.Translation(-mid)
            M = Matrix.Translation(EPI) @ whole @ own @ Matrix.Translation(home) @ spin.to_4x4()
            loc.append((t, *M.translation)); rot.append((t, *M.to_quaternion()))
        curve(o, "location", loc, 3, "LINEAR"); curve(o, "rotation_quaternion", rot, 4, "LINEAR")
        o.scale = (10, 10, 10)

    # ------------------------------------------------ 09 глыбы: Rigid Body, разгон задан движением до отрыва
    bpy.ops.rigidbody.world_add(); W = S.rigidbody_world
    W.collection = bpy.data.collections.new("RigidBodyWorld"); W.substeps_per_frame, W.solver_iterations = 4, 10
    S.gravity = (0, 0, -78)
    W.point_cache.frame_start, W.point_cache.frame_end = round(frame(BOOM)) - 24, END
    floor = ball("Debris_Floor", 9, PLAIN); bpy.data.objects.remove(floor)
    bpy.ops.mesh.primitive_plane_add(size=900, location=EPI + Vector((0, 0, -1.5))); floor = move(bpy.context.object, 9); floor.name = "Debris_Floor"; floor.hide_render = True
    bpy.context.view_layer.objects.active = floor; bpy.ops.rigidbody.object_add(type="PASSIVE"); floor.rigid_body.collision_shape, floor.rigid_body.friction, floor.rigid_body.restitution = "BOX", .9, .15
    rocks = []
    for i in range(84):
        size = rnd.uniform(6, 11) if i < 10 else rnd.uniform(2.5, 6) if i < 34 else rnd.uniform(.8, 2.4)
        o, _ = obj(f"qrock{i % 6 + 1}", f"Rock_{i}", 9, ROCK, size, mid=True)
        # Rig Body не любит масштаб: вшиваем его в сетку
        o.data = o.data.copy(); o.data.transform(Matrix.Scale(size, 4)); o.scale = (1, 1, 1)
        if i < 60:
            t0, a, far = BOOM, rnd.uniform(0, 6.283), R * rnd.uniform(.2, .95); v = Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(18, 66) + up * rnd.uniform(44, 88)
        else:
            k = rnd.choice((1, 2, 2)); far = rnd.uniform(18, 105); t0, a = BOOM + PULSE[k]["at"] + far / PULSE[k]["speed"], rnd.uniform(0, 6.283); v = Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(4, 16) + up * rnd.uniform(22, 50)
        at = EPI + Vector((math.cos(a), math.sin(a), 0)) * far + up * (size * .5)
        f0 = round(frame(t0))
        o.rotation_euler = [rnd.uniform(0, 6) for _ in range(3)]
        for f, p in ((f0 - 12, at - v * (12 / FPS)), (f0, at)):
            o.location = p; o.keyframe_insert("location", frame=f); o.keyframe_insert("rotation_euler", frame=f); o.rotation_euler[i % 3] += .28
        for fc in curves(o.animation_data.action):
            for p in fc.keyframe_points:
                p.interpolation = "LINEAR"
        bpy.context.view_layer.objects.active = o; bpy.ops.rigidbody.object_add(type="ACTIVE"); rb = o.rigid_body
        rb.mass, rb.collision_shape, rb.friction, rb.restitution = max(1, size ** 3 * .4), "CONVEX_HULL", .8, .22
        rb.kinematic = True; rb.keyframe_insert("kinematic", frame=f0 - 12); rb.keyframe_insert("kinematic", frame=f0); rb.kinematic = False; rb.keyframe_insert("kinematic", frame=f0 + 1)
        for c in range(20):
            rb.collision_collections[c] = c == i % 20
        floor.rigid_body.collision_collections = [True] * 20
        rocks.append((o, t0))
    tracks = {o.name: [] for o, _ in rocks}
    for f in range(W.point_cache.frame_start, END + 1):  # считаем физику и тут же пишем её в ключи: в файле не нужен кэш
        S.frame_set(f)
        if f % 4 == 1:
            dg = bpy.context.evaluated_depsgraph_get()
            for o, t0 in rocks:
                if f >= frame(t0) - 2:
                    M = o.evaluated_get(dg).matrix_world; tracks[o.name].append(((f - 1) / FPS, *M.translation, *M.to_quaternion()))
    still = 0
    for o, t0 in rocks:
        bpy.context.view_layer.objects.active = o
        for x in bpy.context.selected_objects:
            x.select_set(False)
        o.select_set(True); bpy.ops.rigidbody.objects_remove(); o.animation_data_clear()
        rows = tracks[o.name]
        o.rotation_mode = "QUATERNION"
        for a, b in zip(rows, rows[1:]):
            if sum(x * y for x, y in zip(a[4:], b[4:])) < 0:
                rows[rows.index(b)] = (*b[:4], *(-x for x in b[4:]))
        curve(o, "location", [r_[:4] for r_ in rows], 3, "LINEAR"); curve(o, "rotation_quaternion", [(r_[0], *r_[4:]) for r_ in rows], 4, "LINEAR")
        seen_(o, t0, 10.1); still += max(r_[3] for r_ in rows) > 6
    bpy.data.objects.remove(floor); bpy.ops.rigidbody.world_remove()
    print("глыб в воздухе:", still, "из", len(rocks))

    # ------------------------------------------------ 10 пыль: объёмы с процедурной плотностью
    m, N, L = mat("DustVolume")
    o_, v, n, ramp, tc, grad, mul, info, mp = (N.new(x) for x in ("ShaderNodeOutputMaterial", "ShaderNodeVolumePrincipled", "ShaderNodeTexNoise", "ShaderNodeMapRange", "ShaderNodeTexCoord", "ShaderNodeTexGradient", "ShaderNodeMath", "ShaderNodeObjectInfo", "ShaderNodeMath"))
    v.inputs["Color"].default_value, v.inputs["Anisotropy"].default_value = lin("C9BFAE"), .2
    n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = 2.1, 5
    grad.gradient_type = "SPHERICAL"; ramp.inputs["From Min"].default_value, ramp.inputs["From Max"].default_value = .42, .72
    L.new(tc.outputs["Object"], n.inputs["Vector"]); L.new(tc.outputs["Object"], grad.inputs["Vector"]); L.new(n.outputs[0], ramp.inputs["Value"])
    mul.operation = mp.operation = "MULTIPLY"; L.new(ramp.outputs[0], mul.inputs[0]); L.new(grad.outputs[1], mul.inputs[1]); L.new(mul.outputs[0], mp.inputs[0]); L.new(info.outputs["Alpha"], mp.inputs[1]); L.new(mp.outputs[0], v.inputs["Density"]); L.new(v.outputs[0], o_.inputs["Volume"])
    DUST = m
    puffs = [(BOOM + .04, R * .9, i / 12 * math.tau, 17, 20, 1.9) for i in range(12)] + [(BOOM + PULSE[k]["at"] + far / PULSE[k]["speed"], far, a_ / 9 * math.tau + k, 11 + 3 * k, 9, 1.3) for k in range(3) for far in (46,) for a_ in range(9)]
    for i, (t0, far, a, size, drift, life) in enumerate(puffs):
        o = ball(f"Dust_{i}", 10, DUST); d = Vector((math.cos(a), math.sin(a), 0)); life = min(life, 10.05 - t0)
        if life < .2:
            bpy.data.objects.remove(o); continue
        o.rotation_euler = (0, 0, a * 3)
        curve(o, "location", [(t0, *(EPI + d * far + up)), (t0 + life, *(EPI + d * (far + drift) + up * size * .5))], 3)
        curve(o, "scale", [(t0, 1, 1, 1), (t0 + life * .35, size * .8, size * .8, size * .55), (t0 + life, size * 1.2, size * 1.2, size * .9)], 3)
        alpha(o, [(t0, 0), (t0 + .12, .42), (t0 + life * .5, .24), (t0 + life, 0)]); seen_(o, t0, t0 + life)

    # ------------------------------------------------ 11 воздух, 13 свет, 12 камера
    w = S.world; w.use_nodes = True; N, L = w.node_tree.nodes, w.node_tree.links; N.clear()
    o_, bg, ramp, tc, sep = (N.new(x) for x in ("ShaderNodeOutputWorld", "ShaderNodeBackground", "ShaderNodeValToRGB", "ShaderNodeTexCoord", "ShaderNodeSeparateXYZ"))
    c = ramp.color_ramp; c.elements[0].position, c.elements[0].color = .0, lin("A9B7BC"); c.elements[1].position, c.elements[1].color = .55, lin("3F5564")
    L.new(tc.outputs["Generated"], sep.inputs[0]); L.new(sep.outputs["Z"], ramp.inputs[0]); L.new(ramp.outputs[0], bg.inputs[0]); L.new(bg.outputs[0], o_.inputs[0])
    dark = [(0, .62), (.8, .36), (BOOM, .34), (BOOM + 1.7, .62), (10, .68)]
    for t, v_ in dark:
        bg.inputs[1].default_value = v_; bg.inputs[1].keyframe_insert("default_value", frame=round(frame(t)))

    def lamp(name, kind, at, rows, size=1, color=ICE):
        l = bpy.data.lights.new(name, kind); o = bpy.data.objects.new(name, l); C[13].objects.link(o); o.location = at; l.color = color[:3]
        if kind == "POINT":
            l.shadow_soft_size = size
        o.visible_camera = o.visible_glossy = o.visible_transmission = False  # светит, но сама лампа в шаре не видна
        for t, e in rows:
            l.energy = e; l.keyframe_insert("energy", frame=max(1, round(frame(t))))
        return o
    sun = lamp("Sun", "SUN", (0, 0, 50), [(0, 2.6), (.8, 1.1), (BOOM, 1.0), (BOOM + 1.7, 2.4), (10, 2.8)], color=WARM); sun.rotation_euler = (.75, .5, .6); sun.data.angle = .02
    o = lamp("Orb_Light", "POINT", (0, 0, 0), [(0, 0), (FORM, 0), (2.2, 900), (HIT - .01, 1300), (HIT, 9000), (HIT + .3, 2600), (REL, 4200), (BOOM - .01, 4200), (BOOM, 0)], 2); o.parent = orb
    lamp("Blast_Flash", "POINT", heart + up * 6, [(BOOM - .01, 0), (BOOM, 1.1e6), (BOOM + .04, 1.5e6), (BOOM + .18, 4e5), (BOOM + .45, 9e4), (BOOM + 1, 0)], 7)
    lamp("Blast_WarmGlints", "POINT", heart + up * 2, [(BOOM + .15, 0), (BOOM + .2, 1.6e5), (BOOM + .26, 4e4), (BOOM + .32, 1.4e5), (BOOM + .5, 0)], 4, WARM)
    for i, p in enumerate(PULSE):
        lamp(f"Pulse{i + 1}_Light", "POINT", EPI + up * 12, [(BOOM + p["at"] - .01, 0), (BOOM + p["at"] + .05, 3e4 * (i + 1)), (BOOM + p["at"] + .6, 0)], 8)
    cam = next(o for o in bpy.data.objects if o.type == "CAMERA"); move(cam, 12); cam.name = "CinematicCamera"; cam.data.type, cam.data.clip_end, cam.data.sensor_fit, cam.data.sensor_height = "PERSP", 4000, "VERTICAL", 24
    cam.parent = None; cam.animation_data_clear(); cam.rotation_mode = "QUATERNION"; S.camera = cam
    text = (HERE.parent / "film.luau").read_text(); text = text[text.index("local CAM = {"):text.index("return function(E, o)")].replace("-FAR + 4", str(-FAR + 4)).replace("-FAR", str(-FAR))
    import re
    CAM = [[float(x) for x in q.split(",")] for q in re.findall(r"\{ ([-\d., ]+) \}", text)]
    from scipy.interpolate import PchipInterpolator
    path = PchipInterpolator([q[0] for q in CAM], [q[1:] for q in CAM])
    noise_ = lambda t, j: math.sin(t * 37 + j * 2.1) * .5 + math.sin(t * 61 + j * 4.7) * .3 + math.sin(t * 23 + j) * .4
    shakes = [(HIT, .22, .35), (REL, .10, .3), (BOOM + .28, 1.5, 1.0)] + [(BOOM + p["at"] + 92 / p["speed"], k, .9 + .3 * i) for i, (p, k) in enumerate(zip(PULSE, (.55, .95, 1.5)))]
    loc, rot, lens = [], [], []
    for t in np.arange(0, 10.001, 1 / 60):  # толчок приходит в камеру тогда, когда до неё дошла волна
        v = path(min(t, 10)); k = sum(s_ * (1 - (t - a) / l_) ** 2 for a, s_, l_ in shakes if a <= t < a + l_) + .03 * ss(1, 2.4, t) * (t < HIT)
        at = Vector((-v[0], v[2], v[1])) + Vector((noise_(t, 1), noise_(t, 2), noise_(t, 3))) * .55 * k
        look = Vector((-v[3], v[5], v[4])) + Vector((noise_(t, 4), 0, noise_(t, 5))) * .5 * k
        q = (look - at).to_track_quat("-Z", "Y") @ Quaternion((0, 0, 1), .012 * k * noise_(t, 6))
        if rot and sum(a * b for a, b in zip(rot[-1][1:], q)) < 0:
            q.negate()
        loc.append((t, *at)); rot.append((t, *q)); lens.append((t, 12 / math.tan(math.radians(v[6]) / 2)))
    curve(cam, "location", loc, 3, "LINEAR"); curve(cam, "rotation_quaternion", rot, 4, "LINEAR")
    curve(cam.data, "lens", lens, 1, "LINEAR")

    # ------------------------------------------------ рендер: Cycles, размытие движения, свечение в композиторе
    S.render.engine = "CYCLES"; Y = S.cycles
    Y.samples, Y.use_denoising, Y.max_bounces, Y.transparent_max_bounces, Y.transmission_bounces, Y.volume_bounces, Y.diffuse_bounces, Y.glossy_bounces = 256, True, 8, 24, 6, 0, 2, 2
    Y.sample_clamp_indirect = 6
    S.render.use_motion_blur, S.render.motion_blur_shutter = True, 5  # выдержка в кадрах: половина кадра ролика на 24 к/с
    S.view_settings.view_transform, S.view_settings.look = "AgX", "AgX - Medium High Contrast"
    try:
        t = bpy.data.node_groups.new("Composite", "CompositorNodeTree"); S.compositing_node_group = t
        t.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl, gl, og = t.nodes.new("CompositorNodeRLayers"), t.nodes.new("CompositorNodeGlare"), t.nodes.new("NodeGroupOutput")
        for k, v_ in (("Type", "Bloom"), ("Threshold", 1.2), ("Strength", .55), ("Size", .55)):
            if k in gl.inputs:
                gl.inputs[k].default_value = v_
        t.links.new(rl.outputs["Image"], gl.inputs["Image"]); t.links.new(gl.outputs["Image"], og.inputs[0])
    except Exception as e:
        print("композитор:", e)
    S.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "Seismic_Master.blend"), compress=True)
    print("сцена:", sum(len(c.objects) for c in C.values()), "объектов,", {c.name: len(c.objects) for c in C.values()})


F_WEB = 15 * math.sqrt(1.7 / 1.5) * 1.15


def draft(S, wide):
    S.render.resolution_x, S.render.resolution_y = wide, round(wide * 9 / 16)
    Y = S.cycles; Y.samples, Y.adaptive_threshold, Y.max_bounces, Y.transparent_max_bounces, Y.transmission_bounces, Y.diffuse_bounces, Y.glossy_bounces, Y.volume_step_rate = 14, .08, 3, 14, 3, 1, 1, 6
    if hasattr(S.render, "compositor_device"):
        S.render.compositor_device = "CPU"
    S.render.use_motion_blur = False; S.render.use_persistent_data = True; S.render.image_settings.file_format = "PNG"


if __name__ == "__main__":
    args = sys.argv[2:]
    if not args:
        build(); sys.exit()
    bpy.ops.wm.open_mainfile(filepath=str(out / "Seismic_Master.blend"))
    S = bpy.context.scene
    (out / "frames").mkdir(exist_ok=True)
    if args[0] == "--shot":
        draft(S, int(args[2]) if len(args) > 2 else 960); list_ = [int(x) for x in args[1].split(",")]
    else:
        a, b, step, wide = map(int, args[1:5]); draft(S, wide); list_ = range(a, b + 1, step)
    for f in list_:
        S.frame_set(f); S.render.filepath = str(out / f"frames/{f:04d}.png"); bpy.ops.render.render(write_still=True)
