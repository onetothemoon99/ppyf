# Rabbit pet v2 (กระต่ายน้อย, PetId PastelPinkRabbit) 2026-12-09 — rebuilt from the user's picture
# (white fluffy bunny, tall pink-lined ears, big brown eyes, blush, open smile, pink bow + gold bell, pom tail).
# Mesh helpers (sph, sphn, tube, bez, surf ...) come from ../polar_bear_pet/build_polar_bear.py (same as the hamster).
# Run:  blender.exe -b --factory-startup -P build_rabbit.py -- <outdir>
# Units: 1 Blender unit = 1 stud. Origin = ground under the feet. Faces Blender +Y. Up = +Z. Character right = +X.
# One GLB per moving part: RabbitBody, Head, EarL/R, ArmL/R, LegL/R, Tail. PIVOT lines = joint points for the Motor6Ds.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os, random, json
from mathutils import Vector, Matrix, Euler, noise

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

LIB = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "polar_bear_pet", "build_polar_bear.py"), encoding="utf-8").read()
def section(a, b):
    i = LIB.index(a)
    return LIB[i:LIB.index(b, i)]

COLORS = {
    "Fur": (255, 255, 255), "FurShade": (246, 240, 242), "EarIn": (250, 176, 190), "Blush": (252, 186, 198),
    "Nose": (240, 140, 160), "Eye": (70, 34, 26), "Pupil": (26, 12, 10), "Shine": (255, 255, 255),
    "Mouth": (150, 50, 62), "Tongue": (244, 120, 140), "Line": (120, 60, 60),
    "Bow": (250, 176, 196), "BowDark": (236, 146, 170), "Bell": (238, 190, 70), "BellDark": (150, 100, 30),
}
exec(section("def lin(", "COLORS = {"))
exec(section("MATS = {}", "def rosette("))
PIVOTS = {}

def fluff(model, mat, amp=0.010, scale=28.0):
    """Push the verts of one fur mesh out a little with noise so the silhouette looks soft/fluffy."""
    bm = BM[(model, mat)]
    bm.normal_update()
    for v in bm.verts:
        n = noise.noise(v.co * scale)
        v.co += v.normal * (amp * (0.5 + n))

# ------------------------------------------------------------------ body: soft pear, front slightly flatter
MODEL = "RabbitBody"
BC = Vector((0, 0, 0.62))
BR = Vector((0.36, 0.34, 0.52))
sph("Fur", tuple(BR), BC, seg=48, rings=32)
sph("Fur", (0.34, 0.31, 0.26), BC + Vector((0, 0, 0.44)), seg=32, rings=20)      # neck (hidden under the head)
fluff("RabbitBody", "Fur")
# ---- bow (on the body, under the chin)
BK = Vector((0, 0.36, 1.02))                                                   # knot / bell centre
for sx in (1, -1):
    # loop: flat ribbon going out and back
    loop = bez([BK + Vector((sx * 0.03, 0.0, 0.0)), BK + Vector((sx * 0.20, 0.02, 0.16)), BK + Vector((sx * 0.36, -0.02, 0.10)),
                BK + Vector((sx * 0.34, -0.01, -0.06)), BK + Vector((sx * 0.03, 0.0, -0.01))], 16)
    tube("Bow", loop, [0.03, 0.07, 0.10, 0.11, 0.11, 0.11, 0.11, 0.11, 0.11, 0.11, 0.11, 0.10, 0.09, 0.07, 0.05, 0.03],
         seg=14, flat=0.28, normal=(0, 1, 0))
    # hanging tail
    tl = bez([BK + Vector((sx * 0.03, 0.0, -0.04)), BK + Vector((sx * 0.12, 0.02, -0.16)), BK + Vector((sx * 0.17, -0.02, -0.34))], 9)
    tube("Bow", tl, [0.045, 0.055, 0.065, 0.07, 0.075, 0.08, 0.085, 0.09, 0.09], seg=12, flat=0.25, normal=(0, 1, 0))
    # tiny fold lines on the loop
    tube("BowDark", bez([BK + Vector((sx * 0.06, 0.035, 0.01)), BK + Vector((sx * 0.16, 0.045, 0.06)), BK + Vector((sx * 0.25, 0.04, 0.06))], 6),
         0.008, seg=5)
# neck ribbon round the neck (behind the bow)
tube("Bow", [Vector((math.cos(math.radians(a)) * 0.33, 0.02 + math.sin(math.radians(a)) * 0.31, 1.03)) for a in range(-90, 283, 12)],
     0.04, seg=10, caps=False, normal=(0, 0, 1), flat=0.9)
