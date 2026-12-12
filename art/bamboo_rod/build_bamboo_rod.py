# Bamboo fishing rod v2 (เบ็ดไม้ไผ่, RodId Bamboo — the free starter rod) — rebuilt to match the user's ref picture. 2026-12-11
# Run:  blender.exe -b --factory-startup -P build_bamboo_rod.py -- <outdir>      (default outdir = ./out)
# Same frame as the carrot / frog v2 rods: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   underside = -Y (reel, line guides, line). The rod bends a little toward -Y near the tip.
#   "Show" side = -X: the reel face, crank, bow, ladybug and most leaves look toward -X.
# Ref look: bright green bamboo pole with pale raised joints, slim bamboo-leaf sprays (tip, middle-right, lower-left),
#   2 silver ring guides on the right, a polished hollow-bamboo spool reel wound with brown line and a wooden crank,
#   jute twine wrapped round the grip with a jute bow, a little red ladybug near the butt.
# Bobber: wooden acorn (cap + body) with a leaf on top, ring for the line, silver hook below (origin = water line).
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
    "Bamboo": (138, 192, 72), "BambooLight": (196, 222, 128), "BambooDark": (96, 146, 52), "BambooEnd": (176, 160, 96),
    "Leaf": (104, 178, 66), "LeafDark": (64, 132, 48),
    "Spool": (222, 178, 104), "SpoolDark": (164, 116, 62), "Wood": (120, 78, 44), "LineBrown": (132, 92, 56),
    "Jute": (206, 172, 116), "JuteDark": (160, 124, 80),
    "Metal": (205, 210, 216), "Thread": (214, 214, 206),
    "Red": (220, 40, 36), "Black": (30, 26, 26), "White": (255, 255, 255),
    "Acorn": (206, 136, 70), "AcornCap": (136, 90, 52), "AcornCapDark": (104, 66, 38),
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

def osph(mat, loc, u, v, n, scale, seg=14, rings=9):
    u, v, n = Vector(u).normalized(), Vector(v).normalized(), Vector(n).normalized()
    # keep a right-handed basis so the sphere is not inside-out
    if u.cross(v).dot(n) < 0:
        u = -u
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

def bleaf(base, d, L, normal, mat="Leaf", droop=0.18):
    """Slim bamboo leaf: short stalk, widest at ~30 %, long pointed tip, droops a little, dark mid-rib."""
    b, d, nv = Vector(base), Vector(d).normalized(), Vector(normal).normalized()
    nv = (nv - d * nv.dot(d)).normalized()
    side = d.cross(nv).normalized()
    down = Vector((0, 0, -1))
    m = 11
    pts = []
    for i in range(m):
        u = i / (m - 1)
        pts.append(b + d * (L * u) + down * (L * droop * u * u) + side * (L * 0.03 * math.sin(math.pi * u)))
    W = L * 0.125
    prof = []
    for i in range(m):
        u = i / (m - 1)
        prof.append(W * max(0.1, math.sin(math.pi / 2 * min(1.0, u / 0.3)) ** 0.8 * (1 - u) ** 0.55))
    prof[0] = W * 0.2
    prof[-1] = 0.003
    tube(mat, pts, prof, seg=8, normal=nv, flat=0.12)
    off = W * 0.12 * 0.8
    for s in (1, -1):
        rp = [Vector(p) + nv * off * s for p in pts[1:-1]]
        tube("LeafDark", rp, [W * 0.08] * (len(rp) - 1) + [0.002], seg=4)

LEAF_K = 1.4 * 0.7                          # leaves bigger than first draft, then 2026-12-11 user: 30% smaller
def spray(base, out_dir, leaves, twig=0.12, mat_cycle=("Leaf", "LeafDark", "Leaf")):
    """Little twig from a joint, then a fan of bamboo leaves. leaves = [(angle_deg about the twig, up, length)]."""
    q0 = Vector(base)
    od = Vector(out_dir).normalized()
    q1 = q0 + od * twig + Vector((0, 0, twig * 0.35))
    tube("LeafDark", [q0, (q0 + q1) / 2 + Vector((0, 0, 0.01)), q1], [0.014, 0.011, 0.008], seg=5)
    a1 = od.cross(Vector((0, 0, 1)))
    if a1.length < 1e-4:
        a1 = Vector((1, 0, 0))
    a1.normalize()
    for k, (ang, up, L) in enumerate(leaves):
        a = math.radians(ang)
        d = (od * math.cos(a) + a1 * math.sin(a) + Vector((0, 0, up))).normalized()
        # leaf blade faces the viewer (-X) with a small random twist, like the drawing's flat sprays
        nrm = (SHOW + Vector((0, 0.25 * math.sin(k * 2.3), 0.2 * math.cos(k * 1.7)))).normalized()
        bleaf(q1, d, L * LEAF_K, nrm, mat=mat_cycle[k % len(mat_cycle)])

