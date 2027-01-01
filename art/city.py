"""The city-states: bronze, linen and glazed tile, and a love of the sky. They know gears, lenses
and the stars."""
from peoples import *


def star(c, r, m, out=(0, -1, 0), n=8):
    """The sign of the cities, a many-pointed star."""
    c, out = V(c), V(out).normalized(); q = out.to_track_quat("Z", "Y"); v = [c + out * .03]
    for i in range(n * 2):
        a = i * math.pi / n; v.append(c + q @ V((math.cos(a), math.sin(a), 0)) * r * (1 if i % 2 == 0 else .45))
    mesh("star", v, [(0, 1 + i, 1 + (i + 1) % (2 * n)) for i in range(2 * n)], m)


def bronze_helmet(h):
    ball(brass, h.x, h.y + .01, h.z + .025, .16, (1, 1.05, 1.1), seg=10, cut=.12); cyl(brass, h.x, h.y, h.z + .04, .185, .035, .165, n=12, bevel=0, smooth=False)
    ring(brass, (h.x, h.y + .02, h.z + .27), (0, -1, 0), .115, .025, 12); ring(tile, (h.x, h.y - .008, h.z + .27), (0, -1, 0), .07, .02, 10)


def soldier(p):
    h, b, d = person(p, linen, leather, linen, tile, brass)
    box(cloth, 0, -.0 + d * .5, .30 + b, .20, .50, .30, 0, top=.8); cyl(tile, 0, .02, .29 + b, .31, .04, n=9, bevel=0, smooth=False)
    star((0, -.175 + d * .7, .78 + b), .085, tile)
    sheet(cloth, [(-.17, .08 + d, .92 + b), (0, .11 + d, .94 + b), (.17, .08 + d, .92 + b)], [(-.24, .28 - .04 * p.sway(), .30 + b), (0, .33, .28 + b), (.24, .28 + .04 * p.sway(), .30 + b)], n=3)
    for s in (-1, 1): ball(brass, s * .18, d, .89 + b, .085, (1, 1, .8), seg=8)
    with p.on(*p.head):
        bronze_helmet(h)
    hand = p.reach((.30, .16, 1.0), (.28, -.16 + .06 * p.sway(), .72 + b + .14 * p.do(0, None, TAP)), (.14, -.46, .86)); arm(linen, 1, hand, b, d)
    tilt = p.aim(V((0, -.12, 1)), V((0, -1, .1)))
    rod(wood2, hand - tilt * .60, hand + tilt * .86, .02, n=6); rod(brass, hand + tilt * .80, hand + tilt * .90, .032, n=6); spike(brass, hand + tilt * .88, hand + tilt * 1.14, .04)
    hand = V((-.24, -.26 + d, .66 + b)); arm(linen, -1, hand, b, d)
    for i in range(3):                        # a curved shield
        a = (i - 1) * .55; c = hand + V((math.sin(a) * .24, -.03 - math.cos(a) * .10 + .06, -.32))
        box(brass, *c, .15, .03, .66, 0, (0, 0, a)); box(painted, c.x + math.sin(a) * .015, c.y - .016 * math.cos(a), c.z + .04, .12, .03, .58, 0, (0, 0, a))
    star(hand + V((0, -.115, .02)), .14, brass)


def shooter(p):
    h, b, d = person(p, linen, leather, cloth, tile, linen)
    with p.on(*p.head):
        ball(tile, h.x, h.y + .02, h.z + .05, .15, (1, 1.05, .9), seg=10, cut=.0); cyl(brass, h.x, h.y + .01, h.z + .045, .158, .035, n=12, bevel=0, smooth=False); star((h.x, h.y - .16, h.z + .09), .05, brass)
        tube(tile, [h + V((0, .13, .05)), h + V((.03, .22, -.10)), h + V((.02, .22, -.30))], [.05, .05, .03], 6)
    box(brass, .06, .20 + d, .60 + b, .12, .10, .30, 0, (0, .3, 0))
    for i in range(4): rod(wood, (-.03 + i * .03, .19 + d, .86 + b), (-.09 + i * .035, .19 + d, 1.04 + b), .012, n=5)
    hand = V((-.12, -.42, .84 + b)); arm(linen, -1, hand, b, d)
    pull = p.do(.10, [(0, 0, "in"), (.52, 0), (.72, .28), (.94, .28)], [(0, 0)]); there = p.walk is not None or p.act is not None and p.act > .42
    tube(wood2, [hand + V((0, .06, .50)), hand + V((0, .16, .40)), hand + V((0, .0, .20)), hand, hand + V((0, .0, -.20)), hand + V((0, .16, -.40)), hand + V((0, .06, -.50))], [.012, .02, .026, .024, .026, .02, .012], 6)
    ball(brass, *hand, .04, seg=7)
    k = hand + V((.06, .16 + pull, 0))
    for z in (.42, -.42): rod(linen, hand + V((0, .15, z)), k, .006, n=4)
    if there:
        rod(wood2, k, hand + V((0, -.16, 0)), .014, n=5); spike(brass, hand + V((0, -.14, 0)), hand + V((0, -.24, 0)), .032)
    nock = k + V((.02, .02, 0)); quiver = V((.10, .16 + d, 1.10 + b)); take = p.do(nock, [(0, nock), (.10, V((.24, .06, .96 + b))), (.24, quiver), (.32, quiver), (.46, nock), (.96, nock)], [(0, V((.24, -.10, .60 + b)))]); arm(linen, 1, take, b, d)
    if p.act is not None and .28 < p.act <= .42:
        rod(wood2, take + V((0, .10, .08)), take + V((0, -.34, .02)), .014, n=5)


