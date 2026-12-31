"""The wall and the towers. Towers get a part per level of each improvement: <id>_<level>.

A tower is a head on a neck, with one lens to look through: a machine that is waiting to become
something alive. What an upgrade does can be seen in what it adds, see below.
"""
from kit import *
from cult import strand, sinew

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
        box(hole, x, y, .95, .05, .34, .1, 0, (0, -.065, a))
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
        box(hole, x, y, z, .06, .15, .20, .01, (0, -.2, b)); box(glow, x + math.cos(b) * .02, y + math.sin(b) * .02, z + .04, .05, .07, .12, 0, (0, -.2, b))


def neck(z0, z1, r, rings):
    """What carries the head: a steel spine in rings, with pistons and hoses along it."""
    cyl(hole, 0, 0, z0, r * .7, z1 - z0, n=10, bevel=0)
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
        rod(hull2, (0, -long * .42, 0), (0, -long * .52, 0), r * 1.14, n=14); rod(bone, (0, -long + .03, 0), (0, -long - .04, 0), r * 1.24, r * 1.30, n=14); rod(hole, (0, -long - .03, 0), (0, -long - .048, 0), r * 1.02, n=14)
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


GRAFTS = dict(speed_3=beat, damage_3=swallow, range_1=stare(0), range_2=stare(.03), range_3=stare(.06))

# --- the Scatter Tower -------------------------------------------------------------
# A monstrous skull without a lower jaw, thrown back on its neck so that its mouth is open. The guns
# lie in the mouth, and jump back into it one after the other with every shot. BuildingLook leaves the barrel alone, because
# `fire` moves it, see `kick` in resources/shot_looks/pellets.tres.

old = mat("skullbone", (0.70, 0.60, 0.41), .6, skin="clay")
tooth = mat("tooth", (0.90, 0.82, 0.62), .3, skin="clay")
raw = mat("raw", (0.42, 0.035, 0.055), .1, alive=1.0, skin="muscle")
horn = mat("horn", (0.115, 0.075, 0.060), .35, skin="clay")
horn2 = mat("horn_tip", (0.56, 0.45, 0.30), .35, skin="clay")
BACK = math.radians(30)                           # how far its head is thrown back
HINGE = Vector((0, .16, .16))


def S(x, y, z):
    """A spot on the skull, as if it looked straight ahead, seen from the turret."""
    y, z = y - HINGE.y, z - HINGE.z
    return Vector((x, HINGE.y + y * math.cos(BACK) + z * math.sin(BACK), HINGE.z - y * math.sin(BACK) + z * math.cos(BACK)))


def spike(m, points, radii, tip):
    """A horn through points, with ridges, whose end is of tip."""
    tube(m, points, radii, 9, knob=.10, steps=4)
    a, b, q = Vector(points[-2]), Vector(points[-1]), .45
    rod(tip, a.lerp(b, q), b + (b - a) * .15, (radii[-2] * (1 - q) + radii[-1] * q) * 1.10, .003, n=8)


def meat(a, b, r, out, flat=.7, arch=.3):
    """A muscle on the skull, tied to it with sinew at both ends."""
    a, b = S(*a), S(*b)
    strand(raw, a, b, r, S(*out) - S(0, 0, 0), flat=flat, arch=arch, n=8, rings=7)
    for p, q in ((a, b), (b, a)): rod(sinew, p, p.lerp(q, .16), r * .34, r * .42, n=6)


HOLES = [
    oval((.150, -.300, .395), (.090, .130, .078), (0, .35, -.15)),               # the eyes
    oval((.275, -.215, .425), (.042, .080, .038), (0, .3, -.6)),                 # and a small one beside each
    limb_([(.030, -.52, .275), (.048, -.42, .345)], [.026, .034]),                # the nose
]

reset(.7)
tower_base(.43, .95)
neck(.58, 1.46, .30, 3)
for s in SIDES:                                   # what it spits, in tanks on both sides
    cyl(hull2, s * .36, .20, .30, .10, .07, n=12); cyl(amber, s * .36, .20, .37, .078, .30, n=12, bevel=0); cyl(hull2, s * .36, .20, .67, .10, .07, .06, n=12)
    tube(hose, [(s * .36, .20, .73), (s * .40, .24, 1.10), (s * .20, .18, 1.42)], [.03] * 3, 7)
