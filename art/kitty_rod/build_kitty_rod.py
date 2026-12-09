# Kitty fishing rod v2 (เบ็ดเมียวเหมียว, RodId Kitty) — rebuilt to match the user's ref picture. 2026-12-09
# Run:  blender.exe -b --factory-startup -P build_kitty_rod.py -- <outdir>      (default outdir = ./out)
# Same frame as carrot/frog v2: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   underside = -Y (reel, line guides, bell). Show side = -X (cat faces, paw pads).
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Cat": (255, 249, 240), "CatDark": (214, 196, 180), "Patch": (240, 186, 128),
    "Pole": (255, 150, 172), "Pad": (248, 150, 172), "Blush": (250, 170, 186), "Nose": (238, 110, 140),
    "Yarn": (243, 138, 170), "YarnDark": (214, 96, 136), "YarnLight": (252, 188, 206), "Thread": (240, 120, 160),
    "White": (255, 255, 255), "Black": (55, 40, 40), "Ribbon": (236, 104, 146),
    "Metal": (210, 214, 222), "MetalDark": (160, 166, 176), "Gold": (246, 196, 64), "GoldDark": (200, 146, 34),
    "Red": (232, 56, 58),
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
MODEL = "X"
def target(mat):
    assert mat in COLORS, mat
    return BM.setdefault((MODEL, mat), bmesh.new())

def xf(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    S = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    return Matrix.Translation(Vector(loc)) @ Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix().to_4x4() @ S

def smooth(verts):
    for v in verts:
        for f in v.link_faces:
            f.smooth = True

def sph(mat, scale, loc, rot=(0, 0, 0), seg=14, rings=9):
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=xf(loc, rot, scale))
    smooth(r["verts"])

def osph(mat, loc, u, v, n, scale, seg=14, rings=9):
    u, v, n = Vector(u).normalized(), Vector(v).normalized(), Vector(n).normalized()
    B = Matrix(((u.x, v.x, n.x, 0), (u.y, v.y, n.y, 0), (u.z, v.z, n.z, 0), (0, 0, 0, 1)))
    M = Matrix.Translation(Vector(loc)) @ B @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=M)
    smooth(r["verts"])

def cyl(mat, r1, r2, depth, loc, rot=(0, 0, 0), seg=14, soft=True):
    r = bmesh.ops.create_cone(target(mat), cap_ends=True, cap_tris=False, segments=seg, radius1=r1, radius2=max(r2, 0.0001),
                              depth=depth, matrix=xf(loc, rot))
    if soft:
        for v in r["verts"]:
            for f in v.link_faces:
                if len(f.verts) == 4:
                    f.smooth = True

def frame(t, normal):
    a = t.cross(normal)
    if a.length < 1e-5:
        a = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
    a.normalize()
    b = a.cross(t).normalized()
    return a, b

