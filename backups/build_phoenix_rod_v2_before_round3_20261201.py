# Phoenix fishing rod v2 (เบ็ดฟีนิกซ์) — remodel to match the user's poster ref (2026-12-01, plan PHOENIX_ROD_V2.md).
# v1 = build_phoenix_rod.py (kept). Same frame as v1 so the Studio template/hold pose do not change:
#   1 Blender unit = 1 stud, rod STRAIGHT UP along +Z, hand (Roblox Handle) at the origin, tip (beak) at z ~5.9.
#   Sides = +-X, underside = -Y (reel), top = +Y.
# Bobber -> "feather lure": origin = water line, line ring on top at z ~0.72 (LineAttach y 0.7 in Studio).
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Run:  blender.exe -b --factory-startup -P build_phoenix_rod_v2.py -- <outdir>     (default outdir: ./v2)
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
    "PoleRed": (176, 18, 26), "Gold": (248, 198, 70), "GoldDark": (204, 140, 38), "GoldLight": (255, 226, 130),
    "Wrap": (246, 238, 222), "White": (255, 248, 236),
    "FeatherRed": (226, 40, 34), "FeatherOrange": (255, 128, 30), "FeatherYellow": (255, 214, 72),
    "Flame": (255, 236, 150), "Glow": (255, 92, 30), "Beak": (255, 214, 110),
    "Eye": (30, 18, 18), "EyeWhite": (255, 250, 240), "Ruby": (220, 18, 50),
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

def sph(mat, scale, loc, rot=(0, 0, 0), seg=14, rings=9, flat_shade=False):
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    r = bmesh.ops.create_uvsphere(target(mat), u_segments=seg, v_segments=rings, radius=1.0, matrix=xf(loc, rot, scale))
    if not flat_shade:
        smooth(r["verts"])

def gem(mat, scale, loc, rot=(0, 0, 0)):
    """Faceted diamond (4 sides, 2 points)."""
    sph(mat, scale, loc, rot, seg=4, rings=2, flat_shade=True)

def cyl(mat, r1, r2, depth, loc, rot=(0, 0, 0), seg=14):
    r = bmesh.ops.create_cone(target(mat), cap_ends=True, cap_tris=False, segments=seg, radius1=r1, radius2=max(r2, 0.0001),
                              depth=depth, matrix=xf(loc, rot))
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

def tube(mat, pts, radii, seg=10, closed=False, caps=True, normal=(0, 0, 1), flat=1.0, normals=None):
    """Sweep an ellipse along a polyline. radii = width per point; flat = thickness / width (1 = round).
    normals = optional per-point normal (thickness goes along it)."""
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
        if normals:
            b0 = Vector(normals[i]).normalized()
            a = t.cross(b0).normalized()
            b = a.cross(t).normalized()
        else:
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

def feather(mat, p0, p1, p2, width, normal, n=9, flat=0.22, curl=None):
    """Flame-shaped feather: thin at the base, widest at ~40%, pointed tip; optional curl = extra end offset."""
    pts = bez(p0, p1, p2, n)
    width *= 1.35
    if curl:
        c = Vector(curl)
        for i in range(len(pts)):
            u = i / (len(pts) - 1)
            pts[i] = pts[i] + c * max(0.0, (u - 0.6) / 0.4) ** 2
    m = len(pts)
    prof = []
    for i in range(m):
        u = i / (m - 1)
        prof.append(width * max(0.08, math.sin(math.pi * min(1.0, u * 1.25) ** 0.8) * (1 - 0.85 * u)))
    prof[-1] = 0.004
    tube(mat, pts, prof, seg=8, normal=normal, flat=flat)

def ring(mat, z, r, thick, center=(0, 0), seg=16):
    pts = [(center[0] + r * math.cos(2 * math.pi * k / seg), center[1] + r * math.sin(2 * math.pi * k / seg), z) for k in range(seg)]
    tube(mat, pts, thick, seg=6, closed=True, caps=False)

def helix(mat, z0, z1, r0, r1, turns, thick, phase=0.0, n=60):
    pts = []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        r = r0 + (r1 - r0) * u
        pts.append((r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * u))
    tube(mat, pts, thick, seg=6)

def wing_profile(w, m):
    # broad leaf / flame blade: widest ~45%, rounded base, pointed tip (v1 was a thin flame -> looked spiky)
    prof = [w * max(0.12, math.sin(math.pi * (i / (m - 1)) ** 0.85) ** 0.75) for i in range(m)]
    prof[-1] = 0.004
    return prof

