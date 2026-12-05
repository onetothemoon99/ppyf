# Christmas wings UGC v7 (re-laid out from ref2, the user's 680x675 front picture; v6 textures) (Back accessory), matched to the user's 5-view reference sheet (front/back/side/3-4/top).
#   blender.exe -b --factory-startup -P build_wings_v2.py -- <absolute outdir>
# Units: 1 Blender unit = 1 stud. X = width, Z = up, the decorated side faces -Y.
# Ref front panel px -> studs: x = (px - 345) * S, z = (235 - py) * S. Left half built, right half mirrored.
# UGC: one mesh, <= 4000 tris, closed shells, one 1024 texture atlas with painted feather/ribbon/chain sprites.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.0124
def P(px, py, y=0.0):
    return Vector(((px - 340) * S, y, (330 - py) * S))

FRONT = Vector((0, -1, 0))
SCALLOP = 0.16
LIGHT = Vector((-0.35, -0.75, 0.55)).normalized()

# ================================================================== texture atlas (numpy, origin top-left)
T = 1024
IMG = np.ones((T, T, 3), dtype=np.float32)
REG = {}   # name -> (x, y, w, h) in pixels, top-left origin

def region(name, x, y, w, h):
    REG[name] = (x, y, w, h)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return (xx + 0.5) / w, (yy + 0.5) / h      # u along, v across (0..1)

def put(name, rgb):
    x, y, w, h = REG[name]
    IMG[y:y + h, x:x + w] = np.clip(rgb, 0, 1)

def lerp3(stops, t):
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,), dtype=np.float32)
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        m = (t >= a) & (t <= b)
        k = ((t - a) / max(b - a, 1e-6))[..., None]
        out[m] = (np.array(ca) / 255 * (1 - k) + np.array(cb) / 255 * k)[m]
    return out

def feather_sprite(name, y, stops, hi_col, rim_col):
    u, v = region(name, 0, y, 512, 128)
    col = lerp3(stops, u)
    across = np.abs(v - 0.5) * 2                       # 0 centre .. 1 edge
    # soft rim darkening toward the outline (sides and tip)
    rim = np.clip((across - 0.62) / 0.38, 0, 1) ** 1.6
    tip = np.clip((u - 0.86) / 0.14, 0, 1) ** 2
    r = np.clip(np.maximum(rim, tip), 0, 1)[..., None]
    col = col * (1 - r * 0.55) + np.array(rim_col) / 255 * r * 0.55
    # glossy highlight streak along the upper-centre of the feather
    hl = np.exp(-((v - 0.36) / 0.09) ** 2) * np.exp(-((u - 0.5) / 0.26) ** 2)
    col = col * (1 - hl[..., None] * 0.75) + np.array(hi_col) / 255 * hl[..., None] * 0.75
    # barbs: fine lines sweeping from the rachis out toward the tip, tinted with the rim colour
    d = np.abs(v - 0.5)
    ph = (u * 15 - d * 8) % 1.0
    line = np.exp(-((ph - 0.5) / 0.08) ** 2) * (u > 0.06) * (across < 0.96)
    lite = np.exp(-((ph - 0.05) / 0.06) ** 2) * (u > 0.06) * (across < 0.9) * 0.08
    col = col * (1 - line[..., None] * 0.2) + np.array(rim_col) / 255 * line[..., None] * 0.2
    col = col * (1 - lite[..., None]) + lite[..., None]
    # thin central rachis
    ra = np.exp(-((v - 0.5) / 0.018) ** 2) * (u > 0.05) * (u < 0.8) * 0.18
    col = col * (1 - ra[..., None]) + np.array((255, 255, 255)) / 255 * ra[..., None]
    put(name, col)

feather_sprite("F_RED_FRONT", 0, [(0, (255, 214, 214)), (0.22, (250, 92, 100)), (0.6, (238, 40, 54)), (1, (214, 26, 44))],
               (255, 196, 196), (168, 14, 32))
feather_sprite("F_RED_MID", 128, [(0, (252, 190, 192)), (0.25, (238, 60, 72)), (0.65, (222, 30, 46)), (1, (190, 18, 36))],
               (255, 170, 172), (150, 10, 28))
feather_sprite("F_WHITE", 256, [(0, (255, 255, 255)), (0.45, (255, 238, 242)), (0.8, (252, 206, 216)), (1, (244, 172, 190))],
               (255, 255, 255), (226, 150, 170))

