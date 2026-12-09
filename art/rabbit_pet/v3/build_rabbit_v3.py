# Rabbit pet v3 (กระต่ายน้อย, PetId PastelPinkRabbit) 2026-12-09 — rebuilt from the user's picture (ref.webp).
# v3: face painted into a texture (soft blush, gradient eyes, ω mouth), tufted fur edges, mochi head, spoon ears
#     close together, pear body, bigger bow with long wavy tails. v1/v2 outputs kept in v1/, v2/ (v2 script: v2/build_rabbit_v2.py).
# Mesh helpers (sph, sphn, tube, bez, surf ...) come from ../polar_bear_pet/build_polar_bear.py.
# Run:  blender.exe -b --factory-startup -P build_rabbit.py -- <outdir>
# Units: 1 Blender unit = 1 stud. Origin = ground under the feet. Faces Blender +Y. Up = +Z. Character right = +X.
# One GLB per moving part: RabbitBody, Head, EarL/R, ArmL/R, LegL/R, Tail. PIVOT lines = joint points for the Motor6Ds.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS; the head fur (FaceTex) carries face.png.
import bpy, bmesh, math, sys, os, random, json
import numpy as np
from mathutils import Vector, Matrix, Euler, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

LIB = open(os.path.join(HERE, "..", "polar_bear_pet", "build_polar_bear.py"), encoding="utf-8").read()
def section(a, b):
    i = LIB.index(a)
    return LIB[i:LIB.index(b, i)]

COLORS = {
    "Fur": (255, 255, 255), "FaceTex": (255, 255, 255), "EarIn": (250, 178, 192),
    "Shine": (255, 255, 255), "Bow": (250, 178, 198), "BowDark": (236, 148, 172), "Bell": (238, 190, 70), "BellDark": (150, 100, 30),
}
exec(section("def lin(", "COLORS = {"))
exec(section("MATS = {}", "def rosette("))
PIVOTS = {}

# ------------------------------------------------------------------ helpers
def tufts(model, mat, amp=0.035, scale=9.0, base=0.006):
    """Fluffy fur: small pointed tufts (voronoi peaks) pushed out along the normal + a little soft noise."""
    bm = BM[(model, mat)]
    bm.normal_update()
    moves = []
    for v in bm.verts:
        d = noise.voronoi(v.co * scale)[0][0]
        t = max(0.0, 1.0 - d * 1.5) ** 2
        moves.append(v.normal * (amp * t + base * (0.5 + noise.noise(v.co * 30))))
    for v, m in zip(bm.verts, moves):
        v.co += m

def deform(model, mat, fn):
    for v in BM[(model, mat)].verts:
        v.co = fn(v.co)

# ------------------------------------------------------------------ body: pear / bean, belly low and round
MODEL = "RabbitBody"
BC = Vector((0, 0, 0.60))
BR = Vector((0.33, 0.32, 0.50))
sph("Fur", tuple(BR), BC, seg=80, rings=56)
sph("Fur", (0.30, 0.29, 0.24), BC + Vector((0, 0, 0.44)), seg=40, rings=24)      # neck (hidden under the head)
def pear(co):
    r = co - BC
    low = max(0.0, min(1.0, -r.z / BR.z + 0.25))
    k = 1.0 + 0.24 * low                                                         # wider low, narrow top
    return BC + Vector((r.x * k, r.y * k + (0.04 * low if r.y > 0 else 0), r.z))
deform("RabbitBody", "Fur", pear)
tufts("RabbitBody", "Fur", amp=0.014, scale=22, base=0.004)

