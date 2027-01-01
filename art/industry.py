"""The industrial nations: brick, iron, steam and long coats."""
from peoples import *


def infantry(p):
    h, b, d = person(p, cloth2, iron2, cloth, leather, cloth)
    cyl(cloth, 0, .03, .20 + b, .235, .40, .15, n=9, bevel=0, smooth=False)
    with p.on(*p.head):
        ball(iron, h.x, h.y + .015, h.z + .035, .17, (1, 1.1, 1), seg=10, cut=.1); cyl(iron, h.x, h.y - .01, h.z + .05, .225, .03, .18, n=12, bevel=0, smooth=False); box(iron, h.x, h.y + .02, h.z + .17, .03, .24, .06, 0)
        ball(leather, h.x, h.y - .085, h.z - .04, .105, (1, 1, 1), seg=8); cyl(brass, h.x, h.y - .16, h.z - .075, .045, .11, n=8, bevel=0, rot=(math.pi / 2 + .5, 0, 0))
        for s in (-1, 1):
            ring(brass, (s * .068, h.y - .125, h.z + .03), (s * .2, -1, 0), .05, .035, 8); ring(eye, (s * .073, h.y - .155, h.z + .03), (s * .2, -1, 0), .036, .015, 8)
    for s in (-1, 1): box(brass, s * .05, -.165 + d * .5, .66 + b, .025, .02, .025, 0)
    box(leather, 0, .20 + d * .5, .62 + b, .26, .14, .26, 0); rod(linen, (-.16, .22 + d * .5, .92 + b), (.16, .22 + d * .5, .92 + b), .06, n=7)
    return h, b, d


def soldier(p):
    h, b, d = infantry(p)
    c = p.reach((.14, -.16, .86), (.06, -.26, .72 + b), (.04, -.44, .78)); w = p.aim(V((-.22, -.75, .42)), V((0, -1, .05)))
    if p.act is not None:                     # it works the bolt, and takes aim for a while
        low = cycle(p.act, [(0, 0), (.16, 0), (.26, 1), (.50, 1), (.66, 0)]); c = mix((.04, -.34 + .10 * max(0, p.hit), .82 + b), (.06, -.26, .70 + b), low); w = mix((0, -1, .02 + .12 * max(0, p.hit)), (-.25, -.8, .45), low).normalized()
    rod(wood, c - w * .34, c + w * .20, .036, n=6); rod(iron2, c - w * .05, c + w * .46, .02, n=6); spike(iron, c + w * .44, c + w * .78, .026)
    held = V((0, -1, 0)).rotation_difference(w); box(wood, *(c - w * .36 - held @ V((0, 0, .045))), .06, .16, .09, 0, held.to_euler())
    arm(cloth, 1, c - w * p.do(.16, [(0, .16), (.26, .10), (.32, .10), (.38, .34, "in"), (.44, .34), (.50, .10, "in"), (.58, .16)]) + V((0, 0, p.do(0, [(0, 0), (.24, 0), (.30, .06), (.50, .06), (.56, 0)]))), b, d, .058); arm(cloth, -1, c + w * .16, b, d, .058)


def shooter(p):
    h, b, d = infantry(p)
    c = V((.05, -.30 + .06 * max(0, p.hit), .66 + b))
    rod(iron, c + V((0, .02, 0)), c + V((0, -.40, .03)), .075, n=9); rod(iron2, c + V((0, -.40, .03)), c + V((0, -.56, .04)), .03, n=7)
    for y in (-.06, -.20, -.34): rod(brass, c + V((0, y, 0.01)), c + V((0, y - .03, 0.012)), .085, n=9)
    box(iron2, c.x, c.y + .12, c.z - .08, .13, .26, .15, 0); box(brass, c.x + .16, c.y + .10, c.z - .12, .16, .18, .18, 0)
    for i in range(4): rod(brass, c + V((.08 + .02 * i, .03 + i * .03, .05)), c + V((.08 + .02 * i, -.04 + i * .03, .05)), .012, n=5)
    if p.hit > .6: spike(fire, c + V((0, -.56, .04)), c + V((0, -.86, .05)), .09)
    arm(cloth, 1, p.do(c + V((.05, .20, .02)), [(0, c + V((.05, .20, .02))), (.24, c + V((.05, .20, .02))), (.34, V((.26, .22, .56 + b))), (.40, V((.26, .22, .56 + b))), (.50, c + V((.20, .10, .22))), (.55, c + V((.17, .10, .08)), "in"), (.60, c + V((.20, .10, .20))), (.64, c + V((.17, .10, .08)), "in"), (.74, c + V((.05, .20, .02)))]), b, d, .058); arm(cloth, -1, c + V((-.08, -.08, -.02)), b, d, .058)


