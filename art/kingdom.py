"""The kingdoms: castles, steel and timber, banners and heraldry."""
from peoples import *
shingle = mat("shingle", (1.0, 1.0, 1.0), .6, tinted=True, skin="shingles")
roof_ = roof           # some functions have a roof of their own
cloth_ = mat("cloth_", (1.0, 1.0, 1.0), .9, tinted=True, skin="canvas")


def helmet(h, m, brim=0.0):
    ball(m, h.x, h.y + .01, h.z + .02, .165, (1, 1.05, 1.1), seg=10, cut=.12)
    if brim: cyl(m, h.x, h.y, h.z + .04, .25, .04, .17, n=12, bevel=0, smooth=False)


def soldier(p):
    h, b, d = person(p, iron2, iron, cloth, leather, iron)
    box(cloth, 0, -.03 + d * .5, .56 + b, .24, .36, .32, 0, top=.85); box(linen, 0, -.215 + d * .5, .62 + b, .11, .03, .11, 0, (0, T / 8, 0))
    with p.on(*p.head):
        helmet(h, iron); box(iron, 0, h.y - .155, h.z - .06, .035, .03, .20, 0)
        feather(h + V((0, .03, .16)), h + V((0, .30, .34)), .07, cloth); feather(h + V((0, .0, .16)), h + V((0, .16, .42)), .06, cloth)
    for s in (-1, 1): ball(iron, s * .20, d, .88 + b, .10, (1, 1, .8), seg=8)
    hand = p.reach((.30, .10, 1.1), (.29, -.18 + .06 * p.sway(), .70 + b + .14 * p.do(0, None, TAP)), (.12, -.46, .80)); arm(iron2, 1, hand, b, d)
    tilt = p.aim(V((.05, -.12, 1)), V((0, -1, .15)))
    rod(wood2, hand - tilt * .60, hand + tilt * .80, .02, n=6); spike(iron, hand + tilt * .78, hand + tilt * 1.08, .035)
    e = hand + tilt * .74; held = V((0, 0, 1)).rotation_difference(tilt); mesh("axe", [e + held @ V(q) for q in ((.02, 0, .10), (.22, -.02, .16), (.24, -.02, -.12), (.02, 0, -.06), (.10, .025, .0))], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)], iron)
    hand = V((-.24, -.25 + d, .66 + b)); arm(iron2, -1, hand, b, d)
    pts = [(-.19, .27), (.19, .27), (.19, -.02), (0, -.34), (-.19, -.02)]
    for k, m, o in ((1.1, iron, 0), (1.0, painted, .018)):
        c = hand + V((-.03, -.05 - o, .02)); v = [c + V((x * k, abs(x) * .25, z * k)) for x, z in pts] + [c + V((x * k, abs(x) * .25 + .03, z * k)) for x, z in pts]
        mesh("shield", v, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], m)
    for z in (.14, .0, -.14):
        for q in (-1, 1): rod(linen, hand + V((-.03, -.085, z + .07)), hand + V((-.03 + q * .12, -.055, z)), .02, n=5)


def shooter(p):
    h, b, d = person(p, leather, leather, cloth, leather, linen)
    with p.on(*p.head):
        helmet(h, iron, 1)
    box(cloth, 0, 0 + d * .5, .60 + b, .30, .30, .24, 0, top=.9)
    box(leather, .12, .20, .52 + b, .12, .10, .28, 0, (0, -.2, 0))
    for i in range(4): rod(wood, (.08 + i * .03, .20, .78 + b), (.08 + i * .03, .20, .92 + b), .012, n=5)
    c = V((.02, -.34 + d - .02 * p.hit, .84 + b)); kick = V((0, .06 * max(0, p.hit), 0)); c += kick
    low = p.do(0, [(0, 0), (.14, 0), (.24, 1), (.54, 1), (.68, 0)], [(0, 1)]); c += V((0, .06, -.14)) * low; cock = p.do(.06, [(0, -.12, "in"), (.30, -.12), (.42, .06), (.96, .06)]); grab = p.do(1, [(0, 0), (.22, 0), (.30, 1), (.42, 1), (.50, 0)], [(0, 0)])
    rod(wood, c + V((0, .30, -.02)), c + V((0, -.22, .02)), .035, n=6); box(iron, c.x, c.y - .20, c.z - .02, .08, .06, .08, 0)
    tube(iron, [c + V((-.34, -.04, .03)), c + V((-.18, -.17, .03)), c + V((0, -.21, .03)), c + V((.18, -.17, .03)), c + V((.34, -.04, .03))], [.012, .025, .03, .025, .012], 6)
    for s in (-1, 1): rod(linen, c + V((s * .34, -.04, .03)), c + V((0, cock, .04)), .010, n=4)
    if p.act is None or p.act > .50: rod(wood2, c + V((0, .06, .05)), c + V((0, -.30, .05)), .012, n=5); spike(iron, c + V((0, -.28, .05)), c + V((0, -.38, .05)), .025)
    arm(cloth2, 1, c + (V((.03, .16, -.06)) if p.act is None else mix((.03, .16, -.06), (.04, cock, .05), grab)), b, d); arm(cloth2, -1, c + V((-.03, -.08, -.05)), b, d)


