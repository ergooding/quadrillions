"""The stand-in for buildings without a model of their own: a colony module per footprint."""
from kit import *


def module(w, d, h):
    a, b = w / 2 - .12, d / 2 - .12
    box(hull2, 0, 0, 0, 2 * a, 2 * b, .22, .04)
    box(hull, 0, 0, .2, 2 * a - .1, 2 * b - .1, h * .5, .06)
    box(pale, 0, 0, .2 + h * .5, 2 * a - .06, 2 * b - .06, h * .24, .1, top=1 - .28 / a / 2, topy=1 - .28 / b / 2)
    top = .2 + h * .74
    # A trim in the building's color runs around it, and again around the roof
    box(tint, 0, 0, .14 + h * .5, 2 * a, 2 * b, .1, .025)
    tw, td = 2 * a - .5, 2 * b - .5
    box(hull2, 0, 0, top - .02, tw, td, .1, .03)
    for s in (-1, 1):
        box(tint, 0, s * td / 2, top + .02, tw + .05, .07, .1, .02); box(tint, s * tw / 2, 0, top + .02, .07, td + .05, .1, .02)
    for sx in (-1, 1):                        # hydraulic feet
        for sy in (-1, 1):
            x, y = sx * a, sy * b
            cyl(hull2, x, y, 0, .15, .1, .11, n=8, bevel=.02); rod(chrome, (x, y, .08), (x, y, .34), .05, n=8)
            cyl(paint, x, y, .3, .085, h * .34, n=10, bevel=.015); ball(hull2, x, y, .32 + h * .34, .1, seg=10)
    # Each side has a panel per cell: a window, a vent or a plate
    for side in range(4):
        n, half = (w, b) if side % 2 == 0 else (d, a)
        turn = side * math.pi / 2
        c, s = math.cos(turn), math.sin(turn)
        put = lambda m, u, out, z, sw, th, sh, bev=.015: box(m, u * c + out * s, u * s - out * c, z, sw, th, sh, bev, (0, 0, turn))
        out = half - .05
        for i in range(n):
            u = (i - (n - 1) / 2) * (2 * (a if side % 2 == 0 else b) / n) * .92
            z, sh = .3, h * .5 - .2
            if side == 0 and i == n // 2:     # the door, with a ramp
                put(hull2, u, out, .1, .56, .14, sh + .2, .03); put(black, u, out + .06, .12, .4, .04, sh + .06); put(cyan, u, out + .085, sh + .19, .34, .02, .035, 0)
                box(hull2, u, -(out + .13), 0, .42, .2, .1, .02, topy=.4)
            elif (i + side) % 3 == 0:
                put(hull2, u, out, z, .56, .06, sh)
                for q in range(4):
                    put(hull, u, out + .035, z + .05 + q * (sh - .06) / 4, .46, .05, .05, 0)
            else:
                put(black, u, out, z + sh * .3, .58, .06, sh * .62); 
                for q in (-.18, 0, .18):
                    put(glow, u + q, out + .02, z + sh * .42, .13, .05, sh * .36, 0)
                put(tint, u, out, z, .58, .07, sh * .2)
    # Machines on the roof, at the back so that the sign stays free
    x, y = tw / 2 - .17, td / 2 - .15
    if w > 1:
        cyl(hull2, x, y, top + .06, .12, .2, .1, n=12); cyl(black, x, y, top + .25, .08, .02, n=12, bevel=0)
        rod(hull2, (-x, y, top + .06), (-x, y, top + .5), .02, n=6); ball(red, -x, y, top + .52, .04, seg=8)
        box(hull, 0, y + .02, top + .06, max(.3, tw - .9), .2, .13, .03)
    s = min(tw, td) * (.62 if w > 1 else .9)
    with part("screen", (0, -.1 if w > 1 else 0, top + .08)):
        box(black, 0, 0, 0, s + .1, s + .1, .03, .01)
    with part("roof", (0, 0, top + .08)):     # where a gun goes, if the building has one
        cyl(hull2, 0, 0, 0, .1, .02, n=8, bevel=0)
    with part("legs"):                        # shown if the building walks
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * a, sy * b
                k = Vector((x * 1.04, y * 1.04, .5))
                rod(hull, (x * .7, y * .7, .55), k, .1, n=10); ball(hull2, *k, .13, seg=10)
                rod(paint, k, (x, y, .25), .1, n=10); rod(chrome, (x, y, .28), (x, y, .06), .06, n=8); cyl(hull2, x, y, 0, .2, .1, .14, n=8, bevel=.02)


for w, d, h in ((1, 1, 1.3), (2, 1, 1.3), (2, 2, 1.35), (3, 2, 1.7), (3, 3, 1.8)):
    reset(.8)
    module(w, d, h)
    export("placeholder_%dx%d" % (w, d))