sph("BowDark", (0.07, 0.05, 0.07), BK + Vector((0, 0.02, 0.0)), seg=16, rings=10)   # knot
BE = BK + Vector((0, 0.09, -0.05))
sph("Bell", 0.075, BE, seg=24, rings=16)
cyl("Bell", 0.08, 0.08, 0.014, BE + Vector((0, 0, -0.01)), seg=24)                   # rim band
sphn("BellDark", (0.012, 0.035, 0.006), BE + Vector((0, 0.072, -0.02)), (0, 1, 0), seg=8, rings=4)   # slit
sph("BellDark", 0.016, BE + Vector((0, 0.07, -0.045)), seg=8, rings=6)
sph("Shine", (0.02, 0.01, 0.025), BE + Vector((-0.03, 0.06, 0.03)), seg=8, rings=6)

# ------------------------------------------------------------------ head: big round, wider than the body
MODEL = "RabbitHead"
PIVOTS["Neck"] = Vector((0, 0, 1.12))
HC = Vector((0, 0.04, 1.56))
HR = Vector((0.50, 0.44, 0.43))
sph("Fur", tuple(HR), HC, seg=56, rings=36)
fluff("RabbitHead", "Fur", amp=0.008)

def face_patch(mat, centre, normal, pts2d, lift):
    """Flat filled shape lying on the face: pts2d = (right, up) offsets in the face plane at centre."""
    n = Vector(normal).normalized()
    u = Vector((0, 0, 1)).cross(n).normalized()          # character right
    if u.dot(Vector((1, 0, 0))) < 0:
        u = -u
    v = n.cross(u).normalized()
    if v.z < 0:
        v = -v
    bm = target(mat)
    vs = [bm.verts.new(centre + n * lift + u * a + v * b) for a, b in pts2d]
    ca = sum((Vector(q) for q in vs and [x.co for x in vs]), Vector()) / len(vs)
    c = bm.verts.new(ca + n * 0.002)
    for k in range(len(vs)):
        f = bm.faces.new((c, vs[k], vs[(k + 1) % len(vs)]))
        f.normal_update()
        if f.normal.dot(n) < 0:
            f.normal_flip()

def half_d(w, top, depth, smile, n=24):
    """D-shaped open mouth: slightly smiling top edge, round bottom."""
    pts = []
    for k in range(n + 1):                               # top edge, left -> right
        t = -1 + 2 * k / n
        pts.append((w * t, top + smile * t * t))
    for k in range(1, n):                                # bottom arc, right -> left
        a = math.pi * k / n
        pts.append((w * math.cos(a), top - depth * math.sin(a)))
    return pts

# eyes: big glossy brown ovals, low and wide apart (picture), big shine top-outer + small one bottom-inner
for sx in (1, -1):
    p, n = surf(HC, HR, sx * 31, -12, 0.985)
    sphn("Eye", (0.115, 0.135, 0.05), p, n, seg=28, rings=16)
    sphn("Pupil", (0.092, 0.108, 0.045), p + n * 0.012 + Vector((0, 0, 0.016)), n, seg=24, rings=12)
    sphn("Shine", (0.045, 0.05, 0.012), p + n * 0.046 + Vector((sx * 0.028, 0, 0.045)), n, seg=14, rings=8)
    sphn("Shine", (0.02, 0.02, 0.008), p + n * 0.048 + Vector((-sx * 0.035, 0, -0.05)), n, seg=8, rings=4)
    q, qn = surf(HC, HR, sx * 50, -33, 1.0)
    sphn("Blush", (0.10, 0.07, 0.008), q + qn * 0.018, qn, seg=18, rings=8)
