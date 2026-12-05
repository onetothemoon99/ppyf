# c7 2026-12-05: rounded palm pillow + round centre bar (body side was faceted), green strip -> brown.
# Christmas Reindeer Antlers "c" series (UGC Back accessory) - new design from ref_c.png (1536x1024), 2026-12-04.
# Helpers copied from ugc/XmasWings3/build_antler_wings_b.py (b20).
#   blender.exe -b --factory-startup -P build_reindeer_c.py -- <absolute outdir> <tag>
# Units: 1 Blender unit = 1 stud. X = width, Z = up.
#   -Y = bow side (outward, what others see = "Back View" on the sheet)
#   +Y = body side with the leather harness ("Front View" on the sheet)
# Ref pixels (ref_c.png 1536x1024): x = (px - 768) * S, z = (470 - py) * S. Left wing built, right wing mirrored.
# Target: <= 3800 tris (UGC max 4000), depth (Y) at most 1.4 studs, one mesh, closed shells, one 1024 texture, no glow.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.dirname(os.path.abspath(__file__))
TAG = ARGS[1] if len(ARGS) > 1 else "a1"
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.00357          # 1120 px wing span -> 4.0 studs
DEPTH = 1.4          # max depth
HARNESS = False   # b13: user dropped the leather harness (pad, strap loops, belt, buckle)
def P(px, py, y=0.0):
    return Vector(((px - 768) * S, y, (470 - py) * S))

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

def antler(name, x, y, stops, edge, hl_rgb):
    # u = root..tip, v = around the tube. Smooth satin cartoon antler: dark root, warm tip, dark outline edge, glossy streak.
    u, v = region(name, x, y, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3(stops, u)
    e = (np.clip((a - 0.62) / 0.38, 0, 1) ** 1.3)[..., None]
    col = mix(col, edge, e * 0.8)
    hl = (np.exp(-((v - 0.34) / 0.09) ** 2) * np.clip((u - 0.12) / 0.3, 0, 1) * np.exp(-((u - 0.7) / 0.35) ** 2))[..., None]
    col = mix(col, hl_rgb, hl * 0.6)
    put(name, col)
# b19: ref colours = saturated caramel-orange antlers (ref mid ~169,94,32), softer dark edge, cream glossy streak
antler("ANT", 0, 0, [(0, (150, 70, 20)), (0.3, (190, 100, 32)), (0.7, (214, 124, 44)), (1, (228, 150, 66))],
       (150, 72, 22), (255, 214, 160))   # c5: brighter orange caramel like ref_c
# b9: branch tines start at the beam's mid tone (no dark root) so where a root meets the beam there is no dark patch
def antler_h(name, x, y, h, stops, edge, hl_rgb):
    u, v = region(name, x, y, 512, h)
    a = np.abs(v - 0.5) * 2
    col = lerp3(stops, u)
    col = mix(col, edge, (np.clip((a - 0.62) / 0.38, 0, 1) ** 1.3)[..., None] * 0.8)
    hl = (np.exp(-((v - 0.34) / 0.09) ** 2) * np.clip((u - 0.12) / 0.3, 0, 1) * np.exp(-((u - 0.7) / 0.35) ** 2))[..., None]
    put(name, mix(col, hl_rgb, hl * 0.6))
antler_h("ANTB", 0, 320, 64, [(0, (184, 96, 30)), (0.35, (192, 102, 34)), (0.7, (214, 124, 44)), (1, (228, 150, 66))],
         (150, 72, 22), (255, 214, 160))
# b20: antler "palm" plate that fills the hollow between the beam and the sagging crescent fur (flat caramel, no dark edge)
def palm_tex(name, x, y):
    u, v = region(name, x, y, 256, 128)
    col = lerp3([(0, (214, 128, 46)), (0.6, (196, 110, 38)), (1, (172, 92, 30))], v)   # c7: warmer, closer to the tines
    col = mix(col, (236, 176, 110), (np.exp(-((v - 0.25) / 0.12) ** 2) * 0.25)[..., None])
    put(name, col)
palm_tex("PALM", 0, 704)
# c4: deep glossy gold for the jingle bells (ref: orange-gold, bright top highlight); sits beside PALM, not in the strip column
region("BELLG", 256, 704, 768, 32)
put("BELLG", lerp3([(0, (96, 38, 2)), (0.35, (164, 74, 8)), (0.62, (204, 110, 16)), (0.84, (232, 152, 40)), (1, (252, 210, 120))],   # c6: deeper orange-gold (Roblox sun washes to lemon)
                   np.mgrid[0:32, 0:768][1].astype(np.float32) / 767))

def leaf(name, x, y):
    # golden-brown feather leaf under the fur: centre vein + slanted barbs, darker edge
    u, v = region(name, x, y, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (132, 70, 22)), (0.45, (178, 110, 36)), (0.8, (216, 154, 60)), (1, (242, 200, 112))], u)   # b19: caramel root -> bright gold tip (ref)
    col = mix(col, (150, 86, 26), (np.clip((a - 0.6) / 0.4, 0, 1) ** 1.4)[..., None] * 0.7)
    ph = (u * 11 - a * 2.2) % 1.0
    barb = (np.exp(-((ph - 0.5) / 0.1) ** 2) * (a > 0.12) * (a < 0.85) * (u > 0.1))[..., None]
    col = col * (1 - barb * 0.16)
    vein = (np.exp(-(a / 0.06) ** 2) * (u < 0.95))[..., None]
    col = mix(col, (240, 200, 120), vein * 0.5)
    col = mix(col, (255, 222, 140), (np.exp(-((v - 0.3) / 0.1) ** 2) * np.clip((u - 0.4) / 0.4, 0, 1))[..., None] * 0.45)
    put(name, col)
