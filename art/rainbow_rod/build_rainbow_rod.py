# Rainbow star fishing rod v2 (เบ็ดดาวรุ้ง, RodId Rainbow) — rebuilt to match the user's ref picture. 2026-12-09
# Run:  blender.exe -b --factory-startup -P build_rainbow_rod.py -- <outdir>      (default outdir = ./out)
# Same frame as carrot/kitty v2: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   underside = -Y (reel, line guides). Show side = -X (star faces, bow, reel swirl).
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
    "Purple": (188, 150, 236), "Blue": (148, 196, 248), "Mint": (150, 226, 196), "Yellow": (255, 230, 128),
    "Peach": (255, 192, 150), "Pink": (250, 166, 198), "Lilac": (218, 172, 244),
    "Grip": (204, 180, 238), "GripDark": (176, 146, 222), "Cream": (255, 246, 226),
    "Gold": (242, 194, 72), "GoldDark": (206, 150, 40), "Star": (255, 214, 72),
    "Black": (60, 42, 42), "White": (255, 255, 255), "Blush": (255, 152, 172),
    "Bow": (250, 160, 192), "BowDark": (232, 124, 166), "Cloud": (255, 255, 255), "Thread": (250, 250, 252),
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
def star_pillow(mat, center, u, v, n, R, ri, thick, seg=80, layers=9):
    """Puffy 5-point star with rounded tips: outline in the (u, v) plane (first tip along +v), bulging toward +n and -n."""
    c, u, v, n = Vector(center), Vector(u).normalized(), Vector(v).normalized(), Vector(n).normalized()
    bm = target(mat)
    def rad(t):
        k = (math.cos(5 * t) + 1) / 2
        return ri + (R - ri) * k ** 1.6
    outline = [(math.sin(2 * math.pi * i / seg), math.cos(2 * math.pi * i / seg), rad(2 * math.pi * i / seg)) for i in range(seg)]
    rings = []
    for L in range(1, layers):
        ph = -math.pi / 2 + math.pi * L / layers
        s, d = math.cos(ph) ** 0.55, math.sin(ph) * thick
        rings.append([bm.verts.new(c + (u * x + v * y) * r * s + n * d) for x, y, r in outline])
    back = bm.verts.new(c - n * thick)
    front = bm.verts.new(c + n * thick)
    faces = []
    for a, b in zip(rings[:-1], rings[1:]):
        for i in range(seg):
            faces.append(bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i])))
    for i in range(seg):
        faces.append(bm.faces.new((back, rings[0][(i + 1) % seg], rings[0][i])))
        faces.append(bm.faces.new((front, rings[-1][i], rings[-1][(i + 1) % seg])))
    for f in faces:
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def star_face(center, u, v, n, R, thick, smile=True):
    """Cute face on a star_pillow: two oval eyes with a white shine, pink blush, small smile."""
    c, u, v, n = Vector(center), Vector(u).normalized(), Vector(v).normalized(), Vector(n).normalized()
    def at(x, y):
        rho = min(0.95, math.hypot(x, y) / (R * 0.55))
        return c + u * x + v * y + n * (thick * math.sqrt(max(0.0, 1 - rho * rho)) ** 0.55 * 0.96)
    for s in (1, -1):
        e = at(s * R * 0.2, R * 0.06)
        osph("Black", e, u, v, n, (R * 0.065, R * 0.095, R * 0.04), seg=12, rings=8)
        osph("White", e + v * R * 0.035 + u * R * 0.02 + n * R * 0.03, u, v, n, (R * 0.022, R * 0.022, R * 0.012), seg=8, rings=5)
        osph("Blush", at(s * R * 0.34, -R * 0.1), u, v, n, (R * 0.085, R * 0.05, R * 0.03), seg=12, rings=6)
    if smile:
        arc = [at(R * 0.1 * math.cos(a), -R * 0.04 - R * 0.07 * math.sin(a)) for a in [math.pi * i / 8 for i in range(9)]]
        tube("Black", arc, R * 0.018, seg=5)

