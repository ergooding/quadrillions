"""Buildings that make people, plans and room: the Barracks, the Factory, the Laboratory, the Chapel of
Trajectories, the Masons' Cloister, the Pilgrim's Waystation and the Launch Pad. What each one does
can be seen, as in works.py.
"""
from kit import *

cloud = mat("cloud", (0.62, 0.60, 0.56), .9, edge=1.1, skin="wool")
pinkish = mat("pink", (0.78, 0.52, 0.44), .4)
soaked = mat("soaked", (1.0, 1.0, 1.0), .3, tinted=True, skin="wet")


def pad(w, d):
    box(hull2, 0, 0, 0, w - .16, d - .16, .10, .03)
    for x in (-1, 1):
        for y in (-1, 1):
            box(paint, x * (w / 2 - .14), y * (d / 2 - .14), .02, .14, .14, .14, .02)


def body(m, k=1.0, big=False):
    """Somebody who hangs by the shoulders, from the pivot down."""
    box(m, 0, 0, -.42 * k, (.26 if big else .17) * k, .12 * k, .24 * k, .03, top=1.25); ball(m, 0, -.01, -.12 * k, .085 * k, seg=9)
    for s in (-1, 1):
        w = (.19 if big else .115) * k
        rod(m, (s * w, 0, -.20 * k), (s * (w + .05 * k), -.02, (-.50 if big else -.40) * k), (.055 if big else .032) * k, .03 * k, n=6)
        rod(m, (s * .06 * k, 0, -.40 * k), (s * .07 * k, 0, -.64 * k), .038 * k, .026 * k, n=6)
    if big:
        for x in (-.04, .04):
            ball(glow, x * k, -.085 * k, -.11 * k, .02 * k, seg=6)


FLICKER = lambda t, seconds: t * seconds * 30 // 2


# --- barracks ---------------------------------------------------------------------
# A trolley fetches a recruit from the left, dunks them into the vat, and takes what comes out of it to
# the house on the right.

def barracks():
    reset(.8)
    pad(3, 2)
    Y, TOP, L, R = -.28, 1.52, -1.12, 1.12
    # The long house at the back
    box(plank, 0, .60, .10, 2.70, .56, .66, .05, top=.97)
    rod(carved, (-1.42, .62, 1.16), (1.42, .62, 1.16), .045, n=8)
    for s in (-1, 1):
        canopy([dyed, tarp] * 3 + [dyed], (-1.36, .62, 1.17), (1.36, .62, 1.17), .46, .40, .07, out=(0, s, 0), hem=.10)
        for y in (.40, .82): rod(carved2, (s * 1.30, y, .70), (s * 1.32, .62, 1.16), .035, n=6)
    for i in range(6):
        x = -1.10 + i * .44; box(black, x, .315, .34, .26, .03, .20, .01); box(glow, x, .305, .38, .18, .02, .12, 0)
    for x in (-.88, 0, .88):
        box(paint, x, .32, .10, .06, .06, .68, .01)
    # Where they go in, and where they come out
    for x in (L, R):
        w = .62
        box(plank2, x, Y + .24, .10, w, .10, .70, .02)
        for s in (-1, 1):
            box(plank2, x + s * (w / 2 - .04), Y - .05, .10, .08, .62, .70, .02)
        box(hull2, x, Y - .05, .11, w - .16, .52, .03, 0); box(black, x, Y - .05, .14, w - .16, .52, .012, 0)
        for s in (-1, 1):
            box(carved, x + s * (w / 2 - .04), Y - .05, .80, .12, .68, .06, .015)
        box(carved, x, Y + .25, .80, w + .04, .12, .06, .015)
    box(hull, L, Y - .33, .10, .62, .08, .70, .02); box(pale, L, Y - .34, .80, .66, .12, .06, .015); box(black, L, Y - .378, .30, .34, .012, .30, .01)
    for i in range(3):
        box(pinkish, L - .10 + i * .10, Y - .386, .34 + .05 * (i % 2), .06, .01, .16, 0)
    with part("door_r", (R, Y - .34, .10)):
        box(paint, 0, 0, .02, .46, .05, .66, .015); box(hull2, 0, -.03, .10, .34, .02, .10, .005); box(hull2, 0, -.03, .42, .34, .02, .10, .005)
    box(cyan, R, Y - .375, .815, .44, .012, .035, 0)
    # The vat
    cyl(hull2, 0, Y, .10, .46, .08, n=16); cyl(plank, 0, Y, .16, .42, .42, .45, n=16, bevel=.02); cyl(gold, 0, Y, .24, .447, .05, n=16, bevel=0); cyl(chrome, 0, Y, .54, .475, .06, n=16, bevel=.01); cyl(fluid, 0, Y, .585, .41, .02, n=16, bevel=0)
    for a in (-2.4, -1.57, -.74):
        box(black, math.cos(a) * .43, Y + math.sin(a) * .43, .28, .16, .04, .18, .01, (0, 0, a + 1.57)); box(fluid, math.cos(a) * .445, Y + math.sin(a) * .445, .30, .11, .03, .14, 0, (0, 0, a + 1.57))
    with part("soup", (0, Y, .56)):
        cyl(fluid, 0, 0, -.02, .41, .085, .39, n=16, bevel=.01)
        for x, y, r in ((-.18, .10, .07), (.14, -.16, .09), (.20, .14, .05), (-.08, -.20, .05)):
            ball(fluid, x, y, .055, r, (1, 1, .6), seg=8)
    for s in (-1, 1):
        tube(hose, [(s * .40, Y + .20, .30), (s * .52, Y + .42, .40), (s * .40, .36, .62)], [.05] * 3, 8)
    with part("splash", (0, Y, .60)):
        RNG.seed(4)
        for i in range(12):
            a = i * math.tau / 12; r, z = RNG.uniform(.30, .44), RNG.uniform(.12, .40)
            rod(fluid, (math.cos(a) * .22, math.sin(a) * .22, 0), (math.cos(a) * r, math.sin(a) * r, z), .035, .012, n=5); ball(fluid, math.cos(a) * r * 1.08, math.sin(a) * r * 1.08, z + .05, .035, seg=6)
    # The rail, on posts behind it
    for x in (-1.36, -.62, .62, 1.36):
        box(hull2, x, Y + .36, .10, .08, .08, TOP + .02, .015); box(hull2, x, Y + .18, TOP + .08, .07, .42, .07, .01)
    box(paint, 0, Y, TOP + .08, 2.84, .10, .09, .02); box(chrome, 0, Y, TOP + .05, 2.80, .05, .04, 0)
    with part("trolley", (0, Y, TOP)):
        box(tint, 0, 0, -.06, .30, .20, .13, .03); cyl(hull2, -.09, .11, .08, .05, .03, n=8, rot=(math.pi / 2, 0, 0)); cyl(hull2, .09, .11, .08, .05, .03, n=8, rot=(math.pi / 2, 0, 0))
    with part("cable", (0, 0, -.06), parent="trolley"):
        for x in (-.05, .05):
            rod(black, (x, 0, 0), (x, 0, -1), .014, n=5)
    with part("hook", (0, 0, -.12), parent="trolley"):
        box(chrome, 0, 0, -.05, .28, .09, .07, .015)
        for s in (-1, 1):
            rod(chrome, (s * .12, 0, -.04), (s * .13, 0, -.16), .022, n=5)
    with part("recruit", (0, 0, -.02), parent="hook"):
        body(pinkish, .95)
    with part("convert", (0, 0, -.02), parent="hook"):
        body(soaked, 1.0, True)
    # Out front: a dummy, and the machine that teaches it
    box(hull2, .56, -.80, .10, .30, .22, .08, .02)
    with part("dummy", (.56, -.80, .18)):
        rod(rust, (0, 0, 0), (0, 0, .34), .035, n=7); box(pale, 0, 0, .14, .17, .13, .20, .03); ball(pale, 0, 0, .42, .075, seg=8); rod(rust, (-.16, 0, .27), (.16, 0, .27), .025, n=6)
    cyl(hull, -.10, -.82, .10, .11, .20, .09, n=10)
    with part("mace", (-.10, -.82, .32)):
        ball(tint, 0, 0, 0, .09, seg=9); rod(chrome, (0, 0, 0), (.50, 0, 0), .035, n=7); ball(hull2, .55, 0, 0, .095, seg=9)
        for a in range(5):
            q = a * math.tau / 5; rod(chrome, (.55, math.cos(q) * .07, math.sin(q) * .07), (.57, math.cos(q) * .15, math.sin(q) * .15), .03, .004, n=5)
    where = lambda t: cycle(t, [(0, L), (.10, L), (.24, 0), (.64, 0), (.76, R), (.86, R), (.99, L)])
    deep = lambda t: cycle(t, [(0, .62), (.04, .62), (.12, 0), (.26, 0), (.32, .76, "in"), (.44, .76), (.46, .66), (.48, .76), (.54, .76), (.60, 0), (.76, 0), (.84, .62), (.87, .62), (.93, 0), (.95, 0), (.995, .62)])
    # The trolley comes back empty, over the vat, and goes down again at the left.
    there = lambda t: ((where(t), 0, 0), (0, 0, 0), 1)
    wild = lambda t: .32 < t < .54
    moves("train", 6.0, trolley=there, hook=lambda t: ((0, 0, -deep(t)), (0, 0, .5 * math.sin(t * 60) * (.33 < t < .53)), 1), cable=lambda t: ((0, 0, 0), (0, 0, 0), (1, 1, .08 + deep(t))),
          recruit=lambda t: ((0, 0, 0), (.25 * math.sin(t * 90) * (.08 < t < .30), 0, 0), 1 if t < .42 else 0), convert=lambda t: ((0, 0, 0), (0, 0, 0), 1 if .42 <= t < .87 else 0),
          soup=lambda t: ((0, 0, .03 * math.sin(t * 150) if wild(t) else 0), (0, 0, .4 * math.sin(t * 40) if wild(t) else 0), 1),
          splash=lambda t: ((0, 0, -.10), (0, 0, FLICKER(t, 6) * .9), cycle(t, [(0, 0), (.305, 0), (.34, 1.2, "out"), (.40, .5), (.45, .9), (.52, .4), (.58, 0), (.99, 0)])))
    moves("done", 2.4, door_r=lambda t: ((0, 0, -.60 * cycle(t, [(0, 0), (.12, 1, "out"), (.74, 1), (.88, 0, "in"), (.99, 0)])), (0, 0, 0), 1))
    hit = lambda t: cycle(t * 2 % 1, [(0, 0), (.10, -.25), (.44, -.25), (.54, 1, "in"), (.60, 1), (.90, 0)])
    moves("research", 3.0, mace=lambda t: ((0, 0, 0), (0, -1.9 * (1 - max(0, hit(t))) * (hit(t) != 0) - .3 * (hit(t) < 0), 0), 1),
          dummy=lambda t: ((0, 0, 0), (0, cycle(t * 2 % 1, [(0, 0), (.53, 0), (.58, .75, "out"), (.70, -.30), (.80, .12), (.90, 0)]), 0), 1))