def leader(p):
    """A ram under a roof on wheels, which its crew pushes from inside."""
    t = 0 if p.walk is None else -p.walk * T / 3 * 1
    for s in (-1, 1):
        for y in (-.52, .52):
            with p.breaks({(1, -.52): .68, (-1, .52): .86}.get((s, y), 0)): wheel(s * .42, y, .30, .30, iron2, t)
    for s in (-1, 1): box(wood2, s * .38, 0, .34, .10, 1.62, .13, .0)
    for y in (-.70, 0, .70):
        for s in (-1, 1): rod(wood, (s * .38, y, .42), (s * .34, y, 1.22), .05, n=6)
    for s in (-1, 1):
        for i in range(4):                    # shingles
            t0 = i / 4; x0, z0 = .62 - .60 * t0, 1.02 + .66 * t0
            for y, off in ((-.62, .24 if s > 0 else .60), (0, .52 if s > 0 else .36), (.62, .44 if s > 0 else .76)):
                with p.breaks(off): box(painted if i == 1 else slate, s * (x0 - .08), y, z0, .22, .615, .05, 0, (0, s * .83, 0))
        for i in range(3): box(iron, s * .30, -.62 + i * .62, 1.30, .60, .05, .06, 0, (0, s * .83, 0))
        for y in (-.42, .30):                 # its crew, once the roof is gone
            k = V((s * .20, y + .05 * p.sway(y), 1.10))
            with p.breaks(-.20): box(cloth, k.x, k.y, .62, .24, .22, .38, 0, top=.75); head(k); ball(iron, k.x, k.y + .01, k.z + .02, .15, (1, 1.05, 1), seg=8, cut=.12); rod(linen, k + V((0, 0, -.16)), (s * .06, y - .16, .92), .045, n=5)
    rod(wood2, (0, -.95, 1.70), (0, .95, 1.70), .05, n=6); 
    for s in (-1, 1):
        with p.breaks(.44 if s > 0 else .68):
            box(wood, s * .43, .1, .52, .05, 1.35, .36, 0)
            for i in range(3): ring(cloth if i % 2 else linen, (s * .46, -.35 + i * .45, .72), (s, 0, .1), .17, .03, 10)
    o = .34 * -p.hit; c = -1.12 + o
    rod(wood, (0, c, .67), (0, .75 + o, .67), .13, n=9)
    for y in (.05, .5): rod(iron2, (0, c + y, .67), (0, c + y + .07, .67), .15, n=9)
    rod(iron, (0, c + .05, .67), (0, c - .20, .67), .19, .16, n=8); rod(iron, (0, c - .20, .67), (0, c - .36, .67), .16, .05, n=8); rod(brass, (0, c - .16, .67), (0, c - .20, .67), .19, n=8)
    for y in (-.4, .3): rod(leather, (0, y, .73), (0, y, 1.6), .02, n=5)
    with p.breaks(.14):
        rod(wood, (0, .85, 1.6), (0, .85, 2.35), .025, n=6); flag(cloth, 0, .85, 2.33, .52, .36); flag(linen, 0.02, .845, 2.22, .47, .10)


def battlements(x, y, z, w, d, m, n=4):
    for i in range(n):
        k = -.5 + (i + .5) / n
        for s in (-1, 1): box(m, x + k * w, y + s * (d / 2 - .04), z, w / n * .55, .09, .15, 0); box(m, x + s * (w / 2 - .04), y + k * d, z, .09, d / n * .55, .15, 0)


def turret(x, y, r, h, roof=True):
    cyl(stone, x, y, 0, r * 1.12, .2, r, n=10, bevel=0); cyl(stone, x, y, .2, r, h - .2, r * .94, n=10, bevel=0, smooth=False); cyl(stone2, x, y, h, r * 1.16, .16, n=10, bevel=0, smooth=False)
    for i in range(3): box(window, x + math.cos(-1.57 + (i - 1) * .9) * r * .93, y + math.sin(-1.57 + (i - 1) * .9) * r * .93, h * .62, .07, .07, .17, 0, (0, 0, (i - 1) * .9))
    if roof: cyl(roof_, x, y, h + .16, r * 1.28, r * 2.3, .01, n=10, bevel=0, smooth=False); rod(wood, (x, y, h + r * 2.2), (x, y, h + r * 2.2 + .45), .018, n=5); flag(linen, x, y, h + r * 2.2 + .43, .28, .16)
    else:
        for i in range(6): box(stone, *(V((x, y, h + .16)) + around(r * 1.04, i * T / 6)), .13, .10, .14, 0, (0, 0, i * T / 6 + math.pi / 2))


def hall():
    """A small castle: a keep, a wall with a gate, and round towers with pointed roofs."""
    box(stone2, 0, .05, 0, 2.60, 2.40, .10, 0, top=.98)
    for y in (-1.10, 1.18): box(stone, 0, y, 0, 2.3, .22, .74, 0); 
    for x in (-1.16, 1.16): box(stone, x, .04, 0, .22, 2.2, .74, 0)
    battlements(0, .04, .74, 2.52, 2.46, stone, 9)
    for x, y in ((-1.14, -1.08), (1.14, -1.08), (-1.14, 1.14), (1.14, 1.14)): turret(x, y, .25, 1.20)
    box(stone, 0, .30, 0, 1.16, 1.06, 1.75, 0, top=.96); box(stone2, 0, .30, 1.70, 1.24, 1.14, .10, 0); battlements(0, .30, 1.80, 1.22, 1.12, stone, 5)
    for x in (-.32, 0, .32): box(window, x, -.235, 1.15, .11, .06, .26, 0, top=.6)
    cyl(roof_, .0, .34, 1.80, .52, .78, .01, n=4, bevel=0, smooth=False, turn=T / 8); rod(wood, (0, .34, 2.5), (0, .34, 3.05), .022, n=5); flag(cloth, 0, .34, 3.02, .46, .28)
    for s in (-1, 1): box(stone, s * .34, -1.16, 0, .26, .36, 1.05, 0); battlements(s * .34, -1.16, 1.05, .28, .38, stone, 2); box(cloth, s * .34, -1.355, .30, .15, .02, .56, 0); box(linen, s * .34, -1.365, .56, .08, .02, .08, 0, (0, T / 8, 0))
    box(wood2, 0, -1.20, 0, .44, .12, .62, 0)
    for i in range(4): rod(iron, (-.16 + i * .107, -1.28, 0), (-.16 + i * .107, -1.28, .62), .018, n=5)
    for i in range(2): rod(iron, (-.2, -1.285, .2 + i * .24), (.2, -1.285, .2 + i * .24), .018, n=5)


