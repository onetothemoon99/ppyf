# กระต่ายน้อย — 3 cute concept designs side by side (2026-12-09, user: v5 "ไม่น่ารัก", plan = chibi rules).
#   A = ซาลาเปา (bow + bell at the neck)   B = หูพับ (one ear folded, bow at the other ear base, bell)   C = ผ้ากันเปื้อน (pink apron + carrot)
# Chibi rules: head ~55% of the height (ears not counted), round head, small bean body, nub limbs, round eyes set low with
#   2 shines, tiny ω mouth, soft oval blush, short puffy ears, pinkish-white fur, white belly. Simple ellipsoids, low poly, no textures.
# Run:  blender.exe -b --factory-startup -P build_rabbit_cute.py -- <outdir> [A|B|C ...]   (default all three, side by side)
# Units: 1 unit = 1 stud. Origin = ground. Faces +Y. Up = +Z. Character right = +X. Parts per design like build_rabbit.py
#   (Body, Head, EarL/R, ArmL/R, LegL/R, Tail + extras), objects "<Design>_<Model>__<Material>".
import bpy, bmesh, math, sys, os, json
import numpy as np
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "cute")
DESIGNS = [a for a in ARGS[1:] if a in ("A", "B", "C")] or ["A", "B", "C"]
os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

LIB = open(os.path.join(HERE, "..", "polar_bear_pet", "build_polar_bear.py"), encoding="utf-8").read()
def section(a, b):
    i = LIB.index(a)
    return LIB[i:LIB.index(b, i)]

COLORS = {
    "Fur": (255, 246, 248), "Belly": (255, 255, 255), "EarIn": (252, 182, 200), "Eye": (46, 28, 26), "Shine": (255, 255, 255),
    "Blush": (255, 176, 196), "Nose": (246, 138, 164), "Line": (120, 66, 66), "Tongue": (246, 128, 150),
    "Bow": (252, 150, 182), "Bell": (240, 194, 72), "BellDark": (120, 80, 20),
    "Apron": (252, 186, 204), "ApronTrim": (255, 255, 255), "Pocket": (246, 160, 186), "Button": (255, 222, 120), "Carrot": (248, 140, 50), "Leaf": (110, 190, 90),
}
exec(section("def lin(", "COLORS = {"))
exec(section("MATS = {}", "def rosette("))

