"""The worker, the woodcutter and the quarrier: small people of the cult in a harness of
pneumatics. Its crane works for them, and their own hands help. See cult.py."""
from cult import *


def crew(p, tool, face):
    """tool: "claw", "saw" or "drill". face: which species."""
    busy = p.act is not None; saws = tool == "saw"
    wipe = p.do(0, None, [(0, 0), (.10, 0), (.18, 1), (.24, .7), (.30, 1), (.36, .7), (.44, 0)]); look = p.do(0, None, [(0, 0), (.48, 0), (.56, .7), (.72, .7), (.82, -.6), (.92, -.6)])
    push = p.do(0, [(0, .02), (.14, -.10), (.20, -.10), (.30, .34, "in"), (.46, .40), (.56, .22, "out"), (.70, .16), (.92, .02)] if saws else
                [(0, -.10), (.08, -.10), (.16, .28, "in"), (.24, .28), (.28, .10), (.32, .32, "in"), (.38, .32), (.42, .14), (.46, .38, "in"), (.60, .42), (.68, .42), (.82, -.05), (.90, -.10)])
    B = body(p, .52, .36, .10 + push, .24, .028, .035, turn=p.do(0, [(0, 0), (.14, .75), (.20, .75), (.30, .20, "in"), (.46, 0), (.56, -.70, "out"), (.70, -.75), (.92, 0)] if saws else [(0, 0), (.52, 0), (.62, .25), (.80, -.35), (.92, 0)]), drop=max(0, push) * .14)
    for s in (-1, 1):
        k, _ = leg(p, s, B.h(s * .11, 0, -.01), .19, (.09 * s if p.stands else 0) + .02, .27, .27, .090, hide, .25, shin=True, cut=gum)
        piston(B.h(s * .17, .11, .07), mix(B.h(s * .16, .06, -.01), k, .72), .030)      # it lifts the leg
    blob(hide, B.pel, .125, (1.2, .95, .8), B.Rp, .06, 10); collar(B.pel + V((0, 0, .07)), B.mid - B.pel, .135, .06)
    blob(paunch, B.mid, .15, (1.1, 1.0, 1.05), B.Rc, .06, 10); thorax(B, hide, gum, .56, few=True, spine=False)
    # An apron and shoulder plates in the color of its trade
    f = frame(B.c(0, -.145, -.05), B.way(0, -1, .02), B.way(0, 0, 1)); chip(tint, f, 0, -.02, 0, .23, .30, .04, .92); maw(f[0] + f[3] * .045 + f[2] * .03, f[3], .06, 7)
    H = turned(look, .10 - .15 * wipe + (.15 if busy else 0)); hd = B.c(0, -.07, .27); q = lambda *z: hd + H @ V(z); tube(hide, [B.c(0, .02, .12), hd], [.075, .065], 6)
    if face == "round":
        blob(hide, hd, .115, (1, 1.05, 1), H, .05, 10); eyes([q(-.05, -.105, .01), q(.05, -.105, .01), q(0, -.115, .045)], .024); tube(gum, [q(0, -.10, -.04), q(0, -.16, -.10), q(.03, -.13, -.17)], [.03, .026, .012], 5)
    elif face == "long":
        blob(pink, hd, .10, (.95, 1, 1), H, .05, 10); tube(pink, [q(0, -.05, -.02), q(0, -.17, -.05), q(0, -.25, -.12)], [.075, .055, .035], 7); eyes([q(-.075, -.07, .03), q(.075, -.07, .03)], .028)
    else:
        blob(grey, hd, .115, (1.25, .95, .9), H, .06, 10); eyes([q(-.10, -.085, .02), q(.10, -.085, .02)], .026); maw(q(0, -.11, -.03), H @ V((0, -1, 0)), .05, 6)
    ball(tint, *q(0, .01, .035), .135, (1.15 if face == "flat" else 1, 1, .85), H.to_euler(), seg=12, cut=0); box(tint, *q(0, -.10, .03), .24, .12, .025, 0, H.to_euler(), top=.8)
    # The pump, its tanks, and the crane over one shoulder
    tanks = []
    pump(B.c(0, .20, -.04), B.way(0, 1, 0), .28, .32, .06, up=B.way(0, 0, 1))
    for s in (-1, 1):
        tanks.append(sac(B.c(s * .10, .32, .08), .085, scale=(1, 1, 1.35)))
    base = B.c(.17, .16, .20)
    home = B.c(.25, -.34 + .03 * p.c, .30); up = V((.18, -.30, .78 if saws else .74)); at = lambda y, z: V((.14, y, z))
    if saws:                                  # it swings wide, bites into the trunk from the side, and slices through
        wide, bite, half, past = V((.80, -.12, .74)), V((.38, -.60, .64)), V((.06, -.68, .64)), V((-.52, -.46, .66))
        tip = p.do(home, [(0, up), (.14, wide), (.20, wide), (.30, bite, "in"), (.46, half), (.56, past, "out"), (.70, past), (.82, V((-.05, -.42, .84))), (.93, up)])
    else:                                     # it drives the drill in with three blows
        tip = p.do(home, [(0, up), (.08, up), (.16, at(-.48, .50), "in"), (.24, at(-.48, .48)), (.28, at(-.46, .62)), (.32, at(-.48, .46), "in"), (.38, at(-.48, .45)), (.42, at(-.46, .60)), (.46, at(-.48, .42), "in"), (.54, at(-.48, .40)), (.66, up), (.95, up)])
    e, w, ax = B.c(.17, .16, .20), 0, 0
    long = .08 if saws else 0; e = bend(base, tip, .40 + long, .42 + long, (.15, .25, 1)); w = (tip - e).normalized(); ax = V((1, 0, 0))
    ball(night, *base, .055, seg=7); rod(tint, base, e, .038, .030, n=6); rod(chrome, e, tip, .032, .026, n=6); hinge(e, ax, .048, .13)
    piston(base + B.way(0, .08, .04), mix(e, tip, .25) + V((0, .02, .06)), .034); piston(B.c(.17, -.02, .14), mix(base, e, .75), .034); feed(tanks[1], cuff(base, e, .62, .046, B.way(0, 1, 0), .05), .022, -.02)   # one tank drives the crane
    down = V((0, -.25, -1)).normalized(); collar(tip, down, .05, .08); spin = ((p.walk or 0) * 2 + (p.act or 0) * 11) * TAU / 8
    if tool == "claw":
        grip(tip, down, ax, .15 + .8 * dip if busy else .4, .62)
    elif tool == "saw":
        # The blade is carried upright and turned flat for the cut.
        n = p.do(V((1, 0, 0)), [(0, (1, 0, .05)), (.13, (0, .05, 1)), (.72, (0, .05, 1)), (.90, (1, 0, .05))]).normalized(); o = tip + down * .15
        u = n.cross(V((0, 1, .02))).normalized(); v = n.cross(u); rim = lambda a, k: o + (u * math.cos(a) + v * math.sin(a)) * k
        rod(bright, o - n * .012, o + n * .012, .19, n=16); rod(tint, o - n * .03, o + n * .03, .06, n=7); rod(chrome, tip, o, .035, n=6)
        for i in range(8):
            a = spin + i * TAU / 8; spike(bright, rim(a, .18), rim(a + .2, .25), .028)
        back = math.atan2((-down + V((0, .6, 0))).dot(v), (-down + V((0, .6, 0))).dot(u)); tube(chrome, [rim(back + t, .235) for t in (-1, -.35, .35, 1)], [.035] * 4, 6)
        if busy and .28 < p.act < .56:        # chips fly out on the side it came from
            for i in range(9):
                d = V((.9 - .3 * (i % 3), -.35 + .35 * (i % 4), .35 + .25 * (i % 3))).normalized(); k = .20 + .06 * ((i * 3 + int(p.act * 30)) % 5); c = V((.16, -.74, .52)); spike(old, c + d * k, c + d * (k + .13), .036)
    else:
        for h in (.16, .32, .46):             # splinters
            if busy and 0 <= p.act - h < .07:
                for i in range(8):
                    a = i * TAU / 8 + h * 9; d = V((math.cos(a), math.sin(a), .8)); k = .8 + (p.act - h) * 9; f0 = V((.14, -.54, .10)); spike(pale, f0 + d * .14 * k, f0 + d * .28 * k, .034)
        rod(chrome, tip, tip + down * .12, .075, .085, n=8); rod(tint, tip + down * .10, tip + down * .14, .095, n=8); cone = tip + down * .14; spike(bright, cone, cone + down * .28, .088)
        for i in range(6):
            a = spin + i * 1.15; t = i / 6; r = .092 * (1 - t); ball(night, *(cone + down * .27 * t + V((math.cos(a) * r, math.sin(a) * r, 0))), .020 * (1.2 - t), seg=5)
    # What it was born with
    skin_ = {"round": hide, "long": pink, "flat": grey}[face]
    for s in (-1, 1):
        sh = B.c(s * .20, 0, .06); wr = hang(p, s, sh, .09, .15, .24, .14)
        if busy:                              # its hands hold the stone or the tool
            wr = V((-.20, -.42, .44)) if s < 0 and not saws else mix(e, tip, .80 if s > 0 else .50) + V((.06 * s, .02, -.02))
            if s < 0 and not saws:            # and one throws what came loose into its bag
                low = V((-.10, -.44, .24)); bag = B.c(-.16, .20, .34); wr = p.do(wr, [(0, wr), (.52, wr), (.60, low), (.66, low), (.80, bag), (.86, bag), (.95, wr)])
                if .60 < p.act < .84:
                    ball(pale, *(wr + V((0, -.02, -.10 if p.act < .72 else .10))), .095, lump=.35, seg=7)
        elif s < 0 and wipe:
            wr = mix(wr, q(-.06 - .10 * wipe, -.17, .06), min(1, wipe * 1.4))
        e2, w2, a2 = brawn(gum, sh, wr, .235, .235, (s, .6, -.1), .064, B.way(s, 0, .3), cap=skin_, fore=skin_, steel=s < 0, few=True); hand(skin_, wr, w2, a2, .10, 3, .6, .2, thumb=False)
        pad = blob(tint, sh + B.way(s * .02, 0, .055), .092, (1.1, 1.1, .6), B.Rc, 0, 8)
        if s < 0:                             # and the other its own arm
            feed(tanks[0], land(pad, B.way(-.2, .7, .7)), .022, -.02)


