# Little Frog fishing rod v2 (เบ็ดกบน้อย, RodId Froggy) — rebuilt to match the user's ref poster. 2026-12-01 (v1 = build_frog_rod.py)
# Run:  blender.exe -b --factory-startup -P build_frog_rod_v2.py -- <outdir>      (default outdir = ./v2)
# Same frame as v1: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   top = +Y (frog side), underside = -Y (reel, line guides). The rod bends toward -Y above z 1.5.
#   "Show" side = -X: the frog, reel face and flowers look toward -X (the ref's camera side).
# Ref look: curved rod, brown wood lower half with a green vine wrapped round it, green stem upper half, mint tape bands,
#   glossy leaves + white 5-petal flowers, green ball butt with a frog-face emboss, wood grip with a leaf wrap and cream rings,
#   a mint chibi frog (big black shiny eyes, cream muzzle, pink cheeks, "w" mouth) sitting in a leaf cup, a lime reel with
#   6 white spokes, a gold eyelet at the tip. Bobber: sleeping frog (^ ^) on a 5-lobe lily pad, green bead on top, crystal drop below.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "v2")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Frog": (140, 210, 80), "FrogBelly": (244, 247, 201), "Cheek": (247, 169, 181), "Eye": (30, 30, 30),
    "EyeWhite": (255, 255, 255), "Mouth": (95, 50, 45),
    "Leaf": (100, 190, 65), "LeafDark": (65, 145, 50), "Vine": (85, 170, 55), "Stem": (125, 200, 70),
    "Grip": (160, 108, 62), "Wood": (140, 95, 55), "WoodDark": (105, 70, 40), "Ring": (232, 210, 154), "Tape": (165, 228, 140),
    "Ball": (135, 208, 78), "BallFace": (190, 235, 125),
    "Petal": (255, 255, 255), "FlowerCore": (255, 201, 60),
    "ReelGreen": (183, 227, 90), "ReelLight": (220, 246, 160), "Spoke": (247, 255, 240),
    "LilyPad": (110, 195, 75), "LilyDark": (70, 150, 55), "Bead": (110, 205, 85), "Crystal": (191, 230, 255), "Drop": (200, 235, 255),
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
    """Ellipsoid with its own axes u, v, n (unit vectors) and radii scale = (su, sv, sn)."""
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
    """Sweep an ellipse along a polyline. radii = width per point; flat = thickness / width (1 = round)."""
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
    """Closed ring of radius r in the plane spanned by u, v."""
    c, u, v = Vector(center), Vector(u).normalized(), Vector(v).normalized()
    pts = [c + (u * math.cos(2 * math.pi * k / seg) + v * math.sin(2 * math.pi * k / seg)) * r for k in range(seg)]
    tube(mat, pts, thick, seg=6, closed=True, caps=False)

def helix(mat, z0, z1, r0, r1, turns, thick, phase=0.0, n=60):
    pts = []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        r = r0 + (r1 - r0) * u
        pts.append((r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * u))
    tube(mat, pts, thick, seg=6)
    return pts

def leaf(pts, width, normal, rib=True, mat="Leaf"):
    """Pointed oval leaf along pts (thin along normal) + a darker midrib on the -normal... both faces get the rib."""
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

def flower(center, n, size=1.0):
    """White 5-petal flower facing n, yellow core (seen from both sides)."""
    c, n = Vector(center), Vector(n).normalized()
    u = n.cross(Vector((0, 0, 1)))
    if u.length < 1e-3:
        u = n.cross(Vector((0, 1, 0)))
    u.normalize()
    v = n.cross(u).normalized()
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        d = u * math.cos(a) + v * math.sin(a)
        t = n.cross(d).normalized()
        osph("Petal", c + d * 0.052 * size + n * 0.004 * size, d, t, n, (0.05 * size, 0.038 * size, 0.012 * size), seg=10, rings=6)
    osph("FlowerCore", c + n * 0.008 * size, u, v, n, (0.026 * size, 0.026 * size, 0.022 * size), seg=10, rings=6)

