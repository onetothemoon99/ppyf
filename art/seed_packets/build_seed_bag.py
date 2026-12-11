# Seed bag v2 (ถุงเมล็ดตอนถือ) — one shared 3D sack that looks like the user's seed packet sheet. 2026-12-11
# Run:  blender.exe -b --factory-startup -P build_seed_bag.py -- <outdir>      (default outdir = ./out)
# Frame: 1 unit = 1 stud, bag bottom at z = 0, front (window) faces -Y, viewer's right = +X.
#   Roblox importer frame = (-bx, bz, by), so Blender -Y front -> Roblox -Z (part Front), viewer's right stays viewer's right.
# Objects are named "SeedBag__<Piece>" / "WitchHat__<Piece>". Studio colours each piece per crop (SeedPacketIcons.Tint),
#   the fruit picture is a Decal on a thin part in front of the window (made in Studio, not here).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

# preview colours only (wheat bag); Studio sets the real colours
COLORS = {
    "Body": (252, 224, 186), "BodyMid": (250, 200, 130), "BodyBottom": (246, 178, 90), "Ruffle": (251, 162, 19),
    "Window": (255, 243, 222), "Leaf": (120, 190, 60), "Badge": (255, 246, 230), "Sprout": (110, 185, 60),
    "HatCone": (120, 60, 180), "HatBrim": (105, 50, 165), "HatBand": (70, 30, 110), "Buckle": (250, 200, 60),
}
MATS = {}
for name, rgb in COLORS.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    col = tuple(lin(v) for v in rgb) + (1.0,)
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = col
    m.diffuse_color = col
    MATS[name] = m

BM = {}
def target(model, piece):
    return BM.setdefault((model, piece), bmesh.new())