# =================================================================== 1) BambooRod (straight up +Z, hand at origin; bent near the tip)
MODEL = "BambooRod"
SHOW = Vector((-1, 0, 0))
UNDER = Vector((0, -1, 0))
Z0, Z1 = -1.0, 5.75                       # butt .. tip of the bamboo (the hand holds it at z 0)
R0, R1 = 0.105, 0.055
def PR(z):
    return R0 + (R1 - R0) * (z - Z0) / (Z1 - Z0)

# --- pole: one tube, each internode slightly fatter in the middle (cute bamboo bulge)
JOINTS = [-0.2, 0.62, 1.42, 2.2, 2.95, 3.65, 4.3, 4.9, 5.42]
zs = [Z0 + (Z1 - Z0) * i / 120 for i in range(121)]
pts, rad = [], []
for z in zs:
    prev = max([Z0] + [j for j in JOINTS if j <= z])
    nxt = min([Z1] + [j for j in JOINTS if j > z])
    u = (z - prev) / max(1e-4, nxt - prev)
    pts.append(Vector((0, 0, z)))
    rad.append(PR(z) * (0.96 + 0.06 * math.sin(math.pi * u)))
tube("Bamboo", pts, rad, seg=18)
# raised pale joint ring + a thin dark line just under it (like the drawing)
for z in JOINTS:
    rr = PR(z)
    loop("BambooLight", (0, 0, z), (1, 0, 0), (0, 1, 0), rr * 1.02, rr * 0.16, seg=18)
    loop("BambooDark", (0, 0, z - rr * 0.22), (1, 0, 0), (0, 1, 0), rr * 0.985, rr * 0.06, seg=18)
# a few faint long streaks along the canes (darker green), on the show side
random.seed(5)
for k in range(10):
    z0 = random.uniform(Z0 + 0.1, Z1 - 0.6)
    ln = random.uniform(0.25, 0.5)
    a = math.pi + random.uniform(-0.9, 0.9)
    s = [Vector((math.cos(a) * PR(z0 + ln * t) * 0.99, math.sin(a) * PR(z0 + ln * t) * 0.99, z0 + ln * t)) for t in (0, 0.5, 1)]
    if any(abs(p.z - j) < 0.05 for p in s for j in JOINTS):
        continue
    tube("BambooDark", s, [0.004, 0.006, 0.003], seg=4)
# butt end: closed node, a little paler/older
cyl("BambooEnd", PR(Z0) * 1.03, PR(Z0) * 1.05, 0.05, (0, 0, Z0 + 0.02), seg=18)
loop("BambooLight", (0, 0, Z0 + 0.05), (1, 0, 0), (0, 1, 0), PR(Z0) * 1.05, PR(Z0) * 0.15, seg=18)
# tip: closed knob joint + silver eyelet the line leaves from
cyl("BambooLight", PR(Z1) * 1.05, PR(Z1) * 0.8, 0.05, (0, 0, Z1 + 0.02), seg=14)
TIP = Vector((0, -0.04, Z1 + 0.09))
tube("Metal", [Vector((0, -0.02, Z1 + 0.03)), TIP - Vector((0, 0, 0.02))], 0.007, seg=5)
loop("Metal", TIP, (0, 1, 0), (0, 0, 1), 0.022, 0.006, seg=10)

# --- jute twine round the grip: two wrapped bands with a few crossing turns, a jute bow, two hanging tails
def wrap(z0, z1, turns, thick, mat="Jute", phase=0.0):
    n = int(turns * 16) + 2
    p = []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        z = z0 + (z1 - z0) * u
        r = PR(z) * 1.0 + thick * 0.8
        p.append((r * math.cos(a), r * math.sin(a), z))
    tube(mat, p, thick, seg=6)