def chibi_frog(center, S, facing, up=(0, 0, 1), sleepy=False, legs=False, arms_to=None):
    """Mint chibi frog like the ref: big head, eyes as bumps on top, cream muzzle + belly, pink cheeks, 'w' mouth."""
    c = Vector(center)
    f = Vector(facing).normalized()
    upv = Vector(up).normalized()
    sidev = f.cross(upv).normalized()
    def P(x, y, z):  # x = side, y = forward, z = up (frog space, units of S)
        return c + (sidev * x + f * y + upv * z) * S
    def E(mat, sc, loc, seg=16, rings=10):
        osph(mat, P(*loc), sidev, f, upv, (sc[0] * S, sc[1] * S, sc[2] * S), seg=seg, rings=rings)
    E("Frog", (0.16, 0.14, 0.15), (0, 0, 0))                     # body
    E("FrogBelly", (0.11, 0.06, 0.11), (0, 0.095, -0.01))         # belly
    E("Frog", (0.22, 0.18, 0.165), (0, 0.02, 0.21), seg=20, rings=12)   # big head
    E("FrogBelly", (0.15, 0.07, 0.075), (0, 0.13, 0.15))          # cream muzzle
    for sx in (1, -1):
        E("Frog", (0.085, 0.08, 0.08), (sx * 0.105, 0.04, 0.33))  # eye bump on top
        if sleepy:   # closed happy eye "^"
            arc = [P(sx * 0.105 + 0.045 * math.cos(a), 0.118, 0.325 + 0.03 * math.sin(a)) for a in
                   [math.radians(20 + 140 * i / 8) for i in range(9)]]
            tube("Eye", arc, 0.009 * S, seg=5)
        else:
            E("Eye", (0.062, 0.03, 0.066), (sx * 0.105, 0.1, 0.335))            # big glossy pupil
            E("EyeWhite", (0.021, 0.01, 0.021), (sx * 0.088, 0.127, 0.36), seg=8, rings=6)
            E("EyeWhite", (0.01, 0.008, 0.01), (sx * 0.122, 0.125, 0.312), seg=6, rings=4)
        E("Cheek", (0.045, 0.012, 0.028), (sx * 0.135, 0.15, 0.165), seg=10, rings=6)
        # arms: shoulder -> hand in front
        if arms_to is None:
            arm = bez(P(sx * 0.14, 0.02, 0.07), P(sx * 0.15, 0.12, 0.0), P(sx * 0.085, 0.16, -0.03), 6)
            tube("Frog", arm, 0.036 * S, seg=8)
            E("Frog", (0.042, 0.036, 0.03), (sx * 0.085, 0.165, -0.035), seg=10, rings=6)
        if legs:
            E("Frog", (0.075, 0.095, 0.06), (sx * 0.12, 0.03, -0.1))           # thigh
            E("Frog", (0.05, 0.07, 0.022), (sx * 0.1, 0.12, -0.14), seg=10, rings=6)   # foot
            for t in (-1, 0, 1):
                E("Frog", (0.02, 0.02, 0.016), (sx * (0.1 + t * 0.03), 0.185, -0.14), seg=6, rings=4)
    w = [(-0.042, 0.15), (-0.021, 0.133), (0.0, 0.146), (0.021, 0.133), (0.042, 0.15)]
    tube("Mouth", [P(x, 0.198 - 0.25 * x * x / 0.0016 * 0.01, z) for x, z in w], 0.0065 * S, seg=5)
    return P, sidev, f, upv

# =================================================================== 1) FrogRod (straight up +Z, hand at origin; bent at the end)
MODEL = "FrogRod"
SHOW = Vector((-1, 0, 0))                               # the side the ref camera sees
POLE_Z0, POLE_Z1 = 0.55, 5.55
POLE_R = lambda z: 0.1 + (0.032 - 0.1) * (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)
WOOD_TOP = 2.7

