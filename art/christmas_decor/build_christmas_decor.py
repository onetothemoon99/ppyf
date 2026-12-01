# Christmas 2026 decor kit (CHRISTMAS_EVENT.md phase 1+2). 2026-11-29
# Run:  blender.exe -b --factory-startup -P build_christmas_decor.py -- <outdir>
# Units: 1 Blender unit = 1 stud. +Z up, front = -Y. Origin = base centre (LanternHead: centre).
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Bulb* / Star / Glow are meant to be Neon in Studio.
# BigTree bulbs are split by height (Bulb1 = bottom, Bulb2 = middle, Bulb3 = top) + Star, so the
# community-tree activity (phase 2) can light the tree step by step.
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
random.seed(25)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "PineDark": (30, 108, 66), "Pine": (46, 140, 80), "PineLight": (76, 170, 100), "Trunk": (130, 84, 52),
    "Snow": (246, 250, 255), "Gold": (240, 190, 66), "Red": (214, 44, 56), "Green": (44, 150, 88),
    "Blue": (86, 160, 232), "Pink": (248, 150, 180), "Coal": (44, 40, 48), "Carrot": (242, 134, 46),
    "Wood": (140, 96, 62), "Star": (255, 216, 84), "Glow": (255, 214, 140),
    "Bulb1": (255, 92, 92), "Bulb2": (255, 206, 84), "Bulb3": (110, 196, 255),
}
MATS = {}
for name, rgb in COLORS.items():
    m = bpy.data.materials.new(name)
    col = tuple(lin(v) for v in rgb) + (1.0,)
    m.diffuse_color = col
    MATS[name] = m

BM = {}
MODEL = "X"

def target(mat):
    assert mat in COLORS, mat
    return BM.setdefault((MODEL, mat), bmesh.new())

def xf(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    S = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    return Matrix.Translation(Vector(loc)) @ Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix().to_4x4() @ S

def sph(mat, scale, loc, rot=(0, 0, 0), seg=14, rings=9):
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=xf(loc, rot, scale))
    for v in r["verts"]:
        for f in v.link_faces:
            f.smooth = True

def cyl(mat, r1, r2, depth, loc, rot=(0, 0, 0), seg=16):
    r = bmesh.ops.create_cone(target(mat), cap_ends=True, cap_tris=False, segments=seg, radius1=r1,
                              radius2=max(r2, 0.0001), depth=depth, matrix=xf(loc, rot))
    for v in r["verts"]:
        for f in v.link_faces:
            if len(f.verts) == 4:
                f.smooth = True

def box(mat, size, loc, bevel=0.08, rot=(0, 0, 0)):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    if bevel:
        bmesh.ops.bevel(tmp, geom=tmp.edges[:] + tmp.verts[:], offset=bevel, segments=2, affect='EDGES', profile=0.5)
    bmesh.ops.transform(tmp, matrix=xf(loc, rot), verts=tmp.verts)
    me = bpy.data.meshes.new("tmp")
    tmp.to_mesh(me)
    tmp.free()
    target(mat).from_mesh(me)
    bpy.data.meshes.remove(me)

