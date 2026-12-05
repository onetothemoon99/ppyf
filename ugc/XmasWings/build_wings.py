# Christmas wings UGC (Back accessory), built from ugc/XmasWings/ref.png. Run:
#   blender.exe -b --factory-startup -P build_wings.py -- <outdir>
# Units: 1 Blender unit = 1 stud. X = width, Z = up, viewer looks from -Y (the decorated side).
# Picture -> studs: x = (px - 136) * S, z = (137 - py) * S. Left half is built, right half mirrored.
# UGC rules: one mesh, <= 4000 tris, every shell closed, one texture (palette strips, shading painted in).
import bpy, bmesh, math, sys, os
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

S = 0.03
def P(px, py, y=0.0):
    return Vector(((px - 136) * S, y, (137 - py) * S))

LIGHT = Vector((-0.35, -0.75, 0.55)).normalized()
FRONT = Vector((0, -1, 0))

# ------------------------------------------------------------------ palette texture (1D gradients in strips)
TEX = 256
STRIPS = []
def strip(fn):
    STRIPS.append(fn)
    return len(STRIPS) - 1

def grad(stops):
    def f(u):
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if u <= b:
                k = (u - a) / max(b - a, 1e-6)
                return tuple(ca[i] + (cb[i] - ca[i]) * k for i in range(3))
        return stops[-1][1]
    return f

ST_F_IN = strip(grad([(0, (255, 236, 236)), (0.3, (246, 120, 124)), (0.65, (232, 52, 62)), (1, (206, 28, 44))]))
ST_F_MID = strip(grad([(0, (252, 214, 214)), (0.28, (238, 84, 92)), (0.7, (214, 34, 48)), (1, (184, 20, 36))]))
ST_F_OUT = strip(grad([(0, (244, 170, 172)), (0.25, (222, 52, 62)), (0.7, (196, 24, 40)), (1, (158, 14, 30))]))
ST_FLUFF = strip(grad([(0, (196, 206, 228)), (0.45, (234, 239, 250)), (0.75, (252, 252, 255)), (1, (255, 255, 255))]))
ST_GOLD = strip(grad([(0, (140, 84, 18)), (0.4, (214, 150, 30)), (0.7, (246, 196, 60)), (0.9, (255, 232, 130)), (1, (255, 248, 210))]))
ST_HOLLY = strip(grad([(0, (22, 92, 40)), (0.45, (40, 136, 52)), (0.8, (82, 176, 64)), (1, (140, 204, 96))]))
ST_BERRY = strip(grad([(0, (128, 8, 20)), (0.5, (204, 22, 36)), (0.85, (240, 70, 80)), (1, (255, 170, 170))]))

def ribbon(u):
    # u = angle around the ribbon / 2pi; edges of the ribbon sit at u = .25 and .75
    d = min(abs(u - 0.25), abs(u - 0.75))
    if d < 0.05:
        return (34, 128, 60) if d > 0.018 else (24, 100, 48)
    if d < 0.072:
        return (250, 206, 70)
    back = 0.5 - min(abs(u - 0.5), 0.5)          # 0 at front (u=0/1), .5 at back
    k = min(1.0, back * 2.2)
    return tuple((236, 40, 52)[i] * (1 - k) + (168, 16, 32)[i] * k for i in range(3))
ST_RIBBON = strip(ribbon)
ST_KNOT = strip(lambda u: (250, 206, 70) if abs(u - 0.0) < 0.06 or abs(u - 1.0) < 0.06 or abs(u - 0.5) < 0.06 else ribbon(u))

SH = TEX // 16
def uvc(u, st):
    u = min(max(u, 0.0), 1.0)
    return (0.5 / TEX + u * (TEX - 1.0) / TEX, 1.0 - (st * SH + SH / 2) / TEX)

