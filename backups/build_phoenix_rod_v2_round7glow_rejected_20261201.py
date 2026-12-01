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

def SD(e):
    """Direction for a SCREEN angle e (deg, 0 = right, 90 = up) in the ref side view: +Z (rod) is e 50, +Y (face) is e 140."""
    t = math.radians(e - 50)
    return Vector((0, math.sin(t), math.cos(t)))

# =================================================================== 1) PhoenixRod
MODEL = "PhoenixRod"
POLE_R = lambda z: 0.11 + (0.055 - 0.11) * (z - 1.0) / (5.45 - 1.0)   # round 3: fat pole like the ref (was 0.07 -> 0.03)

# ---- butt (round 3): gold knob + ruby + BIG 3-layer flame plume (ref: ~1/4 of the rod, broad layered feathers,
#      red outside, orange middle, yellow/white-hot inside, tips curling up). Bent toward +Y (top) so it does not hit the leg.
sph("Gold", (0.13, 0.13, 0.1), (0, 0, -0.5))
cyl("GoldDark", 0.145, 0.135, 0.06, (0, 0, -0.42), seg=18)
gem("Ruby", (0.055, 0.055, 0.08), (0, 0, -0.6))
TAIL0 = Vector((0, 0.02, -0.56))
for layer, (n, L, w, body, tip, spread, lift) in enumerate((
        (5, 1.55, 0.16, "FeatherRed", "FeatherOrange", 0.38, 0.0),       # outer  (round 3d: long flowing plume, not a hand fan)
        (4, 1.3, 0.14, "FeatherOrange", "FeatherYellow", 0.26, 0.03),    # middle
        (3, 1.0, 0.115, "FeatherYellow", "Flame", 0.14, 0.06))):         # inner, white-hot tips
    for i in range(n):
        sy = spread * (2 * i / (n - 1) - 1) if n > 1 else 0.0
        # fan opens in the Y-Z plane so it shows broad from the side (ref view); centred toward +Y (away from the leg)
        d = Vector((0.0, 0.32 + sy, -1.0)).normalized()          # centre close to the rod line (ref)
        Li = L * (1 - 0.18 * abs(sy) / max(spread, 1e-6))
        p0 = TAIL0 + Vector((0.035 * (1 - layer), lift, 0))     # inner (hot) layers sit nearer the -X/side camera, red behind
        wing_feather(body, tip, p0, p0 + d * Li * 0.5 + Vector((0, sy * 0.12 - 0.04, 0)), p0 + d * Li, w,
                     curl=(0, 0.12 + 0.08 * (i % 2), 0.1), normal=(1, 0, 0), shaft=(layer == 0), n=11)

# ---- grip (round 3): cream wrap in overlapping diagonal bands (you can see the wraps), gold rings,
#      and a BIG ruby diamond in an ornate gold frame on each side (ref)
cyl("Wrap", 0.112, 0.104, 0.98, (0, 0, 0.07), seg=20)
GR = lambda z: 0.112 + (0.104 - 0.112) * (z + 0.42) / 0.98
for k in range(6):                                                                       # wrap bands: slanted, overlapping (each turn climbs 0.24)
    z0 = -0.38 + k * 0.13
    pts, nrm = [], []
    for i in range(24):
        u = i / 23
        a = 2 * math.pi * u
        z = z0 + 0.24 * u
        r = GR(z) + 0.008 + 0.004 * math.sin(math.pi * u)
        pts.append((r * math.cos(a), r * math.sin(a), z))
        nrm.append((math.cos(a), math.sin(a), 0))
    tube("White", pts, 0.075, seg=4, normals=nrm, flat=0.16)   # NOT "Wrap": Wrap must stay a plain cylinder centred at z 0.07 (Studio aligns the template on it)
for z in (-0.4, 0.06, 0.5):
    cyl("Gold", GR(z) + 0.022, GR(z) + 0.022, 0.04, (0, 0, z), seg=20)
cyl("GoldDark", 0.13, 0.13, 0.05, (0, 0, 0.58), seg=18)
cyl("Gold", 0.125, 0.1, 0.12, (0, 0, 0.66), seg=18)
for s_ in (1, -1):
    c = Vector((s_ * 0.125, 0, 0.3))
    gem("GoldDark", (0.03, 0.11, 0.18), c)                                               # gold frame (diamond)
    gem("Ruby", (0.045, 0.075, 0.13), c + Vector((s_ * 0.012, 0, 0)))                     # big ruby
    for d_ in (1, -1):                                                                   # filigree curls around the frame
        swirl("GoldLight", c + Vector((s_ * 0.008, d_ * 0.075, -0.13)), (0, d_, 0), (0, 0, -1), 0.04, 1.2, 0.008)
        swirl("GoldLight", c + Vector((s_ * 0.008, d_ * 0.075, 0.13)), (0, d_, 0), (0, 0, 1), 0.04, 1.2, 0.008)
    sph("GoldLight", 0.018, c + Vector((s_ * 0.01, 0, 0.2)), seg=8, rings=6)
    sph("GoldLight", 0.018, c + Vector((s_ * 0.01, 0, -0.2)), seg=8, rings=6)

