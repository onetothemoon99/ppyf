# Christmas mount-gacha items (CHRISTMAS_MOUNT_GACHA.md): 2 seats + 3 mount accessories. 2026-11-30
# Run:  blender.exe -b --factory-startup -P build_xmas_gacha_items.py -- <outdir>
# Units: 1 = 1 stud, +Z up, front = -Y. Origin = base centre (accessories: bottom centre, ~1 stud big).
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Glow / Fire / Star = Neon in Studio. Seats are added in Studio.
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)
random.seed(1225)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COLOR_TABLE = '''COLORS = {
    "Red": (214, 44, 56), "RedDark": (160, 28, 40), "Gold": (240, 190, 66), "Snow": (246, 250, 255),
    "Green": (44, 150, 88), "Brick": (176, 82, 64), "BrickDark": (130, 58, 48), "Stone": (214, 204, 190),
    "Wood": (140, 96, 62), "WoodDark": (96, 62, 40), "Fire": (255, 150, 50), "Glow": (255, 226, 120),
    "Cocoa": (110, 66, 44), "Mug": (246, 240, 230), "Rug": (196, 56, 64), "Cream": (246, 226, 196),
    "Antler": (176, 124, 82), "Star": (255, 210, 70), "Plaid": (60, 130, 90), "Coal": (44, 40, 48),
}
'''
helpers = helpers[:helpers.index("COLORS = {")] + COLOR_TABLE + helpers[helpers.index("MATS = {}"):]
exec(helpers)

def taper(mat, pts, radii, seg=20, up=(1, 0, 0)):
    """Smooth swept tube with a radius per point (one mesh, no steps). Closed at both ends."""
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(Vector(up)).normalized()
        b = a.cross(t).normalized()
        rings.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * radii[i])
                      for k in range(seg)])
    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def flame(mat, base, h, r, lean=(0, 0)):
    """Teardrop flame: round bottom, pointed tip."""
    pts, radii = [], []
    for i in range(10):
        t = i / 9
        pts.append((base[0] + lean[0] * t * t, base[1] + lean[1] * t * t, base[2] + h * t))
        radii.append(max(0.01, r * math.sin(math.pi * min(1, 0.25 + t * 0.9)) * (1 - t) ** 0.6))
    taper(mat, pts, radii, seg=12)

# ---------------------------------------------------------------- gift box seat (~2.4 wide, lid top ~2.1)
def gift_box_seat():
    box("Red", (2.4, 2.4, 1.75), (0, 0, 0.875), bevel=0.12)
    box("Red", (2.6, 2.6, 0.42), (0, 0, 1.9), bevel=0.12)          # lid
    for rot in (0, 90):                                               # ribbon around box + lid
        box("Gold", (0.42, 2.44, 1.77), (0, 0, 0.875), bevel=0.05, rot=(0, 0, rot))
        box("Gold", (0.44, 2.64, 0.44), (0, 0, 1.9), bevel=0.05, rot=(0, 0, rot))
    # bow sits on the back edge so the seat stays clear
    c = Vector((0, 1.05, 2.25))
    for side in (-1, 1):
        sph("Gold", (0.55, 0.22, 0.38), c + Vector((side * 0.5, 0, 0.18)), rot=(0, side * -25, 0), seg=16, rings=10)
        sph("Gold", (0.16, 0.12, 0.5), c + Vector((side * 0.3, 0.05, -0.25)), rot=(0, side * 30, 0), seg=10, rings=6)
    sph("Gold", 0.24, c + Vector((0, 0, 0.1)), seg=12, rings=8)
    # little snowflake dots on the sides
    for (x, y) in ((-0.75, -1.21), (0.75, -1.21), (-1.21, -0.7), (-1.21, 0.7), (1.21, 0.7), (1.21, -0.7), (-0.75, 1.21), (0.75, 1.21)):
        for z in (0.55, 1.25):
            sph("Snow", (0.12, 0.12, 0.12), (x, y, z), seg=8, rings=5)

