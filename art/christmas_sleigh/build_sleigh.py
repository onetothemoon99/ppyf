# Santa sleigh photo spot (CHRISTMAS_DECOR2.md, design A: parked, players can sit). 2026-11-30
# v2 2026-12-01 (SANTA_SLEIGH_V2.md): reindeer now = RedNoseReindeer v2 look (no saddle). Old: build_sleigh_v1.py
# Run:  blender.exe -b --factory-startup -P build_sleigh.py -- <outdir>
# Units: 1 = 1 stud, +Z up, front = -Y (reindeer side). Origin = ground under the sleigh body centre.
# Objects are named "Sleigh__<Material>"; Studio colours them from COLORS (the importer drops colours).
# Nose = Neon in Studio. Seats are added in Studio (2 Seat parts on the cushion, top ~z 3.1).
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COLOR_TABLE = '''COLORS = {
    "Red": (214, 44, 56), "Gold": (240, 190, 66), "Velvet": (150, 26, 44), "Snow": (246, 250, 255),
    "Sack": (176, 124, 82), "Green": (44, 150, 88), "Blue": (86, 160, 232), "Pink": (248, 150, 180),
    "Deer": (204, 138, 86), "DeerDark": (92, 56, 38), "Cream": (250, 236, 214), "Antler": (236, 214, 178),
    "Coal": (44, 40, 48), "Nose": (240, 30, 40),
    "Eye": (40, 24, 20), "Shine": (255, 255, 255), "GoldDark": (176, 124, 36), "Tongue": (240, 110, 120),
    "RedDark": (160, 28, 40),
    "DeerBody": (204, 138, 86),     # same colour as Deer; own mesh so each piece stays < 20k tris
}
'''
helpers = helpers[:helpers.index("COLORS = {")] + COLOR_TABLE + helpers[helpers.index("MATS = {}"):]
exec(helpers)
# v2 reindeer helpers (taper, jingle, ...) from the gacha mount script (2026-12-01)
msrc = open(os.path.join(HERE, "..", "christmas_gacha", "build_xmas_mounts.py"), encoding="utf-8").read()
exec(msrc[msrc.index("def taper("):msrc.index("def reindeer():")])
MODEL = "Sleigh"

# ---------------------------------------------------------------- runners (gold, curled at the front)
for s in (-1, 1):
    x = s * 2.3
    path = [(4.3, 0.75), (3.9, 0.3), (3.0, 0.22), (-2.0, 0.22), (-3.5, 0.45), (-4.5, 1.2), (-4.85, 2.2),
            (-4.5, 3.0), (-3.85, 3.05), (-3.6, 2.6), (-3.85, 2.3)]
    tube("Gold", [(x, y, z) for y, z in path], 0.22, seg=10, up=(1, 0, 0))
    for y in (-2.4, 0.0, 2.4):
        cyl("Gold", 0.14, 0.14, 0.6, (x, y, 0.5), seg=10)      # v2b: shorter struts (deeper body)

# ---------------------------------------------------------------- body
# v2b 2026-12-01: body deeper (bottom 1.1 -> 0.8) + side walls / prow taller (+0.6) so big avatars' legs stay hidden
box("Red", (5.2, 7.2, 1.9), (0, 0, 1.75), bevel=0.45)
for s in (-1, 1):
    box("Red", (0.5, 7.0, 1.6), (s * 2.35, 0, 3.3), bevel=0.2)
    tube("Gold", [(s * 2.35, y, 4.12) for y in (-3.3, 0, 3.5)], 0.14, seg=8, up=(1, 0, 0))
    tube("Gold", [(s * 2.62, y, 1.75) for y in (-3.2, 0, 3.2)], 0.1, seg=8, up=(1, 0, 0))
    # gold studs along the side stripe
    for y in (-2.2, -0.7, 0.8, 2.3):
        sph("Gold", (0.08, 0.22, 0.22), (s * 2.68, y, 1.75), seg=10, rings=8)