with part("turret", (0, 0, 1.52)):
    # The steel it is bolted to: a turning ring, a throat behind the mouth, and a tray below the guns
    cyl(hull2, 0, 0, -.06, .33, .08, n=16); cyl(tint, 0, 0, .02, .30, .05, .27, n=16)
    box(hull, 0, .10, .05, .40, .46, .16, .05, top=.85)
    box(hull2, 0, -.20, .04, .30, .30, .06, .02); box(paint, 0, -.352, .045, .26, .012, .045, 0)
    for s in SIDES:                               # where a jaw would hang there is a clamp with a pin
        box(hull2, s * .30, .13, .02, .08, .20, .22, .03, top=.75); rod(tint, (s * .27, .13, .23), (s * .365, .13, .23), .085, n=12); rod(chrome, (s * .36, .13, .23), (s * .385, .13, .23), .045, n=8)
    sculpt(old, [
        oval((0, .13, .44), (.31, .35, .27)),                                   # the brain case
        oval((0, -.22, .30), (.215, .27, .165)),                                # the snout
        limb_([(.05, -.27, .455), (.17, -.24, .51), (.30, -.10, .50)], [.055, .062, .045]),   # a scowling brow
        limb_([(.17, -.34, .24), (.31, -.16, .27), (.355, .04, .30), (.28, .22, .34)], [.055, .062, .046, .05]),   # the cheekbone
        limb_([(0, -.46, .185), (.13, -.42, .18), (.205, -.25, .18), (.215, -.04, .20)], [.05, .055, .055, .05]),    # the gums of the upper jaw
        limb_([(0, -.20, .52), (0, .06, .72), (0, .34, .66), (0, .47, .47)], [.035, .042, .050, .04]),               # a crest
        limb_([(.24, .22, .36), (.24, .30, .20)], [.07, .05]),                    # where the jaw was
    ], [
        *HOLES,
        oval((.40, .10, .45), (.13, .15, .10)),                                  # the temples
        limb_([(0, -.36, .02), (0, .20, .10)], [.165, .185]),                    # the mouth
        oval((0, -.12, .13), (.165, .30, .12)),
    ], melt=.075, carve=.022, cell=.019, keep=.17, place=lambda v: S(*v),
        inside=(hole, lambda v: v[2] < .24 and v[0] < .185 and v[1] > -.42 or min(far(v) for far in HOLES) < .004))
    for x, y, l, r in ((.034, -.485, .10, .026), (.100, -.462, .20, .038), (.165, -.390, .12, .030), (.200, -.305, .15, .034), (.215, -.215, .10, .029), (.222, -.130, .085, .027), (.222, -.05, .07, .025)):
        for s in SIDES:                           # its upper teeth, two of them fangs
            p = Vector((s * x, y, .165)); tube(tooth, [S(*(p + Vector((0, 0, .03)))), S(*(p - Vector((0, 0, l * .45)))), S(*(p + Vector((0, .05 * l / .2, -l))))], [r, r * .80, .003], 8, steps=2)
    # A lens in one eye. The other one waits for something to grow there
    d = (S(-.16, -.42, .42) - S(-.15, -.30, .395)).normalized(); c = S(-.150, -.335, .400)
    rod(hull2, c - d * .05, c + d * .035, .068, n=14); rod(cyan, c + d * .03, c + d * .042, .050, n=14); rod(black, c + d * .04, c + d * .047, .021, n=10)
    for s in SIDES:                               # hoses from its neck into the back of its head
        a, b = Vector((s * .16, .30, .10)), S(s * .17, .40, .56); u = (b - S(0, .10, .44)).normalized()
        rod(chrome, b - u * .04, b + u * .035, .050, n=9); rod(tint, b + u * .02, b + u * .05, .058, n=9); rod(chrome, a, a + Vector((0, .07, 0)), .05, n=9)
        tube(hose, [a + Vector((0, .05, 0)), a + Vector((0, .20, .05)), b + u * .16, b + u * .03], [.032] * 4, 8, steps=4)
    for x, y, z in ((.10, .02, .705), (-.13, .20, .690)):   # bolts through the bone
        rod(chrome, S(x, y, z - .03), S(x * 1.05, y, z + .012), .024, n=7)
OUT = .035                                        # how far up the guns point
gun = lambda x, z, y: Vector((x * .083, y, .195 + z * .080 - (y + .2) * OUT * 3))
MOUTH = -.51                                      # how far the guns reach out. The front teeth are at -.33
GUNS = dict(zip(("barrel", "barrel_2", "barrel_3", "barrel_4"), ((-1, 1), (1, -1), (1, 1), (-1, -1))))   # in the order they fire
for name, (x, z) in GUNS.items():
    with part(name, parent="turret"):
        rod(hull, gun(x, z, -.10), gun(x, z, MOUTH + .01), .056, .060, n=11); rod(tint, gun(x, z, MOUTH + .13), gun(x, z, MOUTH + .09), .071, n=11); rod(hull2, gun(x, z, MOUTH + .06), gun(x, z, MOUTH), .072, .077, n=11); rod(hole, gun(x, z, MOUTH + .004), gun(x, z, MOUTH - .003), .054, n=10)
ARMS.clear()

# What damage adds: meat that grows over the bone, and a pair of horns with each level
with part("damage_1", parent="turret"):
    for s in SIDES:
        meat((s * .36, -.05, .32), (s * .17, .16, .70), .085, (s, 0, .6)); meat((s * .35, .05, .33), (s * .20, .30, .66), .080, (s, .3, .5))     # what once closed its jaw
        spike(horn, [S(s * .25, -.02, .57), S(s * .44, -.02, .66), S(s * .56, -.10, .82), S(s * .54, -.17, 1.06)], [.085, .066, .040, .006], horn2)
for i, (name, (x, z)) in enumerate(GUNS.items()):
    with part("damage_1_guns_%d" % (i + 1), parent=name):
        rod(paint, gun(x, z, MOUTH + .05), gun(x, z, MOUTH - .02), .079, .083, n=11); rod(hole, gun(x, z, MOUTH - .018), gun(x, z, MOUTH - .024), .064, n=10)
with part("damage_2", parent="turret"):
    for s in SIDES:
        meat((s * .20, -.38, .27), (s * .34, -.10, .31), .070, (s, -.6, .2)); meat((s * .30, .12, .28), (s * .25, .40, .48), .095, (s, .6, .1)); meat((s * .09, -.16, .56), (s * .07, .24, .74), .062, (s * .4, 0, 1))
        # rams' horns that curl around its cheeks
        spike(horn, [S(s * .27, .20, .60), S(s * .47, .34, .66), S(s * .62, .24, .50), S(s * .60, .02, .36), S(s * .53, -.16, .38), S(s * .56, -.28, .50)], [.105, .096, .078, .058, .036, .006], horn2)