def make_texture():
    img = bpy.data.images.new("XmasWings_Tex", TEX, TEX, alpha=False)
    px = [0.0] * (TEX * TEX * 4)
    for row in range(TEX):
        st = (TEX - 1 - row) // SH
        fn = STRIPS[st] if st < len(STRIPS) else (lambda u: (255, 255, 255))
        for x in range(TEX):
            c = fn(x / (TEX - 1))
            i = (row * TEX + x) * 4
            px[i:i + 4] = [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "XmasWings_Tex.png")
    img.file_format = 'PNG'
    img.save()
    return img

# ------------------------------------------------------------------ mesh helpers
bm = bmesh.new()
UVL = bm.loops.layers.uv.new("UVMap")
COUNT = {}

def add_shell(tag, cos, faces, uvfn):
    """cos: vertex coords; faces: index tuples; uvfn(face_idx, vert_idx, corner) -> uv"""
    vs = [bm.verts.new(c) for c in cos]
    n = 0
    for fi, f in enumerate(faces):
        try:
            face = bm.faces.new([vs[i] for i in f])
        except ValueError:
            continue
        for k, (lp, i) in enumerate(zip(face.loops, f)):
            lp[UVL].uv = uvfn(fi, i, k, f)
        n += len(f) - 2
    COUNT[tag] = COUNT.get(tag, 0) + n

def loft(tag, rings, cap0, cap1, uv_ring, uv_cap0, uv_cap1):
    """rings: list of rings (same length n). caps are single points. uv_ring(r, j, wrapped) -> uv"""
    n = len(rings[0])
    cos, faces = [], []
    for r in rings:
        cos += list(r)
    i0 = len(cos); cos.append(cap0)
    i1 = len(cos); cos.append(cap1)
    meta = {}
    def vid(r, j):
        return r * n + j
    for r in range(len(rings) - 1):
        for j in range(n):
            jn = (j + 1) % n
            faces.append((vid(r, j), vid(r, jn), vid(r + 1, jn), vid(r + 1, j)))
            meta[len(faces) - 1] = ("q", r, j)
    for j in range(n):
        jn = (j + 1) % n
        faces.append((i0, vid(0, jn), vid(0, j)))
        meta[len(faces) - 1] = ("c0", 0, j)
        last = len(rings) - 1
        faces.append((i1, vid(last, j), vid(last, jn)))
        meta[len(faces) - 1] = ("c1", last, j)
    def uvfn(fi, i, k, f):
        kind, r, j = meta[fi]
        if i == i0:
            return uv_cap0()
        if i == i1:
            return uv_cap1()
        rr, jj = divmod(i, n)
        wrapped = (j == n - 1 and jj == 0)
        return uv_ring(rr, jj, wrapped)
    add_shell(tag, cos, faces, uvfn)

def shade_u(nrm, lo=0.0, hi=1.0):
    return lo + (hi - lo) * (0.5 + 0.5 * nrm.normalized().dot(LIGHT))

def catmull(pts, n):
    out = []
    P_ = [pts[0]] + pts + [pts[-1]]
    segs = len(pts) - 1
    for i in range(n):
        t = i / (n - 1) * segs
        s = min(int(t), segs - 1)
        u = t - s
        p0, p1, p2, p3 = P_[s], P_[s + 1], P_[s + 2], P_[s + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    return out

def adir(deg):
    a = math.radians(deg)
    return Vector((math.cos(a), 0, math.sin(a)))

# ------------------------------------------------------------------ parts
def feather(base, ang, L, W, th, curl, st, rings=(0.1, 0.34, 0.6, 0.8, 0.93)):
    pts, ds = [base.copy()], []
    p = base.copy()
    N = 20
    for i in range(N):
        t = (i + 0.5) / N
        d = adir(ang + curl * t * t)
        p = p + d * (L / N)
        pts.append(p.copy())
    def at(t):
        f = t * N
        i = min(int(f), N - 1)
        k = f - i
        return pts[i].lerp(pts[i + 1], k), (pts[i + 1] - pts[i]).normalized()
    R = []
    for t in rings:
        c, d = at(t)
        side = Vector((-d.z, 0, d.x))
        w = W * (0.5 + 0.5 * t / 0.55) if t < 0.55 else W * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 2))
        R.append([c + side * w, c + FRONT * th, c - side * w, c - FRONT * th * 0.6])
    tip, _ = at(1.0)
    def uvr(r, j, wr):
        u = rings[r]
        if j == 1: u = max(0.0, u - 0.12)   # lighter ridge on the front
        return uvc(u, st)
    loft("feathers", R, base, tip, uvr, lambda: uvc(0.0, st), lambda: uvc(1.0, st))