# ---- bow: big soft satin bow under the chin, crease in each loop, long wavy tails, gold bell
BK = Vector((0, 0.36, 1.02))
for sx in (1, -1):
    loop = bez([BK + Vector((sx * 0.03, 0.0, 0.0)), BK + Vector((sx * 0.16, 0.03, 0.14)), BK + Vector((sx * 0.31, -0.02, 0.09)),
                BK + Vector((sx * 0.30, -0.01, -0.07)), BK + Vector((sx * 0.03, 0.0, -0.02))], 20)
    wl = [0.035 + 0.075 * math.sin(math.pi * 0.5 * min(1, i / 6)) for i in range(14)] + [0.1, 0.09, 0.075, 0.06, 0.045, 0.03]
    tube("Bow", loop, wl, seg=16, flat=0.3, normal=(0, 1, 0))
    crease = bez([BK + Vector((sx * 0.05, 0.05, 0.0)), BK + Vector((sx * 0.15, 0.06, 0.045)), BK + Vector((sx * 0.24, 0.04, 0.03))], 8)
    tube("BowDark", crease, [0.01, 0.014, 0.016, 0.016, 0.015, 0.013, 0.01, 0.006], seg=6, flat=0.5, normal=(0, 1, 0))
    tl = bez([BK + Vector((sx * 0.03, 0.02, -0.04)), BK + Vector((sx * 0.11, 0.06, -0.12)), BK + Vector((sx * 0.06, 0.05, -0.22)),
              BK + Vector((sx * 0.15, 0.03, -0.32))], 14)
    tube("Bow", tl, [0.04 + 0.0035 * i for i in range(14)], seg=12, flat=0.22, normal=(0, 1, 0))
tube("Bow", [Vector((math.cos(math.radians(a)) * 0.315, 0.02 + math.sin(math.radians(a)) * 0.30, 1.03)) for a in range(-90, 283, 12)],
     0.04, seg=10, caps=False, normal=(0, 0, 1), flat=0.9)
sph("BowDark", (0.06, 0.05, 0.065), BK + Vector((0, 0.03, 0.0)), seg=18, rings=12)
BE = BK + Vector((0, 0.10, -0.06))
sph("Bell", 0.07, BE, seg=24, rings=16)
cyl("Bell", 0.075, 0.075, 0.016, BE + Vector((0, 0, -0.005)), seg=24)
sphn("BellDark", (0.012, 0.035, 0.006), BE + Vector((0, 0.077, -0.025)), (0, 1, 0), seg=8, rings=4)
sph("BellDark", 0.017, BE + Vector((0, 0.074, -0.05)), seg=8, rings=6)
sph("Shine", (0.022, 0.01, 0.028), BE + Vector((-0.032, 0.063, 0.03)), seg=8, rings=6)

# ------------------------------------------------------------------ head: mochi (wider than tall, full lower cheeks), face = texture
MODEL = "RabbitHead"
PIVOTS["Neck"] = Vector((0, 0, 1.12))
HC = Vector((0, 0.04, 1.56))
HR = Vector((0.54, 0.45, 0.47))
sph("FaceTex", tuple(HR), HC, seg=96, rings=64)
def mochi(co):
    r = co - HC
    low = max(0.0, -r.z / HR.z)
    k = 1.0 + 0.10 * math.sin(math.pi * min(1.0, low * 1.4))                     # cheeks bulge out below the middle
    z = r.z * (0.92 if r.z < 0 else 1.0)                                         # slightly flatter chin
    return HC + Vector((r.x * k, r.y * (1 + 0.04 * low), z))
deform("RabbitHead", "FaceTex", mochi)
bm = BM[("RabbitHead", "FaceTex")]
smooth_pos = [v.co.copy() for v in bm.verts]
tufts("RabbitHead", "FaceTex", amp=0.013, scale=24, base=0.003)
# keep the face (front centre) smooth so the painted face is not broken up by tufts
for v, s0 in zip(bm.verts, smooth_pos):
    r = s0 - HC
    if r.y > 0.18:
        w = min(1.0, (r.y - 0.18) / 0.12) * max(0.0, 1.0 - (abs(r.x) / 0.50) ** 4) * max(0.0, 1.0 - ((r.z + 0.02) / 0.34) ** 4)
        v.co = v.co.lerp(s0, w)
EYES = [(sx * 0.25, -0.04) for sx in (1, -1)]

# planar front UVs: x,z window around the head; back half -> white corner
WIN = 0.62
uvl = bm.loops.layers.uv.new("UVMap")
for f in bm.faces:
    for lp in f.loops:
        cc = lp.vert.co
        if cc.y > HC.y - 0.02:
            lp[uvl].uv = ((cc.x + WIN) / (2 * WIN), (cc.z - (HC.z - WIN)) / (2 * WIN))
        else:
            lp[uvl].uv = (0.004, 0.996)

def head_point(x, z):
    """Front-most head vertex near world x, HC.z + z."""
    best = None
    for v in bm.verts:
        if v.co.y > HC.y and abs(v.co.x - x) < 0.025 and abs(v.co.z - (HC.z + z)) < 0.025:
            if best is None or v.co.y > best.y:
                best = v.co.copy()
    return best