def flame_feather(p0, p1, p2, w, curl=None, normal=(1, 0, 0), flat=0.16, n=16, cols=("FeatherRed", "FeatherOrange", "FeatherYellow"),
                  cuts=(0.4, 0.7), tilt=0.0, twist=18.0):
    """Broad leaf: widest at ~35%, long pointed tip; the blade tilts/twists along its length so light shows each feather."""
    pts = bez(p0, p1, p2, n)
    if curl:
        c = Vector(curl)
        for i in range(n):
            u = i / (n - 1)
            pts[i] = pts[i] + c * max(0.0, (u - 0.45) / 0.55) ** 2
    prof, nrms = [], []
    for i in range(n):
        u = i / (n - 1)
        prof.append(w * ((0.42 + 0.58 * math.sin(0.5 * math.pi * u / 0.35)) if u < 0.35 else (1 - (u - 0.35) / 0.65) ** 0.55))
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nrms.append(Matrix.Rotation(math.radians(tilt + twist * u), 3, t) @ Vector(normal))
    prof[-1] = 0.004
    idx = [0] + [int(round(c * (n - 1))) for c in cuts] + [n - 1]
    for k, mat in enumerate(cols):
        a, b = idx[k], idx[k + 1]
        a0 = max(0, a - 1) if k else 0                      # overlap one ring so there is no seam
        seg_r = [r * (1 - 0.015 * k) for r in prof[a0:b + 1]]
        if k:
            seg_r[0] = max(0.006, seg_r[0] * 0.6)
        tube(mat, pts[a0:b + 1], seg_r, seg=8, normals=nrms[a0:b + 1], flat=flat * (1 + 0.07 * k))   # 6d: 10 -> 8 (tri budget)

def streak_feather(p0, p1, p2, w, curl=None, normal=(1, 0, 0), n=13, tilt=0.0, twist=10.0, edge="FeatherYellow", tipmat=None, tip0=0.78,
                   cores=(("FeatherOrange", 0.7, 0.8, 0.25), ("FeatherRed", 0.5, 0.42, 0.4)), flat=0.12):
    pts = bez(p0, p1, p2, n)
    if curl:
        c = Vector(curl)
        for i in range(n):
            u = i / (n - 1)
            pts[i] = pts[i] + c * max(0.0, (u - 0.45) / 0.55) ** 2
    prof, nrms = [], []
    for i in range(n):
        u = i / (n - 1)
        prof.append(w * ((0.5 + 0.5 * math.sin(0.5 * math.pi * u / 0.3)) if u < 0.3 else (1 - (u - 0.3) / 0.7) ** 0.75))
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nrms.append(Matrix.Rotation(math.radians(tilt + twist * u), 3, t) @ Vector(normal))
    prof[-1] = 0.003
    tube(edge, pts, prof, seg=8, normals=nrms, flat=flat)
    if tipmat:                                             # round 7: white-hot glowing tip (Neon in Studio), wraps the edge tip
        i0 = int(tip0 * (n - 1))
        tr = [r * 1.04 for r in prof[i0 - 1:]]
        tr[0] = max(0.004, tr[0] * 0.6)
        tube(tipmat, pts[i0 - 1:], tr, seg=8, normals=nrms[i0 - 1:], flat=flat * 1.15)
    for mat, cw, clen, cflat in cores:                     # raised core strip on both faces, tapering to a point
        m = max(3, int(round(clen * (n - 1))) + 1)
        r = [prof[i] * cw * (1.0 if i < m * 0.6 else (m - 1 - i) / (m * 0.4) + 0.05) for i in range(m)]
        tube(mat, pts[:m], r, seg=8, normals=nrms[:m], flat=cflat)


# ---- reel (underside -Y): bigger (x1.5), thick gold rim, glowing red-orange centre with a gold phoenix in relief,
#      gold feather winglets on the rim.
REEL = Vector((0, -0.36, 1.1))   # round 6e: up beside the chest armour (ref), was z 1.0
RR = 0.3
cyl("GoldDark", 0.05, 0.05, 0.24, (0, -0.16, REEL.z), rot=(90, 0, 0), seg=8)     # stem (hidden behind the plates now)
cyl("Gold", RR - 0.01, RR - 0.01, 0.15, REEL, rot=(0, 90, 0), seg=24)             # drum
cyl("PoleRed", RR, RR, 0.03, REEL + Vector((0.085, 0, 0)), rot=(0, 90, 0), seg=24)
cyl("PoleRed", RR, RR, 0.03, REEL + Vector((-0.085, 0, 0)), rot=(0, 90, 0), seg=24)
PLATE_FACE = 0.085 + 0.015
def RC(r, n, x):
    """Circle of radius r on the plate plane (offset x along X)."""
    return [REEL + Vector((x, r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n))) for i in range(n)]