def ribbon_sprite():
    u, v = region("RIBBON", 0, 384, 512, 128)
    a = np.abs(v - 0.5) * 2                            # 0 centre .. 1 edge
    red = lerp3([(0, (246, 56, 64)), (0.6, (226, 30, 46)), (1, (196, 20, 38))], a)
    col = red
    gold = np.array((250, 204, 72)) / 255
    green = np.array((30, 136, 62)) / 255
    dgreen = np.array((18, 98, 44)) / 255
    m_gold = (a > 0.66) & (a < 0.74)
    m_green = a >= 0.74
    col[m_gold] = gold
    col[m_green] = green
    col[a > 0.93] = dgreen
    # satin sheen band
    sh = np.exp(-((v - 0.42) / 0.07) ** 2)[..., None] * (a < 0.66)[..., None] * 0.35
    col = col * (1 - sh) + sh
    put("RIBBON", col)
ribbon_sprite()

def knot_sprite():
    u, v = region("KNOT", 512, 384, 256, 128)
    a = np.abs(u - 0.5) * 2                            # horizontal bands at left/right edges
    col = lerp3([(0, (240, 46, 58)), (1, (196, 20, 38))], a)
    col[(a > 0.58) & (a < 0.78)] = np.array((250, 204, 72)) / 255
    col[a >= 0.78] = np.array((210, 26, 42)) / 255
    put("KNOT", col)
knot_sprite()

def chain_sprite():
    # two links per tile: an open oval (front) then a side-on bar
    u, v = region("CHAIN", 512, 0, 512, 64)
    base = np.ones(u.shape + (3,), dtype=np.float32) * np.array((120, 72, 14)) / 255
    col = base.copy()
    gold_hi = np.array((255, 226, 120)) / 255
    gold = np.array((232, 170, 40)) / 255
    # oval link centred at u=.25
    du = (u - 0.25) / 0.23; dv = (v - 0.5) / 0.46
    r = np.sqrt(du ** 2 + dv ** 2)
    ring = (r > 0.55) & (r < 1.0)
    col[ring] = gold
    col[ring & (dv < -0.1)] = gold_hi
    # side link centred at u=.75 (solid bar)
    du2 = (u - 0.75) / 0.25; dv2 = (v - 0.5) / 0.22
    bar = (du2 ** 2 + dv2 ** 2) < 1
    col[bar] = gold
    col[bar & (dv2 < -0.2)] = gold_hi
    put("CHAIN", col)
chain_sprite()

def leaf_sprite():
    u, v = region("LEAF", 512, 64, 512, 96)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (70, 168, 64)), (0.6, (36, 130, 50)), (1, (18, 86, 38))], a)
    vein = np.exp(-((v - 0.5) / 0.03) ** 2) * (u < 0.92)
    col = col * (1 - vein[..., None] * 0.6) + np.array((150, 210, 110)) / 255 * vein[..., None] * 0.6
    sh = np.exp(-((v - 0.32) / 0.1) ** 2)[..., None] * 0.25
    col = col * (1 - sh) + sh * np.array((190, 236, 150)) / 255
    put("LEAF", col)
leaf_sprite()

# 1D gradient strips (u only) for shaded round things
STRIP_Y = 512
def strip(name, stops):
    global STRIP_Y
    u, v = region(name, 0, STRIP_Y, 1024, 32)
    put(name, lerp3(stops, u))
    STRIP_Y += 32
strip("FLUFF", [(0, (226, 222, 240)), (0.35, (244, 242, 252)), (0.7, (253, 251, 255)), (1, (255, 255, 255))])
strip("GOLD", [(0, (128, 74, 12)), (0.35, (206, 140, 26)), (0.65, (244, 190, 54)), (0.88, (255, 230, 128)), (1, (255, 250, 220))])
strip("BERRY", [(0, (120, 6, 18)), (0.5, (206, 20, 34)), (0.85, (246, 70, 80)), (1, (255, 190, 190))])
strip("BELL_IN", [(0, (70, 40, 8)), (1, (140, 90, 20))])

