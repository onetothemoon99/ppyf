# Carrot fishing rod v2 (เบ็ดแครอท, RodId Carrot) — rebuilt to match the user's ref picture. 2026-12-09
# Run:  blender.exe -b --factory-startup -P build_carrot_rod.py -- <outdir>      (default outdir = ./out)
# Same frame as the frog rod v2: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   underside = -Y (reel, line guides). The rod bends a little toward -Y above z 2.
#   "Show" side = -X: the reel face, bow and most leaves look toward -X.
# Ref look: bamboo pole with darker joints, a green vine with leaves wrapped round it, an orange ribbon bow, silver line guides,
#   a big striped carrot as the grip with a leafy carrot-top tuft at the butt, a reel that looks like a carrot slice wound with
#   beige line and a little-carrot crank knob, a leaf sprout at the tip.
# Bobber: bunny-head charm on the line, a little carrot lure with leaves, a silver hook below (origin = water line).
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
    "Bamboo": (222, 178, 112), "BambooDark": (168, 120, 66),
    "Carrot": (247, 128, 38), "CarrotDark": (214, 92, 24), "CarrotLight": (255, 178, 92),
    "Leaf": (112, 192, 62), "LeafDark": (66, 140, 44), "Vine": (92, 166, 52),
    "Ribbon": (247, 140, 48), "RibbonDark": (218, 104, 32),
    "Metal": (205, 210, 216), "Thread": (236, 216, 170),
    "White": (255, 255, 255), "Pink": (250, 168, 184), "Black": (35, 30, 30),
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

def carrot(base, axis, length, r, leaves=0, leaf_len=0.0, side=(1, 0, 0), stripes=4):
    """Carrot from its top (base, where the leaves grow) along axis to the point. Orange body + darker stripe marks + leaf tuft."""
    b, ax = Vector(base), Vector(axis).normalized()
    sd = Vector(side)
    sd = (sd - ax * sd.dot(ax)).normalized()
    sd2 = ax.cross(sd).normalized()
    n = 14
    pts, rad = [], []
    for i in range(n):
        u = i / (n - 1)
        pts.append(b + ax * (length * u))
        rad.append(max(0.004, r * (math.sin(min(1.0, u * 7) * math.pi / 2) ** 0.6) * (1 - u) ** 0.75))
    rad[0] = r * 0.55
    tube("Carrot", pts, rad, seg=14)
    for k in range(stripes):          # little curved marks like the drawing
        u = 0.2 + 0.6 * k / max(1, stripes - 1)
        rr = r * (math.sin(min(1.0, u * 7) * math.pi / 2) ** 0.6) * (1 - u) ** 0.75 * 0.97
        a0 = (k * 2.1) % (2 * math.pi)
        arc = [b + ax * (length * u + 0.01 * math.sin(j)) + (sd * math.cos(a0 + j * 0.25) + sd2 * math.sin(a0 + j * 0.25)) * rr for j in range(6)]
        tube("CarrotDark", arc, max(0.0035, r * 0.06), seg=4)
    for k in range(leaves):
        a = 2 * math.pi * k / leaves
        d = (sd * math.cos(a) + sd2 * math.sin(a)) * 0.45 - ax * 1.0
        d.normalize()
        q = b - ax * 0.005
        nrm = d.cross(sd * -math.sin(a) + sd2 * math.cos(a)).normalized()
        leaf(bez(q, q + d * leaf_len * 0.5 + (sd * math.cos(a) + sd2 * math.sin(a)) * leaf_len * 0.15, q + d * leaf_len, 7),
             leaf_len * 0.28, nrm, rib=False, mat="Leaf" if k % 2 == 0 else "LeafDark")

# =================================================================== 1) CarrotRod (straight up +Z, hand at origin; bent near the tip)
MODEL = "CarrotRod"
SHOW = Vector((-1, 0, 0))
SZ = 0.8                                   # 2026-12-09 user: grip + pole 20% smaller (length and thickness)
CAR_Z0, CAR_Z1 = -0.85 * SZ, 0.75 * SZ                # carrot grip: thick top (leafy end) at the butt, point toward the pole
POLE_Z0, POLE_Z1 = 0.55 * SZ, 4.3 * SZ
POLE_R = lambda z: SZ * 0.125 + SZ * (0.07 - 0.125) * (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)

