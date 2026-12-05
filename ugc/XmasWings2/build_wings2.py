# Christmas Bow Wings (UGC Back accessory) - new design from ref.png (2026-12-02).
#   blender.exe -b --factory-startup -P build_wings2.py -- <absolute outdir> <tag>
# Units: 1 Blender unit = 1 stud. X = width, Z = up, the decorated side (bows) faces -Y (same as XmasWings v5n).
# Ref = ref_front_2x.png pixels (front panel of ref.png, cropped at (0,20) and scaled x2):
#   x = (px - 600) * S, z = (425 - py) * S. Left wing built, right wing mirrored.
# UGC: one mesh, <= 4000 tris, closed shells, one 1024 texture atlas.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.dirname(os.path.abspath(__file__))
TAG = ARGS[1] if len(ARGS) > 1 else "w2"
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.0072
def P(px, py, y=0.0):
    return Vector(((px - 600) * S, y, (425 - py) * S))

FRONT = Vector((0, -1, 0))
LIGHT = Vector((-0.35, -0.75, 0.55)).normalized()

# ================================================================== texture atlas (numpy, origin top-left)
T = 1024
IMG = np.ones((T, T, 3), dtype=np.float32) * 0.5
REG = {}

def region(name, x, y, w, h):
    REG[name] = (x, y, w, h)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return (xx + 0.5) / w, (yy + 0.5) / h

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

def mix(col, rgb, k):
    return col * (1 - k) + np.array(rgb, dtype=np.float32) / 255 * k

# u = root..tip, v = across (0.5 = middle of the feather, 0/1 = side edges, front and back alike)
def white_feather(name, y, blush, root):
    u, v = region(name, 0, y, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = np.ones(u.shape + (3,), dtype=np.float32)
    # clay-like soft pink toward the side edges (Roblox sun washes faint pink out, so paint it strong)
    e = (np.clip((a - 0.35) / 0.65, 0, 1) ** 1.6)[..., None]
    col = mix(col, blush, e * 0.75)
    # shadow at the root where it tucks under the feather above
    r = (np.clip((0.35 - u) / 0.35, 0, 1) ** 1.3)[..., None]
    col = mix(col, root, r * 0.7)
    # a little pink at the rounded tip
    t = (np.clip((u - 0.8) / 0.2, 0, 1) ** 2)[..., None]
    col = mix(col, blush, t * 0.35)
    # soft highlight
    hl = (np.exp(-((v - 0.42) / 0.16) ** 2) * np.exp(-((u - 0.55) / 0.25) ** 2))[..., None]
    col = col * (1 - hl * 0.6) + hl * 0.6
    put(name, col)
white_feather("F_WHITE", 0, (240, 178, 204), (214, 160, 196))

def bird_feather(name, x, y, stops, edge, shaft, root):
    # w2v8: real-feather look: thin shaft down the middle, fine barbs slanting to the tip, darker edge
    u, v = region(name, x, y, 512, 128)
    rng = np.random.default_rng(x + y)
    a = np.abs(v - 0.5) * 2
    col = lerp3(stops, u)
    e = (np.clip((a - 0.45) / 0.55, 0, 1) ** 1.6)[..., None]
    col = mix(col, edge, e * 0.7)
    r = (np.clip((0.3 - u) / 0.3, 0, 1) ** 1.3)[..., None]
    col = mix(col, root, r * 0.6)
    ph = (u * 26 - a * 4.0 + rng.uniform(0, 1)) % 1.0
    barb = (np.exp(-((ph - 0.5) / 0.14) ** 2) * (u > 0.1) * (a > 0.08) * (a < 0.95))[..., None]
    col = col * (1 - barb * 0.1)
    hl = (np.exp(-((v - 0.36) / 0.12) ** 2) * np.exp(-((u - 0.5) / 0.3) ** 2))[..., None]
    col = col * (1 - hl * 0.35) + hl * 0.35
    ra = (np.exp(-((v - 0.5) / 0.022) ** 2) * (u > 0.04) * (u < 0.9))[..., None] * 0.6
    col = mix(col, shaft, ra)
    put(name, col)
bird_feather("F_WHITE_T", 0, 256, [(0, (246, 236, 246)), (0.6, (255, 252, 255)), (1, (250, 226, 238))], (236, 168, 200), (226, 190, 214), (210, 160, 196))
bird_feather("F_RED_T", 512, 128, [(0, (150, 10, 26)), (0.35, (212, 22, 36)), (0.85, (228, 32, 42)), (1, (238, 60, 56))], (150, 8, 26), (250, 140, 130), (120, 6, 22))

def red_feather():
    u, v = region("F_RED", 0, 128, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (150, 10, 26)), (0.3, (214, 22, 36)), (0.8, (226, 30, 40)), (1, (236, 52, 52))], u)
    e = (np.clip((a - 0.6) / 0.4, 0, 1) ** 1.5)[..., None]
    col = mix(col, (160, 10, 28), e * 0.6)
    hl = (np.exp(-((v - 0.38) / 0.1) ** 2) * np.exp(-((u - 0.55) / 0.28) ** 2))[..., None]
    col = mix(col, (255, 140, 130), hl * 0.6)
    put("F_RED", col)