for (ex, ez) in EYES:                                    # tiny raised highlight so the painted eye looks glossy
    p = head_point(ex - 0.032, ez + 0.042)
    if p is not None:
        n = (p - HC).normalized()
        sphn("Shine", (0.03, 0.034, 0.008), p + n * 0.004, n, seg=12, rings=6)

# ------------------------------------------------------------------ face texture (numpy, linear colour, saved as sRGB PNG)
TEX = 1024
img = np.ones((TEX, TEX, 4), dtype=np.float32)
ys, xs = np.mgrid[0:TEX, 0:TEX]
WX = xs / TEX * 2 * WIN - WIN                      # world x of each pixel (row 0 = bottom, Blender image order)
WZ = ys / TEX * 2 * WIN - WIN                      # world z offset from HC.z
def c(rgb):
    return np.array([lin(v) for v in rgb], dtype=np.float32)
def paint(mask, rgb, alpha=1.0):
    a = np.clip(mask, 0, 1)[..., None] * alpha
    col = rgb if isinstance(rgb, np.ndarray) else c(rgb)
    img[..., :3] = img[..., :3] * (1 - a) + col * a
def ell(cx, cz, rx, rz, soft=0.004):
    d = np.sqrt(((WX - cx) / rx) ** 2 + ((WZ - cz) / rz) ** 2)
    return np.clip((1 - d) * min(rx, rz) / soft, 0, 1)
def gauss(cx, cz, rx, rz):
    return np.exp(-(((WX - cx) / rx) ** 2 + ((WZ - cz) / rz) ** 2) * 2.2)

for sx in (1, -1):                                  # blush: soft round pink below-outside the eyes
    paint(gauss(sx * 0.33, -0.135, 0.12, 0.09), (248, 150, 175), 1.0)
for (ex, ez) in EYES:                               # eyes
    rx, rz = 0.095, 0.112
    paint(ell(ex, ez, rx + 0.008, rz + 0.008), (30, 16, 14))
    g = np.clip((WZ - (ez - rz)) / (2 * rz), 0, 1)[..., None]
    grad = c((118, 60, 38)) * (1 - g) + c((34, 17, 13)) * g
    paint(ell(ex, ez, rx, rz), grad)
    paint(ell(ex, ez + 0.012, rx * 0.62, rz * 0.62, 0.01), (22, 10, 8), 0.9)
    paint(ell(ex + 0.01, ez - 0.075, 0.05, 0.02, 0.012), (200, 120, 90), 0.35)
    paint(ell(ex - 0.032, ez + 0.042, 0.034, 0.04), (255, 255, 255))
    paint(ell(ex + 0.036, ez - 0.05, 0.015, 0.015), (255, 255, 255))
NZ = 0.005                                         # nose: small rounded pink triangle (point down)
hw = 0.03 * (WZ - (NZ - 0.022)) / 0.036
nose = np.clip((hw - np.abs(WX)) / 0.004, 0, 1) * np.clip(((NZ + 0.014) - WZ) / 0.004, 0, 1) * (WZ > NZ - 0.024)
paint(nose, (240, 132, 156))
paint(ell(0.006, NZ + 0.004, 0.008, 0.005), (255, 220, 228), 0.8)
MZ = -0.045                                         # mouth: ω upper lip + open mouth + tongue
def wz(X):
    return MZ + 0.018 * np.abs(np.sin(np.pi * X / 0.062))
mouth = ((WZ < wz(WX)) & (((WX / 0.062) ** 2 + ((WZ - MZ) / 0.075) ** 2) < 1)).astype(np.float32)
paint(mouth, (150, 44, 62))
paint(mouth * ell(0, MZ - 0.058, 0.04, 0.03, 0.006), (244, 118, 140))
lip = np.clip((0.0055 - np.abs(WZ - wz(np.clip(WX, -0.064, 0.064)))) / 0.0025, 0, 1) * (np.abs(WX) < 0.068)
paint(lip, (110, 44, 52))
paint(np.clip((0.004 - np.abs(WX)) / 0.002, 0, 1) * ((WZ < NZ - 0.018) & (WZ > MZ + 0.002)), (110, 44, 52))