B1 = (-0.85, -0.42)
B2 = (0.02, 0.4)
wrap(B1[0], B1[1], 8.5, 0.024)
wrap(B2[0], B2[1], 8.0, 0.024)
wrap(B1[0] + 0.02, B1[1] - 0.02, 2.2, 0.016, mat="JuteDark", phase=1.0)      # a few looser crossing turns, darker
wrap(B2[0] + 0.02, B2[1] - 0.02, 2.0, 0.016, mat="JuteDark", phase=2.4)
# twine running between the bands on the show side (ties them together)
tube("Jute", [Vector((-PR(-0.4) - 0.02, 0.02, B1[1])), Vector((-PR(-0.2) - 0.035, 0.0, -0.2)), Vector((-PR(0.0) - 0.02, -0.02, B2[0]))],
     0.02, seg=6)
# bow on the show side, just below the upper band
BOW = Vector((-PR(-0.12) - 0.05, 0.0, -0.12))
osph("JuteDark", BOW, (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.05, 0.055, 0.035), seg=12, rings=8)
def bow_loop(mat, s, length, width, thick, lift):
    D = Vector((0, s, lift)).normalized()
    P = Vector((0, -lift * s, 1)).normalized()
    pts = []
    for j in range(20):
        t = 2 * math.pi * j / 20
        pts.append(BOW + Vector((-0.02 * math.sin(t / 2), 0, 0)) + D * (length / 2 * (1 - math.cos(t))) + P * (width * math.sin(t)))
    tube(mat, pts, thick, seg=6, closed=True, caps=False)
for s in (1, -1):
    bow_loop("Jute", s, 0.3, 0.085, 0.022, 0.45)
    bow_loop("JuteDark", s, 0.24, 0.06, 0.012, 0.47)
    tp = bez(BOW + Vector((0, s * 0.015, -0.02)), BOW + Vector((-0.03, s * 0.08, -0.18)), BOW + Vector((-0.015, s * 0.12, -0.36)), 10)
    tube("Jute", tp, [0.02, 0.02, 0.019, 0.019, 0.018, 0.018, 0.017, 0.016, 0.015, 0.012], seg=6)
    end = Vector(tp[-1])                    # frayed end: three little strands
    for j, off in enumerate((-0.02, 0.0, 0.02)):
        tube("JuteDark", [end, end + Vector((-0.005, s * 0.01 + off, -0.04 - 0.01 * j))], [0.007, 0.002], seg=4)

# --- ladybug sitting on the lower twine, show side
LS_ = 1.5                                   # ladybug scale (bigger, like the drawing)
LB = Vector((-PR(-0.62) - 0.055 * LS_, 0.03, -0.66))
def lbv(x, y, z):
    return LB + Vector((x, y, z)) * LS_
osph("Red", LB, (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.058 * LS_, 0.07 * LS_, 0.036 * LS_), seg=16, rings=10)
osph("Black", lbv(0.0, 0.0, 0.066), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.036 * LS_, 0.024 * LS_, 0.026 * LS_), seg=12, rings=8)
tube("Black", [lbv(-0.037, 0, 0.055), lbv(-0.037, 0, -0.068)], 0.005 * LS_, seg=4)       # wing split
for (dy, dz) in ((0.03, 0.025), (-0.03, 0.025), (0.034, -0.025), (-0.034, -0.025), (0.0, -0.045)):
    osph("Black", lbv(-0.032, dy, dz), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.012 * LS_, 0.012 * LS_, 0.006 * LS_), seg=8, rings=5)
for s in (1, -1):
    osph("White", lbv(-0.022, s * 0.014, 0.082), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.007 * LS_, 0.007 * LS_, 0.004 * LS_), seg=8, rings=5)
    tube("Black", [lbv(-0.01, s * 0.012, 0.09), lbv(-0.015, s * 0.035, 0.125)], 0.003 * LS_, seg=4)    # feelers
    for dz in (0.03, -0.005, -0.04):                                                                 # legs
        tube("Black", [lbv(0.0, s * 0.05, dz), lbv(0.025, s * 0.075, dz - 0.01)], 0.004 * LS_, seg=4)