def runner(p):
    h, b, d = person(p, leather, leather, cloth, leather, linen, .12)
    box(cloth, 0, .0 + d * .5, .58 + b, .27, .33, .26, 0, top=.85)
    with p.on(*p.head):
        ball(cloth2, h.x, h.y + .025, h.z + .02, .16, (1, 1.05, 1.05), seg=9, cut=-.1); tube(cloth2, [h + V((0, .10, .12)), h + V((0, .26, .10 + .03 * p.sway(0, 2))), h + V((0, .38, -.02))], [.07, .045, .01], 6)
    hand = p.reach((.28, .14, 1.05), (.25, -.16 + .16 * p.sway(), .62 + b), (.10, -.52, .80)); arm(cloth2, 1, hand, b, d)
    blade(iron, leather, hand, p.aim((0, -.8, .5), (-.1, -1, .05)), .44)
    hand = V((-.22, -.28 + d * .5 - .10 * p.sway(), .66 + b)); arm(cloth2, -1, hand, b, d)
    ring(wood, hand + V((-.02, -.04, 0)), (-.3, -1, .1), .15, .03, 9); ring(iron, hand + V((-.03, -.065, 0)), (-.3, -1, .1), .06, .03, 8)


def bomber(p):
    """Pushes a barrow with kegs of powder."""
    h, b, d = person(p, leather, leather, cloth2, leather, cloth)
    with p.on(*p.head):
        helmet(h, leather, 1)
    t = 0 if p.walk is None else -p.walk * T / 3; y = -.62 + d * 1.5
    cyl(iron2, .05, y - .24, .19, .19, .08, n=12, bevel=0, rot=(0, -math.pi / 2, 0), smooth=False)
    for i in range(3): q = V((0, math.cos(t + i * T / 6), math.sin(t + i * T / 6))) * .18; c = V((0, y - .24, .19)); [rod(wood, c - q + V((s * .05, 0, 0)), c + q + V((s * .05, 0, 0)), .02, n=4) for s in (-1, 1)]
    box(wood, 0, y, .30, .46, .62, .07, 0); box(wood2, 0, y - .30, .34, .46, .05, .20, 0)
    for s in (-1, 1): rod(wood2, (s * .19, y - .24, .22), (s * .19, -.24, .56 + b), .025, n=5); arm(cloth, s, V((s * .19, -.26, .55 + b)), b, d); rod(wood2, (s * .19, y + .20, .30), (s * .19, y + .22, .06), .02, n=5)
    for x, yy, z in ((-.12, -.12, .37), (.12, -.12, .37), (0, .12, .37), (0, -.04, .70)):
        cyl(wood, x, y + yy, z, .115, .17, .14, n=9, bevel=0, smooth=False); cyl(wood, x, y + yy, z + .16, .14, .16, .115, n=9, bevel=0, smooth=False); cyl(iron2, x, y + yy, z + .13, .147, .06, n=9, bevel=0, smooth=False)
    tube(linen, [(0, y - .04, 1.02), (.03, y - .02, 1.12), (-.02, y, 1.20)], [.018] * 3, 5); ball(fire, -.02, y, 1.24, .07 + .015 * p.sway(0, 3), seg=7)


def medic(p):
    """A surgeon in a pale gown, with a lantern that shows where to find one."""
    h, b, d = person(p, leather, leather, linen, leather, linen)
    cyl(linen, 0, .02, .10 + b, .25, .48, .14, n=10, bevel=0, smooth=False); sling(leather, b, d)
    with p.on(*p.head):
        ball(cloth, h.x, h.y + .03, h.z + .05, .17, (1.05, 1.05, .6), seg=9); tube(cloth, [h + V((.08, .06, .12)), h + V((.19, .10, .07)), h + V((.20, .10, -.06))], [.06, .05, .02], 6)
    box(wood, .22, .06, .42 + b, .12, .26, .20, 0); box(iron, .22, .06, .56 + b, .13, .05, .04, 0)
    hand = p.reach((-.24, -.26, 1.0), (-.26, -.24 + .04 * p.sway(), .78 + b + p.do(0, None, [(0, 0), (.15, .22), (.80, .22)])), (-.10, -.46, .90)); arm(linen, -1, hand, b, d)
    rod(wood2, (hand.x, hand.y, .04 + b), (hand.x, hand.y, 1.56 + b), .02, n=6); rod(iron, (hand.x, hand.y, 1.55 + b), (hand.x, hand.y - .20, 1.55 + b), .015, n=5)
    cyl(iron, hand.x, hand.y - .18, 1.26 + b, .08, .03, n=6, bevel=0); cyl(cure, hand.x, hand.y - .18, 1.29 + b, .07, .15, n=6, bevel=0, smooth=False); cyl(iron, hand.x, hand.y - .18, 1.44 + b, .10, .09, .01, n=6, bevel=0, smooth=False)
    arm(linen, 1, V((.20, -.24 + d, .62 + b)), b, d)


