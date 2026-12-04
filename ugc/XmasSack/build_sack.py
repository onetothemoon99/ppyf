# Christmas gift sack (UGC Back accessory) - from ref.png (2026-12-04).
#   blender.exe -b --factory-startup -P build_sack.py -- <absolute outdir> <tag>
# Units: 1 Blender unit = 1 stud. X = width, Z = up.
#   -Y = picture side (outward, what other players see), +Y = body side (flatter, against the back).
# Ref pixels (ref.png 300x319): x = (px - 145) * S, z = (300 - py) * S.
# Target: <= 3800 tris, one mesh, closed shells, one 1024 texture; all detail (snowflakes, ribbons, shading) painted.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Euler

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.dirname(os.path.abspath(__file__))
TAG = ARGS[1] if len(ARGS) > 1 else "s1"
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.0095
def X(px): return (px - 145) * S
def Z(py): return (300 - py) * S
LIGHT = np.array((-0.4, -0.65, 0.65)); LIGHT = LIGHT / np.linalg.norm(LIGHT)
VIEW = np.array((0.0, -1.0, 0.25)); VIEW = VIEW / np.linalg.norm(VIEW)

# ================================================================== sack shape (shared by mesh + texture)
PROF_PY = np.array([275, 273, 269, 261, 249, 234, 218, 200, 182, 165, 150, 136, 122, 110, 100], dtype=float)
PROF_W  = np.array([0,   48,  78,  98,  108, 112, 112, 109, 104, 99,  95,  91,  88,  87,  88], dtype=float)
TT = np.linspace(0, 1, len(PROF_PY))
DF, DB, NEXP = 0.76, 0.52, 2.4      # front / back depth vs half width, squareness of the cross-section

def sack_np(a, t):
    a = np.asarray(a, dtype=float); t = np.asarray(t, dtype=float)
    py = np.interp(t, TT, PROF_PY); w = np.interp(t, TT, PROF_W) * S
    cx = X(np.interp(t, [0, 1], [142, 150]))
    c, s = np.cos(a), np.sin(a)
    sx = np.sign(c) * np.abs(c) ** (2 / NEXP); sy = np.sign(s) * np.abs(s) ** (2 / NEXP)
    x = cx + w * sx
    y = np.where(sy < 0, DF, DB) * w * sy
    z = Z(py)
    m = np.clip((t - 0.72) / 0.28, 0, 1); m = m * m * (3 - 2 * m)
    z = z + m * (0.46 * y + 0.05 * (x - X(146)))      # mouth tilts toward the viewer, right side a bit higher
    return x, y, z

def sack_pt(a, t):
    x, y, z = sack_np(a, t)
    return Vector((float(x), float(y), float(z)))

_TF = np.linspace(0, 1, 4001)
_ZF = Z(np.interp(_TF, TT, PROF_PY))
_AF = np.linspace(-math.pi, 0, 4001)            # front half (y < 0)
def surf_front(px, py, back=False):
    t = float(np.interp(Z(py), _ZF, _TF))
    aa = -_AF if back else _AF
    xs, _, _ = sack_np(aa, np.full_like(aa, t))
    a = aa[int(np.argmin(np.abs(xs - X(px))))]
    return sack_pt(a, t), a, t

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
def sstep(e0, e1, x):
    k = np.clip((x - e0) / (e1 - e0), 0, 1); return k * k * (3 - 2 * k)

def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    h = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(px - ax - h * dx, py - ay - h * dy)

def flake_d(lx, lz):
    # distance field (in flake-radius units) of a 6-arm snowflake with V branches
    rho = np.hypot(lx, lz); ph = np.arctan2(lz, lx)
    pm = (ph + math.pi / 6) % (math.pi / 3) - math.pi / 6
    fx, fy = rho * np.cos(pm), np.abs(rho * np.sin(pm))
    d = seg_dist(fx, fy, 0, 0, 0.92, 0)
    c45, s45 = math.cos(math.radians(50)), math.sin(math.radians(50))
    d = np.minimum(d, seg_dist(fx, fy, 0.42, 0, 0.42 + 0.34 * c45, 0.34 * s45))
    d = np.minimum(d, seg_dist(fx, fy, 0.68, 0, 0.68 + 0.22 * c45, 0.22 * s45))
    d = np.minimum(d, np.abs(rho - 0.16) * 0.9)           # small ring in the middle
    d = np.minimum(d, np.hypot(fx - 0.95, fy) - 0.03)     # round tip
    return d