# =================================================================== 1) RainbowRod (straight up +Z, hand at origin; bent toward -Y near the tip)
# Ref: pastel rainbow pole in segments (purple at the bottom → blue → mint → yellow → peach → pink → lilac at the top) with cream
# collars and gold guides, a smiling yellow star sitting on a little cloud at the tip, a pink ribbon bow above the lavender grip
# (gold bands), a gold reel whose face is a rainbow lollipop swirl with a little star on the crank, a gold butt cap with a smiling
# star charm hanging from it, white line.
MODEL = "RainbowRod"
SHOW = Vector((-1, 0, 0))
GRIP_Z0, GRIP_Z1 = -0.85, 0.3
POLE_Z0, POLE_Z1 = 0.3, 4.0
POLE_R = lambda z: 0.105 + (0.06 - 0.105) * (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)
SEGS = [(0.3, "Purple"), (0.95, "Blue"), (1.46, "Mint"), (1.97, "Yellow"), (2.48, "Peach"), (2.99, "Pink"), (3.5, "Lilac"), (4.0, None)]

# --- grip: lavender, slightly fatter in the middle, gold bands + gold butt cap
pts, rad = [], []
for i in range(16):
    t = i / 15
    z = GRIP_Z0 + (GRIP_Z1 - GRIP_Z0) * t
    pts.append(Vector((0, 0, z)))
    rad.append(0.12 + 0.018 * math.sin(math.pi * t))
tube("Grip", pts, rad, seg=22)
for k in range(7):                                        # soft wrap lines on the grip
    z = GRIP_Z0 + 0.12 + k * 0.14
    loop("GripDark", (0, 0, z), (1, 0, 0), (0, 1, 0), 0.12 + 0.018 * math.sin(math.pi * (z - GRIP_Z0) / (GRIP_Z1 - GRIP_Z0)) + 0.002, 0.008, seg=22)
for z, r in ((GRIP_Z1, 0.135), (GRIP_Z1 - 0.06, 0.13), (GRIP_Z0 + 0.04, 0.14)):
    cyl("Gold", r, r, 0.05, (0, 0, z), seg=22)
    loop("GoldDark", (0, 0, z), (1, 0, 0), (0, 1, 0), r, 0.01, seg=22)
cyl("Gold", 0.13, 0.1, 0.12, (0, 0, GRIP_Z0 - 0.05), seg=22)
osph("Gold", (0, 0, GRIP_Z0 - 0.11), (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.1, 0.1, 0.05), seg=18, rings=8)
# star charm hanging from the butt cap
RING = Vector((0, 0, GRIP_Z0 - 0.19))
loop("Gold", RING, (1, 0, 0), (0, 0, 1), 0.035, 0.011, seg=12)
loop("Gold", RING + Vector((0, 0, -0.06)), (0, 1, 0), (0, 0, 1), 0.03, 0.01, seg=12)
CH = RING + Vector((0, 0, -0.24))
star_pillow("Star", CH, (0, -1, 0), (0, 0, 1), (-1, 0, 0), 0.17, 0.085, 0.055)
star_face(CH, (0, -1, 0), (0, 0, 1), (-1, 0, 0), 0.17, 0.055)

# --- pole segments + cream collars
for (z0, mat), (z1, _) in zip(SEGS[:-1], SEGS[1:]):
    n = max(2, int((z1 - z0) / 0.08) + 1)
    zs = [z0 + (z1 - z0) * i / (n - 1) for i in range(n)]
    tube(mat, [Vector((0, 0, z)) for z in zs], [POLE_R(z) for z in zs], seg=20)
for z, _ in SEGS[1:-1]:
    rr = POLE_R(z) + 0.016
    cyl("Cream", rr, rr, 0.06, (0, 0, z), seg=20)
    loop("Cream", (0, 0, z + 0.03), (1, 0, 0), (0, 1, 0), rr, 0.01, seg=20)
    loop("Cream", (0, 0, z - 0.03), (1, 0, 0), (0, 1, 0), rr, 0.01, seg=20)
# gold line guides on the underside (-Y)
GUIDES = (0.95, 1.97, 2.99, 3.5)
for z in GUIDES:
    rr = POLE_R(z)
    c = Vector((0, -(rr + 0.1), z + 0.07))
    tube("Gold", [Vector((0, -rr * 0.6, z + 0.03)), c + Vector((0, 0.05, -0.01))], 0.013, seg=6)
    loop("Gold", c, (0, 1, 0), (1, 0, 0), 0.05, 0.012, seg=14)
GUIDE_C = [Vector((0, -(POLE_R(z) + 0.1), z + 0.07)) for z in GUIDES]

