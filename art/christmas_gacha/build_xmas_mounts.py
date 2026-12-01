# Christmas gacha mounts (CHRISTMAS_MOUNT_GACHA.md): RollingSnowman / PenguinSled / RedNoseReindeer. 2026-11-30
# Run:  blender.exe -b --factory-startup -P build_xmas_mounts.py -- <outdir>
# Units: 1 = 1 stud, +Z up, FRONT (head) = -Y. Origin = ground under the seat (= MountRoot).
# One model per mount (Body + pieces by colour). Objects are named "<Model>__<Material>"; Studio colours them
# from COLORS (the importer drops colours). Nose / Glow = Neon in Studio.
# "Ref" (grey seated figure) is preview-only and NOT exported. Prints SEAT / HEAD lines for the template attributes.
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else HERE
os.makedirs(OUT, exist_ok=True)

src = open(os.path.join(HERE, "..", "christmas_decor", "build_christmas_decor.py"), encoding="utf-8").read()
helpers = src[src.index("def lin(c):"):src.index("# ---------------------------------------------------------------- big community tree")]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COLOR_TABLE = '''COLORS = {
    "Snow": (246, 250, 255), "SnowShade": (222, 234, 246), "Coal": (44, 40, 48), "Carrot": (242, 134, 46),
    "Red": (214, 44, 56), "RedDark": (160, 28, 40), "Gold": (240, 190, 66), "Green": (44, 150, 88),
    "Twig": (120, 80, 52), "Blue": (86, 160, 232), "BlueDark": (52, 98, 170), "White": (255, 255, 255),
    "Penguin": (40, 46, 62), "Belly": (250, 248, 240), "Beak": (255, 170, 60), "Wood": (176, 112, 66),
    "Deer": (204, 138, 86), "DeerDark": (92, 56, 38), "Cream": (250, 236, 214), "Antler": (236, 214, 178),
    "Nose": (240, 30, 40), "Pink": (250, 156, 172), "Eye": (40, 24, 20), "Shine": (255, 255, 255),
    "GoldDark": (176, 124, 36), "Tongue": (240, 110, 120),
    "Ref": (150, 150, 160),
    "HatCoal": (44, 40, 48), "HatRed": (214, 44, 56), "HatGreen": (44, 150, 88),
}
'''
helpers = helpers[:helpers.index("COLORS = {")] + COLOR_TABLE + helpers[helpers.index("MATS = {}"):]
exec(helpers)

def taper(mat, pts, radii, seg=20, up=(1, 0, 0)):
    bm = target(mat)
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(Vector(up))
        if a.length < 1e-4:
            a = t.cross(Vector((0, 1, 0)))
        a.normalize()
        b = a.cross(t).normalized()
        rings.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * radii[i])
                      for k in range(seg)])
    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(seg):
            f = bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
            f.smooth = True
            faces.append(f)
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)

def eyes(center, spread, r, face=(0, -1, 0)):
    """Two cute eyes with a white shine, looking along -Y."""
    c = Vector(center)
    for s in (-1, 1):
        p = c + Vector((s * spread, 0, 0))
        sph("Eye", (r, r * 0.6, r * 1.2), p, seg=14, rings=10)
        sph("Shine", r * 0.38, p + Vector((s * -0.25 * r, -0.5 * r, 0.45 * r)), seg=8, rings=6)

def saddle(y, top, w=1.1, l=1.3, col="Red", trim="Gold"):
    box(col, (w * 2, l, 0.18), (0, y, top - 0.05), bevel=0.08)
    box(col, (w * 1.5, 0.28, 0.4), (0, y + l / 2 - 0.1, top + 0.15), bevel=0.1)   # back (cantle)
    for s in (-1, 1):
        box(col, (0.12, l * 0.9, 0.9), (s * w, y, top - 0.45), bevel=0.05)        # side flaps
        box(trim, (0.14, l * 0.92, 0.1), (s * w, y, top - 0.9), bevel=0.03)

REF = {}
def rider(name, y, seat):
    REF[name] = (y, seat)