leaf("LEAF", 0, 128)

def bow_sprite(name, x, y, rim):
    # v across the ribbon: gold rim | gold inner stripe | satin red ; u > 0.9 = gold tail tip
    u, v = region(name, x, y, 512, 128)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, (244, 56, 40)), (0.5, (228, 34, 30)), (0.8, (190, 18, 24)), (1, (158, 10, 20))], a)   # b19: brighter, slightly orange red
    sh = np.exp(-((a - 0.32) / 0.14) ** 2)[..., None] * 0.35
    col = mix(col, (255, 150, 150), sh)
    if rim:
        col[(a > 0.62) & (a < 0.66)] = np.array((252, 206, 86)) / 255     # b12: thinner gold stripes like the ref
        col[a > 0.84] = np.array((254, 212, 96)) / 255   # c5: thicker gold edge
        col[a > 0.97] = np.array((190, 126, 26)) / 255
        col[u > 0.9] = np.array((250, 198, 76)) / 255     # gold arrow tip like the ref
    put(name, col)
bow_sprite("BOW", 0, 384, True)
bow_sprite("BOWS", 512, 384, False)

def fur_tex(name, x, y):
    # u = planar x across a fur lump, v = 0 lit top .. 1 shadowed underside; wispy fur strands
    u, v = region(name, x, y, 512, 256)
    rng = np.random.default_rng(7)
    col = lerp3([(0, (255, 255, 253)), (0.5, (252, 249, 244)), (0.8, (240, 228, 214)), (1, (222, 202, 182))], v)   # b19: warm cream/peach shade like the ref (was pale blue)
    n = np.zeros_like(u)
    for k in range(6):
        f = rng.uniform(18, 46); g = rng.uniform(3, 9); p = rng.uniform(0, 6.3)
        n += np.sin(u * f + np.sin(v * g + p) * 1.6 + p)
    n /= 6
    col = col * (1 - (np.clip(n, 0, 1) * 0.13 * (0.4 + v))[..., None])   # c5: stronger fluffy strands
    put(name, col)
fur_tex("FUR", 512, 0)

def leather(name, x, y, base, edge, stitch):
    # u along the strap, v across: brown leather, darker edges, light dashed stitching near both edges
    u, v = region(name, x, y, 512, 64)
    a = np.abs(v - 0.5) * 2
    col = lerp3([(0, base), (0.7, base), (1, edge)], a)
    col = mix(col, (255, 230, 200), (np.exp(-((v - 0.35) / 0.08) ** 2) * 0.12)[..., None])
    dash = (((u * 40) % 1.0) < 0.55) & (np.abs(a - 0.72) < 0.06)
    col[dash] = np.array(stitch) / 255
    put(name, col)
leather("STRAP", 0, 256, (124, 72, 38), (78, 42, 20), (214, 178, 128))

def pad_tex(name, x, y):
    # planar u,v over the pad: cream suede, darker rim, dashed stitch ring
    u, v = region(name, x, y, 256, 128)
    r = np.sqrt(((u - 0.5) / 0.5) ** 2 + ((v - 0.5) / 0.5) ** 2)
    col = lerp3([(0, (236, 220, 188)), (0.7, (222, 202, 166)), (0.92, (176, 148, 110)), (1, (150, 120, 86))], r)
    ang = np.arctan2(v - 0.5, u - 0.5)
    ring = (np.abs(r - 0.8) < 0.035) & (((ang * 9) % 1.0) < 0.55)
    col[ring] = np.array((150, 112, 72)) / 255
    put(name, col)
pad_tex("PAD", 512, 256)

def buckle_tex(name, x, y):
    # planar: gold frame + strap showing through + gold prong
    u, v = region(name, x, y, 256, 128)
    col = np.zeros(u.shape + (3,), dtype=np.float32) + np.array((236, 186, 60)) / 255
    inner = (np.abs(u - 0.5) < 0.32) & (np.abs(v - 0.5) < 0.26)
    col[inner] = np.array((110, 62, 32)) / 255
    col[(np.abs(u - 0.5) < 0.04) & (np.abs(v - 0.5) < 0.34)] = np.array((250, 214, 110)) / 255
    col = mix(col, (255, 245, 200), (np.exp(-((v - 0.2) / 0.08) ** 2) * (~inner) * 0.5)[..., None])
    put(name, col)