# --- SACK: u = angle around (0..1 = a 0..2pi), v = 0 mouth .. 1 bottom pole. Shading baked from the real surface normal.
def sack_tex():
    u, v = region("SACK", 0, 0, 1024, 448)
    a = u * 2 * math.pi; t = 1 - v
    x, y, z = sack_np(a, t)
    P = np.stack([x, y, z], -1)
    da = np.gradient(P, axis=1); dt = np.gradient(P, axis=0)
    N = np.cross(da, dt)
    N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    cen = np.stack([np.full_like(x, X(146)), np.zeros_like(x), np.full_like(x, Z(200))], -1)
    N *= np.sign(np.sum(N * (P - cen), -1, keepdims=True))
    lam = np.clip(N @ LIGHT, 0, 1)
    ao = 1 - 0.38 * sstep(0.86, 1.0, t) - 0.3 * sstep(0.25, 0.0, t)      # under the fur + under the bottom
    sh = (0.28 + 0.72 * lam) * ao
    col = lerp3([(0, (110, 4, 16)), (0.45, (175, 10, 26)), (0.72, (212, 20, 40)), (1, (236, 60, 66))], sh)
    H = LIGHT + VIEW; H /= np.linalg.norm(H)
    spec = (np.clip(N @ H, 0, 1) ** 28 * 0.45)[..., None]
    col = mix(col, (255, 150, 150), spec)
    # gold snowflakes, placed in picture space (x, z); mirrored onto the body side so side views also get them
    FL = [(72, 206, 31, 0.10), (186, 222, 31, 0.0), (110, 162, 13, 0.3), (232, 166, 11, 0.2),
          (128, 248, 8, 0.0), (52, 172, 7, 0.2), (150, 185, 6, 0.4), (215, 250, 9, 0.1)]
    gold = lerp3([(0, (176, 112, 30)), (0.5, (232, 172, 64)), (1, (255, 222, 128))], 0.25 + 0.75 * lam)
    for fpx, fpy, fr, rot in FL:
        r = fr * S
        lx, lz = (x - X(fpx)) / r, (z - Z(fpy)) / r
        cr, sr = math.cos(rot), math.sin(rot)
        lx, lz = lx * cr - lz * sr, lx * sr + lz * cr
        d = flake_d(lx, lz)
        w = 0.085 if fr > 20 else 0.11
        fill = sstep(w + 0.025, w - 0.005, d)[..., None]
        edge = (sstep(w + 0.03, w, d) * sstep(w - 0.05, w - 0.02, d))[..., None]
        fc = mix(gold, (150, 84, 18), edge * 0.55)
        col = col * (1 - fill) + fc * fill
    put("SACK", col)
sack_tex()

# --- FUR: u = along the rim (same angle as the sack), v = around the tube (0 = outward, 0.25 = top)
NCLUMP = 11
def fur_tex():
    u, v = region("FUR", 0, 448, 1024, 128)
    b = v * 2 * math.pi
    up = np.sin(b); out = np.cos(b)
    sh = np.clip(0.55 + 0.4 * up + 0.12 * out * np.sin(u * 2 * math.pi + 0.5), 0, 1)
    crease = sstep(-0.55, -1.0, np.cos(NCLUMP * u * 2 * math.pi)) * sstep(-0.4, 0.4, out)
    sh = sh - 0.16 * crease
    col = lerp3([(0, (204, 168, 176)), (0.35, (232, 206, 206)), (0.7, (250, 238, 236)), (1, (255, 254, 252))], sh)
    rng = np.random.default_rng(3)
    n = np.zeros_like(u)
    for k in range(6):
        f = rng.uniform(60, 140); g = rng.uniform(2, 6); p = rng.uniform(0, 6.3)
        n += np.sin(u * f + np.sin(v * g * 6.3 + p) * 1.5 + p)
    col = col * (1 - (np.clip(n / 6, 0, 1) * 0.06)[..., None])
    put("FUR", col)
fur_tex()

def pom_tex():
    u, v = region("POM", 0, 576, 256, 128)          # v = 0 top pole .. 1 bottom pole
    sh = 0.5 + 0.5 * np.cos(v * math.pi) * 0.85 + 0.1 * np.cos(u * 2 * math.pi + 2.3) * np.sin(v * math.pi)
    col = lerp3([(0, (204, 168, 178)), (0.35, (232, 208, 212)), (0.7, (250, 240, 240)), (1, (255, 255, 253))], sh)
    rng = np.random.default_rng(5)
    n = np.zeros_like(u)
    for k in range(5):
        f = rng.uniform(30, 70); p = rng.uniform(0, 6.3)
        n += np.sin(u * f + np.sin(v * 20 + p) * 2 + p)
    put("POM", col * (1 - (np.clip(n / 5, 0, 1) * 0.06)[..., None]))
pom_tex()

def ribbon_tex(name, x, y, edge_gold):
    # pillow pieces: v = 0 outline .. 1 dome top. Green satin with a gold border, darker in the middle.
    u, v = region(name, x, y, 256, 128)
    col = lerp3([(0.14, (52, 112, 50)), (0.35, (78, 150, 66)), (0.55, (98, 170, 80)), (0.8, (60, 122, 54)), (1, (36, 86, 40))], v)
    if edge_gold:
        g = lerp3([(0, (196, 128, 26)), (0.06, (252, 206, 84)), (0.11, (236, 176, 52))], v)
        m = (v < 0.12)[..., None]
        col = np.where(m, g, col)
        col = mix(col, (24, 64, 28), (sstep(0.115, 0.13, v) * sstep(0.16, 0.135, v))[..., None] * 0.8)
    put(name, col)
ribbon_tex("BOWG", 256, 576, True)

def star_tex():
    u, v = region("STAR", 512, 576, 256, 128)
    facet = 0.88 + 0.14 * np.cos(2 * math.pi * (u * 5 - 0.1))
    col = lerp3([(0, (214, 132, 18)), (0.4, (248, 190, 52)), (0.8, (255, 222, 104)), (1, (255, 240, 170))], v)
    put("STAR", col * facet[..., None])
star_tex()

def goldbow_tex():
    u, v = region("GOLDBOW", 768, 576, 256, 128)
    col = lerp3([(0, (190, 120, 24)), (0.12, (244, 190, 60)), (0.4, (255, 216, 96)), (0.65, (236, 174, 52)), (0.85, (196, 124, 26)), (1, (168, 98, 18))], v)   # dark middle = loop hole
    put("GOLDBOW", col)
goldbow_tex()

