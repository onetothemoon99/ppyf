# Icon / poster render for the Dragonfly rod v2 (curved blue rod + dragonfly charm bobber), Eevee. 2026-12-01 (from frog_rod/render_icon_v2.py)
# Run: blender.exe -b --factory-startup -P render_icon_v2.py -- <outdir> [big] [orn] [poster]
#   reads v2/DragonflyRod.glb + v2/DragonflyBobber.glb; big = 1024 px; orn = close-up of the wing ornament;
#   poster = 1600 px, transparent background, no sparkles (for art/poster/rods/Dragonfly.png)
import bpy, math, sys, os, random
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v2")
OUT = args[0] if args else HERE
GIFT = "gift" in args
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

def imp(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, name))
    objs = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        if o.parent is None:
            o.parent = root
    return root, objs

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def mat(name, rgb, emit=0.0, rough=0.45, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = tuple(lin(v) for v in rgb) + (1.0,)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    return m

TWEAK = {"Rod": dict(rough=0.12), "GripBlue": dict(rough=0.2), "Gold": dict(metal=0.75, rough=0.25), "Gem": dict(rough=0.05, emit=0.35),
         "GemShine": dict(emit=3.0), "Crystal": dict(rough=0.05, emit=0.7), "Wing": dict(rough=0.1, emit=0.25, alpha=0.5),
         "WingVein": dict(emit=0.3, alpha=0.8), "WingEdge": dict(emit=1.2), "Ribbon": dict(rough=0.3, emit=0.15, alpha=0.5), "Pearl": dict(rough=0.15),
         "DragonEye": dict(emit=0.5), "Lattice": dict(emit=0.2)}
rod, rod_objs = imp("DragonflyRod.glb")
bob, bob_objs = imp("DragonflyBobber.glb")
for o in rod_objs + bob_objs:
    for slot in o.material_slots:
        m = slot.material
        if not m or not m.use_nodes:
            continue
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        t = TWEAK.get(m.name.split(".")[0])
        if b and t:
            if "emit" in t:
                b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
                b.inputs["Emission Strength"].default_value = t["emit"]
            if "metal" in t:
                b.inputs["Metallic"].default_value = t["metal"]
            if "rough" in t:
                b.inputs["Roughness"].default_value = t["rough"]
            if "alpha" in t:
                b.inputs["Alpha"].default_value = t["alpha"]
                try:
                    m.surface_render_method = "BLENDED"
                except Exception:
                    m.blend_method = "BLEND"

# camera looks along +Y. Spin the rod 90° so its show side (-X) faces the camera and its bend (-Y) goes right, then lean it right.
rod.rotation_mode = 'ZYX'
rod.rotation_euler = (0, math.radians(28), math.radians(90))
bob.scale = (2.0, 2.0, 2.0)
bob.rotation_euler = (0, 0, math.radians(-8))
bpy.context.view_layer.update()
def wbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type == 'MESH' for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi
lo, hi = wbox(rod_objs)
rod.location += Vector((-0.45, 0, 0.12)) - (lo + hi) / 2
bpy.context.view_layer.update()
lo, hi = wbox(bob_objs)
bob.location += Vector((1.85, -0.5, -0.35)) - (lo + hi) / 2
bpy.context.view_layer.update()

# sky background: soft blue gradient plane, light at the centre
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 6, 0), rotation=(math.radians(90), 0, 0))
plane = bpy.context.active_object
m = bpy.data.materials.new("BGMat")
m.use_nodes = True
nt = m.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
out = nt.nodes.new("ShaderNodeOutputMaterial")
em = nt.nodes.new("ShaderNodeEmission")
ramp = nt.nodes.new("ShaderNodeValToRGB")
grad = nt.nodes.new("ShaderNodeTexGradient")
grad.gradient_type = 'SPHERICAL'
mapping = nt.nodes.new("ShaderNodeMapping")
coord = nt.nodes.new("ShaderNodeTexCoord")
mapping.inputs["Scale"].default_value = (0.15, 0.15, 0.15)
nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
nt.links.new(mapping.outputs["Vector"], grad.inputs["Vector"])
nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
ramp.color_ramp.elements[0].color = (lin(70), lin(160), lin(225), 1)
ramp.color_ramp.elements[1].color = (lin(205), lin(236), lin(252), 1)
ramp.color_ramp.elements[1].position = 0.95
mid = ramp.color_ramp.elements.new(0.55)
mid.color = (lin(130), lin(200), lin(240), 1)
nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
em.inputs["Strength"].default_value = 1.0
nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
plane.data.materials.append(m)

