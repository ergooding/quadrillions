"""The wall and the towers. Towers get a part per level of each improvement: <id>_<level>."""
from kit import *

E8 = math.pi / 8


# --- wall -----------------------------------------------------------------------
# A post, with an arm towards every neighbor, also the ones at its corners; or one straight piece between two of them.

def run(x0, x1):
    """Wall along X, from x0 to x1."""
    w, x = x1 - x0, (x0 + x1) / 2
    box(hull2, x, 0, -.6, w, .72, .74, 0)
    box(hull, x, 0, .14, w, .64, .86, 0, topy=.72)
    box(pale, x, 0, 1.0, w, .56, .13, 0)
    for s in (-1, 1):
        box(hull, x, s * .22, 1.13, w, .09, .13, 0)


reset()
with part("post"):
    box(hull2, 0, 0, -.6, .84, .84, .74, .05)
    box(hull, 0, 0, .14, .76, .76, 1.06, .07, top=.82)
    for i in range(4):
        a = i * math.pi / 2
        x, y, _ = at(.352, a, 0)
        box(paint, x, y, .5, .05, .3, .34, .02, (0, -.065, a))
        x, y, _ = at(.325, a, 0)
        box(black, x, y, .95, .05, .34, .1, 0, (0, -.065, a))
    box(pale, 0, 0, 1.2, .74, .74, .12, .04)
    box(hull2, 0, 0, 1.32, .44, .44, .1, .04, top=.8)
    box(cyan, 0, 0, 1.4, .2, .2, .06, .02)
with part("arm"):
    run(.2, .5)
with part("diagonal"):                        # to a neighbor that it only touches at the corner
    run(.2, .7072)
with part("straight"):
    run(-.5, .5)
    for s in (-1, 1):                         # an armor plate with a stripe, and a strut at each seam
        box(hull2, 0, s * .315, .3, .72, .05, .46, .02, (s * .1, 0, 0))
        box(paint, 0, s * .325, .4, .5, .05, .13, .01, (s * .1, 0, 0))
        for x in (-.44, .44):
            box(hull2, x, s * .3, .1, .1, .14, .95, .02, topy=.6)
    box(cyan, 0, 0, 1.12, .5, .07, .03, 0)
export("wall", ground=None)


# --- towers ----------------------------------------------------------------------

def tower_base(r, top, bands=1):
    cyl(hull2, 0, 0, 0, r + .07, .16, r + .02, n=8, turn=E8, bevel=.03)
    cyl(hull, 0, 0, .16, r, top - .16, r * .78, n=8, turn=E8, bevel=.03)
    for i in range(4):                        # buttresses, and slits of light between them
        a = i * math.pi / 2 + math.pi / 4
        box(hull2, *at(r * .93, a, .1), .15, .13, (top - .1) * .72, .02, (0, -.07, a), top=.7)
        b = i * math.pi / 2
        x, y, z = at(r * .84, b, top * .56)
        box(black, x, y, z, .06, .13, .24, .01, (0, -.1, b)); box(glow, x + math.cos(b) * .02, y + math.sin(b) * .02, z + .04, .05, .06, .16, 0, (0, -.1, b))
    for k in range(bands):
        cyl(tint, 0, 0, top - .13 - k * .2, r * .84 + k * .02, .09, n=8, turn=E8, bevel=.015)
    cyl(hull2, 0, 0, top, r * .98, .08, n=8, turn=E8, bevel=.02)


def grafts(muzzle, back, roof, k=1.0):
    """What the improvements add, on a turret. muzzle: middle of its barrels, and how far they are
    apart; back: where flesh grows; roof: where sights stand. In the space of the turret."""
    mx, my, mz, mr = muzzle
    with part("damage_1", parent="turret"):   # bone grows around the barrels
        for q in range(8):
            a = q * math.tau / 8
            ball(bone, mx + (mr + .03) * math.cos(a), my + .12, mz + (mr * .8 + .03) * math.sin(a), .05 * k, seg=10)
    with part("damage_2", parent="turret"):
        for s in (-1, 1):
            tube(bone, [(s * (mr + .1), my + .36, mz - .04), (s * (mr + .15), my + .05, mz), (s * (mr + .02), my - .22 * k, mz + .02)], [.06 * k, .05 * k, .008], 10, knob=.25)
    with part("damage_3", parent="turret"):
        for x, l in ((-.12, .3), (0, .42), (.12, .3)):
            tube(bone, [(x, my + .4, mz + mr * .7), (x * 1.2, my + .3, mz + mr + .1 + l * .4), (x * 1.5, my + .02, mz + mr + l * .7)], [.05 * k, .04 * k, .006], 8, knob=.25)
    bx, by, bz = back
    for i, (x, z, r) in enumerate(((-.13, 0, .14), (.15, .03, .15), (.0, .17, .13))):
        with part("speed_%d" % (i + 1), parent="turret"):   # muscle that works the loader
            ball(flesh, bx + x * k, by, bz + z * k, r * k, (1, .9, .9), lump=.3, seg=16)
            tube(flesh, [(bx + x * k, by, bz + z * k), (x * 2.2 * k, by * .5, bz + z * k + .1), (x * 1.3, my * .45, mz + .06)], [.06 * k, .05 * k, .035 * k], 9, knob=.25)
    rx, ry, rz = roof
    with part("range_1", parent="turret"):
        rod(hull2, (rx, ry, rz), (rx, ry, rz + .34), .028, n=8)
        box(chrome, rx, ry - .02, rz + .3, .09, .2, .09, .015); box(cyan, rx, ry - .13, rz + .315, .06, .03, .06, 0)
    with part("range_2", parent="turret"):
        rod(hull2, (rx, ry, rz + .3), (rx, ry, rz + .62), .02, n=8)
        for z, w in ((.46, .3), (.56, .2)):
            box(hull2, rx, ry, rz + z, w, .025, .025, 0)
        ball(red, rx, ry, rz + .64, .035, seg=8)
    with part("range_3", parent="turret"):    # a native's eye
        tube(flesh, [(-rx, ry + .05, rz - .05), (-rx * 1.3, ry + .08, rz + .14), (-rx, ry, rz + .26)], [.06, .045, .06], 9, knob=.3)
        ball(pale, -rx, ry - .02, rz + .32, .12, seg=16); ball(cyan, -rx, ry - .075, rz + .325, .08, (1, .85, 1), seg=12); ball(black, -rx, ry - .115, rz + .33, .045, seg=8)


