"""The Juggernaut and everything it can become. It starts as a clean piece of a Town Hall that
walks. The natives' flesh and bone take it over, and then it grows in one of three directions:
a gun, a fortress or a beast. Nothing is taken away unless something grander takes its place.

Its legs are loose parts, which the game puts together: see WalkerLegs. Each points straight down
from its joint, with the outer side towards -Y. The pivots say where the joints are at rest.
"""
from kit import *
from mathutils import Matrix

E8 = math.pi / 8
EIGHT = [i * math.tau / 8 for i in range(8)]
SIDES = (-1, 1)


class moved:
    """What is made inside it becomes k times as large, as seen from a spot, and moves by shift."""

    def __init__(self, k=1.0, about=(0, 0, 0), shift=(0, 0, 0)):
        p = Vector(about)
        self.by = Matrix.Translation(p + Vector(shift)) @ Matrix.Scale(k, 4) @ Matrix.Translation(-p)

    def __enter__(self):
        self.before = set(bpy.data.objects)

    def __exit__(self, *_):
        bpy.context.view_layer.update()
        for o in bpy.data.objects:
            if o not in self.before:
                o.matrix_world = self.by @ o.matrix_world


# --- the hull ---------------------------------------------------------------------

def hull_tiers(gate):
    """The hull of a Town Hall: tiers, a lit band and armor on the slope."""
    cyl(hull2, 0, 0, .78, .56, .14, .66, n=8, turn=E8, bevel=.03)
    cyl(hull, 0, 0, .9, .74, .3, .80, n=8, turn=E8, bevel=.04)
    cyl(hull2, 0, 0, 1.2, .77, .06, n=8, turn=E8, bevel=.015)
    cyl(pale, 0, 0, 1.26, .80, .24, .60, n=8, turn=E8, bevel=.04)
    cyl(hull2, 0, 0, 1.5, .60, .08, n=8, turn=E8, bevel=.02)
    for i, a in enumerate(EIGHT):
        if i != 6:
            x, y, z = at(.715, a, .97)
            box(black, x, y, z, .08, .38, .15, .01, (0, 0, a))
            for k in (-.12, 0, .12):
                box(glow, x + math.cos(a) * .035 - math.sin(a) * k, y + math.sin(a) * .035 + math.cos(a) * k, z + .03, .03, .08, .09, 0, (0, 0, a))
        x, y, z = at(.655, a, 1.33)
        box(paint if i % 2 == 0 else tint, x, y, z, .27, .36, .05, .02, (0, .87, a))
    for s in SIDES:
        cyl(rust, s * .40, .66, 1.2, .075, .78, .065, n=12); cyl(hull2, s * .40, .66, 1.98, .09, .06, n=12); cyl(black, s * .40, .66, 2.03, .06, .02, n=12, bevel=0)
    cyl(hull2, 0, -.06, 1.56, .36, .08, .33, n=16)
    if gate:
        box(hull, 0, -.70, .74, .74, .20, .52, .04, top=.88); box(black, 0, -.79, .78, .50, .05, .36, .01)
        for s in SIDES:
            box(pale, s * .115, -.81, .79, .20, .04, .33, .015); box(cyan, s * .29, -.80, .82, .03, .04, .28, 0)
        for i in range(5):
            box(paint if i % 2 == 0 else black, -.24 + i * .12, -.80, 1.15, .12, .06, .08, 0)
        for s in SIDES:                                          # lamps, where its eyes will be
            cyl(hull2, s * .27, -.62, 1.42, .09, .10, .08, n=12, rot=(math.pi / 2, 0, 0)); cyl(cyan, s * .27, -.71, 1.42, .065, .03, n=12, bevel=0, rot=(math.pi / 2, 0, 0))
        cyl(hull2, 0, .46, 1.46, .30, .08, .28, n=12)             # a generator, where its heart will be
        for i in range(6):
            a = i * math.tau / 6
            box(rust, .2 * math.cos(a), .46 + .2 * math.sin(a), 1.52, .05, .1, .2, .01, (0, 0, a))
        cyl(amber, 0, .46, 1.52, .15, .20, n=12, bevel=.02); cyl(hull, 0, .46, 1.72, .22, .05, .16, n=12)


