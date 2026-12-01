# Product icon for the Phoenix rod v2 look (curved rod + feather lure), 512x512 PNG. 2026-12-01 (v1 = render_icon.py)
# Run: blender.exe -b --factory-startup -P render_icon_v2.py -- <outdir> [gift]   (reads v2/PhoenixRod.glb, v2/PhoenixBobber.glb)
#   gift = also put a red gift box with a gold ribbon in the corner (for the "send to a friend" product)
import bpy, math, sys, os
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0] if args else os.path.dirname(os.path.abspath(__file__))
GIFT = "gift" in args
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v2")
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

# glow / metal tweaks on the imported materials (names come from the build script)
TWEAK = {"Flame": dict(emit=6.0), "Glow": dict(emit=5.0), "FeatherYellow": dict(emit=0.2), "FeatherOrange": dict(emit=0.08),   # lower glow keeps the orange/red rich (round 3)
         "Gold": dict(metal=0.85, rough=0.3), "GoldDark": dict(metal=0.85, rough=0.35), "GoldLight": dict(metal=0.7, rough=0.3),
         "PoleRed": dict(rough=0.2, emit=0.6), "Ruby": dict(rough=0.1, emit=0.8), "FeatherRed": dict(emit=0.6),
         "Eye": dict(rough=0.2), "White": dict(rough=0.5)}   # PoleRed / Ruby / FeatherRed emit: Neon in Studio (round 8)

rod, rod_objs = imp("PhoenixRod.glb")
bob, bob_objs = imp("PhoenixBobber.glb")
for o in rod_objs + bob_objs:
    for slot in o.material_slots:
        m = slot.material
        if not m or not m.use_nodes:
            continue
        key = m.name.split(".")[0]
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        t = TWEAK.get(key)
        if b and t:
            if "emit" in t:
                b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
                b.inputs["Emission Strength"].default_value = t["emit"]
            if "metal" in t:
                b.inputs["Metallic"].default_value = t["metal"]
            if "rough" in t:
                b.inputs["Roughness"].default_value = t["rough"]

# rod diagonal: tip top-right, handle bottom-left; camera looks along +Y (from -Y).
# v2 rod bends toward its -Y: spin it 90° about its own axis first so the curve (and the reel face) shows to the camera.
rod.rotation_mode = 'ZYX'
rod.rotation_euler = (0, math.radians(40), math.radians(90))   # round 3: side view like the ref (bird in profile facing left, reel lower-right)
bob.scale = (2.4, 2.4, 2.4)
bob.rotation_euler = (0, 0, math.radians(20))
bpy.context.view_layer.update()
def wbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type == 'MESH' for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi
lo, hi = wbox(rod_objs)
rod.location += Vector((-0.35, 0, 0.15)) - (lo + hi) / 2           # rod centred a bit left
bpy.context.view_layer.update()
lo, hi = wbox(bob_objs)
bob.location += Vector((2.45, -0.5, -2.15)) - (lo + hi) / 2         # lure bottom-right
bpy.context.view_layer.update()
print("ROD_BOX", wbox(rod_objs))

# background: radial warm glow on a plane behind
bg = bpy.data.meshes.new("BG")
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
mapping.inputs["Scale"].default_value = (0.16, 0.16, 0.16)
mapping.inputs["Location"].default_value = (0, 0, 0)
nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
nt.links.new(mapping.outputs["Vector"], grad.inputs["Vector"])
nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
ramp.color_ramp.elements[0].color = (lin(40), lin(8), lin(30), 1)
ramp.color_ramp.elements[1].color = (lin(255), lin(150), lin(50), 1)
ramp.color_ramp.elements[1].position = 0.92
mid = ramp.color_ramp.elements.new(0.55)
mid.color = (lin(150), lin(30), lin(30), 1)
nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
em.inputs["Strength"].default_value = 1.0
nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
plane.data.materials.append(m)