NP, NN = surf(HC, HR, 0, -9, 0.995)
face_patch("Nose", NP, NN, [(-0.032, 0.012), (0.032, 0.012), (0.0, -0.022)], 0.02)   # little pink triangle
sphn("Nose", (0.03, 0.02, 0.012), NP + NN * 0.018 + Vector((0, 0, 0.003)), NN, seg=12, rings=6)
MP, MN = surf(HC, HR, 0, -19, 0.995)
face_patch("Mouth", MP, MN, half_d(0.062, 0.0, 0.07, 0.012), 0.02)
face_patch("Tongue", MP, MN, [(0.04 * math.cos(math.pi * k / 16), -0.07 + 0.035 * math.sin(math.pi * k / 16)) for k in range(17)], 0.024)
# ------------------------------------------------------------------ ears: tall, flat, pink inside; character-left ear leans out (picture)
for side, sx, lean in (("L", -1, 34), ("R", 1, 8)):
    MODEL = "RabbitEar" + side
    base, _ = surf(HC, HR, sx * 24, 62, 0.92)
    PIVOTS["Ear" + side] = base
    a = math.radians(lean)
    up = Vector((sx * math.sin(a), -0.08, math.cos(a))).normalized()
    side_v = Vector((math.cos(a), 0, -sx * math.sin(a))) * sx
    L = 0.80
    pts = [base + up * (L * t) + Vector((0, 0.04 * math.sin(math.pi * t), 0)) for t in [i / 11 for i in range(12)]]
    w = [0.10, 0.15, 0.18, 0.195, 0.20, 0.20, 0.195, 0.185, 0.165, 0.135, 0.09, 0.03]
    tube("Fur", pts, w, seg=18, flat=0.42, normal=(0, 1, 0))
    fluff("RabbitEar" + side, "Fur", amp=0.006)
    inner = [base + up * (L * t) + Vector((0, 0.04 * math.sin(math.pi * t) + 0.075, 0)) for t in [0.10 + i / 11 * 0.80 for i in range(12)]]
    wi = [0.04, 0.08, 0.11, 0.125, 0.13, 0.13, 0.125, 0.115, 0.10, 0.08, 0.05, 0.02]
    tube("EarIn", inner, wi, seg=14, flat=0.15, normal=(0, 1, 0))

# ------------------------------------------------------------------ arms: little paws held up in front of the chest
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitArm" + side
    s = Vector((sx * 0.28, 0.14, 0.92))
    PIVOTS["Shoulder" + side] = s
    paw = Vector((sx * 0.24, 0.38, 0.80)) if side == "R" else Vector((sx * 0.30, 0.32, 0.72))
    tube("Fur", lerp(s, paw, 5), [0.12, 0.12, 0.115, 0.11, 0.105], seg=16)
    sph("Fur", (0.12, 0.12, 0.12), s, seg=16, rings=10)
    sph("Fur", (0.115, 0.12, 0.11), paw, seg=18, rings=12)
    fluff(MODEL, "Fur", amp=0.012)

# ------------------------------------------------------------------ legs: short haunch + round foot
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "RabbitLeg" + side
    hip = Vector((sx * 0.19, 0.04, 0.34))
    PIVOTS["Hip" + side] = hip
    sph("Fur", (0.17, 0.2, 0.2), hip + Vector((0, 0, -0.06)), seg=20, rings=12)
    foot = Vector((sx * 0.20, 0.14, 0.09))
    tube("Fur", lerp(hip + Vector((0, 0.02, -0.12)), foot + Vector((0, -0.04, 0.04)), 4), [0.15, 0.14, 0.13, 0.12], seg=14)
    sph("Fur", (0.15, 0.20, 0.095), foot, seg=20, rings=12)
    fluff(MODEL, "Fur", amp=0.012)

# ------------------------------------------------------------------ tail: big pom
MODEL = "RabbitTail"
TB = Vector((0, -0.32, 0.55))
PIVOTS["Tail"] = TB
sph("Fur", 0.19, TB + Vector((0, -0.12, 0.02)), seg=28, rings=18)
fluff("RabbitTail", "Fur", amp=0.03, scale=14)

# ------------------------------------------------------------------ build + export (same as the hamster)
by_model = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bm.to_mesh(me)
    bm.free()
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

scn = bpy.context.scene
scn.render.engine = 'BLENDER_WORKBENCH'
scn.display.shading.light = 'STUDIO'
scn.display.shading.color_type = 'MATERIAL'
scn.display.shading.show_cavity = True
scn.view_settings.view_transform = 'Standard'
scn.render.resolution_x, scn.render.resolution_y = 800, 800
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
cam.data.lens = 50
lo, hi = bounds(allv_all)
print("WHOLE BBOX_MIN", tuple(round(v, 3) for v in lo), "BBOX_MAX", tuple(round(v, 3) for v in hi))
mid = (lo + hi) / 2
size = (hi - lo).length

def shoot(vname, vdir):
    cam.location = mid + Vector(vdir).normalized() * size * 1.25
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, "preview_%s.png" % vname)
    bpy.ops.render.render(write_still=True)

for vname, vdir in (("front", (0, 1, 0.12)), ("picture", (-0.35, 1, 0.15)), ("side", (1, 0.1, 0.1)), ("back", (0.4, -1, 0.35))):
    shoot(vname, vdir)
# face close-up (eye level, like the picture)
cam.location = HC + Vector((-0.25, 2.6, 0.1))
cam.rotation_euler = (HC + Vector((0, 0, -0.05)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
scn.render.filepath = os.path.join(OUT, "preview_face.png")
bpy.ops.render.render(write_still=True)
