# Snowman pet (ตุ๊กตาหิมะน้อย, PetId Snowman) 2026-12-12 — Secret Harvester, Christmas. Plan: SNOWMAN_PET.md
# From the user's picture art/snowman_pet/ref_concept.webp: big round snow head, smaller snow body, red knitted beanie with a white
#   fluffy brim + big pompom + white snowflakes, red/green striped scarf, carrot nose, big glossy eyes (both open, user 2026-12-12), pink blush,
#   open smile, 2 brown buttons, blue watering can with a snowflake (right hand), brown leather satchel on the left hip (harvest bag).
# Run:  blender.exe -b --factory-startup -P build_snowman.py -- <outdir>
# Units: 1 Blender unit = 1 stud. Origin = ground under the feet. Faces Blender +Y (glTF -Z = Roblox forward). Up = +Z.
#   Character's right = +X.
# One GLB per moving part: SnowmanBody, Head, Pom, ArmL, ArmR (+ watering can), LegL, LegR. Both eyes open, no wink (user 2026-12-12).
# PIVOT lines = joint points for the Motor6Ds. Objects are named "<Model>__<Material>"; Studio colours them from COLORS.
import bpy, bmesh, math, sys, os, json
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Snow": (250, 251, 255), "Fluff": (255, 255, 255), "Blush": (250, 176, 186),
    "Eye": (34, 24, 22), "Shine": (255, 255, 255), "Line": (52, 36, 34), "Mouth": (150, 52, 66), "Tongue": (246, 128, 148),
    "Carrot": (244, 134, 40), "CarrotDark": (204, 96, 26),
    "Hat": (214, 46, 52), "HatDark": (178, 32, 40), "Flake": (255, 255, 255),
    "Scarf": (214, 46, 52), "ScarfGreen": (40, 140, 72), "ScarfWhite": (250, 244, 234),
    "Button": (122, 76, 46),
    "Bag": (164, 104, 58), "BagDark": (120, 72, 38), "Leaf": (112, 182, 82),
    "Can": (96, 156, 222), "CanDark": (70, 124, 192),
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

def sph(mat, scale, loc, rot=(0, 0, 0), seg=20, rings=12):
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=xf(loc, rot, scale))
    smooth(r["verts"])

def sphn(mat, scale, loc, normal, seg=16, rings=10, up=None):
    """Ellipsoid whose local Z points along `normal` (flat things on a surface)."""
    n = Vector(normal).normalized()
    if up is None:
        q = n.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    else:
        x = Vector(up).cross(n).normalized()
        y = n.cross(x).normalized()
        q = Matrix((x, y, n)).transposed().to_4x4()
    M = Matrix.Translation(Vector(loc)) @ q @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=M)
    smooth(r["verts"])

def frame(t, normal):
    a = t.cross(normal)
    if a.length < 1e-5:
        a = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
    a.normalize()
    return a, a.cross(t).normalized()

def tube(mat, pts, radii, seg=14, caps=True, normal=(1, 0, 0), flat=1.0, closed=False, uv=None):
    """uv = (tiles around the tube, studs per tile along it, length offset) -> knit UVs (v10)."""
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    rings = []
    for i, p in enumerate(pts):
        t = ((pts[(i + 1) % n] - pts[i - 1]) if closed else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])).normalized()
        a, b = frame(t, nv)
        w = radii[i]
        th = max(w * flat, 0.006) if flat < 1 else w
        rings.append([bm.verts.new(p + a * (math.cos(2 * math.pi * k / seg) * w) + b * (math.sin(2 * math.pi * k / seg) * th)) for k in range(seg)])
    faces = []
    side = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
            side.append(f)
    if caps and not closed:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    if uv:
        around, per_tile, off = uv[:3]
        swap = len(uv) > 3 and uv[3]
        lay = bm.loops.layers.uv.verify()
        L = [off]
        for i in range(1, n):
            L.append(L[-1] + (pts[i] - pts[i - 1]).length)
        where = {}
        for i, ring in enumerate(rings):
            for k, v in enumerate(ring):
                where[v] = (L[i], k)
        for f in side:
            ks = [where[l.vert][1] for l in f.loops]
            ls = [where[l.vert][0] for l in f.loops]
            wrap_l = closed and (max(ls) - min(ls) > per_tile * 3)
            for l in f.loops:
                ll, k = where[l.vert]
                vv = 1.0 if (k == 0 and (seg - 1) in ks) else k / seg
                if wrap_l and ll == L[0]:
                    ll = L[-1] + (pts[0] - pts[-1]).length
                l[lay].uv = (vv * around, ll / per_tile) if swap else (ll / per_tile, vv * around)   # default: V's point across the tube; swap: V's point along it

