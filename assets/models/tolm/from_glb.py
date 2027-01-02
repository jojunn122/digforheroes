#!/usr/bin/env python3
"""Модель владельца (tolm.glb с картинкой) -> src/shared/TolmMesh.luau.

  python3 assets/models/tolm/from_glb.py путь/tolm.glb      нужен Python с bpy, numpy, opencv-python-headless, mapbox_earcut

Сам архив владельца (34 МБ) в репозитории не лежит. Игра не умеет картинок на сетке без загрузки в Roblox, поэтому цвета переносим
в вершины, а лицо вырезаем из картинки отдельными плоскими кусочками. Треугольников меньше: 27548 -> меньше 10000 (предел в tests/crew.luau).
Оси модели те же, что у нас: Z вверх, лицо в -Y, левая рука в +X. Меняем только размер (K), тело не правим.
"""
import math, sys
from pathlib import Path
import bpy, cv2, numpy as np
import mapbox_earcut as earcut
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/model"))
from pack import FLAT, MAX_CHARS, write  # noqa: E402

K = 3.333               # рост 1.68 -> 5.6
HOME = {"Head": "head", "Hair": "hair", "UpperTorso": "torso", "LowerTorso": "pelvis", "Sword": "handR", "Ribbon": "tie"}
for s, n in (("L", "Left"), ("R", "Right")):
    HOME.update({n + "UpperArm": "arm" + s, n + "LowerArm": "fore" + s, n + "Hand": "fist" + s, n + "UpperLeg": "leg" + s, n + "LowerLeg": "shin" + s, n + "Foot": "foot" + s})
# сколько треугольников оставить
KEEP = {"Hair": 2500, "Head": 420, "UpperTorso": 1800, "LowerTorso": 640, "UpperArm": 250, "LowerArm": 330, "Hand": 90, "UpperLeg": 280, "LowerLeg": 260, "Foot": 330, "Sword": 620, "Ribbon": 0}
JOINTS = {"head": (0, 0, 4.6), "torso": (0, 0, 2.95), "pelvis": (0, 0, 2.95)}
for s, k in (("L", 1), ("R", -1)):
    JOINTS.update({"arm" + s: (1.4 * k, 0, 3.55), "fore" + s: (1.4 * k, 0, 2.85), "fist" + s: (1.4 * k, 0, 2.22), "leg" + s: (0.5 * k, 0, 2), "shin" + s: (0.5 * k, 0, 1.08), "foot" + s: (0.5 * k, 0, 0.32)})
HAND = (-1.36, 0, 1.87)         # где хват меча
SWORD = 0.85                    # меч от настоящего: целый (5.8 от кисти) уходил концом в землю в каждой стойке
TIE = 2.3                       # длина ленты, висит от навершия
JOINTS["hair"], JOINTS["handR"] = JOINTS["head"], HAND

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[1])
IMG = {}
for m in bpy.data.materials:
    for n in m.node_tree.nodes if m.node_tree else []:
        if n.type == "TEX_IMAGE":
            a = np.empty(n.image.size[0] * n.image.size[1] * 4, np.float32)
            n.image.pixels.foreach_get(a)
            a = a.reshape(n.image.size[1], n.image.size[0], 4)[:, :, :3]        # строка 0 внизу, как у UV. Цвета sRGB
            IMG[m.name] = a


def sample(img, uv):
    h, w = img.shape[:2]
    x, y = (uv[..., 0] % 1 * (w - 1)).astype(int), (uv[..., 1] % 1 * (h - 1)).astype(int)
    return img[y, x]


def short(name):
    return "Hair" if "Hair" in name else "Sword" if name.endswith("_Hand") else "Ribbon" if name.startswith("Ribbon") else name


soft = {k: cv2.GaussianBlur(v, (0, 0), 14) for k, v in IMG.items()}
# кожа под глазами и ртом: рисунок лежит отдельными кусочками, поэтому под ним чистая кожа, иначе лицо в тёмных пятнах
for k in IMG:
    if "Face" in k:
        a = cv2.resize(IMG[k], (1024, 1024), interpolation=cv2.INTER_AREA)
        clean = (np.linalg.norm(a - np.array([0.935, 0.765, 0.63], np.float32), axis=2) < 0.16).astype(np.float32)
        clean = cv2.erode(clean, np.ones((9, 9)))
        w = cv2.GaussianBlur(clean, (0, 0), 30) + 1e-4
        fill = cv2.GaussianBlur(a * clean[..., None], (0, 0), 30) / w[..., None]
        zone = np.zeros((1024, 1024), np.float32)
        zone[int(1024 * 0.52):, :512] = 1       # лоб, щёки, подбородок (ноль снизу)
        zone = zone[..., None]
        soft[k] = a * (1 - zone) + np.where(w[..., None] > 0.01, fill, np.array([0.935, 0.765, 0.63])) * zone
