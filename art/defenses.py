"""The wall and the towers. Towers get a part per level of each improvement: <id>_<level>.

A tower is a head on a neck, with one lens to look through: a machine that is waiting to become
something alive. Damage gives it teeth, speed gives it muscle and a heart, and range gives it eyes.
"""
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

SIDES = (-1, 1)


def tower_base(r, top, bands=1):
    """An eight-sided foot that holds on to the ground with four claws."""
    cyl(hull2, 0, 0, 0, r + .05, .14, r, n=8, turn=E8, bevel=.03)
    cyl(hull, 0, 0, .14, r * .96, top * .42, r * .74, n=8, turn=E8, bevel=.03)
    cyl(pale, 0, 0, .14 + top * .42, r * .84, .07, r * .78, n=8, turn=E8, bevel=.02)
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        tube(hull2, [at(r * .74, a, top * .50), at(r * 1.12, a, top * .36), at(r * 1.18, a, .12), at(r * 1.26, a, .0)], [.055, .075, .06, .03], 6)
        box(paint, *at(r * 1.14, a, top * .24), .07, .13, .10, .015, (0, -.06, a))
        b = i * math.pi / 2
        x, y, z = at(r * .86, b, top * .20)
        box(black, x, y, z, .06, .15, .20, .01, (0, -.2, b)); box(glow, x + math.cos(b) * .02, y + math.sin(b) * .02, z + .04, .05, .07, .12, 0, (0, -.2, b))


def neck(z0, z1, r, rings):
    """What carries the head: a steel spine in rings, with pistons and hoses along it."""
    cyl(black, 0, 0, z0, r * .7, z1 - z0, n=10, bevel=0)
    h = (z1 - z0) / rings
    for i in range(rings):
        cyl(hull if i % 2 else tint, 0, 0, z0 + h * (i + .12), r * (1.05 - .05 * i), h * .72, r * (.95 - .05 * i), n=10, bevel=.02)
        box(pale, 0, r * .98, z0 + h * (i + .2), .10, .14, h * .5, .02, top=.6)
    for s in SIDES:
        rod(hull2, (s * r * 1.2, -.05, z0 - .02), (s * r * 1.12, -.05, z0 + (z1 - z0) * .55), .035, n=8); rod(chrome, (s * r * 1.12, -.05, z0 + (z1 - z0) * .5), (s * r * 1.02, -.05, z1), .022, n=8)


def lens(x, y, z, r):
    """The one eye it is built with."""
    cyl(hull2, x, y + .05, z, r * 1.35, .08, n=14, bevel=.01, rot=(math.pi / 2, 0, 0)); cyl(cyan, x, y - .025, z, r, .02, n=14, bevel=0, rot=(math.pi / 2, 0, 0)); cyl(black, x, y - .043, z, r * .42, .006, n=10, bevel=0, rot=(math.pi / 2, 0, 0))


def eye(x, y, z, r, seg=11):
    ball(flesh, x, y + r * .5, z, r * 1.35, lump=.3, seg=seg); ball(cyan, x, y - r * .25, z, r * .9, (1, .8, 1), seg=seg); ball(black, x, y - r * .85, z, r * .52, (.34, .5, 1.25), seg=8)


def fang(p, q, r):
    return rod(bone, p, q, r, .003, n=7)


