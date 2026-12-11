# Make otter_peek_v5.png: right paw = left paw mirrored (2026-12-11, user: the right paw looked off).
# 1) clear the old right paw below the frame line (rows >= 108, x >= 200)
# 2) take the left paw + arm stub (x 0-118, y 80-159), drop the face above a slanted line, mirror it,
#    and lay it on the right side at the mirrored spot (x = 368 - 1 - x).
# Run:  python -I tools/mirror_paw.py   (from art/ui_otter)  -> png/otter_peek_v5.png
from PIL import Image, ImageOps

im = Image.open("png/otter_peek.png").convert("RGBA")
W, H = im.size  # 368 x 160
px = im.load()

# 1) old right paw (below the frame line nothing else is there)
for y in range(108, H):
    for x in range(200, W):
        px[x, y] = (0, 0, 0, 0)

# 2) left paw piece: above the frame line keep only brown/dark pixels (the arm), face pixels are dropped
X0, Y0, X1 = 0, 80, 119
piece = im.crop((X0, Y0, X1, H))
pp = piece.load()
for y in range(piece.height):
    for x in range(piece.width):
        gx, gy = x + X0, y + Y0
        pass
# above the frame line, right of x78: keep only the brown arm + its dark outline (drop the cream/pink face behind it);
# each row keeps the span between its first and last brown pixel, so the light highlight on the arm stays
orig = piece.copy().load()
for y in range(piece.height):
    gy = y + Y0
    if gy >= 108:
        continue
    brown = [x for x in range(79 - X0, piece.width)
             if orig[x, y][3] > 128 and sum(orig[x, y][:3]) / 3 <= 170 and gy >= 82 + (x + X0 - 78) * 6 / 40]
    lo, hi = (min(brown), max(brown)) if brown else (piece.width, -1)
    for x in range(79 - X0, piece.width):
        if not (lo <= x <= hi):
            pp[x, y] = (0, 0, 0, 0)
mirrored = ImageOps.mirror(piece)
im.alpha_composite(mirrored, (W - X1, Y0))
im.save("png/otter_peek_v5.png")
print("saved", im.size)