buckle_tex("BUCKLE", 768, 256)

STRIP_Y = 512
def strip(name, stops):
    global STRIP_Y
    region(name, 0, STRIP_Y, 1024, 32)
    u = np.mgrid[0:32, 0:1024][1].astype(np.float32) / 1023
    put(name, lerp3(stops, u))
    STRIP_Y += 32
strip("PUFF", [(0, (222, 204, 186)), (0.35, (242, 234, 224)), (0.65, (253, 250, 246)), (1, (255, 255, 255))])   # b19 warm
strip("GOLD", [(0, (130, 70, 8)), (0.35, (190, 120, 22)), (0.6, (222, 160, 40)), (0.85, (246, 200, 84)), (0.95, (252, 222, 130)), (1, (255, 242, 196))])   # c6 deeper   # b19 lighter gold
strip("BULB", [(0, (236, 146, 16)), (0.4, (252, 192, 40)), (0.75, (255, 218, 84)), (0.92, (255, 238, 160)), (1, (255, 250, 220))])   # b19: gold rim -> near-white core (ref glow)   # b18: warmer/deeper yellow-orange (Roblox sun washed the old cream to white)
strip("BERRY", [(0, (120, 6, 18)), (0.5, (200, 20, 32)), (0.85, (240, 70, 76)), (1, (255, 180, 180))])
strip("BELL_IN", [(0, (50, 28, 4)), (1, (110, 66, 12))])
strip("GREEN", [(0, (176, 100, 36)), (1, (190, 114, 42))])   # c7: was green, bled into PALM in Roblox (mipmaps); now palm brown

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
# rounded "finger" tine: near-constant width, soft dome tip
HORN = ((0.03, 0.4, 0.78, 0.93, 0.99), (1.0, 0.96, 0.9, 0.72, 0.38), (1.0, 0.96, 0.9, 0.72, 0.38), 0.008)
# flat pointed leaf feather
FEATH = ((0.08, 0.55, 0.92), (0.65, 1.0, 0.45), (0.72, 1.0, 0.45), 0.04)
# b10: big rounded wing-covert feather (wide body, soft round tip)
FEATHR = ((0.05, 0.4, 0.75, 0.95), (0.55, 1.0, 0.88, 0.5), (0.6, 1.0, 0.88, 0.5), 0.015)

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

HORN6 = ((0.03, 0.25, 0.5, 0.75, 0.9, 0.98), (1.0, 0.97, 0.94, 0.9, 0.8, 0.5), (1.0, 0.97, 0.94, 0.9, 0.8, 0.5), 0.012)
HORN8 = ((0.02, 0.16, 0.32, 0.5, 0.68, 0.84, 0.94, 0.99), (1.0, 0.92, 0.86, 0.84, 0.84, 0.82, 0.74, 0.48),
         (1.0, 0.92, 0.86, 0.84, 0.84, 0.82, 0.74, 0.48), 0.01)

# b6: beam body stays near full width to the end (slight thumb bulge), then a real half-sphere dome (see horn_c dome=True)
# b7: root (centre side) ~1.5x wide so the beam reads as one solid antler mass down to the fur, like the ref
HORN7D = ((0.02, 0.2, 0.4, 0.6, 0.8, 0.92, 1.0), (1.5, 1.4, 1.1, 0.9, 0.9, 0.95, 0.95),
          (1.0, 0.95, 0.9, 0.86, 0.9, 0.95, 0.95), 0.0)

