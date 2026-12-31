"""The Town Hall and what it becomes: a colony machine that is grafted more with each level.

Every level keeps what the one before had, in the same place, and adds to it. A part may only go
if something bigger takes its spot. Angles around the hall: ribs at -14, 14, 80 and mirrored, corner
towers at 45 and mirrored, mast at 50, dish at 130, chimneys at 64 and 116, roots as in ROOTS.
"""
from kit import *

E = math.pi / 8
SCALE = .8              # it is modeled larger than its three by three cells


def base():
    # An eight-sided hull in tiers, driven into the ground
    cyl(hull2, 0, 0, -.10, 1.24, .52, 1.2, n=8, turn=E, bevel=.02)
    cyl(hull, 0, 0, .36, 1.3, .5, 1.42, n=8, turn=E, bevel=.05)
    for i in range(8): rod(carved, at(1.34, i * math.tau / 8 + E, .30), at(1.46, i * math.tau / 8 + E, .92), .075, .07, n=8)
    cyl(hull2, 0, 0, .86, 1.36, .09, n=8, turn=E, bevel=.02)
    cyl(pale, 0, 0, .95, 1.42, .42, 1.02, n=8, turn=E, bevel=.05)
    cyl(hull2, 0, 0, 1.36, .98, .12, n=8, turn=E, bevel=.02)
    cyl(hull, 0, 0, 1.46, .95, .42, .82, n=8, turn=E, bevel=.04)

    for i in range(8):
        a = i * math.tau / 8
        front = i == 6
        # Lit strips in the dark band, armor plates on the slope
        if not front:
            x, y, z = at(1.27, a, .5)
            box(black, x, y, z, .12, .62, .22, .02, (0, 0, a))
            for k in (-.2, 0, .2):
                box(glow, x + math.cos(a) * .05 - math.sin(a) * k, y + math.sin(a) * .05 + math.cos(a) * k, z + .05, .05, .14, .12, .01, (0, 0, a))
        x, y, z = at(1.16, a, 1.08)
        slope = math.atan2(.4, .42)
        box(paint if i % 2 == 0 else hull, x, y, z, .46, .62, .07, .025, (0, slope, a))
        if i % 2 == 0:
            for k in (-.16, 0, .16):
                box(hull2, x + math.cos(a) * .04 - math.sin(a) * k, y + math.sin(a) * .04 + math.cos(a) * k, z + .035, .3, .035, .07, 0, (0, slope, a))
        # Windows of the upper deck
        x, y, z = at(.845, a, 1.58)
        box(black, x, y, z, .06, .52, .2, .015, (0, -.3, a)); box(cyan, x + math.cos(a) * .02, y + math.sin(a) * .02, z + .04, .06, .44, .1, .01, (0, -.3, a))


# Where the roots leave the hull, and the level from which each is there. Clear of the gate, and to
# both sides of the towers on the corners.
ROOTS = ((304, 1), (152, 1), (28, 1), (236, 1), (118, 1), (332, 1), (62, 1), (208, 1), (180, 2), (0, 2), (90, 2))
soil = mat("soil", (0.085, 0.056, 0.035), 0.95)
START = (1.12, .46)     # how far out and how high they leave it


def size_of(rank, since):
    """How large a root is at a level, from 0."""
    return 0.0 if rank < since else (.52, .74, .92, 1.06, 1.18)[rank - 1] * (1 if since == 1 else .86)


def clods(spots, r):
    """Earth that was thrown up: lumps, and slabs of the crust that stand on edge."""
    for i, (x, y, k) in enumerate(spots):
        ball(soil, x, y, -.02, r * k * RNG.uniform(.8, 1.2), (1.25, 1, .85), (0, 0, RNG.uniform(0, 3)), lump=.5, seg=8)
        if i % 2 == 0:
            box(soil, x, y, .02, r * k * 1.9, r * k * 1.5, r * .55, .012, (RNG.uniform(-.7, .7), RNG.uniform(-.7, .7), RNG.uniform(0, 3)), top=.8)