def wing_feather(body, tip, p0, p1, p2, w, curl=None, shaft=True, flat=0.22, n=10, normal=(0, 1, 0)):
    """Two-tone feather (body colour, flame tip) with a gold shaft on both faces."""
    pts = bez(p0, p1, p2, n)
    if curl:                                              # soft bend of the last third only (no thin whisker tip)
        c = Vector(curl)
        for i in range(len(pts)):
            u = i / (len(pts) - 1)
            pts[i] = pts[i] + c * max(0.0, (u - 0.6) / 0.4) ** 2
    m = len(pts)
    prof = wing_profile(w, m)
    cut, tip0 = int(m * 0.62), int(m * 0.46)
    bp = prof[:cut + 1]; bp[-1] = max(0.006, bp[-1] * 0.35)
    tube(body, pts[:cut + 1], bp, seg=6, normal=normal, flat=flat)
    tp = [r * 0.97 for r in prof[tip0:]]; tp[0] = max(0.006, tp[0] * 0.5)
    tube(tip, pts[tip0:], tp, seg=6, normal=normal, flat=flat * 1.08)
    if shaft:
        nv = Vector(normal).normalized()
        for side in (1, -1):
            sp, sr = [], []
            for i in range(1, int(m * 0.8)):
                t = (pts[min(i + 1, m - 1)] - pts[i - 1]).normalized()
                a = t.cross(nv).normalized()
                b = a.cross(t).normalized()
                th = max(prof[i] * flat * (1.08 if i >= tip0 else 1.0), 0.006)
                sp.append(pts[i] + b * side * (th + 0.002))
                sr.append(0.0065 * (1 - 0.6 * i / m) * (w / 0.12) ** 0.5)
            tube("Gold", sp, sr, seg=3)

def swirl(mat, center, axis_u, axis_v, r0, turns, thick, n=18):
    """Flat gold filigree spiral in the plane (axis_u, axis_v)."""
    u, v = Vector(axis_u).normalized(), Vector(axis_v).normalized()
    pts = []
    for i in range(n):
        k = i / (n - 1)
        a = 2 * math.pi * turns * k
        r = r0 * (1 - 0.75 * k)
        pts.append(Vector(center) + u * (r * math.cos(a)) + v * (r * math.sin(a)))
    tube(mat, pts, [thick * (1 - 0.5 * i / (n - 1)) for i in range(n)], seg=5)

# =================================================================== 1) PhoenixRod
MODEL = "PhoenixRod"
POLE_R = lambda z: 0.07 + (0.03 - 0.07) * (z - 1.0) / (5.45 - 1.0)

# ---- butt: gold knob + ruby + long flame tail (torch). Bent toward +Y (top) so it does not hit the leg.
sph("Gold", (0.125, 0.125, 0.1), (0, 0, -0.5))
cyl("GoldDark", 0.14, 0.13, 0.06, (0, 0, -0.42), seg=16)
gem("Ruby", (0.05, 0.05, 0.075), (0, 0, -0.6))
TAIL0 = Vector((0, 0.02, -0.56))
for sx, col, tip, L, w in ((0.0, "FeatherRed", "FeatherOrange", 1.15, 0.17),
                           (0.3, "FeatherRed", "FeatherYellow", 0.98, 0.15), (-0.3, "FeatherRed", "FeatherYellow", 0.98, 0.15),
                           (0.55, "FeatherOrange", "FeatherYellow", 0.78, 0.13), (-0.55, "FeatherOrange", "FeatherYellow", 0.78, 0.13),
                           (0.15, "FeatherOrange", "Flame", 0.62, 0.11), (-0.15, "FeatherOrange", "Flame", 0.62, 0.11)):
    d = Vector((sx, 0.55, -1.0)).normalized()
    wing_feather(col, tip, TAIL0, TAIL0 + d * L * 0.5 + Vector((sx * 0.12, -0.08, 0)), TAIL0 + d * L, w,
                 curl=(sx * 0.15, 0.12, 0.04), normal=(0, 0.85, 0.5), shaft=(col == "FeatherRed"))
feather("Flame", TAIL0 + Vector((0, 0.04, -0.05)), TAIL0 + Vector((0, 0.25, -0.35)), TAIL0 + Vector((0, 0.36, -0.62)), 0.05, normal=(1, 0, 0), flat=0.4)

# ---- grip: cream/white wrap + gold criss-cross bands + gold collars + ruby diamonds in gold frames
cyl("Wrap", 0.118, 0.108, 0.98, (0, 0, 0.07), seg=18)
helix("Gold", -0.38, 0.52, 0.116, 0.107, 3, 0.011)
helix("Gold", -0.38, 0.52, 0.116, 0.107, -3, 0.011, phase=math.pi)
for z in (-0.36, 0.5):
    cyl("Gold", 0.128, 0.128, 0.045, (0, 0, z), seg=18)
cyl("GoldDark", 0.13, 0.13, 0.05, (0, 0, 0.58), seg=16)
cyl("Gold", 0.125, 0.09, 0.12, (0, 0, 0.66), seg=16)
for s in (1, -1):
    gem("GoldDark", (0.03, 0.075, 0.12), (s * 0.112, 0, 0.36))
    gem("Ruby", (0.04, 0.055, 0.09), (s * 0.122, 0, 0.36))

# ---- reel (underside -Y): bigger (x1.5), thick gold rim, glowing red-orange centre with a gold phoenix in relief,
#      gold feather winglets on the rim.
REEL = Vector((0, -0.3, 0.86))
RR = 0.24
cyl("GoldDark", 0.04, 0.04, 0.22, (0, -0.14, 0.86), rot=(90, 0, 0), seg=8)        # stem
cyl("Gold", RR - 0.01, RR - 0.01, 0.15, REEL, rot=(0, 90, 0), seg=24)             # drum
cyl("PoleRed", RR, RR, 0.03, REEL + Vector((0.085, 0, 0)), rot=(0, 90, 0), seg=24)
cyl("PoleRed", RR, RR, 0.03, REEL + Vector((-0.085, 0, 0)), rot=(0, 90, 0), seg=24)
PLATE_FACE = 0.085 + 0.015
RS = 1.4                                                                           # relief scale vs v1
def P(s, d, h, lift=0.008):
    return REEL + Vector((s * (PLATE_FACE + lift), d * RS, h * RS))
