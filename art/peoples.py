"""What the natives have in common, whichever civilization they belong to: their bodies, their
materials, and a few parts. The civilizations are city.py, kingdom.py and industry.py."""
from motion import *

folk = mat("folk", (0.27, 0.36, 0.55), 0.6, skin="clay")
folk2 = mat("folk2", (0.17, 0.23, 0.40), 0.6, skin="clay")
eye = mat("eye", (1.0, 0.62, 0.12), light=1.0)
cloth = mat("cloth", (1.0, 1.0, 1.0), 0.85, tinted=True, skin="wool")
painted = mat("painted", (1.0, 1.0, 1.0), 0.4, tinted=True, skin="enamel")     # the same color on machines and shields
roof = mat("roof", (0.80, 0.80, 0.80), 0.6, tinted=True, skin="shingles")                # and on what covers a building
cloth2 = mat("cloth2", (0.42, 0.40, 0.44), 0.85, tinted=True, skin="wool")
linen = mat("linen", (0.72, 0.62, 0.44), 0.85, skin="canvas")
leather = mat("leather", (0.24, 0.12, 0.055), 0.8, skin="canvas")
wood = mat("wood", (0.092, 0.046, 0.024), 0.4, skin="carved")
wood2 = mat("wood2", (0.055, 0.029, 0.017), 0.4, skin="boards")
stone = mat("stone", (0.36, 0.34, 0.31), 0.85, skin="stones")
stone2 = mat("stone2", (0.22, 0.21, 0.20), 0.85, skin="stones")
slate = mat("slate", (0.12, 0.13, 0.17), 0.8, skin="shingles")
iron = mat("iron", (0.30, 0.31, 0.33), 0.45, skin="steel")
iron2 = mat("iron2", (0.10, 0.10, 0.11), 0.5, skin="rivets")
brass = mat("brass", (0.62, 0.38, 0.10), 0.35, skin="steel")
brick = mat("brick", (0.34, 0.12, 0.07), 0.85, skin="bricks")
brick2 = mat("brick2", (0.22, 0.08, 0.05), 0.85, skin="bricks")
fire = mat("fire", (1.0, 0.45, 0.08), light=1.0)
window = mat("window", (1.0, 0.70, 0.28), light=0.9)
tile = mat("tile", (0.05, 0.17, 0.30), 0.3, skin="shingles")
leaf = mat("leaf", (0.10, 0.26, 0.10), 0.9, skin="wool")
water = mat("water", (0.10, 0.45, 0.55), 0.1, skin="wet")
cure = mat("cure", (0.30, 1.0, 0.45), light=0.8)
warn = mat("warn", (0.55, 0.08, 0.05), 0.5, skin="enamel")
T = math.tau
V = Vector


def around(r, a, z=0.0):
    return V((math.cos(a) * r, math.sin(a) * r, z))


LOOK = [(0, 0), (.10, 0), (.20, .6), (.42, .6), (.55, -.6), (.78, -.6), (.90, 0)]      # to one side, and the other
TAP = [(0, 0), (.40, 0), (.50, 1), (.56, 0, "in"), (.68, 1), (.74, 0, "in")]          # twice with what they hold


def turned(yaw):
    return Matrix.Rotation(yaw, 3, "Z")