def leader(p):
    """The Sun Mirror: a dish of polished bronze on a geared mount, that gathers sunlight."""
    t = 0 if p.walk is None else -p.walk * T / 3
    for s in (-1, 1):
        for y in (-.50, .56):
            with p.breaks({(-1, -.50): .62, (1, .56): .84}.get((s, y), 0)): wheel(s * .44, y, .32, .32, brass, t)
    box(wood, 0, .03, .38, .78, 1.72, .13, 0)
    for y, off in ((-.55, .36), (.03, 0), (.61, .72)):
        with p.breaks(off): box(tile, 0, y, .43, .82, .58, .05, 0)
    for y in (-.86, .92): box(brass, 0, y, .38, .66, .05, .15, 0)
    cyl(brass, 0, -.05, .50, .34, .10, n=16, bevel=0, smooth=False)
    with p.breaks(.52):
        for i in range(12): c = around(.36, i * T / 12 + t); box(brass, c.x, c.y - .05, .51, .07, .07, .08, 0, (0, 0, i * T / 12 + t))
    for s in (-1, 1): rod(wood2, (s * .30, -.05, .58), (s * .42, -.10, 1.44), .055, n=7); cyl(brass, s * .40, -.10, 1.44, .10, .10, n=10, bevel=0, rot=(0, s * math.pi / 2, 0)); ball(tile, s * .52, -.10, 1.44, .07, seg=8)
    look = V((0, -1, .22)).normalized(); c0 = V((0, -.02, 1.46)); q = look.to_track_quat("Z", "Y")
    n, rows = 20, [(.0, -.06), (.36, -.01), (.66, .10), (.80, .20)]     # the dish, in five shards
    at = lambda r, i, z: c0 + q @ V((r * math.cos(i * T / n), r * math.sin(i * T / n), z))
    for k, off in enumerate((.46, .24, .72, .60, 0)):
        with p.breaks(off):
            turns = range(k * 4, k * 4 + 5)
            v = [at(r, i, z) for r, z in rows for i in turns]; N = len(v)
            f = [(j * 5 + i, j * 5 + i + 1, j * 5 + i + 6, j * 5 + i + 5) for j in range(3) for i in range(4)]
            edge = [(15 + i, 16 + i, N + 16 + i, N + 15 + i) for i in range(4)] + [(j * 5 + e, j * 5 + 5 + e, N + j * 5 + 5 + e, N + j * 5 + e)[::1 if e else -1] for j in range(3) for e in (0, 4)]
            o = mesh("dish", v + [x - look * .05 for x in v], f + [tuple(N + i for i in reversed(g)) for g in f] + edge, brass); o.data.materials.append(gold)
            for i, face in enumerate(o.data.polygons): face.material_index = 1 if i < len(f) else 0
            tube(brass, [at(.81, i, .20) for i in turns], [.04] * 5, 6)
            for i in (k * 4 + 1, k * 4 + 3): e = at(.80, i, .20); w = (e - c0 - look * .2).normalized(); spike(tile, e, e + w * .20, .06, 5)
    with p.breaks(-.40):                      # the frame that held it
        for i in range(4): rod(iron2, c0, at(.78, i * 5 + 2, .17), .022, n=4)
    for i in range(3): rod(brass, c0 + q @ V((.72 * math.cos(i * T / 3 + .5), .72 * math.sin(i * T / 3 + .5), .16)), c0 + look * .72, .014, n=5)
    ball(eye, *(c0 + look * .72), .085 + .05 * max(0, p.hit), seg=9)      # the ray leaves it, see Shots
    box(cloth, 0, .72, .56, .56, .26, .30, 0, topy=.8); star((0, .60, .72), .10, brass)       # its keeper
    ball(linen, 0, .74, .96, .15, (1, .8, 1.3), seg=9); ball(folk, 0, .72, 1.18, .12, seg=9); ball(tile, 0, .73, 1.21, .13, (1, 1, .9), seg=9, cut=.05)
    for s in (-1, 1): ball(eye, s * .055, .62, 1.18, .030, seg=7)
    for s in (-1, 1):
        with p.breaks(.14 if s > 0 else .36): rod(wood, (s * .34, .86, .5), (s * .34, .86, 1.85), .02, n=5); flag(cloth, s * .34, .86, 1.84, s * .28, .52)