tube("Gold", [(x, 3.62, 0.85) for x in (-2.5, 0, 2.5)], 0.1, seg=8, up=(0, 1, 0))
# prow, leaning forward, with a gold roll on top
box("Red", (5.2, 1.0, 3.6), (0, -3.4, 2.75), bevel=0.45, rot=(-18, 0, 0))
tube("Gold", [(x, -3.98, 4.5) for x in (-2.45, 0, 2.45)], 0.2, seg=10, up=(0, 1, 0))
for s in (-1, 1):
    sph("Gold", 0.34, (s * 2.55, -3.98, 4.5), seg=14, rings=10)
# backrest between seat and cargo
box("Red", (5.2, 0.8, 2.4), (0, 0.9, 3.6), bevel=0.35)
tube("Gold", [(x, 0.9, 4.82) for x in (-2.4, 0, 2.4)], 0.13, seg=8, up=(0, 1, 0))
# seat cushions
box("Velvet", (4.2, 3.4, 0.5), (0, -1.2, 2.85), bevel=0.2)
box("Velvet", (4.2, 0.3, 1.5), (0, 0.42, 3.85), bevel=0.12)

# ---------------------------------------------------------------- sack of gifts in the back
sph("Sack", (1.9, 1.3, 1.55), (0, 2.45, 3.85), seg=24, rings=16)
sph("Sack", (0.55, 0.5, 0.45), (0, 2.5, 5.35), seg=14, rings=10)
tube("Gold", [(0.42 * math.cos(a), 2.5 + 0.38 * math.sin(a), 5.12) for a in [2 * math.pi * i / 16 for i in range(16)]],
     0.07, seg=6, closed=True)
for mat, size, loc, rot in (("Green", 1.1, (-1.15, 2.1, 5.0), (8, 12, 18)),
                            ("Blue", 0.95, (1.2, 2.75, 5.0), (-6, -10, -16)),
                            ("Pink", 0.8, (0.45, 3.2, 5.55), (10, 0, 30))):
    box(mat, (size, size, size), loc, bevel=0.08, rot=rot)
    box("Gold", (size + 0.04, 0.18, size + 0.04), loc, bevel=0.03, rot=rot)
    box("Gold", (0.18, size + 0.04, size + 0.04), loc, bevel=0.03, rot=rot)

# ---------------------------------------------------------------- two reindeer (v2 look, 2026-12-01)
# Same shape as the RedNoseReindeer v2 mount (build_xmas_mounts.py reindeer()) but no saddle / saddle cloth:
# a red harness strap with gold bells instead. Built in mount-local coords, then scaled + placed.
DEER_SCALE = 0.8

def mark():
    """Flag every vertex that exists now (int layer "old" = 1); new_verts() then returns only the ones added after."""
    for (m_, mat), bm in BM.items():
        lay = bm.verts.layers.int.get("old") or bm.verts.layers.int.new("old")
        for v in bm.verts:
            v[lay] = 1
    return None

def new_verts(_since=None):
    for (m_, mat), bm in BM.items():
        if m_ == MODEL:
            lay = bm.verts.layers.int.get("old")
            vs = [v for v in bm.verts if lay is None or v[lay] == 0]
            if vs:
                yield bm, vs

