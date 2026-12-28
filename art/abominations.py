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


def martyr(p):
    b = .03 * p.sway(0, 2)
    k = 1 + .12 * abs(p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .11, .04, .42 + b), (s * .13, f, .05 + up), .22, .21, (0, -1, .1), .075, .05, 7)
        ball(skin_low, s * .13, f - .04, .035 + up, .06, (.9, 1.5, .55), seg=8)
    ball(skin, 0, 0, .46 + b, .19, (1, 1, .8), seg=10)
    ball(core, 0, .04, .68 + b, .25 * k, (1, 1, 1.02), lump=.12, seg=12)
    for w in ((1, 0, 0), (0, 1, 0)):          # steel hoops hold it together, for now
        w = Vector(w); q = Vector((0, 0, 1)).cross(w)
        c = Vector((0, .04, .68 + b))
        tube(steel, [c + (q * math.cos(t) + Vector((0, 0, 1)) * math.sin(t)) * .262 * k for t in [i * math.pi / 6 - .2 for i in range(8)]], [.024] * 8, 5)
    cyl(hull2, 0, .04, .66 + .26 * k + b, .07, .05, n=8, bevel=0); lamp(0, .04, .74 + .26 * k + b, .035, red)
    ball(skin, 0, -.24, .50 + b, .10, (1, 1, .9), seg=8); box(visor, 0, -.33, .50 + b, .12, .03, .03, 0)
    for s in (-1, 1):
        sw = .12 * p.sway(.5 if s < 0 else 0)
        hand = (s * .27, -.16 + sw, .40 + b)
        limb(skin, (s * .18, -.02, .54 + b), hand, .15, .14, (s, .6, -.2), .045, .035, 6); ring(steel, hand, .035, .015, wide=.05)


def mender(p):
    b = .025 * p.sway(0, 2)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .09, .05, .48 + b), (s * .11, f + .02, .05 + up), .24, .24, (0, -1, .1), .065, .045, 7)
        box(hull2, s * .11, f - .02, up, .13, .22, .05, 0)
    tube(skin, [(0, .07, .46 + b), (0, .04, .70 + b), (0, -.03, .90 + b), (0, -.10, 1.0 + b)], [.13, .15, .13, .07], 9)
    ball(skin, 0, -.14, 1.05 + b, .10, (.9, 1, 1), seg=9)
    rod(steel, (0, -.18, 1.06 + b), (0, -.26, 1.06 + b), .075, n=10); rod(visor, (0, -.255, 1.06 + b), (0, -.27, 1.06 + b), .055, n=10)
    box(pale, 0, .22, .58 + b, .28, .14, .40, 0, top=.9)
    for s in (-1, 1):                         # what it mends with, in glass
        cyl(tint, s * .16, .24, .60 + b, .065, .04, n=9, bevel=0); cyl(cyan, s * .16, .24, .64 + b, .05, .26, n=9, bevel=0); cyl(tint, s * .16, .24, .90 + b, .065, .04, n=9, bevel=0)
    rod(steel, (0, .24, .95 + b), (0, .20, 1.25 + b), .022, n=6); ball(cyan, 0, .20, 1.28 + b, .05, seg=8)
    for s in (-1, 1):
        for i in range(2):                    # four thin arms with needles
            e = 1 if i else -1
            hand = Vector((s * (.26 + .08 * i), -.28 + .05 * i + .03 * p.sway(i * .25 + (0 if s < 0 else .5)), .66 + .26 * i + b)) + Vector((0, -.12 * p.hit, .05 * p.hit * e))
            limb(skin if i == 0 else steel, (s * .11, -.02, .74 + .12 * i + b), hand, .19, .20, (s, .5, .4), .035, .02, 6)
            spike(chrome, hand, hand + Vector((-s * .03, -.17, -.05)), .018)


def lobber(p):
    b = .03 * p.sway(0, 2)
    for s in (-1, 1):
        for i in range(2):
            f, up = p.foot(i * .5 + (0 if s < 0 else .5))
            y = -.20 + i * .46
            limb(skin_low, (s * .22, y * .8 + .03, .48 + b), (s * .36, y + f, .06 + up), .26, .26, (s, 0, .5), .105, .075, 8)
            ring(steel, (s * .36, y + f, .09 + up), .07, .02, wide=.10); cyl(hull2, s * .36, y + f, up, .11, .05, n=8, bevel=0)
    ball(skin, 0, .04, .56 + b, .32, (1, 1.2, .72), lump=.12, seg=12)
    ball(skin, 0, -.38, .54 + b, .13, (1.1, 1, .85), seg=9); box(steel, 0, -.42, .57 + b, .22, .16, .07, 0, top=.7); box(visor, 0, -.505, .565 + b, .15, .02, .03, 0)
    # A throat like a mortar, which jumps back as it heaves
    a = Vector((0, .20, .66 + b)); way = Vector((0, -.42, .90)).normalized()
    q = a - way * .10 * max(0, p.hit) + way * .05 * max(0, -p.hit)
    fat = 1 + .16 * max(0, -p.hit)
    tube(skin, [q - way * .06, q + way * .16, q + way * .36, q + way * .54], [.20, .225 * fat, .17, .19], 11)
    ring(steel, q + way * .10, .215, .025, way, .07); ring(tint, q + way * .54, .185, .035, way, .09)
    rod(acid, q + way * .56, q + way * .595, .165, n=11)
    for s in (-1, 1):
        ram((s * .24, .14, .62 + b), q + way * .42 + Vector((s * .20, 0, 0)), .045)
        ball(acid, s * .26, .36, .66 + b, .12, seg=9); ring(steel, (s * .26, .36, .66 + b), .115, .015, wide=.035)


creature("mauler", mauler, (.28, .5, .11), .5)
creature("spitter", spitter, (.26, .48, .12), .5)
creature("behemoth", behemoth, (.22, .70, .11), .55)
creature("stalker", stalker, (.42, .50, .20), .5)
creature("martyr", martyr, (.28, .42, .13), .5)
creature("mender", mender, (.24, .5, .09), .5, "work")
creature("lobber", lobber, (.20, .5, .09), .5)
