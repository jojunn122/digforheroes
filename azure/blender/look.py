#!/usr/bin/env python3
"""Лист поз без эффектов: python look.py папка файл.png side|front|top секунды_через_запятую имя_анимации. Так проверяют тело, прежде чем рисовать свет."""
import sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw
out, png, view, times = Path(sys.argv[1]), sys.argv[2], sys.argv[3], [float(x) for x in sys.argv[4].split(",")]
bpy.ops.wm.open_mainfile(filepath=str(next(out.glob("*_Hero.blend"))))
S = bpy.context.scene
for o in list(bpy.data.objects):
    if o.type == "LIGHT" or o.name.startswith("Plane"):
        bpy.data.objects.remove(o)
clip = sys.argv[5]; bpy.data.objects["Rig"].animation_data.action = next(a for a in bpy.data.actions if a.name.endswith("_" + clip))
S.render.engine, S.cycles.samples, S.cycles.use_denoising, S.cycles.max_bounces = "CYCLES", 6, True, 1
S.render.resolution_x, S.render.resolution_y, S.render.use_persistent_data = 400, 300, True
S.world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .6, 1); S.world.node_tree.nodes["Background"].inputs[1].default_value = .8
L = bpy.data.lights.new("Sun", "SUN"); L.energy = 3; lo = bpy.data.objects.new("Sun", L); lo.rotation_euler = (.7, -.5, 0); S.collection.objects.link(lo)
bpy.ops.mesh.primitive_grid_add(x_subdivisions=60, y_subdivisions=60, size=60, location=(0, -12, 0))
g = bpy.context.object; w = g.modifiers.new("w", "WIREFRAME"); w.thickness = .03
bpy.ops.mesh.primitive_plane_add(size=90, location=(0, -12, -.02))
if "black" in sys.argv:
    m = bpy.data.materials.new("K"); m.use_nodes = True; m.node_tree.nodes.clear(); e = m.node_tree.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (0, 0, 0, 1); o = m.node_tree.nodes.new("ShaderNodeOutputMaterial"); m.node_tree.links.new(e.outputs[0], o.inputs[0]); S.view_layers[0].material_override = m; bpy.data.objects.remove(g); bpy.data.objects.remove(bpy.context.object) if bpy.context.object else None
cam = bpy.data.objects["Cam"]; cam.data.type = "ORTHO"; cam.data.ortho_scale = 11
S.camera = cam
tiles = []
for t in times:
    f = t * 240 + 1
    S.frame_set(int(f), subframe=f - int(f))
    c = Vector((0, -.6, 3.0))
    d = {"side": Vector((-1, 0, .1)), "left": Vector((1, 0, .1)), "front": Vector((-.25, -1, .12)), "back": Vector((-.5, 1, .2)), "top": Vector((-.01, 0, 1)), "q": Vector((-.8, -.6, .25))}[view]
    cam.location = c + d.normalized() * 30
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    S.render.filepath = str(out / "_p.png"); bpy.ops.render.render(write_still=True)
    im = Image.open(out / "_p.png").convert("RGB"); ImageDraw.Draw(im).text((6, 4), f"{t:.3f}", fill=(255, 60, 0)); tiles.append(im)
n = 5
sheet = Image.new("RGB", (400 * n, 300 * -(-len(tiles) // n)))
for i, im in enumerate(tiles):
    sheet.paste(im, (i % n * 400, i // n * 300))
sheet.save(png)