# round 6e (ref close-up): thick double gold rim (no studs), glowing face = red edge -> orange -> bright yellow-orange centre
#   with thin light rays, a gold phoenix flying with its wings raised in a V and a long tail, a small gold fin under the reel.
for s in (1, -1):
    X = s * PLATE_FACE
    cyl("Glow", 0.235, 0.235, 0.012, REEL + Vector((X + s * 0.002, 0, 0)), rot=(0, 90, 0), seg=28)           # glowing disc
    cyl("FeatherOrange", 0.12, 0.12, 0.012, REEL + Vector((X + s * 0.006, 0, 0)), rot=(0, 90, 0), seg=24)   # brighter middle
    tube("PoleRed", RC(0.212, 32, X + s * 0.008), 0.026, seg=5, closed=True, caps=False, normal=(1, 0, 0), flat=0.3)   # dark red edge
    for i in range(16):                                                                                     # light rays
        a = 2 * math.pi * (i + 0.5) / 16
        u = Vector((0, math.cos(a), math.sin(a)))
        L0, L1 = 0.08, (0.2 if i % 2 else 0.17)
        tube("FeatherYellow", [REEL + Vector((X + s * 0.014, 0, 0)) + u * L0, REEL + Vector((X + s * 0.014, 0, 0)) + u * L1],
             [0.006, 0.002], seg=4, normal=(1, 0, 0), flat=0.5)
    tube("Gold", RC(RR, 36, X + s * 0.006), 0.042, seg=8, closed=True, caps=False, normal=(1, 0, 0), flat=0.8)   # thick outer rim
    tube("GoldLight", RC(RR - 0.052, 32, X + s * 0.012), 0.014, seg=6, closed=True, caps=False)                  # inner rim
    tube("GoldDark", RC(RR - 0.07, 32, X + s * 0.01), 0.007, seg=5, closed=True, caps=False)
    # gold phoenix relief, built in SCREEN angles (SD) so it reads right in the ref view
    F = REEL + Vector((X + s * 0.024, 0, 0)) + SD(-90) * 0.02
    RK = 1.8                                                                                                # round 6e2: relief x1.8
    def rf(p0, d0, d1, L, w, mat="Gold"):
        L, w = L * RK, w * RK * 1.5                                                                       # 6e3: broad leaf, not needles
        flame_feather(p0, p0 + SD(d0) * L * 0.55, p0 + SD(d0) * L * 0.55 + SD(d1) * L * 0.5, w, normal=(1, 0, 0), n=8, flat=0.3,
                      twist=0, cols=(mat, mat, "GoldLight"), cuts=(0.4, 0.75))
    sph("Gold", (0.02, 0.028 * RK, 0.05 * RK), F, rot=(-80, 0, 0), seg=10, rings=7)                          # slim body along head-tail
    H = F + SD(130) * 0.06 * RK
    sph("Gold", (0.02, 0.026 * RK, 0.026 * RK), H, seg=8, rings=6)                                            # head (up-left)
    tube("GoldDark", [H + SD(160) * 0.03 * RK, H + SD(175) * 0.055 * RK], [0.011 * RK, 0.002], seg=5, normal=(1, 0, 0))   # beak
    sph("Ruby", (0.01, 0.009 * RK, 0.009 * RK), H + SD(150) * 0.01 * RK + Vector((s * 0.016, 0, 0)), seg=6, rings=4)   # eye
    rf(H + SD(80) * 0.015 * RK, 110, 60, 0.05, 0.011, "GoldLight")                                             # little crest
    for k, (e0, e1, L) in enumerate(((120, 104, 0.12), (106, 92, 0.14), (92, 80, 0.13), (78, 68, 0.1))):    # wing up-left/up
        rf(F + SD(90) * 0.015 * RK, e0, e1, L, 0.02, "GoldLight" if k % 2 else "Gold")
    for k, (e0, e1, L) in enumerate(((60, 44, 0.12), (46, 32, 0.14), (32, 20, 0.13), (18, 8, 0.1))):        # wing up-right
        rf(F + SD(35) * 0.02 * RK, e0, e1, L, 0.02, "GoldLight" if k % 2 else "Gold")
    for k, (e0, e1, L) in enumerate(((-50, -15, 0.12), (-70, -35, 0.14), (-90, -55, 0.11))):              # long tail, curling
        rf(F + SD(-55) * 0.03 * RK, e0, e1, L, 0.016, "Gold" if k != 1 else "GoldLight")
    # small gold fin hanging under the reel (ref, lower-left)
    f0 = REEL + Vector((s * 0.06, 0, 0)) + SD(235) * (RR - 0.01)
    flame_feather(f0, f0 + SD(245) * 0.08, f0 + SD(245) * 0.08 + SD(225) * 0.07, 0.05, normal=(1, 0, 0), flat=0.3, twist=0,
                  cols=("GoldDark", "Gold", "GoldLight"), cuts=(0.3, 0.65))
# crank (+X side): gold arm with a feather vane, ruby knob
tube("GoldDark", [REEL + Vector((0.12, 0, 0)), REEL + Vector((0.17, -0.1, 0.07)), REEL + Vector((0.18, -0.2, 0.12))], 0.018, seg=6)
feather("Gold", REEL + Vector((0.135, -0.02, 0.0)), REEL + Vector((0.18, -0.09, 0.1)), REEL + Vector((0.185, -0.19, 0.15)), 0.035,
        normal=(1, 0, 0), n=7, flat=0.3)
KNOB = REEL + Vector((0.19, -0.23, 0.14))
sph("Gold", (0.04, 0.04, 0.03), KNOB + Vector((0, 0, -0.02)))
gem("Ruby", (0.04, 0.04, 0.055), KNOB + Vector((0, 0, 0.02)))

# ---- pole (round 3, 2026-12-01: ref has a FAT glossy red pole): r 0.11 -> 0.055, many rings so the bend pass can curve it
POLE0, POLE1 = 0.72, 5.45
_pz = [POLE0 + (POLE1 - POLE0) * i / 48 for i in range(49)]
tube("PoleRed", [(0, 0, z) for z in _pz], [POLE_R(max(z, 1.0)) for z in _pz], seg=18, normal=(1, 0, 0))
SPRAY_SCALE = 0.8   # 2026-12-01 user: shaft feathers 20% smaller (length and width)
SPRAYS = ((2.6, 1.0, 1), (3.55, 0.86, -1), (4.5, 0.68, 1))   # 2026-12-01 user: fewer shaft sprays (5 -> 3)
# was SPRAYS = ((2.45, 1.0, 1), (3.0, 0.92, -1), (3.55, 0.84, 1), (4.1, 0.74, -1), (4.65, 0.62, 1))   # round 3b: start above the bird wings   # (z, size, side)
COLLARS = tuple(z for z, _, _ in SPRAYS) + (5.12,)
for z in COLLARS:
    r = POLE_R(z)
    cyl("Gold", r + 0.022, r + 0.022, 0.07, (0, 0, z), seg=18)
    cyl("GoldDark", r + 0.03, r + 0.03, 0.018, (0, 0, z), seg=18)

