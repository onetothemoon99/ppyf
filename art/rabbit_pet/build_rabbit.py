# Rabbit pet v4 (simple toy shapes, see the v4 block); v3 (กระต่ายน้อย, PetId PastelPinkRabbit) 2026-12-09 — rebuilt from the user's picture (ref.webp).
# v3: face painted into a texture (soft blush, gradient eyes, ω mouth), tufted fur edges, mochi head, spoon ears
#     close together, pear body, bigger bow with long wavy tails. v1/v2 outputs kept in v1/, v2/ (v2 script: v2/build_rabbit_v2.py).
# Mesh helpers (sph, sphn, tube, bez, surf ...) come from ../polar_bear_pet/build_polar_bear.py.
# Run:  blender.exe -b --factory-startup -P build_rabbit.py -- <outdir>
# Units: 1 Blender unit = 1 stud. Origin = ground under the feet. Faces Blender +Y. Up = +Z. Character right = +X.
# One GLB per moving part: RabbitBody, Head, EarL/R, ArmL/R, LegL/R, Tail. PIVOT lines = joint points for the Motor6Ds.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (no textures in v4).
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
    "Fur": (255, 255, 255), "EarIn": (250, 168, 190), "Eye": (52, 28, 22), "Shine": (255, 255, 255),
    "Blush": (250, 182, 198), "Nose": (244, 140, 165), "Mouth": (150, 44, 60), "Tongue": (244, 120, 140), "Line": (60, 30, 30),
    "Bow": (250, 160, 190), "Bell": (238, 190, 70), "BellDark": (120, 80, 20),
}
exec(section("def lin(", "COLORS = {"))
exec(section("MATS = {}", "def rosette("))
PIVOTS = {}

# ------------------------------------------------------------------ v4 (user 2026-12-09): simple toy style, NO fur, NO texture.
# Spheres / ellipsoids only, low poly; face = basic shapes; bow + bell = own objects; every part separate for the rig.
SEG, RINGS = 40, 26                                   # big parts
def face_pt(x, z, k=1.0):
    """Point + normal on the head ellipsoid front at world x and z offset from the head centre."""
    el = math.degrees(math.asin(max(-0.99, min(0.99, z / HR.z))))
    az = math.degrees(math.asin(max(-0.99, min(0.99, x / (HR.x * math.cos(math.radians(el)))))))
    return surf(HC, HR, az, el, k)

# ------------------------------------------------------------------ body: egg, rounder belly low
MODEL = "RabbitBody"
BC = Vector((0, 0, 0.58))
BR = Vector((0.36, 0.33, 0.48))
sph("Fur", tuple(BR), BC, seg=SEG, rings=RINGS)

# ------------------------------------------------------------------ head: big round ellipsoid (wider than tall), sits on the body
MODEL = "RabbitHead"
PIVOTS["Neck"] = Vector((0, 0, 1.04))
HC = Vector((0, 0.03, 1.50))
HR = Vector((0.56, 0.46, 0.46))
sph("Fur", tuple(HR), HC, seg=48, rings=32)
for v in BM[("RabbitHead", "Fur")].verts:                                  # fuller cheeks low (egg, wide at the bottom)
    r = v.co - HC
    low = max(0.0, -r.z / HR.z)
    k = 1.0 + 0.07 * math.sin(math.pi * min(1.0, low * 1.5))
    v.co = HC + Vector((r.x * k, r.y * (1 + 0.03 * low), r.z))
# eyes: dark brown ovals + one white shine (upper, viewer-right on both)
for sx in (1, -1):
    p, n = face_pt(sx * 0.27, -0.05)
    sphn("Eye", (0.095, 0.13, 0.035), p, n, seg=20, rings=10)
    sphn("Shine", (0.034, 0.034, 0.02), p + n * 0.03 + Vector((-0.024, 0, 0.055)), n, seg=12, rings=6)
    q, qn = face_pt(sx * 0.38, -0.19, 1.02)                                       # blush
    sphn("Blush", (0.125, 0.105, 0.02), q, qn, seg=18, rings=8)
p, n = face_pt(0, -0.115)                                                          # nose
sphn("Nose", (0.046, 0.03, 0.024), p + n * 0.008, n, seg=14, rings=8)
# mouth: ω line + open mouth + tongue
pm, nm = face_pt(0, -0.245)
sphn("Mouth", (0.075, 0.075, 0.014), pm, nm, seg=18, rings=8)
pt, nt_ = face_pt(0, -0.28)
sphn("Tongue", (0.052, 0.036, 0.012), pt + nt_ * 0.008, nt_, seg=14, rings=6)
w_pts = []
for k in range(17):
    x = -0.105 + 0.21 * k / 16
    z = -0.17 - 0.03 * math.sin(math.pi * abs(x) / 0.105) + (0.012 if abs(x) > 0.095 else 0)
    pp, nn = face_pt(x, z)
    w_pts.append(pp + nn * 0.012)
