"""What the colony makes out of the natives: their flesh, bolted together with steel, driven by
fluid, and with cold lights for eyes."""
from motion import *

skin = mat("skin", (0.95, 0.90, 0.85), 0.5, tinted=True)
skin_low = mat("skin_low", (0.45, 0.42, 0.45), 0.55, tinted=True)
acid = mat("acid", (0.55, 1.0, 0.10), light=0.9, alive=True)
stitch = mat("stitch", (0.04, 0.03, 0.035), 0.8)
orange = mat("orange", (1.0, 0.45, 0.05), light=0.9)
stone = mat("stone", (0.27, 0.29, 0.33), 0.85)
old = mat("old", (0.50, 0.40, 0.26), 0.7)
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
    with p.graft("1"):                        # Iron Fists
        for i in range(4):
            o = Vector((math.cos(i * 1.57), 0, math.sin(i * 1.57))) * .11
            spike(chrome, fist + w * .20 + o, fist + w * .42 + o * 1.3, .05)
        rod(steel, left + Vector((0, .05, .05)), left - Vector((0, .08, .08)), .115, n=8); claws(left, (0, -.6, -.6), .28, 3, chrome)
    with p.graft("2"):                        # Hide
        for s in (-1, 1):
            for i in range(3):
                ball(old, s * (.12 + .10 * i), .10 + .05 * i + d * .5, 1.16 + b - .13 * i, .15, (1, 1.2, .5), seg=7)
        for i in range(3):
            spike(bone, (0, .24, 1.10 + b - .16 * i), (0, .44, 1.20 + b - .16 * i), .05)
    with p.graft("3a"):                       # Frenzy
        for s in (-1, 1):
            cyl(red, s * .20, .30, .92 + b, .055, .24, n=8, bevel=0); tube(hose, [(s * .20, .30, 1.16 + b), (s * .24, .12 + d * .5, 1.30 + b), (s * .10, -.12 + d, 1.18 + b)], [.024] * 3, 5)
            spike(chrome, (s * .28, .02 + d, 1.18 + b), (s * .40, .10 + d, 1.46 + b), .04)
    with p.graft("3b"):                       # Wall of Flesh
        ball(skin, 0, -.16 + d * .6, .70 + b, .27, (1.15, 1, .95), lump=.10, seg=11)
        for s in (-1, 1):
            ball(skin, s * .30, .06, .84 + b, .17, (.9, 1.1, 1.3), lump=.10, seg=8); seam([(s * .22, -.36 + d * .6, .84 + b), (s * .26, -.34 + d * .6, .68 + b), (s * .20, -.36 + d * .6, .54 + b)], .05)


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
    with p.graft("1"):                        # Bile
        for s in (-1, 1):
            ball(acid, s * .17, .16, .84 + b, .105, (1, 1.1, 1.1), seg=8); ring(steel, (s * .17, .16, .84 + b), .10, .014, wide=.03)
    with p.graft("2"):                        # Long Throat
        rod(steel, m + Vector((0, -.12, -.02)), m + Vector((0, -.42, -.06)), .045, .04, n=9); rod(tint, m + Vector((0, -.40, -.056)), m + Vector((0, -.47, -.066)), .065, n=9)
        rod(chrome, n2 + Vector((0, .02, .06)), head + Vector((0, .05, .10)), .022, n=6)
    with p.graft("3a"):                       # Acid
        for s in (-1, 1):
            cyl(acid, s * .13, .33, .72 + b, .055, .30, n=8, bevel=0); cyl(steel, s * .13, .33, 1.02 + b, .065, .04, n=8, bevel=0)
        ring(tint, m + Vector((0, -.13, -.02)), .07, .025, (0, -1, -.1), .05); drip(tuple(m + Vector((0, -.15, -.05))), .16, .025)
    with p.graft("3b"):                       # Volley
        h2 = head + Vector((.17, .05, -.10)); tube(skin, [n1 + Vector((.05, .02, 0)), n2 + Vector((.13, .04, -.04)), h2], [.07, .06, .06], 8)
        ball(skin, *h2, .085, (.9, 1.1, .85), seg=8); rod(steel, h2 + Vector((0, -.06, 0)), h2 + Vector((0, -.18, -.02)), .04, .055, n=8); rod(acid, h2 + Vector((0, -.175, -.02)), h2 + Vector((0, -.185, -.02)), .04, n=8)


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
    with p.graft("1"):                        # Muscle
        for s in (-1, 1):
            ball(skin, s * .34, -.22 + d * .6, 1.34 + b, .22, (1, 1.3, .8), lump=.10, seg=10); ram((s * .46, .20, 1.30 + b), (s * .46, y + .10, 1.10 + b), .05)
    with p.graft("2"):                        # Plating
        for s in (-1, 1):
            for i in range(3):
                box(steel, s * .36, .56 - i * .32, 1.12 + b + i * .07, .07, .28, .40, 0, (0, s * .5, 0), top=.9); box(tint, s * .41, .56 - i * .32, 1.28 + b + i * .07, .03, .20, .06, 0, (0, s * .5, 0))
    with p.graft("3a"):                       # Quake
        for s in (-1, 1):
            rod(steel, (s * .40, .52, 1.10 + b), (s * .86, .80 - d * .6, .98 + b), .07, n=8); rod(hull2, (s * .74, .72 - d * .6, 1.0 + b), (s * 1.02, .90 - d * .6, .94 + b), .19, n=9); rod(tint, (s * .98, .87 - d * .6, .95 + b), (s * 1.05, .92 - d * .6, .93 + b), .20, n=9)
    with p.graft("3b"):                       # Devourer
        ball(core, 0, y + .02, .74 + b, .24, (1, .6, 1.2), seg=10)
        for i in range(8):
            t = i * math.tau / 8; o = Vector((math.cos(t) * .24, -.14, math.sin(t) * .30))
            spike(bone, Vector((0, y, .74 + b)) + o, Vector((0, y - .16, .74 + b)) + o * .45, .05)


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
    with p.graft("1"):                        # Long Legs
        for s in (-1, 1):
            f, up = p.foot(0 if s < 0 else .5)
            k = Vector((s * .12, .30 + f, .30 + up))
            rod(steel, k + Vector((0, .06, .10)), (s * .12, f + .12, .02 + up), .02, n=6); ram((s * .13, .14, .82 + b), k + Vector((0, .04, .04)), .035); ball(tint, *k, .062, seg=8)
    with p.graft("2"):                        # Keen Eyes
        for s in (-1, 1):
            rod(steel, h + Vector((s * .06, .02, .07)), h + Vector((s * .08, -.05, .16)), .022, n=6); lamp(h.x + s * .08, h.y - .07, h.z + .18, .048)
        rod(chrome, h + Vector((0, .08, .08)), h + Vector((0, .14, .40)), .010, n=5)
    with p.graft("3a"):                       # Pack
        for i in range(3):
            spike(bone, (0, .26 - i * .14 + d * i / 4, .94 + b + i * .04), (0, .36 - i * .14 + d * i / 4, 1.14 + b + i * .05), .035)
        rod(steel, (0, .10, .96 + b), (0, .20, 1.46 + b), .014, n=5); box(tint, .09, .20, 1.30 + b, .18, .02, .14, 0)
    with p.graft("3b"):                       # Ghost
        for s in (-1, 1):
            sheet(dark, [(s * .03, -.10 + d, 1.16 + b), (s * .20, .06 + d * .5, 1.02 + b), (s * .24, .30, .84 + b)], [(s * .02, .02 + d, 1.10 + b), (s * .06, .26, .96 + b), (s * .10, .50, .78 + b)], .025)
        ball(dark, h.x, h.y + .05, h.z + .03, .125, (.85, 1.3, .8), seg=8)