red_feather()

def bow_sprite():
    # v across the ribbon: gold rim | satin red | gold rim
    u, v = region("BOW", 0, 384, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (232, 40, 50)), (0.5, (218, 28, 42)), (0.78, (186, 16, 32)), (1, (186, 16, 32))], a)
    sh = np.exp(-((a - 0.35) / 0.14) ** 2)[..., None] * 0.3
    col = mix(col, (255, 150, 150), sh)
    col[a > 0.8] = np.array((246, 196, 70)) / 255
    col[a > 0.93] = np.array((196, 130, 26)) / 255
    put("BOW", col)
bow_sprite()

def leaf_sprite():
    u, v = region("LEAF", 512, 0, 512, 96)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (70, 168, 64)), (0.6, (36, 130, 50)), (1, (18, 86, 38))], a)
    vein = np.exp(-((v - 0.5) / 0.03) ** 2) * (u < 0.92)
    col = mix(col, (150, 210, 110), vein[..., None] * 0.6)
    sh = np.exp(-((v - 0.32) / 0.1) ** 2)[..., None] * 0.25
    col = mix(col, (190, 236, 150), sh)
    put("LEAF", col)
leaf_sprite()

STRIP_Y = 512
def strip(name, stops):
    global STRIP_Y
    region(name, 0, STRIP_Y, 1024, 32)
    u = np.mgrid[0:32, 0:1024][1].astype(np.float32) / 1023
    put(name, lerp3(stops, u))
    STRIP_Y += 32
strip("PUFF", [(0, (214, 166, 200)), (0.4, (240, 214, 232)), (0.75, (252, 246, 252)), (1, (255, 255, 255))])
strip("GOLD", [(0, (110, 62, 8)), (0.35, (176, 112, 18)), (0.6, (214, 150, 30)), (0.85, (246, 196, 60)), (0.95, (252, 214, 96)), (1, (255, 240, 190))])
strip("BERRY", [(0, (120, 6, 18)), (0.5, (206, 20, 34)), (0.85, (246, 70, 80)), (1, (255, 190, 190))])
strip("BELL_IN", [(0, (50, 28, 4)), (1, (110, 66, 12))])
strip("REDS", [(0, (130, 8, 24)), (0.5, (204, 22, 38)), (1, (246, 70, 70))])

def uv_reg(name, u, v):
    x, y, w, h = REG[name]
    u = min(max(u, 0.0), 1.0); v = min(max(v, 0.0), 1.0)
    return ((x + 1 + u * (w - 2)) / T, 1.0 - (y + 1 + v * (h - 2)) / T)

def uv_strip(name, u):
    return uv_reg(name, u, 0.5)

def shade(n, lo=0.0, hi=1.0):
    return lo + (hi - lo) * (0.5 + 0.5 * n.normalized().dot(LIGHT))

# ================================================================== mesh helpers
bm = bmesh.new()
UVL = bm.loops.layers.uv.new("UVMap")
COUNT = {}

def add(tag, cos, faces, uvs):
    vs = [bm.verts.new(c) for c in cos]
    for f, fu in zip(faces, uvs):
        try:
            face = bm.faces.new([vs[i] for i in f])
        except ValueError:
            continue
        for lp, uv in zip(face.loops, fu):
            lp[UVL].uv = uv
        COUNT[tag] = COUNT.get(tag, 0) + len(f) - 2