def leader(p):
    """A steam tank."""
    k = 0 if p.walk is None else p.walk
    for s in (-1, 1):
        pts = [(-1.02, .52), (-.72, .16 - .13), (.70, .03), (1.00, .34), (.78, .74), (-.66, .92)]
        for x, w, m, g in ((s * .50, .30, iron2, 1.0), (s * .50, .34, painted, .82)):
            v = [(x + o * w / 2, y * g, .46 + (z - .46) * g) for o in (-1, 1) for y, z in pts]
            with p.breaks(0 if m is iron2 else .52 if s > 0 else .74): mesh("track", v, [(0, 1, 2, 3, 4, 5), (11, 10, 9, 8, 7, 6)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], m)
        per = []
        for i in range(6): per.append((V((0, *pts[i])), V((0, *pts[(i + 1) % 6]))))
        L = [(q - a).length for a, q in per]; tot = sum(L)
        for i in range(26):                   # its treads
            u = ((i + 2 * k) / 26 * tot) % tot; j = 0
            while u > L[j]: u -= L[j]; j += 1
            a, q = per[j]; e = (q - a).normalized(); c = a + e * u; out = V((0, e.z, -e.y))
            rod(iron, c + out * .02 + V((s * .34, 0, 0)), c + out * .02 + V((s * .66, 0, 0)), .035, n=5)
        for i in range(4): ring(brass, (s * .665, -.48 + i * .33, .46), (s, 0, 0), .075, .03, 8)
        with p.breaks(.30 if s > 0 else .60): ball(painted, s * .66, -.10, .60, .20, (1, 1.2, .9), seg=9); rod(iron2, (s * .74, -.22, .60), (s * .82, -.62 + .08 * p.hit, .60), .045, n=7)
    box(painted, 0, -.02, .34, .72, 1.50, .52, .0, topy=.86)
    with p.breaks(.44):
        box(iron, 0, -.70, .44, .66, .14, .34, 0, (-.2, 0, 0))
        for s in (-1, 1): box(window, s * .17, -.79, .64, .14, .04, .06, 0)
    with p.breaks(-.44): box(hole, 0, -.70, .46, .44, .10, .30, 0); ball(fire, 0, -.72, .60, .09, seg=7); rod(iron2, (-.2, -.77, .56), (.2, -.75, .72), .02, n=4)
    cyl(iron2, 0, -.24, .86, .25, .26, .23, n=8, bevel=0, smooth=False)
    with p.breaks(.84): cyl(painted, 0, -.24, .86, .33, .30, .29, n=10, bevel=0, smooth=False)
    with p.breaks(.66): cyl(iron2, 0, -.24, 1.16, .30, .04, n=10, bevel=0)
    with p.breaks(-.66): head(V((0, -.24, 1.22)))     # the captain
    kk = .12 * max(0, p.hit); rod(iron2, (0, -.50, 1.02), (0, -1.16 + kk, 1.08), .075, n=9); rod(brass, (0, -1.06 + kk, 1.07), (0, -1.20 + kk, 1.084), .10, n=9)
    if p.hit > .7: ball(fire, 0, -1.34, 1.09, .15, (1, 1.5, 1), seg=8)
    rod(iron2, (0, .12, 1.0), (0, .72, 1.0), .17, n=8); rod(fire, (0, .14, 1.02), (0, .70, 1.02), .175, n=8)
    for y, off in ((.10, .58), (.42, .80)):   # the boiler, with the fire in it
        with p.breaks(off): rod(brass, (0, y, 1.02), (0, y + .32, 1.02), .24, n=12); rod(iron2, (0, y + .06, 1.02), (0, y + .11, 1.02), .26, n=12); rod(iron2, (0, y + .24, 1.02), (0, y + .29, 1.02), .26, n=12)
    for s in (-1, 1):
        with p.breaks(.22 if s > 0 else .72): cyl(iron2, s * .17, .60, 1.16, .07, .62, .06, n=8, bevel=0); cyl(iron, s * .17, .60, 1.72, .10, .09, n=8, bevel=0); cyl(fire, s * .17, .60, 1.80, .07, .02, n=8, bevel=0)
    with p.breaks(.12):
        rod(wood, (-.30, .74, .86), (-.30, .74, 1.75), .018, n=5); flag(cloth, -.30, .74, 1.74, -.34, .24)


def hall():
    """A barracks works of brick, with a saw-tooth roof, chimneys and a searchlight."""
    box(stone2, 0, .05, 0, 2.75, 2.55, .08, 0)
    box(brick, .10, .32, .08, 2.10, 1.60, .95, 0)
    for i in range(3):                        # the saw teeth, with windows that glow
        x = -.60 + i * .70; v = []
        for y in (-.48, 1.12): v += [(x - .35, y, 1.03), (x + .35, y, 1.03), (x - .30, y, 1.52)]
        mesh("saw", v, [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], slate)
        box(brick2, x, -.49, 1.0, .72, .06, .06, 0)
        for y in (-.25, .1, .45, .8): box(window, x - .345, y, 1.12, .05, .22, .28, 0)
        for k in (-1, 1): box(window, x + k * .16, -.50, .48, .18, .05, .32, 0); box(linen, x + k * .16, -.505, .44, .22, .06, .04, 0)
    for x in (-.96, -.25, .45, 1.15): box(brick2, x, -.50, .08, .12, .12, 1.0, 0)
    for x, hh in ((.88, 2.45), (.46, 2.10)):
        cyl(brick, x, 1.05, 0, .19, hh, .13, n=10, bevel=0, smooth=False); cyl(brick2, x, 1.05, hh - .14, .17, .14, n=10, bevel=0); cyl(linen, x, 1.05, hh - .36, .155, .10, n=10, bevel=0); cyl(fire, x, 1.05, hh, .10, .02, n=8, bevel=0)
    box(iron, -.25, -.62, .08, .62, .16, .62, 0); box(hole, -.25, -.71, .08, .46, .03, .48, 0); box(painted, -.25, -.72, .60, .60, .04, .16, 0); box(brass, -.25, -.745, .64, .12, .02, .08, 0)
    x, y = -1.12, -.90                        # a watchtower with a light
    for sx in (-1, 1):
        for sy in (-1, 1): rod(iron2, (x + sx * .20, y + sy * .20, 0), (x + sx * .13, y + sy * .13, 1.45), .028, n=5)
    for z in (.35, .85): rod(iron2, (x - .19, y - .19, z), (x + .15, y - .15, z + .45), .018, n=4); rod(iron2, (x + .19, y - .19, z), (x - .15, y - .15, z + .45), .018, n=4)
    box(painted, x, y, 1.42, .44, .44, .26, 0); box(slate, x, y, 1.95, .52, .52, .12, 0, top=.2)
    for s in (-1, 1): rod(iron2, (x + s * .18, y + .18, 1.6), (x + s * .18, y + .18, 1.97), .02, n=4)
    rod(brass, (x, y - .08, 1.82), (x, y - .28, 1.78), .10, .13, n=9); rod(window, (x, y - .27, 1.782), (x, y - .30, 1.775), .115, n=9)
    for a, q in (((1.05, -.85, .08), 0), ((.80, -1.0, .08), .5), ((.95, -.93, .30), .2)): box(wood, *a, .26, .24, .22, 0, (0, 0, q))
    rod(brass, (1.20, .0, .55), (1.20, .95, .55), .17, n=10); rod(iron2, (1.2, .5, .7), (.90, .9, 1.4), .05, n=6)
    for i in range(12): a = -1.30 + i * .235; box(stone2, a if a < -.75 or a > .2 else -1.3, -1.24, 0, .20, .10, .24, 0)