def tube(mat, pts, radius, seg=8, closed=False, up=(0, 0, 1)):
    # up = a vector that is never parallel to the path, so the cross-section does not twist
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[(i + 1) % n] - pts[(i - 1) % n]) if closed else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        t.normalize()
        a = t.cross(Vector(up))
        if a.length < 1e-4:
            a = t.cross(Vector((0, 1, 0)))
        a.normalize()
        b = a.cross(t).normalized()
        rings.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * radius)
                      for k in range(seg)])
    faces = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    if not closed:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def lathe(mat, prof, seg=40, wave=0.0, lobes=0):
    """Revolve (r, z) around +Z. wave/lobes = soft scalloped edge on the widest points."""
    bm = target(mat)
    rmax = max(r for r, _ in prof)
    rings = []
    for r, z in prof:
        k_w = (r / rmax) ** 3
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            s = math.cos(a * lobes) if lobes else 0.0
            rr = r * (1 + wave * s * k_w)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), z - wave * 2.2 * s * k_w)))
        rings.append(ring)
    faces = []
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def star(mat, center, R, r, depth):
    bm = target(mat)
    c = Vector(center)
    outline = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        rr = R if k % 2 == 0 else r
        outline.append(Vector((rr * math.cos(a), 0, rr * math.sin(a))))
    front = bm.verts.new(c + Vector((0, -depth, 0)))
    back = bm.verts.new(c + Vector((0, depth, 0)))
    ring = [bm.verts.new(c + p) for p in outline]
    faces = []
    for k in range(10):
        faces.append(bm.faces.new((front, ring[k], ring[(k + 1) % 10])))
        faces.append(bm.faces.new((back, ring[(k + 1) % 10], ring[k])))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def bow(mat, center, s):
    c = Vector(center)
    for side in (-1, 1):
        pts = []
        for i in range(14):
            a = 2 * math.pi * i / 14
            pts.append(c + Vector((side * (s + s * math.cos(a)), 0, s * 0.62 * math.sin(a) + side * 0 + s * 0.45 * (1 + math.cos(a)))))
        tube(mat, pts, s * 0.24, closed=True, up=(0, 1, 0))
    sph(mat, s * 0.42, c)

# ---------------------------------------------------------------- big community tree (~24 studs)
def big_tree():
    # base: red planter with gold bands
    cyl("Red", 3.1, 3.6, 2.2, (0, 0, 1.1), seg=32)
    for z, r in ((0.15, 3.18), (2.2, 3.66)):
        tube("Gold", [(r * math.cos(a), r * math.sin(a), z) for a in [2 * math.pi * k / 40 for k in range(40)]], 0.22, closed=True)
    cyl("Snow", 3.45, 3.0, 0.35, (0, 0, 2.35), seg=32)
    cyl("Trunk", 1.3, 1.1, 2.4, (0, 0, 3.4))
    tiers = [(8.0, 3.8, 6.6, "PineDark"), (6.7, 7.4, 6.0, "Pine"), (5.4, 10.8, 5.4, "PineDark"),
             (4.1, 14.0, 4.8, "Pine"), (2.8, 17.0, 4.4, "PineLight")]
    def surface(z):
        best = 0.0
        for R, z0, h, _ in tiers:
            t = (z - z0) / h
            if 0 <= t <= 1:
                best = max(best, R * (1 - t) ** 1.15)
        return best
    for R, z0, h, mat in tiers:
        prof = [(0.02, z0 + 0.9), (R * 0.7, z0 + 0.35), (R, z0), (R * 0.93, z0 + 0.45)]
        prof += [(R * (1 - t) ** 1.15, z0 + h * t) for t in (0.2, 0.36, 0.54, 0.72, 0.88)]
        prof += [(0.02, z0 + h)]
        lathe(mat, prof, wave=0.06, lobes=10)
        # snow on the rim
        for k in range(10):
            a = 2 * math.pi * k / 10
            sph("Snow", (0.55, R * 0.16, 0.24), (R * 0.99 * math.cos(a), R * 0.99 * math.sin(a), z0 - 0.1),
                rot=(0, 0, math.degrees(a) + 90 - 90), seg=10, rings=6)
    # gold garland spiral
    pts = []
    for i in range(150):
        t = i / 149
        z = 4.4 + 15.2 * t
        a = t * math.pi * 2 * 4.2
        rr = surface(z) + 0.18
        pts.append((rr * math.cos(a), rr * math.sin(a), z))
    tube("Gold", pts, 0.14, seg=6)
    # bulbs, split by height
    def scatter(z_lo, z_hi, n, size, mat, phase):
        for i in range(n):
            z = z_lo + (z_hi - z_lo) * ((i * 0.618 + phase) % 1.0)
            a = i * 2.39996 + phase * 6
            rr = surface(z) + size * 0.45
            sph(mat, size, (rr * math.cos(a), rr * math.sin(a), z), seg=10, rings=6)
    scatter(4.2, 8.8, 34, 0.32, "Bulb1", 0.0)
    scatter(9.0, 14.6, 26, 0.3, "Bulb2", 0.37)
    scatter(14.8, 20.0, 16, 0.27, "Bulb3", 0.71)
    # baubles
    for i, mat in enumerate(["Red", "Blue", "Gold", "Pink"] * 7):
        z = 4.6 + 14.4 * ((i * 0.381 + 0.13) % 1.0)
        a = i * 1.92 + 0.9
        rr = surface(z) + 0.3
        p = (rr * math.cos(a), rr * math.sin(a), z)
        sph(mat, 0.55, p, seg=12, rings=8)
        cyl("Gold", 0.16, 0.16, 0.2, (p[0], p[1], p[2] + 0.58), seg=8)
    cyl("Gold", 0.32, 0.2, 0.8, (0, 0, 21.7), seg=10)
    star("Star", (0, 0, 23.4), 1.9, 0.85, 0.55)