with part("damage_3", parent="turret"):
    for s in SIDES:
        meat((s * .13, .40, .60), (s * .10, .52, .22), .10, (s * .5, 1, .1)); meat((s * .30, .28, .50), (s * .24, .44, .16), .085, (s, .7, 0))
        meat((s * .05, -.42, .33), (s * .08, -.20, .52), .045, (s * .3, -.5, 1))
        spike(horn, [S(s * .10, .16, .70), S(s * .17, .30, .92), S(s * .27, .38, 1.10), S(s * .29, .34, 1.32)], [.085, .066, .040, .006], horn2)
    for s, l in ((-1, .16), (1, .12)): drip(S(s * .30, -.18, .25), l, .020)
with part("damage_3_nose", parent="turret"):      # and one on its nose
    spike(horn, [S(0, -.40, .40), S(0, -.50, .54), S(0, -.50, .72)], [.062, .038, .005], horn2)

# What speed adds: an autoloader per level, on the right, on the left and behind. A drum of shells turns on
# by one, and an arm throws the next one into a breech in the skull while the guns are inside.
LOADS = {}


def shot_shell(x, y, z, k=1.0):
    cyl(gold, x, y, z, .046 * k, .12 * k, n=7, bevel=0); cyl(paint, x, y, z + .12 * k, .046 * k, .055 * k, .016 * k, n=7, bevel=0)


def autoloader(level, spot, turn, reach, late):
    """Its own front, +X before it is turned, is away from the skull."""
    name = "speed_%d" % level
    with part(name, spot, turn=turn, parent="turret"):
        box(hull2, -.12, 0, -.13, .34, .15, .08, .02); cyl(hull, .02, 0, -.10, .195, .07, n=14); cyl(tint, .02, 0, -.03, .20, .035, n=14)
        for q in SIDES:                           # the frame that its arm hangs in
            box(hull, -.215, q * .095, -.08, .07, .035, .34, .01); rod(chrome, (-.215, q * .075, .22), (-.215, q * .13, .22), .040, n=8)
        rod(hull2, (-.215, -.10, .22), (-.215, .10, .22), .022, n=7)
        # the breech, a funnel that leads into the skull
        a = Vector((-.215 - reach, 0, .30)); rod(hull2, a + Vector((-.10, 0, -.06)), a + Vector((.05, 0, .04)), .075, .100, n=11); rod(hole, a + Vector((.05, 0, .04)), a + Vector((.054, 0, .043)), .078, n=11)
    with part(name + "_drum", (.02, 0, .0), parent=name):
        cyl(hull2, 0, 0, 0, .045, .20, n=8); cyl(chrome, 0, 0, .20, .06, .025, n=8)
        for i in range(6):
            shot_shell(math.cos(i * math.tau / 6) * .125, math.sin(i * math.tau / 6) * .125, .005)
    with part(name + "_arm", (-.215, 0, .22), parent=name):   # lies over the drum while it rests
        for q in SIDES: rod(paint, (0, q * .055, 0), (.24, q * .040, .015), .024, .020, n=7)
        rod(chrome, (.24, -.055, .015), (.24, .055, .015), .026, n=7); rod(chrome, (.05, 0, -.01), (.20, 0, .0), .016, n=6)
        box(hull2, .245, 0, -.02, .05, .11, .06, .01)
    with part(name + "_load", (.245, 0, -.02), parent=name + "_arm"):
        rod(gold, (0, 0, .02), (0, 0, -.11), .046, n=9); rod(paint, (0, 0, .02), (0, 0, .08), .046, .016, n=8)
    LOADS[name + "_drum"] = lambda t: ((0, 0, 0), (0, 0, math.tau / 6 * cycle(t, [(0, 0), (.62, 0), (.80, 1.15, "in"), (.88, 1), (.999, 1)])), 1)
    LOADS[name + "_arm"] = lambda t: ((0, 0, 0), (0, cycle(t, [(0, 0), (.06 + late, 0), (.12 + late, .10), (.30 + late, -2.45, "in"), (.42 + late, -2.45), (.74, 0), (.999, 0)]), 0), 1)
    LOADS[name + "_load"] = lambda t: ((0, 0, 0), (0, 0, 0), 1 if t < .30 + late or t > .88 else 0)


autoloader(1, (.56, .20, .03), 0, .03, 0)
autoloader(2, (-.56, .20, .03), math.pi, .03, .05)
autoloader(3, (0, .72, .16), math.pi / 2, .03, .10)

# What range adds: an eye on a stalk per level. The first one grows out of the empty socket
stalk(1, *S(.150, -.315, .400), .30, .105)
stalk(2, *S(-.17, .16, .68), .42, .120)
stalk(3, *S(.05, .34, .66), .70, .145)
with part("fire_1", parent="turret"):             # glands below its cheeks that feed a flame at each corner of its mouth
    for q in SIDES:
        ball(flesh, q * .33, -.12, .20, .10, (1, 1.25, 1), lump=.25, seg=13); ball(amber, q * .37, -.18, .19, .065, seg=10)
        tube(flesh, [(q * .33, -.18, .18), (q * .33, -.34, .19), (q * .30, -.46, .22)], [.060, .045, .040], 8, knob=.2); rod(hull2, (q * .305, -.42, .21), (q * .29, -.52, .24), .052, .060, n=9)
for q, n_ in ((-1, "l"), (1, "r")):
    with part("fire_1_" + n_, (q * .29, -.52, .24), parent="turret"):
        rod(amber, (0, .02, 0), (0, -.10, .05), .040, .075, n=8); rod(amber, (0, -.10, .05), (0, -.24, .20), .075, .004, n=8); rod(glow, (0, .0, .01), (0, -.13, .09), .034, .01, n=7)
