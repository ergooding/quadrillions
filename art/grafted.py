"""Units of the cult that have become their own weapons: the Warden and the Grinder.

Mostly metal, with dark, oiled wood, and cloth only where something has to be carried. Their flesh is
thick clay with large, simple lumps.
"""
from cult import *

oiled, oiled2 = plank, plank2      # oak that drank oil for years
sack = mat("sack", (0.40, 0.31, 0.19), .9, skin="canvas", edge=1.2)
local = mat("local", (0.24, 0.42, 0.66), .4, skin="clay", edge=1.2)           # what is left of the locals
gore = mat("gore", (0.42, 0.03, 0.05), .1, skin="wet", edge=1.2)
raw = mat("raw", (0.76, 0.40, 0.29), .25, skin="clay", alive=1.0, edge=1.2)       # bare flesh, for whoever isn't green
flushed = mat("flushed", (0.80, 0.36, 0.32), .2, skin="clay", alive=1.0, edge=1.2)
# Arms of others. Each has to be told from the rest and from the flesh it is sewn to from far away
drowned = mat("drowned", (0.16, 0.40, 0.74), .3, skin="clay", edge=1.2)
jaundiced = mat("jaundiced", (0.80, 0.56, 0.08), .3, skin="clay", edge=1.2)
bruised = mat("bruised", (0.40, 0.20, 0.52), .3, skin="clay", edge=1.2)
steel = mat("steel_", (0.50, 0.53, 0.60), .15, skin="steel")


def plate(m, base, along, across, outline, thick):
    """A flat piece with an outline of (along, across), thinner at its far side."""
    u, v = V(along).normalized(), V(across).normalized()
    n = u.cross(v).normalized()
    n_ = len(outline)
    pts = [V(base) + u * a + v * b + n * thick * t for t in (-1, 1) for a, b in outline]
    faces = [tuple(range(n_)), tuple(range(2 * n_ - 1, n_ - 1, -1))] + [(i, (i + 1) % n_, (i + 1) % n_ + n_, i + n_) for i in range(n_)]
    return mesh("plate", pts, faces, m)


def funnel(m, o, R, low, high, h, thick=.03):
    """A hopper that stands open: four walls that lean out, dark inside."""
    a, b, c, d = low[0] / 2, low[1] / 2, high[0] / 2, high[1] / 2
    ring = lambda x, y, z: [V(o) + R @ V(q) for q in ((-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z))]
    v = ring(a, b, 0) + ring(c, d, h) + ring(c - thick, d - thick, h) + ring(a - thick, b - thick, 0)
    f = [(i + 4 * k, (i + 1) % 4 + 4 * k, (i + 1) % 4 + 4 * k + 4, i + 4 * k + 4) for k in range(3) for i in range(4)]
    mesh("inside", v[8:], [tuple(j - 8 for j in q) for q in f[8:]], hole)
    return mesh("funnel", v[:12], f[:8], m)


# --- the Warden ------------------------------------------------------------------------------

WIDE, TALL = 1.04, 1.02            # of the shield, which is as wide as a cell once it is scaled


def shield(p, c, out, up=(0, 0, 1)):
    """A door of oiled planks in an iron rim, bent around whoever grew into it. Returns a function that
    gives a spot on it: across, up and out."""
    f = frame(c, out, up)
    curve = lambda x: -.30 * x * x
    at = lambda x, y, z=0.0: f[0] + f[1] * x + f[2] * y + f[3] * (z + curve(x))
    n = 6
    for i in range(n):
        x = ((i + .5) / n - .5) * (WIDE - .06)
        lean = Matrix.Rotation(math.atan(.60 * x), 3, f[2]) @ Matrix((f[1], f[2], f[3])).transposed()
        q = at(x, 0, -.030)
        box(oiled if i % 2 else oiled2, *q, WIDE / n * .96, TALL * (.95 if i in (0, n - 1) else 1.0), .06, 0, lean.to_euler())
    xs = [(i / 6 - .5) * WIDE for i in range(7)]
    for y in (-TALL / 2, TALL / 2):                    # the rim
        tube(steel, [at(x, y * (1 - .05 * (abs(x) > .4))) for x in xs], [.042] * 7, 6, steps=1)
    for x in (xs[0], xs[-1]):
        tube(steel, [at(x, -TALL * .47), at(x, 0), at(x, TALL * .47)], [.042] * 3, 6, steps=1)
    for y in (-.27, .27):                              # and two bands across, in its color
        for a, b in zip(xs, xs[1:]):
            q, g = at((a + b) / 2, y, .032), (at(b, y) - at(a, y))
            lean = Matrix((g.normalized(), f[2], g.normalized().cross(f[2]))).transposed()
            box(tint, *q, g.length * 1.02, .125, .030, 0, lean.to_euler())
        for x in (-.40, -.24, .24, .40):
            bead(bright, at(x, y, .070), .028)
    return at, f


