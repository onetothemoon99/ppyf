# Scarf of the Christmas Santa chicken (CHRISTMAS_CHICKEN.md, design A). 2026-11-29
# Run:  blender.exe -b --factory-startup -P build_xmas_chick_scarf.py -- <outdir>
# Units: studs, in the frame of ChickenTemplates.Chicken.Body at scale 1 (Roblox: front -Z, Y up).
# rb() converts to Blender so that the imported meshes land on the same coordinates.
import bpy, bmesh, math, sys, os
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
BM = {"Red": bmesh.new(), "White": bmesh.new()}

def rb(p):
    return Vector((-p[0], p[2], p[1]))

def tube(mat, path, r, seg=12, cap=False, closed=False):
    bm = BM[mat]
    pts = [Vector(q) for q in path]
    n = len(pts)
    rings = []
    for i, q in enumerate(pts):
        a, b = pts[(i - 1) % n if closed else max(i - 1, 0)], pts[(i + 1) % n if closed else min(i + 1, n - 1)]
        t = (b - a).normalized()
        up = Vector((0, 0, 1)) if abs(t.y) > 0.95 else Vector((0, 1, 0))
        u = t.cross(up).normalized()
        v = u.cross(t).normalized()
        rings.append([bm.verts.new(rb(q + (u * math.cos(2 * math.pi * j / seg) + v * math.sin(2 * math.pi * j / seg)) * r))
                      for j in range(seg)])
    faces = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for j in range(seg):
            faces.append(bm.faces.new((r0[j], r0[(j + 1) % seg], r1[(j + 1) % seg], r1[j])))
    if cap:
        faces.append(bm.faces.new(rings[0]))
        faces.append(bm.faces.new(rings[-1]))
    for f in faces:
        f.smooth = True
    return faces

# ring around the neck: 12 stripes, every third one white
Y, RX, RZ, CZ = 0.55, 0.82, 0.86, -0.02
SEGS, STEPS, SIDES = 12, 5, 12

def ring_pt(a):
    return Vector((RX * math.sin(a), Y, CZ - RZ * math.cos(a)))

total = SEGS * STEPS
for n in range(SEGS):
    mat = "White" if n % 3 == 1 else "Red"
    # one point of overlap on each side keeps the ring normals continuous across stripes
    path = [ring_pt((n * STEPS + k) / total * 2 * math.pi) for k in range(STEPS + 1)]
    bm = BM[mat]
    rings = []
    for k, q in enumerate(path):
        a = (n * STEPS + k) / total * 2 * math.pi
        t = Vector((RX * math.cos(a), 0, RZ * math.sin(a))).normalized()
        u = t.cross(Vector((0, 1, 0))).normalized()
        v = u.cross(t).normalized()
        rings.append([bm.verts.new(rb(q + (u * math.cos(2 * math.pi * j / SIDES) + v * math.sin(2 * math.pi * j / SIDES)) * 0.13))
                      for j in range(SIDES)])
    for r0, r1 in zip(rings, rings[1:]):
        for j in range(SIDES):
            bm.faces.new((r0[j], r0[(j + 1) % SIDES], r1[(j + 1) % SIDES], r1[j])).smooth = True

# knot + two short tails on the front, viewer's right
a = math.radians(-32)
k = ring_pt(a)
out = Vector((math.sin(a), 0, -math.cos(a)))
tube("Red", [k + out * 0.02 + Vector((0, 0.1, 0)), k + out * 0.13, k + out * 0.06 + Vector((0, -0.12, 0))], 0.13, cap=True)
for s in (-1, 1):
    side = Vector((-out.z, 0, out.x)) * s
    p1 = k + out * 0.08 + Vector((0, -0.08, 0))
    p2 = k + out * 0.15 + side * 0.1 + Vector((0, -0.27, 0))
    p3 = k + out * 0.15 + side * 0.17 + Vector((0, -0.45, 0))
    tube("Red", [p1, p2, p3], 0.085, seg=10, cap=True)
    tube("White", [p3, p3 + (p3 - p2).normalized() * 0.09], 0.092, seg=10, cap=True)

objs = []
for mat, bm in BM.items():
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(f"Scarf__{mat}")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(f"Scarf__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.append(ob)
print("tris", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs})
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "XmasChickScarf.glb"), export_format='GLB', use_selection=True)
