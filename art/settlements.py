"""The buildings of the natives: hide over ribs, raw flesh and embers, and like the natives never
any metal. Each has one pose, and the game lets them breathe."""
from motion import *

skin = mat("skin", (0.95, 0.90, 0.85), 0.55, tinted=True)
skin_low = mat("skin_low", (0.45, 0.40, 0.42), 0.6, tinted=True)
raw = mat("raw", (0.42, 0.07, 0.06), 0.3, alive=True)
ember = mat("ember", (1.0, 0.50, 0.08), light=1.0)
sac = mat("sac", (1.0, 0.80, 0.55), light=0.55, tinted=True, alive=True)
sac_hot = mat("sac_hot", (1.0, 0.45, 0.06), light=0.9, alive=True)
hide = mat("hide", (0.16, 0.10, 0.075), 0.85)
blood = mat("blood", (0.34, 0.015, 0.02), 0.08, light=0.12, alive=True)
TURN = math.tau


def way(a, r=1.0, z=0.0):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def mound(r, h, m=None, lump=.35):
    ball(m or hide, 0, 0, -.02, r, (1, 1, h / r), lump=lump, seg=18, cut=-.1)


def lips(c, r, out, m=None, thick=.06, tall=1.3):
    """The rim of a mouth that opens in a direction."""
    out = Vector(out).normalized()
    side = out.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(out)
    c = Vector(c)
    pts = [c + side * math.cos(TURN * i / 14) * r + up * math.sin(TURN * i / 14) * r * tall for i in range(15)]
    tube(m or raw, pts, [thick * (1 + .35 * (i % 2)) for i in range(15)], 7)


def brood_pit():
    """A throat in the ground that waves crawl out of, ringed with ribs and full of eggs."""
    mound(1.55, .42)
    ball(raw, 0, 0, .34, 1.02, (1, 1, .34), lump=.2, seg=20)
    ball(black, 0, 0, .52, .74, (1, 1, .28), seg=18)
    lips((0, 0, .60), .80, (0, 0, 1), skin, .13, 1.0)
    for i in range(11):                       # teeth around the throat
        a = TURN * i / 11
        horn(bone, [way(a, .86, .58), way(a, .76, .86), way(a, .50, .98)], .07, 6)
    for i in range(7):                        # ribs that close over it
        a = TURN * (i + .5) / 7
        tall = 1.75 + .35 * (i % 2)
        horn(bone, [way(a, 1.42, 0), way(a, 1.50, .75), way(a, 1.12, tall * .85), way(a + .1, .42, tall)], .13, 8)
        if i % 2 == 0:
            tube(raw, [way(a, 1.38, .5), way(a + .45, 1.20, .95), way(a + TURN / 7, 1.36, .6)], [.05, .035, .05], 6)
    for i in range(9):                        # eggs
        a = TURN * i / 9 + .2 * (i % 3)
        r = .15 + .05 * (i % 3)
        p = way(a, 1.16 + .16 * (i % 2), .30 + .05 * (i % 2))
        ball(sac if i % 3 else sac_hot, *p, r, (1, 1, 1.35), seg=9)
    for i in range(3):
        a = TURN * i / 3 + .4
        string(way(a, 1.16, 1.35), way(a + 1.1, 1.2, 1.2), .02, .3)


def thorn_spire():
    """A crooked spine that spits the bones it grows."""
    mound(.82, .34)
    path = [Vector(p) for p in [(0, 0, 0), (.10, .04, .7), (-.04, .10, 1.5), (.06, -.02, 2.3), (0, -.12, 2.85)]]
    tube(skin, path, [.44, .34, .27, .25, .20], 12)
    for i in range(5):                        # roots
        a = TURN * i / 5 + .3
        tube(skin_low, [way(a, .15, .5), way(a, .55, .28), way(a + .2, .95, .02)], [.16, .12, .03], 7)
    for i in range(16):                       # thorns up along it
        t = i / 15
        k = min(3, int(t * 4))
        c = mix(path[k], path[k + 1], t * 4 - k)
        a = i * 2.4
        spike(bone, c + way(a, .16), c + way(a, .62 - .22 * t, .28), .065)
    ball(skin, 0, -.16, 2.95, .32, (1, 1.15, .9), lump=.2, seg=13)
    ball(black, 0, -.44, 2.95, .15, (1, .6, 1.1), seg=10)
    lips((0, -.46, 2.95), .16, (0, -1, 0), raw, .045)
    for s in (-1, 1):
        ball(ember, s * .17, -.36, 3.10, .045, seg=8); ball(ember, s * .24, -.24, 3.06, .032, seg=7)
    for i in range(7):                        # a crown of bones, ready to go
        a = math.pi * (i / 6)
        spike(bone, (math.cos(a) * .22, .02, 3.05), (math.cos(a) * .48, .18, 3.20 + .42 * math.sin(a)), .05)
    drip((.05, -.50, 2.80), .30)