def joints(hips, machine):
    for x, y in hips:
        a = math.atan2(y, x)
        if not machine:
            ball(flesh, x * .92, y * .92, 1.04, .23, lump=.25, seg=16)
        else:
            ball(hull2, x * .92, y * .92, 1.04, .19, seg=14)
        cyl(pale, x + math.cos(a) * .02, y + math.sin(a) * .02, 1.12, .24, .10, .17, n=10, bevel=.03, rot=(0, .35, a))
        cyl(paint, x + math.cos(a) * .05, y + math.sin(a) * .05, 1.21, .12, .04, n=10, rot=(0, .35, a))


# --- what is alive in it ------------------------------------------------------------

def belly():
    ball(flesh, 0, .06, .76, .50, (1.05, 1.15, .62), lump=.35, seg=26)
    for x, y, r in ((-.28, -.22, .17), (.30, .20, .19), (-.22, .40, .16), (.12, -.34, .14)):
        ball(flesh, x, y, .60, r, (1, 1, .9), lump=.3, seg=14)
    for x, y, q in ((-.2, .1, .3), (.24, -.05, -.4), (.02, .34, .2)):   # entrails, half hoses
        tube(flesh, [(x, y, .62), (x + .1 * q, y + .1, .42), (x - .12, y + .16, .40), (x - .16, y + .05, .62)], [.05, .045, .045, .05], 8, knob=.3)
    tube(hose, [(.34, -.2, .74), (.4, -.1, .5), (.3, .12, .5), (.34, .25, .74)], [.035] * 4, 8)
    for x, y, l in ((-.30, -.20, .20), (.31, .22, .24), (.05, .05, .16), (-.18, .42, .22)):
        drip((x, y, .46), l, .028)


def heart(k=1.0):
    with moved(k, (0, .46, 1.46)):
        cyl(hull2, 0, .46, 1.46, .33, .1, .30, n=12)
        ball(core, 0, .46, 1.60, .27, (1, 1, .95), lump=.08, seg=22)
        for i in range(8):
            a = i * math.tau / 8 + .2
            tube(flesh, [(.36 * math.cos(a), .46 + .36 * math.sin(a), 1.44), (.33 * math.cos(a), .46 + .33 * math.sin(a), 1.62), (.17 * math.cos(a), .46 + .17 * math.sin(a), 1.84)], [.085, .07, .012], 9)


def ribs(rows):
    """They hold the hull like fingers. Each row is where along the body, how high, and how thick."""
    for s in SIDES:
        for y, top, k in rows:
            tube(bone, [(s * .60, y, .78), (s * .88, y, 1.10), (s * .90, y + .02, 1.55), (s * .72, y + .05, 1.55 + (top - 1.55) * .6), (s * .36, y + .10, top)],
                 [r * k for r in (.075, .085, .075, .055, .008)], 11, knob=.35)
            box(paint, s * .885, y, 1.22, .14, .19, .09, .02)
            tube(flesh, [(s * .62, y + .08, 1.44), (s * .80, y + .07, 1.36), (s * .87, y + .04, 1.1)], [.06, .055, .04], 8, knob=.25)
            blister((s * .83, y + .09, 1.36), .05, (s, .1, .5))
        for (y, top, _), (y2, top2, _) in zip(rows, rows[1:]):   # skin between them, like a sail
            sheet(skin, [(s * .885, y, 1.22), (s * .90, y + .02, 1.50), (s * .80, y + .04, 1.55 + (top - 1.55) * .3)], [(s * .885, y2, 1.22), (s * .90, y2 + .02, 1.50), (s * .80, y2 + .04, 1.55 + (top2 - 1.55) * .3)], .04, 4)


def spine(k=1.0):
    for i in range(5):
        t = i / 4
        y = .74 + .14 * math.sin(t * 2.4)
        ball(bone, 0, y, 1.52 - t * .62, .095 - .008 * i, (1.25, .9, .8), lump=.2, seg=10)
        cyl(bone, 0, y + .06, 1.54 - t * .62, .05 * k, (.26 - .03 * i) * k, .004, n=7, bevel=0, rot=(-1.0 - t * .5, 0, 0), smooth=True)