def build(D):
    global MODEL, HC, HR
    P = {}
    def face_pt(x, z, k=1.0):
        el = math.degrees(math.asin(max(-0.99, min(0.99, z / HR.z))))
        az = math.degrees(math.asin(max(-0.99, min(0.99, x / (HR.x * math.cos(math.radians(el)))))))
        return surf(HC, HR, az, el, k)
    # ---------------- body: small bean, white belly
    MODEL = D + "_RabbitBody"
    BC = Vector((0, 0, 0.47))
    BR = Vector((0.32, 0.29, 0.36))
    sph("Fur", tuple(BR), BC, seg=36, rings=24)
    if D != "C":
        bp, bn = surf(BC, BR, 0, -12, 0.985)
        sphn("Belly", (0.2, 0.22, 0.05), bp, bn, seg=24, rings=12)
    # ---------------- head: big round, a touch wider than tall
    MODEL = D + "_RabbitHead"
    P["Neck"] = Vector((0, 0, 0.80))
    HC = Vector((0, 0.03, 1.22))
    HR = Vector((0.52, 0.46, 0.47))
    sph("Fur", tuple(HR), HC, seg=44, rings=30)
    for sx in (1, -1):
        p, n = face_pt(sx * 0.2, -0.07)
        sphn("Eye", (0.085, 0.095, 0.035), p, n, seg=22, rings=12)
        sphn("Shine", (0.032, 0.032, 0.02), p + n * 0.03 + Vector((sx * 0.025, 0, 0.032)), n, seg=12, rings=6)
        sphn("Shine", (0.015, 0.015, 0.015), p + n * 0.03 + Vector((-sx * 0.03, 0, -0.04)), n, seg=8, rings=4)
        q, qn = face_pt(sx * 0.31, -0.17, 1.0)
        sphn("Blush", (0.085, 0.05, 0.015), q, qn, seg=16, rings=8)
    p, n = face_pt(0, -0.125)
    sphn("Nose", (0.026, 0.018, 0.018), p + n * 0.006, n, seg=12, rings=6)
    w = []
    for k in range(13):                                                  # tiny ω mouth, thin brown line
        x = -0.05 + 0.1 * k / 12
        z = -0.155 - 0.018 * math.sin(math.pi * abs(x) / 0.05)
        pp, nn = face_pt(x, z)
        w.append(pp + nn * 0.006)
    tube("Line", w, 0.0055, seg=6)
    pt, nt_ = face_pt(0, -0.185)
    sphn("Tongue", (0.02, 0.016, 0.01), pt + nt_ * 0.004, nt_, seg=10, rings=6)
    # ---------------- ears: short and puffy (B: left ear folded forward)
    for side, sx in (("L", -1), ("R", 1)):
        MODEL = D + "_RabbitEar" + side
        base = HC + Vector((sx * 0.17, -0.03, HR.z * 0.84))
        P["Ear" + side] = base
        if D == "B" and side == "L":
            rot = (-6, sx * 12, 0)
            up = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix() @ Vector((0, 0, 1))
            C1 = base + up * 0.17
            sph("Fur", (0.16, 0.09, 0.22), C1, rot=rot, seg=24, rings=14)
            sph("EarIn", (0.095, 0.03, 0.13), C1 + Vector((0, 0.075, 0.02)), rot=rot, seg=18, rings=10)
            tip_rot = (10, sx * 140, 0)                                  # flap flopped out and down (lop ear)
            tip = C1 + up * 0.08 + Vector((sx * 0.19, 0.03, -0.1))
            sph("Fur", (0.15, 0.085, 0.21), tip, rot=tip_rot, seg=24, rings=14)
            sph("EarIn", (0.085, 0.02, 0.13), tip + Vector((0, 0.07, 0.0)), rot=tip_rot, seg=18, rings=10)
        else:
            rot = (-6, sx * 14, 0)
            up = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix() @ Vector((0, 0, 1))
            fwd = Euler(tuple(math.radians(a) for a in rot), 'XYZ').to_matrix() @ Vector((0, 1, 0))
            C = base + up * 0.3
            sph("Fur", (0.17, 0.09, 0.34), C, rot=rot, seg=28, rings=16)
            sph("EarIn", (0.1, 0.03, 0.24), C + fwd * 0.07 + up * 0.02, rot=rot, seg=20, rings=12)
    # ---------------- arms: little nubs in front
    for side, sx in (("L", -1), ("R", 1)):
        MODEL = D + "_RabbitArm" + side
        s = Vector((sx * 0.25, 0.1, 0.66))
        P["Shoulder" + side] = s
        sph("Fur", (0.085, 0.09, 0.12), s + Vector((sx * 0.02, 0.1, -0.08)), rot=(-35, sx * 10, 0), seg=18, rings=10)
    # ---------------- legs: chubby round feet
    for side, sx in (("L", -1), ("R", 1)):
        MODEL = D + "_RabbitLeg" + side
        P["Hip" + side] = Vector((sx * 0.15, 0.03, 0.2))
        sph("Fur", (0.13, 0.17, 0.1), Vector((sx * 0.15, 0.07, 0.095)), seg=22, rings=12)
    # ---------------- tail pom
    MODEL = D + "_RabbitTail"
    P["Tail"] = Vector((0, -0.26, 0.42))
    sph("Fur", 0.15, Vector((0, -0.33, 0.42)), seg=24, rings=16)
    # ---------------- extras
    if D in ("A", "B"):
        MODEL = D + "_RabbitBell"
        BE = Vector((0, 0.3, 0.76))
        P["Bell"] = BE
        sph("Bell", 0.065, BE, seg=20, rings=12)
        cyl("Bell", 0.068, 0.068, 0.012, BE + Vector((0, 0, -0.006)), seg=20)
        sph("BellDark", 0.013, BE + Vector((0, 0.06, -0.015)), seg=8, rings=6)
    if D == "A":
        MODEL = D + "_RabbitBow"
        BK = Vector((0, 0.27, 0.82))
        P["Bow"] = BK
        for sx in (1, -1):
            sph("Bow", (0.12, 0.06, 0.085), BK + Vector((sx * 0.12, -0.01, 0.02)), rot=(0, sx * -20, 0), seg=20, rings=12)
        sph("Bow", (0.045, 0.04, 0.045), BK + Vector((0, 0.03, 0.0)), seg=14, rings=8)
    if D == "B":
        MODEL = D + "_RabbitBow"
        BK = HC + Vector((0.27, 0.02, HR.z * 0.78))                       # at the base of the right (upright) ear
        P["Bow"] = BK
        for sx in (1, -1):
            sph("Bow", (0.1, 0.05, 0.07), BK + Vector((sx * 0.09, 0, 0.01)), rot=(0, sx * -20, 15), seg=20, rings=12)
        sph("Bow", (0.04, 0.035, 0.04), BK + Vector((0, 0.03, 0.0)), seg=14, rings=8)
        MODEL = D + "_RabbitBell"
        sph("Bow", (0.03, 0.03, 0.03), Vector((0, 0.28, 0.83)), seg=12, rings=8)  # knot the bell hangs from
        tube("Bow", [Vector((math.cos(math.radians(t)) * 0.24, 0.02 + math.sin(math.radians(t)) * 0.23, 0.83)) for t in range(10, 171, 10)],
             0.022, seg=8, flat=0.6, normal=(0, 0, 1))
    if D == "C":
        MODEL = D + "_RabbitApron"
        P["Apron"] = Vector((0, 0.2, 0.5))
        # overalls (เอี้ยม) v2: real cloth pieces with thickness, every edge exactly on a parameter line (no jagged cuts).
        #   shorts all round (waist -> hem), bib on the front, flat straps over the shoulders crossing on the back,
        #   white piping on all edges, buttons, pocket with a carrot peeking out.
        AR = BR * 1.015
        TH = 0.014                                                        # cloth thickness
        def S(az, el, lift=0.0):
            p, n = surf(BC, AR, az, el, 1.0)
            return p + n * lift, n
        def cloth(mat, grid, closed_u=False, thick=TH):
            """grid[i][j] = (point, normal); i along u, j along v. Outer = point + n*thick, inner = point. Rim on open edges."""
            bm = target(mat)
            nu, nv = len(grid), len(grid[0])
            O = [[bm.verts.new(grid[i][j][0] + grid[i][j][1] * thick) for j in range(nv)] for i in range(nu)]
            I = [[bm.verts.new(grid[i][j][0]) for j in range(nv)] for i in range(nu)]
            a, b, d = grid[0][0][0], grid[1][0][0], grid[0][1][0]
            flip = (b - a).cross(d - a).dot(grid[0][0][1]) < 0
            def quad(q, out):
                q = list(reversed(q)) if (flip != (not out)) else q
                f = bm.faces.new(q)
                f.smooth = True
            iu = range(nu) if closed_u else range(nu - 1)
            for i in iu:
                i2 = (i + 1) % nu
                for j in range(nv - 1):
                    quad([O[i][j], O[i2][j], O[i2][j + 1], O[i][j + 1]], True)
                    quad([I[i][j], I[i2][j], I[i2][j + 1], I[i][j + 1]], False)
            for i in iu:                                                  # rims along v = 0 and v = end
                i2 = (i + 1) % nu
                quad([I[i][0], I[i2][0], O[i2][0], O[i][0]], True)
                quad([O[i][nv - 1], O[i2][nv - 1], I[i2][nv - 1], I[i][nv - 1]], True)
            if not closed_u:                                              # rims along u = 0 and u = end
                for j in range(nv - 1):
                    quad([O[0][j], O[0][j + 1], I[0][j + 1], I[0][j]], True)
                    quad([I[nu - 1][j], I[nu - 1][j + 1], O[nu - 1][j + 1], O[nu - 1][j]], True)
        def piping(pts, r=0.009, closed=False):
            tube("ApronTrim", pts + ([pts[0]] if closed else []), r, seg=8, caps=not closed)
        # ---- shorts: all round, waist (el -2) down to the hem (el -55)
        EW, EH = 10.0, -55.0
        NU, NV = 64, 14
        cloth("Apron", [[S(360 * i / NU, EH + (EW - EH) * j / (NV - 1)) for j in range(NV)] for i in range(NU)], closed_u=True)
        piping([S(360 * i / NU, EW, TH * 0.5)[0] for i in range(NU)], 0.0075, closed=True)      # waistband
        piping([S(360 * i / NU, EH, TH * 0.5)[0] for i in range(NU)], 0.009, closed=True)        # hem
        # ---- bib: front panel, waist up to el 30, a little narrower at the top
        EB0, EB1 = 8.0, 34.0
        def half(el):
            return 40 - 10 * (el - EB0) / (EB1 - EB0)
        NBU, NBV = 18, 12
        cloth("Apron", [[S(-half(el) + 2 * half(el) * i / (NBU - 1), el) for el in [EB0 + (EB1 - EB0) * j / (NBV - 1) for j in range(NBV)]]
                        for i in range(NBU)])
        piping([S(-half(EB1) + 2 * half(EB1) * i / 24, EB1, TH * 0.5)[0] for i in range(25)])        # top edge
        for sx in (1, -1):
            piping([S(sx * half(el), el, TH * 0.5)[0] for el in [EB0 + (EB1 - EB0) * j / 10 for j in range(11)]])
        # ---- straps: flat 0.055 wide, from the bib corners over the shoulders, crossing on the back (X), into the waistband
        for sx in (1, -1):
            ctrl = [(27, 31), (29, 42), (34, 56), (70, 74), (140, 60), (158, 38), (178, 18), (196, 2), (204, -3)]
            pts2 = []
            for k in range(len(ctrl) - 1):                                # Catmull-Rom through the control points
                p0, p1, p2, p3 = ctrl[max(k - 1, 0)], ctrl[k], ctrl[k + 1], ctrl[min(k + 2, len(ctrl) - 1)]
                for t in [m / 6 for m in range(6)]:
                    pts2.append(tuple(0.5 * (2 * p1[c] + (-p0[c] + p2[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t
                                             + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
            pts2.append(ctrl[-1])
            path = [S(sx * a, e, TH + 0.002) for a, e in pts2]
            W2 = 0.028
            rows = []
            for k, (pp, nn) in enumerate(path):
                tt = (path[min(k + 1, len(path) - 1)][0] - path[max(k - 1, 0)][0]).normalized()
                side = nn.cross(tt).normalized()
                rows.append([(pp + side * (W2 * (2 * m / 3 - 1)), nn) for m in range(4)])
            cloth("Apron", [[rows[k][m] for k in range(len(rows))] for m in range(4)], thick=0.011)
            bp, bn = S(sx * 27, 31, TH + 0.013)                             # button where the strap meets the bib
            sphn("Button", (0.03, 0.03, 0.012), bp, bn, seg=16, rings=6)
            t1 = Vector((0, 0, 1)).cross(bn).normalized()
            for h in (-1, 1):
                sphn("Line", (0.006, 0.006, 0.004), bp + bn * 0.01 + t1 * h * 0.009, bn, seg=8, rings=4)
        # ---- pocket on the bib + carrot peeking out
        PA, PE0, PE1 = 14.0, 12.0, 26.0
        cloth("Pocket", [[S(-PA + 2 * PA * i / 9, PE0 + (PE1 - PE0) * j / 7, TH) for j in range(8)] for i in range(10)], thick=0.008)
        piping([S(-PA + 2 * PA * i / 16, PE1, TH + 0.006)[0] for i in range(17)], 0.006)
        cp, cn = S(-4, 23, TH + 0.004)
        up = Vector((0, 0, 1))
        tube("Carrot", bez([cp + up * 0.06 + cn * 0.004, cp + up * 0.0 + cn * 0.006, cp - up * 0.05 + cn * 0.002], 8),
             [0.03, 0.03, 0.028, 0.025, 0.02, 0.015, 0.009, 0.003], seg=10)
        for a in (-35, 0, 35):
            sph("Leaf", (0.011, 0.009, 0.035), cp + up * 0.095 + cn * 0.004 + Vector((math.sin(math.radians(a)) * 0.02, 0, 0)), rot=(0, a, 0), seg=8, rings=6)
    return P

PIV = {}
for D in DESIGNS:
    PIV[D] = build(D)

# ------------------------------------------------------------------ objects, offsets, export
SPACING = 1.6
by_model = {}
for (model, mat), bmx in BM.items():
    me = bpy.data.meshes.new(model + "__" + mat)
    bmx.to_mesh(me)
    bmx.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(model + "__" + mat, me)
    bpy.context.scene.collection.objects.link(ob)
    by_model.setdefault(model, []).append(ob)
tris = {}
for model, objs in by_model.items():
    D = model.split("_")[0]
    for ob in objs:
        ob.data.calc_loop_triangles()
        tris[D] = tris.get(D, 0) + len(ob.data.loop_triangles)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
print("TRIS", tris)
for D in DESIGNS:                                                         # one combined GLB per design (one Model asset to upload)
    bpy.ops.object.select_all(action='DESELECT')
    for model, objs in by_model.items():
        if model.startswith(D + "_"):
            for ob in objs:
                ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, D + "_Rabbit_all.glb"), export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
for model, objs in by_model.items():
    for ob in objs:
        if ob.name.endswith("__Apron"):
            print("APRON Ymin", round(min(v.co.y for v in ob.data.vertices), 3))
with open(os.path.join(OUT, "pivots.json"), "w") as fh:
    json.dump({D: {k: [round(c, 4) for c in v] for k, v in p.items()} for D, p in PIV.items()}, fh)
for i, D in enumerate(DESIGNS):
    off = -(i - (len(DESIGNS) - 1) / 2) * SPACING                     # camera looks along -Y: +X is on screen left
    for model, objs in by_model.items():
        if model.startswith(D + "_"):
            for ob in objs:
                ob.location.x = off

# ------------------------------------------------------------------ render
scn = bpy.context.scene
eng = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scn.render.engine = next((e for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT") if e in eng), "CYCLES")
scn.view_settings.view_transform = 'Standard'
for mname, mt in MATS.items():
    b = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = 0.6 if mname in ("Fur", "Belly", "EarIn", "Apron") else 0.3
    if mname == "Bell":
        b.inputs["Metallic"].default_value = 0.8
world = bpy.data.worlds.new("W")
scn.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.9, 0.88, 0.92, 1)
bg.inputs["Strength"].default_value = 0.8
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.5
sun.rotation_euler = Euler((math.radians(-40), math.radians(-20), 0))
scn.collection.objects.link(sun)
ground = bpy.data.objects.new("Ground", bpy.data.meshes.new("G"))
gbm = bmesh.new()
bmesh.ops.create_grid(gbm, x_segments=1, y_segments=1, size=8)
gbm.to_mesh(ground.data)
gm = bpy.data.materials.new("GroundM")
gm.use_nodes = True
next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.55, 0.18, 0.12, 1)
ground.data.materials.append(gm)
scn.collection.objects.link(ground)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
cam.data.lens = 50
W = SPACING * len(DESIGNS)
scn.render.resolution_x, scn.render.resolution_y = 600 * len(DESIGNS), 900
mid = Vector((0, 0, 1.15))
def shoot(name, vdir, dist):
    cam.location = mid + Vector(vdir).normalized() * dist
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scn.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
shoot("compare_front", (0, 1, 0.12), 2.6 + W * 1.1)
for o in list(scn.collection.objects):
    pass
shoot("compare_34", (-0.45, 1, 0.25), 2.6 + W * 1.1)
if len(DESIGNS) == 1:
    scn.render.resolution_x = 900
    shoot("side", (1, 0.15, 0.15), 4.2)
    sun.rotation_euler = Euler((math.radians(40), math.radians(20), 0))   # light the back for the back shot
    shoot("back", (0.3, -1, 0.02), 4.2)
    sun.rotation_euler = Euler((math.radians(-40), math.radians(-20), 0))
    shoot("front", (0, 1, 0.12), 4.2)
    shoot("three_quarter", (-0.5, 1, 0.25), 4.2)
    mid = Vector((0, 0, 0.55))
    shoot("closeup", (-0.3, 1, 0.2), 1.8)
