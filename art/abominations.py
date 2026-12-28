"""What the colony makes out of the natives: their flesh, bolted together with steel, driven by
fluid, and with cold lights for eyes."""
from motion import *

skin = mat("skin", (0.95, 0.90, 0.85), 0.5, tinted=True)
skin_low = mat("skin_low", (0.45, 0.42, 0.45), 0.55, tinted=True)
acid = mat("acid", (0.55, 1.0, 0.10), light=0.9, alive=True)
stitch = mat("stitch", (0.04, 0.03, 0.035), 0.8)
steel = hull


def lamp(x, y, z, r, m=visor):
    ball(m, x, y, z, r, seg=8)


def ring(m, c, r, thick, way=(0, 0, 1), wide=.05):
    """A band of steel around a limb or body."""
    c, way = Vector(c), Vector(way).normalized()
    rod(m, c - way * wide / 2, c + way * wide / 2, r + thick, n=12)


def ram(a, c, r):
    """A piston along a limb."""
    a, c = Vector(a), Vector(c)
    rod(dark, a, mix(a, c, .55), r, n=7); rod(chrome, mix(a, c, .55), c, r * .55, n=6)


def seam(pts, size=.03):
    """Stitches across a cut."""
    for a, c in zip(pts, pts[1:]):
        a, c = Vector(a), Vector(c)
        rod(stitch, a, c, size * .3, n=5)


def claws(hand, way, size, count=3, m=bone):
    hand, way = Vector(hand), Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    for i in range(count):
        o = (i - (count - 1) / 2) / max(1, count - 1) * 2
        spike(m, hand + side * o * size * .22, hand + way * size + side * o * size * .4, size * .16)


def mauler(p):
    b = .03 * p.sway(0, 2)
    d = -.10 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        k = limb(skin_low, (s * .16, .06, .52 + b), (s * .19, f + .02, .08 + up), .27, .26, (0, -1, .1), .115, .08, 8)
        ring(steel, (s * .19, f + .02, .12 + up), .08, .025, wide=.12); box(hull2, s * .19, f - .04, up, .19, .30, .08, 0)
    tube(skin, [(0, .08, .48 + b), (0, .05, .75 + b), (0, -.06 + d, 1.0 + b)], [.18, .27, .28], 11)
    box(steel, 0, -.31 + d, .72 + b, .34, .08, .26, 0, (.15, 0, 0), top=.8); box(tint, 0, -.355 + d, .79 + b, .20, .04, .12, 0, (.15, 0, 0))
    ball(skin, 0, -.24 + d, 1.12 + b, .13, (1, 1.05, .95), seg=9)
    box(steel, 0, -.27 + d, 1.10 + b, .23, .20, .07, 0); box(visor, 0, -.375 + d, 1.115 + b, .17, .03, .035, 0)
    seam([(-.12, -.18 + d, 1.22 + b), (0, -.21 + d, 1.25 + b), (.12, -.18 + d, 1.21 + b)])
    # One arm is its own, and the other is a hammer
    sw = .10 * p.sway()
    left = p.reach((-.42, -.10, .80), (-.40, -.22 - sw, .45 + b), (-.26, -.50, .62))
    limb(skin, (-.30, -.04 + d, 1.0 + b), left, .32, .30, (-1, .5, .1), .12, .08, 8); claws(left, (0, -.6, -.6), .15)
    fist = p.reach((.46, .02, 1.42), (.42, -.26 + sw, .46 + b), (.14, -.66, .52))
    e = limb(skin_low, (.32, -.04 + d, 1.02 + b), fist, .33, .32, (1, .5, .1), .11, .08, 8)
    ball(tint, .33, -.03 + d, 1.00 + b, .175, (1, 1.1, .95), seg=10, cut=0); ram(e + Vector((.08, 0, .05)), fist + Vector((.09, 0, .06)), .04)
    w = (fist - e).normalized()
    rod(steel, fist - w * .08, fist + w * .20, .15, n=9); rod(paint, fist + w * .20, fist + w * .24, .155, n=9); rod(hull2, fist + w * .24, fist + w * .27, .12, n=9)
    for s in (-1, 1):
        cyl(steel, s * .09, .28, .82 + b, .06, .26, n=8, bevel=0); cyl(fluid, s * .09, .345, .87 + b, .025, .16, n=6, bevel=0)