def tube(mat, pts, radii, seg=10, closed=False, caps=True, normal=(0, 0, 1), flat=1.0):
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    rings = []
    for i, p in enumerate(pts):
        if closed:
            t = pts[(i + 1) % n] - pts[(i - 1) % n]
        else:
            t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t.normalize()
        a, b = frame(t, nv)
        w = radii[i]
        th = max(w * flat, 0.006) if flat < 1 else w
        rings.append([bm.verts.new(p + a * (math.cos(2 * math.pi * k / seg) * w) + b * (math.sin(2 * math.pi * k / seg) * th)) for k in range(seg)])
    faces = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    if caps and not closed:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def bez(p0, p1, p2, n):
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    return [(1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2 for t in [i / (n - 1) for i in range(n)]]

def loop(mat, center, u, v, r, thick, seg=16):
    c, u, v = Vector(center), Vector(u).normalized(), Vector(v).normalized()
    pts = [c + (u * math.cos(2 * math.pi * k / seg) + v * math.sin(2 * math.pi * k / seg)) * r for k in range(seg)]
    tube(mat, pts, thick, seg=6, closed=True, caps=False)

def leaf(pts, width, normal, rib=True, mat="Leaf"):
    m = len(pts)
    prof = [width * max(0.12, math.sin(math.pi * (i / (m - 1)) ** 0.85) ** 0.8) for i in range(m)]
    prof[0] = width * 0.25
    prof[-1] = 0.004
    tube(mat, pts, prof, seg=8, normal=normal, flat=0.14)
    if rib:
        nv = Vector(normal).normalized()
        off = width * 0.14 * 0.8
        for s in (1, -1):
            rp = [Vector(p) + nv * off * s for p in pts[:-1]]
            tube("LeafDark", rp, [width * 0.07] * (len(rp) - 1) + [0.003], seg=4)
# =================================================================== 1) KittyRod (straight up +Z, hand at origin; bent toward -Y near the tip)
# Ref: a sleeping cream cat lies at the butt (head left = +Y, face toward the viewer -X), its front leg stretches up as the grip and
# ends in a big paw with pink beans (facing the viewer). A pink pole rises from behind the paw with white collars + silver guides,
# a pink yarn-ball reel with a silver crank sits right of the leg (-Y), pink line runs up the guides, and the tip is a little
# white cat head with a gold bell hanging under it.
MODEL = "KittyRod"
SHOW = Vector((-1, 0, 0))
LEG_Z0, LEG_Z1 = -0.82, 0.22            # cat leg (grip): from the cat's shoulder up to the paw
PAW = Vector((-0.04, 0.0, 0.36))
POLE_Z0, POLE_Z1 = 0.3, 4.25
POLE_R = lambda z: 0.085 + (0.045 - 0.085) * (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)

def cap(mat, center, u, v, n, scale, plane_co, plane_no, seg=26, rings=18):
    """Colour patch that hugs a body: the same ellipsoid as the body (a hair bigger), cut by a plane; only the part on the
    plane-normal side is kept, so the patch is a thin curved shell lying flush on the surface."""
    u, v, n = Vector(u).normalized(), Vector(v).normalized(), Vector(n).normalized()
    B = Matrix(((u.x, v.x, n.x, 0), (u.y, v.y, n.y, 0), (u.z, v.z, n.z, 0), (0, 0, 0, 1)))
    M = Matrix.Translation(Vector(center)) @ B @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    tmp = bmesh.new()
    r = bmesh.ops.create_uvsphere(tmp, u_segments=seg, v_segments=rings, radius=1.0, matrix=M)
    for f in tmp.faces:
        f.smooth = True
    bmesh.ops.bisect_plane(tmp, geom=tmp.verts[:] + tmp.edges[:] + tmp.faces[:], plane_co=Vector(plane_co),
                           plane_no=Vector(plane_no).normalized(), clear_inner=True)
    me = bpy.data.meshes.new("tmp")
    tmp.to_mesh(me)
    tmp.free()
    target(mat).from_mesh(me)
    bpy.data.meshes.remove(me)

# --- sleeping cat at the butt -------------------------------------------------
HEAD = Vector((-0.02, 0.36, -0.98))
osph("Cat", HEAD, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.34, 0.29, 0.3), seg=24, rings=16)           # head (y wide, z tall, x deep)
osph("Cat", HEAD + Vector((-0.08, 0.0, -0.1)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.22, 0.14, 0.22), seg=18, rings=10)  # cheeks/muzzle
BODY = Vector((0.06, -0.1, -1.02))
osph("Cat", BODY, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.48, 0.27, 0.3), seg=24, rings=14)          # loaf body toward -Y
osph("Cat", BODY + Vector((0.02, -0.34, -0.02)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.24, 0.24, 0.28), seg=18, rings=12)  # hips
# tucked front paw under the chin + back paw peeking at the front
osph("Cat", HEAD + Vector((-0.2, -0.12, -0.24)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.15, 0.08, 0.1), seg=14, rings=8)
osph("Cat", BODY + Vector((-0.2, -0.38, -0.22)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.14, 0.08, 0.1), seg=14, rings=8)
# tail curling round the hips to the front
tail = [BODY + Vector((0.2, -0.5, -0.12)), BODY + Vector((0.05, -0.68, -0.2)), BODY + Vector((-0.18, -0.62, -0.24)),
        BODY + Vector((-0.3, -0.42, -0.25)), BODY + Vector((-0.32, -0.2, -0.24))]
