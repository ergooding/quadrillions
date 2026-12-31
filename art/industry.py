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
    with p.breaks(-.44): box(black, 0, -.70, .46, .44, .10, .30, 0); ball(fire, 0, -.72, .60, .09, seg=7); rod(iron2, (-.2, -.77, .56), (.2, -.75, .72), .02, n=4)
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
    box(iron, -.25, -.62, .08, .62, .16, .62, 0); box(black, -.25, -.71, .08, .46, .03, .48, 0); box(painted, -.25, -.72, .60, .60, .04, .16, 0); box(brass, -.25, -.745, .64, .12, .02, .08, 0)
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
}, [hall, tower, healer, guard, house, square])