def hall():
    """A terraced hall of pale stone and blue tile, with an observatory, gardens and water."""
    for z, w, dd, m in ((0, 2.70, 2.60, stone), (.40, 2.0, 1.86, linen), (.98, 1.30, 1.20, linen)):
        hh = {0: .40, .40: .58, .98: .52}[z]; y = .0 if z == 0 else .24 + (.10 if z > .5 else 0)
        box(m, 0, y, z, w, dd, hh, 0, top=.97); box(tile, 0, y, z + hh - .07, w * .985, dd * .985, .09, 0); box(brass, 0, y, z + hh - .10, w * .99, dd * .99, .03, 0)
    for i in range(6): box(linen, 0, -1.26 + i * .10, i * .067, .74, .14, .075, 0)           # a broad stair
    for s in (-1, 1): box(stone, s * .44, -1.02, 0, .13, .62, .50, 0); cyl(brass, s * .44, -1.24, .50, .07, .09, .12, n=9, bevel=0); ball(fire, s * .44, -1.24, .62, .075, seg=8)
    for x in (-.80, -.48, -.17, .17, .48, .80):                                              # columns
        cyl(linen, x, -.82, .40, .065, .60, .055, n=9, bevel=0); box(tile, x, -.82, .96, .17, .17, .06, 0)
    box(linen, 0, -.76, 1.0, 1.94, .30, .09, 0); box(tile, 0, -.76, 1.08, 1.98, .34, .05, 0)
    box(window, 0, -.70, .42, .30, .04, .46, 0, top=.8)
    for x in (-.64, -.32, .32, .64): box(window, x, -.70, .55, .13, .04, .28, 0)
    for x in (-.38, 0, .38): box(window, x, -.27, 1.10, .13, .04, .24, 0, top=.7)
    cyl(linen, 0, .34, 1.50, .50, .26, .48, n=16, bevel=0, smooth=False); cyl(brass, 0, .34, 1.74, .53, .05, n=16, bevel=0)
    ball(tile, 0, .34, 1.78, .49, (1, 1, .95), seg=18, cut=0); box(hole, 0, -.04, 1.80, .15, .34, .40, 0, (-.35, 0, 0)); rod(brass, (0, .20, 1.98), (0, -.34, 2.40), .075, .095, n=9); rod(window, (0, -.335, 2.396), (0, -.345, 2.404), .08, n=9)
    for a in (0, 1.05): tube(brass, [V((0, .34, 2.40)) + V((math.cos(i * T / 14) * .26 * math.cos(a), math.cos(i * T / 14) * .26 * math.sin(a), math.sin(i * T / 14) * .26)) for i in range(15)], [.022] * 15, 5)
    ball(gold, 0, .34, 2.40, .085, seg=9)
    for s in (-1, 1):
        for y in (-.55, -.1, .35, .8): green(s * 1.17, y, .40, .13)
        box(water, s * 1.0, -.96, .41, .46, .22, .02, 0); box(water, s * 1.16, -1.31, .02, .16, .03, .39, 0)
        for y in (-.2, .3, .8): green(s * .80, y, .98, .10)
        cyl(wood2, s * .82, -1.0, .98 - .58, .035, .34, n=6, bevel=0); green(s * .82, -1.0, .70, .17)
        rod(brass, (s * .92, -.60, 1.0), (s * .92, -.60, 1.95), .022, n=5); flag(cloth, s * .92, -.60, 1.94, s * .30, .55)


def runner(p):
    h, b, d = person(p, folk, leather, linen, tile, linen, .12)
    with p.on(*p.head):
        cyl(cloth, h.x, h.y, h.z + .05, .145, .05, n=9, bevel=0, smooth=False)
        for s in (-1, 1): tube(cloth, [h + V((s * .03, .13, .05)), h + V((s * .05, .22, -.08 + .03 * p.sway(0, 2))), h + V((s * .07, .28 + .04 * p.sway(0, 2), -.26))], [.03, .03, .01], 5)
    hand = p.reach((.28, .14, 1.05), (.25, -.16 + .16 * p.sway(), .62 + b), (.10, -.52, .80)); arm(linen, 1, hand, b, d)
    blade(brass, leather, hand, p.aim((0, -.8, .5), (-.1, -1, .05)), .40)
    hand = V((-.22, -.28 + d * .5 - .10 * p.sway(), .66 + b)); arm(linen, -1, hand, b, d)
    ring(painted, hand + V((-.02, -.04, 0)), (-.3, -1, .1), .15, .03, 9); ring(brass, hand + V((-.03, -.065, 0)), (-.3, -1, .1), .06, .03, 8)


def bomber(p):
    """Carries a jar of burning oil in front, on a strap."""
    h, b, d = person(p, linen, leather, leather, tile, linen)
    box(leather, 0, -.01 + d * .5, .56 + b, .26, .35, .30, 0, top=.85)
    with p.on(*p.head):
        ball(tile, h.x, h.y + .02, h.z + .04, .15, (1, 1.05, .8), seg=9, cut=.0)
    y = -.40 + d; z = .30 + b
    sling(leather, b, d)
    ball(painted, 0, y, z + .22, .24, (1, 1, 1.05), seg=12); cyl(tile, 0, y, z + .16, .247, .05, n=12, bevel=0, smooth=False); cyl(tile, 0, y, z + .28, .235, .04, n=12, bevel=0, smooth=False)
    cyl(painted, 0, y, z + .43, .10, .08, .13, n=10, bevel=0, smooth=False); ball(fire, 0, y, z + .54, .085 + .02 * p.sway(0, 3), (1, 1, 1.5), seg=8)
    for s in (-1, 1): tube(brass, [(s * .10, y, z + .46), (s * .27, y, z + .42), (s * .24, y, z + .24)], [.022] * 3, 6); arm(linen, s, V((s * .24, y - .02, z + .14)), b, d)


