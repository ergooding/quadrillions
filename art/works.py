"""Buildings that make something. What each one does can be seen: it moves while it works, and stands
still when there is nothing to do.
"""
from kit import *

rock = mat("stone", (0.56, 0.44, 0.31), 0.8, skin="clay")
cut = mat("stone_pale", (0.86, 0.78, 0.62), 0.7, skin="clay")


# --- stone cutter -----------------------------------------------------------------
# An arm takes a rock from the pile and lays it on the bed. The saw goes through it, and a ram pushes
# the two halves through the hatch.

BED = .40                                     # how high the bed is
POST = Vector((-.62, -.10, 0))                # where the arm stands
LONG = .74
PILE, LAID = math.radians(82), math.radians(6)   # which way the arm points at the pile and at the bed
SPOT = POST + Vector((math.cos(LAID), math.sin(LAID), 0)) * LONG


def boulder(r, x, y, z, turn, seed):
    RNG.seed(seed)
    return ball(rock, x, y, z, r, (1.1, .95, .85), (0, 0, turn), lump=.30, seg=9)


def half(side):
    """Half of a rock, with a clean face where the saw went."""
    w, d, h = .21, .40, .30
    x = lambda q: side * q
    mesh("half", [(x(0), -d * .46, 0), (x(0), d * .46, 0), (x(0), d * .40, h), (x(0), -d * .38, h), (x(w), -d * .30, 0), (x(w * .9), d * .34, 0), (x(w * .7), d * .22, h * .85), (x(w * .75), -d * .24, h * .75)],
         [(4, 5, 6, 7), (0, 3, 7, 4), (1, 2, 6, 5), (3, 2, 6, 7), (0, 1, 5, 4)], rock, .015)
    mesh("face", [(x(-.002), -d * .46, 0), (x(-.002), d * .46, 0), (x(-.002), d * .40, h), (x(-.002), -d * .38, h)], [(0, 1, 2, 3)], cut)