for s in (1, -1):
    cyl("Glow", 0.165, 0.165, 0.012, REEL + Vector((s * (PLATE_FACE + 0.002), 0, 0)), rot=(0, 90, 0), seg=24)   # glowing disc
    rim = [REEL + Vector((s * (PLATE_FACE + 0.004), RR * math.cos(2 * math.pi * i / 32), RR * math.sin(2 * math.pi * i / 32))) for i in range(32)]
    tube("Gold", rim, 0.028, seg=6, closed=True, caps=False, normal=(1, 0, 0), flat=0.75)                         # thick gold rim
    inner = [REEL + Vector((s * (PLATE_FACE + 0.006), 0.172 * math.cos(2 * math.pi * i / 28), 0.172 * math.sin(2 * math.pi * i / 28))) for i in range(28)]
    tube("GoldDark", inner, 0.009, seg=5, closed=True, caps=False)
    for i in range(16):                                                                                              # rivets on the rim
        a = 2 * math.pi * i / 16
        sph("GoldLight", 0.013, REEL + Vector((s * (PLATE_FACE + 0.03), RR * math.cos(a), RR * math.sin(a))), seg=6, rings=4)
    # gold phoenix relief (same layout as v1, x1.4)
    cyl("Ruby", 0.04, 0.032, 0.03, REEL + Vector((s * (PLATE_FACE + 0.012), 0, 0)), rot=(0, 90, 0), seg=10)
    sph("Gold", (0.014, 0.036 * RS, 0.036 * RS), P(s, 0, 0.085))
    cyl("GoldDark", 0.015 * RS, 0.0, 0.045 * RS, P(s, 0, 0.138), seg=6)
    sph("Ruby", (0.008, 0.012, 0.012), P(s, 0.014, 0.092, 0.018), seg=6, rings=4)
    feather("Gold", P(s, 0, 0.055), P(s, 0, 0.04), P(s, 0, 0.03), 0.03 * RS, normal=(1, 0, 0), n=4, flat=0.4)
    for dd, L in ((-0.012, 0.06), (0.012, 0.045)):
        feather("Gold", P(s, dd, 0.1), P(s, dd - 0.02, 0.125), P(s, dd - 0.045, 0.1 + L), 0.014 * RS, normal=(1, 0, 0), n=6, flat=0.4)
    for w in (1, -1):
        for k, (th, L, w0, mat) in enumerate(((22, 0.105, 0.024, "Gold"), (45, 0.115, 0.027, "Gold"), (70, 0.115, 0.027, "GoldLight"), (98, 0.105, 0.024, "Gold"))):
            a = math.radians(th)
            start = (w * 0.03, 0.025 - 0.01 * k)
            end = (w * L * math.sin(a), L * math.cos(a))
            ctrl = ((start[0] + end[0]) * 0.5 + w * 0.01, (start[1] + end[1]) * 0.5 - 0.018)
            feather(mat, P(s, *start), P(s, *ctrl), P(s, *end), w0 * RS, normal=(1, 0, 0), n=8, flat=0.4)
        for th, L in ((150, 0.105), (170, 0.11)):
            a = math.radians(th)
            feather("GoldDark", P(s, w * 0.01, -0.035), P(s, w * 0.045, -0.065), P(s, w * L * math.sin(a), L * math.cos(a)), 0.022 * RS,
                    normal=(1, 0, 0), n=7, flat=0.4)
# gold feather winglets on the rim (fan toward the handle, in the disc plane, both sides of the drum)
for s in (1, -1):
    for k, (ang, L, mat, tip) in enumerate(((200, 0.26, "Gold", "FeatherOrange"), (225, 0.3, "Gold", "FeatherYellow"),
                                             (250, 0.26, "GoldLight", "FeatherOrange"), (275, 0.2, "Gold", "FeatherYellow"))):
        a = math.radians(ang)
        dvec = Vector((0, math.cos(a), math.sin(a)))
        p0 = REEL + Vector((s * 0.05, 0, 0)) + dvec * (RR - 0.03)
        wing_feather(mat, tip, p0, p0 + dvec * L * 0.5 + Vector((s * 0.03, 0, 0.03)), p0 + dvec * L + Vector((s * 0.05, 0.0, 0.08)), 0.09,
                     normal=(1, 0, 0), shaft=False, flat=0.3, n=8)
# crank (+X side): gold arm with a feather vane, ruby knob
tube("GoldDark", [REEL + Vector((0.12, 0, 0)), REEL + Vector((0.17, -0.1, 0.07)), REEL + Vector((0.18, -0.2, 0.12))], 0.018, seg=6)
feather("Gold", REEL + Vector((0.135, -0.02, 0.0)), REEL + Vector((0.18, -0.09, 0.1)), REEL + Vector((0.185, -0.19, 0.15)), 0.035,
        normal=(1, 0, 0), n=7, flat=0.3)
KNOB = REEL + Vector((0.19, -0.23, 0.14))
sph("Gold", (0.04, 0.04, 0.03), KNOB + Vector((0, 0, -0.02)))
gem("Ruby", (0.04, 0.04, 0.055), KNOB + Vector((0, 0, 0.02)))