def ribbon(mat, z0, z1, turns, width, phase=0.0, loops=(), n=110, lift=0.012):
    """Flat ribbon lying on the pole surface; loops = [(u, bulge)] where it arcs away from the pole."""
    pts, nrm, rad = [], [], []
    for i in range(n):
        u = i / (n - 1)
        a = phase + 2 * math.pi * turns * u
        z = z0 + (z1 - z0) * u
        r = POLE_R(max(z, 1.0)) + lift
        for lu, lb in loops:
            r += lb * math.exp(-((u - lu) / 0.04) ** 2)
        c, s_ = math.cos(a), math.sin(a)
        pts.append((r * c, r * s_, z))
        nrm.append((c, s_, 0))
        rad.append(width * (0.5 if i in (0, n - 1) else 1.0))
    tube(mat, pts, rad, seg=4, normals=nrm, flat=0.12)
# ref: a WIDE gold ribbon + a cream-white ribbon, wound loosely, with big loops standing off the pole
ribbon("Gold", 2.2, 5.05, 3.2, 0.065, phase=0.4, loops=((0.2, 0.26), (0.52, 0.22), (0.82, 0.15)))
ribbon("White", 2.3, 4.8, 3.2, 0.045, phase=0.4 + math.pi * 0.55, loops=((0.36, 0.18), (0.7, 0.13)), lift=0.016)

# flowing flame-feather sprays (ref: few, BIG, swept down toward the handle like trailing flames; gold base, red/orange tips)
for z, size, side in SPRAYS:
    r = POLE_R(z)
    for j, (phi, L, w, body, tip) in enumerate(((0, 0.9, 0.13, "FeatherYellow", "Flame"), (-38, 0.78, 0.12, "Gold", "FeatherOrange"),
                                               (38, 0.78, 0.12, "FeatherOrange", "FeatherRed"), (-75, 0.6, 0.1, "FeatherYellow", "Flame"),
                                               (75, 0.6, 0.1, "Gold", "FeatherRed"), (0, 0.5, 0.09, "FeatherRed", "FeatherYellow"))):
        a = math.radians(90 + phi) if side > 0 else math.radians(-90 - phi)   # around the pole, centred on +X or -X
        radial = Vector((math.sin(a), math.cos(a), 0))
        tang = Vector((math.cos(a), -math.sin(a), 0))
        base = Vector((0, 0, z + 0.03)) + radial * (r * 0.9)
        L *= size * 1.4 * SPRAY_SCALE                                                   # long trailing flames (ref)
        out = 0.5 if j < 5 else 0.7                                                    # stand off the pole more (ref)
        d = (radial * out + Vector((0, 0, -1.0))).normalized()
        mid = base + d * L * 0.5 + radial * 0.06 * size
        end = base + d * L + radial * 0.02 + Vector((0, 0, 0.04))
        wing_feather(body, tip, base, mid, end, w * size * 1.05 * SPRAY_SCALE, curl=tuple(radial * 0.12 + Vector((0, 0, 0.06))),
                     normal=tuple((radial * 0.75 + tang * 0.65).normalized()), shaft=(j < 3), n=9, flat=0.2)
    sph("Ruby", 0.026 * (0.6 + 0.4 * size), Vector((side * (r + 0.03), 0.0, z)), seg=8, rings=6)

# line guides on top (+Y), clear of the mid bird and the sprays
for z in (2.75, 3.83, 4.9, 5.3):
    r = POLE_R(z)
    cyl("GoldDark", 0.01, 0.01, 0.07, (0, r + 0.03, z), rot=(90, 0, 0), seg=6)
    pts = [(0.03 * math.cos(2 * math.pi * k / 12), r + 0.08, z + 0.03 * math.sin(2 * math.pi * k / 12)) for k in range(12)]
    tube("Gold", pts, 0.008, seg=5, closed=True, caps=False)

# ---- mid phoenix (round 3, 2026-12-01, user: "the phoenix at the reel still doesn't look like the ref"):
#      ref = bird perched on the +Y side of the rod, SHORT white neck, head facing straight out (+Y) in profile,
#      gold crest sweeping up/back, red collar band with gold rims + ruby, gold ornate breastplate,
#      two BIG wings rising behind it toward the tip (gold-yellow base, orange/red tips). The reel sits against its body (-Y side).
BZ = 1.22
r0 = POLE_R(BZ)
ring("Gold", BZ - 0.17, r0 + 0.035, 0.022)
ring("Gold", BZ + 0.21, POLE_R(BZ + 0.21) + 0.035, 0.022)
# round 6d (ref): white chest (the neck runs into it), no red belly ball
sph("White", (0.16, 0.16, 0.27), (0, 0.1, BZ - 0.03), seg=16, rings=10)
# short white neck curving out (+Y) and up; head + neck x1.4 (round 3b: ref head is big next to the wings)
HK = 1.4
# 2026-12-01 fix (user: "head not attached to the body"): the neck used to stop in a flat cut ~0.16 below the head.
#   Now it runs from inside the breastplate up INTO the centre of the head (HB, defined below), plus a white throat ball at the join.
neck = bez((0, 0.1, BZ + 0.04), (0, 0.3, BZ + 0.22), (0, 0.41, BZ + 0.53), 10)
tube("White", neck, [(0.12 - 0.024 * i / 9) * HK for i in range(10)], seg=16, normal=(1, 0, 0))   # round 6d: one white neck chest->head (ref)
sph("White", (0.13, 0.12, 0.12), (0, 0.39, BZ + 0.45))                                 # throat: fills the neck-head join
# red collar band (perpendicular to the neck) with gold rims and a ruby
NT = (neck[5] - neck[3]).normalized()
NB = Vector((1, 0, 0)).cross(NT).normalized()
def neck_ring(mat, c, rad, thick, flat=0.6):
    pts = [c + Vector((rad * math.cos(2 * math.pi * k / 20), 0, 0)) + NB * (rad * math.sin(2 * math.pi * k / 20)) for k in range(20)]
    nrm = [(p - c).normalized() for p in pts]
    tube(mat, pts, thick, seg=6, closed=True, caps=False, normals=nrm, flat=flat)
