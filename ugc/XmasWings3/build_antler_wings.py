# Christmas Antler Wings (UGC Back accessory) - from ref.png (2026-12-02).
#   blender.exe -b --factory-startup -P build_antler_wings.py -- <absolute outdir> <tag>
# Units: 1 Blender unit = 1 stud. X = width, Z = up, decorated side faces -Y (same as XmasWings v5n / XmasWings2).
# Ref pixels (ref.png 664x646): x = (px - 332) * S, z = (330 - py) * S. Left wing built, right wing mirrored.
# Target: <= 3000 tris, depth (Y) exactly 1.4 studs, one mesh, closed shells, one 1024 texture, no glow.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.dirname(os.path.abspath(__file__))
TAG = ARGS[1] if len(ARGS) > 1 else "a1"
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.0063
DEPTH = 1.4
def P(px, py, y=0.0):
    return Vector(((px - 332) * S, y, (330 - py) * S))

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

def antler(name, x, y, stops, edge, hl_rgb, seed):
    # u = root..tip, v = across. Smooth golden-brown horn/feather with soft barb streaks + satin highlight.
    u, v = region(name, x, y, 512, 128)
    rng = np.random.default_rng(seed)
    a = np.abs(v - 0.5) * 2
    col = lerp3(stops, u)
    e = (np.clip((a - 0.5) / 0.5, 0, 1) ** 1.5)[..., None]
    col = mix(col, edge, e * 0.65)
    ph = (u * 18 - a * 3.0 + rng.uniform(0, 1)) % 1.0
    barb = (np.exp(-((ph - 0.5) / 0.16) ** 2) * (u > 0.15) * (a > 0.15))[..., None]
    col = col * (1 - barb * 0.1)
    hl = (np.exp(-((v - 0.36) / 0.1) ** 2) * np.exp(-((u - 0.55) / 0.3) ** 2))[..., None]
    col = mix(col, hl_rgb, hl * 0.55)
    put(name, col)
antler("ANT", 0, 0, [(0, (128, 74, 30)), (0.3, (176, 110, 48)), (0.75, (204, 144, 72)), (1, (226, 178, 106))],
       (122, 70, 28), (250, 216, 150), 1)
antler("ANT2", 0, 128, [(0, (122, 72, 26)), (0.4, (178, 118, 46)), (0.85, (222, 166, 80)), (1, (238, 194, 110))],
       (120, 70, 24), (255, 226, 160), 2)

def bow_sprite(name, x, y, rim):
    # v across the ribbon: (gold rim) | satin red | (gold rim); u > 0.9 = gold tail tip
    u, v = region(name, x, y, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (236, 44, 50)), (0.5, (218, 28, 40)), (0.8, (178, 14, 30)), (1, (150, 8, 24))], a)
    sh = np.exp(-((a - 0.32) / 0.14) ** 2)[..., None] * 0.35
    col = mix(col, (255, 150, 150), sh)
    if rim:
        col[a > 0.8] = np.array((246, 196, 70)) / 255
        col[a > 0.93] = np.array((190, 126, 26)) / 255
        col[u > 0.9] = np.array((236, 178, 54)) / 255
    put(name, col)
bow_sprite("BOW", 0, 384, True)
bow_sprite("BOWS", 512, 384, False)

STRIP_Y = 512
def strip(name, stops):
    global STRIP_Y
    region(name, 0, STRIP_Y, 1024, 32)
    u = np.mgrid[0:32, 0:1024][1].astype(np.float32) / 1023
    put(name, lerp3(stops, u))
    STRIP_Y += 32
strip("PUFF", [(0, (206, 204, 220)), (0.35, (236, 236, 244)), (0.65, (252, 252, 255)), (1, (255, 255, 255))])
strip("GOLD", [(0, (110, 62, 8)), (0.35, (176, 112, 18)), (0.6, (214, 150, 30)), (0.85, (246, 196, 60)), (0.95, (252, 214, 96)), (1, (255, 240, 190))])
strip("BULB", [(0, (214, 170, 60)), (0.4, (244, 212, 110)), (0.75, (255, 236, 160)), (1, (255, 248, 214))])
strip("BERRY", [(0, (120, 6, 18)), (0.5, (200, 20, 32)), (0.85, (240, 70, 76)), (1, (255, 180, 180))])
strip("BELL_IN", [(0, (50, 28, 4)), (1, (110, 66, 12))])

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
HORN = ((0.04, 0.4, 0.76, 0.95), (1.0, 0.94, 0.84, 0.56), (1.0, 0.94, 0.84, 0.6), 0.012)
FEATH = ((0.06, 0.4, 0.75, 0.95), (0.72, 1.0, 0.9, 0.58), (0.8, 1.0, 0.9, 0.6), 0.015)