# ---- pole: deep glossy red, tapering, gold collars; gold FLAT ribbon wrapping loosely with 2 loops
POLE0, POLE1 = 0.72, 5.45
# many rings (not a 2-ring cylinder) so the bend pass below can curve it
_pz = [POLE0 + (POLE1 - POLE0) * i / 48 for i in range(49)]
tube("PoleRed", [(0, 0, z) for z in _pz], [POLE_R(max(z, 1.0)) for z in _pz], seg=16, normal=(1, 0, 0))
COLLARS = (2.1, 3.25, 4.35, 5.05)
for z in COLLARS:
    r = POLE_R(z)
    cyl("Gold", r + 0.024, r + 0.024, 0.075, (0, 0, z), seg=14)
    cyl("GoldDark", r + 0.03, r + 0.03, 0.018, (0, 0, z), seg=14)

def ribbon(z0, z1, turns, width, phase=0.0, loops=(), n=100):
    """Flat gold ribbon lying on the pole surface; loops = [(u, bulge)] where it arcs away from the pole."""
    pts, nrm, rad = [], [], []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        z = z0 + (z1 - z0) * u
        r = POLE_R(max(z, 1.0)) + 0.012
        for lu, lb in loops:
            r += lb * math.exp(-((u - lu) / 0.035) ** 2)
        c, s_ = math.cos(a), math.sin(a)
        pts.append((r * c, r * s_, z))
        nrm.append((c, s_, 0))
        rad.append(width * (0.55 if i in (0, n - 1) else 1.0))
    tube("Gold", pts, rad, seg=4, normals=nrm, flat=0.14)
ribbon(1.85, 5.0, 4.2, 0.03, phase=0.6, loops=((0.22, 0.14), (0.58, 0.11), (0.86, 0.07)))
ribbon(2.2, 4.6, 2.6, 0.016, phase=3.4, loops=((0.4, 0.09),))                     # thinner second ribbon

# flame feather tufts sprouting from the collars (alternating sides, smaller toward the tip)
# 2026-12-01 (user: "more feathers on the rod like the ref"): 6 tufts instead of 3, alternating sides, plus a small
#   counter-feather on the other side of each tuft so the shaft looks wrapped in feathers.
TUFTS = ((2.1, 1.1, 1), (2.68, 0.9, -1), (3.25, 0.95, 1), (3.8, 0.78, -1), (4.35, 0.72, 1), (4.85, 0.58, -1))
for z, size, side in TUFTS:
    base = Vector((-side * POLE_R(z) * 0.8, 0.03, z))
    for ang, L, col, tip, w in ((40, 0.3, "FeatherRed", "FeatherOrange", 0.06), (65, 0.24, "FeatherOrange", "FeatherYellow", 0.05)):
        a = math.radians(ang)
        d = Vector((-side * math.cos(a), 0.3, -math.sin(a))).normalized()
        L *= size
        wing_feather(col, tip, base, base + d * L * 0.5 + Vector((0, 0.03, 0.03)), base + d * L + Vector((0, 0.05, 0.03)), w * size * 1.5,
                     curl=(0, 0.03, 0.04), normal=(0, 1, 0), shaft=False, n=7)
    if z not in COLLARS:                                                              # gold band where a tuft has no collar
        cyl("Gold", POLE_R(z) + 0.02, POLE_R(z) + 0.02, 0.05, (0, 0, z), seg=14)
for k, (z, size, side) in enumerate(TUFTS):
    base = Vector((side * POLE_R(z) * 0.8, 0.03, z))
    for j, (ang, L, col, tip, w) in enumerate(((-10, 0.5, "FeatherRed", "FeatherOrange", 0.075), (12, 0.44, "FeatherOrange", "FeatherYellow", 0.065),
                                               (-32, 0.38, "FeatherRed", "FeatherYellow", 0.06), (32, 0.32, "FeatherOrange", "Flame", 0.05),
                                               (-52, 0.26, "FeatherYellow", "Flame", 0.045))):
        a = math.radians(ang + 35)
        d = Vector((side * math.cos(a), 0.25, -math.sin(a) * 0.9)).normalized()
        L *= size
        wing_feather(col, tip, base, base + d * L * 0.5 + Vector((0, 0.04, 0.05)), base + d * L + Vector((0, 0.06, 0.05)), w * size * 1.5,
                     curl=(0, 0.04, 0.05), normal=(0, 1, 0), shaft=(j < 2), n=8)
    sph("Ruby", 0.022, base + Vector((side * 0.02, 0.03, 0.0)), seg=8, rings=6)

# line guides on top (+Y), clear of the mid bird
for z in (2.45, 3.6, 4.7, 5.25):
    r = POLE_R(z)
    cyl("GoldDark", 0.01, 0.01, 0.07, (0, r + 0.03, z), rot=(90, 0, 0), seg=6)
    pts = [(0.03 * math.cos(2 * math.pi * k / 12), r + 0.08, z + 0.03 * math.sin(2 * math.pi * k / 12)) for k in range(12)]
    tube("Gold", pts, 0.008, seg=5, closed=True, caps=False)