def thrower(p):
    """A quarryman with a rack of dressed stone on the back, and a mallet."""
    h, b, d, hand, full, left = hulk(p, leather, iron2, cloth, leather, cloth, cloth2)
    box(leather, 0, -.27 + d * .4, .24 + b, .34, .06, .66, 0, top=.8)
    for s in (-1, 1): ball(iron, s * .36, d, 1.05 + b, .19, (1, 1.05, .8), seg=9); rod(leather, (s * .20, d - .16, 1.12 + b), (s * .13, d * .6 - .33, .84 + b), .03, n=5)
    with p.on(*p.head):
        ball(iron, h.x, h.y + .01, h.z + .02, .165, (1, 1.05, 1.1), seg=10, cut=.12); cyl(iron, h.x, h.y, h.z + .04, .27, .04, .17, n=12, bevel=0, smooth=False)
    for s in (-1, 1): rod(wood, (s * .24, .36 + d * .5, .50 + b), (s * .24, .36 + d * .5, 1.36 + b), .03, n=5)
    for z in (.56, .98): rod(wood2, (-.28, .38 + d * .5, z + b), (.28, .38 + d * .5, z + b), .028, n=5)
    for x, z in ((-.12, .60), (.13, .60), (-.12, 1.01), (.13, 1.01))[:4 if full else 3]: box(stone, x, .50 + d * .5, z + b, .23, .23, .25, .02, (0, 0, x * .5))
    if full:
        box(stone, hand.x, hand.y - .10, hand.z + .02, .30, .27, .27, .02, (.2 * p.hit, .1, .2)); box(painted, hand.x, hand.y - .245, hand.z + .10, .11, .02, .11, 0, (0, .6, .2))
    w = V((-.12, -.45, 1)).normalized(); rod(wood, left - w * .24, left + w * .44, .032, n=6); e = left + w * .46; q = V((0, 1, .45)).normalized(); rod(iron, e - q * .17, e + q * .17, .115, n=8)


def heavy(p):
    """A knight with a lance, on a horse in armor."""
    b = .03 * p.sway(0, 2); d = -.14 * max(0, p.hit)
    for i, (x, y) in enumerate(((-.17, -.42), (.17, -.42), (.17, .48), (-.17, .48))):
        f, up = p.foot(i * .25 if i != 1 else .5); f, up = p.foot((0, .5, 0, .5)[i])
        if i == 0: up += p.do(0, None, [(0, 0), (.30, 0), (.38, .26), (.46, .02, "in"), (.54, .26), (.62, 0, "in")]); f -= p.do(0, None, [(0, 0), (.30, 0), (.38, .16), (.46, -.06), (.54, .16), (.62, 0)])
        limb(iron2, (x, y, .74 + b), (x, y + f, .08 + up), .38, .36, (0, -1 if y < 0 else 1, 0), .085, .055, n=7); cyl(iron, x, y + f, .0 + up, .085, .10, .06, n=8, bevel=0)
    tube(leather, [(0, .62 + d, .84 + b), (0, .30 + d, .90 + b), (0, -.20 + d, .88 + b), (0, -.52 + d, .92 + b)], [.20, .27, .27, .20], 11)
    for y, w, l in ((.36, .60, .56), (-.34, .56, .46)):
        with p.breaks(.50): box(cloth, 0, y + d, .56 + b, w * 1.08, l, .52, 0, top=.72)          # its cloth and plates
    with p.breaks(.50):
        for y in (.36, -.34): box(linen, 0, y + d, .60 + b, .64, .05, .10, 0)
    with p.breaks(.36):
        box(iron, 0, -.60 + d, .72 + b, .36, .10, .34, 0, (.15, 0, 0), top=.8)
    n0, n1 = V((0, -.52 + d, 1.00 + b)), V((0, -.80 + d, 1.36 + b)); rod(iron, n0, n1, .17, .11, n=9)
    rod(leather, n1 + V((0, .06, .02)), n1 + V((0, -.32, -.16)), .115, .075, n=8)
    with p.breaks(.62): mesh("face", [n1 + V(q) for q in ((-.10, -.02, .12), (.10, -.02, .12), (.07, -.34, -.07), (-.07, -.34, -.07), (0, -.16, .08))], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], iron)
    for s in (-1, 1): spike(leather, n1 + V((s * .06, .04, .08)), n1 + V((s * .08, .05, .25)), .035); ball(black, s * .095, n1.y - .10, n1.z + .02, .025, seg=6)
    tube(black, [(0, .72 + d, .94 + b), (0, .92 + d, .80 + b), (.04 * p.sway(), .94 + d, .42 + b)], [.05, .07, .02], 6)
    o = V((0, .10 + d, 1.10 + b))             # the rider
    box(leather, 0, o.y + .04, o.z - .04, .34, .44, .10, 0)
    for s in (-1, 1): limb(iron, o + V((s * .12, 0, .02)), o + V((s * .34, -.12, -.44)), .30, .28, (s, -1, 0), .085, .06, n=7); ball(iron, s * .34, o.y - .16, o.z - .46, .07, (.8, 1.6, .7), seg=7)
    cyl(iron, 0, o.y, o.z + .02, .15, .40, .19, n=10, bevel=0, smooth=False); box(cloth, 0, o.y - .02, o.z + .02, .25, .37, .36, 0, top=1.05); box(linen, 0, o.y - .22, o.z + .14, .10, .03, .10, 0, (0, T / 8, 0))
    c = o + V((0, -.02, .60))
    with p.breaks(.76):                       # his helmet, and the head in it
        ball(iron, *c, .165, (1, 1.05, 1.15), seg=10); box(hole, 0, c.y - .165, c.z - .0, .20, .04, .035, 0)
        for s in (-1, 1): ball(eye, s * .055, c.y - .17, c.z + .018, .022, seg=6)
    with p.breaks(-.76): head(c)
    for s in (-1, 1):
        with p.breaks(.62 if s > 0 else .36): ball(iron, s * .23, o.y, o.z + .38, .115, (1, 1, .8), seg=8)
    with p.breaks(.22):
        feather(c + V((0, .02, .16)), c + V((0, .38, .36)), .10, cloth); feather(c + V((0, -.02, .17)), c + V((0, .18, .50)), .08, cloth)
    w = p.aim(V((0, -1, .55)), V((0, -1, -.28))); hand = o + V((.28, -.12 - .34 * p.hit if p.hit > 0 else -.12 - .20 * p.hit, .12))
    limb(iron, o + V((.23, 0, .36)), hand, .24, .24, (1, .5, -.4), .06, .045, 6); rod(cloth, hand - w * .40, hand + w * 1.0, .045, .03, n=7); rod(linen, hand + w * .30, hand + w * .42, .046, n=7); rod(iron, hand + w * .10, hand + w * .02, .05, .13, n=9); spike(iron, hand + w * .98, hand + w * 1.24, .035)
    hand = o + V((-.32, -.20, .10)); limb(iron, o + V((-.23, 0, .36)), hand, .24, .24, (-1, .5, -.4), .06, .045, 6)
    pts = [(-.19, .24), (.19, .24), (.19, -.02), (0, -.32), (-.19, -.02)]
    for k, m, q in ((1.1, iron, 0), (1.0, painted, .02)):
        a = hand + V((-.06 - q, -.02, .02)); v = [a + V((-abs(x) * -.2, x * k, z * k)) for x, z in pts] + [a + V((.04 + abs(x) * .2, x * k, z * k)) for x, z in pts]
        with p.breaks(.48): mesh("shield", v, [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)] + [(i, 5 + i, 5 + (i + 1) % 5, (i + 1) % 5)[::-1] for i in range(5)], m)


