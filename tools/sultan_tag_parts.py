"""Split the cut-out reference tags into parts for Roblox (2026-12-08).
In:  art/sultan_tags/ref_cut/<style>_full.png  (from sultan_tag_cutout.py)
Out: art/sultan_tags/ref_cut/<style>_head.png   SULTAN header (+ the plate behind the name, sample name erased)
     art/sultan_tags/ref_cut/<style>_title.png  status frame with the sample text erased (9-slice in game)
Boxes are in the coordinates of the content bbox (alpha > 40) of each _full.png.
Run: python tools/sultan_tag_parts.py [preview]
"""
import os, sys
from PIL import Image, ImageFilter

D = os.path.join(os.path.dirname(__file__), '..', 'art', 'sultan_tags', 'ref_cut')
# head_bottom: last row of the header plate · name: sample name box to erase (None = name is below the plate)
# title: crop box of the status frame · text: sample text box to erase inside the frame
STYLES = {
    'gold': dict(head_bottom=141, name=None, title=(30, 195, 395, 247), text=(78, 201, 346, 241), rowfix=True),
    'cat': dict(head_bottom=150, name=None, title=(12, 190, 334, 238), text=(74, 196, 276, 232)),
    'neon': dict(head_bottom=172, name=(125, 128, 375, 172), title=(80, 170, 392, 224), text=(146, 176, 356, 218)),
    'star': dict(head_bottom=180, name=(105, 136, 355, 180), title=(60, 178, 362, 227), text=(114, 184, 312, 222)),
    'ink': dict(head_bottom=188, name=(118, 138, 388, 186), title=(90, 186, 392, 235), text=(110, 190, 370, 232), solid=(16, 20, 24, 235)),
}


def erase(img, box, solid=None, rowfix=False):
    """Fill a box by blending, per row, the pixels just left of the box into the ones just right
    (frames and plates run sideways, so a row fill keeps their bands; a column fill left streaks).
    Edge colours are an average of 3 px to hide noise."""
    x0, y0, x1, y1 = box
    px = img.load()
    w = x1 - x0

    def avg(xs, y):
        cs = [px[min(img.width - 1, max(0, x)), y] for x in xs]
        return tuple(sum(c[i] for c in cs) // len(cs) for i in range(4))
    if solid:  # rough brush strips (ink) have no clean band to blend: one flat colour, alpha kept
        for y in range(y0, y1):
            for x in range(x0, x1):
                px[x, y] = solid
        return
    for y in range(y0, y1):
        left = avg((x0 - 3, x0 - 2, x0 - 1), y)
        right = avg((x1, x1 + 1, x1 + 2), y)
        for x in range(x0, x1):
            t = (x - x0 + 1) / (w + 1)
            px[x, y] = tuple(int(left[i] + (right[i] - left[i]) * t) for i in range(4))
    # rows much brighter than their neighbours = an ornament arm dragged in from the edge:
    # rebuild them from the clean rows above and below
    if not rowfix:
        lum = []
    else:
        lum = [sum(sum(px[x, y][:3]) for x in range(x0, x1)) / (3 * w) for y in range(y0, y1)]
    bad = [False] * len(lum)
    for i, v in enumerate(lum):
        near = sorted(lum[max(0, i - 14):i + 15])
        bad[i] = v - near[len(near) // 2] > 8
    for i in range(len(lum)):
        if not bad[i]:
            continue
        a = i
        while a >= 0 and bad[a]:
            a -= 1
        b = i
        while b < len(lum) and bad[b]:
            b += 1
        a, b = max(a, 0), min(b, len(lum) - 1)
        t = (i - a) / max(1, b - a)
        for x in range(x0, x1):
            ca, cb = px[x, y0 + a], px[x, y0 + b]
            px[x, y0 + i] = tuple(int(ca[k] + (cb[k] - ca[k]) * t) for k in range(4))
    # thin lines dragged in from the edges (e.g. the long arms of the gold sparkles): median removes them
    inner = img.crop(box).filter(ImageFilter.MedianFilter(7))
    img.paste(inner, box[:2])


def ink_strip(ref):
    """The ink status line in the reference is text on a rough dark brush stroke with small yellow marks;
    erasing the text leaves streaks, so draw that stroke fresh at the same size."""
    import random
    from PIL import ImageDraw
    random.seed(11)
    W, H = ref.size
    S = 4
    img = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    top = [(x, 7 + random.randint(-3, 3)) for x in range(14, W - 10, 12)]
    bot = [(x, H - 7 + random.randint(-3, 3)) for x in range(W - 14, 10, -12)]
    pts = [(2, H * 0.62)] + top + [(W - 2, H * 0.38)] + bot
    d.polygon([(x * S, y * S) for x, y in pts], fill=(16, 20, 24, 240))
    for _ in range(10):  # dry-brush hairs past the ends
        y = random.randint(8, H - 8)
        d.line([(random.randint(0, 12) * S, y * S), (random.randint(24, 40) * S, (y + random.randint(-3, 3)) * S)], fill=(16, 20, 24, 200), width=2 * S)
        y = random.randint(8, H - 8)
        d.line([((W - random.randint(24, 40)) * S, y * S), ((W - random.randint(0, 12)) * S, (y + random.randint(-3, 3)) * S)], fill=(16, 20, 24, 200), width=2 * S)
    yel = (255, 214, 40, 255)
    d.line([(16 * S, (H - 12) * S), (40 * S, (H - 18) * S)], fill=yel, width=3 * S)
    d.line([((W - 40) * S, 14 * S), ((W - 14) * S, 8 * S)], fill=yel, width=3 * S)
    return img.resize((W, H), Image.LANCZOS)


for name, s in STYLES.items():
    full = Image.open(os.path.join(D, name + '_full.png')).convert('RGBA')
    bbox = full.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox()
    full = full.crop(bbox)
    work = full.copy()
    if s['name']:
        erase(work, s['name'])
    head = work.crop((0, 0, work.width, s['head_bottom']))
    head = head.crop(head.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox())
    head.save(os.path.join(D, name + '_head.png'))
    title = full.copy()
    if s.get('solid'):
        title = ink_strip(full.crop(s['title']))
    else:
        erase(title, s['text'], None, s.get('rowfix', False))
        title = title.crop(s['title'])
    title.save(os.path.join(D, name + '_title.png'))
    print(name, 'head', head.size, 'title', title.size)

if len(sys.argv) > 1:
    out = os.environ.get('PREVIEW', 'preview.png')
    parts = []
    for name in STYLES:
        parts.append(Image.open(os.path.join(D, name + '_head.png')))
        parts.append(Image.open(os.path.join(D, name + '_title.png')))
    W = max(p.width for p in parts) + 20
    H = sum(p.height + 8 for p in parts) + 8
    sheet = Image.new('RGBA', (W, H), (40, 140, 60, 255))
    y = 8
    for p in parts:
        sheet.alpha_composite(p, (10, y))
        y += p.height + 8
    sheet.save(out)
