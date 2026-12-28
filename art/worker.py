"""The worker, the woodcutter and the quarrier: small people of the cult in a harness of
pneumatics. Its crane works for them, and their own hands help. See cult.py."""
from cult import *


def crew(p, tool, face):
    """tool: "claw", "saw" or "drill". face: which species."""
    dip = .5 + .5 * p.round(); busy = p.work is not None
    B = body(p, .52, .36, .10 + (.22 + .10 * p.round() if busy else 0), .24, .028, .035, turn=.14 * p.round(.25), drop=.03 * dip if busy else 0)
    for s in (-1, 1):
        leg(p, s, B.h(s * .11, 0, -.01), .19, (.09 * s if p.stands else 0) + .02, .27, .27, .085, hide, .25, shin=True)
        piston(B.h(s * .19, .10, .06), B.h(s * .16, .02, -.14), .030)
    blob(hide, B.pel, .125, (1.2, .95, .8), B.Rp, .06, 10); collar(B.pel + V((0, 0, .07)), B.mid - B.pel, .135, .06)
    blob(hide, B.mid, .14, (1.1, .95, 1.1), B.Rc, .06, 10); blob(hide, B.c(0, .01, .01), .17, (1.25, .85, .85), B.Rc, .06, 11)
    # An apron and shoulder plates in the color of its trade
    f = frame(B.c(0, -.145, -.05), B.way(0, -1, .02), B.way(0, 0, 1)); chip(tint, f, 0, -.02, 0, .23, .30, .04, .92); maw(f[0] + f[3] * .045 + f[2] * .03, f[3], .06, 7)
    H = turned(.12 * p.round(.25), .10 + (.15 if busy else 0)); hd = B.c(0, -.07, .27); q = lambda *z: hd + H @ V(z); tube(hide, [B.c(0, .02, .12), hd], [.075, .065], 6)
    if face == "round":
        blob(hide, hd, .115, (1, 1.05, 1), H, .05, 10); eyes([q(-.05, -.105, .01), q(.05, -.105, .01), q(0, -.115, .045)], .024); tube(gum, [q(0, -.10, -.04), q(0, -.16, -.10), q(.03, -.13, -.17)], [.03, .026, .012], 5)
    elif face == "long":
        blob(pink, hd, .10, (.95, 1, 1), H, .05, 10); tube(pink, [q(0, -.05, -.02), q(0, -.17, -.05), q(0, -.25, -.12)], [.075, .055, .035], 7); eyes([q(-.075, -.07, .03), q(.075, -.07, .03)], .028)
    else:
        blob(grey, hd, .115, (1.25, .95, .9), H, .06, 10); eyes([q(-.10, -.085, .02), q(.10, -.085, .02)], .026); maw(q(0, -.11, -.03), H @ V((0, -1, 0)), .05, 6)
    ball(tint, *q(0, .01, .035), .135, (1.15 if face == "flat" else 1, 1, .85), H.to_euler(), seg=12, cut=0); box(tint, *q(0, -.10, .03), .24, .12, .025, 0, H.to_euler(), top=.8)
    # The pump, its tanks, and the crane over one shoulder
    greeble(B.c(0, .20, -.02), B.way(0, 1, 0), .28, .32, .06, 41, 9, up=B.way(0, 0, 1))
    for s in (-1, 1):
        sac(B.c(s * .10, .32, .08), .085, scale=(1, 1, 1.35)); slop(B.c(s * .10, .32, .25), B.c(s * .21, .06, .14), .026, -.05, False)
    base = B.c(.17, .16, .20)
    tip = V((.24, -.52 - .05 * p.round(.25), .30 + .24 * (1 - dip))) if busy else B.c(.25, -.34 + .03 * p.c, .30)
    e, w, ax = B.c(.17, .16, .20), 0, 0
    e = bend(base, tip, .40, .42, (.15, .25, 1)); w = (tip - e).normalized(); ax = V((1, 0, 0))
    ball(night, *base, .055, seg=7); rod(tint, base, e, .038, .030, n=6); rod(chrome, e, tip, .032, .026, n=6); hinge(e, ax, .048, .13)
    piston(base + B.way(0, .08, .04), mix(e, tip, .25) + V((0, .02, .06)), .034); piston(B.c(.17, -.02, .14), mix(base, e, .75), .034); slop(base + V((.03, .06, 0)), mix(e, tip, .5) + V((.03, 0, .04)), .020, .06, False, m=hose)
    down = V((0, -.25, -1)).normalized(); collar(tip, down, .05, .08); spin = ((p.walk or 0) + (p.work or 0) * 2) * TAU / 8 * 2
    if tool == "claw":
        grip(tip, down, ax, .15 + .8 * dip if busy else .4, .62)
    elif tool == "saw":
        o = tip + down * .15; rod(bright, o - V((.012, 0, 0)), o + V((.012, 0, 0)), .165, n=16); rod(tint, o - V((.03, 0, 0)), o + V((.03, 0, 0)), .05, n=7)
        for i in range(8):
            a = spin + i * TAU / 8; c = V((0, math.cos(a), math.sin(a))); spike(bright, o + c * .155, o + c * .215 + V((0, -math.sin(a), math.cos(a))) * .05, .026)
        tube(chrome, [o + V((0, math.cos(t) * .20, math.sin(t) * .20)) for t in (.5, 1.2, 1.9, 2.6)], [.035] * 4, 6)
    else:
        rod(chrome, tip, tip + down * .12, .075, .085, n=8); rod(tint, tip + down * .10, tip + down * .14, .095, n=8); cone = tip + down * .14; spike(bright, cone, cone + down * .28, .088)
        for i in range(6):
            a = spin + i * 1.15; t = i / 6; r = .092 * (1 - t); ball(night, *(cone + down * .27 * t + V((math.cos(a) * r, math.sin(a) * r, 0))), .020 * (1.2 - t), seg=5)
    # What it was born with
    skin_ = {"round": hide, "long": pink, "flat": grey}[face]
    for s in (-1, 1):
        sh = B.c(s * .20, 0, .06); wr = hang(p, s, sh, .09, .15, .24, .14)
        if busy:
            wr = V((s * (.13 if s < 0 else .10), -.40, .40 + .10 * p.round(.5 if s < 0 else 0)))
        e2, w2, a2 = arm(skin_, sh, wr, .235, .235, (s, .6, -.1), .055, steel=s < 0); hand(skin_, wr, w2, a2, .10, 3, .6, .2, thumb=False)
        blob(tint, sh + V((s * .02, 0, .045)), .085, (1.1, 1.1, .6), B.Rc, 0, 8)


for name, tool, face in (("worker", "claw", "round"), ("woodcutter", "saw", "long"), ("quarrier", "drill", "flat")):
    person(name, lambda p, t=tool, f=face: crew(p, t, f), (.32, .48, .13), "work", 12, 8)