def spitter(p):
    b = .03 * p.sway(0, 2)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        k = Vector((s * .13, .20 + f, .22 + up))
        limb(skin_low, (s * .09, .04, .60 + b), k, .27, .25, (0, -1, .1), .07, .04, 7)
        rod(steel, k, (s * .13, f + .02, .05 + up), .035, n=7); box(hull2, s * .13, f - .02, up, .12, .22, .05, 0)
    ball(skin, 0, .08, .70 + b, .18, (.95, 1.25, .9), seg=10)
    ring(steel, (0, .10, .70 + b), .165, .02, (0, 1, .1), .07)
    # The acid it is full of shines through its throat
    head = p.reach((0, .02, 1.36), (0, -.12, 1.36 + b), (0, -.34, 1.22))
    n1, n2 = Vector((0, -.10, .84 + b)), mix((0, -.10, .84 + b), head, .55) + Vector((0, -.05, 0))
    tube(skin, [(0, -.02, .74 + b), n1, n2, head], [.12, .10, .085, .08], 9)
    puff = .115 + .05 * max(0, -p.hit)
    ball(acid, n2.x, n2.y - .06, n2.z - .03, puff, (.9, .9, 1.3), seg=9)
    ring(steel, n1 + Vector((0, .01, .02)), .10, .02, (0, -.2, 1), .05)
    ball(skin, *head, .115, (.9, 1.1, .85), seg=9)
    m = head + Vector((0, -.09, -.01))
    rod(steel, m, m + Vector((0, -.15, -.02)), .055, .075, n=9); rod(acid, m + Vector((0, -.145, -.02)), m + Vector((0, -.155, -.02)), .055, n=9)
    for s in (-1, 1):
        lamp(head.x + s * .075, head.y - .07, head.z + .055, .025)
    cyl(steel, 0, .30, .66 + b, .10, .05, n=9, bevel=0); cyl(acid, 0, .30, .71 + b, .085, .22, n=9, bevel=0); cyl(tint, 0, .30, .93 + b, .10, .05, n=9, bevel=0)
    tube(hose, [(0, .30, .98 + b), (0, .22, 1.12 + b), tuple(head + Vector((0, .10, .04)))], [.022] * 3, 6)


def behemoth(p):
    b = .035 * p.sway(0, 2)
    d = -.30 * p.hit if p.hit > 0 else .16 * -p.hit
    for s in (-1, 1):
        for i in range(2):
            f, up = p.foot(i * .5 + (0 if s < 0 else .5) + .1 * i)
            y = -.16 + i * .66
            limb(skin_low, (s * .34, y, .90 + b), (s * .42, y + f, .12 + up), .44, .42, (s * .5, -.6 if i == 0 else .6, .1), .19, .14, 9)
            ring(steel, (s * .42, y + f, .16 + up), .14, .03, wide=.16); cyl(hull2, s * .42, y + f, up, .20, .09, n=9, bevel=0)
    tube(skin, [(0, .66, .92 + b), (0, .36, 1.10 + b), (0, -.10 + d * .5, 1.24 + b), (0, -.36 + d, 1.10 + b)], [.28, .42, .44, .24], 12)
    for y, r in ((.44, .40), (.12, .445)):
        ring(steel, (0, y, 1.12 + b + (.44 - y) * .3), r, .02, (0, 1, -.2), .09)
    for i in range(4):
        spike(bone, (0, .66 - i * .24, 1.36 + b + i * .07), (0, .78 - i * .24, 1.72 + b + i * .05), .07)
    # The gate: a wall of steel with ribs of bone grown through it
    y = -.66 + d
    for s in (-1, 1):
        box(steel, s * .31, y, .26 + b, .58, .12, 1.36, 0, (.06, 0, -s * .22), top=.92)
        box(tint, s * .31, y - .065, 1.24 + b, .46, .06, .16, 0, (.06, 0, -s * .22))
        box(hull2, s * .33, y - .06, .34 + b, .44, .06, .12, 0, (.06, 0, -s * .22))
        lamp(s * .20, y - .12, 1.16 + b, .035)
        for i in range(2):
            x = s * (.20 + i * .24)
            horn(bone, [(x, y - .04, .60 + b), (x * 1.05, y - .24, .84 + b), (x * 1.08, y - .42, 1.16 + b)], .065, 8)
        ram((s * .34, -.10, 1.12 + b), (s * .34, y + .08, .92 + b), .07)
    box(old, 0, y - .06, .22 + b, .16, .14, 1.46, 0, (.06, 0, 0), top=.7)