def warden(p):
    """A foot soldier whose one arm ends in a shield and the other in a sword. Nobody can say where the
    man stops."""
    W = p.walled
    push = p.do(0, [(0, -.12), (.10, -.14), (.35, 0), (.62, .05), (.90, .05)], [(0, 0), (.40, 0), (.50, -.06), (.60, 0)]) if W else 0
    turn = p.do(0, [(0, .10), (.4, 0), (.7, -.12), (.9, -.12)]) if W else p.do(0, [(0, .55, "in"), (.10, .70), (.40, 0), (.66, -.70), (.90, -.80)], [(0, 0), (.15, -.18), (.70, -.18), (.85, 0)])
    bow = (.20 if W else 0) + (p.do(0, [(0, .16), (.4, 0), (.7, -.05), (.9, -.05)]) if W else p.do(0, [(0, .24, "in"), (.10, .30), (.40, 0), (.66, -.14), (.90, -.18)], [(0, 0), (.15, .10), (.70, .10), (.85, 0)]))
    B = body(p, .60 if not W else .52, .46, .10, .16, .03, .04, turn, bow, p.do(0, [(0, -.16, "in"), (.10, -.18), (.40, 0), (.90, .06)]) * (.4 if W else 1), 0, at=(0, .10 if W else 0))
    for s in (-1, 1):
        leg(p, s, B.h(s * .13, 0, -.02), .19, (.16 * s if p.stands else 0) + (.10 if W else .02), .31, .30, .125, tskin, .26, shin=s > 0, cut=gum)
    # A soft belly between a chest and legs of muscle
    blob(paunch, B.pel, .18, (1.15, .95, .8), B.Rp, .05, 12); blob(paunch, B.mid, .22, (1.08, 1.0, 1.0), B.Rc, .05, 12); thorax(B, tskin, gum, .84)
    collar(B.pel + V((0, 0, .09)), B.mid - B.pel, .20, .07); armor(B.c(0, -.215, -.10), B.way(0, -1, 0), .26, .20); pump(B.c(0, .20, -.21), B.way(0, 1, 0), .24, .18)
    box(sack, *B.h(0, -.17, -.24), .17, .03, .26, 0, (B.Rp @ turned(0, .10 * p.c)).to_euler(), top=1.1)          # all the cloth it has
    # The head: a kettle hat that has been worn for so long that it healed over
    H = turned(p.do(0, None, [(0, 0), (.15, -.55), (.70, -.55), (.85, 0)]) if not W else p.do(0, None, [(0, 0), (.10, .5), (.30, .5), (.40, 0), (.65, -.5), (.85, -.5)]), .05 + bow * .2)
    hd = B.c(0, -.10, .30); q = lambda *z: hd + H @ V(z)
    tube(tskin, [B.c(0, .0, .14), hd], [.16, .12], 8); ball(tskin, *q(0, -.01, .02), .155, (1, 1.05, .95), lump=.04, seg=12)
    up = H @ V((0, 0, 1)); rod(chrome, q(0, 0, .085), q(0, 0, .115), .245, .225, n=12); rod(steel, q(0, 0, .11), q(0, 0, .215), .165, .10, n=10); ball(steel, *q(0, 0, .205), .10, (1, 1, .6), seg=9)
    rod(tint, q(0, 0, .115), q(0, 0, .145), .172, .165, n=10); spike(bone, q(0, 0, .24), q(0, .03, .40), .04)
    eyes([q(-.065, -.145, .03), q(.06, -.15, .025)], .034); maw(q(0, -.145, -.065), H @ V((0, -1, -.1)), .05, 7, .6)
    ball(pink, *B.c(-.21, .10, .22), .085, lump=.05, seg=9); eyes([B.c(-.25, .175, .24), B.c(-.18, .18, .24)], .024)   # the other head didn't get far, and watches its back
    # The shield. It goes ahead of it in a wall, and hangs at its left the rest of the time
    y = p.c * .05
    c = V((.0, -.44 + push + (B.pel.y - .10) * .5, .575)) if W else V((.47, -.20 + y, .64 + .02 * p.s)) + V((B.pel.x, B.pel.y * .6, 0)) + p.do(V((0, 0, 0)), [(0, (.02, .20, .02), "in"), (.10, (.02, .22, .02)), (.40, (0, 0, 0)), (.66, (-.16, -.24, .10)), (.90, (-.18, -.26, .12))], [(0, (0, 0, 0)), (.15, (-.12, -.12, .06)), (.70, (-.12, -.12, .06)), (.85, (0, 0, 0))])
    out = V((0, -1, .10 + p.do(0, [(0, .10), (.4, 0)]))) if W else V(p.do(V((.80, -.80, .06)), [(0, (1, -.10, .10), "in"), (.10, (1, 0, .10)), (.40, (.8, -.8, .06)), (.66, (.25, -1, .10)), (.90, (.2, -1, .10))], [(0, (.8, -.8, .06)), (.15, (.35, -1, .25)), (.70, (.35, -1, .25)), (.85, (.8, -.8, .06))]))
    at, f = shield(p, c, out)
    maw(at(0, 0, .05), f[3], .135, 10, p.do(.6, [(0, 1.2), (.15, 1.2), (.4, .5), (.9, .3)], [(0, .5), (.40, .5), (.50, 1.1), (.75, 1.1), (.85, .5)])); collar(at(0, 0, .02), f[3], .20, .06)
    sh = B.c(.31, 0, .06); wr = at(0, .02, -.10); e, w, ax = brawn(gum, sh, wr, .30, .30, (1, .5, -.3), .110, B.way(1, 0, .2), cap=tskin, fore=tskin, few=True)
    ball(gum, *at(0, .0, -.07), .13, (1.2, 1.2, .8), lump=.08, seg=10)                            # where it has grown in
    for x, z in ((-.50, .16), (-.51, -.06), (.50, .30), (.12, .51), (-.10, .51)):                  # and grips it from behind
        r0 = at(x * .22, z * .22, -.09); r1 = at(x * 1.02, z * 1.02, -.05); r2 = at(x * 1.03, z * 1.03, .07); r3 = at(x * .86, z * .86, .085)
        tube(gum, [r0, r0.lerp(r1, .6) - f[3] * .05, r1, r2, r3], [.05, .045, .04, .038, .016], 6, steps=2)
    # The sword, out of the stump of the other arm
    s0 = B.c(-.31, 0, .06)
    if W:
        g = p.do(V((-.40, -.12, 1.10)), [(0, (-.30, -.52, 1.10), "in"), (.10, (-.30, -.54, 1.08)), (.40, (-.40, -.12, 1.12)), (.70, (-.42, .12, 1.16)), (.90, (-.42, .14, 1.16))], [(0, (-.40, -.12, 1.10)), (.40, (-.40, -.12, 1.10)), (.46, (-.38, -.20, 1.24)), (.50, (-.38, -.24, 1.12), "in"), (.56, (-.38, -.20, 1.22)), (.60, (-.38, -.24, 1.12), "in"), (.70, (-.40, -.12, 1.10))])
        d = p.do(V((.12, -1, .22)), [(0, (.14, -1, -.18), "in"), (.10, (.14, -1, -.20)), (.40, (.12, -1, .22)), (.90, (.12, -1, .10))], [(0, (.12, -1, .22)), (.40, (.12, -1, .22)), (.46, (.30, -1, .5)), (.50, (.45, -1, .05), "in"), (.56, (.40, -1, .4)), (.60, (.45, -1, .05), "in"), (.70, (.12, -1, .22))])
    else:
        rest = V((-.44, -.26 - .10 * p.c, .66 + .03 * abs(p.c))) + V((B.pel.x, B.pel.y, 0))
        g = p.do(rest, [(0, (-.02, -.60, .72), "in"), (.10, (.20, -.50, .60)), (.40, rest), (.66, (-.55, .16, 1.16)), (.90, (-.56, .22, 1.20))], [(0, rest), (.15, (-.36, -.40, .92)), (.27, (-.16, -.50, 1.02)), (.36, (-.38, -.40, .88)), (.48, (-.16, -.50, 1.02)), (.57, (-.38, -.40, .88)), (.70, (-.16, -.50, 1.02)), (.85, rest)])
        up_ = V((-.45, -.45, .80)); d = p.do(up_, [(0, (.55, -1, -.10), "in"), (.10, (1, -.45, -.20)), (.40, up_), (.66, (-.55, .60, .75)), (.90, (-.45, .75, .70))], [(0, up_), (.15, (.75, -.55, .45)), (.70, (.75, -.55, .45)), (.85, up_)])
    d = V(d).normalized(); e, w, ax = brawn(gum, s0, g, .30, .29, (-1, .5, -.2), .115, B.way(-1, 0, .2), cap=tskin, fore=tskin, few=True)
    edge = V((0, 0, -1)) if W else V(p.do(V((0, -1, -.3)), [(0, (.9, 0, -.4), "in"), (.10, (.6, -.8, -.4)), (.40, (0, -1, -.3)), (.66, (0, .5, 1)), (.90, (0, .5, 1))]))
    edge = (edge - d * edge.dot(d)).normalized()
    ball(gum, *g, .115, (1, 1, 1), lump=.10, seg=10); collar(g + d * .09, d, .105, .07)
    for i in range(4):                                 # bolts, and flesh that climbs up the blade
        o = edge.cross(d) * math.cos(i * TAU / 4 + .7) + edge * math.sin(i * TAU / 4 + .7); tube(gum, [g + o * .08, g + o * .085 + d * .14, g + o * .035 + d * .27], [.042, .036, .012], 5, steps=2)
    long = .96
    plate(steel, g + d * .08, d, edge, [(0, -.065), (long * .80, -.065), (long, .02), (long * .90, .145), (long * .70, .170), (long * .30, .090), (0, .07)], .024)
    plate(bright, g + d * .08, d, edge, [(long * .30, .070), (long * .70, .145), (long * .90, .120), (long, .012), (long * .92, .158), (long * .70, .195), (long * .30, .112)], .013)
    plate(night, g + d * .14, d, edge, [(0, -.01), (long * .55, -.01), (long * .55, .018), (0, .018)], .027)
    piston(s0 + V((0, .10, .02)), e + V((0, .08, .02)), .036); feed((B.c(.06, .24, -.12), B.way(.3, 1, .6)), (at(.30, -.12, -.06), -f[3]), .032, .04)   # from the pump on its back into the shield
    with p.graft("1"):                                 # Thick Boards: a second door on the first
        for i in range(4):
            x = (i - 1.5) * .20; q_ = at(x, -.27 if i % 2 else -.24, .075); lean = Matrix.Rotation(math.atan(.60 * x), 3, f[2]) @ Matrix((f[1], f[2], f[3])).transposed(); box(oiled2 if i % 2 else oiled, *q_, .19, .36, .05, 0, lean.to_euler())
        for x in (-.44, .44):
            for z in (-.40, .40):
                armor(at(x, z, .05), f[3], .18, .18, .05, up=f[2], tinted=False)
        for s in (-1, 1):
            blob(steel, B.c(s * .33, 0, .16), .15, (1.15, 1.2, .6), B.Rc, .03, 9)
    with p.graft("2"):                                 # Long Blade: it goes on
        t0 = g + d * (.08 + long * .72)
        plate(steel, t0, d, edge, [(0, -.075), (.36, -.03), (.52, .10), (.34, .20), (0, .17)], .030); plate(bright, t0, d, edge, [(0, .15), (.34, .185), (.52, .09), (.36, .225), (0, .20)], .014)
        for i in range(3):
            spike(bone, g + d * (.30 + .16 * i) - edge * .04, g + d * (.24 + .16 * i) - edge * .17, .034)
    with p.graft("3a"):                                # Barbed Rims
        for x, z in [(-.52, z) for z in (-.34, 0, .34)] + [(.52, z) for z in (-.34, 0, .34)] + [(x, .52) for x in (-.3, 0, .3)]:
            a = at(x, z, .02); o = (f[1] * x + f[2] * z).normalized(); horn(bright, [a, a + f[3] * .12 + o * .05, a + f[3] * .24 - o * .04], .045, 6)
    with p.graft("3b"):                                # Locked Shields: jaws on both sides
        for x in (-.52, .52):
            o = f[1] * (1 if x > 0 else -1)
            for z in (-.30, .30):
                a = at(x, z, .02); armor(a, f[3], .16, .20, .05, up=f[2], tinted=False); tube(chrome, [a + f[2] * .07, a + f[2] * .07 + o * .13, a - f[2] * .02 + o * .15], [.035, .035, .02], 6); rod(cyan, a + f[3] * .06, a + f[3] * .085, .045, n=7)


