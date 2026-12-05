# Christmas wings UGC v5o (ref shape: short fat arch on top, feathers fill a rounded-square wing) / v5n (bow moved back onto the wings) / v5m (top feathers shortened under the arch) / v5l (thinner: feathers 0.035, rows 0.03 apart, flatter arch) / v5k (deeper gold bells/chains/stars) / v5j (rows packed 0.045 apart, side view tight) / v5i (hidden core, feathered back, white tips) / v5h (wing core + tight shingled rows) / v5g (red + white feather textures from the ref) / v5f (painted fur on the white arch) / v5e (swallowtail V ends on the bow tails) / v5d (smaller bell under the holly) / based on v5c (v5b + bow remade from the user's bow close-up: solid loops, box knot, wide V tails) (Back accessory), matched to the user's 5-view reference sheet (front/back/side/3-4/top).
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

S = 0.013
def P(px, py, y=0.0):
    return Vector(((px - 345) * S, y, (235 - py) * S))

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
    # thin central rachis
    ra = np.exp(-((v - 0.5) / 0.018) ** 2) * (u > 0.05) * (u < 0.8) * 0.18
    col = col * (1 - ra[..., None]) + np.array((255, 255, 255)) / 255 * ra[..., None]
    put(name, col)

# v5o: feather sprites redone from the ref (u = root..tip, v = across, .5 = rachis)
def red_feather(name, y, root, mid, edge, tip, dark):
    u, v = region(name, 0, y, 512, 128)
    rng = np.random.default_rng(y + 3)
    a = np.abs(v - 0.5) * 2                                        # 0 centre .. 1 side edge
    col = lerp3([(0, root), (0.3, mid), (0.75, mid), (1, tip)], u)
    # warm bright edges (orange-red rim light) toward the sides and the tip
    e = (np.clip((a - 0.55) / 0.45, 0, 1) ** 1.5 * np.clip((u - 0.15) / 0.3, 0, 1))[..., None]
    col = col * (1 - e * 0.7) + np.array(edge) / 255 * e * 0.7
    # shadow at the root where the row above overlaps
    sr = (np.clip((0.3 - u) / 0.3, 0, 1) ** 1.4)[..., None]
    col = col * (1 - sr * 0.55) + np.array(dark) / 255 * sr * 0.55
    # soft glossy highlight on the upper half
    hl = (np.exp(-((v - 0.33) / 0.13) ** 2) * np.exp(-((u - 0.58) / 0.24) ** 2))[..., None]
    col = col * (1 - hl * 0.45) + np.array((255, 190, 170)) / 255 * hl * 0.45
    # barbs slanting out from the rachis toward the tip
    ph = (u * 34 - a * 5.0 + rng.uniform(0, 1)) % 1.0
    barb = (np.exp(-((ph - 0.5) / 0.12) ** 2) * (u > 0.12) * (a > 0.1) * (a < 0.92))[..., None]
    col = col * (1 - barb * 0.16)
    # thin light rachis
    ra = (np.exp(-((v - 0.5) / 0.02) ** 2) * (u > 0.06) * (u < 0.85))[..., None] * 0.3
    col = col * (1 - ra) + np.array((255, 170, 160)) / 255 * ra
    # dark outline right at the side edge so feathers separate
    ol = (np.clip((a - 0.9) / 0.1, 0, 1) ** 2)[..., None]
    col = col * (1 - ol * 0.35) + np.array(dark) / 255 * ol * 0.35
    put(name, col)

red_feather("F_RED_FRONT", 0, (176, 18, 34), (236, 36, 44), (255, 102, 70), (255, 92, 66), (128, 8, 26))
red_feather("F_RED_MID", 128, (150, 12, 30), (214, 26, 40), (244, 80, 62), (240, 70, 58), (110, 6, 22))