tube("Line", w_pts, 0.0095, seg=6)

# ------------------------------------------------------------------ ears: 2 ellipsoids each (white outer + pink inner), set apart, splayed
for side, sx, lean in (("L", -1, 20), ("R", 1, 14)):
    MODEL = "RabbitEar" + side
    base = HC + Vector((sx * 0.20, -0.04, HR.z * 0.80))
    PIVOTS["Ear" + side] = base
    rot = (-8, sx * lean, 0)                                                      # lean outwards, a little back
    up = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix() @ Vector((0, 0, 1))
    C = base + up * 0.38
    sph("Fur", (0.235, 0.10, 0.45), C, rot=rot, seg=32, rings=20)
    fwd = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix() @ Vector((0, 1, 0))
    sph("EarIn", (0.145, 0.03, 0.32), C + fwd * 0.08 + up * 0.04, rot=rot, seg=24, rings=14)

# ------------------------------------------------------------------ arms: short ellipsoid stubs
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitArm" + side
    s = Vector((sx * 0.30, 0.10, 0.86))
    PIVOTS["Shoulder" + side] = s
    if side == "R":                                                                # viewer-left arm: down and out
        sph("Fur", (0.11, 0.11, 0.19), s + Vector((sx * 0.08, 0.06, -0.14)), rot=(0, sx * 28, 0), seg=20, rings=12)
    else:                                                                          # other arm: forward on the belly
        sph("Fur", (0.11, 0.11, 0.18), s + Vector((sx * -0.02, 0.17, -0.16)), rot=(-40, 0, 0), seg=20, rings=12)

# ------------------------------------------------------------------ legs: round stubby feet
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitLeg" + side
    hip = Vector((sx * 0.17, 0.04, 0.26))
    PIVOTS["Hip" + side] = hip
    sph("Fur", (0.16, 0.2, 0.14), Vector((sx * 0.18, 0.08, 0.13)), seg=24, rings=14)

# ------------------------------------------------------------------ tail: big round pom
MODEL = "RabbitTail"
TB = Vector((0, -0.28, 0.50))
PIVOTS["Tail"] = TB
sph("Fur", 0.22, TB + Vector((0, -0.14, 0.02)), seg=28, rings=18)

# ------------------------------------------------------------------ bow: own object (2 puffy loops, knot, 2 tails)
MODEL = "RabbitBow"
BK = Vector((0, 0.33, 1.00))
PIVOTS["Bow"] = BK
for sx in (1, -1):
    sph("Bow", (0.17, 0.08, 0.15), BK + Vector((sx * 0.17, -0.01, 0.05)), rot=(0, sx * -22, 0), seg=24, rings=14)
    sph("Bow", (0.095, 0.035, 0.22), BK + Vector((sx * 0.10, 0.02, -0.22)), rot=(-8, sx * -18, 0), seg=18, rings=10)
sph("Bow", (0.06, 0.05, 0.06), BK + Vector((0, 0.03, 0.0)), seg=16, rings=10)


# ------------------------------------------------------------------ bell: own object
MODEL = "RabbitBell"
BE = BK + Vector((0, 0.09, -0.07))
PIVOTS["Bell"] = BE
sph("Bell", 0.105, BE, seg=24, rings=14)
cyl("Bell", 0.11, 0.11, 0.018, BE + Vector((0, 0, -0.01)), seg=24)
sph("BellDark", 0.02, BE + Vector((0, 0.098, -0.022)), seg=10, rings=6)            # keyhole
sphn("BellDark", (0.009, 0.03, 0.006), BE + Vector((0, 0.097, -0.055)), (0, 1, 0), seg=8, rings=4)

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