old = mat("old", (0.50, 0.40, 0.26), 0.7)


def stalker(p):
    b = .04 * p.sway(0, 2)
    d = -.12 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        k = Vector((s * .12, .30 + f, .30 + up))
        limb(skin, (s * .10, .10, .74 + b), k, .32, .32, (0, -1, .1), .085, .04, 7)
        rod(chrome, k, (s * .12, f + .04, .04 + up), .028, n=7); ball(hull2, *k, .045, seg=8); claws((s * .12, f + .05, .04 + up), (0, -1, -.1), .13, 2, chrome)
    tube(skin, [(0, .52, .84 + b), (0, .22, .80 + b), (0, -.08 + d, .92 + b), (0, -.24 + d, 1.10 + b)], [.02, .12, .14, .07], 9)
    for i in range(4):
        box(steel, 0, .24 - i * .11 + d * i / 4, .90 + b + i * .035, .15, .09, .05, 0, (-.2, 0, 0), top=.6)
    h = Vector((0, -.36 + d, 1.18 + b))
    ball(skin, *h, .10, (.75, 1.6, .75), seg=9)
    box(steel, 0, h.y - .02, h.z + .035, .13, .24, .05, 0, top=.6); box(visor, 0, h.y - .12, h.z + .02, .12, .06, .03, 0)
    for s in (-1, 1):
        horn(tint, [(s * .05, h.y + .06, h.z + .06), (s * .10, h.y + .22, h.z + .15), (s * .12, h.y + .38, h.z + .14)], .025)
        off = 1 if s > 0 else .55
        rest = Vector((s * .24, -.36 + .05 * p.sway(0 if s < 0 else .5), .84 + b))
        hand = p.reach((s * .34, .02, 1.22), rest, (s * .10, -.55, .80)) if s > 0 else p.reach((s * .3, -.5, .8), rest, (s * .32, -.12, 1.0))
        limb(skin, (s * .13, -.08 + d, .98 + b), hand, .24, .24, (s, .6, .1), .055, .035, 7)
        ring(steel, hand, .035, .02, (0, 1, 0), .08)
        a = (Vector((s * -.05, -1, -.35)) if p.hit >= 0 or s < 0 else Vector((s * .2, -.5, 1))).normalized()
        mesh("blade", [hand + Vector((0, 0, .05)), hand - Vector((0, 0, .06)), hand + a * .48, hand + a * .22 + Vector((0, 0, .08)), hand + Vector((s * .025, 0, 0)), hand - Vector((s * .025, 0, 0))],
             [(0, 3, 4), (3, 2, 4), (2, 1, 4), (1, 0, 4), (3, 0, 5), (2, 3, 5), (1, 2, 5), (0, 1, 5)], chrome)


LUGS = 6
TREAD = .34                                   # radius of a wheel
ROLL = 2 * math.tau / LUGS                    # how far wheels turn in one stride


def wheel(x, y, z, r, wide, turn, m=dark):
    """A wheel across, with lugs that show how it turns."""
    rod(m, (x - wide / 2, y, z), (x + wide / 2, y, z), r * .90, n=14)
    out = 1 if x > 0 else -1
    rod(steel, (x + out * wide * .5, y, z), (x + out * wide * .62, y, z), r * .55, n=10); rod(tint, (x + out * wide * .62, y, z), (x + out * wide * .72, y, z), r * .20, n=8)
    for i in range(LUGS):
        t = turn + i * math.tau / LUGS
        box(steel, x, y + math.cos(t) * r * .90, z + math.sin(t) * r * .90 - r * .11, wide * 1.04, r * .22, r * .22, 0, (t, 0, 0))