BMN = {}   # (MODEL, mat) -> {BMVert: analytic normal}  (custom normals, v11)
def striped_tube(pts, blocks, w, seg=16, normal=(0, 0, 1), flat=1.0, closed=False, uv=(1, 1, False)):
    """One continuous tube cut into colour blocks [(i0, i1, mat), ...] (edge indices along pts).
    Blocks share identical boundary rings; caps only at the two ends of an open tube."""
    pts = [Vector(q) for q in pts]
    n = len(pts)
    nv = Vector(normal).normalized()
    th = max(w * flat, 0.006) if flat < 1 else w
    P, N, L = [], [], [0.0]
    for i in range(n + (1 if closed else 0)):
        ii = i % n
        t = ((pts[(ii + 1) % n] - pts[ii - 1]) if closed else (pts[min(ii + 1, n - 1)] - pts[max(ii - 1, 0)])).normalized()
        a, b = frame(t, nv)
        P.append([pts[ii] + a * (math.cos(2 * math.pi * k / seg) * w) + b * (math.sin(2 * math.pi * k / seg) * th) for k in range(seg)])
        N.append([(a * (math.cos(2 * math.pi * k / seg) / w) + b * (math.sin(2 * math.pi * k / seg) / th)).normalized() for k in range(seg)])
        if i:
            L.append(L[-1] + (pts[ii] - pts[i - 1]).length)
    around, per_tile, swap = uv
    for i0, i1, mat in blocks:
        bm = target(mat)
        lay = bm.loops.layers.uv.verify()
        nm = BMN.setdefault((MODEL, mat), {})
        rings = []
        for i in range(i0, i1 + 1):
            r = [bm.verts.new(P[i][k]) for k in range(seg)]
            for k, v in enumerate(r):
                nm[v] = N[i][k]
            rings.append(r)
        for ri in range(len(rings) - 1):
            i = i0 + ri
            for k in range(seg):
                k1 = (k + 1) % seg
                quad = [(i, k), (i, k1), (i + 1, k1), (i + 1, k)]
                f = bm.faces.new([rings[a - i0][c] for a, c in quad])
                f.smooth = True
                f.normal_update()
                c = sum((P[a][c_] for a, c_ in quad), Vector()) / 4
                if f.normal.dot(c - (pts[i % n] + pts[(i + 1) % n]) / 2) < 0:
                    f.normal_flip()
                for loop in f.loops:
                    a, c_ = next(q for q in quad if rings[q[0] - i0][q[1]] is loop.vert)
                    vv = c_ / seg
                    if c_ == 0 and k1 == 0:
                        vv = 1.0
                    ll = L[a] / per_tile
                    loop[lay].uv = (vv * around, ll) if swap else (ll, vv * around)
        if not closed:
            for ri, at_end in ((0, i0 == 0), (len(rings) - 1, i1 == n - 1)):
                if at_end:
                    f = bm.faces.new(list(reversed(rings[ri])) if ri == 0 else rings[ri])
                    f.normal_update()
                    out = (pts[0] - pts[1]) if ri == 0 else (pts[-1] - pts[-2])
                    if f.normal.dot(out) < 0:
                        f.normal_flip()

def bez(pts, n):
    P = [Vector(p) for p in pts]
    out = []
    for i in range(n):
        t = i / (n - 1)
        Q = P[:]
        while len(Q) > 1:
            Q = [Q[j] * (1 - t) + Q[j + 1] * t for j in range(len(Q) - 1)]
        out.append(Q[0])
    return out

def lerp(a, b, n):
    a, b = Vector(a), Vector(b)
    return [a + (b - a) * (i / (n - 1)) for i in range(n)]

def cyl(mat, r1, r2, depth, loc, rot=(0, 0, 0), seg=16):
    bmesh.ops.create_cone(target(mat), cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth, matrix=xf(loc, rot))

def rbox(mat, size, loc, bevel=0.04, rot=(0, 0, 0)):
    bm = target(mat)
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=xf(loc, rot, size))
    edges = list({e for v in r["verts"] for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=list(r["verts"]) + edges, offset=bevel, segments=3, affect='EDGES', profile=0.5)

def ell_dir(az, el):
    """az 0 = front (+Y), +90 = right (+X); el up from the horizon (degrees)."""
    a, e = math.radians(az), math.radians(el)
    return Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))

def surf(C, R, az, el, k=1.0):
    u = ell_dir(az, el)
    p = Vector((R.x * u.x, R.y * u.y, R.z * u.z))
    n = Vector((p.x / R.x ** 2, p.y / R.y ** 2, p.z / R.z ** 2)).normalized()
    return C + p * k, n

def flake(mat, p, n, size, up=(0, 0, 1)):
    """Flat 6-arm snowflake lying on a surface (centre p, normal n)."""
    n = Vector(n).normalized()
    u = Vector(up)
    if abs(u.dot(n)) > 0.9:
        u = Vector((1, 0, 0))
    a = u.cross(n).normalized()
    b = n.cross(a).normalized()
    p = Vector(p) + n * 0.006
    w = size * 0.13
    for k in range(6):
        ang = math.radians(k * 60)
        d = a * math.cos(ang) + b * math.sin(ang)
        tube(mat, [p, p + d * size], w, seg=5, normal=n, flat=0.35)
        for sgn in (1, -1):                                    # little V branches
            c = p + d * size * 0.58
            bd = (d * math.cos(math.radians(45)) + (n.cross(d)) * sgn * math.sin(math.radians(45))).normalized()
            tube(mat, [c, c + bd * size * 0.32], w * 0.8, seg=4, normal=n, flat=0.35)
    sphn(mat, (w * 1.6, w * 1.6, w * 0.5), p, n, seg=8, rings=4)