face = bpy.data.images.new("RabbitFace", TEX, TEX, alpha=False)
srgb = np.where(img[..., :3] <= 0.0031308, img[..., :3] * 12.92, 1.055 * np.power(img[..., :3], 1 / 2.4) - 0.055)
px = np.concatenate([np.clip(srgb, 0, 1), np.ones((TEX, TEX, 1), np.float32)], axis=2)
face.pixels.foreach_set(px.ravel())
face.filepath_raw = os.path.join(OUT, "face.png")
face.file_format = "PNG"
face.save()
m = MATS["FaceTex"]
nt = m.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tn = nt.nodes.new("ShaderNodeTexImage")
tn.image = face
nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])

# ------------------------------------------------------------------ ears: spoon shape, bases close together on top, big pink inside
for side, sx, lean in (("L", -1, 32), ("R", 1, 7)):
    MODEL = "RabbitEar" + side
    base = HC + Vector((sx * 0.12, -0.02, HR.z * 0.86))
    PIVOTS["Ear" + side] = base
    a = math.radians(lean)
    up = Vector((sx * math.sin(a), -0.06, math.cos(a))).normalized()
    L = 0.86
    N = 16
    ts = [i / (N - 1) for i in range(N)]
    pts = [base + up * (L * t) + Vector((0, 0.05 * math.sin(math.pi * t), 0)) for t in ts]
    w = [(0.085 + 0.155 * math.sin(0.5 * math.pi * t / 0.62)) if t < 0.62 else
         (0.225 * math.cos(0.5 * math.pi * (t - 0.62) / 0.38) ** 0.7 + 0.015) for t in ts]
    tube("Fur", pts, w, seg=24, flat=0.42, normal=(0, 1, 0))
    tufts(MODEL, "Fur", amp=0.006, scale=24, base=0.002)
    ti = [0.08 + t * 0.84 for t in ts]
    inner = [base + up * (L * t) + Vector((0, 0.05 * math.sin(math.pi * t) + 0.085, 0)) for t in ti]
    wi = [max(0.02, ww * 0.68) for ww in w]
    tube("EarIn", inner, wi, seg=18, flat=0.15, normal=(0, 1, 0))

# ------------------------------------------------------------------ arms: short stubs hugging the body (right one up at the chest)
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitArm" + side
    s = Vector((sx * 0.26, 0.14, 0.92))
    PIVOTS["Shoulder" + side] = s
    paw = Vector((sx * 0.22, 0.36, 0.80)) if side == "R" else Vector((sx * 0.31, 0.24, 0.66))
    tube("Fur", lerp(s, paw, 6), [0.11, 0.115, 0.115, 0.11, 0.105, 0.10], seg=20)
    sph("Fur", 0.11, s, seg=20, rings=12)
    sph("Fur", (0.105, 0.11, 0.10), paw, seg=22, rings=14)
    tufts(MODEL, "Fur", amp=0.012, scale=24, base=0.003)

# ------------------------------------------------------------------ legs: short haunch + big round foot pointing forward
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitLeg" + side
    hip = Vector((sx * 0.17, 0.04, 0.32))
    PIVOTS["Hip" + side] = hip
    sph("Fur", (0.16, 0.19, 0.19), hip + Vector((0, 0, -0.06)), seg=24, rings=16)
    foot = Vector((sx * 0.18, 0.17, 0.095))
    tube("Fur", lerp(hip + Vector((0, 0.02, -0.12)), foot + Vector((0, -0.05, 0.04)), 4), [0.14, 0.135, 0.13, 0.125], seg=16)
    sph("Fur", (0.155, 0.22, 0.10), foot, seg=28, rings=16)
    tufts(MODEL, "Fur", amp=0.012, scale=24, base=0.003)

# ------------------------------------------------------------------ tail: big fluffy pom
MODEL = "RabbitTail"
TB = Vector((0, -0.30, 0.52))
PIVOTS["Tail"] = TB
sph("Fur", 0.2, TB + Vector((0, -0.12, 0.02)), seg=48, rings=32)
tufts("RabbitTail", "Fur", amp=0.025, scale=22, base=0.006)

# ------------------------------------------------------------------ build + export
by_model = {}
for (model, mat), bmx in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bmx.to_mesh(me)
    bmx.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    by_model.setdefault(model, []).append(ob)