# --- butt: green ball with a lighter frog-face emboss on both sides
sph("Ball", 0.2, (0, 0, -0.6), seg=22, rings=16)
for sx in (-1, 1):
    osph("BallFace", (sx * 0.183, 0, -0.62), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.115, 0.08, 0.028), seg=16, rings=8)
    for sy in (-1, 1):
        osph("BallFace", (sx * 0.166, sy * 0.066, -0.53), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.046, 0.044, 0.028), seg=10, rings=6)
    osph("Ball", (sx * 0.21, 0, -0.64), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.04, 0.009, 0.005), seg=8, rings=4)   # tiny smile line

# --- grip: wood with grain, cream rings, a spiral of leaves
cyl("Grip", 0.13, 0.122, 0.97, (0, 0, 0.065), seg=18)
random.seed(5)
for k in range(7):
    a = 2 * math.pi * k / 7 + random.uniform(-0.2, 0.2)
    d = Vector((math.cos(a), math.sin(a), 0))
    z0, z1 = random.uniform(-0.4, -0.2), random.uniform(0.3, 0.5)
    tube("WoodDark", [d * 0.1305 + Vector((0, 0, z0)), d * 0.1275 + Vector((0, 0, (z0 + z1) / 2)), d * 0.1245 + Vector((0, 0, z1))], 0.0045, seg=4)
for z, r, h in ((-0.42, 0.145, 0.07), (0.56, 0.135, 0.07)):
    cyl("Ring", r, r, h, (0, 0, z), seg=18)
    loop("Ring", (0, 0, z), (1, 0, 0), (0, 1, 0), r, 0.012, seg=18)
NL, TURNS = 11, 2.0                                       # leaf wrap: 7 leaves following a helix round the grip
Z_A, Z_B, RW = -0.34, 0.46, 0.129
step = 2 * math.pi * TURNS / NL
for i in range(NL):
    a0, a1 = 0.4 + step * i, 0.4 + step * (i + 1.15)
    za, zb = Z_A + (Z_B - Z_A) * i / NL, Z_A + (Z_B - Z_A) * (i + 1.15) / NL
    am = (a0 + a1) / 2
    pa = Vector((RW * math.cos(a0), RW * math.sin(a0), za))
    pb = Vector((RW * math.cos(a1), RW * math.sin(a1), zb))
    pm = Vector((RW / math.cos((a1 - a0) / 2) * math.cos(am), RW / math.cos((a1 - a0) / 2) * math.sin(am), (za + zb) / 2))
    leaf(bez(pa, pm, pb, 8), 0.058, Vector((math.cos(am), math.sin(am), 0)), rib=False, mat="Leaf" if i % 2 == 0 else "Vine")

# --- pole: wood lower half, green stem upper half (many rings so the bend pass can curve it)
def pole_pts(z0, z1, dz=0.08):
    n = max(2, int((z1 - z0) / dz) + 1)
    zs = [z0 + (z1 - z0) * i / (n - 1) for i in range(n)]
    return [Vector((0, 0, z)) for z in zs], [POLE_R(z) for z in zs]
p, r = pole_pts(POLE_Z0, WOOD_TOP + 0.03)
tube("Wood", p, r, seg=16)
p, r = pole_pts(WOOD_TOP - 0.03, POLE_Z1)
tube("Stem", p, r, seg=14)
# (end-cap sphere removed 2026-12-01: Roblox import blew it up into a big green ball at the tip)
# vine round the wood part, thinner vine on the stem, little leaflets on it
vp = helix("Vine", 0.62, WOOD_TOP, POLE_R(0.62) + 0.016, POLE_R(WOOD_TOP) + 0.014, 2.2, 0.018, phase=1.0, n=90)
vp2 = helix("Vine", WOOD_TOP, 5.1, POLE_R(WOOD_TOP) + 0.01, POLE_R(5.1) + 0.008, 2.4, 0.011, phase=1.0 + 2 * math.pi * 2.2, n=80)
for i in (14, 33, 52, 71):
    q = Vector(vp[i])
    d = Vector((q.x, q.y, 0)).normalized()
    leaf(bez(q, q + d * 0.05 + Vector((0, 0, 0.03)), q + d * 0.07 + Vector((0, 0, 0.09)), 6), 0.028, d.cross(Vector((0, 0, 1))), rib=False)