def gift_tex(name, x, y, sz, base, light, top):
    u, v = region(name, x, y, sz, sz)
    k = (0.55 + 0.45 * (1 - v)) if not top else np.full_like(u, 1.0)
    col = lerp3([(0, base), (1, light)], k * (0.9 if not top else 1.0))
    bw = 0.12
    band = np.abs(u - 0.5) < bw
    if top:
        band = band | (np.abs(v - 0.5) < bw)
    gold = lerp3([(0, (214, 146, 30)), (0.5, (252, 204, 78)), (1, (255, 226, 130))], 1 - v if not top else 0.7 + 0 * v)
    col = np.where(band[..., None], gold, col)
    edgeb = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    col = col * (1 - 0.22 * sstep(0.06, 0.0, edgeb))[..., None]
    lines = (np.abs(np.abs(u - 0.5) - bw) < 0.012)
    if top:
        lines = lines | (np.abs(np.abs(v - 0.5) - bw) < 0.012)
    col = np.where(lines[..., None], col * 0.72, col)
    put(name, col)
gift_tex("GIFT_TOP", 0, 704, 192, (62, 128, 58), (96, 168, 84), True)
gift_tex("GIFT_SIDE", 192, 704, 192, (44, 102, 46), (84, 156, 74), False)
gift_tex("RGIFT_TOP", 384, 704, 128, (214, 44, 52), (246, 84, 84), True)
gift_tex("RGIFT_SIDE", 512, 704, 128, (176, 26, 38), (240, 70, 74), False)

def candy_tex():
    u, v = region("CANDY", 640, 704, 384, 64)       # u along the cane, v around
    stripe = ((u * 13 + v) % 1.0) < 0.42
    sh = (0.72 + 0.28 * np.cos(2 * math.pi * (v - 0.25)))[..., None]
    col = np.where(stripe[..., None], np.array((224, 36, 48)) / 255, np.array((252, 246, 246)) / 255) * sh
    col = mix(col, (255, 255, 255), (np.exp(-((v - 0.22) / 0.05) ** 2) * 0.5)[..., None])
    put("CANDY", col)
candy_tex()

region("INSIDE", 640, 768, 64, 64); put("INSIDE", np.ones((64, 64, 3)) * np.array((92, 10, 20)) / 255)

# --- ribbon bands (s4): u along the ribbon, v across. Outer face: thin green margin | gold stripe | satin green | gold stripe | margin
def band_tex(name, x, y, w, h, base_stops, stripe, margin):
    u, v = region(name, x, y, w, h)
    col = lerp3(base_stops, np.abs(v - 0.5) * 2)
    col = mix(col, (255, 255, 230), (np.exp(-((v - 0.38) / 0.08) ** 2) * 0.18)[..., None])     # satin sheen
    if stripe is not None:
        a = np.abs(v - 0.5) * 2
        st = ((a > 0.62) & (a < 0.82))[..., None]
        sc = lerp3([(0.62, stripe[0]), (0.72, stripe[1]), (0.82, stripe[0])], a)
        col = np.where(st, sc, col)
        col = np.where((a >= 0.82)[..., None], lerp3([(0.82, margin[0]), (1, margin[1])], a), col)
    put(name, col)
band_tex("RIB", 0, 896, 512, 64, [(0, (74, 150, 64)), (0.6, (50, 118, 48))], ((214, 150, 34), (255, 214, 96)), ((40, 104, 42), (26, 74, 30)))
def satin_tex(name, x, y, w, h, light, dark, gold_hi, gold_lo, fold_k):
    u, v = region(name, x, y, w, h)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, light), (0.75, dark), (1, dark)], a)
    col = mix(col, (200, 255, 190), (np.exp(-((v - 0.36) / 0.07) ** 2) * 0.22)[..., None])           # satin sheen
    fade = np.exp(-u / 0.09) + np.exp(-(1 - u) / 0.09)
    fold = sum(np.exp(-((v - c) / 0.025) ** 2) for c in (0.27, 0.46, 0.63, 0.78)) * np.clip(fade, 0, 1)
    col = col * (1 - (fold * fold_k)[..., None])
    col = mix(col, (190, 240, 170), (sum(np.exp(-((v - c - 0.035) / 0.02) ** 2) for c in (0.27, 0.46, 0.63, 0.78)) * np.clip(fade, 0, 1) * 0.2)[..., None])
    g = lerp3([(0.74, gold_lo), (0.8, gold_hi), (0.86, (255, 236, 150)), (0.93, gold_hi), (1, gold_lo)], a)
    col = np.where((a > 0.74)[..., None], g, col)
    col = mix(col, (18, 52, 22), (sstep(0.70, 0.725, a) * sstep(0.75, 0.735, a))[..., None] * 0.7)    # thin dark line inside the gold
    put(name, col)
band_tex("RIB_IN", 512, 896, 256, 64, [(0, (34, 84, 36)), (1, (22, 58, 26))], ((150, 104, 26), (186, 136, 40)), ((26, 70, 30), (18, 50, 22)))
band_tex("GRIB", 0, 960, 512, 64, [(0, (255, 222, 110)), (0.7, (244, 188, 62)), (1, (206, 140, 34))], None, None)
band_tex("GRIB_IN", 512, 960, 256, 64, [(0, (214, 146, 40)), (1, (176, 108, 24))], None, None)
satin_tex("RIBS", 0, 896, 512, 64, (92, 168, 76), (44, 110, 46), (246, 190, 60), (176, 112, 22), 0.22)
satin_tex("RIBS_IN", 896, 896, 128, 64, (44, 104, 44), (24, 66, 28), (214, 150, 40), (150, 96, 20), 0.2)
region("EDGE_G", 768, 896, 64, 64); put("EDGE_G", np.ones((64, 64, 3)) * np.array((232, 176, 56)) / 255)
region("EDGE_D", 832, 896, 64, 64); put("EDGE_D", np.ones((64, 64, 3)) * np.array((196, 132, 34)) / 255)