def tube(tag, rings, ring_uv, cap0=None, cap1=None, cap_uv0=None, cap_uv1=None):
    n = len(rings[0]); R = len(rings)
    cos = [p for r in rings for p in r]
    faces, uvs = [], []
    for r in range(R - 1):
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((r * n + j, r * n + j2, (r + 1) * n + j2, (r + 1) * n + j))
            uvs.append([ring_uv(r, j), ring_uv(r, j2), ring_uv(r + 1, j2), ring_uv(r + 1, j)])
    if cap0 is not None:
        i0 = len(cos); cos.append(cap0)
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((i0, j2, j)); uvs.append([cap_uv0, ring_uv(0, j2), ring_uv(0, j)])
    if cap1 is not None:
        i1 = len(cos); cos.append(cap1)
        L = (R - 1) * n
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((i1, L + j, L + j2)); uvs.append([cap_uv1, ring_uv(R - 1, j), ring_uv(R - 1, j2)])
    add(tag, cos, faces, uvs)

def adir(deg):
    a = math.radians(deg)
    return Vector((math.cos(a), 0, math.sin(a)))

# ================================================================== parts
FT = (0.06, 0.32, 0.62, 0.9)
FW = (0.72, 1.0, 0.95, 0.68)        # width along the feather: chubby middle, round tip
FTH = (0.8, 1.0, 0.92, 0.66)

TAPER = ((0.04, 0.25, 0.5, 0.75, 0.92), (0.55, 0.95, 1.0, 0.68, 0.28), (0.7, 1.0, 0.9, 0.6, 0.3), 0.03)
ROUND = None

def feather(base_px, tip_px, bend, hw_px, th, y, reg, tip_y=0.0, prof=None):
    """Chubby rounded feather on a curved (quadratic) centre line. bend > 0 bulges to the left of base->tip."""
    b = P(*base_px, y); t_ = P(*tip_px, y + tip_y)
    d = t_ - b; L = d.length
    perp = Vector((-d.z, 0, d.x)).normalized()
    ctrl = (b + t_) / 2 + perp * (bend * L)
    def bez(t):
        return b * (1 - t) ** 2 + ctrl * (2 * (1 - t) * t) + t_ * (t * t)
    def tan(t):
        return ((ctrl - b) * (2 * (1 - t)) + (t_ - ctrl) * (2 * t)).normalized()
    ft, fw, fth, ext = prof if prof else (FT, FW, FTH, 0.06)
    n = 6
    rings = []
    for t, wf, tf in zip(ft, fw, fth):
        c = bez(t); dd = tan(t); s = Vector((-dd.z, 0, dd.x))
        w = hw_px * S * wf
        ring = []
        for j in range(n):
            a = 2 * math.pi * j / n
            sa = math.sin(a)
            ring.append(c + s * (math.cos(a) * w) + FRONT * (sa * th * tf * (1.0 if sa > 0 else 0.8)))
        rings.append(ring)
    V = [0.5 + 0.5 * math.cos(2 * math.pi * j / n) for j in range(n)]
    tube("feathers", rings, lambda r, j: uv_reg(reg, ft[r], V[j]),
         cap0=bez(0.0), cap1=t_ + tan(1.0) * (ext * L), cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 1.0, 0.5))
    return bez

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
    tube(tag, rr, lambda a, j: uv_strip(strip_name, shade(nn[a][j], lo, hi)),
         cap0=c + Vector((0, 0, r * sq[2])), cap1=c - Vector((0, 0, r * sq[2])),
         cap_uv0=uv_strip(strip_name, shade(Vector((0, 0, 1)), lo, hi)),
         cap_uv1=uv_strip(strip_name, shade(Vector((0, 0, -1)), lo, hi)))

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
    tube("bells", rings, lambda r, j: uv_strip("GOLD", shade(nn[r][j], 0.05, 0.95)) if r < 7 else uv_strip("BELL_IN", 0.3),
         cap0=c + up * (0.5 * h), cap1=c + up * (-0.2 * h), cap_uv0=uv_strip("GOLD", 0.85), cap_uv1=uv_strip("BELL_IN", 0.0))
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

