#!/usr/bin/env python3
"""УПАКОВКА ДЛЯ ROBLOX: python pack.py папка. Сетки героя, площадки, плит и камней, анимации (120 в секунду) и точки лезвия.
Пишет data/dNNN.txt: base64 кусками до 190 000 знаков (предел StringValue). Оси Blender -> Roblox: (x, y, z) -> (-x, z, y)."""
import base64, glob, json, os, struct, sys
from pathlib import Path
import bpy, numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import clock as T
src, dst = Path(sys.argv[1]).resolve(), Path(__file__).resolve().parents[1] / "data"
L, H = np.load(src / "land.npz"), np.load(src / "clips.npz")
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
for n in ("ground", "crags", "sky"):
    before = set(D)
    enc(n, L[n + "_v"], L[n + "_f"], L[n + "_c"] * (1 if n == "sky" else 1.6), n == "sky")
    ground += sorted(set(D) - before)
for j in range(int(L["plates"])):
    enc(f"plate{j}", L[f"plate{j}_v"], L[f"plate{j}_f"], L[f"plate{j}_c"] * 1.6)
for j in range(6):
    enc(f"stone{j}", L[f"stone{j}_v"], L[f"stone{j}_f"], L[f"stone{j}_c"] * 1.6)

# ------------------------------------------------ движение: кадр x кость x (wxyz, xyz), 120 в секунду
i16 = lambda a, s: np.round(np.clip(a / s, -1, 1) * 32767).astype("<i2")
clips = {}
for n, (length, loop, _) in T.CLIPS.items():
    step = 2
    p, q = H[n + "_pos"][::step], H[n + "_rot"][::step]
    D["clip" + n] = np.concatenate([i16(RQ(q), 1), i16(RB(p), 16)], -1).tobytes()
    clips[n] = dict(frames=len(p), length=(len(p) - 1) / 120, loop=loop)
D["show"] = json.dumps(dict(hero=hero, ground=ground, bones=bones, parents=[str(x) for x in H["parent"]], rest=RB(rest).round(4).tolist(), clips=clips, release=T.RELEASE, spots=RB(L["spots"]).round(3).tolist(),
                            blade=RB(np.array([(-1.42, -y, z) for y, z in ((.71, 1.25), (2.84, 1.1), (4.93, 1.41))])).round(3).tolist()), separators=(",", ":")).encode()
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
print("сеток", sum(k.startswith(("hero_", "plate", "stone")) for k in D), "МБ", round(len(blob) / 1e6, 2))