# ---- mid phoenix (fore-grip, above the reel): white-gold eagle head looking up the rod, red+gold collar,
#      ruby on the chest, gold filigree, red/orange/gold wings sweeping UP and out (not flat like v1).
COLL = 1.12
ring("Gold", COLL - 0.04, POLE_R(1.0) + 0.04, 0.022)
cyl("PoleRed", POLE_R(1.0) + 0.045, POLE_R(1.0) + 0.04, 0.07, (0, 0, COLL + 0.02), seg=16)
ring("Gold", COLL + 0.07, POLE_R(1.0) + 0.04, 0.02)
sph("FeatherRed", (0.12, 0.11, 0.17), (0, 0.06, COLL + 0.04))                         # body / breast around the pole
# 2026-12-01 fix (user marked it): the neck twisted/creased at the bend (tube frame flipped with normal +Z) and the
#   chest ruby poked through it. Now a gentler curve, more rings, a fixed side normal, and the ruby sits on a gold collar.
neck = bez((0, 0.11, COLL + 0.12), (0, 0.21, COLL + 0.3), (0, 0.2, COLL + 0.52), 14)
tube("White", neck, [0.1 - 0.016 * (i / 13) ** 0.7 for i in range(14)], seg=16, normal=(1, 0, 0))
collar = [Vector((0, 0.155, COLL + 0.2)) + Vector((0.1 * math.cos(2 * math.pi * k / 20), 0.1 * math.sin(2 * math.pi * k / 20), 0)) for k in range(20)]
tube("Gold", collar, 0.016, seg=6, closed=True, caps=False)                           # gold collar round the neck base
for k in range(5):                                                                    # gold collar feathers
    a = math.radians(-60 + 120 * k / 4)
    d = Vector((math.sin(a), math.cos(a) * 0.7, -0.7)).normalized()
    p0 = Vector((0, 0.12, COLL + 0.12)) + Vector((math.sin(a), math.cos(a), 0)) * 0.07
    feather("Gold", p0, p0 + d * 0.06, p0 + d * 0.12, 0.04, normal=Vector((math.sin(a), math.cos(a), 0)), n=6, flat=0.35)
BH = Vector((0, 0.2, COLL + 0.6))                                                     # bird head (x1.25 vs first pass)
K = 1.25
def B(x, y, z):
    return BH + Vector((x, y, z)) * K
sph("White", (0.085 * K, 0.1 * K, 0.11 * K), BH)
sph("White", (0.065 * K, 0.075 * K, 0.07 * K), B(0, 0.04, 0.06))                      # brow / forehead
beak = [B(*v) for v in ((0, 0.06, 0.06), (0, 0.1, 0.11), (0, 0.14, 0.15), (0, 0.17, 0.165), (0, 0.185, 0.15), (0, 0.18, 0.12))]
tube("Beak", beak, [r * K for r in (0.04, 0.034, 0.027, 0.02, 0.012, 0.004)], seg=8)  # hooked upper beak
tube("GoldDark", [B(0, 0.05, 0.03), B(0, 0.1, 0.06), B(0, 0.13, 0.075)], [0.03, 0.02, 0.005], seg=6)
for s in (1, -1):
    sph("EyeWhite", (0.014, 0.03, 0.025), B(s * 0.075, 0.05, 0.05), seg=8, rings=6)
    sph("Ruby", (0.012, 0.02, 0.019), B(s * 0.084, 0.055, 0.052), seg=8, rings=5)
    sph("Eye", (0.008, 0.01, 0.01), B(s * 0.091, 0.058, 0.053), seg=6, rings=4)
    tube("Gold", [B(s * 0.06, 0.08, 0.075), B(s * 0.085, 0.03, 0.085), B(s * 0.08, -0.04, 0.06)],
         [0.014, 0.012, 0.005], seg=5)                                                  # gold brow line
    feather("Gold", B(s * 0.07, -0.02, 0.0), B(s * 0.1, -0.08, -0.02), B(s * 0.11, -0.14, -0.08), 0.04, normal=(1, 0, 0), n=6, flat=0.35)  # gold cheek plume
# gold crown feathers sweeping back (toward the handle) from the top of the head
for k, (dx, L, mat) in enumerate(((0.0, 0.34, "Gold"), (0.045, 0.28, "GoldLight"), (-0.045, 0.28, "GoldLight"), (0.08, 0.2, "FeatherOrange"), (-0.08, 0.2, "FeatherOrange"))):
    p0 = BH + Vector((dx * 0.6, 0.0, 0.07))
    feather(mat, p0, p0 + Vector((dx, -0.08, 0.06)), p0 + Vector((dx * 1.8, -0.16, -L * 0.6)), 0.05, normal=(1, 0, 0), n=8, flat=0.35,
            curl=(0, -0.04, -0.03))
gem("GoldDark", (0.04, 0.03, 0.06), (0, 0.255, COLL + 0.18), rot=(-15, 0, 0))
gem("Ruby", (0.045, 0.03, 0.065), (0, 0.27, COLL + 0.185), rot=(-15, 0, 0))          # ruby on the collar (front)
for s in (1, -1):                                                                     # gold filigree swirls on the breast
    swirl("Gold", (s * 0.1, 0.1, COLL + 0.06), (0, 0, 1), (s, 0.4, 0), 0.06, 1.3, 0.008)
    swirl("Gold", (s * 0.08, 0.14, COLL - 0.08), (0, 0, -1), (s, 0.5, 0), 0.045, 1.2, 0.007)