burst = lambda t: ((0, 0, 0), (0, 0, 0), (1 + .8 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)]) + .15 * math.sin(t * 70) * (t > .02), 1 + 1.1 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)]), 1 + .5 * cycle(t, [(0, 0), (.06, 1, "out"), (.45, 0), (.999, 0)])))
# One after the other the guns jump back until nothing of them is left outside, wait, and come out again,
# like those of a flak gun. The last one is out again before the next shot. TURN is `in_turn` in
# resources/shot_looks/pellets.tres, so that each flashes as it jumps.
TURN = .17
GULP = .28
def recoil(i):
    return lambda t: ((0, cycle(max(0, t - TURN * i), [(0, 0), (.05, GULP, "out"), (.20, GULP), (.42, -.02), (.47, 0), (.999, 0)]), 0), (0, 0, 0), 1)


moves("fire", .7, **{name: recoil(i) for i, name in enumerate(GUNS)}, range_1=stare(0), range_2=stare(.03), range_3=stare(.06), fire_1_l=burst, fire_1_r=burst, **LOADS)
export("scatter_tower")

# --- the Gun Tower -----------------------------------------------------------------
# A torso on a turning waist, with a gun where its head would be. Every level of speed puts one more
# gun into the row, and the arms punch as they fire. The game turns all of it, moves the guns of the
# row aside for new ones and says when an arm punches, see TorsoLook. LANE is how wide a gun is, there too.
# Like at the Scatter Tower, the barrels jump back one after the other by themselves.

body_skin = mat("torso", (0.66, 0.42, 0.31), .3, alive=1.0, skin="veins")
knuckle = mat("knuckle", (0.60, 0.33, 0.24), .3, skin="clay", edge=1.0)
LANE = .18
REST = Vector((0, 0, .60))                        # the waist, the hips on it, and the neck on those
HIPS = .66
NECK = .62


def sinews(points, out, r=.075, flat=.8, arch=.3, m=raw):
    """A muscle of the torso, tied down at both ends."""
    a, b = Vector(points[0]), Vector(points[1])
    strand(m, a, b, r, out, flat=flat, arch=arch, n=8, rings=6)
    for p, q in ((a, b), (b, a)): rod(sinew, p, p.lerp(q, .15), r * .34, r * .42, n=6)


reset(.7)
tower_base(.42, .95)
with part("waist", REST):
    cyl(hull2, 0, 0, -.04, .33, .07, n=16); neck(.03, HIPS - .05, .24, 3)
    cyl(hull2, 0, 0, HIPS - .11, .27, .07, .30, n=16); cyl(tint, 0, 0, HIPS - .04, .30, .035, .28, n=16)
    for s in SIDES:                               # hip plates, so that one sees which way it stands
        box(hull, s * .27, -.02, HIPS - .16, .10, .26, .15, .03, top=.8); box(paint, s * .315, -.02, HIPS - .11, .03, .14, .06, .01)
    box(hull2, 0, -.27, HIPS - .15, .20, .07, .13, .02, top=.8)
with part("turret", (0, 0, HIPS), parent="waist"):
    cyl(hull2, 0, 0, 0, .215, .05, n=16)          # a belt that holds the flesh
    sculpt(body_skin, [
        oval((0, .02, .10), (.175, .135, .15)),                                 # belly
        oval((0, .04, .31), (.25, .165, .19)),                                  # ribs
        oval((.118, -.105, .375), (.135, .080, .092), (0, 0, -.25)),            # chest
        oval((.21, .08, .25), (.095, .105, .17)),                               # sides of the back
        limb_([(.03, .05, .54), (.28, .03, .455)], [.080, .085]),                # shoulders
        limb_([(0, .04, .46), (0, .02, .62)], [.125, .100]),                     # neck
        *[oval((.052, -.115 + .012 * (i == 0), .055 + .078 * i), (.052, .040, .037)) for i in range(3)],   # belly muscles
    ], [
        limb_([(0, .235, .05), (0, .245, .46)], [.030, .030]),                   # the furrow of its spine
        limb_([(0, -.215, .30), (0, -.215, .44)], [.022, .022]),
    ], melt=.045, carve=.020, cell=.019, keep=.18)
    for i in range(5):                            # a spine of steel
        box(pale, 0, .205 - .012 * abs(i - 2), .07 + .085 * i, .085, .06, .060, .015, top=.7)
    for s in SIDES:                               # a harness over the shoulders that carries the gun
        tube(hull2, [(s * .15, -.155, .30), (s * .185, -.150, .46), (s * .165, .02, .575), (s * .15, .19, .44), (s * .12, .22, .28)], [.026] * 5, 7)
        rod(chrome, (s * .15, -.16, .30), (s * .15, -.20, .29), .040, n=9)
        # caps of steel over its shoulders, which stay while the arms turn below them
        ball(tint, s * .365, .02, .478, .130, (1, 1.08, .92), rot=(0, s * .55, 0), seg=18, cut=.25); rod(chrome, (s * .435, .02, .565), (s * .457, .02, .590), .030, n=8)
        # hoses from its chest into the neck of the gun
        tube(hose, [(s * .15, -.19, .29), (s * .13, -.27, .36), (s * .10, -.22, .52), (s * .07, -.09, .625)], [.024] * 4, 7)
    box(hull2, 0, .27, .16, .30, .12, .26, .03)   # the magazine on its back
    for x in SIDES: box(hull, x * .165, .30, .14, .04, .20, .30, .02)
    for i in range(10):                           # and the belt that goes up from it
        t = i / 9; g = Vector((-.09, .40 + .05 * math.sin(math.pi * t) - .06 * t * t, .42 + .36 * t))
        rod(gold, g - Vector((.055, 0, 0)), g + Vector((.03, 0, 0)), .021, n=7); rod(paint, g + Vector((.03, 0, 0)), g + Vector((.065, 0, 0)), .021, .006, n=7)