def horn_c(tag, cps, hw_px, th, y, reg, prof=HORN6, n=6, dome=False):
    """Antler tine on a CUBIC centre line (4 ref-pixel control points) -> C-curves with tips curling in like the ref."""
    b, c1, c2, t_ = [P(px, py, y) for px, py in cps]
    def bez(t):
        u = 1 - t
        return b * (u ** 3) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + t_ * (t ** 3)
    def tan(t):
        u = 1 - t
        return ((c1 - b) * (3 * u * u) + (c2 - c1) * (6 * u * t) + (t_ - c2) * (3 * t * t)).normalized()
    ft, fw, fth, ext = prof
    rings = []
    for t, wf, tf in zip(ft, fw, fth):
        c = bez(t); dd = tan(t); s_ = Vector((-dd.z, 0, dd.x))
        w = hw_px * S * wf
        rings.append([c + s_ * (math.cos(2 * math.pi * j / n) * w) + FRONT * (math.sin(2 * math.pi * j / n) * th * tf) for j in range(n)])
    V = [0.5 + 0.5 * math.cos(2 * math.pi * j / n) for j in range(n)]
    L = (t_ - b).length
    ftu = list(ft)
    tip = t_ + tan(1.0) * (ext * L)
    if dome:                                        # half-sphere cap: 3 rings at 30/60/80 deg, then the pole
        dd = tan(1.0); s_ = Vector((-dd.z, 0, dd.x))
        w = hw_px * S * fw[-1]; d_ = th * fth[-1]
        for ang in (30, 60, 80):
            a_ = math.radians(ang)
            c = t_ + dd * (math.sin(a_) * w)
            rings.append([c + s_ * (math.cos(2 * math.pi * j / n) * w * math.cos(a_)) + FRONT * (math.sin(2 * math.pi * j / n) * d_ * math.cos(a_)) for j in range(n)])
            ftu.append(1.0)
        tip = t_ + dd * w
    tube(tag, rings, lambda r, j: uv_reg(reg, ftu[r], V[j]),
         cap0=bez(0.0) - tan(0.0) * 0.02, cap1=tip,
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

# b11: ref-style bell: round dome top, soft shoulder, waist, then a wide flared lip; last ring = inner lip (dark)
BELL2 = [(0.22, 0.96), (0.42, 0.8), (0.46, 0.56), (0.52, 0.32), (0.66, 0.14), (0.8, 0.03), (0.64, 0.06)]

def bell(c, h, w, tilt, seg=7, prof=None, fwd=0.0, clap=5):
    """tilt = lean in the XZ plane (deg, + = top toward +X); fwd = tip the mouth toward the viewer (-Y) so the
    dark inside + clapper show (b11)."""
    prof = prof or [(0.14, 0.94), (0.34, 0.82), (0.42, 0.56), (0.48, 0.3), (0.64, 0.08), (0.72, 0.0), (0.58, 0.04)]
    tl = math.radians(tilt); fw_ = math.radians(fwd)
    up0 = Vector((math.sin(tl), 0, math.cos(tl))); sd = Vector((math.cos(tl), 0, -math.sin(tl)))
    up = (up0 * math.cos(fw_) - FRONT * math.sin(fw_)).normalized()
    FR = (FRONT * math.cos(fw_) + up0 * math.sin(fw_)).normalized()
    rings, nn = [], []
    for (r, z) in prof:
        ring, nr = [], []
        for j in range(seg):
            a = 2 * math.pi * j / seg + math.pi / seg
            off = sd * (math.cos(a) * r * w) + FR * (math.sin(a) * r * w)
            ring.append(c + up * ((z - 0.5) * h) + off); nr.append(off.normalized() + up * 0.3)
        rings.append(ring); nn.append(nr)
    last = len(prof) - 1
    tube("bells", rings, lambda r, j: uv_strip("GOLD", shade(nn[r][j], 0.3, 1.0)) if r < last else uv_strip("BELL_IN", 0.3),
         cap0=c + up * (0.5 * h), cap1=c + up * (-0.2 * h), cap_uv0=uv_strip("GOLD", 0.85), cap_uv1=uv_strip("BELL_IN", 0.0))
    sphere("bells", c + up * (-0.5 * h), h * 0.12, "GOLD", seg=clap, rings=3, lo=0.0, hi=0.7)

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
# c6: 12-sided soft-square ribbon section for the big bow (RR8 read as hexagonal edges)
RR12 = []
for _i in range(12):
    _t = 2 * math.pi * _i / 12
    _s, _c = math.sin(_t), math.cos(_t)
    RR12.append((math.copysign(abs(_s) ** 0.8, _s), math.copysign(abs(_c) ** 0.8, _c), _t / math.pi if _t <= math.pi else 2 - _t / math.pi))
RR6 = [(0.0, 1.0, 0.0), (1.0, 0.5, 0.25), (1.0, -0.5, 0.75), (0.0, -1.0, 1.0), (-1.0, -0.5, 0.75), (-1.0, 0.5, 0.25)]

def bow_loop(tag, reg, RR, K, ang, L, H, ts, hfs, tts, bulge, droop=0.0):
    """droop (b12): outer end sags down by droop studs (quadratic), so the loop reads as a soft round lobe."""
    d = adir(ang); up = Vector((-d.z, 0, d.x))
    if up.z < 0: up = -up
    hh = [f * H for f in hfs]
    dn = Vector((0, 0, -1))
    cs = [K + d * (L * t) + FRONT * (bulge * math.sin(math.pi * t)) + dn * (droop * t * t) for t in ts]
    rings = [[c + FRONT * (ff * t) + up * (hf * h) for ff, hf, _ in RR] for c, h, t in zip(cs, hh, tts)]
    tube(tag, rings, lambda r, j: uv_reg(reg, ts[r] * 0.85, RR[j][2]),
         cap0=K + d * 0.02, cap1=K + d * (L * 1.0) + dn * droop + FRONT * (bulge * 0.15),
         cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 0.85, 0.5))