def mouth(k=1.0, shift=(0, 0, 0), tusks=1):
    """The gate has become a mouth, below too many eyes. They are cold, because it is ours."""
    with moved(k, (0, -.60, 1.0), shift):
        box(black, 0, -.70, .80, .74, .18, .40, .02)
        ball(flesh, 0, -.60, .96, .30, (1.25, .7, .75), lump=.3, seg=16)
        tube(flesh, [(0, -.72, .88), (.05, -.88, .80), (.0, -.96, .66), (.08, -.97, .54)], [.10, .085, .07, .02], 9)
        for s in SIDES:
            tube(flesh, [(s * .46, -.60, 1.24), (s * .48, -.72, 1.02), (s * .40, -.74, .78)], [.07, .08, .06], 9, knob=.2)
            for t in range(tusks):
                tube(bone, [(s * (.50 + .1 * t), -.62, .92 + .14 * t), (s * (.60 + .16 * t), -.92 - .1 * t, .80 + .12 * t), (s * (.36 + .12 * t), -1.02 - .28 * t, .92 + .1 * t), (s * (.20 + .08 * t), -1.0 - .42 * t, 1.04 + .04 * t)], [.075, .07, .045, .006], 9, knob=.2)
        tube(bone, [(-.44, -.68, 1.16), (-.25, -.82, 1.25), (0, -.87, 1.28), (.25, -.82, 1.25), (.44, -.68, 1.16)], [.05, .075, .085, .075, .05], 11, knob=.2)
        tube(bone, [(-.42, -.66, .82), (-.26, -.84, .70), (0, -.90, .67), (.26, -.84, .70), (.42, -.66, .82)], [.05, .065, .07, .065, .05], 11, knob=.2)
        for i in range(7):
            x = -.33 + i * .11
            cyl(bone, x, -.84 + abs(x) * .28, 1.22 - abs(x) * .12, .036, .20 + .06 * (i % 2), .003, n=7, bevel=0, rot=(math.pi, 0, 0), smooth=True)
            if i % 2 == 0:
                cyl(bone, x + .05, -.86 + abs(x) * .3, .72 + abs(x) * .16, .034, .17, .003, n=7, bevel=0, smooth=True)
        for a, b in ((-.30, -.22), (-.08, -.02), (.14, .20), (.31, .27)):   # slime between the jaws
            string((a, -.83 + abs(a) * .28, 1.16), (b, -.87 + abs(b) * .3, .74), .017, .0)
        for x, l in ((-.24, .22), (.07, .16), (.29, .28)):
            drip((x, -.88 + abs(x) * .22, .65 + abs(x) * .1), l, .026)
        for s in SIDES:                       # cheeks of stretched skin
            sheet(skin, [(s * .45, -.62, 1.18), (s * .36, -.75, 1.21), (s * .27, -.82, 1.23)], [(s * .43, -.62, .84), (s * .36, -.74, .78), (s * .28, -.83, .72)], .0, 4)
            blister((s * .52, -.70, 1.06), .055, (s, -.7, .2)); blister((s * .47, -.77, .92), .04, (s * .6, -1, 0))
        box(hull, 0, -.72, 1.29, .62, .26, .09, .03); box(cyan, 0, -.86, 1.32, .34, .02, .035, 0)
        for x, z, r in ((-.34, 1.40, .050), (-.24, 1.47, .062), (-.12, 1.42, .042), (-.03, 1.48, .034), (.12, 1.45, .070), (.26, 1.42, .046), (.35, 1.47, .034)):
            y = -.66 + abs(x) * .22
            ball(flesh, x, y, z, r * 1.7, (1, .8, 1), lump=.35, seg=11)
            ball(cyan, x, y - r * .95, z, r * .85, (1, .7, 1), seg=9); ball(black, x, y - r * 1.38, z, r * .5, (.32, .5, 1.3), seg=8)
        tube(bone, [(-.48, -.52, 1.40), (-.30, -.70, 1.56), (-.06, -.72, 1.53), (.16, -.74, 1.57), (.34, -.68, 1.53), (.48, -.52, 1.42)], [.03, .06, .05, .065, .05, .03], 10, knob=.3)


def muscles(k=1.0):
    """Flesh that has grown over the hull, with the plates still showing between it."""
    for s in SIDES:
        for i, y in enumerate((-.42, -.08, .28, .56)):
            tube(flesh, [(s * .30, y + .06, 1.62), (s * .62, y + .03, 1.50), (s * .84, y, 1.22), (s * .74, y - .04, .86)], [.05 * k, .11 * k, .12 * k, .06 * k], 10, knob=.22)