def horn(tag, base_px, tip_px, bend, hw_px, th, y, reg, prof=HORN, n=6, tip_y=0.0):
    """Tapered curved horn/feather on a quadratic centre line. bend > 0 bulges to the left of base->tip."""
    b = P(*base_px, y); t_ = P(*tip_px, y + tip_y)
    d = t_ - b; L = d.length
    perp = Vector((-d.z, 0, d.x)).normalized()
    ctrl = (b + t_) / 2 + perp * (bend * L)
    def bez(t):
        return b * (1 - t) ** 2 + ctrl * (2 * (1 - t) * t) + t_ * (t * t)
    def tan(t):
        return ((ctrl - b) * (2 * (1 - t)) + (t_ - ctrl) * (2 * t)).normalized()
    ft, fw, fth, ext = prof
    rings = []
    for t, wf, tf in zip(ft, fw, fth):
        c = bez(t); dd = tan(t); s = Vector((-dd.z, 0, dd.x))
        w = hw_px * S * wf
        ring = []
        for j in range(n):
            a = 2 * math.pi * j / n
            sa = math.sin(a)
            ring.append(c + s * (math.cos(a) * w) + FRONT * (sa * th * tf))
        rings.append(ring)
    V = [0.5 + 0.5 * math.cos(2 * math.pi * j / n) for j in range(n)]
    tube(tag, rings, lambda r, j: uv_reg(reg, ft[r], V[j]),
         cap0=bez(0.0) - tan(0.0) * 0.02, cap1=t_ + tan(1.0) * (ext * L),
         cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 1.0, 0.5))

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

def fur(pts_px, y, r_px, bumps, n=6):
    """Puffy white fur band: tube along a polyline with scalloped radius (clumps), flattened in depth."""
    raw = [P(px, py, y) for px, py in pts_px]
    pts = []
    for i in range(len(raw) - 1):                   # resample x1.6 so the scallops show
        for k in range(2 if i % 2 == 0 else 1):
            pts.append(raw[i].lerp(raw[i + 1], k / (2 if i % 2 == 0 else 1)))
    pts.append(raw[-1])
    m = len(pts)
    rings, nn = [], []
    for i, c in enumerate(pts):
        t = i / (m - 1)
        d = (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized()
        s = Vector((-d.z, 0, d.x))
        r = r_px * S * (0.7 + 0.3 * math.sin(math.pi * bumps * t) ** 2) * max(0.5, math.sin(math.pi * t) ** 0.35)
        ring, nr = [], []
        for j in range(n):
            a = 2 * math.pi * j / n + math.pi / n
            off = s * (math.cos(a) * r) + FRONT * (math.sin(a) * r * 0.75)
            ring.append(c + off); nr.append(off.normalized())
        rings.append(ring); nn.append(nr)
    d0 = (pts[1] - pts[0]).normalized(); d1 = (pts[-1] - pts[-2]).normalized()
    tube("fur", rings, lambda r, j: uv_strip("PUFF", shade(nn[r][j], 0.3, 1.0)),
         cap0=pts[0] - d0 * r_px * S * 0.45, cap1=pts[-1] + d1 * r_px * S * 0.45,
         cap_uv0=uv_strip("PUFF", 0.5), cap_uv1=uv_strip("PUFF", 0.5))

def bell(c, h, w, tilt, seg=7):
    prof = [(0.14, 0.94), (0.34, 0.82), (0.42, 0.56), (0.48, 0.3), (0.64, 0.08), (0.72, 0.0), (0.58, 0.04)]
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
    last = len(prof) - 1
    tube("bells", rings, lambda r, j: uv_strip("GOLD", shade(nn[r][j], 0.3, 1.0)) if r < last else uv_strip("BELL_IN", 0.3),
         cap0=c + up * (0.5 * h), cap1=c + up * (-0.2 * h), cap_uv0=uv_strip("GOLD", 0.85), cap_uv1=uv_strip("BELL_IN", 0.0))
    sphere("bells", c + up * (-0.48 * h), h * 0.11, "GOLD", seg=5, rings=3, lo=0.0, hi=0.7)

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
        return uv_strip("GOLD", shade(Vector((q.x, -0.5 * R, q.z)), 0.2, 0.85))
    for i in range(10):
        j = (i + 1) % 10
        faces.append((20, j, i)); uvs.append([uv_strip("GOLD", 0.9), ou(cos[j]), ou(cos[i])])
        faces.append((21, i + 10, j + 10)); uvs.append([uv_strip("GOLD", 0.5), ou(cos[i + 10]), ou(cos[j + 10])])
        faces.append((i, j, j + 10, i + 10)); uvs.append([uv_strip("GOLD", 0.6)] * 4)
    add("stars", cos, faces, uvs)

def rod(tag, pts, radii):
    rings = []
    for i, c in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s1 = Vector((-d.z, 0, d.x)).normalized()
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        rings.append([c + (s1 * math.cos(a) + FRONT * math.sin(a)) * r for a in (0, 2.094, 4.189)])
    tube(tag, rings, lambda rr, j: uv_strip("GOLD", 0.5 + 0.2 * j),
         cap0=pts[0], cap1=pts[-1], cap_uv0=uv_strip("GOLD", 0.6), cap_uv1=uv_strip("GOLD", 0.6))

# ribbon cross-sections (front factor, height factor, v across)
RR8 = [(0.0, 1.0, 0.0), (0.8, 0.72, 0.16), (1.0, 0.0, 0.5), (0.8, -0.72, 0.84),
       (0.0, -1.0, 1.0), (-0.8, -0.72, 0.84), (-1.0, 0.0, 0.5), (-0.8, 0.72, 0.16)]
RR6 = [(0.0, 1.0, 0.0), (1.0, 0.5, 0.25), (1.0, -0.5, 0.75), (0.0, -1.0, 1.0), (-1.0, -0.5, 0.75), (-1.0, 0.5, 0.25)]

def bow_loop(tag, reg, RR, K, ang, L, H, ts, hfs, tts, bulge):
    d = adir(ang); up = Vector((-d.z, 0, d.x))
    if up.z < 0: up = -up
    hh = [f * H for f in hfs]
    cs = [K + d * (L * t) + FRONT * (bulge * math.sin(math.pi * t)) for t in ts]
    rings = [[c + FRONT * (ff * t) + up * (hf * h) for ff, hf, _ in RR] for c, h, t in zip(cs, hh, tts)]
    tube(tag, rings, lambda r, j: uv_reg(reg, ts[r] * 0.85, RR[j][2]),
         cap0=K + d * 0.02, cap1=K + d * L + FRONT * 0.01,
         cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 0.85, 0.5))