def marksman(p):
    b = .03 * p.sway(0, 2)
    back = .10 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .10, .06, .66 + b), (s * .13, f + .02, .06 + up), .34, .32, (0, -1, .1), .075, .045, 7); box(hull2, s * .13, f - .03, up, .11, .24, .06, 0)
    tube(skin, [(0, .06, .62 + b), (0, .04, .84 + b), (0, .02, 1.06 + b)], [.12, .16, .15], 10)
    box(steel, 0, -.10, .80 + b, .24, .07, .24, 0, (.08, 0, 0), top=.85); box(tint, 0, .19, .82 + b, .22, .06, .22, 0)
    # One eye is a lens, and the head leans to it
    h = Vector((.03, -.08, 1.22 + b)); ball(skin, *h, .105, (.9, 1.1, 1), seg=9)
    rod(steel, h + Vector((.04, -.06, .02)), h + Vector((.04, -.20, .02)), .045, n=8); rod(visor, h + Vector((.04, -.195, .02)), h + Vector((.04, -.21, .02)), .036, n=8)
    box(tint, 0, h.y + .03, h.z + .07, .19, .19, .06, 0, top=.7)
    # The rifle is as long as they are tall, and grown into one shoulder
    a = Vector((.13, .22 + back, 1.05 + b)); m = Vector((.09, -.86 + back, 1.10 + b))
    limb(skin, (.18, .02, 1.03 + b), (.15, -.06 + back, 1.00 + b), .16, .16, (1, .4, -.4), .06, .045, 6); limb(skin, (-.16, 0, 1.02 + b), (.08, -.40 + back, 1.02 + b), .24, .26, (-1, -.2, -.5), .055, .04, 7)
    box(steel, .13, .06 + back, .98 + b, .08, .36, .13, 0); rod(dark, mix(a, m, .35), m, .024, n=7); rod(tint, mix(a, m, .90), m, .036, n=7)
    ball(skin, .15, .16 + back, 1.04 + b, .08, (1, 1.5, .9), seg=7); lamp(.13, .02 + back, 1.15 + b, .025)
    with p.graft("1"):                        # Rifled Barrel
        rod(chrome, m + Vector((0, .20, 0)), m + Vector((0, -.22, .02)), .030, n=8); rod(tint, m + Vector((0, -.18, .02)), m + Vector((0, -.28, .02)), .05, n=8); rod(steel, (.11, -.45 + back, 1.07 + b), (.11, -.45 + back, .84 + b), .014, n=5)
    with p.graft("2"):                        # Quick Hands
        cyl(steel, .24, .02 + back, .92 + b, .075, .16, n=9, bevel=0); cyl(fluid, .24, .02 + back, 1.08 + b, .05, .02, n=8, bevel=0)
        for s in (-1, 1):
            ram((s * .19, .04, 1.08 + b), (s * .20, -.18 + back, .98 + b), .03)
    with p.graft("3a"):                       # Piercer
        for t in (.30, .48, .66):
            ring(cyan, mix(a, m, t), .034, .03, m - a, .05)
        rod(steel, (.13, .16 + back, .92 + b), (.13, .34 + back, .78 + b), .05, n=7)
    with p.graft("3b"):                       # Marker
        rod(steel, (.11, -.02 + back, 1.18 + b), (.11, -.34 + back, 1.21 + b), .045, n=8); rod(red, (.11, -.335 + back, 1.21 + b), (.11, -.36 + back, 1.212 + b), .038, n=8)
        rod(steel, (-.14, .16, 1.0 + b), (-.18, .22, 1.58 + b), .014, n=5); lamp(-.18, .22, 1.60 + b, .035, red)