def tail(length, club):
    pts = [(.10 * math.sin(i * .9), .72 + i * length / 7, .98 + .34 * math.sin(i / 7 * 2.6) + .05 * i) for i in range(8)]
    tube(flesh, pts, [.22 - .022 * i for i in range(8)], 11, knob=.12)
    for i, p in enumerate(pts[1:], 1):
        ball(bone, p[0], p[1], p[2] + .15 - .012 * i, .09 - .006 * i, (1.3, .9, .7), lump=.2, seg=9)
        cyl(bone, p[0], p[1], p[2] + .16 - .012 * i, .045, .30 - .02 * i, .004, n=7, bevel=0, rot=(-.7, 0, 0), smooth=True)
    x, y, z = pts[-1]
    if club:
        ball(bone, x, y + .1, z, .20, (1, 1.2, .9), lump=.3, seg=14); cyl(hull, x, y - .10, z, .16, .10, n=10, bevel=.02, rot=(-math.pi / 2, 0, 0))
        for i in range(7):
            a = i * math.tau / 7
            rod(bone, (x, y + .1, z), (x + .42 * math.cos(a), y + .22, z + .42 * math.sin(a)), .07, .004, n=7)
    else:
        for s in SIDES:
            tube(bone, [(x, y - .02, z), (x + s * .16, y + .16, z + .05), (x + s * .10, y + .44, z + .18)], [.07, .055, .004], 8)


def scythe(s, x, y, z, k):
    """An arm that ends in a blade of bone, held ready in front."""
    P = lambda dx, dy, dz: (s * (x + dx * k), y + dy * k, z + dz * k)
    tube(flesh, [P(0, 0, 0), P(.22, -.18, .22), P(.30, -.40, .42)], [.13 * k, .12 * k, .07 * k], 10, knob=.15)
    ball(bone, *P(.30, -.42, .44), .11 * k, lump=.25, seg=12)
    cyl(hull, *P(.28, -.34, .36), .115 * k, .12 * k, n=9, bevel=.02, rot=(.75, 0, 0))
    tube(bone, [P(.30, -.42, .44), P(.30, -.74, .40), P(.24, -1.00, .14), P(.14, -1.08, -.26)], [.085 * k, .08 * k, .06 * k, .004], 9, knob=.12)
    for i in range(3):
        cyl(bone, *P(.29 - .03 * i, -.70 - .14 * i, .36 - .13 * i), .03 * k, .16 * k, .003, n=6, bevel=0, rot=(math.pi * .8, 0, 0), smooth=True)
    rod(chrome, P(.06, -.10, .16), P(.27, -.40, .52), .022 * k, n=7)


# --- what the fortress wears ----------------------------------------------------------

def battlements(z, r, n=8):
    cyl(hull2, 0, 0, z - .07, r + .04, .09, n=8, turn=E8, bevel=.02)
    for i in range(n):
        a = i * math.tau / n
        x, y, _ = at(r * .96, a, 0)
        box(hull, x, y, z, .11, r * .42, .24, .03, (0, 0, a), top=.8); box(paint, x + math.cos(a) * .055, y + math.sin(a) * .055, z + .07, .03, r * .2, .08, .01, (0, 0, a))


def armor():
    """Plates that hang over its sides like a skirt, and a tank of what heals it on each."""
    for i, a in enumerate(EIGHT):
        if i in (2, 6):
            continue
        x, y, _ = at(.86, a, 0)
        box(hull, x, y, .74, .09, .52, .50, .03, (0, -.10, a), top=.92); box(pale, x * 1.045, y * 1.045, 1.0, .06, .40, .20, .02, (0, -.10, a)); box(tint, x * 1.06, y * 1.06, .82, .05, .26, .10, .01, (0, -.10, a))
    for s in SIDES:
        x, y = s * .60, .52
        cyl(hull2, x, y, 1.46, .17, .07, n=12); cyl(fluid, x, y, 1.53, .125, .42, n=14, bevel=.02); cyl(hull2, x, y, 1.95, .16, .08, .10, n=12)
        for q in range(4):
            a = q * math.tau / 4 + .4
            rod(chrome, (x + .145 * math.cos(a), y + .145 * math.sin(a), 1.5), (x + .145 * math.cos(a), y + .145 * math.sin(a), 1.97), .014, n=6)
        tube(hose, [(x, y, 2.0), (x * .8, y + .06, 2.12), (x * .4, y, 2.02), (x * .3, .48, 1.80)], [.03] * 4, 7)