def fluff_roll(pts_px, y, R_px, n_rings=26, n_side=6, bumps=7):
    path = catmull([P(a, b, y) for a, b in pts_px], n_rings + 2)
    rings, norms = [], []
    for i in range(1, n_rings + 1):
        c = path[i]
        t = (path[i + 1] - path[i - 1]).normalized()
        nz = Vector((-t.z, 0, t.x))            # in-plane normal (points up/out for this path direction)
        s = (i - 1) / (n_rings - 1)
        r = R_px * S * (0.62 + 0.38 * abs(math.sin(math.pi * bumps * s)) ** 0.6) * (0.75 + 0.25 * math.sin(math.pi * min(1, s * 1.1)))
        ring, nr = [], []
        for j in range(n_side):
            a = 2 * math.pi * j / n_side
            dirv = nz * math.cos(a) + FRONT * math.sin(a) * 0.85
            ring.append(c + dirv * r)
            nr.append(dirv)
        rings.append(ring)
        norms.append(nr)
    cap0 = path[0]
    cap1 = path[-1]
    loft("fluff", rings, cap0, cap1,
         lambda r, j, wr: uvc(shade_u(norms[r][j], 0.35, 1.0), ST_FLUFF),
         lambda: uvc(0.6, ST_FLUFF), lambda: uvc(0.6, ST_FLUFF))

def lobe(tag, start, end, H, D, prof, n=8, st=ST_RIBBON, tilt_up=None, dent=0.0):
    ax = end - start
    L = ax.length
    ax.normalize()
    up = Vector((-ax.z, 0, ax.x)) if tilt_up is None else tilt_up
    if up.z < 0: up = -up
    rings = []
    for t, h in prof:
        c = start + ax * (L * t)
        ring = []
        for j in range(n):
            a = 2 * math.pi * j / n
            dd = D * h
            front = math.cos(a)
            # dent: pull the front centre back a little (folded ribbon look)
            fd = dd * (1 - dent * max(0, front) ** 4 * math.sin(math.pi * t))
            ring.append(c + FRONT * (math.cos(a) * fd) + up * (math.sin(a) * H * h))
        rings.append(ring)
    loft(tag, rings, start + ax * (L * prof[0][0] * 0.5), start + ax * L,
         lambda r, j, wr: uvc(1.0 if wr else j / n, st),
         lambda: uvc(0.0, st), lambda: uvc(0.0, st))

def holly_leaf(c, ang, L, W, th):
    d = adir(ang); side = Vector((-d.z, 0, d.x))
    outline = [c]
    k = 4  # spikes per side
    right, left = [], []
    for i in range(1, 2 * k):
        t = i / (2 * k)
        w = W * math.sin(math.pi * t) ** 0.7 * (1.25 if i % 2 == 1 else 0.82)
        p = c + d * (L * t)
        right.append(p + side * w)
        left.append(p - side * w)
    tip = c + d * L
    outline = [c] + right + [tip] + left[::-1]
    m = len(outline)
    mid = c + d * (L * 0.5)
    cos = outline + [mid + FRONT * th * 1.4, mid - FRONT * th]
    f_i, b_i = m, m + 1
    faces = []
    for i in range(m):
        inext = (i + 1) % m
        faces.append((f_i, inext, i))
        faces.append((b_i, i, inext))
    def uvfn(fi, i, kk, f):
        if i == f_i: return uvc(0.62, ST_HOLLY)
        if i == b_i: return uvc(0.2, ST_HOLLY)
        p = cos[i]
        t = (p - c).dot(d) / L
        return uvc(0.25 + 0.55 * t, ST_HOLLY)
    add_shell("holly", cos, faces, uvfn)