def bow_tail(tag, reg, RR, K, ang, L, H, ts, notch, flare=(0.85, 0.3), twist=0.3, wave=0.04):
    dr = adir(ang); side = Vector((-dr.z, 0, dr.x))
    cs, ups, fronts = [], [], []
    for t in ts:
        cs.append(K + dr * (L * t) + side * (wave * math.sin(math.pi * t)) + FRONT * (0.03 * math.sin(math.pi * t)))
        tw = twist * t * (1 if dr.x > 0 else -1)
        ups.append(side * math.cos(tw) + FRONT * math.sin(tw))
        fronts.append(FRONT * math.cos(tw) - side * math.sin(tw))
    rings = [[c + f * (ff * 0.035) + u_ * (hf * H * (flare[0] + flare[1] * t)) for ff, hf, _ in RR]
             for c, u_, f, t in zip(cs, ups, fronts, ts)]
    for j, (ff, hf, vv) in enumerate(RR):           # swallowtail V notch
        rings[-1][j] = rings[-1][j] + dr * (notch * abs(hf) ** 1.5)
    tube(tag, rings, lambda r, j: uv_reg(reg, ts[r], RR[j][2]),
         cap0=cs[0] - dr * 0.03, cap1=cs[-1] + dr * 0.01,
         cap_uv0=uv_reg(reg, 0.0, 0.5), cap_uv1=uv_reg(reg, 1.0, 0.5))

def small_bow(K, back_y=None):
    """b14: loops curl back toward the antler (negative bulge) and, when back_y is given, a short red ribbon runs from
    the knot back into the antler plane so the bow never looks detached from the side."""
    for ang in (165, 15):
        bow_loop("small_bows", "BOWS", RR6, K, ang, 0.3, 0.17, [0.15, 0.6, 0.95], [0.5, 1.0, 0.8], [0.05, 0.07, 0.05], -0.03)
    if back_y is not None:
        rings = [[Vector((K.x, yy, K.z)) + Vector((1, 0, 0)) * (hf * 0.055) + Vector((0, 0, 1)) * (ff * 0.045) for ff, hf, _ in RR6]
                 for yy in (K.y + 0.03, back_y)]
        tube("small_bows", rings, lambda r, j: uv_reg("BOWS", 0.5, RR6[j][2]),
             cap0=Vector((K.x, K.y + 0.01, K.z)), cap1=Vector((K.x, back_y + 0.02, K.z)),
             cap_uv0=uv_reg("BOWS", 0.5, 0.5), cap_uv1=uv_reg("BOWS", 0.5, 0.5))
    for ang in (250, 290):
        bow_tail("small_bows", "BOWS", RR6, K + Vector((0, 0.02, -0.03)), ang, 0.27, 0.065, [0.1, 1.0], 0.07)
    sphere("small_bows", K + FRONT * 0.06, 0.055, "BERRY", seg=4, rings=3)

def fur_lump(c, rx, rz, ry, seg=8, rings=4, tilt=0.0):
    """Puffy fur clump: squashed sphere, planar-x UV + lighting-from-above v into FUR. tilt = degrees in the XZ plane
    (b8: lumps follow the ref's smile-shaped fur arc)."""
    ta = math.radians(tilt); ca, sa = math.cos(ta), math.sin(ta)
    def rot(v):
        return Vector((v.x * ca - v.z * sa, v.y, v.x * sa + v.z * ca))
    rr, nn = [], []
    for i in range(1, rings):
        ph = math.pi * i / rings
        ring, nr = [], []
        for j in range(seg):
            th = 2 * math.pi * j / seg
            n_ = Vector((math.sin(ph) * math.cos(th), math.sin(ph) * math.sin(th), math.cos(ph)))
            ring.append(c + rot(Vector((n_.x * rx, n_.y * ry, n_.z * rz)))); nr.append(rot(n_))
        rr.append(ring); nn.append(nr)
    def fv(n_):
        return min(max(0.42 - 0.5 * n_.z + 0.12 * abs(n_.x), 0.0), 1.0)
    tube("fur", rr, lambda a, j: uv_reg("FUR", 0.5 + 0.5 * nn[a][j].x, fv(nn[a][j])),
         cap0=c + rot(Vector((0, 0, rz))), cap1=c - rot(Vector((0, 0, rz))),
         cap_uv0=uv_reg("FUR", 0.5, 0.0), cap_uv1=uv_reg("FUR", 0.5, 1.0))