def corner_towers(first):
    n = first
    for sx in SIDES:
        for sy in SIDES:
            x, y = sx * .74, sy * .70
            cyl(hull2, x, y, 1.02, .20, .16, .27, n=8, bevel=.02); cyl(hull, x, y, 1.16, .26, .80, .21, n=8, bevel=.03)
            cyl(paint, x, y, 1.52, .245, .07, n=8, bevel=.01); cyl(hull2, x, y, 1.94, .25, .10, .27, n=8, bevel=.02)
            for q in range(3):
                a = math.atan2(sy, sx) + (q - 1) * .75
                box(glow, x + .225 * math.cos(a), y + .225 * math.sin(a), 1.72, .03, .07, .11, 0, (0, 0, a))
            tube(flesh, [(x * .86, y * .86, 1.05), (x * 1.18, y * 1.10, 1.22), (x * 1.24, y * 1.16, 1.50), (x * 1.08, y * 1.06, 1.72)], [.10, .08, .055, .012], 9, knob=.2)
            tube(bone, [(x * 1.1, y * .8, 1.05), (x * 1.34, y * .92, 1.45), (x * 1.26, y * .96, 2.0), (x * 1.0, y * .98, 2.44)], [.06, .06, .045, .005], 9, knob=.3)
            CORNERS.append((n, x, y))
            n += 1


CORNERS = []


# --- guns -----------------------------------------------------------------------------

def turret_body(machine, w=1.0):
    cyl(hull2, 0, 0, 0, .34 * w, .06, n=16)
    box(hull, 0, .03, .05, .60 * w, .64, .34, .06, top=.76); box(tint, 0, .02, .38, .24 * w, .42, .05, .02)
    for s in SIDES:
        box(hull, s * .34 * w, .05, .07, .12, .50, .24, .03, top=.8)
        if not machine:
            tube(flesh, [(s * .34 * w, .24, .0), (s * .44 * w, .30, .14), (s * .26 * w, .30, .24)], [.055, .065, .045], 9, knob=.25)
            tube(bone, [(s * .30 * w, .30, .28), (s * .42 * w, .12, .46), (s * .34 * w, -.22, .52)], [.05, .04, .005], 9, knob=.25)


def twin(machine, k=1.0):
    for s in SIDES:
        rod(hull2, (s * .15 * k, -.18, .20), (s * .15 * k, -.88 * k, .27), .092 * k, .075 * k, n=14)
        rod(chrome, (s * .15 * k, -.36, .218), (s * .15 * k, -.46, .228), .108 * k, n=14)
        rod(hull if machine else bone, (s * .15 * k, -.84 * k, .266), (s * .15 * k, -1.00 * k, .282), (.10 if machine else .125) * k, .10 * k, n=12); rod(black, (s * .15 * k, -1.0 * k, .282), (s * .15 * k, -1.0 * k - .005, .2825), .062 * k, n=10)
        if k > 1.1:
            for q in range(3):
                rod(bone, (s * .15 * k, -.9 * k, .27), (s * .15 * k + .16 * math.cos(q * 2.1 + .5), -1.12 * k, .28 + .16 * math.sin(q * 2.1 + .5)), .045, .004, n=7)


def rotary(k=1.0):
    """Three thin barrels on each side, bundled by bone."""
    for s in SIDES:
        for q in range(3):
            a = q * math.tau / 3 + math.pi / 2
            x, z = s * .17 * k + .062 * k * math.cos(a), .24 + .062 * k * math.sin(a)
            rod(hull2, (x, -.18, z), (x, -.98 * k, z + .05), .04 * k, .034 * k, n=9); rod(black, (x, -.98 * k, z + .05), (x, -.985 * k, z + .05), .026 * k, n=8)
        for y in (-.42, -.72):
            rod(bone if y < -.5 else chrome, (s * .17 * k, y * k, .27), (s * .17 * k, (y - .09) * k, .275), .125 * k, n=12)


def great_gun():
    """One gun in the place of two, held by bone."""
    rod(hull, (0, -.10, .22), (0, -.52, .26), .25, .22, n=16); rod(hull2, (0, -.50, .26), (0, -1.42, .36), .17, .14, n=16)
    for y in (-.60, -.74, -.88):
        rod(chrome, (0, y, .27 - (y + .5) * .108), (0, y - .06, .277 - (y + .5) * .108), .185, n=16)
    for s in SIDES:
        rod(chrome, (s * .20, -.12, .12), (s * .17, -.95, .24), .03, n=8); rod(hull2, (s * .20, -.10, .12), (s * .185, -.52, .18), .045, n=8)
        tube(bone, [(s * .22, -.05, .10), (s * .30, -.45, .30), (s * .20, -.95, .42), (s * .13, -1.30, .46)], [.06, .06, .05, .02], 9, knob=.3)
    rod(bone, (0, -1.36, .353), (0, -1.62, .381), .20, .17, n=14); rod(black, (0, -1.62, .381), (0, -1.626, .3816), .115, n=12)
    tube(flesh, [(-.12, -.2, .44), (0, -.55, .50), (.08, -.85, .46), (.02, -1.1, .44)], [.06, .065, .05, .015], 9, knob=.2)