for i in (20, 45, 66):
    q = Vector(vp2[i])
    d = Vector((q.x, q.y, 0)).normalized()
    leaf(bez(q, q + d * 0.04 + Vector((0, 0, 0.02)), q + d * 0.055 + Vector((0, 0, 0.07)), 6), 0.022, d.cross(Vector((0, 0, 1))), rib=False)
# mint tape bands
for z in (0.64, 0.99, WOOD_TOP, 3.5, 4.55):
    rr = POLE_R(z) + 0.012
    cyl("Tape", rr, rr, 0.07, (0, 0, z), seg=16)
    loop("Tape", (0, 0, z + 0.03), (1, 0, 0), (0, 1, 0), rr, 0.006, seg=16)
    loop("Tape", (0, 0, z - 0.03), (1, 0, 0), (0, 1, 0), rr, 0.006, seg=16)

# --- big glossy leaves (in the Y-Z plane so the show side sees their face)
LEAVES = [(2.0, 1, 1.15), (2.6, -1, 1.05), (3.3, 1, 0.95), (4.05, -1, 0.8), (4.75, 1, 0.65)]   # 2026-12-01 user: only 5 leaves (was 8)
for z, s, k in LEAVES:
    k *= 1.3
    d = Vector((0, s, 0))
    base = Vector((0, 0, z)) + d * POLE_R(z) * 0.8
    tube("Vine", [base - d * 0.02, base + d * 0.06 * k + Vector((0, 0, 0.02 * k))], 0.012, seg=5)
    b0 = base + d * 0.055 * k + Vector((0, 0, 0.015 * k))
    leaf(bez(b0, b0 + d * 0.2 * k + Vector((0, 0, 0.06 * k)), b0 + d * 0.33 * k + Vector((0, 0, 0.22 * k)), 10), 0.085 * k,
         Vector((1, 0, -0.25 * s)).normalized())

# --- white flowers
FLOWERS = [(1.95, -0.6, 1.0), (2.33, -0.8, 0.95), (2.95, 0.7, 0.9), (3.92, -0.75, 0.85), (4.45, 0.7, 0.75)]
for z, sy, k in FLOWERS:
    k *= 1.8
    d = Vector((-0.75, sy, 0)).normalized()
    n = (SHOW * 0.85 + Vector((0, sy * 0.45, 0.3))).normalized()
    flower(Vector((0, 0, z)) + d * (POLE_R(z) + 0.035), n, k)

# --- line guides (underside -Y): small cream loops on stalks
for z in (2.0, 2.9, 3.75, 4.5, 5.15):
    rr = POLE_R(z)
    c = Vector((0, -(rr + 0.05), z))
    tube("Ring", [Vector((0, -rr * 0.5, z)), c + Vector((0, 0.02, 0))], 0.007, seg=5)
    loop("Ring", c + Vector((0, -0.02, 0)), (1, 0, 0), (0, 0, 1), 0.022, 0.006, seg=10)

# --- the frog: sits in a leaf cup on the top side (+Y) just above the grip, facing the show side
FROG_FACE = (SHOW + Vector((0, 0.12, 0))).normalized()
FROG_S = 1.45
FROG_C = Vector((-0.1, POLE_R(1.2) + 0.17, 1.22))
P, sidev, fwd, upv = chibi_frog(FROG_C, FROG_S, FROG_FACE)
CUP = Vector((FROG_C.x * 0.7, FROG_C.y * 0.7, FROG_C.z - 0.24))
for k in range(9):
    a = 2 * math.pi * k / 9 + 0.2
    d = Vector((math.cos(a), math.sin(a), 0))
    b0 = CUP + d * 0.07
    nrm = (Vector((0, 0, 1)) * 0.7 - d * 0.7).normalized()
    leaf(bez(b0, b0 + d * 0.2 + Vector((0, 0, 0.03)), b0 + d * 0.32 + Vector((0, 0, 0.17)), 9), 0.17, nrm,
         rib=True, mat="Leaf" if k % 2 == 0 else "Vine")