WING_Z = COLL + 0.1
for s in (1, -1):
    base = Vector((s * 0.09, 0.05, WING_Z))
    def dirv(ang, lift=0.12):
        a = math.radians(ang)
        return Vector((s * math.cos(a), lift, math.sin(a))).normalized()
    # primaries: red body + flame tips, sweeping up and out
    for ang, L in ((10, 0.64), (28, 0.78), (46, 0.84), (64, 0.76), (80, 0.62)):
        d = dirv(ang)
        wing_feather("FeatherRed", "FeatherYellow" if ang in (28, 64) else "FeatherOrange", base, base + d * L * 0.5 + Vector((s * 0.05, 0.04, -0.04)),
                     base + d * L + Vector((0, 0.1, 0.0)), 0.17, curl=(s * 0.05, 0.05, 0.02))
    # secondaries (orange + yellow tip)
    for ang, L in ((19, 0.48), (37, 0.55), (55, 0.52), (72, 0.44)):
        d = dirv(ang)
        p0 = base + Vector((0, 0.035, 0.0))
        wing_feather("FeatherRed", "FeatherOrange", p0, p0 + d * L * 0.5 + Vector((s * 0.03, 0.05, -0.02)), p0 + d * L + Vector((0, 0.13, 0.0)), 0.15, shaft=False)
    # under-coverts (seen from below)
    for ang, L in ((20, 0.4), (40, 0.43), (60, 0.38)):
        d = dirv(ang)
        p0 = base + Vector((0, -0.035, 0.0))
        wing_feather("FeatherOrange", "FeatherYellow", p0, p0 + d * L * 0.5 + Vector((0, -0.01, 0.0)), p0 + d * L + Vector((0, 0.05, 0.0)), 0.13, shaft=False)
    # gold top coverts (no shaft)
    for ang, L in ((20, 0.22), (42, 0.24), (64, 0.2)):
        d = dirv(ang)
        p0 = base + Vector((0, 0.07, 0.0))
        wing_feather("Gold", "FeatherYellow", p0, p0 + d * L * 0.5 + Vector((0, 0.03, 0.0)), p0 + d * L + Vector((0, 0.07, 0.0)), 0.075, shaft=False)
    # gold wing bone on the leading edge + ruby beads
    bone = bez(base + Vector((0, 0.06, -0.01)), base + dirv(2) * 0.22 + Vector((0, 0.1, 0.04)), base + dirv(8) * 0.46 + Vector((0, 0.12, 0.03)), 9)
    tube("Gold", bone, [0.026 * (1 - 0.6 * i / 8) for i in range(9)], seg=6)
    for i in (3, 6):
        sph("Ruby", 0.017, bone[i] + Vector((0, 0.018, 0)), seg=8, rings=5)
    sph("FeatherRed", (0.08, 0.07, 0.1), base + Vector((-s * 0.02, 0.0, 0.0)))
    swirl("Gold", base + Vector((s * 0.04, 0.075, -0.03)), (s, 0, 0), (0, 0.3, -1), 0.05, 1.2, 0.008)

# ---- phoenix head at the tip (eagle style, v2b): head faces up-and-toward the underside (F), hooked gold beak
#      (line comes off the beak tip), ruby on the forehead, small gold wings in a V behind the head, flame crest.
HEAD = Vector((0, 0.04, 5.6))
F = Vector((0, -0.55, 0.83)).normalized()          # face / beak direction
U = Vector((0, 0.83, 0.55)).normalized()           # head "up" (top of the skull)
X = Vector((1, 0, 0))
def H(f, u, x=0.0):
    return HEAD + F * f + U * u + X * x
ring("Gold", 5.44, POLE_R(5.45) + 0.03, 0.02)
for k in range(10):                                                                   # neck ruff over the pole end
    a = 2 * math.pi * k / 10
    d = Vector((math.cos(a), math.sin(a), 0))
    p0 = Vector((0, 0.03, 5.5)) + d * 0.08
    feather(("FeatherRed", "Gold")[k % 2], p0, p0 + d * 0.09 + Vector((0, 0, -0.1)), p0 + d * 0.13 + Vector((0, 0, -0.26)), 0.06,
            normal=Vector((-d.y, d.x, 0)), n=7)
neckp = bez((0, 0.03, 5.42), (0, 0.06, 5.52), HEAD, 5)
tube("Gold", neckp, [0.07, 0.085, 0.1, 0.11, 0.115], seg=12)
sph("Gold", (0.125, 0.15, 0.15), HEAD, rot=(-33, 0, 0))                               # skull (long axis along F)
sph("GoldLight", (0.1, 0.11, 0.08), H(0.05, -0.07), rot=(-33, 0, 0))                  # cheek / throat
sph("Gold", (0.1, 0.09, 0.08), H(0.06, 0.07), rot=(-33, 0, 0))                        # brow mass
beak = [H(0.11, 0.01), H(0.19, 0.0), H(0.26, -0.02), H(0.31, -0.06), H(0.315, -0.11), H(0.29, -0.14)]
tube("Beak", beak, [0.07, 0.058, 0.042, 0.026, 0.013, 0.004], seg=10)                # hooked upper beak
tube("GoldDark", [H(0.1, -0.07), H(0.17, -0.08), H(0.22, -0.09)], [0.045, 0.03, 0.006], seg=8)   # lower beak
for s in (1, -1):
    sph("EyeWhite", (0.02, 0.036, 0.03), H(0.06, 0.035, s * 0.105), rot=(-33, 0, 0), seg=10, rings=7)
    sph("Ruby", (0.016, 0.024, 0.02), H(0.065, 0.037, s * 0.118), rot=(-33, 0, 0), seg=8, rings=6)
    sph("Eye", (0.01, 0.012, 0.012), H(0.07, 0.038, s * 0.13), seg=6, rings=4)
    tube("GoldDark", [H(0.11, 0.075, s * 0.06), H(0.06, 0.1, s * 0.105), H(-0.02, 0.085, s * 0.12)], [0.018, 0.016, 0.005], seg=5)  # brow ridge
