# python compare.py <tag>  -> <tag>_compare.png : ref views (top row) vs renders (bottom row)
import sys, os
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
tag = sys.argv[1]
ref = Image.open(os.path.join(D, "ref.png")).convert("RGB")
crops = {"front": (0, 20, 600, 420), "back": (600, 30, 1140, 420), "side": (1180, 20, 1536, 420),
         "threequarter": (90, 500, 720, 930), "top": (740, 620, 1520, 880)}
W, H = 420, 300
sheet = Image.new("RGB", (W * 5, H * 2), (40, 40, 44))
for i, k in enumerate(crops):
    a = ref.crop(crops[k]); a.thumbnail((W, H)); sheet.paste(a, (i * W, 0))
    b = Image.open(os.path.join(D, f"{tag}_{k}.png")).convert("RGB"); b.thumbnail((W, H)); sheet.paste(b, (i * W, H))
sheet.save(os.path.join(D, f"{tag}_compare.png"))
