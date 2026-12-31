"""The player's fighting units: the people of the cult, each of another species. See cult.py.

What an upgrade adds is made inside p.graft, from the same joints as the rest."""
from cult import *


def mauler(p):
    """A hunched brute whose belly is its mouth, with a hydraulic claw for an arm. It walks on the
    claw like on a crutch. A blow: it grabs, tears loose, stuffs that into its belly, and winds up."""
    turn = p.do(0, [(0, -.62), (.12, -.62), (.32, .10), (.46, .06), (.70, .72), (.84, .80)], [(0, 0), (.10, 0), (.18, .28), (.38, .28), (.48, -.26), (.70, -.26), (.80, 0)])
    bow = p.do(.10 - .10 * p.c, [(0, .48), (.12, .52), (.32, -.10), (.46, .22), (.70, -.26), (.84, -.32)], [(0, .12)])
    B = body(p, .60, .46, .30, .12, .045, .07, turn, bow, p.do(0, [(0, -.24), (.12, -.24), (.32, .06), (.46, 0), (.70, .12), (.84, .14)]), p.do(0, [(0, .10), (.12, .11), (.32, .02), (.46, .05), (.70, .02), (.84, .06)], [(0, .03)]))
    fed = p.do(0, [(0, 0), (.40, 0), (.50, 1), (.66, .6), (.90, 0)])
    for s in (-1, 1):
        step_ = p.do(0, [(0, -.30), (.18, -.30), (.36, 0), (.84, 0)]) if s > 0 else 0
        leg(p, s, B.h(s * .15, 0, -.02), .23, (.14 * s if p.stands else 0) + .02 + step_, .31, .29, .125, tskin, .27, cut=gum, raised=p.do(0, [(0, 0), (.18, 0), (.27, .07), (.36, 0), (.84, 0), (.92, .14)]) if s > 0 else 0)
    # Its belly is one soft glob. All that works is of muscles, with dark clefts between them
    blob(paunch, B.pel, .19, (1.15, .9, .75), B.Rp, .08, 12); collar(B.pel + V((0, 0, .09)), B.mid - B.pel, .205, .06)
    blob(cleft, B.c(0, .02, -.02), .25, (1.30, .84, .95), B.Rc, 0, 12)
    for s in (-1, 1):
        for m, a, c, thick, o in ((gum, (.05, .06, .30), (.40, .04, .16), .115, (.1, .1, 1)), (gum, (.04, .20, .20), (.40, .13, .09), .115, (.1, 1, .8)),   # neck and shoulder blades
                                  (gum, (.04, .27, .03), (.38, .18, -.03), .105, (.1, 1, .2)), (tskin, (.07, .20, -.30), (.37, .10, -.08), .14, (.7, 1, 0)),   # down its back
                                  (tskin, (.02, -.21, .06), (.38, -.10, .08), .155, (0, -1, .5))):    # chest
            strand(m, B.c(s * a[0], *a[1:]), B.c(s * c[0], *c[1:]), thick, B.way(s * o[0], *o[1:]), .75, .30, .56, .22, 6, 6)
    for i in range(4):                        # the spine that they are tied to
        q = V((0, (.12, .22, .27, .26)[i], (.27, .18, .05, -.08)[i])); strand(bone, B.c(*(q + V((0, -.02, .06)))), B.c(*(q - V((0, -.02, .06)))), .055, B.way(0, 1, .4), 1, .2, .5, .4, 6, 4)
    m = B.mid + B.way(0, -.24, .04)
    chew = p.do(.55, [(0, .5), (.16, .5), (.28, 1.25), (.40, 1.25), (.46, 0, "in"), (.54, .45), (.61, .05), (.70, .5)], [(0, .55), (.80, .55), (.84, 1), (.87, .1, "in"), (.91, .8), (.94, .1, "in")])
    blob(paunch, m + V((0, .10, 0)), .19 + .05 * fed, (1.25, .9, 1.05), B.Rc, .08, 13)
    m += B.way(0, -.05 * fed, 0); maw(m, B.way(0, -1, -.02), .165 + .035 * min(chew, 1), 10, chew); drip(m + B.way(.05, -.07, -.13), .13, .02)
    # A rag at its front under a belt of chrome
    curtain(dyed, B.h(-.17, -.215, .10), B.h(.17, -.215, .10), .36, 3, .030, .03, B.Rp @ V((0, -1, 0)), .25)
    tube(chrome, [B.h(.23 * math.cos(a), .20 * math.sin(a), .11) for a in [i * math.tau / 7 for i in range(8)]], [.028] * 8, 6)
    # Its head is sunk between the shoulders, and looks ahead whatever they do
    H = turned(p.do(0, [(0, -.25), (.32, .1), (.46, 0), (.84, .2)], [(0, 0), (.08, 0), (.15, .75), (.36, .75), (.46, -.75), (.68, -.75), (.78, 0)]), p.do(.05, [(0, .30), (.32, .1), (.40, .5), (.50, .5), (.84, -.05)], [(0, .1)])); hc = B.c(0, -.20, .20); q = lambda *z: hc + H @ V(z)
    tube(tskin, [B.c(0, .02, .14), hc], [.15, .11], 7); blob(tskin, hc, .135, (.9, 1.1, 1), H, .06, 11)
    box(chrome, *q(0, -.03, .055), .25, .25, .08, 0, H.to_euler(), top=.72); box(night, *q(0, -.135, .045), .19, .05, .035, 0, H.to_euler())
    eyes([q(-.06, -.145, .03), q(0, -.155, .035), q(.06, -.145, .03)], .024)
    for i in (-1, 0, 1):
        tube(gum, [q(.06 * i, -.12, -.05), q(.07 * i, -.17, -.10), q(.08 * i, -.13, -.17)], [.03, .026, .012], 5)
    sh = B.c(.40, 0, .05); back, up = p.foot(); lean = V((.46, -.50, .43)); eat = m + V((.30, -.26, .06))
    wr = p.do(V((.46, -.46 + back, .43 + up * 1.5)), [(0, (.16, -.90, .66)), (.12, (.12, -.86, .60)), (.32, (.40, -.62, 1.02)), (.42, eat), (.50, eat), (.70, (.74, .16, 1.32)), (.84, (.72, .24, 1.38)), (.92, (.62, -.40, 1.25), "in")], [(0, lean)])
    e, w, ax = brawn(gum, sh, wr, .38, .38, (1, .7, .1), .125, B.way(1, 0, .2), cap=tskin); rams(sh, e, w, wr, ax)
    greeble(B.c(.42, .02, .19), B.way(.5, -.05, 1), .27, .30, .05, 3, 7, up=B.way(0, 1, 0))
    inn = ax.cross(w).normalized(); inn = inn if inn.y < 0 else -inn
    h = p.do(V((0, -.10 - .9 * back, -1)), [(0, (-.15, -1, -.25)), (.12, (-.15, -1, -.30)), (.32, (-.3, -.9, .5)), (.42, (-.95, .55, -.1)), (.50, (-.95, .55, -.1)), (.70, (.35, -.5, .8)), (.84, (.35, -.4, .9)), (.92, (0, -1, .5))], [(0, (0, -.10, -1))])
    grip(wr, h, ax, p.do(1, [(0, 0), (.05, 1, "in"), (.40, 1), (.48, .1), (.70, -.35), (.92, -.35)], [(0, 1)]), 1.12)
    if p.act is not None and .04 < p.act < .47:   # what it has torn off
        blob(gum, wr + h.normalized() * .46, .14 - .07 * ease((p.act - .38) / .09), (1, 1.3, 1), B.Rc, .3, 8); drip(wr + h.normalized() * .46, .20, .03)
    ls = B.c(-.40, 0, .05); lr = hang(p, -1, ls, .10, .22, .48, .18)
    lh = p.do(lr, [(0, (-.72, .22, .80)), (.12, (-.72, .22, .80)), (.32, (-.55, -.35, .62)), (.46, (-.55, -.35, .62)), (.70, (-.30, -.72, .98)), (.84, (-.28, -.74, 1.0))], [(0, (-.50, -.30, .52))])
    e2, w2, a2 = brawn(gum, ls, lh, .37, .37, (-1, .7, .1), .115, B.way(-1, 0, .2), deep, tskin, tskin, steel=False)
    hold = dict(curl=p.do(.6, [(0, .9), (.46, .9), (.70, .15)]), flex=.2 - .35 * p.s); hand(tskin, lh, w2, a2, .16, 3, **hold)
    sac(B.c(0, .30, -.20), .13)
    slop(B.c(.10, .31, -.18), e + V((0, .05, 0)), .034, .13)
    with p.graft("1"):                        # Iron Fists
        h = h.normalized()
        for t in (-1, 1):
            greeble(wr + h * .16 + ax * t * .15, ax * t, .20, .20, .03, 60 + t, 3, up=h)
            for i in (-1, 1):
                spike(bright, wr + h * .16 + ax * t * .16 + inn * i * .06, wr + h * .30 + ax * t * .34 + inn * i * .10, .05)
        collar(mix(e2, lh, .72), w2, .10, .16); hand(tskin, lh, w2, a2, .17, 3, tip=chrome, long=1.45, **hold)
    with p.graft("2"):                        # Hide
        for s in (-1, 1):
            for a, c, o in (((.06, .24, .23), (.45, .16, .10), (.1, 1, .8)), ((.06, .31, .04), (.42, .21, -.04), (.1, 1, .2))):   # along the muscles, so that they still show
                strand(old, B.c(s * a[0], *a[1:]), B.c(s * c[0], *c[1:]), .135, B.way(s * o[0], *o[1:]), .70, .30, .56, .30, 8, 6)
        for a, c in (((.22, .20), (.42, .36)), ((.28, .06), (.50, .16)), ((.27, -.07), (.47, -.03))):
            spike(bone, B.c(0, *a), B.c(0, *c), .06)
    with p.graft("3a"):                       # Frenzy
        for s in (-1, 1):
            blob(red, B.c(s * .27, .34, .14), .10, (1, 1, 1.4), B.Rc, .06, 8); collar(B.c(s * .27, .34, .26), B.way(0, 0, 1), .07, .05)
            tube(red, [B.c(s * .27, .34, .27), B.c(s * .24, .14, .40), q(s * .10, .05, .10)], [.03, .036, .026], 6); spike(bright, B.c(s * .46, .05, .20), B.c(s * .60, .16, .46), .04)
    with p.graft("3b"):                       # Wall of Flesh
        for s in (-1, 1):
            blob(paunch, B.c(s * .25, -.08, -.24), .21, (.95, 1.15, 1.1), B.Rc, .10, 9); blob(tskin, B.h(s * .17, .02, -.02), .17, (1, 1.2, 1), B.Rp, .1, 8)
        blob(paunch, B.h(0, .12, .10), .23, (1.35, .85, .8), B.Rp, .10, 10); maw(B.c(-.33, -.27, -.17), B.way(-.5, -1, .3), .085, 7)