# --- reel (2026-12-11 fix: was turned 40° and looked crooked in hand). Now like a real fly reel: hangs straight under the
#     pole just above the upper twine band, spool axis = side-to-side (X), face + crank toward the show side (-X).
#     Frame: big back plate + a bamboo reel seat wrapped on the pole, a short post from the seat to the frame top.
REEL_Z = 0.66
SR = 0.23          # spool rim radius
SW = 0.24          # spool width between the rims
REEL = Vector((0.0, -(PR(REEL_Z) + 0.035 + SR), REEL_Z))
A = Vector((1, 0, 0))                 # axis; the face is at -A (show side)
U = Vector((0, 0, 1))
V = Vector((0, 1, 0))
def disc(mat, r, depth, c, seg=28):
    tube(mat, [c - A * depth / 2, c + A * depth / 2], r, seg=seg)
def ring(mat, c, r, thick, seg=28):
    loop(mat, c, U, V, r, thick, seg=seg)
# reel seat: a short bamboo sleeve on the underside of the pole, tied with twine at both ends
SEAT0, SEAT1 = REEL_Z - 0.2, REEL_Z + 0.2
tube("Spool", [Vector((0, -PR(SEAT0) * 0.55, SEAT0)), Vector((0, -PR(REEL_Z) * 0.55, REEL_Z)), Vector((0, -PR(SEAT1) * 0.55, SEAT1))],
     [PR(SEAT0) * 0.75, PR(REEL_Z) * 0.8, PR(SEAT1) * 0.75], seg=12)
for z in (SEAT0 + 0.03, SEAT1 - 0.03):
    wrap(z - 0.03, z + 0.03, 2.0, 0.016, mat="JuteDark")
# post from the seat down to the top of the reel frame (at the back plate side, so it never crosses the line)
TOPZ = REEL + U * 0.0 + V * SR          # top of the rim (toward the pole)
tube("SpoolDark", [Vector((SW / 2 + 0.02, -PR(REEL_Z) * 0.9, REEL_Z)), REEL + A * (SW / 2 + 0.02) + V * (SR - 0.01)], [0.035, 0.03], seg=8)
disc("SpoolDark", 0.05, SW + 0.12, REEL, seg=12)                                    # axle
disc("LineBrown", SR * 0.8, SW - 0.04, REEL, seg=26)                                 # wound line body
for k in range(8):
    t = -0.5 + k / 7
    ring("LineBrown", REEL + A * (t * (SW - 0.06)), SR * 0.8 + 0.005 * (k % 2), 0.012, seg=26)
for s in (1, -1):                                                                     # two bamboo rims (hollow cane slices)
    c = REEL + A * (s * (SW / 2 + 0.02))
    disc("Spool", SR, 0.05, c)
    ring("BambooEnd", c + A * (s * 0.027), SR - 0.008, 0.011)
    ring("SpoolDark", c, SR + 0.004, 0.009)
disc("SpoolDark", SR * 0.92, 0.02, REEL + A * (SW / 2 + 0.055))                       # back frame plate
# hollow look on the face: dark inside of the cane, pale cane wall, wooden hub
FACE = REEL - A * (SW / 2 + 0.046)
disc("SpoolDark", SR * 0.66, 0.008, FACE, seg=26)
ring("Spool", FACE - A * 0.005, SR * 0.66, 0.014, seg=26)
disc("Wood", SR * 0.3, 0.016, FACE - A * 0.006, seg=18)
osph("SpoolDark", FACE - A * 0.02, U, V, -A, (0.04, 0.04, 0.022), seg=12, rings=8)
for k in range(6):
    a = 2 * math.pi * k / 6 + 0.3
    d = U * math.cos(a) + V * math.sin(a)
    tube("SpoolDark", [FACE - A * 0.008 + d * SR * 0.36, FACE - A * 0.008 + d * SR * 0.6], 0.008, seg=4)
for a in (2.2, 2.6):                                                                   # polished highlights on the rim
    d = U * math.cos(a) + V * math.sin(a)
    tube("White", [FACE + A * 0.025 + d * (SR - 0.025), FACE + A * 0.025 + d * (SR - 0.025) + (U * -math.sin(a) + V * math.cos(a)) * 0.06], 0.005, seg=4)
