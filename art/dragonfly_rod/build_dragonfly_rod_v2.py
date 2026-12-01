# Little Dragonfly fishing rod v2 (เบ็ดแมลงปอน้อย, RodId Dragonfly, craft-only) — rebuilt to match the user's ref poster. 2026-12-01
# (v1 = build_dragonfly_rod.py; plan DRAGONFLY_ROD_V2.md; ref art/dragonfly_rod/v2/ref_dragonfly_rod.webp)
# Run:  blender.exe -b --factory-startup -P build_dragonfly_rod_v2.py -- <outdir>      (default outdir = ./v2)
# Frame like the frog v2: 1 unit = 1 stud, rod STRAIGHT UP along +Z before the bend, hand (Roblox Handle) at the origin.
#   top = +Y, underside = -Y (reel, line guides). The rod bends toward -Y above z 1.95.
#   "Show" side = -X (the ref's camera side). The big wing ornament lies in the Y-Z plane, gems on both faces (+-X).
# Ref look: glossy royal-blue curved pole with a light highlight stripe, gold wire wrap + gold rings + gold guides,
#   small clear wings along the pole, a big 4-wing dragonfly ornament with an oval blue gem in gold filigree above the grip,
#   2 sheer ribbons, a dark-blue grip with a light-blue diamond lattice + gold wrap, gold collar + blue crystal at the butt,
#   gold cap + blue crystal at the tip. Reel = the v1 reel, unchanged (user 2026-12-01: "รอกยังเหมือนเดิม").
# Bobber: hanging dragonfly charm: crystal bead, gold bead, clear 4-wing dragonfly with a gold/pearl body, gold cap, crystal drop.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "v2")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Rod": (31, 79, 168), "RodLight": (92, 155, 234), "GripBlue": (24, 60, 134), "Lattice": (143, 200, 245),
    "Gold": (232, 196, 106), "Gem": (30, 95, 216), "GemShine": (235, 248, 255), "Crystal": (63, 169, 245),
    "Wing": (214, 238, 255), "WingVein": (159, 211, 245), "WingEdge": (240, 250, 255), "Ribbon": (207, 232, 255),
    "Pearl": (246, 244, 236), "DragonEye": (120, 200, 250),
    # v1 reel (unchanged)
    "ReelStem": (80, 170, 200), "ReelDrum": (170, 140, 95), "Leaf": (70, 160, 110),
    "Lotus": (150, 160, 255), "LotusLight": (205, 210, 255), "LotusCore": (255, 220, 90),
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
    """Ellipsoid with its own axes u, v, n and radii scale = (su, sv, sn)."""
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

def loop(mat, center, u, v, r, thick, seg=16, ry=None):
    """Closed ring (ellipse if ry is given) in the plane spanned by u, v."""
    c, u, v = Vector(center), Vector(u).normalized(), Vector(v).normalized()
    ry = r if ry is None else ry
    pts = [c + u * math.cos(2 * math.pi * k / seg) * r + v * math.sin(2 * math.pi * k / seg) * ry for k in range(seg)]
    tube(mat, pts, thick, seg=6, closed=True, caps=False)

def helix(mat, z0, z1, r_of_z, turns, thick, phase=0.0, n=60, sign=1):
    pts = []
    for i in range(n):
        u = i / (n - 1)
        a = phase + sign * 2 * math.pi * turns * u
        z = z0 + (z1 - z0) * u
        r = r_of_z(z)
        pts.append((r * math.cos(a), r * math.sin(a), z))
    tube(mat, pts, thick, seg=5)
    return pts

def crystal(base, axis, r, h_cap, h_point, seg=6):
    """Faceted crystal: short cap toward -axis, long point toward +axis (hex, flat shaded)."""
    b, ax = Vector(base), Vector(axis).normalized()
    rot = ax.to_track_quat('Z', 'Y').to_euler()
    deg = tuple(math.degrees(a) for a in rot)
    # cone depth is centred on loc along local Z
    cyl("Crystal", 0.0, r, h_cap, b - ax * (h_cap / 2), rot=deg, seg=seg, soft=False)
    cyl("Crystal", r, 0.0, h_point, b + ax * (h_point / 2), rot=deg, seg=seg, soft=False)