NC = neck[3]                                    # round 6d: thicker red collar, lower on the neck (ref)
neck_ring("PoleRed", NC, 0.112 * HK, 0.075, flat=0.4)
neck_ring("Gold", NC + NT * 0.08, 0.114 * HK, 0.018, flat=1.0)
neck_ring("Gold", NC - NT * 0.08, 0.118 * HK, 0.018, flat=1.0)
# ---- chest armour (round 6d, ref): a big gold leaf plate down the front of the chest with a red inset, gold leaf plates
#      on both sides curling out at the top into scrolls, and red gem-like feathers pointing down under the armour.
#      Chest = ellipsoid centre (0, 0.1, BZ-0.03), radii 0.16 / 0.16 / 0.27 -> front surface y ~0.26, sides x ~0.16.
streak_feather(Vector((0, 0.235, BZ + 0.15)), Vector((0, 0.3, BZ - 0.04)), Vector((0, 0.22, BZ - 0.27)), 0.11, normal=(0, 1, 0),
               twist=0, edge="Gold", cores=(("FeatherRed", 0.5, 0.75, 0.55),), flat=0.25)          # front plate, red inset
gem("Ruby", (0.045, 0.03, 0.06), (0, 0.255, BZ + 0.12), rot=(-20, 0, 0))                          # ruby at the top of the plate
for s in (1, -1):
    for j, dy in enumerate((0.0, -0.09)):                                                          # 2 gold side plates per side
        streak_feather(Vector((s * 0.15, 0.17 + dy, BZ + 0.12)), Vector((s * 0.185, 0.15 + dy, BZ - 0.06)),
                       Vector((s * 0.12, 0.13 + dy, BZ - 0.26 + 0.04 * j)), 0.085 - 0.012 * j, normal=(1, 0, 0), tilt=s * 12, twist=0,
                       edge="Gold", cores=(("GoldLight", 0.5, 0.7, 0.35),), flat=0.25)
    for cy, cz, r, du in ((0.235, BZ + 0.1, 0.075, 1), (0.08, BZ + 0.1, 0.06, -1), (0.2, BZ - 0.13, 0.055, 1)):   # scroll curls (ref)
        swirl("GoldLight", Vector((s * 0.205, cy, cz)), (0, du, 0), (0, 0, 1), r, 1.4, 0.016)
    for j, dy in enumerate((0.19, 0.12, 0.05)):                                                    # red gem feathers under the armour
        g0 = Vector((s * 0.11, dy, BZ - 0.22))
        dn = Vector((s * 0.25, 0.1 - 0.1 * j, -1)).normalized()
        streak_feather(g0, g0 + dn * 0.08, g0 + dn * 0.17, 0.04, normal=(1, 0, 0), twist=0, edge="Ruby",
                       cores=(("FeatherRed", 0.5, 0.6, 0.4),), flat=0.4)
# head: white, facing +Y in profile
HB = Vector((0, 0.42, BZ + 0.56))
def Q(x, y, z):
    return HB + Vector((x, y, z)) * HK
sph("White", (0.088 * HK, 0.12 * HK, 0.098 * HK), HB)
sph("White", (0.07 * HK, 0.08 * HK, 0.07 * HK), Q(0, 0.05, 0.05))                     # brow
# 2026-12-01 (user marked it): beak looked like a pale horn pointing up. Now a thick GOLD eagle beak aimed forward-DOWN
#   (BF), hooking down (BD) at the tip, like the ref.
BF = Vector((0, 0.75, -0.66)).normalized()
BD = Vector((0, -0.66, -0.75)).normalized()
def BQ(f, d):
    return HB + (BF * f + BD * d) * HK + Vector((0, 0, 0.01))
# 2026-12-01 fix 2 (user: beak looked chipped): one smooth solid hook from a curve (14 rings, eased radius) and the lower
#   beak ends INSIDE the upper one, so there is no gap/notch between them.
# fix 3: the notch came from the tube's cross-section FLIPPING where the hook turns (default frame normal +Z).
#   normal=(1,0,0) keeps the frame fixed (the beak lies in the Y-Z plane), the curve is a smooth 2-segment hook
#   with 20 rings, and the lower beak is short and sits inside the upper one.
_b1 = bez(BQ(0.02, 0.0), BQ(0.16, -0.035), BQ(0.22, 0.005), 11)
_b2 = bez(BQ(0.22, 0.005), BQ(0.25, 0.04), BQ(0.215, 0.085), 10)[1:]
beak = _b1 + _b2
nb = len(beak)
tube("Gold", beak, [HK * (0.007 + 0.055 * (1 - i / (nb - 1)) ** 1.15) for i in range(nb)], seg=12, normal=(1, 0, 0))   # hooked upper beak
sph("Gold", (0.05 * HK, 0.05 * HK, 0.05 * HK), BQ(0.03, 0.005))                                     # beak root (fills the join)
tube("GoldDark", bez(BQ(0.04, 0.03), BQ(0.09, 0.04), BQ(0.13, 0.03), 7), [0.045, 0.042, 0.037, 0.031, 0.025, 0.02, 0.016], seg=10,
     normal=(1, 0, 0))                                                                                # lower beak (tucked in)
