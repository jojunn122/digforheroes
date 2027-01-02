#!/usr/bin/env python3
"""Hodrek в Blender с бисенто в руках: python model.py папка -> Hodrek.blend. Всё берёт у seismic/blender/model.py, отличие одно: бисенто сидит на кости handR.
Ноль кости handR это ноль древка (сустав bis в игре), клинок смотрит в -Y, лезвие в -Z: так его ведёт look() из azure/blender/hero.py."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
src = (ROOT / "seismic/blender/model.py").read_text()
old = src[src.index("# бисенто стоит отдельно"):src.index('S.world = bpy.data.worlds.new')]
new = '''for o in wear(read("BisentoMesh")):
    for v in o.data.vertices:
        x, y, z = -v.co.x, v.co.z, v.co.y  # обратно в оси древка
        v.co = Vector(J["handR"]) + Vector((-x, -y, z))
    o.vertex_groups.new(name="handR").add(range(len(o.data.vertices)), 1, "REPLACE"); o.parent = arm
    o.modifiers.new("Rig", "ARMATURE").object = arm
'''
src = src.replace(old, new).replace("import bpy", "import bpy\nfrom mathutils import Vector").replace("__file__", repr(str(ROOT / "seismic/blender/model.py")))
exec(compile(src, "seismic/blender/model.py", "exec"))