def person(p, legs, boots, coat, belt, chest, lean=0.0):
    """One of the natives, who are upright and have blue skin and large, warm eyes. Returns where
    the head is, how far the body is up, and how far it leans forward. The head looks around, so
    make everything that is on it inside `with p.on(*p.head):`, and it also comes off with it."""
    b = .025 * p.sway(0, 2) - lean * .3; d = -.09 * max(0, p.hit) - lean
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(legs, (s * .085, .03, .48 + b), (s * .11, f + .02, .06 + up), .24, .24, (0, -1, .1), .075, .05)
        ball(boots, s * .11, f - .035, .045 + up, .078, (.8, 1.5, .65), seg=8)
    cyl(coat, 0, .02, .30 + b, .21, .30, .135, n=9, bevel=0, smooth=False)
    cyl(belt, 0, .02, .57 + b, .145, .05, n=9, bevel=0, smooth=False)
    tube(chest, [(0, .02, .58 + b), (0, .02 + d * .5, .76 + b), (0, .0 + d, .90 + b)], [.14, .175, .10], 9)
    h = V((0, -.05 + d, 1.05 + b)); p.head = h, turned(p.do(0, None, LOOK))
    with p.breaks(-1): ball(cloth, 0, d, .93 + b, .085, (1, 1, .7), seg=8)      # what shows without it
    with p.on(*p.head):
        head(h); ball(folk, h.x, h.y - .09, h.z - .045, .07, (1, .9, .8), seg=8)
    return h, b, d


def arm(m, s, hand, b, d, r=.05):
    limb(m, (s * .165, .0 + d, .85 + b), hand, .22, .22, (s, .5, -.4), r, .035, 6)
    ball(folk, *hand, .048, seg=7)


def hulk(p, legs, boots, coat, belt, chest, sleeve):
    """A native twice as broad as the others, for those between foot soldiers and heavy troops. The
    left arm holds something, the right one throws: it takes the next thing from the back. Returns
    the head, how far the body is up and leans, the throwing hand, whether there is something in it,
    and the left hand."""
    b = .03 * p.sway(0, 2); d = -.12 * max(0, p.hit) + .08 * max(0, -p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5)
        limb(legs, (s * .15, .03, .56 + b), (s * .22, f + .02, .08 + up), .29, .29, (s * .3, -1, .1), .135, .095)
        ball(boots, s * .22, f - .04, .06 + up, .115, (.85, 1.45, .7), seg=8)
    cyl(coat, 0, .02, .34 + b, .30, .32, .25, n=10, bevel=0, smooth=False); cyl(belt, 0, .02, .62 + b, .262, .07, n=10, bevel=0, smooth=False)
    tube(chest, [(0, .02, .62 + b), (0, .02 + d * .5, .86 + b), (0, d, 1.08 + b)], [.25, .34, .20], 10)
    h = V((0, -.09 + d, 1.20 + b)); p.head = h, turned(p.do(0, None, LOOK))
    with p.breaks(-1): ball(coat, 0, d, 1.08 + b, .13, (1, 1, .7), seg=8)      # what shows without it
    with p.on(*p.head):
        head(h); ball(folk, h.x, h.y - .08, h.z - .06, .085, (1.15, .9, .8), seg=8)
    left = V((-.42, -.30 + d + .05 * p.sway(), .72 + b)); back = V((.24, .30 + d, 1.10 + b)); rest = V((.44, -.24 - .08 * p.sway(), .78 + b + .10 * p.do(0, None, TAP)))
    hand = p.do(rest, [(0, V((.16, -.66, 1.18)), "in"), (.08, V((.10, -.62, .92))), (.24, rest), (.38, back), (.46, back), (.66, V((.48, .34, 1.40))), (.88, V((.50, .40, 1.44)))], [(0, rest)])
    for s, at in ((-1, left), (1, hand)):
        sh = V((s * .33, d, 1.00 + b)); ball(folk, *sh, .15, seg=9); limb(sleeve, sh, at, .31, .31, (s, .5, -.4), .115, .085, 8); ball(folk, *at, .085, seg=8)
    return h, b, d, hand, p.act is None or p.act > .42, left


def ring(m, c, out, r, h, n=12, r2=None):
    out = V(out)
    c = V(c)
    cyl(m, *c, r, h, r2, n=n, bevel=0, rot=out.to_track_quat("Z", "Y").to_euler(), smooth=False)


def feather(c, tip, w, m):
    c, tip = V(c), V(tip); s = (tip - c).cross(V((0, 1, .2))).normalized() * w
    k = c.lerp(tip, .6)
    mesh("f", [c, k + s, tip, k - s, k + V((0, .015, 0))], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], m)