def spitter(p):
    """A potbelly full of acid. It breathes in until it bulges, chokes a gulp up its neck, and
    presses it out with both hands. It carries the belly when it walks, and pats it when idle."""
    pat = [(0, 0), (.30, 0), (.34, 1, "in"), (.42, 0), (.46, 1, "in"), (.56, 0)]
    puff = p.do(0, [(0, -.085), (.14, -.085), (.40, -.02), (.66, .085), (.84, .09), (.92, .03)], [(a, b * -.03) for a, b, *_ in pat])
    B = body(p, .60, .44, .05, .14, .045, .06, 0, p.do(-.10, [(0, .62), (.14, .62), (.36, .05), (.66, -.42), (.84, -.50)], [(0, -.08)]), p.do(0, [(0, -.16), (.14, -.16), (.36, 0), (.66, .10), (.84, .12)]), p.do(0, [(0, .08), (.14, .08), (.36, .02), (.66, 0), (.84, .09)], [(0, 0), (.70, 0), (.78, .03), (.92, .03)]))
    for s in (-1, 1):
        leg(p, s, B.h(s * .11, .02, -.03), .17, (.10 * s if p.stands else 0) + .02, .31, .29, .085, pink, .23, boot=False)
    blob(pink, B.pel, .155, (1.1, .95, .8), B.Rp, .06, 11)
    g = B.mid + V((0, -.09 + .02 * p.c, .02 * p.sway(0, 2))); r = .235 + puff
    ball(goo, *g, r, (1.05, 1, 1), lump=.12, seg=14)
    for i in range(5):                        # ribs that no longer close over it
        a = -.95 + i * .475; edge = i in (0, 4)
        tube(pink, [g + V((math.sin(a) * r * .7, -math.cos(a) * r * .55, -r * .85)), g + V((math.sin(a) * r * 1.05, -math.cos(a) * r * 1.03, -.03)),
                    g + V((math.sin(a) * r * (.75 if edge else .98), -math.cos(a) * r * (.60 if edge else .98), r * (.85 if edge else .30)))], [.045, .032, .03 if edge else .012], 6)
    blob(pink, B.c(0, .02, -.02), .19, (1.18, .8, .8), B.Rc, .08, 12); greeble(B.c(0, .17, -.03), B.way(0, 1, .1), .30, .30, .05, 5, 8)
    hd = p.do(B.c(0, -.13 + .02 * p.c, .34), [(0, B.c(0, -.24, .42)), (.14, B.c(0, -.22, .40)), (.36, B.c(0, -.16, .30)), (.66, B.c(0, .04, .34)), (.84, B.c(0, .10, .30))], [(0, B.c(0, -.13, .34))])
    n0 = B.c(0, -.02, .10); nm = mix(n0, hd, .55) + V((0, .05, .02)); tube(tskin, [n0, nm, hd], [.10, .075, .075], 9)
    gulp = p.do(-1, [(0, -1), (.58, -1), (.59, 0), (.80, .8), (.90, 1)])
    if gulp >= 0:
        ball(goo, *(mix(n0, nm, gulp * 2) if gulp < .5 else mix(nm, hd, gulp * 2 - 1)), .135, lump=.1, seg=10)
    full = p.do(1, [(0, .95), (.14, .95), (.36, 1), (.74, 1), (.84, 1.45), (.93, 1.5)])
    H = turned(p.do(0, None, [(0, 0), (.05, 0), (.12, .7), (.26, .7), (.34, 0), (.60, 0), (.68, -.7), (.84, -.7), (.94, 0)]), p.do(.05, [(0, -.35), (.14, -.30), (.36, .35), (.66, -.35), (.84, -.55)], [(0, .05), (.28, .05), (.36, .45), (.54, .45), (.62, .05)])); q = lambda *z: hd + H @ V(z)
    blob(tskin, q(0, 0, .03), .115 * full, (.95, 1.15, .95), H, .06, 11); m = q(0, -.16 * (1 + (full - 1) * .4), -.01)
    rod(chrome, q(0, -.07, 0), m, .06, .092, n=8); maw(m, H @ V((0, -1, -.05)), .085, 8, p.do(.6, [(0, 1.2), (.14, 1.2), (.30, .1), (.40, 1), (.62, 1), (.70, 0), (.92, 0), (.97, 1.2)])); drip(m + V((0, 0, -.085)), .13, .02)
    if p.act is not None and p.act < .12:     # the last of it leaves its mouth
        o = H @ V((0, -1, -.05)); tube(goo, [m, m + o * .22, m + o * (.40 + p.act * 2)], [.075, .05, .015], 7)
    eyes([q(-.075, -.08, .09), q(.075, -.08, .09)], .026); box(chrome, *q(0, .05, .085), .15, .16, .06, 0, H.to_euler(), top=.7)
    for s in (-1, 1):
        hold = g + V((s * (r * 1.02 + .05), -r * .50 + .06, -.06))
        wr = hold + V((s * .03, p.c * s * -.05, .02 * p.s)); squeeze = g + V((s * (r * .55 + .05), -r * 1.0 - .02, 0)); wide = hold + V((s * .16, .02, .02))
        wr = p.do(wr, [(0, squeeze), (.14, squeeze), (.36, hold), (.66, hold), (.80, wide), (.88, wide)], [(a, wr + V((s * .02, -.10, .16)) * (1 - b) if s > 0 and a > .1 and a < .5 else wr) for a, b, *_ in pat])
        arm(pink, B.c(s * .23, 0, .03), wr, .27, .27, (s, .5, -.1), .062, steel=False); hand(pink, wr, V((-s * .55, -1, -.1)), (0, 0, 1), .12, 3, .45 if s < 0 else -.45, 0, thumb=False)
        t = B.c(s * .19, .08, .12); o = B.way(s * .4, -.4, .8).normalized()
        tube(tskin, [B.c(s * .14, .06, .04), t], [.06, .045], 7); rod(chrome, t, t + o * .13, .04, .07, n=8); rod(goo, t + o * .125, t + o * .135, .052, n=7)
        slop(B.c(s * .10, .20, -.10), B.h(s * .12, .10, 0), .028, -.02, False)
    with p.graft("1"):                        # Bile
        for s in (-1, 1):
            sac(B.c(s * .20, .22, .02), .115)
        for i in range(3):
            blister(g + V((-.12 + .12 * i, -r * .95, .06 + .05 * (i % 2))), .055, (0, -1, .2))
    with p.graft("2"):                        # Long Throat
        o = H @ V((0, -1, -.06)); rod(chrome, m + o * .02, m + o * .30, .060, .050, n=8); rod(night, m + o * .12, m + o * .16, .068, n=8); rod(tint, m + o * .28, m + o * .36, .075, n=8); rod(goo, m + o * .355, m + o * .365, .05, n=7)
        piston(q(0, .06, .13), m + o * .24 + V((0, 0, .06)), .024)
    with p.graft("3a"):                       # Acid
        for s in (-1, 1):
            for i in range(2):
                a = B.c(s * (.10 + .13 * i), .24, .06 - .10 * i); rod(goo, a, a + B.way(0, .06, .24), .05, n=8); collar(a + B.way(0, .06, .25), B.way(0, .06, .24), .06, .05); collar(a, B.way(0, .06, .24), .06, .04)
            drip(m + V((s * .06, -.02, -.07)), .22, .026)
    with p.graft("3b"):                       # Volley
        h2 = hd + V((.24, .06, -.06)); tube(tskin, [n0 + B.way(.06, 0, 0), mix(n0, h2, .55) + V((.06, .05, 0)), h2], [.08, .06, .065], 8); blob(tskin, h2, .09, (.95, 1.1, .95), H, .06, 9)
        maw(h2 + H @ V((0, -.11, 0)), H @ V((.15, -1, -.05)), .068, 7); eyes([h2 + H @ V((s * .05, -.06, .07)) for s in (-1, 1)], .02)


def marksman(p):
    """A gaunt shooter with a rifle for a head, so heavy that both of its hands hold it up."""
    look = p.do(0, None, [(0, 0), (.08, 0), (.18, .75), (.42, .75), (.56, -.65), (.84, -.65), (.94, 0)])
    B = body(p, .78, .36, .22, .18, .03, .035, p.do(0, [(0, .16, "in"), (.06, .20), (.20, .06), (.56, .06), (.68, 0)]) + look * .4, p.do(0, [(0, -.24, "in"), (.06, -.28), (.20, -.10), (.56, -.10), (.68, .08), (.96, .08)]),
             p.do(0, [(0, .10, "in"), (.06, .12), (.20, .02), (.68, 0)]), p.do(0, [(0, .05), (.20, 0), (.56, 0), (.68, .08), (.96, .08)], [(0, .04)]))
    for s in (-1, 1):
        leg(p, s, B.h(s * .085, .02, -.02), .14, .14 * s if p.stands else 0, .34, .32, .062, sallow, .20, shin=True, high=True)
    blob(sallow, B.pel, .105, (1.15, .9, .8), B.Rp, .05, 10); tube(tskin, [B.pel, B.mid, B.ch], [.075, .065, .10], 8); blob(tskin, B.ch, .145, (1.15, .85, .95), B.Rc, .06, 12)
    for i in range(3):
        tube(sallow, [B.c(-.15, .03, .04 - .07 * i), B.c(0, -.13 + .012 * i, .01 - .07 * i), B.c(.15, .03, .04 - .07 * i)], [.014, .026, .014], 5)
    blob(goo, B.h(0, .16, .08), .095, (.9, 1.2, 1.05), B.Rp, .1, 9); collar(B.h(0, .10, .10), (0, 1, -.2), .075, .04)
    for s in (-1, 1):
        for j in (0, 1):
            k = B.c(s * (.30 + .03 * p.c), .28, .24 - .24 * j)
            tube(sallow, [B.c(s * .09, .10, .06 - .12 * j), k], [.034, .022], 5); rod(chrome, k, B.c(s * (.36 - .03 * p.c), .10, .02 - .24 * j), .018, .004, n=5)
    H = turned(look, p.do(.03, [(0, -.20, "in"), (.06, -.26), (.20, -.42), (.56, -.42), (.68, .03), (.96, .03)], [(0, .10)])); hd = B.c(0, -.06, .24); hd.x *= .6; E = H.to_euler(); q = lambda *z: hd + H @ V(z)
    # The neck swells into the gun: flesh around the breech, one eye for a scope, and a mouth for a muzzle
    b, m = q(0, -.30, 0), q(0, -.88, 0); u = (m - b).normalized()
    tube(sallow, [B.c(0, .03, .07), B.c(0, .05, .17), q(0, .06, -.03), q(0, -.04, -.02)], [.062, .058, .075, .085], 9)
    box(chrome, *q(0, -.12, -.085), .155, .38, .17, 0, E, topy=.92); box(night, *q(0, -.12, -.03), .165, .30, .035, 0, E); box(tint, *q(0, -.13, .075), .11, .30, .035, 0, E)
    tube(tskin, [q(0, .11, .0), q(0, .02, -.065), q(0, -.16, -.085), q(0, -.33, -.055), q(0, -.46, -.030)], [.050, .082, .072, .052, .018], 8)
    for s in (-1, 1):
        greeble(q(s * .078, -.13, .01), H @ V((s, 0, 0)), .30, .11, .012, 8 + s, 5, tinted=False)
        tube(tskin, [q(s * .05, .06, .03), q(s * .088, -.06, -.01), q(s * .075, -.22, .02), q(s * .045, -.36, .01)], [.034, .026, .022, .008], 6)
    rod(chrome, q(0, .07, 0), q(0, .15, 0), .072, .052, n=8); rod(night, q(0, .15, 0), q(0, .165, 0), .040, n=8)
    rod(chrome, b + u * .02, mix(b, m, .42), .054, .046, n=9); rod(dark, mix(b, m, .40), m, .034, n=9)
    for k in range(3): collar(mix(b, m, .10 + .13 * k), u, .062, .022)
    rod(tint, m - u * .13, m - u * .06, .050, n=8); rod(chrome, m - u * .06, m, .042, .066, n=9); maw(m, u, .062, 7, p.do(.5, [(0, 1.2), (.10, 1.0), (.24, .4)]))
    rod(chrome, q(0, .02, .165), q(0, -.09, .165), .050, .082, n=9); box(chrome, *q(0, -.03, .08), .05, .08, .06, 0, E); ball(eye, *q(0, -.095, .165), .070, seg=10); rod(pit, q(0, -.140, .165), q(0, -.162, .165), .028, n=7)

    def clasp(o, s, r, k=.085):
        """A hand under the gun at o, with fingers that close around it from the side s."""
        x, z = H @ V((s, 0, 0)), H @ V((0, 0, 1)); palm = o - z * (r + k * .30)
        blob(sallow, palm, k * .52, (1.15, 1.25, .62), H, .06, 10)
        for i in range(3):
            c = u * (i - 1) * k * .46; g = [palm + c + x * k * .35, o + c + x * (r + k * .24) - z * r * .35, o + c + x * (r * .75 + k * .14) + z * (r * .75 + k * .12), o + c - x * r * .10 + z * (r + k * .20)]
            tube(sallow, g, [k * .22, k * .22, k * .19, k * .14], 7); spike(bone, g[3], g[3] - x * k * .42 - z * k * .06, k * .13)
        g = [palm - x * k * .30 - u * k * .30, o - x * (r + k * .24) - u * k * .10, o - x * (r * .8 + k * .12) + z * r * .7]; tube(sallow, g, [k * .23, k * .22, k * .15], 7)
        return palm - z * k * .30

    grab = {}
    for s in (-1, 1):
        o = mix(b, m, .60 if s < 0 else .22); r = .036 if s < 0 else .058
        away = s > 0 and p.act is not None and .13 < p.act < .63
        at = clasp(o, s, r) if not away else o - H @ V((0, 0, r + .06))
        wr = at if s < 0 else p.do(at, [(0, at), (.12, at), (.22, q(.14, -.20, .03)), (.28, q(.14, -.20, .05)), (.40, q(.19, .08, .06), "in"), (.46, q(.19, .08, .06)), (.54, q(.14, -.20, .03), "in"), (.64, at)])
        grab[s] = arm(sallow, B.c(s * .155, 0, .06), wr, .28, .28, (s * .75, .10, -.8), .044) + (wr,); collar(wr, grab[s][1], .036, .035)
        if away: hand(sallow, wr, *grab[s][1:3], .085, 3, .7, .2)
    if p.act is not None and .38 < p.act < .66:   # the spent shell
        u_ = (p.act - .38) / .28; o = q(.16 + .55 * u_, -.10, .10 + .55 * u_ - 1.1 * u_ * u_); rod(orange, o, o + V((math.cos(9 * u_) * .11, 0, math.sin(9 * u_) * .11)), .035, n=6)
    slop(B.h(0, .20, .16), q(0, .15, -.02), .030, -.10, False); slop(B.c(.05, .02, -.08), q(.05, -.10, -.09), .026, .10)
    with p.graft("1"):                        # Rifled Barrel
        rod(bright, m - u * .10, m + u * .24, .030, n=7); rod(tint, m + u * .20, m + u * .32, .055, n=8); rod(night, m + u * .315, m + u * .325, .035, n=7)
        for s in (-1, 1):
            rod(chrome, b + u * .22, b + u * .16 + V((s * .10, 0, -.22)), .014, n=5)
    with p.graft("2"):                        # Quick Hands
        a, o = q(.08, -.06, -.05), H @ V((1, 0, 0)); rod(chrome, a, a + o * .12, .10, n=9); rod(goo, a + o * .12, a + o * .13, .07, n=8)
        for s in (-1, 1):
            e, w, ax, wr = grab[s]; rams(B.c(s * .155, 0, .06), e, w, wr, ax, .024, .07)
    with p.graft("3a"):                       # Piercer
        for t in (.25, .50, .75):
            collar(mix(b, m, t), u, .062, .03); rod(cyan, mix(b, m, t) - u * .035, mix(b, m, t) + u * .035, .048, n=8)
        rod(cyan, q(.045, -.02, .105), q(.045, -.28, .105), .018, n=6)
    with p.graft("3b"):                       # Marker
        rod(chrome, q(-.135, -.02, .09), q(-.135, -.28, .09), .044, n=8); rod(red, q(-.135, -.275, .09), q(-.135, -.295, .09), .036, n=8); box(chrome, *q(-.10, -.13, .07), .07, .06, .04, 0, E)
        rod(chrome, B.c(-.12, .12, .10), B.c(-.20, .20, .62), .014, n=5); ball(red, *B.c(-.20, .20, .64), .038, seg=7)