def damage(mz, my, w, h, k=1.0):
    """Teeth. w and h: half the size of the mouth that the barrels are in, my: how far they reach."""
    with part("damage_1", parent="turret"):       # a jaw below them
        tube(bone, [(-w - .10, my + .42, mz - h * .4), (-w - .07, my + .12, mz - h - .05), (0, my - .02, mz - h - .10), (w + .07, my + .12, mz - h - .05), (w + .10, my + .42, mz - h * .4)], [.05 * k, .06 * k, .065 * k, .06 * k, .05 * k], 9, knob=.2)
        for i in range(5):
            x = (i - 2) / 2 * w
            fang((x, my + .04 + abs(x) * .35, mz - h - .07), (x, my - .04 + abs(x) * .35, mz - h + .10 + .04 * (i % 2)), .034 * k)
        for x, l in ((-w * .7, .16), (w * .15, .26), (w * .8, .12)):
            drip((x, my + .02 + abs(x) * .35, mz - h - .13), l * k, .022 * k)
    with part("damage_2", parent="turret"):       # one above, and tusks
        tube(bone, [(-w - .10, my + .44, mz + h * .5), (-w - .04, my + .16, mz + h + .06), (0, my + .04, mz + h + .12), (w + .04, my + .16, mz + h + .06), (w + .10, my + .44, mz + h * .5)], [.05 * k, .06 * k, .07 * k, .06 * k, .05 * k], 9, knob=.2)
        for i in range(6):
            x = (i - 2.5) / 2.5 * w
            fang((x, my + .08 + abs(x) * .3, mz + h + .07), (x, my + .0 + abs(x) * .3, mz + h - .11 - .04 * (i % 2)), .034 * k)
        for a, b in ((-.75, -.55), (.35, .5), (.95, .8)):   # slime between the jaws
            string((a * w, my + .02 + abs(a * w) * .3, mz + h + .02), (b * w, my + .03 + abs(b * w) * .35, mz - h - .04), .017 * k, .0)
        for s in SIDES:
            tube(bone, [(s * (w + .10), my + .38, mz - h), (s * (w + .22), my + .10, mz - h - .06), (s * (w + .18), my - .16, mz - .02), (s * (w + .06), my - .28, mz + h * .8)], [.065 * k, .06 * k, .045 * k, .004], 9, knob=.2)
    with part("damage_3", parent="turret"):       # ribs that hold it all, and a throat
        for s in SIDES:
            for q, l in enumerate((.50, .66, .56)):
                y = my + .62 + q * .15
                tube(bone, [(s * (w + .06), y, mz - .10), (s * (w + .22 * k), y - .02, mz + .10), (s * (w + .16 * k), y - .10, mz + l * .62), (s * w * .45, y - .30, mz + l + .08)], [.055 * k, .06 * k, .045 * k, .004], 8, knob=.3)
            tube(flesh, [(s * (w + .02), my + .46, mz + h), (s * (w + .10), my + .26, mz), (s * (w + .02), my + .16, mz - h)], [.055, .075, .05], 8, knob=.2)
            sheet(skin, [(s * (w + .10), my + .40, mz + h * .5), (s * (w + .06), my + .24, mz + h * .9), (s * (w - .02), my + .13, mz + h + .06)], [(s * (w + .10), my + .40, mz - h * .4), (s * (w + .08), my + .24, mz - h * .8), (s * (w - .02), my + .14, mz - h - .05)], .0)
        tube(flesh, [(.02, my + .22, mz - h + .01), (-.03, my + .02, mz - h - .03), (.03, my - .12, mz - h - .14), (-.02, my - .14, mz - h - .28)], [.06, .055, .04, .008], 8)
        drip((-.02, my - .13, mz - h - .26), .20 * k, .02 * k)