gem("GoldDark", (0.042, 0.036, 0.07), H(0.07, 0.13), rot=(-33, 0, 0))
gem("Ruby", (0.05, 0.036, 0.075), H(0.075, 0.145), rot=(-33, 0, 0))                  # forehead ruby
# flame crest sweeping back from the top of the head (down the rod, on the top side)
for k, (dx, col, tip, L) in enumerate(((0.0, "FeatherRed", "FeatherOrange", 0.62), (0.07, "FeatherOrange", "FeatherYellow", 0.5),
                                       (-0.07, "FeatherOrange", "FeatherYellow", 0.5), (0.13, "FeatherRed", "FeatherYellow", 0.36),
                                       (-0.13, "FeatherRed", "FeatherYellow", 0.36))):
    p0 = H(-0.04, 0.12, dx * 0.5)
    back = -F * 0.85 + U * 0.5
    wing_feather(col, tip, p0, p0 + back * L * 0.5 + X * dx * 0.5 + U * 0.05, p0 + back * L + X * dx * 1.4, 0.085,
                 curl=tuple(-F * 0.05 + U * 0.04), normal=(1, 0, 0), shaft=(k == 0), n=9)
# small gold wings in a V behind the head
for s in (1, -1):
    wb = H(-0.08, 0.02, s * 0.09)
    for ang, L, w in ((10, 0.34, 0.085), (28, 0.42, 0.095), (46, 0.44, 0.095), (64, 0.38, 0.085), (80, 0.28, 0.07)):
        a = math.radians(ang)
        d = (X * (s * math.cos(a)) + (U * 0.75 - F * 0.65) * math.sin(a) + U * 0.25).normalized()
        wing_feather("Gold", ("FeatherOrange", "FeatherRed")[int(ang / 18) % 2], wb, wb + d * L * 0.5 + U * 0.03, wb + d * L + U * 0.05,
                     w, curl=tuple(U * 0.04), normal=tuple(U), shaft=False, n=8, flat=0.25)
    bone = bez(wb, wb + X * (s * 0.12) + U * 0.1, wb + X * (s * 0.3) + U * 0.16 - F * 0.02, 7)
    tube("GoldLight", bone, [0.022 * (1 - 0.6 * i / 6) for i in range(7)], seg=6)
    sph("Ruby", 0.016, bone[3] + U * 0.018, seg=8, rings=5)
TIP = beak[-2]
print("TIP_BEAK", tuple(round(v, 3) for v in TIP))

# =================================================================== 2) PhoenixBobber -> radiant feather lure
MODEL = "PhoenixBobber"
TOPZ = 0.72
ring_pts = [(0.045 * math.cos(2 * math.pi * k / 14), 0, TOPZ - 0.045 + 0.045 * math.sin(2 * math.pi * k / 14)) for k in range(14)]
tube("Gold", ring_pts, 0.011, seg=6, closed=True, caps=False)                          # line ring (LineAttach on top)
for z in (0.63, 0.6):                                                                  # small chain links
    link = [(0.012 * math.cos(2 * math.pi * k / 10) * (1 if z > 0.62 else 0), 0.012 * math.cos(2 * math.pi * k / 10) * (0 if z > 0.62 else 1),
             z + 0.02 * math.sin(2 * math.pi * k / 10)) for k in range(10)]
    tube("Gold", link, 0.006, seg=5, closed=True, caps=False)
sph("Gold", (0.03, 0.03, 0.018), (0, 0, 0.565))
sph("Ruby", 0.042, (0, 0, 0.52), seg=14, rings=10)                                    # ruby bead 1
sph("Gold", (0.028, 0.028, 0.016), (0, 0, 0.475))
cyl("Gold", 0.008, 0.008, 0.05, (0, 0, 0.45), seg=6)
sph("Gold", (0.03, 0.03, 0.018), (0, 0, 0.425))
sph("Ruby", 0.05, (0, 0, 0.375), seg=14, rings=10)                                    # ruby bead 2 (bigger)
cyl("Gold", 0.045, 0.025, 0.05, (0, 0, 0.32), seg=12)                                  # gold cap holding the feather
for k in range(6):
    a = 2 * math.pi * k / 6
    feather("GoldLight", (0.035 * math.cos(a), 0.035 * math.sin(a), 0.33), (0.05 * math.cos(a), 0.05 * math.sin(a), 0.3),
            (0.05 * math.cos(a), 0.05 * math.sin(a), 0.26), 0.02, normal=(math.cos(a), math.sin(a), 0), n=5, flat=0.4)