def crust(rank):
    """The ground around the hull, torn open in the shape of a star, with cracks between its points."""
    n, far = 44, 1.62 + .62 * size_of(rank, 1)
    rim, v, f = [], [], []
    for i in range(n):
        t = i * math.tau / n
        edge = 1.84 / max(abs(math.cos(t)), abs(math.sin(t)))
        r = min(far * (RNG.uniform(1.0, 1.16) if i % 2 else RNG.uniform(.80, .92)), edge * (1 if i % 2 else .88))
        rim.append(r * (.80 if 29 <= i <= 37 else 1))
    for k, (share, z) in enumerate(((.60, .12), (.86, .10), (1.0, -.03))):
        v += [at(r * share, i * math.tau / n, z + (RNG.uniform(-.02, .03) if k == 1 else 0)) for i, r in enumerate(rim)]
    for k in (0, 1):
        f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    f.append(tuple(range(n)))
    mesh("crust", v, f, soil)


def root(i, deg, since, rank):
    """One root, from its socket in the hull down along the ground and into it, bent towards the
    nearest corner, where there is room. Seen from the socket, x is outwards. It is a plated cable at
    first, and flesh, bone and armor grow around that. Only thin runners reach beyond the cells of
    the building."""
    a, k = math.radians(deg), size_of(rank, since)
    side = 1 if i % 2 else -1
    corner = math.radians(math.floor(deg / 90) * 90 + 45)
    b = a + (corner - a) * (.30 if deg % 90 else .16)
    far = min(1.875 / max(abs(math.cos(b)), abs(math.sin(b))) - .10, 1.36 + .92 * k + .08 * (i % 3))
    x, y, _ = at(START[0], a, 0)
    e = Matrix.Rotation(-a, 3, "Z") @ (Vector(at(far, b, 0)) - Vector((x, y, 0)))
    r = .205 * k + .01
    q = Vector((-e.y, e.x, 0)).normalized() * side * .16 * k
    down = lambda t, z: e * t + Vector((0, 0, z - START[1]))
    # It leans against the hull, lies on the ground, arches up once more, and goes in.
    path = [Vector((-.12, 0, 0)), down(.26, .40 + .16 * k), down(.52, r * .75) + q, down(.78, r * .9 + .10 * k) - q * .8, down(1, -.02), down(1.06, -.26)]
    fat = [r * 1.35, r * 1.18, r * .95, r * .80, r * .55, r * .3]
    last = len(path) - 1
    rod(hull, at(.96, a, START[1]), at(1.22, a, START[1] + .05), r * 1.7 + .02, r * 1.5 + .02, n=8, bevel=.02)

    def spot(t):
        """The middle and the way of it at t, from 0 to the last point, and how thick it is."""
        n = min(int(t), last - 1); u = t - n
        p0, p1, p2, p3 = path[max(n - 1, 0)], path[n], path[n + 1], path[min(n + 2, last)]
        c = lambda u: .5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3)
        return c(u), (c(min(u + .02, 1)) - c(max(u - .02, 0))).normalized(), fat[n] * (1 - u) + fat[n + 1] * u

    with part("root_%d" % (i + 1), (x, y, START[1]), a):
        tube(hull2 if rank == 1 else flesh, path, [w * (.80 if rank == 1 else .84) for w in fat], 10, knob=0 if rank == 1 else .12)
        # The plates of the cable. Later ones leave gaps, out of which it swells.
        bands = 9 if rank == 1 else 4
        for n in range(bands):
            p, d, w = spot(.55 + n * 3.3 / bands)
            m = gold if rank == 5 else (hull if n % 2 else pale) if rank < 4 else hull
            long = .06 + .03 * k if rank < 4 else .085
            rod(m, p - d * long, p + d * long, w * (1.10 if rank < 4 else 1.20), w * (1.02 if rank < 4 else 1.12), n=10, bevel=.015)
            if rank == 4 and n < 3:
                rod(paint, p + d * long * .2, p + d * long * .75, w * 1.24, w * 1.20, n=10)
        if rank > 1:
            # Two strands wind around it, and spurs of bone break out on top
            for s in (0, math.pi):
                wind = []
                for n in range(12):
                    p, d, w = spot(.1 + n * .39)
                    u = d.cross(Vector((0, 0, 1))).normalized(); o = u.cross(d); t = s + n * .85 * side
                    wind.append(p + (u * math.cos(t) + o * math.sin(t)) * w * .80)
                tube(skin if s else flesh, wind, [r * (.46 - .022 * n) for n in range(12)], 7, steps=2)
            for n in range(rank):
                p, d, w = spot(1.0 + n * 2.6 / rank)
                up = (Vector((0, 0, 1)) - d * d.z).normalized()
                rod(bone, p + up * w * .7, p + up * (w * 1.1 + .08 + .10 * k) + d * .10, r * .40, .008, n=7)
        # Forks: thinner ones that leave it on both sides, crawl along and end in the ground
        forks = ((1.9, .95, 1.0), (2.5, -1.05, .75), (3.3, .75, .80), (3.6, -.50, 1.25), (3.9, .15, .95))
        for n, (when, turn, long) in enumerate(forks if rank > 2 else forks[1:4] if rank == 2 else forks[2:4]):
            p, d, w = spot(when)
            way = Matrix.Rotation(turn * side, 3, "Z") @ Vector((d.x, d.y, 0)).normalized()
            reach = (.26 + .60 * k) * long
            end = Vector((x, y, 0)) + Matrix.Rotation(a, 3, "Z") @ (p + way * reach)
            if end.y < -1.2 and abs(end.x) < .85:
                continue                          # the way out of the gate stays clear
            over = Vector((-way.y, way.x, 0)) * (.07 + .07 * k) * (1 if n % 2 else -1)
            o = lambda t, z: Vector((p.x, p.y, -START[1])) + way * reach * t + Vector((0, 0, z))
            tube(hull2 if rank == 1 else skin if n % 2 else flesh, [p, o(.28, .05 + .04 * k) + over, o(.58, .05) - over, o(.82, .03) + over * .5, o(1.05, -.08)],
                 [w * .60, r * .40 + .01, r * .25 + .008, r * .12 + .008, .006], 7, steps=3)

    with part("soil_%d" % (i + 1), at(far - .02, b, 0), b):
        clods([(math.cos(t) * (.14 + .12 * k), math.sin(t) * (.17 + .15 * k), RNG.uniform(.7, 1.15)) for t in [n * math.tau / 7 + .3 for n in range(7)]], .10 + .06 * k)