def bulwark(p):
    b = .03 * p.sway(0, 2)
    d = -.12 * max(0, p.hit) + .06 * max(0, -p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .17, .20, .56 + b), (s * .22, .16 + f, .08 + up), .29, .27, (0, -1, .1), .13, .09, 8); box(hull2, s * .22, .12 + f, up, .20, .30, .09, 0)
    tube(skin, [(0, .22, .52 + b), (0, .20, .80 + b), (0, .10 + d, 1.02 + b)], [.19, .27, .24], 11)
    ball(skin, 0, -.02 + d, 1.16 + b, .12, (1, 1, .9), seg=8); box(steel, 0, -.03 + d, 1.17 + b, .24, .22, .09, 0, top=.8)
    # The shield is as wide as a cell, and closes with those beside it
    y = -.34 + d
    for s in (-1, 1):
        box(steel, s * .235, y, .10 + b, .47, .08, 1.12, 0, (.06, 0, -s * .16), top=.96); box(hull2, s * .235, y - .045, .22 + b, .37, .04, .80, 0, (.06, 0, -s * .16)); box(tint, s * .235, y - .06, 1.02 + b, .40, .05, .12, 0, (.06, 0, -s * .16))
        limb(skin, (s * .26, .08 + d, 1.00 + b), (s * .20, y + .08, .74 + b), .24, .24, (s, .5, -.2), .10, .07, 7); ram((s * .10, .10 + d, .92 + b), (s * .14, y + .06, .50 + b), .045)
        cyl(steel, s * .11, .44, .70 + b, .07, .34, n=8, bevel=0)
    box(old, 0, y - .07, .10 + b, .12, .09, 1.20, 0, (.06, 0, 0), top=.7); box(visor, 0, y - .13, 1.12 + b, .10, .03, .03, 0)
    with p.graft("1"):                        # Thicker Shields
        for s in (-1, 1):
            for z in (.30, .62):
                box(steel, s * .24, y - .09, z + b, .36, .07, .24, 0, (.06, 0, -s * .16), top=.9)
            box(steel, s * .25, y, 1.20 + b, .40, .07, .14, 0, (.06, 0, -s * .16), top=.8); box(tint, s * .25, y - .02, 1.32 + b, .28, .07, .04, 0, (.06, 0, -s * .16))
    with p.graft("2"):                        # Spikes
        for s in (-1, 1):
            for i in range(3):
                horn(bone, [(s * (.12 + .13 * i), y - .08, .44 + b + .20 * (i % 2)), (s * (.13 + .14 * i), y - .24, .56 + b + .20 * (i % 2)), (s * (.14 + .15 * i), y - .40, .80 + b + .20 * (i % 2))], .05, 6)
    with p.graft("3a"):                       # Anchor
        for s in (-1, 1):
            ram((s * .30, .24, .70 + b), (s * .44, .52, .16), .07); box(steel, s * .44, .54, 0, .20, .26, .08, 0); spike(steel, (s * .44, .58, .10), (s * .46, .66, -.04), .06)
        box(steel, 0, y - .03, .02, 1.0, .16, .10, 0)
    with p.graft("3b"):                       # Wide Stance
        for s in (-1, 1):
            box(steel, s * .60, y + .10, .16 + b, .34, .07, .94, 0, (.06, 0, -s * .55), top=.92); box(tint, s * .61, y + .06, .94 + b, .28, .05, .10, 0, (.06, 0, -s * .55)); ram((s * .34, y + .12, .60 + b), (s * .62, y + .20, .60 + b), .04)