def wing(root, d, length, width, normal, bend=0.0, vein=True, rim=True, mat="Wing"):
    """Dragonfly wing: narrow at the root, widest ~60 %, rounded tip. Lies flat, facing `normal`."""
    root, d, nv = Vector(root), Vector(d).normalized(), Vector(normal).normalized()
    side = nv.cross(d).normalized()                  # in-plane, across the wing
    tipp = root + d * length + side * bend * length
    mid = root + d * length * 0.5 + side * bend * length * 0.7
    N = 13
    pts = bez(root, mid, tipp, N)
    prof = []
    for i in range(N):
        u = i / (N - 1)
        prof.append(width * max(0.06, (0.32 + 0.68 * math.sin(math.pi * min(1.0, u * 0.82 + 0.05))) * math.sqrt(max(0.0, 1 - u ** 6))))
    prof[-1] = 0.004
    tube(mat, pts, prof, seg=10, normal=nv, flat=0.05)
    acr = []
    for i in range(N):
        t = (pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)]).normalized()
        a, _ = frame(t, nv)
        acr.append(a)
    th = max(width * 0.05, 0.006) + 0.002
    if vein:
        for s in (1, -1):                            # both faces
            off = nv * th * s
            tube("WingVein", [p + off for p in pts[1:-1]], [0.0065] * (N - 3) + [0.003], seg=4)
            for k in (0.5, -0.45):                   # 2 long side veins
                vp = [pts[i] + acr[i] * prof[i] * k + off for i in range(2, N - 2)]
                tube("WingVein", vp, 0.0045, seg=4)
            for i in (4, 7, 10):                     # cross veins
                tube("WingVein", [pts[i] + acr[i] * prof[i] * 0.85 + off, pts[i] - acr[i] * prof[i] * 0.85 + off], 0.0035, seg=4)
    if rim:
        outline = [pts[i] + acr[i] * prof[i] for i in range(N)] + [pts[i] - acr[i] * prof[i] for i in reversed(range(N - 1))]
        tube("WingEdge", outline, 0.0075, seg=5, closed=True, caps=False)
    return tipp

# ---- v1 reel helpers (unchanged look)
def fan_disk(mat, center, r, thick, u, v, nrm, notch=0.55, seg=26, notch_at=0.0):
    bm = target(mat)
    c, u, v, nrm = Vector(center), Vector(u), Vector(v), Vector(nrm)
    a0, a1 = notch_at + notch / 2, notch_at + 2 * math.pi - notch / 2
    tops, bots = [], []
    for i in range(seg + 1):
        a = a0 + (a1 - a0) * i / seg
        p = c + (u * math.cos(a) + v * math.sin(a)) * r
        tops.append(bm.verts.new(p + nrm * thick / 2))
        bots.append(bm.verts.new(p - nrm * thick / 2))
    ct = bm.verts.new(c + nrm * thick / 2)
    cb = bm.verts.new(c - nrm * thick / 2)
    faces = []
    for i in range(seg):
        faces.append(bm.faces.new((ct, tops[i], tops[i + 1])))
        faces.append(bm.faces.new((cb, bots[i + 1], bots[i])))
        faces.append(bm.faces.new((tops[i], bots[i], bots[i + 1], tops[i + 1])))
    faces.append(bm.faces.new((ct, cb, bots[0], tops[0])))
    faces.append(bm.faces.new((ct, tops[-1], bots[-1], cb)))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def leaf_blade(mat, pts, width, normal):
    m = len(pts)
    prof = [width * max(0.15, math.sin(math.pi * min(1.0, (i / (m - 1)) * 1.1) ** 0.6) * (1 - 0.7 * i / (m - 1))) for i in range(m)]
    prof[-1] = 0.004
    tube(mat, pts, prof, seg=6, normal=normal, flat=0.12)

def lotus(center, axis, size, petals=6, open_=0.25, core=True):
    c, ax = Vector(center), Vector(axis).normalized()
    side = ax.cross(Vector((1, 0, 0)))
    if side.length < 1e-3:
        side = ax.cross(Vector((0, 1, 0)))
    side.normalize()
    side2 = ax.cross(side).normalized()
    for k in range(petals):
        a = 2 * math.pi * k / petals
        d = side * math.cos(a) + side2 * math.sin(a)
        p0 = c + d * size * 0.15
        p1 = c + d * size * (0.45 + open_) + ax * size * 0.5
        p2 = c + d * size * (0.15 + open_ * 1.2) + ax * size * 1.15
        leaf_blade("Lotus" if k % 2 == 0 else "LotusLight", bez(p0, p1, p2, 7), size * 0.42, normal=d)
    if core:
        sph("LotusCore", size * 0.2, c + ax * size * 0.35, seg=8, rings=6)

