# Candy rod v2 (เบ็ดลูกกวาด, RodId Candy) — rebuilt to match the user's ref picture. 2026-12-09
# Run:  blender.exe -b --factory-startup -P build_candy_rod.py -- <outdir>      (default outdir = ./out)
# Same frame as kitty/carrot/frog v2: 1 unit = 1 stud, rod STRAIGHT UP along +Z, hand (Roblox Handle) at the origin.
#   underside = -Y (lollipop reel, line guides, the crook hangs this way). Show side = -X (candy face, lollipop swirl).
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Ref: thick red/white candy-cane pole with a crook at the top (line hangs from its end), mint ribbon + bow with
# mint / lilac / blue tails, white wire guides, big red/white swirl lollipop as the reel, a smiling wrapped candy
# (pale-blue wrapper) at the butt. Bobber: green gumdrop on the line above a red/white striped wrapped candy.
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Red": (226, 44, 58), "RedLight": (246, 120, 132), "White": (255, 251, 248),
    "Mint": (126, 218, 192), "MintDark": (92, 190, 164), "Lilac": (196, 176, 236), "SkyBlue": (164, 214, 244),
    "Wrap": (186, 226, 248), "WrapShell": (206, 234, 252), "WrapDark": (150, 204, 236), "CandyBody": (255, 236, 242),
    "Black": (48, 36, 44), "Blush": (250, 150, 174), "Mouth": (214, 80, 104),
    "Wire": (236, 240, 246), "Thread": (214, 220, 230),
    "Green": (96, 206, 82), "GreenLight": (176, 240, 150), "Pink": (250, 132, 160),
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
    B = Matrix(((u.x, v.x, n.x, 0), (u.y, v.y, n.y, 0), (u.z, v.z, n.z, 0), (0, 0, 0, 1)))
    M = Matrix.Translation(Vector(loc)) @ B @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=M)
    smooth(r["verts"])
    if u.cross(v).dot(n) < 0:              # mirrored basis turns the sphere inside out: Roblox culls back faces
        fs = list({f for vv in r["verts"] for f in vv.link_faces})
        bmesh.ops.reverse_faces(target(mat), faces=fs)

def sph(mat, loc, r, seg=14, rings=9):
    osph(mat, loc, (1, 0, 0), (0, 1, 0), (0, 0, 1), (r, r, r), seg, rings)

def frame(t, normal):
    a = t.cross(normal)
    if a.length < 1e-5:
        a = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
    a.normalize()
    b = a.cross(t).normalized()
    return a, b

def tube(mat, pts, radii, seg=10, closed=False, caps=True, normal=(1, 0, 0), flat=1.0):
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    rings = []
    for i, p in enumerate(pts):
        t = (pts[(i + 1) % n] - pts[(i - 1) % n]) if closed else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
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

def oriented_face(bm, verts, want):
    """New face whose normal points along `want` (Roblox culls back faces, so every face must face out)."""
    f = bm.faces.new(verts)
    f.normal_update()
    if f.normal.dot(want) < 0:
        f.normal_flip()
    return f

def grid(matfn, P, nu, nv, wrap_u=True, want=None):
    """Quad grid of points P[i][k] (i = rows along, k = columns around). Each quad goes to the material matfn(i, k);
    vertices are shared inside one material so each colour shades smooth. want(i, k, centre) = outward direction."""
    cache = {}
    touched = set()
    def vert(mat, i, k):
        key = (mat, i, k % nu if wrap_u else k)
        v = cache.get(key)
        if v is None:
            v = target(mat).verts.new(P[i][key[2]])
            cache[key] = v
        return v
    for i in range(nv - 1):
        for k in range(nu if wrap_u else nu - 1):
            mat = matfn(i, k)
            vs = (vert(mat, i, k), vert(mat, i, k + 1), vert(mat, i + 1, k + 1), vert(mat, i + 1, k))
            ctr = sum((v.co for v in vs), Vector()) / 4
            f = oriented_face(target(mat), vs, want(i, k, ctr))
            f.smooth = True
            touched.add(mat)
    return touched