def blood_well():
    """A bowl of blood on a stalk of ribs. Veins carry it to whoever is hurt."""
    mound(.95, .26)
    for i in range(6):
        a = TURN * i / 6
        horn(bone, [way(a, .92, 0), way(a, .52, .42), way(a, .66, .95), way(a, 1.02, 1.42)], .095, 8)
    ball(raw, 0, 0, .62, .52, (1, 1, .9), lump=.25, seg=16)
    ball(skin, 0, 0, .92, .72, (1, 1, .42), lump=.12, seg=18)
    ball(blood, 0, 0, 1.08, .62, (1, 1, .22), seg=18)
    lips((0, 0, 1.10), .66, (0, 0, 1), skin_low, .075, 1.0)
    ball(sac_hot, 0, .05, 1.28, .20, (1, 1, 1.2), seg=12)
    for i in range(6):                        # veins into the ground
        a = TURN * (i + .5) / 6
        tube(raw, [way(a, .62, .98), way(a + .1, .92, .55), way(a, 1.0, .12), way(a - .15, 1.32, .02)], [.07, .055, .06, .025], 7)
    for i in range(4):
        a = TURN * i / 4 + .5
        drip(way(a, .72, 1.02), .28 + .1 * (i % 2), .022)


def warren():
    """A lump of flesh full of holes. Foragers look out of them."""
    mound(1.25, .50)
    ball(skin, 0, .10, .22, .98, (1, .95, 1.05), lump=.28, seg=20, cut=-.1)
    ball(skin_low, .55, .35, .25, .58, (1, 1, 1.1), lump=.3, seg=14)
    ball(skin_low, -.60, .25, .20, .55, (1, 1, .95), lump=.3, seg=14)
    for a, r, z, size in ((-1.57, .93, .34, .27), (-.55, .98, .42, .19), (-2.65, 1.0, .40, .20), (-1.1, .78, .86, .16), (-2.1, .76, .90, .15), (1.4, 1.0, .5, .2)):
        c, out = way(a, r, z), way(a, 1, .15)
        ball(black, *c, size, (1, 1, 1.15), seg=10)
        lips(c + out * size * .55, size * .95, out, raw, .05, 1.15)
        side = way(a + TURN / 4)
        for s in (-1, 1):
            ball(ember, *(c + out * size * .9 + side * s * size * .28), .03, seg=6)
    for i in range(9):                        # a broken back
        t = i / 8
        c = Vector((math.sin(t * 5) * .06, -.70 + 1.55 * t, .62 + .72 * math.sin(math.pi * (t * .8 + .15))))
        spike(bone, c, c + Vector((0, .10, .34 - .02 * abs(i - 4))), .075)
    for s in (-1, 1):
        horn(bone, [(s * .32, -1.02, .02), (s * .52, -1.28, .42), (s * .30, -1.34, .86)], .075)
        blister((s * .62, -.28, .82), .13, (s, -.4, .8))


def hide_hut():
    """Hides stretched over ribs, where they sleep and hang up what they found."""
    mound(.78, .16)
    tops = []
    for i in range(7):
        a = TURN * (i + .5) / 7 - math.pi / 2
        foot, knee, top = way(a, .78, 0), way(a, .66, .62), way(a + .35, .16, 1.42 + .14 * (i % 2))
        horn(bone, [foot, knee, mix(knee, top, .6) + way(a, .05), top], .06, 7)
        tops.append((foot, knee, top))
    ball(hide, 0, .03, .12, .60, (1, 1, 1.45), lump=.2, seg=16, cut=-.1)
    ball(skin, 0, .10, .42, .50, (1, .95, 1.3), lump=.22, seg=14)
    for z, r in ((.34, .69), (.72, .60), (1.02, .40)):
        tube(skin_low, [way(-math.pi / 2 + .5 + t * (TURN - 1.0) / 12, r, z + .03 * (t % 2)) for t in range(13)], [.035] * 13, 6)
    ball(black, 0, -.55, .26, .20, (1, .5, 1.3), seg=11)
    lips((0, -.62, .28), .20, (0, -1, .1), raw, .045, 1.35)
    ball(ember, 0, -.48, .22, .07, seg=8)
    for s in (-1, 1):                         # what they hung up
        tube(hide, [(s * .60, -.30, .80), (s * .74, -.44, .62), (s * .72, -.46, .34)], [.02, .018, .015], 5)
        ball(raw, s * .72, -.46, .28, .085, (1, .8, 1.5), lump=.3, seg=8)


for name, build in (("brood_pit", brood_pit), ("thorn_spire", thorn_spire), ("blood_well", blood_well), ("warren", warren), ("hide_hut", hide_hut)):
    reset(.62 if name == "warren" else .75, worn=False)
    kit.RNG.seed(name)
    with part("idle"):
        build()
    export(name)