# --- pink ribbon bow on the purple segment (faces the show side)
BOW_Z = 0.62
rr = POLE_R(BOW_Z) + 0.014
cyl("Bow", rr, rr, 0.08, (0, 0, BOW_Z), seg=20)
K = Vector((-rr - 0.025, 0, BOW_Z))
osph("BowDark", K, (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.055, 0.06, 0.04), seg=12, rings=8)
for s in (1, -1):
    lp = bez(K + Vector((0, s * 0.02, 0.01)), K + Vector((-0.03, s * 0.42, 0.28)), K + Vector((0, s * 0.02, -0.01)), 16)
    tube("Bow", lp, [0.035, 0.055, 0.072, 0.082, 0.086, 0.086, 0.084, 0.082, 0.082, 0.084, 0.086, 0.084, 0.078, 0.066, 0.05, 0.035],
         seg=10, normal=(-1, 0, 0), flat=0.18)
    tp = bez(K + Vector((0, s * 0.02, -0.02)), K + Vector((-0.02, s * 0.16, -0.2)), K + Vector((-0.01, s * 0.13, -0.44)), 10)
    tube("Bow", tp, [0.035, 0.045, 0.052, 0.056, 0.058, 0.058, 0.056, 0.05, 0.035, 0.006], seg=10, normal=(-1, 0, 0), flat=0.18)

# --- tip: little cloud with the big smiling star sitting on it
CL = Vector((0, 0, POLE_Z1 + 0.06))
for off, sc in (((0, 0, 0), (0.17, 0.2, 0.11)), ((0, 0.17, -0.02), (0.12, 0.13, 0.09)), ((0, -0.17, -0.02), (0.12, 0.13, 0.09)),
                ((0.02, 0.08, 0.07), (0.11, 0.12, 0.1)), ((0.02, -0.09, 0.06), (0.11, 0.12, 0.1)), ((-0.06, 0, -0.03), (0.12, 0.15, 0.08))):
    osph("Cloud", CL + Vector(off), (1, 0, 0), (0, 1, 0), (0, 0, 1), sc, seg=16, rings=10)
ST = CL + Vector((0, 0.02, 0.33))
SU, SV = Vector((0, -1, 0.0)), Vector((0, 0.15, 1)).normalized()      # little tilt toward the reel side like the ref
SU = (SU - SV * SU.dot(SV)).normalized()
star_pillow("Star", ST, SU, SV, (-1, 0, 0), 0.34, 0.165, 0.1)
star_face(ST, SU, SV, (-1, 0, 0), 0.34, 0.1)
STAR_CENTER = ST
# eyelet under the cloud (line leaves here)
TIP = Vector((0, -0.11, POLE_Z1 - 0.05))
tube("Gold", [Vector((0, -0.04, POLE_Z1 - 0.04)), TIP + Vector((0, 0.022, 0))], 0.009, seg=5)
loop("Gold", TIP, (0, 1, 0), (0, 0, 1), 0.024, 0.008, seg=10)

# --- reel on the underside (-Y): gold frame, rainbow lollipop swirl face toward -X, gold crank + star knob
REEL = Vector((0, -0.4, -0.22))
RR = 0.27
tube("Gold", [Vector((0, -0.1, REEL.z + 0.08)), Vector((0, -0.24, REEL.z + 0.05)), REEL + Vector((0.06, 0.0, 0))], 0.035, seg=8)
cyl("Cream", RR - 0.02, RR - 0.02, 0.16, REEL, rot=(0, 90, 0), seg=28)                 # body (white line spool inside)
loop("Gold", REEL + Vector((-0.08, 0, 0)), (0, 1, 0), (0, 0, 1), RR, 0.03, seg=32)       # front gold rim
loop("Gold", REEL + Vector((0.08, 0, 0)), (0, 1, 0), (0, 0, 1), RR, 0.03, seg=32)        # back gold rim
cyl("Gold", RR, RR, 0.02, REEL + Vector((0.09, 0, 0)), rot=(0, 90, 0), seg=28)           # back plate
FP = REEL + Vector((-0.085, 0, 0))
cyl("Cream", RR - 0.015, RR - 0.015, 0.02, FP, rot=(0, 90, 0), seg=32)                     # face disc
SWIRL = ["Pink", "Peach", "Yellow", "Mint", "Blue", "Purple"]
# lollipop swirl: a slightly domed disc cut into polar cells, each cell coloured by 6 spiral bands
NR, NT = 28, 160
R0, R1 = 0.0, RR - 0.03
def sw_pt(i, j):
    r = R0 + (R1 - R0) * i / NR
    t = 2 * math.pi * j / NT
    dome = 0.025 * (1 - (r / R1) ** 2)
    return FP + Vector((-0.012 - dome, r * math.cos(t), r * math.sin(t)))