def runner(p):
    h, b, d = person(p, cloth2, leather, cloth, leather, cloth, .12)
    with p.on(*p.head):
        cyl(cloth, h.x, h.y + .015, h.z + .06, .15, .09, .16, n=9, bevel=0, smooth=False); box(leather, h.x, h.y - .16, h.z + .06, .20, .13, .02, 0)
    tube(linen, [h + V((.05, .08, -.12)), h + V((.09, .28, -.08 + .05 * p.sway(0, 2))), h + V((.10, .46, -.14 - .04 * p.sway(0, 2)))], [.045, .04, .015], 5); cyl(linen, 0, h.y + .02, h.z - .17, .11, .07, n=8, bevel=0)
    sling(leather, b, d); box(leather, -.18, .08, .52 + b, .08, .16, .14, 0)
    hand = p.reach((.28, .14, 1.05), (.25, -.16 + .16 * p.sway(), .62 + b), (.10, -.52, .80)); arm(cloth, 1, hand, b, d, .055)
    blade(iron, wood, hand, p.aim((0, -.8, .5), (-.1, -1, .05)), .36, .03)
    hand = V((-.24, -.20 + d * .5 - .16 * p.sway(), .62 + b)); arm(cloth, -1, hand, b, d, .055)


def bomber(p):
    """Carries two bottles of gas on the back."""
    h, b, d = infantry(p)
    for s in (-1, 1): cyl(warn, s * .15, .34 + d * .5, .48 + b, .14, .60, n=9, bevel=0, smooth=False); ball(warn, s * .15, .34 + d * .5, 1.08 + b, .14, seg=9); cyl(brass, s * .15, .34 + d * .5, 1.18 + b, .04, .11, n=7, bevel=0); cyl(black, s * .15, .34 + d * .5, .74 + b, .145, .06, n=9, bevel=0, smooth=False)
    rod(brass, (-.15, .34 + d * .5, 1.27 + b), (.15, .34 + d * .5, 1.27 + b), .025, n=6); ball(fire, 0, .34 + d * .5, 1.36 + b, .075 + .015 * p.sway(0, 3), (1, 1, 1.3), seg=7)
    a = V((.06, -.34 - .10 * max(0, p.hit), .70 + b)); tube(iron2, [(.15, .34, .56 + b), (.36, .10, .50 + b), a + V((.04, .16, -.02))], [.03] * 3, 6)
    rod(iron2, a + V((0, .16, 0)), a + V((0, -.24, .03)), .035, n=7); rod(brass, a + V((0, -.20, .03)), a + V((0, -.30, .035)), .05, n=7); ball(fire, a.x, a.y - .32, a.z + .04, .04, seg=6)
    arm(cloth, 1, a + V((.03, .12, -.02)), b, d, .058); arm(cloth, -1, a + V((-.03, -.06, -.02)), b, d, .058)


def medic(p):
    """In a pale coat, with a green light on the pack."""
    h, b, d = person(p, cloth2, iron2, linen, leather, linen)
    cyl(linen, 0, .03, .18 + b, .235, .42, .15, n=9, bevel=0, smooth=False); sling(cloth, b, d)
    with p.on(*p.head):
        ball(linen, h.x, h.y + .015, h.z + .035, .17, (1, 1.1, 1), seg=10, cut=.1); cyl(linen, h.x, h.y - .01, h.z + .05, .225, .03, .18, n=12, bevel=0, smooth=False); ring(cure, (h.x, h.y - .165, h.z + .13), (0, -1, .3), .05, .03, 8)
    box(leather, 0, .22 + d * .5, .52 + b, .32, .17, .40, 0); ring(linen, (0, .31 + d * .5, .72 + b), (0, 1, 0), .11, .02, 10); ring(cure, (0, .325 + d * .5, .72 + b), (0, 1, 0), .08, .02, 10)
    rod(iron2, (.12, .24, .90 + b), (.12, .24, 1.36 + b), .015, n=5); ball(cure, .12, .24, 1.44 + b, .09, seg=9); cyl(iron2, .12, .24, 1.35 + b, .06, .04, n=7, bevel=0)
    hand = p.reach((-.24, -.26, 1.0), (-.24, -.24 + .06 * p.sway(), .60 + b), (-.08, -.46, .90)); arm(linen, -1, hand, b, d, .055); box(leather, hand.x, hand.y, hand.z - .22, .14, .26, .18, 0); box(linen, hand.x - .072, hand.y, hand.z - .17, .02, .10, .09, 0)
    arm(linen, 1, V((.24, -.18 + d - .06 * p.sway(), .60 + b)), b, d, .055)