def medic(p):
    """A physician in a long robe, with a lamp that shows where to find one."""
    h, b, d = person(p, linen, leather, linen, tile, linen)
    cyl(linen, 0, .02, .10 + b, .25, .48, .14, n=10, bevel=0, smooth=False); cyl(tile, 0, .02, .10 + b, .255, .05, .245, n=10, bevel=0, smooth=False); sling(tile, b, d)
    with p.on(*p.head):
        cyl(tile, h.x, h.y + .02, h.z + .07, .135, .13, .155, n=10, bevel=0, smooth=False); star((0, h.y - .125, h.z + .135), .055, brass)
    box(leather, .20, .06, .46 + b, .10, .22, .18, 0); star((.255, .06, .55 + b), .05, brass, (1, 0, 0))
    hand = p.reach((-.24, -.26, 1.0), (-.26, -.24 + .04 * p.sway(), .74 + b + p.do(0, None, [(0, 0), (.15, .22), (.80, .22)])), (-.10, -.46, .90)); arm(linen, -1, hand, b, d)
    rod(wood2, (hand.x, hand.y, .04 + b), (hand.x, hand.y, 1.46 + b), .02, n=6); tube(brass, [(hand.x, hand.y, 1.44 + b), (hand.x, hand.y - .05, 1.60 + b), (hand.x, hand.y - .18, 1.58 + b)], [.02] * 3, 5)
    ball(cure, hand.x, hand.y - .18, 1.44 + b, .095, (1, 1, 1.2), seg=9); cyl(brass, hand.x, hand.y - .18, 1.52 + b, .07, .05, .02, n=8, bevel=0)
    arm(linen, 1, V((.20, -.24 + d, .62 + b)), b, d)


def thrower(p):
    """An athlete with a stack of bronze discs on the back."""
    h, b, d, hand, full, left = hulk(p, folk, brass, linen, tile, linen, folk)
    box(cloth, 0, -.24 + d * .3, .26 + b, .24, .06, .38, 0); ring(brass, (0, -.25 + d * .3, .66 + b), (0, -1, 0), .10, .04, 10)
    ball(brass, -.35, d, 1.05 + b, .21, (1, 1.05, .85), seg=10); star((-.40, d - .19, 1.06 + b), .11, tile, (-.5, -1, 0))
    tube(leather, [(-.24, d - .20, 1.10 + b), (0, d * .7 - .34, .86 + b), (.24, d * .5 - .14, .66 + b)], [.035] * 3, 5)
    with p.on(*p.head):
        cyl(brass, h.x, h.y + .01, h.z + .05, .148, .06, n=12, bevel=0, smooth=False); star((0, h.y - .15, h.z + .10), .075, brass)
        for s in (-1, 1): tube(leaf, [h + V((s * .13, -.05, .08)), h + V((s * .16, .06, .13)), h + V((s * .08, .15, .15))], [.02, .04, .01], 5)
    for i in range(4 if full else 3): ring(brass if i % 2 == 0 else tile, (0, .33 + d * .5 + i * .065, .86 + b), (0, 1, .12), .27, .05, 14)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); cyl(brass, s * .21, f - .01, .12 + up, .105, .17, .125, n=9, bevel=0, smooth=False)
    if full:
        w = p.aim(V((1, -.25, .15)), V((.2, -.3, 1))); c = hand + V((.03, -.05, -.08)); ring(brass, c, w, .25, .055, 16); ring(tile, c + w * .045, w, .12, .02, 12)
    ring(brass, left + V((-.07, -.07, .02)), (-.6, -1, 0), .30, .05, 14); ring(painted, left + V((-.10, -.12, .02)), (-.6, -1, 0), .23, .03, 12); star(left + V((-.115, -.16, .02)), .16, brass, (-.6, -1, 0))


