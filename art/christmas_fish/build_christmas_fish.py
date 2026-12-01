# Christmas 2026 event fish (CHRISTMAS_PHASE2.md part 3). 2026-11-29
# Run:  blender.exe -b --factory-startup -P build_christmas_fish.py -- <outdir>
# Body length along X, head toward -X, origin = body centre. Side view = from -Y.
# Objects are named "<Fish>__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Star / Glow are meant to be Neon in Studio.
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)

# reuse the mesh helpers of the decor kit (sph, tube, star, ...)
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "christmas_decor", "build_christmas_decor.py"),
           encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

COLOR_TABLE = '''COLORS = {
    "Ice": (150, 206, 250), "IceDeep": (92, 156, 232), "Snow": (246, 250, 255), "Eye": (36, 34, 52),
    "Pink": (248, 146, 176), "Gold": (246, 190, 52), "GoldDeep": (232, 140, 40), "Cream": (255, 240, 196),
    "Red": (214, 44, 56), "Green": (44, 150, 88), "Navy": (56, 66, 150), "Violet": (136, 108, 224),
    "Lavender": (194, 184, 250), "Star": (255, 220, 86), "Glow": (170, 236, 255),
}
'''
a = helpers.index("COLORS = {")
b = helpers.index("MATS = {}")
helpers = helpers[:a] + COLOR_TABLE + helpers[b:]
exec(helpers)

A, B, C = 0.74, 0.48, 0.6   # body half sizes

def side_y(x, z, side, lift=0.0, a=A, b=B, c=C):
    k = max(0.0, 1 - (x / a) ** 2 - (z / c) ** 2)
    return side * (b * math.sqrt(k) + lift)

def prism(mat, outline, thick=0.07, y=0.0):
    """flat fin: outline = [(x, z), ...] in the XZ plane"""
    bm = target(mat)
    front = [bm.verts.new((x, y - thick / 2, z)) for x, z in outline]
    back = [bm.verts.new((x, y + thick / 2, z)) for x, z in outline]
    n = len(outline)
    faces = [bm.faces.new(front), bm.faces.new(list(reversed(back)))]
    for i in range(n):
        faces.append(bm.faces.new((front[i], back[i], back[(i + 1) % n], front[(i + 1) % n])))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def smooth(pts, steps=5):
    """closed Catmull-Rom curve through the outline"""
    out, n = [], len(pts)
    for i in range(n):
        p0, p1, p2, p3 = (Vector((pts[(i + k) % n][0], pts[(i + k) % n][1])) for k in (-1, 0, 1, 2))
        for j in range(steps):
            t = j / steps
            q = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
            out.append((q.x, q.y))
    return out

def scallop_tail(mat, x0, length, height, lobes=3, thick=0.08):
    pts = [(x0, 0.1)]
    steps = 8 * lobes
    for i in range(steps + 1):
        t = i / steps
        z = height * (1 - 2 * t)
        bump = abs(math.sin(math.pi * lobes * t))
        x = x0 + length * (0.72 + 0.28 * bump)
        pts.append((x, z))
    pts.append((x0, -0.1))
    prism(mat, pts, thick)

def face_and_fins(body, belly, fin):
    sph(body, (A, B, C), (0, 0, 0), seg=28, rings=18)
    sph(belly, (0.66, 0.49, 0.36), (-0.02, 0, -0.23), seg=24, rings=14)
    for s in (-1, 1):
        ex, ez = -0.44, 0.1
        ey = side_y(ex, ez, s)
        sph("Eye", (0.13, 0.08, 0.155), (ex, ey, ez), seg=16, rings=10)
        sph("Snow", 0.045, (ex - 0.03, ey + s * 0.075, ez + 0.055), seg=10, rings=6)
        sph("Snow", 0.022, (ex + 0.04, ey + s * 0.075, ez - 0.05), seg=8, rings=5)
        sph("Pink", (0.1, 0.05, 0.065), (-0.37, side_y(-0.37, -0.11, s, -0.005), -0.11), seg=12, rings=8)
        # side fin
        sph(fin, (0.2, 0.05, 0.12), (0.16, s * 0.52, -0.2), rot=(0, 25, s * 14), seg=16, rings=10)
    tube("Eye", [(-0.718, y, -0.08 + 1.6 * y * y) for y in [-0.09 + 0.03 * i for i in range(7)]], 0.018, up=(1, 0, 0))