def doom_gun():
    """Ribs around a throat that glows, with a mouth of its own at the end."""
    rod(hull, (0, .0, .30), (0, -.55, .36), .38, .34, n=18); rod(paint, (0, -.46, .35), (0, -.53, .358), .36, n=18)
    rod(core, (0, -.50, .355), (0, -1.62, .47), .175, .15, n=16)
    for q in range(7):
        a = q * math.tau / 7 + .22
        P = lambda r, y: (r * math.cos(a), y, .30 - (y) * .105 + r * math.sin(a))
        tube(bone, [P(.32, -.42), P(.27, -.85), P(.25, -1.3), P(.29, -1.62)], [.065, .055, .055, .06], 9, knob=.3)
    for y, r in ((-.86, .285), (-1.22, .27)):
        rod(hull2, (0, y, .30 - y * .105), (0, y - .10, .31 - y * .105), r, n=18); rod(chrome, (0, y - .10, .31 - y * .105), (0, y - .13, .313 - y * .105), r * 1.05, n=18)
    rod(hull, (0, -1.58, .466), (0, -1.76, .485), .32, .34, n=18); rod(flesh, (0, -1.74, .483), (0, -1.80, .489), .33, .30, n=16); rod(amber, (0, -1.80, .489), (0, -1.806, .49), .22, n=16)
    for q in range(9):
        a = q * math.tau / 9
        c = Vector((.31 * math.cos(a), -1.76, .485 + .31 * math.sin(a)))
        tube(bone, [c, c + Vector((.07 * math.cos(a), -.17, .07 * math.sin(a))), c + Vector((-.09 * math.cos(a), -.36, -.09 * math.sin(a)))], [.06, .05, .004], 8)
    for s in SIDES:
        rod(chrome, (s * .33, -.05, .14), (s * .27, -1.15, .28), .04, n=8); rod(hull2, (s * .33, 0, .13), (s * .30, -.62, .21), .06, n=8)
        tube(flesh, [(s * .26, .30, .30), (s * .42, -.05, .52), (s * .30, -.55, .58), (s * .16, -1.05, .62)], [.10, .095, .07, .02], 10, knob=.2)


# --- legs -------------------------------------------------------------------------------