def star(c, R, th, rot=0.0):
    pts = []
    for i in range(10):
        a = math.radians(90 + rot + 36 * i)
        r = R if i % 2 == 0 else R * 0.48
        pts.append(c + Vector((math.cos(a) * r, 0, math.sin(a) * r)))
    fr = [p + FRONT * th * 0.35 for p in pts]; bk = [p - FRONT * th * 0.35 for p in pts]
    cos = fr + bk + [c + FRONT * th, c - FRONT * th]
    faces, uvs = [], []
    def ou(p):
        q = p - c
        return uv_strip("GOLD", shade(Vector((q.x, -0.5 * R, q.z)), 0.2, 0.8))
    for i in range(10):
        j = (i + 1) % 10
        faces.append((20, j, i)); uvs.append([uv_strip("GOLD", 0.9), ou(cos[j]), ou(cos[i])])
        faces.append((21, i + 10, j + 10)); uvs.append([uv_strip("GOLD", 0.5), ou(cos[i + 10]), ou(cos[j + 10])])
        faces.append((i, j, j + 10, i + 10)); uvs.append([uv_strip("GOLD", 0.6)] * 4)
    add("stars", cos, faces, uvs)

def rod(pts, r=0.018):
    rings = []
    for i, c in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s1 = Vector((-d.z, 0, d.x)).normalized()
        rings.append([c + (s1 * math.cos(a) + FRONT * math.sin(a)) * r for a in (0, 2.094, 4.189)])
    tube("strings", rings, lambda rr, j: uv_strip("GOLD", 0.55 + 0.15 * j),
         cap0=pts[0], cap1=pts[-1], cap_uv0=uv_strip("GOLD", 0.6), cap_uv1=uv_strip("GOLD", 0.6))

# bow ribbon cross-section (front factor, height factor, v across): gold rims at top/bottom edges
RR = [(0.0, 1.0, 0.0), (0.8, 0.72, 0.16), (1.0, 0.0, 0.5), (0.8, -0.72, 0.84),
      (0.0, -1.0, 1.0), (-0.8, -0.72, 0.84), (-1.0, 0.0, 0.5), (-0.8, 0.72, 0.16)]

def ribbon(centres, ups, fronts, hh, tt, ts, cap0, cap1):
    rings = [[c + f * (ff * t) + u_ * (hf * h) for ff, hf, _ in RR] for c, u_, f, h, t in zip(centres, ups, fronts, hh, tt)]
    tube("bow", rings, lambda r, j: uv_reg("BOW", ts[r], RR[j][2]),
         cap0=cap0, cap1=cap1, cap_uv0=uv_reg("BOW", 0.0, 0.5), cap_uv1=uv_reg("BOW", 1.0, 0.5))
    return rings

def bow_loop(K, ang, L, H):
    d = adir(ang); up = Vector((-d.z, 0, d.x))
    if up.z < 0: up = -up
    ts = [0.08, 0.4, 0.74, 0.95]
    hh = [0.1 * H, 0.62 * H, 1.0 * H, 0.86 * H]
    tt = [0.06, 0.1, 0.13, 0.1]
    cs = [K + d * (L * t) + FRONT * (0.05 * math.sin(math.pi * t)) for t in ts]
    ribbon(cs, [up] * 4, [FRONT] * 4, hh, tt, ts, K + d * 0.03, K + d * L + FRONT * 0.02)

def bow_tail(K, ang, L, H):
    dr = adir(ang); side = Vector((-dr.z, 0, dr.x))
    ts = [0.05, 0.45, 0.85, 1.0]
    cs, ups, fronts, hh, tt = [], [], [], [], []
    for t in ts:
        cs.append(K + dr * (L * t) + side * (0.05 * math.sin(math.pi * t)) + FRONT * (0.04 * math.sin(math.pi * t)))
        tw = 0.25 * t * (1 if dr.x > 0 else -1)
        ups.append(side * math.cos(tw) + FRONT * math.sin(tw))
        fronts.append(FRONT * math.cos(tw) - side * math.sin(tw))
        hh.append(H * (0.85 + 0.25 * t)); tt.append(0.04)
    rings = [[c + f * (ff * t) + u_ * (hf * h) for ff, hf, _ in RR] for c, u_, f, h, t in zip(cs, ups, fronts, hh, tt)]
    for j, (ff, hf, vv) in enumerate(RR):           # swallowtail V notch at the end
        rings[-1][j] = rings[-1][j] + dr * (0.24 * abs(hf) ** 1.5)
    tube("bow", rings, lambda r, j: uv_reg("BOW", ts[r], RR[j][2]),
         cap0=cs[0] - dr * 0.04, cap1=cs[-1] + dr * 0.02,
         cap_uv0=uv_reg("BOW", 0.0, 0.5), cap_uv1=uv_reg("BOW", 1.0, 0.5))