def stone_cutter():
    reset(.8)
    box(hull2, 0, 0, 0, 1.84, 1.84, .10, .03)
    for x, y in ((-.86, -.86), (.86, -.86), (.86, .86), (-.86, .86)):
        box(paint, x, y, .02, .14, .14, .14, .02)
    # The bed, with rollers, and its hatch at the right
    box(hull, .08, -.02, .10, 1.10, .50, BED - .16, .04, top=.94); box(black, .10, -.02, BED - .07, 1.06, .40, .05, .01)
    for i in range(9):
        rod(chrome, (-.36 + i * .115, -.21, BED - .03), (-.36 + i * .115, .17, BED - .03), .028, n=6)
    for y in (-.26, .22):
        box(pale, .08, y, BED - .10, 1.12, .06, .12, .02)
    box(hull, .76, -.02, .10, .30, .62, .62, .05, top=.92); box(black, .645, -.02, BED - .02, .10, .42, .30, .01); box(tint, .76, -.02, .72, .24, .50, .05, .02)
    with part("hatch", (.585, -.02, BED + .30)):
        box(paint, 0, 0, -.32, .035, .44, .32, .01)
        for i in range(3):
            box(black, -.02, -.13 + i * .13, -.20, .01, .05, .14, 0, (.5, 0, 0))
    # The power house at the back, with a chimney, and the rail of the saw
    box(hull, .42, .66, .10, .84, .40, .52, .05, top=.9); box(tint, .42, .66, .62, .56, .24, .06, .02); box(black, .30, .452, .30, .34, .02, .16, .01); box(glow, .30, .44, .33, .28, .01, .10, 0)
    cyl(rust, .72, .70, .60, .09, .50, .075, n=10); cyl(hull2, .72, .70, 1.10, .11, .06, n=10); cyl(black, .72, .70, 1.15, .07, .012, n=10, bevel=0)
    X = SPOT.x
    for y in (-.46, .46):                         # one rail, to the side, so that the rock can be seen
        box(hull2, X + .29, y, .10, .10, .12, .78, .02)
    box(paint, X + .29, .0, .88, .09, 1.06, .09, .02)
    # The pile, and blocks that are ready
    box(hull2, -.52, .66, .10, .60, .46, .10, .03)
    for i, (x, y, z, r) in enumerate(((-.70, .70, .26, .15), (-.42, .78, .25, .14), (-.36, .56, .24, .12), (-.66, .52, .22, .11))):
        boulder(r, x, y, z, i, i + 3)
    for x, y, z in ((.30, -.70, .10), (.56, -.70, .10), (.43, -.70, .29), (.72, -.72, .10)):
        box(cut, x, y, z, .23, .30, .18, .02, (0, 0, .06 * (x * 7 % 2 - 1)))
    tube(hose, [(.10, .60, .50), (-.20, .40, .16), (POST.x + .06, POST.y + .14, .20)], [.03] * 3, 7)
    # The arm: it turns on its post, and its claw goes down on a ram
    cyl(hull2, POST.x, POST.y, .10, .20, .14, .17, n=10); cyl(hull, POST.x, POST.y, .24, .11, .58, .09, n=10)
    with part("crane", POST + Vector((0, 0, .84))):
        cyl(tint, 0, 0, -.06, .17, .20, .14, n=10); box(tint, LONG * .5, 0, .02, LONG, .13, .12, .03, topy=.7); box(hull2, -.20, 0, -.04, .22, .24, .20, .03); box(paint, LONG, 0, -.03, .20, .20, .20, .03)
        rod(chrome, (.08, .0, .18), (LONG * .7, 0, .16), .03, n=7)
    with part("claw", (LONG, 0, -.04), parent="crane"):
        rod(chrome, (0, 0, -.12), (0, 0, .34), .038, n=8); cyl(hull2, 0, 0, -.17, .10, .08, n=8)
    for s in (-1, 1):
        with part("finger_l" if s < 0 else "finger_r", (0, s * .07, -.14), parent="claw"):
            rod(chrome, (0, 0, 0), (0, s * .10, -.12), .032, n=6); rod(chrome, (0, s * .10, -.12), (0, s * .02, -.27), .030, .010, n=6); rod(black, (-.04, s * .10, -.12), (.04, s * .10, -.12), .035, n=6)
    with part("half_l"):
        half(-1)
    with part("half_r"):
        half(1)
    # The saw hangs on its rail
    with part("saw", (X, .42, .84)):
        box(hull, .24, 0, .02, .30, .26, .18, .03); box(tint, .24, 0, .20, .22, .18, .06, .02); box(hull2, .10, 0, -.26, .08, .14, .34, .02)
        tube(paint, [(0, math.cos(a) * .29, -.24 + math.sin(a) * .29) for a in (.6, 1.1, 1.57, 2.1, 2.6)], [.03] * 5, 6)
    with part("blade", (0, 0, -.24), parent="saw"):
        rod(chrome, (-.014, 0, 0), (.014, 0, 0), .235, n=18); rod(red, (-.03, 0, 0), (.03, 0, 0), .06, n=8)
        for i in range(12):
            a = i * math.tau / 12; c, d = math.cos(a), math.sin(a)
            mesh("tooth", [(-.012, c * .22, d * .22), (.012, c * .22, d * .22), (0, c * .285 - d * .05, d * .285 + c * .05), (0, c * .22 - d * .09, d * .22 + c * .09)], [(0, 1, 2), (0, 2, 3), (1, 3, 2), (0, 3, 1)], chrome)
    with part("sparks", (X, 0, BED + .10)):
        RNG.seed(3)
        for i in range(14):
            a, u = RNG.uniform(-.9, .9), RNG.uniform(.15, .9); d = Vector((math.sin(a), -math.cos(a), u)).normalized()
            rod(amber, d * .10, d * RNG.uniform(.26, .50), .016, .002, n=4)
    with part("ram", (-.36, -.02, BED + .10)):
        box(paint, 0, 0, -.08, .07, .34, .22, .02); rod(chrome, (-.30, 0, .02), (0, 0, .02), .04, n=8)
    box(hull2, -.44, -.02, BED - .02, .10, .30, .20, .02)

    T = [(0, 0), (.09, 1, "in"), (.13, 1), (.19, 0, "out"), (.32, 0), (.39, .88), (.43, .88), (.48, 0), (.99, 0)]
    swing = lambda t: cycle(t, [(0, PILE), (.18, PILE), (.32, LAID), (.47, LAID), (.60, PILE), (.99, PILE)])
    low = lambda t: .36 * cycle(t, T)
    gripped = lambda t: cycle(t, [(0, 0), (.09, 0), (.125, 1, "in"), (.40, 1), (.43, 0), (.99, 0)])
    sawn = lambda t: cycle(t, [(0, 0), (.46, 0), (.50, .10), (.68, .66), (.71, .66), (.78, 0), (.99, 0)])
    pushed = lambda t: cycle(t, [(0, 0), (.76, 0), (.86, 1, "in"), (.89, 1), (.97, 0), (.99, 0)])

    def stone(side):
        def how(t):
            if t < .11 or t > .885:
                return (0, 0, 0), (0, 0, 0), 0
            a = swing(t) if t < .42 else LAID
            at_ = POST + Vector((math.cos(a), math.sin(a), 0)) * LONG
            at_.z = max(BED, .84 - .04 - low(t) - .42) if t < .42 else BED
            apart = .035 * side * cycle(t, [(0, 0), (.66, 0), (.70, 1, "out"), (.99, 1)])
            at_.x += apart + max(0, -.32 + .72 * pushed(t) - (at_.x - .21 - .035)) * (t > .75)
            return at_, (0, 0, a - LAID), 1
        return how

    moves("batch", 5.0, crane=lambda t: ((0, 0, 0), (0, 0, swing(t)), 1), claw=lambda t: ((0, 0, -low(t)), (0, 0, 0), 1),
          finger_l=lambda t: ((0, 0, 0), (-.55 * (1 - gripped(t)), 0, 0), 1), finger_r=lambda t: ((0, 0, 0), (.55 * (1 - gripped(t)), 0, 0), 1),
          half_l=stone(-1), half_r=stone(1), saw=lambda t: ((0, -sawn(t), 0), (0, 0, 0), 1),
          blade=lambda t: ((0, 0, 0), (-60 * cycle(t, [(0, 0), (.42, 0), (.50, .15, "in"), (.72, .92), (.80, 1, "out"), (.999, 1)]), 0, 0), 1),
          sparks=lambda t: ((0, .42 - sawn(t) - .16, 0), (0, 0, (t * 150 // 2 * 2.4) % 1 - .5), (.6 + .7 * (t * 150 // 2 % 3) / 2) if .53 < t < .69 else 0),
          ram=lambda t: ((.72 * pushed(t), 0, 0), (0, 0, 0), 1),
          hatch=lambda t: ((0, 0, 0), (0, -1.5 * cycle(t, [(0, 0), (.77, 0), (.81, 1), (.90, 1), (.94, 0, "in"), (.99, 0)]), 0), 1))


# --- forestry station -------------------------------------------------------------
# A log rolls from the pile onto the bed, and is pushed through the saw. On the other side come
# boards, which drop onto the stack.

def forestry_station():
    reset(.8)
    bark, wood = mat("bark", (0.060, 0.032, 0.020), .5, skin="carved"), mat("heart", (0.36, 0.19, 0.085), .5, skin="carved")
    box(hull2, 0, 0, 0, 1.84, 1.84, .10, .03)
    for x, y in ((-.86, -.86), (.86, -.86), (.86, .86), (-.86, .86)):
        box(paint, x, y, .02, .14, .14, .14, .02)
    # The bed with its rollers
    Y, Z = -.20, .42
    box(hull, 0, Y, .10, 1.74, .40, Z - .22, .04, top=.95); box(black, 0, Y, Z - .13, 1.70, .32, .05, .01)
    for i in range(13):
        rod(chrome, (-.80 + i * .133, Y - .17, Z - .07), (-.80 + i * .133, Y + .17, Z - .07), .03, n=6)
    # The frame that the saw runs in
    for y in (Y - .27, Y + .27):
        box(paint, 0, y, .10, .16, .10, 1.02, .02); box(hull2, 0, y, 1.10, .22, .14, .08, .02)
    box(hull, 0, Y, 1.12, .26, .66, .16, .03); box(tint, 0, Y, 1.28, .20, .50, .05, .02); cyl(hull2, 0, Y + .16, 1.20, .10, .16, n=10)
    with part("sash", (0, Y, .62), own_space=True):
        for z in (-.24, .32):
            box(tint, 0, 0, z, .10, .46, .08, .02)
        for y in (-.10, 0, .10):
            box(chrome, 0, y, -.20, .05, .014, .54, 0)
            for k in range(6):
                mesh("tooth", [(-.03, y - .008, -.16 + k * .08), (-.03, y + .008, -.16 + k * .08), (-.075, y, -.13 + k * .08), (-.03, y, -.09 + k * .08)], [(0, 1, 2), (0, 2, 3), (1, 3, 2), (0, 3, 1)], chrome)
        rod(chrome, (0, 0, .38), (0, 0, .60), .04, n=8)
    # The shed of the motor at the back right, and the pile at the back left
    box(hull, .44, .56, .10, .80, .56, .54, .05, top=.92); box(tint, .44, .56, .64, .84, .62, .07, .02, top=.86); box(black, .44, .272, .20, .30, .02, .36, .01); box(glow, .20, .268, .34, .12, .02, .14, 0)
    cyl(rust, .72, .70, .66, .08, .42, .07, n=10); cyl(black, .72, .70, 1.07, .06, .012, n=10, bevel=0)
    tube(hose, [(.16, .40, .60), (.06, .24, .90), (.02, Y + .20, 1.16)], [.03] * 3, 7)

    def log(x0, x1, y, z, r):
        rod(bark, (x0, y, z), (x1, y, z), r, n=10); rod(wood, (x0 - .006, y, z), (x1 + .006, y, z), r * .80, n=10)
    for x in (-.80, -.14):
        box(hull2, x, .56, .10, .06, .66, .10, .01); box(hull2, x, .88, .10, .06, .06, .50, .01)
    for y, z in ((.34, .29), (.55, .29), (.76, .29), (.45, .47), (.66, .47)):
        log(-.86, -.08, y, z, .10)
    # The stack that is ready
    for i in range(3):
        for k in range(3):
            box(wood, .44, -.80 + k * .13, .10 + i * .075, .78, .115, .06, .01, (0, 0, .02 * (i - 1)))
    long, R = .78, .125
    with part("log", (0, Y, Z + .09)):
        log(-long, 0, 0, 0, R)
        for q in (-.22, -.55):
            rod(bark, (q, 0, R * .8), (q + .04, 0, R + .06), .03, n=6)
    with part("boards", (0, Y, Z + .09)):
        for y in (-.105, -.035, .035, .105):
            box(wood, long * .5, y, -.10, long, .058, .20, .008)
    with part("pusher", (-.86, Y, Z + .09)):
        box(paint, 0, 0, -.12, .06, .26, .28, .02); rod(chrome, (-.02, 0, .02), (-.05, 0, .02), .05, n=8)
    with part("dust", (.10, Y, Z + .02)):
        RNG.seed(5)
        for i in range(16):
            a, u = RNG.uniform(-1.4, 1.4), RNG.uniform(.2, .8); d = Vector((math.cos(a), math.sin(a), u)).normalized()
            box(wood, *(d * RNG.uniform(.16, .42)), .035, .03, .02, 0, (i, i, i))
    IN, OUT = .26, .72                        # when the saw begins and ends
    cutting = lambda t: max(0.0, min(1.0, (t - IN) / (OUT - IN)))
    came = lambda t: cycle(t, [(0, 0), (.02, 0), (.12, 1, "in"), (.96, 1), (.98, 0)])

    def the_log(t):
        if t < .02 or t >= OUT:
            return (0, 0, 0), (0, 0, 0), 0
        c = came(t); bump = math.sin(math.pi * min(1, c)) * .10
        near = cycle(t, [(0, 0), (.14, 0), (IN, 1), (.99, 1)])
        return (-.08 * (1 - near), .55 * (1 - c), .10 * (1 - c) + bump), (3.2 * (1 - c), 0, 0), (max(.01, 1 - cutting(t)), 1, 1)

    def the_boards(t):
        if t <= IN or t > .955:
            return (0, 0, 0), (0, 0, 0), 0
        a = cycle(t, [(0, 0), (.76, 0), (.82, 1), (.99, 1)]); b = cycle(t, [(0, 0), (.80, 0), (.90, 1, "in"), (.99, 1)])
        return (.05 * a, -.50 * a, .02 * a - .13 * b), (0, 0, 0), (max(.01, cutting(t)), 1, 1)
    saws = lambda t: cycle(t, [(0, 0), (.16, 0), (.24, 1), (.72, 1), (.80, 0), (.99, 0)])
    moves("batch", 5.0, log=the_log, boards=the_boards,
          sash=lambda t: ((0, 0, .15 * saws(t) * math.sin(t * math.tau * 20)), (0, 0, 0), 1),
          pusher=lambda t: ((cycle(t, [(0, 0), (.14, 0), (IN, .06), (OUT, long + .04, ""), (.84, 0), (.99, 0)]) if not IN < t < OUT else .06 + (long - .02) * cutting(t), 0, 0), (0, 0, 0), 1),
          dust=lambda t: ((0, 0, 0), (0, 0, (t * 150 // 2 * 2.4) % 1 - .5), (.7 + .6 * (t * 150 // 2 % 3) / 2) if IN < t < OUT else 0))


# --- market -----------------------------------------------------------------------
# A crate slides onto the scales, coins pour into the other pan until both are even, and the strongbox
# swallows them.

def market():
    reset(.8)
    wood = mat("heart", (0.092, 0.046, 0.024), .4, skin="carved")
    box(hull2, 0, 0, 0, 1.84, 1.84, .10, .03)
    for x, y in ((-.86, -.86), (.86, -.86), (.86, .86), (-.86, .86)):
        box(paint, x, y, .02, .14, .14, .14, .02)
    # The stall at the back, under a striped awning
    box(hull, 0, .62, .10, 1.72, .50, .46, .04); box(pale, 0, .50, .56, 1.76, .70, .06, .02); box(hull2, 0, .84, .56, 1.60, .08, .50, .02)
    for i in range(3):
        box(black, -.55 + i * .55, .365, .18, .42, .02, .28, .01); box(glow, -.55 + i * .55, .36, .24, .30, .02, .10, 0)
    for x in (-.82, .82):
        rod(hull2, (x, .20, .56), (x, .20, 1.02), .03, n=7)
    for i in range(7):
        box(tint if i % 2 == 0 else pale, -.78 + i * .26, .52, 1.10, .26, .74, .045, .01, (.26, 0, 0)); box(tint if i % 2 == 0 else pale, -.78 + i * .26, .165, .93, .26, .03, .11, .01, topy=1)
    RNG.seed(2)
    for i, x in enumerate((-.30, -.02, .24)):
        box(wood, x, .46, .62, .20, .20, .16, .02, (0, 0, .2 * i)) if i != 1 else cyl(chrome, x, .46, .62, .09, .20, n=10)
    # The spout that coins come from
    tube(chrome, [(.60, .62, .90), (.60, .30, 1.00), (.60, .02, .96)], [.09, .085, .10], 9); cyl(black, .60, -.005, .925, .075, .012, n=10, bevel=0, rot=(1.9, 0, 0))
    # The scales
    P = Vector((0, -.12, 1.02)); W = .60
    cyl(hull2, 0, P.y, .10, .22, .10, .18, n=10); cyl(hull, 0, P.y, .20, .07, .80, .055, n=10); ball(gold, 0, P.y, 1.12, .07, seg=10)
    with part("beam", P):
        box(paint, 0, 0, -.045, W * 2 + .10, .09, .09, .02); rod(chrome, (0, -.09, 0), (0, .09, 0), .06, n=8); box(gold, 0, -.055, .03, .03, .02, .20, 0)
        for s in (-1, 1):
            rod(chrome, (s * W, -.07, 0), (s * W, .07, 0), .045, n=7)

    def pan():
        for a in range(3):
            q = a * math.tau / 3 + .5; rod(hull2, (0, 0, 0), (math.cos(q) * .20, math.sin(q) * .20, -.46), .011, n=5)
        cyl(chrome, 0, 0, -.50, .16, .05, .235, n=14); cyl(hull2, 0, 0, -.455, .20, .008, n=14, bevel=0)
    with part("pan_l", P + Vector((-W, 0, 0))):
        pan()
    with part("pan_r", P + Vector((W, 0, 0))):
        pan()
    coin = lambda x, y, z, r=.055: cyl(gold, x, y, z, r, .024, n=8, bevel=0, rot=(.2 * math.sin(x * 90), .2 * math.cos(y * 90), 0))
    with part("coins", (0, 0, -.445), parent="pan_r"):
        for i in range(26):
            a, r = i * 2.4, .155 * math.sqrt(i / 26); coin(math.cos(a) * r, math.sin(a) * r, .11 * (1 - r / .17) + .012 * (i % 3), .055)
        ball(gold, 0, 0, 0, .13, (1.1, 1.1, .75), seg=9)
    with part("goods", (0, 0, -.445), parent="pan_l"):
        box(wood, 0, 0, 0, .25, .25, .22, .02); box(tint, 0, 0, .07, .262, .262, .06, .01)
    with part("rain"):
        for i in range(9):
            coin(.60 + .035 * math.sin(i * 2.1), -.12 + .035 * math.cos(i * 1.7), .56 + i * .045, .045)
    # The strongbox has a mouth, like everything that they love
    B = Vector((.60, -.62, .10))
    box(hull, B.x, B.y, .10, .52, .42, .26, .04); box(paint, B.x, B.y, .20, .54, .44, .05, .01); box(black, B.x, B.y, .355, .42, .32, .012, 0); box(gold, B.x, B.y, .33, .34, .24, .05, .02)
    for i in range(6):
        rod(chrome, (B.x - .20 + i * .08, B.y - .185, .35), (B.x - .20 + i * .08, B.y - .185, .43), .028, .004, n=5)
    with part("lid", (B.x, B.y + .20, .37)):
        box(hull, 0, -.20, 0, .52, .42, .12, .04, top=.86); box(tint, 0, -.20, .115, .30, .22, .03, .01)
        for i in range(5):
            rod(chrome, (-.16 + i * .08, -.385, .01), (-.16 + i * .08, -.385, -.07), .028, .004, n=5)
        for s in (-1, 1):
            ball(glow, s * .15, -.40, .08, .035, seg=8)
    # What was sold goes down a chute at the left
    box(hull, -.60, -.64, .10, .50, .40, .14, .03); box(black, -.60, -.64, .235, .38, .28, .012, 0)
    for i in range(5):
        box(paint if i % 2 == 0 else black, -.80 + i * .10, -.85, .16, .10, .012, .07, 0)

    heavy = lambda t: cycle(t, [(0, 0), (.13, 0), (.19, 1, "in"), (.23, .8), (.27, 1), (.30, 1), (.56, 0), (.99, 0)])      # how far down the left one is
    tilt = lambda t: .34 * heavy(t)
    drop = lambda t: math.sin(tilt(t)) * W; inward = lambda t: (1 - math.cos(tilt(t))) * W
    tip_r = lambda t: cycle(t, [(0, 0), (.62, 0), (.68, 1), (.76, 1), (.84, 0), (.99, 0)])
    tip_l = lambda t: cycle(t, [(0, 0), (.80, 0), (.86, 1), (.92, 1), (.98, 0)])

    def goods(t):
        on = cycle(t, [(0, 0), (.04, 0), (.15, 1, "in"), (.99, 1)]); off = cycle(t, [(0, 0), (.85, 0), (.93, 1, "in"), (.99, 1)])
        return (0, .56 * (1 - on) - .34 * off, .10 * (1 - on) - .10 * off), (0, 0, 0), 0 if t < .03 or t > .93 else 1

    def coins(t):
        off = cycle(t, [(0, 0), (.66, 0), (.74, 1, "in"), (.99, 1)]); size = cycle(t, [(0, 0), (.30, 0), (.56, 1), (.99, 1)])
        return (0, -.34 * off, -.12 * off), (0, 0, 0), 0 if t < .30 or t > .74 else size
    moves("run", 6.0, beam=lambda t: ((0, 0, 0), (0, -tilt(t), 0), 1), goods=goods, coins=coins,
          pan_l=lambda t: ((inward(t), -.10 * tip_l(t), -drop(t)), (-.75 * tip_l(t), 0, 0), 1), pan_r=lambda t: ((-inward(t), -.10 * tip_r(t), drop(t)), (-.75 * tip_r(t), 0, 0), 1),
          rain=lambda t: ((0, 0, .03 - .09 * (t * 60 % 1)), (0, 0, 0), 1 if .28 < t < .56 else 0),
          lid=lambda t: ((0, 0, 0), (-1.25 * cycle(t, [(0, 0), (.58, 0), (.65, 1, "out"), (.76, 1), (.79, 0, "in"), (.83, 0), (.86, .25), (.88, 0, "in"), (.99, 0)]), 0, 0), 1))


# --- habitat ----------------------------------------------------------------------
# A bridge rolls over the beds and waters them, and everything shoots up. On its way back it cuts all of
# it down, and the house gulps it.

def habitat():
    reset(.8)
    leaf, soil = mat("leaf_tip", (0.16, 0.62, 0.20), .8, skin="wool"), mat("grit", (0.10, 0.06, 0.04), .9, skin="clay")
    fruit = mat("fruit", (1.0, .30, .12), .4, skin="wet")
    box(hull2, 0, 0, 0, 1.84, 1.84, .10, .03)
    for x, y in ((-.86, -.86), (.86, -.86), (.86, .86), (-.86, .86)):
        box(paint, x, y, .02, .14, .14, .14, .02)
    # The house: a pressed drum on its side, with ribs and a round door
    box(hull, -.48, 0, .10, .80, 1.56, .22, .04)
    o = cyl(pale, -.48, .74, .40, .40, 1.48, n=16, bevel=.03, rot=(math.pi / 2, 0, 0))
    for y in (-.62, -.22, .22, .62):
        cyl(tint, -.48, y + .04, .40, .425, .08, n=16, bevel=.01, rot=(math.pi / 2, 0, 0))
    for y in (-.42, 0, .42):
        box(black, -.30, y, .70, .22, .22, .04, .01, (0, .62, 0)); box(glow, -.295, y, .715, .15, .15, .04, 0, (0, .62, 0)); box(black, -.66, y, .70, .22, .22, .04, .01, (0, -.62, 0)); box(glow, -.665, y, .715, .15, .15, .04, 0, (0, -.62, 0))
    cyl(hull2, -.48, -.74, .40, .30, .05, n=14, rot=(math.pi / 2, 0, 0)); cyl(paint, -.48, -.78, .38, .22, .03, n=14, rot=(math.pi / 2, 0, 0)); cyl(cyan, -.48, -.805, .42, .07, .02, n=10, bevel=0, rot=(math.pi / 2, 0, 0)); box(hull2, -.48, -.86, .06, .34, .16, .08, .02)
    # The tank of what they water with
    for x, y in ((-.66, .56), (-.30, .56), (-.66, .84), (-.30, .84)):
        rod(hull2, (x, y, .60), (x, y, .96), .025, n=6)
    cyl(hull, -.48, .68, .90, .25, .30, n=14); cyl(tint, -.48, .68, 1.0, .262, .08, n=14, bevel=.01); cyl(hull2, -.48, .68, 1.20, .25, .06, .16, n=14); cyl(fluid, -.48, .425, 1.03, .05, .012, n=8, bevel=0, rot=(math.pi / 2, 0, 0))
    # The beds, and the rails on both sides
    X, Y0, Y1 = .44, .56, -.66
    box(hull, X, -.06, .10, .78, 1.52, .16, .03); box(soil, X, -.06, .245, .62, 1.38, .03, 0)
    for s in (-1, 1):
        box(chrome, X + s * .36, -.06, .26, .05, 1.52, .05, .01)
    rows = [Y0 - .14 - i * .245 for i in range(5)]
    for i, y in enumerate(rows):
        with part("row_%d" % (i + 1), (X, y, .27)):
            RNG.seed(i)
            for k in range(4):
                x, h = -.235 + k * .157, RNG.uniform(.24, .32)
                rod(leaf, (x, 0, 0), (x, 0, h), .018, n=5)
                for q in range(4):
                    a = q * 1.57 + k; ball(leaf, x + math.cos(a) * .055, math.sin(a) * .055, h * (.55 + .12 * q), .062, (1, 1, .55), lump=.2, seg=7)
                ball(fruit, x + .02, -.05, h + .02, .045, seg=8)
    # The funnel at the back, and the hose to the house
    box(hull, X, .80, .10, .60, .22, .30, .03); box(black, X, .78, .39, .50, .16, .012, 0); tube(hose, [(X - .20, .82, .30), (.04, .84, .52), (-.20, .74, .52)], [.06] * 3, 8)
    with part("gulp", (X - .20, .82, .32)):
        ball(fluid, 0, 0, 0, .095, seg=9)
    with part("gantry", (X, Y0, .30)):
        for s in (-1, 1):
            box(paint, s * .36, 0, 0, .09, .20, .42, .02); rod(black, (s * .41, -.05, .02), (s * .41, .05, .02), .03, n=6)
        box(paint, 0, 0, .40, .86, .16, .10, .03); box(tint, 0, 0, .50, .34, .14, .08, .02); box(hull2, 0, 0, .33, .64, .06, .07, .01)
    with part("water", (0, 0, .33), parent="gantry"):
        for i in range(9):
            for k in (-1, 1):
                rod(cyan, (-.28 + i * .07, 0, 0), (-.28 + i * .07 + .01 * k, k * .07, -.30), .011, .004, n=4)
    with part("cutter", (0, 0, .02), parent="gantry"):
        rod(chrome, (-.31, 0, 0), (.31, 0, 0), .035, n=6)
        for i in range(12):
            a = i * 1.05; x = -.29 + i * .053; box(chrome, x, math.cos(a) * .05, math.sin(a) * .05 - .02, .012, .10, .05, 0, (a, 0, 0))
    along = lambda t: cycle(t, [(0, 0), (.04, 0), (.42, 1), (.56, 1), (.88, 0), (.99, 0)])
    wet = lambda t: .05 < t < .42

    def row(i):
        far = (Y0 - rows[i]) / (Y0 - Y1)
        watered = min((k / 300 for k in range(300) if along(k / 300) >= far), default=.4)
        gone = max((k / 300 for k in range(300) if along(k / 300) >= far), default=.6)
        def how(t):
            s = cycle(t, [(0, .18), (watered, .18), (watered + .10, 1.15, "out"), (watered + .13, 1.0), (gone - .012, 1.0), (gone + .012, .18, "in"), (.995, .18)])
            return (0, 0, 0), (0, 0, 0), (.55 + .45 * min(1, s), .55 + .45 * min(1, s), s)
        return how
    hose_way = lambda t: cycle(t, [(0, (0, 0, 0)), (.86, (0, 0, 0)), (.92, (-.20, .02, .22), "in"), (.98, (-.46, -.08, .20), "out"), (.99, (-.46, -.08, .20))])
    moves("run", 9.0, gantry=lambda t: ((0, (Y1 - Y0) * along(t), 0), (0, 0, 0), 1), water=lambda t: ((0, 0, 0), (0, 0, 0), (1, 1, .8 + .2 * (t * 270 // 2 % 2)) if wet(t) else 0),
          cutter=lambda t: ((0, 0, 0), (cycle(t, [(0, 0), (.50, 0), (.90, 60), (.99, 60)]) if t < .985 else 0, 0, 0), 1),
          gulp=lambda t: (hose_way(t), (0, 0, 0), 1 if .87 < t < .98 else 0), **{"row_%d" % (i + 1): row(i) for i in range(5)})


build_all({"stone_cutter": stone_cutter, "forestry_station": forestry_station, "market": market, "habitat": habitat})