# ------------------------------------------------------------------ optional fur texture (run with "-- <outdir> fur"): tileable fur colour + normal map,
# spherical UVs on every fur part. In Studio = SurfaceAppearance (ColorMap fur_color.png, NormalMap fur_normal.png) on those parts.
FUR = "fur" in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else False
if FUR:
    import numpy as np
    S = 512
    rng = np.random.default_rng(7)
    acc = np.zeros((S, S), np.float32)
    for _ in range(6500):                                       # short strands, mostly along V (= down the body)
        x0, y0 = rng.uniform(0, S, 2)
        ang = math.radians(90 + rng.normal(0, 14))
        ln = rng.uniform(16, 36)
        t = np.linspace(0, 1, int(ln * 2))
        xs = (x0 + np.cos(ang) * ln * t).astype(int) % S
        ys = (y0 + np.sin(ang) * ln * t).astype(int) % S
        np.add.at(acc, (ys, xs), (1 - t) * rng.uniform(0.6, 1.0))   # thick root, thin tip
    f = np.fft.fft2(acc)                                        # tileable blur
    ky = np.fft.fftfreq(S)[:, None]; kx = np.fft.fftfreq(S)[None, :]
    h = np.real(np.fft.ifft2(f * np.exp(-(kx ** 2 + ky ** 2) * (2 * math.pi * 1.1) ** 2 / 2)))
    h = (h - h.min()) / (h.max() - h.min())
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 3.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 3.5
    nz = 1 / np.sqrt(dx ** 2 + dy ** 2 + 1)
    nrm = np.stack([(-dx * nz + 1) / 2, (-dy * nz + 1) / 2, (nz + 1) / 2, np.ones_like(h)], -1)
    shade = 0.88 + 0.12 * h                                     # white fur, soft grey-pink between strands
    col = np.stack([shade, shade * 0.985, shade * 0.99, np.ones_like(h)], -1)
    def save_img(name, arr, data):
        im = bpy.data.images.new(name, S, S, alpha=False)
        if data:
            im.colorspace_settings.name = "Non-Color"
        im.pixels.foreach_set(arr.astype(np.float32).ravel())
        im.filepath_raw = os.path.join(OUT, name + ".png")
        im.file_format = "PNG"
        im.save()
        return im
    fur_col = save_img("fur_color", col, False)
    fur_nrm = save_img("fur_normal", nrm, True)
    def fur_mat(base, use_col):
        m2 = base.copy()
        m2.name = base.name + "Fur"
        nt2 = m2.node_tree
        b2 = next(n for n in nt2.nodes if n.type == "BSDF_PRINCIPLED")
        if use_col:
            tc = nt2.nodes.new("ShaderNodeTexImage"); tc.image = fur_col
            nt2.links.new(tc.outputs["Color"], b2.inputs["Base Color"])
        tn2 = nt2.nodes.new("ShaderNodeTexImage"); tn2.image = fur_nrm
        nm2 = nt2.nodes.new("ShaderNodeNormalMap"); nm2.inputs["Strength"].default_value = 1.0
        nt2.links.new(tn2.outputs["Color"], nm2.inputs["Color"])
        nt2.links.new(nm2.outputs["Normal"], b2.inputs["Normal"])
        return m2
    FURM = {"Fur": fur_mat(MATS["Fur"], True), "EarIn": fur_mat(MATS["EarIn"], False)}
    TILE = 0.32                                                 # studs per texture repeat
    for objs in by_model.values():
        for ob in objs:
            mat = ob.name.split("__")[1]
            if mat not in FURM:
                continue
            me = ob.data
            vs = [v.co for v in me.vertices]
            cen = sum(vs, Vector()) / len(vs)
            r = sum(((v - cen).length for v in vs)) / len(vs)
            tu = max(1, round(2 * math.pi * r / TILE))
            tv = max(1, round(math.pi * r / TILE))
            uv = me.uv_layers.new(name="UVMap")
            for poly in me.polygons:
                us = []
                for li in poly.loop_indices:
                    d = (me.vertices[me.loops[li].vertex_index].co - cen).normalized()
                    us.append(((math.atan2(d.x, d.y) / (2 * math.pi) + 0.5), math.acos(max(-1, min(1, d.z))) / math.pi))
                if max(u for u, _ in us) - min(u for u, _ in us) > 0.5:   # face across the seam
                    us = [(u + 1 if u < 0.5 else u, w) for u, w in us]
                for li, (u, w) in zip(poly.loop_indices, us):
                    uv.data[li].uv = (u * tu, 1 - w * tv)
            me.materials[0] = FURM[mat]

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
    b.inputs["Roughness"].default_value = 0.75 if mname in ("Fur", "EarIn") else 0.35
    if mname == "Bell":
        b.inputs["Metallic"].default_value = 0.8
world = bpy.data.worlds.new("W")
scn.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.85, 0.85, 0.9, 1)
bg.inputs["Strength"].default_value = 0.8
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4.0
sun.data.color = (1.0, 1.0, 1.0)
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

shoot("picture", (-0.45, 1, 0.3), dist=1.45)
shoot("side", (1, 0.1, 0.1))
shoot("back", (0.4, -1, 0.35))
shoot("face", (-0.1, 1, 0.05), dist=0.55, aim=HC + Vector((0, 0, -0.1)))
shoot("front", (0, 1, 0.15), dist=1.4)