def wagon(p, length=1.70):
    """What vehicles ride on. Returns how high its bed is."""
    b = .012 * p.sway(0, 3)
    turn = (p.walk or 0) * ROLL
    for s in (-1, 1):
        for y in (-length * .31, length * .31):
            wheel(s * .70, y, TREAD, TREAD, .26, turn)
            ram((s * .52, y * .55, .60 + b), (s * .56, y, TREAD + .04), .05)
        box(steel, s * .44, 0, .42 + b, .16, length, .16, 0); box(paint, s * .53, 0, .47 + b, .03, length * .5, .06, 0)
    box(hull2, 0, 0, .46 + b, .80, length * .94, .14, 0)
    box(steel, 0, -length * .47, .36 + b, 1.10, .12, .26, 0, (-.2, 0, 0), top=.85)
    for s in (-1, 1):
        lamp(s * .40, -length * .52, .50 + b, .045)
    return .60 + b


def martyr(p):
    r = .70
    turn = (p.walk or 0) * math.pi / 2
    k = 1 + .07 * abs(p.hit)
    way = lambda t: Vector((0, math.cos(t + turn), math.sin(t + turn)))
    c = Vector((0, 0, r))
    ball(core, *c, .47 * k, (1.02, 1, 1), lump=.10, seg=14)
    for s in (-1, 1):                         # it runs on two hoops, bolted through the meat
        tube(steel, [c + Vector((s * .50, 0, 0)) + way(i * math.tau / 16) * (r - .05) for i in range(17)], [.055] * 17, 6)
        for i in range(8):
            q = c + Vector((s * .50, 0, 0)) + way(i * math.tau / 8) * r
            ball(dark, *q, .05, seg=5)
        for i in range(4):
            t = i * math.pi / 2
            rod(chrome, c + Vector((s * .44, 0, 0)) + way(t) * .16, c + Vector((s * .50, 0, 0)) + way(t) * (r - .06), .028, n=6)
            tube(skin, [c + Vector((s * .16, 0, 0)) + way(t + .5) * .42 * k, c + Vector((s * .36, 0, 0)) + way(t + .4) * .47, c + Vector((s * .50, 0, 0)) + way(t + .3) * .62], [.10, .06, .04], 6)
        rod(tint, c + Vector((s * .44, 0, 0)), c + Vector((s * .64, 0, 0)), .15, n=10); rod(red, c + Vector((s * .64, 0, 0)), c + Vector((s * .67, 0, 0)), .07, n=8)
    for i in range(4):
        q = c + way(i * math.pi / 2 + .8) * .45 * k
        rod(hull2, q, q + way(i * math.pi / 2 + .8) * .10, .09, n=8); lamp(*(q + way(i * math.pi / 2 + .8) * .12), .05, red)
        blister(c + way(i * math.pi / 2 + .2) * .46 * k + Vector((.2, 0, 0)), .07, way(i * math.pi / 2 + .2))
    # A yoke that doesn't turn, with what is left of a face to steer by
    for s in (-1, 1):
        tube(hull2, [c + Vector((s * .70, 0, 0)), c + Vector((s * .68, -.50, .10)), c + Vector((s * .22, -.80, .10))], [.05, .045, .045], 6)
    ball(skin, 0, -.80, r + .10, .16, (1.2, .8, .9), seg=9); box(steel, 0, -.86, r + .14, .30, .12, .07, 0); box(visor, 0, -.925, r + .115, .22, .02, .04, 0)