def bow(K):
    bow_tail(K + Vector((-0.06, 0.03, -0.08)), 242, 2.0, 0.24)
    bow_tail(K + Vector((0.06, 0.03, -0.08)), 288, 1.6, 0.24)   # w2v9: stays inside the inner fan
    bow_loop(K, 170, 1.25, 0.56)
    bow_loop(K, 14, 1.12, 0.5)
    kc = K + FRONT * 0.1                              # knot: short upright ribbon band, gold rims left/right
    zs = [-0.2, 0.2]
    rings = [[kc + Vector((0, 0, z)) + FRONT * (ff * 0.15) + Vector((1, 0, 0)) * (hf * 0.17) for ff, hf, _ in RR] for z in zs]
    tube("bow", rings, lambda r, j: uv_reg("BOW", 0.5, RR[j][2]),
         cap0=kc + Vector((0, 0, -0.26)), cap1=kc + Vector((0, 0, 0.26)),
         cap_uv0=uv_reg("BOW", 0.5, 0.5), cap_uv1=uv_reg("BOW", 0.5, 0.5))

# ================================================================== left wing
YF = -0.02      # front fan depth
def build_half():
    # w2v8 (user): two layers. Inner (back) layer = wide, tapered real-feather shapes packed with no gaps
    # (the bow must not show through from behind); outer (front) layer = chubby white, shorter than the inner one.
    # No holly, no berries.
    C = (400, 350)
    def ray(ang, r):
        return (C[0] + math.cos(math.radians(ang)) * r, C[1] - math.sin(math.radians(ang)) * r)
    REACH = [(8, 178), (36, 182), (66, 198), (95, 235), (112, 300), (128, 385), (144, 372), (160, 352),
             (176, 336), (192, 320), (208, 308), (224, 335), (240, 405), (256, 430), (272, 350), (290, 275)]
    def reach(ang):
        for (a0, l0), (a1, l1) in zip(REACH, REACH[1:]):
            if a0 <= ang <= a1:
                return l0 + (l1 - l0) * (ang - a0) / (a1 - a0)
        return REACH[-1][1]
    RED_IN = {144, 176, 208}
    YI = YF + 0.14
    for i, (ang, L) in enumerate(REACH):
        reg = "F_RED_T" if ang in RED_IN else "F_WHITE_T"
        hw = 40 if L < 250 else 50
        feather(ray(ang, 25), ray(ang, L), -0.06, hw, 0.11, YI + (0.035 if i % 2 else 0.0), reg, tip_y=0.04, prof=TAPER)
    # outer layer: chubby white, ~62% of the inner reach so the inner tips show all round
    for i, ang in enumerate((120, 150, 180, 205, 230, 252, 275)):
        feather(ray(ang, 20), ray(ang, reach(ang) * 0.62), 0.06, 52, 0.14, YF - 0.06 - (0.03 if i % 2 else 0.0), "F_WHITE")
    # fur cuff where the band enters + one puff over the root
    sphere("puffs", P(*C, YI + 0.1), 0.3, "PUFF", sq=(1.0, 0.6, 1.0))        # w2v9: plugs the hub on the back (knot showed through)
    sphere("puffs", P(550, 440, -0.02), 0.32, "PUFF", sq=(0.8, 0.9, 1.1))
    # --- bow + bell
    K = P(395, 345, YF - 0.38)
    bow(K)
    bell(P(405, 432, YF - 0.6), 0.95, 0.64, 4)
    # --- gold strings with hanging stars (start inside a feather so they never float)
    s1 = P(155, 600, YF - 0.04)
    rod([P(179, 467, YI - 0.06), P(165, 535, YF - 0.06), s1 + Vector((0, 0, 0.2))])
    star(s1, 40 * S, 0.08, rot=6)
    s2 = P(335, 715, YF - 0.12)
    rod([P(345, 520, YI - 0.06), P(338, 620, YF - 0.12), s2 + Vector((0, 0, 0.2))])
    star(s2, 42 * S, 0.08, rot=-4)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== centre band (red strap, gold rings)