def bow_tail(tag, reg, RR, K, ang, L, H, ts, notch):
    dr = adir(ang); side = Vector((-dr.z, 0, dr.x))
    cs, ups, fronts = [], [], []
    for t in ts:
        cs.append(K + dr * (L * t) + side * (0.04 * math.sin(math.pi * t)) + FRONT * (0.03 * math.sin(math.pi * t)))
        tw = 0.3 * t * (1 if dr.x > 0 else -1)
        ups.append(side * math.cos(tw) + FRONT * math.sin(tw))
        fronts.append(FRONT * math.cos(tw) - side * math.sin(tw))
    rings = [[c + f * (ff * 0.035) + u_ * (hf * H * (0.85 + 0.3 * t)) for ff, hf, _ in RR]
             for c, u_, f, t in zip(cs, ups, fronts, ts)]
    for j, (ff, hf, vv) in enumerate(RR):           # swallowtail V notch
        rings[-1][j] = rings[-1][j] + dr * (notch * abs(hf) ** 1.5)
    tube(tag, rings, lambda r, j: uv_reg(reg, ts[r], RR[j][2]),
         cap0=cs[0] - dr * 0.03, cap1=cs[-1] + dr * 0.01,
         cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 1.0, 0.5))

def small_bow(K):
    for ang in (165, 15):
        bow_loop("small_bows", "BOWS", RR6, K, ang, 0.26, 0.15, [0.15, 0.6, 0.95], [0.5, 1.0, 0.8], [0.05, 0.07, 0.05], 0.03)
    for ang in (250, 290):
        bow_tail("small_bows", "BOWS", RR6, K + Vector((0, 0.02, -0.03)), ang, 0.22, 0.06, [0.1, 1.0], 0.07)
    sphere("small_bows", K + FRONT * 0.06, 0.055, "BERRY", seg=5, rings=3)