def white_feather():
    u, v = region("F_WHITE", 0, 256, 512, 128)
    rng = np.random.default_rng(29)
    a = np.abs(v - 0.5) * 2
    col = np.ones(u.shape + (3,), dtype=np.float32)
    # pink blush toward the edges and the tip, strong enough for Roblox sun
    pk = (np.clip(np.maximum((a - 0.45) / 0.55, (u - 0.6) / 0.4), 0, 1) ** 1.5)[..., None]
    col = col * (1 - pk * 0.6) + np.array((236, 150, 190)) / 255 * pk * 0.6
    # root shadow (lavender) under the overlapping row
    sr = (np.clip((0.28 - u) / 0.28, 0, 1) ** 1.4)[..., None]
    col = col * (1 - sr * 0.4) + np.array((210, 176, 216)) / 255 * sr * 0.4
    # fluffy strands running root -> tip, slanted outward
    n = rng.standard_normal(u.shape).astype(np.float32)
    acc = np.zeros_like(n)
    for i in range(18):
        acc += np.roll(n, i, axis=1)
    acc = (acc + np.roll(acc, 1, 0) + np.roll(acc, -1, 0)) / np.sqrt(18 * 3)
    hair = np.clip(acc * 0.07, -0.08, 0.08)[..., None]
    col = np.where(hair > 0, col + (1 - col) * hair * 4, col * (1 + hair))
    # bright soft core
    core = (np.exp(-((v - 0.42) / 0.2) ** 2) * np.exp(-((u - 0.45) / 0.3) ** 2))[..., None]
    col = col * (1 - core * 0.5) + core * 0.5
    put("F_WHITE", col)
white_feather()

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

def bow_sprite(name, x, y, w, h, crease):
    # v runs across the ribbon: green edge | gold line | satin red (| fold line with gold dashes) | red | gold | green
    u, v = region(name, x, y, w, h)
    a = np.abs(v - 0.5) * 2                                   # 0 centre .. 1 edge
    col = lerp3([(0, (236, 44, 56)), (0.55, (222, 30, 46)), (0.7, (200, 20, 38)), (1, (188, 18, 34))], a)
    # satin sheen: a soft light band in each half
    sh = np.exp(-((a - 0.38) / 0.12) ** 2)[..., None] * 0.28
    col = col * (1 - sh) + np.array((255, 150, 150)) / 255 * sh
    col[(a > 0.68) & (a <= 0.76)] = np.array((252, 210, 80)) / 255
    col[a > 0.76] = np.array((30, 128, 58)) / 255
    col[a > 0.92] = np.array((16, 92, 42)) / 255
    if crease:
        line = np.exp(-((v - 0.5) / 0.012) ** 2)[..., None] * 0.45
        col = col * (1 - line) + np.array((140, 10, 26)) / 255 * line
        dash = ((u * 9) % 1.0 < 0.38) & (np.abs(v - 0.5) < 0.03) & (u > 0.12) & (u < 0.9)
        col[dash] = np.array((250, 204, 84)) / 255
    put(name, col)
bow_sprite("BOW_LOOP", 0, 640, 1024, 192, True)
bow_sprite("BOW_PLAIN", 768, 384, 256, 128, False)

def chain_sprite():
    # two links per tile: an open oval (front) then a side-on bar
    u, v = region("CHAIN", 512, 0, 512, 64)
    base = np.ones(u.shape + (3,), dtype=np.float32) * np.array((80, 44, 6)) / 255
    col = base.copy()
    gold_hi = np.array((245, 190, 70)) / 255
    gold = np.array((200, 135, 25)) / 255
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
# v5o: painted fur for the white arch (u = along the arch, v = round the tube: 0 inner/under, .25 front, .5 top, .75 back)
FUR_BUMPS = 5
def fur_sprite():
    u, v = region("FUR", 0, 832, 1024, 192)
    h, w = u.shape
    rng = np.random.default_rng(7)
    t = np.where(v < 0.5, v, 1 - v)                        # 0 = under/inner edge .. 0.5 = top ridge (front + back alike)
    X, Tt = u * 4.15, t * 2.9                               # rough studs
    white = np.array((255, 255, 255)) / 255
    pink = np.array((228, 150, 196)) / 255
    col = np.ones(u.shape + (3,), dtype=np.float32) * np.array((246, 232, 244)) / 255
    # overlapping clumps that hang toward the feathers; draw low rows first so each upper clump
    # covers the top of the one below and its pink lower rim stays visible
    rows = [(0.08, 1 / 7, 0.3), (0.26, 1 / 8, 0.8), (0.44, 1 / 8, 0.3)]
    for tc, du, off in rows:
        R = 0.58
        for k in range(-1, int(1 / du) + 2):
            uc = (k + off) * du + rng.uniform(-0.01, 0.01)
            dx = (X - uc * 4.15) / R
            dy = (Tt - (tc + rng.uniform(-0.015, 0.015)) * 2.9) / (R * 1.15)
            dy = np.where(dy < 0, dy, dy * 0.6)             # rounder top, longer hanging bottom
            d = np.sqrt(dx ** 2 + dy ** 2)
            m = d < 1.0
            low = np.clip(-dy, 0, 1)
            rim = np.clip((d - 0.4) / 0.6, 0, 1) ** 1.8 * (0.2 + 0.8 * low)
            c = white * (1 - rim[..., None] * 0.95) + pink * rim[..., None] * 0.95
            hi = np.exp(-(((dx + 0.2) / 0.45) ** 2 + ((dy - 0.25) / 0.4) ** 2))[..., None]
            c = c * (1 - hi * 0.5) + white * hi * 0.5
            col[m] = c[m]
    # strands: fine light/dark hairs running down the clumps
    n = rng.standard_normal((h, w)).astype(np.float32)
    acc = np.zeros_like(n)
    for i in range(6):
        acc += np.roll(n, i, axis=0)
    acc = (acc + 0.5 * np.roll(acc, 1, 1) + 0.5 * np.roll(acc, -1, 1)) / np.sqrt(6 * 1.5)
    hair = np.clip(acc * 0.05, -0.06, 0.06)[..., None]
    col = np.where(hair > 0, col + (1 - col) * hair * 4, col * (1 + hair))
    # big shading: lit front/top, a bit darker on the back, pink blush right under where it meets the red feathers
    ang = 2 * np.pi * v
    lit = np.clip(0.8 + 0.12 * -np.cos(ang) + 0.12 * np.sin(ang), 0, 1)[..., None]
    col = col * (0.82 + 0.18 * lit)
    under = (np.clip((0.07 - t) / 0.07, 0, 1) ** 1.2)[..., None]
    col = col * (1 - under * 0.6) + np.array((240, 160, 190)) / 255 * under * 0.6
    # top ridge valleys between the big mesh scallops
    val = ((0.5 - 0.5 * np.cos(2 * np.pi * FUR_BUMPS * u)) ** 6 * np.clip((t - 0.4) / 0.1, 0, 1) * (u < 0.85))[..., None]
    col = col * (1 - val * 0.35) + np.array((226, 190, 226)) / 255 * val * 0.35
    put("FUR", col)
