"""The Juggernaut: a piece of a Town Hall III, gun and all, carried by the legs of something that was alive.

Its legs are loose parts, which the game puts together: see WalkerLegs. Each points straight down
from its joint, with the outer side towards -Y. The pivots say where the joints are at rest.
"""
from kit import *

E8 = math.pi / 8
HIP, KNEE, FOOT = (.50, .46, 1.02), (.98, .93, .98), (.80, .77, .15)
UPPER = (Vector(KNEE) - Vector(HIP)).length
LOWER = (Vector(FOOT) - Vector(KNEE)).length

reset(.62)
with part("trunk"):
    # The hull of a Town Hall: tiers, a lit band and armor on the slope
    cyl(hull2, 0, 0, .78, .56, .14, .66, n=8, turn=E8, bevel=.03)
    cyl(hull, 0, 0, .9, .74, .3, .80, n=8, turn=E8, bevel=.04)
    cyl(hull2, 0, 0, 1.2, .77, .06, n=8, turn=E8, bevel=.015)
    cyl(pale, 0, 0, 1.26, .80, .24, .60, n=8, turn=E8, bevel=.04)
    cyl(hull2, 0, 0, 1.5, .60, .08, n=8, turn=E8, bevel=.02)
    for i in range(8):
        a = i * math.tau / 8
        if i != 6:
            x, y, z = at(.715, a, .97)
            box(black, x, y, z, .08, .38, .15, .01, (0, 0, a))
            for k in (-.12, 0, .12):
                box(glow, x + math.cos(a) * .035 - math.sin(a) * k, y + math.sin(a) * .035 + math.cos(a) * k, z + .03, .03, .08, .09, 0, (0, 0, a))
        x, y, z = at(.655, a, 1.33)
        box(paint if i % 2 == 0 else tint, x, y, z, .27, .36, .05, .02, (0, .87, a))

    # What is alive in it: a belly that hangs out below, and a heart that glows on its back
    ball(flesh, 0, .06, .76, .50, (1.05, 1.15, .62), lump=.35, seg=26)
    for x, y, r in ((-.28, -.22, .17), (.30, .20, .19), (-.22, .40, .16), (.12, -.34, .14)):
        ball(flesh, x, y, .60, r, (1, 1, .9), lump=.3, seg=14)
    for x, y, q in ((-.2, .1, .3), (.24, -.05, -.4), (.02, .34, .2)):   # entrails, half hoses
        tube(flesh, [(x, y, .62), (x + .1 * q, y + .1, .42), (x - .12, y + .16, .40), (x - .16, y + .05, .62)], [.05, .045, .045, .05], 8, knob=.3)
    tube(hose, [(.34, -.2, .74), (.4, -.1, .5), (.3, .12, .5), (.34, .25, .74)], [.035] * 4, 8)
    cyl(hull2, 0, .46, 1.46, .33, .1, .30, n=12)
    ball(core, 0, .46, 1.60, .27, (1, 1, .95), lump=.08, seg=22)
    for i in range(8):
        a = i * math.tau / 8 + .2
        tube(flesh, [(.36 * math.cos(a), .46 + .36 * math.sin(a), 1.44), (.33 * math.cos(a), .46 + .33 * math.sin(a), 1.62), (.17 * math.cos(a), .46 + .17 * math.sin(a), 1.84)], [.085, .07, .012], 9)

    # Ribs that hold the hull like fingers, thicker towards the back
    for s in (-1, 1):
        for y, top, k in ((-.30, 2.05, .85), (.10, 2.45, 1.0), (.48, 2.70, 1.1)):
            tube(bone, [(s * .60, y, .78), (s * .88, y, 1.10), (s * .90, y + .02, 1.55), (s * .72, y + .05, 1.55 + (top - 1.55) * .6), (s * .36, y + .10, top)],
                 [r * k for r in (.075, .085, .075, .055, .008)], 11, knob=.35)
            box(paint, s * .885, y, 1.22, .14, .19, .09, .02)
            tube(flesh, [(s * .62, y + .08, 1.44), (s * .80, y + .07, 1.36), (s * .87, y + .04, 1.1)], [.06, .055, .04], 8, knob=.25)
    for i in range(5):                            # the spine down its back
        t = i / 4
        ball(bone, 0, .74 + .14 * math.sin(t * 2.4), 1.52 - t * .62, .095 - .008 * i, (1.25, .9, .8), lump=.2, seg=10)
        cyl(bone, 0, .80 + .14 * math.sin(t * 2.4), 1.54 - t * .62, .05, .26 - .03 * i, .004, n=7, bevel=0, rot=(-1.0 - t * .5, 0, 0), smooth=True)

    # The gate has become a mouth
    box(black, 0, -.70, .80, .74, .18, .40, .02)
    ball(flesh, 0, -.60, .96, .30, (1.25, .7, .75), lump=.3, seg=16)
    tube(flesh, [(0, -.72, .88), (.05, -.88, .80), (.0, -.96, .66), (.08, -.97, .54)], [.10, .085, .07, .02], 9)   # its tongue
    for s in (-1, 1):
        tube(flesh, [(s * .46, -.60, 1.24), (s * .48, -.72, 1.02), (s * .40, -.74, .78)], [.07, .08, .06], 9, knob=.2)
        tube(bone, [(s * .50, -.62, .92), (s * .60, -.92, .80), (s * .36, -1.02, .92), (s * .20, -1.0, 1.04)], [.075, .07, .045, .006], 9, knob=.2)
    tube(bone, [(-.44, -.68, 1.16), (-.25, -.82, 1.25), (0, -.87, 1.28), (.25, -.82, 1.25), (.44, -.68, 1.16)], [.05, .075, .085, .075, .05], 11, knob=.2)
    tube(bone, [(-.42, -.66, .82), (-.26, -.84, .70), (0, -.90, .67), (.26, -.84, .70), (.42, -.66, .82)], [.05, .065, .07, .065, .05], 11, knob=.2)
    for i in range(7):
        x = -.33 + i * .11
        cyl(bone, x, -.84 + abs(x) * .28, 1.22 - abs(x) * .12, .036, .20 + .06 * (i % 2), .003, n=7, bevel=0, rot=(math.pi, 0, 0), smooth=True)
        if i % 2 == 0:
            cyl(bone, x + .05, -.86 + abs(x) * .3, .72 + abs(x) * .16, .034, .17, .003, n=7, bevel=0, smooth=True)
    box(hull, 0, -.72, 1.29, .62, .26, .09, .03); box(cyan, 0, -.86, 1.32, .34, .02, .035, 0)
    # Too many cold eyes, sunk below a brow of bone. Cold, because it is ours
    for x, z, r in ((-.34, 1.40, .050), (-.24, 1.47, .062), (-.12, 1.42, .042), (-.03, 1.48, .034), (.12, 1.45, .070), (.26, 1.42, .046), (.35, 1.47, .034)):
        y = -.66 + abs(x) * .22
        ball(flesh, x, y, z, r * 1.7, (1, .8, 1), lump=.35, seg=11)
        ball(cyan, x, y - r * .95, z, r * .85, (1, .7, 1), seg=9); ball(black, x, y - r * 1.38, z, r * .5, (.32, .5, 1.3), seg=8)
    tube(bone, [(-.48, -.52, 1.40), (-.30, -.70, 1.56), (-.06, -.72, 1.53), (.16, -.74, 1.57), (.34, -.68, 1.53), (.48, -.52, 1.42)], [.03, .06, .05, .065, .05, .03], 10, knob=.3)

    # Machinery: chimneys, a light, and the joints the legs hang from
    for s in (-1, 1):
        cyl(rust, s * .40, .66, 1.2, .075, .78, .065, n=12); cyl(hull2, s * .40, .66, 1.98, .09, .06, n=12); cyl(black, s * .40, .66, 2.03, .06, .02, n=12, bevel=0)
        for q in (-1, 1):
            x, y, z = s * HIP[0], q * HIP[1], HIP[2]
            a = math.atan2(q * HIP[1], s * HIP[0])
            ball(flesh, x * .92, y * .92, z + .02, .23, lump=.25, seg=16)
            cyl(pale, x + math.cos(a) * .02, y + math.sin(a) * .02, z + .10, .24, .10, .17, n=10, bevel=.03, rot=(0, .35, a))
            cyl(paint, x + math.cos(a) * .05, y + math.sin(a) * .05, z + .19, .12, .04, n=10, rot=(0, .35, a))
    cyl(hull2, 0, -.06, 1.56, .36, .08, .33, n=16)

