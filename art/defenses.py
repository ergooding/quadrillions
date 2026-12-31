"""The wall and the towers. Towers get a part per level of each improvement: <id>_<level>.

A tower is a head on a neck, with one lens to look through: a machine that is waiting to become
something alive. What an upgrade does can be seen in what it adds, see below.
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
        box(carved, x, s * .22, 1.13, w, .10, .13, 0)


reset()
with part("post"):
    box(hull2, 0, 0, -.6, .84, .84, .74, .05)
    box(hull, 0, 0, .14, .70, .70, 1.06, .03, top=.82)
    for sx in (-1, 1):
        for sy in (-1, 1): rod(chrome, (sx * .36, sy * .36, .06), (sx * .30, sy * .30, 1.34), .085, .075, n=9)
    for z in (.34, 1.02): box(hull2, 0, 0, z, .84 - .10 * z, .84 - .10 * z, .07, .02)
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
        box(hull2, 0, s * .315, .3, .60, .05, .34, .02, (s * .1, 0, 0))
        box(paint, 0, s * .325, .4, .5, .05, .13, .01, (s * .1, 0, 0))
        for x in (-.44, .44):
            rod(chrome, (x, s * .34, .05), (x, s * .25, 1.10), .062, .055, n=8)
    box(cyan, 0, 0, 1.12, .5, .07, .03, 0)
export("wall", ground=None)


# --- towers ----------------------------------------------------------------------

SIDES = (-1, 1)


def tower_base(r, top, bands=1):
    """An eight-sided foot that holds on to the ground with four claws."""
    cyl(hull2, 0, 0, 0, r + .05, .14, r, n=8, turn=E8, bevel=.03)
    cyl(hull, 0, 0, .14, r * .96, top * .42, r * .74, n=8, turn=E8, bevel=.03)
    cyl(hull2, 0, 0, .14 + top * .42, r * .84, .07, r * .78, n=8, turn=E8, bevel=.02)
    for i in range(8):
        a = i * math.tau / 8 + E8; rod(chrome, at(r * .99, a, .12), at(r * .78, a, .14 + top * .44), .042, .036, n=7)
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


def fang(p, q, r):
    return rod(bone, p, q, r, .003, n=7)


# --- what upgrades add ------------------------------------------------------------
# Each shows what it does, so that one can tell without reading:
#   damage   what comes out gets bigger: thicker barrels, a mouth around them, and one more that is a throat
#   speed    hands that load it: one, another on the other side, and a heart that drives them
#   range    one more eye on a stalk per level, each higher than the last, and a longer barrel
#   fire     a flame that always burns at its mouth

limb = mat("pink", (0.80, 0.50, 0.40), .4)                # hands and arms, so that they stand out from the rest


def crown(at_, big, count=8, k=1.0):
    """Gums and fangs around a mouth that opens to the front. at_(angle, out, ahead) is a spot around
    it, where out is 1 on the gums, and ahead is how far in front of them."""
    ring = [at_(i * math.tau / 16, 1, 0) for i in range(17)]
    tube(flesh, ring, [big * k] * 17, 8, knob=.15)
    for i in range(count):
        a = (i + .5) * math.tau / count
        tube(bone, [at_(a, 1.02, -.04), at_(a, 1.22, .12 * k), at_(a, 1.34, .26 * k), at_(a, 1.20, .40 * k)], [big * .95 * k, big * .85 * k, big * .55 * k, .004], 7)
    for a, l in ((-1.9, .20), (-1.2, .28)):
        drip(at_(a, 1.05, .02), l * k, .024 * k)


def throat(name, pivot, long, r, k=1.0, parent="barrel"):
    """One more barrel, which is alive and swallows with every shot."""
    with part(name, pivot, parent=parent):
        tube(flesh, [(0, .10, -.02), (0, -long * .25, 0), (0, -long * .60, 0), (0, -long, 0)], [r * .75, r * 1.12, r * .92, r * 1.10], 14, knob=.12)
        rod(hull2, (0, -long * .42, 0), (0, -long * .52, 0), r * 1.14, n=14); rod(bone, (0, -long + .03, 0), (0, -long - .04, 0), r * 1.24, r * 1.30, n=14); rod(black, (0, -long - .03, 0), (0, -long - .048, 0), r * 1.02, n=14)
        for i in range(7):
            a = i * math.tau / 7
            fang((math.cos(a) * r * 1.08, -long - .03, math.sin(a) * r * 1.08), (math.cos(a) * r * .50, -long - .10, math.sin(a) * r * .50), .035 * k)
        ball(core, 0, -long + .01, 0, r * .62, (1, .5, 1), seg=10); drip((r * .3, -long - .03, -r * 1.1), .18 * k, .022 * k)


def swallow(t):
    """It bulges when it has fired, and rests."""
    b = cycle(t, [(0, 0), (.10, 1, "out"), (.40, 0), (.52, .45), (.70, 0), (.999, 0)])
    return (0, 0, 0), (0, 0, 0), (1 + .30 * b, 1 - .14 * b, 1 + .30 * b)


ARMS = {}               # part -> how it moves, for moves()


def joints(s, target, a, b):
    """The angles of an arm in the plane of Y and Z, from its shoulder to a target, with its elbow up."""
    y, z = -(target[0] - s[0]), target[1] - s[1]
    d = max(abs(a - b) + .01, min(a + b - .005, math.hypot(y, z)))
    one = math.atan2(z, y) + math.acos(max(-1, min(1, (a * a + d * d - b * b) / (2 * a * d))))
    e = (math.cos(one) * a, math.sin(one) * a)
    u = math.atan2(z, y)
    return one, math.atan2(math.sin(u) * d - e[1], math.cos(u) * d - e[0])


def arm(level, side, shoulder, way, frames, a=.42, b=.40, k=1.0, load=None, holds=None):
    """An arm on the side of the head. way(t): where its hand is, as (y, z). load makes what it carries,
    at its hand, while holds(t)."""
    s = (shoulder[1], shoulder[2])
    angles = [joints(s, way(i / frames), a, b) for i in range(frames + 1)]
    for i in range(1, len(angles)):               # without jumps from one side of the circle to the other
        angles[i] = tuple(q + math.tau * round((p - q) / math.tau) for p, q in zip(angles[i - 1], angles[i]))
    (one, two), out = angles[0], side * .07
    name, fore = "speed_%d_arm" % level, "speed_%d_fore" % level
    elbow = (out, -math.cos(one) * a, math.sin(one) * a)
    hand = Vector((-out, -math.cos(two) * b, math.sin(two) * b))
    with part(name, shoulder, parent="turret"):
        ball(hull2, 0, 0, 0, .10 * k, seg=11); rod(chrome, (-side * .10, 0, 0), (side * .09, 0, 0), .06 * k, n=9)
        e = Vector(elbow)
        tube(limb, [(0, 0, 0), e * .35 + Vector((out * .6, 0, .02)), e * .75 + Vector((out * .2, 0, 0)), e], [.075 * k, .115 * k, .080 * k, .065 * k], 11, knob=.10)
        rod(chrome, e * .2 + Vector((0, 0, -.09 * k)), e * .85 + Vector((0, 0, -.07 * k)), .022 * k, n=6)
    with part(fore, elbow, parent=name):
        ball(chrome, 0, 0, 0, .078 * k, seg=10)
        tube(limb, [(0, 0, 0), hand * .35, hand * .8, hand], [.065 * k, .098 * k, .060 * k, .055 * k], 11, knob=.10); rod(paint, hand * .66, hand * .80, .078 * k, n=10)
        ball(limb, *hand, .085 * k, (.8, 1, 1), seg=11)
        u = hand.normalized(); v = Vector((0, -u.z, u.y))
        for q in (-1, 0, 1):                      # fingers that curl around what it holds
            f = hand + Vector((q * .055 * k, 0, 0))
            tube(limb, [f, f + u * .10 * k + v * .05 * k, f + u * .15 * k - v * .02 * k, f + u * .10 * k - v * .09 * k], [.034 * k, .032 * k, .028 * k, .012 * k], 6)
    ARMS[name] = lambda t: ((0, 0, 0), (-(angles[round(t * frames)][0] - one), 0, 0), 1)
    ARMS[fore] = lambda t: ((0, 0, 0), (-((angles[round(t * frames)][1] - two) - (angles[round(t * frames)][0] - one)), 0, 0), 1)
    if load is not None:
        with part("speed_%d_load" % level, hand + hand.normalized() * .09 * k, parent=fore):
            load()
        ARMS["speed_%d_load" % level] = lambda t: ((0, 0, 0), (0, 0, 0), 1 if holds(t) else 0)


def heart(c, k=1.0, to=()):
    """It beats twice for every shot, and feeds the arms."""
    with part("speed_3", c, parent="turret"):
        ball(core, 0, 0, 0, .19 * k, (1.05, .95, 1.1), lump=.12, seg=18)
        for i in range(5):
            u = Vector((math.cos(i * math.tau / 5 + .3), 0, math.sin(i * math.tau / 5 + .3)))
            tube(flesh, [u * .16 * k + Vector((0, -.12 * k, 0)), u * .22 * k + Vector((0, .04, 0)), u * .07 * k + Vector((0, .20 * k, 0))], [.065 * k, .050 * k, .008], 8)
        drip((.05 * k, .04, -.18 * k), .28 * k, .028 * k)
    with part("speed_3_veins", parent="turret"):
        for p in to:
            q = Vector(p); o = Vector(c); m_ = (o + q) / 2 + Vector((q.x * .35, .10, .06))
            tube(flesh, [o + (q - o) * .2, m_, q], [.055 * k, .045 * k, .050 * k], 8, knob=.2)
        box(hull2, c[0], c[1] - .16 * k, c[2] - .10, .24 * k, .12, .16, .02)


def beat(t):
    b = cycle(t * 2 % 1, [(0, 0), (.14, 1, "out"), (.45, 0), (.999, 0)])
    return (0, 0, 0), (0, 0, 0), 1 + .28 * b


def stalk(level, x, y, z, h, r, parent="turret"):
    """An eye that looks over what is in front of the tower."""
    with part("range_%d" % level, (x, y, z), parent=parent):
        cyl(chrome, 0, 0, -.05, .085, .10, .07, n=10); cyl(paint, 0, 0, .04, .078, .03, n=10)
        lean = -x * .35
        tube(flesh, [(0, 0, 0), (-lean * .6, .05, h * .35), (-lean, .04, h * .7), (-lean * .8, .02, h)], [.055, .042, .040, .060], 9, knob=.25)
        for q in (.34, .62):
            if h > .4:
                rod(hull2, (-lean * q * 1.2, .05, h * q - .025), (-lean * q * 1.2, .05, h * q + .025), .058, n=9)
        # It looks up a little, or the player would only see the back of it.
        c, u = Vector((-lean * .8, 0, h + r * .8)), Vector((0, -.74, .67))
        ball(flesh, *(c - u * r * .62), r * 1.06, lump=.25, seg=12); ball(cyan, *c, r * 1.08, seg=14)
        rod(black, c + u * r * .84, c + u * r * 1.12, r * .50, r * .42, n=9)
        rim = [Vector((math.cos(a) * r * 1.06, 0, 0)) + Vector((0, .67, .74)) * math.sin(a) * r * 1.06 + c - u * r * .12 for a in [q * math.pi / 5 for q in range(11)]]
        tube(flesh, rim, [r * .20] * 11, 6)       # lids


def stare(late):
    """The shot throws it back, and it swings until it looks ahead again."""
    return lambda t: ((0, 0, 0), (cycle(max(0, t - late), [(0, 0), (.10, .26, "out"), (.32, -.16), (.50, .06), (.66, 0), (.999, 0)]), 0, 0), 1)


reset(.7)
tower_base(.40, 1.0)
neck(.62, 1.60, .24, 4)
with part("turret", (0, 0, 1.62)):                # a long skull of steel
    cyl(hull2, 0, 0, 0, .29, .07, n=16)
    box(hull, 0, .12, .06, .54, .54, .34, .08, top=.74); box(hull, 0, -.20, .08, .44, .26, .26, .05, top=.8)
    canopy([tint, pale, tint, pale], (-.36, .44, .50), (.36, .44, .50), .66, .06, .0, hem=.12)
    for q in SIDES:
        for y in (-.18, .42): rod(carved, (q * .30, y, .30), (q * .33, y, .49), .022, n=6)
    box(pale, 0, -.17, .32, .40, .28, .07, .03, (.22, 0, 0), top=.8)
    for s in SIDES:
        box(hull2, s * .28, .08, .10, .09, .44, .22, .03, top=.75); box(paint, s * .322, .16, .16, .03, .16, .08, .01)
    lens(0, -.335, .30, .062)
    box(black, 0, -.32, .09, .38, .05, .13, .01)
with part("barrel", parent="turret"):
    for s in SIDES:
        rod(hull2, (s * .11, -.1, .15), (s * .11, -.70, .16), .062, .050)
        rod(chrome, (s * .11, -.36, .154), (s * .11, -.42, .155), .074); rod(hull, (s * .11, -.66, .16), (s * .11, -.80, .163), .078, .066); rod(black, (s * .11, -.80, .163), (s * .11, -.804, .163), .042, n=10)
SHOT = .8                                         # seconds that all of this takes
with part("damage_1", parent="barrel"):           # twice as thick
    for q in SIDES:
        rod(hull, (q * .12, -.30, .155), (q * .12, -.80, .163), .098, .108, n=12); rod(paint, (q * .12, -.42, .157), (q * .12, -.48, .158), .114, n=12); rod(hull2, (q * .12, -.70, .162), (q * .12, -.86, .164), .122, .130, n=12); rod(black, (q * .12, -.85, .164), (q * .12, -.866, .164), .092, n=12)
with part("damage_2", parent="barrel"):           # a mouth around both
    crown(lambda a, out, ahead: Vector((math.cos(a) * .27 * out, -.66 - ahead, .16 + math.sin(a) * .185 * out)), .058, 9)
throat("damage_3", (0, -.10, .44), .72, .150)              # and a third that is all throat
with part("speed_1", parent="turret"):            # a box of shells, and the slot they go in
    box(hull, .44, .50, -.06, .26, .30, .24, .03); box(hull2, .30, .42, -.02, .20, .14, .14, .02); box(tint, .44, .50, .02, .27, .31, .06, .01)
    for q in range(4):
        x, y = .38 + .12 * (q % 2), .43 + .14 * (q // 2); cyl(gold, x, y, .14, .045, .12, n=8); cyl(paint, x, y, .26, .045, .08, .010, n=8)
    box(hull2, .38, -.20, .20, .22, .26, .10, .02); box(black, .43, -.20, .295, .10, .18, .015, 0)
with part("speed_2", parent="turret"):
    box(hull2, -.32, -.20, .36, .16, .24, .08, .02); box(black, -.32, -.20, .435, .10, .16, .015, 0)


def shell():
    rod(gold, (0, .09, 0), (0, -.06, 0), .052, n=8); rod(paint, (0, -.06, 0), (0, -.16, 0), .052, .010, n=8)


hands = lambda slot, box_: lambda t: cycle(t, [(0, slot), (.10, slot), (.34, box_), (.48, box_), (.72, ((slot[0] + box_[0]) / 2 + .02, .98)), (.94, slot, "in")])
right, left = hands((-.22, .42), (.48, .46)), hands((-.20, .56), (.34, .60))
arm(1, 1, (.44, .20, .26), right, 24, a=.46, b=.44, k=1.2, load=shell, holds=lambda t: .46 < t < .95)
arm(2, -1, (-.36, .26, .42), lambda t: left((t + .5) % 1), 24, a=.42, b=.40, k=1.2, load=shell, holds=lambda t: .46 < (t + .5) % 1 < .95)
heart((0, .56, .30), 1.0, [(.44, .20, .26), (-.36, .26, .42)])
for n_, (x, y, h, r) in enumerate(((.17, .06, .26, .115), (-.17, .14, .54, .125), (.03, .26, .86, .150)), 1):
    stalk(n_, x, y, .42, h, r)
    with part("range_%d_tube" % n_, parent="barrel"):
        for q in SIDES:
            y0 = -.80 - .14 * (n_ - 1)
            rod(hull2, (q * .12, y0 + .03, .163), (q * .12, y0 - .14, .164), .064 - .004 * n_, n=10); rod(bone, (q * .12, y0 - .10, .164), (q * .12, y0 - .15, .164), .085, .080, n=10); rod(black, (q * .12, y0 - .14, .164), (q * .12, y0 - .154, .164), .045, n=10)
GRAFTS = dict(speed_3=beat, damage_3=swallow, range_1=stare(0), range_2=stare(.03), range_3=stare(.06))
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


moves("fire", SHOT, casing=thrown, **GRAFTS, **ARMS,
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
ARMS.clear()
BORES = [(x, z) for x in (-1, 1) for z in (-1, 1)]
bore = lambda x, z, far: Vector((x * (.166 + far * .10), -.50 - far, .27 + z * (.117 + far * .12)))
with part("damage_1", parent="barrel"):           # horns, so that each spits a wider load
    for x, z in BORES:
        rod(hull, bore(x, z, -.10), bore(x, z, .10), .122, .138, n=12); rod(paint, bore(x, z, .07), bore(x, z, .11), .148, .154, n=12); rod(black, bore(x, z, .10), bore(x, z, .118), .118, n=12)
with part("damage_2", parent="barrel"):           # a mouth around all four
    crown(lambda a, out, ahead: Vector((math.cos(a) * .42 * out, -.40 - ahead, .27 + math.sin(a) * .34 * out)), .066, 10, 1.05)
throat("damage_3", (0, -.16, .74), .56, .150)     # and two that are all throat
throat("damage_3_low", (0, -.24, -.14), .46, .135)
# Pumps that fill it, each with a hand on it. The handle is down when it fires.
PUMP = lambda t: cycle(t, [(0, 0), (.12, 0), (.46, .36), (.62, .36), (.92, 0, "in")])
for n_, q, late in ((1, 1, 0), (2, -1, .5)):
    x = q * .54
    with part("speed_%d" % n_, parent="turret"):
        box(hull2, q * .44, -.06, .02, .18, .14, .10, .02); cyl(hull, x, -.06, -.16, .105, .10, n=12); cyl(amber, x, -.06, -.06, .088, .22, n=12, bevel=0); cyl(hull, x, -.06, .16, .105, .08, n=12)
    with part("speed_%d_rod" % n_, (x, -.06, .24), parent="turret"):
        rod(chrome, (0, 0, -.30), (0, 0, .10), .034, n=8); rod(paint, (-.11, 0, .11), (.11, 0, .11), .042, n=8)
    down = lambda t, late=late: PUMP((t + late) % 1)
    # It rests as it is when it begins, so what moves it is told from there.
    ARMS["speed_%d_rod" % n_] = lambda t, down=down: ((0, 0, down(t)), (0, 0, 0), 1)
    arm(n_, q, (q * .46, .34, .34), lambda t, down=down: (-.02, .44 + down(t)), 21, a=.38, b=.38, k=1.2)
heart((0, .56, .30), 1.15, [(.46, .34, .34), (-.46, .34, .34)])
for n_, (x, y, h, r) in enumerate(((.22, .10, .22, .120), (-.22, .16, .50, .130), (.03, .28, .84, .155)), 1):
    stalk(n_, x, y, .47, h, r)
    with part("range_%d_tube" % n_, parent="barrel"):
        for x_, z_ in BORES:
            f0 = .11 * (n_ - 1)
            rod(hull2, bore(x_, z_, f0 - .02), bore(x_, z_, f0 + .11), .098, n=10); rod(bone, bore(x_, z_, f0 + .07), bore(x_, z_, f0 + .115), .118, .112, n=10); rod(black, bore(x_, z_, f0 + .11), bore(x_, z_, f0 + .122), .080, n=10)
with part("fire_1", parent="turret"):             # glands that feed a flame at each corner of its mouth
    for q in SIDES:
        ball(flesh, q * .36, -.22, -.06, .12, (1, 1.25, 1), lump=.25, seg=13); ball(amber, q * .40, -.31, -.07, .075, seg=10)
        tube(flesh, [(q * .36, -.28, -.08), (q * .38, -.46, -.06), (q * .36, -.60, .0)], [.065, .048, .044], 8, knob=.2); rod(hull2, (q * .36, -.56, -.02), (q * .36, -.66, .02), .058, .066, n=9)
for q, n_ in ((-1, "l"), (1, "r")):
    with part("fire_1_" + n_, (q * .36, -.66, .02), parent="turret"):
        rod(amber, (0, .02, 0), (0, -.10, .05), .040, .075, n=8); rod(amber, (0, -.10, .05), (0, -.24, .20), .075, .004, n=8); rod(glow, (0, .0, .01), (0, -.13, .09), .034, .01, n=7)
burst = lambda t: ((0, 0, 0), (0, 0, 0), (1 + .8 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)]) + .15 * math.sin(t * 70) * (t > .02), 1 + 1.1 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)]), 1 + .5 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)])))
moves("fire", .7, **GRAFTS, damage_3_low=swallow, fire_1_l=burst, fire_1_r=burst, **ARMS)
export("scatter_tower")

# Everything that matters about the mortar stands on a deck above the crest of a wall, which is 1.26
# high and would swallow it. Its barrel is steeper than the camera looks down, or the player would
# only see a hole.
DECK = 1.28

reset(.7)
cyl(hull2, 0, 0, 0, .49, .14, .46, n=8, turn=E8, bevel=.03)
cyl(hull, 0, 0, .14, .43, .80, .38, n=8, turn=E8, bevel=.02)
cyl(tint, 0, 0, .50, .44, .10, .435, n=8, turn=E8, bevel=.02)
cyl(black, 0, 0, .94, .34, .34, n=12, bevel=0)
for i in range(4):                                # shells in the open magazine of each side
    a = i * math.pi / 2
    box(black, *at(.385, a, .62), .06, .25, .30, .01, (0, -.05, a)); box(paint, *at(.40, a, .16), .06, .22, .26, .02, (0, -.05, a), top=.8)
    for q in SIDES:
        x, y, z = at(.41, a, .63); x -= math.sin(a) * q * .058; y += math.cos(a) * q * .058
        cyl(gold, x, y, z, .046, .15, n=8); cyl(red, x, y, z + .15, .046, .10, .010, n=8, bevel=0)
for i in range(8):                                # armor that opens around the deck like petals
    a = i * math.pi / 4 + E8
    box(tint if i % 2 else pale, *at(.415, a, .93), .07, .30, .36, .03, (0, .20, a), top=.86)
    box(hull2, *at(.465, a, .95), .05, .10, .20, .02, (0, .20, a))
with part("turret", (0, 0, DECK)):                # a throat that points at the sky, on a turning deck
    cyl(hull2, 0, 0, -.06, .40, .08, n=16); cyl(pale, 0, 0, .02, .385, .035, .37, n=16)
    for s in SIDES:                               # the cheeks it hangs in
        box(hull, s * .245, .03, .05, .10, .46, .36, .04, topy=.45); box(tint, s * .30, .03, .07, .03, .30, .16, .01, topy=.6)
        rod(tint, (s * .22, .03, .33), (s * .335, .03, .33), .095, n=12); rod(chrome, (s * .33, .03, .33), (s * .35, .03, .33), .045, n=8)
    box(hull2, 0, -.27, .05, .34, .12, .14, .03, top=.8); lens(0, -.335, .13, .055)
    for x in (-.13, 0, .13):                      # the next shells, behind it
        cyl(gold, x, .31, .05, .058, .17, n=8); cyl(red, x, .31, .22, .058, .12, .010, n=8, bevel=0)
    box(hull, 0, .37, .05, .44, .06, .16, .02)
with part("barrel", parent="turret"):
    d = Vector((0, -.34, .94)).normalized()
    p = Vector((0, .05, .27))
    LONG = .60
    ball(hull2, *(p - d * .06), .185, seg=16); rod(hull, p - d * .06, p + d * (LONG - .08), .165, .142, n=16)
    for q in (.06, .16, .31):                     # it can swallow
        rod(tint if q > .1 else hull2, p + d * q, p + d * (q + (.10 if q > .1 else .06)), .186 - q * .05, n=16)
    rod(pale, p + d * (LONG - .14), p + d * LONG, .165, .200, n=16); rod(black, p + d * (LONG - .01), p + d * (LONG + .005), .150, n=16)
    for s in SIDES:
        rod(hull2, (s * .13, -.25, .06), Vector((s * .13, -.25, .06)).lerp(p + d * .34 + Vector((s * .12, 0, 0)), .55), .042, n=8); rod(chrome, (s * .13, -.25, .06), p + d * .34 + Vector((s * .12, 0, 0)), .026, n=8)
up = Vector((0, d.z, -d.y))
end = p + d * LONG
ring = lambda a, r, l: end + Vector((math.cos(a) * r, 0, 0)) + up * math.sin(a) * r + d * l
ARMS.clear()
with part("damage_1", parent="barrel"):           # a wider barrel, for wider shells
    rod(hull, p + d * .16, p + d * .54, .205, .225, n=16); rod(paint, p + d * .28, p + d * .35, .232, n=16); rod(hull2, p + d * .50, end + d * .05, .240, .275, n=16); rod(black, end + d * .04, end + d * .058, .210, n=16)
with part("damage_2", parent="barrel"):           # with a mouth around it
    crown(lambda a, out, ahead: ring(a, .265 * out, ahead - .06), .060, 8, 1.0)
with part("damage_3", p + d * .06, parent="barrel"):   # and a sac that swells before it spits
    ball(flesh, 0, 0, 0, .31, (1.05, .95, .92), lump=.22, seg=18); ball(core, 0, .06, .20, .20, (1.15, 1, .7), seg=12)
    for x, y, z, r in ((.33, -.05, .10, .10), (-.34, .04, .06, .12), (.22, .22, .16, .09), (-.16, .26, .10, .10)):
        ball(slime, x, y, z, r, seg=9)
for n_, q in ((1, 1), (2, -1)):                   # baskets of shells on both sides, and trays that lead into it
    with part("speed_%d" % n_, parent="turret"):
        box(hull, q * .44, .34, .02, .24, .30, .20, .03); box(hull2, q * .32, .26, .06, .16, .14, .12, .02); box(paint, q * .44, .34, .10, .25, .31, .05, .01)
        for i in range(4):
            x, y = q * .44 - .055 + .11 * (i % 2), .27 + .14 * (i // 2); cyl(paint, x, y, .18, .062, .12, n=8); cyl(hull2, x, y, .30, .060, .09, .012, n=8)
        box(hull2, q * .33, -.12, .62, .22, .24, .05, .02, (.35, 0, 0)); box(black, q * .36, -.12, .668, .13, .18, .015, 0, (.35, 0, 0)); rod(hull2, (q * .33, -.10, .60), (q * .27, .02, .36), .035, n=7)


def bomb():
    ball(paint, 0, -.02, 0, .085, seg=9); rod(hull2, (0, .02, 0), (0, .15, 0), .045, .06, n=8)


serve = lambda t: cycle(t, [(0, (-.20, .92)), (.14, (-.20, .92)), (.36, (.36, .52)), (.50, (.36, .52)), (.74, (.10, 1.24)), (.93, (-.20, .92), "in")])
arm(1, 1, (.44, .10, .42), serve, 48, a=.46, b=.44, k=1.25, load=bomb, holds=lambda t: .48 < t < .94)
arm(2, -1, (-.44, .10, .42), lambda t: serve((t + .5) % 1), 48, a=.46, b=.44, k=1.25, load=bomb, holds=lambda t: .48 < (t + .5) % 1 < .94)
heart((0, .46, .34), 1.0, [(.38, .10, .42), (-.38, .10, .42)])
for n_, (x, y, h, r) in enumerate(((.25, .22, .34, .115), (-.25, .24, .62, .125), (.0, .34, .92, .150)), 1):
    stalk(n_, x, y, .40, h, r)
    with part("range_%d_tube" % n_, parent="barrel"):
        q = end + d * .13 * (n_ - 1)
        rod(hull2, q - d * .02, q + d * .13, .182, .178, n=16); rod(bone, q + d * .08, q + d * .135, .212, .206, n=16); rod(black, q + d * .13, q + d * .142, .150, n=16)


def spit(t):
    b = cycle(t, [(0, 0), (.08, -.30, "out"), (.35, 0), (.62, .22), (.80, .0), (.999, 0)])
    return (0, 0, 0), (0, 0, 0), (1 + b, 1 + b * .8, 1 + b)


moves("fire", 1.6, **{**GRAFTS, "damage_3": spit}, **ARMS)
export("mortar")

# --- the Gazer -------------------------------------------------------------------
# An eyeball in a steel eyelid, with miniguns in its pupil. The game moves all of it, see EyeLook,
# which also says where the guns stand. Everything is seen from the middle
# of the eye, and has to fit into what is around it: the ball, the guns drawn back into it, five
# shutters one inside the other, and the housing.

EYE = 1.80                                        # how high its middle is
BALL = .385
IRIS = math.radians(50)                           # the ball is cut flat there, for the iris
SHUT = .402                                       # the innermost shutter, and how much larger the next is
SHUT_STEP = .013
HOUSE = .470
OPEN = (-45, 72)                                  # degrees from straight ahead, down and up
sclera = mat("sclera", (0.88, 0.83, 0.70), .12, skin="veins")
iris = mat("iris", (1.0, 1.0, 1.0), .2, light=.45, tinted=True)
iris2 = mat("iris2", (.34, .42, .30), .2, light=.25, tinted=True)
rim = mat("limbus", (.05, .07, .02), .2)
pod_ = mat("pod", (.030, .026, .034), .15)
lip = mat("pod_lip", (.105, .085, .110), .12)


def on(r, u, e):
    """A spot on a ball: u degrees to the side, and e degrees up from the front."""
    u, e = math.radians(u), math.radians(e)
    return Vector((math.sin(u) * r, -math.cos(u) * math.cos(e) * r, math.cos(u) * math.sin(e) * r))


def lune(m, r, thick, e0, e1, wide=84, across=12, step=10):
    """A piece of a hollow ball, like the peel of an orange slice, with its tips at the sides. It has no
    inner side, because something always stands in front of that."""
    along = max(2, round((e1 - e0) / step))
    spot = lambda rr, i, j: on(rr, -wide + 2 * wide * i / across, e0 + (e1 - e0) * j / along)
    w = across + 1
    v = [spot(rr, i, j) for rr in (r + thick, r) for j in range(along + 1) for i in range(w)]
    n = w * (along + 1)
    f = []
    for j in range(along):
        for i in range(across):
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)
            f.append(q)
    edge = [i for i in range(w)] + [j * w + across for j in range(1, along + 1)] + [along * w + i for i in range(across - 1, -1, -1)] + [j * w for j in range(along - 1, 0, -1)]
    f += [(a, b, b + n, a + n) for a, b in zip(edge, edge[1:] + edge[:1])]
    o = mesh("lune", v, f, m)
    if o.data.polygons[0].normal.dot(o.data.polygons[0].center) < 0: o.data.flip_normals()
    for k, p in enumerate(o.data.polygons):
        p.use_smooth = k < along * across
    return o


PUPILS = [(3, .165, .082), (4, .186, .102), (5, .212, .124), (6, .242, .150)]   # guns, how large it is, and the ring they stand in
SOCKET = .066


def minigun(name, letter, barrels=6):
    """Its front is at -.095. It stands in a socket of the pupil, so that only its front shows."""
    with part(name, (0, -PUPIL, 0), parent="eye"):
        for i in range(barrels):
            a = i * math.tau / barrels
            x, z = math.cos(a) * .040, math.sin(a) * .040
            rod(chrome if i % 2 else hull, (x, .02, z), (x, -.095, z), .0185, n=7)
            rod(black, (x, -.095, z), (x, -.097, z), .011, n=6)
        rod(hull2, (0, -.030, 0), (0, -.046, 0), .061, n=12)
        rod(gold, (0, .02, 0), (0, -.085, 0), .020, .012, n=8)
    with part("damage_1_" + letter, parent=name):   # every barrel gets a thicker mouth
        rod(paint, (0, -.046, 0), (0, -.060, 0), .063, n=12)
        for i in range(barrels):
            a = i * math.tau / barrels
            x, z = math.cos(a) * .040, math.sin(a) * .040
            rod(gold, (x, -.070, z), (x, -.100, z), .0205, .0235, n=8); rod(black, (x, -.100, z), (x, -.102, z), .017, n=7)


def facing(o, way):
    """All sides of a shape look to way(middle of a side)."""
    for p in o.data.polygons:
        if p.normal.dot(way(p.center)) < 0: p.flip()
    return o


def ridges(y, inner, big, n=36):
    """The iris, whose ridges run into the pupil."""
    for m, odd in ((iris, 0), (iris2, 1)):
        v, f = [], []
        for i in range(odd, n, 2):
            a, b, c = ((i + q) * math.tau / n for q in (-.62, 0, .62))
            k = len(v)
            v += [(math.cos(q) * rr, y - lift, math.sin(q) * rr) for rr, lift in ((inner, 0), (big, 0)) for q, lift in ((a, 0), (b, .003 if odd else .0015), (c, 0))]
            f += [(k, k + 3, k + 4, k + 1), (k + 1, k + 4, k + 5, k + 2)]
        facing(mesh("iris", v, f, m), lambda c: Vector((0, -1, 0)))


def pod(count, size, ring):
    """The pupil: like the head of a lotus, with a socket for each gun. Its face is .012 in front of the
    iris, and the first gun stands on top."""
    from mathutils.geometry import tessellate_polygon
    front, deep = -.012, .11
    spots = [(math.sin(i * math.tau / count) * ring, math.cos(i * math.tau / count) * ring) for i in range(count)]
    around = lambda x, z, r, n: [Vector((x + math.cos(q * math.tau / n) * r, z + math.sin(q * math.tau / n) * r, 0)) for q in range(n)]
    loops = [around(0, 0, size * .95, 36)] + [around(x, z, SOCKET, 14) for x, z in spots]
    flat_ = [p for loop in loops for p in loop]
    facing(mesh("pod", [(p.x, front, p.y) for p in flat_], [tuple(t) for t in tessellate_polygon(loops)], pod_), lambda c: Vector((0, -1, 0)))
    tube(pod_, [(math.cos(a) * size * .95, front + .008, math.sin(a) * size * .95) for a in [q * math.tau / 28 for q in range(29)]], [.011] * 29, 8, steps=1)
    for x, z in spots:
        n = 14
        rim_ = around(x, z, SOCKET, n)
        v = [(p.x, y, p.y) for y in (front, deep) for p in rim_]
        facing(mesh("socket", v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], black), lambda c: Vector((x - c.x, 0, z - c.z)))
        rod(black, (x, deep, z), (x, deep + .004, z), SOCKET, n=12)
        tube(lip, [(x + math.cos(a) * (SOCKET + .002), front - .001, z + math.sin(a) * (SOCKET + .002)) for a in [q * math.tau / 16 for q in range(17)]], [.0075] * 17, 7, steps=1)


reset(.7)
tower_base(.42, .95)
neck(.58, 1.30, .28, 3)
for s in SIDES:                                   # what it fires, in drums, and the belts that lead up from them
    rod(hull2, (s * .28, .22, .60), (s * .44, .22, .60), .17, n=14); rod(tint, (s * .33, .22, .60), (s * .39, .22, .60), .178, n=14); rod(chrome, (s * .43, .22, .60), (s * .46, .22, .60), .06, n=9)
    for i in range(9):
        t = i / 8
        p = Vector((s * (.36 - .17 * t * t), .08 - .02 * t, .62 + .68 * t))
        rod(gold, p + Vector((-.055, 0, 0)), p + Vector((.03, 0, 0)), .024, n=7); rod(paint, p + Vector((.03, 0, 0)), p + Vector((.065, 0, 0)), .024, .006, n=7)
PUPIL = BALL * math.cos(IRIS) + .004
with part("housing", (0, 0, EYE)):
    cyl(hull2, 0, 0, -.56, .25, .07, n=16); cyl(chrome, 0, 0, -.50, .21, .05, n=16)
    lune(hull, HOUSE, .020, OPEN[1], 360 + OPEN[0])
    lune(hull2, HOUSE, .045, OPEN[1] - 1, OPEN[1] + 13, wide=78)          # the brow, and the lower lid
    lune(hull2, HOUSE, .040, OPEN[0] - 11, OPEN[0] + 1, wide=78)
    lune(paint, HOUSE, .050, OPEN[1] + 3, OPEN[1] + 8, wide=62)
    for e in (118, 160, 202, 244): lune(pale, HOUSE, .032, e - 5, e + 5, wide=66)     # ribs over the back
    for s in SIDES:
        rod(hull2, (s * .42, 0, 0), (s * .50, 0, 0), .135, .120, n=16); rod(paint, (s * .50, 0, 0), (s * .515, 0, 0), .085, n=14); rod(chrome, (s * .51, 0, 0), (s * .53, 0, 0), .045, n=8)
        rod(hull2, (s * .46, .10, -.08), on(.51, s * 48, 110).lerp(Vector((s * .46, .10, -.08)), .45), .036, n=8); rod(chrome, (s * .46, .10, -.08), on(.51, s * 48, 110), .021, n=8)
        rod(hull2, (s * .38, .02, -.10), (s * .20, .02, -.50), .06, .07, n=9)
    # The nerve behind it, which is fed by the neck
    tube(flesh, [(0, .44, .04), (0, .56, -.06), (0, .50, -.26), (0, .24, -.46)], [.11, .095, .085, .10], 11, knob=.18)
    for q in (.10, -.12): tube(hose, [(q, .43, .10), (q * 1.6, .54, -.08), (q * 1.5, .44, -.30), (q, .20, -.48)], [.026] * 4, 7)
    cyl(hull2, 0, .40, .03, .15, .09, n=14, rot=(-math.pi / 2, 0, 0))
for i in range(5):                                # the innermost comes down furthest
    with part("shutter_%d" % (i + 1), parent="housing"):
        r = SHUT + SHUT_STEP * (4 - i)
        lune(hull if i % 2 else pale, r, .008, OPEN[1], OPEN[1] + 28, step=14)
        lune(black, r, .0115, OPEN[1] + 5, OPEN[1] + 7.5, wide=80, step=5)   # a groove, and a thick edge below it
        lune(paint if i == 4 else hull2, r, .012, OPEN[1] - .5, OPEN[1] + 5, wide=80, step=6)
with part("eye", parent="housing"):
    ball(sclera, 0, 0, 0, BALL, rot=(-math.pi / 2, 0, 0), seg=40, cut=-math.cos(IRIS))
    big, y = BALL * math.sin(IRIS), -BALL * math.cos(IRIS)
    rod(black, (0, y + .14, 0), (0, y + .13, 0), big * 1.05, n=20)
    tube(rim, [(math.cos(a) * big, y, math.sin(a) * big) for a in [q * math.tau / 24 for q in range(25)]], [.013] * 25, 6, steps=1)
    for i, (u, e, l) in enumerate(((58, 24, 26), (62, -14, 22), (-57, 30, 24), (-63, -8, 26), (12, 62, 20), (-20, 58, 22), (30, -52, 18), (-26, -54, 20))):
        out = Vector((u, e, 0)).normalized()      # veins that crawl towards it
        side = Vector((-out.y, out.x, 0)) * 7
        tube(flesh, [on(BALL + .001, *(Vector((u, e, 0)) + out * l * q + side * w).xy) for q, w in ((0, 0), (.35, .6), (.7, -.4), (1.1, .5))], [.003, .007, .009, .012], 5, steps=3)
for count, size, ring in PUPILS:                  # one for each number of guns, with what it leaves of the iris
    with part("iris_%d" % count, parent="eye"):
        ridges(y, size * .90, big)
    with part("pupil_%d" % count, (0, -PUPIL, 0), parent="eye"):
        pod(count, size, ring)
for name, letter in (("gun_1", "a"), ("gun_2", "b"), ("gun_3", "c"), ("speed_1_gun", "d"), ("speed_2_gun", "e"), ("speed_3_gun", "f")):
    minigun(name, letter)
with part("damage_2", parent="housing"):          # gums and fangs instead of lashes
    crown(lambda a, out, ahead: on(HOUSE + .035 + ahead * .75, math.cos(a) * 66 * out, 13 + math.sin(a) * 62 * out), .046, 12, .8)
throat("damage_3", (0, .24, .61), .38, .120, .8, parent="housing")
with part("damage_3_seat", parent="housing"):
    box(hull2, 0, .12, .42, .22, .26, .11, .02, top=.8)
for n_, (x, y, z, h, r) in enumerate(((.27, .20, .34, .26, .100), (-.27, .24, .32, .48, .110), (.0, .44, .24, .92, .130)), 1):
    stalk(n_, x, y, z, h, r, parent="housing")
moves("fire", .8, damage_3=swallow, range_1=stare(0), range_2=stare(.03), range_3=stare(.06))
export("gazer")