def fluff_sprite():
    # soft overlapping down feathers (shingled ellipses) + painted shading around the roll (v = angle / 2pi)
    x0, y0, w, h = 0, 640, 1024, 256
    u, v = region("FLUFF_TEX", x0, y0, w, h)
    a = 2 * np.pi * v
    shade_v = np.clip(0.5 + 0.5 * (-0.14 * np.cos(a) + 0.64 * np.sin(a) - 0.3 * np.cos(a) * 0), 0, 1)
    shade_v = 0.35 + 0.65 * shade_v
    base = lerp3([(0, (214, 208, 236)), (0.5, (240, 238, 250)), (1, (255, 255, 255))], shade_v)
    mult = np.ones(u.shape, dtype=np.float32)
    nu, nv = 16, 5                                    # scales along / around the roll
    cw, ch = 1.0 / nu, 1.0 / nv
    for j in range(-1, nv + 2):
        for i in range(-1, nu + 2):
            cu = (i + 0.5 * (j % 2)) * cw
            cv = j * ch
            ru, rv = cw * 0.95, ch * 0.85
            du = (u - cu) / ru; dv = (v - cv) / rv
            dd = np.sqrt(du ** 2 + dv ** 2)
            inside = dd < 1.0
            if not inside.any():
                continue
            # each down feather: bright centre, soft lavender shadow toward its rounded edge (toward +u = the peak)
            m = 1.0 - 0.07 * np.clip((dd - 0.55) / 0.45, 0, 1) ** 2 * (0.6 + 0.4 * np.clip(du, 0, 1))
            m = m + 0.04 * np.exp(-((du + 0.2) ** 2 + dv ** 2) / 0.08)
            mult = np.where(inside, m, mult)
    col = base * mult[..., None]
    # wrap the pattern seamlessly around v (top and bottom rows match)
    put("FLUFF_TEX", col)
fluff_sprite()

def uv_reg(name, u, v):
    x, y, w, h = REG[name]
    u = min(max(u, 0.0), 1.0); v = min(max(v, 0.0), 1.0)
    px = x + 1 + u * (w - 2)
    py = y + 1 + v * (h - 2)
    return (px / T, 1.0 - py / T)

def uv_strip(name, u):
    return uv_reg(name, u, 0.5)

def shade(n, lo=0.0, hi=1.0):
    return lo + (hi - lo) * (0.5 + 0.5 * n.normalized().dot(LIGHT))

# ================================================================== mesh helpers
bm = bmesh.new()
UVL = bm.loops.layers.uv.new("UVMap")
COUNT = {}
FPTS = []

def add(tag, cos, faces, uvs):
    """uvs: list parallel to faces, each a list of uv per corner"""
    vs = [bm.verts.new(c) for c in cos]
    if tag == "feathers":
        FPTS.extend(Vector(c) for c in cos)
    for f, fu in zip(faces, uvs):
        try:
            face = bm.faces.new([vs[i] for i in f])
        except ValueError:
            continue
        for lp, uv in zip(face.loops, fu):
            lp[UVL].uv = uv
        COUNT[tag] = COUNT.get(tag, 0) + len(f) - 2

def tube(tag, rings, ring_uv, cap0=None, cap1=None, cap_uv0=None, cap_uv1=None, closed=False):
    """rings[r][j]; ring_uv(r, j, side) -> uv where side picks the face-local copy (0 = this face's lower j)."""
    n = len(rings[0]); R = len(rings)
    cos = [p for r in rings for p in r]
    faces, uvs = [], []
    rr = range(R) if closed else range(R - 1)
    for r in rr:
        r2 = (r + 1) % R
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((r * n + j, r * n + j2, r2 * n + j2, r2 * n + j))
            uvs.append([ring_uv(r, j, j, 0), ring_uv(r, j2, j, 0), ring_uv(r2, j2, j, 1), ring_uv(r2, j, j, 1)])
    if cap0 is not None:
        i0 = len(cos); cos.append(cap0)
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((i0, j2, j)); uvs.append([cap_uv0(j), ring_uv(0, j2, j, 0), ring_uv(0, j, j, 0)])
    if cap1 is not None:
        i1 = len(cos); cos.append(cap1)
        L = (R - 1) * n
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((i1, L + j, L + j2)); uvs.append([cap_uv1(j), ring_uv(R - 1, j, j, 1), ring_uv(R - 1, j2, j, 1)])
    add(tag, cos, faces, uvs)

def adir(deg):
    a = math.radians(deg)
    return Vector((math.cos(a), 0, math.sin(a)))