def builder(p):
    """The worker. Its crane takes a plate from the rack on its back, swings it over its shoulder and
    presses it into place. Then it hammers it down with three blows."""
    hits = (.60, .73, .86)
    def beat(up, down, rest):                 # what follows the hammer
        out = [(0, rest), (.46, rest)]
        for h in hits:
            out += [(h - .05, up), (h, down, "in"), (h + .03, down)]
        return out + [(.97, rest)]
    look = [(0, 0), (.08, 0), (.16, .8), (.34, .8), (.44, -.7), (.62, -.7), (.72, 0)]
    tap = [(0, 0), (.74, 0), (.80, 1), (.84, 0, "in"), (.90, 1), (.94, 0, "in")]
    bow = p.do(.10, beat(.12, .46, .22)); drop = p.do(0, [(0, .02), (.14, .10), (.24, 0), (.40, .14), (.90, .14)])
    B = body(p, .52, .36, .08, .22, .035, .035, p.do(0, [(0, .25), (.10, .25), (.36, -.1), (.50, 0), (.90, 0)], [(a, b * .3) for a, b, *_ in look]), bow, 0, drop)
    for s in (-1, 1):
        k, _ = leg(p, s, B.h(s * .11, 0, -.01), .19, (.10 * s if p.stands else 0) + .02, .27, .27, .090, hide, .25, shin=True, cut=gum)
        piston(B.h(s * .17, .11, .07), mix(B.h(s * .16, .06, -.01), k, .72), .030)      # it lifts the leg
    blob(hide, B.pel, .125, (1.2, .95, .8), B.Rp, .06, 10); collar(B.pel + V((0, 0, .07)), B.mid - B.pel, .135, .06)
    blob(paunch, B.mid, .15, (1.1, 1.0, 1.05), B.Rc, .06, 10); thorax(B, hide, gum, .56, few=True, spine=False)
    f = frame(B.c(0, -.145, -.05), B.way(0, -1, .02), B.way(0, 0, 1)); chip(tint, f, 0, -.02, 0, .23, .30, .04, .92); maw(f[0] + f[3] * .045 + f[2] * .03, f[3], .06, 7)
    curtain(dyed, B.h(-.14, -.13, .07), B.h(.14, -.13, .07), .27, 2, .020, .03, B.Rp @ V((0, -1, 0)), .2)
    H = turned(p.do(0, [(0, .5), (.10, .5), (.30, 0), (.90, 0)], look), p.do(.05, [(0, 0), (.10, 0), (.36, .45), (.90, .45)], [(0, .05)])); hd = B.c(0, -.07, .27); q = lambda *z: hd + H @ V(z); tube(hide, [B.c(0, .02, .12), hd], [.075, .065], 6)
    blob(hide, hd, .115, (1, 1.05, 1), H, .05, 10); eyes([q(-.05, -.105, .01), q(.05, -.105, .01), q(0, -.115, .045)], .024); tube(gum, [q(0, -.10, -.04), q(0, -.16, -.10), q(.03, -.13, -.17)], [.03, .026, .012], 5)
    ball(tint, *q(0, .01, .035), .135, (1, 1, .85), H.to_euler(), seg=12, cut=0); box(tint, *q(0, -.10, .03), .24, .12, .025, 0, H.to_euler(), top=.8)
    # The pump with its tanks, and the rack of plates below them
    tanks = []
    pump(B.c(0, .20, .02), B.way(0, 1, 0), .28, .26, .06, up=B.way(0, 0, 1))
    for s in (-1, 1):
        tanks.append(sac(B.c(s * .12, .27, .12), .075, scale=(1, 1, 1.3)))
    rack = lambda z: B.c(.02, .38, z)
    def plate(c, out, up, k=1.0):
        g = frame(c, out, up); chip(plank, g, 0, 0, -.045, .36 * k, .25 * k, .09); chip(carved2, g, .12 * k, 0, .046, .05, .26 * k, .02); chip(carved2, g, -.12 * k, 0, .046, .05, .26 * k, .02); chip(night, g, 0, 0, -.057, .24 * k, .18 * k, .012)
    f = frame(rack(-.27), B.way(0, 0, 1), B.way(0, 1, 0)); chip(chrome, f, 0, 0, -.03, .42, .30, .05)
    for s in (-1, 1):
        rod(chrome, rack(-.27) + B.way(s * .20, .12, 0), rack(.02) + B.way(s * .20, .12, 0), .018, n=5)
    for i in range(3 if p.act is None or p.act < .06 or p.act > .92 else 2):
        plate(rack(-.17 + .11 * i), B.way(0, 0, 1), B.way(0, 1, 0))
    # The crane, and what it holds
    base, spot = B.c(.17, .14, .18), V((.02, -.60, .09))
    high = B.c(.24, .30, .62); top = rack(.24)
    tip = p.do(high, [(0, top + V((0, 0, .02))), (.06, top), (.10, top), (.22, B.c(.16, .02, .74)), (.36, spot + V((0, .02, .36)), "out"), (.42, spot + V((0, 0, .21)), "in"), (.48, spot + V((0, 0, .21))), (.58, B.c(.34, .02, .60)), (.88, B.c(.34, .02, .60))], [(0, high)])
    e = bend(base, tip, .42, .46, (.35, .25, 1)); ax = V((1, 0, 0))
    ball(night, *base, .055, seg=7); rod(tint, base, e, .044, .034, n=6); rod(chrome, e, tip, .036, .028, n=6); hinge(e, ax, .054, .14)
    piston(base + B.way(0, .08, .04), mix(e, tip, .30) + V((0, .02, .05)), .034); feed(tanks[1], cuff(base, e, .62, .046, B.way(0, 1, 0), .05), .022, -.02)   # one tank drives the crane
    down = p.do(V((0, -.1, -1)), [(0, B.way(0, 0, -1)), (.10, B.way(0, 0, -1)), (.22, (0, .5, -.9)), (.36, (0, -.1, -1)), (.48, (0, 0, -1)), (.60, (0, -.2, -1)), (.88, (0, -.2, -1))])
    grip(tip, down, ax, p.do(.3, [(0, 0), (.06, 0), (.10, .8), (.43, .8), (.48, 0), (.60, .6), (.88, .6)]), .58)
    if p.act is not None:
        if .08 < p.act < .43:
            plate(tip + down.normalized() * .24, -down, (0, 1, 0))
        elif .43 <= p.act:
            sunk = sum(.03 for h in hits if p.act >= h); plate(spot - V((0, 0, sunk + max(0, p.act - .93) * .6)), (0, 0, 1), (0, 1, 0))
            for h in hits:
                if 0 <= p.act - h < .05:
                    for i in range(8):
                        a = i * TAU / 8 + .3; d = V((math.cos(a), math.sin(a), .55)); k = .7 if p.act - h < .025 else 1
                        spike(orange, spot + d * .15 * k, spot + d * .34 * k, .022)
    # Its hands: one steadies the plate, and the other has the hammer
    for s in (-1, 1):
        sh = B.c(s * .20, 0, .06); swing = hang(p, s, sh, .09, .17, .22, .16)
        if s < 0:
            wr = p.do(swing, [(0, (-.26, -.24, .56)), (.30, (-.26, -.24, .56)), (.44, (-.17, -.46, .26)), (.92, (-.17, -.46, .26))], [(0, (-.06, -.32, .62))])
        else:
            wr = p.do(swing, beat(V((.30, -.14, 1.06)), V((.11, -.42, .38)), V((.28, -.26, .60))), [(a, V((.10, -.34, .70 + .13 * b))) for a, b, *_ in tap])
        e2, w2, a2 = brawn(gum, sh, wr, .245, .245, (s, .6, -.1), .064, B.way(s, 0, .3), cap=hide, fore=hide, steel=s < 0, few=True); hand(hide, wr, w2, a2, .10, 3, .8 if s > 0 else .3, .2, thumb=False)
        pad = blob(tint, sh + B.way(s * .02, 0, .055), .092, (1.1, 1.1, .6), B.Rc, 0, 8)
        if s < 0:                             # and the other its own arm
            feed(tanks[0], land(pad, B.way(-.2, .7, .7)), .022, -.02)
        if s > 0:
            o = p.do(V((0, -1, .35)), beat(V((-.1, .35, 1)), V((-.25, -1, -.12)), V((0, -1, .5))), [(0, (-1, -.25, .15))]).normalized(); c = wr + V((0, 0, -.05)); far = c + o * .24
            rod(chrome, c - o * .06, far, .020, n=5); side = o.cross(V((1, 0, 0))).normalized(); rod(night, far - side * .10, far + side * .10, .060, n=8); rod(tint, far - side * .035, far + side * .035, .066, n=8)


person("worker", builder, (.32, .48, .13), "work", 12, 30, idles=10, wears={hide: "warts", paunch: "veins", **FLESH})
for name, tool, face, skins in (("woodcutter", "saw", "long", {hide: "stripes", pink: "veins"}), ("quarrier", "drill", "flat", {hide: "folds", grey: "folds"})):
    person(name, lambda p, t=tool, f=face: crew(p, t, f), (.32, .48, .13), "work", 12, 24, idles=10, wears={**skins, paunch: "veins", **FLESH})