# --- carrot grip
CL = CAR_Z1 - CAR_Z0
CR = 0.31 * SZ
pts, rad = [], []
for i in range(22):
    u = i / 21
    z = CAR_Z0 + CL * u
    pts.append(Vector((0, 0, z)))
    rad.append(CR * (math.sin(min(1.0, u * 6 + 0.12) * math.pi / 2) ** 0.55) * (1 - 0.6 * u ** 1.25))
tube("Carrot", pts, rad, seg=24)
osph("Carrot", (0, 0, CAR_Z0 + 0.02), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.19 * SZ, 0.19 * SZ, 0.055 * SZ), seg=20, rings=8)   # round off the butt
random.seed(11)
for k in range(13):                         # the drawing's short curved stripe marks
    u = 0.12 + 0.8 * (k + random.uniform(-0.25, 0.25)) / 13
    z = CAR_Z0 + CL * u
    rr = CR * (1 - 0.6 * u ** 1.25) + 0.003
    a0 = random.uniform(0, 2 * math.pi)
    span = random.uniform(0.7, 1.2)
    arc = [Vector((rr * math.cos(a0 + span * j / 7), rr * math.sin(a0 + span * j / 7), z + 0.012 * math.sin(math.pi * j / 7))) for j in range(8)]
    tube("CarrotDark", arc, 0.01, seg=5)
# leafy carrot top at the butt (feathery: stems with several small leaves, fanning downward)
for k in range(7):
    a = 2 * math.pi * k / 7 + 0.3
    d = Vector((math.cos(a), math.sin(a), 0))
    q0 = Vector((0, 0, CAR_Z0 - 0.02)) + d * 0.04
    L = 0.42 + 0.1 * ((k * 3) % 4) / 3
    stem = bez(q0, q0 + d * 0.12 - Vector((0, 0, L * 0.4)), q0 + d * (0.2 + 0.08 * (k % 2)) - Vector((0, 0, L)), 8)
    tube("LeafDark", stem, [0.018, 0.016, 0.014, 0.012, 0.01, 0.009, 0.008, 0.006], seg=6)
    side = d.cross(Vector((0, 0, 1))).normalized()
    for j, t in enumerate((0.4, 0.62, 0.82, 1.0)):
        p = stem[min(7, int(t * 7))]
        s = 1 if j % 2 == 0 else -1
        ld = (d * 0.5 + side * s * 0.75 - Vector((0, 0, 0.55))).normalized() if t < 1 else (d * 0.4 - Vector((0, 0, 1))).normalized()
        ll = 0.13 if t < 1 else 0.16
        nrm = ld.cross(side if t < 1 else d).normalized()
        leaf(bez(p, p + ld * ll * 0.5 + nrm * 0.01, p + ld * ll, 6), ll * 0.45, nrm, rib=False, mat="Leaf" if (k + j) % 2 else "Vine")

# --- bamboo pole with darker joints
def pole_pts(z0, z1, dz=0.08):
    n = max(2, int((z1 - z0) / dz) + 1)
    zs = [z0 + (z1 - z0) * i / (n - 1) for i in range(n)]
    return [Vector((0, 0, z)) for z in zs], [POLE_R(z) for z in zs]
p, r = pole_pts(POLE_Z0, POLE_Z1)
tube("Bamboo", p, r, seg=16)
for z in [v * SZ for v in (0.95, 1.5, 2.05, 2.6, 3.15, 3.65, 4.1)]:
    rr = POLE_R(z)
    cyl("BambooDark", rr + 0.016, rr + 0.016, 0.045, (0, 0, z), seg=16)
    loop("BambooDark", (0, 0, z), (1, 0, 0), (0, 1, 0), rr + 0.016, 0.013, seg=16)