def thrower(p):
    """A grenadier behind a breastplate of boiler iron, with a crate of grenades on the back."""
    h, b, d, hand, full, left = hulk(p, cloth2, iron2, cloth, leather, cloth, cloth)
    ball(iron, 0, -.05 + d * .6, .86 + b, .37, (1.02, .95, 1), seg=10, cut=-.4); box(iron2, 0, -.33 + d * .4, .30 + b, .38, .05, .30, 0, top=.85)
    ring(brass, (0, -.385 + d * .6, .92 + b), (0, -1, .1), .10, .04, 12); ring(linen, (0, -.41 + d * .6, .92 + b), (0, -1, .1), .075, .02, 10); rod(warn, (0, -.435 + d * .6, .92 + b), (.05, -.43 + d * .6, .965 + b), .012, n=4)
    for i in range(5): a = (i - 2) * .55; rod(brass, (math.sin(a) * .34, -.05 + d * .6 - math.cos(a) * .32, 1.05 + b), (math.sin(a) * .39, -.05 + d * .6 - math.cos(a) * .37, 1.05 + b), .025, n=4)
    for s in (-1, 1): box(painted, s * .37, d, 1.05 + b, .24, .34, .13, .02, (0, s * .35, 0))
    with p.on(*p.head):
        ball(iron, h.x, h.y + .015, h.z + .035, .17, (1, 1.1, 1), seg=10, cut=.1); cyl(iron, h.x, h.y - .01, h.z + .05, .235, .03, .18, n=12, bevel=0, smooth=False); box(iron, h.x, h.y - .165, h.z - .10, .24, .04, .13, 0)
    box(wood, 0, .42 + d * .5, .56 + b, .52, .26, .34, 0); box(iron2, 0, .42 + d * .5, .68 + b, .54, .28, .05, 0)
    for i in range(4 if full else 3): x, y = -.12 + (i % 2) * .24, .36 + (i // 2) * .13; rod(iron2, (x, y + d * .5, .88 + b), (x, y + d * .5, 1.12 + b), .08, n=6)
    if full:
        w = p.aim(V((.1, -.35, 1)), V((0, -1, .3))); rod(wood2, hand - w * .12, hand + w * .16, .032, n=6); rod(iron2, hand + w * .15, hand + w * .40, .10, n=9); rod(warn, hand + w * .22, hand + w * .28, .105, n=9); ball(fire, *(hand - w * .15), .035 + .01 * p.sway(0, 3), seg=6)
    box(iron, left.x - .06, left.y - .10, left.z - .36, .40, .05, .72, .02, (0, 0, .35)); box(painted, left.x - .068, left.y - .125, left.z - .10, .30, .04, .20, 0, (0, 0, .35))


def heavy(p):
    """A steam walker: a boiler on two legs, with a driver behind glass."""
    b = .03 * p.sway(0, 2); d = -.12 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); foot = V((s * .27, f + .02, .10 + up)); hip = V((s * .25, .04, .84 + b))
        k = bend(hip, foot, .42, .42, (0, 1, .1)); rod(iron2, hip, k, .085, n=7); rod(iron2, k, foot, .08, n=7); ball(brass, *k, .10, seg=8); ball(brass, *hip, .13, seg=9)
        rod(iron, hip.lerp(k, .3) + V((0, -.12, 0)), k.lerp(foot, .6) + V((0, -.08, 0)), .035, n=6)
        box(iron, foot.x, foot.y - .02, foot.z - .10, .28, .46, .10, 0, top=.8)
    box(iron2, 0, .04, .78 + b, .46, .34, .16, 0)
    box(painted, 0, .0 + d * .5, .92 + b, .76, .62, .62, 0, top=.9, topy=.85)
    with p.breaks(.48):
        box(iron, 0, -.30 + d * .5, .96 + b, .62, .08, .22, 0)
        for s in (-1, 1): ring(brass, (s * .22, -.345 + d * .5, 1.07 + b), (0, -1, 0), .045, .03, 7)
    box(eye, 0, -.255 + d * .5, 1.24 + b, .40, .07, .20, 0); rod(iron2, (0, -.30 + d * .5, 1.23 + b), (0, -.29 + d * .5, 1.45 + b), .018, n=4)
    with p.breaks(.38): ball(painted, 0, .02 + d * .5, 1.52 + b, .30, (1.1, .95, .5), seg=11); cyl(brass, 0, .0 + d * .5, 1.64 + b, .12, .05, n=9, bevel=0)
    with p.breaks(-.38): head(V((0, -.02 + d * .5, 1.66 + b)))      # the driver
    rod(brass, (0, .34 + d * .5, .92 + b), (0, .40 + d * .5, 1.56 + b), .22, n=11)
    for z in (1.02, 1.36): cyl(iron2, 0, .36 + d * .5, z + b, .235, .05, n=11, bevel=0, smooth=False)
    for s in (-1, 1):
        with p.breaks(.24 if s > 0 else .62): cyl(iron2, s * .13, .44 + d * .5, 1.50 + b, .06, .42, .05, n=7, bevel=0); cyl(fire, s * .13, .44 + d * .5, 1.91 + b, .045, .02, n=7, bevel=0)
    for s in (-1, 1):
        sh = V((s * .46, .0 + d * .6, 1.34 + b)); ball(iron2, *sh, .10, seg=7)
        with p.breaks(.56 if s > 0 else .78): ball(brass, *sh, .15, seg=9)
        rest = V((s * .56, -.30 + s * .06 * p.sway(), .82 + b + (.20 * p.do(0, None, TAP) if s < 0 else 0))); hand = p.reach((s * .56, .16, 1.05), rest, (s * .26, -.80, .84)) if s > 0 else rest
        k = bend(sh, hand, .36, .36, (s, .7, -.2)); rod(iron2, sh, k, .075, n=7); rod(painted, k, hand, .10, .12, n=8); ball(brass, *k, .09, seg=8)
        if s > 0:                             # a drill
            w = p.aim(V((0, -1, -.25)), V((0, -1, .0))); rod(iron, hand, hand + w * .14, .15, n=9); rod(iron, hand + w * .14, hand + w * .56, .13, .01, n=8)
            for i in range(3): rod(iron2, hand + w * (.18 + i * .11), hand + w * (.22 + i * .11), .135 - i * .032, .125 - i * .032, n=8)
        else:                                 # a claw
            for a in (-1, 0, 1):
                with p.breaks({-1: .70, 0: 0, 1: .84}[a]): tube(iron, [hand, hand + V((a * .13, -.16, .06)), hand + V((a * .05, -.32, 0))], [.05, .045, .015], 5)