tail = bez(tail[0], tail[1], tail[2], 6) + bez(tail[2], tail[3], tail[4], 6)[1:]
tube("Cat", tail, [0.075, 0.08, 0.08, 0.08, 0.078, 0.075, 0.072, 0.07, 0.068, 0.064, 0.055], seg=12)
osph("Patch", tail[-1] + Vector((0, 0.03, 0)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.07, 0.06, 0.06), seg=12, rings=8)  # tail tip
# ears (pointy, pink inside, tilted outward)
for s in (1, -1):
    base = HEAD + Vector((0.02, s * 0.2, 0.2))
    d = Vector((0.0, s * 0.45, 1)).normalized()
    ear = [base, base + d * 0.1, base + d * 0.19]
    tube("Cat", ear, [0.11, 0.07, 0.006], seg=10, normal=(1, 0, 0), flat=0.45)
    tube("Pad", [p + Vector((-0.035, 0, -0.005)) for p in ear], [0.065, 0.038, 0.004], seg=8, normal=(1, 0, 0), flat=0.25)
# tabby/orange patches (ref: tan on the head top, ears and back)
HS = (0.34 * 1.02, 0.29 * 1.02, 0.3 * 1.02)
cap("Patch", HEAD, (0, -1, 0), (0, 0, 1), (-1, 0, 0), HS, HEAD + Vector((0.0, -0.02, 0.2)), (0.25, -0.15, 1))      # crown
cap("Patch", HEAD, (0, -1, 0), (0, 0, 1), (-1, 0, 0), HS, HEAD + Vector((0.0, 0.25, 0.1)), (0.1, 1, 0.55))         # left side by the ear
BS = (0.48 * 1.015, 0.27 * 1.015, 0.3 * 1.015)
cap("Patch", BODY, (0, -1, 0), (0, 0, 1), (-1, 0, 0), BS, BODY + Vector((0.0, -0.22, 0.17)), (0.2, -0.45, 1))      # back saddle
cap("Patch", BODY + Vector((0.02, -0.34, -0.02)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.245, 0.245, 0.285),
    BODY + Vector((0.02, -0.46, 0.0)), (0.3, -1, 0.5))                                                              # hip
# face (toward -X): closed sleepy eyes, blush, nose, w-mouth
FX = HEAD.x - 0.33
for s in (1, -1):
    c = Vector((FX + 0.03, HEAD.y + s * 0.13, HEAD.z - 0.02))
    arc = [c + Vector((0.0, 0.055 * math.cos(a), -0.025 * math.sin(a))) for a in [math.pi * i / 6 for i in range(7)]]
    tube("Black", arc, 0.011, seg=5)
    osph("Blush", c + Vector((0.01, s * 0.06, -0.08)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.055, 0.03, 0.012), seg=12, rings=6)
osph("Nose", Vector((FX - 0.04, HEAD.y, HEAD.z - 0.1)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.024, 0.016, 0.012), seg=10, rings=6)
for s in (1, -1):
    m = [Vector((FX - 0.035, HEAD.y + s * (0.003 + 0.03 * (1 - math.cos(a))), HEAD.z - 0.13 - 0.02 * math.sin(a))) for a in [math.pi * i / 6 for i in range(7)]]
    tube("Black", m, 0.0055, seg=4)