def raider(p):
    """A messenger with a satchel on both sides, a feather in his hat and a straight, long sword."""
    b, n1, o = horse(p, leather, black)
    h, sh, d = rides(p, o, cloth2, leather, cloth, leather)
    with p.on(*p.head):
        cyl(cloth2, h.x, h.y, h.z + .07, .30, .03, .25, n=12, bevel=0, smooth=False); ball(cloth2, h.x, h.y + .01, h.z + .08, .15, (1, 1.05, .9), seg=9, cut=.0); feather(h + V((.10, .05, .13)), h + V((.16, .46, .32)), .08, linen); feather(h + V((.10, .07, .12)), h + V((.10, .44, .18)), .06, cloth)
    sheet(cloth, [sh + V((-.15, .06, .05)), sh + V((0, .09, .07)), sh + V((.15, .06, .05))], [sh + V((-.24, .50, -.16 + .07 * p.sway(0, 2))), sh + V((0, .60, -.14 + .07 * p.sway(.2, 2))), sh + V((.24, .50, -.16 + .07 * p.sway(.4, 2)))], n=3)
    box(wood, 0, o.y + .02, o.z - .07, .32, .40, .10, .01); box(cloth, 0, o.y + .18, o.z - .09, .44, .36, .05, 0)
    for s in (-1, 1): box(linen, s * .25, o.y + .28, o.z - .34, .13, .30, .26, .01); box(leather, s * .265, o.y + .28, o.z - .18, .13, .32, .11, 0); box(iron, s * .335, o.y + .28, o.z - .20, .02, .06, .06, 0)
    box(iron, 0, n1.y - .14, n1.z + .01, .07, .24, .03, 0, (.48, 0, 0))
    hand = p.reach(o + V((.34, .18, .66)), o + V((.34, -.16, .14)), o + V((.34, -.46, -.10))); holds(cloth, 1, sh, hand); blade(iron, leather, hand, p.aim((.15, -.55, .9), (.30, -1, -.30)), .92, .040)
    hand = o + V((-.14, -.34, .08)); holds(cloth, -1, sh, hand); rod(leather, hand, n1 + V((0, -.16, -.10)), .010, n=4)


def pikeman(p):
    """A guard of the market in a breastplate and slashed sleeves, with a halberd taller than the door."""
    at = {}
    def both(b, d):
        at["c"], at["w"], rear, front = pike(p, b, d); return front, rear
    h, b, d, hand, full, left = hulk(p, cloth2, iron2, cloth, leather, iron, cloth, both)
    c, w = at["c"], at["w"]
    for i in range(8): a = i * T / 8; q = around(1, a); rod(cloth if i % 2 else linen, V((q.x * .25, q.y * .22 + .02, .60 + b)), V((q.x * .33, q.y * .30 + .02, .34 + b)), .085, .11, n=6)      # breeches in two colors
    box(painted, 0, -.34 + d * .7, .80 + b, .17, .03, .20, 0, (0, T / 8, 0))
    for s in (-1, 1):
        ball(iron, s * .36, d, 1.08 + b, .20, (1, 1.05, .8), seg=9)
    with p.on(*p.head):
        ball(iron, h.x, h.y + .01, h.z + .03, .165, (1, 1.1, 1.15), seg=10, cut=.05); cyl(iron, h.x, h.y, h.z + .05, .19, .03, .17, n=12, bevel=0, smooth=False)
        tube(iron, [h + V((0, -.34, .16)), h + V((0, -.19, .05)), h + V((0, 0, .06)), h + V((0, .20, .05)), h + V((0, .32, .14))], [.01, .07, .09, .07, .01], 6)
        mesh("comb", [h + V(q) for q in ((-.015, -.17, .15), (-.015, 0, .32), (-.015, .17, .15), (.015, -.17, .15), (.015, 0, .32), (.015, .17, .15))], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2)], iron); feather(h + V((0, .16, .10)), h + V((.05, .50, .22)), .09, cloth)
    rod(wood, c - w * .90, c + w * 1.42, .034, n=6); rod(iron, c + w * 1.05, c + w * 1.42, .042, n=6)
    u = V((1, 0, 0)).cross(w).normalized(); e = c + w * 1.22; o = V((.022, 0, 0))                   # blade below, hook above, and the spike ahead
    for pts in (((-.14, -.02), (-.20, -.26), (0, -.34), (.20, -.26), (.14, -.02)), ((-.05, .02), (-.02, .15), (-.14, .28), (.08, .16), (.07, .02))):
        n = len(pts); mesh("halberd", [e + w * a + u * q + o * t for t in (-1, 1) for a, q in pts], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], iron)
    spike(iron, c + w * 1.40, c + w * 1.92, .050); rod(cloth, e - w * .26, e - w * .16, .070, .050, n=7)