def stalker(p):
    """A crouched runner with two blades. Its spine goes on behind it, on legs of its own."""
    turn = p.key(0, [(0, -.55), (.16, .50), (REST, 0), (.8, .35)]); bow = p.key(0, [(0, .12), (.16, .18), (REST, 0), (.8, -.42)])
    look = p.do(0, None, [(0, 0), (.04, .9, "in"), (.22, .9), (.27, -.9, "in"), (.46, -.9), (.52, 0)]); whet = p.do(0, None, [(0, 0), (.54, 0), (.62, 1), (.70, 1), (.76, .2, "in"), (.82, 1), (.88, .2, "in"), (.96, 0)])
    B = body(p, .60, .40, .72, .30, .045, .04, turn, bow, p.key(0, [(0, -.20), (.16, -.24), (REST, 0), (.8, .10)]), p.key(0, [(0, .10), (.16, .12), (REST, 0), (.8, .10)], idle=[(0, .10)]))
    feet = [leg(p, s, B.h(s * .085, .02, 0), .14, (.15 * s if p.stands else 0) + .03, .32, .31, .078, tskin, .21, shin=True, high=True) for s in (-1, 1)]
    blob(tskin, B.pel, .12, (1.1, 1, .85), B.Rp, .05, 10); tube(tskin, [B.pel, B.mid + V((0, .03, .03)), B.ch], [.10, .075, .12], 8); blob(tskin, B.ch, .155, (1.15, .85, 1), B.Rc, .06, 12)
    ph = 0 if p.stands else p.walk * TAU
    T = [B.pel + V((.042 * i * math.sin(ph - i * .9), .06 + .12 * i, .03 + .06 * i + .020 * i * i - .03 * (i == 1))) for i in range(6)]
    tube(gum, T, [.09, .085, .075, .062, .045, .015], 7)
    for i in range(1, 5):
        greeble(T[i] + V((0, 0, .055)), (0, -.35 - .1 * i, 1), .17 - .02 * i, .10, .022, 20 + i, 2, up=(0, 1, 0), tinted=i % 2 == 1)
        for s in (-1, 1):
            g = .03 * math.sin(ph * 2 - i); k = T[i] + V((s * (.17 - .015 * i), g, .05)); rod(gum, T[i], k, .026, .02, n=5); rod(chrome, k, k + V((s * .05, g, -.15)), .017, .004, n=5)
    for i in range(3):
        greeble(B.c(0, .125, .10 - .12 * i), B.way(0, 1, .1), .18 - .02 * i, .10, .025, 30 + i, 2)
    H = turned(turn * .3 + look, .25 + bow * .2); hd = B.c(0, -.10, .26); q = lambda *z: hd + H @ V(z)
    tube(tskin, [B.c(0, .02, .09), hd], [.075, .065], 7); blob(tskin, hd, .105, (.95, 1.35, .9), H, .06, 11); maw(q(0, -.125, -.02), H @ V((0, -1, -.1)), .072, 9, p.key(.8, [(0, .3), (REST, .8), (.8, 1.1)]))
    box(chrome, *q(0, .02, .06), .13, .20, .05, 0, H.to_euler(), top=.6); eyes([q(s * x, y, .065) for s in (-1, 1) for x, y in ((.045, -.10), (.08, -.05))], .019)
    for s in (-1, 1):
        sh = B.c(s * .19, 0, .05); rest = sh + V((s * .13, -.26 - .12 * p.c * s, -.20 + .05 * p.s * s)); rest = mix(rest, V((s * .10, -.62 + (.10 * s) * whet, .66 + .10 * s * (1 - whet))), min(1, whet * 5)) if whet else rest
        wr = p.key(rest, [(0, (.02, -.96, .50)), (.10, (-.14, -.84, .40)), (REST, rest), (.8, (.40, -.06, 1.12)), (.91, (.40, -.55, .95))] if s > 0 else
                   [(0, (-.42, -.30, .96)), (.16, (-.02, -.98, .54)), (.26, (.12, -.84, .44)), (REST, rest), (.8, (-.36, -.24, .80))])
        e, w, ax = arm(gum, sh, wr, .31, .32, (s * .8, .6, .45), .055, fore=tskin); hinge(wr, ax, .036, .11)
        inn = ax.cross(w).normalized(); inn = inn if inn.y < 0 else -inn
        a = (w + inn * p.key(1.1, [(0, .35), (REST, 1.1), (.8, 1.5)], 0 if s > 0 else .16)).normalized()
        u = a.cross(ax).normalized(); u = u if u.z > 0 else -u
        mesh("blade", [wr + u * .055, wr - u * .045, wr + a * .46, wr + a * .2 + u * .09, wr + ax * .026, wr - ax * .026],
             [(0, 3, 4), (3, 2, 4), (2, 1, 4), (1, 0, 4), (3, 0, 5), (2, 3, 5), (1, 2, 5), (0, 1, 5)], chrome)
    sac(B.c(0, .17, .20), .07); slop(B.c(.02, .18, .26), B.c(.17, .05, .12), .022, -.04, False)
    with p.graft("1"):                        # Long Legs
        for s, (k, ankle) in zip((-1, 1), feet):
            piston(B.h(s * .15, .10, .06), k + V((s * .04, .08, .02)), .034); piston(k + V((s * .07, .02, .04)), ankle + V((s * .06, .02, .02)), .030); ball(tint, *k, .068, seg=8)
            spike(chrome, ankle, ankle + V((0, .20, .04)), .035)
    with p.graft("2"):                        # Keen Eyes
        for s in (-1, 1):
            a = q(s * .15, -.08, .22); tube(tskin, [q(s * .06, .02, .07), a], [.028, .022], 6); ball(eye, *q(s * .15, -.10, .24), .052, seg=8); ball(pit, *q(s * .15, -.142, .24), .02, seg=6)
        rod(bright, q(0, .10, .08), q(0, .18, .42), .010, n=5)
    with p.graft("3a"):                       # Pack
        for i in range(3):
            spike(bone, B.c(0, .13, .12 - .13 * i), B.c(0, .34, .18 - .13 * i), .035)
        rod(chrome, B.c(.10, .14, .0), B.c(.10, .30, .60), .014, n=5); maw(B.c(.10, .27, .56), B.way(0, -1, .5), .07, 6)
    with p.graft("3b"):                       # Ghost
        for s in (-1, 1):
            sheet(night, [B.c(s * .05, .06, .24), B.c(s * .27, .10, .06), B.h(s * .24, .24, .04)], [B.c(0, .16, .16), B.c(s * .06, .20, -.10), T[2] + V((s * .10, 0, .05))], .03)
        blob(night, q(0, .05, .04), .125, (.95, 1.2, .85), H, .05, 8)