# ================================================================== left wing
YT = 0.14       # antler tines (back layer)
YB = 0.04       # golden fringe under the fur
YF = -0.1       # fur band
def build_half():
    # --- antler tines (upper), curving up and out; tips curl inward
    horn("antlers", (275, 318), (100, 222), -0.08, 34, 0.12, YT + 0.04, "ANT")              # main beam (mostly hidden)
    horn("antlers", (118, 240), (66, 84), 0.2, 32, 0.11, YT, "ANT")
    horn("antlers", (165, 252), (132, 136), 0.16, 27, 0.1, YT + 0.02, "ANT")
    horn("antlers", (210, 268), (198, 192), 0.12, 24, 0.09, YT, "ANT")
    horn("antlers", (250, 285), (252, 232), 0.08, 20, 0.08, YT + 0.02, "ANT")
    # --- outer feather-like tines fanning out to the side
    horn("antlers", (140, 292), (22, 182), -0.12, 34, 0.1, YT + 0.06, "ANT", prof=FEATH)
    horn("antlers", (140, 318), (16, 266), -0.08, 32, 0.1, YT + 0.03, "ANT", prof=FEATH)
    horn("antlers", (135, 338), (30, 330), -0.04, 22, 0.09, YT, "ANT", prof=FEATH)
    # --- golden fringe feathers under the fur, pointing down
    for (b, t, hw) in (((108, 348), (72, 392), 22), ((148, 352), (124, 420), 25), ((192, 354), (174, 434), 25),
                       ((236, 354), (224, 440), 25), ((274, 352), (268, 432), 22)):
        horn("fringe", b, t, 0.05, hw, 0.08, YB, "ANT2", prof=FEATH, n=5)
    # --- white fur band (scalloped)
    fur([(40, 342), (66, 338), (92, 336), (118, 337), (144, 340), (170, 343), (196, 346), (222, 348), (248, 350), (272, 350), (300, 346)],
        YF, 52, 4.0)
    # --- garland: gold wire draped over the antlers + cream bulbs (painted, no glow)
    wire_px = [(76, 168), (86, 210), (100, 256), (130, 282), (168, 296), (205, 306), (237, 310), (268, 300), (292, 286)]
    rod("garland", [P(px, py, YT - 0.13) for px, py in wire_px], 0.016)
    for (bx, by, br) in ((100, 258, 21), (237, 310, 21), (50, 318, 19), (76, 168, 13)):
        sphere("bulbs", P(bx, by, YT - 0.17), br * S, "BULB", seg=6, rings=3, lo=0.3, hi=1.0)
    rod("garland", [P(100, 256, YT - 0.13), P(70, 288, YT - 0.14), P(50, 318, YT - 0.15)], 0.016)
    # --- small red bow on the fur
    small_bow(P(152, 326, YF - 0.24))
    # --- centre bow (left half: loop + tail) and left bell
    K = P(332, 292, -0.26)
    bow_loop("bow", "BOW", RR8, K + Vector((-0.04, 0, 0)), 168, 0.56, 0.46, [0.08, 0.4, 0.74, 0.95], [0.15, 0.72, 1.0, 0.88], [0.06, 0.1, 0.12, 0.1], 0.1)
    bow_tail("bow", "BOW", RR8, K + Vector((-0.05, 0.03, -0.08)), 254, 0.95, 0.13, [0.05, 0.45, 0.85, 1.0], 0.16)
    bell(P(312, 376, -0.4), 0.48, 0.33, -8)
    # --- gold chain from a fringe feather + hanging star
    top = P(174, 418, YB)
    st = P(170, 540, YB)
    chain = [top + (st + Vector((0, 0, 0.16)) - top) * (i / 6) for i in range(7)]
    rod("chains", chain, [0.03 if i % 2 else 0.018 for i in range(7)])
    star(st, 28 * S, 0.07, rot=4)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== centre knot (built once)
K = P(332, 292, -0.26)
kc = K + FRONT * 0.06
rings = [[kc + Vector((0, 0, z)) + FRONT * (ff * 0.12) + Vector((1, 0, 0)) * (hf * 0.11) for ff, hf, _ in RR8] for z in (-0.13, 0.13)]
tube("bow", rings, lambda r, j: uv_reg("BOW", 0.5, RR8[j][2]),
     cap0=kc + Vector((0, 0, -0.17)), cap1=kc + Vector((0, 0, 0.17)),
     cap_uv0=uv_reg("BOW", 0.5, 0.5), cap_uv1=uv_reg("BOW", 0.5, 0.5))