# --- the stretched front leg = grip ----------------------------------------
leg = bez(Vector((0.04, -0.08, LEG_Z0)), Vector((0.0, -0.04, -0.3)), Vector((-0.02, 0.0, LEG_Z1)), 12)
LEG_R = [0.2, 0.185, 0.175, 0.17, 0.165, 0.16, 0.158, 0.158, 0.16, 0.165, 0.17, 0.18]
tube("Cat", leg, LEG_R, seg=22)
osph("Cat", leg[0] + Vector((0, 0, 0.02)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.24, 0.24, 0.16), seg=18, rings=10)  # shoulder
# orange patches on the leg (ref: near the shoulder and below the paw)
def leg_cap(i, plane_dir, w, h):
    """Oval spot on the leg at bezier point i: a flat ellipsoid set into the leg so only a thin oval bulge (0.012) shows."""
    c = leg[i]
    t = (leg[min(i + 1, 11)] - leg[max(i - 1, 0)]).normalized()
    d = Vector(plane_dir)
    d = (d - t * d.dot(t)).normalized()
    side = t.cross(d).normalized()
    R = LEG_R[i]
    e = R * 0.55
    osph("Patch", c + d * e, side, t, d, (w, h, R - e + 0.012), seg=22, rings=14)
leg_cap(2, (-0.8, 0.6, 0), 0.15, 0.2)        # shoulder, viewer side
leg_cap(6, (0.3, -1, 0), 0.12, 0.14)         # mid, reel side
leg_cap(10, (-0.7, -0.7, 0), 0.11, 0.1)      # just under the paw
# big paw on top, pads toward the viewer (-X)
osph("Cat", PAW, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.26, 0.24, 0.2), seg=24, rings=14)
for s in (1.5, 0.5, -0.5, -1.5):     # toe bulges on top
    osph("Cat", PAW + Vector((-0.03, s * 0.095, 0.17 - 0.025 * abs(s))), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.07, 0.08, 0.15), seg=12, rings=8)
PF = PAW.x - 0.19
osph("Pad", Vector((PF, PAW.y, PAW.z - 0.05)), (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.12, 0.1, 0.04), seg=18, rings=10)     # main pad
for s, dz in ((1.5, 0.06), (0.5, 0.11), (-0.5, 0.11), (-1.5, 0.06)):
    osph("Pad", Vector((PF + 0.015 - 0.005 * (2 - abs(s)), PAW.y + s * 0.085, PAW.z + dz + 0.04)), (0, -1, 0), (0, 0, 1), (-1, 0, 0),
         (0.04, 0.048, 0.03), seg=12, rings=8)

# --- pink pole (rises from behind the paw) ---------------------------------------
def pole_pts(z0, z1, dz=0.08):
    n = max(2, int((z1 - z0) / dz) + 1)
    zs = [z0 + (z1 - z0) * i / (n - 1) for i in range(n)]
    return [Vector((0.02, 0, z)) for z in zs], [POLE_R(z) for z in zs]
p, r = pole_pts(POLE_Z0, POLE_Z1)
tube("Pole", p, r, seg=18)
# white collars with silver guides on the underside (-Y)
GUIDES = (1.15, 2.05, 2.85, 3.55)
for z in GUIDES:
    rr = POLE_R(z)
    cyl("White", rr + 0.02, rr + 0.02, 0.1, (0.02, 0, z), seg=18)
    loop("White", (0.02, 0, z + 0.05), (1, 0, 0), (0, 1, 0), rr + 0.02, 0.012, seg=18)
    loop("White", (0.02, 0, z - 0.05), (1, 0, 0), (0, 1, 0), rr + 0.02, 0.012, seg=18)
    c = Vector((0.02, -(rr + 0.1), z))
    tube("Metal", [Vector((0.02, -rr * 0.6, z - 0.03)), c + Vector((0, 0.05, -0.01))], 0.012, seg=6)
    loop("Metal", c, (0, 1, 0), (1, 0, 0), 0.05, 0.011, seg=14)