# sparks: small glowing spheres scattered
import random
random.seed(7)
POSTER = "poster" in args   # poster = 1600 px, transparent background, no sparks (art/poster/rods/Phoenix.png)
spark = mat("Spark", (255, 170, 60), emit=4.0)
for i in range(0 if POSTER else 22):
    x, z = random.uniform(-3.8, 3.8), random.uniform(-3.8, 3.8)
    if abs(x - z * 0.9) < 0.6:  # keep off the rod line
        continue
    r = random.uniform(0.02, 0.05)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, 2.5, z), segments=8, ring_count=6)
    bpy.context.active_object.data.materials.append(spark)

if GIFT:
    red = mat("GiftRed", (220, 40, 50), rough=0.4)
    gold = mat("GiftGold", (250, 200, 70), rough=0.25, metal=0.8)
    c = Vector((-2.2, -0.6, 2.0))   # v2: lower than v1 because the camera is zoomed in (ortho 7.3)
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

# lights + camera
scn = bpy.context.scene
for name, loc, energy, col in (("Key", (-3, -6, 5), 1600, (1, 0.92, 0.8)), ("Rim", (4, 3, 3), 600, (1, 0.6, 0.3)), ("Fill", (3, -6, -2), 600, (1, 0.85, 0.7))):
    L = bpy.data.lights.new(name, 'AREA')
    L.energy, L.size, L.color = energy, 4, col
    lo = bpy.data.objects.new(name, L)
    lo.location = loc
    lo.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    scn.collection.objects.link(lo)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 7.3
cam.location = (0, -12, 0)
cam.rotation_euler = (math.radians(90), 0, 0)
scn.collection.objects.link(cam)
scn.camera = cam
if "bird" in args or "beak" in args or "tip" in args or "crest" in args or "chest" in args or "reel" in args:   # review close-ups (round 3/4; crest = round 6c)
    c = rod.matrix_world @ (Vector((0, 0.56, 1.66)) if "beak" in args else Vector((0, 0.3, 1.95)) if "crest" in args else Vector((0, 0.15, 1.35)) if "chest" in args else Vector((0, -0.36, 1.1)) if "reel" in args else Vector((0, -0.3, 5.55)) if "tip" in args else Vector((0, 0.05, 1.3)))
    cam.location = (c.x, -12, c.z)
    cam.data.ortho_scale = 0.7 if "beak" in args else 1.1 if "crest" in args else 1.2 if "chest" in args else 0.9 if "reel" in args else 1.7 if "tip" in args else 2.8
    for o in bob_objs:
        o.hide_render = True

engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scn.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), "CYCLES")
print("ENGINE", scn.render.engine)
try:
    scn.eevee.use_bloom = True
except Exception:
    pass
try:
    scn.view_settings.view_transform = 'AgX'
    scn.view_settings.look = 'AgX - Punchy'
except Exception:
    try:
        scn.view_settings.view_transform = 'Filmic'
    except Exception:
        pass
if "std" in args:   # round 6b: review in Standard colour (closer to Roblox; AgX turns orange into peach)
    for m in bpy.data.materials:
        if m.name.split(".")[0] == "Glow" and m.use_nodes:
            bn = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bn:
                bn.inputs["Emission Strength"].default_value = 1.2   # round 6e
    scn.view_settings.view_transform = 'Standard'
    scn.view_settings.look = 'None'
scn.render.resolution_x = scn.render.resolution_y = 1600 if POSTER else (1024 if "big" in args else 512)   # big = review render
if POSTER:
    plane.hide_render = True
    scn.render.film_transparent = True
    scn.render.image_settings.color_mode = "RGBA"
scn.render.film_transparent = POSTER
scn.render.image_settings.file_format = 'PNG'
scn.render.filepath = os.path.join(OUT, "poster_Phoenix.png" if POSTER else "review_beak.png" if "beak" in args else "review_crest.png" if "crest" in args else "review_chest.png" if "chest" in args else "review_reel.png" if "reel" in args else "review_tip.png" if "tip" in args else "review_bird.png" if "bird" in args else ("icon_PhoenixRod_gift.png" if GIFT else "icon_PhoenixRod.png"))
bpy.ops.render.render(write_still=True)
print("WROTE", scn.render.filepath)
