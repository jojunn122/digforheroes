"""ЛЕНТЫ В BLENDER: материалы слоёв и загрузка кадра из папки fx (её пишет tools/fx.luau из src/Core.luau)."""
import math, struct
from pathlib import Path
import bpy, numpy as np
FOLDER = None
ORDER = ("core", "cyan", "blue", "deep", "dark", "void", "glow", "air", "beam", "spark", "ember")
#        цвет, яркость, прозрачность, мягкий край
LOOK = {"core": ("D8FBFF", 2.6, 0, 0), "cyan": ("62E8FF", 1.8, 0, 0), "blue": ("009DFF", 1.35, 0, 0), "deep": ("0048D9", .95, 0, 0), "dark": ("06142D", .8, 0, 0), "void": ("02060D", .5, 0, 0),
        "glow": ("1A8CFF", 1.5, .62, 1), "air": ("CFE9F5", .7, .3, .35), "beam": ("4FC4FF", 2.2, .35, .35), "spark": ("9AEBFF", 7, 0, 0), "ember": ("FF8A3C", 6, 0, 0)}


def lin(h):
    return [(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))] + [1]


def setup(S):
    col = bpy.data.collections.get("Energy") or bpy.data.collections.new("Energy")
    if col.name not in S.collection.children:
        S.collection.children.link(col)
    for n in ORDER:
        if "FX_" + n in bpy.data.objects:
            continue
        color, power, clear, soft = LOOK[n]
        m = bpy.data.materials.new("FX_" + n); m.use_nodes = True
        N, K = m.node_tree.nodes, m.node_tree.links
        N.clear(); o, e = N.new("ShaderNodeOutputMaterial"), N.new("ShaderNodeEmission")
        e.inputs[0].default_value, e.inputs[1].default_value = lin(color), power
        if clear or soft:
            t, x, uv, s = N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeMixShader"), N.new("ShaderNodeUVMap"), N.new("ShaderNodeSeparateXYZ")
            f = N.new("ShaderNodeMath"); f.operation = "SINE"
            pi = N.new("ShaderNodeMath"); pi.operation = "MULTIPLY"; pi.inputs[1].default_value = math.pi
            pw = N.new("ShaderNodeMath"); pw.operation = "POWER"; pw.inputs[1].default_value = 2.2 * soft
            sc = N.new("ShaderNodeMath"); sc.operation = "MULTIPLY"; sc.inputs[1].default_value = (1 - clear) * (.42 if n == "glow" else 1)
            K.new(uv.outputs[0], s.inputs[0]); K.new(s.outputs[1], pi.inputs[0]); K.new(pi.outputs[0], f.inputs[0]); K.new(f.outputs[0], pw.inputs[0]); K.new(pw.outputs[0], sc.inputs[0])
            K.new(sc.outputs[0], x.inputs[0]); K.new(t.outputs[0], x.inputs[1]); K.new(e.outputs[0], x.inputs[2]); K.new(x.outputs[0], o.inputs[0])
        else:
            K.new(e.outputs[0], o.inputs[0])
        m.cycles.emission_sampling = "NONE"
        d = bpy.data.meshes.new("FX_" + n); d.materials.append(m)
        ob = bpy.data.objects.new("FX_" + n, d); col.objects.link(ob)
        ob.visible_shadow = False
        ob.visible_diffuse = n in ("core", "cyan", "blue")


def show(frame, folder=None):
    p = Path(folder or FOLDER) / f"{int(round(frame)):05d}.bin"
    if not p.exists():
        return False
    raw = p.read_bytes()
    count = struct.unpack(f"<{len(ORDER)}I", raw[:len(ORDER) * 4])
    a = np.frombuffer(raw, np.float32, offset=len(ORDER) * 4); at = 0
    for n, c in zip(ORDER, count):
        k = 2 if n in ("spark", "ember") else 12
        v = a[at:at + c * k * 6].reshape(-1, 3); at += c * k * 6
        v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)
        d = bpy.data.objects["FX_" + n].data
        d.clear_geometry()
        if not c:
            continue
        g = np.arange(c * k * 2).reshape(c, k, 2)
        q = np.stack([g[:, :-1, 0], g[:, :-1, 1], g[:, 1:, 1], g[:, 1:, 0]], -1).reshape(-1, 4)
        d.vertices.add(len(v)); d.vertices.foreach_set("co", v.ravel())
        d.loops.add(q.size); d.loops.foreach_set("vertex_index", q.ravel().astype(np.int32))
        d.polygons.add(len(q)); d.polygons.foreach_set("loop_start", np.arange(0, q.size, 4, dtype=np.int32))
        uv = d.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", np.tile(np.array([[0, 0], [0, 1], [1, 1], [1, 0]], np.float32), (len(q), 1)).ravel())
        d.update()
    return True


def _tick(scene, *_):
    if FOLDER:
        setup(scene)
        f = scene.frame_current
        for back in range(9):  # лент 30 в секунду: между ними держим последнюю
            if show(f - back):
                break


def register():
    bpy.app.handlers.frame_change_post[:] = [h for h in bpy.app.handlers.frame_change_post if h.__name__ != "_tick"] + [_tick]


if __name__ == "__main__" or FOLDER:
    register()