# --- factory ----------------------------------------------------------------------
# A chassis rolls out of the hall, a hoist drops somebody onto it, two arms weld them together, and it
# leaves by the gate.

def factory():
    reset(.8)
    pad(3, 3)
    BED, W = .26, .26                        # how high the line is, and where the work is done
    # The line, and rails
    box(hull, 0, 0, .10, .96, 2.60, .07, .02); box(black, 0, 0, .165, .66, 2.58, .012, 0)
    for x in (-.36, .36):
        box(chrome, x, 0, .165, .05, 2.60, .04, 0)
    for i in range(9):
        for x in (-.445, .445):
            box(paint if i % 2 == 0 else black, x, -1.12 + i * .28, .168, .06, .26, .012, 0)
    # The hall at the back
    box(hull, 0, 1.06, .10, 2.66, .62, 1.10, .05, top=.97); box(tint, 0, 1.06, 1.20, 2.70, .68, .12, .03, top=.95, topy=.72); box(black, 0, .738, .17, .90, .03, .78, .02); box(paint, 0, .73, .95, 1.02, .05, .08, .01)
    for i in range(4):
        x = (-1.12, -.72, .72, 1.12)[i]; box(black, x, .74, .62, .26, .03, .26, .01); box(glow, x, .73, .66, .18, .02, .18, 0)
    for x in (-1.0, -.62, 1.0):
        cyl(rust, x, 1.12, 1.28, .11, .44, .09, n=10); cyl(hull2, x, 1.12, 1.70, .12, .06, n=10); cyl(black, x, 1.12, 1.755, .08, .012, n=10, bevel=0)
    # The gate at the front
    for s in (-1, 1):
        box(hull, s * .60, -1.16, .10, .22, .44, .80, .04); box(cyan, s * .60, -1.388, .30, .05, .012, .50, 0)
    box(hull, 0, -1.16, .84, 1.42, .44, .16, .04); box(tint, 0, -1.16, 1.00, 1.30, .34, .05, .02)
    for i in range(7):
        box(paint if i % 2 == 0 else black, -.48 + i * .16, -1.385, .88, .16, .012, .08, 0)
    with part("gate", (0, -1.34, .18)):
        box(hull2, 0, 0, 0, .98, .05, .66, .01)
        for i in range(4):
            box(paint, 0, -.03, .08 + i * .16, .90, .02, .06, .005)
    # The hoist: a rail across, with whoever waits at the left
    for x in (-1.26, 1.26):
        box(hull2, x, W, .10, .14, .14, 1.52, .02)
    box(paint, 0, W, 1.60, 2.68, .13, .12, .02)
    box(hull, -.94, W, .10, .52, .60, .12, .03); box(black, -.94, W, .215, .40, .46, .012, 0)
    with part("hoist", (-.94, W, 1.58)):
        box(tint, 0, 0, -.06, .34, .24, .14, .03)
    with part("rope", (0, 0, -.06), parent="hoist"):
        for x in (-.07, .07):
            rod(black, (x, 0, 0), (x, 0, -1), .016, n=5)
    with part("grab", (0, 0, -.10), parent="hoist"):
        box(chrome, 0, 0, -.06, .30, .12, .08, .02)
        for s in (-1, 1):
            rod(chrome, (s * .14, 0, -.03), (s * .15, 0, -.18), .026, n=5)

    def rider():
        ball(soaked, 0, 0, .16, .20, (1.1, .85, .9), lump=.12, seg=11); ball(soaked, 0, -.05, .38, .12, seg=10); box(hull2, 0, .12, .14, .22, .14, .22, .02); ball(fluid, 0, .20, .25, .07, seg=8)
        for s in (-1, 1):
            ball(soaked, s * .22, -.02, .26, .10, seg=8); rod(soaked, (s * .23, -.02, .24), (s * .28, -.16, .04), .06, .05, n=7); box(chrome, s * .28, -.20, -.02, .11, .12, .09, .02); ball(glow, s * .045, -.155, .40, .025, seg=6)
    with part("rider", (-.94, W, .24)):
        rider()
    with part("wagon", (0, W, BED - .06)):
        box(hull2, 0, 0, .10, .50, .74, .12, .03); box(chrome, 0, -.30, .20, .40, .10, .06, .01); box(tint, 0, 0, .21, .36, .36, .03, .01)
        for x in (-.31, .31):
            for y in (-.24, .24):
                cyl(black, x + .05, y, .12, .13, .10, n=12, rot=(0, -math.pi / 2, 0)); cyl(paint, x + (.055 if x > 0 else -.055), y, .12, .06, .012, n=8, bevel=0, rot=(0, math.pi / 2, 0))
    # The arms that weld
    for s, name in ((-1, "l"), (1, "r")):
        cyl(hull2, s * .72, W - .44, .10, .17, .16, .14, n=10)
        with part("arm_" + name, (s * .72, W - .44, .28)):
            cyl(tint, 0, 0, -.04, .13, .12, n=10); rod(paint, (0, 0, .04), (s * .06, .02, .46), .06, .05, n=8); rod(hull2, (s * .06, -.07, .46), (s * .06, .09, .46), .075, n=8)
            rod(paint, (s * .06, .02, .46), (-s * .26, .30, .34), .05, .035, n=8); rod(chrome, (-s * .26, .30, .34), (-s * .36, .39, .29), .02, .006, n=6)
    with part("sparks", (0, W - .05, .46)):
        RNG.seed(3)
        for s in (-1, 1):
            for i in range(9):
                a, u = RNG.uniform(-1.3, 1.3), RNG.uniform(.1, .9); d = Vector((s * math.cos(a), math.sin(a), u)).normalized()
                rod(amber, Vector((s * .28, 0, 0)) + d * .05, Vector((s * .28, 0, 0)) + d * RNG.uniform(.22, .44), .016, .002, n=4)
    # A forge hammer, front left, for better parts
    box(hull2, -1.08, -.98, .10, .46, .50, .10, .02); box(hull, -1.08, -.78, .20, .30, .12, .76, .02); box(hull, -1.08, -.92, .90, .30, .38, .14, .03); box(hull2, -1.08, -1.02, .20, .22, .22, .12, .02)
    with part("hammer", (-1.08, -1.02, .74)):
        box(paint, 0, 0, -.06, .20, .20, .16, .02); rod(chrome, (0, 0, .08), (0, 0, .34), .04, n=8)
    with part("lump", (-1.08, -1.02, .32)):
        box(amber, 0, 0, 0, .15, .13, .09, .02)
    with part("bits", (-1.08, -1.02, .36)):
        for i in range(10):
            a = i * .63; d = Vector((math.cos(a), math.sin(a), .35 + .2 * (i % 3))).normalized(); rod(amber, d * .08, d * (.24 + .05 * (i % 4)), .015, .002, n=4)
    # Spare wheels and crates
    for i in range(3):
        cyl(black, 1.10, -.88, .10 + i * .10, .17, .095, n=12); cyl(paint, 1.10, -.88, .19 + i * .10, .07, .012, n=8, bevel=0)
    box(pale, 1.10, -.42, .10, .30, .30, .26, .03); box(paint, 1.10, -.42, .20, .31, .31, .05, .01)
    X0 = .94
    line = lambda t: cycle(t, [(0, 1.0), (.03, 1.0), (.17, 0, "out"), (.66, 0), (.84, -1.42, "in"), (.99, -1.42)])
    side = lambda t: cycle(t, [(0, 0), (.18, 0), (.30, X0), (.46, X0), (.60, 0), (.99, 0)])
    low = lambda t: cycle(t, [(0, .72), (.05, .72), (.08, .72), (.17, .10), (.30, .10), (.37, .56, "in"), (.41, .56), (.47, .10), (.62, .10), (.90, .72), (.99, .72)])

    def riding(t):
        if t >= .845:
            return (0, 0, 0), (0, 0, 0), 0 if t < .90 else cycle(t, [(0, 1), (.90, 0), (.97, 1, "out")])
        # It hangs from the grab until it sits, and rolls out with the wagon.
        return (side(t) if t < .40 else X0, line(t) if t > .5 else 0, max(0, .72 - low(t)) if t < .40 else .16), (.25 * math.sin(t * 90) * (.17 < t < .30), 0, 0), 1
    reach = lambda t: cycle(t, [(0, 0), (.44, 0), (.49, 1, "out"), (.62, 1), (.67, 0), (.99, 0)])
    welds = lambda t: .50 < t < .61
    moves("train", 7.0, wagon=lambda t: ((0, line(t), 0), (0, 0, 0), 0 if t < .03 or t > .845 else 1), hoist=lambda t: ((side(t), 0, 0), (0, 0, 0), 1), grab=lambda t: ((0, 0, -low(t)), (0, 0, 0), 1), rope=lambda t: ((0, 0, 0), (0, 0, 0), (1, 1, .06 + low(t))),
          rider=riding, arm_l=lambda t: ((0, 0, 0), (0, 0, .95 * (1 - reach(t)) + .06 * math.sin(t * 200) * welds(t)), 1), arm_r=lambda t: ((0, 0, 0), (0, 0, -.95 * (1 - reach(t)) + .06 * math.sin(t * 190) * welds(t)), 1),
          sparks=lambda t: ((0, 0, 0), (0, 0, 0), (.7 + .6 * (FLICKER(t, 7) % 3) / 2, .7 + .5 * (FLICKER(t, 7) % 2), 1) if welds(t) else 0),
          gate=lambda t: ((0, 0, .62 * cycle(t, [(0, 0), (.62, 0), (.68, 1), (.99, 1)]) * (t < .86)), (0, 0, 0), (1, 1, 1 - .9 * cycle(t, [(0, 0), (.62, 0), (.68, 1), (.86, 1), (.93, 0, "in"), (.99, 0)]))))
    up = lambda t: cycle(t, [(0, 0), (.12, 1, "out"), (.74, 1), (.88, 0, "in"), (.99, 0)])
    moves("done", 2.4, gate=lambda t: ((0, 0, .62 * up(t)), (0, 0, 0), (1, 1, 1 - .9 * up(t))))
    blow = lambda t: cycle(t * 3 % 1, [(0, 0), (.30, .10), (.42, -.27, "in"), (.52, -.27), (.90, 0)])
    moves("research", 3.6, hammer=lambda t: ((0, 0, blow(t)), (0, 0, 0), 1), lump=lambda t: ((0, 0, 0), (0, 0, t * 3 // 1 * .5), (1 + .5 * t, 1 + .5 * t, 1 - .5 * t)),
          bits=lambda t: ((0, 0, 0), (0, 0, FLICKER(t, 3.6)), 1.2 if .42 < t * 3 % 1 < .54 else 0))


# --- laboratory -------------------------------------------------------------------
# A needle fills a specimen, two coils charge, and lightning finds out whether that was a good idea.

def laboratory():
    reset(.8)
    pad(2, 2)
    # The block at the back, with screens and jars
    box(hull, 0, .62, .10, 1.72, .48, .86, .05, top=.96); box(tint, 0, .62, .96, 1.70, .50, .08, .02, top=.94); box(hull2, 0, .62, 1.04, 1.30, .30, .08, .02)
    for i, x in enumerate((-.56, 0, .56)):
        box(black, x, .372, .52, .44, .03, .30, .01); box(cyan, x, .36, .56, .36, .02, .20, 0)
        for k in range(4):
            box(black, x - .12 + k * .08, .348, .57, .045, .012, .04 + .035 * ((k * 3 + i) % 4), 0)
    box(pale, 0, .30, .10, 1.60, .20, .26, .02)
    for i in range(5):
        x = -.64 + i * .32; cyl(fluid if i % 2 else cyan, x, .28, .37, .055, .13, n=9, bevel=0); cyl(hull2, x, .28, .50, .06, .03, n=9)
    # The table
    T, S = .44, Vector((0, -.22, .52))
    cyl(hull2, 0, S.y, .10, .26, .06, n=12); cyl(hull, 0, S.y, .16, .10, .22, n=10); cyl(chrome, 0, S.y, T - .06, .34, .07, .36, n=16); cyl(hull2, 0, S.y, T + .01, .30, .012, n=16, bevel=0)
    for a in range(4):
        q = a * math.tau / 4 + .78; box(paint, math.cos(q) * .33, S.y + math.sin(q) * .33, T - .05, .08, .08, .10, .01, (0, 0, q))
    with part("specimen", (0, S.y, T + .02)):
        ball(slime, 0, 0, .12, .16, (1.15, 1.05, .85), lump=.35, seg=13)
        for i in range(6):
            a = i * 1.05 + .3; tube(slime, [(math.cos(a) * .10, math.sin(a) * .10, .08), (math.cos(a) * .19, math.sin(a) * .19, .10), (math.cos(a + .3) * .26, math.sin(a + .3) * .26, .02)], [.045, .032, .012], 6)
        ball(pale, 0, -.10, .18, .075, seg=10); ball(red, 0, -.155, .19, .036, seg=8)
    # The coils
    for s, name in ((-1, "l"), (1, "r")):
        x = s * .68
        cyl(hull2, x, S.y, .10, .20, .12, .17, n=12); cyl(hull, x, S.y, .20, .075, .86, n=9)
        for i in range(8):
            cyl(rust, x, S.y, .28 + i * .09, .115, .045, n=12, bevel=.01)
        ball(chrome, x, S.y, 1.16, .15, (1, 1, .82), seg=14); cyl(tint, x, S.y, 1.02, .13, .05, n=12)
        with part("charge_" + name, (x, S.y, .26)):
            cyl(cyan, 0, 0, 0, .165, .07, n=12, bevel=.01)
    for s in (-1, 1):
        tube(hose, [(s * .68, S.y + .18, .16), (s * .70, .16, .16), (s * .60, .34, .30)], [.035] * 3, 7)
    # The needle hangs from an arm that comes over the roof
    box(hull2, 0, .62, 1.10, .20, .26, .26, .03); box(paint, 0, .22, 1.34, .16, 1.02, .11, .02, topy=.95); box(hull2, 0, S.y, 1.26, .20, .20, .10, .02)
    with part("needle", (0, S.y, 1.24)):
        cyl(hull, 0, 0, -.32, .085, .34, n=12); cyl(fluid, 0, 0, -.28, .090, .20, n=12, bevel=0); cyl(hull2, 0, 0, -.36, .06, .05, n=10); rod(chrome, (0, 0, -.36), (0, 0, -.60), .018, .004, n=6); rod(chrome, (0, 0, 0), (0, 0, .34), .035, n=8)
    RNG.seed(7)

    def bolt(m, a, b, r):
        a, b = Vector(a), Vector(b); P = [a.lerp(b, i / 6) + Vector([RNG.uniform(-1, 1) * .075 * (0 < i < 6) for _ in range(3)]) for i in range(7)]
        for p, q in zip(P, P[1:]):
            rod(m, p, q, r, n=5)
    for i in range(2):
        with part("flash_%d" % (i + 1), (0, S.y, T + .18)):
            for s in (-1, 1):
                bolt(cyan, (s * .60, 0, .56), (s * .08, 0, .02), .026); bolt(cyan, (s * .60, .03, .54), (s * .06, -.05, .06), .013)
            ball(cyan, 0, 0, .0, .07, seg=7)
    fires = lambda t: .58 < t < .64 or .69 < t < .78
    climb = lambda t: cycle(t, [(0, 0), (.36, 0), (.56, 1, "in"), (.80, 1), (.81, 0), (.99, 0)])
    deep = lambda t: cycle(t, [(0, 0), (.06, 0), (.13, .30, "in"), (.30, .30), (.36, 0), (.99, 0)])
    fat = lambda t: cycle(t, [(0, 1), (.12, 1), (.14, .85, "in"), (.30, 1.35), (.56, 1.35), (.60, 1.7, "in"), (.67, 1.3), (.72, 1.75, "in"), (.80, 1.5), (.88, .8), (.95, 1)])
    shake = lambda t: math.sin(t * 260) * (.35 if fires(t) else 0)
    charge = lambda t: ((0, 0, .72 * climb(t)), (0, 0, 0), 0 if t < .36 or t > .80 else 1 + .15 * (FLICKER(t, 6) % 2))
    moves("research", 6.0, needle=lambda t: ((0, 0, -deep(t)), (0, 0, 0), 1), specimen=lambda t: ((0, 0, .05 * abs(shake(t))), (shake(t) * .6, shake(t), shake(t)), (fat(t), fat(t), fat(t) * (1 + .4 * abs(shake(t))))),
          charge_l=charge, charge_r=charge, flash_1=lambda t: ((0, 0, 0), (0, 0, 0), 1 if fires(t) and FLICKER(t, 6) % 2 == 0 else 0), flash_2=lambda t: ((0, 0, 0), (math.pi * 2, 0, 0), 1 if fires(t) and FLICKER(t, 6) % 2 else 0))


# --- chapel of trajectories -------------------------------------------------------
# The gun on the left lobs a shell over the altar at the target on the right, which takes it with a
# shudder and turns around. The rings above the nave work out why.

def trajectory_chapel():
    reset(.8)
    pad(2, 2)
    # The nave at the back, with a steep roof and tall windows
    box(hull, 0, .58, .10, 1.72, .54, .62, .04, top=.98)
    for s in (-1, 1):
        box(tint, 0, .58 + s * .155, .82, 1.80, .46, .07, .02, (-s * .80, 0, 0))
    box(hull2, 0, .58, .98, 1.84, .09, .08, .02)
    for i in range(5):
        x = -.68 + i * .34; box(black, x, .300, .20, .17, .03, .36, .01); box(cyan, x, .288, .24, .10, .02, .28, 0, topy=1, top=.55)
    for x in (-.85, -.51, -.17, .17, .51, .85):
        box(pale, x, .285, .10, .07, .09, .56, .01, top=.8)
    # The spire, with the rings
    cyl(hull2, 0, .58, .98, .16, .16, .10, n=8); rod(chrome, (0, .58, 1.10), (0, .58, 1.62), .03, n=8)
    with part("orbit_1", (0, .58, 1.40)):
        for i in range(16):
            a, b = i * math.tau / 16, (i + 1) * math.tau / 16; rod(paint, (math.cos(a) * .34, math.sin(a) * .34, .10 * math.sin(a)), (math.cos(b) * .34, math.sin(b) * .34, .10 * math.sin(b)), .022, n=5)
        ball(red, .34, 0, 0, .06, seg=9)
    with part("orbit_2", (0, .58, 1.40)):
        for i in range(12):
            a, b = i * math.tau / 12, (i + 1) * math.tau / 12; rod(chrome, (math.cos(a) * .21, math.sin(a) * .21, -.12 * math.cos(a)), (math.cos(b) * .21, math.sin(b) * .21, -.12 * math.cos(b)), .018, n=5)
        ball(cyan, .21, 0, -.12, .045, seg=8)
    ball(glow, 0, .58, 1.40, .075, seg=10)
    # The altar with rows of shells, each in its own place
    box(hull2, 0, -.20, .10, .60, .34, .16, .02); box(pale, 0, -.20, .26, .66, .40, .04, .01)
    for i in range(6):
        for k in range(2):
            x, y, big = -.24 + i * .096, -.28 + k * .16, 1 + .10 * i
            cyl(paint, x, y, .30, .030, .07 * big, n=8, bevel=0); cyl(chrome, x, y, .30 + .07 * big, .030, .06 * big, .004, n=8, bevel=0)
    # The gun
    GX, TX, Y = -.66, .68, -.36
    cyl(hull2, GX, Y, .10, .24, .10, n=12); cyl(hull, GX, Y, .20, .13, .14, n=10); cyl(paint, GX, Y, .19, .20, .03, n=12, bevel=0)
    TILT = Vector((.62, 0, .78)).normalized()
    with part("gun", (GX, Y, .42)):
        ball(hull, 0, 0, 0, .16, seg=12)
        rod(hull2, -TILT * .10, TILT * .34, .105, .085, n=12); rod(chrome, TILT * .30, TILT * .52, .070, n=12); rod(tint, TILT * .47, TILT * .58, .092, n=12); rod(black, TILT * .575, TILT * .585, .062, n=10)
    with part("puff", (GX + TILT.x * .62, Y, .42 + TILT.z * .62)):
        for i in range(7):
            a = i * math.tau / 7; ball(cloud, math.cos(a) * .09, math.sin(a) * .09, .03 * (i % 3), .08, lump=.2, seg=7)
        ball(glow, 0, 0, 0, .07, seg=7)
    # The target
    box(hull2, TX, Y, .10, .16, .30, .12, .02); rod(hull, (TX, Y, .20), (TX, Y, .52), .035, n=8)
    with part("target", (TX, Y, .56)):
        for m, r, d in ((pale, .30, 0), (red, .22, .02), (pale, .14, .04), (red, .065, .06)):
            rod(m, (.03, 0, 0), (-.03 - d, 0, 0), r, n=18)
        rod(hull2, (.03, 0, 0), (.07, 0, 0), .31, n=18)
    START, END = Vector((GX + TILT.x * .55, Y, .42 + TILT.z * .55)), Vector((TX - .10, Y, .56))
    with part("shell", START):
        ball(paint, 0, 0, 0, .062, seg=9); ball(red, .045, 0, 0, .036, seg=7)
    BANG, HIT = .30, .56

    def flies(t):
        k = min(1, max(0, (t - BANG) / (HIT - BANG))); at = START.lerp(END, k) - START
        return ((at.x, 0, at.z + 1.7 * k * (1 - k)), (0, -(1 - 2 * k), 0), 1 if BANG < t < HIT else 0)
    kick = lambda t: cycle(t, [(0, 0), (BANG, 0), (BANG + .02, 1, "out"), (BANG + .20, 0), (.99, 0)])
    aim = lambda t: cycle(t, [(0, 0), (.08, .10), (.16, -.06), (.24, 0), (.99, 0)])
    reel = lambda t: cycle(t, [(0, 0), (HIT, 0), (HIT + .03, .5, "out"), (HIT + .10, -.25), (HIT + .17, .12), (HIT + .24, 0), (.99, 0)])
    turn = lambda t: cycle(t, [(0, 0), (.82, 0), (.96, 1), (.99, 1)]) * math.tau
    moves("research", 5.0, orbit_1=lambda t: ((0, 0, 0), (0, 0, t * math.tau), 1), orbit_2=lambda t: ((0, 0, 0), (0, 0, -t * math.tau * 2), 1),
          gun=lambda t: (tuple(-TILT * .13 * kick(t)), (0, aim(t), 0), 1), shell=flies,
          puff=lambda t: ((0, 0, .25 * max(0, t - BANG)), (0, 0, 0), cycle(t, [(0, 0), (BANG, 0), (BANG + .05, 1.3, "out"), (BANG + .16, 0), (.99, 0)])),
          target=lambda t: ((.06 * reel(t), 0, 0), (0, reel(t), turn(t)), 1))


# --- masons' cloister -------------------------------------------------------------
# A gallery of arches around a yard. The crane over it lifts a stone, holds it to the plumb line, and
# sets it on the wall that is being built, which sinks into the floor when it is right.

def masons_cloister():
    reset(.8)
    pad(2, 2)
    IN = .56   # where the posts stand
    # The gallery: closed at the back, arches at the sides
    box(hull, 0, .74, .10, 1.76, .24, .80, .03, top=.98)
    for i in range(5):
        x = -.64 + i * .32; box(black, x, .612, .24, .19, .02, .38, .01); box(glow, x, .604, .28, .12, .014, .26, 0, top=.6)
    for s in (-1, 1):
        box(hull2, s * .74, .02, .10, .22, 1.22, .12, .02)
        for i in range(4):
            y = -.54 + i * .36; box(pale, s * .66, y, .20, .09, .09, .44, .015); box(pale, s * .66, y, .60, .14, .14, .06, .01)
        box(hull, s * .74, .02, .66, .24, 1.26, .12, .02); box(tint, s * .74, .02, .77, .34, 1.34, .08, .02, (0, s * .22, 0))
        for i in range(3):
            y = -.36 + i * .36
            for k in (-1, 1):
                box(pale, s * .66, y + k * .11, .555, .07, .12, .05, .005, (k * .6, 0, 0))
    box(tint, 0, .74, .90, 1.86, .36, .09, .02); box(hull2, 0, .74, .99, 1.50, .16, .06, .02)
    # Stones that wait at the front, a mallet, and the drawing on its board
    stone = pale
    for x, y, z in ((-.62, -.76, .10), (-.36, -.76, .10), (-.49, -.76, .25)):
        box(stone, x, y, z, .23, .19, .14, .02)
    box(hull2, .56, -.76, .10, .40, .22, .10, .02); box(cyan, .56, -.78, .24, .36, .02, .24, 0, (-.5, 0, 0)); box(black, .56, -.768, .235, .40, .02, .27, .01, (-.5, 0, 0))
    # The wall in the yard, and the floor plate it stands on
    box(hull2, 0, -.10, .10, .92, .56, .03, .01)
    for x in (-.27, .27):
        box(paint, x * 1.55, -.10, .12, .05, .50, .03, .005)
    REST, SET = Vector((0, -.10, 0)), .13
    with part("wall", (0, -.10, SET)):
        for x in (-.20, .20):
            box(stone, x, 0, 0, .38, .28, .15, .02)
        for x in (-.30, 0, .30):
            box(stone, x, 0, .155, .185 if x else .38, .28, .15, .02)
        box(stone, -.20, 0, .31, .38, .28, .15, .02)
    # The crane: a mast behind the yard with a boom, a counterweight, a hook and a stone
    MAST, H = Vector((0, .44, 0)), 1.50
    cyl(hull2, 0, MAST.y, .10, .15, .14, n=10); rod(hull, (0, MAST.y, .10), (0, MAST.y, H), .065, .05, n=10); cyl(chrome, 0, MAST.y, H - .30, .075, .18, n=10)
    REACH = .54
    with part("boom", (0, MAST.y, H)):
        box(paint, 0, -.20, -.05, .11, 1.02, .10, .015); box(hull2, 0, .30, -.26, .28, .24, .26, .03); rod(chrome, (0, 0, .22), (0, -.66, .05), .014, n=6); rod(chrome, (0, 0, .22), (0, .34, .02), .014, n=6); rod(hull, (0, 0, 0), (0, 0, .24), .035, n=8); cyl(chrome, 0, -REACH, -.07, .06, .04, n=10)
    HANG = .40
    with part("load", (0, MAST.y, H)):
        rod(black, (0, -REACH, -.05), (0, -REACH, -HANG), .016, n=5)
        for x in (-.12, .12):
            rod(black, (0, -REACH, -HANG), (x, -REACH, -HANG - .12), .012, n=5)
    with part("stone", (0, MAST.y, H)):
        box(stone, .20, -REACH, -HANG - .27, .38, .28, .15, .02)
    # The plumb line, from an arm of the gallery
    rod(hull, (-.66, -.44, .84), (-.30, -.44, 1.04), .022, n=6)
    with part("plumb", (-.30, -.44, 1.04)):
        rod(black, (0, 0, 0), (0, 0, -.46), .010, n=5); cyl(paint, 0, 0, -.54, .012, .10, .050, n=9, bevel=0); ball(red, 0, 0, -.44, .035, seg=7)
    LOW = -(H - HANG - .27 - SET - .31)
    side = lambda t: cycle(t, [(0, 0), (.04, 0), (.20, 1), (.34, 1), (.50, 0), (.99, 0)]) * -.95
    down = lambda t: cycle(t, [(0, 0), (.20, 0), (.27, .55), (.34, 0), (.52, 0), (.66, 1, "in"), (.72, 1), (.80, 0), (.99, 0)])
    has = lambda t: 1 if .27 < t < .92 else 0
    sinks = lambda t: cycle(t, [(0, 0), (.80, 0), (.90, 1), (.92, 1), (.99, 0)])
    lies = lambda t: down(t) if t < .70 else 1
    moves("research", 7.0, boom=lambda t: ((0, 0, 0), (0, 0, side(t)), 1), load=lambda t: ((0, 0, LOW * down(t)), (0, 0, side(t)), 1),
          stone=lambda t: ((0, 0, LOW * lies(t) - .47 * sinks(t)), (0, 0, side(t) if t < .70 else 0), has(t)),
          wall=lambda t: ((0, 0, -.47 * sinks(t)), (0, 0, 0), 1),
          plumb=lambda t: ((0, 0, 0), (0, math.sin(t * math.tau * 5) * .16 * (1 - t), 0), 1))


# --- pilgrim's waystation ----------------------------------------------------------
# A mast goes up from the bunker, looks to one side and to the other, signals home, and ducks again.

def forward_base():
    reset(.8)
    pad(2, 2)
    box(hull, 0, .06, .10, 1.36, 1.36, .56, .06, top=.84); box(hull2, 0, .06, .64, 1.18, 1.18, .08, .02); box(tint, 0, .06, .70, 1.10, 1.10, .07, .03, top=.94)
    for i in range(4):
        a = i * math.tau / 4 + math.tau / 8; x, y = math.cos(a) * .86, .06 + math.sin(a) * .86
        y = max(-.78, min(.80, y)); x = max(-.80, min(.80, x))
        rod(paint, (x * .66, y * .66, .56), (x, y, .14), .06, n=8); cyl(hull2, x, y, .08, .13, .08, .11, n=8); rod(chrome, (x, y, .04), (x, y, .36), .035, n=6)
    for a, x, y in ((0, 0, -.635), (math.pi / 2, .635, .06), (-math.pi / 2, -.635, .06)):
        if x:
            box(black, x * .97, y, .38, .05, .70, .11, .01); box(glow, x * .985, y, .41, .04, .58, .05, 0)
    box(hull2, 0, -.62, .10, .46, .20, .46, .03); box(black, 0, -.725, .12, .32, .02, .38, .01); box(glow, 0, -.735, .44, .32, .012, .03, 0)
    # Plates in front, that one can hide behind
    for x, y, a in ((-.58, -.80, .12), (.58, -.80, -.12)):
        box(pale, x, y, .10, .46, .10, .28, .02, (0, 0, a), topy=.5); box(paint, x, y - .045, .14, .10, .03, .16, .005, (0, 0, a))
    # Its flag, and what it has with it
    rod(hull2, (-.40, .46, .74), (-.40, .46, 1.50), .025, n=6); mesh("flag", [(-.40, .46, 1.48), (-.02, .50, 1.42), (-.04, .44, 1.24), (-.40, .46, 1.22), (-.39, .47, 1.35)], [(0, 1, 2, 3)], tint).modifiers.new("s", "SOLIDIFY").thickness = .02
    box(pale, .38, .44, .76, .24, .24, .18, .02); box(paint, .38, .44, .82, .25, .25, .04, .01)
    # The hatch and the mast
    cyl(hull2, 0, 0, .76, .25, .06, n=14); cyl(black, 0, 0, .815, .18, .012, n=14, bevel=0)
    with part("mast", (0, 0, .84)):
        rod(chrome, (0, 0, -.70), (0, 0, .06), .055, n=10); cyl(paint, 0, 0, .0, .09, .06, n=10)
    with part("head", (0, 0, .09), parent="mast"):
        box(tint, 0, 0, 0, .30, .26, .20, .04); box(hull2, 0, .16, .03, .22, .10, .14, .02)
        for s in (-1, 1):
            cyl(hull, s * .085, -.12, .10, .075, .12, n=10, rot=(math.pi / 2, 0, 0)); cyl(cyan, s * .085, -.235, .10, .055, .012, n=10, bevel=0, rot=(math.pi / 2, 0, 0))
        cyl(red, 0, .02, .20, .045, .06, .03, n=8, bevel=0)
    for i in range(2):
        with part("signal_%d" % (i + 1), (0, .02, .24), parent="head"):
            tube(amber, [(math.cos(a / 14 * math.tau) * .24, math.sin(a / 14 * math.tau) * .24, 0) for a in range(15)], [.018] * 15, 6)
    up = lambda t: .62 * cycle(t, [(0, 0), (.05, 0), (.15, 1, "out"), (.80, 1), (.88, 0, "in"), (.99, 0)])
    turn = lambda t: cycle(t, [(0, 0), (.17, 0), (.24, 1.15), (.36, 1.15), (.46, -1.15), (.58, -1.15), (.64, 0), (.99, 0)])

    def ring(late):
        def how(t):
            u = (t - .65 - late) / .11
            return (0, 0, .25 * max(0, min(1, u))), (0, 0, 0), 0 if not 0 < u < 1 else (.5 + 2.6 * u, .5 + 2.6 * u, 1)
        return how
    moves("run", 10.0, mast=lambda t: ((0, 0, up(t)), (0, 0, 0), 1), head=lambda t: ((0, 0, 0), (0, 0, turn(t)), 1), signal_1=ring(0), signal_2=ring(.045))


# --- launch pad -------------------------------------------------------------------
# The rocket is gone for as long as a shipment is under way.

def launch_pad():
    reset(.8)
    E = math.pi / 8
    pad(3, 3)
    cyl(hull, 0, 0, .10, 1.40, .14, 1.32, n=8, turn=E, bevel=.03); cyl(hull2, 0, 0, .235, 1.18, .03, n=8, turn=E, bevel=.01); cyl(pale, 0, 0, .26, .82, .03, n=16, bevel=.01); cyl(tint, 0, 0, .28, .66, .02, n=16, bevel=0); cyl(black, 0, 0, .295, .46, .015, n=16, bevel=0)
    for i in range(8):
        a = i * math.tau / 8 + E; x, y, _ = at(1.02, a, 0); box(paint if i % 2 == 0 else black, x, y, .25, .30, .12, .03, .005, (0, 0, a + math.pi / 2)); x, y, _ = at(1.26, a, 0); cyl(cyan if i % 2 else red, x * .98, y * .98, .24, .035, .03, n=7, bevel=0)
    # The tower at the back, with arms that hold the rocket
    for x in (-.16, .16):
        for y in (.92, 1.20):
            rod(paint, (x, y, .20), (x, y, 1.74), .035, n=6)
    for i in range(5):
        z = .34 + i * .32
        for a, b in (((-.16, .92), (.16, .92)), ((-.16, 1.20), (.16, 1.20)), ((-.16, .92), (-.16, 1.20)), ((.16, .92), (.16, 1.20))):
            rod(hull2, (*a, z), (*b, z), .022, n=5)
        if i < 4:
            rod(hull2, (-.16, .92, z), (.16, .92, z + .32), .018, n=5)
    box(hull, 0, 1.06, 1.72, .46, .42, .10, .02); box(tint, 0, 1.06, 1.82, .30, .28, .06, .02); ball(red, 0, 1.06, 1.92, .045, seg=8)
    # Tanks and a crane for the freight
    for x in (-.94, -.62):
        cyl(chrome, x, .98, .20, .15, .52, n=12, bevel=.03); ball(chrome, x, .98, .72, .15, (1, 1, .5), seg=12); cyl(tint, x, .98, .42, .157, .08, n=12, bevel=0)
    tube(hose, [(-.62, .84, .36), (-.42, .60, .30), (-.22, .30, .34)], [.04] * 3, 7)
    box(hull, .84, .96, .20, .50, .40, .30, .03); box(black, .84, .752, .28, .30, .02, .16, .01); box(glow, .84, .745, .31, .22, .012, .10, 0)
    box(pale, .98, -.72, .24, .22, .22, .18, .02, (0, 0, .7)); box(paint, .76, -.94, .24, .18, .18, .15, .02, (0, 0, .8))
    for s, name in ((-1, "l"), (1, "r")):
        with part("clamp_" + name, (s * .14, .90, 1.02)):
            box(paint, s * .10, -.34, -.04, .08, .72, .09, .015); box(hull2, s * .10, -.72, -.07, .13, .16, .15, .02)
            box(paint, s * .10, -.34, -.54, .08, .72, .09, .015); box(hull2, s * .10, -.72, -.57, .13, .16, .15, .02); rod(hull2, (0, 0, -.62), (0, 0, .12), .04, n=7)
    with part("rocket", (0, 0, .30)):
        cyl(pale, 0, 0, .20, .25, .80, n=16, bevel=.01); cyl(tint, 0, 0, .34, .258, .10, n=16, bevel=0); cyl(tint, 0, 0, .98, .25, .16, .19, n=16, bevel=0); cyl(pale, 0, 0, 1.14, .19, .22, .06, n=16, bevel=0); ball(red, 0, 0, 1.36, .06, seg=8); cyl(hull2, 0, 0, .06, .20, .16, .13, n=12)
        cyl(black, 0, -.235, .74, .10, .04, n=12, bevel=0, rot=(math.pi / 2, 0, 0)); cyl(cyan, 0, -.26, .74, .07, .03, n=12, bevel=0, rot=(math.pi / 2, 0, 0))
        for i in range(4):
            a = i * math.tau / 4 + math.pi / 4; c, s = math.cos(a), math.sin(a)
            mesh("fin", [(c * .22 - s * .02, s * .22 + c * .02, .56), (c * .22 - s * .02, s * .22 + c * .02, .16), (c * .46 - s * .02, s * .46 + c * .02, .0), (c * .46 - s * .02, s * .46 + c * .02, .20), (c * .22 + s * .02, s * .22 - c * .02, .56), (c * .22 + s * .02, s * .22 - c * .02, .16), (c * .46 + s * .02, s * .46 - c * .02, .0), (c * .46 + s * .02, s * .46 - c * .02, .20)],
                 [(0, 1, 2, 3), (4, 5, 6, 7), (0, 3, 7, 4), (3, 2, 6, 7), (2, 1, 5, 6), (0, 1, 5, 4)], tint, .01)
        for z in (.30, .66):
            for k in range(8):
                a = k * math.tau / 8; ball(hull2, math.cos(a) * .25, math.sin(a) * .25, z + .30, .015, seg=5)
    with part("flame", (0, 0, .08), parent="rocket"):
        ball(amber, 0, 0, -.18, .17, (1, 1, 1.5), seg=10); rod(amber, (0, 0, -.30), (0, 0, -.95), .15, .01, n=9); ball(glow, 0, 0, -.12, .11, (1, 1, 1.9), seg=9)
    with part("smoke", (0, 0, .34)):
        RNG.seed(6)
        for i in range(15):
            a = i * math.tau / 15; r = RNG.uniform(.42, .72); ball(cloud, math.cos(a) * r, math.sin(a) * r, RNG.uniform(0, .12), RNG.uniform(.13, .23), lump=.25, seg=8)
    HIGH = 40.0
    gone = lambda t: ((0, 0, 0), (0, 0, 0), 0)
    apart = lambda t: cycle(t, [(0, 0), (.03, 0), (.16, 1), (.99, 1)])
    clamp = lambda s, how: lambda t: ((0, 0, 0), (0, 0, s * .85 * how(t)), 1)
    burns = lambda t, seconds: (1 + .15 * (FLICKER(t, seconds) % 2), 1 + .15 * (FLICKER(t, seconds) % 2), 1 + .4 * (FLICKER(t, seconds) % 3) / 2)
    rises = lambda t: HIGH * max(0, (t - .30) / .70) ** 2.6
    moves("launch", 4.5, clamp_l=clamp(-1, apart), clamp_r=clamp(1, apart), flame=lambda t: ((0, 0, 0), (0, 0, 0), burns(t, 4.5) if t > .20 else 0),
          rocket=lambda t: ((.012 * math.sin(t * 400) * (.20 < t < .45), 0, rises(t)), (0, 0, 0), 1 if t < .985 else 0),
          smoke=lambda t: ((0, 0, .30 * max(0, t - .5)), (0, 0, t * .5), cycle(t, [(0, 0), (.20, 0), (.34, 1.1, "out"), (.55, 1.6), (.80, 0), (.99, 0)])))
    moves("away", 1.0, clamp_l=clamp(-1, lambda t: 1), clamp_r=clamp(1, lambda t: 1), flame=gone, smoke=gone, rocket=gone)
    back = lambda t: cycle(t, [(0, 1), (.03, 1), (.80, 0), (.99, 0)])
    moves("land", 4.0, clamp_l=clamp(-1, back), clamp_r=clamp(1, back), flame=lambda t: ((0, 0, 0), (0, 0, 0), burns(t, 4.0) if t < .72 else 0),
          rocket=lambda t: ((0, 0, HIGH * max(0, 1 - t / .70) ** 2.6), (0, 0, 0), 1),
          smoke=lambda t: ((0, 0, 0), (0, 0, t * .5), cycle(t, [(0, 0), (.44, 0), (.66, 1.3, "out"), (.74, 1.4), (.92, 0), (.99, 0)])))


build_all({"barracks": barracks, "factory": factory, "laboratory": laboratory, "trajectory_chapel": trajectory_chapel, "masons_cloister": masons_cloister, "forward_base": forward_base, "launch_pad": launch_pad})