def box_x(x0, x1, hz, hy, zc, yc, name, uvf):
    rings = [[Vector((x, yc, zc)) + FRONT * (ff * hy) + Vector((0, 0, 1)) * (hf * hz) for ff, hf, _ in RR] for x in (x0, x1)]
    tube(name, rings, uvf, cap0=Vector((x0, yc, zc)), cap1=Vector((x1, yc, zc)),
         cap_uv0=uvf(0, 2), cap_uv1=uvf(0, 2))
zb = P(600, 425).z
box_x(-0.55, 0.55, 0.17, 0.1, zb, -0.02, "band", lambda r, j: uv_strip("REDS", 0.55 + 0.4 * RR[j][0] * 0.5 + 0.2 * RR[j][1]))
for sx in (-1, 1):
    box_x(sx * 0.3 - 0.04, sx * 0.3 + 0.04, 0.2, 0.13, zb, -0.02, "band", lambda r, j: uv_strip("GOLD", 0.55 + 0.3 * RR[j][1]))

# ================================================================== shaping + finish
for v in bm.verts:
    v.co.y = v.co.y + 0.04 * max(0.0, -v.co.z) ** 2      # lower part curls back a little
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.faces.ensure_lookup_table()
seen = set(); flipped = 0
for f0 in bm.faces:
    if f0.index in seen: continue
    stack, comp = [f0], []
    seen.add(f0.index)
    while stack:
        g = stack.pop(); comp.append(g)
        for e in g.edges:
            for h in e.link_faces:
                if h.index not in seen:
                    seen.add(h.index); stack.append(h)
    vol = 0.0
    for g in comp:
        vs = [l.vert.co for l in g.loops]
        for i in range(1, len(vs) - 1):
            vol += vs[0].dot(vs[i].cross(vs[i + 1])) / 6
    if vol < 0:
        bmesh.ops.reverse_faces(bm, faces=comp, flip_multires=False)
        flipped += 1
print("FLIPPED_SHELLS", flipped)
me = bpy.data.meshes.new("XmasBowWings")
bm.to_mesh(me); bm.free()
ob = bpy.data.objects.new("XmasBowWings", me)
bpy.context.scene.collection.objects.link(ob)
for p in me.polygons:
    p.use_smooth = True

img = bpy.data.images.new("XmasBowWings_Tex", T, T, alpha=False)
rgba = np.ones((T, T, 4), dtype=np.float32)
rgba[..., :3] = IMG
img.pixels.foreach_set(rgba[::-1].ravel())
img.filepath_raw = os.path.join(OUT, f"XmasBowWings_{TAG}_Tex.png")
img.file_format = 'PNG'
img.save()
mat = bpy.data.materials.new("XmasBowWings_Mat")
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
b2 = bmesh.new(); b2.from_mesh(me)
print("NON_MANIFOLD_EDGES", sum(1 for e in b2.edges if not e.is_manifold))
b2.free()

bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, f"XmasBowWings_{TAG}.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"XmasBowWings_{TAG}.fbx"), use_selection=True, path_mode='COPY',
                         embed_textures=True, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_ALL')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"XmasBowWings_{TAG}.glb"), export_format='GLB', use_selection=True)

# ================================================================== previews: the ref's 5 views
scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
sh = scn.display.shading
sh.color_type = 'TEXTURE'; sh.light = 'STUDIO'
sh.show_cavity = False; sh.show_shadows = False
scn.view_settings.view_transform = 'Standard'
scn.render.resolution_x, scn.render.resolution_y = 640, 460
scn.world = scn.world or bpy.data.worlds.new("W")
scn.world.color = (0.2, 0.2, 0.22)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = 'ORTHO'
tgt = Vector((0, 0, (lo[2] + hi[2]) / 2))
views = [("front", (0, -1, 0), 9.6), ("back", (0, 1, 0), 9.6), ("side", (-1, 0, 0), 7.5),
         ("threequarter", (-0.75, -0.65, 0.12), 9.8), ("top", (0, -0.12, 1), 9.6)]
for tag, dv, osc in views:
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = osc
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"{TAG}_{tag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")
