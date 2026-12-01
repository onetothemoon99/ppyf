# Poster render of one GLB: EEVEE, transparent bg. args: glb out yawdeg
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
glb, out, yaw = a[0], a[1], float(a[2]) if len(a) > 2 else 35.0
for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.import_scene.gltf(filepath=glb)
COLS = {'Snow': (246, 250, 255), 'SnowShade': (222, 234, 246), 'Coal': (44, 40, 48), 'Carrot': (242, 134, 46), 'Red': (214, 44, 56), 'RedDark': (160, 28, 40), 'Gold': (240, 190, 66), 'Green': (44, 150, 88), 'Twig': (120, 80, 52), 'Blue': (86, 160, 232), 'BlueDark': (52, 98, 170), 'White': (255, 255, 255), 'Penguin': (40, 46, 62), 'Belly': (250, 248, 240), 'Beak': (255, 170, 60), 'Wood': (176, 112, 66), 'Deer': (204, 138, 86), 'DeerDark': (92, 56, 38), 'Cream': (250, 236, 214), 'Antler': (236, 214, 178), 'Nose': (240, 30, 40), 'Pink': (250, 156, 172), 'Eye': (40, 24, 20), 'GoldDark': (176, 124, 36), 'Tongue': (240, 110, 120), 'Shine': (255, 255, 255), 'Ref': (150, 150, 160), 'Brick': (176, 82, 64), 'BrickDark': (130, 58, 48), 'Stone': (214, 204, 190), 'WoodDark': (96, 62, 40), 'Fire': (255, 150, 50), 'Glow': (255, 226, 120), 'Cocoa': (110, 66, 44), 'Mug': (246, 240, 230), 'Rug': (196, 56, 64), 'Star': (255, 210, 70), 'Plaid': (60, 130, 90), 'Velvet': (150, 26, 44), 'Sack': (176, 124, 82)}
def _lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
for o in bpy.context.scene.objects:
    if o.type != 'MESH': continue
    key = o.name.split("__")[-1].split(".")[0]
    for sl in o.material_slots:
        m = sl.material
        if not m: continue
        k2 = m.name.split(".")[0]
        k = k2 if k2 in COLS else key
        if k not in COLS: continue
        nm = bpy.data.materials.new(k); nm.use_nodes = True
        b = next(n for n in nm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = tuple(_lin(v) for v in COLS[k]) + (1.0,)
        sl.material = nm
TW = {"Nose": 1.2, "Fire": 6.0, "Glow": 3.0, "Star": 1.2}
for m in bpy.data.materials:
    if not m.use_nodes: continue
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not b: continue
    k = m.name.split(".")[0]
    b.inputs["Roughness"].default_value = 0.5
    if k in TW:
        b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
        b.inputs["Emission Strength"].default_value = TW[k]
    if k in ("Gold", "Star"):
        b.inputs["Metallic"].default_value = 0.7; b.inputs["Roughness"].default_value = 0.3
pts = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type == 'MESH' for c in o.bound_box]
lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
mid = (lo + hi) / 2; size = (hi - lo).length
scn = bpy.context.scene
d = Vector((math.sin(math.radians(yaw)), -math.cos(math.radians(yaw)), 0.42)).normalized()
for name, off, e, col in (("Key", (-0.6, -1, 0.9), 1400, (1, .95, .88)), ("Rim", (1, 1, .6), 700, (.8, .9, 1)), ("Fill", (1, -1, -.1), 500, (1, .9, .8))):
    L = bpy.data.lights.new(name, 'AREA'); L.energy = e * (size / 6) ** 2; L.size = size; L.color = col
    lo_ = bpy.data.objects.new(name, L); lo_.location = mid + Vector(off).normalized() * size * 1.4
    lo_.rotation_euler = (mid - lo_.location).to_track_quat('-Z', 'Y').to_euler(); scn.collection.objects.link(lo_)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); cam.data.type = 'ORTHO'; cam.data.ortho_scale = size * 0.95
cam.location = mid + d * size * 3; cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.clip_end = size * 10; scn.collection.objects.link(cam); scn.camera = cam
w = bpy.data.worlds.new("W"); scn.world = w; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs["Color"].default_value = (0.6, 0.65, 0.75, 1); bg.inputs["Strength"].default_value = 0.6
eng = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scn.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in eng), "CYCLES")
try:
    scn.view_settings.view_transform = 'AgX'; scn.view_settings.look = 'AgX - Punchy'
except Exception: pass
scn.render.resolution_x = scn.render.resolution_y = 1400
scn.render.film_transparent = True; scn.render.image_settings.color_mode = 'RGBA'
scn.render.filepath = out; bpy.ops.render.render(write_still=True); print("WROTE", out)