# feather hanging down: red at the top, orange then yellow toward the tip at the water; three blades (main + two smaller at +-60°)
for k, (rot, L, w) in enumerate(((0, 0.48, 0.105), (70, 0.32, 0.06), (-70, 0.32, 0.06))):
    a = math.radians(rot)
    nv = (math.sin(a), math.cos(a), 0)
    side = Vector((math.cos(a), -math.sin(a), 0))
    p0 = Vector((0, 0, 0.3))
    wing_feather("FeatherRed", "FeatherOrange", p0, p0 + Vector((0, 0, -L * 0.5)) + side * 0.03, p0 + Vector((0, 0, -L)) + side * 0.02, w,
                 curl=tuple(side * 0.03 + Vector((0, 0, -0.01))), normal=nv, shaft=(k == 0), n=10)
    feather("FeatherYellow", p0 + Vector((0, 0, -L * 0.68)) + side * 0.03, p0 + Vector((0, 0, -L * 0.85)) + side * 0.03,
            p0 + Vector((0, 0, -L - 0.04)) + side * 0.02, w * 0.45, normal=nv, n=6, flat=0.3)
# golden swirl ribbon winding around the feather
sw = []
for i in range(40):
    u = i / 39
    a = 2 * math.pi * 1.6 * u + 0.5
    r = 0.09 + 0.035 * math.sin(math.pi * u)
    sw.append((r * math.cos(a), r * math.sin(a), 0.34 - 0.36 * u))
tube("Flame", sw, [0.008 * (1 - 0.7 * i / 39) for i in range(40)], seg=5)
for i in (8, 20, 32):                                                                 # little sparkles on the swirl
    gem("GoldLight", (0.018, 0.018, 0.03), sw[i])

# ------------------------------------------------------------------ rod bend (2026-12-01, user: "needs the curve like the picture")
# The poster rod bows in a smooth arc, bending more toward the tip, with the tip curling toward the reel side (-Y).
# Done as a real bend of every PhoenixRod vertex above BEND_Z0 (grip, reel and mid bird stay straight):
#   arc length s = z - BEND_Z0, angle th(s) = BEND_MAX * (s / BEND_S) ** BEND_P; the local +Y of each slice turns with it.
#   Above the pole end (the head) the last angle is held, so the head rides the tip rigidly.
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.45, 5.45 - 1.45, math.radians(26), 1.5
_tab = [(0.0, 0.0, 0.0)]                        # (s, y, z-offset) of the centreline, integrated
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
    T = Vector((0, -math.sin(th), math.cos(th)))       # rod direction at this height
    Nn = Vector((0, math.cos(th), math.sin(th)))       # where local +Y now points
    p = Vector((0, cy, BEND_Z0 + cz)) + T * (s - sc)  # beyond the pole end: straight along the last tangent
    return p + Vector((co.x, 0, 0)) + Nn * co.y
for (model, mat), bm in BM.items():
    if model == "PhoenixRod":
        for v in bm.verts:
            v.co = bend(v.co)
TIP_BENT = bend(TIP)
print("TIP_BEAK_BENT", tuple(round(v, 3) for v in TIP_BENT))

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
try:
    scn.render.engine = 'BLENDER_WORKBENCH'
except TypeError as e:
    print("engine", e)
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
try:
    scn.display.shading.show_specular_highlight = True
except Exception:
    pass
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam

VIEWS = {"PhoenixRod": [("side", Vector((1.0, -0.35, 0.15))), ("top", Vector((0.25, 1.0, 0.35))), ("ref34", Vector((0.75, 0.55, 0.25)))],
         "PhoenixBobber": [("side", Vector((0.8, -1.0, 0.45))), ("front", Vector((0.0, 1.0, 0.15)))]}
for model, objs in by_model.items():
    tri = 0
    for ob in objs:
        ob.data.calc_loop_triangles()
        tri += len(ob.data.loop_triangles)
    allv = [v.co for ob in objs for v in ob.data.vertices]
    lo = Vector(tuple(min(c[k] for c in allv) for k in range(3)))
    hi = Vector(tuple(max(c[k] for c in allv) for k in range(3)))
    for ob in objs:
        print("  OBJ", ob.name, len(ob.data.loop_triangles))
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
    for vname, vdir in VIEWS[model]:
        scn.render.resolution_x, scn.render.resolution_y = (700, 1000) if model == "PhoenixRod" else (800, 800)
        cam.data.lens = 40
        cam.location = mid + vdir.normalized() * size * 1.25
        cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (model, vname))
        bpy.ops.render.render(write_still=True)

# close-ups for checking
for o in bpy.data.objects:
    o.hide_render = not (o.name.startswith("PhoenixRod__") or o is cam)
for vname, vdir, focus, dist in (("head", Vector((0.8, 0.6, 0.1)), HEAD + Vector((0, 0.05, 0.05)), 1.6),
                                 ("bird", Vector((0.7, 0.8, 0.15)), Vector((0, 0.1, 1.3)), 2.6),
                                 ("reel", Vector((1.0, -0.4, 0.1)), REEL, 1.3),
                                 ("grip_tail", Vector((1.0, 0.3, 0.1)), Vector((0, 0.15, -0.3)), 2.6)):
    scn.render.resolution_x, scn.render.resolution_y = 800, 800
    cam.data.lens = 50
    cam.location = focus + vdir.normalized() * dist
    cam.rotation_euler = (focus - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_PhoenixRod_%s.png" % vname)
    bpy.ops.render.render(write_still=True)