def sphere(tag, c, r, st, seg=6, rings=4, sq=1.0, lo=0.0, hi=1.0):
    rr = []
    norms = []
    for i in range(1, rings):
        phi = math.pi * i / rings
        ring, nr = [], []
        for j in range(seg):
            th = 2 * math.pi * j / seg
            n_ = Vector((math.sin(phi) * math.cos(th), math.sin(phi) * math.sin(th) * sq, math.cos(phi)))
            ring.append(c + n_ * r)
            nr.append(n_)
        rr.append(ring); norms.append(nr)
    top = c + Vector((0, 0, r)); bot = c - Vector((0, 0, r))
    loft(tag, rr, top, bot,
         lambda r_, j, wr: uvc(shade_u(norms[r_][j], lo, hi), st),
         lambda: uvc(shade_u(Vector((0, 0, 1)), lo, hi), st), lambda: uvc(shade_u(Vector((0, 0, -1)), lo, hi), st))

def bell(c, h, w, tilt_deg):
    # lathe profile (radius, z) top->bottom->inside, axis = local up
    prof = [(0.16, 0.92), (0.34, 0.80), (0.42, 0.55), (0.48, 0.25), (0.62, 0.06), (0.70, 0.0), (0.58, 0.03), (0.38, 0.2)]
    seg = 8
    tl = math.radians(tilt_deg)
    up = Vector((math.sin(tl), 0, math.cos(tl)))
    sd = Vector((math.cos(tl), 0, -math.sin(tl)))
    rings, norms = [], []
    for (r, z) in prof:
        ring, nr = [], []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            off = sd * (math.cos(a) * r * w) + FRONT * (math.sin(a) * r * w)
            ring.append(c + up * ((z - 0.5) * h) + off)
            nr.append((off.normalized() + up * 0.35))
        rings.append(ring); norms.append(nr)
    top = c + up * (0.5 * h)
    inner = c + up * ((0.32 - 0.5) * h)
    loft("bells", rings, top, inner,
         lambda r, j, wr: uvc(shade_u(norms[r][j], 0.05, 1.0) if r < 6 else 0.05, ST_GOLD),
         lambda: uvc(0.9, ST_GOLD), lambda: uvc(0.02, ST_GOLD))
    # top loop knob + clapper
    sphere("bells", c + up * (0.55 * h), h * 0.12, ST_GOLD, seg=6, rings=3)
    sphere("bells", c + up * (-0.5 * h) - up * h * 0.02, h * 0.13, ST_GOLD, seg=6, rings=3, lo=0.0, hi=0.6)

def star(c, R, th, rot=0.0, puff=1.0):
    pts = []
    for i in range(10):
        a = math.radians(90 + rot + 36 * i)
        r = R if i % 2 == 0 else R * 0.47
        pts.append(c + Vector((math.cos(a) * r, 0, math.sin(a) * r)))
    f = c + FRONT * th * puff
    b = c - FRONT * th * 0.8
    cos = pts + [f, b]
    faces = []
    for i in range(10):
        j = (i + 1) % 10
        faces.append((10, j, i))
        faces.append((11, i, j))
    def uvfn(fi, i, k, fc):
        if i == 10: return uvc(0.97, ST_GOLD)
        if i == 11: return uvc(0.3, ST_GOLD)
        p = cos[i] - c
        n_ = Vector((p.x, -0.6 * R, p.z))
        return uvc(shade_u(n_, 0.2, 0.85), ST_GOLD)
    add_shell("stars", cos, faces, uvfn)