def breaker(p):
    b = .03 * p.sway(0, 2)
    d = -.14 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .16, .08, .60 + b), (s * .20, f + .02, .08 + up), .31, .30, (0, -1, .1), .13, .08, 8); box(hull2, s * .20, f - .05, up, .18, .30, .08, 0); ring(steel, (s * .20, f + .02, .14 + up), .085, .02, wide=.08)
    tube(skin, [(0, .10, .56 + b), (0, .10, .84 + b), (0, -.04 + d, 1.14 + b)], [.17, .24, .30], 11)
    box(steel, 0, -.16 + d, .56 + b, .32, .16, .12, 0); ball(skin, 0, -.24 + d, 1.26 + b, .12, (.95, 1.05, .95), seg=9)
    box(visor, 0, -.355 + d, 1.27 + b, .16, .03, .035, 0); seam([(-.10, -.20 + d, 1.36 + b), (.02, -.20 + d, 1.385 + b), (.11, -.18 + d, 1.35 + b)])
    # Both hands hold a maul made of a piece of wall
    grip = p.reach((.10, .06, 1.62), (.26, -.30, .82 + b), (.0, -.52, .74))
    top = p.reach((.06, .62, 1.86), (.46, -.22, 1.62 + b), (.0, -1.12, .30))
    w = (top - grip).normalized()
    for s in (-1, 1):
        limb(skin, (s * .30, -.06 + d, 1.18 + b), grip + w * (.10 * s), .36, .36, (s, .5, -.2), .13, .08, 8); ball(skin, s * .30, -.05 + d, 1.18 + b, .16, seg=8, lump=.08)
    rod(steel, grip - w * .26, top, .035, n=7)
    side = w.cross(Vector((1, 0, 0))).normalized()
    rod(hull2, top - side * .24, top + side * .24, .16, n=8); rod(tint, top - side * .25, top - side * .19, .17, n=8); rod(tint, top + side * .19, top + side * .25, .17, n=8)
    with p.graft("1"):                        # Bone Plates
        for s in (-1, 1):
            ball(old, s * .32, -.06 + d, 1.26 + b, .19, (1.05, 1.15, .7), seg=8); spike(bone, (s * .40, -.04 + d, 1.30 + b), (s * .56, .0 + d, 1.50 + b), .055)
        for i in range(3):
            box(old, 0, -.29 + d + i * .03, 1.02 + b - i * .13, .30 - i * .04, .07, .11, 0, (.15, 0, 0), top=.8)
    with p.graft("2"):                        # Heavy Maul
        rod(steel, top - side * .36, top + side * .36, .20, n=8); rod(chrome, top - side * .10, top + side * .10, .215, n=8)
        for t in (-1, 1):
            spike(bone, top + side * t * .34, top + side * t * .56, .10)
    with p.graft("3a"):                       # Wrecker
        for q in (-1, 1):
            e = top + side * .30 * q
            for i in range(4):
                o = Vector((1, 0, 0)) * math.cos(i * math.tau / 4) + w * math.sin(i * math.tau / 4)
                spike(chrome, e + o * .13, e + o * .15 + side * q * .20, .05)
        box(orange, *(top - Vector((0, 0, .02))), .345, .12, .06, 0)
    with p.graft("3b"):                       # Giant Killer
        for s in (-1, 1):
            cyl(steel, s * .12, .24, .82 + b, .075, .34, n=9, bevel=0); cyl(cyan, s * .12, .24, 1.16 + b, .055, .05, n=8, bevel=0)
        for t in (.45, .70):
            ring(cyan, mix(grip, top, t), .04, .035, w, .05)
        rod(cyan, top - side * .30, top - side * .27, .165, n=8); rod(cyan, top + side * .27, top + side * .30, .165, n=8)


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
    with p.graft("1"):                        # Volatile
        for i in range(5):
            q = c + way(i * math.tau / 5 + .3) * .50 * k + Vector(((-1) ** i * .14, 0, 0))
            ball(core, *q, .13, seg=8); ring(steel, q, .12, .012, wide=.03)
    with p.graft("2"):                        # Runner
        for s in (-1, 1):
            for i in range(8):
                q = c + Vector((s * .50, 0, 0)) + way(i * math.tau / 8 + .2) * (r - .02)
                spike(chrome, q, q + way(i * math.tau / 8 + .2) * .11, .045)
            cyl(steel, s * .40, -.62, r + .20, .06, .22, n=8, bevel=0); cyl(fluid, s * .40, -.62, r + .42, .045, .03, n=8, bevel=0)
    with p.graft("3a"):                       # Seeds
        for s in (-1, 1):
            for i in range(5):
                q = c + way(i * math.tau / 5) * .30 + Vector((s * .60, 0, 0))
                ball(core, *q, .10, seg=7); rod(steel, q - Vector((s * .10, 0, 0)), q, .05, n=6)
    with p.graft("3b"):                       # Shock
        for s in (-1, 1):
            tube(cyan, [c + Vector((s * .56, 0, 0)) + way(i * math.tau / 12) * .42 for i in range(13)], [.035] * 13, 5)
            rod(chrome, c + Vector((s * .60, 0, 0)), c + Vector((s * .84, 0, 0)), .08, n=8); rod(cyan, c + Vector((s * .84, 0, 0)), c + Vector((s * .87, 0, 0)), .06, n=8)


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
    with p.graft("1"):                        # Glands
        for s in (-1, 1):
            for y in (.20, .52):
                ball(cyan, s * .60, y, z + .16, .12, (1, 1, 1.4), seg=9); ring(tint, (s * .60, y, z + .16), .115, .015, wide=.03)
    with p.graft("2"):                        # Reach
        rod(steel, (0, -.14, z + 1.0), (0, -.10, z + 1.55), .045, n=8); ring(tint, (0, -.10, z + 1.50), .16, .02, wide=.05); lamp(0, -.10, z + 1.62, .10, cyan)
        for s in (-1, 1):
            tube(hose, [(0, -.12, z + 1.45), (s * .40, .10, z + 1.35), (s * .62, .40, z + .95)], [.03] * 3, 5); lamp(s * .62, .40, z + .92, .06, cyan)
    with p.graft("3a"):                       # Field Surgeon
        for s in (-1, 1):
            t = p.hit * s; limb(steel, (s * .10, -.16, z + 1.06), (s * .52, .86, z + .58 - .10 * t), .60, .60, (s, 0, .8), .05, .035, 6); spike(chrome, (s * .52, .86, z + .58 - .10 * t), (s * .48, .92, z + .34 - .10 * t), .035)
        box(pale, 0, -.50, z + .62, .34, .10, .26, 0); box(red, 0, -.56, z + .72, .20, .02, .06, 0); box(red, 0, -.56, z + .65, .06, .02, .20, 0)
    with p.graft("3b"):                       # Growth
        for s in (-1, 1):
            tube(skin, [(s * .46, .74, z + .04), (s * .66, .92, z + .30), (s * .58, 1.02, z + .66), (s * .34, .94, z + .86)], [.09, .08, .06, .04], 7); ball(stone, s * .30, .92, z + .88, .12, seg=6)
        box(stone, 0, .88, z + .02, .60, .20, .22, 0)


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
    with p.graft("1"):                        # Bigger Shells
        ring(steel, q + way * .74, .30, .05, way, .16); ball(acid, 0, .72, z + .36, .27, (1, 1, 1.05), seg=11); ring(steel, (0, .72, z + .36), .265, .02, wide=.06)
    with p.graft("2"):                        # Loader
        for s in (-1, 1):
            rod(steel, (s * .50, .60, z), (s * .50, .50, z + .62), .05, n=7); ram((s * .50, .50, z + .62), (s * .20, .34, z + .66), .055); cyl(fluid, s * .50, .76, z, .07, .36, n=8, bevel=0)
    with p.graft("3a"):                       # Fire Shells
        ring(orange, q + way * .84, .30, .035, way, .06)
        for s in (-1, 1):
            ball(orange, s * .34, .66, z + .44, .13, seg=8); rod(dark, (s * .42, -.10, z + .10), (s * .42, -.10, z + .52), .06, n=7); rod(orange, (s * .42, -.10, z + .52), (s * .42, -.10, z + .56), .05, n=7)
    with p.graft("3b"):                       # Tar
        for s in (-1, 1):
            cyl(dark, s * .56, .16, z - .02, .15, .44, n=10, bevel=0); ring(tint, (s * .56, .16, z + .12), .15, .015, wide=.05); ring(tint, (s * .56, .16, z + .32), .15, .015, wide=.05)
        ring(dark, q + way * .96, .27, .06, way, .08); drip(tuple(q + way * .92 + Vector((.12, -.20, 0))), .30, .04)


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
    with p.graft("1"):                        # Pistons
        for s in (-1, 1):
            for i, y in enumerate((-.42, .42)):
                f, up = p.foot((0 if s < 0 else .5) + .5 * i)
                hip = Vector((s * .36, y * .75, 1.22 + b)); foot = Vector((s * .66, y * 1.12 + f * .9, .10 + up)); k = bend(hip, foot, .72, .80, (s, y * 1.2, .9))
                ram(k + Vector((s * .10, 0, .08)), mix(k, foot, .85) + Vector((s * .09, 0, 0)), .06); ball(fluid, *(k + Vector((s * .06, 0, .10))), .07, seg=7)
    with p.graft("2"):                        # Heavy Gun
        rod(steel, g + Vector((0, -.30 + kick, .02)), g + Vector((0, -.98 + kick, .02)), .11, n=10); rod(tint, g + Vector((0, -.96 + kick, .02)), g + Vector((0, -1.16 + kick, .02)), .14, n=10); rod(cyan, g + Vector((0, -1.155 + kick, .02)), g + Vector((0, -1.17 + kick, .02)), .09, n=8)
        cyl(steel, .62, .06 + lean + kick, 1.62 + b, .13, .40, n=10, bevel=0); cyl(fluid, .62, .06 + lean + kick, 2.02 + b, .09, .04, n=8, bevel=0)
    with p.graft("3a"):                       # Climber
        for s in (-1, 1):
            for i, y in enumerate((-.42, .42)):
                f, up = p.foot((0 if s < 0 else .5) + .5 * i)
                foot = Vector((s * .66, y * 1.12 + f * .9, .10 + up))
                for t in (-1, 0, 1):
                    horn(chrome, [foot + Vector((t * .12, -.06, .10)), foot + Vector((t * .20, -.34, .10)), foot + Vector((t * .22, -.46, -.08))], .045)
        for s in (-1, 1):
            cyl(steel, s * .30, .74 + lean, 1.16 + b, .12, .20, n=9, bevel=0); tube(hose, [(s * .30, .74 + lean, 1.36 + b), (s * .10, .80 + lean, 1.52 + b), (0, .62 + lean, 1.60 + b)], [.03] * 3, 5)
    with p.graft("3b"):                       # Stomp
        for s in (-1, 1):
            for i, y in enumerate((-.42, .42)):
                f, up = p.foot((0 if s < 0 else .5) + .5 * i)
                cyl(steel, s * .66, y * 1.12 + f * .9, up, .30, .12, r2=.22, n=10, bevel=0); ring(orange, (s * .66, y * 1.12 + f * .9, .15 + up), .21, .02, wide=.04)