osph("LeafDark", CUP + Vector((0, 0, -0.02)), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.16, 0.17, 0.05), seg=14, rings=8)

# --- reel (underside -Y): lime wheel with 6 white spokes, face toward the show side
REEL = Vector((-0.03, -0.36, 0.92))
RS = 1.45                                                # reel scale (ref: wheel about as big as the frog head)
RX = SHOW.x                                              # -1: front of the wheel is at -X
tube("Wood", [Vector((0, -0.05, REEL.z)), REEL + Vector((0, 0.15, 0))], 0.04, seg=8)
cyl("ReelGreen", 0.17 * RS, 0.17 * RS, 0.08 * RS, REEL, rot=(0, 90, 0), seg=24)
for s in (1, -1):
    loop("ReelGreen", REEL + Vector((s * 0.045 * RS, 0, 0)), (0, 1, 0), (0, 0, 1), 0.152 * RS, 0.03 * RS, seg=24)
    cyl("ReelLight", 0.135 * RS, 0.135 * RS, 0.012 * RS, REEL + Vector((s * 0.043 * RS, 0, 0)), rot=(0, 90, 0), seg=24)
    for k in range(6):
        a = 2 * math.pi * k / 6 + math.pi / 6
        d = Vector((0, math.cos(a), math.sin(a)))
        tube("Spoke", [REEL + Vector((s * 0.052 * RS, 0, 0)) + d * 0.03 * RS, REEL + Vector((s * 0.052 * RS, 0, 0)) + d * 0.128 * RS], 0.013 * RS, seg=6)
    loop("Spoke", REEL + Vector((s * 0.052 * RS, 0, 0)), (0, 1, 0), (0, 0, 1), 0.128 * RS, 0.008 * RS, seg=24)
    osph("ReelGreen", REEL + Vector((s * 0.055 * RS, 0, 0)), (0, 1, 0), (0, 0, 1), (1, 0, 0), (0.038 * RS, 0.038 * RS, 0.025 * RS), seg=12, rings=8)
H0 = REEL + Vector((RX * 0.07 * RS, 0, 0))
H1 = H0 + Vector((RX * 0.05 * RS, 0.0 * RS, 0.0 * RS))
H2 = H1 + Vector((0, -0.07, -0.08)) * RS
tube("ReelGreen", [H0, H1, H2], 0.018 * RS, seg=8)
sph("ReelLight", 0.034 * RS, H2 + Vector((RX * 0.015 * RS, 0, 0)), seg=12, rings=8)
for s in (1, -1):
    q = H2 + Vector((RX * 0.02 * RS, 0, 0))
    d = Vector((0, -0.6, 0.8 * s)).normalized()
    leaf(bez(q, q + d * 0.06 * RS, q + d * 0.13 * RS + Vector((0, -0.03, 0)), 7), 0.04 * RS, Vector((1, 0, 0)), rib=False)

# --- tip: little leaf sprout + cream eyelet (the line leaves from the eyelet)
TIP = Vector((0, 0, POLE_Z1 + 0.09))
for s in (1, -1):
    q = Vector((0, 0, POLE_Z1 - 0.04))
    d = Vector((0, s * 0.8, 0.6)).normalized()
    leaf(bez(q, q + d * 0.07, q + d * 0.13 + Vector((0, 0, 0.04)), 7), 0.035, Vector((1, 0, 0)), rib=False)
tube("Ring", [Vector((0, 0, POLE_Z1)), TIP - Vector((0, 0, 0.02))], 0.008, seg=5)
loop("Ring", TIP + Vector((0, 0, 0.004)), (0, 1, 0), (0, 0, 1), 0.022, 0.0065, seg=10)

