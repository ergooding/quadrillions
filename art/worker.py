"""The worker, the woodcutter and the quarrier: a walker driven by fluid power. Its motions are a model per pose, which the game
flips through: "walk_00" and on for one stride, "work_00" and on for one round of work.
"""
from motion import *

C = 1 / 3                                     # modeled three units high, then shrunk
WALK, WORK = 12, 8


def piston(p, q, r, body=.95, casing=None):
    """A cylinder fixed at p that pushes a bright rod to q. body is the length of its casing."""
    p, q = Vector(p), Vector(q)
    body = min(body, (q - p).length * .85)
    d = (q - p).normalized()
    e = p + d * body
    rod(casing or paint, p, e, r)
    rod(dark, p - d * .03, p + d * .1, r * 1.18); rod(dark, e - d * .1, e + d * .04, r * 1.18)
    rod(chrome, e, q, r * .6)
    ball(dark, *p, r * .95, seg=14); ball(dark, *q, r * .95, seg=14)
    # A sight glass on the outside shows the fluid
    side = Vector((1 if p.x >= 0 else -1, 0, 0))
    g = p + side * r * .92
    rod(fluid, g + d * .2, g + d * (body - .2), r * .3, n=10)


def line(pts, r=.045, m=None):
    tube(m or hose, pts, [r] * len(pts), 10)


REST = (-1.0, 2.55)


def walker(feet=((0, 0), (0, 0)), bob=0.0, arm=REST, claw=1.0, tool="claw", turn=0.0):
    """feet: how far back and up the left and right foot are. arm: where the tip of the crane is,
    forward (negative) and up. claw: 0 closed, 1 open. Legs and crane keep their lengths."""
    U = Vector((0, 0, bob))
    for s in (-1, 1):
        f, up = feet[0 if s < 0 else 1]
        hip, foot = Vector((s * .52, .12, 1.42)) + U, Vector((s * .68, -.02 + f, .12 + up))
        ankle = foot + Vector((0, .24, .34))
        knee = bend(hip, ankle, .72, .84, Vector((0, -1, .1)))
        ball(hull2, *hip, .24); rod(paint, hip, hip + Vector((s * .26, 0, 0)), .19)
        for o in (-.07, .07):                 # twin struts, so the leg looks open
            v = Vector((o, 0, 0))
            rod(hull, hip + v, knee + v, .065, n=8); rod(hull, knee + v, ankle + v, .06, n=8)
        rod(hull2, ankle, foot, .09, n=10)
        for j, r in ((knee, .15), (ankle, .12)):
            rod(dark, j - Vector((.15, 0, 0)), j + Vector((.15, 0, 0)), r)
        piston(Vector((s * .84, .42, 1.55)) + U, knee + (ankle - knee) * .3 + Vector((s * .2, 0, 0)), .13, .46)
        piston(knee + Vector((s * .2, -.12, .12)), foot + Vector((s * .16, -.16, .1)), .105, .4)
        for t in (-.45, .45, math.pi):
            box(hull2, foot.x + math.sin(t) * .22, foot.y - math.cos(t) * .22, up, .17, .46, .13, .03, (0, 0, t))
        line([(s * .5, .5, 1.6 + bob), (s * .8, .75, 1.5 + bob), (s * 1.0, .5, 1.45 + bob)])
        line([(s * .5, -.3, 1.4 + bob), (s * .95, -.62, 1.35 + bob), tuple(knee + Vector((s * .22, -.16, .16)))], .04)
    legs = set(bpy.data.objects)
    # Chassis with a gauge, and the driver behind a roll cage
    cyl(hull2, 0, .1, 1.18, .42, .2, n=14)
    box(suit, 0, -.12, 1.34, .92, .86, .46, .12, top=.9)
    box(dark, 0, -.55, 1.4, .34, .08, .24, .03)
    rod(pale, (0, -.56, 1.55), (0, -.66, 1.55), .16); rod(fluid, (0, -.62, 1.55), (0, -.675, 1.55), .1)
    for s in (-1, 1):
        box(glow, s * .33, -.55, 1.48, .16, .1, .14, .02)
    ball(pale, 0, -.18, 1.98, .31); ball(visor, 0, -.26, 1.96, .27, (.95, 1, .55)); ball(paint, 0, -.16, 2.03, .35, (1, 1, .8), cut=0)
    cyl(paint, 0, -.2, 2.0, .41, .05, .4, n=24)
    for s in (-1, 1):
        tube(hull2, [(s * .4, -.5, 1.75), (s * .39, -.42, 2.4), (s * .37, .18, 2.44), (s * .4, .26, 1.75)], [.045] * 4, 8)
    box(paint, 0, -.14, 2.42, .86, .68, .07, .03)
    # The pump and its two fluid tanks fill the back
    box(hull, 0, .52, 1.25, .78, .42, .5, .05); rod(paint, (-.2, .72, 1.5), (-.2, .84, 1.5), .2); rod(dark, (-.2, .8, 1.5), (-.2, .88, 1.5), .08)
    for s in (-1, 1):
        x = s * .27
        cyl(hull, x, .62, 1.72, .225, .14, n=18, bevel=.03); cyl(fluid, x, .62, 1.86, .185, .5, n=18, bevel=0)
        cyl(hull, x, .62, 2.34, .225, .12, .16, n=18, bevel=.03)
        for q in range(4):
            b = q * math.tau / 4 + .78
            cyl(hull2, x + .2 * math.cos(b), .62 + .2 * math.sin(b), 1.84, .025, .52, n=6, bevel=0)
    cyl(rust, -.02, .86, 1.62, .06, 1.05, n=10); ball(pale, -.02, .86, 2.72, .07, seg=10)
    line([(-.27, .62, 2.44), (0, .66, 2.66), (.27, .62, 2.44)], .04, chrome)
    line([(.2, .78, 1.45), (.45, .98, 1.6), (.62, .7, 1.9), (.56, .36, 1.95)], .05)
    # A two-part boom with a big piston for each part
    base, tip = Vector((.56, .3, 1.8)), Vector((.74, arm[0], arm[1])) - U
    elbow = bend(base, tip, 1.09, 1.14, Vector((0, .25, 1)))
    rod(hull2, (.56, .3, 1.55), base + Vector((0, 0, .06)), .17)
    for o in (-.08, .08):
        v = Vector((o, 0, 0))
        rod(suit, base + v, elbow + v, .06, n=8); rod(suit, elbow + v, tip + v, .055, n=8)
    rod(dark, elbow - Vector((.16, 0, 0)), elbow + Vector((.16, 0, 0)), .13); rod(dark, tip - Vector((.13, 0, 0)), tip + Vector((.13, 0, 0)), .1)
    piston(base + Vector((.2, -.35, -.1)), elbow + (tip - elbow) * .3 + Vector((.18, 0, -.02)), .115, .5)
    piston(elbow + Vector((0, .02, .2)), tip + (elbow - tip) * .12 + Vector((0, 0, .13)), .095, .5)
    line([tuple(base + Vector((-.1, .2, .1))), (.5, .5, 2.6), tuple(elbow + Vector((-.12, .15, .2)))], .04)
    line([tuple(elbow + Vector((-.13, .1, .1))), tuple((elbow + tip) / 2 + Vector((-.16, 0, .24))), tuple(tip + Vector((-.08, 0, -.05)))], .035)
    wrist = tip - Vector((0, .02, .3))
    piston(tip, wrist, .09, .16); ball(hull2, *wrist, .14)
    if tool == "saw":
        saw(wrist, turn)
    for q in range(3 if tool == "claw" else 0):
        b = q * math.tau / 3 + .5
        c = Vector((math.cos(b), math.sin(b), 0))
        o, e = .2 + .2 * claw, .04 + .26 * claw
        tube(bone, [wrist + c * .1 - Vector((0, 0, .04)), wrist + c * o - Vector((0, 0, .26)), wrist + c * e - Vector((0, 0, .58))], [.085, .075, .01], 8)
        rod(chrome, wrist + c * .06 + Vector((0, 0, .12)), wrist + c * (o - .04) - Vector((0, 0, .14)), .028, n=8)
    for o in set(bpy.data.objects) - legs:    # everything but the legs rides up and down
        o.location.z += bob