def speed(x, y, z, reach, k=1.0):
    """Muscle, from the back of the head (x to the side, y, z) to its cheeks at reach."""
    with part("speed_1", parent="turret"):
        for s in SIDES:
            tube(flesh, [(s * x * .5, y + .02, z), (s * (x + .08), y * .5, z + .04), (s * x, reach, z - .02)], [.07 * k, .10 * k, .035 * k], 10, knob=.15)
            rod(chrome, (s * (x + .02), y * .8, z - .10), (s * (x + .02), reach, z - .09), .018, n=7)
            blister((s * (x + .15) * 1.0, y * .55, z + .06), .06 * k, (s, .2, .4)); blister((s * (x + .12), y * .15, z + .0), .04 * k, (s, 0, .2))
    with part("speed_2", parent="turret"):
        for s in SIDES:
            ball(flesh, s * x * .55, y + .04, z + .06, .15 * k, (1, .9, 1.1), lump=.3, seg=15)
            tube(flesh, [(s * x * .5, y, z + .16), (s * (x + .03), y * .4, z + .21), (s * x * .8, reach + .06, z + .14)], [.06 * k, .085 * k, .03 * k], 9, knob=.2)
            tube(hose, [(s * x * .6, y + .12, z), (s * (x + .1), y + .10, z - .16), (s * x * .7, y - .12, z - .20)], [.025] * 3, 7)
            for q, (a, b) in enumerate(((.62, .20), (.95, .12), (.30, .08))):
                blister((s * x * a, y + .16 * k, z + b), (.055 - .01 * q) * k, (s * .4, 1, .2))
            drip((s * (x + .04), y * .7, z - .08), .24 * k, .024 * k)
    with part("speed_3", parent="turret"):        # a heart on its back, held by fingers
        c = Vector((0, y + .12, z + .20))
        ball(core, *c, .17 * k, (1, 1, 1.05), lump=.08, seg=18)
        F = [Vector((math.cos(i * math.tau / 6 + .3), 0, math.sin(i * math.tau / 6 + .3))) for i in range(6)]
        for i in (0, 2, 3, 5):                    # skin between some of the fingers
            u, w = F[i], F[(i + 1) % 6]
            sheet(skin, [c + u * .185 * k + Vector((0, -.06, 0)), c + u * .20 * k + Vector((0, .04, 0)), c + u * .14 * k + Vector((0, .13 * k, 0))], [c + w * .185 * k + Vector((0, -.06, 0)), c + w * .20 * k + Vector((0, .04, 0)), c + w * .14 * k + Vector((0, .13 * k, 0))], .0, 3)
        for x_, l in ((-.10, .34), (.06, .20)):
            drip(c + Vector((x_ * k, .02, -.17 * k)), l * k, .026 * k)
        for i in range(6):
            u = F[i]
            tube(flesh, [c + u * .17 * k + Vector((0, -.10, 0)), c + u * .205 * k + Vector((0, .03, 0)), c + u * .07 * k + Vector((0, .19 * k, 0))], [.06 * k, .045 * k, .006], 8)


def range_(x, y, z, k=1.0):
    """Eyes, on the roof of the head at a height of z."""
    with part("range_1", parent="turret"):        # one that looks over everything
        tube(flesh, [(x, y + .10, z - .06), (x + .06, y + .13, z + .14), (x + .02, y + .04, z + .30)], [.06, .04, .055], 9, knob=.3)
        eye(x + .02, y - .02, z + .33, .10 * k, 14)
        blister((x + .10, y + .13, z + .12), .035 * k, (1, .3, .2)); blister((x + .0, y + .17, z + .04), .045 * k, (0, 1, .3))
        drip((x + .03, y - .03, z + .24), .12 * k, .015 * k)
    with part("range_2", parent="turret"):        # a brow full of them
        for i, (ex, ez, r) in enumerate(((-.22, .02, .046), (-.12, .07, .060), (-.01, .03, .042), (.09, .08, .034))):
            eye(ex * k, y - .16 + abs(ex) * .2, z + ez, r * k, 10)
        ball(flesh, -.08 * k, y - .10, z + .02, .15 * k, (1.7, .8, .55), lump=.4, seg=16)
        drip((-.20 * k, y - .20, z + .0), .13 * k, .016 * k)
        tube(bone, [(-.30 * k, y - .02, z), (-.18 * k, y - .17, z + .16), (0, y - .20, z + .13), (.16 * k, y - .14, z + .15)], [.03, .045, .045, .015], 8, knob=.3)
    with part("range_3", parent="turret"):        # horns that hear, and one more above all
        for s in SIDES:
            tube(bone, [(s * .16, y + .16, z - .02), (s * .34, y + .24, z + .26), (s * .30, y + .20, z + .56), (s * .16, y + .08, z + .80)], [.06, .055, .04, .004], 9, knob=.35)
            for q in range(3):
                rod(chrome, (s * (.33 - .03 * q), y + .23 - .02 * q, z + .30 + .15 * q), (s * (.47 - .05 * q), y + .28, z + .38 + .15 * q), .014, .006, n=6)
        tube(flesh, [(-x * .8, y + .16, z - .04), (-x - .02, y + .22, z + .22), (-x * .5, y + .12, z + .48)], [.065, .045, .06], 9, knob=.3)
        eye(-x * .5, y + .05, z + .53, .13 * k, 15)
        for s in SIDES:                           # ears of skin, held up by the horns
            sheet(skin, [(s * .17, y + .17, z + .04), (s * .33, y + .24, z + .26), (s * .29, y + .20, z + .56)], [(s * .10, y + .16, z + .04), (s * .13, y + .20, z + .22), (s * .20, y + .17, z + .50)], .03, 4)
        string((-x * .5, y + .06, z + .42), (x, y + .06, z + .30), .016 * k, .10)


