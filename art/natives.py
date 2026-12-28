"""The natives: flesh, hide and bone, with embers for eyes. They never wear metal, which tells
them apart from the abominations that the colony makes out of them."""
from motion import *

skin = mat("skin", (0.95, 0.90, 0.85), 0.55, tinted=True)
skin_low = mat("skin_low", (0.45, 0.40, 0.42), 0.6, tinted=True)
raw = mat("raw", (0.42, 0.07, 0.06), 0.3, alive=True)
ember = mat("ember", (1.0, 0.50, 0.08), light=1.0)
sac = mat("sac", (1.0, 0.80, 0.55), light=0.55, tinted=True, alive=True)
sac_hot = mat("sac_hot", (1.0, 0.45, 0.06), light=0.9, alive=True)
old_bone = mat("old_bone", (0.50, 0.40, 0.26), 0.7)
hide = mat("hide", (0.16, 0.10, 0.075), 0.85)


def eyes(x, y, z, r, m=ember):
    for s in (-1, 1):
        ball(m, s * x, y, z, r, seg=8)


def claws(hand, way, size, count=3):
    hand, way = Vector(hand), Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    for i in range(count):
        o = (i - (count - 1) / 2) / max(1, count - 1) * 2
        spike(bone, hand + side * o * size * .22, hand + way * size + side * o * size * .4, size * .16)


def forager(p):
    b = .03 * p.sway(0, 2)
    lean = -.10 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        foot = (s * .13, f + .02, .05 + up)
        limb(skin_low, (s * .10, .08, .50 + b), foot, .27, .27, (0, -1, .1), .085, .045)
        ball(skin_low, s * .13, f - .04, .035 + up, .07, (.8, 1.5, .5), seg=8)
    tube(skin, [(0, .12, .46 + b), (0, .10 + lean, .72 + b), (0, -.10 + lean, .92 + b), (0, -.24 + lean, .92 + b)], [.12, .19, .17, .09], 10)
    ball(raw, 0, -.03 + lean, .66 + b, .13, (.9, 1, 1.2), seg=8)
    ball(skin, 0, -.33 + lean, .93 + b, .125, (.9, 1.25, .85), seg=10)
    eyes(.06, -.43 + lean, .97 + b, .024)
    for s in (-1, 1):
        horn(bone, [(s * .08, -.38 + lean, .87 + b), (s * .12, -.50 + lean, .82 + b), (s * .02, -.60 + lean, .80 + b)], .035)
    for i in range(4):                        # spines along the back
        y, z = [(.20, .66), (.18, .84), (.08, 1.0), (-.06, 1.07)][i]
        spike(bone, (0, y + lean - .04, z + b - .05), (0, y + .13 + lean, z + .13 + b), .035)
    for s in (-1, 1):
        sw = .15 * p.sway(.5 if s < 0 else 0)
        rest = Vector((s * .26, -.26 + sw, .36 + b))
        hand = p.reach((s * .34, -.05, 1.25), rest, (s * .08, -.60, .55)) if s > 0 else p.reach((s * .28, -.2, .5), rest, (s * .2, -.42, .5))
        limb(skin, (s * .19, -.08 + lean, .90 + b), hand, .33, .33, (s, .8, .2), .07, .05)
        claws(hand, hand - Vector((s * .2, .1, .8)), .15)


def skitter(p):
    b = .015 * p.sway(0, 2)
    j = -.12 * max(0, p.hit)
    ball(skin, 0, .16 + j, .30 + b, .17, (.85, 1.35, .8), lump=.2, seg=10)
    ball(skin_low, 0, -.06 + j, .27 + b, .12, (1, 1.1, .8), seg=8)
    ball(skin, 0, -.20 + j, .27 + b, .08, (1, 1.1, .8), seg=8); eyes(.045, -.27 + j, .30 + b, .02)
    for i in range(3):
        spike(bone, (0, .06 + i * .12 + j, .40 + b), (0, .14 + i * .13 + j, .60 - i * .03 + b), .03)
    for s in (-1, 1):
        for i in range(3):                    # it walks on three legs at a time
            f, up = p.foot((i % 2) * .5 + (0 if s < 0 else .5))
            y = (i - 1) * .17
            limb(skin_low, (s * .08, y * .6 + .02 + j, .27 + b), (s * .32, y * 1.5 + f, .0 + up), .22, .30, (s * .4, 0, 1), .035, .006, 6)
        tip = p.reach((s * .20, -.22, .66), (s * .12, -.44, .20 + b), (s * .04, -.62, .16))
        limb(old_bone, (s * .08, -.16 + j, .28 + b), tip, .17, .24, (s * .5, 0, 1), .035, .004, 6)


