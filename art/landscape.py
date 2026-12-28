"""Trees, rocks and the small things on the ground. Every model is one mesh that stands on z = 0,
because the game draws thousands of them. What is made of a tinted material takes the ground's
light and color, so that it blends in."""
import bpy, bmesh
from kit import *
import kit

bark = mat("bark", (0.13, 0.075, 0.055), 0.9)
leaf_low = mat("leaf_low", (0.012, 0.075, 0.062), 0.9)
leaf = mat("leaf", (0.025, 0.150, 0.110), 0.85)
leaf_tip = mat("leaf_tip", (0.070, 0.270, 0.170), 0.8)
cap = mat("cap", (0.045, 0.135, 0.075), 0.8)
cap_top = mat("cap_top", (0.100, 0.205, 0.085), 0.8)
gill = mat("gill", (0.300, 0.260, 0.130), 0.9)
stone = mat("stone", (0.27, 0.29, 0.33), 0.85, edge=1.45)
stone_pale = mat("stone_pale", (0.40, 0.42, 0.45), 0.8, edge=1.3)
crag = mat("crag", (0.115, 0.098, 0.092), 0.9, edge=1.7)
crag_pale = mat("crag_pale", (0.19, 0.165, 0.145), 0.9, edge=1.4)
wood = mat("wood", (0.52, 0.34, 0.17), 0.9)
heart = mat("heart", (0.30, 0.16, 0.08), 0.9)
chip = mat("chip", (0.50, 0.52, 0.55), 0.85)
grit = mat("grit", (0.24, 0.20, 0.15), 0.9)
grass = mat("grass", (0.058, 0.120, 0.034), 0.9, tinted=True)
grass_tip = mat("grass_tip", (0.105, 0.185, 0.050), 0.9, tinted=True)
reed = mat("reed", (0.090, 0.130, 0.060), 0.9, tinted=True)
bulb = mat("bulb", (0.34, 0.090, 0.110), 0.5)


def skirt(m, x, y, z, r, h, n, turn, droop):
    """A ragged cone of branches: every second point reaches further out and hangs lower."""
    v = [(x, y, z + h)]
    for i in range(2 * n):
        a = turn + i * math.pi / n
        out = r * (RNG.uniform(.88, 1.08) if i % 2 == 0 else .62)
        v.append((x + out * math.cos(a), y + out * math.sin(a), z - (droop if i % 2 == 0 else -.02)))
    mesh("skirt", v, [(0, i + 1, (i + 1) % (2 * n) + 1) for i in range(2 * n)], m)


def spire(name, h, tiers, r, lean):
    reset(worn=False)
    way = lambda t: (lean * t * t, lean * .5 * t * t)
    tube(bark, [(0, 0, -.1), (*way(.5), h * .5), (*way(.9), h * .9)], [.075, .05, .02], n=7)
    for i in range(tiers):
        t = i / (tiers - 1)
        z, rr = h * (.20 + .62 * t), r * (1 - .72 * t)
        x, y = way(z / h)
        hh = h * (.30 - .10 * t)
        skirt(leaf_low, x, y, z, rr, hh, 7, i * .9, .09)
        skirt(leaf_tip if i == tiers - 1 else leaf, x, y, z + hh * .22, rr * .80, hh * .86, 7, i * .9 + .45, .05)
    export(name)


def crown(name, h, heads, lean):
    """A broad tree with flat caps, which tells loose trees from a dense forest."""
    reset(worn=False)
    top = (lean, lean * .3, h * .62)
    tube(bark, [(0, 0, -.1), (lean * .2, 0, h * .3), top], [.09, .06, .05], n=7)
    for i, (a, out, z, r) in enumerate(heads):
        x, y = top[0] + out * math.cos(a), top[1] + out * math.sin(a)
        tube(bark, [top, ((top[0] + x) / 2, (top[1] + y) / 2, h * (z - .10)), (x, y, h * z)], [.045, .035, .03], n=6)
        ball(gill, x, y, h * z + .02, r * .86, (1, 1, .16), seg=10)
        ball(cap, x, y, h * z, r, (1, 1, .55), lump=.35, seg=12, cut=0)
        ball(cap_top, x + .02, y + .02, h * z + r * .17, r * .72, (1, 1, .58), lump=.35, seg=10, cut=.1)
    export(name)


def chunk(m, x, y, z, w, d, h, points=26, bevel=.035, turn=0.0, tilt=0.0):
    """A broken stone: the hull of random points."""
    bm = bmesh.new()
    for i in range(points):
        p = Vector((RNG.gauss(0, 1), RNG.gauss(0, 1), RNG.gauss(0, 1))).normalized()
        k = max(abs(p.x), abs(p.y), abs(p.z)) ** .75     # between a ball and a block
        bm.verts.new((p.x / k * w / 2, p.y / k * d / 2, p.z / k * h / 2))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=.25, verts=bm.verts, edges=bm.edges)
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free()
    return mesh("chunk", [v.co for v in me.vertices], [tuple(f.vertices) for f in me.polygons], m, bevel, (x, y, z), (tilt, 0, turn))