def xf(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    S = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    return Matrix.Translation(Vector(loc)) @ Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix().to_4x4() @ S

def smooth_all(bm):
    for f in bm.faces:
        f.smooth = True

SEG = 48
def sq(t, n=3.2):
    # superellipse direction for angle t (rounded square-ish sack)
    c, s = math.cos(t), math.sin(t)
    return (math.copysign(abs(c) ** (2 / n), c), math.copysign(abs(s) ** (2 / n), s))

def loft(bm, rings, cap_bottom=None, cap_top=None, wobble=None):
    """rings = [(z, a, b)], cross-section = superellipse half-width a (x), half-depth b (y)."""
    loops = []
    for (z, a, b) in rings:
        loop = []
        for i in range(SEG):
            t = 2 * math.pi * i / SEG
            ux, uy = sq(t)
            k = 1.0
            dz = 0.0
            if wobble:
                k, dz = wobble(t, z)
            loop.append(bm.verts.new((a * ux * k, b * uy * k, z + dz)))
        loops.append(loop)
    for r in range(len(loops) - 1):
        A, B = loops[r], loops[r + 1]
        for i in range(SEG):
            j = (i + 1) % SEG
            bm.faces.new((A[i], A[j], B[j], B[i]))
    if cap_bottom is not None:
        c = bm.verts.new((0, 0, cap_bottom))
        A = loops[0]
        for i in range(SEG):
            bm.faces.new((A[(i + 1) % SEG], A[i], c))
    if cap_top is not None:
        c = bm.verts.new((0, 0, cap_top))
        A = loops[-1]
        for i in range(SEG):
            bm.faces.new((A[i], A[(i + 1) % SEG], c))
    return loops

# ---------------------------------------------------------------- body (3 colour bands = gradient at the bottom)
H = 1.16  # body taller than v1 (picture bag is about as tall as wide)
PROFILE = [(z * H, a, b) for (z, a, b) in [(0.00, 0.40, 0.21), (0.03, 0.49, 0.27), (0.09, 0.535, 0.30), (0.17, 0.55, 0.31),
           (0.26, 0.555, 0.315), (0.40, 0.55, 0.31), (0.55, 0.53, 0.295), (0.68, 0.50, 0.27), (0.80, 0.46, 0.245), (0.86, 0.44, 0.235)]]
def ab_at(z):
    for (z0, a0, b0), (z1, a1, b1) in zip(PROFILE, PROFILE[1:]):
        if z0 <= z <= z1:
            t = (z - z0) / (z1 - z0)
            return a0 + (a1 - a0) * t, b0 + (b1 - b0) * t
    return PROFILE[-1][1], PROFILE[-1][2]

def band(piece, z0, z1, steps, cap_bottom=None, cap_top=None):
    bm = target("SeedBag", piece)
    zs = [z0 + (z1 - z0) * i / steps for i in range(steps + 1)]
    rings = [(z,) + ab_at(z) for z in zs]
    loft(bm, rings, cap_bottom=cap_bottom, cap_top=cap_top)
    smooth_all(bm)

band("BodyBottom", 0.0, 0.12, 3, cap_bottom=-0.012)
band("BodyMid", 0.12, 0.25, 3)
band("Body", 0.25, 0.86 * H, 12, cap_top=0.88 * H)

# ---------------------------------------------------------------- ruffle (puffy scalloped top)
RZ = 0.80 * H + 0.0
def ruffle_wobble(t, z):
    k = 1.0 + 0.07 * abs(math.cos(5.5 * t)) ** 0.5 - 0.04
    dz = 0.0
    if z > RZ + 0.19:
        dz = 0.022 * math.cos(11 * t)
    return k, dz
bm = target("SeedBag", "Ruffle")
loft(bm, [(RZ + z, a, b) for (z, a, b) in [(0.0, 0.43, 0.23), (0.04, 0.50, 0.275), (0.10, 0.545, 0.305), (0.17, 0.535, 0.30), (0.22, 0.47, 0.26), (0.255, 0.34, 0.19), (0.27, 0.18, 0.10)]],
     cap_bottom=RZ, cap_top=RZ + 0.275, wobble=ruffle_wobble)
smooth_all(bm)

# ---------------------------------------------------------------- window (cream disc), badge + sprout
WIN_Z, WIN_R = 0.53, 0.30
def disc(piece, center, r, depth, model="SeedBag", seg=40, dome=0.012):
    bm = target(model, piece)
    cx, cy, cz = center
    front, back = [], []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        x, z = cx + r * math.cos(t), cz + r * math.sin(t)
        back.append(bm.verts.new((x, cy + depth / 2, z)))
        front.append(bm.verts.new((x, cy - depth / 2, z)))
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((back[i], back[j], front[j], front[i]))
    cf = bm.verts.new((cx, cy - depth / 2 - dome, cz))
    cb = bm.verts.new((cx, cy + depth / 2, cz))
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((front[i], front[j], cf))
        bm.faces.new((back[j], back[i], cb))
    smooth_all(bm)

b_win = max(ab_at(WIN_Z + WIN_R * (i / 10 - 1) * 1.0)[1] for i in range(21)) + 0.006  # deepest body point behind the disc
disc("Window", (0, -(b_win - 0.012), WIN_Z), WIN_R, 0.03)
WIN_FRONT = -(b_win - 0.012) - 0.015 - 0.012
BADGE_C = (0.215, WIN_FRONT - 0.012, WIN_Z - 0.20)
disc("Badge", BADGE_C, 0.085, 0.024)
# sprout: little stem + two round leaves on the badge face
bm = target("SeedBag", "Sprout")
sx, sy, sz = BADGE_C[0], BADGE_C[1] - 0.02, BADGE_C[2]
bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.008, radius2=0.008, depth=0.07,
                      matrix=xf((sx, sy, sz - 0.015)))
for side in (-1, 1):
    r = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=1.0,
                                  matrix=xf((sx + side * 0.03, sy, sz + 0.025), (0, side * -30, 0), (0.034, 0.012, 0.02)))
smooth_all(bm)

# ---------------------------------------------------------------- side leaf (viewer's left = -X)
bm = target("SeedBag", "Leaf")
for (loc, rot, sc) in [((-0.57, -0.08, 0.28), (0, 30, -15), (0.07, 0.035, 0.13)),
                        ((-0.56, -0.02, 0.17), (0, -35, -10), (0.045, 0.03, 0.085))]:
    bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=10, radius=1.0, matrix=xf(loc, rot, sc))