with part("drum", (0, .335, .29), parent="turret"):
    rod(tint, (-.14, 0, 0), (.14, 0, 0), .125, n=14)
    for x in (-.10, 0, .10): rod(hull2, (x - .014, 0, 0), (x + .014, 0, 0), .134, n=14)
    for i in range(6):
        a = i * math.tau / 6; rod(paint, (-.15, math.cos(a) * .08, math.sin(a) * .08), (.15, math.cos(a) * .08, math.sin(a) * .08), .022, n=7)
with part("head", (0, .02, NECK), parent="turret"):
    cyl(hull2, 0, 0, -.04, .125, .06, n=14); cyl(tint, 0, 0, .02, .112, .030, n=14); cyl(chrome, 0, 0, .05, .075, .05, n=12)

# One gun of the row. It brings its piece of the rail that all of them stand on.
AXIS = Vector((0, 0, .155))
MUZZLE = -.72
JUMP = .40                                        # it stops with its muzzle at the sleeve
for i in range(4):
    lane = "lane_1" if i == 0 else "speed_%d_lane" % i
    barrel = "barrel" if i == 0 else "barrel_%d" % (i + 1)
    with part(lane, AXIS, parent="head"):
        box(hull2, 0, .08, -.105, LANE, .26, .05, .0); box(paint, 0, -.052, -.095, LANE * .8, .012, .03, 0)
        box(hull, 0, .10, -.06, LANE * .93, .46, .19, .030, topy=.94)
        box(tint, 0, .12, .125, LANE * .70, .34, .045, .015, top=.8)
        rod(hull2, (0, -.10, .02), (0, -.24, .02), .080, .076, n=14); rod(chrome, (0, -.20, .02), (0, -.225, .02), .084, n=14); rod(hole, (0, -.24, .02), (0, -.243, .02), .062, n=12)
        for y in (.24, .29): box(hull2, 0, y, .13, LANE * .8, .020, .05, 0)
        box(hole, 0, .02, .168, LANE * .34, .13, .008, 0)      # where the casings fly out
        rod(hull2, (0, .32, .02), (0, .37, .02), .055, n=10)
        if i == 0:                                # the one eye it is built with
            box(hull2, 0, .18, .17, .06, .12, .05, .01); rod(hull2, (0, .22, .245), (0, .07, .245), .042, .050, n=12); rod(cyan, (0, .07, .245), (0, .064, .245), .040, n=12); rod(black, (0, .064, .245), (0, .060, .245), .016, n=8)
    with part(barrel, (0, 0, .02), parent=lane):
        rod(hull, (0, -.12, 0), (0, MUZZLE + .06, 0), .050, .046, n=12)
        for y in (-.36, -.46): rod(chrome, (0, y, 0), (0, y - .030, 0), .056, n=12)
        rod(hull2, (0, MUZZLE + .11, 0), (0, MUZZLE, 0), .060, .068, n=12); rod(tint, (0, MUZZLE + .10, 0), (0, MUZZLE + .075, 0), .070, n=12); rod(hole, (0, MUZZLE, 0), (0, MUZZLE - .004, 0), .044, n=11)
    with part("casing_%d" % (i + 1), (0, .02, .18), parent=lane):
        rod(gold, (0, -.075, 0), (0, .075, 0), .034, n=8)
    # Damage makes them more elaborate: a brake with slots, then fangs and sinew that hold a second
    # one, then a glowing crown with horns
    with part("damage_1_gun_%d" % (i + 1), parent=barrel):
        rod(hull, (0, -.26, 0), (0, MUZZLE + .10, 0), .058, .062, n=12)
        rod(hull2, (0, MUZZLE + .10, 0), (0, MUZZLE - .05, 0), .074, .084, n=12); rod(paint, (0, MUZZLE + .07, 0), (0, MUZZLE + .035, 0), .084, n=12); rod(hole, (0, MUZZLE - .05, 0), (0, MUZZLE - .054, 0), .060, n=12)
        for x in SIDES: box(hole, x * .055, MUZZLE - .005, .045, .035, .040, .034, 0)
    with part("damage_2_gun_%d" % (i + 1), parent=barrel):
        for a in (.5, 2.6, 4.7):                  # sinew that winds around it
            tube(raw, [(math.cos(a + q * 1.1) * .060, -.27 - q * .115, math.sin(a + q * 1.1) * .060) for q in range(4)], [.012, .024, .024, .012], 6, steps=2)
        rod(hull, (0, MUZZLE - .05, 0), (0, MUZZLE - .10, 0), .056, n=12); rod(hull2, (0, MUZZLE - .10, 0), (0, MUZZLE - .15, 0), .086, .080, n=12); rod(hole, (0, MUZZLE - .15, 0), (0, MUZZLE - .154, 0), .062, n=12)
        for a in (.8, 2.34, 3.94, 5.48):
            c, d = math.cos(a), math.sin(a)
            fang((c * .070, MUZZLE + .02, d * .070), (c * .088, MUZZLE - .11, d * .088), .024)
    with part("damage_3_gun_%d" % (i + 1), parent=barrel):
        rod(gold, (0, MUZZLE - .15, 0), (0, MUZZLE - .19, 0), .076, .088, n=12); rod(core, (0, MUZZLE - .19, 0), (0, MUZZLE - .197, 0), .078, n=12); rod(hole, (0, MUZZLE - .197, 0), (0, MUZZLE - .201, 0), .054, n=12)
        for x in SIDES:                           # up, because the next gun is beside it
            spike(horn, [(x * .035, MUZZLE + .01, .070), (x * .060, MUZZLE + .02, .145), (x * .060, MUZZLE - .08, .200), (x * .040, MUZZLE - .20, .205)], [.030, .025, .017, .003], horn2)


# Its arms. They hang on the shoulders, bend in one plane, and have fingers that open and close.
UPPER, FORE = .31, .31
GUARD, STRIKE = (.13, .25), (.62, .45)            # where the wrist is, ahead and up