def heavy(p):
    """An automaton of bronze, as tall as a wall, with a furnace for a heart."""
    b = .03 * p.sway(0, 2); d = -.12 * max(0, p.hit)
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); foot = V((s * .24, f + .02, .10 + up))
        k = bend((s * .20, .03, .82 + b), foot, .40, .40, (0, -1, .1)); rod(brass, (s * .20, .03, .82 + b), k, .13, .10, n=9); rod(brass, k, foot, .10, .14, n=9); ball(tile, *k, .12, seg=9)
        box(brass, foot.x, foot.y - .05, foot.z - .10, .26, .38, .13, 0, top=.8)
    cyl(tile, 0, .02, .74 + b, .26, .14, .24, n=12, bevel=0, smooth=False)
    cyl(brass, 0, .02 + d * .4, .86 + b, .25, .42, .40, n=12, bevel=0, smooth=False); ball(iron2, 0, .02 + d * .6, 1.26 + b, .33, (1, .92, .5), seg=10)
    with p.breaks(.55): ball(brass, 0, .02 + d * .6, 1.28 + b, .40, (1, .92, .55), seg=14)
    with p.breaks(-.55):                      # its works
        for x, z, r in ((-.14, 1.44, .15), (.13, 1.42, .12), (0, 1.46, .09)): ring(brass, (x, .0 + d * .6, z + b), (.3 * x, -.4, 1), r, .04, 9); ring(gold, (x, -.01 + d * .6, z + .03 + b), (.3 * x, -.4, 1), r * .5, .03, 7)
    ring(tile, (0, -.29 + d * .5, 1.06 + b), (0, -1, -.15), .19, .05, 12); ring(fire, (0, -.335 + d * .5, 1.05 + b), (0, -1, -.15), .13, .02, 10)
    for i in range(4): rod(brass, (-.10 + i * .067, -.37 + d * .5, .94 + b), (-.10 + i * .067, -.40 + d * .5, 1.17 + b), .014, n=4)
    c = V((0, -.10 + d, 1.60 + b))
    with p.breaks(.80):                       # its head, and the spring under it
        cyl(brass, *(c + V((0, .04, -.16))), .13, .10, n=10, bevel=0); ball(brass, *c, .19, (1, 1.05, 1.1), seg=11)
        box(hole, 0, c.y - .185, c.z - .01, .26, .05, .08, 0)
        for s in (-1, 1): ball(eye, s * .065, c.y - .20, c.z + .03, .034, seg=7)
    with p.breaks(-.80): tube(iron, [c + V((.07 * math.cos(i), .07 * math.sin(i), -.16 + .012 * i)) for i in range(20)], [.018] * 20, 4)
    with p.breaks(.22): ring(painted, c + V((0, .06, .20)), (0, -1, 0), .20, .04, 14); ring(brass, c + V((0, .01, .20)), (0, -1, 0), .14, .04, 12); star(c + V((0, -.02, .20)), .11, tile)
    for s in (-1, 1):
        sh = V((s * .44, .02 + d * .6, 1.28 + b)); ball(iron2, *sh, .12, seg=8)
        with p.breaks(.42 if s > 0 else .68): ball(tile, *sh, .17, seg=10); ring(brass, sh, (s, 0, 0), .10, .19, 8)
        rest = V((s * .56, -.28 + s * .06 * p.sway(), .74 + b + (.16 * p.do(0, None, TAP) if s > 0 else 0))); hand = p.reach((s * .52, .05, 1.85), rest, (s * .20, -.76, .72)) if s > 0 else rest
        k = bend(sh, hand, .36, .36, (s, .6, -.2)); rod(brass, sh, k, .10, .085, n=8); rod(brass, k, hand, .085, .12, n=8); ball(tile, *k, .10, seg=8); ball(brass, *hand, .125, seg=9)
        if s > 0:                             # a hammer
            w = p.aim(V((0, -.35, 1)), V((0, -1, -.15)))
            rod(wood2, hand - w * .30, hand + w * .62, .04, n=7); e = hand + w * .62; q = V((1, 0, 0)).cross(w); rod(brass, e - q * .24, e + q * .24, .15, n=8); rod(tile, e - q * .06, e + q * .06, .17, n=8)
        else:
            with p.breaks(.34): ring(brass, hand + V((-.10, -.10, .06)), (-.5, -1, 0), .40, .05, 16); ring(painted, hand + V((-.12, -.14, .06)), (-.5, -1, 0), .33, .03, 14); star(hand + V((-.135, -.175, .06)), .26, brass, (-.5, -1, 0))


def raider(p):
    """A rider without a saddle, in a crest and a mantle that fly behind, with a curved blade."""
    b, n1, o = horse(p, linen, tile)
    h, sh, d = rides(p, o, folk, brass, linen, tile)
    ball(brass, *(sh + V((0, -.10, -.07))), .13, (1.1, .7, 1.1), seg=8); star(sh + V((0, -.20, -.06)), .08, tile)
    with p.on(*p.head):
        ball(brass, h.x, h.y + .01, h.z + .025, .16, (1, 1.05, 1.1), seg=10, cut=.12)
        for i in range(5): a = .2 + i * .42; q = h + V((0, .02 - .15 * math.cos(a), .03 + .17 * math.sin(a))); spike(cloth, q, q + V((0, .05 - .15 * math.cos(a), .19 * math.sin(a) + .02)), .055, 4)
    sheet(cloth, [sh + V((-.15, .06, .05)), sh + V((0, .09, .07)), sh + V((.15, .06, .05))], [sh + V((-.28, .62, .02 + .08 * p.sway(0, 2))), sh + V((0, .74, .08 * p.sway(.2, 2) - .02)), sh + V((.28, .62, .02 + .08 * p.sway(.4, 2)))], n=3)
    box(cloth, 0, o.y + .05, o.z - .06, .40, .46, .05, 0); ring(brass, n1 + V((0, .12, -.10)), (0, -.7, .7), .13, .05, 9)
    hand = p.reach(o + V((.34, .18, .66)), o + V((.34, -.16, .14)), o + V((.34, -.46, -.10))); holds(linen, 1, sh, hand); sabre(brass, leather, hand, p.aim((.15, -.55, .9), (.35, -1, -.25)), .78)
    hand = o + V((-.14, -.34, .08)); holds(linen, -1, sh, hand); rod(leather, hand, n1 + V((0, -.16, -.10)), .010, n=4)


def pikeman(p):
    """Somebody broad, behind a round shield on the shoulder, with a spear twice as long as he is tall."""
    at = {}
    def both(b, d):
        at["c"], at["w"], rear, front = pike(p, b, d); return front, rear
    h, b, d, hand, full, left = hulk(p, folk, brass, linen, tile, brass, folk, both)
    c, w = at["c"], at["w"]
    box(cloth, 0, d * .4, .24 + b, .46, .48, .30, 0, top=.85); star((0, -.33 + d * .7, .88 + b), .15, tile)
    with p.on(*p.head):
        ball(brass, h.x, h.y + .01, h.z + .025, .165, (1, 1.08, 1.15), seg=10, cut=-.1); box(hole, 0, h.y - .165, h.z + .02, .20, .03, .05, 0)
        for s in (-1, 1): ball(eye, s * .055, h.y - .175, h.z + .025, .026, seg=6)
        for i in range(6): a = (i - 2.5) * .34; q = h + V((math.sin(a) * .15, .03, .05 + math.cos(a) * .15)); spike(cloth, q, q + V((math.sin(a) * .22, .06, math.cos(a) * .24)), .06, 4)      # a fan across
    o = V((-.50, -.10 + d, .96 + b)); ring(brass, o, (-1, -.55, .15), .44, .05, 16); ring(painted, o + V((-.04, -.02, 0)), (-1, -.55, .15), .36, .04, 14); star(o + V((-.09, -.05, .01)), .28, brass, (-1, -.55, .15))
    rod(wood, c - w * .95, c + w * 1.55, .030, n=6); rod(brass, c - w * .98, c - w * .80, .045, n=6); rod(cloth, c + w * 1.28, c + w * 1.40, .050, n=6)
    u = w.cross(V((1, 0, 0))).normalized(); e = c + w * 1.52; mesh("leaf", [e + w * a + u * q + V((x, 0, 0)) for a, q, x in ((0, -.03, 0), (.14, -.10, 0), (.50, 0, 0), (.14, .10, 0), (0, .03, 0), (.16, 0, .03), (.16, 0, -.03))], [(0, 1, 5), (1, 2, 5), (2, 3, 5), (3, 4, 5), (4, 0, 5), (1, 0, 6), (2, 1, 6), (3, 2, 6), (4, 3, 6), (0, 4, 6)], gold)