smooth_all(bm)

# ---------------------------------------------------------------- witch hat (WitchBerry only), sits on the ruffle tilted to viewer's right
HAT = xf((0.10, 0.0, RZ + 0.235), (0, 12, 0), (1.25, 1.25, 1.25))
def hat_pt(p):
    return HAT @ Vector(p)
bm = target("WitchHat", "HatBrim")
r = bmesh.ops.create_cone(bm, cap_ends=True, segments=36, radius1=0.33, radius2=0.30, depth=0.03, matrix=HAT @ xf((0, 0, 0.015), (0, 0, 0), (1, 0.62, 1)))
smooth_all(bm)
bm = target("WitchHat", "HatCone")
# bent cone: stacked rings shrinking and leaning to +X
rings = []
N = 10
for i in range(N + 1):
    t = i / N
    rad = 0.2 * (1 - t) ** 0.9 + 0.012
    off = 0.16 * t ** 2
    rings.append((t, rad, off))
loops = []
for (t, rad, off) in rings:
    loop = []
    for k in range(20):
        a = 2 * math.pi * k / 20
        loop.append(bm.verts.new(hat_pt((off + rad * math.cos(a), rad * 0.62 * math.sin(a), 0.03 + t * 0.42 - (0.06 * t ** 3)))))
    loops.append(loop)
for r_ in range(N):
    A, B = loops[r_], loops[r_ + 1]
    for k in range(20):
        j = (k + 1) % 20
        bm.faces.new((A[k], A[j], B[j], B[k]))
tip = bm.verts.new(hat_pt((0.2, 0, 0.40)))
for k in range(20):
    bm.faces.new((loops[-1][k], loops[-1][(k + 1) % 20], tip))
smooth_all(bm)
bm = target("WitchHat", "HatBand")
bmesh.ops.create_cone(bm, cap_ends=False, segments=24, radius1=0.205, radius2=0.19, depth=0.06, matrix=HAT @ xf((0.004, 0, 0.065), (0, 0, 0), (1, 0.62, 1)))
smooth_all(bm)
bm = target("WitchHat", "Buckle")
bmesh.ops.create_cube(bm, size=1.0, matrix=HAT @ xf((0.0, -0.13, 0.065), (0, 0, 0), (0.07, 0.02, 0.06)))

# ---------------------------------------------------------------- build objects + export one GLB
objs = []
for (model, piece), bm in BM.items():
    name = model + "__" + piece
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[piece])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    objs.append(ob)

tri = 0
for ob in objs:
    ob.data.calc_loop_triangles()
    t = len(ob.data.loop_triangles)
    tri += t
    print("  PART", ob.name, "TRIS", t)
allv = [ob.matrix_world @ v.co for ob in objs for v in ob.data.vertices]
lo = Vector(tuple(min(c[k] for c in allv) for k in range(3)))
hi = Vector(tuple(max(c[k] for c in allv) for k in range(3)))
print("TOTAL TRIS", tri, "BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
print("WINDOW_FRONT_Y", round(WIN_FRONT, 4), "WIN_Z", WIN_Z, "WIN_R", WIN_R)

bpy.ops.object.select_all(action='DESELECT')
for ob in objs:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "SeedBag.glb"), export_format='GLB', use_selection=True, export_apply=True, export_yup=True)

scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
scn.render.film_transparent = True
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
mid = Vector((0, 0, 0.7))
for vname, vdir, hat in [("front", Vector((0, -1, 0.1)), False), ("three", Vector((0.6, -1, 0.35)), False),
                         ("side", Vector((-1, 0, 0.1)), False), ("witch", Vector((0.2, -1, 0.2)), True)]:
    for ob in objs:
        ob.hide_render = (not hat) and ob.name.startswith("WitchHat")
    scn.render.resolution_x, scn.render.resolution_y = 700, 800
    cam.data.lens = 50
    cam.location = mid + vdir.normalized() * 4.2
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)