# --- the Grinder -----------------------------------------------------------------------------

def leftover(a, way, size=1.0, foot=False):
    """An arm or leg of a local, that points along way with its hand or foot."""
    a, way = V(a), V(way).normalized(); side = way.cross(V((.3, .2, 1))).normalized(); k = a + way * .20 * size + side * .03 * size; b = k + way * .18 * size - side * .02 * size
    bead(gore, a, .058 * size); spike(bone, a, a - way * .10 * size, .026 * size); tube(local, [a, a.lerp(k, .5), k, b], [.058 * size, .064 * size, .046 * size, .036 * size], 7, steps=2)
    if foot:
        c = b + side * .10 * size; tube(local, [b, b + way * .03 * size, c], [.04 * size, .05 * size, .034 * size], 6)
        return
    bead(local, b + way * .04 * size, .052 * size)
    for i in (-1, 0, 1):
        rod(local, b + way * .06 * size + side * i * .03 * size, b + way * .15 * size + side * i * .055 * size, .018 * size, n=5)


def grinder(p):
    """A cook as wide as a door, whose belly is a mincer. Nothing is left of it but a
    torso on legs. Three arms that were never its own feed it from the sack on its back, and it swells until it has to let go."""
    kick = p.do(0, [(0, .10), (.06, .16, "out"), (.22, 0), (.90, -.02)])
    # It leans back to reach behind, shoves with its weight, and swells before it lets go
    bow = p.do(0, [(0, -.16), (.06, -.22, "out"), (.24, 0), (.36, .02), (.46, -.10), (.56, .20, "in"), (.62, .08), (.68, .20, "in"), (.76, -.06), (.94, -.10)], [(0, 0), (.22, .02), (.38, -.06), (.70, -.06), (.78, .14, "in"), (.90, 0)])
    turn = p.do(0, [(0, 0), (.12, 0), (.26, -.38), (.34, -.38), (.48, 0), (.94, 0)], [(0, 0), (.10, 0), (.22, -.36), (.30, -.36), (.42, 0)])
    shake = 0 if p.act is None or p.act < .60 else math.sin(p.act * TAU * 12) * .018
    B = body(p, .44, .40, .06, .14, .03, .055, turn, bow, kick, p.do(0, [(0, .05), (.08, .07), (.24, 0), (.94, .02)]), at=(shake, 0))
    for s in (-1, 1):
        leg(p, s, B.h(s * .24, .02, .0), .31, (.12 * s if p.stands else 0) + .02, .25, .24, .165, raw, .33, cut=gum)
    blob(raw, B.pel, .25, (1.35, 1.0, .75), B.Rp, .05, 12)
    # The drum of the mincer lies across its belly
    dr = B.c(0, -.03, -.10); x, y_, z = B.way(1, 0, 0), B.way(0, 1, 0), B.way(0, 0, 1); Rd = Matrix((x, y_, z)).transposed()
    rod(chrome, dr - x * .36, dr + x * .36, .30, n=16)
    for t in (-.35, -.12, .12, .35):
        rod(steel if abs(t) > .3 else night, dr + x * (t - .035), dr + x * (t + .035), .335, n=16)
    for t in (-1, 1):
        rod(tint, dr + x * t * .385, dr + x * t * .41, .29, n=14); rod(night, dr + x * t * .40, dr + x * t * .44, .13, n=9)
    for i in range(5):                                 # a cradle of oiled oak keeps it off its legs
        a = -.95 + i * .30 - .55; o = y_ * math.cos(a) + z * math.sin(a); r_ = Matrix((x, o.cross(x), o)).transposed(); box(oiled if i % 2 else oiled2, *(dr + o * .30), .74, .15, .07, 0, r_.to_euler())
    # Its back and shoulders grow over the machine
    hump = blob(raw, B.c(0, .16, .06), .31, (1.42, .80, .90), B.Rc, .06, 14)
    for s in (-1, 1):
        # Where its own arms were, the flesh has closed, and is held together with stitches
        c = B.c(s * .36, .03, .12); o_ = B.way(s, -.25, .10).normalized(); blob(raw, c, .215, (1.0, 1.0, .95), B.Rc, .05, 12); ball(flushed, *(c + o_ * .185), .075, lump=.12, seg=8)
        for i in range(4):
            a = i * TAU / 4 + .5; q = o_.cross(y_).normalized(); q = q * math.cos(a) + o_.cross(q) * math.sin(a); rod(night, c + o_ * .175 + q * .055, c + o_ * .165 + q * .125, .015, n=4)
        # and it has grown around the drum
        tube(raw, [dr + x * s * .235 + (y_ * math.cos(i * TAU / 6) + z * math.sin(i * TAU / 6)) * .325 for i in range(7)], [.078 + .014 * math.sin(i * TAU / 3) for i in range(7)], 7, steps=2)
        tube(gum, [B.c(s * .36, -.02, .14), B.c(s * .30, -.20, .10), B.c(s * .26, -.31, -.06)], [.09, .07, .025], 7)
    # The barrel, short and wide
    wide = p.do(1, [(0, 1.12), (.12, 1.0), (.62, 1.0), (.94, .90)]); m0 = dr - y_ * .22 - z * .02; aim = B.way(0, -1, .02); aim = V((aim.x, aim.y, .02 + aim.z * .3)).normalized(); m1 = m0 + aim * .34
    rod(night, m0, m0 + aim * .16, .20, n=12); rod(steel, m0 + aim * .10, m1, .155, .185 * wide, n=12); collar(m0 + aim * .13, aim, .215, .06); collar(m1 - aim * .02, aim, .205 * wide, .05); maw(m1 + aim * .01, aim, .15 * wide, 10, p.do(.55, [(0, 0), (.10, .1), (.3, .6), (.9, 1.0)]), m=bright, inner=gore)
    drip(m1 - z * .16, .16, .024); drip(m1 - z * .14 + x * .09, .10, .018)
    # The hopper stands open to the sky, where a neck would be
    o = B.c(0, .06, .16); funnel(chrome, o, B.Rc, (.26, .24), (.66, .52), .30, .035); up_ = B.way(0, 0, 1); box(gore, *(o + up_ * .05), .30, .26, .03, 0, B.Rc.to_euler())
    q_ = [o + B.Rc @ V(k) for k in ((-.34, -.27, .30), (.34, -.27, .30), (.34, .27, .30), (-.34, .27, .30))]
    for a, b in zip(q_, q_[1:] + q_[:1]):
        rod(tint, a, b, .035, n=6)
    spin = p.do(0, [(0, 0), (.18, 0), (.94, 3 * TAU)]) if p.act is not None else (p.idle or 0) * TAU
    for s in (-1, 1):                                  # two rollers with teeth, that turn against each other
        c = o + B.Rc @ V((0, s * .075, .12)); rod(night, c - x * .15, c + x * .15, .055, n=7)
        for i in range(4):
            a = s * spin + i * TAU / 4; k = (y_ * math.cos(a) + z * math.sin(a)); spike(bright, c + k * .04 + x * (-.09 + .06 * i), c + k * .13 + x * (-.09 + .06 * i), .026)
    # Its head sits low in front of the hopper, and never sees what goes in
    H = turned(turn * -.5 + p.do(0, None, [(0, 0), (.10, .35), (.22, -.5), (.42, 0)]), .10 + bow * .3); hd = B.c(0, -.23, .17); h = lambda *k: hd + H @ V(k)
    blob(raw, hd, .165, (1.18, .95, .88), H, .05, 13); blob(flushed, h(0, -.12, -.075), .10, (1.5, .8, .7), H, .05, 10); eyes([h(-.085, -.135, .055), h(.085, -.135, .055)], .036); box(night, *h(0, -.165, -.075), .16, .03, .022, 0, H.to_euler())
    rod(bright, h(0, 0, .11), h(0, .01, .20), .15, .155, n=11); collar(h(0, 0, .12), H @ V((0, 0, 1)), .165, .04)      # a cook's hat of tin
    # The sack, and what sticks out of it
    k = B.c(-.06, .44, -.16) + V((0, .03 * p.c, .02 * p.s)); ball(sack, *k, .30, (1.25, .85, 1.12), lump=.10, seg=14)
    tube(sack, [k + V((math.cos(i * TAU / 8) * .25, math.sin(i * TAU / 8) * .17, .29)) for i in range(9)], [.045] * 9, 6, steps=1); rod(gore, k + V((0, 0, .24)), k + V((0, 0, .29)), .20, n=9)
    leftover(k + V((.12, .02, .24)), (.45, .15, 1), .95); leftover(k + V((.02, .08, .24)), (-.05, .5, 1), .90, True); leftover(k + V((-.17, .04, .22)), (-.7, .2, .9), .75)
    for s in (-1, 1):
        ends = k + V((s * .26, -.10, .22)), B.c(s * .28, -.18, .14)
        tube(night, [ends[0], B.c(s * .30, .10, .30), ends[1]], [.032] * 3, 6)
        collar(ends[0], (0, -.6, .8), .055, .05); collar(ends[1], B.way(0, -.7, -.7), .055, .05)      # buckles
    # Arms of others, the only ones it has, that take turns: two fetch, and the third rams it down
    mouth = o + up_ * .30; inside = k + V((0, -.02, .36)); act, busy = p.act, p.idle if p.stands else None
    def turns(late):
        """How far one is through its round, from 0 to 1, or None while it walks. Between two shots both go once."""
        return (act - late) % 1 if act is not None else (busy + late) % 1 if busy is not None else None
    def fetch(m, root, side, late, thick, foot):
        rest = root + V((side * .20, .02 + .06 * p.c * side, .34)); out_ = mouth + V((side * .30, .16, .26)); over = mouth + V((side * .12, .02, .26)); down = mouth + V((side * .09, 0, .06))
        t = turns(late); way = [(0, rest), (.12, inside + V((side * .10, 0, .04))), (.20, inside + V((side * .08, 0, -.06))), (.32, out_), (.42, over), (.48, down, "in"), (.56, down), (.72, rest), (.99, rest)]
        g_ = rest if t is None else cycle(t, way)
        e, w, ax = brawn(m, root, g_, .33, .33, (side, .25, .5), thick * 1.08, B.way(side, .3, .3), steel=False, few=True); hand(m, g_, w, ax, .17, 2, .8, .15)
        c = (e - root).normalized(); collar(root + c * .10, c, thick * 1.25, .05)
        for i in range(4):                             # the seam, in large stitches
            q = c.cross(V((.2, 1, .1))).normalized(); q = q * math.cos(i * TAU / 4) + c.cross(q) * math.sin(i * TAU / 4); rod(night, root + q * thick * 1.35 - c * .03, root + q * thick * 1.25 + c * .16, .016, n=4)
        if t is not None and .19 < t < .50:            # what it has in its hand
            d = cycle(t, [(0, V((side * .3, .2, 1))), (.30, V((side * .5, .2, 1))), (.42, V((-side * .5, 0, .4))), (.48, V((-side * .2, 0, -1))), (.99, V((0, 0, -1)))]).normalized(); leftover(g_ - d * .05, d, 1.15, foot)
    fetch(drowned, B.c(-.36, .20, .24), -1, .02, .085, True)
    fetch(jaundiced, B.c(.36, .20, .24), 1, .30, .105, False)
    root = B.c(.02, .30, .20); high = mouth + V((0, .10, .42)); low = mouth + V((0, .02, .16))
    g_ = p.do(high, [(0, low + V((0, 0, .10))), (.12, high), (.50, high), (.56, low, "in"), (.62, high), (.70, low, "in"), (.77, high - V((0, 0, .05))), (.84, low, "in"), (.90, high - V((0, 0, .10))), (.97, low, "in")], [(0, high), (.55, high), (.64, low, "in"), (.72, high), (.80, low, "in"), (.90, high)])
    e, w, ax = brawn(bruised, root, g_, .32, .32, (.2, 1, .3), .10, B.way(0, 1, .2), steel=False, few=True); collar(root + (e - root).normalized() * .10, e - root, .115, .05); ball(bruised, *(g_ + V((0, 0, .02))), .075, seg=8)
    rod(oiled, g_ + V((0, 0, .16)), g_ - V((0, 0, .16)), .034, n=6); rod(steel, g_ - V((0, 0, .15)), g_ - V((0, 0, .24)), .085, .10, n=9)      # its ram
    # What is ground up has nowhere to go but here, until it all goes at once
    full = p.do(.35, [(0, .05), (.10, 0), (.45, .30), (.80, .85), (.99, 1.15)], [(0, .30), (.5, .40), (.99, .30)])
    c = dr - y_ * (.25 + .07 * full) + z * (.17 + .02 * full); blob(gum, c, .13 + .085 * full, (1.75, .95, .85), B.Rc, .10, 12)
    for i in range(5):                                 # lumps that press against the skin
        a = (i - 2) * .52; q = x * math.sin(a) * 1.55 - y_ * math.cos(a) * .85 + z * (.25 if i % 2 else -.15); bead(gore if i % 2 else local, c + q * (.115 + .085 * full), .032 + .032 * full)
    # A motor turns the mincer, with a flywheel on its shaft
    ce = dr + x * .43; a = -spin * .667; rod(steel, ce - x * .03, ce + x * .05, .225, n=14); rod(night, ce + x * .045, ce + x * .055, .175, n=12); rod(steel, ce, ce + x * .10, .065, n=8)
    for i in range(3):
        q = y_ * math.cos(a + i * TAU / 3) + z * math.sin(a + i * TAU / 3); rod(bright, ce + x * .062 + q * .05, ce + x * .062 + q * .20, .028, n=5)
    mo = dr - x * .43; rod(night, mo, mo - x * .16, .17, .15, n=11); collar(mo - x * .03, x, .185, .05); collar(mo - x * .13, x, .165, .03); feed((mo - x * .08 + z * .15, z), land(hump, B.way(-.75, .15, .75)), .034, 0)
    feed(sac(B.c(.42, .36, .02), .10), (dr + x * .30 + (z * .8 - y_ * .6) * .30, z * .8 - y_ * .6), .036, -.03)
    with p.graft("1"):                                 # Deep Hopper: a second one on the first
        o2 = o + up_ * .29; funnel(chrome, o2, B.Rc, (.62, .48), (.92, .74), .20, .035); q2 = [o2 + B.Rc @ V(k_) for k_ in ((-.47, -.38, .20), (.47, -.38, .20), (.47, .38, .20), (-.47, .38, .20))]
        for a, b in zip(q2, q2[1:] + q2[:1]):
            rod(tint, a, b, .038, n=6)
        for s in (-1, 1):
            piston(B.c(s * .36, .10, .22), o2 + B.Rc @ V((s * .40, .10, .12)), .035)
    with p.graft("2"):                                 # Long Snout
        rod(steel, m1 - aim * .03, m1 + aim * .30, .175, .215, n=12); collar(m1 + aim * .06, aim, .225, .06); collar(m1 + aim * .28, aim, .24, .05); maw(m1 + aim * .30, aim, .18, 11, .4, m=bright, inner=gore)
        for s in (-1, 1):
            piston(dr - y_ * .20 + x * s * .30, m1 + aim * .16 + x * s * .23, .036)
    with p.graft("3a"):                                # Wide Mouth
        e2 = m1 + aim * .26; rod(chrome, e2, e2 + aim * .22, .23, .40, n=14); rod(gore, e2 + aim * .20, e2 + aim * .222, .36, n=14); rod(hole, e2 + aim * .21, e2 + aim * .230, .28, n=12); rod(gore, e2 + aim * .22, e2 + aim * .236, .12, n=9)
        for i in range(10):
            a = i * TAU / 10; k_ = x * math.cos(a) + aim.cross(x) * math.sin(a); spike(bright, e2 + aim * .21 + k_ * .39, e2 + aim * .32 + k_ * .30, .04)
    with p.graft("3b"):                                # Slurry
        for s in (-1, 1):
            feed(sac(B.c(s * .47, .30, .22), .13, goo, (1, 1, 1.35)), (m1 + aim * .12 + x * s * .20, x * s), .038, .02, goo)
        for i in range(3):
            drip(m1 + aim * .30 + x * (i - 1) * .10 - z * .16, .20, .03)


person("warden", warden, (.25, .58, .11), walk=10, acts=12, idles=8, wall=(6, 8), wears={tskin: "folds", paunch: "veins", **FLESH})
person("grinder", grinder, (.22, .62, .09), walk=8, acts=15, idles=6,
       wears={raw: "patches", flushed: "veins", drowned: "spots", jaundiced: "warts", bruised: "stripes", **FLESH})