# =================================================================== 1) DragonflyRod
MODEL = "DragonflyRod"
X = Vector((1, 0, 0))
POLE_Z0, POLE_Z1 = 0.58, 5.55
POLE_R = lambda z: 0.095 + (0.034 - 0.095) * (max(POLE_Z0, min(POLE_Z1, z)) - POLE_Z0) / (POLE_Z1 - POLE_Z0)
GRIP_R = lambda z: 0.142 - 0.012 * (z + 0.5) / 1.1

# --- butt: gold collar + blue crystal pointing down
cyl("Gold", 0.16, 0.15, 0.1, (0, 0, -0.55), seg=20)
loop("Gold", (0, 0, -0.5), (1, 0, 0), (0, 1, 0), 0.153, 0.014, seg=20)
cyl("Gold", 0.15, 0.085, 0.07, (0, 0, -0.635), seg=20)
loop("Gold", (0, 0, -0.67), (1, 0, 0), (0, 1, 0), 0.085, 0.012, seg=16)
crystal((0, 0, -0.71), (0, 0, -1), 0.085, 0.04, 0.3, seg=6)

# --- grip: dark blue, light-blue diamond lattice, gold wrap, gold bands
cyl("GripBlue", GRIP_R(-0.5), GRIP_R(0.6), 1.1, (0, 0, 0.05), seg=20)
for k in range(5):
    for sgn in (1, -1):
        helix("Lattice", -0.46, 0.56, lambda z: GRIP_R(z) + 0.003, 0.9, 0.0065, phase=2 * math.pi * k / 5, n=40, sign=sgn)
helix("Gold", -0.44, 0.54, lambda z: GRIP_R(z) + 0.008, 1.6, 0.014, phase=0.5, n=70)
for z in (-0.47, 0.57):
    cyl("Gold", GRIP_R(z) + 0.012, GRIP_R(z) + 0.012, 0.055, (0, 0, z), seg=20)
    loop("Gold", (0, 0, z), (1, 0, 0), (0, 1, 0), GRIP_R(z) + 0.014, 0.01, seg=20)
cyl("Gold", POLE_R(0.6) + 0.025, POLE_R(0.62), 0.08, (0, 0, 0.64), seg=18)

# --- pole: glossy royal blue + light highlight stripe on the show side (many rings so the bend can curve it)
def zs(z0, z1, dz=0.08):
    n = max(2, int((z1 - z0) / dz) + 1)
    return [z0 + (z1 - z0) * i / (n - 1) for i in range(n)]
Z = zs(POLE_Z0, POLE_Z1)
tube("Rod", [Vector((0, 0, z)) for z in Z], [POLE_R(z) for z in Z], seg=16)
Z = zs(0.7, POLE_Z1 - 0.08)
for sx in (-1, 1):   # stripe on both faces
    tube("RodLight", [Vector((sx * POLE_R(z) * 0.8, POLE_R(z) * 0.25, z)) for z in Z], [POLE_R(z) * 0.28 for z in Z], seg=8, normal=(sx, 0, 0), flat=0.4)
# gold wire spiral up the pole
helix("Gold", 1.62, 5.3, lambda z: POLE_R(z) + 0.006, 3.0, 0.0075, phase=0.8, n=110)
for z in (1.62, 1.7, 3.25, 4.62, 4.7, 5.3):
    rr = POLE_R(z) + 0.01
    cyl("Gold", rr, rr, 0.035, (0, 0, z), seg=16)