# ---------------------------------------------------------------- gift boxes
def gift(body, ribbon, s=2.0):
    box(body, (s, s, s * 0.8), (0, 0, s * 0.4), bevel=0.1)
    box(body, (s * 1.1, s * 1.1, s * 0.22), (0, 0, s * 0.86), bevel=0.08)
    for sx, sy in ((0.2, 1.03), (1.03, 0.2)):
        box(ribbon, (s * sx, s * sy, s * 0.8), (0, 0, s * 0.4), bevel=0.02)
    for sx, sy in ((0.2, 1.13), (1.13, 0.2)):
        box(ribbon, (s * sx, s * sy, s * 0.24), (0, 0, s * 0.865), bevel=0.02)
    bow(ribbon, (0, 0, s * 1.04), s * 0.17)

# ---------------------------------------------------------------- snowman (~5 studs)
def snowman():
    sph("Snow", (1.55, 1.5, 1.35), (0, 0, 1.25), seg=24, rings=16)
    sph("Snow", (1.1, 1.05, 1.0), (0, 0, 2.9), seg=24, rings=16)
    sph("Snow", 0.98, (0, 0, 4.4), seg=24, rings=16)
    for x in (-0.34, 0.34):
        sph("Coal", (0.13, 0.08, 0.16), (x, -0.9, 4.6))
        sph("Snow", 0.04, (x + 0.04, -0.98, 4.66), seg=8, rings=5)
        sph("Pink", (0.17, 0.07, 0.1), (x * 1.75, -0.84, 4.3))
    cyl("Carrot", 0.16, 0.01, 0.65, (0, -1.22, 4.38), rot=(90, 0, 0), seg=12)
    tube("Coal", [(x, -0.93 + 0.12 * x * x, 4.08 + 0.55 * x * x) for x in [-0.3 + 0.1 * i for i in range(7)]], 0.04)
    for z in (3.3, 2.9, 2.5):
        sph("Coal", 0.11, (0, -1.05 if z == 2.9 else -0.97, z))
    tube("Red", [(0.82 * math.cos(a), 0.8 * math.sin(a), 3.66) for a in [2 * math.pi * k / 30 for k in range(30)]], 0.23, closed=True)
    tube("Red", [(0.5, -0.82, 3.62), (0.62, -1.08, 3.1), (0.66, -1.12, 2.5)], 0.2)
    for side in (-1, 1):
        tube("Wood", [(side * 1.0, 0, 3.1), (side * 1.85, -0.1, 3.55), (side * 2.35, -0.15, 4.1)], 0.09)
        tube("Wood", [(side * 1.85, -0.1, 3.55), (side * 2.4, -0.2, 3.6)], 0.07)
    # santa hat
    cyl("Red", 0.78, 0.28, 0.85, (0.08, 0, 5.52), rot=(0, 10, 0), seg=20)
    tube("Red", [(0.16, 0, 5.9), (0.45, 0, 6.15), (0.85, 0, 5.95)], 0.2)
    sph("Snow", 0.26, (0.95, 0, 5.85))
    tube("Snow", [(0.76 * math.cos(a), 0.76 * math.sin(a), 5.12 - 0.12 * math.cos(a)) for a in [2 * math.pi * k / 30 for k in range(30)]], 0.17, closed=True)