PIVOTS = {}

# ------------------------------------------------------------------ body: snow ball, buttons, scarf, satchel
MODEL = "SnowmanBody"
BC, BR = Vector((0, 0, 0.66)), Vector((0.52, 0.48, 0.5))
sph("Snow", tuple(BR), BC, seg=36, rings=22)
for el in (-2, -26):                                            # 2 brown buttons down the front (v9: lowered, the strap covered the top one)
    p, n = surf(BC, BR, 0, el, 0.99)
    # v9 (user): flat wooden disc; rim + 4 holes + wood grain come from the texture (planar UV from the front)
    BR_ = 0.07
    q = n.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    M = Matrix.Translation(p + n * 0.006) @ q @ Matrix.Diagonal((BR_, BR_, 0.02, 1.0))
    bmBt = target("Button")
    uvBt = bmBt.loops.layers.uv.verify()
    r = bmesh.ops.create_uvsphere(bmBt, u_segments=32, v_segments=12, radius=1.0, matrix=M)
    ax, ay = q.col[0].xyz, q.col[1].xyz
    faces = {f for v in r["verts"] for f in v.link_faces}
    for f in faces:
        f.smooth = True
        for loop in f.loops:
            d = loop.vert.co - p
            loop[uvBt].uv = (d.dot(ax) / (2 * BR_) + 0.5, d.dot(ay) / (2 * BR_) + 0.5)

# scarf: chunky ring round the neck (red / green / red / white sectors) + tail hanging on the front-left
SZ = 1.1
def ring_pt(a, rx=0.4, ry=0.38, z=SZ):
    return Vector((math.sin(math.radians(a)) * rx, math.cos(math.radians(a)) * ry, z))
SEQ = ["Scarf", "ScarfGreen", "Scarf", "ScarfWhite"]
SCARF_AROUND, SCARF_TILE = 3, 0.22      # v10 knit: 4 stitch columns per 0.22 stud along the scarf, 12 rows round the wool (upright ribs like the ref)
# v11 (user): no visible joins between the colour blocks. Each wrap / the tail is computed as ONE continuous tube,
#   then cut into colour blocks that share the exact same edge vertices (no caps inside) and get analytic normals
#   from the tube centre-line, so shading + knit UVs run straight across the colour change.
for zoff, rx, shift in ((0.06, 0.4, 0), (-0.07, 0.43, 2)):
    ring = [ring_pt(shift * 5 + j * 4.5, rx, rx * 0.95, SZ + zoff) for j in range(80)]
    striped_tube(ring, [(5 * i, 5 * i + 5, SEQ[(i + shift) % 4]) for i in range(16)], 0.085, seg=16, normal=(0, 0, 1),
                 closed=True, uv=(SCARF_AROUND, SCARF_TILE, False))
# the tail comes out from under the lower wrap (start hidden behind it)
tail = bez([Vector((-0.19, 0.36, 1.0)), Vector((-0.22, 0.52, 0.93)), Vector((-0.25, 0.53, 0.78)), Vector((-0.26, 0.5, 0.58))], 25)
striped_tube(tail, [(6 * j, 6 * j + 6, SEQ[j % 4]) for j in range(4)], 0.095, seg=12, normal=(0, 1, 0.15), flat=0.38,
             closed=False, uv=(2, 0.24, True))                  # hanging tail: V's point down
p = tail[12]
flake("Flake", p + Vector((0, 0.04, 0)), Vector((0, 1, 0.1)), 0.055)
for dx in (-0.07, -0.035, 0.0, 0.035, 0.07):                   # green fringe
    e = tail[-1] + Vector((dx, 0, -0.01))
    tube("ScarfGreen", [e, e + Vector((dx * 0.15, 0.01, -0.08))], 0.014, seg=5)

# satchel on the left hip, strap from the right shoulder across the chest
BG = Vector((-0.5, 0.06, 0.6))
rbox("Bag", (0.2, 0.36, 0.32), BG, bevel=0.06)
rbox("BagDark", (0.215, 0.37, 0.11), BG + Vector((0, 0, 0.13)), bevel=0.03)         # flap top
sphn("Bag", (0.11, 0.17, 0.05), BG + Vector((-0.1, 0, 0.0)), (-1, 0, 0), seg=16, rings=8, up=(0, 0, 1))
sph("BagDark", (0.025, 0.04, 0.04), BG + Vector((-0.11, 0, 0.07)), seg=10, rings=6)  # flap buckle
flake("Flake", BG + Vector((-0.1, 0, -0.06)), Vector((-1, 0, 0)), 0.06)
BAGTOP = BG + Vector((0, 0, 0.2))
PIVOTS["BagCrop"] = BAGTOP
def _front_y(x, z):
    k = 1 - ((x - BC.x) / BR.x) ** 2 - ((z - BC.z) / BR.z) ** 2
    return BC.y + BR.y * math.sqrt(k) if k > 0 else -9.0