def catmull(pts, n):
    P_ = [pts[0]] + pts + [pts[-1]]
    segs = len(pts) - 1
    out = []
    for i in range(n):
        t = i / (n - 1) * segs
        s = min(int(t), segs - 1); u = t - s
        p0, p1, p2, p3 = P_[s], P_[s + 1], P_[s + 2], P_[s + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    return out

# flat band cross-section [side+, front, side-, back]; v: 1, .5, 0, .5 -> both faces show the sprite
BAND_V = [1.0, 0.5, 0.0, 0.5]

def band_rings(centres, sides, half_w, th_f, th_b):
    return [[c + s * w, c + FRONT * tf, c - s * w, c - FRONT * tb]
            for c, s, w, tf, tb in zip(centres, sides, half_w, th_f, th_b)]

# ================================================================== parts
def feather(base, ang, L, hw, th, curl, reg, ts=(0.2, 0.55, 0.85)):
    N = 24
    pts = [base.copy()]; p = base.copy()
    for i in range(N):
        t = (i + 0.5) / N
        p = p + adir(ang + curl * t * t) * (L / N)
        pts.append(p.copy())
    def at(t):
        f = t * N; i = min(int(f), N - 1); k = f - i
        return pts[i].lerp(pts[i + 1], k), (pts[i + 1] - pts[i]).normalized()
    cs, ss, ws = [], [], []
    for t in ts:
        c, d = at(t)
        cs.append(c); ss.append(Vector((-d.z, 0, d.x)))
        ws.append(hw * ((0.55 + 0.45 * t / 0.5) if t < 0.5 else max(0.0, 1 - ((t - 0.5) / 0.5) ** 1.4)))   # pointed tip
    rings = band_rings(cs, ss, ws, [th] * len(ts), [th * 0.6] * len(ts))
    for rg in rings:                      # cup the feather: edges sit a little behind the centre ridge
        rg[0] = rg[0] + Vector((0, th * 0.9, 0)); rg[2] = rg[2] + Vector((0, th * 0.9, 0))
    tip, _ = at(1.0)
    tube("feathers", rings, lambda r, j, jf, side: uv_reg(reg, ts[r], BAND_V[j]),
         cap0=base, cap1=tip, cap_uv0=lambda j: uv_reg(reg, 0.0, 0.5), cap_uv1=lambda j: uv_reg(reg, 1.0, 0.5))

def fluff(pts_px, y, radii_px, n_rings=24, n_side=8, bumps=5, depth=0.8):
    path = catmull([P(a, b, y) for a, b in pts_px], n_rings + 2)
    rads = catmull([Vector((r, 0, 0)) for r in radii_px], n_rings + 2)
    rings, norms = [], []
    for i in range(1, n_rings + 1):
        c = path[i]
        t = (path[i + 1] - path[i - 1]).normalized()
        nz = Vector((-t.z, 0, t.x))
        s = (i - 1) / (n_rings - 1)
        r = rads[i].x * S * (0.96 + 0.04 * math.cos(2 * math.pi * bumps * s))
        ring, nr = [], []
        for j in range(n_side):
            a = 2 * math.pi * j / n_side
            dv = nz * math.cos(a) + FRONT * math.sin(a) * depth
            # soft scallops: only on the upper/outer side, fading out toward the pointed peak
            fade = max(0.0, 1 - max(0.0, s - 0.72) / 0.2)
            lump = 1 + SCALLOP * fade * max(0.0, -math.cos(a)) ** 1.5 * (0.5 + 0.5 * math.cos(2 * math.pi * bumps * s))
            ring.append(c + dv * r * lump); nr.append(dv)
        rings.append(ring); norms.append(nr)
    nR = len(rings)
    tube("fluff", rings, lambda r, j, jf, side: uv_reg("FLUFF_TEX", r / (nR - 1), 1.0 if (jf == n_side - 1 and j == 0) else j / n_side),
         cap0=path[0], cap1=path[-1], cap_uv0=lambda j: uv_reg("FLUFF_TEX", 0.0, 0.25), cap_uv1=lambda j: uv_reg("FLUFF_TEX", 1.0, 0.25))

def sphere(tag, c, r, strip_name, seg=6, rings=4, sq=(1, 1, 1), lo=0.0, hi=1.0):
    rr, nn = [], []
    for i in range(1, rings):
        ph = math.pi * i / rings
        ring, nr = [], []
        for j in range(seg):
            th = 2 * math.pi * j / seg
            n_ = Vector((math.sin(ph) * math.cos(th), math.sin(ph) * math.sin(th), math.cos(ph)))
            ring.append(c + Vector((n_.x * sq[0], n_.y * sq[1], n_.z * sq[2])) * r); nr.append(n_)
        rr.append(ring); nn.append(nr)
    tube(tag, rr, lambda a, j, jf, side: uv_strip(strip_name, shade(nn[a][j], lo, hi)),
         cap0=c + Vector((0, 0, r * sq[2])), cap1=c - Vector((0, 0, r * sq[2])),
         cap_uv0=lambda j: uv_strip(strip_name, shade(Vector((0, 0, 1)), lo, hi)),
         cap_uv1=lambda j: uv_strip(strip_name, shade(Vector((0, 0, -1)), lo, hi)))

def bell(c, h, w, tilt):
    prof = [(0.14, 0.94), (0.32, 0.84), (0.40, 0.62), (0.44, 0.38), (0.52, 0.16), (0.66, 0.05), (0.72, 0.0), (0.60, 0.04)]
    seg = 8
    tl = math.radians(tilt)
    up = Vector((math.sin(tl), 0, math.cos(tl))); sd = Vector((math.cos(tl), 0, -math.sin(tl)))
    rings, nn = [], []
    for (r, z) in prof:
        ring, nr = [], []
        for j in range(seg):
            a = 2 * math.pi * j / seg + math.pi / seg
            off = sd * (math.cos(a) * r * w) + FRONT * (math.sin(a) * r * w)
            ring.append(c + up * ((z - 0.5) * h) + off); nr.append(off.normalized() + up * 0.3)
        rings.append(ring); nn.append(nr)
    inner = c + up * ((0.3 - 0.5) * h)
    tube("bells", rings, lambda r, j, jf, side: uv_strip("GOLD", shade(nn[r][j], 0.05, 1.0)) if r < 7 else uv_strip("BELL_IN", 0.3),
         cap0=c + up * (0.5 * h), cap1=inner, cap_uv0=lambda j: uv_strip("GOLD", 0.85), cap_uv1=lambda j: uv_strip("BELL_IN", 0.0))
    sphere("bells", c + up * (0.55 * h), h * 0.1, "GOLD", seg=6, rings=3)
    sphere("bells", c + up * (-0.5 * h), h * 0.12, "GOLD", seg=6, rings=3, lo=0.0, hi=0.7)

def holly_leaf(c, ang, L, W, th):
    d = adir(ang); side = Vector((-d.z, 0, d.x))
    right, left = [], []
    k = 3
    for i in range(1, 2 * k):
        t = i / (2 * k)
        w = W * math.sin(math.pi * t) ** 0.6 * (1.3 if i % 2 == 1 else 0.8)
        p = c + d * (L * t)
        right.append((p + side * w, t, 1.0)); left.append((p - side * w, t, 0.0))
    outline = [(c, 0.0, 0.5)] + right + [(c + d * L, 1.0, 0.5)] + left[::-1]
    m = len(outline)
    mid = c + d * (L * 0.45)
    cos = [o[0] for o in outline] + [mid + FRONT * th * 1.3, mid - FRONT * th]
    faces, uvs = [], []
    for i in range(m):
        j = (i + 1) % m
        faces.append((m, j, i)); uvs.append([uv_reg("LEAF", 0.45, 0.5), uv_reg("LEAF", outline[j][1], outline[j][2]), uv_reg("LEAF", outline[i][1], outline[i][2])])
        faces.append((m + 1, i, j)); uvs.append([uv_reg("LEAF", 0.45, 0.5), uv_reg("LEAF", outline[i][1], outline[i][2]), uv_reg("LEAF", outline[j][1], outline[j][2])])
    add("holly", cos, faces, uvs)

def star(c, R, th, rot=0.0, rim=True):
    pts = []
    for i in range(10):
        a = math.radians(90 + rot + 36 * i)
        r = R if i % 2 == 0 else R * 0.48
        pts.append(c + Vector((math.cos(a) * r, 0, math.sin(a) * r)))
    if rim:
        fr = [p + FRONT * th * 0.35 for p in pts]; bk = [p - FRONT * th * 0.35 for p in pts]
    else:
        fr = bk = pts
    cos = (fr + bk) if rim else pts
    f = len(cos); cos += [c + FRONT * th, c - FRONT * th * 0.8]
    faces, uvs = [], []
    def ou(p):
        q = p - c
        return uv_strip("GOLD", shade(Vector((q.x, -0.5 * R, q.z)), 0.25, 0.9))
    for i in range(10):
        j = (i + 1) % 10
        faces.append((f, j, i)); uvs.append([uv_strip("GOLD", 0.98), ou(cos[j]), ou(cos[i])])
        bi, bj = (i + 10, j + 10) if rim else (i, j)
        faces.append((f + 1, bi, bj)); uvs.append([uv_strip("GOLD", 0.35), ou(cos[bi]), ou(cos[bj])])
        if rim:
            faces.append((i, j, j + 10, i + 10)); uvs.append([uv_strip("GOLD", 0.55)] * 4)
    add("stars", cos, faces, uvs)

def chain(pts, seg_len, r=0.032):
    path = catmull(pts, 40)
    L = sum((path[i + 1] - path[i]).length for i in range(len(path) - 1))
    n = max(2, round(L / seg_len))
    # resample evenly
    acc = [0.0]
    for i in range(len(path) - 1):
        acc.append(acc[-1] + (path[i + 1] - path[i]).length)
    def at(s):
        for i in range(len(path) - 1):
            if acc[i + 1] >= s:
                k = (s - acc[i]) / max(acc[i + 1] - acc[i], 1e-9)
                return path[i].lerp(path[i + 1], k), (path[i + 1] - path[i]).normalized()
        return path[-1], (path[-1] - path[-2]).normalized()
    rings = []
    for i in range(n + 1):
        c, d = at(L * i / n)
        s1 = Vector((-d.z, 0, d.x)).normalized()
        if s1.length < 0.5: s1 = Vector((1, 0, 0))
        ring = []
        for j in range(3):
            a = 2 * math.pi * j / 3 - math.pi / 2
            ring.append(c + (s1 * math.cos(a) + FRONT * math.sin(a)) * r)
        rings.append(ring)
    tube("chains", rings, lambda rr, j, jf, side: uv_reg("CHAIN", float(side), 0.2 + 0.3 * j),
         cap0=path[0], cap1=path[-1], cap_uv0=lambda j: uv_reg("CHAIN", 0.25, 0.5), cap_uv1=lambda j: uv_reg("CHAIN", 0.25, 0.5))

# ================================================================== left half
def build_half():
    # layout from ref2 (680x675 front picture): feathers fan down-left from under the fluff arch
    # feathers hang from a base curve just under the fluff arch: straight down near the bow, out to the left at the top
    W, R = "F_WHITE", "F_RED_MID"
    base_px = [(252, 300), (226, 218), (186, 168), (138, 138), (98, 132)]
    dir_deg = [270, 249, 226, 207, 196]
    len_px = [205, 280, 280, 205, 110]
    rows = [  # count, length scale, half width px, y, inward shift px, regions (cycled)
        (9, 1.0, 42, 0.46, 0, (W, R)),
        (8, 0.8, 40, 0.26, 4, ("F_RED_MID",)),
        (7, 0.6, 38, 0.06, 8, ("F_RED_FRONT",)),
        (5, 0.4, 34, -0.12, 12, ("F_RED_FRONT",)),
    ]
    def lerp_list(vals, s_):
        f = s_ * (len(vals) - 1); i = min(int(f), len(vals) - 2); k = f - i
        a, b = vals[i], vals[i + 1]
        if isinstance(a, tuple):
            return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)
        return a + (b - a) * k
    for cnt, ls, hw, yy, shift, regs in rows:
        for i in range(cnt):
            s_ = (i + 0.5 * (rows.index((cnt, ls, hw, yy, shift, regs)) % 2)) / cnt
            s_ = min(max(s_, 0.0), 1.0)
            bx, by = lerp_list(base_px, s_)
            ang = lerp_list(dir_deg, s_)
            Lp = lerp_list(len_px, s_) * ls + 30 * (1 - ls)
            base = P(bx, by) + adir(ang) * (shift * S)
            base.y = yy + 0.03 * i
            feather(base, ang, Lp * S, hw * S, 0.045, -16, regs[i % len(regs)])
    # thick white fluff arch: from the bow up to the rounded top, curling down over the outer edge
    fluff([(266, 262), (254, 214), (226, 166), (186, 124), (140, 96), (100, 86), (72, 98), (56, 124), (48, 150)], -0.28,
          [24, 30, 34, 36, 36, 35, 30, 20, 8], n_rings=22, n_side=10, bumps=5, depth=0.85)
    # holly (3 leaves fanning up) + 3 berries, bell hanging under it
    H = P(196, 272, -0.78)
    for ang, L in [(165, 56), (95, 52), (25, 56)]:
        holly_leaf(H, ang, L * S, 17 * S, 0.05)
    for dx, dz in [(-11, -2), (11, -1), (0, 10)]:
        sphere("berries", H + Vector((dx * S, -0.14, dz * S)), 11 * S, "BERRY", seg=6, rings=3)
    bell(P(201, 348, -0.72), 82 * S, 80 * S, 10)
    # small star sitting on the fluff
    star(P(156, 140, -0.86), 17 * S, 0.06, rot=-8, rim=False)
    # chains hang from hooks set into the bottom edge of the feathers
    def hook(px):
        x = (px - 340) * S
        near = [p for p in FPTS if abs(p.x - x) < 0.09]
        low = min(near, key=lambda p: p.z)
        front = min(p.y for p in near if p.z < low.z + 0.25)
        return Vector((x, front - 0.04, low.z + 0.1))
    A = hook(240); B = hook(118)
    sphere("chains", A, 0.065, "GOLD", seg=6, rings=3)
    sphere("chains", B, 0.065, "GOLD", seg=6, rings=3)
    mid = (A + B) / 2 + Vector((0, -0.02, -0.36))
    chain([A, A.lerp(mid, 0.5) + Vector((0, 0, -0.12)), mid, B.lerp(mid, 0.5) + Vector((0, 0, -0.12)), B], 16 * S)
    s2 = P(245, 545, A.y); s1 = P(140, 572, B.y)
    chain([A, A + Vector((0.0, 0, -0.25)), s2 + Vector((0, 0, 20 * S))], 16 * S)
    chain([B, B + Vector((0.08, 0, -0.35)), s1 + Vector((0, 0, 20 * S))], 16 * S)
    star(s1, 23 * S, 0.09, rot=4)
    star(s2, 23 * S, 0.09, rot=-6)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== bow (centre)