def giant(p):
    """The statue from over the harbor, with its lamp and its anchor. Bronze as thick as a hand, with the
    clockwork inside that made it walk."""
    b = .025 * p.sway(0, 2); d = p.do(0, [(0, -.30, "in"), (.10, -.34), (.40, -.02), (.58, 0), (.80, .14), (.93, .16)], [(0, 0), (.95, 0)]); twist = p.do(0, [(0, .35, "in"), (.10, .40), (.42, 0), (.80, -.45), (.93, -.50)], [(0, 0), (.30, .18), (.55, .18), (.70, 0)])
    for s in (-1, 1):
        f, up = p.foot(0 if s < 0 else .5); foot = V((s * .25, f + .02, .13 + up)); hip = V((s * .19, .03, .92 + b))
        k = bend(hip, foot, .44, .44, (0, -1, .1)); rod(brass, hip, k, .17, .13, n=10); rod(brass, k, foot, .15, .115, n=10); ball(brass, *k, .135, seg=9)
        with p.breaks(.30 if s > 0 else .66): cyl(gold, foot.x, foot.y - .03, foot.z + .10, .15, .30, .165, n=10, bevel=0, smooth=False); star((foot.x, foot.y - .20, foot.z + .28), .09, tile)
        box(brass, foot.x, foot.y - .07, foot.z - .13, .29, .46, .14, .02, top=.85)
        for i in (-1, 0, 1): ball(brass, foot.x + i * .085, foot.y - .31, foot.z - .07, .055, seg=6)
    # A kilt of bronze folds with a hem of glazed tile
    for i in range(12):
        a = i * T / 12; q = around(1, a); off = (0, .18, .40, .58, .74, .86)[i % 6]
        with p.breaks(off if i % 2 else 0): rod(brass if i % 2 else gold, V((q.x * .25, q.y * .20 + .02, 1.02 + b)), V((q.x * .37, q.y * .32 + .02, .60 + b)), .075, .10, n=6); rod(tile, V((q.x * .365, q.y * .315 + .02, .66 + b)), V((q.x * .385, q.y * .335 + .02, .60 + b)), .107, n=6)
    cyl(tile, 0, .02, .98 + b, .29, .09, n=12, bevel=0, smooth=False)
    R = turned(twist); at = lambda x, y, z: V((0, .02 + d, 0)) + R @ V((x, y, 0)) + V((0, 0, z + b))
    tube(iron2, [(0, .02, 1.02 + b), (0, .02 + d * .5, 1.25 + b), at(0, 0, 1.52)], [.20, .27, .20], 9)
    for i, (x, z, r) in enumerate(((-.12, 1.38, .15), (.12, 1.30, .12), (.02, 1.18, .10))): ring(gold, at(x, -.20, z), R @ V((0, -1, .1)), r, .05, 9); ring(iron2, at(x, -.25, z), R @ V((0, -1, .1)), r * .4, .03, 7)
    for s in (-1, 1):
        with p.breaks(.46 if s > 0 else .24): o = at(s * .15, -.12, 1.42); ball(brass, *o, .22, (1, .75, .80), seg=10)      # its breast, over the works
        with p.breaks(.52 if s > 0 else .78): ball(brass, *at(s * .16, .12, 1.36), .25, (1, .8, 1.15), seg=10)
    with p.breaks(.36): star(at(0, -.30, 1.40), .17, tile, R @ V((0, -1, .1)))
    h = at(0, -.06, 1.84); p.head = h, turned(p.do(0, None, [(0, 0), (.10, 0), (.25, .75), (.60, .75), (.75, 0)]))
    rod(iron2, at(0, 0, 1.52), at(0, -.03, 1.72), .10, n=8)
    with p.on(*p.head):
        ball(brass, *h, .19, (.92, 1.02, 1.18), seg=12); spike(brass, h + V((0, -.16, .04)), h + V((0, -.27, -.05)), .045)
        for s in (-1, 1): ball(eye, s * .075, h.y - .165, h.z + .045, .036, (1.2, .7, .8), seg=7)
        box(hole, 0, h.y - .180, h.z - .105, .11, .03, .018, 0); cyl(gold, h.x, h.y + .01, h.z + .10, .195, .06, n=12, bevel=0, smooth=False)
        for i in range(9): a = (i - 4) * .36; q = V((math.sin(a), -.1, math.cos(a))); spike(gold, h + V((0, .02, .08)) + q * .16, h + V((0, .02, .08)) + q * (.44 if i % 2 == 0 else .34), .040, 5)      # its crown of rays
    # The lamp, held up as it was for two hundred years
    sh = at(-.42, 0, 1.52); hand = V((-.52, -.10 + d * .4, 2.10 + b + .03 * p.sway())); k = bend(sh, hand, .36, .36, (-1, .2, -.3))
    ball(brass, *sh, .17, seg=10); rod(brass, sh, k, .115, .095, n=9); rod(brass, k, hand, .10, .08, n=9); ball(brass, *k, .10, seg=8); ball(brass, *hand, .10, seg=8)
    with p.breaks(.90): cyl(tile, hand.x, hand.y, hand.z + .08, .10, .09, .19, n=10, bevel=0, smooth=False); ball(fire, hand.x, hand.y, hand.z + .25, .115 + .012 * p.sway(0, 3), (1, 1, 1.5), seg=8)
    # An anchor, in both senses what it has to hold on to
    sh = at(.42, 0, 1.52); rest = V((.62, -.12, .88 + b)); hand = p.do(rest, [(0, V((.12, -.66, .82)), "in"), (.10, V((.10, -.64, .78))), (.42, rest), (.58, rest), (.80, V((.60, .16, 2.16))), (.93, V((.60, .22, 2.18)))], [(0, rest)]); k = bend(sh, hand, .42, .42, (1, .4, -.2))
    with p.breaks(.12): ball(gold, *(sh + V((.02, 0, .03))), .20, (1, 1.05, .9), seg=10)
    ball(iron2, *sh, .13, seg=8); rod(brass, sh, k, .12, .10, n=9); rod(brass, k, hand, .105, .085, n=9); ball(brass, *k, .11, seg=8); ball(brass, *hand, .115, seg=8)
    w = V(p.do(V((.05, -.50, -.80)), [(0, (-.06, -1, -.42), "in"), (.10, (-.06, -1, -.44)), (.42, (.05, -.5, -.8)), (.58, (.05, -.5, -.8)), (.80, (.1, .75, .75)), (.93, (.1, .85, .65))], [(0, (.05, -.50, -.80))])).normalized(); u = w.cross(V((1, 0, 0))).normalized()
    u = V((1, 0, 0)); e = hand + w * .86; rod(iron2, hand - w * .20, e, .055, n=8); ring(iron2, hand - w * .28, V((0, 1, 0)).cross(w) if abs(w.y) < .9 else V((1, 0, 0)), .09, .035, 9); rod(wood, hand + w * .18 - u * .26, hand + w * .18 + u * .26, .045, n=6)
    tube(iron2, [e + u * .44 - w * .26, e + u * .32 - w * .02, e, e - u * .32 - w * .02, e - u * .44 - w * .26], [.03, .07, .10, .07, .03], 7, steps=2)
    for s in (-1, 1): q = e + u * s * .40 - w * .20; v = w.cross(u); mesh("fluke", [q - w * .22 + u * s * .06, q + u * s * .16 + w * .02, q + v * .10 + w * .04, q - u * s * .10 + w * .02, q - v * .10 + w * .04], [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (4, 3, 2, 1)], iron2)