def rooted(rank):
    """All roots of a level, and how they get there: `dig` as it lands, `grow` while the level before
    turns into this one, and `grip` when that is done."""
    there = [(i, deg, since) for i, (deg, since) in enumerate(ROOTS) if since <= rank]
    for i, deg, since in there:
        root(i, deg, since, rank)
    with part("soil"):                            # the hull broke through the crust
        crust(rank)
        clods([at(1.26 + .10 * (n % 3), n * math.tau / 22, 0)[:2] + (RNG.uniform(.8, 1.2),) for n in range(22) if not 15 <= n <= 18], .17)
    n = len(there)

    def both(turns, sizes):
        return lambda t: ((0, 0, 0), (0, turns(t), 0), sizes(t))

    still = lambda t: 0
    if rank == 1:
        # Tucked in on the way down. One after the other rears up and strikes.
        parts = {"soil": both(still, lambda t: cycle(t, [(0, 1), (.012, 0), (.02, 0), (.07, 1.12, "out"), (.12, 1), (.99, 1)]))}
        for j, (i, _, _) in enumerate(there):
            s = .06 + .075 * j
            parts["root_%d" % (i + 1)] = both(lambda t, s=s: -cycle(t, [(0, 0), (.012, 1.0), (s, 1.0), (s + .10, 1.15, "out"), (s + .15, -.06, "in"), (s + .22, 0), (.99, 0)]),
                                              lambda t, s=s: cycle(t, [(0, 1), (.012, .34), (s, .34), (s + .10, 1.05, "out"), (s + .15, 1), (.99, 1)]))
            parts["soil_%d" % (i + 1)] = both(still, lambda t, s=s: cycle(t, [(0, 1), (.012, 0), (s + .145, 0), (s + .19, 1.35, "out"), (s + .27, 1), (.99, 1)]))
        moves("dig", 2.6, **parts)
        return
    # Each pushes out in a spurt of its own, from the size it had
    parts, grip = {}, {}
    for j, (i, _, since) in enumerate(there):
        was, s = size_of(rank - 1, since) / size_of(rank, since), .05 + .06 * j
        parts["root_%d" % (i + 1)] = both(lambda t, s=s: -.10 * cycle(t, [(0, 0), (.006, 0), (s, 0), (s + .12, 1), (s + .24, 0), (.99, 0)]),
                                          lambda t, s=s, was=was: cycle(t, [(0, 1), (.006, was), (s, was), (s + .20, 1.04, "out"), (s + .26, 1), (.99, 1)]))
        parts["soil_%d" % (i + 1)] = both(still, lambda t, s=s, was=was: cycle(t, [(0, 1), (.006, was), (s, was), (s + .20, 1.15, "out"), (s + .27, 1), (.99, 1)]))
        s = .02 + .03 * (j * 5 % n)
        grip["root_%d" % (i + 1)] = both(lambda t, s=s: -cycle(t, [(0, 0), (s, 0), (s + .28, .34, "out"), (s + .40, -.05, "in"), (s + .55, 0), (.99, 0)]), lambda t: 1)
        grip["soil_%d" % (i + 1)] = both(still, lambda t, s=s: cycle(t, [(0, 1), (s + .39, 1), (s + .47, 1.4, "out"), (s + .60, 1), (.99, 1)]))
    moves("grow", 6.0, **parts)
    moves("grip", 1.5, **grip)


