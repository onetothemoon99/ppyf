# Hamster pet (แฮมสเตอร์แก้มตุ่ย, PetId Hamster) 2026-11-29 — Legendary Harvester. Plan: HAMSTER_PET.md
# Mesh helpers (lin, xf, sph, sphn, tube, bez, surf ...) come from ../polar_bear_pet/build_polar_bear.py.
# Run:  blender.exe -b --factory-startup -P build_hamster.py -- <outdir>
# Units: 1 Blender unit = 1 stud. Origin = ground under the feet. Faces Blender +Y (= Roblox -Z). Up = +Z. Right = +X.
# One GLB per moving part (11): HamsterBody, Head, CheekL/R (scale up when stuffed), EarL/R, ArmL/R, LegL/R, Tail.
# Objects are named "<Model>__<Material>"; Studio colours them from COLORS (the importer drops colours).
import bpy, bmesh, math, sys, os, random, json
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

LIB = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "polar_bear_pet", "build_polar_bear.py"), encoding="utf-8").read()
def section(a, b):
    i = LIB.index(a)
    return LIB[i:LIB.index(b, i)]

COLORS = {
    "Fur": (240, 170, 82), "FurDark": (212, 132, 58), "Cream": (255, 240, 212), "Belly": (255, 251, 242), "EarIn": (244, 166, 170),
    "Pink": (248, 150, 160), "Nose": (226, 106, 128), "Pupil": (34, 22, 22), "Shine": (255, 255, 255), "Line": (98, 62, 52),
    "Tooth": (255, 255, 250), "Scarf": (88, 166, 88), "ScarfDark": (58, 128, 68),
}
exec(section("def lin(", "COLORS = {"))
exec(section("MATS = {}", "def rosette("))     # materials + bmesh helpers
PIVOTS = {}

# ------------------------------------------------------------------ body: chubby egg + white belly + scarf
MODEL = "HamsterBody"
TC = Vector((0, 0, 0.76))
TR = Vector((0.56, 0.49, 0.56))
sph("Fur", tuple(TR), TC, seg=48, rings=32)
sph("Belly", (0.43, 0.28, 0.46), TC + Vector((0, 0.24, -0.05)), seg=48, rings=32)
tube("Scarf", [Vector((math.cos(math.radians(a)) * 0.43, 0.02 + math.sin(math.radians(a)) * 0.39, 1.19)) for a in range(-90, 283, 12)],
     0.085, seg=12, caps=False, normal=(0, 0, 1))
# triangle bandana flap on the chest
tube("Scarf", bez([Vector((0, 0.42, 1.18)), Vector((0, 0.54, 1.07)), Vector((0, 0.56, 0.88))], 8),
     [0.25, 0.22, 0.19, 0.15, 0.115, 0.08, 0.045, 0.012], seg=16, flat=0.18, normal=(0, 1, 0))
sph("ScarfDark", (0.075, 0.05, 0.065), Vector((0, 0.47, 1.17)), seg=14, rings=8)

# ------------------------------------------------------------------ head
MODEL = "HamsterHead"
PIVOTS["Neck"] = Vector((0, 0, 1.2))
HC = Vector((0, 0.04, 1.68))
HR = Vector((0.64, 0.54, 0.53))
sph("Fur", tuple(HR), HC, seg=48, rings=32)
sph("Cream", (0.40, 0.25, 0.27), HC + Vector((0, 0.31, -0.17)), seg=48, rings=32)          # lower face
MZ = HC + Vector((0, 0.53, -0.14))
for sx in (1, -1):
    sph("Belly", (0.12, 0.08, 0.095), MZ + Vector((sx * 0.085, 0.0, -0.015)), seg=16, rings=10)
NS = MZ + Vector((0, 0.082, 0.055))
sph("Nose", (0.052, 0.032, 0.036), NS, seg=14, rings=10)
LIP = MZ + Vector((0, 0.083, -0.035))
tube("Line", [NS + Vector((0, 0.004, -0.03)), LIP], 0.009, seg=6)
for sx in (1, -1):
    tube("Line", bez([LIP, MZ + Vector((sx * 0.04, 0.086, -0.07)), MZ + Vector((sx * 0.09, 0.07, -0.045))], 7), 0.009, seg=6)
for dx in (-0.025, 0.025):                                                                  # two little front teeth
    bmesh.ops.create_cube(target("Tooth"), size=1.0, matrix=xf(MZ + Vector((dx, 0.06, -0.11)), (0, 0, 0), (0.044, 0.028, 0.07)))
for sx in (1, -1):
    p, n = surf(HC, HR, sx * 29, 11, 0.99)
    sphn("Pupil", (0.105, 0.125, 0.055), p, n, seg=20, rings=12)
    sphn("Shine", (0.038, 0.044, 0.016), p + n * 0.048 + Vector((sx * 0.012, 0, 0.042)), n, seg=10, rings=6)
    sphn("Shine", (0.017, 0.017, 0.01), p + n * 0.052 + Vector((-sx * 0.028, 0, -0.045)), n, seg=8, rings=4)