reset(.7)
tower_base(.40, 1.0)
neck(.62, 1.60, .24, 4)
with part("turret", (0, 0, 1.62)):                # a long skull of steel
    cyl(hull2, 0, 0, 0, .29, .07, n=16)
    box(hull, 0, .12, .06, .54, .54, .34, .08, top=.74); box(hull, 0, -.20, .08, .44, .26, .26, .05, top=.8)
    box(tint, 0, .10, .39, .22, .44, .06, .02); box(pale, 0, -.17, .32, .40, .28, .07, .03, (.22, 0, 0), top=.8)
    for s in SIDES:
        box(hull2, s * .28, .08, .10, .09, .44, .22, .03, top=.75); box(paint, s * .322, .16, .16, .03, .16, .08, .01)
    lens(0, -.335, .30, .062)
    box(black, 0, -.32, .09, .38, .05, .13, .01)
with part("barrel", parent="turret"):
    for s in SIDES:
        rod(hull2, (s * .11, -.1, .15), (s * .11, -.70, .16), .062, .050)
        rod(chrome, (s * .11, -.36, .154), (s * .11, -.42, .155), .074); rod(hull, (s * .11, -.66, .16), (s * .11, -.80, .163), .078, .066); rod(black, (s * .11, -.80, .163), (s * .11, -.804, .163), .042, n=10)
damage(.16, -.62, .20, .09)
speed(.27, .34, .20, -.26)
range_(.16, .10, .42)
# With each shot a casing flies out, the magazine turns on, and a ram pushes the next shell in
with part("mount", parent="turret"):
    # a cradle on the side of the turret holds the magazine from below and at both ends
    box(hull, -.45, .12, -.10, .46, .62, .08, .02); box(hull2, -.30, .12, -.10, .16, .50, .24, .03)
    box(hull, -.47, .40, -.08, .42, .08, .54, .03, top=.75); box(hull, -.47, -.18, -.08, .36, .06, .24, .02, top=.6)
    rod(chrome, (-.52, -.22, .22), (-.52, .44, .22), .035, n=8); rod(hull2, (-.52, .36, .355), (-.52, .50, .355), .062, n=10)
    for y in (-.10, .32):
        rod(chrome, (-.20, y, -.02), (-.62, y, -.08), .035, n=7)
    # and a chute leads from the top shell to the guns
    tube(hull2, [(-.52, -.27, .355), (-.47, -.40, .34), (-.32, -.42, .27), (-.12, -.34, .19)], [.085, .08, .075, .07], 8); rod(paint, (-.52, -.25, .355), (-.52, -.29, .355), .10, n=10)
    box(hull2, .33, .02, .24, .06, .20, .12, .01); box(glow, .365, .02, .27, .012, .13, .06, 0)
with part("drum", (-.52, .10, .22), parent="turret"):
    rod(tint, (0, -.05, 0), (0, .05, 0), .215, n=14)
    for i in range(6):
        a = i * math.tau / 6; x, z = math.cos(a) * .135, math.sin(a) * .135
        rod(gold, (x, -.20, z), (x, .17, z), .058, n=8); rod(red if i == 0 else paint, (x, -.30, z), (x, -.20, z), .012, .058, n=8)