# --- orange ribbon bow just above the carrot (faces the show side)
BOW_Z = 1.0 * SZ
rr = POLE_R(BOW_Z) + 0.014
cyl("Ribbon", rr, rr, 0.07, (0, 0, BOW_Z), seg=16)
K = Vector((-rr - 0.02, 0, BOW_Z))
osph("RibbonDark", K, (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.045, 0.05, 0.035), seg=12, rings=8)
for s in (1, -1):
    # loop: out to the side and slightly up, back to the knot (flat ribbon, its face toward -X)
    lp = bez(K + Vector((0, s * 0.02, 0.01)), K + Vector((-0.03, s * 0.34, 0.24)), K + Vector((0, s * 0.02, -0.01)), 16)
    tube("Ribbon", lp, [0.03, 0.045, 0.06, 0.068, 0.072, 0.072, 0.07, 0.068, 0.068, 0.07, 0.072, 0.07, 0.065, 0.055, 0.042, 0.03],
         seg=10, normal=(-1, 0, 0), flat=0.18)
    # tail hanging down, pointed end
    tp = bez(K + Vector((0, s * 0.02, -0.02)), K + Vector((-0.02, s * 0.12, -0.16)), K + Vector((-0.01, s * 0.1, -0.34)), 9)
    tube("Ribbon", tp, [0.03, 0.038, 0.044, 0.048, 0.05, 0.05, 0.046, 0.03, 0.006], seg=10, normal=(-1, 0, 0), flat=0.18)

# --- vine wrapped round the pole, leaves on it, two curly tendrils
def helix(mat, z0, z1, r0, r1, turns, thick, phase=0.0, n=60):
    out = []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        r = r0 + (r1 - r0) * u
        out.append((r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * u))
    tube(mat, out, thick, seg=6)
    return out
VP = helix("Vine", BOW_Z + 0.05, POLE_Z1 - 0.12, POLE_R(1.2 * SZ) + 0.02, POLE_R(4.1 * SZ) + 0.016, 2.3, 0.022, phase=2.2, n=100)
for i, k in ((9, 1.45), (22, 1.5), (36, 1.35), (50, 1.4), (63, 1.25), (76, 1.25), (88, 1.1)):
    q = Vector(VP[i])
    d = Vector((q.x, q.y, 0)).normalized()
    d = (d * 0.8 + SHOW * 0.35 + Vector((0, 0, 0.35))).normalized()
    t = Vector(VP[i + 1]) - Vector(VP[i - 1])
    nrm = d.cross(t).normalized()
    if nrm.x > 0:
        nrm = -nrm
    nrm = (nrm + SHOW * 0.6).normalized()
    stalk = q + d * 0.04 * k
    tube("Vine", [q, stalk], 0.008, seg=5)
    leaf(bez(stalk, stalk + d * 0.11 * k + Vector((0, 0, 0.02)), stalk + d * 0.2 * k + Vector((0, 0, 0.07 * k)), 9), 0.095 * k, nrm,
         rib=True, mat="Leaf")
for i in (30, 70):
    q = Vector(VP[i])
    d = Vector((q.x, q.y, 0)).normalized()
    curl = []
    for j in range(22):
        u = j / 21
        a = u * 2.6 * math.pi
        rad_c = 0.06 * (1 - 0.75 * u)
        curl.append(q + d * (0.02 + 0.05 * u) + d * rad_c * math.cos(a) + Vector((0, 0, 0.05 + rad_c * math.sin(a))))
    tube("Vine", curl, [0.007 * (1 - 0.6 * j / 21) for j in range(22)], seg=5)

# --- silver line guides (underside -Y): stalk + loop
for z in [v * SZ for v in (1.75, 2.7, 3.55)]:
    rr = POLE_R(z)
    c = Vector((0, -(rr + 0.09), z))
    tube("Metal", [Vector((0, -rr * 0.5, z - 0.04)), c + Vector((0, 0.045, -0.01))], 0.012, seg=6)
    loop("Metal", c, (0, 1, 0), (1, 0, 0), 0.048, 0.011, seg=14)

# --- tip: leaf sprout + silver eyelet (line leaves from the eyelet)
TIP = Vector((0, 0, POLE_Z1 + 0.06))
for a, L, up in ((-0.5, 0.36, 0.55), (2.2, 0.32, 0.45), (3.9, 0.3, 0.6)):
    q = Vector((0, 0, POLE_Z1 - 0.06))
    d = Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, up)).normalized()
    nrm = d.cross(Vector((0, 0, 1))).normalized()
    nrm = (nrm + SHOW * 0.5).normalized()
    tube("Vine", [q, q + d * 0.05], 0.009, seg=5)
    leaf(bez(q + d * 0.04, q + d * L * 0.6 + Vector((0, 0, 0.03)), q + d * L + Vector((0, 0, 0.06)), 9), L * 0.42, nrm, rib=True)
tube("Metal", [Vector((0, 0, POLE_Z1 - 0.02)), TIP - Vector((0, 0, 0.022))], 0.009, seg=5)
loop("Metal", TIP, (0, 1, 0), (0, 0, 1), 0.024, 0.007, seg=10)

