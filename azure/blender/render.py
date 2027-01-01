#!/usr/bin/env python3
"""КАДРЫ: python render.py папка куда секунды|all [ширина] [сэмплов] [часть/частей]. Cycles на процессоре, свечение в Compositor, дым карточками (в Roblox его делают частицы)."""
import math, sys, time
from pathlib import Path
import bpy, numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import clock as T, ribbons
out, to, what = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), sys.argv[3]
wide, spp = int((sys.argv[4:] + [1280])[0]), int((sys.argv[5:] + [12])[0])
part, parts = map(int, (sys.argv[6:] + ["0/1"])[0].split("/"))
to.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(out / "AzureCataclysm_Development.blend"))
bpy.app.handlers.frame_change_post.clear()
S = bpy.context.scene
ribbons.setup(S)
C = np.load(out / "camera.npz"); L = np.load(out / "land.npz"); H = np.load(out / "hero.npz")
S.render.engine, S.cycles.samples, S.cycles.use_denoising, S.cycles.use_adaptive_sampling = "CYCLES", spp, True, True
S.cycles.adaptive_threshold, S.cycles.max_bounces, S.cycles.transparent_max_bounces, S.cycles.diffuse_bounces, S.cycles.glossy_bounces = .08, 3, 24, 1, 2
S.cycles.caustics_reflective = S.cycles.caustics_refractive = False
S.cycles.sample_clamp_indirect = 3
S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage, S.render.use_persistent_data = wide, wide * 9 // 16, 100, True
S.view_settings.view_transform, S.view_settings.look = "Standard", "None"
S.render.image_settings.file_format, S.render.compositor_device = "PNG", "CPU"
S.render.use_motion_blur, S.render.motion_blur_shutter = True, 2.2  # 9 мс: тело и камера смазываются, ленты уже нарисованы смазанными
if parts > 1:
    S.render.threads_mode, S.render.threads = "FIXED", max(1, 4 // parts)

# свечение
try:
    g = bpy.data.node_groups.new("Azure_Compositor", "CompositorNodeTree")
    S.compositing_node_group = g
    g.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    a, b, o = g.nodes.new("CompositorNodeRLayers"), g.nodes.new("CompositorNodeGlare"), g.nodes.new("NodeGroupOutput")
    for k, v in (("Type", "Bloom"), ("Threshold", 1.0), ("Smoothness", .2), ("Strength", .6), ("Size", .6), ("Tint", (.45, .78, 1, 1))):
        b.inputs[k].default_value = v
    g.links.new(a.outputs["Image"], b.inputs["Image"]); g.links.new(b.outputs["Image"], o.inputs[0])
except Exception as e:
    print("Compositor:", repr(e)); print([i.name for i in b.inputs])

# ------------------------------------------------ дым и пыль
R = np.random.default_rng(5)
HIT, BALL, BOOM = L["hit"], L["ball"], L["boom"]
PUFF = []  # t0, жизнь, место, скорость, торможение, размер от-до, плотность, светлота


def puffs(n, t0, spread, life, place, speed, drag, size, dense, tone):
    for _ in range(n):
        PUFF.append((t0 + R.random() * spread, R.uniform(*life), place(), speed(), drag, R.uniform(*size[:2]), R.uniform(*size[2:]), dense * R.uniform(.7, 1.15), tone * R.uniform(.75, 1.2), R.random() * 90, R.uniform(-.4, .4)))


def ringv(s, up):
    a = R.uniform(0, math.tau); return np.array([math.cos(a) * s, math.sin(a) * s, R.uniform(0, up)])


disk = lambda c, r: lambda: np.array(c, float) + np.array([*(R.normal(size=2) * r), .3])
puffs(7, 1.55, .05, (.5, .9), disk((0, .6, 0), .4), lambda: np.array([R.uniform(-3, 3), R.uniform(3, 9), R.uniform(.5, 2)]), 4, (.4, .7, 1.4, 2.4), .42, .9)
puffs(8, T.LAND, .04, (.5, .9), disk((-.3, -15.4, 0), .4), lambda: np.array([R.uniform(-4, 4), R.uniform(1, 8), R.uniform(.5, 2)]), 4, (.3, .6, 1.2, 2.2), .42, .9)
puffs(26, T.HIT + .03, .15, (.9, 1.9), disk(HIT, .9), lambda: ringv(R.uniform(5, 15), 6), 3.2, (.7, 1.3, 2.6, 4.4), .5, .8)
for p in T.PULSES:
    puffs(9, p, .1, (.7, 1.2), lambda: np.array([BALL[0], BALL[1], .4]) + ringv(4, 0), lambda: ringv(R.uniform(6, 11), 1), 3, (.8, 1.2, 2.4, 3.6), .3, .9)
puffs(24, 2.7, 2.2, (1, 1.8), lambda: np.array([BALL[0], BALL[1], .4]) + ringv(R.uniform(4, 8), 0), lambda: ringv(2, 1), 1, (.8, 1.2, 2, 3), .22, .9)
puffs(30, T.COLLAPSE, .1, (.8, 1.5), lambda: np.array([BOOM[0], BOOM[1], .4]) + ringv(6, 0), lambda: ringv(R.uniform(6, 14), 2), 3, (1, 1.6, 3, 5), .32, .7)


def wall():
    a, h = R.uniform(0, math.tau), R.uniform(.0, 1.0)
    r = 2 + 3 * R.random()
    return np.array([math.cos(a) * r, math.sin(a) * r, .6 + 5 * h])


WALLV = []
for _ in range(120):  # стена дыма после взрыва
    a = R.uniform(0, math.tau); h = R.uniform(0, 1) ** 1.3
    d = np.array([math.cos(a), math.sin(a), h * 1.25]); d /= np.linalg.norm(d)
    PUFF.append((T.BLAST + .02 + R.random() * .22, R.uniform(1.1, 2.3), BOOM + d * 1.5, d * R.uniform(16, 46), 2.7, R.uniform(1.2, 2.2), R.uniform(3.4, 6), .7, R.uniform(.55, 1.1), R.random() * 90, R.uniform(-.25, .25)))
puffs(34, 6.5, 2.2, (2.2, 3.4), lambda: np.array([R.uniform(-13, 13), R.uniform(-13, 2), .5]), lambda: np.array([R.uniform(-.6, .9), R.uniform(-.5, .5), R.uniform(.1, .6)]), .4, (1.6, 2.4, 3.2, 5), .26, .85)
PUFF.sort(key=lambda e: e[0])
m = bpy.data.materials.new("Smoke"); m.use_nodes = True
N, K = m.node_tree.nodes, m.node_tree.links; N.clear()
new = lambda t, **k: (lambda n: ([setattr(n, a, b) for a, b in k.items()], n)[1])(N.new(t))
uv, col = new("ShaderNodeUVMap"), new("ShaderNodeAttribute", attribute_name="puff")
sep, sc = new("ShaderNodeSeparateXYZ"), new("ShaderNodeSeparateColor")
K.new(uv.outputs[0], sep.inputs[0]); K.new(col.outputs["Color"], sc.inputs[0])
nz = new("ShaderNodeTexNoise", noise_dimensions="4D"); nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value, nz.inputs["Roughness"].default_value = 1.7, 5, .58
K.new(uv.outputs[0], nz.inputs["Vector"]); mw = new("ShaderNodeMath", operation="MULTIPLY"); mw.inputs[1].default_value = 90; K.new(sc.outputs[1], mw.inputs[0]); K.new(mw.outputs[0], nz.inputs["W"])
ln = new("ShaderNodeVectorMath", operation="LENGTH"); K.new(uv.outputs[0], ln.inputs[0])
ad = new("ShaderNodeMath", operation="MULTIPLY_ADD"); ad.inputs[1].default_value, ad.inputs[2].default_value = 1.9, -.95; K.new(nz.outputs[0], ad.inputs[0])  # шум рвёт край
sm = new("ShaderNodeMath", operation="ADD"); K.new(ln.outputs["Value"], sm.inputs[0]); K.new(ad.outputs[0], sm.inputs[1])
mr = new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP"); mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[3].default_value, mr.inputs[4].default_value = .3, .95, 1, 0; K.new(sm.outputs[0], mr.inputs[0])
al = new("ShaderNodeMath", operation="MULTIPLY"); K.new(mr.outputs[0], al.inputs[0]); K.new(sc.outputs[0], al.inputs[1])
sh = new("ShaderNodeMapRange"); sh.inputs[1].default_value, sh.inputs[2].default_value, sh.inputs[3].default_value, sh.inputs[4].default_value = -.9, .9, .35, 1.25
up = new("ShaderNodeMath", operation="ADD"); K.new(sep.outputs[1], up.inputs[0]); K.new(ad.outputs[0], up.inputs[1]); K.new(up.outputs[0], sh.inputs[0])
tn = new("ShaderNodeMath", operation="MULTIPLY"); K.new(sh.outputs[0], tn.inputs[0]); K.new(sc.outputs[2], tn.inputs[1])
mixc = new("ShaderNodeMix", data_type="RGBA"); mixc.inputs[6].default_value, mixc.inputs[7].default_value = (.0, .0, .0, 1), (.105, .135, .175, 1); K.new(tn.outputs[0], mixc.inputs[0])
df, tl, em = new("ShaderNodeBsdfDiffuse"), new("ShaderNodeBsdfTranslucent"), new("ShaderNodeEmission")
K.new(mixc.outputs[2], df.inputs[0]); K.new(mixc.outputs[2], tl.inputs[0]); K.new(mixc.outputs[2], em.inputs[0]); em.inputs[1].default_value = .42
a1, a2 = new("ShaderNodeAddShader"), new("ShaderNodeAddShader"); K.new(df.outputs[0], a1.inputs[0]); K.new(tl.outputs[0], a1.inputs[1]); K.new(a1.outputs[0], a2.inputs[0]); K.new(em.outputs[0], a2.inputs[1])
tr, mx, op = new("ShaderNodeBsdfTransparent"), new("ShaderNodeMixShader"), new("ShaderNodeOutputMaterial")
K.new(al.outputs[0], mx.inputs[0]); K.new(tr.outputs[0], mx.inputs[1]); K.new(a2.outputs[0], mx.inputs[2]); K.new(mx.outputs[0], op.inputs[0])
md = bpy.data.meshes.new("Smoke"); md.materials.append(m); mo = bpy.data.objects.new("Smoke", md); S.collection.objects.link(mo); mo.visible_shadow = mo.visible_diffuse = mo.visible_glossy = False


def smoke(t, eye, rot):
    from mathutils import Quaternion, Vector
    Rm = np.array(Quaternion(rot).to_matrix()); x0, y0 = Rm[:, 0], Rm[:, 1]
    v, c = [], []
    for t0, life, p, vel, drag, s0, s1, dense, tone, seed, spin in PUFF:
        u = t - t0
        if not 0 < u < life:
            continue
        k = u / life
        q = p + vel * (1 - math.exp(-drag * u)) / drag + np.array([0, 0, .35 * u])
        s = s0 + (s1 - s0) * (1 - (1 - k) ** 2.2)
        q[2] = max(q[2], s * .28)
        near = np.linalg.norm(q - eye)
        al_ = dense * min(1, k * 9) * (1 - k) ** 1.1 * min(1, max(0, (near - s * .8) / 3))
        if al_ < .01:
            continue
        a = seed + spin * u; X, Y = x0 * math.cos(a) + y0 * math.sin(a), y0 * math.cos(a) - x0 * math.sin(a)
        v += [q - X * s - Y * s, q + X * s - Y * s, q + X * s + Y * s, q - X * s + Y * s]; c += [(al_, (seed % 1), tone, 1)] * 4
    md.clear_geometry()
    if v:
        n = len(v)
        md.from_pydata([tuple(q) for q in v], [], [tuple(range(i, i + 4)) for i in range(0, n, 4)])
        md.attributes.new("puff", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.array(c, np.float32).ravel())
        md.uv_layers.new(name="UVMap").data.foreach_set("uv", np.tile([-1, -1, 1, -1, 1, 1, -1, 1], n // 4).astype(np.float32))
        md.update()


# только сами руны и обод клинка светятся янтарём: облик героя не трогаем
frames = [round(float(x) * 240) + 1 for x in what.split(",")] if what != "all" else list(range(1, 2401, 8))
for n, f in enumerate(frames):
    if n % parts != part or ((to / f"{f:05d}.png").exists() and what == "all"):
        continue
    b = time.time(); t = (f - 1) / 240
    S.frame_set(f)
    if not ribbons.show(f, out / "fx"):
        print("нет лент для кадра", f)
    smoke(t, C["eye"][f - 1], C["rot"][f - 1])
    S.render.filepath = str(to / f"{f:05d}.png"); bpy.ops.render.render(write_still=True)
    print(f"кадр {f} {time.time() - b:.1f} с", flush=True)