# faceted star (s4): 10 facets = each point split in a lit and a shaded half, shaded from the real facet normal
def star_facets(name, x, y, n=10):
    u, v = region(name, x, y, 320, 64)
    col = np.zeros(u.shape + (3,), dtype=np.float32)
    for i in range(n):
        t0 = math.pi / 2 + 2 * math.pi * i / n; t1 = math.pi / 2 + 2 * math.pi * (i + 1) / n
        r0 = 1.0 if i % 2 == 0 else 0.45; r1 = 0.45 if i % 2 == 0 else 1.0
        p0 = np.array((r0 * math.cos(t0), 0, r0 * math.sin(t0))); p1 = np.array((r1 * math.cos(t1), 0, r1 * math.sin(t1)))
        apex = np.array((0, -0.55, 0))
        nrm = np.cross(p1 - apex, p0 - apex); nrm /= np.linalg.norm(nrm)
        if nrm[1] > 0: nrm = -nrm
        lam = max(0.0, float(nrm @ LIGHT))
        c = lerp3([(0, (214, 130, 18)), (0.5, (246, 188, 48)), (1, (255, 236, 140))], np.array([0.15 + 0.95 * lam]))[0]
        m = (u >= i / n) & (u < (i + 1) / n)
        shade = (0.88 + 0.12 * v)[..., None]
        col = np.where(m[..., None], c[None, None, :] * shade, col)
    put(name, col)
star_facets("STARF", 640, 832)

def uvr(name, u, v):
    x, y, w, h = REG[name]
    u = min(max(u, 0.004), 0.996); v = min(max(v, 0.004), 0.996)
    return ((x + u * w) / T, 1 - (y + v * h) / T)

# ================================================================== mesh builders
bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
COUNT = {}
FLAT = {"star"}
def face(part, verts, uvs):
    f = bm.faces.new(verts)
    f.smooth = part not in FLAT
    for l, uv in zip(f.loops, uvs):
        l[uvl].uv = uv
    COUNT[part] = COUNT.get(part, 0) + len(verts) - 2
    return f

def rings_solid(part, rings, uvf, pole0=None, pole1=None, uvp0=None, uvp1=None, close_rings=False):
    # rings: list of closed loops (same length n). uvf(ri, i) for i in 0..n (n = seam copy). uvp*(i) = pole uv for fan i.
    n = len(rings[0])
    V = [[bm.verts.new(p) for p in r] for r in rings]
    R = len(rings)
    for ri in range(R if close_rings else R - 1):
        rj = (ri + 1) % R
        for i in range(n):
            j = (i + 1) % n
            face(part, [V[ri][i], V[ri][j], V[rj][j], V[rj][i]],
                 [uvf(ri, i), uvf(ri, i + 1), uvf(ri + 1, i + 1), uvf(ri + 1, i)])
    if pole0 is not None:
        p = bm.verts.new(pole0)
        for i in range(n):
            j = (i + 1) % n
            face(part, [p, V[0][j], V[0][i]], [uvp0(i), uvf(0, i + 1), uvf(0, i)])
    if pole1 is not None:
        p = bm.verts.new(pole1)
        for i in range(n):
            j = (i + 1) % n
            face(part, [p, V[-1][i], V[-1][j]], [uvp1(i), uvf(R - 1, i), uvf(R - 1, i + 1)])

def pillow(part, reg, outline, fdir, tf, tb, K=3, centre=None):
    # puffy solid from a closed outline (3D points): dome of height tf toward fdir, tb away. v = 0 outline .. 1 dome top.
    n = len(outline)
    c = centre if centre is not None else sum(outline, Vector()) / n
    fdir = Vector(fdir).normalized()
    def ring(k, side):
        ph = (k / K) * math.pi / 2
        return [c + (p - c) * math.cos(ph) + fdir * (side * (tf if side > 0 else tb) * math.sin(ph)) for p in outline]
    rings = [ring(k, -1) for k in range(K - 1, 0, -1)] + [ring(0, 1)] + [ring(k, 1) for k in range(1, K)]
    def uvf(ri, i):
        k = abs(ri - (K - 1))
        return uvr(reg, i / n, k / K)
    rings_solid(part, rings, uvf, pole0=c - fdir * tb, pole1=c + fdir * tf,
                uvp0=lambda i: uvr(reg, (i + 0.5) / n, 0.99), uvp1=lambda i: uvr(reg, (i + 0.5) / n, 0.99))

