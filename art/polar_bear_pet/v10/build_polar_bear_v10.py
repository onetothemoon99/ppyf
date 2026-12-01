# Polar bear pet (หมีขั้วโลก, PetId PolarBear) 2026-11-28 — replaces the snow leopard (user). Plan: POLAR_BEAR_PET.md
# Built from art/snow_leopard_pet/build_snow_leopard.py with the SAME joints/proportions (shoulders, hips, neck, HoldL, basket, lantern)
#   so the Studio template, attachments and the PetAnimator basket-pick gesture carry over.
# Chibi biped: big round head, creamy white fur (no spots), small round ears, cream snout + big black nose,
#   brown bib apron (teal trim, trowel in the pocket), veggie basket on the right hip with a purple lantern under it,
#   right paw empty (no watering can, user 2026-11-28), left paw raised palm-up (crop goes on PIVOT HoldL), short round tail.
# Run:  blender.exe -b --factory-startup -P build_polar_bear.py -- <outdir>
# Units: 1 Blender unit = 1 stud (scale in Studio). Origin = ground under the feet. Faces Blender +Y (glTF -Z = Roblox forward). Up = +Z.
#   Character's right = +X (Roblox right = +X too).
# One GLB per moving part: PolarBearBody, Head, ArmL/R (upper arm), ForearmL/R, LegL/R (thigh), ShinL/R, Tail (11; elbows+knees 2026-11-28). PIVOT lines = joint points for the Motor6Ds.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Fur": (250, 247, 238), "FurGrey": (232, 226, 212), "Belly": (255, 253, 247), "Snout": (252, 244, 228), "EarIn": (240, 206, 196),
    "Pink": (246, 172, 182), "Nose": (40, 38, 46), "Eye": (88, 58, 44), "Pupil": (20, 14, 14), "Shine": (255, 255, 255), "Line": (60, 50, 52),
    "Mouth": (110, 46, 58), "Tongue": (240, 120, 140),
    "Spot": (78, 78, 88), "SpotMid": (150, 150, 160),
    "Apron": (234, 214, 176), "ApronDark": (200, 168, 124), "Trim": (84, 170, 168), "TrimOrange": (232, 136, 72), "Strap": (150, 98, 58), "Button": (222, 184, 96),
    "Wood": (150, 100, 60), "Steel": (160, 165, 178), "Paper": (238, 226, 196),
    "Basket": (196, 142, 78), "BasketDark": (142, 98, 52), "Carrot": (242, 132, 42), "Leaf": (112, 182, 82), "Cabbage": (160, 205, 110),
    "LanternMetal": (92, 82, 104), "LanternGlass": (182, 122, 242),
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

def sphn(mat, scale, loc, normal, seg=16, rings=10):
    """Ellipsoid whose local Z points along `normal` (for flat things stuck on a surface)."""
    q = Vector(normal).normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4()
    M = Matrix.Translation(Vector(loc)) @ q @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=M)
    smooth(r["verts"])

def frame(t, normal):
    a = t.cross(normal)
    if a.length < 1e-5:
        a = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
    a.normalize()
    return a, a.cross(t).normalized()

def tube(mat, pts, radii, seg=14, caps=True, normal=(1, 0, 0), flat=1.0):
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a, b = frame(t, nv)
        w = radii[i]
        th = max(w * flat, 0.006) if flat < 1 else w
        rings.append([bm.verts.new(p + a * (math.cos(2 * math.pi * k / seg) * w) + b * (math.sin(2 * math.pi * k / seg) * th)) for k in range(seg)])
    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    if caps:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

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

def ell_dir(az, el):
    """az 0 = front (+Y), +90 = right (+X); el up from the horizon (degrees)."""
    a, e = math.radians(az), math.radians(el)
    return Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))

def surf(C, R, az, el, k=1.0):
    u = ell_dir(az, el)
    p = Vector((R.x * u.x, R.y * u.y, R.z * u.z))
    n = Vector((p.x / R.x ** 2, p.y / R.y ** 2, p.z / R.z ** 2)).normalized()
    return C + p * k, n