K = P(350, 300, -0.9)
def bow_loop(sgn):
    # solid folded loop (fan shape) - stripes run along its top and bottom edges like the ref
    end = K + Vector((sgn * 92 * S, 0.06, 4 * S))
    ax = end - K; L = ax.length; ax.normalize()
    up = Vector((-ax.z, 0, ax.x))
    if up.z < 0: up = -up
    H, D = 46 * S, 0.17
    prof = [(0.0, 0.34), (0.22, 0.55), (0.5, 0.82), (0.78, 1.0), (0.94, 0.98)]
    n = 10
    rings = []
    for t, h in prof:
        c = K + ax * (L * t)
        ring = []
        for j in range(n):
            a = 2 * math.pi * j / n
            fold = 1 - 0.35 * max(0.0, math.cos(a)) ** 3 * math.sin(math.pi * t)   # pressed-in centre (fold)
            ring.append(c + FRONT * (math.cos(a) * D * h * fold) + up * (math.sin(a) * H * h))
        rings.append(ring)
    tube("bow", rings, lambda r, j, jf, side: uv_reg("RIBBON", 0.5, 0.5 - 0.5 * math.sin(2 * math.pi * j / n)),
         cap0=K + ax * 0.02, cap1=K + ax * (L * 0.995),
         cap_uv0=lambda j: uv_reg("RIBBON", 0.5, 0.5), cap_uv1=lambda j: uv_reg("RIBBON", 0.5, 0.5))

