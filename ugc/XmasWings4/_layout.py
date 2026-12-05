# ================================================================== left wing (c-series layout, ref_c.png pixels)
YT = 0.10       # antler plane
YF = -0.05      # fur roll centre
YBL = -0.06     # jingle bells
TW = {"tall": 46, "mid": 38, "out": 36}       # tine half widths in ref px
# constant-width tine with a soft dome tip (rounded toy look)
HORNC = ((0.02, 0.25, 0.5, 0.75, 1.0), (1.15, 1.05, 1.0, 0.98, 0.96), (1.0, 0.97, 0.94, 0.92, 0.92), 0.0)

def jingle(c, r, y_slot=-1):
    """Round gold sleigh bell: sphere + dark slot (front, lower half) + small dark hole + top loop."""
    sphere("bells", c, r, "GOLD", seg=12, rings=7, lo=0.25, hi=1.0)
    sphere("bells", c + FRONT * (r * 0.86) + Vector((0, 0, -r * 0.18)), r * 0.62, "BELL_IN", seg=6, rings=3, sq=(1.0, 0.25, 0.09))
    sphere("bells", c + FRONT * (r * 0.8) + Vector((0, 0, -r * 0.42)), r * 0.16, "BELL_IN", seg=5, rings=3, sq=(1.0, 0.5, 1.0))
    sphere("bells", c + Vector((0, 0, r * 1.0)), r * 0.24, "GOLD", seg=5, rings=3, sq=(1.0, 0.6, 1.0), lo=0.4, hi=1.0)

def build_half():
    # --- antlers: 3 rounded tines (tall C-curve, middle, short outer) rooted behind the fur
    horn_c("antlers", [(560, 470), (430, 430), (285, 375), (302, 232)], TW["tall"], 0.13, YT, "ANT", prof=HORNC, n=8, dome=True)
    horn_c("antlers", [(560, 450), (515, 385), (470, 320), (470, 272)], TW["mid"], 0.12, YT + 0.03, "ANTB", prof=HORNC, n=8, dome=True)
    horn_c("antlers", [(430, 470), (345, 445), (262, 410), (240, 345)], TW["out"], 0.12, YT + 0.03, "ANTB", prof=HORNC, n=8, dome=True)
    # antler "palm": brown mass behind the bells / fur so no sky shows between the tines and the fur
    slab("antlers", "PALM", [P(px, py) for px, py in ((250, 440), (330, 410), (430, 400), (520, 405), (610, 420),
                                                       (640, 470), (600, 520), (430, 530), (280, 520), (245, 480))],
         YT - 0.05, YT + 0.05)
    # --- puffy white fur roll (thick, rounded outer end, soft lobes underneath)
    fur_roll([(258, 548), (300, 560), (370, 572), (440, 578), (510, 576), (580, 566), (640, 548)],
             [62, 72, 76, 78, 76, 72, 62], YF, n=10, dep=0.7, bumps=3, scallop=0.3, m=14, top=0.06)
    # --- gold wire + 2 jingle bells
    for yy in (YBL - 0.02,):
        rod("garland", [P(px, py, yy) for px, py in ((322, 382), (380, 398), (450, 418), (515, 436), (560, 446), (610, 452))], 0.018)
    jingle(P(342, 412, YBL), 38 * S)
    jingle(P(548, 470, YBL - 0.03), 42 * S)
    # --- small red side bow on the fur, tied back into the antler
    kb = P(442, 522, YF - 0.30)
    small_bow(kb, back_y=YT)
    # --- dangling gold star under the small bow
    top = P(446, 560, YF - 0.22)
    st = P(448, 712, YF - 0.22)
    rod("chains", [top, st + Vector((0, 0, 0.1))], 0.018)
    sphere("chains", top + Vector((0, 0, 0.02)), 0.035, "GOLD", seg=5, rings=3)
    star(st, 42 * S, 0.075, rot=0)
    # --- centre bow, left half: big round loop + long tail with gold edges
    K = P(768, 468, -0.32)
    bow_loop("bow", "BOW", RR8, K + Vector((-0.05, 0, 0.02)), 168, 0.56, 0.33, [0.06, 0.3, 0.6, 0.84, 0.97],
             [0.35, 0.78, 0.98, 0.95, 0.6], [0.08, 0.13, 0.16, 0.15, 0.1], 0.14, droop=0.05)
    bow_tail("bow", "BOW", RR8, K + Vector((-0.05, 0.06, -0.1)), 243, 0.95, 0.12, [0.05, 0.35, 0.7, 1.0], 0.13,
             flare=(0.9, 0.45), twist=0.2, wave=0.06)

build_half()
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
ret = bmesh.ops.duplicate(bm, geom=geom)
for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
    v.co.x = -v.co.x
for k in list(COUNT):
    COUNT[k] *= 2

# ================================================================== centre pieces (built once)
K = P(768, 468, -0.32)
kc = K + FRONT * 0.07
rings = [[kc + Vector((0, 0, z)) + FRONT * (ff * 0.13) + Vector((1, 0, 0)) * (hf * 0.13) for ff, hf, _ in RR8] for z in (-0.14, 0.14)]
tube("bow", rings, lambda r, j: uv_reg("BOW", 0.5, RR8[j][2]),
     cap0=kc + Vector((0, 0, -0.18)), cap1=kc + Vector((0, 0, 0.18)),
     cap_uv0=uv_reg("BOW", 0.5, 0.5), cap_uv1=uv_reg("BOW", 0.5, 0.5))
# red strap from the knot back into the antler plane (bow is held on; no gap from the side)
rings = [[Vector((0, yy, K.z)) + Vector((1, 0, 0)) * (ff * 0.1) + Vector((0, 0, 1)) * (hf * 0.12) for ff, hf, _ in RR8] for yy in (K.y, YT + 0.04)]
tube("bow", rings, lambda r, j: uv_reg("BOWS", 0.5, 0.3 + 0.4 * RR8[j][2]),
     cap0=Vector((0, K.y - 0.02, K.z)), cap1=Vector((0, YT + 0.07, K.z)), cap_uv0=uv_reg("BOWS", 0.5, 0.5), cap_uv1=uv_reg("BOWS", 0.5, 0.5))
# centre antler bridge behind the bow: joins both palms into one piece
slab("antlers", "PALM", [P(px, py) for px, py in ((600, 430), (936, 430), (936, 510), (600, 510))], YT - 0.04, YT + 0.04)
