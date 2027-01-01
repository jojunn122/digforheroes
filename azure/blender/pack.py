#!/usr/bin/env python3
"""УПАКОВКА ДЛЯ ROBLOX: python pack.py папка. Сетки героя, плит, камней и земли, движение тела (120 в секунду), твёрдые тела (30), камера, точки меча и трещины.
Пишет data/dNNN.txt: base64 кусками до 190 000 знаков (предел StringValue). Оси Blender -> Roblox: (x, y, z) -> (-x, z, y)."""
import base64, glob, json, os, struct, sys
from pathlib import Path
import bpy, numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import clock as T
src, dst = Path(sys.argv[1]).resolve(), Path(__file__).resolve().parents[1] / "data"
L, H, C = np.load(src / "land.npz"), np.load(src / "hero.npz"), np.load(src / "camera.npz")
fx = json.load(open(src / "fx.json"))
D = {}
RB = lambda a: np.stack([-a[..., 0], a[..., 2], a[..., 1]], -1)
RQ = lambda q: np.stack([q[..., 0], -q[..., 1], q[..., 3], q[..., 2]], -1)  # поворот в тех же осях: базис повёрнут, не отражён
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 1e-9, None) ** (1 / 2.4) - .055)


def enc(name, v, f, c, point=False, smooth=False):  # каждый треугольник со своими углами: грани остаются гранями
    v = RB(np.asarray(v, float)); f = np.asarray(f); c = np.clip(srgb(np.asarray(c, float)), 0, 1)
    p = v[f].reshape(-1, 3)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    keep = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) > 1e-7
    col = (c[f] if point else np.repeat(c[:, None], 3, 1))[keep].reshape(-1, 3)
    p, n = p.reshape(-1, 3, 3)[keep].reshape(-1, 3), np.repeat(n[keep], 3, 0)
    nf = int(keep.sum())
    for part in range(0, nf, 19000):
        a, b = part * 3, min(nf, part + 19000) * 3
        q, lo, hi = p[a:b], p[a:b].min(0), p[a:b].max(0)
        mid, half = (lo + hi) / 2, np.maximum((hi - lo) / 2, 1e-4)
        D[name + (f"_{part // 19000}" if nf > 19000 else "")] = struct.pack("<4I6f", b - a, (b - a) // 3 + 2 ** 31, 0, 0, *mid, *half) + np.round((q - mid) / half * 32767).astype("<i2").tobytes() + np.round(n[a:b] * 127).astype("i1").tobytes() + np.round(col[a:b] * 255).astype("u1").tobytes()


# ------------------------------------------------ герой: по сетке на кость, янтарь отдельно (Neon)
bpy.ops.wm.open_mainfile(filepath=str(src / "Azure_Hero.blend"))
bones, rest = list(H["names"]), H["rest"]
parts = {}
for o in bpy.data.objects:
    if o.type != "MESH" or not o.vertex_groups or o.vertex_groups[0].name not in bones:
        continue
    joint = o.vertex_groups[0].name
    m = o.data.materials[0]
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    gem = b.inputs["Emission Strength"].default_value > 0 and b.inputs["Emission Color"].default_value[0] + b.inputs["Emission Color"].default_value[2] > .01 and m.name.startswith(("Amber", "Glow"))
    o.data.calc_loop_triangles()
    vs = np.array([x.co for x in o.data.vertices])
    fs = np.array([t.vertices for t in o.data.loop_triangles])
    e = parts.setdefault((joint, gem), [[], [], [], 0])
    e[0].append(vs); e[1].append(fs + e[3]); e[2].append(np.tile(np.array(b.inputs["Base Color"].default_value[:3]), (len(fs), 1))); e[3] += len(vs)
hero = []
for (joint, gem), (v, f, c, _) in sorted(parts.items()):
    n = f"hero_{joint}" + ("_gem" if gem else "")
    enc(n, np.concatenate(v) - rest[bones.index(joint)], np.concatenate(f), np.concatenate(c))
    hero.append([n, bones.index(joint) + 1, gem])

# ------------------------------------------------ земля
ground = []
for n in ("near", "far", "crags", "bed", "sky"):
    before = set(D)
    enc(n, L[n + "_v"], L[n + "_f"], L[n + "_c"] * (1 if n == "sky" else 1.6), n == "sky")
    ground += sorted(set(D) - before)
for j in range(int(L["plates"])):
    enc(f"plate{j}", L[f"plate{j}_v"], L[f"plate{j}_f"], L[f"plate{j}_c"] * 1.6)
for j in range(6):
    enc(f"stone{j}", L[f"stone{j}_v"], L[f"stone{j}_f"], L[f"stone{j}_c"] * 1.6)

# ------------------------------------------------ движение
i16 = lambda a, s: np.round(np.clip(a / s, -1, 1) * 32767).astype("<i2")
LIM = 64.0


def frames(pos, rot):  # кадр x тело x (wxyz, xyz)
    return np.concatenate([i16(RQ(rot), 1), i16(RB(pos), LIM)], -1).tobytes()


D["hero"] = struct.pack("<2I", 1201, len(bones)) + frames(H["pos"][::2], H["rot"][::2])
far = np.abs(L["pos"]).max()
assert far < 400, far
LIM = 400.0 if far > 64 else 64.0
D["solid"] = struct.pack("<2If", 301, L["pos"].shape[1], LIM) + frames(L["pos"][::2], L["rot"][::2])
# камера смотрит в -Z и в Blender, и в Roblox: нужен поворот осей мира и обратно осей камеры
from mathutils import Matrix, Quaternion
M = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]])
cam = np.zeros((1201, 8), "<f4")
last = None
for k, i in enumerate(range(0, 2401, 2)):
    q = np.array(Matrix(M @ np.array(Quaternion(C["rot"][i]).to_matrix())).to_quaternion())
    if last is not None and q @ last < 0:
        q = -q
    last = q
    cam[k] = [*RB(C["eye"][i]), q[1], q[2], q[3], q[0], C["fov"][i]]
