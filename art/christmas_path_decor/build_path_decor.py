# Christmas path decor (CHRISTMAS_PATH_DECOR.md, option A: 3 props mixed along the paths). 2026-11-30
# Run:  blender.exe -b --factory-startup -P build_path_decor.py -- <outdir>
# Units: 1 = 1 stud, +Z up, front = -Y. Origin = ground centre. Low poly (phone): each prop <= ~700 tris.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
exec(helpers)

def snow_mound(r):
    sph("Snow", (r, r * 0.9, 0.35), (0, 0, 0.05), seg=10, rings=5)

# ---------------------------------------------------------------- mini pine with snow, baubles, star (~6 studs)
def mini_tree():
    snow_mound(1.6)
    cyl("Trunk", 0.35, 0.3, 0.9, (0, 0, 0.6), seg=6)
    tiers = [(1.7, 0.9, 2.2, "Pine"), (1.35, 2.2, 2.0, "Pine"), (1.0, 3.4, 1.8, "Pine")]
    for R, z0, h, mat in tiers:
        prof = [(0.02, z0 + 0.4), (R, z0), (R * 0.6, z0 + h * 0.4), (R * 0.25, z0 + h * 0.75), (0.02, z0 + h)]
        lathe(mat, prof, seg=18, wave=0.05, lobes=6)
        for k in range(6):
            a = 2 * math.pi * k / 6
            sph("Snow", (0.26, 0.42, 0.15), (R * 0.98 * math.cos(a), R * 0.98 * math.sin(a), z0 - 0.02),
                rot=(0, 0, math.degrees(a) + 90), seg=8, rings=4)
    for i, (mat, z, a) in enumerate((("Red", 1.4, 0.3), ("Gold", 1.6, 2.4), ("Red", 1.3, 4.4),
                                     ("Gold", 2.7, 1.3), ("Red", 2.8, 3.5), ("Gold", 3.8, 0.0), ("Red", 3.9, 2.6))):
        R = next(R * (1 - (z - z0) / h) for R, z0, h, _ in reversed(tiers) if z >= z0)
        rr = R * 0.82 + 0.12
        sph(mat, 0.22, (rr * math.cos(a), rr * math.sin(a), z), seg=6, rings=4)
    star("Gold", (0, 0, 5.55), 0.62, 0.28, 0.18)

# ---------------------------------------------------------------- pair of crossed candy canes with a bow (~4 studs)
def cane(lean, flip):
    path = [Vector((0, 0, 3.0 * i / 8)) for i in range(9)]
    for i in range(1, 9):
        a = math.pi - math.pi * i / 8
        path.append(Vector((0.55 + 0.55 * math.cos(a), 0, 3.0 + 0.55 * math.sin(a))))
    path.append(Vector((1.1, 0, 2.85)))
    M = Matrix.Rotation(math.radians(lean), 3, 'Y') @ Matrix.Diagonal((flip, 1, 1))
    pts = [M @ p for p in path]
    step = 2
    for n, i in enumerate(range(0, len(pts) - 1, step)):
        tube("Red" if n % 2 == 0 else "Snow", pts[i:i + step + 1], 0.2, seg=6, up=(0, 1, 0))
    sph("Red", 0.2, pts[-1], seg=6, rings=4)

def candy_canes():
    snow_mound(1.3)
    cane(-14, -1)   # leans to +x, crook curls outward to -x side... mirrored pair
    cane(14, 1)
    # green bow + holly where they cross
    for s in (-1, 1):
        sph("Green", (0.34, 0.12, 0.22), (s * 0.3, -0.25, 1.75), rot=(0, s * 20, 0), seg=8, rings=5)
    sph("Red", 0.14, (0, -0.3, 1.75), seg=8, rings=5)

# ---------------------------------------------------------------- small gift pile (~2.5 studs)
def gift_at(body, ribbon, s, loc, yaw):
    x, y, z = loc
    R = Matrix.Rotation(math.radians(yaw), 3, 'Z')
    def P(dx, dy, dz):
        v = R @ Vector((dx, dy, dz))
        return (x + v.x, y + v.y, z + v.z)
    box(body, (s, s, s * 0.85), P(0, 0, s * 0.425), bevel=0.0, rot=(0, 0, yaw))
    box(ribbon, (s * 0.2, s * 1.03, s * 0.87), P(0, 0, s * 0.425), bevel=0.0, rot=(0, 0, yaw))
    box(ribbon, (s * 1.03, s * 0.2, s * 0.87), P(0, 0, s * 0.425), bevel=0.0, rot=(0, 0, yaw))
    for side in (-1, 1):
        sph(ribbon, (s * 0.2, s * 0.09, s * 0.14), P(side * s * 0.16, 0, s * 0.9), rot=(0, side * -25, yaw), seg=6, rings=4)
    sph(ribbon, s * 0.08, P(0, 0, s * 0.88), seg=6, rings=4)

def gift_pile():
    snow_mound(1.6)
    gift_at("Red", "Gold", 1.5, (0.15, 0.25, 0.1), 12)
    gift_at("Green", "Red", 1.05, (-1.0, -0.45, 0.1), -20)
    gift_at("Blue", "Snow", 0.85, (0.95, -0.75, 0.1), 35)
    gift_at("Pink", "Gold", 0.7, (0.1, 0.2, 1.4), -8)

MODELS = {"PathTree": mini_tree, "PathCanes": candy_canes, "PathGifts": gift_pile}
for name, fn in MODELS.items():
    MODEL = name
    fn()

objs = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(f"{model}__{mat}")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{model}__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.setdefault(model, []).append(ob)

for model, group in objs.items():
    tris = sum(len(p.vertices) - 2 for o in group for p in o.data.polygons)
    pts = [o.matrix_world @ Vector(c) for o in group for c in o.bound_box]
    size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 2) for i in range(3)]
    print(model, "tris", tris, "parts", len(group), "size", size)
    bpy.ops.object.select_all(action='DESELECT')
    for o in group:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB', use_selection=True)

# one preview with the three side by side (after export, so offsets do not reach the GLBs)
for i, model in enumerate(MODELS):
    for o in objs[model]:
        o.location.x += (i - 1) * 5.0
scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x, scene.render.resolution_y = 1000, 560
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam.ortho_scale = 16.5
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
mid = Vector((0, 0, 2.8))
d = Vector((0.3, -1, 0.35)).normalized()
cam_ob.location = mid + d * 60
cam_ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
scene.render.filepath = os.path.join(OUT, "preview_all.png")
bpy.ops.render.render(write_still=True)
