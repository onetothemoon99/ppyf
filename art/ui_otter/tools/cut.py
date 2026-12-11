# Cut UI pieces out of the otter-theme reference picture (art/ui_otter/ref.webp).
# Background removal = "magic wand" flood fill from the crop border with a LOCAL tolerance:
# a step to a neighbour is allowed when the colours differ by less than TOL, so soft gradients
# (sky, cream cards) are eaten but the dark cartoon outlines stop it.
# Then only big connected pieces are kept (drops sparkles / specks).
# Run:  python -I tools/cut.py   (from art/ui_otter)  -> png/<name>.png
import sys
from collections import deque
from PIL import Image

SRC = "ref.webp"
OUT = "png/"

# name: (left, top, right, bottom, tol, min_piece)
PIECES = {
    # menu icons (on cream cards)
    "icon_sound":    (606, 293, 680, 363, 14, 60),
    "icon_servers":  (606, 362, 680, 432, 14, 60),
    "icon_badges":   (606, 430, 680, 504, 14, 60),
    "icon_graphics": (606, 500, 680, 572, 14, 60),
    "icon_photo":    (604, 572, 682, 640, 14, 60),
    "icon_dance":    (606, 640, 680, 708, 14, 60),
    "icon_warp":     (895, 293, 968, 363, 14, 60),
    "icon_fishbook": (895, 364, 970, 432, 14, 60),
    "icon_vip":      (895, 434, 970, 504, 14, 60),
    "icon_time":     (895, 504, 970, 574, 14, 60),
    "icon_redeem":   (897, 572, 972, 644, 14, 60),
    # top bar circle buttons: inner picture only (circle drawn in code)
    "top_otter":     (446, 38, 554, 132, "rowspan", 60),
    "top_crown":     (588, 50, 672, 122, 14, 60),
    "top_help":      (718, 48, 790, 124, 14, 60),
    "top_announce":  (1118, 50, 1200, 122, 14, 60),
    "top_pets":      (1232, 54, 1306, 122, 14, 60),
    "top_door":      (1344, 52, 1410, 124, 14, 60),
    "top_heart":     (1448, 54, 1520, 122, 14, 60),
    "top_shop":      (1553, 54, 1630, 120, 14, 60),
    # right side buttons (otter pictures above the label)
    "btn_ride":      (1500, 462, 1622, 560, 14, 200),
    "btn_run":       (1494, 630, 1628, 728, 14, 200),
    # HUD bits
    "hud_coins":     (88, 545, 124, 594, "sat", 30),
    "hud_sprout":    (258, 548, 304, 594, 14, 30),
    "hud_star":      (334, 612, 374, 652, 14, 30),
    "hud_luck":      (76, 670, 120, 712, 14, 30),
    "hud_ticket":    (76, 722, 118, 762, 14, 30),
    # decorations
    "otter_peek":    (700, 62, 1082, 238, "otter", 400),
    "deco_fish":     (170, 438, 292, 512, 14, 200),
    "deco_leaves_l": (36, 462, 168, 516, "green", 200),
    "deco_leaves_r": (374, 466, 480, 520, "green", 200),
    "deco_paw":      (1220, 284, 1296, 362, 14, 100),
}


def diff(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2]))


def colour_bg(px, w, h, mode):
    """Background by colour rule instead of flood (for pieces with weak outlines)."""
    bg = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if mode == "green":      # leaves: keep green only
                bg[y][x] = not (g > r + 20 and g > b + 25)
            elif mode == "sat":      # tan coin bag + dark $ on cream
                bg[y][x] = not ((r - b) > 38 or (r + g + b) < 330)
    return bg