strap = bez([Vector((0.3, 0.2, 1.02)), Vector((0.25, 0.52, 0.82)), Vector((-0.2, 0.5, 0.66)), BG + Vector((0.06, 0.12, 0.14))], 16)
for q in strap:
    fy = _front_y(q.x, q.z) + 0.03
    if q.y < fy:
        q.y = fy
tube("BagDark", strap, 0.035, seg=8, flat=0.35, normal=(0, 1, 0.3))
back = bez([Vector((0.3, -0.1, 1.04)), Vector((0.2, -0.5, 0.86)), Vector((-0.3, -0.45, 0.72)), BG + Vector((0.02, -0.14, 0.14))], 14)
for q in back:
    fy = _front_y(q.x, q.z)
    if fy > -9 and q.y > -(fy - BC.y) + BC.y - 0.03:
        q.y = BC.y - (fy - BC.y) - 0.03
tube("BagDark", back, 0.035, seg=8, flat=0.35, normal=(0, -1, 0.3))

# ------------------------------------------------------------------ head: big snow ball, face
MODEL = "SnowmanHead"
NECK = Vector((0, 0, 1.12))
PIVOTS["Neck"] = NECK
HC, HR = Vector((0, 0.02, 1.62)), Vector((0.6, 0.55, 0.53))
sph("Snow", tuple(HR), HC, seg=36, rings=22)
EYES = {}
for sx in (1, -1):
    p, n = surf(HC, HR, sx * 27, -2, 0.985)
    EYES[sx] = (p, n)
    sphn("Eye", (0.115, 0.145, 0.05), p, n, seg=20, rings=12)
    sphn("Shine", (0.04, 0.046, 0.02), p + n * 0.04 + Vector((sx * 0.025, 0, 0.045)), n, seg=10, rings=6)
    sphn("Shine", (0.017, 0.017, 0.012), p + n * 0.04 + Vector((-sx * 0.03, 0, -0.05)), n, seg=8, rings=4)
    q, qn = surf(HC, HR, sx * 46, -18, 0.99)
    # v8 (user): blush = thin patch hugging the face + soft gradient texture (alpha fades at the edge)
    bmB = target("Blush")
    uvB = bmB.loops.layers.uv.verify()
    NA, NE, A0, E0, DA, DE = 10, 7, sx * 46, -18, 17, 10
    grid = [[bmB.verts.new(surf(HC, HR, A0 + DA * (i / NA * 2 - 1), E0 + DE * (j / NE * 2 - 1), 1.004)[0]) for i in range(NA + 1)] for j in range(NE + 1)]
    for j in range(NE):
        for i in range(NA):
            ii = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            f = bmB.faces.new([grid[b][a] for a, b in ii])
            f.smooth = True
            for loop, (a, b) in zip(f.loops, ii):
                loop[uvB].uv = ((a / NA) if sx > 0 else (1 - a / NA), b / NE)
            if f.normal.dot(f.calc_center_median() - HC) < 0:
                f.normal_flip()
# carrot nose: short cone pointing forward, a little down
NB, nn = surf(HC, HR, 0, -9, 0.96)
tip = NB + Vector((0, 0.3, -0.03))
pts = lerp(NB, tip, 7)
tube("Carrot", pts, [0.085, 0.08, 0.07, 0.058, 0.045, 0.03, 0.012], seg=16)
for t, ang in ((0.35, 20), (0.6, -30)):                           # 2 little grooves
    c = NB + (tip - NB) * t
    r = 0.085 - 0.07 * t
    arc = [c + Vector((math.cos(math.radians(ang + d)) * r * 1.02, 0, math.sin(math.radians(ang + d)) * r * 1.02)) for d in range(-50, 51, 20)]
    tube("CarrotDark", arc, 0.006, seg=4)
# open smile: dark "D" (flat top under the nose, round bottom) + pink tongue
mp, mn = surf(HC, HR, 0, -24, 1.0)
ma, mb = frame(mn, Vector((0, 0, 1)))                          # ma = sideways, mb = up on the face
outline = [mp + ma * (0.12 * math.cos(math.radians(t))) + mb * (-0.1 * math.sin(math.radians(t))) for t in range(0, 181, 12)]
bmM = target("Mouth")
cen = bmM.verts.new(mp + mn * 0.004 + mb * -0.04)
ring = [bmM.verts.new(q + mn * 0.004) for q in outline]
for i in range(len(ring) - 1):
    bmM.faces.new((cen, ring[i], ring[i + 1]))