def saw(wrist, turn):
    """The tool of woodcutters and quarriers: a blade as wide as the machine is, in a guard."""
    rod(hull2, wrist - Vector((.16, 0, 0)), wrist + Vector((.1, 0, 0)), .13)
    o = wrist + Vector((-.06, -.34, -.12))
    rod(chrome, o - Vector((.025, 0, 0)), o + Vector((.025, 0, 0)), .44, n=20)
    rod(paint, o - Vector((.06, 0, 0)), o + Vector((.06, 0, 0)), .13)
    for q in range(10):
        b = turn + q * math.tau / 10
        c = Vector((0, math.cos(b), math.sin(b)))
        spike(pale, o + c * .42, o + c * .42 + Vector((0, -math.sin(b), math.cos(b))) * .12 + c * .1, .05)
    tube(suit, [o + Vector((0, math.cos(t) * .5, math.sin(t) * .5)) for t in (.3, 1.0, 1.7, 2.4)], [.09] * 4, 8)


def machine(name, tool="claw"):
    reset(.35, worn=False)
    for i in range(WALK):
        p = i / WALK
        with part("walk_%02d" % i):
            walker((step(p, .6, .36, .35), step(p + .5, .6, .36, .35)), .02 + .08 * math.sin(p * 2 * math.tau), (-.95, 2.6), .6, tool, p)
    for i in range(WORK):
        t = i / WORK * math.tau
        with part("work_%02d" % i):
            walker(bob=-.05 + .04 * math.sin(t), arm=(-1.35 + .12 * math.cos(t), 2.0 + (.5 if tool == "claw" else .25) * math.sin(t)),
                   claw=.5 + .5 * math.sin(t), tool=tool, turn=i / WORK * math.tau / 10 * 4)
    with part("idle"):
        walker(tool=tool)
    export(name, C)


machine("worker")
for name in ("suit", "paint"):                # the woodcutter is green
    kit.MATS[name] = ((0.13, 0.30, 0.07), 0.0, 0.7, False, False)
machine("woodcutter", "saw")
for name in ("suit", "paint"):                # and the quarrier blue
    kit.MATS[name] = ((0.07, 0.19, 0.42), 0.0, 0.7, False, False)
machine("quarrier", "saw")