# --- buildings ---------------------------------------------------------------------

def green(x, y, z, r): ball(leaf, x, y, z + r * .7, r, (1, 1, .9), lump=.3, seg=8)


def tower():
    """The Lens Tower: a slim tower with a lens that throws sunlight."""
    box(stone, 0, 0, 0, 1.24, 1.24, .22, 0, top=.94); box(linen, 0, 0, .22, .92, .92, 1.72, 0, top=.76)
    for z, w in ((.60, .885), (1.20, .81)): box(tile, 0, 0, z, w + .02, w + .02, .12, 0)
    box(window, 0, -.45, .22, .24, .06, .34, 0, top=.8)
    for z in (.84, 1.46): box(window, 0, -.40 + (z - .84) * .07, z, .14, .05, .26, 0, top=.7)
    box(tile, 0, 0, 1.94, .90, .90, .09, 0); box(brass, 0, 0, 2.03, .94, .94, .04, 0)
    for s in (-1, 1):
        for t in (-1, 1): box(linen, s * .38, t * .38, 2.07, .12, .12, .16, 0)
        rod(brass, (s * .20, .05, 2.06), (s * .30, -.02, 2.72), .035, n=6)
    out = V((0, -1, .12)); ring(brass, (0, 0, 2.72), out, .34, .10, 18); ring(water, (0, -.03, 2.72), out, .27, .10, 16); ring(eye, (0, -.10, 2.73), out, .09, .06, 10)
    for i in range(8): a = i * T / 8; spike(tile, V((0, -.03, 2.72)) + around(.33, a).x * V((1, 0, 0)) + around(.33, a).y * V((0, 0, 1)), V((0, -.03, 2.72)) + around(.50, a).x * V((1, 0, 0)) + around(.50, a).y * V((0, 0, 1)), .05, 5)
    for s in (-1, 1): box(painted, s * .30, -.475, .30, .15, .03, .60, 0); star((s * .30, -.47, .72), .06, brass)