# --- small clear wings along the pole (in the Y-Z plane so the show side sees their face)
SMALL = [(1.82, 1, 0.34, 48), (1.82, -1, 0.3, 52), (3.35, 1, 0.3, 45), (3.42, 1, 0.22, 70), (4.82, 1, 0.24, 55), (4.82, -1, 0.22, 58)]
for z, s, L, ang in SMALL:
    root = Vector((0, s * POLE_R(z) * 0.6, z))
    d = Vector((0, s * math.cos(math.radians(ang)), math.sin(math.radians(ang))))
    wing(root, d, L, L * 0.26, X, bend=0.08 * s, vein=True)
    osph("Gold", root + Vector((0, s * 0.012, 0)), (0, 1, 0), (0, 0, 1), (1, 0, 0), (0.03, 0.035, POLE_R(z) + 0.012), seg=10, rings=6)

# --- line guides (underside -Y): small gold loops on stalks
for z in (2.2, 3.0, 3.85, 4.5, 5.12):
    rr = POLE_R(z)
    c = Vector((0, -(rr + 0.05), z))
    tube("Gold", [Vector((0, -rr * 0.5, z)), c + Vector((0, 0.02, 0))], 0.0065, seg=5)
    loop("Gold", c + Vector((0, -0.018, 0)), (1, 0, 0), (0, 0, 1), 0.02, 0.0055, seg=10)

# --- tip: gold cap + blue crystal point (the line leaves from the crystal point)
cyl("Gold", POLE_R(POLE_Z1) + 0.006, 0.05, 0.08, (0, 0, POLE_Z1 + 0.02), seg=14)
loop("Gold", (0, 0, POLE_Z1 + 0.06), (1, 0, 0), (0, 1, 0), 0.05, 0.009, seg=14)
crystal((0, 0, POLE_Z1 + 0.1), (0, 0, 1), 0.048, 0.03, 0.22, seg=6)
TIP = Vector((0, 0, POLE_Z1 + 0.32))

# --- reel (v1, unchanged look; pushed out a little for the thicker pole)
REEL = Vector((0, -0.23, 0.84))
cyl("ReelStem", 0.035, 0.035, 0.18, (0, -0.12, 0.84), rot=(90, 0, 0), seg=8)
cyl("ReelDrum", 0.12, 0.12, 0.12, REEL, rot=(0, 90, 0), seg=16)
for s in (1, -1):
    c = REEL + Vector((s * 0.07, 0, 0))
    fan_disk("Leaf", c, 0.16, 0.02, (0, 0, 1), (0, 1, 0), (1, 0, 0), notch=0.5, notch_at=math.pi / 2)
    lotus(c + Vector((s * 0.012, 0, 0)), (s, 0, 0), 0.13, petals=8, open_=0.75)
tube("ReelStem", [REEL + Vector((0.1, 0, 0)), REEL + Vector((0.13, -0.08, 0.05)), REEL + Vector((0.14, -0.15, 0.09))], 0.014, seg=6)
lotus(REEL + Vector((0.14, -0.17, 0.1)), (0.3, -0.6, 0.5), 0.07, petals=6, open_=0.1, core=False)

# --- the big dragonfly-wing ornament above the grip (wings in the Y-Z plane, through the pole)
ORN = Vector((0, 0, 1.3))
BIG = [  # (side, angle from +side axis toward +Z (deg), length, width, layer x)
    (1, 22, 0.9, 0.175, 0.0), (-1, 22, 0.9, 0.175, 0.0),        # big upper wings
    (1, -24, 0.72, 0.15, 0.012), (-1, -24, 0.72, 0.15, 0.012),  # lower wings
    (1, 60, 0.4, 0.1, -0.012), (-1, 60, 0.4, 0.1, -0.012),      # small upper wings behind the crown
    (1, 2, 0.55, 0.1, -0.02), (-1, 2, 0.55, 0.1, -0.02),        # thin middle layer
]
for s, ang, L, W, lx in BIG:
    a = math.radians(ang)
    d = Vector((0, s * math.cos(a), math.sin(a)))
    root = ORN + Vector((lx, 0, 0)) + d * 0.08
    wing(root, d, L, W, X, bend=0.06 * s * (1 if ang > 0 else -1))
# gold socket round the pole + gold scroll arms along the wing roots
osph("Gold", ORN, (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.125, 0.15, 0.24), seg=20, rings=14)
for sz in (1, -1):
    loop("Gold", ORN + Vector((0, 0, sz * 0.24)), (1, 0, 0), (0, 1, 0), POLE_R(ORN.z + sz * 0.24) + 0.025, 0.016, seg=16)
