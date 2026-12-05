# Christmas skins (CHRISTMAS_SCARECROW_SKIN_SWAP.md) 2026-12-01:
#   straw  = coin scarecrow (tier x50, QualityBoosterTemplate) -> GREEN Santa coat + green Santa hat
#   xp     = EXP scarecrow (XpScarecrowTemplate)               -> RED Santa trims + red Santa hat (coat = recolour in Studio)
# The original mesh is NOT changed: these are shells fitted around it from <name>_mesh.json (dumped from Studio).
# Run:  blender.exe -b --factory-startup -P build_santa_outfits.py -- <straw|xp> <outdir>
# Frame: Roblox template-local (x, y, z) -> Blender (-x, z, y). The GLB importer maps back (bx,by,bz) -> (-bx,bz,by)
# around each mesh's bbox centre, so every object's Roblox-frame bbox centre is printed for placing it in Studio.
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
NAME, OUT = args[0], args[1]
HERE = os.path.dirname(os.path.abspath(__file__))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

d = json.load(open(os.path.join(HERE, f"{NAME}_mesh.json")))
P = np.array([v[:3] for v in d["verts"]])          # Roblox frame
COL = np.array([[int(v[3][k:k + 2], 16) for k in (0, 2, 4)] for v in d["verts"]])
PART = np.array([v[4] for v in d["verts"]])

def B(x, y, z):  # Roblox -> Blender
    return Vector((-x, z, y))

COLORS = {
    "CoatGreen": (40, 150, 70), "CoatRed": (214, 40, 48), "Fur": (248, 250, 255),
    "Belt": (40, 32, 30), "Gold": (255, 200, 60), "HatGreen": (40, 160, 75), "HatRed": (214, 40, 48),
}
def lin(c):
    return [((v / 255) ** 2.2) for v in c]
MATS = {}
for k, c in COLORS.items():
    m = bpy.data.materials.new(k)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = lin(c) + [1]
    bsdf.inputs["Roughness"].default_value = 0.8
    m.diffuse_color = lin(c) + [1]
    MATS[k] = m
BMS = {}
def target(mat):
    if mat not in BMS:
        BMS[mat] = bmesh.new()
    return BMS[mat]

def smooth_circ(a, k=2):
    out = a.copy()
    for _ in range(k):
        out = (np.roll(out, 1) + out * 2 + np.roll(out, -1)) / 4
    return out

def fill_circ(a):
    """fill NaN bins by circular linear interpolation"""
    n = len(a)
    ok = np.where(~np.isnan(a))[0]
    if len(ok) == 0:
        return a
    xs = np.concatenate([ok - n, ok, ok + n]); ys = np.concatenate([a[ok]] * 3)
    return np.interp(np.arange(n), xs, ys)

NB = 48
ANG = np.arange(NB) * 2 * math.pi / NB

def profile(mask, cx, cz, y0, y1, cap=None):
    """max radius per angle bin of masked verts with y0<=y<y1 around axis (cx, cz)"""
    s = P[mask & (P[:, 1] >= y0) & (P[:, 1] < y1)]
    r = np.full(NB, np.nan)
    if len(s):
        dx, dz = s[:, 0] - cx, s[:, 2] - cz
        rr = np.hypot(dx, dz); bi = ((np.arctan2(dz, dx) % (2 * math.pi)) / (2 * math.pi) * NB).astype(int) % NB
        for b, v in zip(bi, rr):
            if cap is None or v <= cap:
                r[b] = v if np.isnan(r[b]) else max(r[b], v)
    return smooth_circ(fill_circ(r))