# ---------------------------------------------------------------- cocoa fireplace (4 floor cushions in front of a little hearth)
def cocoa_fireplace():
    # hearth at the back (+Y), opening faces -Y
    fy = 3.4
    box("Brick", (5.2, 1.6, 0.5), (0, fy, 0.25), bevel=0.08)                  # hearth step
    for s in (-1, 1):
        box("Brick", (1.2, 1.4, 3.4), (s * 1.9, fy + 0.1, 2.2), bevel=0.1)    # pillars
    box("BrickDark", (2.6, 0.3, 2.2), (0, fy + 0.7, 1.6), bevel=0.02)         # back wall of opening
    box("Brick", (5.0, 1.4, 1.1), (0, fy + 0.1, 4.45), bevel=0.1)             # top
    box("Wood", (5.8, 1.8, 0.35), (0, fy - 0.05, 5.15), bevel=0.08)           # mantel shelf
    box("Brick", (2.0, 1.1, 2.6), (0, fy + 0.25, 6.6), bevel=0.1)             # chimney
    box("Snow", (2.3, 1.4, 0.3), (0, fy + 0.25, 7.95), bevel=0.12)            # snow on chimney
    # brick lines (darker strips)
    for s in (-1, 1):
        for z in (1.0, 1.9, 2.8, 3.7):
            box("BrickDark", (1.22, 0.06, 0.07), (s * 1.9, fy - 0.62, z), bevel=0)
    for z in (4.2, 4.6):
        box("BrickDark", (5.02, 0.06, 0.07), (0, fy - 0.62, z), bevel=0)
    # logs + flames
    for a in (-20, 20):
        cyl("WoodDark", 0.22, 0.22, 1.9, (0, fy + 0.1, 0.75), rot=(0, 90, a), seg=10)
    flame("Fire", (0, fy + 0.1, 0.8), 1.5, 0.5)
    flame("Glow", (0, fy - 0.12, 0.85), 0.9, 0.3)
    for s in (-1, 1):
        flame("Fire", (s * 0.5, fy + 0.15, 0.8), 1.05, 0.34, lean=(s * 0.15, 0))
        flame("Glow", (s * 0.5, fy - 0.05, 0.82), 0.55, 0.18, lean=(s * 0.1, 0))
    # stockings + garland on the mantel
    for x, col in ((-1.7, "Red"), (0, "Green"), (1.7, "Red")):
        box(col, (0.5, 0.3, 0.9), (x, fy - 0.95, 4.6), bevel=0.12)
        box(col, (0.75, 0.3, 0.35), (x - 0.12, fy - 0.95, 4.2), bevel=0.12)
        box("Snow", (0.6, 0.36, 0.22), (x, fy - 0.95, 5.0), bevel=0.08)
    tube("Green", [(x, fy - 0.95, 5.35 - 0.25 * math.cos(x * 1.6)) for x in [i * 0.4 - 2.8 for i in range(15)]], 0.15, seg=8, up=(0, 1, 0))
    for x in (-2.2, -0.9, 0.5, 1.8):
        sph("Gold", 0.13, (x, fy - 1.1, 5.2 - 0.25 * math.cos(x * 1.6) - 0.1), seg=8, rings=6)
    # mugs of cocoa on the mantel
    for x in (-2.3, 2.3):
        cyl("Mug", 0.22, 0.22, 0.45, (x, fy - 0.3, 5.55), seg=14)
        cyl("Cocoa", 0.19, 0.19, 0.04, (x, fy - 0.3, 5.77), seg=14)
        sph("Snow", (0.12, 0.12, 0.08), (x + 0.04, fy - 0.32, 5.82), seg=8, rings=5)  # marshmallow
    # round rug
    cyl("Rug", 3.6, 3.6, 0.08, (0, -0.2, 0.04), seg=40)
    cyl("Cream", 3.0, 3.0, 0.09, (0, -0.2, 0.045), seg=40)
    cyl("Rug", 2.3, 2.3, 0.1, (0, -0.2, 0.05), seg=40)
    # little table with cocoa in the middle
    cyl("Wood", 0.7, 0.7, 0.14, (0, -0.2, 0.75), seg=20)
    cyl("WoodDark", 0.14, 0.18, 0.65, (0, -0.2, 0.37), seg=10)
    for k in range(3):
        a = k * 2 * math.pi / 3
        x, y = 0.38 * math.cos(a), -0.2 + 0.38 * math.sin(a)
        cyl("Mug", 0.14, 0.14, 0.3, (x, y, 0.97), seg=12)
        cyl("Cocoa", 0.12, 0.12, 0.03, (x, y, 1.12), seg=12)
    # 4 floor cushions on an arc facing the fire (seat tops ~0.55)
    for k, ang in enumerate((-60, -20, 20, 60)):
        a = math.radians(ang - 90)
        x, y = 2.4 * math.cos(a), -0.2 + 2.4 * math.sin(a) + 0.6
        col = "Plaid" if k % 2 == 0 else "RedDark"
        box(col, (1.5, 1.5, 0.5), (x, y, 0.3), bevel=0.22, rot=(0, 0, ang))
        sph("Gold", 0.1, (x, y, 0.56), seg=8, rings=5)