def raider(p):
    """A motorcycle with a tank of brass, whose rider lies flat over it with a scarf and a cavalry blade."""
    t = (p.walk or 0) * T * 2 / 6 * 2; b = .018 * p.sway(0, 3) + (.012 * math.sin((p.idle or 0) * T * 4) if p.stands else 0); up = p.do(0, [(0, 0), (.58, 0), (.80, .20), (.93, .22)], [(0, 0), (.95, 0)])
    at = lambda x, y, z: V((x, y, z + b + up * (.50 - y) * .9))
    for y, r in ((-.66, .27), (.56, .27)):
        c = at(0, y, r - b); rod(black, c - V((.055, 0, 0)), c + V((.055, 0, 0)), r, n=16); rod(iron, c - V((.065, 0, 0)), c + V((.065, 0, 0)), r * .62, n=12); rod(brass, c - V((.10, 0, 0)), c + V((.10, 0, 0)), .05, n=7)
        for i in range(6): a = t + i * T / 6; q = V((0, math.cos(a), math.sin(a))); rod(iron2, c + q * .08 - V((.07, 0, 0)), c + q * r * 1.04 - V((.0, 0, 0)), .020, n=4); rod(iron2, c + q * .08 + V((.07, 0, 0)), c + q * r * 1.04, .020, n=4)
        tube(painted, [at(0, y + .30 * math.cos(a), r + .31 * math.sin(a) - b) for a in (.1, .8, 1.57, 2.3, 3.0)], [.045, .07, .075, .07, .045], 6)
    for s in (-1, 1): rod(iron, at(s * .08, -.66, .27), at(s * .07, -.44, .86), .026, n=6); rod(iron2, at(s * .07, .56, .27), at(s * .06, .10, .36), .026, n=6)
    box(iron2, *at(0, .02, .20), .22, .40, .14, .01); rod(iron, at(0, -.06, .34), at(0, -.18, .58), .10, n=9); rod(iron, at(0, .06, .34), at(0, .16, .56), .10, n=9)                # a motor with two cylinders
    for a_, c_ in ((( -.06, .34), (-.18, .58)), ((.06, .34), (.16, .56))):
        for u in (.35, .6, .85): q = at(0, *a_).lerp(at(0, *c_), u); w = (at(0, *c_) - at(0, *a_)).normalized(); rod(brass, q - w * .012, q + w * .012, .125, n=9)
    tube(painted, [at(0, -.40, .74), at(0, -.24, .78), at(0, .02, .72)], [.09, .135, .08], 9); rod(brass, at(0, -.20, .88), at(0, -.20, .94), .045, n=7); box(leather, *at(0, .22, .66), .20, .40, .08, .02)
    tube(brass, [at(.14, -.10, .36), at(.17, .20, .24), at(.18, .80, .30)], [.035, .045, .055], 7); rod(hole, at(.18, .80, .30), at(.18, .815, .302), .045, n=7)
    if p.walk is not None: ball(linen, *at(.18, .92 + .05 * p.sway(0, 2), .34), .07, seg=6); ball(linen, *at(.20, 1.06, .40 + .03 * p.sway(0, 2)), .05, seg=6)
    rod(iron, at(-.26, -.40, .92), at(.26, -.40, .92), .020, n=5); rod(brass, at(0, -.50, .76), at(0, -.60, .75), .09, n=9); rod(window, at(0, -.60, .75), at(0, -.612, .75), .075, n=9)
    o = at(0, .18, .78); h, sh, d = rides(p, o, cloth2, leather, leather, iron2, .24, .36)
    with p.on(*p.head):
        ball(leather, h.x, h.y + .015, h.z + .03, .155, (1, 1.05, 1.05), seg=10, cut=-.05)
        for s in (-1, 1): ring(brass, (s * .065, h.y - .13, h.z + .03), (s * .2, -1, 0), .052, .035, 8); ring(eye, (s * .070, h.y - .16, h.z + .03), (s * .2, -1, 0), .038, .012, 8)
    tube(cloth, [h + V((0, .06, -.14)), h + V((.05, .30, -.08 + .06 * p.sway(0, 2))), h + V((.02, .58, -.06 - .07 * p.sway(0, 2))), h + V((.08, .84, -.10 + .08 * p.sway(0, 2)))], [.07, .065, .055, .02], 6); cyl(cloth, h.x, h.y + .03, h.z - .18, .11, .08, n=8, bevel=0)
    hand = p.reach(o + V((.36, .18, .66)), o + V((.34, -.20, .22)), o + V((.36, -.46, -.06))); holds(leather, 1, sh, hand, .055); sabre(iron, brass, hand, p.aim((.15, -.55, .9), (.38, -1, -.20)), .76, .04)
    holds(leather, -1, sh, at(-.24, -.38, .93), .055)