def loft_rings(mat, rings, cap_bottom=False, cap_top=False):
    """rings = list of [Vector]*NB (Blender coords), all same length"""
    bm = target(mat)
    vs = [[bm.verts.new(p) for p in ring] for ring in rings]
    faces = []
    n = len(rings[0])
    for r0, r1 in zip(vs, vs[1:]):
        for j in range(n):
            f = bm.faces.new((r0[j], r0[(j + 1) % n], r1[(j + 1) % n], r1[j])); f.smooth = True; faces.append(f)
    if cap_bottom:
        faces.append(bm.faces.new(vs[0]))
    if cap_top:
        faces.append(bm.faces.new(vs[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def tube_along(mat, path, radius, seg=14, lumpy=0.0, closed=True):
    """fat tube following a closed path (list of Blender Vectors)"""
    bm = target(mat)
    n = len(path)
    rings = []
    for i, p in enumerate(path):
        t = (path[(i + 1) % n] - path[i - 1]).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
        e1 = t.cross(up).normalized(); e2 = t.cross(e1).normalized()
        rr = radius * (1 + lumpy * math.sin(i * 2.3))
        rings.append([bm.verts.new(p + (e1 * math.cos(2 * math.pi * j / seg) + e2 * math.sin(2 * math.pi * j / seg)) * rr * (1 + lumpy * 0.6 * math.sin(3 * j + i)))
                      for j in range(seg)])
    faces = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for j in range(seg):
            f = bm.faces.new((r0[j], r0[(j + 1) % seg], r1[(j + 1) % seg], r1[j])); f.smooth = True; faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def ball(mat, c, r, seg=16):
    bm = target(mat)
    res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2 + 2, radius=r)
    for v in res["verts"]:
        v.co += c
    for f in bm.faces:
        f.smooth = True

def box(mat, c, size, rot=None):
    bm = target(mat)
    res = bmesh.ops.create_cube(bm, size=1)
    for v in res["verts"]:
        co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if rot:
            co = rot @ co
        v.co = co + c

def ring_points(cx, cz, y, radii, off):
    return [B(cx + (radii[k] + off) * math.cos(ANG[k]), y, cz + (radii[k] + off) * math.sin(ANG[k])) for k in range(NB)]

def arm_tube(mask, coat_mat, off=0.06, cuff_at_max=True, label="", axis=None, origin=None):
    """fit a sleeve tube (PCA axis, or the given axis through origin) to masked verts; return (outer end centre, axis, radius at end) in Roblox frame"""
    s = P[mask]
    c = s.mean(0) if origin is None else np.asarray(origin, float)
    u, sv, vt = np.linalg.svd(s - c)
    ax = vt[0] if axis is None else np.asarray(axis, float) / np.linalg.norm(axis)
    t = (s - c) @ ax
    if cuff_at_max is False:
        ax = -ax; t = -t
    lo, hi = t.min(), t.max()
    steps = np.linspace(lo, hi, 9)
    e1 = np.cross(ax, [0, 1, 0]); e1 /= np.linalg.norm(e1); e2 = np.cross(ax, e1)
    rings = []
    radii = []
    for k, tt in enumerate(steps):
        sl = s[np.abs(t - tt) <= (hi - lo) / 8 + 0.05]
        perp = (sl - c) - np.outer((sl - c) @ ax, ax)
        rr = np.full(16, np.nan)
        a = np.arctan2(perp @ e2, perp @ e1); dist = np.linalg.norm(perp, axis=1)
        bi = ((a % (2 * math.pi)) / (2 * math.pi) * 16).astype(int) % 16
        for b, v in zip(bi, dist):
            rr[b] = v if np.isnan(rr[b]) else max(rr[b], v)
        rr = fill_circ(rr); rr = smooth_circ(rr, 1) + off
        radii.append(rr.mean())
        cen = c + ax * tt
        rings.append([B(*(cen + (e1 * math.cos(2 * math.pi * j / 16) + e2 * math.sin(2 * math.pi * j / 16)) * rr[j])) for j in range(16)])
    loft_rings(coat_mat, rings, cap_bottom=True, cap_top=False)
    end = c + ax * hi
    print(f"arm {label}: centre {np.round(c, 2)} axis {np.round(ax, 2)} len {hi - lo:.2f} end r {radii[-1]:.2f}")
    return end, ax, radii[-1]

def cuff(end, ax, r, back=0.12):
    cen = end - ax * back
    e1 = np.cross(ax, [0, 1, 0]); e1 /= np.linalg.norm(e1); e2 = np.cross(ax, e1)
    path = [B(*(cen + (e1 * math.cos(2 * math.pi * j / 24) + e2 * math.sin(2 * math.pi * j / 24)) * (r + 0.02))) for j in range(24)]
    tube_along("Fur", path, 0.15, seg=10, lumpy=0.06)

# ---------------------------------------------------------------- santa hat fitted to the brim
def santa_hat(hat_mask, head_c, mat, tail_dir_roblox, tail=1.0, lift=0.0, fur_r=0.3):
    """hat_mask = verts of the straw hat (brim + crown). Fits the brim plane (PCA of the outer ring), then
    builds a fur rim on the brim edge and a cone over the crown that flops toward tail_dir_roblox."""
    s = P[hat_mask]
    hx, hz = head_c
    rad = np.hypot(s[:, 0] - hx, s[:, 2] - hz)
    brim = s[rad > np.percentile(rad, 55)]
    c = brim.mean(0)
    u, sv, vt = np.linalg.svd(brim - c)
    n = vt[2]
    if n[1] < 0:
        n = -n
    e1 = np.cross(n, [0, 0, 1.0]); e1 /= np.linalg.norm(e1); e2 = np.cross(n, e1)
    rel = s - c
    h = rel @ n
    a = np.arctan2(rel @ e2, rel @ e1); dist = np.hypot(rel @ e1, rel @ e2)
    # brim outline per angle (max in-plane distance of verts near the plane)
    near = np.abs(h) < 0.45
    ro = np.full(NB, np.nan)
    bi = ((a % (2 * math.pi)) / (2 * math.pi) * NB).astype(int) % NB
    for b, v, ok in zip(bi, dist, near):
        if ok:
            ro[b] = v if np.isnan(ro[b]) else max(ro[b], v)
    ro = smooth_circ(fill_circ(ro), 3)
    # crown: verts well above the brim plane
    crown = h > 0.35
    ch = h[crown].max()
    cr = np.percentile(dist[crown], 92)
    ccen_off = (rel[crown] - np.outer(h[crown], n)).mean(0)  # crown centre offset in the plane
    tilt = math.degrees(math.acos(min(1, n[1])))
    print(f"hat: brim centre {np.round(c, 2)} normal {np.round(n, 2)} tilt {tilt:.1f} brim r {ro.min():.2f}..{ro.max():.2f} crown h {ch:.2f} r {cr:.2f} crown off {np.round(ccen_off, 2)}")
    # fur rim on the brim edge
    c = c + n * lift   # lift the whole hat so the fur rim stays clear of the eyes
    path = [B(*(c + (e1 * math.cos(ANG[k]) + e2 * math.sin(ANG[k])) * (ro[k] - 0.12) + n * 0.02)) for k in range(NB)]
    tube_along("Fur", path, fur_r, seg=14, lumpy=0.05)
    # cone: base ring covers the crown + inner brim, rises along n, tip flops sideways
    base_c = c + ccen_off + n * 0.0
    td = np.array(tail_dir_roblox, float); td -= n * (td @ n); td /= np.linalg.norm(td)
    rings = []
    base_r = max(cr + 0.2, ro.min() - 0.35)
    H = max(ch + 0.35, 1.0)   # just enough to swallow the crown
    prof = [  # (height along n, sideways toward td, radius)
        (0.00, 0.00, base_r), (0.30, 0.00, base_r * 0.99), (H * 0.55, 0.03, base_r * 0.93), (H * 0.85, 0.12, base_r * 0.8),
        (H + 0.05, 0.35 * tail, base_r * 0.6), (H + 0.25, 0.75 * tail, base_r * 0.42),
        (H + 0.25, 1.20 * tail, base_r * 0.31), (H + 0.02, 1.55 * tail, base_r * 0.24),
        (H - 0.35, 1.78 * tail, base_r * 0.19), (H - 0.75, 1.88 * tail, base_r * 0.15),
    ]
    centres = [base_c + n * hh + td * ss for hh, ss, _ in prof]
    for i, (hh, ss, rr) in enumerate(prof):
        tdir = centres[min(i + 1, len(prof) - 1)] - centres[max(i - 1, 0)]
        tdir /= np.linalg.norm(tdir)
        a1 = np.cross(tdir, e2 if abs(tdir @ e2) < 0.9 else e1); a1 /= np.linalg.norm(a1); a2 = np.cross(tdir, a1)
        rings.append([B(*(centres[i] + (a1 * math.cos(2 * math.pi * j / 32) + a2 * math.sin(2 * math.pi * j / 32)) * rr)) for j in range(32)])
    loft_rings(mat, rings, cap_bottom=True, cap_top=True)
    tipdir = centres[-1] - centres[-2]; tipdir /= np.linalg.norm(tipdir)
    ball("Fur", B(*(centres[-1] + tipdir * 0.12)), 0.36)
    return c, n

# ---------------------------------------------------------------- build
if NAME == "straw":
    CX, CZ = 0.45, 0.15                         # body axis (front/side renders)
    g = (COL[:, 1] > COL[:, 0] + 6)             # greenish (shirt checks, clover)
    wh = (COL.min(1) > 150) & (COL[:, 1] >= COL[:, 0])
    shirt = (g | wh) & (P[:, 0] > -1.45)
    body = shirt & (np.hypot(P[:, 0] - CX, P[:, 2] - CZ) < 1.5)
    ys = np.arange(1.50, 3.96, 0.1)
    # 2026-12-02 collar fix: the original has a straw fringe round the neck (y 3.4-3.8, r up to ~1.2) that is wider
    # than the shirt there (~0.6-0.9), so it poked out between the coat and the collar. Coat now covers it and
    # slopes in to the neck; the collar sits lower and wider over that shoulder line.
    straw_all = ~(g | wh)
    fr = profile(straw_all, CX, CZ, 3.35, 3.85, cap=1.35)
    neck = profile(np.ones(len(P), bool), CX, CZ, 3.95, 4.05, cap=1.3)
    print("fringe r", np.round(fr.min(), 2), np.round(fr.max(), 2), "neck r", np.round(neck.min(), 2), np.round(neck.max(), 2))
    rings, prof_by_y = [], {}
    for y in ys:
        r = profile(body, CX, CZ, y - 0.15, y + 0.15, cap=1.5)
        if y >= 3.25:
            w = min(1.0, (y - 3.25) / 0.15)          # blend in over 0.15 so the chest does not step
            r = np.maximum(r, fr * w + r * (1 - w) + 0.03 * w)
        prof_by_y[round(y, 2)] = r
        rings.append(ring_points(CX, CZ, y, r, 0.06))
    rings.append(ring_points(CX, CZ, 3.98, neck, 0.04))   # shoulder top slopes in to the neck (no open top)
    loft_rings("CoatGreen", rings)
    print("body r at hem", np.round(prof_by_y[1.5].mean(), 2), "top", np.round(prof_by_y[round(ys[-1], 2)].mean(), 2))
    # sleeves (2026-12-01 fix): the clover (saturated green) used to count as shirt and bent the left sleeve
    R_, G_, B_ = COL.T
    clover = (G_ > 135) & (B_ < 55) & (G_ > R_ + 60)
    sh2 = (g | wh) & ~clover          # beyond x -1.55 the green is the clover stem inside the hand
    left = sh2 & (P[:, 0] < -0.75) & (P[:, 0] > -1.55) & (P[:, 1] > 2.75) & (P[:, 1] < 4.0)
    right = sh2 & (P[:, 0] > 1.45) & (P[:, 0] < 2.45) & (P[:, 1] > 2.5) & (P[:, 1] < 3.75)
    for m, lab, sign in ((left, "L", -1), (right, "R", 1)):
        # short fat arms: PCA picks the wrong axis, so use shoulder slab centre -> wrist slab centre
        s = P[m]; xs = s[:, 0] * sign
        inner = s[xs < xs.min() + 0.3]; outer = s[xs > xs.max() - 0.3]
        ci = (inner.min(0) + inner.max(0)) / 2; co = (outer.min(0) + outer.max(0)) / 2
        ax = co - ci
        print(f"sleeve {lab}: shoulder {np.round(ci, 2)} wrist {np.round(co, 2)}")
        end, ax2, rr = arm_tube(m, "CoatGreen", cuff_at_max=True, label=lab, axis=ax, origin=ci)
        cuff(end, ax2, rr, back=0.16)
    # hem fur, belt, collar fur, front stripe
    r0 = prof_by_y[1.5]
    tube_along("Fur", ring_points(CX, CZ, 1.62, r0, 0.1), 0.19, seg=12, lumpy=0.05)
    rb = (prof_by_y[2.4] + prof_by_y[2.5]) / 2
    loft_rings("Belt", [ring_points(CX, CZ, y, rb, 0.11) for y in (2.33, 2.45, 2.57)], )
    rc = (prof_by_y[round(ys[-1], 2)] + neck) / 2      # over the shoulder slope (collar fix 2026-12-02)
    tube_along("Fur", ring_points(CX, CZ, 3.9, rc, 0.08), 0.22, seg=12, lumpy=0.05)
    front = int(round((math.pi / 2) / (2 * math.pi) * NB)) % NB   # Roblox +Z = face side
    fdir = np.array([math.cos(ANG[front]), 0, math.sin(ANG[front])])
    for y in np.arange(1.78, 3.78, 0.2):
        if 2.25 < y < 2.65:
            continue
        r = prof_by_y[min(prof_by_y, key=lambda k: abs(k - y))][front]
        p = np.array([CX, y, CZ]) + fdir * (r + 0.1)
        ball("Fur", B(*p), 0.15, seg=10)
    rbf = rb[front] + 0.17
    pb = np.array([CX, 2.45, CZ]) + fdir * rbf
    for dx, dy, sx, sy in ((0, 0.17, 0.5, 0.08), (0, -0.17, 0.5, 0.08), (0.21, 0, 0.08, 0.42), (-0.21, 0, 0.08, 0.42)):
        box("Gold", B(*(pb + np.array([dx, dy, 0]))), (sx, 0.08, sy))
    # hat: straw brown/beige verts high up (not clover green, not the face)
    brownish = (COL[:, 0] >= COL[:, 1]) & (COL[:, 1] >= COL[:, 2] - 10)
    hat = brownish & (P[:, 1] > 4.6) & ~g
    hx, hz = 0.5, 0.0
    hatm = hat & ((np.hypot(P[:, 0] - hx, P[:, 2] - hz) > 1.45) | (P[:, 1] > 6.4))
    santa_hat(hatm, (hx, hz), "HatGreen", tail_dir_roblox=(-1.0, 0, -0.45), lift=0.15, fur_r=0.26)
else:
    # EXP scarecrow: coat colour is changed on the original parts in Studio; here only fur trims, belt and the hat.
    ov = PART == "Overall"; sh = PART == "Shirt"
    oc = P[ov].mean(0); CX, CZ = oc[0], oc[2]
    print("overall y", round(P[ov][:, 1].min(), 2), round(P[ov][:, 1].max(), 2), "centre", np.round(oc, 2))
    print("shirt y", round(P[sh][:, 1].min(), 2), round(P[sh][:, 1].max(), 2))
    body = (ov | sh) & (np.hypot(P[:, 0] - CX, P[:, 2] - CZ) < 1.4)
    ylo, yhi = P[ov][:, 1].min(), P[sh & (np.hypot(P[:, 0] - CX, P[:, 2] - CZ) < 1.0)][:, 1].max()
    yb = 3.9   # waist: where the round blue lower body meets the red shirt (front/back renders)
    rb = profile(body, CX, CZ, yb - 0.35, yb + 0.35, cap=1.4)
    loft_rings("Belt", [ring_points(CX, CZ, y, rb, 0.06) for y in (yb - 0.13, yb, yb + 0.13)])
    yh = ylo + 0.35
    rh = profile(body, CX, CZ, yh - 0.1, yh + 0.1, cap=1.4)
    tube_along("Fur", ring_points(CX, CZ, yh, rh, 0.04), 0.17, seg=12, lumpy=0.05)
    yc = yhi - 0.12
    rc = profile(body, CX, CZ, yc - 0.12, yc + 0.08, cap=1.4)
    tube_along("Fur", ring_points(CX, CZ, yc, rc, 0.03), 0.16, seg=12, lumpy=0.05)
    print(f"belt y {yb:.2f} r {rb.mean():.2f} hem y {yh:.2f} r {rh.mean():.2f} collar y {yc:.2f} r {rc.mean():.2f}")
    front = int(round((1.5 * math.pi) / (2 * math.pi) * NB)) % NB   # XP faces Roblox -Z
    fdir = np.array([math.cos(ANG[front]), 0, math.sin(ANG[front])])
    pb = np.array([CX, yb, CZ]) + fdir * (rb[front] + 0.13)
    for dx, dy, sx, sy in ((0, 0.15, 0.46, 0.07), (0, -0.15, 0.46, 0.07), (0.2, 0, 0.07, 0.37), (-0.2, 0, 0.07, 0.37)):
        box("Gold", B(*(pb + np.array([dx, dy, 0]))), (sx, 0.08, sy))
    # 2026-12-02: front buttons removed from the Fur mesh (they floated ~0.3 stud off the chest because the
    # front-sector profile includes the sleeves). Buttons are now separate Santa_Button* parts in Studio,
    # placed by raycast onto the coat. Set SANTA_BUTTONS=1 to build the old in-mesh buttons.
    if os.environ.get("SANTA_BUTTONS") == "1":
        for y in np.arange(yh + 0.3, yb - 0.15, 0.22):
            r = profile(body, CX, CZ, y - 0.1, y + 0.1, cap=1.4)[front]
            ball("Fur", B(*(np.array([CX, y, CZ]) + fdir * (r + 0.07))), 0.13, seg=10)
        for y in np.arange(yb + 0.3, yc - 0.15, 0.22):
            r = profile(body, CX, CZ, y - 0.1, y + 0.1, cap=1.4)[front]
            ball("Fur", B(*(np.array([CX, y, CZ]) + fdir * (r + 0.07))), 0.13, seg=10)
    # cuffs at both sleeve ends (sleeves are part of Shirt, far from the body axis)
    for sign in (-1, 1):
        m = (sh | (PART == "ShirtLight")) & (P[:, 0] * sign > 1.3)
        s = P[m]
        if len(s) < 10:
            continue
        # arm directions read off the back render (orig_xp_front.png): -X arm level, +X arm raised to the sign
        ax = np.array([-1.0, 0, 0]) if sign < 0 else np.array([0.87, 0.49, 0])
        ax /= np.linalg.norm(ax)
        c = s.mean(0)
        print(f"sleeve {sign}: axis {np.round(ax, 2)}")
        t = (s - c) @ ax
        sl = s[t > t.max() - 0.35]
        mid = (sl.min(0) + sl.max(0)) / 2          # centre of the sleeve opening (bbox of the end slab)
        perp = (sl - mid) - np.outer((sl - mid) @ ax, ax)
        r = np.linalg.norm(perp, axis=1).max()
        end = mid + ax * ((sl - mid) @ ax).max()
        print(f"sleeve {sign}: end {np.round(end, 2)} r {r:.2f}")
        cuff(end, ax, r, back=0.15)
    straw = (PART == "Straw") | (PART == "StrawDark") | (PART == "HatBand")
    hat = straw & (P[:, 1] > P[PART == "HatBand"][:, 1].min() - 0.5)
    hb = P[PART == "HatBand"].mean(0)
    santa_hat(hat, (hb[0], hb[2]), "HatRed", tail_dir_roblox=(0.5, 0, 1.0))

# ---------------------------------------------------------------- objects + export
objs = []
for mat, bm in BMS.items():
    me = bpy.data.meshes.new(f"{NAME}__{mat}")
    bm.to_mesh(me); bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{NAME.capitalize()}Santa__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.append(ob)
bpy.context.view_layer.update()
info = {}
for o in objs:
    cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector([min(c[i] for c in cs) for i in range(3)]); hi = Vector([max(c[i] for c in cs) for i in range(3)])
    cen = (lo + hi) / 2; size = hi - lo
    rb_c = (-cen.x, cen.z, cen.y); rb_s = (size.x, size.z, size.y)
    info[o.name] = {"centre": [round(v, 4) for v in rb_c], "size": [round(v, 4) for v in rb_s],
                    "tris": sum(len(p.vertices) - 2 for p in o.data.polygons), "color": COLORS[o.name.split("__")[1]]}
    print(o.name, info[o.name])
json.dump(info, open(os.path.join(OUT, f"{NAME}_santa_parts.json"), "w"), indent=1)
bpy.ops.object.select_all(action='DESELECT')
for o in objs:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NAME.capitalize()}Santa.glb"), export_format='GLB', use_selection=True)

# ---------------------------------------------------------------- preview with the original
# (xp: show the Studio recolour = blue Overall -> dark Santa red, pink ShirtLight -> light red)
RECOLOR_XP = {"Overall": (180, 30, 40), "ShirtLight": (235, 85, 85), "Shirt": (214, 40, 48)}
if NAME == "xp":
    for k, c in RECOLOR_XP.items():
        COL[PART == k] = c
me = bpy.data.meshes.new("orig")
me.from_pydata([(-x, z, y) for x, y, z in P], [], d["faces"])
me.update()
att = me.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
for i, c in enumerate(COL):
    att.data[i].color_srgb = [c[0] / 255, c[1] / 255, c[2] / 255, 1]
for p in me.polygons:
    p.use_smooth = True
orig = bpy.data.objects.new("orig", me)
bpy.context.collection.objects.link(orig)
for o in objs:
    col = COLORS[o.name.split("__")[1]]
    a = o.data.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
    for v in a.data:
        v.color_srgb = [k / 255 for k in col] + [1]
scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'VERTEX'
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 700
cam = bpy.data.cameras.new("cam"); cam.type = 'ORTHO'; cam.ortho_scale = 10.5
cam_ob = bpy.data.objects.new("cam", cam); scene.collection.objects.link(cam_ob); scene.camera = cam_ob
fy = 1 if NAME == "straw" else -1      # face side in Blender Y
mid = Vector((0, 0, 4.6))
for name, direction in (("front", (0, fy, 0.08)), ("angle", (0.7, fy, 0.25)), ("side", (1, 0, 0.05)), ("back", (-0.3, -fy, 0.15))):
    v = Vector(direction).normalized()
    cam_ob.location = mid + v * 60
    cam_ob.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = os.path.join(OUT, f"{NAME}_santa_{name}.png")
    bpy.ops.render.render(write_still=True)