# ------------------------------------------------------------------ rod bend: the ref rod bows toward the reel side (-Y), more near the tip
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.95, POLE_Z1 - 1.95, math.radians(30), 1.5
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
    if model == "FrogRod":
        for v in bm.verts:
            v.co = bend(v.co)
TIP_BENT = bend(TIP)
print("TIP_EYELET_BENT", tuple(round(v, 3) for v in TIP_BENT))

# =================================================================== 2) FrogBobber (sleeping frog on a lily pad; origin = water line)
MODEL = "FrogBobber"
for k in range(5):                                       # 5-lobe pad (clover-like, like the ref charm)
    a = 2 * math.pi * k / 5 + math.pi / 2
    d = Vector((math.cos(a), math.sin(a), 0))
    osph("LilyPad", d * 0.14 + Vector((0, 0, 0.014)), d, Vector((-d.y, d.x, 0)), (0, 0, 1), (0.15, 0.13, 0.022), seg=16, rings=8)
    tube("LilyDark", [Vector((0, 0, 0.037)) + d * 0.04, Vector((0, 0, 0.035)) + d * 0.24], [0.009, 0.004], seg=4)
osph("LilyPad", (0, 0, 0.016), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.16, 0.16, 0.024), seg=18, rings=8)
for (x, y, r) in ((0.2, -0.12, 0.018), (-0.16, -0.2, 0.014)):
    sph("Drop", (r, r, r * 0.7), (x, y, 0.04), seg=8, rings=5)
BOB_FROG = Vector((0, 0.02, 0.13))
BS = 0.72
Pb, _, _, _ = chibi_frog(BOB_FROG, BS, (0, -1, 0), sleepy=True, legs=True)
HEAD_TOP = Pb(0, 0.02, 0.375)
BEAD = HEAD_TOP + Vector((0, 0, 0.07))
tube("Ring", [HEAD_TOP - Vector((0, 0, 0.01)), BEAD], 0.008, seg=5)
sph("Bead", 0.036, BEAD, seg=14, rings=9)
LINE_ATTACH = BEAD + Vector((0, 0, 0.06))
loop("Ring", BEAD + Vector((0, 0, 0.045)), (0, 1, 0), (0, 0, 1), 0.018, 0.006, seg=10)
# crystal drop hanging under the pad
loop("Ring", (0, 0, -0.025), (0, 1, 0), (0, 0, 1), 0.016, 0.006, seg=10)
tube("Ring", [Vector((0, 0, -0.04)), Vector((0, 0, -0.085))], 0.006, seg=5)
cyl("Crystal", 0.055, 0.0, 0.05, (0, 0, -0.11), seg=6, soft=False)       # short cap, point up
cyl("Crystal", 0.0, 0.055, 0.13, (0, 0, -0.2), seg=6, soft=False)        # long drop, point down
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

VIEWS = {"FrogRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                     ("frog", Vector((-1.0, 0.3, 0.15)), Vector((-0.05, 0.05, 1.2)), 2.2),
                     ("reel", Vector((-1.0, -0.3, 0.05)), Vector((0, -0.3, 0.92)), 1.4),
                     ("butt", Vector((-1.0, 0.25, 0.1)), Vector((0, 0, -0.3)), 1.4),
                     ("tip", Vector((-1.0, 0.0, 0.1)), None, 1.6)],
         "FrogBobber": [("side", Vector((0.3, -1.0, 0.45)), None, None), ("top", Vector((0.0, -0.4, 1.0)), None, None)]}
for model, objs in by_model.items():
    tri = 0
    for ob in objs:
        ob.data.calc_loop_triangles()
        tri += len(ob.data.loop_triangles)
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
            f = TIP_BENT + Vector((0, 0.3, -0.5))
        dd = dist if dist is not None else size * 1.25
        scn.render.resolution_x, scn.render.resolution_y = (800, 1000) if (model == "FrogRod" and focus is None and vname != "tip") else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)