reset(.8)
tower_base(.4, 1.5, 2)
cyl(hull2, 0, 0, 1.58, .27, .08, n=14)
with part("turret", (0, 0, 1.66)):
    cyl(hull2, 0, 0, 0, .3, .07, n=16)
    box(hull, 0, .06, .06, .56, .6, .32, .07, top=.76); box(tint, 0, .08, .37, .24, .4, .05, .02)
    for s in (-1, 1):
        box(hull2, s * .3, .06, .1, .1, .42, .22, .03, top=.8)
    box(black, 0, -.24, .13, .4, .06, .17, .01)
with part("barrel", parent="turret"):
    for s in (-1, 1):
        rod(hull2, (s * .11, -.1, .21), (s * .11, -.62, .23), .062, .052)
        rod(chrome, (s * .11, -.3, .215), (s * .11, -.36, .218), .075); rod(pale, (s * .11, -.6, .23), (s * .11, -.72, .234), .078, .068)
grafts((0, -.62, .23, .2), (0, .4, .2), (.16, .16, .38))
export("tower")

reset(.8)
tower_base(.42, .92)
for s in (-1, 1):                             # fuel on both sides
    cyl(hull2, s * .37, .16, .2, .1, .08, n=12); cyl(amber, s * .37, .16, .28, .078, .34, n=12, bevel=0); cyl(hull2, s * .37, .16, .62, .1, .08, .07, n=12)
cyl(hull2, 0, 0, 1.0, .33, .08, n=14)
with part("turret", (0, 0, 1.08)):
    cyl(hull2, 0, 0, 0, .35, .08, n=16)
    box(hull, 0, .08, .07, .64, .56, .42, .08, top=.82)
    box(tint, 0, -.03, .48, .5, .2, .05, .02); box(hull2, 0, .2, .47, .36, .26, .2, .03, top=1.3); box(black, 0, .2, .672, .38, .27, .01, 0)
with part("barrel", parent="turret"):
    box(hull2, 0, -.2, .1, .52, .16, .36, .03)
    for x in (-.13, .13):
        for z in (.19, .38):
            rod(hull2, (x, -.2, z), (x * 1.25, -.46, z + (z - .28) * .3), .085, .1); rod(tint, (x * 1.2, -.44, z + (z - .28) * .28), (x * 1.28, -.5, z + (z - .28) * .33), .115, .122)
            rod(black, (x * 1.27, -.49, z + (z - .28) * .33), (x * 1.28, -.505, z + (z - .28) * .33), .09)
grafts((0, -.46, .28, .3), (0, .42, .22), (.22, .1, .46))
with part("fire_1", parent="turret"):
    for s in (-1, 1):
        rod(rust, (s * .36, .2, .16), (s * .36, -.42, .16), .045); rod(hull2, (s * .36, -.4, .16), (s * .36, -.52, .16), .06, .075); ball(amber, s * .36, -.54, .16, .055, seg=10)
export("scatter_tower")

reset(.8)
cyl(hull2, 0, 0, 0, .5, .14, .47, n=8, turn=E8, bevel=.03)
cyl(hull, 0, 0, .14, .4, .3, .38, n=8, turn=E8, bevel=.02)
for i in range(8):                            # a ring of armor, open at the back
    a = i * math.pi / 4
    if i != 2:
        box(tint if i % 2 else pale, *at(.42, a, .12), .1, .32, .42, .03, (0, -.12, a), top=.85)
for x, y in ((-.12, .36), (.12, .36), (0, .42)):
    cyl(paint, x, y, .14, .065, .24, n=10); cyl(hull2, x, y, .38, .062, .12, .01, n=10, bevel=0)
with part("turret", (0, 0, .46)):
    cyl(hull2, 0, 0, 0, .32, .08, n=16)
    for s in (-1, 1):
        box(hull, s * .25, .03, .06, .1, .42, .4, .04, topy=.5); rod(tint, (s * .24, .03, .36), (s * .33, .03, .36), .085)
with part("barrel", parent="turret"):
    d = Vector((0, -.62, .785))
    p = Vector((0, .06, .3))
    ball(hull2, *(p - d * .1), .21, seg=16); rod(hull, p - d * .08, p + d * .62, .19, .165, n=16)
    rod(hull2, p + d * .2, p + d * .28, .2, n=16); rod(pale, p + d * .56, p + d * .7, .21, .2, n=16); rod(black, p + d * .69, p + d * .705, .15, n=16)
    for s in (-1, 1):
        rod(chrome, (s * .13, -.22, .06), p + d * .3 + Vector((s * .13, 0, 0)), .03, n=8)
grafts((0, -.3, .72, .2), (0, .3, .16), (.27, .1, .46), .95)
export("mortar")
