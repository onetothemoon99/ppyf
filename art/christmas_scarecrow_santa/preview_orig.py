# Render the original scarecrow meshes (dumped from Studio) with a 0.5-stud grid, to fit the Santa outfit.
# Run:  blender.exe -b --factory-startup -P preview_orig.py -- <straw|xp> <outdir>
# Frame: Roblox template-local (x, y, z) -> Blender (-x, z, y). Straw scarecrow face = Roblox +Z = Blender +Y.
import bpy, sys, os, json, math
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
NAME, OUT = args[0], args[1]
HERE = os.path.dirname(os.path.abspath(__file__))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

d = json.load(open(os.path.join(HERE, f"{NAME}_mesh.json")))
me = bpy.data.meshes.new("orig")
me.from_pydata([(-x, z, y) for x, y, z, *_ in d["verts"]], [], d["faces"])
me.update()
att = me.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
for i, v in enumerate(d["verts"]):
    c = v[3]
    att.data[i].color_srgb = [int(c[k:k + 2], 16) / 255 for k in (0, 2, 4)] + [1]
ob = bpy.data.objects.new("orig", me)
bpy.context.collection.objects.link(ob)

# grid lines every 0.5 studs on the planes behind the model
def line(p0, p1, col, r=0.012):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=(p1 - p0).length, location=(p0 + p1) / 2)
    c = bpy.context.object
    c.rotation_euler = (p1 - p0).to_track_quat('Z', 'Y').to_euler()
    a = c.data.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
    for v in a.data:
        v.color_srgb = list(col) + [1]

for i in range(0, 19):
    h = i * 0.5
    col = (1, 0, 0) if i % 2 == 0 else (0.6, 0.6, 0.6)
    line(Vector((-4, -3, h)), Vector((4, -3, h)), col)      # back plane (front view)
    line(Vector((-4, -3, h)), Vector((-4, 3, h)), col)      # side plane
for i in range(-8, 9):
    x = i * 0.5
    col = (0, 0, 1) if i % 2 == 0 else (0.6, 0.6, 0.6)
    line(Vector((x, -3, 0)), Vector((x, -3, 9)), col)
    line(Vector((-4, x * 0.75, 0)), Vector((-4, x * 0.75, 9)), col)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'VERTEX'
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = scene.render.resolution_y = 800
cam = bpy.data.cameras.new("cam"); cam.type = 'ORTHO'; cam.ortho_scale = 9.5
cam_ob = bpy.data.objects.new("cam", cam); scene.collection.objects.link(cam_ob); scene.camera = cam_ob
mid = Vector((0, 0, 4.3))
for name, direction in (("front", (0, 1, 0)), ("side", (1, 0, 0)), ("back", (0, -1, 0)), ("top", (0.001, 0.001, 1))):
    v = Vector(direction).normalized()
    cam_ob.location = mid + v * 60
    cam_ob.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = os.path.join(OUT, f"orig_{NAME}_{name}.png")
    bpy.ops.render.render(write_still=True)