for i in range(NR):
    for j in range(NT):
        rm = R0 + (R1 - R0) * (i + 0.5) / NR
        tm = 2 * math.pi * (j + 0.5) / NT
        band = int(math.floor((tm / (2 * math.pi) + rm / R1 * 1.6) * 6)) % 6
        bm = target(SWIRL[band])
        vs = [bm.verts.new(sw_pt(i, j)), bm.verts.new(sw_pt(i + 1, j)), bm.verts.new(sw_pt(i + 1, j + 1)), bm.verts.new(sw_pt(i, j + 1))]
        fc = bm.faces.new(vs)
        fc.smooth = True
        fc.normal_update()
        if fc.normal.x > 0:
            fc.normal_flip()
osph("Gold", FP + Vector((-0.03, 0, 0)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.045, 0.045, 0.03), seg=12, rings=8)  # hub
H0 = FP + Vector((-0.05, 0, 0))
H1 = H0 + Vector((-0.02, -0.17, -0.17))
tube("Gold", [H0, H0 + Vector((-0.01, -0.08, -0.09)), H1], 0.024, seg=8)
cyl("GoldDark", 0.03, 0.03, 0.04, H1 + Vector((-0.02, 0, 0)), rot=(0, 90, 0), seg=12)
KS = H1 + Vector((-0.07, 0, 0))
star_pillow("Star", KS, (0, -1, 0), (0, 0, 1), (-1, 0, 0), 0.09, 0.045, 0.03, seg=50, layers=7)

LINE = [REEL + Vector((-0.02, -0.05, RR - 0.04))] + GUIDE_C + [TIP]

# ------------------------------------------------------------------ rod bend: bow toward -Y, more near the tip
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 0.9, POLE_Z1 + 0.75 - 0.9, math.radians(24), 1.5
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
    if model == "RainbowRod":
        for v in bm.verts:
            v.co = bend(v.co)
LB = [bend(q) for q in LINE]
for a, b in zip(LB[:-1], LB[1:]):
    tube("Thread", [a, b], 0.009, seg=5)
TIP_BENT = bend(TIP)
print("TIP_EYELET_BENT", tuple(round(v, 3) for v in TIP_BENT))
print("STAR_CENTER_BENT", tuple(round(v, 3) for v in bend(STAR_CENTER)))

# =================================================================== 2) RainbowBobber (origin = water line, Z up)
# Ref: a small smiling yellow star on the line with pastel ribbon streamers (pink, blue, mint) hanging under it.
MODEL = "RainbowBobber"
BS = Vector((0, 0, 0.12))
star_pillow("Star", BS, (1, 0, 0), (0, 0, 1), (0, -1, 0), 0.14, 0.07, 0.05)
star_face(BS, (1, 0, 0), (0, 0, 1), (0, -1, 0), 0.14, 0.05)
for k, (mat, x) in enumerate((("Pink", -0.035), ("Blue", 0.0), ("Mint", 0.035))):
    q = BS + Vector((x * 0.6, 0, -0.06))
    pts = [q + Vector((x * (0.3 + 0.9 * j / 17) + 0.014 * math.sin(j * 0.55 + k), 0.01 * math.sin(j * 0.45 + k), -0.0212 * j)) for j in range(18)]
    tube(mat, pts, [max(0.005, 0.024 - 0.017 * (j / 17) ** 2) for j in range(18)], seg=8, normal=(0, 1, 0), flat=0.25)
RG = BS + Vector((0, 0, 0.165))
loop("Gold", RG, (0, 1, 0), (0, 0, 1), 0.016, 0.0055, seg=10)
LINE_ATTACH = RG + Vector((0, 0, 0.016))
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

VIEWS = {"RainbowRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                       ("ref", Vector((-1.0, -0.25, 0.1)), None, None),
                       ("grip", Vector((-1.0, -0.2, 0.1)), Vector((0, -0.15, -0.3)), 2.6),
                       ("tip", Vector((-1.0, 0.0, 0.1)), None, 1.6)],
         "RainbowBobber": [("side", Vector((0.25, -1.0, 0.2)), None, None), ("top", Vector((0.0, -0.5, 1.0)), None, None)]}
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
        tall = model == "RainbowRod" and focus is None and vname != "tip"
        scn.render.resolution_x, scn.render.resolution_y = (700, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)