def stump(name, trunks):
    """What is left of a felled tree: a short trunk with a pale cut, its roots, and chips."""
    reset(worn=False)
    for x, y, r, h in trunks:
        tube(bark, [(x, y, -.1), (x, y, h * .4), (x, y, h)], [r * 1.35, r, r * .95], n=6)
        tube(wood, [(x, y, h - .01), (x, y, h + .015)], [r * .86, r * .84], n=6)
        tube(heart, [(x, y, h), (x, y, h + .022)], [r * .40, r * .38], n=4)
        turn = RNG.uniform(0, 6)
        for i in range(3):
            a = turn + i * math.pi / 1.5 + RNG.uniform(-.3, .3)
            tube(bark, [(x + r * .7 * math.cos(a), y + r * .7 * math.sin(a), h * .35),
                        (x + r * 2.1 * math.cos(a), y + r * 2.1 * math.sin(a), -.02)], [r * .42, r * .16], n=3)
    for i in range(3):
        a, out = RNG.uniform(0, 6.28), RNG.uniform(.24, .42)
        chunk(wood, out * math.cos(a), out * math.sin(a), .012, .09, .05, .03, points=8, bevel=0, turn=RNG.uniform(0, 6))
    export(name)


def rubble(name, count):
    """What is left of a quarried rock: small, sharp, pale pieces lying flat."""
    reset(worn=False)
    for i in range(count):
        a, out = i * 2.4 + RNG.uniform(-.3, .3), .42 * math.sqrt((i + .4) / count)
        w = RNG.uniform(.07, .17)
        chunk(chip if i % 3 else stone, out * math.cos(a), out * math.sin(a), w * .2, w, w * RNG.uniform(.6, .9), w * .6,
              points=9, bevel=0, turn=RNG.uniform(0, 6), tilt=RNG.uniform(-.3, .3))
    export(name)


def rocks(name, parts):
    reset()
    for p in parts:
        chunk(*p[:7], turn=RNG.uniform(0, 6), tilt=RNG.uniform(-.2, .2))
    export(name)


def blades(m, tip, count, h, width, spread, splay):
    for i in range(count):
        a = i * 2.4 + RNG.uniform(-.4, .4)
        r = spread * math.sqrt((i + .3) / count)
        x, y = r * math.cos(a), r * math.sin(a)
        hh, out = h * RNG.uniform(.65, 1.1), splay * RNG.uniform(.5, 1.2)
        s, c = math.sin(a) * width, -math.cos(a) * width
        mid = (x + math.cos(a) * out * .4, y + math.sin(a) * out * .4, hh * .6)
        mesh("low", [(x - s, y - c, -.03), (x + s, y + c, -.03), (mid[0] + s * .7, mid[1] + c * .7, mid[2]),
                     (mid[0] - s * .7, mid[1] - c * .7, mid[2])], [(0, 1, 2, 3)], m)
        mesh("tip", [(mid[0] - s * .7, mid[1] - c * .7, mid[2]), (mid[0] + s * .7, mid[1] + c * .7, mid[2]),
                     (x + math.cos(a) * out, y + math.sin(a) * out, hh)], [(0, 1, 2)], tip)


spire("tree_spire_1", 2.05, 5, .47, .05)
spire("tree_spire_2", 1.70, 4, .50, -.10)
spire("tree_spire_3", 2.35, 6, .43, .12)
crown("tree_crown_1", 1.55, [(.3, .20, .80, .40), (2.5, .27, .66, .31), (4.5, .24, .72, .29)], .06)
crown("tree_crown_2", 1.35, [(1.2, .10, .84, .44), (3.9, .33, .62, .27)], -.10)
rocks("rock_1", [(stone, 0, 0, .22, .80, .64, .66), (stone_pale, .34, -.20, .10, .36, .32, .32), (stone, -.34, -.22, .06, .24, .26, .22)])
rocks("rock_2", [(stone_pale, 0, .05, .15, .70, .78, .50), (stone, -.30, -.20, .16, .42, .36, .48)])
rocks("rock_3", [(stone, .02, 0, .30, .52, .50, .86), (stone_pale, -.26, .12, .10, .40, .44, .36), (stone_pale, .28, -.18, .05, .26, .22, .22)])
rocks("crag_1", [(crag, 0, 0, .15, 1.10, .80, 1.10), (crag_pale, .42, -.26, -.05, .60, .50, .70), (crag, -.45, -.20, -.05, .52, .56, .60)])
rocks("crag_2", [(crag_pale, 0, 0, .05, 1.20, .70, .80), (crag, -.22, .18, .25, .66, .60, 1.05), (crag, .46, -.10, -.05, .44, .50, .60)])
rocks("pebbles_1", [(grit, -.12, .05, .03, .22, .18, .14), (stone, .12, .10, .02, .16, .15, .12), (grit, .05, -.14, .02, .13, .12, .09)])
rocks("pebbles_2", [(stone, 0, 0, .03, .24, .20, .15), (grit, .20, -.06, .02, .12, .13, .10)])
reset(worn=False); blades(grass, grass_tip, 9, .24, .022, .16, .12); export("grass_1", ground=None)
reset(worn=False); blades(grass, grass_tip, 6, .16, .026, .13, .14); export("grass_2", ground=None)
reset(worn=False); blades(reed, grass_tip, 8, .62, .018, .14, .10); export("reeds_1", ground=None)
reset(worn=False)
blades(reed, reed, 5, .30, .020, .12, .12)
for x, y, h, r in ((0, 0, .34, .055), (.12, .06, .24, .042), (-.09, .10, .20, .038)):
    tube(reed, [(x * .6, y * .6, -.03), (x, y, h)], [.014, .010], n=6); ball(bulb, x, y, h + r * .6, r, (1, 1, 1.35), seg=8)
export("reeds_2", ground=None)
stump("stump_1", [(0, 0, .11, .20)])
stump("stump_2", [(-.05, .02, .13, .13), (.17, -.09, .07, .17)])
rubble("rubble_1", 11)
rubble("rubble_2", 8)