with part("turret", (0, -.06, 1.64), parent="trunk"):
    cyl(hull2, 0, 0, 0, .34, .06, n=16)
    box(hull, 0, .03, .05, .60, .64, .34, .06, top=.76); box(tint, 0, .02, .38, .24, .42, .05, .02)
    for s in (-1, 1):
        box(hull, s * .34, .05, .07, .12, .50, .24, .03, top=.8)
        tube(flesh, [(s * .34, .24, .0), (s * .44, .30, .14), (s * .26, .30, .24)], [.055, .065, .045], 9, knob=.25)
        tube(bone, [(s * .30, .30, .28), (s * .42, .12, .46), (s * .34, -.22, .52)], [.05, .04, .005], 9, knob=.25)
with part("barrel", parent="turret"):
    for s in (-1, 1):
        rod(hull2, (s * .15, -.18, .20), (s * .15, -.88, .27), .092, .075, n=14)
        rod(chrome, (s * .15, -.36, .218), (s * .15, -.46, .228), .108, n=14)
        rod(bone, (s * .15, -.84, .266), (s * .15, -1.00, .282), .125, .10, n=12); rod(black, (s * .15, -1.0, .282), (s * .15, -1.005, .2825), .062, n=10)

for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
    P = lambda p: (p[0] * sx, p[1] * sy, p[2])
    with part("thigh_%d" % (i + 1), P(HIP)):
        # Bare muscle on both sides of a steel bone, with a plate on the outside
        rod(hull2, (0, 0, 0), (0, 0, -UPPER), .07, .06)
        for x, r in ((-.11, .145), (.11, .15)):
            tube(flesh, [(x * .5, .02, .03), (x, .02, -UPPER * .4), (x * .4, .0, -UPPER * .95)], [.07, r, .045], 10, knob=.12)
        tube(flesh, [(0, .10, 0), (0, .14, -UPPER * .45), (0, .05, -UPPER)], [.08, .13, .05], 9)
        box(hull, 0, -.135, -UPPER * .82, .20, .07, UPPER * .66, .03, top=1.15); box(tint, 0, -.175, -UPPER * .6, .11, .03, UPPER * .3, .01)
        rod(chrome, (.14, -.06, -.05), (.10, -.07, -UPPER * .9), .024, n=8); rod(hull2, (.14, -.06, -.02), (.12, -.065, -UPPER * .45), .036, n=8)
    with part("shin_%d" % (i + 1), P(KNEE)):
        ball(bone, 0, -.02, 0, .125, (1, 1.1, 1), lump=.25, seg=14)
        cyl(bone, 0, -.08, .02, .06, .30, .004, n=8, bevel=0, rot=(.55, 0, 0), smooth=True)      # a spur at the knee
        tube(bone, [(0, 0, 0), (0, -.045, -LOWER * .35), (0, -.03, -LOWER * .7), (0, 0, -LOWER)], [.115, .095, .085, .10], 11, knob=.25)
        tube(flesh, [(0, .05, -.03), (0, .115, -LOWER * .3), (0, .05, -LOWER * .72)], [.07, .115, .035], 9, knob=.1)
        cyl(hull, 0, -.03, -LOWER * .80, .135, .22, .12, n=8, bevel=.02); cyl(paint, 0, -.03, -LOWER * .62, .125, .04, n=8, bevel=.01)
        for s in (-1, 1):
            rod(chrome, (s * .10, .03, -.08), (s * .09, .02, -LOWER * .8), .018, n=7); rod(hull2, (s * .10, .03, -.05), (s * .095, .025, -LOWER * .4), .028, n=7)
        tube(hose, [(.07, .10, -.02), (.13, .13, -LOWER * .4), (.08, .06, -LOWER * .75)], [.018] * 3, 7)
    with part("foot_%d" % (i + 1), P(FOOT)):
        cyl(hull2, 0, 0, -.15, .19, .10, .13, n=8, bevel=.02); ball(flesh, 0, .0, -.02, .11, (1, 1, .8), lump=.25, seg=12)
        for q in (-.75, 0, .75, math.pi):
            d = Vector((math.sin(q), -math.cos(q), 0))
            tube(bone, [d * .08 + Vector((0, 0, -.03)), d * .20 + Vector((0, 0, -.02)), d * .30 + Vector((0, 0, -.15))], [.055, .05, .006], 8)
export("juggernaut")
