# python flatten.py <tag> : puts <tag>_*.png (transparent EEVEE renders) on a plain light background
import sys, os, glob
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
for f in glob.glob(os.path.join(D, sys.argv[1] + "_*.png")):
    im = Image.open(f).convert("RGBA")
    bg = Image.new("RGBA", im.size, (199, 214, 235, 255))
    Image.alpha_composite(bg, im).convert("RGB").save(f)