fur_sprite()

strip("GOLD", [(0, (110, 62, 8)), (0.35, (176, 112, 18)), (0.6, (214, 150, 30)), (0.85, (246, 196, 60)), (0.95, (252, 214, 96)), (1, (255, 240, 190))])   # v5o: deeper gold, tiny white spot only
strip("BERRY", [(0, (120, 6, 18)), (0.5, (206, 20, 34)), (0.85, (246, 70, 80)), (1, (255, 190, 190))])
strip("BELL_IN", [(0, (50, 28, 4)), (1, (110, 66, 12))])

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
def feather(base, ang, L, hw, th, curl, reg, ts=(0.2, 0.55, 0.85), bend=0.0):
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
        c = c + Vector((0, bend * t * t, 0))          # v5o: tips sweep back a little, like a real wing
        cs.append(c); ss.append(Vector((-d.z, 0, d.x)))
        ws.append(hw * ((0.45 + 0.55 * t / 0.5) if t < 0.5 else math.sqrt(max(0.0, 1 - ((t - 0.5) / 0.5) ** 2)) * 1.0 + 0.0))
    rings = band_rings(cs, ss, ws, [th] * len(ts), [th * 0.6] * len(ts))
    for rg in rings:                      # cup the feather: edges sit a little behind the centre ridge
        rg[0] = rg[0] + Vector((0, th * 0.1, 0)); rg[2] = rg[2] + Vector((0, th * 0.1, 0))   # v5o: almost flat (cup let the row behind poke through)
    tip, _ = at(1.0)
    tip = tip + Vector((0, bend, 0))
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
    def fur_uv(r, j, jf, side):            # v5o: painted fur atlas instead of the flat gradient
        vv = 1.0 if (j == 0 and jf == n_side - 1) else j / n_side
        return uv_reg("FUR", r / (n_rings - 1), vv)
    tube("fluff", rings, fur_uv,
         cap0=path[0], cap1=path[-1], cap_uv0=lambda j: uv_reg("FUR", 0.0, 0.4), cap_uv1=lambda j: uv_reg("FUR", 1.0, 0.5))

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
    tube("bells", rings, lambda r, j, jf, side: uv_strip("GOLD", shade(nn[r][j], 0.05, 0.92)) if r < 7 else uv_strip("BELL_IN", 0.3),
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
        return uv_strip("GOLD", shade(Vector((q.x, -0.5 * R, q.z)), 0.2, 0.78))
    for i in range(10):
        j = (i + 1) % 10
        faces.append((f, j, i)); uvs.append([uv_strip("GOLD", 0.86), ou(cos[j]), ou(cos[i])])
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
def wing_core(C):
    """v5o: small hidden core between the white row and the back red row (v5h big back plate looked like a dish)."""
    n = 8
    outline = []
    for k in range(n):
        ang = 138 + (278 - 138) * k / (n - 1)
        r = (95 if ang < 250 else 95 - (ang - 250) * 0.8) * S
        outline.append(C + adir(ang) * r)
    outline.append(C + adir(300) * 20 * S)                  # close the wedge near the bow side
    outline.append(C + adir(110) * 30 * S)
    cen = sum(outline, Vector()) / len(outline)
    def ring(sc, y):
        return [Vector((cen.x + (q.x - cen.x) * sc, y, cen.z + (q.z - cen.z) * sc)) for q in outline]
    rings = [ring(0.9, -0.052), ring(1.0, -0.045), ring(0.9, -0.038)]
    uv = lambda r, j, jf, side: uv_reg("F_RED_MID", 0.12 + 0.1 * r, 0.5)
    tube("feathers", rings, uv, cap0=Vector((cen.x, -0.052, cen.z)), cap1=Vector((cen.x, -0.038, cen.z)),
         cap_uv0=lambda j: uv_reg("F_RED_MID", 0.1, 0.5), cap_uv1=lambda j: uv_reg("F_RED_MID", 0.1, 0.5))

def build_half():
    C = P(242, 168)
    # v5o: shape like the ref front — short fat arch hugging the top edge, feathers filling a rounded-square
    # wing right up under it. Feather length = distance from C to that outline along the feather's angle.
    ARCH = [(275, 192), (266, 152), (244, 120), (208, 94), (168, 74), (130, 58), (100, 46), (78, 32), (64, 16), (60, 2)]
    ARCH_R = [30, 33, 35, 35, 34, 32, 30, 27, 22, 13]
    apts = [(v.x / S + 345, 235 - v.z / S) for v in catmull([Vector((x, 0, y)) for x, y in ARCH], 120)]
    def arch_y(x):                        # arch centre line height (px, y down) above column x; None outside it
        best = None
        for (x1, y1), (x2, y2) in zip(apts, apts[1:]):
            if min(x1, x2) <= x <= max(x1, x2) and x1 != x2:
                yv = y1 + (y2 - y1) * (x - x1) / (x2 - x1)
                best = yv if best is None else min(best, yv)
        return best
    OUT_X, BOT_Y, CR = 50, 350, 80        # outer edge x, bottom y, bottom-outer corner radius (px)
    def inside(x, y):
        if x < OUT_X or y > BOT_Y:
            return False
        ay = arch_y(x)
        if ay is not None and y < ay + 24:
            return False
        if ay is None and x < 200 and y < 40:
            return False
        if x < OUT_X + CR and y > BOT_Y - CR and math.hypot(x - (OUT_X + CR), y - (BOT_Y - CR)) > CR:
            return False
        return True
    def reach(ang):                       # px from C to the outline along ang
        dx, dy = math.cos(math.radians(ang)), -math.sin(math.radians(ang))
        r = 0
        while r < 400 and inside(242 + dx * r, 168 + dy * r):
            r += 2
        return r
    rows = [  # count, root r px, angle from..to, reach fraction, half width px, y, region
        (9, 34, 124, 272, 1.0, 48, -0.03, "F_RED_MID"),
        (8, 46, 128, 272, 0.9, 38, -0.06, "F_WHITE"),
        (8, 40, 136, 266, 0.75, 35, -0.09, "F_RED_FRONT"),
        (6, 30, 150, 258, 0.55, 31, -0.12, "F_RED_FRONT"),
    ]
    for cnt, rb, a0, a1, frac, hw, yy, reg in rows:
        for i in range(cnt):
            k = i / (cnt - 1)
            ang = a0 + (a1 - a0) * k
            Lp = max(30, min(reach(ang - 12), reach(ang), reach(ang + 12)) * frac - rb)   # both feather edges stay under the arch
            base = C + adir(ang) * (rb * S)
            base.y = yy + (0.003 * (cnt - 1 - i) if reg == "F_RED_MID" else 0.003 * i)
            feather(base, ang, Lp * S, hw * S, 0.035, -18 if ang > 175 else -6, reg, bend=0.03)
    wing_core(C)
    fluff(ARCH, -0.08, ARCH_R, n_rings=22, n_side=8, bumps=5, depth=0.55)   # centred on the feather layer so it covers them from front and back
    # holly + berries above the bell
    H = P(203, 183, -0.5)         # v5o: holly sits on the wing surface (was -0.8, floated in front)
    for ang, L in [(162, 58), (106, 50), (36, 56)]:
        holly_leaf(H, ang, L * S, 16 * S, 0.05)
    for dx, dz in [(-8, 4), (8, 5), (0, -6)]:
        sphere("berries", H + Vector((dx * S, -0.14, dz * S)), 9 * S, "BERRY", seg=6, rings=3)
    # big bell
    bell(P(206, 225, -0.44), 60 * S, 41 * S, 10)   # v5o: bell close to the feathers (was -0.74)
    # small star on the wing top
    star(P(150, 60, -0.36), 12 * S, 0.06, rot=-8, rim=False)
    # gold chains: one swag under the wing + two drops ending in stars
    # chains hang from hooks set into the bottom edge of the feathers (so they never float)
    def hook(px):
        x = (px - 345) * S
        near = [p for p in FPTS if abs(p.x - x) < 0.09]
        low = min(near, key=lambda p: p.z)
        front = min(p.y for p in near if p.z < low.z + 0.25)
        return Vector((x, front - 0.04, low.z + 0.1))
    A = hook(150); B = hook(252)
    sphere("chains", A, 0.065, "GOLD", seg=6, rings=3)
    sphere("chains", B, 0.065, "GOLD", seg=6, rings=3)
    mid = (A + B) / 2 + Vector((0, -0.02, -0.38))
    chain([A, A.lerp(mid, 0.5) + Vector((0, 0, -0.12)), mid, B.lerp(mid, 0.5) + Vector((0, 0, -0.12)), B], 16 * S)
    s1 = A + Vector((-0.12, 0, -0.95)); s2 = B + Vector((0.05, 0, -0.8))
    chain([A, A + Vector((-0.05, 0, -0.3)), A + Vector((-0.1, 0, -0.55)), s1 + Vector((0, 0, 17 * S))], 16 * S)
    chain([B, B + Vector((0.03, 0, -0.3)), B + Vector((0.05, 0, -0.5)), s2 + Vector((0, 0, 17 * S))], 16 * S)
    star(s1, 20 * S, 0.09, rot=4)
    star(s2, 20 * S, 0.09, rot=-6)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== bow (centre)
K = P(345, 184, -0.38)   # v5o: bow sits on the wings (was -0.95, floated in front after the wings got thinner)
# rounded-rect ribbon cross-section, 12 points: (front factor, height factor, v across the ribbon)
RR = [(0.0, 1.0, 0.0), (0.7, 0.93, 0.06), (1.0, 0.55, 0.25), (0.72, 0.0, 0.5), (1.0, -0.55, 0.75), (0.7, -0.93, 0.94),
      (0.0, -1.0, 1.0), (-0.7, -0.93, 0.94), (-1.0, -0.55, 0.75), (-1.0, 0.0, 0.5), (-1.0, 0.55, 0.25), (-0.7, 0.93, 0.06)]

def ribbon_rings(centres, ups, fronts, half_h, half_t):
    return [[c + f * (ff * t) + u_ * (hf * h) for ff, hf, _ in RR] for c, u_, f, h, t in zip(centres, ups, fronts, half_h, half_t)]

def bow_loop(sgn):
    # solid puffy loop: narrow at the knot, wide rounded-square outer end, tilted up ~10 deg, fold line along the middle
    d = Vector((sgn * math.cos(math.radians(10)), 0, math.sin(math.radians(10))))
    up = Vector((-d.z, 0, d.x))
    if up.z < 0: up = -up
    L = 1.3
    ts = [0.06, 0.28, 0.52, 0.76, 0.93]
    hh = [0.14, 0.27, 0.4, 0.48, 0.46]
    tt = [0.07, 0.1, 0.13, 0.16, 0.15]
    cs = [K + d * (L * t) + up * (0.04 * math.sin(math.pi * t)) + FRONT * (0.06 * t) for t in ts]
    rings = ribbon_rings(cs, [up] * 5, [FRONT] * 5, hh, tt)
    tube("bow", rings, lambda r, j, jf, side: uv_reg("BOW_LOOP", ts[r], RR[j][2]),
         cap0=K + d * 0.02, cap1=K + d * (L * 1.0) + FRONT * 0.06,
         cap_uv0=lambda j: uv_reg("BOW_LOOP", 0.0, 0.5), cap_uv1=lambda j: uv_reg("BOW_LOOP", 1.0, 0.5))

def bow_tail(sgn):
    # wide ribbon tail, 55 deg down and out, a gentle twist, V-notched end
    dr = Vector((sgn * math.cos(math.radians(55)), 0, -math.sin(math.radians(55))))
    side = Vector((-dr.z, 0, dr.x))
    ts = [0.05, 0.4, 0.72, 0.9, 1.0]
    Lt = 1.7
    cs, ups, fronts, hh, tt = [], [], [], [], []
    for k, t in enumerate(ts):
        wave = side * (0.06 * math.sin(math.pi * t * 1.5))
        cs.append(K + Vector((sgn * 0.04, 0.04, -0.12)) + dr * (Lt * t) + wave + FRONT * (0.05 * math.sin(math.pi * t)))
        tw = 0.38 * t * sgn
        ups.append(side * math.cos(tw) + FRONT * math.sin(tw))
        fronts.append(FRONT * math.cos(tw) - side * math.sin(tw))
        hh.append(0.21 + 0.04 * t); tt.append(0.04)
    rings = ribbon_rings(cs, ups, fronts, hh, tt)
    # swallowtail end: both ribbon edges reach further than the middle (V notch), the outer point a bit longer
    for j, (ff, hf, vv) in enumerate(RR):
        rings[-1][j] = rings[-1][j] + dr * (0.3 * abs(hf) ** 1.5 + 0.08 * hf * sgn)
    tube("bow", rings, lambda r, j, jf, side_: uv_reg("BOW_PLAIN", ts[r], RR[j][2]),
         cap0=cs[0] - dr * 0.05, cap1=cs[-1] - dr * 0.02,
         cap_uv0=lambda j: uv_reg("BOW_PLAIN", 0.0, 0.5), cap_uv1=lambda j: uv_reg("BOW_PLAIN", 1.0, 0.5))

for sgn in (-1, 1):
    bow_tail(sgn)
    bow_loop(sgn)
# knot: upright rounded box, ribbon bands running vertically (gold/green at its left and right edges)
kc = K + Vector((0, -0.14, 0))
zs = [-0.22, 0.22]
kw = [0.19, 0.19]
kt = [0.17, 0.17]
rings = ribbon_rings([kc + Vector((0, 0, z)) for z in zs], [Vector((1, 0, 0))] * 2, [FRONT] * 2, kw, kt)
tube("bow", rings, lambda r, j, jf, side: uv_reg("BOW_PLAIN", 0.5, RR[j][2]),
     cap0=kc + Vector((0, 0, -0.3)), cap1=kc + Vector((0, 0, 0.3)),
     cap_uv0=lambda j: uv_reg("BOW_PLAIN", 0.5, 0.5), cap_uv1=lambda j: uv_reg("BOW_PLAIN", 0.5, 0.5))

# ================================================================== shaping + finish
for v in bm.verts:
    x, y, z = v.co
    v.co.y = y + 0.05 * max(0.0, -z) ** 2      # v5b: wings spread flat (180 deg, no back sweep); lower part curls back a little
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
# v5o: make every closed shell face outward by its signed volume (the mirrored half came out inside-out,
# which Roblox shows as see-through / hollow because it culls back faces)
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
img.filepath_raw = os.path.join(OUT, "XmasWings_v5o_Tex.png")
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "XmasWings_v5o.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "XmasWings_v5o.fbx"), use_selection=True, path_mode='COPY',
                         embed_textures=True, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_ALL')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "XmasWings_v5o.glb"), export_format='GLB', use_selection=True)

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
tgt = Vector((0, 0, -0.3))
views = [("front", (0, -1, 0), 9.6), ("back", (0, 1, 0), 9.6), ("side", (-1, 0, 0), 9.6),
         ("threequarter", (-0.75, -0.65, 0.25), 9.8), ("top", (0, -0.25, 1), 9.6)]
tiles = []
for tag, dv, osc in views:
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = osc
    up = 'Y' if tag != "top" else 'Y'
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    path = os.path.join(OUT, f"v5o_{tag}.png")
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
si.filepath_raw = os.path.join(OUT, "v5o_sheet.png"); si.file_format = 'PNG'; si.save()
for tag, dv in [("bow_front", (0, -1, 0)), ("bow_angle", (-0.6, -0.8, 0.15))]:
    dvv = Vector(dv).normalized()
    cam.data.ortho_scale = 3.6
    cam.location = K + Vector((0, 0, -0.35)) + dvv * 20
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"v5o_{tag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")