def lure(p):
    b = .04 * p.sway(0, 2)
    d = -.06 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .10, .06, .62 + b), (s * .13, f + .03, .06 + up), .32, .31, (0, -1, .1), .075, .045, 7); box(hull2, s * .13, f - .02, up, .11, .22, .05, 0)
    tube(skin, [(0, .08, .58 + b), (0, .06, .80 + b), (0, .0 + d, 1.0 + b)], [.12, .15, .12], 10)
    ball(skin, 0, -.05 + d, 1.12 + b, .09, seg=8); box(visor, 0, -.135 + d, 1.13 + b, .11, .02, .03, 0)
    # It is mostly the horn on its back, and the sac that blows it
    puff = .17 + .05 * max(0, -p.hit)
    ball(core, 0, .24, .88 + b, puff, (1, .8, 1.15), seg=10); ring(steel, (0, .24, .88 + b), puff, .012, wide=.05)
    q = Vector((0, .22, 1.04 + b)); w = Vector((0, -.45, .89))
    tube(steel, [q, q + w * .22, q + w * .42], [.05, .08, .20], 10); ring(tint, q + w * .42, .19, .03, w, .05); rod(orange, q + w * .40, q + w * .425, .15, n=10)
    for s in (-1, 1):
        hand = Vector((s * .24, -.10 + .10 * p.sway(0 if s < 0 else .5), .66 + b)); limb(skin, (s * .12, .02 + d, .94 + b), hand, .20, .20, (s, .6, .1), .05, .035, 6)
        lamp(s * .12, .16, 1.08 + b, .03, orange)
    with p.graft("1"):                        # Thick Hide
        for s in (-1, 1):
            for i in range(3):
                ball(old, s * .13, .02 + d * .5, .96 + b - .14 * i, .105, (.8, 1.2, .8), seg=7)
        box(old, 0, -.10 + d, .62 + b, .24, .07, .24, 0, top=.8)
    with p.graft("2"):                        # Louder
        for s in (-1, 1):
            w2 = Vector((s * .62, -.30, .72)).normalized(); tube(steel, [q, q + w2 * .20, q + w2 * .36], [.04, .06, .14], 9); ring(tint, q + w2 * .36, .13, .022, w2, .04); rod(orange, q + w2 * .345, q + w2 * .365, .10, n=9)
    with p.graft("3a"):                       # Decoy
        for s in (-1, 1):
            rod(steel, (s * .20, .30, .60 + b), (s * .20, .30, 1.12 + b), .05, n=8); lamp(s * .20, .30, 1.16 + b, .055, cyan)
        rod(cyan, (-.20, .30, .84 + b), (.20, .30, .84 + b), .02, n=6)
    with p.graft("3b"):                       # Sting
        t = .05 * p.sway()
        tube(skin, [(0, .22, .62 + b), (t, .50, .60 + b), (t * 2, .70, .84 + b), (t * 2, .58, 1.12 + b)], [.08, .07, .055, .04], 8); spike(acid, (t * 2, .58, 1.10 + b), (t * 2, .36, 1.22 + b), .05)


