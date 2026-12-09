# Corn ears v2 (ข้าวโพด ฝักทุกระยะ + ผลถือ) 2026-12-09
# Run:  blender.exe -b --factory-startup -P build_corn_ears.py -- <outdir>      (default outdir = ./out)
# Frame: every ear has its BASE at (OX, 0, 0) and points straight up +Z; cob length = 1.0 unit (silk sticks out past it).
#   Ears sit side by side on X (OX below) so one GLB holds all four. Studio places each group at the old ear's base/tip.
#   The open/peeled side faces -Y (Studio turns that side outwards).
# Objects are named "<Ear>__<Colour>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

COLORS = {
    "Husk": (112, 178, 72), "HuskLight": (158, 212, 104), "HuskDark": (78, 142, 56),
    "HuskDry": (196, 178, 104), "HuskDryLight": (222, 206, 140),
    "Gold": (255, 196, 40), "GoldLight": (255, 220, 92),
    "Yellow": (255, 214, 60), "YellowLight": (255, 234, 128),
    "SilkCream": (246, 236, 190), "SilkPink": (222, 150, 120), "SilkBrown": (150, 96, 56),
    "Stem": (96, 156, 64),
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

def frame(t, normal):
    a = t.cross(normal)
    if a.length < 1e-5:
        a = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
    a.normalize()
    b = a.cross(t).normalized()
    return a, b

def oriented_face(bm, verts, want):
    f = bm.faces.new(verts)
    f.normal_update()
    if f.normal.dot(want) < 0:
        f.normal_flip()
    return f

def tube(mat, pts, radii, seg=8, caps=True, normal=(1, 0, 0), flat=1.0):
    """Tube along pts. flat < 1 squashes the cross-section (a thin closed ribbon = a two-sided leaf)."""
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    nv = Vector(normal).normalized()
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a, b = frame(t, nv)
        w = radii[i]
        th = max(w * flat, 0.004)
        rings.append([bm.verts.new(p + a * (math.cos(2 * math.pi * k / seg) * w) + b * (math.sin(2 * math.pi * k / seg) * th)) for k in range(seg)])
    for i in range(n - 1):
        c = (pts[i] + pts[i + 1]) / 2
        for k in range(seg):
            vs = (rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k])
            ctr = sum((v.co for v in vs), Vector()) / 4
            oriented_face(bm, vs, ctr - c).smooth = True
    if caps:
        d0 = pts[0] - pts[1]
        d1 = pts[-1] - pts[-2]
        if radii[0] > 0.003:
            oriented_face(bm, list(rings[0]), d0)
        if radii[-1] > 0.003:
            oriented_face(bm, list(rings[-1]), d1)