# crank: wooden arm from the hub out and down (away from the pole), round wooden knob pointing to the show side
H0 = FACE - A * 0.03
H1 = H0 - V * 0.14 - U * 0.05
tube("Wood", [H0, (H0 + H1) / 2 - A * 0.008, H1], [0.026, 0.022, 0.022], seg=8)
disc("Wood", 0.026, 0.04, H1 - A * 0.018, seg=10)
KN = H1 - A * 0.085
tube("SpoolDark", [H1 - A * 0.035, KN], [0.026, 0.03], seg=10)
osph("Wood", KN - A * 0.012, U, V, -A, (0.042, 0.042, 0.032), seg=12, rings=8)
LINE_TOP = REEL + V * (SR * 0.8)

# --- silver ring guides on the underside (-Y): stalk + ring
GUIDES = [2.72, 3.95]
GRING = []
for z in GUIDES:
    rr = PR(z)
    c = Vector((0, -(rr + 0.075), z))
    tube("Metal", [Vector((0, -rr * 0.5, z - 0.035)), c + Vector((0, 0.035, -0.008))], 0.011, seg=6)
    loop("Metal", c, (0, 1, 0), (1, 0, 0), 0.04, 0.01, seg=14)
    tube("Metal", [Vector((0, -rr * 0.7, z - 0.05)), Vector((0, -rr * 0.7, z + 0.05))], 0.012, seg=6)      # wrap foot
    GRING.append(c)
# static line: off the spool top, through the guides, to the tip eyelet
LS = LINE_TOP
tube("Thread", [LS, GRING[0], GRING[1], TIP], 0.006, seg=4)

# --- bamboo-leaf sprays (positions read off the ref: tip cluster, middle-right, lower-left)
spray(Vector((0, 0.03, 5.42)), Vector((-0.25, 0.8, 0.4)), [(-25, 0.55, 0.62), (15, 0.25, 0.7), (55, -0.05, 0.55)])       # tip, up-left
spray(Vector((0, -0.03, 5.42)), Vector((-0.2, -0.9, 0.2)), [(-10, 0.35, 0.6), (30, 0.0, 0.66), (70, -0.2, 0.5)])          # tip, right
spray(Vector((0, -0.05, 3.65)), Vector((-0.25, -1, 0.1)), [(-40, 0.35, 0.58), (-10, 0.12, 0.66), (20, -0.08, 0.62),
                                                             (50, -0.25, 0.55), (80, -0.4, 0.45)])                            # middle-right
spray(Vector((0, 0.06, 2.95)), Vector((-0.2, 1, 0.15)), [(-35, 0.3, 0.58), (0, 0.05, 0.64), (35, -0.15, 0.56), (70, -0.35, 0.46)])  # lower-left
spray(Vector((0, 0.05, 1.42)), Vector((-0.3, 1, -0.1)), [(-20, 0.1, 0.36), (25, -0.2, 0.32)], twig=0.07)                    # tiny pair above the reel

# ------------------------------------------------------------------ rod bend: a gentle bow toward -Y, more near the tip
BEND_Z0, BEND_MAX, BEND_P = 2.0, math.radians(5), 1.7          # 2026-12-11 user: 14° → 5° (looked crooked in hand)
BEND_S = Z1 + 0.6 - BEND_Z0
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
    if model == "BambooRod":
        for v in bm.verts:
            v.co = bend(v.co)
TIP_BENT = bend(TIP) + Vector((0, 0, 0.022))
print("TIP_EYELET_BENT", tuple(round(v, 3) for v in TIP_BENT))

# =================================================================== 2) AcornBobber (origin = water line, Z up)
MODEL = "AcornBobber"
# body: wooden acorn nut, widest a bit below the cap, pointed nub at the bottom
prof_z = [0.07, 0.05, 0.02, -0.02, -0.06, -0.1, -0.14, -0.18, -0.21, -0.235, -0.25]
prof_r = [0.118, 0.13, 0.135, 0.134, 0.128, 0.115, 0.095, 0.07, 0.045, 0.022, 0.006]
tube("Acorn", [Vector((0, 0, z)) for z in prof_z], prof_r, seg=22)
osph("Acorn", (0, 0, -0.25), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.012, 0.012, 0.012), seg=8, rings=6)
for a in (0.6, 2.6, 4.5):                                       # soft wood-grain lines
    arc = [Vector((math.cos(a + 0.05 * j) * r * 1.005, math.sin(a + 0.05 * j) * r * 1.005, z)) for j, (z, r) in enumerate(zip(prof_z[1:9], prof_r[1:9]))]
    tube("AcornCap", arc, 0.0045, seg=4)