# ------------------------------------------------------------------ RollingSnowman v2 (2026-12-01, user picture):
# chubby egg body on 4 snowball feet (running pose), big head in front, knit striped scarf, open smile,
# twig arms with red balls, tilted top hat with holly, red saddle with gold buckles on the back.
def snowman():
    # body: one chubby egg, longer front-to-back
    sph("Snow", (1.7, 2.0, 1.45), (0, 0.1, 2.0), seg=36, rings=22)
    # 4 snowball feet, staggered like it is running
    for x, y, z, r in ((-0.85, -1.3, 0.6, 0.6), (0.85, -0.8, 0.5, 0.52), (-0.9, 1.0, 0.55, 0.55), (0.9, 1.4, 0.75, 0.55)):
        sph("Snow", (r, r * 1.1, r * 0.95), (x, y, z), seg=18, rings=12)
    # big head in front
    hc = Vector((0, -1.45, 3.85))
    sph("Snow", 1.15, hc, seg=32, rings=20)
    # chunky knit scarf: thick ring under the chin, darker red stripes
    ring = lambda a: (1.02 * math.cos(a), -1.3 + 0.92 * math.sin(a), 2.72 - 0.1 * math.sin(a))
    tube("Red", [ring(2 * math.pi * k / 36) for k in range(36)], 0.3, seg=12, closed=True, up=(0, 0, 1))
    for k in range(9):
        a0 = 2 * math.pi * (k + 0.35) / 9
        tube("RedDark", [ring(a0 + d) for d in (-0.1, 0.0, 0.1)], 0.315, seg=12, up=(0, 0, 1))
    # scarf tail hanging down the front, yellow stripe + fringe
    tail_rot = (14, 0, -8)
    box("Red", (0.55, 0.18, 1.15), (0.38, -2.02, 2.3), bevel=0.07, rot=tail_rot)
    for dz, col in ((-0.25, "Gold"), (-0.38, "RedDark")):
        box(col, (0.58, 0.2, 0.09), (0.38 + 0.008, -2.02 - 0.06, 2.3 + dz), bevel=0.02, rot=tail_rot)
    for k in range(5):
        cyl("Gold", 0.055, 0.045, 0.3, (0.18 + k * 0.1, -1.9, 1.62), rot=tail_rot, seg=6)
    # two big glossy coal buttons
    for z, y in ((2.1, -1.85), (1.55, -1.76)):
        sph("Coal", (0.22, 0.12, 0.22), (-0.3, y, z), seg=14, rings=8)
        sph("Shine", 0.05, (-0.36, y - 0.1, z + 0.08), seg=6, rings=4)
    # face: big shiny eyes, round blush, short carrot, open smile
    eyes((0, -2.44, 4.12), 0.42, 0.2)
    cyl("Carrot", 0.2, 0.02, 0.6, (0, -2.85, 3.8), rot=(90, 0, 0), seg=12)
    for d in (0.15, 0.3):                      # carrot ridges
        cyl("Carrot", 0.2 - d * 0.55, 0.2 - d * 0.55, 0.04, (0, -2.6 - d, 3.8), rot=(90, 0, 0), seg=12)
    sph("RedDark", (0.26, 0.09, 0.17), (0, -2.5, 3.42), seg=14, rings=8)
    sph("Pink", (0.14, 0.06, 0.07), (0, -2.56, 3.35), seg=10, rings=6)
    for s in (-1, 1):
        sph("Pink", (0.24, 0.06, 0.17), (s * 0.72, -2.31, 3.68), rot=(0, 0, s * 39), seg=12, rings=8)
    # twig arms with red balls: both out to the sides, same height (mirror), tips slightly up
    for s in (-1, 1):
        tube("Twig", [(s * 1.35, -0.5, 2.55), (s * 2.1, -0.65, 2.95), (s * 2.65, -0.75, 3.3)], 0.1, seg=7, up=(0, 1, 0))
        tube("Twig", [(s * 2.1, -0.65, 2.95), (s * 2.45, -0.55, 2.75)], 0.07, seg=6, up=(0, 1, 0))
        sph("Red", 0.32, (s * 2.82, -0.8, 3.42), seg=14, rings=10)
    # top hat tilted back-right, red band, holly on the front-left.
    # Hat* colours = separate meshes -> Model DefaultHat in Studio (hidden while the rider wears a mount accessory)
    hr = (-14, 10, 0)
    R = Euler(tuple(math.radians(v) for v in hr), 'XYZ').to_matrix()
    hb = Vector((0.1, -1.3, 4.9))
    at = lambda d, x=0.0, y=0.0: hb + R @ Vector((x, y, d))
    cyl("HatCoal", 0.88, 0.88, 0.1, at(0.05), rot=hr, seg=28)
    cyl("HatCoal", 0.6, 0.62, 1.0, at(0.6), rot=hr, seg=28)
    cyl("HatRed", 0.64, 0.64, 0.22, at(0.25), rot=hr, seg=28)
    for k, ang in enumerate((-30, 10)):        # holly leaves
        sph("HatGreen", (0.26, 0.08, 0.12), at(0.3, -0.42 + k * 0.14, -0.55), rot=(hr[0], hr[1], ang), seg=8, rings=5)
    for dx, dz in ((-0.18, 0.2), (-0.05, 0.16), (-0.12, 0.05)):
        sph("HatRed", 0.09, at(0.25 + dz, dx, -0.66), seg=8, rings=6)
    # the game seats the rider over the origin: slide the snowman 0.35 forward so the head clears the rider's lap
    for (m, _), bm in BM.items():
        if m == MODEL:
            bmesh.ops.translate(bm, verts=bm.verts[:], vec=(0, -0.35, 0))
    # red saddle on the back (centred on the rider) with gold buckles
    top, sy = 3.45, 0.05
    saddle(sy, top, w=1.15, l=1.45)
    tube("Red", [(-1.0, sy - 0.6, top + 0.12), (1.0, sy - 0.6, top + 0.12)], 0.16, seg=12, up=(0, 1, 0))   # front roll
    for s in (-1, 1):
        box("Gold", (0.08, 0.42, 0.42), (s * 1.2, sy, top - 0.3), bevel=0.03)
        box("Red", (0.1, 0.22, 0.22), (s * 1.21, sy, top - 0.3), bevel=0.02)
    rider("RollingSnowman", sy, top + 0.1)
    return top + 0.1, Vector((0, -1.8, 5.0))