def bez3(p0, p1, p2, p3, n):
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    out = []
    for j in range(n):
        t = j / (n - 1)
        out.append((1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3)
    return out

def cob_radius(t, R):
    """Cob outline along t = 0..1: blunt base, fattest near 0.3, tapering to a rounded tip."""
    if t <= 0.0:
        return R * 0.55
    if t < 0.3:
        return R * (0.62 + 0.38 * math.sin(t / 0.3 * math.pi / 2))
    if t < 0.92:
        u = (t - 0.3) / 0.62
        return R * (1.0 - 0.38 * u * u)
    u = (t - 0.92) / 0.08
    return R * 0.62 * math.sqrt(max(0.0, 1 - u * u))

def cob(O, R, mats, rows=18, seg=16, bump=0.0):
    """Kernel cob: quads coloured as a checker (mats[0]/mats[1]); every other ring sits a bit out (kernel rows)."""
    rings = []
    for i in range(rows + 1):
        t = i / rows
        z = t
        r = cob_radius(t, R) * (1.05 if (i % 2 and 0 < i < rows) else 1.0)
        row = []
        for k in range(seg):
            ang = 2 * math.pi * (k + 0.5 * (i % 2)) / seg       # offset rows like real kernels
            row.append(O + Vector((math.cos(ang) * r, math.sin(ang) * r, z)))
        rings.append(row)
    cache = {}
    def vert(mat, i, k):
        key = (mat, i, k % seg)
        v = cache.get(key)
        if v is None:
            p = rings[i][k % seg]
            ax = O + Vector((0, 0, p.z - O.z))
            if mat == mats[0]:
                p = ax + (p - ax) * (1 + bump)
            v = target(mat).verts.new(p)
            cache[key] = v
        return v
    for i in range(rows):
        for k in range(seg):
            mat = mats[(i + k) % 2]
            vs = (vert(mat, i, k), vert(mat, i, k + 1), vert(mat, i + 1, k + 1), vert(mat, i + 1, k))
            ctr = sum((v.co for v in vs), Vector()) / 4
            oriented_face(target(mat), vs, ctr - (O + Vector((0, 0, ctr.z - O.z)))).smooth = True
    # base cap
    bm = target(mats[1])
    oriented_face(bm, [bm.verts.new(p) for p in rings[0]], Vector((0, 0, -1)))

def closed_husk(O, R, mats, tipz=1.18, seg=12, rows=12, twist=0.9):
    """Closed husk wrapped round the cob: stripes of 2 greens that twist a little and close to a point."""
    P = []
    for i in range(rows + 1):
        t = i / rows * tipz
        if t < 0.92:
            r = cob_radius(min(t, 0.9), R) * 1.12
        else:
            u = (t - 0.92) / (tipz - 0.92)
            r = cob_radius(0.92, R) * 1.12 * (1 - u) ** 1.3 + 0.004
        row = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg + twist * t
            row.append(O + Vector((math.cos(ang) * r, math.sin(ang) * r, t)))
        P.append(row)
    cache = {}
    def vert(mat, i, k):
        key = (mat, i, k % seg)
        v = cache.get(key)
        if v is None:
            v = target(mat).verts.new(P[i][k % seg])
            cache[key] = v
        return v
    for i in range(rows):
        for k in range(seg):
            mat = mats[(k // 2) % 2]
            vs = (vert(mat, i, k), vert(mat, i, k + 1), vert(mat, i + 1, k + 1), vert(mat, i + 1, k))
            ctr = sum((v.co for v in vs), Vector()) / 4
            oriented_face(target(mat), vs, ctr - (O + Vector((0, 0, ctr.z - O.z)))).smooth = True
    bm = target(mats[0])
    oriented_face(bm, [bm.verts.new(p) for p in P[0]], Vector((0, 0, -1)))
    return O + Vector((0, 0, tipz))

def leaf(mat, O, ang, R, hug, flare, length, width, droop=0.0, n=9):
    """A husk leaf starting at the cob base on side `ang`: hugs the cob up to `hug`, then bends out by `flare`."""
    d = Vector((math.cos(ang), math.sin(ang), 0))
    p0 = O + d * (R * 0.6) + Vector((0, 0, -0.02))
    p1 = O + d * (R * 1.25) + Vector((0, 0, hug * 0.5))
    p2 = O + d * (R * 1.3 + flare * 0.25) + Vector((0, 0, hug))
    p3 = O + d * (R * 1.3 + flare) + Vector((0, 0, length - droop))
    pts = bez3(p0, p1, p2, p3, n)
    widths = [width * (0.55 + 0.6 * math.sin(math.pi * min(1, (j + 1) / n)) ) * (1 - 0.85 * (j / (n - 1)) ** 2) for j in range(n)]
    tube(mat, pts, widths, seg=6, normal=d, flat=0.12)

def silk(mat, tip, dirs, length, r=0.012, up=0.0):
    for (dx, dy) in dirs:
        d = Vector((dx, dy, 0))
        pts = bez3(tip, tip + Vector((0, 0, length * 0.45 + up)), tip + d * length * 0.5 + Vector((0, 0, length * 0.55 + up)),
                   tip + d * length + Vector((0, 0, length * 0.25 + up)), 5)
        tube(mat, pts, [r, r, r * 0.9, r * 0.8, r * 0.6], seg=4)

def stem(O, mat, length=0.14, r=0.05):
    tube(mat, [O + Vector((0, 0, -length)), O + Vector((0, 0, 0.02))], [r * 0.8, r], seg=8)

SIX = [(math.cos(a), math.sin(a)) for a in [2 * math.pi * k / 6 + 0.3 for k in range(6)]]

# ------------------------------------------------------------- Ear3: young ear, closed green husk, cream silk
MODEL = "Ear3"
O = Vector((0.0, 0, 0))
R = 0.17
stem(O, "Stem")
tip = closed_husk(O, R, ("Husk", "HuskLight"), tipz=1.15)
leaf("HuskLight", O, -math.pi / 2, R, 0.55, 0.06, 0.95, 0.09)            # loose leaf on the outer side
silk("SilkCream", tip, SIX, 0.22)

# ------------------------------------------------------------- Ear4: plump ear, closed husk, pink silk
MODEL = "Ear4"
O = Vector((1.5, 0, 0))
R = 0.21
stem(O, "Stem")
tip = closed_husk(O, R, ("Husk", "HuskDark"), tipz=1.15)
leaf("HuskLight", O, -math.pi / 2, R, 0.5, 0.1, 0.92, 0.11)
leaf("HuskLight", O, -math.pi / 2 + 1.1, R, 0.6, 0.05, 0.98, 0.09)
silk("SilkPink", tip, SIX + [(0.5, -0.8), (-0.6, -0.7)], 0.28, r=0.014)

# ------------------------------------------------------------- Ear5: ripe ear, golden kernels, dry husk opened
MODEL = "Ear5"
O = Vector((3.0, 0, 0))
R = 0.22
stem(O, "Stem")
cob(O, R, ("Gold", "GoldLight"))
for j, a in enumerate([-math.pi / 2 + 1.25, math.pi / 2 + 0.2, math.pi / 2 - 1.3, -math.pi / 2 - 1.2]):
    leaf("HuskDry" if j % 2 == 0 else "HuskDryLight", O, a, R, 0.42, 0.18, 0.8, 0.21)
silk("SilkBrown", O + Vector((0, 0, 0.98)), SIX[:4], 0.16, r=0.012)

# ------------------------------------------------------------- Held: harvested ear, bright kernels, 3 green leaves peeled back
MODEL = "Held"
O = Vector((4.5, 0, 0))
R = 0.24
stem(O, "Stem", length=0.12, r=0.06)
cob(O, R, ("Yellow", "YellowLight"))
for j, a in enumerate([-math.pi / 2, -math.pi / 2 + 2.1, -math.pi / 2 - 2.1]):
    leaf("Husk" if j else "HuskLight", O, a, R, 0.22, 0.24, 0.62, 0.19)

# ------------------------------------------------------------- HeldV2 (2026-12-09 later): realistic held ear
# User: the held ear looked blocky. Kernels are now real round bumps on a dense smooth grid (16 kernel rows
# around x 22 along, 3 verts per kernel each way; grooves between kernels sit lower) with 2 close golds per kernel,
# a rounded tip where kernels shrink, and broad dry husk leaves that wrap the lower half and curl out at the tips.
# Exported to its own GLB (CornHeldV2.glb). Base at (OX,0,0), up +Z, cob length 1.0.
def real_cob(O, R, mats, kcols=16, krows=22, sub=3):
    seg, rows = kcols * sub, krows * sub
    P, M = [], []
    for i in range(rows + 1):
        t = i / rows
        # rounded capsule-like outline: blunt base, long body, dome tip
        if t < 0.08:
            r = R * (0.78 + 0.22 * math.sin(t / 0.08 * math.pi / 2))
        elif t < 0.8:
            r = R * (1.0 - 0.18 * ((t - 0.08) / 0.72) ** 2)
        else:
            u = (t - 0.8) / 0.2
            r = R * 0.82 * math.sqrt(max(0.0, 1 - u ** 1.8))
        fv = (i % sub) / sub
        krow = i // sub
        row = []
        for k in range(seg):
            fu = (k % sub) / sub
            bump = (math.sin(math.pi * fu) * math.sin(math.pi * fv)) ** 0.55
            depth = 0.11 * (1 - 0.6 * max(0.0, (t - 0.8) / 0.2))      # smaller kernels on the tip
            rr = r * (1 - depth + depth * bump) if r > 1e-4 else 0.0
            ang = 2 * math.pi * k / seg
            row.append(O + Vector((math.cos(ang) * rr, math.sin(ang) * rr, t)))
        P.append(row)
    cache = {}
    def vert(mat, i, k):
        key = (mat, i, k % seg)
        v = cache.get(key)
        if v is None:
            v = target(mat).verts.new(P[i][k % seg])
            cache[key] = v
        return v
    for i in range(rows):
        for k in range(seg):
            kr, kc = i // sub, k // sub
            h = ((kr * 73856093) ^ (kc * 19349663)) % 1000            # scattered single light kernels
            mat = mats[1 if h < 220 else 0]
            vs = (vert(mat, i, k), vert(mat, i, k + 1), vert(mat, i + 1, k + 1), vert(mat, i + 1, k))
            ctr = sum((v.co for v in vs), Vector()) / 4
            oriented_face(target(mat), vs, ctr - (O + Vector((0, 0, ctr.z - O.z)))).smooth = True
    bm = target(mats[0])
    oriented_face(bm, [bm.verts.new(p) for p in P[0]], Vector((0, 0, -1)))
    tip = target(mats[0])
    c = tip.verts.new(O + Vector((0, 0, 1.0)))
    ring = [tip.verts.new(p) for p in P[-1]]
    for k in range(seg):
        oriented_face(tip, (ring[k], ring[(k + 1) % seg], c), Vector((0, 0, 1)))

def broad_leaf(mat, O, ang, R, length, width, curl, n=12, cols=7):
    """Broad husk leaf: starts under the cob base, hugs it, then curls outwards; leaf cross-section is a shallow arc."""
    d = Vector((math.cos(ang), math.sin(ang), 0))
    side = Vector((-math.sin(ang), math.cos(ang), 0))
    bm = target(mat)
    P = []
    for j in range(n):
        s = j / (n - 1)
        z = -0.04 + s * length
        out = R * (0.75 + 0.45 * math.sin(min(1, s * 1.6) * math.pi / 2)) + curl * s ** 2.2
        w = width * math.sin(math.pi * min(1.0, 0.12 + s * 0.95)) ** 0.7 * (1 - 0.15 * s)
        row = []
        for c in range(cols):
            a = (c / (cols - 1) - 0.5)                         # -0.5..0.5 across the leaf
            bend = 1 - (2 * a) ** 2                             # arc: middle sits a bit further out
            p = O + d * (out + 0.03 * bend) + side * (a * w) + Vector((0, 0, z - 0.04 * abs(a) * s))
            row.append(p)
        P.append(row)
    th = 0.012
    for sgn in (1, -1):                                         # two skins = a leaf seen from both sides
        V = [[bm.verts.new(p + d * (th * sgn)) for p in row] for row in P]
        for j in range(n - 1):
            for c in range(cols - 1):
                vs = (V[j][c], V[j][c + 1], V[j + 1][c + 1], V[j + 1][c])
                oriented_face(bm, vs, d * sgn).smooth = True

MODEL = "HeldV2"
O = Vector((6.0, 0, 0))
R = 0.2
stem(O, "Stem", length=0.12, r=0.06)
real_cob(O, R, ("Gold", "GoldLight"))
for j, a in enumerate([-math.pi / 2, -math.pi / 2 + 1.55, -math.pi / 2 + 3.14, -math.pi / 2 - 1.55, -math.pi / 2 + 0.8]):
    broad_leaf("HuskDry" if j % 2 == 0 else "HuskDryLight", O, a, R, 0.62 if j < 4 else 0.5, 0.36, 0.22)
silk("SilkBrown", O + Vector((0, 0, 0.99)), SIX[:5], 0.14, r=0.01)

# ------------------------------------------------------------- Ear5V2: same look as HeldV2 for the plant (lower poly)
MODEL = "Ear5V2"
O = Vector((7.5, 0, 0))
R = 0.2
stem(O, "Stem", length=0.12, r=0.05)
real_cob(O, R, ("Gold", "GoldLight"), kcols=12, krows=14, sub=3)
for j, a in enumerate([-math.pi / 2, -math.pi / 2 + 1.55, -math.pi / 2 + 3.14, -math.pi / 2 - 1.55]):
    broad_leaf("HuskDry" if j % 2 == 0 else "HuskDryLight", O, a, R, 0.62, 0.36, 0.22, n=8, cols=5)
silk("SilkBrown", O + Vector((0, 0, 0.99)), SIX[:4], 0.14, r=0.012)

# ------------------------------------------------------------------ build + export (one GLB) + previews
objs = []
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    objs.append(ob)

total = 0
per = {}
for ob in objs:
    ob.data.calc_loop_triangles()
    t = len(ob.data.loop_triangles)
    total += t
    per[ob.name.split("__")[0]] = per.get(ob.name.split("__")[0], 0) + t
    print("  PART", ob.name, "TRIS", t)
print("TRIS_PER_EAR", per, "TOTAL", total)
for model in per:
    vs = [ob.matrix_world @ v.co for ob in objs if ob.name.startswith(model + "__") for v in ob.data.vertices]
    lo = Vector(tuple(min(c[k] for c in vs) for k in range(3)))
    hi = Vector(tuple(max(c[k] for c in vs) for k in range(3)))
    print("BBOX", model, tuple(round(v, 3) for v in lo), tuple(round(v, 3) for v in hi))

for fname, keep in (("CornEars.glb", lambda n: n.split("__")[0] in ("Ear3", "Ear4", "Ear5", "Held")),
                    ("CornHeldV2.glb", lambda n: n.startswith("HeldV2__")), ("CornEar5V2.glb", lambda n: n.startswith("Ear5V2__"))):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:
        ob.select_set(keep(ob.name))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fname), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)

scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
scn.display.shading.show_backface_culling = True
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
scn.render.resolution_x, scn.render.resolution_y = 1400, 600
cam.data.lens = 50
mid = Vector((3.0, 0, 0.55))
for vname, vdir in (("front", Vector((0, -1, 0.25))), ("side", Vector((1, -0.6, 0.35)))):
    cam.location = mid + vdir.normalized() * 8.5
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)
scn.render.resolution_x, scn.render.resolution_y = 800, 800
for tag, hx in (("heldv2", 6.0), ("ear5v2", 7.5)):
  hm = Vector((hx, 0, 0.45))
  for vname, vdir in (("front", Vector((0, -1, 0.3))), ("side", Vector((1, -0.4, 0.5)))):
    cam.location = hm + vdir.normalized() * 2.6
    cam.rotation_euler = (hm - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s_%s.png" % (tag, vname))
    bpy.ops.render.render(write_still=True)
print("DONE")