def pikeman(p):
    """A sapper behind an apron of iron, with a charge at the end of a long pole and more on his back."""
    at = {}
    def both(b, d):
        at["c"], at["w"], rear, front = pike(p, b, d, .44); return front, rear
    h, b, d, hand, full, left = hulk(p, cloth2, iron2, cloth, leather, cloth, cloth, both)
    c, w = at["c"], at["w"]
    for i, z in enumerate((.96, .76, .56, .36)): box(iron, 0, -.335 + d * (.7 - .15 * i), z + b, .46 - .03 * i, .05, .19, .01, (-.06 + .05 * i, 0, 0))
    for s in (-1, 1): box(painted, s * .36, d, 1.06 + b, .25, .36, .12, .02, (0, s * .35, 0)); rod(leather, (s * .16, d - .28, 1.10 + b), (s * .16, d + .24, 1.12 + b), .028, n=5)
    with p.on(*p.head):
        ball(iron, h.x, h.y + .015, h.z + .035, .175, (1, 1.1, 1), seg=10, cut=.1); cyl(iron, h.x, h.y - .01, h.z + .05, .24, .03, .185, n=12, bevel=0, smooth=False)
        box(iron2, h.x, h.y - .17, h.z - .02, .25, .03, .22, 0, (-.15, 0, 0), top=1.1); box(eye, h.x, h.y - .19, h.z + .045, .17, .02, .035, 0)      # a visor against what flies about
    for x in (-.11, .11): rod(warn, (x, .38 + d * .5, .62 + b), (x, .38 + d * .5, 1.02 + b), .095, n=9); rod(iron2, (x, .38 + d * .5, .98 + b), (x, .38 + d * .5, 1.06 + b), .07, n=8)
    box(wood, 0, .38 + d * .5, .54 + b, .46, .22, .08, 0)
    rod(wood, c - w * .85, c + w * 1.40, .034, n=6); rod(iron2, c + w * 1.16, c + w * 1.40, .046, n=6)
    gone = p.act is not None and p.act < .46; e = c + w * 1.40
    if gone: spike(fire, e, e + w * .16, .05) if p.act < .2 else None
    else:                                     # the charge, until it goes off
        rod(warn, e, e + w * .30, .135, n=10); rod(iron2, e + w * .04, e + w * .08, .145, n=10); rod(iron2, e + w * .22, e + w * .26, .145, n=10); rod(brass, e + w * .30, e + w * .40, .05, .02, n=7)
    u = V((1, 0, 0)); tube(black, [c + w * 1.34 + u * .05, c + w * .8 + u * .05 - V((0, 0, .05)), c + w * .2 + u * .05], [.012] * 3, 4)


def giant(p):
    """A crane on two legs that takes down town halls: a boiler at the back, a driver behind glass,
    and an iron ball on a chain."""
    b = .03 * p.sway(0, 2); rock = p.do(0, [(0, -.16, "in"), (.10, -.20), (.24, .05), (.40, 0), (.58, 0), (.80, .14), (.93, .16)], [(0, 0), (.95, 0)])
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); foot = V((s * .33, f + .04, .12 + up)); hip = V((s * .28, .08, .94 + b)); k = bend(hip, foot, .48, .48, (0, 1, .1))
        for x in (-.05, .05): rod(iron2, hip + V((x, 0, 0)), k + V((x, 0, 0)), .055, n=6); rod(iron2, k + V((x, 0, 0)), foot + V((x, 0, 0)), .055, n=6)
        rod(brass, k - V((.13, 0, 0)), k + V((.13, 0, 0)), .11, n=9); rod(brass, hip - V((.14, 0, 0)), hip + V((.14, 0, 0)), .14, n=10); rod(iron, hip.lerp(k, .2) + V((0, -.16, 0)), k.lerp(foot, .55) + V((0, -.10, 0)), .045, n=6)
        with p.breaks(.34 if s > 0 else .70): box(painted, *(hip.lerp(k, .5) + V((s * .11, 0, -.14))), .05, .22, .30, .01)
        box(iron, foot.x, foot.y - .02, foot.z - .12, .34, .58, .11, .02, top=.85)
        for y in (-.22, .18): box(iron2, foot.x, foot.y + y, foot.z - .12, .37, .07, .14, 0)
    cyl(iron2, 0, .08, .90 + b, .34, .12, n=14, bevel=0, smooth=False); ring(brass, (0, .08, 1.03 + b), (0, 0, 1), .30, .03, 14)
    R = Matrix.Rotation(-rock, 3, "X"); at = lambda x, y, z: V((0, .08, 1.02 + b)) + R @ V((x, y, z - 1.02)); rot = R.to_euler()
    def slab(m, x, y, z, w_, d_, h_, **k): o = at(x, y, z); return box(m, *o, w_, d_, h_, k.pop("bevel", .01), rot, **k)
    slab(iron2, 0, .04, 1.04, .80, 1.06, .12)
    # The cabin, at its left so that the driver sees the ball
    slab(painted, -.22, -.26, 1.16, .36, .42, .26); slab(window, -.22, -.26, 1.42, .33, .39, .24)
    for x in (-.39, -.05):
        for y in (-.46, -.06): rod(iron2, at(x, y, 1.40), at(x, y, 1.68), .020, n=4)
    with p.breaks(.44): slab(painted, -.22, -.26, 1.66, .44, .50, .07, top=.8)
    with p.breaks(-.44): p_ = at(-.22, -.26, 1.68); head(p_)
    bell = at(-.22, -.52, 1.74); ring_ = p.do(0, [(0, 0), (.58, 0), (.64, .5), (.70, -.5), (.76, .5), (.82, 0)], [(0, 0), (.95, 0)])
    with p.breaks(.18): rod(iron2, bell + V((0, .10, .04)), bell + V((0, 0, .06)), .014, n=4); cyl(gold, bell.x + ring_ * .05, bell.y, bell.z - .07, .075, .11, .03, n=9, bevel=0, rot=(0, ring_, 0))
    # The boiler and its chimney
    with p.breaks(.58): rod(painted, at(.22, .0, 1.34), at(.22, .52, 1.34), .23, n=12)
    rod(iron2, at(.22, .02, 1.34), at(.22, .50, 1.34), .20, n=10); rod(fire, at(.22, .05, 1.35), at(.22, .48, 1.35), .205, n=9)
    for y in (.04, .46): rod(brass, at(.22, y, 1.34), at(.22, y + .05, 1.34), .25, n=12)
    for x, off, r in ((.14, .26, .07), (.31, .62, .055)):
        with p.breaks(off): rod(iron2, at(x, .34, 1.52), at(x, .36, 2.16), r, n=8); rod(iron, at(x, .36, 2.10), at(x, .36, 2.20), r * 1.35, n=8); rod(fire, at(x, .36, 2.19), at(x, .36, 2.21), r * .95, n=7)
    with p.breaks(.84): slab(iron, -.14, .46, 1.12, .44, .20, .40, bevel=.02)                                       # a counterweight
    drum = at(0, .12, 1.30); rod(iron2, drum - V((.12, 0, 0)), drum + V((.12, 0, 0)), .12, n=9); rod(brass, drum + V((.02, 0, 0)), drum + V((.06, 0, 0)), .17, n=12)
    # The jib of riveted lattice
    a0, a1 = at(0, -.16, 1.18), at(.0, -1.02, 2.20); w = (a1 - a0).normalized(); n_ = V((1, 0, 0)).cross(w).normalized(); side = V((1, 0, 0))
    for x in (-1, 1):
        for y in (-1, 1): rod(painted, a0 + side * x * .13 + n_ * y * .12, a1 + side * x * .05 + n_ * y * .05, .026, n=5)
    N = 6
    for i in range(N):
        u, v = i / N, (i + 1) / N; k0, k1 = .13 - .08 * u, .13 - .08 * v; z = 1 if i % 2 else -1
        for y in (-1, 1): rod(iron, a0.lerp(a1, u) + side * z * k0 + n_ * y * k0, a0.lerp(a1, v) - side * z * k1 + n_ * y * k1, .015, n=4)
        for x in (-1, 1): rod(iron, a0.lerp(a1, u) + side * x * k0 + n_ * z * k0, a0.lerp(a1, v) + side * x * k1 - n_ * z * k1, .015, n=4)
    mast = at(0, .22, 1.98)
    for x in (-1, 1): rod(iron2, at(x * .12, .30, 1.10), mast, .030, n=5); rod(black, mast, a1 + side * x * .04, .014, n=4)
    rod(brass, a1 - side * .07, a1 + side * .07, .10, n=10)
    # The ball is wound up to the end of the jib, and then let go
    far = .98; swing = p.do(.10 * p.sway(0, 1), [(0, -.14, "in"), (.12, -.12), (.26, -.30), (.38, .12), (.48, -.05), (.58, .0), (.95, -.04)], [(0, 0), (.25, .10), (.50, 0), (.75, -.10)]); drop = p.do(0, [(0, .98, "in"), (.12, .96), (.28, .40), (.44, 0), (.58, 0), (.82, -.46), (.95, -.46)], [(0, 0), (.95, 0)])
    way = V((0, math.sin(swing), -math.cos(swing))); ball_ = a1 + way * (far + drop)
    ball_.z = max(ball_.z, .30); way = (ball_ - a1); long = way.length; way.normalize()
    for i in range(9): q = a1 + way * (.10 + (long - .36) * i / 9); q2 = a1 + way * (.10 + (long - .36) * (i + 1) / 9); rod(iron2 if i % 2 else iron, q, q2 + way * .02, .040 if i % 2 else .028, n=5)
    ball(iron2, *ball_, .285, seg=14); rod(iron, ball_ - way * .36, ball_ - way * .22, .09, n=8); rod(warn, ball_ - V((0, 0, .03)), ball_ + V((0, 0, .03)), .290, n=14)
    with p.breaks(.12): q = at(-.34, .46, 1.5); rod(wood, q, q + V((0, 0, .72)), .020, n=5); flag(cloth, q.x, q.y, q.z + .70, -.38, .27)


