"""Картинки модели: python3 preview.py папка [вид ...] [--size N] [--spp N]. Нужен bpy с Cycles.
Виды: front side back hero face hand crest weapon"""
import math, runpy, sys
from pathlib import Path

import bpy
import addon_utils  # появляется только после bpy
from mathutils import Euler, Matrix, Vector

argv = sys.argv[1:]
opt = lambda k, d: int(argv[argv.index(k) + 1]) if k in argv else d
size, spp = opt("--size", 900), opt("--spp", 48)
out = Path(argv[0]); out.mkdir(parents=True, exist_ok=True)
VIEWS = {  # куда смотрим, откуда, фокусное, ширина/высота
    "front": ((-1.2, 0, 8.1), (-1.2, -52, 9), 85, 1.0), "side": ((0, 0.6, 8.1), (52, 0.6, 9), 85, 0.62), "back": ((-1.2, 0, 8.1), (-1.2, 52, 9), 85, 1.0),
    "hero": ((-1.6, 0, 9.2), (10, -42, 6.5), 62, 0.9), "face": ((0, -0.5, 11.2), (4, -12, 11.6), 70, 1.0),
    "hand": ((3.9, -0.4, 4.6), (7, -10, 5.4), 70, 1.0), "crest": ((0, 2, 6.3), (3, 16, 7.5), 70, 1.0), "weapon": ((-7.6, 0, 12.2), (-5.5, -20, 12.6), 62, 1.0),
}
want = [a for a in argv[1:] if a in VIEWS] or list(VIEWS)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
mod = runpy.run_path(str(Path(__file__).with_name("sea_emperor_blender.py")), run_name="sea")
mod["main"].__globals__["EXPORT"] = False
objects, rig = mod["main"]()

sc = bpy.context.scene
addon_utils.enable("cycles")
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = spp, True
sc.cycles.max_bounces = 4
sc.view_settings.view_transform = "Standard"
sc.render.resolution_y = size
world = sc.world or bpy.data.worlds.new("W")
sc.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value, bg.inputs[1].default_value = (0.75, 0.82, 0.95, 1), 0.5
floor = bpy.data.meshes.new("Floor")
floor.from_pydata([(-90, -90, 0), (90, -90, 0), (90, 90, 0), (-90, 90, 0)], [], [(0, 1, 2, 3)])
fm = bpy.data.materials.new("Floor"); fm.use_nodes = True
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.62, 0.70, 1)
fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
floor.materials.append(fm)
sc.collection.objects.link(bpy.data.objects.new("Floor", floor))
suns = []
for power, col in ((2.3, (1, 0.95, 0.86)), (0.8, (0.7, 0.82, 1))):
    l = bpy.data.lights.new("Sun", "SUN"); l.energy, l.color, l.angle = power, col, 0.12
    o = bpy.data.objects.new("Sun", l); sc.collection.objects.link(o); suns.append(o)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam


def pose(on):
    """Боевая стойка: правая рука держит бисенто."""
    def turn(name, x, y, z):  # поворот в осях мира вокруг начала кости
        b = rig.pose.bones[name]
        r = Euler([math.radians(a) for a in (x, y, z)]).to_matrix().to_4x4()
        rest = b.bone.matrix_local.to_3x3().to_4x4()
        b.matrix_basis = rest.inverted() @ r @ rest if on else Matrix()
    turn("RightUpperArm", -38, 34, 0); turn("RightLowerArm", -62, 0, 0); turn("RightHand", 12, 0, 0)
    turn("LeftUpperArm", 14, -14, 0); turn("LeftLowerArm", -34, 0, 0)
    turn("UpperTorso", 0, 0, 7); turn("Head", 4, 0, 8)
    turn("LeftUpperLeg", -9, -5, 0); turn("RightUpperLeg", 8, 5, 0)
    bpy.context.view_layer.update()
    for n in mod["WEAPON"]:
        w = objects[n]
        if on:
            h = rig.pose.bones["RightHand"]
            m = h.matrix @ h.bone.matrix_local.inverted()
            grip = m @ (Vector(mod["MESH"]["RightHand"]["origin"]) + Vector((0, 0, -0.95)))
            w.matrix_world = Matrix.Translation(grip) @ Euler((math.radians(6), math.radians(-7), math.radians(-20))).to_matrix().to_4x4()
        else:
            w.matrix_world = Matrix.Translation(mod["MESH"][n]["origin"])


for v in want:
    pose(v == "hero")
    at, eye, lens, ratio = VIEWS[v]
    at, eye = Vector(at), Vector(eye)
    sc.render.resolution_x = int(size * ratio)
    cam.location, cam.data.lens = eye, lens
    cam.rotation_euler = (at - eye).to_track_quat("-Z", "Y").to_euler()
    yaw = math.atan2(eye.y - at.y, eye.x - at.x) + math.pi / 2  # свет ходит за камерой
    suns[0].rotation_euler = (math.radians(48), 0, yaw - math.radians(38))
    suns[1].rotation_euler = (math.radians(60), 0, yaw + math.radians(120))
    sc.render.filepath = str(out / f"{v}.png")
    bpy.ops.render.render(write_still=True)