def leg(i, hip, knee, foot, machine, k):
    upper, lower = (Vector(knee) - Vector(hip)).length, (Vector(foot) - Vector(knee)).length
    with part("thigh_%d" % i, hip):
        rod(hull2, (0, 0, 0), (0, 0, -upper), .07 * k, .06 * k)
        if machine:
            box(hull2, 0, .02, -upper * .92, .19, .17, upper * .84, .03)
        else:   # bare muscle on both sides of a steel bone
            for x, r in ((-.11, .145), (.11, .15)):
                tube(flesh, [(x * .5 * k, .02, .03), (x * k, .02, -upper * .4), (x * .4 * k, .0, -upper * .95)], [.07 * k, r * k, .045 * k], 10, knob=.12)
            tube(flesh, [(0, .10 * k, 0), (0, .14 * k, -upper * .45), (0, .05 * k, -upper)], [.08 * k, .13 * k, .05 * k], 9)
        box(hull, 0, -.135 * k, -upper * .82, .20 * k, .07, upper * .66, .03, top=1.15); box(tint, 0, -.135 * k - .04, -upper * .6, .11 * k, .03, upper * .3, .01)
        rod(chrome, (.14 * k, -.06, -.05), (.10 * k, -.07, -upper * .9), .024 * k, n=8); rod(hull2, (.14 * k, -.06, -.02), (.12 * k, -.065, -upper * .45), .036 * k, n=8)
    with part("shin_%d" % i, knee):
        if machine:
            cyl(paint, -.13, 0, 0, .10, .26, n=12, rot=(0, math.pi / 2, 0)); cyl(hull2, -.15, 0, 0, .06, .30, n=10, rot=(0, math.pi / 2, 0))
            box(hull, 0, -.01, -lower * .86, .17, .16, lower * .84, .035, top=1.1); box(pale, 0, -.10, -lower * .62, .12, .04, lower * .44, .015)
        else:
            ball(bone, 0, -.02, 0, .125 * k, (1, 1.1, 1), lump=.25, seg=14)
            cyl(bone, 0, -.08 * k, .02, .06 * k, .30 * k, .004, n=8, bevel=0, rot=(.55, 0, 0), smooth=True)      # a spur at the knee
            tube(bone, [(0, 0, 0), (0, -.045, -lower * .35), (0, -.03, -lower * .7), (0, 0, -lower)], [.115 * k, .095 * k, .085 * k, .10 * k], 11, knob=.25)
            tube(flesh, [(0, .05 * k, -.03), (0, .115 * k, -lower * .3), (0, .05 * k, -lower * .72)], [.07 * k, .115 * k, .035 * k], 9, knob=.1)
            tube(hose, [(.07 * k, .10 * k, -.02), (.13 * k, .13 * k, -lower * .4), (.08 * k, .06 * k, -lower * .75)], [.018 * k] * 3, 7)
        cyl(hull, 0, -.03, -lower * .80, .135 * k, .22, .12 * k, n=8, bevel=.02); cyl(paint, 0, -.03, -lower * .62, .125 * k, .04, n=8, bevel=.01)
        for s in SIDES:
            rod(chrome, (s * .10 * k, .03, -.08), (s * .09 * k, .02, -lower * .8), .018 * k, n=7); rod(hull2, (s * .10 * k, .03, -.05), (s * .095 * k, .025, -lower * .4), .028 * k, n=7)
    with part("foot_%d" % i, foot):
        cyl(hull2, 0, 0, -.15, .19 * k, .10, .13 * k, n=8, bevel=.02)
        if machine:
            ball(hull, 0, 0, -.02, .10, seg=12)
            for q in (-.75, .75, math.pi):
                box(pale, math.sin(q) * .19, -math.cos(q) * .19, -.15, .11, .16, .07, .02, (0, 0, q), top=.7)
        else:
            ball(flesh, 0, .0, -.02, .11 * k, (1, 1, .8), lump=.25, seg=12)
            for q in (-.75, 0, .75, math.pi):
                d = Vector((math.sin(q), -math.cos(q), 0)) * k ** .5
                tube(bone, [d * .08 + Vector((0, 0, -.03)), d * .20 + Vector((0, 0, -.02)), d * .30 + Vector((0, 0, -.15))], [.055 * k, .05 * k, .006], 8)


# --- the levels ---------------------------------------------------------------------------

FOUR = ((.50, .46),)
SIX = ((.52, .50), (.62, 0))


