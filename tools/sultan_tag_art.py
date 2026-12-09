"""Draw the decoration PNGs for the 5 Sultan name tag styles (2026-12-08).
Output: art/sultan_tags/*.png (transparent). White parts are tinted in Roblox with ImageColor3.
Run: python tools/sultan_tag_art.py
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'art', 'sultan_tags')
os.makedirs(OUT, exist_ok=True)
SS = 4  # supersample


def canvas(w, h):
    return Image.new('RGBA', (w * SS, h * SS), (0, 0, 0, 0))


def save(img, name, w, h):
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, name))
    print('saved', name, img.size)


def glow(img, radius, strength=1.0):
    g = img.filter(ImageFilter.GaussianBlur(radius * SS))
    if strength != 1.0:
        a = g.getchannel('A').point(lambda v: min(255, int(v * strength)))
        g.putalpha(a)
    out = Image.alpha_composite(g, img)
    return out


def star_points(cx, cy, r_out, r_in, n=4, rot=-90):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in
        a = math.radians(rot + i * 180 / n)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


# 1) crown (white, light grey shading; tinted gold / cyan / yellow in game)
def crown():
    W, H = 256, 160
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    s = SS
    base_y = 128 * s
    pts = [(28 * s, base_y), (20 * s, 48 * s), (78 * s, 92 * s), (128 * s, 22 * s), (178 * s, 92 * s),
           (236 * s, 48 * s), (228 * s, base_y)]
    d.polygon(pts, fill=(255, 255, 255, 255))
    d.line(pts + [pts[0]], fill=(150, 150, 150, 255), width=5 * s, joint='curve')
    d.rounded_rectangle((26 * s, 120 * s, 230 * s, 148 * s), radius=8 * s, fill=(235, 235, 235, 255), outline=(150, 150, 150, 255), width=5 * s)
    for x, y, r in ((20, 44, 11), (128, 18, 13), (236, 44, 11)):
        d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=(255, 255, 255, 255), outline=(150, 150, 150, 255), width=4 * s)
    for x in (78, 128, 178):
        d.ellipse(((x - 9) * s, 125 * s, (x + 9) * s, 143 * s), fill=(170, 170, 170, 255))
    d.polygon([(118 * s, 98 * s), (128 * s, 80 * s), (138 * s, 98 * s), (128 * s, 116 * s)], fill=(175, 175, 175, 255))
    save(img, 'crown.png', W, H)


# 2) 4-point sparkle (white with soft glow)
def sparkle():
    W = H = 128
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    s = SS
    d.polygon(star_points(64 * s, 64 * s, 60 * s, 12 * s), fill=(255, 255, 255, 255))
    save(glow(img, 4, 1.6), 'sparkle.png', W, H)


# 3) cute cat head + paws (coloured)
def cat():
    W, H = 360, 170
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    s = SS
    white, line, pink = (255, 255, 255, 255), (150, 120, 220, 255), (255, 170, 205, 255)
    # ears
    for sx in (-1, 1):
        cx = 180 + sx * 62
        ear = [((cx - 36 * sx) * s, 96 * s), ((cx + 8 * sx) * s, 12 * s), ((cx + 40 * sx) * s, 92 * s)]
        d.polygon(ear, fill=white, outline=line, width=5 * s)
        inner = [((cx - 18 * sx) * s, 86 * s), ((cx + 8 * sx) * s, 36 * s), ((cx + 26 * sx) * s, 86 * s)]
        d.polygon(inner, fill=pink)
    # head
    d.ellipse((92 * s, 46 * s, 268 * s, 168 * s), fill=white, outline=line, width=5 * s)
    # happy closed eyes ^ ^
    for ex in (146, 214):
        d.arc(((ex - 16) * s, 92 * s, (ex + 16) * s, 120 * s), 200, 340, fill=(90, 70, 140, 255), width=6 * s)
    # mouth  w
    d.arc((164 * s, 118 * s, 182 * s, 136 * s), 0, 180, fill=(90, 70, 140, 255), width=4 * s)
    d.arc((178 * s, 118 * s, 196 * s, 136 * s), 0, 180, fill=(90, 70, 140, 255), width=4 * s)
    # cheeks
    for cx in (124, 236):
        d.ellipse(((cx - 14) * s, 122 * s, (cx + 14) * s, 138 * s), fill=(255, 175, 205, 200))
    # paws at the sides
    for px in (40, 320):
        d.ellipse(((px - 30) * s, 96 * s, (px + 30) * s, 156 * s), fill=white, outline=line, width=5 * s)
        d.ellipse(((px - 12) * s, 122 * s, (px + 12) * s, 146 * s), fill=pink)
        for i, (dx, dy) in enumerate(((-17, 108), (0, 102), (17, 108))):
            d.ellipse(((px + dx - 7) * s, (dy - 6) * s, (px + dx + 7) * s, (dy + 8) * s), fill=pink)
    # little hearts
    for hx, hy in ((76, 40), (284, 40)):
        d.ellipse(((hx - 10) * s, (hy - 8) * s, hx * s, (hy + 2) * s), fill=(255, 140, 190, 255))
        d.ellipse((hx * s, (hy - 8) * s, (hx + 10) * s, (hy + 2) * s), fill=(255, 140, 190, 255))
        d.polygon([((hx - 10) * s, (hy - 2) * s), ((hx + 10) * s, (hy - 2) * s), (hx * s, (hy + 12) * s)], fill=(255, 140, 190, 255))
    save(glow(img, 3, 0.8), 'cat.png', W, H)


# 4) orbit ring with a big star (white; tinted lavender in game)
def orbit():
    W, H = 420, 170
    img = canvas(W, H)
    s = SS
    ring = canvas(W, H)
    rd = ImageDraw.Draw(ring)
    rd.ellipse((14 * s, 60 * s, 406 * s, 150 * s), outline=(255, 255, 255, 255), width=4 * s)
    # fade the top-back part of the ring (behind the word)
    mask = Image.new('L', ring.size, 255)
    md = ImageDraw.Draw(mask)
    md.rectangle((60 * s, 0, 360 * s, 104 * s), fill=40)
    ring.putalpha(Image.composite(ring.getchannel('A'), Image.new('L', ring.size, 0), mask))
    img = Image.alpha_composite(img, ring)
    d = ImageDraw.Draw(img)
    d.polygon(star_points(210 * s, 34 * s, 32 * s, 13 * s, n=5), fill=(255, 255, 255, 255))
    for x, y, r in ((40, 60, 12), (380, 64, 12), (330, 24, 8), (96, 26, 7)):
        d.polygon(star_points(x * s, y * s, r * s, r * 0.22 * s), fill=(255, 255, 255, 255))
    save(glow(img, 4, 1.5), 'orbit.png', W, H)


# 5) neon slanted frame (cyan outline + dark blue fill)
def neon():
    W, H = 420, 120
    img = canvas(W, H)
    s = SS
    pts = [(40 * s, 14 * s), (406 * s, 14 * s), (380 * s, 106 * s), (14 * s, 106 * s)]
    fill = canvas(W, H)
    fd = ImageDraw.Draw(fill)
    fd.polygon(pts, fill=(10, 30, 90, 225))
    img = Image.alpha_composite(img, fill)
    line = canvas(W, H)
    ld = ImageDraw.Draw(line)
    ld.line(pts + [pts[0]], fill=(90, 220, 255, 255), width=5 * s, joint='curve')
    ld.line([(54 * s, 24 * s), (180 * s, 24 * s)], fill=(200, 245, 255, 255), width=3 * s)
    ld.line([(240 * s, 96 * s), (366 * s, 96 * s)], fill=(200, 245, 255, 255), width=3 * s)
    for i in range(3):  # speed stripes on the sides
        y = (44 + i * 14) * s
        ld.line([(2 * s + i * 6 * s, y), (24 * s + i * 6 * s, y)], fill=(90, 220, 255, 255), width=3 * s)
        ld.line([(W * s - 26 * s - i * 6 * s, y), (W * s - 4 * s - i * 6 * s, y)], fill=(90, 220, 255, 255), width=3 * s)
    line = glow(line, 5, 1.8)
    img = Image.alpha_composite(img, line)
    save(img, 'neon.png', W, H)


# 6) black ink brush slab with yellow lightning
def ink():
    import random
    random.seed(7)
    W, H = 440, 130
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    s = SS
    # rough brush body
    top = [(30 + x, 22 + random.randint(-8, 8)) for x in range(0, 380, 20)]
    bot = [(400 - x, 108 + random.randint(-8, 8)) for x in range(0, 380, 20)]
    pts = [(10, 70)] + top + [(430, 54)] + bot
    d.polygon([(x * s, y * s) for x, y in pts], fill=(18, 18, 22, 245))
    # dry-brush streaks
    for i in range(14):
        y = random.randint(18, 112)
        x0 = random.randint(0, 60)
        x1 = random.randint(380, 440)
        d.line([(x0 * s, y * s), (x1 * s, (y + random.randint(-6, 6)) * s)], fill=(18, 18, 22, 200), width=random.randint(2, 5) * s)
    bolt_col = (255, 214, 40, 255)

    def bolt(x, y, k):
        p = [(0, 0), (22, 0), (12, 18), (28, 18), (-4, 52), (6, 26), (-8, 26)]
        d.polygon([((x + px * k) * s, (y + py * k) * s) for px, py in p], fill=bolt_col)
    bolt(14, 2, 1.0)
    bolt(400, 60, 0.9)
    bolt(380, 0, 0.6)
    # yellow slashes
    d.line([(0, 100 * s), (70 * s, 86 * s)], fill=bolt_col, width=4 * s)
    d.line([(360 * s, 40 * s), (440 * s, 26 * s)], fill=bolt_col, width=4 * s)
    save(glow(img, 3, 0.7), 'ink.png', W, H)


crown(); sparkle(); cat(); orbit(); neon(); ink()
