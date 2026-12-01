# Christmas skin of the x100 lucky clover scarecrow (CHRISTMAS_X100_SKIN.md, design A "Santa clover"). 2026-11-29
# Run:  blender.exe -b --factory-startup -P build_christmas_clover.py -- <outdir>
# Units: 1 = 1 stud, about 7.8 tall like LuckyCloverTemplate. Origin = base centre, front = -Y, +Z up.
# Objects are named "Clover__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "christmas_decor", "build_christmas_decor.py"),
           encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COLOR_TABLE = '''COLORS = {
    "Leaf": (96, 196, 92), "LeafDark": (58, 148, 72), "Eye": (36, 34, 46), "Snow": (246, 250, 255),
    "Pink": (248, 146, 168), "Red": (214, 44, 56), "Gold": (246, 192, 56),
}
'''
helpers = helpers[:helpers.index("COLORS = {")] + COLOR_TABLE + helpers[helpers.index("MATS = {}"):]
exec(helpers)
MODEL = "Clover"
HZ = 4.6  # head centre height

# stem + snowy ground mound
tube("LeafDark", [(0.16 * math.sin(math.pi * i / 12), 0, 0.1 + 3.3 * i / 12) for i in range(13)], 0.3, seg=12, up=(0, 1, 0))
sph("Snow", (1.25, 1.15, 0.32), (0, 0, 0.1), seg=24, rings=12)

def heart_leaf(mat, direction, length=2.85, half=1.5, thick=0.56, seg=56, layers=8):
    """puffy heart-shaped leaflet, point at the head centre, lobes outward"""
    bm = target(mat)
    d = Vector((math.cos(direction), 0, math.sin(direction)))
    p = Vector((-math.sin(direction), 0, math.cos(direction)))
    out = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        hx = 16 * math.sin(t) ** 3
        hy = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        out.append(((hy + 17) / 29 * length, hx / 16 * half))
    cu = length * 0.6
    rings = []
    for k in range(-layers + 1, layers):
        phi = k / layers * math.pi / 2
        sc = math.cos(phi) ** 0.45
        y = thick * math.sin(phi)
        rings.append([bm.verts.new(Vector((0, y, HZ)) + d * (cu + (u - cu) * sc) + p * (v * sc)) for u, v in out])
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(seg):
            f = bm.faces.new((r0[i], r0[(i + 1) % seg], r1[(i + 1) % seg], r1[i]))
            f.smooth = True
            faces.append(f)
    for ring, y in ((rings[0], -thick), (rings[-1], thick)):
        mid = bm.verts.new(Vector((0, y, HZ)) + d * cu)
        for i in range(seg):
            f = bm.faces.new((mid, ring[i], ring[(i + 1) % seg]))
            f.smooth = True
            faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=faces)

# four heart-shaped leaves + centre
for k in range(4):
    a = math.pi / 4 + k * math.pi / 2
    d = Vector((math.cos(a), 0, math.sin(a)))
    heart_leaf("Leaf", a)
    for face in (-1, 1):
        tube("LeafDark", [(d.x * t, face * 0.57, HZ + d.z * t) for t in (1.2, 1.45, 1.7, 1.95)], 0.06, seg=8, up=(0, 1, 0))
sph("Leaf", (1.5, 1.02, 1.45), (0, 0, HZ), seg=36, rings=24)

def fy(x, z, lift=0.0):
    """front surface (-Y) of the centre ball"""
    k = max(0.0, 1 - (x / 1.5) ** 2 - ((z - HZ) / 1.45) ** 2)
    return -(1.02 * math.sqrt(k) + lift)

def taper(mat, pts, radii, seg=24):
    """smooth tapering sweep in the XZ plane (hat)"""
    bm = target(mat)
    pts = [Vector(q) for q in pts]
    rings = []
    for i, q in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = t.cross(Vector((0, 1, 0))).normalized()
        v = u.cross(t).normalized()
        rings.append([bm.verts.new(q + (u * math.cos(2 * math.pi * j / seg) + v * math.sin(2 * math.pi * j / seg)) * radii[i])
                      for j in range(seg)])
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for j in range(seg):
            f = bm.faces.new((r0[j], r0[(j + 1) % seg], r1[(j + 1) % seg], r1[j]))
            f.smooth = True
            faces.append(f)
    faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