def flag(m, x, y, z, w, h, fly=0.1):
    """A cloth that hangs from a pole along X."""
    v, f = [], []
    for i in range(5):
        for zz in (0, -h):
            v.append((x + w * i / 4, y + fly * math.sin(i * 1.6), z + zz - (.25 * h if zz and i % 4 == 2 else 0)))
    for i in range(4):
        f += [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)]
    n = len(v); v += [(x, y + .015, z) for x, y, z in v]; f += [tuple(n + i for i in reversed(q)) for q in f]
    f += [(2 * i, 2 * i + 2, n + 2 * i + 2, n + 2 * i) for i in range(4)] + [(2 * i + 1, n + 2 * i + 1, n + 2 * i + 3, 2 * i + 3) for i in range(4)] + [(0, n, n + 1, 1), (8, 9, n + 9, n + 8)]
    mesh("flag", v, f, m)


def head(h):
    """One more head, for who sits or stands in something."""
    ball(folk, *h, .135, (.95, 1.0, 1.05), seg=9); ball(folk2, h.x, h.y + .09, h.z + .02, .115, (.85, 1.1, .85), seg=8)
    for s in (-1, 1):
        ball(eye, h.x + s * .064, h.y - .108, h.z + .025, .038, (.85, .7, 1.15), seg=8)


def sling(m, b, d):
    """A strap across the chest."""
    tube(m, [(-.17, .06 + d, .92 + b), (-.05, -.17 + d, .80 + b), (.13, -.15 + d * .7, .60 + b)], [.022] * 3, 5)


def blade(m, grip, hand, way, length, w=.045):
    """A short sword, held in a hand."""
    way = V(way).normalized(); side = way.cross(V((1, 0, 0)))
    side = (side if side.length > .1 else way.cross(V((0, 0, 1)))).normalized() * w
    rod(grip, hand - way * .07, hand + way * .06, .022, n=5); rod(grip, hand + way * .06 - side * 2, hand + way * .06 + side * 2, .018, n=5)
    a, k, e = hand + way * .07, hand + way * length * .8, hand + way * length; o = way.cross(side).normalized() * .012
    mesh("blade", [a + side, k + side, e, k - side, a - side, a + o, k + o, a - o, k - o], [(0, 1, 6, 5), (1, 2, 6), (2, 3, 6), (3, 4, 5, 6), (1, 0, 7, 8), (2, 1, 8), (3, 2, 8), (4, 3, 8, 7)], m)


def wheel(x, y, z, r, m, turn, w=.09):
    s = 1 if x > 0 else -1
    cyl(m, x, y, z, r, w, n=14, bevel=0, rot=(0, s * math.pi / 2, 0), smooth=False); cyl(wood, x + s * .02, y, z, r * .78, w, n=14, bevel=0, rot=(0, s * math.pi / 2, 0), smooth=False)
    for i in range(3):
        a = turn + i * math.pi / 3; q = V((0, math.cos(a), math.sin(a))) * r * .95; c = V((x + s * (w + .02), y, z)); rod(m, c - q, c + q, .03, n=5)
    cyl(iron, x + s * w, y, z, r * .22, .06, n=8, bevel=0, rot=(0, s * math.pi / 2, 0))


# How far a foot reaches, the share of a stride it is down, and its height
WALK_GAIT, RUN_GAIT = (.30, .45, .11), (.34, .36, .14)
HULK_GAIT = (.30, .50, .12)
ROLL = (.1, .9, 0)                            # wheels say themselves how far they roll


def civilization(name, members, buildings):
    """Write all models of one: members is role -> (function, gait), buildings a list of functions."""
    import os
    only = os.environ.get("ONLY", "").split()
    for role, (build, gait) in members.items():
        if not only or role in only:
            creature(name + "_" + role, build, gait, .55)
    for build in buildings:
        role = build.__name__
        if not only or role in only:
            reset(.75, worn=False)
            kit.RNG.seed(name + role)
            with part("idle"):
                build()
            export(name + "_" + role, scale=.9 if role == "hall" else 1.0)