D["camera"] = cam.tobytes()
names = sorted(fx["tracks"])
D["points"] = np.stack([np.array(fx["tracks"][n])[::2] for n in names], 1).astype("<f4").tobytes()  # кадр x точка x xyz
D["show"] = json.dumps(dict(hero=hero, ground=ground, bones=bones, plates=int(L["plates"]), born=L["born"].round(4).tolist(), size=L["size"].round(3).tolist(), kind=L["kind"].tolist(), points=names,
                            cracks=[{k: ([[round(x, 3) for x in p] for p in v] if k == "pts" else [round(x, 3) for x in v] if isinstance(v, list) else v) for k, v in c.items()} for c in fx["cracks"]],
                            hit=fx["hit"], ball=fx["ball"], boom=fx["boom"], R=fx["R"], T=fx["T"], warp=T.WARP, slopes=T.SLOPES, play=T.PLAY), separators=(",", ":")).encode()
idx, blob = {}, b""
for k, v in D.items():
    idx[k] = [len(blob), len(v)]; blob += v + b"\0" * (-len(v) % 4)
h = json.dumps(idx, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4)
blob = struct.pack("<II", len(h), len(blob)) + h + blob
dst.mkdir(exist_ok=True)
for f in glob.glob(str(dst / "*.txt")):
    os.remove(f)
CH = 142500
for n, i in enumerate(range(0, len(blob), CH)):
    (dst / f"d{n:03d}.txt").write_text(base64.b64encode(blob[i:i + CH]).decode())
# сервер знает только путь и миги удара: этого хватает, чтобы не верить клиенту
rootf = H["root"][::4]
(dst.parent / "src" / "Path.luau").write_text("-- ПУТЬ ВЫПАДА для сервера. Пишет blender/pack.py, руками не правится.\nreturn {\n\trate = 60,\n\tlength = " + f"{T.PLAY},\n\thit = 0.85,\n\tblast = 2.05,\n\treach = {float(H['root'].max()):.3f},\n\twarp = {{ " + ", ".join(f"{{ {a}, {b:.5f} }}" for a, b in T.WARP) + " },\n\tslopes = { " + ", ".join(f"{s:.5f}" for s in T.SLOPES) + " },\n\troot = { " + ", ".join(f"{x:.3f}" for x in rootf) + " },\n}\n")
print("сеток", sum(k.startswith(("hero_", "plate", "stone")) for k in D), "МБ", round(len(blob) / 1e6, 2), "дальний обломок", round(float(far)))