# red strap from the knot back into the wings (holds the bow on; side view no gap)
rings = [[Vector((0, yy, K.z)) + Vector((1, 0, 0)) * (ff * 0.1) + Vector((0, 0, 1)) * (hf * 0.12) for ff, hf, _ in RR8] for yy in (K.y, YT + 0.1)]
tube("bow", rings, lambda r, j: uv_reg("BOWS", 0.5, 0.3 + 0.4 * RR8[j][2]),
     cap0=Vector((0, K.y - 0.02, K.z)), cap1=Vector((0, YT + 0.12, K.z)), cap_uv0=uv_reg("BOWS", 0.5, 0.5), cap_uv1=uv_reg("BOWS", 0.5, 0.5))

# ================================================================== shaping + finish
for v in bm.verts:
    v.co.y = v.co.y + 0.16 * v.co.x ** 2          # wings curve back toward the outside (3D from the side)
ys = [v.co.y for v in bm.verts]
y0, y1 = min(ys), max(ys)
for v in bm.verts:                                 # depth = exactly DEPTH studs
    v.co.y = (v.co.y - (y0 + y1) / 2) * (DEPTH / (y1 - y0))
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
NAME = "XmasAntlerWings"
me = bpy.data.meshes.new(NAME)
bm.to_mesh(me); bm.free()
ob = bpy.data.objects.new(NAME, me)
bpy.context.scene.collection.objects.link(ob)
for p in me.polygons:
    p.use_smooth = True

img = bpy.data.images.new(NAME + "_Tex", T, T, alpha=False)
rgba = np.ones((T, T, 4), dtype=np.float32)
rgba[..., :3] = IMG
img.pixels.foreach_set(rgba[::-1].ravel())
img.filepath_raw = os.path.join(OUT, f"{NAME}_{TAG}_Tex.png")
img.file_format = 'PNG'
img.save()
mat = bpy.data.materials.new(NAME + "_Mat")
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img
nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.55      # semi-matte; no emission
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, f"{NAME}_{TAG}.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"{NAME}_{TAG}.fbx"), use_selection=True, path_mode='COPY',
                         embed_textures=True, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_ALL')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NAME}_{TAG}.glb"), export_format='GLB', use_selection=True)

# ================================================================== previews
scn = bpy.context.scene
BG = (0.78, 0.84, 0.92)                           # plain light blue-grey background
scn.world = scn.world or bpy.data.worlds.new("W")
scn.world.color = BG
try:
    scn.render.engine = 'BLENDER_EEVEE_NEXT'
except TypeError:
    try:
        scn.render.engine = 'BLENDER_EEVEE'
    except TypeError as e:
        print("ENGINES", e); scn.render.engine = 'BLENDER_WORKBENCH'
print("ENGINE", scn.render.engine)
scn.view_settings.view_transform = 'Standard'
if scn.render.engine != 'BLENDER_WORKBENCH':
    scn.world.use_nodes = True
    bgn = next(n for n in scn.world.node_tree.nodes if n.type == "BACKGROUND")
    bgn.inputs[0].default_value = (1, 1, 1, 1); bgn.inputs[1].default_value = 0.45
    scn.render.film_transparent = True
    for nm, rot, en in (("Key", (math.radians(50), 0, math.radians(-30)), 1.7), ("Fill", (math.radians(60), 0, math.radians(150)), 0.4)):
        ld = bpy.data.lights.new(nm, 'SUN'); ld.energy = en
        lo_ = bpy.data.objects.new(nm, ld); lo_.rotation_euler = rot; scn.collection.objects.link(lo_)
else:
    sh = scn.display.shading
    sh.color_type = 'TEXTURE'; sh.light = 'STUDIO'; sh.show_cavity = False; sh.show_shadows = False
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = 'ORTHO'
tgt = Vector(((lo[0] + hi[0]) / 2, 0, (lo[2] + hi[2]) / 2))
views = [("front", (0, -1, 0), 4.6, (1400, 1200)), ("side", (-1, 0, 0), 4.0, (700, 800)),
         ("threequarter", (-0.75, -0.65, 0.12), 4.8, (900, 800)), ("back", (0, 1, 0), 4.6, (900, 780))]
for tag, dv, osc, res in views:
    scn.render.resolution_x, scn.render.resolution_y = res
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = osc
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"{TAG}_{tag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")  # then: python flatten.py <tag>  (puts the transparent renders on the plain background)
