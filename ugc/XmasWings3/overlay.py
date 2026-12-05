# python overlay.py <tag> : blends <tag>_overlay.png (render aligned to ref.png pixels) over ref.png -> <tag>_vs_ref.png
import sys, os
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
ref = Image.open(os.path.join(D, "ref.png")).convert("RGBA")
r = Image.open(os.path.join(D, sys.argv[1] + "_overlay.png")).convert("RGBA").resize(ref.size)
a = r.split()[3].point(lambda v: v * 0.55)
r.putalpha(a)
out = Image.alpha_composite(ref, r).convert("RGB")
side = Image.new("RGB", (ref.width * 2, ref.height))
side.paste(out, (0, 0)); side.paste(ref.convert("RGB"), (ref.width, 0))
side.save(os.path.join(D, sys.argv[1] + "_vs_ref.png"))
os.remove(os.path.join(D, sys.argv[1] + "_overlay.png"))