def bridge(lift):
    old = set(bpy.data.objects)
    # Command bridge on top
    cyl(hull2, 0, 0, 1.88, .74, .1, n=8, turn=E, bevel=.02)
    cyl(pale, 0, 0, 1.98, .7, .16, .62, n=8, turn=E, bevel=.03)
    ball(glass, 0, 0, 2.1, .54, (1, 1, .95), cut=0, lump=.05)
    rod(chrome, (0, 0, 2.5), (0, 0, 3.15), .028, n=7); pennant(dyed, 0, 0, 3.13, .55, .28)
    for i in range(8):
        a = i * math.tau / 8 + E
        tube(chrome, [at(.555 * math.cos(t), a, 2.1 + .53 * math.sin(t)) for t in (0, .4, .8, 1.2, 1.5)], [.026] * 5, 8)
    cyl(hull2, 0, 0, 2.53, .14, .09, n=12)
    for o in set(bpy.data.objects) - old:
        o.location.z += lift


def press():
    """Over the gate: it stamps out who is trained, and then the gate opens for them."""
    for s in (-1, 1):
        rod(chrome, (s * .44, -1.10, .95), (s * .44, -1.10, 1.86), .045, n=8); box(hull2, s * .44, -1.10, 1.00, .20, .22, .20, .03); box(hull2, s * .44, -1.10, 1.82, .16, .18, .08, .02)
        tube(hose, [(s * .30, -.86, 1.62), (s * .34, -.98, 1.98), (s * .20, -1.10, 1.92)], [.03] * 3, 7)
    box(hull, 0, -1.10, 1.84, .96, .20, .12, .03); box(black, 0, -1.16, 1.02, .56, .34, .10, .02)
    with part("press", (0, -1.12, 1.52), own_space=True):
        box(paint, 0, 0, 0, 1.06, .30, .20, .04); box(hull2, 0, 0, -.14, .50, .28, .15, .02, top=1.0); rod(chrome, (0, 0, .18), (0, 0, .42), .07, n=10)
        for i in range(5):
            box(black, -.40 + i * .20, -.152, .04, .09, .012, .12, 0, (0, .5, 0))
    with part("dose", (0, -1.16, 1.13)):
        ball(fluid, 0, 0, 0, .20, (1.25, .8, .7), lump=.12, seg=14)
    down = lambda t: cycle(t * 3 % 1, [(0, 0), (.30, 0), (.42, 1, "in"), (.66, 1), (.90, 0)])
    moves("train", 3.0, press=lambda t: ((0, 0, .06 - .32 * down(t)), (0, 0, 0), 1),
          dose=lambda t: ((0, 0, -.06 * down(t)), (0, 0, 0), (1 + .7 * down(t), 1 + .5 * down(t), 1 - .7 * down(t))))
    aside = lambda t: cycle(t, [(0, 0), (.14, 1, "out"), (.72, 1), (.86, 0, "in"), (.99, 0)])
    moves("done", 2.4, door_l=lambda t: ((-.27 * aside(t), 0, 0), (0, 0, 0), 1), door_r=lambda t: ((.27 * aside(t), 0, 0), (0, 0, 0), 1))