bmM.faces.new((cen, ring[-1], ring[0]))
sphn("Tongue", (0.065, 0.035, 0.01), mp + mn * 0.008 + mb * -0.07, mn, seg=14, rings=8)
# beanie: knitted red dome with ribs + snowflakes, fluffy white brim just above the eyes
BZ = 1.83
HT = HC + Vector((0, -0.03, 0.12))
HTR = Vector((0.62, 0.58, 0.6))
sph("Hat", tuple(HTR), HT, seg=40, rings=26)
bmH = target("Hat")
bmesh.ops.delete(bmH, geom=[v for v in bmH.verts if v.co.z < BZ - 0.03], context='VERTS')
for i in range(28):                                              # knit ribs along the meridians (above the brim only)
    az = i * (360 / 28)
    rib = [q for q in (surf(HT, HTR, az, el, 1.004)[0] for el in range(4, 88, 6)) if q.z > BZ + 0.05]
    if len(rib) > 2:
        tube("HatDark", rib, 0.011, seg=5)
def brim_pt(a, k=1.0):
    return Vector((HT.x + math.sin(math.radians(a)) * 0.6 * k, HT.y + math.cos(math.radians(a)) * 0.565 * k, BZ + 0.02 * math.cos(math.radians(a))))
loop = [brim_pt(a) for a in range(0, 360, 4)]
BRIM_R = 0.125
tube("Fluff", loop, BRIM_R, seg=24, caps=False, normal=(0, 0, 1), closed=True)   # smooth: the sherpa look comes from the texture (v6)
for az, el, s_ in ((22, 42, 0.1), (-36, 36, 0.07), (64, 30, 0.065), (-4, 50, 0.06), (-74, 44, 0.06), (150, 40, 0.08), (-140, 46, 0.08)):
    p, n = surf(HT, HTR, az, el, 1.01)
    flake("Flake", p, n, s_)

# ------------------------------------------------------------------ pompom (pivot = base, bounces while walking)
MODEL = "SnowmanPom"
PB = HT + Vector((0, 0, HTR.z * 0.97))                          # v8 (user): pompom centred on the top of the hat
PIVOTS["Pom"] = PB
PC = PB + Vector((0, 0, 0.2))
POM_R = 0.26
sph("Fluff", POM_R, PC, seg=36, rings=24)                       # smooth: texture gives the wool (v6)

# ------------------------------------------------------------------ arms: short snow arm + round snow hand (pivot = shoulder)
SH = {1: Vector((0.42, 0.02, 0.92)), -1: Vector((-0.42, 0.02, 0.92))}
HAND = {1: Vector((0.6, 0.34, 0.8)), -1: Vector((-0.6, 0.12, 0.84))}
for side, sx in (("R", 1), ("L", -1)):
    MODEL = "SnowmanArm" + side
    PIVOTS["Shoulder" + side] = SH[sx]
    tube("Snow", bez([SH[sx], SH[sx] + Vector((sx * 0.14, 0.04, -0.02)), HAND[sx]], 6), [0.12, 0.12, 0.115, 0.11, 0.108, 0.105], seg=16)
    sph("Snow", (0.13, 0.13, 0.125), HAND[sx], seg=18, rings=10)
    sph("Snow", (0.055, 0.05, 0.05), HAND[sx] + Vector((-sx * 0.06, 0.09, 0.07)), seg=10, rings=6)   # thumb
    PIVOTS["Hand" + side] = HAND[sx]

# watering can in the right hand (part of ArmR): handle on top in the fist, body below, spout forward-out, rose at the end
MODEL = "SnowmanArmR"
H = HAND[1]
CC = H + Vector((0.02, 0.06, -0.3))
cyl("Can", 0.17, 0.15, 0.28, CC, seg=24)
cyl("CanDark", 0.175, 0.175, 0.03, CC + Vector((0, 0, -0.14)), seg=24)
cyl("CanDark", 0.155, 0.155, 0.025, CC + Vector((0, 0, 0.14)), seg=24)
tube("Can", bez([CC + Vector((0, -0.1, 0.13)), H + Vector((0, -0.12, 0.08)), H + Vector((0, 0.12, 0.08)), CC + Vector((0, 0.1, 0.13))], 12), 0.032, seg=8)
sp0 = CC + Vector((0.04, 0.14, -0.06))
sp = bez([sp0, sp0 + Vector((0.04, 0.16, 0.06)), sp0 + Vector((0.06, 0.3, 0.02)), sp0 + Vector((0.08, 0.4, -0.08))], 8)
tube("Can", sp, [0.05, 0.045, 0.04, 0.036, 0.032, 0.03, 0.028, 0.028], seg=10)
d = (sp[-1] - sp[-2]).normalized()
rose = sp[-1] + d * 0.04
cyl("CanDark", 0.035, 0.075, 0.07, rose, rot=tuple(math.degrees(v) for v in d.to_track_quat('Z', 'Y').to_euler()), seg=16)
PIVOTS["Spout"] = rose + d * 0.04
flake("Flake", CC + Vector((0.03, 0.17, 0.0)), Vector((0.15, 1, 0)), 0.085)

# ------------------------------------------------------------------ legs: little round snow feet (pivot = hip)
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "SnowmanLeg" + side
    hip = Vector((sx * 0.22, 0.04, 0.26))
    PIVOTS["Hip" + side] = hip
    tube("Snow", lerp(hip, hip + Vector((0, 0.03, -0.12)), 3), 0.13, seg=14)
    sph("Snow", (0.16, 0.2, 0.11), Vector((sx * 0.22, 0.1, 0.11)), seg=18, rings=10)