for sx in (-1, 1):                    # both faces
    face = ORN + Vector((sx * 0.115, 0, 0))
    # oval gem in a gold bezel
    osph("Gold", face + Vector((sx * 0.004, 0, 0)), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.1, 0.135, 0.03), seg=20, rings=10)
    osph("Gem", face + Vector((sx * 0.022, 0, 0)), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.078, 0.112, 0.045), seg=20, rings=12)
    osph("GemShine", face + Vector((sx * 0.058, -0.025, 0.045)), (0, 1, 0), (0, 0, 1), (sx, 0, 0), (0.018, 0.026, 0.01), seg=8, rings=5)
    loop("Gold", face + Vector((sx * 0.03, 0, 0)), (0, 1, 0), (0, 0, 1), 0.088, 0.012, seg=24, ry=0.124)
    for k in range(8):                # bezel prongs / little gold beads
        a = 2 * math.pi * k / 8 + math.pi / 8
        sph("Gold", 0.016, face + Vector((sx * 0.035, 0.094 * math.cos(a), 0.13 * math.sin(a))), seg=8, rings=5)
    # crown: 3 gold points above the gem
    for dy, h in ((0.0, 0.11), (0.05, 0.075), (-0.05, 0.075)):
        b = face + Vector((sx * 0.01, dy, 0.15))
        tube("Gold", [b, b + Vector((0, dy * 0.4, h * 0.6)), b + Vector((0, dy * 0.6, h))], [0.016, 0.01, 0.003], seg=6)
        sph("Gem", 0.014, b + Vector((sx * 0.012, dy * 0.6, h + 0.008)), seg=8, rings=5)
    # scrolls: S-curls out along the upper and lower wing roots
    for sy in (1, -1):
        for sz, ang in ((1, 24), (-1, -26)):
            a = math.radians(ang)
            d = Vector((0, sy * math.cos(a), math.sin(a)))
            perp = Vector((0, -d.z, d.y)) * sy * sz
            p0 = face + Vector((0, sy * 0.08, sz * 0.06))
            pts = [p0, p0 + d * 0.08 + perp * 0.03, p0 + d * 0.16, p0 + d * 0.2 - perp * 0.03, p0 + d * 0.17 - perp * 0.06]
            tube("Gold", pts, [0.013, 0.012, 0.01, 0.008, 0.005], seg=6)
    # point under the gem
    b = face + Vector((0, 0, -0.15))
    tube("Gold", [b, b + Vector((0, 0, -0.06)), b + Vector((0, 0, -0.1))], [0.014, 0.009, 0.003], seg=6)
# --- 2 sheer ribbons hanging from under the ornament (show side, away from the reel side)
RIB = [
    [(-0.13, 0.07, 1.12), (-0.16, 0.2, 0.92), (-0.2, 0.12, 0.66), (-0.21, 0.26, 0.4), (-0.2, 0.4, 0.18), (-0.18, 0.5, 0.0)],
    [(-0.13, -0.01, 1.1), (-0.17, 0.05, 0.86), (-0.2, -0.03, 0.6), (-0.215, 0.07, 0.34), (-0.21, 0.02, 0.08), (-0.2, 0.13, -0.2)],
]
def catmull(ctrl, per=8):
    c = [Vector(p) for p in ctrl]
    c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    out = []
    for i in range(1, len(c) - 2):
        p0, p1, p2, p3 = c[i - 1], c[i], c[i + 1], c[i + 2]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(c[-2])
    return out
for path in RIB:
    pts = catmull(path)
    m = len(pts)
    wid = []
    for i in range(m):
        u = i / (m - 1)
        wid.append(0.03 + 0.06 * math.sin(math.pi * min(1.0, u * 1.4)) ** 0.7 * (1 - u) + 0.045 * min(1, u * 3) * (1 - u ** 2))
    wid[-1] = 0.004
    tube("Ribbon", pts, wid, seg=10, normal=(1, 0, 0.0), flat=0.06)
sph("Gold", 0.03, (-0.13, 0.02, 1.12), seg=10, rings=6)

# ------------------------------------------------------------------ rod bend toward -Y, more near the tip
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.95, TIP.z - 1.95, math.radians(34), 1.5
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
    if model == "DragonflyRod":
        for v in bm.verts:
            v.co = bend(v.co)