def bow_tail(sgn):
    pts = [K + Vector((sgn * 0.05, 0.02, -0.1)), K + Vector((sgn * 0.42, -0.02, -0.62)), K + Vector((sgn * 0.85, 0.0, -1.2)),
           K + Vector((sgn * 1.22, 0.04, -1.72))]
    path = catmull(pts, 8)
    cs, ss, ws = [], [], []
    for i, c in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        cs.append(c); ss.append(Vector((-t.z, 0, t.x))); ws.append(0.24 + 0.03 * i / (len(path) - 1))
    rings = band_rings(cs, ss, ws, [0.045] * len(cs), [0.045] * len(cs))
    # V notch: the two edge points of the last ring reach further down than the centre
    t_end = (path[-1] - path[-2]).normalized()
    rings[-1][0] = rings[-1][0] + t_end * 0.14
    rings[-1][2] = rings[-1][2] + t_end * 0.14
    tube("bow", rings, lambda r, j, jf, side: uv_reg("RIBBON", r / 7, BAND_V[j]),
         cap0=path[0], cap1=path[-1] - t_end * 0.02,
         cap_uv0=lambda j: uv_reg("RIBBON", 0.0, 0.5), cap_uv1=lambda j: uv_reg("RIBBON", 1.0, 0.5))

