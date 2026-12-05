# python sheet.py <tag> : flattens <tag>_[1-5]*.png on the light background and joins them into <tag>_sheet.png
import sys, os, glob
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
fs = sorted(glob.glob(os.path.join(D, sys.argv[1] + "_[1-5]*.png")))
ims = []
for f in fs:
    im = Image.open(f).convert("RGBA")
    bg = Image.new("RGBA", im.size, (214, 226, 240, 255))
    ims.append(Image.alpha_composite(bg, im).convert("RGB"))
W = sum(i.width for i in ims); H = max(i.height for i in ims)
out = Image.new("RGB", (W, H), (214, 226, 240)); x = 0
for i in ims:
    out.paste(i, (x, 0)); x += i.width
out.save(os.path.join(D, sys.argv[1] + "_sheet.png"))
print("sheet", out.size, [os.path.basename(f) for f in fs])