def bent(at_):
    """The angles of upper arm and forearm with the elbow down."""
    y, z = at_[0] + .02, at_[1] - .45
    d = max(abs(UPPER - FORE) + .01, min(UPPER + FORE - .004, math.hypot(y, z)))
    one = math.atan2(z, y) - math.acos((UPPER * UPPER + d * d - FORE * FORE) / (2 * UPPER * d))
    return one, math.atan2(math.sin(math.atan2(z, y)) * d - math.sin(one) * UPPER, math.cos(math.atan2(z, y)) * d - math.cos(one) * UPPER)


def swing(which, far):
    """How a part of the arm turns. far(t) is how far the fist is on its way from guard to strike."""
    rest = bent(GUARD)

    def how(t):
        one, two = bent([g + (h - g) * far(t) for g, h in zip(GUARD, STRIKE)])
        return (0, 0, 0), (-(one - rest[0]) if which == 0 else -((two - rest[1]) - (one - rest[0])), 0, 0), 1
    return how


def fist(open_, closed):
    """Fingers that are bent this far while closed(t) is 1, and open by open_ radians while it is 0."""
    return lambda t: ((0, 0, 0), (-open_ * (1 - closed(t)), 0, 0), 1)


one, two = bent(GUARD)
for n_, side in ((1, 1), (2, -1)):
    a = "arm_%d" % n_
    e = Vector((side * .075, -math.cos(one) * UPPER, math.sin(one) * UPPER))
    w = Vector((-side * .035, -math.cos(two) * FORE, math.sin(two) * FORE))
    u = Vector((0, w.y, w.z)).normalized(); down = Vector((0, -u.z, u.y))
    ahead = Vector((0, e.y, e.z)).normalized(); front = Vector((0, ahead.z, -ahead.y))     # of the upper arm
    if front.y > 0: front = -front
    with part(a + "_upper", (side * .335, .02, .45), parent="turret"):
        ball(body_skin, side * .015, 0, 0, .118, (.95, 1, 1), seg=16)
        tube(body_skin, [(0, 0, 0), e * .45, e], [.085, .088, .060], 11)
    with part(a + "_fore", e, parent=a + "_upper"):
        ball(knuckle, 0, 0, 0, .068, seg=11)
        tube(body_skin, [(0, 0, 0), w * .35, w * .85, w], [.062, .092, .060, .056], 11)
        rod(hull2, w * .52, w * .90, .086, .076, n=12); rod(tint, w * .58, w * .80, .094, .088, n=12)        # a gauntlet
        c = w + u * .085                          # the palm
        ball(knuckle, *c, .108, (.95, 1.0, .82), seg=12)
        for i in (-1, 0, 1): ball(knuckle, *(w + u * .165 - down * .048 + Vector((i * .064, 0, 0))), .042, seg=8)
        th = w + u * .06 + down * .045 - Vector((side * .085, 0, 0))
        tube(knuckle, [th, th + u * .08 + down * .045, th + u * .125 + down * .050 + Vector((side * .075, 0, 0))], [.040, .038, .030], 8)
    K = w + u * .170 - down * .042
    with part(a + "_fingers", K, parent=a + "_fore"):
        for i in (-1, 0, 1): x = Vector((i * .064, 0, 0)); rod(knuckle, x, x + down * .098 + u * .014, .037, .035, n=8)
    with part(a + "_tips", down * .098 + u * .014, parent=a + "_fingers"):
        for i in (-1, 0, 1): x = Vector((i * .064, 0, 0)); ball(knuckle, *x, .037, seg=8); rod(knuckle, x, x - u * .060, .035, .031, n=8); ball(knuckle, *(x - u * .062), .032, seg=8)
    # Sinew: on the shoulder and the front of the upper arm, then behind it, then on the forearm
    with part("damage_1_arm_%d" % n_, parent=a + "_upper"):
        for q in SIDES: sinews([(side * .06, q * .065, .075), e * .62 + Vector((side * .045, q * .045, 0))], (side, q * .8, .3), .058)
        sinews([e * .15 + front * .060, e * .95 + front * .030], front, .066)
    with part("damage_2_arm_%d" % n_, parent=a + "_upper"):
        for q in SIDES: sinews([e * .10 - front * .060 + Vector((q * .03, 0, 0)), e * .95 - front * .030], -front + Vector((q * .6, 0, 0)), .060)
    with part("damage_3_arm_%d" % n_, parent=a + "_fore"):
        for q in range(3):
            g = q * math.tau / 3 + .6; o = Vector((math.cos(g), 0, 0)) - down * math.sin(g)
            sinews([o * .045 - w * .02, w * .60 + o * .070], o, .054)
        for i in (-1, 0, 1):                      # and spikes on its knuckles
            k = w + u * .185 - down * .060 + Vector((i * .064, 0, 0)); rod(horn2, k, k + u * .095 - down * .020, .030, .002, n=6)
        spike(horn, [w * .02 - u * .02, -u * .10 + down * .02, -u * .19 - down * .01], [.045, .030, .003], horn2)   # and one on its elbow

# What damage adds to the torso: sinew that is laid over it, and a pair of horns with each level
with part("damage_1", parent="turret"):
    for s in SIDES:
        sinews([(s * .06, .10, .60), (s * .32, .08, .50)], (0, .4, 1), .070); sinews([(s * .05, .02, .62), (s * .31, -.02, .52)], (0, -.5, 1), .060)
        sinews([(s * .025, -.165, .36), (s * .29, -.085, .44)], (0, -1, .3), .072); sinews([(s * .030, -.160, .31), (s * .27, -.100, .37)], (0, -1, -.1), .062)
        spike(horn, [(s * .24, .10, .52), (s * .40, .13, .64), (s * .50, .08, .82), (s * .47, .00, 1.02)], [.074, .060, .038, .005], horn2)