def box(part, centre, size, rot, reg_top, reg_side):
    sx, sy, sz = (s / 2 for s in size)
    R = Euler(rot).to_matrix()
    co = {}
    for ix in (-1, 1):
        for iy in (-1, 1):
            for iz in (-1, 1):
                co[(ix, iy, iz)] = bm.verts.new(centre + R @ Vector((ix * sx, iy * sy, iz * sz)))
    def q(keys, reg):
        face(part, [co[k] for k in keys], [uvr(reg, 0, 1), uvr(reg, 1, 1), uvr(reg, 1, 0), uvr(reg, 0, 0)])
    q([(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], reg_side)   # front (-Y)
    q([(1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)], reg_side)       # back
    q([(-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)], reg_side)   # left
    q([(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)], reg_side)       # right
    q([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], reg_top)        # top
    q([(-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)], reg_side)   # bottom
    # rounded edges (ref boxes are soft); UVs of the new strips are interpolated from the neighbouring faces
    vs = set(co.values())
    edges = [e for e in bm.edges if e.verts[0] in vs and e.verts[1] in vs]
    nf0 = len(bm.faces)
    bmesh.ops.bevel(bm, geom=edges, offset=min(size) * 0.12, offset_type='OFFSET', segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
    bm.faces.ensure_lookup_table()
    COUNT[part] = COUNT.get(part, 0) + sum(len(f.verts) - 2 for f in bm.faces[nf0:]) + 0

def sphere(part, reg, c, r, nseg=10, nring=7, squash=1.0, bump=0.06, seed=0):
    rings = []
    for k in range(1, nring):
        th = math.pi * k / nring
        ring = []
        for i in range(nseg):
            ph = 2 * math.pi * i / nseg
            rr = r * (1 + bump * math.sin(5 * ph + seed) * math.sin(3 * th + seed))
            ring.append(c + Vector((rr * math.sin(th) * math.cos(ph), rr * math.sin(th) * math.sin(ph), rr * math.cos(th) * squash)))
        rings.append(ring)
    rings_solid(part, rings, lambda ri, i: uvr(reg, i / nseg, (ri + 1) / nring),
                pole0=c + Vector((0, 0, r * squash)), pole1=c - Vector((0, 0, r * squash)),
                uvp0=lambda i: uvr(reg, (i + 0.5) / nseg, 0.01), uvp1=lambda i: uvr(reg, (i + 0.5) / nseg, 0.99))

def catmull(pts, per):
    out = []
    P = [pts[0]] + pts + [pts[-1]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for s in range(per):
            t = s / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out

def tube(part, reg, path, radius, nside=8):
    rings = []
    prev_n = None
    for k, p in enumerate(path):
        tng = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        if prev_n is None:
            prev_n = tng.cross(Vector((0, 1, 0))).normalized()
        nrm = (prev_n - tng * prev_n.dot(tng)).normalized(); prev_n = nrm
        bnm = tng.cross(nrm)
        rings.append([p + (nrm * math.cos(2 * math.pi * i / nside) + bnm * math.sin(2 * math.pi * i / nside)) * radius for i in range(nside)])
    L = len(path) - 1
    rings_solid(part, rings, lambda ri, i: uvr(reg, ri / L, i / nside),
                pole0=path[0] - (path[1] - path[0]).normalized() * radius * 0.3,
                pole1=path[-1] + (path[-1] - path[-2]).normalized() * radius * 0.6,
                uvp0=lambda i: uvr(reg, 0.0, (i + 0.5) / nside), uvp1=lambda i: uvr(reg, 1.0, (i + 0.5) / nside))

def ribbon(part, path, wdirs, widths, th, closed, reg_out, reg_in, reg_edge, front=None, cut=0.0):
    # thin flat band swept along path (rect section width x th). wdirs = across-the-band direction per point.
    # closed: outer face = away from the loop centre; open: outer face = toward `front`.
    n = len(path)
    cen = sum(path, Vector()) / n
    rings = []
    for k in range(n):
        tg = (path[(k + 1) % n] - path[(k - 1) % n]) if closed else (path[min(k + 1, n - 1)] - path[max(k - 1, 0)])
        tg.normalize()
        w = (wdirs[k] - tg * wdirs[k].dot(tg)).normalized()
        nn = tg.cross(w).normalized()
        ref = (path[k] - cen) if closed else front
        if nn.dot(ref) < 0: nn = -nn
        hw = widths[k] / 2; ht = th / 2
        off = Vector()
        ring = [path[k] + w * hw + nn * ht, path[k] - w * hw + nn * ht, path[k] - w * hw - nn * ht, path[k] + w * hw - nn * ht]
        if not closed and cut and k in (0, n - 1):     # slanted end cut
            sg = 1 if k == n - 1 else -1
            ring = [ring[0] + tg * cut * sg, ring[1] - tg * cut * sg, ring[2] - tg * cut * sg, ring[3] + tg * cut * sg]
        rings.append(ring)
    V = [[bm.verts.new(p) for p in r] for r in rings]
    segs = n if closed else n - 1
    for k in range(segs):
        j = (k + 1) % n
        u0, u1 = k / segs, (k + 1) / segs
        a0, b0, c0, d0 = V[k]; a1, b1, c1, d1 = V[j]
        face(part, [a0, a1, b1, b0], [uvr(reg_out, u0, 0), uvr(reg_out, u1, 0), uvr(reg_out, u1, 1), uvr(reg_out, u0, 1)])
        face(part, [c0, c1, d1, d0], [uvr(reg_in, u0, 1), uvr(reg_in, u1, 1), uvr(reg_in, u1, 0), uvr(reg_in, u0, 0)])
        face(part, [b0, b1, c1, c0], [uvr(reg_edge, 0.5, 0.5)] * 4)
        face(part, [d0, d1, a1, a0], [uvr(reg_edge, 0.5, 0.5)] * 4)
    if not closed:
        e = uvr(reg_edge, 0.5, 0.5)
        face(part, list(reversed(V[0])), [e] * 4)
        face(part, V[-1], [e] * 4)

def ribbon_puffy(part, path, wdirs, widths, th, bo, bi, closed, reg_out, reg_in, front=None, vcut=0.0, twist=None, pipe=0.0):
    # cross-section: 4 points over the outer face (bulge bo) + 2 under the inner face (bulge bi) = soft curved fabric
    n = len(path)
    cen = sum(path, Vector()) / n
    SO = (-1.0, -0.84, -0.3, 0.3, 0.84, 1.0) if pipe else (-1.0, -0.34, 0.34, 1.0); SI = (0.5, -0.5)
    NO = len(SO)
    def hout(s_):
        return th / 2 + bo * (1 - s_ * s_) + (pipe if abs(abs(s_) - 0.84) < 1e-6 else 0.0)
    rings = []
    for k in range(n):
        tg = (path[(k + 1) % n] - path[(k - 1) % n]) if closed else (path[min(k + 1, n - 1)] - path[max(k - 1, 0)])
        tg.normalize()
        w = (wdirs[k] - tg * wdirs[k].dot(tg)).normalized()
        nn = tg.cross(w).normalized()
        ref = (path[k] - cen) if closed else front
        if nn.dot(ref) < 0: nn = -nn
        if twist:
            ang = twist[k]
            w, nn = w * math.cos(ang) + nn * math.sin(ang), nn * math.cos(ang) - w * math.sin(ang)
        hw = widths[k] / 2
        ring = [path[k] + w * hw * s_ + nn * hout(s_) for s_ in SO] +                [path[k] + w * hw * s_ - nn * (th / 2 + bi * (1 - s_ * s_)) for s_ in SI]
        if not closed and vcut and k == n - 1:
            ss = list(SO) + list(SI)
            ring = [q + tg * vcut * (abs(s_) * 2 - 1) for q, s_ in zip(ring, ss)]     # edges long, middle short = V notch
        rings.append(ring)
    V = [[bm.verts.new(p) for p in r] for r in rings]
    segs = n if closed else n - 1
    vo = [(s_ + 1) / 2 for s_ in SO]; vi = [1.0, 0.75, 0.25, 0.0]       # inner: last outer -> I0 -> I1 -> first outer
    for k in range(segs):
        j = (k + 1) % n
        u0, u1 = k / segs, (k + 1) / segs
        for c in range(NO - 1):
            face(part, [V[k][c], V[j][c], V[j][c + 1], V[k][c + 1]],
                 [uvr(reg_out, u0, vo[c]), uvr(reg_out, u1, vo[c]), uvr(reg_out, u1, vo[c + 1]), uvr(reg_out, u0, vo[c + 1])])
        idx = [NO - 1, NO, NO + 1, 0]
        for c in range(3):
            a_, b_ = idx[c], idx[c + 1]
            face(part, [V[k][a_], V[j][a_], V[j][b_], V[k][b_]],
                 [uvr(reg_in, u0, vi[c]), uvr(reg_in, u1, vi[c]), uvr(reg_in, u1, vi[c + 1]), uvr(reg_in, u0, vi[c + 1])])
    if not closed:
        for r_, rev in ((V[0], True), (V[-1], False)):
            c = bm.verts.new(sum((v.co for v in r_), Vector()) / len(r_))
            for i in range(len(r_)):
                a_, b_ = r_[i], r_[(i + 1) % len(r_)]
                vs = [c, b_, a_] if rev else [c, a_, b_]
                face(part, vs, [uvr(reg_in, 0.5, 0.95)] * 3)

# ================================================================== build
# --- sack body: pole at the bottom, rings up to the mouth, dark cap inside the mouth
NA, NT = 32, 16
rings = [[sack_pt(2 * math.pi * i / NA, k / NT) for i in range(NA)] for k in range(1, NT + 1)]
mouth_c = sum(rings[-1], Vector()) / NA - Vector((0, 0, 0.12))
rings_solid("sack", rings, lambda ri, i: uvr("SACK", i / NA, 1 - (ri + 1) / NT),
            pole0=sack_pt(0, 0), uvp0=lambda i: uvr("SACK", (i + 0.5) / NA, 0.995),
            pole1=mouth_c, uvp1=lambda i: uvr("INSIDE", 0.5, 0.5))

# --- fur rim: puffy torus following the mouth, in clumps
NF, NBF, RF = 42, 10, 19.5 * S
mx = sum((p for p in rings[-1]), Vector()) / NA
fr = []
for i in range(NF):
    a = 2 * math.pi * i / NF
    p = sack_pt(a, 1.0)
    out = Vector((p.x - mx.x, p.y - mx.y, 0)).normalized()
    up = Vector((0, 0, 1))
    c = p + out * (RF * 0.35) + up * (RF * 0.15)
    rr = RF * (1 + 0.08 * math.cos(NCLUMP * a) + 0.03 * math.cos(2 * NCLUMP * a + 1.0))
    fr.append([c + (out * math.cos(2 * math.pi * j / NBF) * 1.05 + up * math.sin(2 * math.pi * j / NBF)) * rr for j in range(NBF)])
fur_rings = [[fr[i][j] for i in range(NF)] for j in range(NBF)]          # ring = loop along the rim, ring index = around the tube
rings_solid("fur", fur_rings, lambda ri, i: uvr("FUR", i / NF, ri / NBF), close_rings=True)

# --- pompoms (left, right, bottom-front), sunk a little into the sack
pl, _, _ = surf_front(30, 236); pl = sack_pt(math.pi, float(np.interp(Z(236), _ZF, _TF)))
pr = sack_pt(0.0, float(np.interp(Z(226), _ZF, _TF)))
pb, _, _ = surf_front(150, 262)
sphere("pom", "POM", pl + Vector((0.02, -0.12, 0)), 22 * S, seed=0.5)
sphere("pom", "POM", pr + Vector((-0.02, -0.12, 0)), 22 * S, seed=1.7)
sphere("pom", "POM", pb + Vector((0, 0.05, 0)), 25 * S, seed=2.9)

# --- green bow with gold border + gold star, lying on the sack front
# bow pieces that reach up to the fur lie on the fur's front instead of being hidden behind it (ref: bow overlaps the fur)
_fv = [p for r in fur_rings for p in r]
def fur_front_y(x, z):
    near = [p.y for p in _fv if abs(p.x - x) < 0.08 and abs(p.z - z) < 0.08]
    return min(near) if near else 9.0
def on_sack(pts_px, lift=0.0, fur=False):     # s5: bow now sits below the fur, so it follows the sack itself
    out = []
    for px, py in pts_px:
        p = surf_front(px, py)[0]
        if fur:
            p.y = min(p.y, fur_front_y(p.x, p.z) - 0.01)
        out.append(p + Vector((0, -lift, 0)))
    return out
KX, KY = 171, 149
def to_px(x, z): return x / S + 145, 300 - z / S
def surf_y(x, z):
    return on_sack([to_px(x, z)])[0].y
K0 = on_sack([(KX, KY)])[0]
# loops (s6): two big puffy loops, outer ends at knot +-57 px, centred on the knot height (ref), raised gold piping
NL = 12
for side in (-1, 1):
    path, wd, wid = [], [], []
    L, D, yaw = 60 * S, 0.13, math.radians(16)
    for i in range(NL):
        th_ = 2 * math.pi * i / NL
        a = (1 - math.cos(th_)) / 2
        along = L * a
        d = 0.03 + (D / 2) * (1 + math.sin(th_)) + along * math.sin(yaw)
        x = K0.x + side * along * math.cos(yaw)
        z = K0.z + (1.5 * a) * S
        path.append(Vector((x, surf_y(x, z) - d, z)))
        wd.append(Vector((side * 0.18 * math.cos(th_), 0, 1)))
        f = float(sstep(0.0, 0.5, a)) * (1 - 0.22 * float(sstep(0.8, 1.0, a)))     # pinched into the knot, full lobe, rounded end
        wid.append((12 + 36 * f) * S)
    ribbon_puffy("bow", path, wd, wid, 0.02, 0.06, 0.012, True, "RIBS", "RIBS_IN", pipe=0.022)
# tails (s6): long wide fabric strips, nearly straight, ends at knot +(-50, 70) / (+61, 63) px like the ref, V notch
tail_px = {-1: [(KX - 8, KY + 4), (KX - 20, KY + 21), (KX - 31, KY + 37), (KX - 41, KY + 53), (KX - 50, KY + 69)],
           1: [(KX + 8, KY + 4), (KX + 22, KY + 18), (KX + 36, KY + 33), (KX + 49, KY + 48), (KX + 61, KY + 62)]}
for side, pts in tail_px.items():
    nT = len(pts)
    base = on_sack(pts)
    bend = [math.sin(math.pi * k / (nT - 1)) for k in range(nT)]
    path = [p + Vector((side * 3 * S * bend[k], -0.045 - 0.01 * k, 0)) for k, p in enumerate(base)]
    wd = []
    for k in range(nT):
        tg = (path[min(k + 1, nT - 1)] - path[max(k - 1, 0)]).normalized()
        wd.append(tg.cross(Vector((0, -1, 0))))
    wid = [(30 + 5 * k / (nT - 1)) * S for k in range(nT)]
    tw = [side * math.radians(10) * k / (nT - 1) for k in range(nT)]
    ribbon_puffy("bow", path, wd, wid, 0.02, 0.035, 0.01, False, "RIBS", "RIBS_IN", front=Vector((0, -1, 0)), vcut=0.085, twist=tw)
# green fabric knot, big enough to show around the star
# knot (s6): a short green band wrapped around the pinch, gold piping on both edges, so it reads as fabric above/below the star
kc = K0 + Vector((0, -0.1, 0))
kp = [kc + Vector((0, -0.11 * math.sin(2 * math.pi * i / 8), 19 * S * math.cos(2 * math.pi * i / 8))) for i in range(8)]
ribbon_puffy("bow", kp, [Vector((1, 0, 0))] * 8, [30 * S] * 8, 0.02, 0.035, 0.01, True, "RIBS", "RIBS_IN", pipe=0.018)
# star on the knot: smaller than s5 so the green knot and loops stay visible
star = []
for i in range(10):
    t = math.pi / 2 + 2 * math.pi * i / 10
    r = 26 if i % 2 == 0 else 11.5
    star.append((KX + r * math.cos(t), KY - 2 - r * math.sin(t)))
sc = on_sack([(KX, KY - 2)], 0.3)[0]
_sp = on_sack(star)
sc = Vector((sc.x, min(min(p.y for p in _sp) - 0.12, K0.y - 0.27), sc.z))     # star sits in front of every point of the sack it covers (lower points were buried)
st3 = [Vector((p.x, sc.y, p.z)) for p in _sp]
n = len(st3)
Vs = [bm.verts.new(p) for p in st3]
apex_f = bm.verts.new(sc + Vector((0, -0.1, 0))); apex_b = bm.verts.new(Vector((sc.x, K0.y - 0.12, sc.z)))     # back of the star reaches into the knot (side view had a gap)
for i in range(n):
    j = (i + 1) % n
    uu = (i + 0.5) / n
    face("star", [apex_f, Vs[i], Vs[j]], [uvr("STARF", uu, 0.95), uvr("STARF", i / n + 0.01, 0.05), uvr("STARF", (i + 1) / n - 0.01, 0.05)])
    face("star", [apex_b, Vs[j], Vs[i]], [uvr("STARF", uu, 0.5)] * 3)

# --- gifts in the mouth (rounded edges by bevel)
GY = -0.06
gc = Vector((X(141), GY, Z(90)))
box("gift", gc, (86 * S, 0.72, 76 * S), (0, math.radians(-2), math.radians(-3)), "GIFT_TOP", "GIFT_SIDE")
rc = Vector((X(90), GY + 0.16, Z(92)))
box("gift", rc, (38 * S, 0.42, 58 * S), (0, math.radians(6), math.radians(10)), "RGIFT_TOP", "RGIFT_SIDE")
# gold bow on top of the green box (s4): 2 big upright loops + 2 small low loops you can see through, knot, 2 short tails
G0 = Vector((X(141), GY - 0.2, Z(47)))
def gold_loop(side, ang, L, H, nseg, lean, wdt):
    e1 = Vector((side * math.cos(math.radians(ang)), 0, math.sin(math.radians(ang))))
    e2 = Vector((-e1.z * side, 0, e1.x * side)) if side > 0 else Vector((e1.z, 0, -e1.x))
    e2 = (e2 * math.cos(math.radians(lean)) + Vector((0, -1, 0)) * math.sin(math.radians(lean))).normalized()
    wv = e1.cross(e2).normalized()
    path, wd = [], []
    for i in range(nseg):
        t = 2 * math.pi * i / nseg
        path.append(G0 + e1 * (L / 2) * (1 - math.cos(t)) + e2 * (H / 2) * math.sin(t))
        wd.append(wv)
    ribbon("giftbow", path, wd, [wdt * (1 + 0.25 * (1 - math.cos(2 * math.pi * i / nseg)) / 2) for i in range(nseg)], 0.022, True,
           "GRIB", "GRIB_IN", "EDGE_D")
for side in (-1, 1):
    gold_loop(side, 34, 58 * S, 32 * S, 14, 22, 0.2)
    gold_loop(side, -4, 40 * S, 20 * S, 10, 28, 0.16)
gk = [Vector((X(141 + 10 * math.cos(2 * math.pi * i / 8)), G0.y - 0.06, Z(46 + 8 * math.sin(2 * math.pi * i / 8)))) for i in range(8)]
pillow("giftbow", "GOLDBOW", gk, (0, -1, 0.1), 0.08, 0.06, K=2)

# --- candy cane
cp = [Vector((X(px), 0.02, Z(py))) for px, py in ((196, 104), (200, 74), (206, 52), (212, 36), (220, 25), (232, 22), (242, 28), (245, 40), (241, 53))]
tube("candy", "CANDY", catmull(cp, 2), 8.5 * S, nside=8)

# ================================================================== finish: centre, fix shell winding, checks
cs = [v.co for v in bm.verts]
lo = Vector([min(c[i] for c in cs) for i in range(3)]); hi = Vector([max(c[i] for c in cs) for i in range(3)])
mid = (lo + hi) / 2
for v in bm.verts:
    v.co -= mid
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.faces.ensure_lookup_table()
seen = set(); flipped = 0; shells = 0
for f0 in bm.faces:
    if f0.index in seen: continue
    stack, comp = [f0], []
    seen.add(f0.index); shells += 1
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
print("SHELLS", shells, "FLIPPED_SHELLS", flipped)

NAME = "XmasGiftSack"
me = bpy.data.meshes.new(NAME)
bm.to_mesh(me); bm.free()
ob = bpy.data.objects.new(NAME, me)
bpy.context.scene.collection.objects.link(ob)
# keep box edges crisp: flat-shade gift faces (they are the only quads with 4 unique corner normals)
img = bpy.data.images.new(NAME + "_Tex", T, T, alpha=False)
rgba = np.ones((T, T, 4), dtype=np.float32); rgba[..., :3] = IMG
img.pixels.foreach_set(rgba[::-1].ravel())
img.filepath_raw = os.path.join(OUT, f"{NAME}_{TAG}_Tex.png"); img.file_format = 'PNG'; img.save()
mat = bpy.data.materials.new(NAME + "_Mat")
try:
    mat.use_nodes = True
except Exception:
    pass
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img
nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.6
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

# ================================================================== previews (EEVEE, transparent film -> flatten/sheet with system python)
scn = bpy.context.scene
scn.world = scn.world or bpy.data.worlds.new("W")
try:
    scn.render.engine = 'BLENDER_EEVEE_NEXT'
except TypeError:
    try:
        scn.render.engine = 'BLENDER_EEVEE'
    except TypeError as e:
        print("ENGINES", e)
print("ENGINE", scn.render.engine)
scn.view_settings.view_transform = 'Standard'
scn.world.use_nodes = True
bgn = next(n for n in scn.world.node_tree.nodes if n.type == "BACKGROUND")
bgn.inputs[0].default_value = (1, 1, 1, 1); bgn.inputs[1].default_value = 0.5
scn.render.film_transparent = True
for nm, rot, en in (("Key", (math.radians(50), 0, math.radians(-30)), 1.6), ("Fill", (math.radians(60), 0, math.radians(150)), 0.4)):
    ld = bpy.data.lights.new(nm, 'SUN'); ld.energy = en
    lo_ = bpy.data.objects.new(nm, ld); lo_.rotation_euler = rot; scn.collection.objects.link(lo_)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = 'ORTHO'
tgt = Vector((0, 0, 0))
views = [("1front", (0, -1, 0)), ("2front34", (0.7, -0.7, 0.15)), ("3side", (1, 0, 0)), ("4back", (0, 1, 0)), ("5high", (-0.15, -0.85, 0.5))]
for vtag, dv in views:
    scn.render.resolution_x, scn.render.resolution_y = 700, 760
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = 3.3
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"{TAG}_{vtag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")