# ------------------------------------------------------------------ PenguinSled: penguin pulls a little red sled, rider sits in the sled
def penguin_sled():
    # sled (back) -------------------------------------------------
    sy = 0.6
    for s in (-1, 1):
        x = s * 1.05
        path = [(sy + 1.6, 0.6), (sy + 1.2, 0.18), (sy - 1.6, 0.18), (sy - 2.1, 0.5), (sy - 2.25, 1.0), (sy - 1.95, 1.25)]
        tube("Gold", [(x, y, z) for y, z in path], 0.12, seg=8, up=(1, 0, 0))
        for y in (sy - 1.0, sy + 0.9):
            cyl("Gold", 0.08, 0.08, 0.55, (x, y, 0.45), seg=8)
    box("Red", (2.5, 3.4, 0.35), (0, sy, 0.85), bevel=0.12)                    # bed
    for s in (-1, 1):
        box("Red", (0.22, 3.2, 0.6), (s * 1.15, sy, 1.25), bevel=0.08)        # side rails
        box("Gold", (0.24, 3.22, 0.08), (s * 1.15, sy, 1.56), bevel=0.03)
    box("Red", (2.5, 0.25, 1.4), (0, sy + 1.6, 1.45), bevel=0.1)               # backrest
    box("Gold", (2.52, 0.27, 0.1), (0, sy + 1.6, 2.15), bevel=0.03)
    box("Blue", (2.0, 2.4, 0.25), (0, sy + 0.2, 1.1), bevel=0.1)               # cushion
    box("White", (2.02, 0.2, 0.26), (0, sy - 0.9, 1.1), bevel=0.06)
    # wrapped present riding along at the back
    box("Green", (0.7, 0.6, 0.6), (0.75, sy + 1.2, 1.5), bevel=0.06)
    box("Red", (0.15, 0.62, 0.62), (0.75, sy + 1.2, 1.5), bevel=0.02)
    # tow ropes to the penguin's harness
    for s in (-1, 1):
        tube("Twig", [(s * 1.05, sy - 1.95, 1.2), (s * 0.7, -2.2, 1.25), (s * 0.55, -2.85, 1.55)], 0.05, seg=6, up=(0, 0, 1))
    # penguin (front) ---------------------------------------------
    py = -3.3
    sph("Penguin", (1.0, 0.95, 1.3), (0, py, 1.35), seg=28, rings=18)            # body
    sph("Belly", (0.78, 0.6, 1.05), (0, py - 0.42, 1.25), seg=24, rings=16)
    sph("Penguin", 0.78, (0, py - 0.05, 2.75), seg=24, rings=16)                  # head
    sph("Belly", (0.55, 0.4, 0.48), (0, py - 0.45, 2.65), seg=18, rings=12)       # face patch
    eyes((0, py - 0.78, 2.85), 0.24, 0.1)
    cyl("Beak", 0.17, 0.0, 0.4, (0, py - 0.95, 2.6), rot=(90, 0, 0), seg=10)
    for s in (-1, 1):
        sph("Pink", (0.12, 0.05, 0.07), (s * 0.42, py - 0.78, 2.55), seg=8, rings=5)
        sph("Penguin", (0.18, 0.4, 0.75), (s * 0.95, py + 0.05, 1.45), rot=(0, s * 25, 0), seg=12, rings=8)  # flippers
        sph("Beak", (0.3, 0.45, 0.12), (s * 0.38, py - 0.25, 0.1), seg=12, rings=6)                          # feet
        sph("Blue", (0.25, 0.25, 0.25), (s * 0.78, py - 0.05, 2.9), seg=12, rings=8)                         # earmuffs
    tube("Blue", [(-0.78, py - 0.05, 2.9), (-0.5, py - 0.05, 3.45), (0, py - 0.05, 3.6), (0.5, py - 0.05, 3.45), (0.78, py - 0.05, 2.9)], 0.07, seg=8, up=(0, 1, 0))
    # scarf + harness
    tube("Red", [(0.72 * math.cos(math.radians(a)), py + 0.72 * math.sin(math.radians(a)), 2.15) for a in range(0, 361, 20)], 0.15, seg=8, up=(0, 0, 1))
    box("Red", (0.3, 0.1, 0.7), (-0.45, py - 0.68, 1.8), bevel=0.04, rot=(12, 0, 10))
    tube("Gold", [(1.0 * math.cos(math.radians(a)), py + 0.95 * math.sin(math.radians(a)), 1.55) for a in range(0, 361, 20)], 0.07, seg=8, up=(0, 0, 1))
    sph("Gold", 0.13, (0, py - 1.0, 1.55), seg=10, rings=8)
    top = 1.35
    rider("PenguinSled", sy + 0.3, top)
    return top, Vector((0, py, 3.55))