osph("White", (-0.07, -0.09, 0.0), (0, 0, 1), (1, 0, 0), (-0.6, -0.8, 0.1), (0.022, 0.012, 0.006), seg=8, rings=5)   # shine
# cap: dome with a rolled rim and scaly cross-hatch
osph("AcornCap", (0, 0, 0.065), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.148, 0.148, 0.105), seg=24, rings=12)
loop("AcornCapDark", (0, 0, 0.07), (1, 0, 0), (0, 1, 0), 0.146, 0.018, seg=26)
for zr, rr in ((0.105, 0.135), (0.135, 0.112), (0.158, 0.075)):
    loop("AcornCapDark", (0, 0, zr), (1, 0, 0), (0, 1, 0), rr, 0.006, seg=24)
for k in range(10):
    a = 2 * math.pi * k / 10
    pts = []
    for j in range(7):
        t = j / 6 * 1.35
        r, z = 0.149 * math.cos(t), 0.065 + 0.106 * math.sin(t)
        pts.append(Vector((math.cos(a + 0.25 * j / 6) * r, math.sin(a + 0.25 * j / 6) * r, z)))
    tube("AcornCapDark", pts[:-1], 0.0055, seg=4)
# stem + leaf + ring for the line
cyl("Wood", 0.02, 0.016, 0.06, (0, 0, 0.195), seg=10)
bleaf(Vector((0.0, 0.0, 0.2)), Vector((0.8, -0.3, 0.6)), 0.22, Vector((-0.3, -0.9, 0.3)), droop=0.25)
RING = Vector((0, 0, 0.245))
loop("Metal", RING, (0, 1, 0), (0, 0, 1), 0.018, 0.006, seg=10)
LINE_ATTACH = RING + Vector((0, 0, 0.018))
print("BOBBER_LINE_ATTACH", tuple(round(v, 3) for v in LINE_ATTACH))
# hook below the nub: eye ring, shank, J bend, barb
HK = Vector((0, 0, -0.26))
loop("Metal", HK + Vector((0, 0, -0.012)), (0, 1, 0), (0, 0, 1), 0.014, 0.005, seg=10)
hook = [HK + Vector((0, 0, -0.025)), HK + Vector((0, 0, -0.12))]
for j in range(1, 10):
    a = math.pi * j / 9
    hook.append(HK + Vector((0, -0.045 + 0.045 * math.cos(a), -0.12 - 0.045 * math.sin(a))))
hook.append(hook[-1] + Vector((0, 0, 0.05)))
tube("Metal", hook, 0.008, seg=6)
tp = hook[-1]
tube("Metal", [tp, tp + Vector((0, 0.022, -0.025))], [0.007, 0.002], seg=5)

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

VIEWS = {"BambooRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                       ("ref", Vector((-1.0, 0.25, 0.1)), None, None),
                       ("grip", Vector((-1.0, -0.2, 0.15)), Vector((0, -0.12, 0.1)), 2.4),
                       ("tip", Vector((-1.0, 0.0, 0.1)), None, 2.0),
                       ("reel", Vector((-1.0, -0.35, 0.25)), Vector((0, -0.3, 0.6)), 1.8),
                       ("hold", Vector((-0.55, -0.6, -0.35)), Vector((0, -0.2, 1.4)), 5.5)],
         "AcornBobber": [("side", Vector((-1.0, -0.3, 0.25)), None, None), ("top", Vector((-0.4, -0.4, 1.0)), None, None)]}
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
            f = TIP_BENT + Vector((0, 0.1, -0.7))
        dd = dist if dist is not None else size * 1.25
        tall = model == "BambooRod" and focus is None and vname != "tip"
        scn.render.resolution_x, scn.render.resolution_y = (600, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)