def rosette(C, R, az, el, size, k=1.0):
    """Snow-leopard rosette: dark broken ring (3-4 blobs) round a grey centre, lying on the ellipsoid."""
    p, n = surf(C, R, az, el, k)
    a, b = frame(n, Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0)))
    sphn("SpotMid", (size * 0.62, size * 0.55, 0.008), p, n, seg=12, rings=6)
    start = RNG.uniform(0, 360)
    gap = RNG.uniform(50, 90)                         # open "C" ring like real rosettes
    arc = [p + (a * math.cos(math.radians(start + d)) + b * math.sin(math.radians(start + d))) * size * 0.78 * (1 + 0.12 * math.sin(math.radians(3 * d)))
           for d in range(0, int(360 - gap) + 1, 20)]
    tube("Spot", arc, size * 0.2, seg=8, normal=n, flat=0.25)

def dot(C, R, az, el, size, k=1.0):
    p, n = surf(C, R, az, el, k)
    sphn("Spot", (size, size * 0.85, 0.01), p, n, seg=10, rings=6)

RNG = random.Random(27)
PIVOTS = {}

# ------------------------------------------------------------------ body: torso, apron, basket, lantern
# 2026-11-28 round 3: closer to ref_concept.webp (user "ขอประมาณรูปนี้"): cream apron with a teal + orange folk band, fluffy tufts, open smile
MODEL = "PolarBearBody"
TC = Vector((0, 0, 0.98))
TR = Vector((0.47, 0.41, 0.51))                                  # a bit rounder than the leopard (bear)
# NOTE 2026-11-29 user "อ้วนขึ้นอีกนิด": done in Studio only (Torso/Belly/Strap x1.12 wide+deep, x1.04 tall; thighs x1.08; basket+lantern +0.068 studs out).
#   If the body is re-exported, use TR = (0.526, 0.459, 0.53), the same scale on the belly, and BK.x + 0.057.
# v10 2026-11-30 user "ไม่น่ารัก ตัวอ้วนขึ้น": pear-shaped chubby body — upper torso + a big round belly that hides the thighs
#   (legs look short and stubby), no neck ring (head sits on the shoulders). ALL joint pivots unchanged except Basket.
TR = Vector((0.5, 0.45, 0.5))
sph("Fur", tuple(TR), TC, seg=28, rings=18)
BC = Vector((0, 0.04, 0.74))
BR = Vector((0.62, 0.56, 0.47))                                  # big round belly (bottom z 0.27)
sph("Fur", tuple(BR), BC, seg=32, rings=20)
sph("Belly", (0.42, 0.4, 0.38), BC + Vector((0, 0.2, 0.03)), seg=28, rings=16)   # cream tummy patch (only its front cap pokes out)

def tuft(C, R, az, el, length, k=0.98, bend=(0, 0, 0)):
    """Fluffy fur tuft: a short curved cone sticking out of an ellipsoid."""
    p, n = surf(C, R, az, el, k)
    d = (n * length + Vector(bend)).normalized()
    # soft rounded puff (round 3 cones looked like horns)
    sphn("Fur", (0.06, 0.055, length * 0.55), p + d * (length * 0.3), d, seg=12, rings=8)

# fluffy chest ruff above the bib and on the sides
# (v10: chest ruff removed — smooth round shape)

# apron: a shell over the front of the torso, solidified
def shell(mat, C, R, az0, az1, el0, el1, k, na=14, ne=10, thick=0.035):
    bm = target(mat)
    grid = [[bm.verts.new(surf(C, R, az0 + (az1 - az0) * i / (na - 1), el0 + (el1 - el0) * j / (ne - 1), k)[0])
             for j in range(ne)] for i in range(na)]
    fs = []
    for i in range(na - 1):
        for j in range(ne - 1):
            f = bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
            f.smooth = True
            fs.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    bmesh.ops.solidify(bm, geom=fs, thickness=thick)
    return grid

def folk_band(az0, az1, el, k, step):
    """Orange diamonds + little gold dots on a teal band (the embroidered pattern in the picture)."""
    i = 0
    for az in range(az0, az1 + 1, step):
        p, n = surf(TC, TR, az, el, k)
        if i % 2 == 0:
            sphn("TrimOrange", (0.028, 0.028, 0.012), p, n, seg=4, rings=3)
        else:
            sphn("Button", (0.014, 0.014, 0.01), p, n, seg=6, rings=4)
        i += 1