# ------------------------------------------------------------------ RedNoseReindeer v2 (2026-12-01, user picture, standing pose):
# chibi: huge head right in front of a chubby bean body, caramel fur, big glossy eyes, open smile, big blush,
# big shiny red nose, plush cream antlers, puffy red collar with big gold jingle bells, green saddle cloth with
# gold trim + gold snowflake + corner bells, red seat with a gold rail, white pom tail. Short stubby legs.
def jingle(c, r, face=(0, -1, 0)):
    """Gold jingle bell: ball + darker band + dark slit at the bottom-front."""
    c = Vector(c)
    sph("Gold", r, c, seg=12, rings=8)
    cyl("GoldDark", r * 1.02, r * 1.02, r * 0.16, c + Vector((0, 0, r * 0.15)), seg=12)
    f = Vector(face).normalized()
    box("Coal", (r * 0.9, r * 0.3, r * 0.12), c + f * r * 0.72 + Vector((0, 0, -r * 0.55)), bevel=0.0,
        rot=(-40, 0, math.degrees(math.atan2(f.x, -f.y))))
    sph("Coal", r * 0.18, c + f * r * 0.7 + Vector((0, 0, -r * 0.6)), seg=8, rings=6)
    cyl("GoldDark", r * 0.22, r * 0.22, r * 0.3, c + Vector((0, 0, r * 1.0)), seg=8)       # loop on top