with part("damage_2", parent="turret"):
    for s in SIDES:
        sinews([(s * .06, .23, .10), (s * .27, .10, .38)], (s, 1, 0), .085); sinews([(s * .19, -.03, .06), (s * .25, -.05, .29)], (s, -.7, 0), .062)
        for z in (.07, .15, .23): sinews([(s * .015, -.150, z), (s * .125, -.105, z + .015)], (0, -1, 0), .042)
        # these curl forward around the shoulders
        spike(horn, [(s * .27, .16, .46), (s * .47, .24, .54), (s * .62, .10, .58), (s * .62, -.14, .56), (s * .55, -.32, .64)], [.080, .072, .058, .036, .005], horn2)
with part("damage_3", parent="turret"):
    for s in SIDES:
        sinews([(s * .05, .25, .30), (s * .28, .13, .47)], (s * .4, 1, .3), .080)
        sinews([(s * .09, -.02, .50), (s * .075, -.01, .655)], (s, -.5, 0), .045)
        spike(horn, [(s * .19, .20, .50), (s * .40, .36, .70), (s * .56, .36, 1.00), (s * .54, .20, 1.30), (s * .42, .06, 1.46)], [.090, .078, .060, .036, .005], horn2)
        drip((s * .16, -.17, .30), .10, .016)


# What range adds: arrays of lenses on stalks of steel, which come up behind the guns and look out over them
SEES = Vector((0, -.80, .60))                     # a little up, or the player would only see their backs
TOP = Vector((0, .60, .80))


def glass(c, r, m=cyan, deep=.05):
    """A lens in its tube."""
    c = Vector(c); u = SEES
    rod(hull2, c - u * deep, c + u * r * .35, r * 1.22, n=12); rod(m, c + u * r * .35, c + u * r * .43, r, n=12); rod(black, c + u * r * .43, c + u * r * .47, r * .42, n=9)


def array(level, foot, points, head):
    """points: where its stalk goes, seen from its foot. head makes the lenses around the last of them."""
    P = [Vector(p) for p in points]
    with part("range_%d" % level, foot, parent="turret"):
        box(hull2, 0, 0, -.06, .11, .11, .09, .02); cyl(paint, 0, 0, .03, .050, .025, n=10)
        tube(chrome, P, [.030, .026, .024, .026], 8)
        for a, b in zip(P, P[1:]):                # its joints
            q = a.lerp(b, .5); d = (b - a).normalized() * .022; rod(hull2, q - d, q + d, .043, n=9)
        tube(hose, [p + Vector((.035, .03, 0)) for p in P], [.012] * 4, 5)
        head(P[-1])


def three(c):
    box(hull, c.x, c.y + .02, c.z - .06, .17, .13, .13, .03, (-.55, 0, 0)); d = c + SEES * .065
    glass(d + TOP * .025, .062); glass(d + Vector((-.062, 0, 0)) - TOP * .060, .034, red); glass(d + Vector((.062, 0, 0)) - TOP * .060, .034, amber)


def ring_of(c):
    rod(hull, c - SEES * .05, c + SEES * .05, .125, n=14); rod(tint, c - SEES * .01, c + SEES * .02, .134, n=14); glass(c + SEES * .055, .056)
    for i in range(6):
        a = i * math.tau / 6; glass(c + SEES * .050 + Vector((math.cos(a) * .096, 0, 0)) + TOP * math.sin(a) * .096, .026, amber if i % 2 else cyan, .03)


def bar(c):
    rod(hull2, c - Vector((.30, 0, 0)), c + Vector((.30, 0, 0)), .042, n=10); box(hull, c.x, c.y + .03, c.z - .08, .20, .15, .16, .03, (-.55, 0, 0))
    glass(c + SEES * .085, .080)
    for q in SIDES:
        glass(c + Vector((q * .165, 0, 0)) + SEES * .03, .050, amber); glass(c + Vector((q * .275, 0, 0)) + SEES * .03, .042, red)
        rod(chrome, c + Vector((q * .08, .06, .04)), c + Vector((q * .15, .10, .30)), .010, .006, n=6); ball(red, *(c + Vector((q * .15, .10, .31))), .018, seg=8)


array(1, (.19, .27, .47), [(0, 0, 0), (.05, .16, .30), (.05, .08, .62), (.02, -.16, .74)], three)
array(2, (-.19, .27, .47), [(0, 0, 0), (-.06, .17, .36), (-.06, .08, .76), (-.03, -.14, .94)], ring_of)
array(3, (.055, .40, .44), [(0, 0, 0), (.0, .13, .45), (-.03, .02, .95), (-.055, -.26, 1.22)], bar)


def tossed(i):
    """The casing of a gun, which flies out as it fires."""
    def how(t):
        q = (t - TURN * i - .02) / .34
        return ((0, 0, 0), (0, 0, 0), 0) if q <= 0 or q >= 1 else (((.10 + .5 * q) * (1 if i % 2 else -1) * q, .30 * q, 1.0 * q - 1.6 * q * q), (8 * q, 3 * q, 5 * q), 1)
    return how


def heave(late):
    """The sinew tightens with the shot."""
    def how(t):
        b = cycle(max(0, t - late), [(0, 0), (.08, 1, "out"), (.40, 0), (.999, 0)])
        return (0, 0, 0), (0, 0, 0), (1 + .035 * b, 1 + .06 * b, 1 + .02 * b)
    return how