# ------------------------------------------------------------------ preview-only crop in the bag
MODEL = "PreviewHeld"
sph("Carrot", (0.05, 0.05, 0.1), BAGTOP + Vector((0.0, 0.04, 0.06)), rot=(0, 15, 0), seg=12, rings=8)
for dx in (-0.025, 0.0, 0.025):
    tube("Leaf", [BAGTOP + Vector((dx, 0.04, 0.15)), BAGTOP + Vector((dx * 2.5, 0.04, 0.26))], 0.015, seg=5)

# ------------------------------------------------------------------ build + export
by_model = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    cn = None
    if (model, mat) in BMN:
        nm = BMN[(model, mat)]
        bm.verts.index_update()
        cn = [tuple(nm.get(v, Vector((0, 0, 0)))) for v in bm.verts]
    bm.to_mesh(me)
    bm.free()
    if cn:
        me.normals_split_custom_set_from_vertices(cn)
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    by_model.setdefault(model, []).append(ob)

# ------------------------------------------------------------------ v6: UVs + tileable sherpa textures for the Fluff parts
import numpy as np
BRIM_TILES = (14, 2)          # (around the head, around the tube)
POM_TILES = (5, 3)
def set_uvs(ob, fn, tiles):
    me = ob.data
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        uv = [fn(me.vertices[me.loops[li].vertex_index].co) for li in poly.loop_indices]
        for k in (0, 1):                                   # unwrap faces that cross the seam
            vals = [q[k] for q in uv]
            if max(vals) - min(vals) > 0.5:
                uv = [tuple((q[j] + 1.0) if (j == k and q[j] < 0.5) else q[j] for j in (0, 1)) for q in uv]
        for li, q in zip(poly.loop_indices, uv):
            uvl.data[li].uv = (q[0] * tiles[0], q[1] * tiles[1])
def brim_uv(co):
    a = math.atan2(co.x - HT.x, co.y - HT.y)
    c = brim_pt(math.degrees(a))
    out = Vector((c.x - HT.x, c.y - HT.y, 0)).normalized()
    d = co - c
    return ((a / (2 * math.pi)) % 1.0, (math.atan2(d.z, d.dot(out)) / (2 * math.pi)) % 1.0)
def pom_uv(co):
    d = (co - PC).normalized()
    return ((math.atan2(d.x, d.y) / (2 * math.pi)) % 1.0, math.acos(max(-1, min(1, d.z))) / math.pi)
for ob in by_model["SnowmanHead"]:
    if ob.name.endswith("__Fluff"):
        set_uvs(ob, brim_uv, BRIM_TILES)
HAT_TILES = (7, 2)               # 28 stitch columns = one per knit rib
def hat_uv(co):
    d = co - HT
    return ((math.atan2(d.x, d.y) / (2 * math.pi)) % 1.0, max(0.0, math.asin(max(-1, min(1, d.z / d.length))) / (math.pi / 2)))
for ob in by_model["SnowmanHead"]:
    if ob.name.endswith("__Hat"):
        set_uvs(ob, hat_uv, HAT_TILES)
for ob in by_model["SnowmanPom"]:
    if ob.name.endswith("__Fluff"):
        set_uvs(ob, pom_uv, POM_TILES)

def sherpa_maps(N=512, seed=7):
    """Tileable curly-wool height field -> colour (white, darker crevices) + tangent-space normal map."""
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(N)
    fx, fy = np.meshgrid(f, f)
    r2 = fx ** 2 + fy ** 2
    h = np.zeros((N, N))
    for count, sigma, amp in ((140, 20.0, 1.0), (520, 9.0, 0.5), (2600, 2.6, 0.16)):     # big puffy clumps, small curls, fibres
        pts = np.zeros((N, N))
        ix = rng.integers(0, N, count); iy = rng.integers(0, N, count)
        np.add.at(pts, (iy, ix), rng.uniform(0.6, 1.0, count))
        g = np.exp(-2 * (np.pi * sigma) ** 2 * r2)                                       # periodic gaussian blur (FFT)
        layer = np.real(np.fft.ifft2(np.fft.fft2(pts) * g))
        h += amp * layer / layer.max()
    h = (h - h.min()) / (h.max() - h.min())
    h = np.sqrt(h)                                                                        # rounder tops
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    strength = 9.0
    nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(h)
    ln = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    nrm = np.stack([nx / ln * 0.5 + 0.5, ny / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], -1)
    shade = 0.86 + 0.14 * h
    col = np.stack([shade * 1.0, shade * 0.995, shade * 0.985], -1)
    return col, nrm