# ---------------------------------------------------------------- candy cane (~5 studs)
def candy_cane():
    path = [Vector((0, 0, 3.8 * i / 30)) for i in range(31)]
    for i in range(1, 21):
        a = math.pi - math.pi * i / 20
        path.append(Vector((0.85 + 0.85 * math.cos(a), 0, 3.8 + 0.85 * math.sin(a))))
    for i in range(1, 5):
        path.append(Vector((1.7, 0, 3.8 - 0.12 * i)))
    step = 4
    for n, i in enumerate(range(0, len(path) - 1, step)):
        # overlap one point so neighbouring stripes share the same end ring
        tube("Red" if n % 2 == 0 else "Snow", path[i:i + step + 1], 0.27, seg=12, up=(0, 1, 0))
    sph("Red", 0.27, path[-1])
    bow("Green", (0, -0.34, 3.0), 0.26)
    sph("Snow", (0.85, 0.85, 0.28), (0, 0, 0.1))

# ---------------------------------------------------------------- street lantern head (~2 studs, origin = centre)
def lantern_head():
    sph("Glow", (0.62, 0.62, 0.7), (0, 0, 0), seg=20, rings=14)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        tube("Red", [(0.66 * math.sin(t) * math.cos(a), 0.66 * math.sin(t) * math.sin(a), -0.74 * math.cos(t))
                     for t in [0.35 + (math.pi - 0.7) * i / 10 for i in range(11)]], 0.07,
             up=(-math.sin(a), math.cos(a), 0))
    cyl("Red", 0.4, 0.4, 0.2, (0, 0, -0.74))
    cyl("Red", 0.78, 0.3, 0.42, (0, 0, 0.82), seg=20)
    sph("Snow", (0.62, 0.62, 0.24), (0, 0, 1.02))
    for k in range(7):
        a = 2 * math.pi * k / 7
        sph("Snow", (0.15, 0.15, 0.11 + 0.08 * (k % 2)), (0.7 * math.cos(a), 0.7 * math.sin(a), 0.63), seg=8, rings=5)
    for side in (-1, 1):
        sph("Green", (0.38, 0.1, 0.17), (side * 0.35, -0.72, 0.66), rot=(0, side * -20, 0))
    for x, z in ((-0.08, 0.66), (0.1, 0.68), (0.0, 0.55)):
        sph("Red", 0.1, (x, -0.8, z), seg=8, rings=5)
    sph("Gold", 0.13, (0, 0, -0.95))

# ---------------------------------------------------------------- fence-post topper (~1 stud): snow cap with holly
def post_topper():
    sph("Snow", (0.55, 0.55, 0.3), (0, 0, 0.12))
    for k in range(3):
        a = -math.pi / 2 + (k - 1) * 1.9
        sph("Green", (0.36, 0.17, 0.07), (0.27 * math.cos(a), 0.27 * math.sin(a), 0.42), rot=(0, -12, math.degrees(a)))
    for x, y in ((-0.1, -0.03), (0.1, -0.03), (0.0, 0.12)):
        sph("Red", 0.13, (x, y, 0.5), seg=10, rings=6)

MODELS = {
    "BigTree": big_tree,
    "GiftRed": lambda: gift("Red", "Gold"),
    "GiftGreen": lambda: gift("Green", "Red"),
    "GiftBlue": lambda: gift("Blue", "Snow"),
    "Snowman": snowman,
    "CandyCane": candy_cane,
    "LanternHead": lantern_head,
    "PostTopper": post_topper,
}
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

# previews (Workbench, front three-quarter)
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
    direction = Vector((0.35, -1, 0.28)).normalized()
    cam_ob.location = mid + direction * 80
    cam_ob.rotation_euler = (-direction).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = max((hi - lo).x, (hi - lo).z) * 1.18
    scene.render.filepath = os.path.join(OUT, f"preview_{model}.png")
    bpy.ops.render.render(write_still=True)