def chain(a, b, sag, spacing, bead_r):
    # catenary-ish quadratic sag, beads = 6-sided bicones along the path
    L = (b - a).length
    n = max(2, int(L / spacing))
    for i in range(n + 1):
        t = i / n
        p = a.lerp(b, t) + Vector((0, 0, -sag * 4 * t * (1 - t)))
        t2 = min(1, t + 0.01)
        q = a.lerp(b, t2) + Vector((0, 0, -sag * 4 * t2 * (1 - t2)))
        d = (q - p).normalized() if i < n else d
        s1 = Vector((-d.z, 0, d.x))
        ring, nr = [], []
        for j in range(6):
            ang = 2 * math.pi * j / 6
            o = s1 * math.cos(ang) + FRONT * math.sin(ang)
            ring.append(p + o * bead_r)
            nr.append(o)
        loft("chains", [ring], p - d * bead_r * 1.7, p + d * bead_r * 1.7,
             lambda r, j, wr, nr=nr: uvc(shade_u(nr[j], 0.1, 1.0), ST_GOLD),
             lambda: uvc(0.5, ST_GOLD), lambda: uvc(0.5, ST_GOLD))

# ------------------------------------------------------------------ build left half (mirrored later)
def build_half():
    C = P(116, 104)
    rows = [  # (count, base r px, angle from, to, L(px) at outer, at bottom, half width px, y, strip)
        (7, 38, 150, 262, 72, 52, 12.5, 0.16, ST_F_OUT),
        (6, 26, 158, 254, 58, 44, 12.0, 0.04, ST_F_MID),
        (5, 15, 166, 246, 44, 34, 11.0, -0.08, ST_F_IN),
    ]
    for cnt, rb, a0, a1, L0, L1, hw, yy, st in rows:
        for i in range(cnt):
            k = i / (cnt - 1)
            ang = a0 + (a1 - a0) * k
            Lp = L0 + (L1 - L0) * max(0, (ang - 200) / 62)
            base = C + adir(ang) * (rb * S)
            base.y = yy + 0.028 * i
            feather(base, ang, Lp * S, hw * S, 0.06, -30, st)
    # white fluff along the top edge (two rolls: big outer + smaller inner for volume)
    fluff_roll([(124, 122), (113, 96), (97, 73), (77, 57), (56, 47), (37, 47), (22, 58)], -0.22, 19, n_rings=30, n_side=6, bumps=7)
    # holly cluster + berries
    H = P(93, 108, -0.42)
    for ang, L in [(150, 26), (100, 22), (35, 24)]:
        holly_leaf(H, ang, L * S, 6.5 * S, 0.05)
    for dx, dz, r in [(-4, 3, 5.4), (5, 4, 5.4), (0, -5, 5.6)]:
        sphere("berries", H + Vector((dx * S, -0.12, dz * S)), r * S, ST_BERRY, seg=6, rings=4)
    # bell under the holly
    bell(P(80, 140, -0.38), 24 * S, 25 * S, 18)
    # gold star on the wing top
    star(P(62, 54, -0.86), 9 * S, 0.08, rot=-8)
    # chains from the bell to hanging stars
    B = P(80, 156, -0.36)
    s1 = P(48, 224, -0.36); s2 = P(102, 214, -0.36)
    chain(B, s1 + Vector((0, 0, 9 * S)), 0.25, 6.5 * S, 1.7 * S)
    chain(B + Vector((0.05, 0, 0)), s2 + Vector((0, 0, 9 * S)), 0.18, 6.5 * S, 1.7 * S)
    star(s1, 11 * S, 0.09, rot=6)
    star(s2, 11 * S, 0.09, rot=-6)