def giant(p):
    """The giant of the town's procession: oak and iron under a painted coat, with the guild of coopers
    inside. It has a barrel for a hammer."""
    b = .03 * p.sway(0, 2); d = p.do(0, [(0, -.28, "in"), (.10, -.32), (.40, -.02), (.58, 0), (.80, .14), (.93, .16)], [(0, 0), (.95, 0)]); twist = p.do(0, [(0, .30, "in"), (.10, .34), (.42, 0), (.80, -.38), (.93, -.42)], [(0, 0), (.30, -.16), (.55, -.16), (.70, 0)])
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); foot = V((s * .27, f + .02, .13 + up)); hip = V((s * .21, .03, .90 + b)); k = bend(hip, foot, .43, .43, (0, -1, .1))
        for m, a, c_, r in ((wood, hip, k, .125), (wood2, k, foot, .115)): rod(m, a, c_, r, n=8); rod(iron, a.lerp(c_, .30), a.lerp(c_, .40), r * 1.14, n=8)
        ball(iron, *k, .125, seg=8); box(hole, k.x, k.y - .125, k.z - .05, .09, .02, .11, 0)       # the door in its knee
        box(wood, foot.x, foot.y - .07, foot.z - .13, .31, .50, .17, .03, top=.8); box(iron, foot.x, foot.y - .27, foot.z - .13, .32, .07, .18, 0)
    for i in range(10):                       # the skirts of its coat, in the two colors of the town
        a = i * T / 10 + .15; q = around(1, a); off = (.16, .56, .30, .74, .44)[i % 5]; side = V((-q.y, q.x, 0))
        top, low = V((q.x * .29, q.y * .25 + .02, 1.10 + b)), V((q.x * .46, q.y * .40 + .02, .54 + b + .02 * p.sway(i * .1)))
        with p.breaks(off): mesh("panel", [top - side * .10, top + side * .10, low + side * .155, low - side * .155] + [v - q * .03 for v in (top - side * .10, top + side * .10, low + side * .155, low - side * .155)], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], painted if i % 2 else linen)
    for z, r in ((1.0, .24), (.74, .30)): ring(wood2, (0, .02, z + b), (0, 0, 1), r, .04, 10)
    R = turned(twist); at = lambda x, y, z: V((0, .02 + d, 0)) + R @ V((x, y, 0)) + V((0, 0, z + b)); o_ = R @ V((0, -1, 0))
    for i in range(8): a = i * T / 8; q = around(1, a); tube(wood, [(q.x * .22, q.y * .18 + .02, 1.08 + b), at(q.x * .34, q.y * .28, 1.36), at(q.x * .22, q.y * .17, 1.66)], [.035, .035, .03], 5)      # staves, with somebody behind them
    for s in (-1, 1): head(at(s * .11, -.06, 1.36 + .03 * p.sway(s * .2)))
    rod(iron2, (0, .02, 1.06 + b), at(0, 0, 1.66), .07, n=7); cyl(leather, 0, .02, 1.06 + b, .32, .10, n=12, bevel=0, smooth=False); ring(brass, (0, -.31, 1.11 + b), (0, -1, 0), .09, .05, 10)
    for s in (-1, 1):
        for y, off in ((-.10, .36 if s > 0 else .62), (.12, .50 if s > 0 else .82)):
            with p.breaks(off): ball(painted if s * y > 0 else linen, *at(s * .15, y, 1.40), .26, (.95, .85, 1.18), seg=10)
    h = at(0, -.08, 1.92); p.head = h, turned(p.do(0, None, [(0, 0), (.10, 0), (.25, -.7), (.60, -.7), (.75, 0)]))
    rod(wood, at(0, 0, 1.62), at(0, -.04, 1.80), .12, n=8)
    with p.on(*p.head):                       # a carved head with a beard of oak shavings and a crown
        ball(smooth_clay, *h, .215, (.95, 1.0, 1.10), seg=12); ball(warn, h.x, h.y - .22, h.z - .01, .050, seg=7)
        for s in (-1, 1): ball(linen, s * .085, h.y - .185, h.z + .065, .050, seg=8); ball(black, s * .085, h.y - .228, h.z + .065, .026, seg=6); ball(warn, s * .135, h.y - .155, h.z - .03, .045, seg=6); rod(wood2, h + V((s * .04, -.20, .135)), h + V((s * .15, -.17, .155)), .024, n=5)
        for i in range(7): a = (i - 3) * .42; q = h + V((math.sin(a) * .17, -math.cos(a) * .17, -.10)); tube(wood, [q, q + V((math.sin(a) * .03, -.06, -.13)), q + V((math.sin(a) * .01, -.03, -.26 + .03 * abs(i - 3)))], [.055, .050, .012], 5)
        cyl(gold, h.x, h.y + .01, h.z + .12, .225, .10, .245, n=12, bevel=0, smooth=False)
        for i in range(8): q = around(.235, i * T / 8); spike(gold, h + q + V((0, .01, .20)), h + q * 1.15 + V((0, .01, .38)), .055, 4)
    for s in (-1, 1):
        sh = at(s * .43, 0, 1.56); rest = V((s * .60, -.14 + .04 * s * p.sway(), .92 + b)); ball(iron2, *sh, .12, seg=8)
        with p.breaks(.22 if s > 0 else .68): ball(painted if s > 0 else linen, *sh, .22, (1, 1.05, .95), seg=10)
        hand = rest + V((0, 0, .30 * p.do(0, None, [(0, 0), (.62, 0), (.70, 1), (.76, .8), (.82, 1), (.95, 0)]))) if s < 0 else p.do(rest, [(0, V((.10, -.64, .90)), "in"), (.10, V((.08, -.62, .86))), (.42, rest), (.58, rest), (.80, V((.58, .14, 2.14))), (.93, V((.58, .20, 2.16)))], [(0, rest)])
        k = bend(sh, hand, .41, .41, (s, .5, -.2)); rod(wood, sh, k, .09, n=7); rod(wood2, k, hand, .085, n=7); ball(iron, *k, .10, seg=8); ball(wood, *hand, .11, seg=8)
        for i in (-1, 0, 1): rod(wood, hand + V((i * .05, -.03, -.02)), hand + V((i * .06, -.13, -.07)), .030, n=5)
        if s > 0:
            w = V(p.do(V((.08, -.62, .62)), [(0, (-.04, -1, -.34), "in"), (.10, (-.04, -1, -.36)), (.42, (.08, -.62, .62)), (.58, (.08, -.62, .62)), (.80, (.1, .80, .70)), (.93, (.1, .90, .60))], [(0, (.08, -.62, .62))])).normalized()
            rod(wood2, hand - w * .26, hand + w * .86, .050, n=7); e = hand + w * .84; q = V((1, 0, 0)).cross(w).normalized()     # the barrel, with its bands
            rod(wood, e - q * .34, e, .17, .225, n=12); rod(wood, e, e + q * .34, .225, .17, n=12)
            for t in (-.30, -.13, .13, .30): rod(iron, e + q * (t - .025), e + q * (t + .025), .245 - abs(t) * .17, n=12)
    with p.breaks(.12):
        o = at(0, .26, 1.3); rod(wood, o, o + V((0, .05, 1.25)), .028, n=5); flag(cloth, o.x, o.y + .05, o.z + 1.24, .50, .36); flag(linen, o.x + .02, o.y + .045, o.z + 1.12, .44, .10)