def drape(mat, c, R, y0, y1, a_min, a_max_fn, off=1.05, n=14, m=10, thick=0.07):
    """Cloth shell hugging an ellipsoid (centre c, radii R) between y0..y1, on BOTH sides from angle a_min (from top)
    down to a_max_fn(t) degrees. Returns the border loops (one per side) for trim."""
    bm = target(mat)
    borders = []
    for s in (-1, 1):
        def pt(i, j, scale):
            t = i / n
            y = y0 + (y1 - y0) * t
            k = math.sqrt(max(0.0, 1 - ((y - c[1]) / R[1]) ** 2))
            a = math.radians(a_min + (a_max_fn(t) - a_min) * j / m)
            return Vector((s * R[0] * k * math.sin(a) * scale, y, c[2] + R[2] * k * math.cos(a) * scale))
        outer = [[bm.verts.new(pt(i, j, off + thick)) for j in range(m + 1)] for i in range(n + 1)]
        inner = [[bm.verts.new(pt(i, j, off)) for j in range(m + 1)] for i in range(n + 1)]
        faces = []
        for i in range(n):
            for j in range(m):
                faces.append(bm.faces.new((outer[i][j], outer[i + 1][j], outer[i + 1][j + 1], outer[i][j + 1])))
                faces.append(bm.faces.new((inner[i][j], inner[i][j + 1], inner[i + 1][j + 1], inner[i + 1][j])))
        ring = [(i, 0) for i in range(n + 1)] + [(n, j) for j in range(1, m + 1)] + \
               [(i, m) for i in range(n - 1, -1, -1)] + [(0, j) for j in range(m - 1, 0, -1)]
        for q in range(len(ring)):
            (i0, j0), (i1, j1) = ring[q], ring[(q + 1) % len(ring)]
            try:
                faces.append(bm.faces.new((outer[i0][j0], outer[i1][j1], inner[i1][j1], inner[i0][j0])))
            except ValueError:
                pass
        for f in faces:
            f.smooth = True
        bmesh.ops.recalc_face_normals(bm, faces=faces)
        # border = sides + bottom (not the top line that runs along the spine)
        borders.append([pt(0, j, off + thick / 2) for j in range(m + 1)] +
                       [pt(i, m, off + thick / 2) for i in range(1, n + 1)] +
                       [pt(n, j, off + thick / 2) for j in range(m - 1, -1, -1)])
    return borders

def snowflake(mat, c, size, normal):
    """Flat 6-arm snowflake lying on a surface whose outward normal is mostly +-X."""
    nx = Vector(normal).normalized()
    tilt = math.degrees(math.atan2(nx.z, abs(nx.x)))      # lean with the surface
    s = 1 if nx.x > 0 else -1
    Rt = Euler((0, math.radians(s * -tilt), 0), 'XYZ').to_matrix()
    c = Vector(c)
    L = 0.32 * size                                         # prong length
    for k in range(6):                                      # 6 arms, each with a V of two prongs
        a = math.radians(k * 60 + 90)
        d = Vector((0, math.cos(a), math.sin(a)))
        box(mat, (0.05, size, 0.07), c + Rt @ (d * size * 0.5), bevel=0.0, rot=(k * 60 + 90, s * -tilt, 0))
        for sign in (-1, 1):
            b = a + sign * math.radians(45)
            e = Vector((0, math.cos(b), math.sin(b)))
            p = d * size * 0.58 + e * L * 0.5
            box(mat, (0.05, L, 0.06), c + Rt @ p, bevel=0.0, rot=(math.degrees(b), s * -tilt, 0))
    sph(mat, (0.05, size * 0.2, size * 0.2), c, seg=10, rings=6)