build_half()
# mirror everything built so far to the right side
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ------------------------------------------------------------------ bow (centre)
K = P(136, 146, -0.55)
loop_prof = [(0.0, 0.36), (0.18, 0.55), (0.42, 0.86), (0.66, 1.0), (0.84, 0.88), (0.95, 0.55)]
for sgn in (-1, 1):
    end = K + Vector((sgn * 40 * S, 0.05, 10 * S))
    lobe("bow", K, end, 20 * S, 11 * S, loop_prof, n=8, dent=0.55)
    # tails: hang down and out, flat ribbon
    tail_end = K + Vector((sgn * 22 * S, 0.02, -48 * S))
    tprof = [(0.0, 0.7), (0.3, 0.85), (0.6, 0.95), (0.88, 1.0)]
    ax = (tail_end - K).normalized()
    lobe("bow", K, tail_end, 9.5 * S, 3.2 * S, tprof, n=8)
# knot: short vertical roll
kprof = [(0.0, 0.8), (0.2, 1.0), (0.8, 1.0), (1.0, 0.8)]
lobe("bow", K + Vector((0, -0.08, -13 * S)), K + Vector((0, -0.08, 13 * S)), 12 * S, 9 * S, kprof, n=8, st=ST_KNOT,
     tilt_up=Vector((1, 0, 0)))

# ------------------------------------------------------------------ gentle back-bend of the wings + finish
for v in bm.verts:
    v.co.y += 0.07 * v.co.x * v.co.x
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
me = bpy.data.meshes.new("XmasWings")
bm.to_mesh(me)
bm.free()
ob = bpy.data.objects.new("XmasWings", me)
bpy.context.scene.collection.objects.link(ob)
for p in me.polygons:
    p.use_smooth = True

img = make_texture()
mat = bpy.data.materials.new("XmasWings_Mat")
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tx = nt.nodes.new("ShaderNodeTexImage")
tx.image = img
tx.interpolation = 'Linear'
nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.6
me.materials.append(mat)

me.calc_loop_triangles()
tris = len(me.loop_triangles)
xs = [v.co for v in me.vertices]
lo = [min(v[i] for v in xs) for i in range(3)]
hi = [max(v[i] for v in xs) for i in range(3)]
print("TRIS", tris, COUNT)
print("SIZE studs  X %.2f  Z(height) %.2f  Y(depth) %.2f" % (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
print("BOUNDS", [round(a, 2) for a in lo], [round(a, 2) for a in hi])
# watertight check
bm2 = bmesh.new(); bm2.from_mesh(me)
nm = sum(1 for e in bm2.edges if not e.is_manifold)
print("NON_MANIFOLD_EDGES", nm)
bm2.free()

bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True)
bpy.context.view_layer.objects.active = ob
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "XmasWings.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "XmasWings.fbx"), use_selection=True, path_mode='COPY',
                         embed_textures=True, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_ALL')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "XmasWings.glb"), export_format='GLB', use_selection=True)

# ------------------------------------------------------------------ previews
scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
sh = scn.display.shading
sh.color_type = 'TEXTURE'
scn.view_settings.view_transform = 'Standard'
sh.show_cavity = False
sh.show_shadows = False
scn.render.resolution_x, scn.render.resolution_y = 700, 680
scn.world = scn.world or bpy.data.worlds.new("W")
scn.world.color = (0.55, 0.70, 0.88)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
for tag, loc, light, ortho in [("front", (0, -20, -0.1), 'FLAT', True), ("front_lit", (0, -20, -0.1), 'STUDIO', True),
                               ("angle", (9, -14, 4), 'STUDIO', False), ("side", (-16, 6, 1), 'STUDIO', False)]:
    sh.light = light
    cam.data.type = 'ORTHO' if ortho else 'PERSP'
    cam.data.ortho_scale = 8.2
    cam.data.lens = 60
    cam.location = loc
    cam.rotation_euler = (Vector((0, 0, -0.1)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, f"preview_{tag}.png")
    bpy.ops.render.render(write_still=True)
print("DONE")