for sgn in (-1, 1):
    bow_tail(sgn)
    bow_loop(sgn)
# knot: squashed sphere, ribbon bands down its left/right sides
kc = K + Vector((0, -0.1, 0))
kr, ksq = 0.24, (0.85, 0.7, 1.2)
rr, uu = [], []
for i in range(1, 5):
    ph = math.pi * i / 5
    ring = []
    for j in range(8):
        th = 2 * math.pi * j / 8
        n_ = Vector((math.sin(ph) * math.cos(th), math.sin(ph) * math.sin(th), math.cos(ph)))
        ring.append(kc + Vector((n_.x * ksq[0], n_.y * ksq[1], n_.z * ksq[2])) * kr)
    rr.append(ring)
tube("bow", rr, lambda r, j, jf, side: uv_reg("KNOT", 0.5 + 0.5 * (rr[r][j].x - kc.x) / (kr * ksq[0]), 0.5),
     cap0=kc + Vector((0, 0, kr * ksq[2])), cap1=kc - Vector((0, 0, kr * ksq[2])),
     cap_uv0=lambda j: uv_reg("KNOT", 0.5, 0.5), cap_uv1=lambda j: uv_reg("KNOT", 0.5, 0.5))

# ================================================================== shaping + finish
for v in bm.verts:
    x, y, z = v.co
    v.co.y = y + 0.055 * x * x + 0.05 * max(0.0, -z) ** 2      # outer tips sweep back, lower part curls back a little
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
me = bpy.data.meshes.new("XmasWings")
bm.to_mesh(me); bm.free()
ob = bpy.data.objects.new("XmasWings", me)
bpy.context.scene.collection.objects.link(ob)
for p in me.polygons:
    p.use_smooth = True

