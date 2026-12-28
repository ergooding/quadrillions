"""What lies around on the map for units to take, and what is left once they have. One mesh each,
standing on z = 0. They shine a little, so that they are seen from afar."""
from kit import *

meat = mat("meat", (0.42, 0.07, 0.08), 0.3, alive=0.6)
hide = mat("hide", (0.30, 0.22, 0.17), 0.8)
soil = mat("soil", (0.09, 0.065, 0.045), 0.95)
gold_light = mat("gold_light", (1.0, 0.78, 0.20), light=1.0)


def rim(r, count, high=.10):
    """Earth that was thrown up."""
    for i in range(count):
        a = i * math.tau / count + RNG.uniform(-.2, .2)
        ball(soil, r * math.cos(a), r * math.sin(a), 0, RNG.uniform(.10, .17), (1.3, 1, high / .10 * .6), seg=6)


def supply_pod():
    reset(.6, worn=True)
    rim(.46, 9)
    lean = (.22, .12, 0)
    cyl(hull, 0, 0, .02, .34, .22, r2=.38, n=10, rot=lean)
    cyl(pale, -.02, -.05, .22, .37, .48, r2=.27, n=10, rot=lean)
    cyl(paint, -.05, -.12, .52, .325, .08, r2=.31, n=10, rot=lean)
    cyl(hull, -.08, -.16, .70, .26, .10, r2=.12, n=10, rot=lean)
    rod(chrome, (-.10, -.18, .78), (-.12, -.22, 1.12), .018, n=5)
    ball(gold_light, -.12, -.22, 1.15, .065, seg=8)
    box(gold_light, .02, -.42, .34, .16, .04, .10, 0, (.22, 0, 0))
    for a in (.8, 2.6, 4.4):
        box(hull, .44 * math.cos(a), .44 * math.sin(a), .0, .07, .22, .34, .01, (.2, .3, a), top=.5)
    export("supply_pod")


def wreck():
    reset(.6, worn=True)
    rim(.75, 12)
    # The cabin lies on its side, torn off its hold
    box(hull, -.05, .22, .06, 1.05, .62, .52, .04, (.10, .14, .25))
    box(pale, -.05, .22, .30, .92, .66, .22, .03, (.10, .14, .25))
    box(paint, -.02, .20, .52, .60, .20, .05, .01, (.10, .14, .25))
    box(hull, .46, -.40, .02, .46, .44, .40, .04, (-.2, .35, -.5), top=.8)
    box(glass, .44, -.60, .22, .30, .05, .13, .01, (-.2, .35, -.5))
    for x, y, r in ((-.52, -.16, .19), (.12, -.20, .17), (-.60, .56, .18)):
        cyl(dark, x, y, .0, r, .13, n=10, rot=(.3, .2, 0)); cyl(chrome, x, y, .13, r * .4, .03, n=8, rot=(.3, .2, 0))
    for p, q in (((.30, .0, .30), (.52, -.10, .85)), ((.36, .10, .28), (.70, .16, .62))):
        rod(chrome, p, q, .022, n=5)
    # What is in its hold shows through a tear
    box(gold_light, -.32, -.12, .26, .30, .06, .16, .01, (.10, .14, .25))
    box(gold, -.18, -.30, .02, .22, .20, .18, .02, (0, 0, .5)); box(gold, -.42, -.42, .02, .18, .18, .15, .02, (0, 0, -.3))
    rod(hull, (-.36, .30, .60), (-.40, .34, 1.15), .03, n=6); ball(gold_light, -.40, .34, 1.19, .075, seg=8)
    export("wreck")


def ribs(m, count, high, top):
    for i in range(count):
        y = -.34 + i * .68 / (count - 1)
        k = 1 - .5 * abs(i / (count - 1) - .45)
        for s in (-1, 1):
            tube(m, [(s * .06, y, .05), (s * .34 * k, y + .02, high * .55 * k), (s * .20 * k, y + .05, high * k), (s * top, y + .07, high * 1.12 * k)], [.035, .035, .028, .012], n=5)


def carcass():
    reset(.6, worn=False)
    ball(hide, 0, .06, .16, .40, (.95, 1.45, .72), lump=.10, seg=12)
    ball(meat, .10, -.02, .34, .28, (.9, 1.35, .60), lump=.12, seg=11)
    ribs(bone, 5, .74, .08)
    ball(hide, -.04, -.66, .12, .20, (.9, 1.2, .8), lump=.08, seg=9)
    for s in (-1, 1):
        tube(bone, [(s * .10, -.74, .20), (s * .30, -.90, .26), (s * .34, -1.02, .44)], [.05, .035, .008], n=5)
        tube(hide, [(s * .26, .30, .14), (s * .58, .44, .10), (s * .74, .30, .03)], [.12, .08, .05], n=6)
    for x, y, r in ((.22, .20, .07), (-.10, .28, .06), (.14, -.24, .055), (-.02, .06, .08)):
        ball(pus, x, y, .44, r, seg=7)
    export("carcass")


def scrap():
    reset(.6, worn=True)
    rim(.44, 7, .06)
    for i in range(7):
        a, r = i * 2.4, .36 * math.sqrt((i + .4) / 7)
        box(hull if i % 3 else pale, r * math.cos(a), r * math.sin(a), .0, RNG.uniform(.12, .28), RNG.uniform(.08, .2), RNG.uniform(.03, .09), .01, (RNG.uniform(-.3, .3), RNG.uniform(-.3, .3), a))
    rod(rust, (-.2, .1, .02), (.18, .24, .16), .02, n=5)
    export("scrap")


def bones():
    reset(.6, worn=False)
    ribs(bone, 4, .34, .12)
    tube(bone, [(0, -.42, .04), (0, 0, .06), (.02, .46, .03)], [.05, .05, .02], n=5)
    ball(bone, 0, -.58, .08, .12, (.9, 1.2, .7), seg=8)
    export("bones")


supply_pod(); wreck(); carcass(); scrap(); bones()