def gate():
    # Gate and ramp
    box(hull, 0, -1.22, .12, 1.0, .55, .95, .06, top=.86)
    for s in (-1, 1):
# A post of oiled wood, and a cooler of bright fins that breathes for the gate
        rod(carved, (s * .50, -1.50, .10), (s * .50, -1.48, .94), .060, .052, n=8)
        box(hull2, s * .74, -1.40, .30, .34, .12, .56, .02, (0, 0, s * .28))
        for k in range(4): box(chrome, s * .74 + s * .03, -1.47, .35 + k * .12, .32, .10, .055, .015, (0, 0, s * .28))
        tube(hose, [(s * .74, -1.42, .84), (s * .80, -1.36, 1.02), (s * .66, -1.22, 1.04)], [.045, .055, .045], 8)
    box(paint, 0, -1.36, .93, 1.08, .42, .14, .04)
    box(black, 0, -1.49, .14, .62, .1, .68, .02, top=.85)
    box(glow, 0, -1.535, .17, .50, .012, .54, 0)
    for x in (-1, 1):
        with part("door_l" if x < 0 else "door_r"):
            box(hull2, x * .15, -1.57, .15, .29, .05, .6, .015); box(paint, x * .15, -1.60, .30, .20, .012, .10, 0)
        box(cyan, x * .37, -1.53, .2, .035, .05, .55, 0)
    box(cyan, 0, -1.58, .98, .4, .03, .05, 0)
    mesh("ramp", [(-.42, -.35, 0), (.42, -.35, 0), (.42, .3, 0), (-.42, .3, 0), (.42, .3, .14), (-.42, .3, .14)],
         [(0, 1, 2, 3), (0, 1, 4, 5), (2, 3, 5, 4), (0, 5, 3), (1, 2, 4)], hull2, .01, (0, -1.75, 0))
    for i in range(6):                            # hazard stripes
        box(paint if i % 2 else black, -.35 + i * .14, -1.5, .845, .13, .06, .08, 0, (0, .0, 0))


def extras():
    # Pipes, crates, a flag in player color
    for k in range(3):
        tube(gold if k == 1 else rust, [at(1.3, math.radians(196 + k * 6), .95), at(1.55, math.radians(196 + k * 6), .7), at(1.5, math.radians(196 + k * 6), .1)], [.045] * 3, 8)
    box(pale, 1.3, -1.32, 0, .34, .34, .3, .03, (0, 0, .25)); box(paint, 1.05, -1.42, 0, .24, .24, .2, .03, (0, 0, -.3)); box(hull, 1.32, -1.3, .3, .22, .22, .18, .02)


def dish(size):
    o = ball(pale, 0, 0, 0, .48 * size, (1, 1, .42), (math.radians(220), 0, math.radians(-30)), cut=0)
    o.modifiers.new("s", "SOLIDIFY").thickness = .03
    d = Vector((0, 0, -1)); d.rotate(o.rotation_euler)
    tube(hull2, [-d * .15, d * .28], [.02, .02], 6); ball(red, *(d * .3), .05, seg=12)


def rib(deg, top=3.0, reach=.6, fat=1.0):
    a = math.radians(deg)
    k = (top - .7) / 2.3
    tube(bone, [at(1.62, a, .05), at(1.66, a, .7), at(1.5, a, .7 + .7 * k), at(1.14, a, .7 + 1.4 * k), at(reach + .17, a, .7 + 1.9 * k), at(reach, a, top)],
         [r * fat for r in (.13, .115, .105, .085, .06, .012)], 12, knob=.35)
    cyl(hull2, *at(1.62, a, 0), .22, .26, .17, n=8, bevel=.03)
    x, y, z = at(1.53, a, 1.22)
    box(paint, x, y, z, .28, .29, .12, .03, (0, -.3, a))
    tube(hull2, [at(1.5, a, 1.28), at(1.1, a, 1.2)], [.05, .05], 8)