# --- buildings ---------------------------------------------------------------------

def tower():
    """A machine gun post: a steel tower with an armored cabin."""
    box(stone2, 0, 0, 0, 1.16, 1.16, .16, 0, top=.95)
    q = lambda sx, sy, t: V((sx * (.46 - .16 * t), sy * (.46 - .16 * t), .14 + 1.86 * t))
    for sx in (-1, 1):
        for sy in (-1, 1): rod(iron2, q(sx, sy, 0), q(sx, sy, 1), .05, n=6)
    for t in (0, .36, .70):
        u = min(1, t + .36)
        for s in (-1, 1):
            for a, c in ((q(-1, s, t), q(1, s, u)), (q(1, s, t), q(-1, s, u)), (q(s, -1, t), q(s, 1, u)), (q(s, 1, t), q(s, -1, u))): rod(iron2, a, c, .022, n=4)
    box(iron2, 0, 0, 1.98, .98, .98, .08, 0); box(painted, 0, 0, 2.06, .86, .86, .40, 0); box(iron, 0, -.44, 2.10, .60, .05, .30, 0)
    for s in (-1, 1):
        for t in (-1, 1): rod(iron2, (s * .37, t * .37, 2.4), (s * .37, t * .37, 2.78), .03, n=5)
    box(slate, 0, 0, 2.76, 1.08, 1.08, .20, 0, top=.25)
    rod(iron, (0, -.10, 2.56), (0, -.72, 2.52), .085, n=9); rod(iron2, (0, -.70, 2.52), (0, -.90, 2.51), .04, n=7); box(iron2, 0, .02, 2.46, .18, .30, .18, 0)
    head(V((0, .24, 2.62))); cyl(iron, 0, .23, 2.67, .21, .03, .18, n=10, bevel=0, smooth=False); ball(iron, 0, .245, 2.66, .16, seg=9, cut=.1)
    for i in range(6): rod(iron, (.40, -.46 + .025 * i, .24 + i * .30), (.18 + .0 * i, -.46 + .025 * i, .24 + i * .30), .015, n=4)
    ring(window, (.36, -.46, 2.62), (0, -1, -.1), .10, .06, 9)
    for i in range(5): ball(linen, -.44 + i * .20, -.60, .07, .10, (1.2, .8, .7), seg=8)