GUIDE_C = [Vector((0.02, -(POLE_R(z) + 0.1), z)) for z in GUIDES]

# --- tip: little white cat head (face -X) + gold bell hanging on the -Y side ------
TH = Vector((0.02, 0, POLE_Z1 + 0.1))
osph("White", TH, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (0.13, 0.115, 0.11), seg=18, rings=12)
for s in (1, -1):
    base = TH + Vector((0.0, s * 0.075, 0.075))
    d = Vector((0, s * 0.45, 1)).normalized()
    ear = [base, base + d * 0.045, base + d * 0.085]
    tube("White", ear, [0.045, 0.03, 0.003], seg=8, normal=(1, 0, 0), flat=0.45)
    tube("Pad", [q + Vector((-0.016, 0, 0)) for q in ear], [0.025, 0.016, 0.002], seg=6, normal=(1, 0, 0), flat=0.25)
    osph("Black", TH + Vector((-0.105, s * 0.045, 0.005)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.016, 0.02, 0.01), seg=10, rings=6)
    osph("Blush", TH + Vector((-0.095, s * 0.075, -0.035)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.022, 0.012, 0.008), seg=8, rings=5)
osph("Nose", TH + Vector((-0.125, 0, -0.02)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.012, 0.009, 0.007), seg=8, rings=5)
# eyelet under the head (line leaves here)
TIP = Vector((0.02, -0.07, POLE_Z1 - 0.03))
tube("Metal", [Vector((0.02, -0.03, POLE_Z1 - 0.01)), TIP + Vector((0, 0.022, 0))], 0.008, seg=5)
loop("Metal", TIP, (0, 1, 0), (0, 0, 1), 0.022, 0.007, seg=10)
# bell: ribbon ring round the neck, hanger, gold bell with a slit and a little ball
cyl("Ribbon", POLE_R(POLE_Z1) + 0.018, POLE_R(POLE_Z1) + 0.018, 0.04, (0.02, 0, POLE_Z1 - 0.02), seg=16)
BH = Vector((0.0, -0.1, POLE_Z1 - 0.05))
loop("Gold", BH, (0, 1, 0), (0, 0, 1), 0.022, 0.007, seg=10)
BELL = BH + Vector((0, -0.01, -0.1))
osph("Gold", BELL, (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.075, 0.075, 0.072), seg=18, rings=12)
cyl("GoldDark", 0.075, 0.075, 0.012, BELL + Vector((0, 0, 0.0)), seg=18)          # band
tube("GoldDark", [BELL + Vector((-0.068, 0, -0.045)), BELL + Vector((-0.072, 0, -0.01))], 0.008, seg=5)  # slit
osph("GoldDark", BELL + Vector((-0.066, 0, -0.048)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.016, 0.016, 0.01), seg=8, rings=6)

# --- yarn-ball reel on the -Y side of the leg, silver crank ------------------------
REEL = Vector((0.0, -0.42, -0.42))
YR = 0.27
tube("Metal", [Vector((0.0, -0.1, -0.3)), Vector((0.0, -0.2, -0.34)), REEL + Vector((0, YR * 0.6, 0.02))], 0.03, seg=8)   # stem to leg
osph("Yarn", REEL, (1, 0, 0), (0, 1, 0), (0, 0, 1), (YR, YR, YR), seg=26, rings=18)
random.seed(7)
for k in range(22):                       # wound strands in several directions (darker + lighter)
    a = random.uniform(0, math.pi)
    b = random.uniform(-1.0, 1.0)
    u = Vector((math.cos(a), math.sin(a) * math.cos(b), math.sin(a) * math.sin(b))).normalized()
    w = u.cross(Vector((0.3, 0.5, 0.8)).normalized()).normalized()
    loop("YarnDark" if k % 3 else "YarnLight", REEL, u, w, YR + 0.004, 0.009, seg=32)