def reindeer():
    BC, BR = Vector((0, 0.15, 2.3)), (1.25, 1.6, 1.15)
    sph("Deer", BR, BC, seg=32, rings=22)                                          # chubby bean body
    sph("Cream", (0.95, 1.25, 0.7), (0, 0.05, 1.75), seg=24, rings=14)            # belly
    sph("Cream", (0.72, 0.45, 0.8), (0, -1.28, 2.45), rot=(22, 0, 0), seg=20, rings=12)   # chest
    # short neck + BIG head in front
    sph("Deer", (0.82, 0.8, 0.85), (0, -1.35, 3.25), seg=24, rings=16)
    HC, HR = Vector((0, -2.0, 4.3)), (1.25, 1.15, 1.15)
    sph("Deer", HR, HC, seg=32, rings=22)
    def on_head(x, z, out=0.0):
        """Point on the head's front surface at (x, z), pushed `out` along -Y."""
        dx, dz = (x - HC.x) / HR[0], (z - HC.z) / HR[2]
        return Vector((x, HC.y - HR[1] * math.sqrt(max(0.0, 1 - dx * dx - dz * dz)) - out, z))
    # cream muzzle / chin, open smile with tongue, big shiny nose
    sph("Cream", (0.78, 0.5, 0.58), (0, -2.85, 3.82), seg=24, rings=14)
    sph("Nose", 0.36, (0, -3.38, 4.12), seg=20, rings=14)                         # red nose (Neon)
    sph("Shine", (0.1, 0.03, 0.07), (-0.13, -3.66, 4.28), seg=8, rings=6)
    sph("RedDark", (0.24, 0.09, 0.15), (0, -3.3, 3.66), seg=14, rings=8)          # open mouth
    sph("Tongue", (0.15, 0.06, 0.07), (0, -3.36, 3.6), seg=10, rings=6)
    # big glossy eyes with two shines
    for s in (-1, 1):
        p = on_head(s * 0.52, 4.48, -0.1)
        sph("Eye", (0.26, 0.16, 0.32), p, rot=(0, 0, s * -18), seg=18, rings=12)
        sph("Shine", (0.1, 0.05, 0.1), p + Vector((-0.08, -0.13, 0.12)), seg=10, rings=6)
        sph("Shine", (0.05, 0.03, 0.05), p + Vector((0.09, -0.14, -0.12)), seg=8, rings=5)
        # big round blush
        q = on_head(s * 0.86, 3.95, -0.05)
        sph("Pink", (0.3, 0.035, 0.22), q + Vector((0, 0.03, 0)), rot=(0, 0, s * 42), seg=14, rings=8)
        # big ears sticking out sideways, pink inside
        er = (0, s * -20, s * 18)
        sph("Deer", (0.6, 0.18, 0.32), (s * 1.38, -1.82, 4.8), rot=er, seg=16, rings=10)
        sph("Pink", (0.42, 0.08, 0.2), (s * 1.42, -1.97, 4.8), rot=er, seg=14, rings=8)
        # plush cream antlers: thick main beam curving out + up, inner prong up, outer prong out
        b = Vector((s * 0.5, -1.85, 5.25))
        main = [b, b + Vector((s * 0.12, 0.02, 0.45)), b + Vector((s * 0.4, 0.06, 0.9)), b + Vector((s * 0.75, 0.05, 1.25))]
        tube("Antler", main, 0.2, seg=14, up=(0, 1, 0))
        inner = [main[1] + Vector((0, 0, 0.05)), main[1] + Vector((s * -0.12, -0.05, 0.55)), main[1] + Vector((s * -0.08, -0.05, 0.85))]
        tube("Antler", inner, 0.16, seg=12, up=(0, 1, 0))
        outer = [main[2], main[2] + Vector((s * 0.45, 0.0, 0.05)), main[2] + Vector((s * 0.7, 0.0, 0.2))]
        tube("Antler", outer, 0.15, seg=12, up=(0, 1, 0))
        for p, r in ((main[-1], 0.2), (inner[-1], 0.16), (outer[-1], 0.15), (main[1], 0.2), (main[2], 0.2)):
            sph("Antler", r, p, seg=12, rings=8)
    # puffy glossy red collar + 5 big jingle bells on the front
    col = lambda a: (0.95 * math.cos(a), -1.42 + 0.78 * math.sin(a), 3.0 + 0.3 * math.sin(a))
    tube("Red", [col(2 * math.pi * k / 40) for k in range(40)], 0.25, seg=14, closed=True, up=(0, 0, 1))
    for a in (205, 240, 270, 300, 335):
        r = math.radians(a)
        p = Vector(col(r))
        out = Vector((math.cos(r), math.sin(r), 0))
        jingle(p + out * 0.22 + Vector((0, 0, -0.32)), 0.25, face=out)
    # green saddle cloth with gold trim, gold snowflake and bells at the corners
    y0, y1 = -0.62, 0.95
    borders = drape("Green", BC, BR, y0, y1, 8, lambda t: 92 + 14 * math.sin(math.pi * t), off=1.02)
    for loop in borders:
        tube("Gold", loop, 0.07, seg=8, up=(0, 0, 1))
    for s in (-1, 1):
        k = math.sqrt(1 - ((0.17 - BC.y) / BR[1]) ** 2)
        a = math.radians(62)
        n = Vector((s * math.sin(a) / BR[0], 0, math.cos(a) / BR[2]))
        p = Vector((s * BR[0] * k * math.sin(a) * 1.11, 0.17, BC.z + BR[2] * k * math.cos(a) * 1.11))
        snowflake("Gold", p, 0.36, n)
        for y in (y0 + 0.08, y1 - 0.08):                                          # bells hanging at the corners
            t = (y - y0) / (y1 - y0)
            kk = math.sqrt(1 - ((y - BC.y) / BR[1]) ** 2)
            aa = math.radians(92 + 14 * math.sin(math.pi * t))
            q = Vector((s * BR[0] * kk * math.sin(aa) * 1.1, y, BC.z + BR[2] * kk * math.cos(aa) * 1.1))
            jingle(q + Vector((s * 0.06, 0, -0.25)), 0.2, face=(s, 0, 0))
    # red seat with a gold rail (box seat, tall back)
    top, sy = 3.65, 0.2
    box("Red", (1.75, 1.35, 0.38), (0, sy, top - 0.14), bevel=0.12)
    box("Red", (1.6, 0.36, 0.7), (0, sy + 0.62, top + 0.2), bevel=0.12)
    for s in (-1, 1):
        rail = [(s * 0.92, sy - 0.62, top - 0.08), (s * 0.92, sy + 0.78, top - 0.08), (s * 0.92, sy + 0.78, top + 0.5)]
        tube("Gold", rail, 0.07, seg=8, up=(1, 0, 0))
        sph("Gold", 0.09, rail[0], seg=8, rings=6)
        sph("Gold", 0.09, rail[2], seg=8, rings=6)
        box("Gold", (0.08, 0.3, 0.3), (s * 0.92, sy - 0.15, top - 0.08), bevel=0.03)    # buckle
    tube("Gold", [(-0.92, sy + 0.78, top + 0.5), (0.92, sy + 0.78, top + 0.5)], 0.07, seg=8, up=(0, 1, 0))
    # white pom tail, tipped up
    for d, r in (((0, 0, 0), 0.42), ((0.15, 0.1, 0.18), 0.28), ((-0.15, 0.12, 0.12), 0.28), ((0, 0.22, 0.3), 0.25)):
        sph("Snow", r, Vector((0, 1.8, 2.95)) + Vector(d), seg=14, rings=10)
    # sink everything built so far, then add SHORT stubby legs + round hooves (picture: legs ~1/3 of body height)
    DROP = 0.35
    for (m_, _), bm in BM.items():
        if m_ == MODEL:
            bmesh.ops.translate(bm, verts=bm.verts[:], vec=(0, 0, -DROP))
    for s in (-1, 1):
        for y in (-0.9, 1.2):
            taper("Deer", [(s * 0.66, y, 1.45), (s * 0.68, y, 0.95), (s * 0.68, y, 0.45)], [0.48, 0.46, 0.44], seg=16)
            sph("Deer", 0.48, (s * 0.66, y, 1.45), seg=16, rings=10)                  # round top, no flat cap
            cyl("DeerDark", 0.46, 0.44, 0.48, (s * 0.68, y, 0.27), seg=16)
            sph("DeerDark", (0.44, 0.44, 0.1), (s * 0.68, y, 0.04), seg=16, rings=6)
    rider("RedNoseReindeer", sy, top + 0.05 - DROP)
    return top + 0.05 - DROP, Vector((0, -2.0, 5.45 - DROP))