def snowflake(mat, cx, cz, r, s, thick=0.024):
    def p(x, z):
        return (x, side_y(x, z, s, 0.012), z)
    for k in range(6):
        ang = math.pi / 2 + k * math.pi / 3
        dx, dz = math.cos(ang), math.sin(ang)
        tube(mat, [p(cx + dx * r * i / 4, cz + dz * r * i / 4) for i in range(5)], thick, seg=6, up=(0, 1, 0))
        mx, mz = cx + dx * r * 0.6, cz + dz * r * 0.6
        for turn in (-0.8, 0.8):
            ex, ez = math.cos(ang + turn), math.sin(ang + turn)
            tube(mat, [p(mx, mz), p(mx + ex * r * 0.3, mz + ez * r * 0.3)], thick * 0.8, seg=6, up=(0, 1, 0))

# ---------------------------------------------------------------- Rare: snowflake fish
def snowflake_fish():
    face_and_fins("Ice", "Snow", "IceDeep")
    scallop_tail("IceDeep", 0.62, 0.56, 0.48)
    prism("IceDeep", [(-0.1, 0.52), (0.02, 0.86), (0.14, 0.68), (0.28, 0.82), (0.42, 0.42)])
    for s in (-1, 1):
        snowflake("Snow", 0.17, 0.08, 0.25, s)
        for x, z in ((0.47, -0.03), (-0.06, 0.34), (0.43, 0.26)):
            sph("Snow", 0.032, (x, side_y(x, z, s, 0.004), z), seg=8, rings=5)
    # snow cap
    sph("Snow", (0.27, 0.25, 0.11), (-0.3, 0, 0.55))
    for k in range(6):
        g = 2 * math.pi * k / 6
        sph("Snow", 0.075, (-0.3 + 0.22 * math.cos(g), 0.2 * math.sin(g), 0.52), seg=8, rings=5)

# ---------------------------------------------------------------- Legendary: golden bell fish
def golden_bell_fish():
    face_and_fins("Gold", "Cream", "GoldDeep")
    scallop_tail("GoldDeep", 0.62, 0.66, 0.56, lobes=3)
    scallop_tail("Gold", 0.6, 0.46, 0.34, lobes=3, thick=0.11)
    prism("GoldDeep", [(-0.08, 0.52), (0.16, 0.9), (0.3, 0.74), (0.5, 0.8), (0.46, 0.4)])
    # red ribbon collar behind the face
    x = -0.13
    k = math.sqrt(1 - (x / A) ** 2)
    tube("Red", [(x, (B * k + 0.025) * math.cos(g), (C * k + 0.015) * math.sin(g)) for g in [2 * math.pi * i / 40 for i in range(40)]],
         0.055, closed=True, up=(1, 0, 0))
    # jingle bell under the chin
    sph("Gold", 0.17, (-0.2, 0, -0.74), seg=18, rings=12)
    tube("GoldDeep", [(-0.2 + 0.172 * math.cos(g), 0.172 * math.sin(g), -0.74) for g in [2 * math.pi * i / 24 for i in range(24)]], 0.022, closed=True)
    for y in (-0.15, 0.15):
        sph("Eye", (0.03, 0.03, 0.05), (-0.2, y, -0.8), seg=8, rings=5)
    cyl("Red", 0.05, 0.05, 0.1, (-0.17, 0, -0.58), seg=8)
    # holly on the head
    for side in (-1, 1):
        sph("Green", (0.2, 0.1, 0.06), (-0.26 + side * 0.17, 0, 0.6), rot=(0, side * -18, 0))
    for bx, by, bz in ((-0.3, -0.06, 0.65), (-0.21, -0.06, 0.65), (-0.26, 0.05, 0.68)):
        sph("Red", 0.065, (bx, by, bz), seg=10, rings=6)
    for s in (-1, 1):
        for x2, z in ((0.14, 0.18), (0.36, 0.03), (0.14, -0.04), (0.36, 0.27)):
            tube("Cream", [(x2 + 0.08 * math.cos(g), side_y(x2 + 0.08 * math.cos(g), z + 0.08 * math.sin(g), s, 0.004), z + 0.08 * math.sin(g))
                           for g in [math.pi * 0.5 + math.pi * i / 8 for i in range(9)]], 0.016, seg=6, up=(0, 1, 0))