# ---------------------------------------------------------------- Santa hat (accessory, bottom centre, ~1.1 wide)
def santa_hat():
    lathe("Snow", [(0.0, 0.0), (0.5, 0.0), (0.56, 0.06), (0.58, 0.14), (0.56, 0.22), (0.5, 0.27), (0.0, 0.27)], seg=28, wave=0.04, lobes=9)
    # red cone that bends back and to the side
    pts, rad = [], []
    for i in range(9):
        t = i / 8
        pts.append(Vector((0.28 * t * t, 0.2 * t * t, 0.22 + 0.95 * t - 0.25 * t * t * t)))
        rad.append(0.46 * (1 - t) + 0.05)
    pts = [Vector((0, 0, 0.12))] + pts
    rad = [0.47] + rad
    taper("Red", pts, rad, seg=24)
    sph("Snow", 0.17, pts[-1] + Vector((0.05, 0.03, -0.02)), seg=14, rings=10)

# ---------------------------------------------------------------- reindeer antlers with bells (accessory, ~1.7 wide)
def reindeer_antlers():
    box("Red", (1.0, 0.16, 0.14), (0, 0, 0.07), bevel=0.05)   # headband
    for s in (-1, 1):
        main = [(s * 0.35, 0, 0.1), (s * 0.45, 0, 0.45), (s * 0.62, 0.05, 0.8), (s * 0.78, 0.1, 1.05)]
        tube("Antler", main, 0.08, seg=10, up=(0, 1, 0))
        tube("Antler", [(s * 0.45, 0, 0.45), (s * 0.7, -0.05, 0.6), (s * 0.85, -0.05, 0.62)], 0.06, seg=8, up=(0, 1, 0))
        tube("Antler", [(s * 0.6, 0.04, 0.78), (s * 0.5, 0.0, 1.05)], 0.055, seg=8, up=(0, 1, 0))
        for p in ((s * 0.85, -0.05, 0.62), (s * 0.5, 0.0, 1.05), (s * 0.78, 0.1, 1.05)):
            sph("Antler", 0.065, p, seg=8, rings=6)
        # gold jingle bell hanging from the lower tine
        sph("Gold", 0.12, (s * 0.84, -0.06, 0.45), seg=12, rings=8)
        box("Coal", (0.14, 0.02, 0.03), (s * 0.84, -0.17, 0.43), bevel=0)
        # holly leaves at the base
        sph("Green", (0.16, 0.07, 0.04), (s * 0.3, -0.08, 0.22), rot=(0, s * 30, 0), seg=8, rings=5)
        sph("Red", 0.06, (s * 0.38, -0.1, 0.18), seg=8, rings=5)
    # red bow in the middle (two loops + knot + tails)
    for s in (-1, 1):
        sph("Red", (0.16, 0.07, 0.11), (s * 0.15, -0.1, 0.24), rot=(0, s * -20, 0), seg=12, rings=8)
        sph("Red", (0.05, 0.04, 0.12), (s * 0.08, -0.1, 0.1), rot=(0, s * 25, 0), seg=8, rings=5)
    sph("RedDark", 0.07, (0, -0.13, 0.23), seg=10, rings=6)

# ---------------------------------------------------------------- tree-top star (accessory, floats, ~1 stud)
def tree_top_star():
    star("Star", (0, 0, 0.6), 0.6, 0.3, 0.22)
    star("Glow", (0, 0, 0.6), 0.3, 0.15, 0.26)   # bright core pokes out of both faces

MODELS = {
    "GiftBoxSeat": gift_box_seat,
    "CocoaFireplace": cocoa_fireplace,
    "SantaHat": santa_hat,
    "ReindeerAntlers": reindeer_antlers,
    "TreeTopStar": tree_top_star,
}
only = [a for a in sys.argv[sys.argv.index("--") + 2:]] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 2 else None
for name, fn in MODELS.items():
    if only and name not in only:
        continue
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
    pts = [o.matrix_world @ Vector(c) for o in group for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    tris = sum(len(p.vertices) - 2 for o in group for p in o.data.polygons)
    print("MODEL", model, "tris", tris, "bbox", tuple(round(v, 2) for v in lo), tuple(round(v, 2) for v in hi))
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
    direction = Vector((0.45, -1, 0.45)).normalized()
    cam_ob.location = mid + direction * 80
    cam_ob.rotation_euler = (-direction).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = max((hi - lo).x, (hi - lo).y, (hi - lo).z) * 1.3
    scene.render.filepath = os.path.join(OUT, f"preview_{model}.png")
    bpy.ops.render.render(write_still=True)