jump = lambda i: lambda t: tuple(Vector(q) * JUMP / GULP if k == 0 else q for k, q in enumerate(recoil(i)(t)))
moves("fire", .8, **{"barrel" if i == 0 else "barrel_%d" % (i + 1): jump(i) for i in range(4)}, **{"casing_%d" % (i + 1): tossed(i) for i in range(4)},
      drum=lambda t: ((0, 0, 0), (math.tau / 6 * cycle(t, [(0, 0), (.10, 0), (.60, 1), (.999, 1)]), 0, 0), 1),
      damage_1=heave(0), damage_2=heave(.03), damage_3=heave(.06), range_1=stare(0), range_2=stare(.03), range_3=stare(.06))
# The fist is closed before the arm is stretched, and opens when it is back
out = lambda t: cycle(t, [(0, 0), (.17, 1, "out"), (.32, 1), (.80, 0), (.999, 0)])
shut = lambda t: cycle(t, [(0, 0), (.09, 1, "out"), (.72, 1), (.97, 0), (.999, 0)])
# While nobody is there it only makes fists
raised = lambda t: cycle(t, [(0, 0), (.25, .22), (.75, .22), (.999, 0)])
tight = lambda t: cycle(t, [(0, 0), (.22, 1), (.42, 1), (.52, .3), (.62, 1), (.80, 1), (.999, 0)])
for n_ in (1, 2):
    a = "arm_%d" % n_
    for name, seconds, far, closed in (("punch_%d" % n_, .5, out, shut), ("flex_%d" % n_, 1.8, raised, tight)):
        moves(name, seconds, **{a + "_upper": swing(0, far), a + "_fore": swing(1, far), a + "_fingers": fist(.95, closed), a + "_tips": fist(1.05, closed)})
export("tower")

# Everything that matters about the mortar stands on a deck above the crest of a wall, which is 1.26
# high and would swallow it. Its barrel is steeper than the camera looks down, or the player would
# only see a hole.
DECK = 1.28

reset(.7)
cyl(hull2, 0, 0, 0, .49, .14, .46, n=8, turn=E8, bevel=.03)
cyl(hull, 0, 0, .14, .43, .80, .38, n=8, turn=E8, bevel=.02)
cyl(tint, 0, 0, .50, .44, .10, .435, n=8, turn=E8, bevel=.02)
cyl(hole, 0, 0, .94, .34, .34, n=12, bevel=0)
for i in range(4):                                # shells in the open magazine of each side
    a = i * math.pi / 2
    box(hole, *at(.385, a, .62), .06, .25, .30, .01, (0, -.05, a)); box(paint, *at(.40, a, .16), .06, .22, .26, .02, (0, -.05, a), top=.8)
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
    rod(pale, p + d * (LONG - .14), p + d * LONG, .165, .200, n=16); rod(hole, p + d * (LONG - .01), p + d * (LONG + .005), .150, n=16)
    for s in SIDES:
        rod(hull2, (s * .13, -.25, .06), Vector((s * .13, -.25, .06)).lerp(p + d * .34 + Vector((s * .12, 0, 0)), .55), .042, n=8); rod(chrome, (s * .13, -.25, .06), p + d * .34 + Vector((s * .12, 0, 0)), .026, n=8)
up = Vector((0, d.z, -d.y))
end = p + d * LONG
ring = lambda a, r, l: end + Vector((math.cos(a) * r, 0, 0)) + up * math.sin(a) * r + d * l
ARMS.clear()
with part("damage_1", parent="barrel"):           # a wider barrel, for wider shells
    rod(hull, p + d * .16, p + d * .54, .205, .225, n=16); rod(paint, p + d * .28, p + d * .35, .232, n=16); rod(hull2, p + d * .50, end + d * .05, .240, .275, n=16); rod(hole, end + d * .04, end + d * .058, .210, n=16)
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
        box(hull2, q * .33, -.12, .62, .22, .24, .05, .02, (.35, 0, 0)); box(hole, q * .36, -.12, .668, .13, .18, .015, 0, (.35, 0, 0)); rod(hull2, (q * .33, -.10, .60), (q * .27, .02, .36), .035, n=7)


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
        rod(hull2, q - d * .02, q + d * .13, .182, .178, n=16); rod(bone, q + d * .08, q + d * .135, .212, .206, n=16); rod(hole, q + d * .13, q + d * .142, .150, n=16)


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
            rod(hole, (x, -.095, z), (x, -.097, z), .011, n=6)
        rod(hull2, (0, -.030, 0), (0, -.046, 0), .061, n=12)
        rod(gold, (0, .02, 0), (0, -.085, 0), .020, .012, n=8)
    with part("damage_1_" + letter, parent=name):   # every barrel gets a thicker mouth
        rod(paint, (0, -.046, 0), (0, -.060, 0), .063, n=12)
        for i in range(barrels):
            a = i * math.tau / barrels
            x, z = math.cos(a) * .040, math.sin(a) * .040
            rod(gold, (x, -.070, z), (x, -.100, z), .0205, .0235, n=8); rod(hole, (x, -.100, z), (x, -.102, z), .017, n=7)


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
        facing(mesh("socket", v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], hole), lambda c: Vector((x - c.x, 0, z - c.z)))
        rod(hole, (x, deep, z), (x, deep + .004, z), SOCKET, n=12)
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
        lune(hole, r, .0115, OPEN[1] + 5, OPEN[1] + 7.5, wide=80, step=5)   # a groove, and a thick edge below it
        lune(paint if i == 4 else hull2, r, .012, OPEN[1] - .5, OPEN[1] + 5, wide=80, step=6)
with part("eye", parent="housing"):
    ball(sclera, 0, 0, 0, BALL, rot=(-math.pi / 2, 0, 0), seg=40, cut=-math.cos(IRIS))
    big, y = BALL * math.sin(IRIS), -BALL * math.cos(IRIS)
    rod(hole, (0, y + .14, 0), (0, y + .13, 0), big * 1.05, n=20)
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