def mender(p):
    z = wagon(p)
    # The cabin in front, and a table behind it with somebody on it
    box(pale, 0, -.50, z, .92, .52, .56, 0, top=.86); box(visor, 0, -.755, z + .30, .56, .03, .12, 0, (-.12, 0, 0)); box(tint, 0, -.50, z + .56, .50, .34, .06, 0)
    box(steel, 0, .32, z, .80, 1.00, .08, 0); box(pale, 0, .32, z + .08, .66, .90, .06, 0)
    tube(skin, [(0, .02, z + .24), (0, .24, z + .30), (0, .48, z + .25), (0, .70, z + .18)], [.13, .19, .15, .07], 9)
    seam([(-.08, .12, z + .44), (.02, .26, z + .49), (.08, .42, z + .43)], .04)
    for s in (-1, 1):
        limb(skin_low, (s * .14, .20, z + .28), (s * .30, .52, z + .16), .22, .20, (s, 0, .4), .06, .04, 6)
        for y in (.06, .36, .66):             # what it mends with, in glass
            cyl(tint, s * .50, y, z + .02, .10, .05, n=9, bevel=0); cyl(cyan, s * .50, y, z + .07, .078, .34, n=9, bevel=0); cyl(tint, s * .50, y, z + .41, .10, .05, n=9, bevel=0)
        tube(hose, [(s * .50, .06, z + .46), (s * .40, -.10, z + .74), (s * .16, -.02, z + .92)], [.03] * 3, 5)
    # Four arms on a mast lean over the table
    rod(steel, (0, -.18, z), (0, -.14, z + 1.02), .07, n=8); ball(tint, 0, -.14, z + 1.02, .13, seg=9); lamp(0, -.02, z + 1.10, .07, cyan)
    for s in (-1, 1):
        for i in range(2):
            t = p.hit * (1 if i else -1)
            hand = Vector((s * (.10 + .12 * i), .16 + .30 * i, z + .62 - .12 * t))
            limb(steel if i else skin, (s * .08, -.12, z + 1.0), hand, .34, .36, (s, 0, .6), .045, .03, 6)
            spike(chrome, hand, hand + Vector((-s * .04, .02, -.17)), .024)


def lobber(p):
    z = wagon(p)
    # A throat like a siege mortar, which jumps back as it heaves
    a = Vector((0, .30, z + .22)); way = Vector((0, -.46, .88)).normalized()
    q = a - way * .20 * max(0, p.hit) + way * .08 * max(0, -p.hit)
    fat = 1 + .16 * max(0, -p.hit)
    ball(skin, 0, .30, z + .22, .40, (1.05, 1.15, .85), lump=.12, seg=13)
    tube(skin, [q, q + way * .28, q + way * .60, q + way * .92], [.30, .34 * fat, .25, .29], 12)
    ring(steel, q + way * .18, .32, .03, way, .10); ring(steel, q + way * .55, .255, .03, way, .07); ring(tint, q + way * .92, .285, .05, way, .13)
    rod(acid, q + way * .94, q + way * .985, .25, n=12)
    for i in range(5):                        # teeth around its mouth
        t = i * math.tau / 5
        o = way.orthogonal().normalized(); o2 = way.cross(o)
        e = q + way * .97 + (o * math.cos(t) + o2 * math.sin(t)) * .29
        spike(bone, e, e + way * .17 - (o * math.cos(t) + o2 * math.sin(t)) * .06, .05)
    for s in (-1, 1):
        ram((s * .42, .02, z + .02), q + way * .56 + Vector((s * .27, 0, 0)), .06)
        ball(acid, s * .34, .66, z + .20, .19, (1, 1, 1.1), seg=10); ring(steel, (s * .34, .66, z + .20), .185, .02, wide=.05)
        tube(hose, [(s * .34, .66, z + .40), (s * .30, .54, z + .56), (s * .18, .40, z + .50)], [.035] * 3, 5)
        box(steel, s * .36, -.44, z, .30, .50, .22, 0, top=.8)
    # The gunner is part of it from the waist down
    ball(skin, 0, -.52, z + .10, .19, (1.1, 1, 1), seg=9); ball(skin, 0, -.56, z + .34, .13, seg=9); box(steel, 0, -.60, z + .37, .25, .18, .08, 0); box(visor, 0, -.70, z + .355, .18, .02, .04, 0)
    drip(tuple(q + way * .86 + Vector((0, -.22, 0))), .22, .03)