def deer_v2():
    BC, BR = Vector((0, 0.15, 2.3)), (1.25, 1.6, 1.15)
    # body + neck + legs = one smooth metaball blob, added in deer() after the drop
    sph("Cream", (0.95, 1.25, 0.7), (0, 0.05, 1.75), seg=24, rings=14)            # belly
    sph("Cream", (0.72, 0.45, 0.8), (0, -1.28, 2.45), rot=(22, 0, 0), seg=20, rings=12)   # chest
    HC, HR = Vector((0, -2.0, 4.3)), (1.25, 1.15, 1.15)
    sph("Deer", HR, HC, seg=32, rings=22)                                          # BIG head
    def on_head(x, z, out=0.0):
        dx, dz = (x - HC.x) / HR[0], (z - HC.z) / HR[2]
        return Vector((x, HC.y - HR[1] * math.sqrt(max(0.0, 1 - dx * dx - dz * dz)) - out, z))
    sph("Cream", (0.78, 0.5, 0.58), (0, -2.85, 3.82), seg=24, rings=14)           # muzzle
    sph("Nose", 0.36, (0, -3.38, 4.12), seg=20, rings=14)                         # red nose (Neon)
    sph("Shine", (0.1, 0.03, 0.07), (-0.13, -3.66, 4.28), seg=8, rings=6)
    sph("RedDark", (0.24, 0.09, 0.15), (0, -3.3, 3.66), seg=14, rings=8)          # open mouth
    sph("Tongue", (0.15, 0.06, 0.07), (0, -3.36, 3.6), seg=10, rings=6)
    for s in (-1, 1):
        p = on_head(s * 0.52, 4.48, -0.1)
        sph("Eye", (0.26, 0.16, 0.32), p, rot=(0, 0, s * -18), seg=18, rings=12)
        sph("Shine", (0.1, 0.05, 0.1), p + Vector((-0.08, -0.13, 0.12)), seg=10, rings=6)
        sph("Shine", (0.05, 0.03, 0.05), p + Vector((0.09, -0.14, -0.12)), seg=8, rings=5)
        q = on_head(s * 0.86, 3.95, -0.05)
        sph("Pink", (0.3, 0.035, 0.22), q + Vector((0, 0.03, 0)), rot=(0, 0, s * 42), seg=14, rings=8)
        er = (0, s * -20, s * 18)
        sph("Deer", (0.6, 0.18, 0.32), (s * 1.38, -1.82, 4.8), rot=er, seg=16, rings=10)
        sph("Pink", (0.42, 0.08, 0.2), (s * 1.42, -1.97, 4.8), rot=er, seg=14, rings=8)
        b = Vector((s * 0.5, -1.85, 5.25))
        main = [b, b + Vector((s * 0.12, 0.02, 0.45)), b + Vector((s * 0.4, 0.06, 0.9)), b + Vector((s * 0.75, 0.05, 1.25))]
        tube("Antler", main, 0.2, seg=14, up=(0, 1, 0))
        inner = [main[1] + Vector((0, 0, 0.05)), main[1] + Vector((s * -0.12, -0.05, 0.55)), main[1] + Vector((s * -0.08, -0.05, 0.85))]
        tube("Antler", inner, 0.16, seg=12, up=(0, 1, 0))
        outer = [main[2], main[2] + Vector((s * 0.45, 0.0, 0.05)), main[2] + Vector((s * 0.7, 0.0, 0.2))]
        tube("Antler", outer, 0.15, seg=12, up=(0, 1, 0))
        for p, r in ((main[-1], 0.2), (inner[-1], 0.16), (outer[-1], 0.15), (main[1], 0.2), (main[2], 0.2)):
            sph("Antler", r, p, seg=12, rings=8)
    # puffy red collar + ONE big jingle bell at the front (user 2026-12-01: one gold bell is enough)
    col = lambda a: (0.95 * math.cos(a), -1.42 + 0.78 * math.sin(a), 3.0 + 0.3 * math.sin(a))
    tube("Red", [col(2 * math.pi * k / 40) for k in range(40)], 0.17, seg=12, closed=True, up=(0, 0, 1))
    r = math.radians(270)
    out = Vector((math.cos(r), math.sin(r), 0))
    jingle(Vector(col(r)) + out * 0.26 + Vector((0, 0, -0.36)), 0.32, face=out)
    # harness: plain red strap round the body
    sy = 0.1
    k = math.sqrt(1 - ((sy - BC.y) / BR[1]) ** 2)
    ring = [(1.24 * math.cos(a), sy, BC.z + 1.06 * math.sin(a)) for a in [2 * math.pi * i / 36 for i in range(36)]]
    tube("Red", ring, 0.13, seg=10, closed=True, up=(0, 1, 0))
    # small fluffy tail, brown with a cream tip, tipped up (ref picture)
    sph("Deer", (0.3, 0.32, 0.4), (0, 1.62, 2.75), rot=(-35, 0, 0), seg=16, rings=10)
    sph("Cream", (0.24, 0.24, 0.26), (0, 1.8, 3.02), rot=(-35, 0, 0), seg=14, rings=8)
    return BC

LEG_Y = (-0.75, 1.0)