# crank on the -Y face: silver hub plate, arm, knob
HUB = REEL + Vector((0, -YR - 0.02, 0))
cyl("Metal", 0.09, 0.09, 0.03, HUB, rot=(90, 0, 0), seg=20)
cyl("MetalDark", 0.035, 0.035, 0.05, HUB + Vector((0, -0.03, 0)), rot=(90, 0, 0), seg=12)
ARM1 = HUB + Vector((0.0, -0.05, -0.2))
tube("Metal", [HUB + Vector((0, -0.05, 0)), HUB + Vector((0, -0.055, -0.1)), ARM1], 0.024, seg=8)
cyl("Metal", 0.035, 0.035, 0.03, ARM1, rot=(90, 0, 0), seg=12)
cyl("MetalDark", 0.03, 0.028, 0.11, ARM1 + Vector((0, -0.07, 0)), rot=(90, 0, 0), seg=12)       # knob handle
# loose yarn end hanging off the ball
tube("Yarn", bez(REEL + Vector((-0.1, -0.15, -0.2)), REEL + Vector((-0.12, -0.2, -0.42)), REEL + Vector((-0.02, -0.28, -0.5)), 8), 0.014, seg=5)

# --- pink line: yarn ball → guides → eyelet --------------------------------
LINE = [REEL + Vector((0.0, -0.08, YR - 0.02))] + GUIDE_C + [TIP]

# ------------------------------------------------------------------ rod bend: bow toward -Y, more near the tip (ref bends a lot)
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.0, POLE_Z1 + 0.35 - 1.0, math.radians(26), 1.5
_tab = [(0.0, 0.0, 0.0)]
_N = 400
for i in range(1, _N + 1):
    s = BEND_S * i / _N
    ds = BEND_S / _N
    th = BEND_MAX * ((s - ds / 2) / BEND_S) ** BEND_P
    py, pz = _tab[-1][1], _tab[-1][2]
    _tab.append((s, py - math.sin(th) * ds, pz + math.cos(th) * ds))
def bend(co):
    s = co.z - BEND_Z0
    if s <= 0:
        return Vector(co)
    sc = min(s, BEND_S)
    k = min(int(sc / BEND_S * _N), _N - 1)
    f = (sc - _tab[k][0]) / (_tab[k + 1][0] - _tab[k][0])
    cy = _tab[k][1] + (_tab[k + 1][1] - _tab[k][1]) * f
    cz = _tab[k][2] + (_tab[k + 1][2] - _tab[k][2]) * f
    th = BEND_MAX * (sc / BEND_S) ** BEND_P
    T = Vector((0, -math.sin(th), math.cos(th)))
    Nn = Vector((0, math.cos(th), math.sin(th)))
    p = Vector((0, cy, BEND_Z0 + cz)) + T * (s - sc)
    return p + Vector((co.x, 0, 0)) + Nn * co.y
for (model, mat), bm in BM.items():
    if model == "KittyRod":
        for v in bm.verts:
            v.co = bend(v.co)
# line drawn after the bend, straight between the (bent) guides
LB = [bend(q) for q in LINE]
for a, b in zip(LB[:-1], LB[1:]):
    tube("Thread", [a, b], 0.009, seg=5)
TIP_BENT = bend(TIP)
print("TIP_EYELET_BENT", tuple(round(v, 3) for v in TIP_BENT))

# =================================================================== 2) KittyBobber (origin = water line, Z up)
# Ref: classic float, red top / white bottom, slim stem on top, short line to a silver hook below.
MODEL = "KittyBobber"
prof = [(0.0, 0.002), (0.03, 0.04), (0.08, 0.075), (0.14, 0.095), (0.2, 0.1), (0.26, 0.095), (0.32, 0.08), (0.38, 0.055), (0.43, 0.03), (0.46, 0.004)]
Z0 = -0.2                                 # bottom of the body; water line (z 0) near the widest part
def body(mat, i0, i1):
    pts = [Vector((0, 0, Z0 + prof[i][0])) for i in range(i0, i1 + 1)]
    tube(mat, pts, [prof[i][1] for i in range(i0, i1 + 1)], seg=20)