with part("ram", (-.52, .52, .355), parent="turret"):
    rod(chrome, (0, -.20, 0), (0, .12, 0), .030, n=7); rod(paint, (0, .10, 0), (0, .15, 0), .055, n=8)
with part("casing", (.36, .02, .30), parent="turret"):
    rod(gold, (0, -.11, 0), (0, .11, 0), .05, n=8)


def thrown(t):
    if t < .06 or t > .62:
        return (0, 0, 0), (0, 0, 0), 0
    u = (t - .06) / .56
    return (.15 + .75 * u, .25 * u, .55 * u - 1.5 * u * u), (9 * u, 2 * u, 5 * u), 1.0


moves("fire", .8, casing=thrown,
      drum=lambda t: ((0, 0, 0), (0, math.tau / 6 * cycle(t, [(0, 0), (.24, 0), (.40, 1.22, "in"), (.50, 1), (.999, 1)]), 0), 1),
      ram=lambda t: ((0, cycle(t, [(0, 0), (.10, .16, "out"), (.52, .16), (.64, -.14, "in"), (.74, -.14), (.92, 0)]), 0), (0, 0, 0), 1))
export("tower")

reset(.7)
tower_base(.43, .95)
neck(.58, 1.50, .30, 3)
for s in SIDES:                                   # what it spits, in tanks on both sides
    cyl(hull2, s * .36, .20, .30, .10, .07, n=12); cyl(amber, s * .36, .20, .37, .078, .30, n=12, bevel=0); cyl(hull2, s * .36, .20, .67, .10, .07, .06, n=12)
    tube(hose, [(s * .36, .20, .73), (s * .40, .24, 1.10), (s * .20, .18, 1.46)], [.03] * 3, 7)
with part("turret", (0, 0, 1.52)):                # a wide, flat head that is all mouth
    cyl(hull2, 0, 0, 0, .34, .07, n=16)
    box(hull, 0, .12, .06, .70, .48, .38, .09, top=.80); box(tint, 0, .14, .43, .42, .30, .05, .02)
    box(pale, 0, -.16, .45, .66, .30, .08, .03, (.18, 0, 0), top=.85); box(pale, 0, -.18, .02, .60, .26, .07, .03, (-.12, 0, 0))
    for s in SIDES:
        box(hull2, s * .36, .06, .10, .10, .40, .28, .04, top=.8); lens(s * .20, -.30, .555, .045)
    box(black, 0, -.14, .10, .56, .10, .34, .01)
with part("barrel", parent="turret"):
    box(hull2, 0, -.2, .1, .52, .16, .34, .03)
    for x in (-.13, .13):
        for z in (.18, .36):
            rod(hull2, (x, -.2, z), (x * 1.25, -.46, z + (z - .27) * .3), .085, .1); rod(tint, (x * 1.2, -.44, z + (z - .27) * .28), (x * 1.28, -.5, z + (z - .27) * .33), .115, .122)
            rod(black, (x * 1.27, -.49, z + (z - .27) * .33), (x * 1.28, -.505, z + (z - .27) * .33), .09)
damage(.27, -.42, .32, .24, 1.1)
speed(.34, .34, .24, -.18, 1.1)
range_(.22, .12, .47)
with part("fire_1", parent="turret"):             # glands that drip fire into its mouth
    for s in SIDES:
        ball(flesh, s * .40, -.02, .08, .11, (1, 1.3, 1), lump=.3, seg=13); ball(amber, s * .43, -.12, .08, .07, seg=11)
        tube(flesh, [(s * .40, -.10, .06), (s * .36, -.34, .02), (s * .26, -.50, .06)], [.06, .045, .035], 8, knob=.2); ball(amber, s * .25, -.53, .07, .045, seg=9)
        blister((s * .47, .08, .12), .055, (s, .2, .3)); drip((s * .26, -.53, .04), .22, .02)
export("scatter_tower")