# face
for x in (-0.55, 0.55):
    sph("Eye", (0.24, 0.13, 0.3), (x, fy(x, 4.72), 4.72), seg=20, rings=12)
    sph("Snow", 0.085, (x - 0.06, fy(x, 4.72, 0.12), 4.84), seg=10, rings=6)
    sph("Snow", 0.04, (x + 0.08, fy(x, 4.72, 0.12), 4.62), seg=8, rings=5)
for x in (-0.94, 0.94):
    sph("Pink", (0.25, 0.08, 0.15), (x, fy(x, 4.3, -0.01), 4.3), seg=16, rings=10)
tube("Eye", [(x, fy(x, 4.2 + 1.3 * x * x, 0.03), 4.2 + 1.3 * x * x) for x in [-0.27 + 0.09 * i for i in range(7)]], 0.05)

# snow resting on the two upper leaves
for s_ in (-1, 1):
    sph("Snow", (0.6, 0.55, 0.22), (s_ * 1.42, 0, 6.92), rot=(0, s_ * 8, 0), seg=22, rings=12)
    for dx, z in ((-0.4, 6.82), (0.42, 6.8), (0.05, 6.84)):
        sph("Snow", (0.24, 0.4, 0.18), (s_ * (1.42 + dx), -0.2, z), seg=14, rings=8)

# santa hat in the top notch, tip flopping to one side
BZ = 6.15
tube("Snow", [(0.86 * math.cos(g), 0.86 * math.sin(g) - 0.05, BZ) for g in [2 * math.pi * i / 36 for i in range(36)]], 0.24, seg=12, closed=True)
path = [(0, BZ), (0.0, BZ + 0.4), (0.05, BZ + 0.8), (0.18, BZ + 1.15), (0.42, BZ + 1.38), (0.74, BZ + 1.4), (1.02, BZ + 1.22), (1.18, BZ + 0.92), (1.24, BZ + 0.68)]
taper("Red", [(x, -0.05, z) for x, z in path], [0.82, 0.68, 0.53, 0.4, 0.31, 0.25, 0.2, 0.16, 0.13])
sph("Snow", 0.33, (1.27, -0.05, BZ + 0.52), seg=18, rings=12)

# scarf around the neck (red with white stripes), two short tails, gold bell
SZ = 2.4
ring = [2 * math.pi * i / 48 for i in range(49)]
for n, i in enumerate(range(0, 48, 4)):
    tube("Red" if n % 3 else "Snow", [(0.74 * math.cos(g), 0.66 * math.sin(g), SZ) for g in ring[i:i + 5]], 0.27, seg=12)
for s in (-1, 1):
    pts = [Vector((s * 0.2, -0.86, SZ - 0.05)), Vector((s * 0.55, -0.98, SZ - 0.5)), Vector((s * 0.8, -0.98, SZ - 1.05))]
    tube("Red", pts, 0.19, seg=12, up=(0, 1, 0))
    tube("Snow", [pts[2], pts[2] + Vector((s * 0.09, 0, -0.2))], 0.2, seg=12, up=(0, 1, 0))
sph("Red", (0.24, 0.2, 0.22), (0, -0.92, SZ - 0.06))
sph("Gold", 0.36, (0, -0.86, SZ - 0.62), seg=22, rings=14)
tube("Gold", [(0.365 * math.cos(g), -0.86 + 0.365 * math.sin(g), SZ - 0.62) for g in [2 * math.pi * i / 28 for i in range(28)]], 0.045, closed=True)
sph("Eye", (0.07, 0.05, 0.1), (0, -1.2, SZ - 0.78), seg=8, rings=6)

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
print("tris", sum(tris.values()), "max part", max(tris.values()))
lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
print("size", [round(v, 2) for v in (hi - lo)], "minz", round(lo.z, 2))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "ChristmasClover.glb"), export_format='GLB', use_selection=True)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 700
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
mid = (lo + hi) / 2
for name, direction in (("front", (0, -1, 0.06)), ("angle", (0.5, -1, 0.25))):
    d = Vector(direction).normalized()
    cam_ob.location = mid + d * 60
    cam_ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = max((hi - lo).x, (hi - lo).z) * 1.12
    scene.render.filepath = os.path.join(OUT, f"preview_{name}.png")
    bpy.ops.render.render(write_still=True)