# ---------------------------------------------------------------- Secret: north star fish
def north_star_fish():
    face_and_fins("Navy", "Lavender", "Violet")
    # long flowing twin tail
    prism("Violet", smooth([(0.62, 0.1), (0.94, 0.42), (1.5, 0.74), (1.4, 0.44), (1.08, 0.18), (0.66, -0.06)]), 0.07)
    prism("Violet", smooth([(0.62, -0.1), (0.92, -0.4), (1.44, -0.76), (1.36, -0.46), (1.06, -0.18), (0.66, 0.06)]), 0.07)
    prism("Lavender", smooth([(0.66, 0.08), (1.1, 0.12), (1.56, 0.06), (1.1, -0.12), (0.66, -0.08)]), 0.09)
    prism("Violet", smooth([(-0.06, 0.52), (0.28, 0.9), (0.72, 0.96), (0.52, 0.68), (0.5, 0.36)]), 0.07)
    # north star on a curved stalk above the head
    tube("Violet", [(-0.28, 0, 0.55), (-0.42, 0, 0.8), (-0.64, 0, 0.86), (-0.76, 0, 0.76)], 0.035, up=(0, 1, 0))
    star("Star", (-0.78, 0, 0.68), 0.22, 0.095, 0.075)
    sph("Glow", 0.035, (-1.02, 0, 0.86), seg=8, rings=5)
    sph("Glow", 0.025, (-0.58, 0, 0.54), seg=8, rings=5)
    for s in (-1, 1):
        for x, z, r in ((0.2, 0.15, 0.16), (0.46, -0.02, 0.09), (-0.07, 0.36, 0.07)):
            star("Star", (x, side_y(x, z, s, 0.005), z), r, r * 0.43, 0.035)
        for x, z in ((0.02, 0.1), (0.4, 0.22), (0.3, -0.08), (0.52, 0.12), (0.12, 0.42)):
            sph("Glow", 0.03, (x, side_y(x, z, s, 0.004), z), seg=8, rings=5)

MODELS = {"SnowflakeFish": snowflake_fish, "GoldenBellFish": golden_bell_fish, "NorthStarFish": north_star_fish}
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
    tris = {o.name.split("__")[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in group}
    print(model, "tris", sum(tris.values()), "max part", max(tris.values()))
    bpy.ops.object.select_all(action='DESELECT')
    for o in group:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB', use_selection=True)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 600
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
for model, group in objs.items():
    for m, g in objs.items():
        for o in g:
            o.hide_render = m != model
    pts = [o.matrix_world @ Vector(c) for o in group for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid = (lo + hi) / 2
    direction = Vector((-0.32, -1, 0.2)).normalized()
    cam_ob.location = mid + direction * 40
    cam_ob.rotation_euler = (-direction).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = max((hi - lo).x, (hi - lo).z) * 1.14
    scene.render.filepath = os.path.join(OUT, f"preview_{model}.png")
    bpy.ops.render.render(write_still=True)