reset(.7)
cyl(hull2, 0, 0, 0, .47, .14, .45, n=8, turn=E8, bevel=.03)
cyl(hull, 0, 0, .14, .4, .3, .38, n=8, turn=E8, bevel=.02)
for i in range(8):                                # armor that opens around it like petals
    a = i * math.pi / 4
    if i != 2:
        box(tint if i % 2 else pale, *at(.42, a, .10), .09, .32, .46, .03, (0, .16, a), top=.62)
        box(hull2, *at(.475, a, .10), .06, .12, .20, .02, (0, .16, a))
for x, y in ((-.12, .36), (.12, .36), (0, .42)):
    cyl(paint, x, y, .14, .065, .24, n=10); cyl(hull2, x, y, .38, .062, .12, .01, n=10, bevel=0)
with part("turret", (0, 0, .46)):                 # a throat that points at the sky
    cyl(hull2, 0, 0, 0, .32, .08, n=16)
    for s in SIDES:
        box(hull, s * .25, .03, .06, .1, .42, .4, .04, topy=.5); rod(tint, (s * .24, .03, .36), (s * .33, .03, .36), .085)
    box(hull, 0, .24, .06, .40, .20, .30, .05, top=.7); box(hull2, 0, -.22, .06, .30, .12, .15, .03, top=.8); lens(0, -.285, .15, .05)
with part("barrel", parent="turret"):
    d = Vector((0, -.62, .785))
    p = Vector((0, .06, .3))
    ball(hull2, *(p - d * .1), .21, seg=16); rod(hull, p - d * .08, p + d * .62, .19, .165, n=16)
    for q in (.10, .24, .38):                     # it can swallow
        rod(hull2, p + d * q, p + d * (q + .07), .205 - q * .05, n=16)
    rod(pale, p + d * .54, p + d * .70, .19, .225, n=16); rod(black, p + d * .69, p + d * .705, .165, n=16)
    for s in SIDES:
        rod(chrome, (s * .13, -.22, .06), p + d * .3 + Vector((s * .13, 0, 0)), .03, n=8)
d, up = Vector((0, -.62, .785)), Vector((0, .785, .62))
end = Vector((0, .06, .3)) + d * .70
ring = lambda a, r, l: end + Vector((math.cos(a) * r, 0, 0)) + up * math.sin(a) * r + d * l
with part("damage_1", parent="turret"):           # teeth around its lips
    for i in range(9):
        a = i * math.tau / 9
        fang(ring(a, .215, -.03), ring(a, .12, .13), .036)
    for a, l in ((math.pi * 1.35, .24), (math.pi * 1.6, .34)):
        drip(ring(a, .22, -.02), l, .025)
with part("damage_2", parent="turret"):           # fingers of bone that aim it
    for i in range(6):
        a = i * math.tau / 6 + .52
        tube(bone, [ring(a, .21, -.52), ring(a, .285, -.28), ring(a, .27, -.02), ring(a, .30, .16), ring(a, .16, .34)], [.05, .06, .05, .045, .004], 8, knob=.3)
with part("damage_3", parent="turret"):           # lips, a glow in its throat, and spikes along the back
    for i in range(8):
        a = i * math.tau / 8
        ball(flesh, *ring(a, .225, -.04), .085, lump=.3, seg=10)
    ball(core, *(end - d * .02), .15, (1, 1, .6), seg=14)
    for a in (.4, 2.2, 4.0):
        string(ring(a, .20, .0), ring(a + 2.2, .20, .02), .018, .02)
    for i in range(0, 6, 2):                      # skin between the fingers
        a, b = i * math.tau / 6 + .52, (i + 1) * math.tau / 6 + .52
        sheet(skin, [ring(a, .25, -.40), ring(a, .285, -.22), ring(a, .27, -.02), ring(a, .28, .10)], [ring(b, .25, -.40), ring(b, .285, -.22), ring(b, .27, -.02), ring(b, .28, .10)], .0, 4)
    for i in range(4):
        c = end - d * (.12 + .17 * i) + up * .20
        fang(c, c + up * (.34 - .04 * i) + d * -.10, .055)
speed(.28, .28, .14, -.24, .95)
range_(.27, .16, .44, .9)
export("mortar")