def bulwark(p):
    """A heavy bearer behind two slabs of a ship's hull. Barnacles are its shoulder plates."""
    bang = p.do(0, None, [(0, 0), (.30, 0), (.38, 1), (.42, -.5, "in"), (.46, -.5), (.54, 1), (.58, -.5, "in"), (.64, -.5), (.74, 0)]); push = p.key(0, [(0, -.28), (.12, -.30), (REST, 0), (.78, .16)]); bow = p.key(0, [(0, .22), (.12, .26), (REST, 0), (.78, -.14)])
    B = body(p, .56, .44, .26, .12, .022, .05, 0, bow, push * .8, p.key(0, [(0, .10), (.12, .12), (REST, 0), (.78, .08)]), at=(0, .20))
    for s in (-1, 1):
        leg(p, s, B.h(s * .16, 0, -.02), .25, .20 + (.14 * s if p.stands else 0), .31, .29, .13, grey, .28)
    blob(grey, B.pel, .20, (1.2, .95, .8), B.Rp, .08, 11); collar(B.pel + V((0, 0, .09)), B.mid - B.pel, .21, .06); blob(tskin, B.mid, .235, (1.1, .95, 1), B.Rc, .08, 12); blob(tskin, B.c(0, .03, .02), .28, (1.45, .95, .82), B.Rc, .10, 13)
    for i, (x, y, z, r) in enumerate(((-.36, .02, .17, .115), (.37, .04, .17, .12), (-.18, .22, .16, .13), (.15, .24, .14, .14), (-.02, .30, -.04, .12))):
        o, d = B.c(x, y, z), B.way(x * .9, y * .9, .45).normalized(); rod(bone, o - d * .06, o + d * r * 1.05, r * 1.1, r * .62, n=8); rod(goo if i % 2 else pit, o + d * r * 1.04, o + d * r * 1.09, r * .48, n=7)
    H = turned(0, .05 + bow * .4); hd = B.c(0, -.17, .23); q = lambda *z: hd + H @ V(z)
    tube(grey, [B.c(0, 0, .14), hd], [.14, .10], 7); blob(tskin, hd, .12, (.9, 1.1, 1), H, .06, 10)
    box(chrome, *q(0, -.02, .03), .23, .23, .10, 0, H.to_euler(), top=.7); box(night, *q(0, -.125, .015), .18, .05, .035, 0, H.to_euler()); eyes([q(-.05, -.14, .015), q(.05, -.14, .015)], .024)
    # A pair is as wide as a cell, and closes with those beside it
    y, z = -.40 + push, .55 - .015 * (0 if p.stands else math.cos(2 * p.walk * TAU)); slabs = {}
    for s in (-1, 1):
        out, c = V((s * (.16 + .60 * max(0, bang)), -1, .10)), V((s * (.235 + .24 * max(0, bang) - .02 * max(0, -bang)), y - .06 * max(0, bang), z + .07 * max(0, bang))); f = slabs[s] = frame(c, out)
        greeble(c, out, .47, .90, .05, 30 + s, 11, top=.97, tinted=False); chip(tint, f, 0, .36, .045, .40, .10, .05); chip(night, f, 0, -.36, .045, .40, .09, .05, .9)
        wr, sh = c + V((s * .015, .17, .10)), B.c(s * .38, 0, .04); e, w, ax = arm(tskin, sh, wr, .30, .30, (s, .35, -.25), .10)
        hand(tskin, wr, (0, -.75, .7), (1, 0, 0), .13, 3, -.2, thumb=False); piston(sh + V((0, .13, 0)), e + V((0, .08, 0)), .034); slop(B.c(s * .14, .24, .04), V((s * .36, y + .08, z + .32)), .034, -.06, False)
    maw((0, y - .09, z + .02), (0, -1, .08), .13, 10, p.key(1, [(0, .3), (REST, 1), (.78, 1.2)], idle=[(0, .5), (.30, .5), (.40, 1.2), (.64, 1.2), (.74, .5)])); drip((.03, y - .12, z - .10), .15, .02)
    with p.graft("1"):                        # Thicker Shields
        for s, f in slabs.items():
            for v, h in ((.17, 1), (-.18, 2)):
                greeble(f[0] + f[1] * s * .05 + f[2] * v + f[3] * .08, f[3], .34, .25, .05, 70 + h * s, 5)
            chip(chrome, f, 0, .50, -.04, .42, .16, .09, .85); chip(tint, f, 0, .57, .04, .34, .04, .03)
    with p.graft("2"):                        # Spikes
        for s, f in slabs.items():
            for i in range(3):
                a = f[0] + f[1] * s * (-.09 + .14 * i) + f[2] * (-.24 + .24 * (i % 2)) + f[3] * .05; horn(bone, [a, a + f[3] * .16 + f[2] * .06, a + f[3] * .28 + f[2] * .24], .05, 6)
    with p.graft("3a"):                       # Anchor
        for s in (-1, 1):
            a = V((s * .46, .60, .12)); piston(B.h(s * .20, .12, .10), a, .06); box(chrome, a.x, a.y, 0, .20, .26, .09, 0, top=.8); spike(night, a, a + V((s * .04, .12, -.16)), .06)
        greeble((0, y + .02, .09), (0, -1, .3), .96, .16, .07, 77, 6)
    with p.graft("3b"):                       # Wide Stance
        for s in (-1, 1):
            c, out = V((s * .60, y + .10, z - .02)), V((s * .60, -1, .08)); f = frame(c, out); greeble(c, out, .34, .80, .04, 80 + s, 7, top=.94, tinted=False); chip(tint, f, 0, .32, .04, .28, .09, .04)
            piston(B.c(s * .36, .04, -.10), V((s * .58, y + .18, z)), .04)


def breaker(p):
    """A hammer-headed wrecker. Both of its hands hold a maul made of a piece of wall."""
    turn = p.key(0, [(0, -.10), (.12, -.20), (REST, 0), (.76, .30)]); bow = p.key(0, [(0, .55), (.12, .62), (REST, 0), (.76, -.38)])
    B = body(p, .62, .48, .20, .18, .03, .05, turn, bow, p.key(0, [(0, -.16), (.12, -.18), (REST, 0), (.76, .10)]), p.key(0, [(0, .10), (.12, .12), (REST, 0), (.76, -.01)]))
    for s in (-1, 1):
        leg(p, s, B.h(s * .13, 0, -.02), .20, (-.15 * s if p.stands else 0) + .02, .32, .30, .115, hide, .25)
    blob(hide, B.pel, .17, (1.15, .95, .8), B.Rp, .07, 11); collar(B.pel + V((0, 0, .10)), B.mid - B.pel, .165, .07); blob(tskin, B.mid, .185, (1.05, .9, 1.05), B.Rc, .06, 11); blob(tskin, B.c(0, .02, .02), .27, (1.32, .85, .82), B.Rc, .08, 13)
    maw(B.c(0, -.235, -.02), B.way(0, -1, .05), .085, 8); greeble(B.c(0, .22, .04), B.way(0, 1, .25), .34, .30, .05, 12, 8)
    # Eyes at both ends of its head, as far apart as its shoulders are from its neck
    H = turned(turn * .3 + p.do(0, None, [(0, 0), (.06, .7), (.22, .7), (.32, -.7), (.48, -.7), (.58, 0)]), .10 + bow * .35); hd = B.c(0, -.12, .32); q = lambda *z: hd + H @ V(z)
    tube(hide, [B.c(0, .02, .16), hd], [.14, .10], 7); tube(tskin, [q(-.25, -.02, .05), q(-.12, -.05, .03), q(0, -.03, .02), q(.12, -.05, .03), q(.25, -.02, .05)], [.055, .075, .10, .075, .055], 8)
    greeble(q(0, -.02, .10), H @ V((0, 0, 1)), .30, .12, .025, 13, 4, up=(0, 1, 0))
    for s in (-1, 1):
        ball(eye, *q(s * .28, -.04, .05), .045, seg=8); collar(q(s * .235, -.025, .05), H @ V((s, 0, 0)), .068, .04)
    box(night, *q(0, -.125, -.03), .16, .04, .05, 0, H.to_euler())
    hold = V((.24, -.36 + .04 * p.s, .80 + .03 * p.c)) + V((B.pel.x, 0, 0)); high = V((.44, -.10 + .06 * p.s, 1.60 + .02 * p.c)) + V((B.pel.x, 0, 0))
    g = p.key(hold, [(0, (0, -.62, .72)), (.12, (.0, -.58, .62)), (REST, hold), (.76, (.12, -.04, 1.52)), (.89, (.06, -.44, 1.44))], idle=[(0, (.10, -.56, .86)), (.52, (.10, -.56, .86)), (.62, (.14, -.46, 1.02)), (.66, (.10, -.56, .86), "in")])
    top = p.key(high, [(0, (0, -1.20, .30)), (.12, (0, -1.14, .20)), (REST, high), (.76, (.08, .62, 1.62)), (.89, (.04, -.52, 2.08))], idle=[(0, (.10, -.66, .26)), (.52, (.10, -.66, .26)), (.62, (.16, -.62, .42)), (.66, (.10, -.66, .26), "in")])
    w = (top - g).normalized(); arms = {}
    for s in (-1, 1):
        wr = g + w * .11 * s + V((s * .02, .03, 0)); sh = B.c(s * .36, 0, .08); e, f, ax = arms[s] = arm(tskin, sh, wr, .38, .38, (s, .4, -.35), .11, fore=gum if s > 0 else None)
        hand(gum if s > 0 else tskin, wr, f, ax, .13, 3, .9, .2)
        if s > 0:
            rams(sh, e, f, wr, ax, .036, .14)
    rod(chrome, g - w * .28, top, .034, n=7); rod(night, g - w * .30, g - w * .22, .05, n=7)
    side = w.cross(V((1, 0, 0))).normalized(); across = side.cross(w).normalized()
    hf = frame(top, side, w); chip(chrome, hf, 0, 0, -.24, .27, .27, .48)
    for t in (-1, 1):
        greeble(top + side * .24 * t, side * t, .31, .31, .03, 14 + t, 5, up=w); chip(tint, hf, 0, 0, t * .15 - .03, .29, .29, .06)
    sac(B.c(0, .30, .12), .10); slop(B.c(.03, .32, .22), sh + V((0, .08, .08)), .032, -.05, False)
    with p.graft("1"):                        # Bone Plates
        for s in (-1, 1):
            blob(bone, B.c(s * .39, 0, .16), .17, (1.1, 1.2, .65), B.Rc, .06, 9); spike(bone, B.c(s * .46, .02, .22), B.c(s * .64, .08, .42), .055)
        for i in range(3):
            tube(bone, [B.c(-.20 + .03 * i, -.18, -.12 - .10 * i), B.c(0, -.25, -.15 - .10 * i), B.c(.20 - .03 * i, -.18, -.12 - .10 * i)], [.03, .045, .03], 6)
    with p.graft("2"):                        # Heavy Maul
        chip(chrome, hf, 0, 0, -.38, .36, .36, .76); chip(night, hf, 0, 0, -.08, .38, .38, .16)
        for t in (-1, 1):
            greeble(top + side * .38 * t, side * t, .38, .38, .03, 90 + t, 6, up=w); spike(bone, top + side * t * .36, top + side * t * .60, .10)
    with p.graft("3a"):                       # Wrecker
        for t in (-1, 1):
            for i in range(4):
                o = across * math.cos(i * TAU / 4 + .78) + w * math.sin(i * TAU / 4 + .78); spike(bright, top + side * .34 * t + o * .15, top + side * .56 * t + o * .19, .055)
        chip(orange, hf, 0, 0, -.13, .385, .385, .05); chip(orange, hf, 0, 0, .08, .385, .385, .05)
    with p.graft("3b"):                       # Giant Killer
        for s in (-1, 1):
            sac(B.c(s * .17, .30, -.02), .09, cyan, (1, 1, 1.5))
        for t in (.40, .62):
            collar(mix(g, top, t), w, .07, .04); rod(cyan, mix(g, top, t) - w * .035, mix(g, top, t) + w * .035, .055, n=8)
        for t in (-1, 1):
            chip(cyan, hf, 0, 0, t * .30 - .02, .375, .375, .04)