POSTER = "poster" in args
random.seed(3)
spark = mat("Spark", (255, 255, 230), emit=5.0)
for i in range(0 if POSTER else 20):
    x, z = random.uniform(-3.8, 3.8), random.uniform(-3.8, 3.8)
    if abs(x - z * 0.55 + 0.5) < 0.7:
        continue
    bpy.ops.mesh.primitive_uv_sphere_add(radius=random.uniform(0.02, 0.045), location=(x, 2.5, z), segments=8, ring_count=6)
    bpy.context.active_object.data.materials.append(spark)

if GIFT:
    red = mat("GiftGreen", (90, 185, 80), rough=0.4)
    gold = mat("GiftRibbon", (255, 140, 175), rough=0.3)
    c = Vector((-1.75, -0.6, 1.55))
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=c)
    box = bpy.context.active_object
    box.scale = (1.3, 1.3, 1.1)
    box.data.materials.append(red)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=c + Vector((0, 0, 0.62)))
    lid = bpy.context.active_object
    lid.scale = (1.45, 1.45, 0.28)
    lid.data.materials.append(red)
    for sx, sy in ((0.24, 1.47), (1.47, 0.24)):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=c + Vector((0, 0, 0.08)))
        rb = bpy.context.active_object
        rb.scale = (sx, sy, 1.34)
        rb.data.materials.append(gold)
    for ang in (35, -35):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.32, minor_radius=0.09, location=c + Vector((math.sin(math.radians(ang)) * 0.3, 0, 1.0)),
                                         rotation=(math.radians(90), math.radians(ang), 0))
        bpy.context.active_object.data.materials.append(gold)
    for o in (box, lid):
        o.rotation_euler = (0, 0, math.radians(18))
    gift_objs = [o for o in bpy.data.objects if o.type == 'MESH' and o.data.materials and o.data.materials[0].name.startswith('Gift')]
    for o in gift_objs:
        o.location = c + (o.location - c) * 0.72
        o.scale = o.scale * 0.72

scn = bpy.context.scene
for name, loc, energy, col in (("Key", (-3, -6, 5), 900, (1, 0.97, 0.9)), ("Rim", (4, 3, 3), 350, (0.85, 1, 0.85)), ("Fill", (3, -6, -2), 350, (0.9, 0.95, 1))):
    L = bpy.data.lights.new(name, 'AREA')
    L.energy, L.size, L.color = energy, 4, col
    lo_ = bpy.data.objects.new(name, L)
    lo_.location = loc
    lo_.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    scn.collection.objects.link(lo_)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 6.0
cam.location = (0, -12, 0)
cam.rotation_euler = (math.radians(90), 0, 0)
scn.collection.objects.link(cam)
scn.camera = cam
if "orn" in args:
    c = rod.matrix_world @ Vector((0, 0, 1.15))
    cam.location = (c.x, -12, c.z)
    cam.data.ortho_scale = 2.4
    for o in bob_objs:
        o.hide_render = True

engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scn.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), "CYCLES")
try:
    scn.view_settings.view_transform = 'Standard'
except Exception:
    pass
scn.render.resolution_x = scn.render.resolution_y = 1600 if POSTER else (1024 if "big" in args else 512)
if POSTER:
    cam.data.ortho_scale = 7.4
    plane.hide_render = True
    scn.render.film_transparent = True
    scn.render.image_settings.color_mode = "RGBA"
scn.render.image_settings.file_format = 'PNG'
name = "review_orn.png" if "orn" in args else "icon_DragonflyRod.png"
if "big" in args and "orn" not in args:
    name = "review_full.png"
if POSTER:
    name = "poster_Dragonfly.png"
scn.render.filepath = os.path.join(OUT, name)
bpy.ops.render.render(write_still=True)
print("WROTE", scn.render.filepath)
