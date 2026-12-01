# Christmas skin of the x100 scarecrow, design "original clover + santa hat" (CHRISTMAS_X100_SKIN.md). 2026-11-29
# Run:  blender.exe -b --factory-startup -P build_clover_hat.py -- <outdir>
# The santa hat covers the straw hat that is welded into LuckyCloverTemplate's mesh.
# Units: 1 = 1 stud. Same frame as the original model (origin = template pivot, front = -Y), so the
# imported hat goes straight onto the clover. orig_mesh.json = the original mesh (Roblox frame,
# vertex colours sampled from its texture), used only for fitting and the preview.
import bpy, bmesh, math, sys, os, json
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
helpers = (helpers[:helpers.index("COLORS = {")] + 'COLORS = {"Red": (214, 44, 56), "Snow": (246, 250, 255)}\n'
           + helpers[helpers.index("MATS = {}"):])
exec(helpers)
MODEL = "SantaHat"

# straw hat brim (fitted from orig_mesh.json): centre and axis, tilted ~22 deg toward +X
N = Vector((0.3786, 0.0, 0.9256)).normalized()
C = Vector((1.275, -0.005, 6.715)) - N * 0.16
U = Vector((N.z, 0, -N.x))        # in the brim plane, toward the outer side
V = Vector((0, 1, 0))

def P(u, v, h):
    return C + U * u + V * v + N * h

def loft(mat, rings, cap_start=False, cap_end=True, seg=40):
    """rings = [(centre(u,v,h), axis(u,h), radius)] swept smoothly"""
    bm = target(mat)
    out = []
    for (cu, cv, ch), (au, ah), rad in rings:
        t = (U * au + N * ah).normalized()
        e1 = V.cross(t).normalized()
        e2 = t.cross(e1).normalized()
        q = P(cu, cv, ch)
        out.append([bm.verts.new(q + (e1 * math.cos(2 * math.pi * j / seg) + e2 * math.sin(2 * math.pi * j / seg)) * rad)
                    for j in range(seg)])
    faces = []
    for r0, r1 in zip(out, out[1:]):
        for j in range(seg):
            f = bm.faces.new((r0[j], r0[(j + 1) % seg], r1[(j + 1) % seg], r1[j]))
            f.smooth = True
            faces.append(f)
    if cap_start:
        faces.append(bm.faces.new(out[0]))
    if cap_end:
        faces.append(bm.faces.new(out[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

# red cone that flops toward the outer side
loft("Red", [
    ((0.00, 0, -0.05), (0.0, 1), 1.46),
    ((0.00, 0, 0.45), (0.0, 1), 1.36),
    ((0.02, 0, 0.90), (0.06, 1), 1.12),
    ((0.10, 0, 1.30), (0.25, 1), 0.84),
    ((0.28, 0, 1.68), (0.6, 1), 0.60),
    ((0.58, 0, 1.96), (1, 0.75), 0.45),
    ((0.96, 0, 2.06), (1, 0.05), 0.34),
    ((1.32, 0, 1.92), (1, -0.65), 0.27),
    ((1.58, 0, 1.62), (0.6, -1), 0.21),
    ((1.70, 0, 1.30), (0.25, -1), 0.17),
], cap_start=True)

# fluffy white rim, thick enough to swallow the straw brim
R, seg, side = 1.64, 72, 16
ring = []
bm = target("Snow")
for i in range(seg):
    g = 2 * math.pi * i / seg
    rad = 0.40 + 0.028 * math.sin(18 * g)
    rings_v = []
    for j in range(side):
        a = 2 * math.pi * j / side
        rr = rad * (1 + 0.03 * math.sin(5 * a + 7 * g))
        rings_v.append(bm.verts.new(P((R + rr * math.cos(a)) * math.cos(g), (R + rr * math.cos(a)) * math.sin(g), rr * math.sin(a) - 0.04)))
    ring.append(rings_v)
faces = []
for i in range(seg):
    r0, r1 = ring[i], ring[(i + 1) % seg]
    for j in range(side):
        f = bm.faces.new((r0[j], r1[j], r1[(j + 1) % side], r0[(j + 1) % side]))
        f.smooth = True
        faces.append(f)
bmesh.ops.recalc_face_normals(bm, faces=faces)
# white underside, hides the bottom of the straw brim
loft("Snow", [((0, 0, -0.36), (0, 1), 1.30), ((0, 0, -0.30), (0, 1), 1.62), ((0, 0, -0.12), (0, 1), 1.66)],
     cap_start=True, cap_end=True, seg=48)
# pompom
sph("Snow", 0.44, tuple(P(1.74, 0, 1.0)), seg=24, rings=16)

objs = []
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(f"{model}__{mat}")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{model}__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.append(ob)
print("tris", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs})
bpy.context.view_layer.update()
lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in objs for c in o.bound_box) for i in range(3)])
print("hat size", [round(v, 2) for v in (hi - lo)], "lo", [round(v, 2) for v in lo], "hi", [round(v, 2) for v in hi])
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "CloverSantaHat.glb"), export_format='GLB', use_selection=True)

# ---- preview: original clover (vertex colours) + hat
d = json.load(open(os.path.join(HERE, "orig_mesh.json")))
me = bpy.data.meshes.new("orig")
me.from_pydata([(-x, z, y) for x, y, z, _ in d["verts"]], [], d["faces"])
me.update()
att = me.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
for i, (_, _, _, c) in enumerate(d["verts"]):
    att.data[i].color_srgb = [int(c[k:k + 2], 16) / 255 for k in (0, 2, 4)] + [1]
for p in me.polygons:
    p.use_smooth = True
orig = bpy.data.objects.new("orig", me)
bpy.context.collection.objects.link(orig)
for o in objs:  # give the hat the same kind of colour attribute so one render mode shows both
    col = (214, 44, 56) if o.name.endswith("Red") else (246, 250, 255)
    a = o.data.color_attributes.new("Col", 'BYTE_COLOR', 'POINT')
    for v in a.data:
        v.color_srgb = [k / 255 for k in col] + [1]

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'VERTEX'
scene.display.shading.show_cavity = False
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 700
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
top = max(hi.z, 7.62)
mid = Vector((0, 0, top / 2))
cam.ortho_scale = top * 1.12
for name, direction in (("front", (0, -1, 0.06)), ("angle", (0.6, -1, 0.22)), ("back", (-0.3, 1, 0.15))):
    v = Vector(direction).normalized()
    cam_ob.location = mid + v * 60
    cam_ob.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = os.path.join(OUT, f"hat_{name}.png")
    bpy.ops.render.render(write_still=True)