body("White", 0, 4)
body("Red", 4, 9)
cyl("White", 0.102, 0.102, 0.02, (0, 0, Z0 + 0.2), seg=20)                               # white band at the join
tube("Red", [Vector((0, 0, Z0 + 0.44)), Vector((0, 0, Z0 + 0.6))], [0.016, 0.012], seg=8)  # stem
osph("White", Vector((0, 0, Z0 + 0.61)), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.022, 0.022, 0.022), seg=10, rings=6)
RING = Vector((0, 0, Z0 + 0.65))
loop("Metal", RING, (0, 1, 0), (0, 0, 1), 0.016, 0.005, seg=10)
LINE_ATTACH = RING + Vector((0, 0, 0.016))
tube("Red", [Vector((0, 0, Z0 + 0.0)), Vector((0, 0, Z0 - 0.06))], [0.012, 0.008], seg=8)  # bottom stem
# short line + hook
HK = Vector((0, 0, Z0 - 0.3))
tube("Thread", [Vector((0, 0, Z0 - 0.06)), HK], 0.005, seg=5)
loop("Metal", HK + Vector((0, 0, -0.012)), (0, 1, 0), (0, 0, 1), 0.014, 0.005, seg=10)
hook = [HK + Vector((0, 0, -0.025)), HK + Vector((0, 0, -0.12))]
for j in range(1, 10):
    a = math.pi * j / 9
    hook.append(HK + Vector((0, -0.045 + 0.045 * math.cos(a), -0.12 - 0.045 * math.sin(a))))
hook.append(hook[-1] + Vector((0, 0, 0.05)))
tube("Metal", hook, 0.008, seg=6)
tip = hook[-1]
tube("Metal", [tip, tip + Vector((0, 0.022, -0.025))], [0.007, 0.002], seg=5)
print("BOBBER_LINE_ATTACH", tuple(round(v, 3) for v in LINE_ATTACH))

# ------------------------------------------------------------------ build + export (one GLB per model)
by_model = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    by_model.setdefault(model, []).append(ob)

scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam

VIEWS = {"KittyRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                       ("ref", Vector((-1.0, -0.25, 0.1)), None, None),
                       ("grip", Vector((-1.0, -0.2, 0.1)), Vector((0, -0.1, -0.45)), 2.6),
                       ("tip", Vector((-1.0, 0.0, 0.1)), None, 1.6)],
         "KittyBobber": [("side", Vector((0.25, -1.0, 0.2)), None, None), ("top", Vector((0.0, -0.5, 1.0)), None, None)]}
for model, objs in by_model.items():
    tri = 0
    for ob in objs:
        ob.data.calc_loop_triangles()
        t = len(ob.data.loop_triangles)
        tri += t
        print("  PART", ob.name, "TRIS", t)
    allv = [v.co for ob in objs for v in ob.data.vertices]
    lo = Vector(tuple(min(c[k] for c in allv) for k in range(3)))
    hi = Vector(tuple(max(c[k] for c in allv) for k in range(3)))
    print("MODEL", model, "OBJECTS", len(objs), "TRIS", tri, "BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        o.hide_render = o not in objs and o is not cam
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
    size = (hi - lo).length
    mid = (lo + hi) / 2
    for vname, vdir, focus, dist in VIEWS[model]:
        f = focus if focus is not None else mid
        if vname == "tip":
            f = TIP_BENT + Vector((0, 0.1, -0.4))
        dd = dist if dist is not None else size * 1.25
        tall = model == "KittyRod" and focus is None and vname != "tip"
        scn.render.resolution_x, scn.render.resolution_y = (700, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)