def slinger(p):
    b = .03 * p.sway(0, 2)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        k = (s * .11, .22 + f, .22 + up)      # it walks on its toes
        limb(skin_low, (s * .08, .04, .62 + b), k, .27, .24, (0, -1, .1), .07, .035)
        rod(skin_low, k, (s * .11, f + .02, .03 + up), .03, n=6); claws((s * .11, f + .03, .03 + up), (0, -1, -.1), .10, 2)
    tube(skin, [(0, .10, .60 + b), (0, .02, .80 + b), (0, -.05, 1.0 + b), (0, -.14, 1.12 + b)], [.10, .13, .11, .06], 9)
    ball(skin, 0, -.21, 1.14 + b, .09, (.85, 1.4, .85), seg=9); eyes(.045, -.29, 1.17 + b, .02)
    spike(old_bone, (0, -.30, 1.11 + b), (0, -.42, 1.06 + b), .03)
    for s in (-1, 1):
        limb(skin, (s * .11, -.05, 1.0 + b), (s * .13, -.27, .82 + b), .17, .17, (s, .4, -.4), .04, .025, 6); claws((s * .13, -.27, .82 + b), (0, -1, -.4), .09, 2)
    # The tail that throws: a loaded cup on a long, springy stalk
    tip = p.reach((0, .72, 1.02), (0, .26, 1.52 + b + .02 * p.sway(.2)), (0, -.42, 1.50))
    mid = mix((0, .50, .95 + b), tip, .35) + Vector((0, .10, .08))
    tube(skin, [(0, .10, .62 + b), (0, .38, .68 + b), mid, tip], [.10, .075, .055, .05], 8)
    ball(raw, *tip, .10, (1, 1, .8), seg=8)
    if p.hit < .6:                            # the husk is on its way otherwise
        o = tip + Vector((0, -.03, .10))
        ball(old_bone, *o, .10, lump=.3, seg=8)
        for q in range(6):
            d = Vector((math.cos(q * 2.4), math.sin(q * 2.4), .9 - q * .3)).normalized()
            spike(bone, o + d * .07, o + d * .19, .025)


def shaman(p):
    b = .02 * p.sway(0, 2)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(skin_low, (s * .07, .04, .55 + b), (s * .09, f, .04 + up), .27, .27, (0, -1, .1), .055, .035)
        ball(skin_low, s * .09, f - .04, .03 + up, .055, (.8, 1.6, .5), seg=8)
    n = 9                                     # a cloak of strips of hide
    for i in range(n):
        a = -.35 + (math.pi + .7) * i / (n - 1)
        out = 1 + .06 * p.sway(i * .13)
        w = .075
        c, q = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        x, z = c * .13 + Vector((0, 0, 1.10 + b)), c * .27 * out + Vector((0, .03, (.30 if i % 2 else .20) + b))
        mesh("strip", [x - q * .06, x + q * .06, z + q * w, z - c * .02 + Vector((0, 0, -.07)), z - q * w], [(0, 1, 2, 3, 4)], hide if i % 2 else skin_low)
    tube(skin, [(0, .05, .55 + b), (0, .02, .85 + b), (0, -.02, 1.10 + b), (0, -.07, 1.22 + b)], [.09, .11, .10, .05], 9)
    ball(skin, 0, -.10, 1.27 + b, .09, (.85, 1.15, 1.1), seg=9)
    ball(bone, 0, -.135, 1.28 + b, .085, (.85, .9, 1.15), seg=9)          # a mask of bone
    eyes(.035, -.205, 1.30 + b, .022, sac)
    for s in (-1, 1):                         # antlers
        horn(bone, [(s * .05, -.08, 1.33 + b), (s * .17, -.04, 1.46 + b), (s * .20, -.10, 1.64 + b)], .025)
        spike(bone, (s * .16, -.05, 1.45 + b), (s * .29, -.08, 1.52 + b), .015)
    hand = p.reach((.24, .02, 1.15), (.24, -.22 + .04 * p.sway(), .92 + b), (.16, -.42, .95))
    limb(skin, (.10, -.02, 1.08 + b), hand, .20, .20, (1, .4, -.5), .04, .03, 6)
    tilt = Vector((.03, -.10 - .35 * max(0, p.hit), .9)).normalized()
    rod(old_bone, hand - tilt * .72, hand + tilt * .50, .022, n=6)
    o = hand + tilt * .60
    ball(sac, *o, .085, seg=9)
    for q in range(3):
        c = Vector((math.cos(q * 2.09), math.sin(q * 2.09), 0))
        horn(bone, [o - tilt * .12, o + c * .12, o + c * .05 + tilt * .17], .02, 6)
    limb(skin, (-.10, -.02, 1.08 + b), (-.20, -.26 - .05 * p.sway(), .90 + b), .19, .19, (-1, .4, -.5), .04, .025, 6)
    claws((-.20, -.26 - .05 * p.sway(), .90 + b), (0, -1, .3), .09)