def healer():
    """A bath house: a round pool between columns, under a dome."""
    cyl(stone, 0, 0, 0, .90, .16, .86, n=20, bevel=0, smooth=False); cyl(tile, 0, 0, .16, .80, .04, n=20, bevel=0, smooth=False); cyl(cure, 0, 0, .19, .52, .03, n=18, bevel=0, smooth=False)
    ring(linen, (0, 0, .16), (0, 0, 1), .58, .07, 18); cyl(cure, 0, 0, .22, .50, .02, n=18, bevel=0)
    for i in range(8): c = around(.70, (i + .5) * T / 8); cyl(linen, c.x, c.y, .20, .055, .62, .045, n=8, bevel=0); box(tile, c.x, c.y, .80, .15, .15, .05, 0)
    for i in range(16):                       # a ring, open in the middle
        a, c = i * T / 16, around(.70, i * T / 16); box(linen, c.x, c.y, .84, .20, .30, .10, 0, (0, 0, a)); box(tile, c.x, c.y, .93, .17, .30, .06, 0, (0, 0, a))
    for i in range(8): a = (i + .5) * T / 8; tube(brass, [around(.68, a, .98), around(.52, a, 1.24), around(.12, a, 1.42)], [.03] * 3, 6)
    cyl(brass, 0, 0, 1.38, .16, .07, n=12, bevel=0); ball(cure, 0, 0, 1.54, .13, seg=10)
    for s in (-1, 1): green(s * .62, -.62, .02, .13)


def guard():
    """A guard house with a wide door, a parapet, and shields along its front."""
    box(stone, 0, .05, 0, 2.05, 1.75, .14, 0, top=.98); box(linen, 0, .15, .14, 1.76, 1.36, .84, 0, top=.96); box(tile, 0, .15, .90, 1.80, 1.40, .09, 0); box(brass, 0, .15, .86, 1.79, 1.39, .04, 0)
    for i in range(5):
        for s in (-1, 1): box(linen, -.72 + i * .36, .15 + s * .62, .99, .20, .12, .16, 0); box(linen, s * .80, -.42 + i * .285, .99, .12, .16, .16, 0)
    box(stone, 0, -.58, .14, .74, .20, .80, 0); box(hole, 0, -.69, .14, .44, .04, .56, 0, top=.8); box(tile, 0, -.60, .94, .86, .28, .08, 0); star((0, -.69, .82), .10, brass)
    for s in (-1, 1):
        for i in range(2): x = s * (.52 + i * .24); ring(brass, (x, -.56, .58), (0, -1, 0), .125, .05, 12); ring(painted, (x, -.60, .58), (0, -1, 0), .10, .03, 12); star((x, -.62, .58), .07, brass)
        rod(brass, (s * .50, -.62, .94), (s * .50, -.62, 1.62), .02, n=5); flag(cloth, s * .50, -.62, 1.60, s * .26, .40)
        green(s * .92, -.72, .10, .11)


def house():
    """A house around a small court, with a roof terrace and an awning."""
    box(stone, 0, 0, 0, 1.24, 1.20, .08, 0); box(linen, .16, .20, .08, .84, .72, .66, 0, top=.97); box(tile, .16, .20, .72, .86, .74, .05, 0); box(linen, -.38, .10, .08, .40, .92, .44, 0); box(brick, -.38, .10, .52, .43, .95, .05, 0)
    box(linen, .32, .34, .77, .46, .40, .46, 0, top=.96); box(tile, .32, .34, 1.20, .50, .44, .07, 0); box(window, .32, .13, .88, .12, .04, .20, 0)
    box(wood2, .08, -.165, .08, .20, .05, .38, 0); box(window, .40, -.165, .32, .14, .05, .20, 0); box(window, -.38, -.365, .22, .13, .05, .18, 0)
    sheet(cloth, [(-.12, -.14, .58), (.14, -.14, .60), (.40, -.14, .58)], [(-.12, -.50, .42), (.14, -.50, .44), (.40, -.50, .42)], n=3)
    for x in (-.10, .38): rod(wood, (x, -.49, .06), (x, -.49, .43), .018, n=5)
    green(-.42, -.50, .06, .10); green(-.06, .42, .77, .09); green(-.40, .30, .57, .08); cyl(brick, .50, -.42, .08, .07, .16, .05, n=8, bevel=0)


def square():
    """A fountain."""
    cyl(stone, 0, 0, 0, .74, .08, n=8, bevel=0, smooth=False); cyl(linen, 0, 0, .06, .58, .20, n=8, bevel=0, smooth=False); cyl(water, 0, 0, .25, .50, .02, n=8, bevel=0, smooth=False)
    cyl(linen, 0, 0, .20, .10, .46, .07, n=8, bevel=0); cyl(tile, 0, 0, .62, .10, .08, .27, n=12, bevel=0, smooth=False); cyl(water, 0, 0, .69, .24, .02, n=12, bevel=0)
    star((0, -.02, .95), .16, brass); star((0, .02, .95), .16, brass, (0, 1, 0)); rod(brass, (0, 0, .68), (0, 0, .85), .02, n=5)


civilization("city", {
    "runner": (runner, RUN_GAIT), "soldier": (soldier, WALK_GAIT), "shooter": (shooter, WALK_GAIT),
    "bomber": (bomber, WALK_GAIT), "medic": (medic, WALK_GAIT), "heavy": (heavy, (.26, .62, .12)),
    "leader": (leader, ROLL), "thrower": (thrower, HULK_GAIT),
    "raider": (raider, HORSE_GAIT), "pikeman": (pikeman, HULK_GAIT), "giant": (giant, GIANT_GAIT),
}, [hall, tower, healer, guard, house, square])