INFO = {}
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None   # e.g. --only RedNoseReindeer
for name, fn in (("RollingSnowman", snowman), ("PenguinSled", penguin_sled), ("RedNoseReindeer", reindeer)):
    if ONLY and name not in ONLY:
        continue
    MODEL = name
    INFO[name] = fn()

# rider reference figures (preview only)
for name, (y, seat) in REF.items():
    MODEL = name
    sph("Ref", (0.55, 0.4, 0.6), (0, y, seat + 0.55))
    tube("Ref", [Vector((0, y, seat + 0.5)), Vector((0, y, seat + 1.9))], 0.5, seg=12)
    sph("Ref", 0.55, (0, y, seat + 2.5))
    for s in (-1, 1):
        tube("Ref", [Vector((s * 0.35, y - 0.2, seat + 0.3)), Vector((s * 0.95, y - 0.8, seat - 0.3)), Vector((s * 0.95, y - 0.9, seat - 1.2))], 0.2, seg=8)

objs = {}
for (model, mat), bm in BM.items():
    me = bpy.data.meshes.new(f"{model}__{mat}")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(f"{model}__{mat}", me)
    bpy.context.collection.objects.link(ob)
    objs.setdefault(model, []).append(ob)

for model, group in objs.items():
    real = [o for o in group if not o.name.endswith("__Ref")]
    pts = [o.matrix_world @ Vector(c) for o in real for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    tris = sum(len(p.vertices) - 2 for o in real for p in o.data.polygons)
    seat, head = INFO[model]
    print("MODEL", model, "tris", tris, "bbox", tuple(round(v, 2) for v in lo), tuple(round(v, 2) for v in hi),
          "SEAT", round(seat, 3), "HEAD", tuple(round(v, 3) for v in head))
    print("  per piece:", sorted(((o.name.split("__")[1], sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in real), key=lambda t: -t[1]))
    bpy.ops.object.select_all(action='DESELECT')
    for o in real:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, model + ".glb"), export_format='GLB', use_selection=True)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 700
cam = bpy.data.cameras.new("cam")
cam.type = 'ORTHO'
cam_ob = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(cam_ob)
scene.camera = cam_ob
VIEWS = [("front", Vector((0.55, -1.0, 0.4)), False), ("side", Vector((1.0, -0.05, 0.12)), False), ("rider", Vector((0.7, -1.0, 0.35)), True)]
for model, group in objs.items():
    for vname, vdir, with_ref in VIEWS:
        for m, g in objs.items():
            for o in g:
                o.hide_render = (m != model) or (o.name.endswith("__Ref") and not with_ref)
        vis = [o for o in group if not o.hide_render]
        pts = [o.matrix_world @ Vector(c) for o in vis for c in o.bound_box]
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        mid = (lo + hi) / 2
        d = vdir.normalized()
        cam_ob.location = mid + d * 80
        cam_ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        cam.ortho_scale = max((hi - lo).x, (hi - lo).y, (hi - lo).z) * 1.2
        scene.render.filepath = os.path.join(OUT, f"preview_{model}_{vname}.png")
        bpy.ops.render.render(write_still=True)