# --- buildings ---------------------------------------------------------------------

def gable(m, x, y, z, w, d, h, over=.08):
    """A roof with two slopes; its ridge runs along Y."""
    a, b, t = w / 2 + over, d / 2 + over, .06
    v = [(x + p, y + q, z + r) for q in (-b, b) for p, r in ((-a, -over * .8), (0, h), (a, -over * .8), (a, -over * .8 + t), (0, h + t * 1.3), (-a, -over * .8 + t))]
    mesh("gable", v, [(5, 4, 1, 0), (4, 3, 2, 1), (6, 7, 10, 11), (7, 8, 9, 10), (4, 5, 11, 10), (3, 4, 10, 9), (0, 1, 7, 6), (1, 2, 8, 7), (0, 6, 11, 5), (2, 3, 9, 8)], m)
    mesh("front", [(x - w / 2, y - d / 2, z), (x + w / 2, y - d / 2, z), (x, y - d / 2, z + h - .02), (x - w / 2, y + d / 2, z), (x + w / 2, y + d / 2, z), (x, y + d / 2, z + h - .02)], [(0, 1, 2), (5, 4, 3)], linen)


def beams(x, y, z, w, h, n):
    """Timbers on a wall that faces the front."""
    for i in range(n): box(wood2, x - w / 2 + w * i / (n - 1), y, z, .055, .05, h, 0)
    for k in (0, h - .05): box(wood2, x, y, z + k, w, .05, .055, 0)


def tower():
    """The Archer Tower: round, with a wooden gallery under a pointed roof."""
    cyl(stone, 0, 0, 0, .62, .24, .54, n=12, bevel=0, smooth=False); cyl(stone, 0, 0, .24, .52, 1.62, .46, n=12, bevel=0, smooth=False)
    box(wood2, 0, -.50, .10, .26, .12, .44, 0, top=.8); box(window, 0, -.475, .84, .09, .07, .28, 0); box(window, 0, -.46, 1.36, .09, .07, .28, 0)
    for i in range(10): a = i * T / 10; c = around(.52, a); rod(wood2, around(.44, a, 1.62), around(.62, a, 1.88), .035, n=5)
    cyl(wood, 0, 0, 1.86, .66, .36, n=12, bevel=0, smooth=False); cyl(wood2, 0, 0, 1.84, .69, .06, n=12, bevel=0, smooth=False); cyl(wood2, 0, 0, 2.18, .69, .06, n=12, bevel=0, smooth=False)
    for i in range(10): a = (i + .5) * T / 10; c = around(.60, a); rod(wood2, (c.x, c.y, 2.2), (c.x, c.y, 2.50), .03, n=5)
    cyl(hole, 0, 0, 2.22, .50, .26, n=12, bevel=0, smooth=False)
    for a in (-1.9, -1.2): c = around(.50, a, 2.34); ball(iron, *c, .10, seg=8); ball(eye, c.x * 1.18, c.y * 1.18, c.z - .02, .025, seg=6)
    cyl(roof_, 0, 0, 2.48, .76, .74, .01, n=12, bevel=0, smooth=False); rod(wood, (0, 0, 3.1), (0, 0, 3.60), .02, n=5); flag(linen, 0, 0, 3.58, .34, .20)
    box(cloth, .0, -.52, 1.06, .20, .03, .24, 0)