def bounds(verts):
    return (Vector(tuple(min(c[k] for c in verts) for k in range(3))), Vector(tuple(max(c[k] for c in verts) for k in range(3))))

objinfo = {}
allv_all, total = [], 0
for model, objs in by_model.items():
    tri = 0
    for ob in objs:
        lo, hi = bounds([v.co for v in ob.data.vertices])
        objinfo[ob.name] = [round((lo[k] + hi[k]) / 2, 4) for k in range(3)] + [round(hi[k] - lo[k], 4) for k in range(3)]
        ob.data.calc_loop_triangles()
        tri += len(ob.data.loop_triangles)
        print("  OBJ", ob.name, "TRIS", len(ob.data.loop_triangles))
    total += tri
    allv = [v.co.copy() for ob in objs for v in ob.data.vertices]
    allv_all += allv
    lo, hi = bounds(allv)
    print("MODEL", model, "OBJECTS", len(objs), "TRIS", tri, "BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "Rabbit_all.glb"), export_format='GLB',
                          use_selection=True, export_apply=True, export_yup=True)
with open(os.path.join(OUT, "objects_bbox.json"), "w") as fh:
    json.dump(objinfo, fh)
with open(os.path.join(OUT, "pivots.json"), "w") as fh:
    json.dump({k: [round(c, 4) for c in v] for k, v in PIVOTS.items()}, fh)
for k, v in PIVOTS.items():
    print("PIVOT", k, tuple(round(c, 3) for c in v))
print("TOTAL_TRIS", total)

# ------------------------------------------------------------------ preview: real render, white fur, warm light, beside the picture
scn = bpy.context.scene
eng = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scn.render.engine = next((e for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT") if e in eng), "CYCLES")
if scn.render.engine == "CYCLES":
    scn.cycles.samples = 48
print("ENGINE", scn.render.engine)
scn.view_settings.view_transform = 'Standard'
scn.render.resolution_x, scn.render.resolution_y = 900, 900
for mname, mt in MATS.items():
    b = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = 0.75 if mname in ("Fur", "FaceTex", "EarIn") else 0.35
    if mname == "Bell":
        b.inputs["Metallic"].default_value = 0.8
world = bpy.data.worlds.new("W")
scn.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.55, 0.62, 0.5, 1)
bg.inputs["Strength"].default_value = 0.8
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4.0
sun.data.color = (1.0, 0.95, 0.88)
sun.rotation_euler = Euler((math.radians(-40), math.radians(-20), 0))
scn.collection.objects.link(sun)
ground = bpy.data.objects.new("Ground", bpy.data.meshes.new("G"))
gbm = bmesh.new()
bmesh.ops.create_grid(gbm, x_segments=1, y_segments=1, size=6)
gbm.to_mesh(ground.data)
gm = bpy.data.materials.new("GroundM")
gm.use_nodes = True
next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.55, 0.16, 0.10, 1)
ground.data.materials.append(gm)
scn.collection.objects.link(ground)

cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
cam.data.lens = 50
lo, hi = bounds(allv_all)
mid = (lo + hi) / 2
size = (hi - lo).length

def shoot(vname, vdir, dist=1.25, aim=None):
    aimp = mid if aim is None else aim
    cam.location = aimp + Vector(vdir).normalized() * size * dist
    cam.rotation_euler = (aimp - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)

shoot("picture", (-0.22, 1, 0.32), dist=1.45)
shoot("side", (1, 0.1, 0.1))
shoot("back", (0.4, -1, 0.35))
shoot("face", (-0.1, 1, 0.05), dist=0.55, aim=HC + Vector((0, 0, -0.1)))

ref_path = os.path.join(HERE, "ref.webp")           # side by side with the reference picture
if os.path.exists(ref_path):
    n = 900
    def arr(path):
        im = bpy.data.images.load(path)
        im.scale(n, n)
        return np.array(im.pixels[:], dtype=np.float32).reshape(n, n, 4)
    combo = np.concatenate([arr(ref_path), arr(os.path.join(OUT, "preview_picture.png"))], axis=1)
    out = bpy.data.images.new("Compare", 2 * n, n, alpha=False)
    out.pixels.foreach_set(combo.ravel())
    out.filepath_raw = os.path.join(OUT, "compare.png")
    out.file_format = "PNG"
    out.save()