for s in (1, -1):
    sph("GoldDark", (0.016, 0.04, 0.032), Q(s * 0.08, 0.055, 0.035), seg=8, rings=6)          # round 6d: amber eye (ref), dark-gold rim
    sph("FeatherOrange", (0.013, 0.032, 0.026), Q(s * 0.087, 0.058, 0.036), seg=8, rings=5)
    sph("Eye", (0.008, 0.013, 0.013), Q(s * 0.094, 0.062, 0.037), seg=6, rings=4)
    tube("Gold", [Q(s * 0.06, 0.1, 0.06), Q(s * 0.088, 0.03, 0.075), Q(s * 0.08, -0.06, 0.05), Q(s * 0.06, -0.13, 0.0)],
         [0.019, 0.018, 0.014, 0.004], seg=5)                                           # gold mask line over the eye
    for j, (e0, e1, L, w) in enumerate(((-30, -52, 0.2, 0.034), (-48, -66, 0.16, 0.028))):    # round 6c: slim white cheek plumes, back-down
        c0 = Q(s * 0.07, -0.06, -0.03 - 0.04 * j)
        flame_feather(c0, c0 + SD(e0) * L * 0.55, c0 + SD(e0) * L * 0.55 + SD(e1) * L * 0.5, w * HK, normal=(1, 0, 0), flat=0.18,
                      cols=("White", "White", "White"), cuts=(0.4, 0.75), tilt=s * 30, twist=0)
# crest (round 6c, 2026-12-01, user sent a crest close-up: "check carefully first"):
#   ref = 6 SLIM SICKLE feathers whose bases run along the top of the head from the forehead (just above the beak) to the back;
#   each rises then sweeps BACK (tips up-right in the ref view), the tallest ~1.6x the head height, the lower ones trail back
#   toward the rod. Colour runs ALONG each feather: orange core (red-orange deep inside), yellow edges, pale tip
#   -> streak_feather() = yellow blade + narrower raised orange (and red) core strips, no cross bands.
CT = 0.26 * HK         # ref: crest ~2x the head height above the head (6c2: x1.3)
#            base (y, z) on the head      start e  end e   len   width  edge          cores
CREST = (((0.07, 0.07),   100, 58, 1.0, 0.045, "Gold", (("FeatherYellow", 0.55, 0.75, 0.24),)),          # front: gold horn feather
         ((0.03, 0.09),    86, 48, 1.5, 0.06, "FeatherYellow", None),
         ((-0.02, 0.09),   72, 38, 1.75, 0.068, "FeatherYellow", None),                                     # tallest
         ((-0.06, 0.07),   54, 26, 1.5, 0.064, "FeatherYellow", None),
         ((-0.09, 0.03),   36, 14, 1.25, 0.056, "FeatherYellow", None),
         ((-0.1, -0.01),   18, 4, 1.0, 0.05, "FeatherYellow", (("FeatherOrange", 0.6, 0.7, 0.24),)))           # lowest: trails back
for k, ((by, bz), e0, e1, L, w, edge, cores) in enumerate(CREST):
    p0 = Q(0, by, bz) - SD(e0) * 0.03                       # start a little inside the skull (no gap)
    L *= CT
    kw = {} if cores is None else {"cores": cores}
    if edge == "FeatherYellow":
        kw["tipmat"] = "Flame"                              # round 7: white-hot tips (user's glow mark)
    streak_feather(p0, p0 + SD(e0) * L * 0.55, p0 + SD(e0) * L * 0.55 + SD(e1) * L * 0.5, w * HK, normal=(1, 0, 0),
                   tilt=(8 if k % 2 else -8), edge=edge, **kw)