# ------------------------------------------------------------------ cheeks (own parts: Studio scales them about PIVOT Cheek when crops are stuffed)
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "HamsterCheek" + side
    C = HC + Vector((sx * 0.40, 0.22, -0.21))
    PIVOTS["Cheek" + side] = C
    R = Vector((0.27, 0.25, 0.22))
    sph("Cream", tuple(R), C, seg=24, rings=16)
    q, qn = surf(C, R, sx * 24, 12, 0.99)
    sphn("Pink", (0.085, 0.052, 0.018), q, qn, seg=14, rings=8)
    for el, up in ((-12, 0.03), (-30, -0.04)):                                              # whiskers
        a0, _ = surf(C, R, sx * 38, el, 0.98)
        tube("Line", [a0, a0 + Vector((sx * 0.27, 0.05, up))], [0.007, 0.003], seg=5)

# ------------------------------------------------------------------ ears
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "HamsterEar" + side
    p, n = surf(HC, HR, sx * 52, 52, 0.95)
    PIVOTS["Ear" + side] = p
    E = p + n * 0.11
    fn = Vector((sx * 0.28, 1, 0.12))
    sphn("FurDark", (0.17, 0.17, 0.065), E, fn, seg=20, rings=12)
    sphn("EarIn", (0.11, 0.115, 0.03), E + fn.normalized() * 0.047, fn, seg=16, rings=8)

# ------------------------------------------------------------------ little arms (pivot = shoulder)
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "HamsterArm" + side
    s = Vector((sx * 0.43, 0.2, 0.98))
    el = Vector((sx * 0.46, 0.45, 0.83))
    paw = Vector((sx * 0.3, 0.57, 0.76))
    PIVOTS["Shoulder" + side] = s
    tube("Fur", bez([s, el, paw], 10), [0.15, 0.145, 0.135, 0.125, 0.115, 0.105, 0.1, 0.095, 0.092, 0.09], seg=16)
    sph("Fur", 0.15, s, seg=16, rings=10)
    sph("Cream", (0.115, 0.11, 0.1), paw, seg=16, rings=10)
    for dx in (-0.055, 0.0, 0.055):
        sph("Cream", (0.033, 0.045, 0.033), paw + Vector((dx, 0.095, -0.02)), seg=10, rings=6)

# ------------------------------------------------------------------ legs: haunch + pink-padded foot (pivot = hip)
for side, sx in (("L", -1), ("R", 1)):
    MODEL = "HamsterLeg" + side
    hip = Vector((sx * 0.32, 0.0, 0.48))
    PIVOTS["Hip" + side] = hip
    sph("Fur", (0.24, 0.29, 0.25), hip + Vector((sx * 0.05, 0.0, -0.12)), seg=20, rings=12)
    foot = Vector((sx * 0.31, 0.27, 0.1))
    tube("Fur", lerp(hip + Vector((sx * 0.04, 0.02, -0.18)), foot + Vector((0, -0.08, 0.03)), 4), [0.17, 0.14, 0.12, 0.1], seg=14)
    sph("Cream", (0.17, 0.25, 0.1), foot, seg=18, rings=10)
    for dx in (-0.07, 0.0, 0.07):
        sph("Cream", (0.046, 0.06, 0.045), foot + Vector((dx, 0.22, -0.035)), seg=10, rings=6)
    sph("Pink", (0.085, 0.11, 0.02), foot + Vector((0, 0.02, -0.092)), seg=12, rings=6)

# ------------------------------------------------------------------ tail
MODEL = "HamsterTail"
TB = Vector((0, -0.45, 0.5))
PIVOTS["Tail"] = TB
sph("Cream", (0.13, 0.14, 0.12), TB + Vector((0, -0.1, 0.02)), seg=16, rings=10)

# ------------------------------------------------------------------ build + export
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
# one combined GLB for upload (one Model asset; objects keep their "<Model>__<Material>" names)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "Hamster_all.glb"), export_format='GLB',
                          use_selection=True, export_apply=True, export_yup=True)
with open(os.path.join(OUT, "objects_bbox.json"), "w") as fh:
    json.dump(objinfo, fh)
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

for vname, vdir in (("front", (0, 1, 0.12)), ("picture", (-0.5, 1, 0.22)), ("side", (1, 0.1, 0.1)), ("back", (0.4, -1, 0.35))):
    shoot(vname, vdir)
# cheeks stuffed full (stage 3) — preview only, not exported
for side in ("L", "R"):
    c = PIVOTS["Cheek" + side]
    for ob in by_model["HamsterCheek" + side]:
        ob.data.transform(Matrix.Translation(c) @ Matrix.Scale(1.4, 4) @ Matrix.Translation(-c))
shoot("full_front", (0, 1, 0.12))
shoot("full_picture", (-0.5, 1, 0.22))
