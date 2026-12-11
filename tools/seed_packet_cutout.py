"""Cut the 14 seed packets + 14 crop icons out of the user's reference sheet (2026-12-11).
The sheet (art/seed_packets/source.webp, 1536x1024) already has a transparent background;
only the red frame lines around rows 1 and 3 must be removed.
Run (Smart App Control blocks a plain venv):
  uv run --no-project --python 3.12 --with numpy --with scipy --with pillow python tools/seed_packet_cutout.py
Output: art/seed_packets/packet_<Crop>.png and fruit_<Crop>.png (512x512, centred, transparent)
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, '..', 'art', 'seed_packets')
ROW1 = ['Wheat', 'Corn', 'Strawberry', 'WitchBerry', 'Potato', 'Onion', 'Cucumber']
ROW3 = ['Pineapple', 'Eggplant', 'Watermelon', 'Pumpkin', 'Carrot', 'Sunflower', 'Chili']
# y bands between frame lines (row1 packets, row2 fruit, row3 packets, row4 fruit)
BANDS = [('packet', ROW1, 12, 273), ('fruit', ROW1, 285, 477), ('packet', ROW3, 489, 726), ('fruit', ROW3, 741, 1024)]
SIZE = 512
PAD = 0.06

src = np.array(Image.open(os.path.join(DIR, 'source.webp')).convert('RGBA'))
a = src[:, :, 3].copy()
# frame lines (measured): rows 0-10, 274-283, 478-487, 727-736, and ~11 px at both sides
for y0, y1 in [(0, 12), (273, 285), (477, 489), (726, 741)]:
    a[y0:y1, :] = 0
op = a > 24
side = [x for x in range(1536) if op[:, x].sum() > 990]
print('side columns', side[:3], side[-3:])
a[:, :22] = 0
a[:, 1508:] = 0

for kind, names, y0, y1 in BANDS:
    band = a[y0:y1] > 24
    lab, n = ndimage.label(band)
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(band, lab, range(1, n + 1))
    cols = [[] for _ in names]
    for i, sl in enumerate(objs):
        if sizes[i] < 120:
            continue
        cx = (sl[1].start + sl[1].stop) / 2
        col = min(int(cx / (1536 / 7)), 6)
        cols[col].append(i + 1)
    for name, ids in zip(names, cols):
        keep = np.isin(lab, ids)
        ys, xs = np.nonzero(keep)
        bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        cell = src[y0 + by0:y0 + by1, bx0:bx1].copy()
        alpha = a[y0 + by0:y0 + by1, bx0:bx1].copy()
        # keep soft edges: grow the kept mask by 2 px
        grown = ndimage.binary_dilation(keep[by0:by1, bx0:bx1], iterations=2)
        alpha[~grown] = 0
        cell[:, :, 3] = alpha
        img = Image.fromarray(cell)
        w, h = img.size
        side = int(max(w, h) * (1 + 2 * PAD))
        canvas = Image.new('RGBA', (side, side), (0, 0, 0, 0))
        canvas.paste(img, ((side - w) // 2, (side - h) // 2))
        canvas = canvas.resize((SIZE, SIZE), Image.LANCZOS)
        canvas.save(os.path.join(DIR, f'{kind}_{name}.png'))
        print(kind, name, (w, h), 'parts', len(ids))

# contact sheet for checking
files = [f'{k}_{n}.png' for k in ('packet', 'fruit') for n in ROW1 + ROW3]
sheet = Image.new('RGBA', (14 * 128, 2 * 128), (60, 60, 70, 255))
for i, f in enumerate(files):
    im = Image.open(os.path.join(DIR, f)).resize((128, 128))
    sheet.alpha_composite(im, ((i % 14) * 128, (i // 14) * 128))
sheet.save(os.path.join(DIR, 'preview.png'))