def healer():
    """A field hospital: a brick ward with a green light on its roof."""
    box(stone2, 0, 0, 0, 1.60, 1.50, .08, 0); box(linen, 0, .14, .08, 1.30, 1.00, .64, 0); box(brick, 0, .14, .08, 1.33, 1.03, .20, 0); box(slate, 0, .14, .72, 1.42, 1.12, .07, 0); box(linen, 0, .20, .79, .60, .60, .22, 0); box(slate, 0, .20, 1.0, .68, .68, .10, 0, top=.5)
    box(cloth, 0, -.50, .52, .50, .34, .05, 0); box(wood2, 0, -.37, .08, .34, .05, .42, 0)
    for s in (-1, 1): rod(iron2, (s * .22, -.64, .06), (s * .22, -.64, .54), .02, n=5); box(window, s * .43, -.37, .36, .24, .05, .22, 0); box(window, s * .18, -.11, .84, .14, .05, .12, 0)
    ring(linen, (0, -.38, .64), (0, -1, 0), .12, .05, 12); ring(cure, (0, -.43, .64), (0, -1, 0), .085, .03, 12)
    cyl(iron2, 0, .20, 1.08, .09, .10, n=9, bevel=0); ball(cure, 0, .20, 1.28, .15, seg=11)
    rod(iron, (.62, -.10, .8), (.62, .50, .8), .09, n=8); cyl(iron2, -.52, .50, .78, .06, .46, n=8, bevel=0)
    box(leather, -.56, -.58, .16, .22, .46, .05, 0); box(linen, -.56, -.58, .21, .18, .40, .04, 0)


def guard():
    """A drill hall with a round roof and wide doors."""
    box(stone2, 0, .02, 0, 2.10, 1.80, .08, 0); box(brick, 0, .14, .08, 1.70, 1.36, .56, 0)
    n = 9; v = [(.90 * math.cos(math.pi * i / n), y, .62 + .56 * math.sin(math.pi * i / n)) for y in (-.62, .90) for i in range(n + 1)]
    mesh("roof", v, [(i, i + 1, n + 2 + i, n + 1 + i)[::-1] for i in range(n)] + [tuple(range(n + 1))[::-1], tuple(range(n + 1, 2 * n + 2))], slate, smooth=False)
    for y in (-.62, -.12, .38, .88): tube(iron2, [(.91 * math.cos(math.pi * i / n), y, .62 + .57 * math.sin(math.pi * i / n)) for i in range(n + 1)], [.03] * (n + 1), 5)
    box(iron, 0, -.57, .08, .86, .08, .64, 0)
    for s in (-1, 1): box(painted, s * .20, -.62, .10, .36, .04, .56, 0); box(brass, s * .06, -.645, .34, .03, .03, .12, 0); box(brick2, s * .80, -.58, .08, .14, .14, .62, 0); box(window, s * .60, -.56, .32, .18, .05, .24, 0)
    ring(linen, (0, -.63, .90), (0, -1, 0), .14, .04, 14); rod(iron2, (0, -.68, .90), (0, -.68, 1.0), .012, n=4); rod(iron2, (0, -.68, .90), (.07, -.68, .90), .012, n=4)
    rod(iron2, (-.92, -.74, .0), (-.92, -.74, 1.60), .025, n=5); flag(cloth, -.92, -.74, 1.58, .42, .28)
    for i in range(4): box(wood, .74 + (i % 2) * .22, -.80, .08 + (i // 2) * .16, .20, .20, .15, 0)


def house():
    """Two brick houses side by side, with chimneys."""
    box(stone2, 0, 0, 0, 1.24, 1.16, .06, 0)
    for s in (-1, 1):
        x = s * .29; box(brick, x, .06, .06, .57, .90, .78, 0); box(brick2, x, -.395, .42, .58, .03, .05, 0)
        v = [(x + a, y, z) for y in (-.44, .56) for a, z in ((-.31, .82), (0, 1.16), (.31, .82))]; mesh("roof", v, [(1, 0, 3, 4), (2, 1, 4, 5), (0, 2, 5, 3)], slate); mesh("end", [(x - .285, -.395, .83), (x + .285, -.395, .83), (x, -.395, 1.13), (x - .285, .515, .83), (x + .285, .515, .83), (x, .515, 1.13)], [(0, 1, 2), (5, 4, 3)], brick)
        box(painted, x - s * .12, -.40, .06, .16, .04, .32, 0); box(window, x + s * .11, -.40, .18, .14, .04, .18, 0); box(linen, x + s * .11, -.41, .155, .18, .05, .025, 0)
        for k in (-1, 1): box(window, x + k * .12, -.40, .54, .12, .04, .18, 0)
        box(brick2, x + s * .18, .26, .8, .14, .18, .50, 0); cyl(iron2, x + s * .18, .26, 1.29, .04, .10, n=7, bevel=0)


def square():
    """A street clock with lamps."""
    cyl(stone2, 0, 0, 0, .50, .08, n=8, bevel=0, smooth=False); cyl(iron2, 0, 0, .08, .12, .16, .07, n=8, bevel=0); cyl(iron2, 0, 0, .2, .045, .95, n=7, bevel=0)
    rod(iron2, (-.30, 0, .92), (.30, 0, .92), .02, n=5)
    for s in (-1, 1): cyl(window, s * .30, 0, .72, .075, .16, .09, n=6, bevel=0, smooth=False); cyl(iron2, s * .30, 0, .88, .11, .08, .01, n=6, bevel=0, smooth=False)
    ring(iron2, (0, .07, 1.28), (0, -1, 0), .21, .14, 14)
    for s in (-1, 1): ring(linen, (0, s * -.075, 1.28), (0, -s, 0), .16, .02, 14); rod(iron2, (0, -s * .10, 1.28), (0, -s * .10, 1.40), .012, n=4); rod(iron2, (0, -s * .10, 1.28), (.08, -s * .10, 1.30), .012, n=4)


civilization("industry", {
    "runner": (runner, RUN_GAIT), "soldier": (soldier, WALK_GAIT), "shooter": (shooter, WALK_GAIT),
    "bomber": (bomber, WALK_GAIT), "medic": (medic, WALK_GAIT), "heavy": (heavy, (.26, .62, .12)),
    "leader": (leader, ROLL), "thrower": (thrower, HULK_GAIT),
    "raider": (raider, (.42, .55, 0)), "pikeman": (pikeman, HULK_GAIT), "giant": (giant, GIANT_GAIT),
}, [hall, tower, healer, guard, house, square])
