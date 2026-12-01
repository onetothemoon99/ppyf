# v1 (old thin reindeer), kept 2026-12-01. Writes SantaSleigh_v1.glb + preview_*_v1.png.
# Santa sleigh photo spot (CHRISTMAS_DECOR2.md, design A: parked, players can sit). 2026-11-30
# Run:  blender.exe -b --factory-startup -P build_sleigh.py -- <outdir>
# Units: 1 = 1 stud, +Z up, front = -Y (reindeer side). Origin = ground under the sleigh body centre.
# Objects are named "Sleigh__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Nose = Neon in Studio. Seats are added in Studio (2 Seat parts on the cushion, top ~z 3.1).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COLOR_TABLE = '''COLORS = {
    "Red": (214, 44, 56), "Gold": (240, 190, 66), "Velvet": (150, 26, 44), "Snow": (246, 250, 255),
    "Sack": (176, 124, 82), "Green": (44, 150, 88), "Blue": (86, 160, 232), "Pink": (248, 150, 180),
    "Deer": (156, 102, 64), "DeerDark": (90, 58, 40), "Cream": (246, 226, 196), "Antler": (216, 182, 132),
    "Coal": (44, 40, 48), "Nose": (255, 60, 60),
}
'''
helpers = helpers[:helpers.index("COLORS = {")] + COLOR_TABLE + helpers[helpers.index("MATS = {}"):]
exec(helpers)
MODEL = "Sleigh"

# ---------------------------------------------------------------- runners (gold, curled at the front)
for s in (-1, 1):
    x = s * 2.3
    path = [(4.3, 0.75), (3.9, 0.3), (3.0, 0.22), (-2.0, 0.22), (-3.5, 0.45), (-4.5, 1.2), (-4.85, 2.2),
            (-4.5, 3.0), (-3.85, 3.05), (-3.6, 2.6), (-3.85, 2.3)]
    tube("Gold", [(x, y, z) for y, z in path], 0.22, seg=10, up=(1, 0, 0))
    for y in (-2.4, 0.0, 2.4):
        cyl("Gold", 0.14, 0.14, 0.95, (x, y, 0.7), seg=10)

# ---------------------------------------------------------------- body
box("Red", (5.2, 7.2, 1.6), (0, 0, 1.9), bevel=0.45)
for s in (-1, 1):
    box("Red", (0.5, 7.0, 1.0), (s * 2.35, 0, 3.0), bevel=0.2)
    tube("Gold", [(s * 2.35, y, 3.52) for y in (-3.3, 0, 3.5)], 0.14, seg=8, up=(1, 0, 0))
    tube("Gold", [(s * 2.62, y, 1.9) for y in (-3.2, 0, 3.2)], 0.1, seg=8, up=(1, 0, 0))
    # gold studs along the side stripe
    for y in (-2.2, -0.7, 0.8, 2.3):
        sph("Gold", (0.08, 0.22, 0.22), (s * 2.68, y, 1.9), seg=10, rings=8)
tube("Gold", [(x, 3.62, 1.15) for x in (-2.5, 0, 2.5)], 0.1, seg=8, up=(0, 1, 0))
# prow, leaning forward, with a gold roll on top
box("Red", (5.2, 1.0, 2.6), (0, -3.4, 3.0), bevel=0.45, rot=(-18, 0, 0))
tube("Gold", [(x, -3.85, 4.25) for x in (-2.45, 0, 2.45)], 0.2, seg=10, up=(0, 1, 0))
for s in (-1, 1):
    sph("Gold", 0.34, (s * 2.55, -3.85, 4.25), seg=14, rings=10)
# backrest between seat and cargo
box("Red", (5.2, 0.8, 2.4), (0, 0.9, 3.6), bevel=0.35)
tube("Gold", [(x, 0.9, 4.82) for x in (-2.4, 0, 2.4)], 0.13, seg=8, up=(0, 1, 0))
# seat cushions
box("Velvet", (4.2, 3.4, 0.5), (0, -1.2, 2.85), bevel=0.2)
box("Velvet", (4.2, 0.3, 1.5), (0, 0.42, 3.85), bevel=0.12)

# ---------------------------------------------------------------- sack of gifts in the back
sph("Sack", (1.9, 1.3, 1.55), (0, 2.45, 3.85), seg=24, rings=16)
sph("Sack", (0.55, 0.5, 0.45), (0, 2.5, 5.35), seg=14, rings=10)
tube("Gold", [(0.42 * math.cos(a), 2.5 + 0.38 * math.sin(a), 5.12) for a in [2 * math.pi * i / 16 for i in range(16)]],
     0.07, seg=6, closed=True)
for mat, size, loc, rot in (("Green", 1.1, (-1.15, 2.1, 5.0), (8, 12, 18)),
                            ("Blue", 0.95, (1.2, 2.75, 5.0), (-6, -10, -16)),
                            ("Pink", 0.8, (0.45, 3.2, 5.55), (10, 0, 30))):
    box(mat, (size, size, size), loc, bevel=0.08, rot=rot)
    box("Gold", (size + 0.04, 0.18, size + 0.04), loc, bevel=0.03, rot=rot)
    box("Gold", (0.18, size + 0.04, size + 0.04), loc, bevel=0.03, rot=rot)

# ---------------------------------------------------------------- two reindeer
def deer(ox, oy, look):
    def P(x, y, z):
        return (ox + x, oy + y, z)
    for lx in (-0.45, 0.45):
        for ly in (-0.85, 0.85):
            cyl("Deer", 0.24, 0.2, 1.9, P(lx, ly, 1.05), seg=10)
            cyl("DeerDark", 0.27, 0.26, 0.35, P(lx, ly, 0.17), seg=10)
    sph("Deer", (0.95, 1.55, 0.95), P(0, 0, 2.55), seg=20, rings=14)
    sph("Cream", (0.72, 1.15, 0.58), P(0, -0.05, 2.12), seg=16, rings=10)
    sph("Cream", 0.28, P(0, 1.5, 2.95), seg=10, rings=8)
    sph("Deer", (0.55, 0.62, 0.8), P(0, -1.25, 3.2), rot=(-30, 0, 0), seg=14, rings=10)
    # head (turned a little toward the viewer side `look`)
    hx = look * 0.12
    sph("Deer", (0.85, 0.9, 0.82), P(hx, -1.75, 4.05), seg=20, rings=14)
    sph("Cream", (0.5, 0.45, 0.38), P(hx, -2.5, 3.8), seg=14, rings=10)
    sph("Nose", 0.22, P(hx, -2.93, 3.9), seg=12, rings=8)
    for s in (-1, 1):
        sph("Coal", (0.15, 0.09, 0.2), P(hx + s * 0.36, -2.5, 4.28), seg=10, rings=8)
        sph("Snow", 0.05, P(hx + s * 0.36 - 0.04, -2.58, 4.36), seg=6, rings=4)
        sph("Pink", (0.16, 0.06, 0.1), P(hx + s * 0.6, -2.33, 3.88), seg=8, rings=6)
        sph("Deer", (0.42, 0.14, 0.22), P(hx + s * 0.82, -1.6, 4.45), rot=(0, s * 25, 0), seg=12, rings=8)
        sph("Pink", (0.28, 0.06, 0.13), P(hx + s * 0.84, -1.72, 4.45), rot=(0, s * 25, 0), seg=10, rings=6)
        a0 = (hx + s * 0.42, -1.55, 4.7)
        tube("Antler", [P(*a0), P(hx + s * 0.75, -1.45, 5.35), P(hx + s * 1.0, -1.3, 5.95), P(hx + s * 1.2, -1.05, 6.45)],
             0.11, seg=8, up=(0, 1, 0))
        tube("Antler", [P(hx + s * 0.8, -1.43, 5.45), P(hx + s * 1.15, -1.6, 5.7), P(hx + s * 1.42, -1.75, 5.85)],
             0.09, seg=8, up=(0, 1, 0))
        tube("Antler", [P(hx + s * 1.02, -1.28, 6.0), P(hx + s * 0.95, -1.5, 6.4), P(hx + s * 0.85, -1.6, 6.65)],
             0.08, seg=8, up=(0, 1, 0))
    # red collar with a gold bell, red strap around the body
    tube("Red", [P(0.6 * math.cos(a), -1.2 + 0.55 * math.sin(a), 3.15) for a in [2 * math.pi * i / 18 for i in range(18)]],
         0.13, seg=8, closed=True)
    sph("Gold", 0.25, P(0, -1.82, 2.9), seg=12, rings=8)
    sph("Coal", (0.12, 0.05, 0.04), P(0, -2.06, 2.84), seg=8, rings=4)
    tube("Red", [P(0.98 * math.cos(a), -0.35, 2.55 + 0.98 * math.sin(a)) for a in [2 * math.pi * i / 20 for i in range(20)]],
         0.11, seg=8, closed=True, up=(0, 1, 0))
    for s in (-1, 1):
        sph("Gold", 0.16, P(s * 1.02, -0.35, 2.75), seg=10, rings=6)
    return P

for s in (-1, 1):
    P = deer(s * 1.6, -8.0, -s)
    # reins from the collar back to the prow
    tube("Red", [P(s * 0.5, -1.0, 3.2), P(s * 0.7, 1.2, 2.75), (s * 2.0, -4.2, 2.9)], 0.09, seg=6, up=(1, 0, 0))

objs = []
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(f"{model}__{mat}")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{model}__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.append(ob)
tris = {o.name.split("__")[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("tris", sum(tris.values()), tris)
lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
print("size", [round(v, 2) for v in (hi - lo)], "lo", [round(v, 2) for v in lo], "hi", [round(v, 2) for v in hi])
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "SantaSleigh_v1.glb"), export_format='GLB', use_selection=True)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x, scene.render.resolution_y = 900, 640
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
mid = (lo + hi) / 2
for name, direction, scale in (("angle", (-1, -0.8, 0.45), 17), ("side", (-1, 0, 0.08), 17), ("front", (0.25, -1, 0.25), 15)):
    d = Vector(direction).normalized()
    cam_ob.location = mid + d * 60
    cam_ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = scale
    scene.render.filepath = os.path.join(OUT, f"preview_{name}_v1.png")
    bpy.ops.render.render(write_still=True)