def blob(mat, elems, res=0.12, smooth=4):
    """Metaball -> smooth mesh added to target(mat). elems: (type, co, radius, size xyz | None, rotation | None)."""
    mb = bpy.data.metaballs.new("blob")
    mb.resolution = mb.render_resolution = res
    mb.threshold = 0.6
    for kind, co, r, size, rot in elems:
        e = mb.elements.new(type=kind)
        e.co, e.radius, e.stiffness = co, r, 2.0
        if size:
            e.size_x, e.size_y, e.size_z = size
        if rot:
            e.rotation = rot
    ob = bpy.data.objects.new("blob", mb)
    bpy.context.scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = target(mat)
    vs = [bm.verts.new(v.co) for v in me.vertices]
    for p in me.polygons:
        try:
            bm.faces.new([vs[i] for i in p.vertices]).smooth = True
        except ValueError:
            pass
    new = vs
    for _ in range(smooth):                # relax the metaball's little ripples
        bmesh.ops.smooth_vert(bm, verts=new, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bpy.data.objects.remove(ob)
    bpy.data.metaballs.remove(mb)
    bpy.data.meshes.remove(me)

def deer(ox, oy, look):
    """One v2 reindeer at (ox, oy), yawed a little toward `look`. Returns a mount-local -> world point mapper."""
    m0 = mark()
    deer_v2()
    DROP = 0.35
    for bm, vs in new_verts(m0):
        bmesh.ops.translate(bm, verts=vs, vec=(0, 0, -DROP))
    # smooth body: bean + neck + 4 stubby legs melted together (metaball -> mesh), round dark hooves
    K = 1 / 0.575                          # metaball radius -> surface radius (stiffness 2, threshold 0.6)
    up = Quaternion((0, 1, 0), -math.pi / 2)   # capsule axis X -> Z
    elems = [("ELLIPSOID", (0, 0.15, 1.95), K, (1.2, 1.45, 1.02), None),
             ("BALL", (0, -1.3, 2.85), 0.78 * K, None, None)]
    for s in (-1, 1):
        for y in LEG_Y:
            elems.append(("CAPSULE", (s * 0.62, y, 0.85), 0.42 * K, (0.35, 1, 1), up))
    blob("DeerBody", elems)
    for s in (-1, 1):
        for y in LEG_Y:
            sph("DeerDark", (0.47, 0.47, 0.3), (s * 0.62, y, 0.24), seg=20, rings=12)
    M = Matrix.Translation((ox, oy, 0)) @ Matrix.Rotation(math.radians(look * 6), 4, 'Z') @ Matrix.Scale(DEER_SCALE, 4)
    for bm, vs in new_verts(m0):
        bmesh.ops.transform(bm, matrix=M, verts=vs)
    return lambda x, y, z: tuple(M @ Vector((x, y, z - DROP)))

for s in (-1, 1):
    P = deer(s * 1.75, -8.0, -s)
    # reins from the collar (outer side) along the body back to the prow
    tube("Red", [P(s * 1.0, -1.35, 3.0), P(s * 1.5, 0.2, 2.75), P(s * 1.15, 2.2, 2.9), (s * 2.0, -4.2, 2.9)],
         0.09, seg=6, up=(1, 0, 0))

objs = []
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(f"{model}__{mat}")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{model}__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.append(ob)
tris = {o.name.split("__")[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("tris", sum(tris.values()), tris)
lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
print("size", [round(v, 2) for v in (hi - lo)], "lo", [round(v, 2) for v in lo], "hi", [round(v, 2) for v in hi])
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "SantaSleigh.glb"), export_format='GLB', use_selection=True)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x, scene.render.resolution_y = 900, 640
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
mid = (lo + hi) / 2
DEER_MID = Vector((-1.75, -8.3, 2.6))     # close-up of the left reindeer
for name, direction, scale, c in (("angle", (-1, -0.8, 0.45), 17, mid), ("side", (-1, 0, 0.08), 17, mid),
                                  ("front", (0.25, -1, 0.25), 15, mid), ("deer", (-1, -0.7, 0.3), 7.5, DEER_MID)):
    d = Vector(direction).normalized()
    cam_ob.location = c + d * 60
    cam_ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    cam.ortho_scale = scale
    scene.render.filepath = os.path.join(OUT, f"preview_{name}.png")
    bpy.ops.render.render(write_still=True)