TEXDIR = os.path.join(OUT, "tex")
os.makedirs(TEXDIR, exist_ok=True)
col, nrm = sherpa_maps()
def save_img(name, arr, noncolor):
    N = arr.shape[0]
    img = bpy.data.images.new(name, N, N, alpha=False)
    if noncolor:
        img.colorspace_settings.name = "Non-Color"
    rgba = np.concatenate([arr, np.ones((N, N, 1))], -1)[::-1]            # Blender rows go bottom-up
    img.pixels.foreach_set(rgba.astype(np.float32).ravel())
    img.filepath_raw = os.path.join(TEXDIR, name + ".png")
    img.file_format = 'PNG'
    img.save()
    return img
def knit_maps(N=512, cols=4, rows=4, base=(214, 46, 52), seed=11):
    """Tileable stockinette knit: each stitch = a V of two slanted yarn loops; fuzzy yarn noise on top."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:N, 0:N].astype(np.float64)
    cw, ch = N / cols, N / rows
    u = (x % cw) / cw - 0.5                     # -0.5..0.5 inside a stitch column
    v = (y % ch) / ch                           # 0..1 down a stitch
    h = np.zeros((N, N))
    for sgn in (-1, 1):                          # left and right leg of the V
        cx = sgn * 0.22
        du = (u - cx - sgn * 0.18 * (v - 0.5))   # slanted loop
        dv = (v - 0.5)
        r = (du / 0.2) ** 2 + (dv / 0.62) ** 2
        h = np.maximum(h, np.clip(1 - r, 0, 1))
    h = np.sqrt(h)
    f = np.fft.fftfreq(N); fx, fy = np.meshgrid(f, f)
    fuzz = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-2 * (np.pi * 1.5) ** 2 * (fx ** 2 + fy ** 2))))
    fuzz = fuzz / np.abs(fuzz).max()
    fine = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-2 * (np.pi * 0.7) ** 2 * (fx ** 2 + fy ** 2))))
    fine = fine / np.abs(fine).max()
    h2 = h * 0.7 + 0.18 * (fuzz * 0.5 + 0.5) + 0.12 * (fine * 0.5 + 0.5)     # fuzzy yarn (user ref = soft fleece red)
    dx = (np.roll(h2, -1, 1) - np.roll(h2, 1, 1)) * 0.5
    dy = (np.roll(h2, -1, 0) - np.roll(h2, 1, 0)) * 0.5
    strength = 6.0
    nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(h2)
    ln = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    nrm = np.stack([nx / ln * 0.5 + 0.5, ny / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], -1)
    shade = (0.8 + 0.2 * h) * (0.93 + 0.07 * fuzz) * (0.96 + 0.04 * fine)
    col = np.stack([np.clip(shade * c / 255.0, 0, 1) for c in base], -1)
    return col, nrm
def hook_maps(mat, img_c, img_n):
    nt = MATS[mat].node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = img_c
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img_n
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.95
img_col = save_img("FluffColor", col, False)
img_nrm = save_img("FluffNormal", nrm, True)
def blush_map(N=256, rgb=(247, 146, 166)):
    y, x = np.mgrid[0:N, 0:N].astype(np.float64)
    u = (x + 0.5) / N * 2 - 1
    v = (y + 0.5) / N * 2 - 1
    r2 = u ** 2 + v ** 2
    a = np.clip(np.exp(-r2 * 2.6) - np.exp(-2.6), 0, 1) / (1 - np.exp(-2.6))     # 1 in the middle, exactly 0 at the edge
    a = np.clip(a * 1.05, 0, 1) * 0.9
    col = np.stack([np.full((N, N), c / 255.0) for c in rgb] + [a], -1)
    img = bpy.data.images.new("BlushColor", N, N, alpha=True)
    img.pixels.foreach_set(col[::-1].astype(np.float32).ravel())
    img.filepath_raw = os.path.join(TEXDIR, "BlushColor.png")
    img.file_format = 'PNG'
    img.save()
    nt = MATS["Blush"].node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = img
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tc.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.8
blush_map()
def button_maps(N=256, seed=5):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:N, 0:N].astype(np.float64)
    u = (x + 0.5) / N * 2 - 1
    v = (y + 0.5) / N * 2 - 1
    r = np.sqrt(u ** 2 + v ** 2)
    def sstep(a, b, t):
        t = np.clip((t - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)
    h = 0.5 + 0.6 * sstep(0.62, 0.8, r) * (1 - sstep(0.9, 1.0, r)) - 0.15 * (1 - sstep(0.0, 0.62, r)) * 0.4   # raised rim, slight dish
    holes = np.zeros_like(r)
    for hx in (-0.24, 0.24):
        for hy in (-0.24, 0.24):
            d = np.sqrt((u - hx) ** 2 + (v - hy) ** 2)
            holes = np.maximum(holes, 1 - sstep(0.1, 0.135, d))
    h = h - 0.5 * holes
    f = np.fft.fftfreq(N); fx, fy = np.meshgrid(f, f)
    nse = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-2 * (np.pi * 6) ** 2 * (fx ** 2 + fy ** 2))))
    nse = nse / np.abs(nse).max()
    grain = 0.5 + 0.5 * np.sin(v * 24 + u * 3 + nse * 2.5)
    h = h + 0.008 * grain
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    strength = 14.0
    nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(h)
    ln = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    nrm = np.stack([nx / ln * 0.5 + 0.5, ny / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], -1)
    base = np.array([150, 94, 54]) / 255.0
    light = np.array([176, 116, 70]) / 255.0
    dark = np.array([62, 36, 20]) / 255.0
    t = (1 - sstep(0.2, 0.7, r))[..., None]                       # lighter centre
    col = base * (1 - t) + light * t
    col = col * (0.94 + 0.06 * grain[..., None])
    col = col * (1 - 0.15 * sstep(0.6, 0.75, r)[..., None] * (1 - sstep(0.78, 0.86, r)[..., None])) * (1 - 0.2 * sstep(0.9, 1.0, r)[..., None])   # groove inside the rim + darker edge       # darker outer edge
    col = col * (1 - holes[..., None]) + dark * holes[..., None]
    return np.clip(col, 0, 1), nrm
bc, bn = button_maps()
hook_maps("Button", save_img("ButtonColor", bc, False), save_img("ButtonNormal", bn, True))
kc, kn = knit_maps()
hook_maps("Hat", save_img("HatKnitColor", kc, False), save_img("HatKnitNormal", kn, True))
sc_nrm = None
for mat, fname in (("Scarf", "ScarfRed"), ("ScarfGreen", "ScarfGreen"), ("ScarfWhite", "ScarfWhite")):
    c_, n_ = knit_maps(base=COLORS[mat], seed=23)           # same seed -> one shared normal map
    if sc_nrm is None:
        sc_nrm = save_img("ScarfKnitNormal", n_, True)
    hook_maps(mat, save_img(fname + "KnitColor", c_, False), sc_nrm)
m = MATS["Fluff"]
nt = m.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = img_col
tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img_nrm
nm = nt.nodes.new("ShaderNodeNormalMap")
nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
bsdf.inputs["Roughness"].default_value = 0.95

objinfo = {}
for objs in by_model.values():
    for ob in objs:
        vs = [v.co for v in ob.data.vertices]
        lo = [min(c[k] for c in vs) for k in range(3)]
        hi = [max(c[k] for c in vs) for k in range(3)]
        objinfo[ob.name] = [round((lo[k] + hi[k]) / 2, 4) for k in range(3)] + [round(hi[k] - lo[k], 4) for k in range(3)]
with open(os.path.join(OUT, "objects_bbox.json"), "w") as fh:
    json.dump(objinfo, fh)
for k, v in PIVOTS.items():
    print("PIVOT", k, tuple(round(c, 3) for c in v))

allv_all = []
total = 0
for model, objs in by_model.items():
    tri = 0
    for ob in objs:
        ob.data.calc_loop_triangles()
        tri += len(ob.data.loop_triangles)
    total += tri
    allv = [v.co for ob in objs for v in ob.data.vertices]
    allv_all += allv
    lo = Vector(tuple(min(c[k] for c in allv) for k in range(3)))
    hi = Vector(tuple(max(c[k] for c in allv) for k in range(3)))
    print("MODEL", model, "OBJECTS", len(objs), "TRIS", tri, "BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
    if model == "PreviewHeld":
        continue
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
print("TOTAL_TRIS", total)

scn = bpy.context.scene
scn.render.engine = 'CYCLES'
scn.cycles.samples = 48
scn.cycles.device = 'CPU'
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", 'SUN'))
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(50), math.radians(-20), math.radians(-30))
scn.collection.objects.link(sun)
scn.render.film_transparent = False
scn.view_settings.view_transform = 'Standard'
scn.world = scn.world or bpy.data.worlds.new("W")
scn.world.use_nodes = True
bg = next(n for n in scn.world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.55, 0.72, 0.9, 1)
bg.inputs["Strength"].default_value = 1.1
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
lo = Vector(tuple(min(c[k] for c in allv_all) for k in range(3)))
hi = Vector(tuple(max(c[k] for c in allv_all) for k in range(3)))
print("WHOLE BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
mid = (lo + hi) / 2
size = (hi - lo).length
VIEWS = [("front", Vector((0, 1, 0.12)), False), ("picture", Vector((0.45, 1, 0.12)), True), ("side", Vector((1, 0.1, 0.1)), False),
         ("back", Vector((-0.35, -1, 0.35)), False), ("face", Vector((0, 1, 0.05)), False), ("buttons", Vector((0.1, 1, 0.1)), False), ("scarf", Vector((0.2, 1, 0.25)), False)]
for vname, vdir, show_wink in VIEWS:
    scn.render.resolution_x, scn.render.resolution_y = 800, 800
    cam.data.lens = 50
    face = vname == "face"
    f = mid if not face else Vector((0, 0.3, 1.65))
    dist = size * 1.2 if not face else 2.6
    if vname == "scarf":
        f, dist = Vector((-0.05, 0.4, 1.0)), 1.3
    if vname == "buttons":
        f, dist = Vector((0, 0.45, 0.56)), 1.1
    cam.location = f + vdir.normalized() * dist
    cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)