def bloat(p):
    b = .035 * p.sway(0, 2)
    k = 1 + .13 * abs(p.hit)                  # it swells before it bursts
    for s in (-1, 1):
        for i in range(2):
            f, up = p.foot((i * .5 + (0 if s < 0 else .5)))
            y = -.14 + i * .30
            limb(skin_low, (s * .18, y, .36 + b), (s * .30, y + f, .03 + up), .20, .20, (s, 0, .6), .075, .045)
            ball(skin_low, s * .31, y + f - .02, .03 + up, .06, (1, 1.3, .5), seg=8)
    ball(sac_hot, 0, .06, .66 + b, .36 * k, (1, 1.05, 1), lump=.15, seg=12)
    for i in range(3):                        # skin stretched over the gas in bands
        a = i * math.pi / 3 + .3
        pts = []
        for j in range(7):
            t = -.2 + (math.pi + .4) * j / 6
            d = Vector((math.cos(t) * math.cos(a), math.cos(t) * math.sin(a), math.sin(t)))
            pts.append(Vector((0, .06, .66 + b)) + d * .365 * k)
        tube(skin_low, pts, [.10, .05, .03, .06, .03, .05, .10], 7)
    ball(skin, 0, .06, .40 + b, .27, (1.1, 1.15, .6), seg=10)
    ball(skin, 0, -.33 * k, .47 + b, .115, (1, 1.1, .85), seg=9); eyes(.05, -.44 * k, .51 + b, .022)
    for s in (-1, 1):
        horn(bone, [(s * .07, -.38 * k, .42 + b), (s * .09, -.50 * k, .40 + b), (s * .01, -.56 * k, .43 + b)], .028)


def hulk(p):
    b = .04 * p.sway(0, 2)
    d = -.14 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(.25 if s < 0 else .75)
        limb(skin_low, (s * .24, .30, .74 + b), (s * .27, .36 + f, .08 + up), .38, .38, (0, -1, .1), .18, .12, 9)
        ball(skin_low, s * .27, .31 + f, .07 + up, .14, (1, 1.4, .55), seg=9)
    tube(skin, [(0, .42, .72 + b), (0, .20, 1.00 + b), (0, -.10 + d, 1.28 + b), (0, -.32 + d, 1.22 + b)], [.24, .38, .44, .22], 12)
    ball(skin, 0, -.48 + d, 1.14 + b, .18, (1, 1.1, .95), seg=10); eyes(.08, -.64 + d, 1.19 + b, .03)
    for s in (-1, 1):                         # tusks
        horn(bone, [(s * .10, -.58 + d, 1.02 + b), (s * .20, -.76 + d, 1.00 + b), (s * .16, -.84 + d, 1.20 + b)], .05)
    # Plates of hide and bone that small shots glance off
    for y, z, w, r in ((.42, 1.14, .34, -.9), (.20, 1.40, .46, -.55), (-.06, 1.66, .52, -.2)):
        for s in (-1, 1):
            box(hide, s * w * .40, y + d * .5, z - .06 + b, w * .86, .40, .10, 0, (r, s * .45, 0), top=.75)
        box(old_bone, 0, y + d * .5, z + .02 + b, .22, .42, .12, 0, (r, 0, 0), top=.55)
    for s in (-1, 1):                         # it walks on its fists
        f, up = p.foot(.75 if s < 0 else .25)
        rest = Vector((s * .46, -.34 + f, .14 + up))
        hand = p.reach((s * .42, -.25, 2.0), rest, (s * .16, -.86, .45))
        limb(skin, (s * .42, -.10 + d, 1.34 + b), hand, .62, .60, (s, .5, .1), .20, .15, 9)
        ball(skin, *hand, .19, (1, 1.05, .9), seg=9)
        ball(old_bone, s * .50, -.08 + d, 1.50 + b, .22, (1, 1.1, .7), seg=9, cut=0)
        spike(bone, (s * .56, -.08 + d, 1.60 + b), (s * .80, -.04 + d, 1.82 + b), .07)