def revenant(p):
    b = .04 * p.sway(0, 2)
    d = -.16 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        k = Vector((s * .17, .26 + f, .36 + up)); limb(skin, (s * .14, .10, .82 + b), k, .36, .36, (0, -1, .1), .12, .06, 8); rod(steel, k, (s * .17, f + .02, .06 + up), .045, n=8); ball(hull2, *k, .07, seg=8); claws((s * .17, f + .02, .06 + up), (0, -1, -.1), .20, 3, chrome)
    tube(skin, [(0, .12, .78 + b), (0, .10, 1.02 + b), (0, -.04 + d, 1.32 + b)], [.14, .19, .25], 11)
    for i in range(3):                        # ribs around what glows inside
        ring(bone, (0, .02 + d * i / 3, 1.0 + b + i * .11), .19 + i * .02, .02, (0, -.2, 1), .035)
    ball(core, 0, -.14 + d * .7, 1.12 + b, .11, seg=9)
    h = Vector((0, -.20 + d, 1.50 + b)); ball(skin, *h, .12, (.85, 1.15, 1), seg=9); box(steel, 0, h.y + .01, h.z + .05, .22, .22, .06, 0, top=.8); box(red, 0, h.y - .125, h.z + .02, .15, .03, .035, 0)
    box(bone, 0, h.y - .10, h.z - .10, .14, .08, .05, 0)
    for s in (-1, 1):
        rest = Vector((s * .36, -.30 + .08 * p.sway(0 if s < 0 else .5), .92 + b))
        hand = p.reach((s * .42, .02, 1.66), rest, (s * .06, -.74, 1.02)) if s > 0 else p.reach((s * .40, -.56, 1.0), rest, (s * .40, -.06, 1.3))
        ball(tint, s * .27, -.02 + d, 1.36 + b, .12, seg=8); limb(skin, (s * .27, -.02 + d, 1.34 + b), hand, .34, .34, (s, .6, .1), .09, .06, 8); claws(hand, (0, -.8, -.45), .34, 3, bone)
        horn(bone, [(s * .16, .12 + d * .5, 1.36 + b), (s * .24, .28 + d * .5, 1.56 + b), (s * .20, .30 + d * .5, 1.78 + b)], .045)
    with p.graft("1"):                        # Hunger
        ball(core, 0, .10, .84 + b, .15, (1, 1, .8), seg=8)
        for i in range(7):
            x = (i - 3) * .05; spike(bone, (x, -.10, 1.0 + b), (x, -.20, .90 + b), .022); spike(bone, (x, -.08, .80 + b), (x, -.19, .88 + b), .022)
    with p.graft("2"):                        # Sinew
        for s in (-1, 1):
            tube(red, [(s * .12, .08 + d, 1.44 + b), (s * .32, .06 + d, 1.48 + b), (s * .40, -.06 + d, 1.18 + b)], [.03, .045, .03], 6); ram((s * .22, .14, 1.16 + b), (s * .30, .04 + d, 1.36 + b), .035)
    with p.graft("3a"):                       # Undying
        for s in (-1, 1):
            cyl(cyan, s * .10, .28, 1.02 + b, .06, .28, n=9, bevel=0); cyl(tint, s * .10, .28, 1.30 + b, .07, .04, n=9, bevel=0); tube(hose, [(s * .10, .28, 1.34 + b), (s * .14, .14 + d, 1.50 + b), (s * .06, -.06 + d, 1.46 + b)], [.022] * 3, 5)
        seam([(-.06, -.24 + d * .7, 1.28 + b), (.0, -.26 + d * .7, 1.14 + b), (.06, -.22 + d * .7, .98 + b)], .05)
    with p.graft("3b"):                       # Terror
        for i in range(5):
            t = (i - 2) * .45; o = Vector((math.sin(t), .25, math.cos(t))); horn(bone, [h + o * .10, h + o * .26, h + o * .40 + Vector((0, .10, 0))], .035)
        for s in (-1, 1):
            lamp(s * .17, -.24 + d, 1.38 + b, .04, red)