# (2026-11-28 user: "ไม่ต้องใส่เอี้ยม" — apron, its straps, bow, pocket, trowel and pattern bands removed in v7)

# veggie basket on the right hip (carrots, cabbage, a seed packet), satchel strap over the back to the left shoulder
BK = Vector((0.82, -0.08, 0.82))                                  # v10: pushed out past the fat belly (was 0.6 / Studio 0.657)
cyl("Basket", 0.17, 0.22, 0.3, BK, seg=18)
for dz in (-0.1, 0.0, 0.1):
    r = 0.17 + 0.05 * (dz + 0.15) / 0.3
    tube("BasketDark", [BK + Vector((math.cos(math.radians(a)) * (r + 0.008), math.sin(math.radians(a)) * (r + 0.008), dz)) for a in range(0, 361, 20)], 0.014, seg=5, caps=False)
tube("BasketDark", [BK + Vector((math.cos(math.radians(a)) * 0.225, math.sin(math.radians(a)) * 0.225, 0.15)) for a in range(0, 361, 15)], 0.03, seg=6, caps=False)
# (v7: no baked carrots/cabbage — Studio fills the basket with the crop being planted, Planter fillBasket)
SP = BK + Vector((-0.08, 0.06, 0.26))                             # seed packet sticking up
bmesh.ops.create_cube(target("Paper"), size=1.0, matrix=xf(SP, (8, 0, -10), (0.14, 0.02, 0.2)))
strap = bez([BK + Vector((-0.05, -0.12, 0.15)), Vector((0.35, -0.42, 1.25)), Vector((-0.1, -0.4, 1.45)), Vector((-0.36, -0.05, 1.38))], 12)
tube("Strap", strap, 0.04, seg=8, flat=0.35, normal=(0, 0, 1))
# purple lantern hanging under the basket
hook = BK + Vector((0.08, 0.12, -0.15))
LN = hook + Vector((0.02, 0.04, -0.3))
tube("LanternMetal", [hook, LN + Vector((0, 0, 0.16))], 0.012, seg=5)
cyl("LanternMetal", 0.075, 0.02, 0.06, LN + Vector((0, 0, 0.13)), seg=10)
cyl("LanternGlass", 0.06, 0.06, 0.17, LN, seg=12)
for a in range(45, 360, 90):
    d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * 0.062
    tube("LanternMetal", [LN + d + Vector((0, 0, -0.09)), LN + d + Vector((0, 0, 0.1))], 0.01, seg=4)
cyl("LanternMetal", 0.07, 0.07, 0.03, LN + Vector((0, 0, -0.1)), seg=10)
PIVOTS["Lantern"] = LN
PIVOTS["Basket"] = BK

# ------------------------------------------------------------------ head
MODEL = "PolarBearHead"
NECK = TC + Vector((0, 0, 0.42))
PIVOTS["Neck"] = NECK
HC = Vector((0, 0.04, 1.86))
HR = Vector((0.64, 0.56, 0.53))                                  # round bear head (v10 a bit bigger)
sph("Fur", tuple(HR), HC, seg=28, rings=18)
# (2026-11-29 user: cheek bulges removed in v8 — they stuck out of the head like lumps)
    # (2026-11-28 user: no cheek tufts either — removed in v6)
# (2026-11-28 user: no tuft on top of the head — removed in v5)
# bear snout: small cream muzzle, black nose, open smile with a pink tongue
# v10: smaller low muzzle, small button nose, closed "ω" smile (no open mouth / philtrum stick), bigger lower eyes, smaller ears
MZ = HC + Vector((0, 0.46, -0.2))
MR = Vector((0.18, 0.13, 0.12))
sph("Snout", tuple(MR), MZ, seg=22, rings=14)
NS = MZ + Vector((0, 0.12, 0.05))
sph("Nose", (0.07, 0.045, 0.045), NS, seg=16, rings=10)
sph("Shine", (0.02, 0.01, 0.01), NS + Vector((0.02, 0.035, 0.025)), seg=8, rings=4)
w_pts = []
for t in range(-12, 13):                                          # ω: two little arcs under the nose
    az = t * 2.6
    el = -6 - 16 * math.sin(math.pi * abs(t) / 12)
    w_pts.append(surf(MZ, MR, az, el, 1.01)[0])