def otter_bg(px, w, h, tol):
    """Otter head over sky, paws resting on the menu frame (frame top edge ~ ref y 192)."""
    bg = [[False] * w for _ in range(h)]
    q = deque()
    sky = lambda c: c[2] >= c[0] - 12 and sum(c) > 450
    for x in range(w):
        if sky(px[x, 0]):
            bg[0][x] = True; q.append((x, 0))
    for y in range(h):
        for x in (0, w - 1):
            if sky(px[x, y]) and not bg[y][x]:
                bg[y][x] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and sky(px[nx, ny]):
                bg[ny][nx] = True; q.append((nx, ny))
    # the "?" circle button sits top-left of the crop (ref x<800, y<150)
    for y in range(min(h, 134 - 62)):
        for x in range(min(w, 798 - 700)):
            bg[y][x] = True
    # below the frame edge only the paws stay: flood the frame cream from the bottom row
    FRAME_Y = 192 - 62
    # seed only the frame between the paws (ref x 810..960) and the far corners,
    # never inside a paw (seeding inside a paw would eat it)
    for x in list(range(110, 260)) + list(range(0, 3)) + list(range(w - 3, w)):
        bg[h - 1][x] = True; q.append((x, h - 1))
    while q:
        x, y = q.popleft()
        c = px[x, y]
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and FRAME_Y <= ny < h and not bg[ny][nx] and diff(c, px[nx, ny]) < tol:
                bg[ny][nx] = True; q.append((nx, ny))
    # ref coords = crop + (700, 62)
    for y in range(h):
        ry = y + 62
        for x in range(w):
            rx = x + 700
            # under the chin, between the paws: cut flat at the frame top (ref y183) so the chin
            # meets the code-built frame edge exactly (the in-game frame top sits at PNG y113)
            if 798 <= rx <= 975 and ry >= 183:
                bg[y][x] = True
            # right paw: the frame outline runs on to the right of it -> keep only the paw ellipse
            if rx >= 1000 and ry >= 186 and ((rx - 1020) / 48) ** 2 + ((ry - 204) / 30) ** 2 > 1:
                bg[y][x] = True
    return bg


def cut(im, box, tol, min_piece):
    crop = im.crop(box[:4]).convert("RGB")
    w, h = crop.size
    px = crop.load()
    if tol in ("green", "sat"):
        bg = colour_bg(px, w, h, tol)
        return finish(px, w, h, bg, min_piece)
    if tol == "rowspan":
        # round head with a brown outline: keep each row between its first and last brown pixel
        brown = lambda c: c[0] - c[2] > 55 and sum(c) < 560
        bg = [[True] * w for _ in range(h)]
        for y in range(h):
            xs = [x for x in range(w) if brown(px[x, y])]
            if len(xs) >= 2:
                for x in range(xs[0], xs[-1] + 1):
                    bg[y][x] = False
        return finish(px, w, h, bg, min_piece)
    if tol == "otter":
        return finish(px, w, h, otter_bg(px, w, h, 12), min_piece)
    bg = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if not bg[y][x]:
                bg[y][x] = True; q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not bg[y][x]:
                bg[y][x] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        c = px[x, y]
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and diff(c, px[nx, ny]) < tol:
                bg[ny][nx] = True; q.append((nx, ny))
    return finish(px, w, h, bg, min_piece)


def finish(px, w, h, bg, min_piece):
    # keep only big foreground pieces
    seen = [[False] * w for _ in range(h)]
    keep = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if bg[sy][sx] or seen[sy][sx]:
                continue
            comp = []; seen[sy][sx] = True; dq = deque([(sx, sy)])
            while dq:
                x, y = dq.popleft(); comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True; dq.append((nx, ny))
            if len(comp) >= min_piece:
                for x, y in comp:
                    keep[y][x] = True
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        for x in range(w):
            if keep[y][x]:
                # 1-px soft edge: fg pixels touching bg get half alpha
                edge = any(0 <= nx < w and 0 <= ny < h and not keep[ny][nx]
                           for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
                r, g, b = px[x, y]
                op[x, y] = (r, g, b, 150 if edge else 255)
    bb = out.getbbox()
    return out.crop(bb) if bb else out


def fix_otter(img):
    """Remove the thin strip of frame outline right of the right paw (image x>=369, y>=133)."""
    px = img.load()
    for y in range(133, img.height):
        for x in range(369, img.width):
            px[x, y] = (0, 0, 0, 0)
    bb = img.getbbox()
    return img.crop(bb) if bb else img


def main():
    im = Image.open(SRC)
    names = sys.argv[1:] or list(PIECES)
    for n in names:
        l, t, r, b, tol, mp = PIECES[n]
        res = cut(im, (l, t, r, b), tol, mp)
        res.save(OUT + n + ".png")
        print(n, res.size)


if __name__ == "__main__":
    main()