def make(name, k=1.0, lift=0.0, limbs=1.0, knee_up=-.04, six=False, detail=.62):
    """k is how much larger the body is than that of the first one, and lift how much higher it
    hangs. The feet stay on the same two by two cells."""
    reset(detail)
    CORNERS.clear()
    first, second = name == "juggernaut", name == "juggernaut_2"
    gun = name in ("siegebreaker", "worldbreaker")
    fort = name in ("living_bastion", "walking_citadel")
    beast = name in ("ravager", "leviathan")
    last = name in ("worldbreaker", "walking_citadel", "leviathan")
    corners = [(sx * x, sy * y) for x, y in (SIX if six else FOUR)[:1] for sy in SIDES for sx in SIDES]
    hips = corners + ([(-SIX[1][0], 0), (SIX[1][0], 0)] if six else [])
    with part("trunk", (0, 0, lift), size=k):
        hull_tiers(first)
        joints(hips, first)
        if not first:
            belly()
            heart(1.0 if second else {"siegebreaker": 1.15, "worldbreaker": 1.35, "living_bastion": 1.2, "walking_citadel": 1.0, "ravager": 1.2, "leviathan": 1.45}[name])
            spine(1.0 if second else 1.5)
            mouth(*{"ravager": (1.18, (0, -.12, .02), 2), "leviathan": (1.42, (0, -.20, .06), 3)}.get(name, (1.0 if second else 1.06, (0, 0, 0), 2 if last else 1)))
            rows = [(-.30, 2.05, .85), (.10, 2.45, 1.0), (.48, 2.70, 1.1)]
            if beast:
                rows = [(-.40, 2.0, .9), (-.12, 2.4, 1.0), (.16, 2.7, 1.1), (.42, 2.85, 1.15)] + ([(.66, 2.95, 1.2)] if last else [])
            elif not second:
                rows = [(y, top + (.35 if last else .15), fat * (1.35 if last else 1.15)) for y, top, fat in rows]
            ribs(rows)
        if gun:
            for s in SIDES:   # feeds from the heart to the gun, and shells in a rack
                tube(flesh, [(s * .22, .52, 1.62), (s * .44, .34, 1.86), (s * .34, .10, 1.80), (s * .24, .0, 1.62)], [.08, .09, .08, .05], 10, knob=.25)
                for q in range(3 if last else 2):
                    x, y = s * (.62 - .02 * q), .34 - q * .20
                    cyl(gold, x, y, 1.42, .06, .22, n=10, bevel=.01); cyl(bone, x, y, 1.64, .06, .13, .01, n=10, bevel=0)
            if last:
                muscles(.9)
                for s in SIDES:
                    tube(bone, [(s * .5, .62, 1.3), (s * .62, .86, 1.9), (s * .40, .86, 2.5), (s * .12, .66, 2.9)], [.10, .10, .075, .006], 11, knob=.35)
        if fort:
            armor()
            battlements(1.62, .66)
            if last:
                corner_towers(2)
                # The heart of Town Hall III behind the bars of a dome
                for i in range(6):
                    a = i * math.tau / 6
                    tube(hull, [(.44 * math.cos(a), .46 + .44 * math.sin(a), 1.5), (.40 * math.cos(a), .46 + .40 * math.sin(a), 1.82), (.10 * math.cos(a), .46 + .10 * math.sin(a), 2.04)], [.04, .04, .035], 8)
                cyl(paint, 0, .46, 2.02, .13, .07, .08, n=10); rod(hull2, (0, .46, 2.08), (0, .46, 2.62), .02, n=7); box(tint, .17, .46, 2.40, .32, .025, .2, .005)
        if beast:
            muscles(1.0 if not last else 1.2)
            tail(1.0 if not last else 1.35, last)
            for s in SIDES:
                scythe(s, .56, -.52, 1.12, 1.0 if not last else 1.15)
                if last:
                    scythe(s, .44, -.40, 1.56, .8)
    seat = {"worldbreaker": 1.70, "living_bastion": 1.70, "walking_citadel": 1.86}.get(name, 1.64)
    if seat > 1.64:
        with part("mount", (0, 0, 0), parent="trunk", size=k):
            cyl(hull, 0, -.06, 1.58, .38, seat - 1.60, .34, n=16, bevel=.02)
    with part("turret", (0, -.06 * k, seat * k), parent="trunk", size=k):
        turret_body(first, 1.25 if name == "worldbreaker" else 1.12 if gun or fort else 1.0)
    with part("barrel", parent="turret", size=k):
        if name == "siegebreaker":
            great_gun()
        elif name == "worldbreaker":
            doom_gun()
        elif beast:
            rotary(1.0 if not last else 1.2)
        else:
            twin(first, 1.18 if last else 1.12 if fort else 1.0)
    for n, x, y in CORNERS:
        with part("turret_%d" % n, (x * k, y * k, 2.04 * k), parent="trunk", size=k):
            ball(hull2, 0, 0, 0, .20, (1, 1, .95), cut=0, seg=16)
            for s in SIDES:
                rod(bone, (s * .075, 0, .09), (s * .075, -.44, .15), .05, .035, n=9)
    high = lift + 1.02 * k
    for i, (x, y) in enumerate(hips):
        sx, sy = math.copysign(1, x), (0 if y == 0 else math.copysign(1, y))
        knee = (sx * (.98 if sy else 1.10) * (1 + (k - 1) * .5), sy * .93 * (1 + (k - 1) * .5), high + knee_up)
        foot = (sx * (.80 if sy else .92), sy * (.77 if not six else .84), .15)
        leg(i + 1, (x * k, y * k, high), knee, foot, first, limbs)
    export(name)


make("juggernaut")
make("juggernaut_2")
make("siegebreaker", 1.08, .10, 1.15)
make("living_bastion", 1.14, .06, 1.3)
make("ravager", 1.0, .16, 1.0, .30, six=True, detail=.55)
make("worldbreaker", 1.24, .16, 1.5, detail=.55)
make("walking_citadel", 1.30, .20, 1.7, detail=.5)
make("leviathan", 1.24, .20, 1.3, .42, six=True, detail=.5)