tube("Line", w_pts, 0.009, seg=6)
# big shiny eyes (lower + bigger = baby face)
for sx in (1, -1):
    p, n = surf(HC, HR, sx * 25, 2, 0.985)
    sphn("Eye", (0.13, 0.15, 0.05), p, n, seg=20, rings=12)
    sphn("Pupil", (0.095, 0.115, 0.04), p + n * 0.02, n, seg=18, rings=10)
    sphn("Shine", (0.045, 0.05, 0.02), p + n * 0.045 + Vector((sx * 0.025, 0, 0.055)), n, seg=10, rings=6)
    sphn("Shine", (0.02, 0.02, 0.012), p + n * 0.045 + Vector((-sx * 0.035, 0, -0.06)), n, seg=8, rings=4)
    q, qn = surf(HC, HR, sx * 44, -18, 0.99)                      # pink blush (flat, no bulge)
    sphn("Pink", (0.085, 0.05, 0.015), q, qn, seg=12, rings=6)
# ears: small round, on top of the head, pink inside
for sx in (1, -1):
    p, n = surf(HC, HR, sx * 44, 55, 0.95)
    E = p + n * 0.04
    fn = Vector((sx * 0.2, 1, 0.15))
    sphn("Fur", (0.12, 0.12, 0.065), E, fn, seg=16, rings=10)
    sphn("EarIn", (0.075, 0.075, 0.03), E + fn.normalized() * 0.04, fn, seg=12, rings=8)

# ------------------------------------------------------------------ arms: upper arm (pivot = shoulder) + forearm (pivot = elbow)
# 2026-11-28 user: "ทำกระดูกแขนและขา" → arms and legs split at the elbow / knee (own GLB each, Motor6D in Studio).
#   Round balls on every joint so the fur stays smooth when it bends.
SH = {1: TC + Vector((0.36, 0.02, 0.3)), -1: TC + Vector((-0.36, 0.02, 0.3))}
def upper_arm(sx, el):
    s = SH[sx]
    tube("Fur", bez([s - Vector((sx * 0.1, 0, 0.02)), s, el], 8), [0.18, 0.2, 0.2, 0.195, 0.19, 0.185, 0.18, 0.175], seg=18)   # v10 chubbier
    sph("Fur", (0.22, 0.21, 0.22), s + Vector((sx * 0.02, 0, 0)), seg=18, rings=12)
def forearm(el, pw):
    sph("Fur", 0.175, el, seg=16, rings=10)                       # elbow ball
    tube("Fur", lerp(el, pw, 6), [0.175, 0.172, 0.17, 0.168, 0.165, 0.165], seg=18)
def paw(pw):
    sph("Fur", (0.17, 0.17, 0.155), pw, seg=16, rings=10)          # round mitten paw
    sph("Pink", (0.075, 0.035, 0.06), pw + Vector((0, 0.145, -0.03)), seg=12, rings=8)     # pink palm pad (v10, was black)

# right arm (+X): forward and down, paw empty (it reaches into the basket when planting — PetAnimator PickGesture)
EL = SH[1] + Vector((0.14, 0.12, -0.24))
PW = SH[1] + Vector((0.12, 0.36, -0.34))
MODEL = "PolarBearArmR"
PIVOTS["ShoulderR"] = SH[1]
upper_arm(1, EL)
MODEL = "PolarBearForearmR"
PIVOTS["ElbowR"] = EL
forearm(EL, PW)
paw(PW)
PIVOTS["PawR"] = PW

# left arm (-X): 2026-11-29 user "ปรับแขนทีวงให้เหมือนกับอีกอันหนึ่ง" → mirror of the right arm (hanging forward-down, round paw, black pad)
#   and "กำไว้ในอุ้งมือ": PIVOT HoldL = front of the paw; Studio grips a small crop there (Planter holdCrop, attrs HoldCropSize/HoldCropCenter)
EL = SH[-1] + Vector((-0.14, 0.12, -0.24))
PW = SH[-1] + Vector((-0.12, 0.36, -0.34))
MODEL = "PolarBearArmL"
PIVOTS["ShoulderL"] = SH[-1]
upper_arm(-1, EL)
MODEL = "PolarBearForearmL"
PIVOTS["ElbowL"] = EL
forearm(EL, PW)
paw(PW)
HOLD = PW + Vector((0, 0.15, 0.0))
PIVOTS["HoldL"] = HOLD
MODEL = "PreviewHeld"
sph("Carrot", 0.07, HOLD, seg=14, rings=8)
sph("Leaf", (0.04, 0.04, 0.02), HOLD + Vector((0, 0, 0.07)), seg=8, rings=6)