def impaler(p):
    z = wagon(p)
    kick = .20 * max(0, p.hit)
    draw = max(0, -p.hit)
    a = Vector((0, .74, z + .30)); m = Vector((0, -.98, z + .52)); w = (m - a).normalized()
    # Two rails with a spike between them, and a muscle that draws it back
    for s in (-1, 1):
        rod(steel, a + Vector((s * .15, kick, 0)), m + Vector((s * .15, kick, 0)), .05, n=8)
        for t in (.25, .50, .75):
            box(tint, *(mix(a, m, t) + Vector((s * .16, kick, -.08))), .10, .12, .17, 0)
        ram((s * .42, .34, z + .02), mix(a, m, .45) + Vector((s * .20, kick, -.04)), .06); limb(skin, (s * .36, .70, z + .08), mix(a, m, .20 + .10 * draw) + Vector((s * .10, 0, .10)), .32, .32, (s, .2, .6), .11, .07, 8)
    tip = mix(a, m, .98 - .34 * draw)
    if p.hit <= 0:
        rod(chrome, tip - w * .85, tip, .04, n=8); spike(chrome, tip, tip + w * .26, .075)
    ball(skin, 0, .62, z + .26, .26, (1.2, 1, .9), lump=.10, seg=11); ring(steel, (0, .62, z + .26), .27, .02, (0, 1, .1), .07)
    box(steel, 0, -.30, z, .56, .50, .22, 0, top=.8); ball(skin, .34, -.44, z + .26, .13, seg=9); box(steel, .34, -.48, z + .29, .24, .18, .08, 0); box(visor, .34, -.575, z + .275, .17, .02, .04, 0)
    with p.graft("1"):                        # Hardened Tip
        for i in range(3):
            rod(chrome, (-.40, .10 + i * .06, z + .06 + i * .10), (-.40, .82 + i * .06, z + .06 + i * .10), .035, n=7); spike(tint, (-.40, .12 + i * .06, z + .06 + i * .10), (-.40, -.10 + i * .06, z + .06 + i * .10), .06)
        if p.hit <= 0:
            for s in (-1, 1):
                spike(tint, tip, tip - w * .20 + Vector((s * .12, 0, 0)), .04)
    with p.graft("2"):                        # Long Rail
        for s in (-1, 1):
            rod(steel, m + Vector((s * .15, kick, 0)), m + w * .52 + Vector((s * .15, kick, 0)), .055, n=8)
        for t in (.10, .40):
            ring(cyan, m + w * t + Vector((0, kick, 0)), .20, .035, w, .07)
    with p.graft("3a"):                       # Skewer
        for s in (-1, 1):
            cyl(steel, s * .30, .92, z + .02, .10, .50, n=9, bevel=0); cyl(cyan, s * .30, .92, z + .52, .07, .05, n=8, bevel=0)
        for t in (.35, .62, .88):
            ring(tint, mix(a, m, t) + Vector((0, kick, 0)), .21, .03, w, .05)
    with p.graft("3b"):                       # Harpoon
        rod(steel, (-.26, .20, z + .62), (.26, .20, z + .62), .17, n=11); rod(dark, (-.20, .20, z + .62), (.20, .20, z + .62), .20, n=11)
        for s in (-1, 1):
            rod(tint, (s * .24, .20, z + .62), (s * .28, .20, z + .62), .22, n=11)
        tube(chrome, [(0, .04, z + .72), (0, -.30, z + .66), tuple(tip)], [.022] * 3, 5)


creature("mauler", mauler, (.28, .5, .11), .5)
creature("spitter", spitter, (.26, .48, .12), .5)
creature("behemoth", behemoth, (.22, .70, .11), .55)
creature("stalker", stalker, (.42, .50, .20), .5)
creature("martyr", martyr, (.70 * math.pi / 2 * .25, .5, 0), .5)
creature("mender", mender, (TREAD * ROLL * .25, .5, 0), .5, "work")
creature("lobber", lobber, (TREAD * ROLL * .25, .5, 0), .5)
creature("strider", strider, (.36, .6, .22), .5)
creature("marksman", marksman, (.30, .5, .13), .5)
creature("bulwark", bulwark, (.22, .55, .09), .5)
creature("breaker", breaker, (.30, .5, .12), .5)
creature("lure", lure, (.30, .5, .13), .5)
creature("revenant", revenant, (.34, .5, .16), .5)
creature("impaler", impaler, (TREAD * ROLL * .25, .5, 0), .5)