def swell(degs, size=.2):
    for i, deg in enumerate(degs):
        a = math.radians(deg)
        ball(flesh, *at(1.18, a, 1.12), size + .05 * (i % 3), (1, 1, .7), lump=.25, seg=20)
        tube(flesh, [at(1.2, a, 1.15), at(1.42, a, .95), at(1.44, a, .5), at(1.5, a, .02)], [.07, .06, .05, .06], 10, knob=.25)
        out = (math.cos(a), math.sin(a), .5)
        blister(at(1.36, a + .06, 1.16), .075, out); blister(at(1.33, a - .10, 1.08), .05, out)
        drip(at(1.40, a + .05, .92), .30 + .08 * (i % 2), .03)


def living_core(z, r=.54, petals=8, grow=1.0):
    ball(core, 0, 0, z, r, (1, 1, .87), lump=.06)
    for i in range(petals):
        a = i * math.tau / petals
        tube(flesh, [at(.72 * grow, a, z - .14), at(.62 * grow, a, z + .08 * grow), at(.47 * grow, a, z + .3 * grow)], [.13 * grow, .11 * grow, .02], 10)


def jaw(k=1.0):
    P = lambda x, y, z: (x * k, -1.5 + (y + 1.5) * k, .5 + (z - .5) * k)
    tube(bone, [P(-.6, -1.5, .5), P(-.5, -1.62, .98), P(0, -1.68, 1.16), P(.5, -1.62, .98), P(.6, -1.5, .5)], [r * k for r in (.05, .09, .11, .09, .05)], 12, knob=.2)
    for i in range(7):
        x = -.39 + i * .13
        cyl(bone, *P(x, -1.65 + abs(x) * .1, 1.06 - abs(x) * .28), .045 * k, (.2 + .05 * (i % 2)) * k, .004, n=8, bevel=0, rot=(math.pi, 0, 0))
    for x, l in ((-.33, .30), (-.06, .46), (.20, .24), (.37, .38)):
        drip(P(x, -1.68 + abs(x) * .1, 1.04 - abs(x) * .28), l * k, .026 * k)