# ---- wings (round 6, 2026-12-01, user: "make the bird + reel like picture 2", part 1 = wings):
#      ref = FEWER, BROAD, smooth flame-leaf feathers (no gold pin shafts), each feather crimson at the base -> orange
#      -> glowing gold-yellow at the tip. Near wing fans UP and back (screen up-right); the far wing shows behind the head.
#      flame_feather() = one smooth blade split in 3 colour pieces (the Roblox importer keeps one colour per mesh).
WING_Z = BZ + 0.14
for s in (1, -1):
    sh = Vector((s * 0.05, -0.12, WING_Z))     # tucked behind the neck so the head stays in front (ref)
    def dirv(ang, spread=0.05):
        a = math.radians(ang)
        return Vector((s * spread, -math.cos(a), math.sin(a))).normalized()
    nrm = (1, 0, 0)
    UPC = (0, 0.05, 0.08)                       # tip curl toward screen-up (ref: flame tips curl up)
    # round 6b: ang -> screen elevation ~ ang - 40 in the ref view; ref wing points right/up-right (10..55 deg)
    for i, (ang, L) in enumerate(((50, 0.76), (62, 0.86), (74, 0.92), (86, 0.88), (98, 0.76))):   # back layer: glowing yellow
        d = dirv(ang)
        p0 = sh + Vector((s * 0.014 * i, 0, 0))
        flame_feather(p0, p0 + d * L * 0.5 + Vector((0, 0.03, -0.05)), p0 + d * L, 0.14, curl=UPC, normal=nrm,
                      cols=("FeatherOrange", "FeatherYellow", "Flame"), cuts=(0.3, 0.8), tilt=s * (12 if i % 2 else -6))   # round 7: Flame tip
    for i, (ang, L) in enumerate(((56, 0.64), (68, 0.72), (80, 0.72), (92, 0.62))):                # middle layer: crimson
        d = dirv(ang, spread=0.08)
        p0 = sh + Vector((s * (0.08 + 0.012 * i), 0, 0))
        flame_feather(p0, p0 + d * L * 0.5 + Vector((0, 0.03, -0.04)), p0 + d * L, 0.12, curl=(0, 0.04, 0.06), normal=nrm,
                      cols=("PoleRed", "FeatherRed", "FeatherOrange"), cuts=(0.4, 0.86), tilt=s * (10 if i % 2 else -8))
    for i, (ang, L) in enumerate(()):                                         # gold coverts at the shoulder
        d = dirv(ang, spread=0.1)
        p0 = sh + Vector((s * 0.13, 0, 0))
        flame_feather(p0, p0 + d * L * 0.5 + Vector((0, 0.03, 0)), p0 + d * L, 0.13, normal=nrm, flat=0.2, tilt=s * 25, twist=0,
                      cols=("GoldDark", "Gold", "GoldLight"), cuts=(0.3, 0.65))
    swirl("GoldLight", sh + Vector((s * 0.15, 0.02, -0.01)), (0, 1, 0), (0, 0, 1), 0.055, 1.3, 0.009)
    sph("Ruby", 0.022, sh + Vector((s * 0.16, 0.05, 0.03)), seg=8, rings=6)

# ---- phoenix head at the tip (round 4, 2026-12-01, user: "the tip head still doesn't look like the ref"):
#      ref = a LONG streamlined gold eagle head lying along the rod (no round skull / white cheek ball), a big oval ruby
#      on the forehead in a thick gold bezel, small almond eyes with a gold brow line sweeping back, a one-piece hooked beak,
#      long flowing gold S-shaped crest strands with glowing tips swept back, slim light-gold wings, gold collar rings.
#      Mostly gold / yellow / cream; red only in the ruby.
A = Vector((0, 0.16, 1.0)).normalized()            # head axis: leans back toward the top side so that, after the tip bend, it points along the rod like the ref
U = Vector((0, 1.0, -0.16)).normalized()           # top of the head (+Y side)
X = Vector((1, 0, 0))
HEAD0 = Vector((0, 0.02, 5.42))
def P(s, u, x=0.0):
    return HEAD0 + A * s + U * u + X * x
# gold collar rings where the head meets the red pole
for z, mat, extra, h in ((5.35, "Gold", 0.018, 0.045), (5.4, "GoldDark", 0.03, 0.03), (5.445, "GoldLight", 0.024, 0.04)):   # solid stacked collar
    cyl(mat, POLE_R(5.4) + extra, POLE_R(5.4) + extra, h, (0, 0, z), seg=18)
# long head: tube from the neck to the beak root, flattened at the sides (normal X -> thickness along X)
_hs = [i / 11 * 0.36 for i in range(12)]
_hr = [0.07, 0.085, 0.1, 0.11, 0.115, 0.115, 0.112, 0.106, 0.098, 0.09, 0.082, 0.075]
tube("Gold", [P(s, 0.01 * math.sin(math.pi * s / 0.36)) for s in _hs], _hr, seg=16, normal=(1, 0, 0), flat=0.82)
# one-piece hooked beak continuing from the head (fixed frame normal X = no notch)
_k1 = bez(P(0.33, -0.005), P(0.5, 0.0), P(0.54, -0.08), 12)
_k2 = bez(P(0.54, -0.08), P(0.555, -0.14), P(0.5, -0.165), 9)[1:]
beak = _k1 + _k2
nb = len(beak)
tube("Gold", beak, [0.006 + 0.07 * (1 - i / (nb - 1)) ** 1.1 for i in range(nb)], seg=12, normal=(1, 0, 0), flat=0.85)
tube("GoldDark", bez(P(0.3, -0.05), P(0.4, -0.075), P(0.46, -0.07), 7), [0.05, 0.046, 0.04, 0.034, 0.027, 0.02, 0.014], seg=10, normal=(1, 0, 0))
tube("GoldLight", bez(P(0.34, 0.045), P(0.44, 0.05), P(0.52, 0.01), 7), [0.012, 0.012, 0.011, 0.01, 0.008, 0.006, 0.003], seg=5)   # beak ridge highlight
for s in (1, -1):
    # cream stripe under the eye to the jaw
    tube("White", bez(P(0.14, -0.05, s * 0.09), P(0.23, -0.065, s * 0.087), P(0.32, -0.048, s * 0.074), 7), [0.006, 0.01, 0.012, 0.012, 0.01, 0.007, 0.004], seg=6)   # thin cream highlight
    # small almond eye (amber rim, red iris, dark pupil) - no big white eyeball
    sph("GoldLight", (0.012, 0.024, 0.04), P(0.27, 0.035, s * 0.087), rot=(-9.1, 0, 0), seg=10, rings=7)
    sph("Ruby", (0.01, 0.018, 0.031), P(0.272, 0.036, s * 0.094), rot=(-9.1, 0, 0), seg=10, rings=7)
    sph("Eye", (0.006, 0.01, 0.012), P(0.274, 0.037, s * 0.1), rot=(-9.1, 0, 0), seg=6, rings=4)
    # gold brow line sweeping back over the eye
    tube("GoldLight", [P(0.34, 0.06, s * 0.065), P(0.26, 0.085, s * 0.095), P(0.12, 0.08, s * 0.1), P(-0.02, 0.05, s * 0.09), P(-0.12, 0.03, s * 0.07)],
         [0.016, 0.016, 0.014, 0.01, 0.004], seg=5)