def matriarch(p):
    b = .04 * p.sway(0, 2)
    d = -.18 * max(0, p.hit)
    for s in (-1, 1):
        for i in range(3):
            f, up = p.foot((i % 2) * .5 + (0 if s < 0 else .5))
            y = -.30 + i * .48
            foot = (s * (.92 - .06 * abs(i - 1)), y + f + (i - 1) * .22, .02 + up)
            j = limb(skin_low, (s * .28, y * .8 + .1, 1.05 + b), foot, .72, 1.12, (s * .5, 0, 1), .14, .03, 8)
            spike(bone, j - Vector((0, 0, .05)), j + Vector((s * .10, .05, .30)), .06)
    # The brood hangs in a sac behind her
    ball(skin, 0, .62, 1.12 + b, .56, (1, 1.25, .95), lump=.12, seg=14)
    for i in range(13):
        a, t = i * 2.4, .35 + .9 * (i / 13)
        q = Vector((math.sin(t) * math.cos(a), math.cos(t) * .9 + .25, math.sin(t) * math.sin(a)))
        ball(sac_hot if i % 3 else sac, q.x * .54, .62 + q.y * .62, 1.12 + b + q.z * .54, .13, seg=8)
    tube(skin, [(0, .25, 1.10 + b), (0, -.15, 1.25 + b), (0, -.38 + d, 1.70 + b), (0, -.48 + d, 2.12 + b)], [.34, .36, .27, .13], 12)
    for i in range(4):                        # ribs around her chest
        z = 1.36 + i * .15
        for s in (-1, 1):
            y = -.24 - i * .045 + d * (i / 4)
            horn(bone, [(s * .10, y + .26, z + .06 + b), (s * (.36 - i * .03), y + .02, z + b), (s * .07, y - .28, z - .07 + b)], .04)
    ball(skin, 0, -.58 + d, 2.24 + b, .19, (.85, 1.25, .9), seg=11); eyes(.08, -.76 + d, 2.29 + b, .032); eyes(.13, -.68 + d, 2.33 + b, .024)
    for s in (-1, 1):
        horn(bone, [(s * .09, -.72 + d, 2.13 + b), (s * .19, -.92 + d, 2.05 + b), (s * .04, -1.04 + d, 2.02 + b)], .05)
    for i in range(7):                        # a crown
        a = math.pi * (i / 6)
        h = .36 + .24 * math.sin(a)
        horn(bone, [(math.cos(a) * .12, -.48 + d, 2.34 + b), (math.cos(a) * .27, -.40 + d, 2.40 + b + h * .4), (math.cos(a) * .36, -.42 + d, 2.36 + b + h)], .04)
    for s in (-1, 1):                         # scythes
        rest = Vector((s * .40, -.92 + .06 * p.sway(0 if s < 0 else .5), 1.30 + b))
        tip = p.reach((s * .60, -.50, 2.75), rest, (s * .14, -1.35, .75))
        j = limb(skin, (s * .25, -.36 + d, 1.86 + b), tip, .55, .52, (s, .2, .6), .11, .05, 8)
        w = (tip - j).normalized()
        horn(bone, [tip - w * .1, tip + w * .22 + Vector((0, -.12, -.05)), tip + w * .38 + Vector((0, -.10, -.32))], .06)


def stand_in():
    """For every native building until it gets a model of its own: a hive of hide over ribs."""
    reset(.7)
    ball(hide, 0, 0, -.02, .84, (1, 1, .28), lump=.4, seg=16, cut=-.1)
    ball(skin, 0, .05, .10, .62, (1, 1, 1.25), lump=.25, seg=16, cut=-.1)
    for i in range(8):
        a = math.tau * (i + .5) / 8
        c = Vector((math.cos(a), math.sin(a), 0))
        horn(bone, [c * .86, c * .80 + Vector((0, 0, .50)), c * .42 + Vector((0, .03, .98)), c * .16 + Vector((0, .05, 1.42 + .1 * (i % 2)))], .075, 9)
    for z, r in ((.38, .66), (.70, .56)):     # bands of hide that tie the ribs
        tube(hide, [Vector((math.cos(t * math.tau / 12) * r, .04 + math.sin(t * math.tau / 12) * r, z)) for t in range(3, 23)][:13], [.045] * 13, 7)
    ball(sac_hot, 0, .05, .98, .17, seg=12)
    ball(black, 0, -.52, .22, .20, (1, .5, 1.25), seg=12)      # the way in
    tube(raw, [(-.21, -.60, .02), (-.20, -.62, .32), (0, -.60, .50), (.20, -.62, .32), (.21, -.60, .02)], [.055, .05, .05, .05, .055], 9)
    for s in (-1, 1):
        horn(bone, [(s * .24, -.66, 0), (s * .34, -.80, .28), (s * .24, -.86, .56)], .05)
        ball(raw, s * .52, .34, .16, .17, lump=.3, seg=10)
    export("native_stand_in")


creature("forager", forager, (.30, .45, .13), .5)
creature("skitter", skitter, (.36, .40, .11), .35)
creature("slinger", slinger, (.27, .45, .13), .5)
creature("shaman", shaman, (.22, .5, .08), .5)
creature("bloat", bloat, (.20, .60, .09), .4)
creature("hulk", hulk, (.24, .68, .14), .6)
creature("matriarch", matriarch, (.22, .72, .22), .6)
stand_in()