def level(WHICH):
    RANK = ("1", "2", "3", "citadel", "palace").index(WHICH) + 1
    LIFT = (0.0, 0.32, 0.64, 0.9, 1.2)[RANK - 1]
    base()
    # Floors between the upper deck and the bridge, one more with each level
    floors = RANK - 1
    for k in range(floors):
        h = LIFT / floors
        z = 1.88 + k * h
        cyl(gold if RANK == 5 else hull2, 0, 0, z, .87, .07, n=8, turn=E, bevel=.02)
        cyl(pale if k % 2 == 0 or RANK == 5 else hull, 0, 0, z + .07, .8, h - .07, .76, n=8, turn=E, bevel=.03)
        for i in range(8):
            a = i * math.tau / 8
            x, y, _ = at(.735, a, 0)
            box(black, x, y, z + .1, .05, .42, .15, .01, (0, 0, a)); box(glow, x + math.cos(a) * .015, y + math.sin(a) * .015, z + .13, .05, .34, .08, .01, (0, 0, a))
    bridge(LIFT)
    gate()
    if RANK < 4:
        press()
    rooted(RANK)

    # Chimneys, pipes and crates
    for deg in (64, 116):
        x, y, _ = at(1.36, math.radians(deg), 0)
        top = 1.0 + .22 * RANK
        cyl(rust, x, y, .8, .15, top, .13, n=14); cyl(gold if RANK == 5 else hull2, x, y, .8 + top, .18, .1, n=14); cyl(black, x, y, .88 + top, .12, .03, n=14, bevel=0)
    extras()

    # The mast and the dish rise with the hall. The Palace's fan of ribs takes their place.
    if RANK < 5:
        mx, my, _ = at(.85, math.radians(50), 0)
        box(hull, mx, my, 1.3, .36, .36, 1.0 + LIFT, .04, top=.7)
        mz = 2.25 + LIFT
        cyl(hull2, mx, my, mz, .07, 1.3, .035, n=10)
        for z, w in ((mz + .5, .62), (mz + .75, .44), (mz + .97, .28)):
            box(hull2, mx, my, z, w, .05, .05, .01); box(hull2, mx, my, z, .05, w, .05, .01)
        ball(red, mx, my, mz + 1.35, .06, seg=12)
        size = 1 + .1 * (RANK - 1)
        dx, dy, _ = at(1.0, math.radians(130), 0)
        dz = 2.32 + LIFT
        cyl(hull2, dx, dy, 1.3, .1, .75 + LIFT, n=10)
        with part("spin", (dx, dy, dz)):
            dish(size)

    # Bone and flesh: a pair of ribs at II, all six at III, thicker and taller after that
    tips = {2: 2.95, 3: 3.95, 4: 4.45, 5: 4.3}
    if RANK >= 2:
        fat = {2: 1.1, 3: 1.2, 4: 1.35, 5: 1.35}[RANK]
        pairs = {2: (-14, 194), 3: (-14, 194, 14, 166, 80, 100), 4: (-14, 194, 14, 166, 80, 100), 5: (-14, 194, 14, 166)}[RANK]
        for deg in pairs:
            rib(deg, tips[RANK], .85 if RANK == 2 else .62 if RANK == 3 else .98, fat)
            if RANK >= 4:                         # armored, or gilded
                a = math.radians(deg)
                k = (tips[RANK] - .7) / 2.3
                cyl(gold if RANK == 5 else hull, *at(1.66, a, .55), .22, .3, .2, n=10, bevel=.03)
                x, y, z = at(1.5, a, .7 + .7 * k)
                cyl(gold if RANK == 5 else hull, x, y, z - .1, .2, .2, .18, n=10, bevel=.03, rot=(0, -.35, a))
        swell((30, 150, 210) if RANK == 2 else (-30, 30, 68, 112, 150, 210), .2 + .02 * RANK)
    if RANK == 2:
        for deg in (-45, 0, 180, 225):            # the first growth reaches for the bridge
            a, z = math.radians(deg), LIFT
            tube(flesh, [at(.72, a, 1.98 + z), at(.62, a, 2.2 + z), at(.47, a, 2.42 + z)], [.13, .11, .02], 10)
    if RANK >= 3:
        jaw({3: 1.0, 4: 1.1, 5: 1.15}[RANK])
    if RANK in (3, 4):
        living_core(2.12 + LIFT)

    if WHICH == "citadel":
        # The core of Town Hall III, now behind armor and feeding a gun on top of it
        z = 1.9 + LIFT
        cyl(hull2, 0, 0, z - .06, .98, .1, n=8, turn=E, bevel=.03)
        for i in range(8):
            a = i * math.tau / 8
            x, y, _ = at(.92, a, 0)
            box(hull, x, y, z, .15, .44, .36, .04, (0, 0, a), top=.75); box(paint, x + math.cos(a) * .075, y + math.sin(a) * .075, z + .09, .03, .2, .1, .01, (0, 0, a))
        cyl(hull2, 0, 0, 2.52 + LIFT, .36, .12, .42, n=16, bevel=.03)
        with part("turret", (0, 0, 2.62 + LIFT)):
            box(hull, 0, .02, 0, .82, .9, .44, .08, top=.74); box(paint, 0, .0, .43, .32, .56, .06, .02)
            for s in (-1, 1):
                box(hull, s * .47, .05, .04, .16, .7, .32, .04, top=.8)
                tube(flesh, [(s * .5, .3, -.02), (s * .62, .4, .1), (s * .4, .42, .2)], [.07, .08, .06], 10, knob=.2)
        with part("barrel", parent="turret"):
            for s in (-1, 1):
                cyl(hull2, s * .21, -.32, .2, .125, .95, .1, n=14, rot=(math.radians(82), 0, 0))
                cyl(bone, s * .21, -1.12, .31, .16, .2, .13, n=14, rot=(math.radians(82), 0, 0))
        for i, deg in enumerate((-45, 45, 135, 225)):   # gun towers on the corners
            a = math.radians(deg)
            x, y, _ = at(1.56, a, 0)
            cyl(hull2, x, y, 0, .4, .16, .36, n=8, bevel=.03); cyl(hull, x, y, .14, .34, 1.5, .27, n=8, bevel=.04); cyl(paint, x, y, 1.6, .33, .1, n=8, bevel=.02)
            with part("turret_%d" % (i + 2), (x, y, 1.7), a + math.pi / 2):
                ball(hull2, 0, 0, 0, .28, (1, 1, .95), cut=0)
                for s in (-1, 1):
                    rod(bone, (s * .1, 0, .12), (s * .1, -.56, .2), .065, .045, n=10)

    if WHICH == "palace":
        # The same core, grown out of its cage, before a great fan of ribs like the back of a throne
        B = 2.12 + LIFT
        living_core(B + .06, .76, 10, 1.22)
        for z, r in ((1.36, 1.03), (1.88, .95), (1.94 + LIFT, .98)):
            cyl(gold, 0, 0, z, r, .08, n=8 if z < 2 else 32, turn=E, bevel=.025)
        for i in range(13):
            t = -1.5 + i * .25
            l = 2.0 - abs(t) * .22 - (.25 if i % 2 else 0)
            d = (math.sin(t), math.cos(t))
            tube(bone, [(d[0] * .4, .5, B + d[1] * .1), (d[0] * 1.0, .78, B + d[1] * .85), (d[0] * l, .64, B + d[1] * l)], [.11, .1, .012], 12, knob=.3)
            if i % 2 == 0:
                ball(gold, d[0] * 1.34, .76, B + d[1] * 1.2, .1, seg=14)
        for r, y in ((.86, .72), (1.16, .8)):
            tube(gold, [(math.sin(-1.5 + q * .375) * r, y, B + math.cos(-1.5 + q * .375) * r * .9) for q in range(9)], [.055] * 9, 10)
        for deg in (-45, 45, 135, 225):           # the corner towers, grown into spires
            a = math.radians(deg)
            x, y, _ = at(1.62, a, 0)
            cyl(hull2, x, y, 0, .4, .18, .36, n=8, bevel=.03); cyl(pale, x, y, .16, .31, 1.95, .22, n=8, bevel=.03)
            for z, r in ((.62, .33), (1.3, .3), (2.08, .32)):
                cyl(gold, x, y, z, r, .08, n=16, bevel=.02)
            cyl(gold, x, y, 2.14, .07, .1, n=8); ball(core, x, y, 2.34, .18, seg=16)
            for q in range(5):
                b = q * math.tau / 5 + a
                tube(bone, [(x + .22 * math.cos(b), y + .22 * math.sin(b), 2.12), (x + .29 * math.cos(b), y + .29 * math.sin(b), 2.42), (x + .03 * math.cos(b), y + .03 * math.sin(b), 2.82)], [.055, .055, .03], 8)
            cyl(gold, x, y, 2.76, .1, .5, .005, n=12)
            tube(bone, [at(1.45, a, 1.8), at(1.15, a, 2.2), at(.72, a, 2.3)], [.08, .09, .07], 10, knob=.2)
            for z in (.72, 1.4):
                box(violet, *at(1.92, a, z)[:2], z - .1 if z < 1 else z, .035, .24, .52, .01, (0, 0, a))
        for i in range(4):                        # a broad stair in place of the ramp, and a balcony
            box(pale, 0, -2.05 + i * .13, 0, 1.5 - i * .12, .34, .05 + i * .05, .02)
        cyl(gold, 0, -.95, 1.62, .42, .07, n=24); cyl(pale, 0, -.95, 1.5, .3, .13, .4, n=24)
        for q in range(7):
            b = math.radians(-165 + q * 25)
            cyl(gold, .38 * math.cos(b), -.95 + .38 * math.sin(b), 1.68, .02, .16, n=8, bevel=0)


only = os.environ.get("ONLY", "").split()
for which, name in (("1", "town_hall"), ("2", "town_hall_2"), ("3", "town_hall_3"), ("citadel", "citadel"), ("palace", "palace")):
    if not only or name in only:
        reset(.6)
        level(which)
        export(name, SCALE)