# --- reel (underside -Y): spool of beige line between a carrot-slice face plate (show side) and a back plate
REEL = Vector((0, -0.6 + 0.31 * (1 - SZ), 0.1 * SZ))
RR = 0.29
tube("CarrotDark", [Vector((0, -0.2, REEL.z + 0.05)), Vector((0, -0.38, REEL.z + 0.02)), REEL + Vector((0.14, 0.0, 0))], 0.04, seg=8)
cyl("Thread", 0.2, 0.2, 0.26, REEL, rot=(0, 90, 0), seg=24)
for k in range(9):                                       # wound line
    x = -0.115 + 0.23 * k / 8
    loop("Thread", REEL + Vector((x, 0, 0)), (0, 1, 0), (0, 0, 1), 0.205 + 0.006 * (k % 2), 0.013, seg=20)
cyl("CarrotDark", 0.24, 0.24, 0.025, REEL + Vector((0.145, 0, 0)), rot=(0, 90, 0), seg=24)    # back plate
FP = REEL + Vector((-0.15, 0, 0))                        # face plate = carrot slice
cyl("Carrot", RR, RR, 0.05, FP, rot=(0, 90, 0), seg=28)
loop("CarrotDark", FP + Vector((-0.026, 0, 0)), (0, 1, 0), (0, 0, 1), RR - 0.012, 0.012, seg=28)
cyl("CarrotLight", RR * 0.72, RR * 0.72, 0.012, FP + Vector((-0.026, 0, 0)), rot=(0, 90, 0), seg=28)
for k in range(10):                                      # slice segments
    a = 2 * math.pi * k / 10
    d = Vector((0, math.cos(a), math.sin(a)))
    tube("Carrot", [FP + Vector((-0.034, 0, 0)) + d * 0.07, FP + Vector((-0.034, 0, 0)) + d * RR * 0.7], 0.009, seg=5)
cyl("Carrot", 0.06, 0.06, 0.02, FP + Vector((-0.036, 0, 0)), rot=(0, 90, 0), seg=16)
osph("CarrotDark", FP + Vector((-0.05, 0, 0)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.035, 0.035, 0.022), seg=12, rings=8)
# crank: orange arm from the hub to a little-carrot knob with leaves (bottom right in the ref)
H0 = FP + Vector((-0.055, 0, 0))
H1 = H0 + Vector((-0.02, -0.14, -0.14))
tube("Carrot", [H0, H0 + Vector((-0.01, -0.07, -0.07)), H1], 0.022, seg=8)
cyl("CarrotDark", 0.03, 0.03, 0.03, H1 + Vector((-0.02, 0, 0)), rot=(0, 90, 0), seg=12)
MC = H1 + Vector((-0.06, 0, 0))
carrot(MC + Vector((0, -0.05, 0.03)), (0, 0.55, -1), 0.19, 0.05, leaves=0, side=(1, 0, 0), stripes=3)
for s, a in ((1, 0.0), (-1, 0.0), (0, 0.0)):
    q = MC + Vector((0, -0.05, 0.03))
    d = Vector((-0.2, -0.45 + 0.35 * s, 0.85)).normalized()
    leaf(bez(q, q + d * 0.06, q + d * 0.12 + Vector((0, 0, 0.02)), 6), 0.045, Vector((1, 0, 0)), rib=False, mat="Leaf" if s else "LeafDark")

# ------------------------------------------------------------------ rod bend: a gentle bow toward -Y, more near the tip
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.6 * SZ, POLE_Z1 + 0.2 - 1.6 * SZ, math.radians(16), 1.6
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
    if model == "CarrotRod":
        for v in bm.verts:
            v.co = bend(v.co)
TIP_BENT = bend(TIP)
print("TIP_EYELET_BENT", tuple(round(v, 3) for v in TIP_BENT))

# =================================================================== 2) CarrotBobber (origin = water line, Z up)
# from the top: silver ring (line attach) on a bunny-head charm, short line, carrot lure with leaves, silver hook below.
MODEL = "CarrotBobber"
CAR_TOP = Vector((0, 0, 0.2))
carrot(CAR_TOP, (0, 0, -1), 0.3, 0.062, leaves=0, side=(0, -1, 0), stripes=4)
for a in (-0.5, 0.0, 0.5):
    d = Vector((math.sin(a) * 0.55, 0.15 * a, 1)).normalized()
    q = CAR_TOP + Vector((0, 0, -0.01))
    leaf(bez(q, q + d * 0.07, q + d * 0.14 + Vector((math.sin(a) * 0.02, 0, 0)), 7), 0.05, Vector((0, 1, 0)), rib=False,
         mat="Leaf" if a else "LeafDark")