tris = []       # (деталь, сустав, [3 точки], [3 цвета])
face = None
for o in [o for o in bpy.data.objects if o.type == "MESH" and o.data.materials]:
    name = short(o.name)
    me = o.data
    me.transform(o.matrix_world)
    o.parent, o.matrix_world = None, Matrix.Identity(4)
    o.modifiers.clear()
    img = soft[me.materials[0].name]
    co = np.array([v.co[:] for v in me.vertices]) * K
    fs = np.array([p.vertices[:] for p in me.polygons])
    uv = np.array([l.uv[:] for l in me.uv_layers[0].data]).reshape(-1, 3, 2)
    tree = BVHTree.FromPolygons([Vector(c) for c in co], fs.tolist())
    if name == "Ribbon":
        RCO, RUV, up_ = co, np.zeros((len(co), 2)), list(range(len(co)))
        def root_(i):
            while up_[i] != i:
                i = up_[i]
            return i
        for f, w in zip(fs, uv):
            for a, b in zip(f, w):
                RUV[a] = b
                up_[root_(a)] = root_(f[0])
        ids = [root_(i) for i in range(len(co))]
        MAIN = np.array([ids.count(i) > 50 for i in ids])
    if name == "Head":
        face = (co, fs, uv)
    keep = next((v for k, v in KEEP.items() if name.endswith(k)), 0)
    if keep and keep < len(fs):
        # сначала сливаем плоское по краям кусков картинки, потом сжимаем остальное
        bpy.context.view_layer.objects.active = o
        for kind in ("WELD", "DISSOLVE", "TRI", "COLLAPSE"):
            if kind == "WELD":
                m = o.modifiers.new("w", "WELD"); m.merge_threshold = 1e-5
            elif kind == "TRI":
                m = o.modifiers.new("t", "TRIANGULATE")
            else:
                m = o.modifiers.new("d", "DECIMATE"); m.decimate_type = kind
                if kind == "DISSOLVE":
                    m.angle_limit = math.radians(2.5); m.delimit = {"UV"}
                else:
                    m.ratio = min(1, keep / len(o.data.polygons)); m.use_collapse_triangulate = True
            dg = bpy.context.evaluated_depsgraph_get()
            new = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
            o.modifiers.clear()
            o.data = new
        me = o.data
    me.calc_loop_triangles()
    v2 = np.array([v.co[:] for v in me.vertices]) * K
    for t in me.loop_triangles:
        p = v2[list(t.vertices)]
        mid = p.mean(0)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(n) < 1e-7:
            continue
        cs = []
        for q in p:
            w = Vector(q + (mid - q) * 0.22)        # чуть внутрь: цвет не с чужого куска картинки
            hit, _, i, _ = tree.find_nearest(w)
            a, b, c = co[fs[i]]
            v0, v1, r = b - a, c - a, np.array(hit) - a
            d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, r @ v0, r @ v1
            den = d00 * d11 - d01 * d01
            y, z = ((d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den) if abs(den) > 1e-14 else (1 / 3, 1 / 3)
            y, z = min(1, max(0, y)), min(1, max(0, z))
            cs.append(sample(img, uv[i][0] * (1 - y - z) + uv[i][1] * y + uv[i][2] * z))
        tris.append((name, HOME[name], p, np.array(cs)))

# ЛИЦО: глаза, брови, нос и рот вырезаем из картинки и кладём на голову
co, fs, uv = face
IM = next(v for k, v in IMG.items() if "Face" in k)
P = co[fs]
n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
U0, U1, V0, V1 = 0.05, 0.45, 0.66, 0.9
size = 1000
ys, xs = np.mgrid[0:int(size * (V1 - V0) / (U1 - U0)), 0:size]
at = lambda x, y: np.array([U0 + (U1 - U0) * x / size, V0 + (U1 - U0) * y / size])
pic = sample(IM, np.stack([U0 + (U1 - U0) * xs / size, V0 + (U1 - U0) * ys / size], -1))
pic = (cv2.medianBlur((pic * 255).astype(np.uint8), 5) / 255.0).astype(np.float32)
skin = cv2.GaussianBlur(pic, (0, 0), 60)
K8 = np.array([[16, 12, 14], [255, 255, 255], [240, 130, 30], [150, 75, 14], [214, 160, 128], [70, 34, 20], [200, 196, 200]], np.float32) / 255     # черта, белок, бровь, радужка, тень носа, тёмное в глазу, тень белка
base = np.array([0.93, 0.75, 0.62], np.float32)
near = np.linalg.norm(pic[:, :, None] - np.concatenate([K8, [base], [base * 0.96], [base * 1.03]])[None, None], axis=3).argmin(2)
inv, front = [], n[:, 1] < -0.5
for i in np.where(front)[0]:
    a, b, c = uv[i]
    M = np.array([[b[0] - a[0], c[0] - a[0]], [b[1] - a[1], c[1] - a[1]]])
    if abs(np.linalg.det(M)) > 1e-12:
        inv.append((i, a, np.linalg.inv(M)))
IDX, A, MI = np.array([q[0] for q in inv]), np.array([q[1] for q in inv]), np.array([q[2] for q in inv])


def lift(q):
    r = np.einsum("nij,nj->ni", MI, q[None] - A)
    w = np.stack([1 - r[:, 0] - r[:, 1], r[:, 0], r[:, 1]], 1)
    j = w.min(1).argmax()
    p = (w[j][:, None] * P[IDX[j]]).sum(0)
    return p + np.array([0, -0.014, 0])


count = 0
for k in range(len(K8)):
    mask = (near == k).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    lines, tree_ = cv2.findContours(mask, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    for i, c in enumerate(lines):
        if tree_[0][i][3] >= 0 or cv2.contourArea(c) < 25:
            continue
        rings = [c]
        j = tree_[0][i][2]
        while j >= 0:
            if cv2.contourArea(lines[j]) > 25:
                rings.append(lines[j])
            j = tree_[0][j][0]
        rings = [cv2.approxPolyDP(r, 1.5, True)[:, 0].astype(np.float32) for r in rings]
        rings = [r for r in rings if len(r) > 2]
        if not rings:
            continue
        pts = np.concatenate(rings)
        ids = earcut.triangulate_float32(pts, np.cumsum([len(r) for r in rings]).astype(np.uint32)).reshape(-1, 3)
        up = [lift(at(*p)) for p in pts]
        for t in ids:
            p = np.array([up[q] for q in t])
            if np.cross(p[1] - p[0], p[2] - p[0])[1] > 0:
                p = p[::-1]
            tris.append(("FaceArt", "head", p, np.repeat(K8[k][None], 3, 0)))
            count += 1
print("лицо:", count)

# МЕЧ: хват в нуле, клинок вперёд (-Y), светлое лезвие вниз. ЛЕНТА: распрямлена и висит от навершия
grip, axis = np.array([-0.451, -0.082, 0.551]) * K, np.array([-0.79098, 0.56305, -0.2394])
axis /= np.linalg.norm(axis)
sw = [t for t in tris if t[0] == "Sword"]
allp, allc = np.concatenate([t[2] for t in sw]), np.concatenate([t[3] for t in sw])
u = (allp - grip) @ axis
blade = u > 1.2
side = allp - grip - u[:, None] * axis
bright = allc.mean(1)
edge = side[blade & (bright > 0.55)].mean(0) - side[blade & (bright < 0.3)].mean(0)
edge -= axis * (edge @ axis)
edge /= np.linalg.norm(edge)
third = np.cross(axis, edge)
# axis -> -Y, edge -> -Z
R = np.stack([axis, edge, third]).T @ np.linalg.inv(np.stack([(0, -1, 0), (0, 0, -1), np.cross((0, -1, 0), (0, 0, -1))]).T)
turn = lambda p: (p - grip) @ R * SWORD + np.array(HAND)
butt = turn(grip + axis * u.min())
JOINTS["tie"] = tuple(butt + np.array([0, 0.02, 0]))
out = []
rb = [t for t in tris if t[0] == "Ribbon"]
rp = np.concatenate([t[2] for t in rb])
top = rp[rp[:, 0].argmax()]
LINKS = 3
for d, j, p, c in tris:
    if d == "Sword":
        p = turn(p)
    elif d == "Ribbon":
        # картинка ленты идёт ровно по ней: V это длина, U ширина. По ним и распрямляем, торцы не нужны
        ids = [int(np.abs(RCO - a).sum(1).argmin()) for a in p]
        if any(not MAIN[i] for i in ids):
            continue
        w = [RUV[i] for i in ids]
        q = []
        for i, (u_, v_) in zip(ids, w):
            down = (0.497 - v_) / 0.244
            same = np.abs(RUV - RUV[i]).sum(1) < 2e-3
            out_ = np.sign((RCO[i] - RCO[same & MAIN].mean(0))[1]) * 0.03
            q.append([(u_ - 0.125) / 0.21 * 0.34, out_ + 0.05 * math.sin(down * 7), -down * TIE])
        p = np.array(q) + np.array(JOINTS["tie"])
    out.append((d, j, p, c))

# КРАСКИ: соседние оттенки сводим в семейства, у каждого свет и тень
cols = np.concatenate([c for _, _, _, c in out])
fam = {"Black": ((48, 48, 60), (14, 14, 20)), "Skin": ((246, 205, 172), (150, 88, 62)), "Hair": ((255, 190, 74), (150, 58, 12)), "White": ((252, 250, 246), (150, 148, 156)),
       "Steel": ((236, 244, 255), (120, 132, 150)), "Night": ((70, 82, 96), (22, 26, 34)), "Bead": ((196, 44, 52), (56, 6, 16)), "Straw": ((214, 170, 112), (104, 68, 34)),
       "Ink": ((40, 30, 32), (12, 8, 10)), "Eye": ((240, 130, 30), (110, 48, 10)), "Cream": ((246, 242, 226), (168, 158, 134))}
names = list(fam)
L, D = np.array([fam[n][0] for n in names]) / 255, np.array([fam[n][1] for n in names]) / 255
ALLOW = {"Hair": ["Hair"], "Head": ["Skin", "Hair"], "UpperTorso": ["Black", "Skin", "White", "Bead"], "LowerTorso": ["Black", "White"], "Sword": ["Steel", "Night", "Cream"], "Ribbon": ["White"],
         "FaceArt": ["Ink", "White", "Eye", "Skin"], "Hand": ["Skin"], "Foot": ["White", "Straw", "Ink"], "Arm": ["Black", "White", "Skin"], "Leg": ["Black", "White"]}


def split(c, allowed):
    """цвет -> краска и тень 0..1"""
    best = None
    for n in allowed:
        i = names.index(n)
        d = L[i] - D[i]
        f = np.clip((c - D[i]) @ d / (d @ d), 0, 1)
        e = np.linalg.norm(c - D[i] - f[:, None] * d, axis=1).sum()
        if best is None or e < best[0]:
            best = (e, n, f)
    _, n, f = best
    return n, np.where(f <= 0.86, 0.7 * (f / 0.86) ** (1 / 0.85), 0.7 + 0.3 * (f - 0.86) / 0.14)


shells = []
for d, j, p, c in out:
    allowed = next(v for k, v in ALLOW.items() if d.endswith(k))
    n, f = split(c, allowed)
    fin = {"Steel": "edge", "Night": "metal"}.get(n, "matte")       # edge: лезвие, его красит игра, по нему же строится след
    shells.append((j, "matte" if d != "Sword" else fin, n, [tuple(a) + (float(s),) for a, s in zip(p, f)]))
# у соседних граней одной краски тень в общей точке одна: вершин вдвое меньше и цвет плавный. Резкие границы остаются
group = {}
for j, _, n, poly in shells:
    for a in poly:
        group.setdefault((j, n) + tuple(round(float(v), 3) for v in a[:3]), []).append(a[3])
def calm(j, n, a):
    near_ = [s for s in group[(j, n) + tuple(round(float(v), 3) for v in a[:3])] if abs(s - a[3]) < 0.34]
    return a[:3] + (sum(near_) / len(near_),)
shells = [(j, fin, n, [calm(j, n, a) for a in poly]) for j, fin, n, poly in shells]
# лента из трёх кусков внахлёст: каждый висит на предыдущем
top = JOINTS["tie"]
step = TIE / LINKS
cloth = []
from pack import clip  # noqa: E402
for j, fin, n, poly in shells:
    if j != "tie":
        cloth.append((j, fin, n, poly)); continue
    for i in range(LINKS):
        part = poly
        if i > 0:
            part = clip(part, top[2] - step * i + 0.08, False) if part else part
        if i < LINKS - 1 and part:
            part = clip(part, top[2] - step * (i + 1), True)
        if part and len(part) > 2:
            cloth.append(("tie" + (str(i + 1) if i else ""), fin, n, part))
for i in range(1, LINKS):
    JOINTS[f"tie{i + 1}"] = (top[0], top[1], top[2] - step * i)
shells = cloth
used = {s[2] for s in shells}
hexa = lambda c: "%02X%02X%02X" % c
paints = {n: (hexa(a), hexa(b)) for n, (a, b) in fam.items() if n in used}

# запасное тело, пока сетка не собралась: бруски по коробке каждой части
order, rows = sorted(paints), []
SPARE = {"Head": "Skin", "Hair": "Hair", "UpperTorso": "Black", "LowerTorso": "Black", "Hand": "Skin", "Foot": "White", "Arm": "Black", "Leg": "Black"}
def brick(j, paint, lo, hi, fin="matte"):
    a = np.array(JOINTS[j]); m = (np.array(lo) + hi) / 2 - a; s = np.array(hi) - lo
    rows.append(f'\t{{ "{j}", "{fin}", {order.index(paint) + 1}, "box", {s[0]:.3f}, {s[2]:.3f}, {s[1]:.3f}, {-m[0]:.3f}, {m[2]:.3f}, {m[1]:.3f} }},')
for d in dict.fromkeys(t[0] for t in out):
    if d in ("FaceArt", "Sword", "Ribbon"):
        continue
    ps = np.concatenate([p for n, _, p, _ in out if n == d])
    lo, hi = ps.min(0), ps.max(0)
    if d == "Hair":     # шапкой сверху и сзади, лицо открыто
        brick("hair", "Hair", (lo[0] + 0.1, lo[1] + 0.12, 4.85), (hi[0] - 0.1, hi[1] - 0.1, hi[2] - 0.2)); brick("hair", "Hair", (lo[0] + 0.12, 0.2, 4.0), (hi[0] - 0.12, hi[1] - 0.05, 5.1)); continue
    brick(HOME[d], next(v for k, v in SPARE.items() if d.endswith(k)), lo + 0.03, hi - 0.03)
for x in (-0.3, 0.3):
    brick("head", "Ink", (x - 0.13, -0.6, 4.3), (x + 0.13, -0.55, 4.4)); brick("head", "Eye", (x - 0.16, -0.6, 4.44), (x + 0.16, -0.55, 4.5))
brick("pelvis", "White", (-1, -0.78, 2.1), (1, 0.66, 2.4)); brick("torso", "Skin", (-0.25, -0.72, 3.1), (0.25, -0.6, 3.75))
sp = np.concatenate([p for n, _, p, _ in out if n == "Sword"]); tip = sp[:, 1].min()
brick("handR", "White", (HAND[0] - 0.09, HAND[1] - 0.35, HAND[2] - 0.1), (HAND[0] + 0.09, sp[:, 1].max(), HAND[2] + 0.1))
brick("handR", "Night", (HAND[0] - 0.05, tip + 0.5, HAND[2] - 0.05), (HAND[0] + 0.05, -0.5, HAND[2] + 0.4), "metal"); brick("handR", "Steel", (HAND[0] - 0.04, tip + 0.2, HAND[2] - 0.35), (HAND[0] + 0.04, -0.5, HAND[2] - 0.05), "edge")

rigv = lambda a, b: "Vector3.new(" + ", ".join(f"{c:.4g}" for c in (-(a[0] - b[0]), a[2] - b[2], a[1] - b[1])) + ")"
J = JOINTS
build = f"""-- свои суставы: за каким ходит, где стоит, видна ли вещь на скине (gear), качается ли (sway)
build = {{ follow = {{
	{{ name = "hair", of = "head", at = Vector3.new(0, 0, 0) }},
	{{ name = "handR", of = "fistR", at = {rigv(HAND, J['fistR'])}, gear = true, own = true }},
	{{ name = "tie", of = "handR", at = {rigv(J['tie'], HAND)}, gear = true, sway = {{ 1.2, 0.7, {TIE} }}, links = {{ "tie2", "tie3" }} }},
	{{ name = "tie2", of = "tie", at = {rigv(J['tie2'], J['tie'])}, gear = true, link = true }},
	{{ name = "tie3", of = "tie2", at = {rigv(J['tie3'], J['tie2'])}, gear = true, link = true }},
}} }},
-- запасное тело, пока сетка не собралась или выключена: сустав, покрытие, краска, форма, размер, место
simple = {{
""" + "\n".join(rows) + "\n},"
HEAD_ = "-- МОДЕЛЬ Tolm от владельца (2027-01-01). Файл пишет assets/models/tolm/from_glb.py, руками не править.\n-- {pieces} кусков, {tris} треугольников. Собирает их MeshKit, надевает MeshBody."
dest = ROOT / "src/shared/TolmMesh.luau"
print("%d кусков, %d треугольников, %d байт" % write(dest, HEAD_, shells, {j: (a, FLAT, (0, 0, 0)) for j, a in JOINTS.items()}, paints, build), "предел", MAX_CHARS)
per = {}
for d, *_ in out:
    per[d] = per.get(d, 0) + 1
print(per, "меч: от", round(HAND[1] - sp[:, 1].max(), 2), "до", round(HAND[1] - tip, 2), "лента от", [round(float(c), 2) for c in JOINTS["tie"]])