def lure(p):
    """A thin caller whose head is a horn, like a flower that opens to scream."""
    B = body(p, .64, .38, .06, .30, .04, .04, p.key(0, [(0, -.4), (REST, 0), (.76, .3)], idle=[(0, 0), (.10, .35), (.42, .35), (.50, -.35), (.80, -.35), (.90, 0)]), p.key(0, [(0, .20), (REST, 0), (.76, -.25)], idle=[(0, .10), (.14, -.30), (.24, .30, "in"), (.42, .30), (.54, -.30), (.64, .30, "in"), (.84, .30)]), p.key(0, [(0, -.08), (REST, 0), (.76, .04)]))
    for s in (-1, 1):
        leg(p, s, B.h(s * .08, .02, -.02), .13, (.12 * s if p.stands else 0) + .02, .33, .32, .066, hide, .20)
    blob(hide, B.pel, .11, (1.15, .95, .8), B.Rp, .06, 10); tube(tskin, [B.pel, B.mid, B.ch], [.08, .07, .11], 8); blob(tskin, B.ch, .14, (1.2, .85, .95), B.Rc, .06, 11)
    full = 1 + (.10 * math.sin(p.walk * TAU * 2) if p.walk is not None else p.key(0, [(0, -.15), (REST, 0), (.76, .22)], idle=[(0, 0), (.14, .35), (.40, -.18), (.54, .35), (.82, -.18)]))
    for s in (-1, 1):                         # lungs that have outgrown it
        blob(core, B.c(s * .12, .20, -.02), .125 * full, (.95, .95, 1.35), B.Rc, .12, 10); collar(B.c(s * .12, .20, .13), B.way(0, 0, 1), .07, .05); slop(B.c(s * .12, .20, .16), B.c(s * .04, .06, .28), .032, -.05, False)
    greeble(B.c(0, .13, .02), B.way(0, 1, 0), .10, .26, .05, 15, 5)
    n0, way = B.c(0, .02, .10), (B.way(0, -.35, .95) + V((.10 * p.s, 0, 0))).normalized(); m = n0 + way * .42
    tube(tskin, [n0, n0 + way * .16, n0 + way * .30, m], [.07, .055, .08, .15], 9); f = frame(m, way + V((0, -.45, 0)))
    for i in range(7):                        # petals around the mouth, with hooks
        a = i * TAU / 7; d = f[1] * math.cos(a) + f[2] * math.sin(a); r0 = m + d * .11; r1 = m + d * .27 + f[3] * (.10 + .03 * (i % 2)); side = d.cross(f[3])
        mesh("petal", [r0 - side * .06, r0 + side * .06, r1, r0 + f[3] * .035 + d * .06, r0 - f[3] * .03 + d * .06], [(0, 3, 2), (3, 1, 2), (1, 4, 2), (4, 0, 2), (0, 1, 3), (1, 0, 4)], tskin, smooth=True); spike(bone, r1 - d * .02, r1 + d * .02 + f[3] * .08, .02)
    maw(m + f[3] * .04, f[3], .12, 9, p.key(.7, [(0, .2), (REST, .7), (.76, 1.2)], idle=[(0, .3), (.18, .1), (.24, 1.25, "in"), (.40, 1.25), (.50, .1), (.58, .1), (.64, 1.25, "in"), (.82, 1.25), (.90, .3)]), inner=orange); eyes([n0 + way * .22 + V((s * .075, -.03, 0)) for s in (-1, 1)], .024)
    arms = {}
    for s in (-1, 1):
        sh = B.c(s * .17, 0, .06); rest = hang(p, s, sh, .20, .24, .22, .14)
        wr = p.key(rest, [(0, (-.04, -.62, .72)), (.12, (-.16, -.50, .60)), (REST, rest), (.76, (.40, -.10, 1.10))]) if s > 0 else rest
        e, w, ax = arms[s] = arm(hide, sh, wr, .27, .27, (s, .6, -.3), .048, steel=s > 0); hand(hide, wr, w, ax, .11, 3, .35, -.35 + .25 * p.s * s, long=1.35)
    with p.graft("1"):                        # Thick Hide
        for s in (-1, 1):
            for i in range(3):
                blob(old, B.c(s * (.17 - .02 * i), .02, .08 - .14 * i), .10, (.9, 1.3, .8), B.Rc, .08, 7)
        for i in range(2):
            blob(old, B.c(0, -.12, -.02 - .15 * i), .10, (1.2, .5, .8), B.Rc, .08, 7)
    with p.graft("2"):                        # Louder
        for s in (-1, 1):
            o = B.way(s * .75, -.25, .62).normalized(); a = B.c(s * .10, .10, .12); tube(chrome, [a, a + o * .20, a + o * .36], [.04, .055, .14], 8); collar(a + o * .36, o, .148, .03); rod(orange, a + o * .355, a + o * .38, .11, n=9)
            slop(B.c(s * .14, .22, .10), a, .026, .05, False)
    with p.graft("3a"):                       # Decoy
        for s in (-1, 1):
            rod(chrome, B.c(s * .24, .22, -.10), B.c(s * .28, .22, .45), .030, n=6); ball(cyan, *B.c(s * .28, .22, .48), .058, seg=8)
        rod(cyan, B.c(-.24, .22, .05), B.c(.24, .22, .05), .018, n=5); greeble(B.c(0, .34, .0), B.way(0, 1, 0), .20, .20, .03, 95, 4)
    with p.graft("3b"):                       # Sting
        t = .06 * p.s; T = [B.h(0, .08, 0), B.h(t, .34, .0), B.h(t * 2, .56, .24), B.h(t * 2, .50, .58)]
        tube(gum, T, [.07, .062, .05, .04], 7); ball(goo, *T[3], .07, seg=8); spike(goo, T[3], T[3] + V((0, -.26, .10)), .05)
        for a in T[1:3]:
            collar(a, (0, 1, .4), .068, .05)


def revenant(p):
    """Skinned, and still hungry. What it ate glows between its ribs."""
    sniff = [(0, 0), (.10, 0), (.22, 1), (.30, .85), (.36, 1), (.42, .85), (.48, 1), (.60, 0), (.95, 0)]; look = p.do(0, None, [(0, 0), (.22, -.5), (.34, .5), (.46, -.3), (.60, 0), (.66, .8, "in"), (.86, .8), (.95, 0)])
    turn = p.key(0, [(0, -.62), (.18, .55), (REST, 0), (.78, .55)]); bow = p.key(0, [(0, .34), (.18, .40), (REST, 0), (.78, -.32)], idle=[(a, b * .75) for a, b in sniff])
    B = body(p, .84, .46, .34, .28, .045, .045, turn, bow, p.key(0, [(0, -.20), (.18, -.26), (REST, 0), (.78, .10)]), p.key(0, [(0, .10), (.18, .12), (REST, 0), (.78, .03)], idle=[(a, b * .16) for a, b in sniff]))
    for s in (-1, 1):
        leg(p, s, B.h(s * .11, .02, -.02), .18, (.18 * s if p.stands else 0) + .03, .40, .38, .098, tskin, .26, shin=True, high=True)
    blob(tskin, B.pel, .14, (1.2, .95, .8), B.Rp, .06, 11); tube(gum, [B.pel, B.mid, B.ch], [.09, .065, .10], 8); blob(tskin, B.c(0, .07, .05), .20, (1.35, .72, .85), B.Rc, .08, 12); ball(core, *B.c(0, -.04, -.03), .13, (1, .9, 1.25), lump=.1, seg=10)
    for i in range(4):
        z = .10 - .09 * i; r = .21 - .018 * i; tube(bone, [B.c(-r * .9, .06, z), B.c(-r * .8, -.13, z - .03), B.c(-.045, -.20, z - .05)], [.026, .024, .014], 5); tube(bone, [B.c(r * .9, .06, z), B.c(r * .8, -.13, z - .03), B.c(.045, -.20, z - .05)], [.026, .024, .014], 5)
    H = turned(turn * .3 + look, .10 + bow * .25); hd = B.c(0, -.16, .32); q = lambda *z: hd + H @ V(z); gape = p.key(.05, [(0, .0), (REST, .05), (.78, .14)])
    tube(gum, [B.c(0, .02, .16), hd], [.075, .06], 7); blob(bone, q(0, 0, .02), .115, (.85, 1.25, .95), H, .04, 11); box(chrome, *q(0, .01, .085), .16, .20, .045, 0, H.to_euler(), top=.7); eyes([q(-.045, -.125, .035), q(.045, -.125, .035)], .028, red)
    box(chrome, *q(0, -.08, -.135 - gape), .13, .14, .04, 0, H.to_euler()); maw(q(0, -.13, -.055 - gape * .4), H @ V((0, -1, -.15)), .058, 8, .7, inner=red)
    for i in range(5):                        # hoses for hair
        a = (i - 2) * .06; tube(gum, [q(a, .08, .09), q(a * 1.8, .22, .08 - .02 * p.c), q(a * 2.4 - .05 * p.s, .32, -.10)], [.026, .024, .010], 5)
    arms = {}
    for s in (-1, 1):
        sh = B.c(s * .27, 0, .10); rest = hang(p, s, sh, .14, .24, .46, .20)
        wr = p.key(rest, [(0, (.02, -.92, .92)), (.12, (-.22, -.80, .72)), (REST, rest), (.78, (.52, .06, 1.62)), (.9, (.44, -.52, 1.46))] if s > 0 else
                   [(0, (-.50, -.10, 1.40)), (.18, (-.02, -.96, .90)), (.28, (.18, -.80, .76)), (REST, rest), (.78, (-.40, -.44, 1.10))])
        e, w, ax = arms[s] = arm(tskin, sh, wr, .39, .40, (s, .7, .05), .082, fore=gum, steel=s < 0); hand(gum, wr, w, ax, .15, 3, p.key(.5, [(0, .75), (REST, .5), (.78, .1)]), .1 - .2 * p.s * s, tip=bone, long=1.6)
    slop(B.c(-.10, .20, .06), arms[-1][0] + V((0, .06, 0)), .032, .10); greeble(B.c(0, .20, .04), B.way(0, 1, .15), .22, .30, .04, 16, 6)
    with p.graft("1"):                        # Hunger
        maw(B.mid + B.way(0, -.10, -.03), B.way(0, -1, -.25), .13, 11, .8, inner=core); drip(B.mid + B.way(0, -.17, -.15), .16, .022)
    with p.graft("2"):                        # Sinew
        for s in (-1, 1):
            sh, (e, w, ax) = B.c(s * .27, 0, .10), arms[s]; tube(red, [B.c(s * .10, .10, .22), sh + V((0, 0, .15)), e + V((0, .03, .08))], [.03, .05, .03], 6); piston(sh + V((s * .05, .12, 0)), e + V((s * .02, .08, 0)), .034)
    with p.graft("3a"):                       # Undying
        for s in (-1, 1):
            a = B.c(s * .14, .26, -.10); u = B.way(0, .1, 1).normalized(); rod(cyan, a, a + u * .32, .062, n=8); collar(a, u, .075, .05); collar(a + u * .33, u, .075, .05); slop(a + u * .36, q(s * .06, .08, .06), .024, -.05, False)
    with p.graft("3b"):                       # Terror
        for i in range(5):
            t = (i - 2) * .5; o = H @ V((math.sin(t), .30, math.cos(t))); horn(bone, [hd + o * .10, hd + o * .28, hd + o * .44 + H @ V((0, .10, 0))], .038)
        for s in (-1, 1):
            horn(bone, [B.c(s * .24, .08, .20), B.c(s * .36, .20, .38), B.c(s * .32, .22, .60)], .05); ball(red, *B.c(s * .20, -.10, .16), .035, seg=7)