def stube(matfn, pts, radii, seg=32, twist=0.0, normal=(1, 0, 0), caps=None, wobble=None):
    """Striped tube: ring vertices are turned by `twist` radians per unit of length, so a column k follows a helix and a
    colour chosen per column (matfn(i, k)) gives clean candy-cane stripes. caps = (mat0, mat1) adds flat end caps."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    s = 0.0
    P = []
    for i, p in enumerate(pts):
        if i:
            s += (p - pts[i - 1]).length
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a, b = frame(t, nv)
        row = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg + twist * s
            w = radii[i] * (wobble(i, k) if wobble else 1.0)
            row.append(p + a * (math.cos(ang) * w) + b * (math.sin(ang) * w))
        P.append(row)
    touched = grid(matfn, P, seg, n, want=lambda i, k, c: c - (pts[i] + pts[i + 1]) / 2)
    if caps:
        for idx, mat in ((0, caps[0]), (n - 1, caps[1])):
            if mat:
                bm = target(mat)
                vs = [bm.verts.new(q) for q in P[idx]]
                t = (pts[1] - pts[0]) if idx == 0 else (pts[-1] - pts[-2])
                oriented_face(bm, vs, -t if idx == 0 else t).smooth = False
                touched.add(mat)
    return P

def wrapper_fan(mat, base, d, length, r0, r1, pleats=8, seg=32, dark=None):
    """Twisted candy wrapper end: thin neck at `base`, flaring to a pleated fan along direction d."""
    d = Vector(d).normalized()
    m = 7
    pts = [Vector(base) + d * (length * j / (m - 1)) for j in range(m)]
    rad = [r0, r0 * 0.75, r0 * 0.8, r0 + (r1 - r0) * 0.35, r0 + (r1 - r0) * 0.65, r1 * 0.95, r1]
    def wob(i, k):
        amp = 0.22 * (i / (m - 1)) ** 1.5
        return 1.0 + amp * math.cos(2 * math.pi * pleats * k / seg)
    def matfn(i, k):
        if dark and ((k * pleats * 2) // seg) % 2 and i >= 3:
            return dark
        return mat
    stube(matfn, pts, rad, seg=seg, twist=0.0, normal=(1, 0, 0), caps=(mat, mat), wobble=wob)

# =================================================================== 1) CandyRod (straight up +Z, hand at origin)
MODEL = "CandyRod"
POLE_Z0, POLE_Z1 = -0.95, 3.15            # straight part of the cane
R0, R1 = 0.145, 0.125                     # pole radius at the butt / at the crook
CR = 0.3                                  # crook centre-line radius (turns toward -Y)
HANG = 0.1                                # straight bit after the 200° turn
TURN = math.radians(205)
SEG = 36

def cane_path():
    pts = []
    n = int((POLE_Z1 - POLE_Z0) / 0.06) + 1
    for i in range(n):
        pts.append(Vector((0, 0, POLE_Z0 + (POLE_Z1 - POLE_Z0) * i / (n - 1))))
    c = Vector((0, -CR, POLE_Z1))
    na = 34
    for j in range(1, na + 1):
        a = TURN * j / na                    # 0 = start (+Y side of centre), goes over the top toward -Y and down
        pts.append(c + Vector((0, CR * math.cos(a), CR * math.sin(a))))
    end = pts[-1]
    prev = pts[-2]
    tdir = (end - prev).normalized()
    for j in range(1, 4):
        pts.append(end + tdir * (HANG * j / 3))
    return pts
PATH = cane_path()
NP = len(PATH)
def radius_at(i):
    z = PATH[i].z
    if i < len(PATH) and PATH[i].x == 0 and PATH[i].y == 0:
        f = (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)
        return R0 + (R1 - R0) * f
    return R1 * (1 - 0.12 * (i - (NP - 40)) / 40)
RADII = [radius_at(i) for i in range(NP)]
RADII[0] = R0 * 0.96
RADII[-1] = RADII[-2] * 0.97
# stripe pattern across the 36 columns: 2 repeats of [red 7, white 3, light-red 1, white 7]
PAT = ["Red"] * 7 + ["White"] * 3 + ["RedLight"] * 1 + ["White"] * 7
def cane_mat(i, k):
    return PAT[k % len(PAT)]
PITCH = 0.78                               # one full turn of the stripes every 0.78 studs
CANE = stube(cane_mat, PATH, RADII, seg=SEG, twist=2 * math.pi / PITCH, normal=(1, 0, 0), caps=("White", "White"))
TIP_END = PATH[-1]
# rounded end on the crook
sph("White", TIP_END, RADII[-1] * 0.98, seg=18, rings=10)
# eyelet on the underside of the crook end (line leaves here)
TDIR = (PATH[-1] - PATH[-2]).normalized()
TIP = TIP_END + TDIR * 0.1
tube("Wire", [TIP_END + TDIR * 0.03, TIP + TDIR * -0.022], 0.01, seg=6)
loop("Wire", TIP, (0, 1, 0), (1, 0, 0), 0.028, 0.008, seg=12)

def pole_r(z):
    return R0 + (R1 - R0) * (z - POLE_Z0) / (POLE_Z1 - POLE_Z0)

# --- white wire guides: a coil of wire round the pole with a loop on the -Y side (ref: 3 white spirals) ---
GUIDES = (0.75, 1.35, 2.35)
GUIDE_C = []
for z in GUIDES:
    rr = pole_r(z) + 0.012
    coil = [Vector((rr * math.cos(a), rr * math.sin(a), z - 0.06 + 0.12 * a / (4 * math.pi))) for a in [4 * math.pi * j / 48 for j in range(49)]]
    tube("Wire", coil, 0.012, seg=6)
    c = Vector((0, -(rr + 0.09), z))
    tube("Wire", [Vector((0, -rr, z)), c + Vector((0, 0.045, 0))], 0.012, seg=6)
    loop("Wire", c, (0, 1, 0), (1, 0, 0), 0.045, 0.011, seg=14)
    GUIDE_C.append(c)

# --- mint ribbon wound round the pole + bow (+Y/-X front) with mint / lilac / blue tails ---
RZ0, RZ1 = 1.5, 1.95
rib = []
for j in range(61):
    a = 2.4 * math.pi * j / 60 + math.radians(110)
    z = RZ0 + (RZ1 - RZ0) * j / 60
    rr = pole_r(z) + 0.016
    rib.append(Vector((rr * math.cos(a), rr * math.sin(a), z)))
tube("Mint", rib, 0.055, seg=10, normal=(0, 0, 1), flat=0.16)
BOW = Vector((-0.1, 0.12, 1.72))           # knot on the front-left (ref: bow sits on the left of the pole)
osph("MintDark", BOW, (0, 1, 0), (0, 0, 1), (-0.6, 0.8, 0), (0.06, 0.055, 0.04), seg=14, rings=8)
for s in (1, -1):                           # two loops
    lp = [BOW + Vector((-0.02, 0.0, 0.0)),
          BOW + Vector((-0.07, 0.16 * s + 0.05, 0.17)),
          BOW + Vector((-0.08, 0.33 * s + 0.08, 0.14)),
          BOW + Vector((-0.07, 0.35 * s + 0.08, -0.04)),
          BOW + Vector((-0.05, 0.18 * s + 0.04, -0.07)),
          BOW + Vector((-0.02, 0.0, 0.0))]
    pts = bez(lp[0], lp[1], lp[2], 6) + bez(lp[2], lp[3], lp[4], 6)[1:] + bez(lp[4], (lp[4] + lp[5]) / 2, lp[5], 4)[1:]
    tube("Mint", pts, [0.014] + [0.062] * (len(pts) - 2) + [0.014], seg=10, normal=(-1, 0.4, 0), flat=0.18)
def tail(mat, start, ctrl, end, w):
    pts = bez(start, ctrl, end, 12)
    # gentle wave sideways
    pts = [p + Vector((0.025 * math.sin(3.2 * j / 11 * math.pi), 0, 0)) for j, p in enumerate(pts)]
    wd = [w * (0.7 + 0.3 * j / 11) for j in range(12)]
    tube(mat, pts, wd, seg=10, normal=(-1, 0.3, 0), flat=0.16)
    # V-cut end: two small points
    e = pts[-1]
tail("Mint", BOW + Vector((-0.03, 0.03, -0.04)), BOW + Vector((-0.08, 0.32, -0.3)), BOW + Vector((-0.1, 0.42, -0.72)), 0.05)
tail("Lilac", BOW + Vector((-0.03, 0.0, -0.05)), BOW + Vector((-0.1, 0.16, -0.38)), BOW + Vector((-0.12, 0.28, -0.85)), 0.045)
tail("SkyBlue", BOW + Vector((-0.03, -0.02, -0.05)), BOW + Vector((-0.12, 0.05, -0.32)), BOW + Vector((-0.1, 0.12, -0.62)), 0.04)

# --- butt: smiling wrapped candy (pale-blue wrapper, face toward -X) -----------------
BUTT = Vector((0, 0, POLE_Z0 - 0.36))
BR = (0.21, 0.23, 0.21)                   # x deep, y wide, z tall
osph("CandyBody", BUTT, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (BR[1], BR[2], BR[0]), seg=28, rings=18)
# thin translucent-look wrapper shell a hair bigger, only on the back half so the face shows (Studio makes it see-through)
wrapper_fan("Wrap", BUTT + Vector((0, 0, BR[2] - 0.02)), (0, 0, 1), 0.12, 0.06, 0.2, pleats=7, dark="WrapDark")
osph("WrapShell", BUTT, (0, -1, 0), (0, 0, 1), (-1, 0, 0), (BR[1] * 1.1, BR[2] * 1.08, BR[0] * 1.12), seg=28, rings=18)   # clear wrapper (Studio: see-through)
wrapper_fan("Wrap", BUTT + Vector((0, 0, -BR[2] + 0.02)), (0, 0.25, -1), 0.22, 0.06, 0.24, pleats=8, dark="WrapDark")
# face on -X
FX = BUTT.x - BR[0]
def sx(dy, dz, out=0.0):
    """x of the candy surface (front, -X) at offsets dy, dz from BUTT, pushed `out` further toward the viewer."""
    q = 1 - (dy / BR[1]) ** 2 - (dz / BR[2]) ** 2
    return BUTT.x - BR[0] * math.sqrt(max(q, 0.0)) - out
for s in (1, -1):
    e = Vector((sx(s * 0.085, 0.03, -0.006), BUTT.y + s * 0.085, BUTT.z + 0.03))
    osph("Black", e, (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.026, 0.036, 0.02), seg=12, rings=8)
    osph("White", e + Vector((-0.016, s * 0.006 - 0.006, 0.014)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.008, 0.009, 0.006), seg=8, rings=5)
    osph("Blush", Vector((sx(s * 0.15, -0.035, -0.004), BUTT.y + s * 0.15, BUTT.z - 0.035)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.04, 0.024, 0.012), seg=12, rings=6)
smile = [Vector((sx(0.04 * math.cos(a), -0.03 - 0.03 * math.sin(a), 0.002), BUTT.y + 0.04 * math.cos(a), BUTT.z - 0.03 - 0.03 * math.sin(a))) for a in [math.pi * i / 8 for i in range(9)]]
tube("Mouth", smile, 0.009, seg=5)
# collar where the cane meets the candy wrapper
tube("RedLight", [Vector((0, 0, POLE_Z0 + 0.0)), Vector((0, 0, POLE_Z0 + 0.07))], R0 + 0.016, seg=24)

# --- lollipop reel on the -Y side, swirl facing the viewer (-X) ----------------------
LOL = Vector((-0.05, -0.38, -0.42))
LR = 0.32
LT = 0.07                                   # thickness
NU, NR = 64, 14
SW = ["Red"] * 7 + ["Pink"] * 1 + ["White"] * 8         # 4 arms of 16 columns
def swirl_face(sign):
    n = Vector((-1, 0, 0)) * sign
    u, v = Vector((0, 1, 0)), Vector((0, 0, 1))
    P = []
    for j in range(NR + 1):
        r = LR * 0.94 * (0.02 + 0.98 * j / NR)
        dome = LT * 0.5 + 0.035 * (1 - (j / NR) ** 2)
        row = []
        for k in range(NU):
            ang = 2 * math.pi * k / NU + 2 * math.pi * 1.1 * (j / NR) * sign
            row.append(LOL + (u * math.cos(ang) + v * math.sin(ang)) * r + n * dome)
        P.append(row)
    mats = grid(lambda i, k: SW[k % len(SW)], P, NU, NR + 1, want=lambda i, k, ctr: n)
    # centre fan
    c = LOL + n * (LT * 0.5 + 0.035)
    for k in range(NU):
        m = SW[k % len(SW)]
        bm = target(m)
        oriented_face(bm, (bm.verts.new(c), bm.verts.new(P[0][k]), bm.verts.new(P[0][(k + 1) % NU])), n).smooth = True
swirl_face(1)
swirl_face(-1)
# rim: a red band round the edge + a pink rolled edge
rim = [LOL + Vector((0, math.cos(a), math.sin(a))) * (LR * 0.95) for a in [2 * math.pi * k / 40 for k in range(40)]]
tube("Red", rim, LT * 0.62, seg=10, closed=True, caps=False)
# white stick into the pole (the reel axle) + little white knob on the front (crank)
tube("White", [Vector((0, -R0 * 0.6, -0.42)), LOL + Vector((0.0, LR * 0.2, 0))], 0.035, seg=10)
tube("White", [LOL + Vector((-LT * 0.5 - 0.03, 0, 0)), LOL + Vector((-LT * 0.5 - 0.1, 0, 0))], 0.022, seg=10)
sph("Pink", LOL + Vector((-LT * 0.5 - 0.12, 0, 0)), 0.04, seg=12, rings=8)

# --- line: lollipop → guides → crook eyelet -----------------------------------------
LINE = [LOL + Vector((0, 0.05, LR * 0.95))] + GUIDE_C + [TIP]
for a, b in zip(LINE[:-1], LINE[1:]):
    tube("Thread", [a, b], 0.008, seg=5)
print("TIP_EYELET", tuple(round(v, 3) for v in TIP))

# =================================================================== 2) CandyBobber (origin = water line, Z up)
# Ref: line → green gumdrop → line → red/white striped wrapped candy.
MODEL = "CandyBobber"
CB = Vector((0, 0, 0.0))
CBR = (0.13, 0.19, 0.13)                  # candy body (long along Y)
bp = [CB + Vector((0, CBR[1] * (-1 + 2 * j / 20), 0)) for j in range(21)]
br = [max(0.02, CBR[0] * math.sqrt(max(0.0, 1 - (-1 + 2 * j / 20) ** 2))) for j in range(21)]
BPAT = ["Red"] * 3 + ["White"] * 3
stube(lambda i, k: BPAT[k % len(BPAT)], bp, br, seg=24, twist=2 * math.pi / 0.32, normal=(0, 0, 1), caps=("White", "White"))
for s in (1, -1):
    wrapper_fan("White", CB + Vector((0, s * (CBR[1] - 0.02), 0)), (0, s, 0), 0.13, 0.035, 0.11, pleats=7, dark="RedLight")
# short line up to the gumdrop
GD = CB + Vector((0, 0, 0.34))
tube("Thread", [CB + Vector((0, 0, CBR[2] - 0.01)), GD + Vector((0, 0, -0.06))], 0.006, seg=5)
loop("Wire", CB + Vector((0, 0, CBR[2] + 0.01)), (0, 1, 0), (0, 0, 1), 0.018, 0.005, seg=10)
# gumdrop: rounded dome with a flat bottom
gprof = [(0.0, 0.085), (0.02, 0.1), (0.05, 0.103), (0.09, 0.096), (0.13, 0.078), (0.16, 0.05), (0.175, 0.022), (0.18, 0.004)]
gp = [GD + Vector((0, 0, -0.06 + z)) for z, _ in gprof]
tube("Green", gp, [r for _, r in gprof], seg=24, normal=(1, 0, 0))
osph("GreenLight", GD + Vector((-0.06, -0.03, 0.04)), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0.025, 0.04, 0.012), seg=10, rings=6)  # shine
LINE_ATTACH = GD + Vector((0, 0, 0.13))
tube("Thread", [GD + Vector((0, 0, 0.11)), LINE_ATTACH], 0.006, seg=5)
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
scn.display.shading.show_backface_culling = True       # show what Roblox shows (it culls back faces)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam

VIEWS = {"CandyRod": [("side", Vector((-1.0, 0.0, 0.05)), None, None), ("back", Vector((1.0, 0.0, 0.05)), None, None),
                      ("ref", Vector((-1.0, 0.3, 0.1)), None, None),
                      ("grip", Vector((-1.0, 0.15, 0.1)), Vector((0, -0.15, -0.6)), 2.6),
                      ("tip", Vector((-1.0, 0.0, 0.1)), Vector((0, -0.3, 2.8)), 2.4)],
         "CandyBobber": [("side", Vector((-1.0, -0.3, 0.2)), None, None), ("top", Vector((-0.3, -0.5, 1.0)), None, None)]}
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
        o.hide_render = (o not in objs and o is not cam) or o.name.endswith("__WrapShell")   # previews: wrapper is see-through in Studio
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
    size = (hi - lo).length
    mid = (lo + hi) / 2
    for vname, vdir, focus, dist in VIEWS[model]:
        f = focus if focus is not None else mid
        dd = dist if dist is not None else size * 1.25
        tall = model == "CandyRod" and focus is None
        scn.render.resolution_x, scn.render.resolution_y = (700, 1000) if tall else (800, 800)
        cam.data.lens = 40 if focus is None else 50
        cam.location = f + vdir.normalized() * dd
        cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)