# save texture
img = bpy.data.images.new("XmasWings_Tex", T, T, alpha=False)
rgba = np.ones((T, T, 4), dtype=np.float32)
rgba[..., :3] = IMG
img.pixels.foreach_set(rgba[::-1].ravel())       # Blender rows start at the bottom
img.filepath_raw = os.path.join(OUT, "XmasWings_v7_Tex.png")
img.file_format = 'PNG'
img.save()

mat = bpy.data.materials.new("XmasWings_Mat")
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img
nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.5
me.materials.append(mat)

me.calc_loop_triangles()
xs = [v.co for v in me.vertices]
lo = [min(v[i] for v in xs) for i in range(3)]; hi = [max(v[i] for v in xs) for i in range(3)]
print("TRIS", len(me.loop_triangles), COUNT)
print("SIZE studs  X %.2f  Z %.2f  Y %.2f" % (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
print("BOUNDS", [round(a, 2) for a in lo], [round(a, 2) for a in hi])
b2 = bmesh.new(); b2.from_mesh(me)
print("NON_MANIFOLD_EDGES", sum(1 for e in b2.edges if not e.is_manifold))
b2.free()

bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "XmasWings_v7.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "XmasWings_v7.fbx"), use_selection=True, path_mode='COPY',
                         embed_textures=True, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_ALL')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "XmasWings_v7.glb"), export_format='GLB', use_selection=True)

# ================================================================== previews (5 views like the ref sheet) + contact sheet
scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
sh = scn.display.shading
sh.color_type = 'TEXTURE'; sh.light = 'STUDIO'
sh.show_cavity = False; sh.show_shadows = False
scn.view_settings.view_transform = 'Standard'
scn.render.resolution_x, scn.render.resolution_y = 640, 460
scn.world = scn.world or bpy.data.worlds.new("W")
scn.world.color = (0.05, 0.05, 0.06)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = 'ORTHO'
tgt = Vector((0, 0, 0.0))
views = [("front", (0, -1, 0), 9.6), ("back", (0, 1, 0), 9.6), ("side", (-1, 0, 0), 9.6),
         ("threequarter", (-0.75, -0.65, 0.25), 9.8), ("top", (0, -0.25, 1), 9.6)]
tiles = []
for tag, dv, osc in views:
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = osc * 1.12
    up = 'Y' if tag != "top" else 'Y'
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    path = os.path.join(OUT, f"v7_{tag}.png")
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)
    tiles.append(path)
# contact sheet 3x2
W, Hh = 640, 460
sheet = np.zeros((Hh * 2, W * 3, 4), dtype=np.float32); sheet[..., 3] = 1
for k, pth in enumerate(tiles):
    im = bpy.data.images.load(pth)
    a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
    r, c = divmod(k, 3)
    sheet[(1 - r) * Hh:(2 - r) * Hh, c * W:(c + 1) * W] = a[:Hh, :W]
si = bpy.data.images.new("Sheet", W * 3, Hh * 2, alpha=False)
si.pixels.foreach_set(sheet.ravel())
si.filepath_raw = os.path.join(OUT, "v7_sheet.png"); si.file_format = 'PNG'; si.save()
print("DONE")
