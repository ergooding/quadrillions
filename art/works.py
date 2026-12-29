"""Buildings that make something. What each one does can be seen: it moves while it works, and stands
still when there is nothing to do.
"""
from kit import *

rock = mat("stone", (0.56, 0.44, 0.31), 0.8)
cut = mat("stone_pale", (0.86, 0.78, 0.62), 0.7)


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
export("stone_cutter")
