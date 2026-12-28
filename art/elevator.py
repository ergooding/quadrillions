"""The elevator: a platform between four posts, and what is put on top of them for higher cliffs."""
from kit import *

MAST = 2.5                                    # one level of the map; see BuildingLook.MAST_HEIGHT
POST = .86


def mast(first):
    for x in (-1, 1):
        for y in (-1, 1):
            box(hull, x * POST, y * POST, 0, .16, .16, MAST, 0)
            box(chrome, x * (POST - .10), y * (POST - .10), .05, .05, .05, MAST - .05, 0)
            for z in (.62, 1.25, 1.87):
                box(paint, x * POST, y * POST, z, .19, .19, .07, 0)
    # Struts only high up, so that nobody walks into them
    for x in (-1, 1):
        for z in ((MAST - .20,) if first else (.10, MAST - .20)):
            rod(hull, (x * POST, -POST, z), (x * POST, POST, z), .035, n=6)
    for y in (-1, 1):
        rod(hull, (-POST, y * POST, MAST - .12), (POST, y * POST, MAST - .12), .035, n=6)


reset(.6)
# The foot, with the winch that pulls
box(dark, 0, 0, 0, 1.84, 1.84, .07, .02)
for x in (-1, 1):
    for y in (-1, 1):
        box(pale, x * POST, y * POST, 0, .27, .27, .30, .03, top=.85)
rod(tint, (POST + .02, -.36, .30), (POST + .02, .36, .30), .13, n=12)
box(hull, POST + .02, -.44, .06, .20, .12, .40, .02); box(hull, POST + .02, .44, .06, .20, .12, .40, .02)
rod(fluid, (POST + .02, -.52, .30), (POST + .02, -.50, .30), .07, n=8)
with part("mast_1", (0, 0, 0)):
    mast(True)
with part("mast_2", (0, 0, MAST)):
    mast(False)
with part("platform", (0, 0, 0)):
    box(hull, 0, 0, .07, 1.50, 1.50, .10, .02)
    box(tint, 0, 0, .165, 1.26, 1.26, .02, 0)
    for i in range(5):
        box(dark, 0, -.48 + i * .24, .18, 1.16, .05, .015, 0)
    for s in (-1, 1):
        box(paint, 0, s * .70, .16, 1.46, .07, .04, 0); box(paint, s * .70, 0, .16, .07, 1.32, .04, 0)
        for t in (-1, 1):
            ball(glow, s * .68, t * .68, .22, .05, seg=8)
            box(chrome, s * .73, t * .73, .06, .12, .12, .22, 0)
with part("bridge", (0, 0, 0)):               # from the edge of the building towards the front
    box(hull, 0, -.46, .04, 1.30, 1.30, .09, .02)
    for i in range(4):
        box(dark, 0, -.02 - i * .30, .13, 1.16, .06, .015, 0)
    for s in (-1, 1):
        box(paint, s * .62, -.46, .12, .06, 1.30, .05, 0)
export("elevator")