def fur_roll(pts_px, r_px, y, n=6, dep=0.85, bumps=3, scallop=0.5, m=15, top=0.12):
    """b10: ONE continuous fur roll along the ref arc (no seams between clumps). Top edge smooth,
    bottom edge scalloped into soft lobes; radius list r_px tapers the outer end."""
    raw = [P(px, py, y) for px, py in pts_px]
    seg = [(raw[i + 1] - raw[i]).length for i in range(len(raw) - 1)]
    tot = sum(seg); pts, rad = [], []
    for k in range(m):                              # resample to m rings by arc length so the lobes are sampled finely
        dist = tot * k / (m - 1); i = 0
        while i < len(seg) - 1 and dist > seg[i]:
            dist -= seg[i]; i += 1
        f = min(dist / seg[i], 1.0)
        pts.append(raw[i].lerp(raw[i + 1], f)); rad.append(r_px[i] * (1 - f) + r_px[i + 1] * f)
    r_px = rad
    rings, nn = [], []
    for i, c in enumerate(pts):
        t = i / (m - 1)
        d = (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized()
        up = Vector((-d.z, 0, d.x))
        if up.z < 0: up = -up
        r = r_px[i] * S
        lobe = abs(math.sin(math.pi * bumps * t)) ** 0.7
        ring, nr = [], []
        for j in range(n):
            a = 2 * math.pi * j / n + math.pi / n
            ca, sa = math.cos(a), math.sin(a)
            k = 1 + scallop * max(0.0, -ca) * lobe + top * max(0.0, ca) * abs(math.sin(math.pi * (bumps + 1) * t)) ** 0.7
            off = up * (ca * r * k) + FRONT * (sa * r * dep)
            ring.append(c + off); nr.append((up * ca + FRONT * sa).normalized())
        rings.append(ring); nn.append(nr)
    def fv(n_):
        return min(max(0.42 - 0.5 * n_.z + 0.1 * abs(n_.x), 0.0), 1.0)
    d0 = (pts[1] - pts[0]).normalized(); d1 = (pts[-1] - pts[-2]).normalized()
    tube("fur", rings, lambda r, j: uv_reg("FUR", r / (m - 1), fv(nn[r][j])),
         cap0=pts[0] - d0 * r_px[0] * S * 0.8, cap1=pts[-1] + d1 * r_px[-1] * S * 0.8,
         cap_uv0=uv_reg("FUR", 0.0, 0.4), cap_uv1=uv_reg("FUR", 1.0, 0.4))

def flat_strap(tag, pts, width, thick, side_axis):
    """Leather strap: rectangle cross-section swept along pts. side_axis = width direction (unit Vector)."""
    rings = []
    for i, c in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        w = side_axis.normalized()
        tn = d.cross(w).normalized()
        hw, ht = width / 2, thick / 2
        rings.append([c + w * hw + tn * ht, c - w * hw + tn * ht, c - w * hw - tn * ht, c + w * hw - tn * ht])
    m = len(pts)
    V = [0.0, 1.0, 1.0, 0.0]
    tube(tag, rings, lambda r, j: uv_reg("STRAP", r / (m - 1), V[j]),
         cap0=pts[0] - (pts[1] - pts[0]).normalized() * 0.005, cap1=pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.005,
         cap_uv0=uv_reg("STRAP", 0.0, 0.5), cap_uv1=uv_reg("STRAP", 1.0, 0.5))

def slab(tag, reg, outline, y0, y1, edge_reg=None):
    """Extruded flat plate in the XZ plane from y0 to y1, planar UV over its bounding box."""
    xs = [p.x for p in outline]; zs = [p.z for p in outline]
    ax, bx, az, bz = min(xs), max(xs), min(zs), max(zs)
    def puv(p):
        return uv_reg(reg, (p.x - ax) / (bx - ax), (bz - p.z) / (bz - az))
    n = len(outline)
    c = Vector((sum(xs) / n, 0, sum(zs) / n))
    f0 = [Vector((p.x, y0, p.z)) for p in outline]; f1 = [Vector((p.x, y1, p.z)) for p in outline]
    cos = f0 + f1 + [Vector((c.x, y0, c.z)), Vector((c.x, y1, c.z))]
    faces, uvs = [], []
    er = edge_reg or reg
    for i in range(n):
        j = (i + 1) % n
        faces.append((2 * n, j, i)); uvs.append([puv(c), puv(outline[j]), puv(outline[i])])
        faces.append((2 * n + 1, n + i, n + j)); uvs.append([puv(c), puv(outline[i]), puv(outline[j])])
        faces.append((i, j, n + j, n + i)); uvs.append([uv_reg(er, 0.02, 0.02)] * 4)
    add(tag, cos, faces, uvs)

def pillow(tag, reg, outline, yc, hd, inset, angs=(70, 40)):
    """c7: rounded 'pillow' plate (soft bevelled edges all round) instead of a sharp flat slab.
    outline = XZ points; edge rings are pulled inward by inset*(1-cos a) and moved to yc +- hd*sin a."""
    pts = [Vector((p.x, 0, p.z)) for p in outline]; n = len(pts)
    c = sum(pts, Vector()) / n
    nrm = []
    for i in range(n):
        d = (pts[(i + 1) % n] - pts[i - 1]).normalized(); m_ = Vector((-d.z, 0, d.x))
        if m_.dot(c - pts[i]) < 0: m_ = -m_
        nrm.append(m_)
    xs = [p.x for p in pts]; zs = [p.z for p in pts]
    ax, bx, az, bz = min(xs), max(xs), min(zs), max(zs)
    def puv(p):
        return uv_reg(reg, (p.x - ax) / (bx - ax), (bz - p.z) / (bz - az))
    seq = [(-1, a) for a in angs] + [(0, 0)] + [(1, a) for a in reversed(angs)]
    rings, base = [], []
    for sgn, a in seq:
        ar = math.radians(a)
        ring = [pts[i] + nrm[i] * (inset * (1 - math.cos(ar))) + Vector((0, yc + sgn * hd * math.sin(ar), 0)) for i in range(n)]
        rings.append(ring); base.append(ring)
    tube(tag, rings, lambda r, j: puv(rings[r][j]),
         cap0=Vector((c.x, yc - hd, c.z)), cap1=Vector((c.x, yc + hd, c.z)), cap_uv0=puv(c), cap_uv1=puv(c))

# ================================================================== left wing (c-series layout, ref_c.png pixels)
YT = 0.10       # antler plane
YF = -0.05      # fur roll centre
YBL = -0.06     # jingle bells
TW = {"tall": 56, "mid": 48, "out": 46}       # tine half widths in ref px
# constant-width tine with a soft dome tip (rounded toy look)
HORNC = ((0.02, 0.25, 0.5, 0.75, 1.0), (1.15, 1.05, 1.0, 0.98, 0.96), (1.0, 0.97, 0.94, 0.92, 0.92), 0.0)

def ell(tag, c, ax, ay, az, strip_name, seg=6, rings=3):
    """Small ellipsoid with arbitrary axes (ax, ay, az = half-axis vectors), flat-coloured from a strip."""
    rr = []
    for i in range(1, rings):
        ph = math.pi * i / rings
        rr.append([c + ax * (math.sin(ph) * math.cos(2 * math.pi * j / seg)) + ay * (math.sin(ph) * math.sin(2 * math.pi * j / seg))
                   + az * math.cos(ph) for j in range(seg)])
    tube(tag, rr, lambda a, j: uv_strip(strip_name, 0.2), cap0=c + az, cap1=c - az,
         cap_uv0=uv_strip(strip_name, 0.2), cap_uv1=uv_strip(strip_name, 0.2))

def jingle(c, r):
    """c4: round sleigh bell like the ref - deep glossy gold, round hole on the front with a slit running down to the
    bottom (keyhole), small loop on top."""
    sphere("bells", c, r, "BELLG", seg=12, rings=7, lo=0.0, hi=0.97)
    X = Vector((1, 0, 0)); Z = Vector((0, 0, 1))
    def surf(deg):                                   # point/normal on the front of the bell, deg below the equator
        a = math.radians(-deg)
        return FRONT * math.cos(a) + Z * math.sin(a)
    # round hole just below the middle
    d = surf(8)
    ell("bells", c + d * (r * 0.95), X * (r * 0.27), d * (r * 0.12), Z * (r * 0.27), "BELL_IN", seg=8, rings=4)
    # slit from the hole down round the bottom (two segments so it follows the curve)
    for deg, half in ((32, 0.3), (58, 0.3), (82, 0.24)):
        d = surf(deg); t = (FRONT * -math.sin(math.radians(-deg)) + Z * math.cos(math.radians(-deg))).normalized()
        ell("bells", c + d * (r * 0.97), X * (r * 0.1), d * (r * 0.09), t * (r * half), "BELL_IN", seg=4, rings=3)
    sphere("bells", c + Z * (r * 1.02), r * 0.3, "BELLG", seg=6, rings=3, sq=(1.0, 0.45, 0.85), lo=0.3, hi=1.0)

def build_half():
    # --- antlers: 3 rounded tines (tall C-curve, middle, short outer) rooted behind the fur
    horn_c("antlers", [(560, 470), (434, 430), (284, 378), (298, 226)], TW["tall"], 0.13, YT, "ANT", prof=HORNC, n=8, dome=True)
    horn_c("antlers", [(560, 450), (512, 385), (462, 322), (460, 272)], TW["mid"], 0.12, YT + 0.03, "ANTB", prof=HORNC, n=8, dome=True)
    horn_c("antlers", [(430, 470), (344, 448), (260, 412), (238, 344)], TW["out"], 0.12, YT + 0.03, "ANTB", prof=HORNC, n=8, dome=True)
    # antler "palm": brown mass behind the bells / fur so no sky shows between the tines and the fur
    pillow("antlers", "PALM", [P(px, py) for px, py in ((292, 440), (340, 414), (430, 404), (520, 405), (610, 420),
                                                         (640, 470), (600, 520), (430, 530), (300, 520), (288, 480))],
           YT + 0.07, 0.12, 0.07)        # c7: rounded, y YT-0.05..YT+0.19 (covers the tine roots on the body side)
    # --- puffy white fur roll (thick, rounded outer end, soft lobes underneath)
    fur_roll([(276, 512), (310, 530), (372, 546), (440, 552), (510, 550), (580, 542), (640, 528)],
             [52, 60, 64, 66, 65, 62, 55], YF, n=10, dep=0.7, bumps=3, scallop=0.4, m=14, top=0.06)   # c5: up ~20 px, smaller
    # --- gold wire + 2 jingle bells
    for yy in (YBL - 0.02,):
        rod("garland", [P(px, py, yy) for px, py in ((342, 370), (384, 394), (436, 412), (494, 423), (548, 426), (592, 438), (632, 446))], 0.018)
    jingle(P(342, 412, YBL), 38 * S)
    jingle(P(548, 470, YBL - 0.03), 42 * S)
    # --- small red side bow on the fur, tied back into the antler
    kb = P(442, 506, YF - 0.30)
    small_bow(kb, back_y=YT)
    # --- dangling gold star under the small bow
    top = P(446, 546, YF - 0.22)
    st = P(448, 722, YF - 0.22)
    rod("chains", [top, st + Vector((0, 0, 0.1))], 0.018)
    sphere("chains", top + Vector((0, 0, 0.02)), 0.035, "GOLD", seg=5, rings=3)
    star(st, 50 * S, 0.08, rot=0)
    sphere("chains", st + Vector((0, 0, 50 * S + 0.03)), 0.045, "GOLD", seg=6, rings=3)   # c5: gold bead above the star
    # --- centre bow, left half: big round loop + long tail with gold edges
    K = P(768, 468, -0.32)
    bow_loop("bow", "BOW", RR12, K + Vector((-0.06, 0, 0.0)), 170, 0.52, 0.33, [0.06, 0.3, 0.6, 0.84, 0.97],
             [0.72, 0.96, 1.0, 0.86, 0.52], [0.1, 0.15, 0.18, 0.16, 0.1], 0.16, droop=0.06)
    bow_tail("bow", "BOW", RR8, K + Vector((-0.11, 0.06, -0.12)), 245, 0.8, 0.14, [0.05, 0.35, 0.7, 1.0], 0.12,
             flare=(0.9, 0.45), twist=0.2, wave=0.05)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== centre pieces (built once)
K = P(768, 468, -0.32)
kc = K + FRONT * 0.07
rings = [[kc + Vector((0, 0, z)) + FRONT * (ff * 0.13) + Vector((1, 0, 0)) * (hf * 0.13) for ff, hf, _ in RR12] for z in (-0.14, 0.14)]
tube("bow", rings, lambda r, j: uv_reg("BOW", 0.5, RR12[j][2]),
     cap0=kc + Vector((0, 0, -0.18)), cap1=kc + Vector((0, 0, 0.18)),
     cap_uv0=uv_reg("BOW", 0.5, 0.5), cap_uv1=uv_reg("BOW", 0.5, 0.5))
# red strap from the knot back into the antler plane (bow is held on; no gap from the side)
rings = [[Vector((0, yy, K.z)) + Vector((1, 0, 0)) * (ff * 0.1) + Vector((0, 0, 1)) * (hf * 0.12) for ff, hf, _ in RR8] for yy in (K.y, YT + 0.04)]
tube("bow", rings, lambda r, j: uv_reg("BOWS", 0.5, 0.3 + 0.4 * RR8[j][2]),
     cap0=Vector((0, K.y - 0.02, K.z)), cap1=Vector((0, YT + 0.07, K.z)), cap_uv0=uv_reg("BOWS", 0.5, 0.5), cap_uv1=uv_reg("BOWS", 0.5, 0.5))
# centre antler bridge behind the bow: joins both palms into one piece
# c7: round brown bar (was a flat slab with sharp edges); ends buried in the palm pillows
_by, _ry, _rz = YT + 0.06, 0.1, 0.13
_xs = (-0.62, -0.31, 0.0, 0.31, 0.62)
_ang = [2 * math.pi * j / 8 for j in range(8)]
rings = [[Vector((x, _by + _ry * math.sin(a), _rz * math.cos(a))) for a in _ang] for x in _xs]
tube("antlers", rings, lambda r, j: uv_reg("PALM", r / 4, 0.5 - 0.45 * math.cos(_ang[j])),
     cap0=Vector((-0.7, _by, 0)), cap1=Vector((0.7, _by, 0)), cap_uv0=uv_reg("PALM", 0.0, 0.5), cap_uv1=uv_reg("PALM", 1.0, 0.5))
# ================================================================== shaping + finish
for v in bm.verts:
    v.co.y = v.co.y - 0.08 * v.co.x ** 2          # wing tips sweep slightly away from the body (-Y)
ys = [v.co.y for v in bm.verts]
y0, y1 = min(ys), max(ys)
kd = min(1.0, DEPTH / (y1 - y0))                   # c: keep natural depth, only shrink if deeper than DEPTH
for v in bm.verts:
    v.co.y = (v.co.y - (y0 + y1) / 2) * kd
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
NAME = "XmasReindeerAntlers"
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
# names follow the ref sheet: "back" = bow side (-Y, what others see), "front" = harness side (+Y)
views = [("1front", (0, 1, 0), 4.8, (900, 600)), ("2front34", (0.72, 0.68, 0.12), 4.8, (900, 600)),
         ("3back", (0, -1, 0), 4.8, (900, 600)), ("4back34", (-0.72, -0.68, 0.12), 4.8, (900, 600)),
         ("5side", (-1, 0, 0), 4.8, (600, 600))]
views.append(("overlay", (0, -1, 0), 1536 * S, (768, 512)))
for tag, dv, osc, res in views:
    if tag == "overlay":
        tgt = P(768, 512, 0)
    scn.render.resolution_x, scn.render.resolution_y = res
    dvv = Vector(dv).normalized()
    cam.location = tgt + dvv * 20
    cam.data.ortho_scale = osc
    cam.rotation_euler = (-dvv).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"{TAG}_{tag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")  # then: python flatten.py <tag>  (puts the transparent renders on the plain background)