# hook: shank down from the carrot point, J bend, barb
HK = CAR_TOP + Vector((0, 0, -0.3))
loop("Metal", HK + Vector((0, 0, -0.012)), (0, 1, 0), (0, 0, 1), 0.014, 0.005, seg=10)
hook = [HK + Vector((0, 0, -0.025)), HK + Vector((0, 0, -0.12))]
for j in range(1, 10):
    a = math.pi * j / 9
    hook.append(HK + Vector((0, -0.045 + 0.045 * math.cos(a), -0.12 - 0.045 * math.sin(a))))
hook.append(hook[-1] + Vector((0, 0, 0.05)))
tube("Metal", hook, 0.008, seg=6)
tip = hook[-1]
tube("Metal", [tip, tip + Vector((0, 0.022, -0.025))], [0.007, 0.002], seg=5)
# line between the carrot and the bunny
BUN = Vector((0, 0, 0.5))
tube("Thread", [CAR_TOP + Vector((0, 0, 0.03)), BUN - Vector((0, 0, 0.06))], 0.006, seg=5)
# bunny head charm, face toward -Y
F = Vector((0, -1, 0))
osph("White", BUN, (1, 0, 0), (0, 0, 1), (0, -1, 0), (0.075, 0.065, 0.062), seg=18, rings=12)
for sx in (1, -1):
    base = BUN + Vector((sx * 0.032, 0, 0.05))
    ear = bez(base, base + Vector((sx * 0.012, 0, 0.06)), base + Vector((sx * 0.02, 0.005, 0.12)), 8)
    tube("White", ear, [0.02, 0.026, 0.028, 0.028, 0.026, 0.022, 0.015, 0.004], seg=10, normal=(0, 1, 0), flat=0.5)
    inner = [Vector(p) + Vector((0, -0.012, 0)) for p in ear[1:-1]]
    tube("Pink", inner, [0.009, 0.013, 0.014, 0.013, 0.01, 0.004], seg=8, normal=(0, 1, 0), flat=0.35)
    osph("Black", BUN + Vector((sx * 0.028, -0.058, 0.008)), (1, 0, 0), (0, 0, 1), (0, -1, 0), (0.011, 0.014, 0.008), seg=10, rings=6)
    osph("Pink", BUN + Vector((sx * 0.048, -0.05, -0.018)), (1, 0, 0), (0, 0, 1), (0, -1, 0), (0.016, 0.01, 0.006), seg=10, rings=6)
osph("Pink", BUN + Vector((0, -0.064, -0.006)), (1, 0, 0), (0, 0, 1), (0, -1, 0), (0.01, 0.008, 0.006), seg=8, rings=5)
mouth = [BUN + Vector((0.016 * math.cos(a), -0.062, -0.02 + 0.008 * math.sin(a))) for a in [math.radians(200 + 140 * i / 6) for i in range(7)]]
tube("Black", mouth, 0.0035, seg=4)
RING = BUN + Vector((0, 0, 0.082))
loop("Metal", RING, (0, 1, 0), (0, 0, 1), 0.016, 0.0055, seg=10)
LINE_ATTACH = RING + Vector((0, 0, 0.016))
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

VIEWS = {"CarrotRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                       ("ref", Vector((-1.0, -0.25, 0.1)), None, None),
                       ("grip", Vector((-1.0, -0.3, 0.1)), Vector((0, -0.25, 0.0)), 2.2),
                       ("bow", Vector((-1.0, 0.1, 0.1)), Vector((0, 0, 1.05)), 1.6),
                       ("tip", Vector((-1.0, 0.0, 0.1)), None, 1.6)],
         "CarrotBobber": [("side", Vector((0.25, -1.0, 0.2)), None, None), ("top", Vector((0.0, -0.5, 1.0)), None, None)]}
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
        tall = model == "CarrotRod" and focus is None and vname != "tip"
        scn.render.resolution_x, scn.render.resolution_y = (700, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)