# big oval faceted ruby on the forehead in a thick gold bezel with 4 prongs
RUBY_C = P(0.19, 0.1)
sph("GoldDark", (0.088, 0.045, 0.125), RUBY_C, rot=(-9.1, 0, 0), seg=16, rings=8)                            # bezel
ring_pts = [RUBY_C + X * (0.082 * math.cos(2 * math.pi * k / 24)) + A * (0.115 * math.sin(2 * math.pi * k / 24)) + U * 0.012 for k in range(24)]
tube("Gold", ring_pts, 0.012, seg=6, closed=True, caps=False)
sph("Ruby", (0.07, 0.075, 0.1), RUBY_C + U * 0.03, rot=(-9.1, 0, 0), seg=8, rings=4, flat_shade=True)        # faceted oval ruby, domed so it shows from the side
for cx, ca in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
    sph("GoldLight", 0.016, RUBY_C + X * (cx * 0.06) + A * (ca * 0.082) + U * 0.045, seg=6, rings=4)           # prongs
# flowing gold crest strands swept back along the rod (S curve), glowing tips
for k, (x0, s0, L, w, body) in enumerate(((0.0, 0.08, 0.95, 0.06, "Gold"), (0.045, 0.05, 0.85, 0.055, "FeatherYellow"),
                                          (-0.045, 0.05, 0.85, 0.055, "FeatherYellow"), (0.08, 0.0, 0.7, 0.05, "GoldLight"),
                                          (-0.08, 0.0, 0.7, 0.05, "GoldLight"), (0.0, -0.02, 0.6, 0.05, "Gold"))):
    p0 = P(s0, 0.075, x0)
    p1 = p0 - A * L * 0.12 + U * (0.34 + 0.03 * k) + X * (x0 * 1.2)
    p2 = p0 - A * L * 0.42 + U * (0.62 + 0.04 * k) + X * (x0 * 2.2)                # rise up-and-back (ref), not straight back
    wing_feather(body, "GoldLight" if k % 2 else "FeatherYellow", p0, p1, p2, w, curl=tuple(-A * 0.1 + U * 0.04), normal=(1, 0, 0), shaft=False, n=12, flat=0.3)
# slim light-gold wings swept back and a little up/out
for s in (1, -1):
    wb = P(0.04, 0.02, s * 0.085)
    for j, (L, w, out_, up) in enumerate(((0.62, 0.075, 0.38, 0.5), (0.5, 0.068, 0.5, 0.32), (0.38, 0.06, 0.6, 0.15))):
        d = (-A * 0.8 + U * up + X * (s * out_)).normalized()
        wing_feather("GoldLight", "FeatherYellow" if j else "Flame", wb, wb + d * L * 0.5 + U * 0.03, wb + d * L, w,
                     curl=tuple(U * 0.05), normal=tuple(X.cross(d).normalized() if j else (1, 0, 0)), shaft=(j == 0), n=10, flat=0.25)
HEAD = P(0.2, 0.0)                                  # for the close-up previews below
TIP = beak[-1]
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
# feather hanging down (round 3, ref): ONE broad flat feather with a gold shaft, red at the top -> orange -> yellow/white-hot tip.
#   The gold swirl in the ref is done as a Trail effect in Studio (no wire mesh here).
p0 = Vector((0, 0, 0.3))
wing_feather("FeatherRed", "FeatherOrange", p0, p0 + Vector((0.0, 0, -0.3)), p0 + Vector((0.015, 0, -0.6)), 0.105,
             curl=(0.03, 0, -0.01), normal=(0, 1, 0), shaft=True, n=14, flat=0.12)
feather("FeatherYellow", p0 + Vector((0.004, 0, -0.38)), p0 + Vector((0.01, 0, -0.48)), p0 + Vector((0.02, 0, -0.62)), 0.045, normal=(0, 1, 0), n=8, flat=0.16)
feather("Flame", p0 + Vector((0.008, 0, -0.47)), p0 + Vector((0.013, 0, -0.56)), p0 + Vector((0.02, 0, -0.64)), 0.025, normal=(0, 1, 0), n=6, flat=0.2)
for side in (1, -1):                                                                 # little barb notches along the edges
    for k, zz in enumerate((-0.12, -0.2, -0.28)):
        q = p0 + Vector((side * 0.062 * (1 - 0.2 * k), 0, zz - 0.03))
        feather("FeatherOrange", q, q + Vector((side * 0.03, 0, -0.03)), q + Vector((side * 0.045, 0, -0.07)), 0.025, normal=(0, 1, 0), n=5, flat=0.25)

# ------------------------------------------------------------------ rod bend (2026-12-01, user: "needs the curve like the picture")
# The poster rod bows in a smooth arc, bending more toward the tip, with the tip curling toward the reel side (-Y).
# Done as a real bend of every PhoenixRod vertex above BEND_Z0 (grip, reel and mid bird stay straight):
#   arc length s = z - BEND_Z0, angle th(s) = BEND_MAX * (s / BEND_S) ** BEND_P; the local +Y of each slice turns with it.
#   Above the pole end (the head) the last angle is held, so the head rides the tip rigidly.
BEND_Z0, BEND_S, BEND_MAX, BEND_P = 1.45, 5.45 - 1.45, math.radians(12), 2.2   # round 3: ref bends gently, mostly near the tip (was 26°, 1.5)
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
