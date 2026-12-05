# c6r = c6 mesh turned 180 deg about the vertical axis (so the bow faces +Roblox-Z = behind the character in the Accessory Fitting Tool)
import bpy, math, mathutils, os
import sys
d = r"E:/work/ppyf/ugc/XmasWings4"
TAG = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "c6"
bpy.ops.wm.open_mainfile(filepath=os.path.join(d, "XmasReindeerAntlers_" + TAG + ".blend"))
ob = bpy.data.objects["XmasReindeerAntlers"]
ob.data.transform(mathutils.Matrix.Rotation(math.pi, 4, 'Z'))
ob.data.update()
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, "XmasReindeerAntlers_" + TAG + "r.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(d, "XmasReindeerAntlers_" + TAG + "r.glb"), export_format='GLB', use_selection=True)
print("TRIS", sum(len(p.vertices)-2 for p in ob.data.polygons))