TIP_BENT = bend(TIP)
print("TIP_BENT", tuple(round(v, 3) for v in TIP_BENT))

# =================================================================== 2) DragonflyBobber: hanging dragonfly charm (origin = water line)
MODEL = "DragonflyBobber"
Y = Vector((0, 1, 0))
# crystal drop under the water, gold cap
crystal((0, 0, -0.07), (0, 0, -1), 0.07, 0.035, 0.26, seg=6)
cyl("Gold", 0.075, 0.05, 0.05, (0, 0, -0.045), seg=14)
loop("Gold", (0, 0, -0.02), (1, 0, 0), (0, 1, 0), 0.05, 0.009, seg=14)
tube("Gold", [Vector((0, 0, -0.02)), Vector((0, 0, 0.03))], 0.012, seg=6)
# dragonfly body: segmented gold abdomen with pearl beads (tail down), thorax, head with light-blue eyes
ab = [Vector((0, 0, 0.04 + 0.042 * i)) for i in range(6)]
for i, p in enumerate(ab):
    r = 0.022 + 0.004 * i
    sph("Gold" if i % 2 == 0 else "Pearl", (r, r, 0.026), p, seg=12, rings=8)
THX = Vector((0, 0, 0.33))
osph("Pearl", THX, (1, 0, 0), (0, 1, 0), (0, 0, 1), (0.05, 0.045, 0.06), seg=16, rings=10)
loop("Gold", THX + Vector((0, 0, -0.045)), (1, 0, 0), (0, 1, 0), 0.038, 0.008, seg=14)
HEAD = Vector((0, -0.005, 0.415))
sph("Gold", (0.04, 0.036, 0.034), HEAD, seg=14, rings=9)
for sx in (1, -1):
    sph("DragonEye", 0.027, HEAD + Vector((sx * 0.032, -0.018, 0.012)), seg=10, rings=7)
    sph("GemShine", 0.008, HEAD + Vector((sx * 0.036, -0.04, 0.022)), seg=6, rings=4)
# 4 clear wings (X-Z plane, face -Y toward the angler/camera)
for sx in (1, -1):
    for ang, L, W, dz in ((12, 0.38, 0.082, 0.025), (-16, 0.33, 0.072, -0.02)):
        a = math.radians(ang)
        d = Vector((sx * math.cos(a), 0, math.sin(a)))
        wing(THX + Vector((0, 0.004 if ang < 0 else -0.004, dz)) + d * 0.03, d, L, W, Y, bend=-0.05 * sx * (1 if ang > 0 else -1))
# hanger above the head: gold bead, blue crystal bead, gold ring (line attaches at the ring)
tube("Gold", [HEAD + Vector((0, 0, 0.03)), HEAD + Vector((0, 0, 0.07))], 0.008, seg=5)
sph("Gold", 0.022, HEAD + Vector((0, 0, 0.085)), seg=10, rings=7)
crystal(HEAD + Vector((0, 0, 0.14)), (0, 0, 1), 0.038, 0.035, 0.06, seg=6)
sph("Gold", 0.016, HEAD + Vector((0, 0, 0.215)), seg=8, rings=5)
loop("Gold", HEAD + Vector((0, 0, 0.255)), (0, 1, 0), (0, 0, 1), 0.022, 0.006, seg=10)
LINE_ATTACH = HEAD + Vector((0, 0, 0.275))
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

VIEWS = {"DragonflyRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                          ("ornament", Vector((-1.0, 0.15, 0.08)), Vector((0, 0, 1.25)), 2.6),
                          ("grip", Vector((-1.0, 0.25, 0.1)), Vector((0, 0, 0.0)), 2.0),
                          ("tip", Vector((-1.0, 0.0, 0.1)), None, 1.6),
                          ("top", Vector((0.0, 1.0, 0.1)), None, None)],
         "DragonflyBobber": [("front", Vector((0.0, -1.0, 0.15)), None, None), ("side", Vector((0.6, -1.0, 0.4)), None, None)]}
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
        tall = model == "DragonflyRod" and focus is None and vname != "tip"
        scn.render.resolution_x, scn.render.resolution_y = (800, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None and vname != "tip" else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)