def strider(p):
    b = .03 * p.sway(0, 2)
    lean = -.12 * max(0, p.hit) + .06 * max(0, -p.hit)
    # Four legs of pistons, with muscle grown around the thighs
    for s in (-1, 1):
        for i, y in enumerate((-.42, .42)):
            f, up = p.foot((0 if s < 0 else .5) + .5 * i)
            hip = Vector((s * .36, y * .75, 1.22 + b)); foot = Vector((s * .66, y * 1.12 + f * .9, .10 + up))
            k = bend(hip, foot, .72, .80, (s, y * 1.2, .9))
            tube(skin_low, [hip, mix(hip, k, .5), k], [.17, .18, .10], 9); ring(steel, mix(hip, k, .84), .115, .03, k - hip, .10)
            rod(steel, k, mix(k, foot, .55), .085, n=8); rod(chrome, mix(k, foot, .5), foot, .05, n=7); ball(tint, *k, .125, seg=8)
            ram(hip + Vector((0, 0, .16)), k + Vector((0, 0, .10)), .045)
            cyl(hull2, foot.x, foot.y, up, .19, .10, r2=.12, n=8, bevel=0)
            for t in (-.7, .7):
                spike(steel, foot + Vector((0, -.08, -.02)), foot + Vector((t * .26, -.26, -.07)), .05)
    # The hull
    box(steel, 0, .04 + lean, 1.10 + b, .92, 1.30, .36, 0, top=.92); box(hull2, 0, .10 + lean, 1.46 + b, .72, .96, .26, 0, top=.80)
    box(tint, 0, -.60 + lean, 1.22 + b, .60, .12, .28, 0, (-.35, 0, 0), top=.85); box(visor, 0, -.60 + lean, 1.52 + b, .44, .05, .07, 0, (-.3, 0, 0))
    for s in (-1, 1):
        box(paint, s * .455, .10 + lean, 1.26 + b, .03, .70, .07, 0); cyl(steel, s * .20, .66 + lean, 1.40 + b, .09, .50, n=8, bevel=0); cyl(fluid, s * .20, .745 + lean, 1.46 + b, .04, .30, n=6, bevel=0)
    sheet(skin, [(-.44, -.16 + lean, 1.80 + b), (-.44, .20 + lean, 1.74 + b), (-.40, .52 + lean, 1.62 + b)], [(.10, -.10 + lean, 1.73 + b), (.14, .22 + lean, 1.73 + b), (.10, .54 + lean, 1.70 + b)], .04)
    # A gun on one shoulder, which kicks
    kick = .16 * max(0, p.hit)
    g = Vector((.40, -.02 + lean, 1.86 + b))
    cyl(steel, .40, -.02 + lean, 1.64 + b, .15, .14, n=9, bevel=0); box(steel, *(g + Vector((0, .06 + kick, -.12))), .30, .56, .28, 0, top=.85)
    rod(dark, g + Vector((0, -.20 + kick, .02)), g + Vector((0, -.80 + kick, .02)), .065, n=9); rod(tint, g + Vector((0, -.74 + kick, .02)), g + Vector((0, -.92 + kick, .02)), .095, n=9); rod(cyan, g + Vector((0, -.915 + kick, .02)), g + Vector((0, -.93 + kick, .02)), .06, n=8)
    # And an arm that was grown for something bigger
    a = Vector((-.46, -.08 + lean, 1.66 + b))
    hand = p.reach((-1.10, .10, 1.96), (-.74, -.78 - .06 * p.sway(), .98 + b), (.36, -1.12, .92))
    ball(skin, *a, .27, (1, 1.1, .95), seg=11, lump=.10); ring(steel, a + Vector((-.10, -.06, 0)), .21, .03, (-1, -.6, 0), .09)
    e = limb(skin, a, hand, .66, .66, (-1, .1, .5), .19, .13, 10); ram(a + Vector((-.06, 0, .20)), e + Vector((0, 0, .16)), .05)
    ring(steel, mix(e, hand, .55), .145, .025, hand - e, .10); claws(hand, (hand - e) + Vector((0, -.1, -.15)), .38, 4)
    seam([a + Vector((-.05, -.24, .14)), a + Vector((-.02, -.28, 0)), a + Vector((.02, -.25, -.14))], .05)


creature("mauler", mauler, (.28, .5, .11), .5)
creature("spitter", spitter, (.26, .48, .12), .5)
creature("behemoth", behemoth, (.22, .70, .11), .55)
creature("stalker", stalker, (.42, .50, .20), .5)
creature("martyr", martyr, (.70 * math.pi / 2 * .25, .5, 0), .5)
creature("mender", mender, (TREAD * ROLL * .25, .5, 0), .5, "work")
creature("lobber", lobber, (TREAD * ROLL * .25, .5, 0), .5)
creature("strider", strider, (.36, .6, .22), .5)