def behemoth(p):
    """A living gate: a titan that walks behind two doors of hull, and sweeps with them."""
    turn = p.key(0, [(0, -.30), (.14, -.48), (REST, 0), (.76, .42)]); bow = p.key(0, [(0, .12), (.14, .16), (REST, 0), (.76, -.10)])
    B = body(p, .74, .60, .42, .10, .025, .05, turn, bow, p.key(0, [(0, -.10), (.14, -.14), (REST, 0), (.76, .06)]), p.key(0, [(0, .05), (.14, .07), (REST, 0), (.76, .02)]), at=(0, .26))
    for s in (-1, 1):
        leg(p, s, B.h(s * .20, .02, -.02), .32, .28 + (.18 * s if p.stands else 0), .40, .38, .175, grey, .36)
    blob(grey, B.pel, .27, (1.25, 1, .8), B.Rp, .08, 13); collar(B.pel + V((0, 0, .13)), B.mid - B.pel, .28, .08); blob(tskin, B.mid, .30, (1.15, 1, 1), B.Rc, .08, 13); blob(tskin, B.c(0, .04, .02), .37, (1.42, .92, .80), B.Rc, .10, 15)
    for i in range(4):
        spike(bone, B.c(0, .26 - .02 * i, .28 - .16 * i), B.c(0, .52 - .02 * i, .44 - .17 * i), .07)
    sac(B.c(-.20, .36, .02), .15); sac(B.c(.20, .36, .02), .15); greeble(B.c(0, .36, -.10), B.way(0, 1, 0), .28, .40, .05, 17, 8)
    # Its head is the mouth itself, with eyes all around
    H = turned(turn * .3 + p.do(0, None, [(0, 0), (.36, 0), (.42, .6), (.52, .6), (.58, -.6), (.68, -.6), (.74, 0)]), .05 + bow * .3); hd = B.c(0, -.24 - p.do(0, None, [(0, 0), (.26, 0), (.36, .10), (.70, .10), (.76, 0)]), .30); q = lambda *z: hd + H @ V(z)
    tube(grey, [B.c(0, 0, .18), hd], [.22, .16], 8); blob(tskin, hd, .19, (1.1, 1.05, .95), H, .07, 12); maw(q(0, -.18, -.02), H @ V((0, -1, .05)), .135, 11, p.key(.7, [(0, .2), (REST, .7), (.76, 1.2)]))
    box(chrome, *q(0, .02, .10), .30, .28, .08, 0, H.to_euler(), top=.7); eyes([q(math.sin(a) * .19, -.13, .02 + math.cos(a) * .17) for a in (-1.25, -.75, .75, 1.25)], .030)
    doors, b = {}, .02 * p.s
    for s in (-1, 1):
        ajar = p.do(0, None, [(0, 0), (.20, 0), (.34, 1), (.72, 1), (.78, 0, "in")]); rest = V((s * (.315 + .30 * ajar), -.60 + b * s + .06 * ajar, .70 + abs(b))); shut = V((s * (.16 + .75 * ajar), -1, .05))
        if s > 0:
            c = p.key(rest, [(0, (.10, -.98, .72)), (.14, (-.28, -.94, .72)), (REST, rest), (.76, (.92, -.06, .86)), (.9, (.80, -.66, .78))])
            out = p.key(shut, [(0, (.10, -1, .05)), (.14, (-.55, -1, .05)), (REST, shut), (.76, (1, .10, .15)), (.9, (.9, -.8, .10))])
        else:
            c = p.key(rest, [(0, (-.72, -.30, .74)), (.14, (-.78, -.20, .74)), (REST, rest), (.76, (-.36, -.62, .70))]); out = p.key(shut, [(0, (-.8, -.7, .05)), (.14, (-1, -.5, .05)), (REST, shut), (.76, shut)])
        f = frame(c, out); doors[s] = (c, out, f)
        greeble(c, out, .62, 1.22, .07, 18 + s, 13, top=.96, tinted=False); chip(tint, f, 0, .50, .06, .52, .13, .06); chip(night, f, 0, -.48, .06, .54, .12, .06, .92)
        for i in (-1, 1):                     # ribs that have grown through the hull
            a = c + f[1] * .16 * i + f[3] * .05; horn(bone, [a - f[2] * .22, a + f[3] * .20, a + f[3] * .30 + f[2] * .34], .06, 7)
        sh, wr = B.c(s * .50, 0, .06), c - f[3] * .20 + f[2] * .06
        e, w, ax = arm(tskin, sh, wr, .46, .46, (s, .6, -.1), .16); rams(sh, e, w, wr, ax, .055, .20); hand(tskin, wr, f[3] + f[2] * .6, f[1], .20, 3, -.2, thumb=False); slop(B.c(s * .20, .38, .18), sh + V((0, .10, .16)), .05, -.08, False)
    with p.graft("1"):                        # Muscle
        for s in (-1, 1):
            blob(tskin, B.c(s * .46, .02, .20), .22, (1.1, 1.2, .9), B.Rc, .10, 10); blister(B.c(s * .34, .14, .34), .08, (s * .3, .3, 1)); tube(gum, [B.c(s * .12, -.16, .10), B.c(s * .34, -.22, .14), B.c(s * .52, -.12, .10)], [.05, .08, .05], 7)
    with p.graft("2"):                        # Plating
        for s in (-1, 1):
            greeble(B.c(s * .55, .02, .25), B.way(s * .8, 0, 1), .34, .40, .06, 100 + s, 8, up=B.way(0, 1, 0)); greeble(B.c(s * .34, .10, -.20), B.way(s, .2, 0), .32, .34, .05, 102 + s, 6)
    with p.graft("3a"):                       # Quake
        for s in (-1, 1):
            c, out, f = doors[s]; a = c + f[1] * s * .30; rod(chrome, a - f[2] * .60, a + f[2] * .60, .075, n=8); rod(orange, a - f[2] * .16, a + f[2] * .16, .085, n=8)
            for t in (-1, 1):
                rod(night, a + f[2] * .42 * t, a + f[2] * .66 * t, .13, n=8); rod(tint, a + f[2] * .62 * t, a + f[2] * .67 * t, .14, n=8)
    with p.graft("3b"):                       # Devourer
        maw(B.c(0, -.32, -.10), B.way(0, -1, -.1), .22, 13, 1.0, inner=core)
        for s in (-1, 1):
            c, out, f = doors[s]
            for i in range(5):
                a = c - f[1] * s * .29 + f[2] * (-.40 + .20 * i) + f[3] * .07; spike(bone, a, a - f[1] * s * .02 + f[3] * .22, .05)


def strider(p):
    """A giant from the waist up, on four legs of pistons, with a gun for one arm."""
    b = .03 * p.sway(0, 2); four = [((0 if s < 0 else .5) + .5 * i, s, y) for s in (-1, 1) for i, y in enumerate((-.42, .42))]; legs = []
    turn = p.key(.10 * p.c, [(0, -.50), (.14, -.62), (REST, 0), (.76, .45)], idle=[(0, 0), (.08, 0), (.18, .45), (.38, .45), (.50, -.40), (.70, -.40), (.80, 0)]) ; bow = p.key(0, [(0, .30), (.14, .34), (REST, 0), (.76, -.16)])
    for off, s, y in four:
        f, up = p.foot(off); hip = V((s * .34, y * .72, 1.20 + b)); foot = V((s * .66, y * 1.12 + f * .9, .10 + up)); k = bend(hip, foot, .72, .80, (s, y * 1.2, .9)); legs.append((hip, k, foot))
        muscle(grey, hip, k, .15, .19, .10); hinge(k, (k - hip).cross(foot - k), .10, .26); rod(chrome, k, mix(k, foot, .55), .085, .07, n=7); rod(bright, mix(k, foot, .5), foot, .045, n=6); piston(hip + V((0, 0, .17)), k + V((0, 0, .12)), .045)
        cyl(chrome, foot.x, foot.y, up, .18, .10, r2=.11, n=8, bevel=0)
        for t in (-.7, .7, math.pi):
            spike(night, foot + V((0, 0, -.02)), foot + V((math.sin(t) * .32, -math.cos(t) * .32, -.08)), .05)
    box(night, 0, 0, 1.08 + b, .60, .84, .22, 0, top=.9); greeble((0, -.40, 1.20 + b), (0, -1, .35), .52, .28, .05, 21, 8); greeble((0, .40, 1.20 + b), (0, 1, .3), .52, .28, .05, 22, 8, tinted=False)
    for s in (-1, 1):
        greeble((s * .30, 0, 1.20 + b), (s, 0, .3), .62, .24, .04, 23 + s, 7)
    B = body(p, 1.40, .54, .16, 0, .03, 0, turn, bow, p.key(0, [(0, -.08), (REST, 0), (.76, .05)]))
    collar(B.pel + V((0, 0, -.06)), (0, 0, 1), .25, .12); blob(tskin, B.mid, .25, (1.1, .9, 1.1), B.Rc, .08, 12); blob(tskin, B.c(0, .02, .02), .32, (1.38, .88, .82), B.Rc, .10, 14)
    maw(B.mid + B.way(0, -.23, .03), B.way(0, -1, 0), .14, 10); drip(B.mid + B.way(.03, -.29, -.10), .20, .03)
    H = turned(turn * .3, .08 + bow * .3); hd = B.c(0, -.15, .36); q = lambda *z: hd + H @ V(z)
    tube(grey, [B.c(0, .02, .18), hd], [.15, .11], 7); blob(tskin, hd, .14, (.9, 1.15, 1), H, .06, 11); box(chrome, *q(0, .0, .06), .25, .27, .09, 0, H.to_euler(), top=.7); box(night, *q(0, -.13, .02), .20, .06, .045, 0, H.to_euler()); eyes([q(-.06, -.155, .02), q(.06, -.155, .02)], .028)
    for i in (-1, 1):
        tube(gum, [q(.05 * i, -.12, -.07), q(.07 * i, -.18, -.15), q(.05 * i, -.12, -.24)], [.034, .03, .012], 5)
    # The gun has taken the place of its right forearm
    sh = B.c(.42, 0, .08); kick = p.key(0, [(0, .16), (.12, .08), (REST, 0), (.76, 0)]); el = V((.62, .10 + kick, 1.62 + b)); el = sh + (el - sh).normalized() * min(.42, (el - sh).length)
    g = V((0, -1, .02)); m = el + g * 1.0; muscle(tskin, sh, el, .13, .16, .09); ball(tskin, *sh, .19, lump=.08, seg=10); hinge(el, (1, 0, 0), .10, .30)
    box(chrome, el.x, el.y - .26, el.z - .13, .24, .52, .26, 0); greeble(el + V((.12, -.26, 0)), (1, 0, 0), .46, .22, .03, 26, 7); greeble(el + V((0, -.26, .13)), (0, 0, 1), .22, .46, .03, 27, 6, up=(0, 1, 0), tinted=False)
    rod(night, el + g * .5, m, .065, n=8); collar(el + g * .72, g, .095, .06); rod(tint, m - g * .06, m + g * .12, .095, n=8); maw(m + g * .12, g, .085, 7, .6, inner=cyan)
    # And the other arm was grown for something bigger
    ls = B.c(-.44, 0, .08); lr = V((-.80, -.52 - .08 * p.s, 1.06 + b)); lh = p.key(lr, [(0, (.10, -1.16, .94)), (.14, (.42, -1.02, .86)), (REST, lr), (.76, (-1.12, .16, 1.86)), (.9, (-.86, -.76, 1.40))])
    e, w, ax = arm(tskin, ls, lh, .60, .60, (-1, .35, .25), .17, fore=gum); rams(ls, e, w, lh, ax, .055, .21); grip(lh, w + V((0, -.15, -.1)), ax, p.key(.3, [(0, .5), (.14, .8), (REST, .3), (.76, -.1)], idle=[(0, .3), (.40, .3), (.48, -.2), (.54, 1, "in"), (.64, 1), (.74, .3)]), 1.5)
    sac(B.c(-.17, .32, .02), .15); sac(B.c(.17, .32, .02), .15); slop(B.c(-.15, .32, .22), ls + V((0, .10, .20)), .05, -.08, False); slop(B.c(.17, .40, -.06), el + V((0, .10, 0)), .045, .16)
    with p.graft("1"):                        # Pistons
        for (hip, k, foot), (_, s, y) in zip(legs, four):
            piston(k + V((s * .11, 0, .10)), mix(k, foot, .85) + V((s * .10, 0, 0)), .06); piston(hip + V((s * .06, 0, -.12)), k + V((0, 0, -.12)), .05); ball(goo, *(k + V((s * .06, 0, .13))), .075, seg=7)
    with p.graft("2"):                        # Heavy Gun
        rod(chrome, el + g * .52, m + g * .16, .115, n=9); rod(tint, m + g * .14, m + g * .36, .15, n=9); rod(cyan, m + g * .355, m + g * .37, .10, n=8); sac(el + V((.22, .0, -.04)), .15, cyan); collar(el + g * .80, g, .135, .06)
    with p.graft("3a"):                       # Climber
        for hip, k, foot in legs:
            for t in (-1, 0, 1):
                horn(bright, [foot + V((t * .12, -.06, .08)), foot + V((t * .20, -.34, .10)), foot + V((t * .22, -.46, -.08))], .045)
        for s in (-1, 1):
            rod(chrome, (s * .20, .50, 1.14 + b), (s * .20, .50, 1.40 + b), .10, n=8); slop((s * .20, .50, 1.42 + b), B.c(s * .10, .28, -.10), .035, -.04, False)
    with p.graft("3b"):                       # Stomp
        for hip, k, foot in legs:
            cyl(chrome, foot.x, foot.y, foot.z - .10, .29, .13, r2=.21, n=9, bevel=0); cyl(orange, foot.x, foot.y, foot.z + .03, .22, .04, n=9, bevel=0)