def healer():
    """An infirmary: a stone hall with a herb garden and a green lantern."""
    box(stone2, 0, 0, 0, 1.56, 1.50, .08, 0); box(stone, .10, .14, .08, .94, 1.10, .62, 0); gable(roof_, .10, .14, .70, .94, 1.10, .56)
    for y in (-.20, .14, .48): box(stone, .60, y, .08, .10, .12, .50, 0); box(stone, -.40, y, .08, .10, .12, .50, 0)
    box(wood2, .10, -.43, .08, .26, .05, .42, 0, top=.85); ring(stone, (.10, -.41, .92), (0, -1, 0), .15, .05, 12); ring(cure, (.10, -.44, .92), (0, -1, 0), .11, .04, 12)
    for s in (-1, 1): box(window, .10 + s * .30, -.43, .28, .12, .05, .26, 0, top=.7)
    rod(wood2, (-.52, -.56, 0), (-.52, -.56, 1.0), .03, n=6); rod(iron, (-.52, -.56, .96), (-.52, -.74, .96), .018, n=5); cyl(cure, -.52, -.72, .72, .07, .15, n=6, bevel=0, smooth=False); cyl(iron, -.52, -.72, .87, .10, .09, .01, n=6, bevel=0, smooth=False)
    for i in range(3): box(wood2, -.64, -.20 + i * .30, .06, .20, .24, .06, 0); ball(leaf, -.64, -.20 + i * .30, .16, .09, (1, 1.2, .8), lump=.3, seg=8)
    box(stone, .42, .52, .7, .16, .16, .62, 0)


def guard():
    """A gatehouse: two round towers with a gate between them."""
    box(stone2, 0, .06, 0, 2.10, 1.70, .08, 0); box(stone, 0, .24, .08, 1.30, 1.00, .92, 0); battlements(0, .24, 1.0, 1.36, 1.04, stone, 5)
    for s in (-1, 1): turret(s * .66, -.30, .32, 1.10, False)
    box(wood2, 0, -.30, .08, .52, .10, .62, 0, top=.9)
    for i in range(4): rod(iron, (-.18 + i * .12, -.37, .08), (-.18 + i * .12, -.37, .66), .02, n=5)
    for z in (.26, .46): rod(iron, (-.24, -.375, z), (.24, -.375, z), .02, n=5)
    for s in (-1, 1): box(cloth, s * .66, -.635, .42, .20, .03, .46, 0); box(linen, s * .66, -.65, .60, .09, .03, .09, 0, (0, T / 8, 0))
    rod(wood, (0, .3, 1.0), (0, .3, 1.80), .022, n=5); flag(cloth, 0, .3, 1.78, .40, .26)
    for x in (-.32, .32): box(window, x * .5, -.27, .80, .07, .04, .14, 0)


def house():
    """A town house with a timber frame."""
    box(stone, 0, .02, 0, 1.0, 1.10, .34, .02); box(smooth_clay, 0, .0, .34, 1.08, 1.16, .46, .02); beams(0, -.59, .34, 1.06, .46, 5); gable(shingle, 0, .0, .80, 1.08, 1.16, .62)
    canopy([cloth_, linen, cloth_, linen], (-.50, -.60, .40), (.18, -.60, .40), .34, .12, .04, hem=.07)
    for x in (-.48, .16): rod(wood, (x, -.92, 0), (x, -.92, .30), .022, n=6)
    for i, m in enumerate((linen, cloth_, linen)): curtain(m, (.62, -.30 + i * .24, .70), (.62, -.12 + i * .24, .70), .26, 2, .02, out=(1, 0, 0))
    tie((.62, -.50, .74), (.62, .52, .74), .05, .012)
    box(wood2, -.16, -.545, 0, .24, .05, .30, 0, top=.9); box(window, .22, -.545, .10, .18, .05, .15, 0)
    for s in (-1, 1): box(window, s * .27, -.60, .50, .15, .05, .18, 0)
    box(window, 0, -.595, .94, .13, .05, .16, 0); box(stone, .36, .34, .8, .17, .17, .72, 0); box(stone2, .36, .34, 1.50, .21, .21, .06, 0)
    for s in (-1, 1): box(leaf, s * .27, -.65, .45, .20, .08, .06, 0)


def square():
    """A well under a small roof."""
    cyl(stone2, 0, 0, 0, .70, .06, n=10, bevel=0, smooth=False); cyl(stone, 0, 0, .05, .36, .30, n=10, bevel=0, smooth=False); cyl(water, 0, 0, .33, .28, .03, n=10, bevel=0, smooth=False)
    for s in (-1, 1): rod(wood2, (s * .33, 0, .3), (s * .33, 0, .95), .035, n=6)
    rod(wood, (-.36, 0, .74), (.36, 0, .74), .04, n=6); rod(linen, (0, 0, .74), (0, 0, .46), .012, n=4); cyl(wood, 0, 0, .38, .07, .11, .09, n=8, bevel=0)
    for s in (-1, 1): box(cloth, 0, s * .17, .98, .92, .44, .05, 0, (-s * .65, 0, 0))


civilization("kingdom", {
    "runner": (runner, RUN_GAIT), "soldier": (soldier, WALK_GAIT), "shooter": (shooter, WALK_GAIT),
    "bomber": (bomber, WALK_GAIT), "medic": (medic, WALK_GAIT), "heavy": (heavy, (.24, .60, .12)),
    "leader": (leader, ROLL), "thrower": (thrower, HULK_GAIT),
    "raider": (raider, HORSE_GAIT), "pikeman": (pikeman, HULK_GAIT), "giant": (giant, GIANT_GAIT),
}, [hall, tower, healer, guard, house, square])