# ------------------------------------------------------------------ legs: thigh (pivot = hip) + shin/foot (pivot = knee)
for side, sx in (("L", -1), ("R", 1)):
    hip = Vector((sx * 0.22, 0.0, 0.62))
    knee = Vector((sx * 0.23, 0.03, 0.4))
    ank = Vector((sx * 0.24, 0.02, 0.16))
    MODEL = "PolarBearLeg" + side
    PIVOTS["Hip" + side] = hip
    sph("Fur", (0.24, 0.26, 0.26), hip + Vector((0, 0, -0.06)), seg=16, rings=10)    # v10 chubby thigh (mostly inside the belly)
    tube("Fur", lerp(hip, knee, 5), [0.23, 0.225, 0.22, 0.215, 0.21], seg=18)
    MODEL = "PolarBearShin" + side
    PIVOTS["Knee" + side] = knee
    sph("Fur", 0.205, knee, seg=16, rings=10)                     # knee ball
    tube("Fur", lerp(knee, ank, 5), [0.2, 0.195, 0.19, 0.185, 0.18], seg=18)
    sph("Fur", (0.2, 0.27, 0.13), Vector((sx * 0.25, 0.1, 0.11)), seg=18, rings=12)       # big round bear foot
    for dx in (-0.08, 0.0, 0.08):
        sph("Fur", (0.055, 0.055, 0.05), Vector((sx * 0.25 + dx, 0.34, 0.09)), seg=10, rings=6)
    # pink toe beans on the sole (seen when the foot lifts)
    sph("Pink", (0.09, 0.11, 0.02), Vector((sx * 0.25, 0.06, -0.005)), seg=12, rings=6)
    for dx in (-0.08, 0.0, 0.08):
        sph("Pink", (0.03, 0.03, 0.015), Vector((sx * 0.25 + dx, 0.27, 0.0)), seg=8, rings=4)

# ------------------------------------------------------------------ tail (pivot = base): short round bear tail
MODEL = "PolarBearTail"
TB = TC + Vector((0, -0.34, -0.36))
PIVOTS["Tail"] = TB
TT = TB + Vector((0, -0.2, 0.0))                                 # v10: ball moved out of the fatter belly (pivot unchanged)
tube("Fur", [TB, TT], 0.08, seg=10)
sph("Fur", (0.13, 0.12, 0.12), TT, seg=14, rings=10)

# ------------------------------------------------------------------ build + export
by_model = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    by_model.setdefault(model, []).append(ob)

import json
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
scn.render.engine = 'BLENDER_WORKBENCH'
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
scn.display.shading.show_cavity = True
scn.render.film_transparent = False
scn.view_settings.view_transform = 'Standard'                    # AgX made the white fur look grey in the previews
scn.world = scn.world or bpy.data.worlds.new("W")
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
lo = Vector(tuple(min(c[k] for c in allv_all) for k in range(3)))
hi = Vector(tuple(max(c[k] for c in allv_all) for k in range(3)))
print("WHOLE BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
mid = (lo + hi) / 2
size = (hi - lo).length
VIEWS = [("front", Vector((0, 1, 0.12))), ("picture", Vector((-0.45, 1, 0.18))), ("side", Vector((1, 0.1, 0.1))),
         ("back", Vector((0.35, -1, 0.35))), ("face", Vector((0, 1, 0.05)))]
for vname, vdir in VIEWS:
    scn.render.resolution_x, scn.render.resolution_y = 800, 800
    cam.data.lens = 50
    f = mid if vname != "face" else Vector((0, 0.3, 1.8))
    dist = size * 1.25 if vname != "face" else 2.6
    cam.location = f + vdir.normalized() * dist
    cam.rotation_euler = (f - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)