def martyr(p):
    """One who has been wrapped around a bomb and bolted into two hoops, and is glad of it."""
    r = .70
    # A whole turn, because its arms and legs are not alike
    turn = (p.walk or 0) * TAU + p.do(0, [(0, 0)], [(0, 0), (.12, -.55), (.30, .55), (.46, -.45), (.60, .30), (.72, 0)]); k = p.key(1, [(0, 1.08), (REST, 1), (.76, 1.10)], idle=[(0, 1), (.76, 1), (.80, 1.09, "in"), (.84, 1), (.88, 1.09, "in"), (.94, 1)])
    way = lambda t, out=0.0: V((out, math.cos(t + turn), math.sin(t + turn)))
    c = V((0, 0, r)); at = lambda x, t, far: c + V((x, 0, 0)) + V((0, math.cos(t + turn), math.sin(t + turn))) * far
    ball(core, *c, .40 * k, (1.0, 1, 1), lump=.10, seg=14)
    for s in (-1, 1):
        tube(chrome, [at(s * .46, i * TAU / 16, r - .05) for i in range(17)], [.05] * 17, 5)
        for i in range(4):
            q = at(s * .46, i * TAU / 4 + .4, r - .05); collar(q, way(i * TAU / 4 + .4 + TAU / 4), .075, .12)
        # Arms reach up the hoops, and legs brace against them
        sh, ha = at(s * .20, 1.25, .34 * k), at(s * .44, 1.95, r - .10); arm(tskin, sh, ha, .30, .30, at(s * .5, 1.3, 1) - c, .075, steel=False); hand(tskin, ha, way(1.95, s * .2), way(1.95 + TAU / 4), .12, 3, .8, thumb=False)
        hp, ft = at(s * .16, -1.45, .36 * k), at(s * .44, -2.25, r - .10); kn = bend(hp, ft, .34, .32, way(-1.5, s * .5)); muscle(hide, hp, kn, .09, .11, .07); muscle(hide, kn, ft, .07, .085, .05); hinge(kn, (1, 0, 0), .06, .17); ball(chrome, *ft, .085, (.8, 1, 1), seg=7)
        for t in (0.0, math.pi):
            rod(night, at(s * .40, t, .20), at(s * .46, t, r - .06), .030, n=5)
        rod(tint, c + V((s * .40, 0, 0)), c + V((s * .60, 0, 0)), .14, n=9); rod(red, c + V((s * .60, 0, 0)), c + V((s * .63, 0, 0)), .07, n=8)
    # Its back lies over the bomb, and its head is where the rolling makes it dizzy
    tube(tskin, [at(0, t, .38 * k) for t in (-1.5, -.75, 0, .75, 1.35)], [.15, .13, .12, .17, .10], 8)
    for t in (-.9, -.3, .3, .9):
        greeble(at(0, t, .50 * k), way(t), .22, .16, .03, 40 + int(t * 10), 3, up=(1, 0, 0), tinted=False)
    h = at(0, 1.78, .50 * k); ball(tskin, *h, .125, lump=.06, seg=10); maw(h + way(1.78 + .5) * .10, way(1.78 + .7), .075, 8); eyes([h + way(1.95) * .10 + V((s * .07, 0, 0)) for s in (-1, 1)], .026)
    for t in (2.6, 3.3, 4.0):                 # what glows is strapped in
        tube(gum, [at(-.36, t, .16), at(0, t, .43 * k), at(.36, t, .16)], [.03, .04, .03], 6)
    for i in range(3):
        blister(at(.18 * (-1) ** i, 2.5 + i * .6, .40 * k), .07, way(2.5 + i * .6))
    with p.graft("1"):                        # Volatile
        for i in range(5):
            q = at((-1) ** i * .16, 2.3 + i * .48, .44 * k); ball(core, *q, .13, lump=.1, seg=8); collar(q + way(2.3 + i * .48) * .10, way(2.3 + i * .48), .06, .06)
    with p.graft("2"):                        # Runner
        for s in (-1, 1):
            for i in range(8):
                t = i * TAU / 8; spike(bright if i % 2 else chrome, at(s * .46, t, r - .02), at(s * .46, t, r + .10), .05)
            piston(at(s * .30, .6, .20), at(s * .46, .9, r - .08), .045)
    with p.graft("3a"):                       # Seeds
        for s in (-1, 1):
            for i in range(5):
                q = at(s * .58, i * TAU / 5, .30); ball(core, *q, .10, seg=7); rod(chrome, q - V((s * .10, 0, 0)), q, .05, n=5)
    with p.graft("3b"):                       # Shock
        for s in (-1, 1):
            tube(cyan, [at(s * .53, i * TAU / 10, .42) for i in range(11)], [.035] * 11, 5); rod(chrome, c + V((s * .56, 0, 0)), c + V((s * .78, 0, 0)), .08, n=7); rod(cyan, c + V((s * .78, 0, 0)), c + V((s * .81, 0, 0)), .06, n=7)


def rider(p, z, y, lean, spine=.46, hip=.20, **moves):
    """A body that kneels on a wagon, bolted down where its shins were."""
    B = body(p, z + hip, spine, lean, 0, .008, 0, at=(0, y), **moves)
    for s in (-1, 1):
        k = V((s * .24, y - .24, z + .10)); muscle(grey, B.h(s * .13, 0, 0), k, .11, .13, .08); hinge(k, (1, 0, 0), .075, .20); piston(k, V((s * .24, y + .18, z + .05)), .06)
    blob(grey, B.pel, .17, (1.2, .95, .85), B.Rp, .07, 11); collar(B.pel + V((0, 0, .09)), B.mid - B.pel, .17, .06)
    return B


def mender(p):
    """A surgeon with four arms, bent over whoever lies on its table."""
    z = wagon(p); lean = p.do(.42, [(0, .60), (.36, .60), (.46, .34), (.92, .34)], [(0, .20)])
    B = rider(p, z, .46, lean, .50, .22, turn=p.do(0, [(0, .10), (.36, -.16), (.46, .10), (.92, .10)], [(0, 0), (.10, .5), (.34, .5), (.46, -.4), (.70, -.4), (.82, 0)]))
    jerk = p.do(0, [(0, 0), (.08, .09, "in"), (.14, 0), (.36, 0), (.50, .06, "in"), (.56, 0), (.68, .06, "in"), (.74, 0)])
    blob(tskin, B.mid, .155, (1.05, .9, 1.1), B.Rc, .06, 10); blob(tskin, B.c(0, .02, .02), .21, (1.3, .85, .95), B.Rc, .08, 12); maw(B.c(0, -.18, -.04), B.way(0, -1, .1), .075, 8, inner=cyan); greeble(B.c(0, .20, .04), B.way(0, 1, .2), .28, .32, .05, 31, 7)
    # Lenses for a face
    hd = B.c(0, -.14, .30); tube(tskin, [B.c(0, .02, .14), hd], [.08, .07], 7); ball(tskin, *hd, .115, (.95, 1.15, 1), lump=.05, seg=10); collar(hd + V((0, .02, .07)), (0, -.3, 1), .12, .05)
    for x, zz, r in ((-.055, .02, .045), (.055, .035, .055), (0, -.05, .035)):
        a = hd + V((x, -.09, zz)); rod(chrome, a, a + V((0, -.09, -.05)), r, n=8); rod(cyan, a + V((0, -.088, -.049)), a + V((0, -.098, -.054)), r * .75, n=7)
    # The table, and one of the faithful on it
    box(chrome, 0, -.38, z, .66, .86, .10, 0, top=.94); box(tint, 0, -.38, z + .10, .58, .78, .04, 0)
    lie = z + .24 + jerk; tube(hide, [(0, -.02, lie), (0, -.24, lie + .03), (0, -.44, lie - .01)], [.12, .14, .10], 8); ball(hide, 0, -.68, lie + .02, .09, seg=9)
    for s in (-1, 1):
        muscle(hide, (s * .13, -.12, lie), (s * .24, -.40, lie - .04), .05, .055, .035); muscle(hide, (s * .06, .06, lie), (s * .09, .22, lie - .02), .06, .06, .04)
    maw((0, -.20, lie + .13), (0, 0, 1), .075, 7, inner=red)
    for i in range(4):                        # each hand holds something else
        s = -1 if i % 2 else 1; low = i > 1; lies = z + .24
        sh = B.c(s * (.26 if not low else .22), 0, .08 if not low else -.12); home = V((s * (.10 + .12 * (i % 3)), -.18 - .16 * (i // 2), lies + .36))
        if low:                               # these two hold the patient down
            wr = p.do(home, [(0, (s * .24, -.44, lies + .22))], [(0, (s * .24, -.44, lies + .26))])
        elif s > 0:                           # this one cuts from the chest down
            wr = p.do(home, [(0, (.06, -.10, lies + .30)), (.06, (.06, -.10, lies + .22), "in"), (.34, (.06, -.42, lies + .22)), (.44, (.34, -.30, lies + .62)), (.90, (.34, -.30, lies + .62))], [(0, home), (.80, home), (.84, (.04, -.34, lies + .44)), (.88, (.10, -.22, lies + .44)), (.92, (.04, -.34, lies + .44))])
        else:                                 # and this one sews
            up = V((-.26, -.30, lies + .86)); wr = p.do(home, [(0, (-.32, -.16, lies + .50)), (.36, (-.32, -.16, lies + .50)), (.46, (-.04, -.18, lies + .22), "in"), (.50, (-.04, -.18, lies + .22)), (.60, up), (.66, (-.04, -.32, lies + .22), "in"), (.70, (-.04, -.32, lies + .22)), (.82, up), (.88, up)], [(0, home), (.80, home), (.84, (-.06, -.24, lies + .44)), (.88, (-.02, -.34, lies + .44)), (.92, (-.06, -.24, lies + .44))])
        e, w, ax = arm(tskin if not low else gum, sh, wr, .32, .33, (s, .3, .15 if not low else -.6), .058, steel=low); tip = wr + V((-s * .02, -.02, -.20)); collar(wr, tip - wr, .048, .06)
        if low:
            hand(gum, wr, tip - wr, (1, 0, 0), .10, 3, .5, thumb=False)
        else:
            rod(chrome, wr, mix(wr, tip, .5), .026, n=6); spike(bright, mix(wr, tip, .45), tip, .032)
            if s < 0 and p.act is not None and .50 < p.act < .90:
                rod(cyan, tip, (-.02, -.18 if p.act < .66 else -.32, lies + .14), .014, n=5)
    for s in (-1, 1):                         # what it mends with
        for y in (.30, .66):
            sac((s * .44, y, z + .16), .105, cyan, (1, 1, 1.35))
        slop((s * .44, .30, z + .36), B.c(s * .16, .14, .10), .032, -.05, False)
    with p.graft("1"):                        # Glands
        for s in (-1, 1):
            for y in (-.10, -.50):
                sac((s * .50, y, z + .14), .11, cyan, (1, 1, 1.3))
            blister(B.c(s * .20, .12, .16), .07, (s, .3, .6))
    with p.graft("2"):                        # Reach
        a, t = B.c(0, .22, .10), B.c(0, .28, .96); rod(chrome, a, t, .040, n=7); ball(cyan, *B.c(0, .28, 1.03), .10, seg=8); collar(t, B.way(0, 0, 1), .13, .05)
        for s in (-1, 1):
            tube(gum, [t, t + V((s * .34, .05, .02)), t + V((s * .58, -.04, -.40))], [.036, .032, .024], 6); ball(cyan, *(t + V((s * .58, -.04, -.44))), .06, seg=7); spike(bright, t + V((s * .58, -.04, -.46)), t + V((s * .58, -.04, -.62)), .025)
    with p.graft("3a"):                       # Field Surgeon
        for s in (-1, 1):
            wr = V((s * .52, -.72, z + .52 - p.do(0, [(0, 0), (.20 + .1 * s, 0), (.28 + .1 * s, .12, "in"), (.38 + .1 * s, .12), (.55, 0)]))); arm(chrome, B.c(s * .20, .12, .14), wr, .56, .56, (s, .2, .8), .050); spike(bright, wr, wr + V((-s * .04, -.02, -.28)), .04)
        maw(B.c(0, .28, .06), B.way(0, 1, .2), .12, 10, inner=red)
    with p.graft("3b"):                       # Growth
        for s in (-1, 1):
            tube(gum, [(s * .40, .74, z + .04), (s * .62, .84, z + .34), (s * .56, .80, z + .74), (s * .34, .70, z + .98)], [.09, .08, .06, .04], 7); box(pale, s * .30, .66, z + .94, .20, .20, .16, 0, (.3, .2, .4)); box(hull, s * .60, .82, z + .30, .16, .16, .14, 0, (.2, .5, .1))


def lobber(p):
    """So fat that it is driven. Its throat has been widened to a siege gun."""
    z = wagon(p); fat = p.key(0, [(0, -.10), (.12, -.08), (REST, 0), (.78, .14)]); bow = p.key(0, [(0, .26), (.12, .20), (REST, 0), (.78, -.16)])
    B = rider(p, z, .34, -.08, .50, .22, bow=bow, drop=p.key(0, [(0, .05), (REST, 0), (.78, -.02)]))
    ball(tskin, *(B.mid + V((0, -.08, -.02))), .36 * (1 + fat * .6), (1.15, 1.05, .95), lump=.10, seg=15); blob(tskin, B.c(0, .02, .02), .29, (1.45, .95, .80), B.Rc, .10, 13)
    m0 = B.mid + V((0, -.46 * (1 + fat * .4), -.02)); maw(m0, (0, -1, .1), .12, 9); drip(m0 + V((.03, -.06, -.10)), .16, .025)
    way = V((0, -.46, .88)); way = (turned(0, bow * .5) @ way).normalized(); a = B.c(0, -.04, .10); q = a + way * p.key(0, [(0, -.14), (.12, -.08), (REST, 0), (.78, .05)])
    tube(tskin, [q, q + way * .22, q + way * .46, q + way * .66], [.20, .22 * (1 + fat * 1.5), .19, .24], 11); collar(q + way * .30, way, .235 * (1 + fat), .06); rod(tint, q + way * .58, q + way * .66, .265, n=10); o = q + way * .68; maw(o, way, .225, 11, p.do(.6, [(0, 1.2), (.10, 1.2), (.24, .2), (.40, .2), (.50, 1.2), (.56, 1.2), (.62, 0, "in"), (.90, 0), (.97, 1.2)]))
    eyes([q + way * .44 + V((x, -.17, .02)) for x in (-.12, 0, .12)], .034); drip(o + V((.08, -.20, -.02)), .20, .03)
    arms = {}
    for s in (-1, 1):                         # it holds on
        sh, wr = B.c(s * .40, 0, .06), V((s * .42, -.52, z + .26)) + V((0, .02 * p.s, 0))
        if s > 0:                             # and with the other hand it feeds itself
            stock = V((.36, .56, z + .52)); lips = o + way * .10 + V((.12, -.04, .06)); wr = p.do(wr, [(0, wr), (.14, wr), (.28, stock), (.35, stock), (.50, lips), (.56, lips - way * .10, "in"), (.60, lips - way * .10), (.72, wr)], [(0, wr), (.40, wr), (.48, m0 + V((.20, -.14, .10))), (.54, m0 + V((.20, -.08, .10)), "in"), (.60, m0 + V((.20, -.14, .10))), (.66, m0 + V((.20, -.08, .10)), "in"), (.78, wr)])
            if p.act is not None and .32 < p.act < .57:
                ball(goo, *(wr + V((-.02, -.04, .12))), .13, lump=.1, seg=9)
        e, w, ax = arms[s] = arm(tskin, sh, wr, .40, .42, (s, .3, -.1), .115, steel=s > 0); hand(tskin, wr, V((0, -.6, -1)), (1, 0, 0), .15, 3, .8, thumb=False)
        rod(chrome, (s * .42, -.60, z), (s * .42, -.56, z + .24), .035, n=6)
    rod(chrome, (-.46, -.56, z + .20), (.46, -.56, z + .20), .035, n=7); rams(sh, *arms[1][:2], wr, ax, .045, .16)
    for s in (-1, 1):
        sac((s * .34, .72, z + .16), .17); slop((s * .34, .72, z + .42), q + way * .16 + V((s * .19, .06, 0)), .042, -.06, False)
    greeble(B.c(0, .28, .0), B.way(0, 1, .1), .34, .34, .05, 33, 8)
    with p.graft("1"):                        # Bigger Shells
        collar(q + way * .46, way, .25, .16); rod(chrome, q + way * .52, q + way * .645, .295, n=10); sac((0, .80, z + .24), .25)
    with p.graft("2"):                        # Loader
        for s in (-1, 1):
            t = o + V((s * .20, .16, -.02 - .10 * p.key(0, [(0, 0), (REST, 0), (.78, 1)]))); arm(chrome, B.c(s * .24, .22, .10), t, .42, .42, (s, .8, .4), .060); hand(chrome, t, (-s * .4, -.6, .3), (0, 0, 1), .13, 3, .7, thumb=False)
    with p.graft("3a"):                       # Fire Shells
        rod(orange, q + way * .50, q + way * .56, .272, n=10)
        for s in (-1, 1):
            ball(orange, s * .34, .72, z + .52, .12, seg=8); rod(night, (s * .30, -.40, z), (s * .30, -.40, z + .34), .06, n=6); ball(orange, s * .30, -.40, z + .38, .07, (1, 1, 1.4), seg=7)
    with p.graft("3b"):                       # Tar
        for s in (-1, 1):
            a = V((s * .56, .12, z)); rod(night, a, a + V((0, 0, .44)), .15, n=9); collar(a + V((0, 0, .12)), (0, 0, 1), .16, .05); collar(a + V((0, 0, .32)), (0, 0, 1), .16, .05); slop(a + V((0, 0, .46)), q + way * .30 + V((s * .22, 0, 0)), .04, -.04, m=dark)
        collar(o, way, .26, .05)


def impaler(p):
    """An archer that is mostly bow: it draws a spike along two rails with its own back."""
    z = wagon(p); draw = p.do(0, [(0, 0), (.34, 0), (.46, .30), (.50, .30), (.60, .65), (.64, .65), (.76, 1), (.97, 1)], [(0, 0), (.30, 0), (.40, .3), (.46, .3), (.50, 0, "in")]); kick = p.key(0, [(0, .16), (.12, .10), (REST, 0), (.80, 0)]); back = draw * -.42 + p.key(0, [(0, .10), (REST, 0), (.80, 0)])
    B = rider(p, z, .56, .50, .50, .22, bow=back)
    blob(tskin, B.mid, .16, (1.05, .9, 1.1), B.Rc, .06, 10); blob(tskin, B.c(0, .02, .02), .24, (1.38, .85, .90), B.Rc, .08, 12); greeble(B.c(0, .21, .04), B.way(0, 1, .2), .34, .34, .05, 35, 7)
    for i in range(4):
        spike(bone, B.c(0, .22, .20 - .12 * i), B.c(0, .38, .28 - .12 * i), .04)
    a, m = V((0, .34, z + .36)), V((0, -1.0, z + .44)); w = (m - a).normalized(); K = V((0, kick, 0))
    for s in (-1, 1):
        rod(chrome, a + V((s * .13, 0, 0)) + K, m + V((s * .13, 0, 0)) + K, .042, n=7); rod(bright, mix(a, m, .1) + V((s * .13, 0, .042)) + K, mix(a, m, .95) + V((s * .13, 0, .042)) + K, .012, n=5)
        for t in (.30, .55, .80):
            greeble(mix(a, m, t) + V((s * .17, 0, 0)) + K, (s, 0, 0), .16, .15, .03, 36 + int(t * 10), 3)
        piston((s * .30, .10, z + .02), mix(a, m, .35) + V((s * .15, 0, -.05)) + K, .05); piston((s * .26, -.62, z + .02), mix(a, m, .80) + V((s * .15, 0, -.05)) + K, .045)
    maw(m + V((0, 0, .0)) + K + w * .02, w, .13, 9, .5)
    # One eye, along the rail
    hd = B.c(0, -.18, .28) + V((p.do(0, None, [(0, 0), (.56, 0), (.62, .12), (.72, .12), (.80, -.12), (.90, -.12), (.97, 0)]), 0, 0)); tube(tskin, [B.c(0, .02, .14), hd], [.095, .08], 7); ball(tskin, *hd, .12, (.95, 1.2, .95), lump=.05, seg=10); box(chrome, hd.x, hd.y + .01, hd.z + .05, .19, .22, .06, 0, top=.7)
    rod(chrome, hd + V((.04, -.08, .01)), hd + V((.04, -.22, -.01)), .055, n=8); rod(eye, hd + V((.04, -.215, -.01)), hd + V((.04, -.23, -.012)), .042, n=7); eyes([hd + V((-.07, -.10, .02)), hd + V((-.085, -.05, .035))], .022)
    # Both hands draw the bar that the spike sits on
    bar = mix(a, m, .46 - .34 * draw) + V((0, 0, .06)) + K * p.key(0, [(0, 1), (REST, 0), (.8, 0)]); tip = bar + w * .80; rod(chrome, bar - V((.27, 0, 0)), bar + V((.27, 0, 0)), .030, n=6); there = p.act is None or p.act > .30
    if there:
        rod(bright, bar, tip, .036, n=7); spike(bright, tip, tip + w * .24, .072)
    for s in (-1, 1):
        sh, wr = B.c(s * .32, 0, .06), bar + V((s * .24, .05, .02)); e, f, ax = arm(tskin, sh, wr, .36, .36, (s, .7, .2), .095, fore=gum); rams(sh, e, f, wr, ax, .034, .12); hand(gum, wr, V((0, -1, -.3)), (1, 0, 0), .12, 3, .9, thumb=False)
        sac((s * .42, .66, z + .15), .12); slop((s * .42, .66, z + .34), e + V((0, .05, 0)), .034, -.02, False)
    with p.graft("1"):                        # Hardened Tip
        for i in range(3):
            c = V((-.46, -.10 + i * .06, z + .08 + i * .10)); rod(chrome, c, c + V((0, .50, 0)), .032, n=6); spike(tint, c, c - V((0, .20, 0)), .055)
        if there:
            rod(tint, tip - w * .06, tip + w * .04, .075, n=8)
            for s in (-1, 1):
                spike(tint, tip, tip - w * .18 + V((s * .14, 0, 0)), .04)
    with p.graft("2"):                        # Long Rail
        for s in (-1, 1):
            rod(chrome, m + V((s * .13, 0, 0)) + K, m + w * .50 + V((s * .13, 0, 0)) + K, .046, n=7)
        for t in (.12, .42):
            collar(m + w * t + K, w, .20, .07); rod(cyan, m + w * (t - .05) + K, m + w * (t + .05) + K, .17, n=9)
    with p.graft("3a"):                       # Skewer
        for s in (-1, 1):
            sac((s * .24, .84, z + .14), .10, cyan, (1, 1, 1.6))
        for t in (.42, .66, .90):
            collar(mix(a, m, t) + K, w, .205, .05); rod(cyan, mix(a, m, t) - w * .04 + K, mix(a, m, t) + w * .04 + K, .185, n=9)
    with p.graft("3b"):                       # Harpoon
        c = V((0, -.42, z + .20)); rod(night, c - V((.20, 0, 0)), c + V((.20, 0, 0)), .16, n=9)
        for s in (-1, 1):
            rod(tint, c + V((s * .20, 0, 0)), c + V((s * .25, 0, 0)), .19, n=9)
        tube(bright, [c + V((0, -.12, .10)), c + V((0, -.40, .10)), tip if there else m], [.022] * 3, 5)


TELLS = dict(acts=16, idles=10)
person("mauler", mauler, (.27, .58, .13), **TELLS)
person("spitter", spitter, (.28, .50, .12), **TELLS)
person("marksman", marksman, (.33, .54, .17), **TELLS)
person("stalker", stalker, (.44, .46, .22), acts=12, idles=10)
person("bulwark", bulwark, (.21, .60, .09), acts=14, idles=10)
person("breaker", breaker, (.28, .56, .12), **TELLS)
person("lure", lure, (.36, .52, .16), acts=14, idles=12)
person("revenant", revenant, (.42, .52, .19), acts=14, idles=12)
person("behemoth", behemoth, (.26, .66, .11), **TELLS)
person("strider", strider, (.36, .6, .22), **TELLS)
person("martyr", martyr, (0, .5, 0), walk=16, acts=10, idles=10, stride=.70 * TAU)
WHEELS = (TREAD * ROLL * .25, .5, 0)
person("mender", mender, WHEELS, "work", 8, 24, idles=10)
person("lobber", lobber, WHEELS, walk=8, acts=20, idles=10)
person("impaler", impaler, WHEELS, walk=8, acts=20, idles=10)
