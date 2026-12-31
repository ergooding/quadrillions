"""Shared parts for the game's models, and their export. See CLAUDE.md.

One unit is one cell of the game. The front faces -Y, which is towards the player in the game.
"""
from pack import pack
import bpy, math, os, random
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

RNG = random.Random(7)
MODELS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "models")
DETAIL = 1.0            # scales how many sides round things have
WORN = True             # draw worn edges, which takes more triangles
PARTS = []              # the parts of the model being made
MATS = {}               # name -> (color, light, roughness, tinted, alive)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def reset(detail=1.0, worn=True):
    """Start on another model."""
    global DETAIL, WORN
    DETAIL, WORN = detail, worn
    PARTS.clear()
    MOVES.clear()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)


# The tiles of textures.py, which only nature still shows.
SKINS = ["hull", "machine", "plate", "paint", "chrome", "metal", "bone", "flesh",
         "skin", "hide", "slime", "hose", "cloth", "stone", "wood", "rust",
         "leaf", "brick", "masonry", "roof", "iron", "fabric", "planks"]
# The four materials that everything made or alive is of, see materials.py: metal, wood, cloth and
# clay. The game lights each in its own way. Their tiles count from 100.
MADE = ["steel", "enamel", "rivets", "boards", "carved", "canvas", "wool", "clay", "wet", "bricks", "stones", "shingles",
        "muscle", "folds", "warts", "scales", "stripes", "spots", "patches", "veins"]          # raw muscle, and hides
METAL = ("steel", "enamel", "rivets")
# Which tile a material shows. One without a tile stays plain.
SURFACE = {
    "hull": "rivets", "hull2": "rivets", "dark": "rivets", "pale": "rivets", "paint": "enamel", "tint": "enamel", "rust": "steel",
    "gold": "steel", "violet": "canvas", "glass": "steel", "bone": "clay", "flesh": "wet", "slime": "wet", "pus": "wet", "skin": "clay",
    "suit": "canvas", "chrome": "steel", "hose": "wet",
    # cult.py
    "tskin": "clay", "hide": "clay", "pink": "clay", "greyhide": "clay", "sallow": "clay", "gum": "wet", "pit": "clay", "sinew": "clay", "deep": "clay", "paunch": "clay", "cleft": "wet",
    "chromium": "steel", "bright": "steel", "night": "rivets", "old": "clay",
    # what shines by itself
    "core": "slime", "fluid": "slime", "goo": "slime",
    # landscape.py and finds.py
    # openings
    "hole": "hole",
    "bark": "wood", "wood": "wood", "heart": "wood", "stone": "stone", "stone_pale": "stone", "crag": "stone", "crag_pale": "stone",
    "chip": "stone", "grit": "stone", "leaf_low": "leaf", "leaf": "leaf", "leaf_tip": "leaf", "cap": "leaf", "cap_top": "leaf", "meat": "flesh",
}
SHOWS = {}              # name of a material -> its tile, or None
HOLE = 254              # in place of the number of a tile: what is open, on which no light falls
TILE = 2.0              # cells that a tile covers
SHAPES = [0]            # shapes so far, so that each starts at another spot of its tile


# --- materials ----------------------------------------------------------------

def mat(name, color, rough=0.6, light=0.0, tinted=False, alive=False, edge=None, skin=None):
    """light: how much it shines by itself. tinted: takes the color of the building type.
    alive: breathes, or pulses if it shines; 1 also has veins, and slime has a little less. Edges are drawn lighter, like worn paint.
    skin: the tile it shows, of MADE or SKINS, if not the one that SURFACE has for its name."""
    m = bpy.data.materials.new(name)
    SHOWS[m.name] = skin or SURFACE.get(name)
    MATS[m.name] = (color, light, rough, tinted, alive)   # Blender adds a number if the name is taken
    if light or alive or SHOWS[m.name] == "hole":
        m["edge"] = ""
        return m
    k = 1.9 if edge is None else edge
    e = bpy.data.materials.new(name + "_edge")
    SHOWS[e.name] = SHOWS[m.name]
    MATS[e.name] = (tuple(min(1.0, c * k + 0.015) for c in color), 0.0, rough * .8, tinted, False)
    m["edge"] = e.name
    if SHOWS[m.name] in METAL:               # worn bare along its edges, and polished there
        dim = max(color)
        SHOWS[e.name] = "steel"
        bare = (.30, .32, .37) if dim < .06 else (.52, .55, .61) if dim < .14 else (.80, .83, .88)
        if SHOWS[m.name] == "steel" and max(color) - min(color) > .2:      # brass and copper
            bare = tuple(min(1.0, c * 1.35 + .10) for c in color)
        MATS[e.name] = (bare, 0.0, .1, False, False)
    return m


hull = mat("hull", (0.34, 0.36, 0.40), 0.5)
hull2 = mat("hull2", (0.17, 0.175, 0.20), 0.5)
pale = mat("pale", (0.46, 0.445, 0.41), 0.6, edge=1.4)
paint = mat("paint", (0.80, 0.42, 0.03), 0.5, edge=1.5)
tint = mat("tint", (1.0, 1.0, 1.0), 0.5, tinted=True, edge=1.4)
black = mat("black", (0.02, 0.02, 0.025))
hole = mat("hole", (0.012, 0.012, 0.018))                               # muzzles, doorways, slots and mouths
rust = mat("rust", (0.62, 0.26, 0.10), 0.85)
gold = mat("gold", (0.85, 0.55, 0.16), 0.35, edge=1.3)
violet = mat("violet", (0.24, 0.05, 0.27), 0.85)
glass = mat("glass", (0.86, 0.36, 0.10), 0.1)
bone = mat("bone", (0.80, 0.70, 0.50), 0.65)
flesh = mat("flesh", (0.50, 0.11, 0.11), 0.3, alive=True)
slime = mat("slime", (0.50, 0.56, 0.13), 0.08, alive=0.6)
pus = mat("pus", (0.86, 0.66, 0.26), 0.12, alive=0.6)
skin = mat("skin", (0.62, 0.24, 0.17), 0.2, alive=1.0)
glow = mat("glow", (1.0, 0.62, 0.25), light=1.0)
cyan = mat("cyan", (0.25, 0.85, 1.0), light=1.0)
red = mat("red", (1.0, 0.10, 0.05), light=1.0)
core = mat("core", (1.0, 0.36, 0.05), light=0.9, alive=True)
suit = mat("suit", (0.80, 0.30, 0.03), 0.75, edge=1.4)
dark = mat("dark", (0.07, 0.07, 0.08), 0.7)
visor = mat("visor", (0.3, 0.9, 1.0), light=1.0)
chrome = mat("chrome", (0.80, 0.82, 0.86), 0.25, edge=1.1)
fluid = mat("fluid", (0.40, 1.0, 0.15), light=0.9)
amber = mat("amber", (1.0, 0.45, 0.05), light=0.8)
hose = mat("hose", (0.13, 0.10, 0.12), 0.5)
plank = mat("plank", (0.070, 0.036, 0.020), .4, skin="boards", edge=1.7)
plank2 = mat("plank2", (0.045, 0.024, 0.015), .4, skin="boards", edge=1.7)
carved = mat("carved", (0.088, 0.043, 0.023), .4, skin="carved", edge=1.7)
carved2 = mat("carved2", (0.055, 0.028, 0.017), .4, skin="carved", edge=1.7)
tarp = mat("tarp", (0.70, 0.60, 0.43), .9, skin="canvas", edge=1.2)
sail = mat("sail", (0.72, 0.17, 0.08), .9, skin="canvas", edge=1.2)
dyed = mat("dyed", (1.0, 1.0, 1.0), .9, tinted=True, skin="canvas", edge=1.2)
knit = mat("knit", (0.60, 0.16, 0.12), .9, skin="wool")
smooth_clay = mat("smooth_clay", (0.72, 0.60, 0.44), .9, skin="clay")
rope_ = mat("rope", (0.62, 0.48, 0.28), .9, skin="wool")


# --- shapes ---------------------------------------------------------------------

def flat(co, nor):
    """Where a corner lies on the tile: seen from the side that the face looks to."""
    a = [abs(c) for c in nor]
    if a[2] >= max(a[0], a[1]) * .999:
        return co.x, co.y
    return (co.y if nor.x > 0 else -co.y, co.z) if a[0] > a[1] else (-co.x if nor.y > 0 else co.x, co.z)


def mesh(name, verts, faces, m, bevel=0.0, loc=(0, 0, 0), rot=(0, 0, 0), smooth=False, wrap=None):
    """wrap: where each corner of verts lies on the tile, in cells, or None to lay it on from all sides."""
    import bmesh
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    o.location, o.rotation_euler = loc, rot
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    # Every shape shows another spot of its tile, but the same one in every pose of a unit.
    SHAPES[0] += 1
    off = (SHAPES[0] * .618034 % 1 * TILE, SHAPES[0] * .754878 % 1 * TILE)
    lay = me.uv_layers.new(name="tile").data
    for f in me.polygons:
        for k in f.loop_indices:
            i = me.loops[k].vertex_index
            at = flat(me.vertices[i].co, f.normal) if wrap is None or wrap[i] is None or (name == "cyl" and abs(f.normal.z) > .95) else wrap[i]
            lay[k].uv = (at[0] + off[0], at[1] + off[1])
    me.materials.append(m)
    if bevel and WORN:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 1, "ANGLE"
        if m["edge"]:
            me.materials.append(bpy.data.materials[m["edge"]])
            b.material = 1
    for f in me.polygons:
        f.use_smooth = smooth
    return o


def box(m, x, y, z, w, d, h, bevel=0.03, rot=(0, 0, 0), top=1.0, topy=None):
    """A box standing on z, centered on x and y; top shrinks its upper face."""
    ty = top if topy is None else topy
    a, b = w / 2, d / 2
    v = [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0),
         (-a * top, -b * ty, h), (a * top, -b * ty, h), (a * top, b * ty, h), (-a * top, b * ty, h)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return mesh("box", v, f, m, bevel, (x, y, z), rot)


def sides(n):
    return n if n <= 10 else max(8, round(n * DETAIL))


def cyl(m, x, y, z, r, h, r2=None, n=24, bevel=0.02, rot=(0, 0, 0), smooth=None, turn=0.0):
    r2 = r if r2 is None else r2
    rounded = n > 10 if smooth is None else smooth
    n = sides(n)
    v = []
    for rr, zz in ((r, 0), (max(r2, 0.001), h)):
        for i in range(n):
            a = turn + i * math.tau / n
            v.append((rr * math.cos(a), rr * math.sin(a), zz))
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    f += [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    # Around it and back again, so that there is no seam.
    way = [abs((i / n + .25) % 1 - .5) * math.tau * max(r, r2) for i in range(n)]
    o = mesh("cyl", v, f, m, bevel, (x, y, z), rot, wrap=[(w, 0) for w in way] + [(w, math.hypot(h, r - r2)) for w in way])
    if rounded:
        for p in o.data.polygons:
            p.use_smooth = len(p.vertices) == 4
    return o


def ball(m, x, y, z, r, scale=(1, 1, 1), rot=(0, 0, 0), lump=0.0, seg=24, cut=None):
    """A sphere; lump makes it uneven, cut keeps only what is above that height (-1 to 1)."""
    seg = max(8, round(seg * DETAIL))
    rings = max(4, seg // 2)
    end = math.pi if cut is None else math.acos(max(-1, min(1, cut)))
    off = Vector((RNG.random() * 9, RNG.random() * 9, RNG.random() * 9))
    v, f, wrap = [], [], []
    for i in range(rings + 1):
        t = end * i / rings
        for j in range(seg):
            a = j * math.tau / seg
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            k = r * (1 + lump * noise.noise(d * 2.2 + off))
            v.append((d.x * k * scale[0], d.y * k * scale[1], d.z * k * scale[2]))
            # Unrolled from its top, which has no seam.
            wrap.append((t * r * math.cos(a) * scale[0], t * r * math.sin(a) * scale[1]))
    for i in range(rings):
        for j in range(seg):
            f.append((i * seg + j, (i + 1) * seg + j, (i + 1) * seg + (j + 1) % seg, i * seg + (j + 1) % seg))
    o = mesh("ball", v, f, m, 0, (x, y, z), rot, True, wrap)
    o.modifiers.new("w", "WELD").merge_threshold = 0.0005
    return o


def tube(m, pts, radii, n=12, knob=0.0, steps=None):
    """A smooth tube through pts, with a radius for each; knob adds knuckles along it. steps: how many
    pieces lie between two points, fewer for a shape that costs less."""
    P = [Vector(p) for p in pts]
    n = max(5, round(n * .75 * DETAIL))
    steps = steps or max(3, round((8 if knob else 5) * DETAIL))
    cen, rad = [], []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for s in range(steps + (i == len(P) - 2)):
            t = s / steps
            cen.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
            r = radii[i] * (1 - t) + radii[i + 1] * t
            rad.append(r * (1 + knob * max(0.0, math.cos(math.tau * (i + t))) ** 3))
    v, f, wrap, far, fat = [], [], [], 0.0, sum(rad) / len(rad)
    up = Vector((0.31, 0.17, 0.93))
    for i, c in enumerate(cen):
        d = (cen[min(i + 1, len(cen) - 1)] - cen[max(i - 1, 0)]).normalized()
        s = d.cross(up).normalized()
        u = s.cross(d)
        far += (c - cen[i - 1]).length if i else 0.0
        for j in range(n):
            a = j * math.tau / n
            wrap.append((abs(j / n - .5) * math.tau * fat, far))
            v.append(tuple(c + (s * math.cos(a) + u * math.sin(a)) * rad[i]))
    for i in range(len(cen) - 1):
        for j in range(n):
            f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return mesh("tube", v, f, m, 0, smooth=True, wrap=wrap)


def rod(m, p, q, r, r2=None, n=12, bevel=0.0):
    """A straight round bar from p to q."""
    p, q = Vector(p), Vector(q)
    return cyl(m, *p, r, (q - p).length, r2, n=n, bevel=bevel, rot=(q - p).to_track_quat("Z", "Y").to_euler())


def sheet(m, a, b, sag=0.0, n=5, thick=0.012):
    """Skin stretched between two rows of as many points; sag lets its middle hang."""
    a, b = [Vector(p) for p in a], [Vector(p) for p in b]
    rows = []
    for p, q in zip(a, b):
        rows.append([p.lerp(q, j / n) + Vector((0, 0, -sag * math.sin(math.pi * j / n))) for j in range(n + 1)])
    v, f, w, k = [], [], n + 1, len(rows)
    for side in (1, -1):
        for i in range(k):
            for j in range(w):
                along = rows[min(i + 1, k - 1)][j] - rows[max(i - 1, 0)][j]
                across = rows[i][min(j + 1, n)] - rows[i][max(j - 1, 0)]
                v.append(rows[i][j] + along.cross(across).normalized() * thick * side)
    o = k * w
    for i in range(k - 1):
        for j in range(n):
            q = (i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j)
            f += [q, tuple(o + x for x in reversed(q))]
    rim = [i for i in range(w)] + [i * w + n for i in range(1, k)] + [(k - 1) * w + j for j in range(n - 1, -1, -1)] + [i * w for i in range(k - 2, 0, -1)]
    for i, p in enumerate(rim):
        q = rim[(i + 1) % len(rim)]
        f.append((q, p, o + p, o + q))
    return mesh("sheet", v, f, m, 0, smooth=True)


def curtain(m, a, b, drop, folds=5, deep=.05, flare=0.0, out=(0, -1, 0), ragged=.0, thick=.012):
    """Cloth that hangs in folds from the line between a and b."""
    a, b, out = Vector(a), Vector(b), Vector(out).normalized()
    n = folds * 4
    top, low = [], []
    for i in range(n + 1):
        t = i / n; w = math.cos(t * folds * math.tau)
        p = a.lerp(b, t)
        top.append(p + out * w * deep * .35)
        low.append(p + out * (w * deep + flare) - Vector((0, 0, drop * (1 - ragged * (.5 + .5 * math.sin(i * 2.4))))))
    return sheet(m, top, low, 0.0, 4, thick)


def canopy(ms, a, b, reach, fall, sag=.05, out=(0, -1, 0), hem=.10):
    """A striped awning from the wall between a and b, with a scalloped hem."""
    a, b, out = Vector(a), Vector(b), Vector(out).normalized()
    n = len(ms)
    for i, m in enumerate(ms):
        p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
        k = 4
        row = lambda s: [p.lerp(q, j / k) + Vector((0, 0, -sag * .35 * math.sin(math.pi * j / k))) + (out * reach - Vector((0, 0, fall))) * s for j in range(k + 1)]
        sheet(m, row(0), row(1), sag, 5, .014)
        edge = row(1)
        sheet(m, edge, [e - Vector((0, 0, hem * (.45 + .55 * math.sin(math.pi * j / k)))) for j, e in enumerate(edge)], 0, 2, .014)


def tie(p, q, sag=.08, r=.018):
    p, q = Vector(p), Vector(q)
    return tube(rope_, [p, p.lerp(q, .5) - Vector((0, 0, sag)), q], [r] * 3, 6)


def pennant(m, x, y, z, w, h, way=1):
    """A flag that waves, on a pole that is already there."""
    top = [(x + way * w * i / 6, y + .05 * math.sin(i * 1.3), z - .03 * i / 6) for i in range(7)]
    low = [(x + way * w * i / 6, y + .05 * math.sin(i * 1.3 + .5), z - h * (1 - .55 * i / 6)) for i in range(7)]
    return sheet(m, top, low, 0, 3, .010)


def oval(c, r, rot=(0, 0, 0)):
    """An ellipsoid for sculpt, by its middle and its three radii."""
    import numpy as np
    from mathutils import Euler
    turn, c, r = np.array(Euler(rot).to_matrix()), np.array(c, float), np.array(r, float)

    def far(p):
        q = (p - c) @ turn
        a, b = np.linalg.norm(q / r, axis=-1), np.linalg.norm(q / (r * r), axis=-1)
        return a * (a - 1) / np.maximum(b, 1e-6)
    far.around = [c - max(r), c + max(r)]
    return far


def limb_(points, radii):
    """A round bar for sculpt that runs through points, with a radius for each."""
    import numpy as np
    P = [np.array(p, float) for p in points]

    def far(p):
        best = None
        for a, b, ra, rb in zip(P, P[1:], radii, radii[1:]):
            t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            d = np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * t)
            best = d if best is None else np.minimum(best, d)
        return best
    far.around = [np.min(P, axis=0) - max(radii), np.max(P, axis=0) + max(radii)]
    return far


def sculpt(m, adds, cuts=(), melt=.05, carve=.02, cell=.022, keep=.3, place=None, inside=None, twins=True):
    """One surface around all of adds, which melt into each other, with cuts taken out of it: for what
    is grown and has hollows, such as a skull. adds and cuts are oval and limb_. twins: what is given
    for +X is on the other side too. cell: how fine it is, and keep the share of its triangles that
    stays. place: where a spot of it ends up. inside: (material, a function that says of a spot, before
    place and on the side of +X, if it is of that)."""
    import numpy as np
    low = np.min([a.around[0] for a in adds], axis=0) - cell * 2
    high = np.max([a.around[1] for a in adds], axis=0) + cell * 2
    if twins: low[0] = -high[0]
    n = np.ceil((high - low) / cell).astype(int) + 1
    p = np.stack(np.meshgrid(*[low[i] + np.arange(n[i]) * cell for i in range(3)], indexing="ij"), -1)
    q = p * [1, 1, 1]
    if twins: q[..., 0] = np.abs(q[..., 0])
    def soft(a, b, k):
        h = np.maximum(k - np.abs(a - b), 0) / k
        return np.minimum(a, b) - h * h * k / 4
    d = adds[0](q)
    for a in adds[1:]: d = soft(d, a(q), melt)
    for c in cuts: d = -soft(-d, c(q), carve)
    # A corner in every cell that the surface runs through, in the middle of where it crosses the edges
    total, count = np.zeros(tuple(n - 1) + (3,)), np.zeros(tuple(n - 1))
    full = [slice(None)] * 3
    for axis in range(3):
        a, b = list(full), list(full)
        a[axis], b[axis] = slice(None, -1), slice(1, None)
        da, db = d[tuple(a)], d[tuple(b)]
        hit = (da < 0) != (db < 0)
        t = np.where(hit, da / np.where(hit, da - db, 1), 0)
        spot = p[tuple(a)].copy(); spot[..., axis] += t * cell
        u, v = [i for i in range(3) if i != axis]
        for su in (0, 1):
            for sv in (0, 1):
                s = list(full); s[u] = slice(su, n[u] - 1 + su); s[v] = slice(sv, n[v] - 1 + sv)
                total += spot[tuple(s)] * hit[tuple(s)][..., None]; count += hit[tuple(s)]
    used = count > 0
    name = np.full(used.shape, -1); name[used] = np.arange(used.sum())
    verts = total[used] / count[used][:, None]
    faces = []
    for axis in range(3):
        a, b = list(full), list(full)
        a[axis], b[axis] = slice(None, -1), slice(1, None)
        u, v = [i for i in range(3) if i != axis]
        for at_ in np.argwhere((d[tuple(a)] < 0) != (d[tuple(b)] < 0)):
            f = []
            for su, sv in ((1, 1), (0, 1), (0, 0), (1, 0)):
                w = at_.copy(); w[u] -= su; w[v] -= sv
                f.append(int(name[tuple(w)]))
            faces.append(tuple(f))
    verts = [Vector(v) for v in verts]
    o = mesh("sculpt", [place(v) for v in verts] if place else verts, faces, m, smooth=True)
    if inside:
        o.data.materials.append(inside[0])
        for f in o.data.polygons:
            mid = np.array(sum((verts[i] for i in f.vertices), Vector()) / len(f.vertices))
            if inside[1](mid * [-1 if twins and mid[0] < 0 else 1, 1, 1]): f.material_index = 1
    less = o.modifiers.new("d", "DECIMATE"); less.ratio = keep
    return o


def string(p, q, r=0.02, sag=0.1):
    """Slime that hangs between two spots."""
    p, q = Vector(p), Vector(q)
    down = Vector((0, 0, -sag))
    return tube(slime, [p, p.lerp(q, .25) + down * .7, p.lerp(q, .5) + down, p.lerp(q, .75) + down * .7, q], [r * 1.7, r * .7, r * .5, r * .7, r * 1.7], 7)


def drip(p, length, r=0.025):
    """Slime that hangs down, with a drop at its end."""
    p = Vector(p)
    tube(slime, [p + Vector((0, 0, r)), p - Vector((0, 0, length * .35)), p - Vector((0, 0, length * .85)), p - Vector((0, 0, length + r * 1.5))], [r * 1.8, r * .8, r * .75, r * .2], 7)
    ball(slime, p.x, p.y, p.z - length, r * 1.5, (1, 1, 1.3), seg=8)


def blister(p, r, out=(0, 0, 1)):
    """A swelling about to burst, that points outwards."""
    p, out = Vector(p), Vector(out).normalized()
    ball(flesh, *p, r, (1, 1, 1), lump=.2, seg=10)
    ball(pus, *(p + out * r * .55), r * .72, seg=10)


def at(r, a, z):
    return r * math.cos(a), r * math.sin(a), z


# --- movement -----------------------------------------------------------------------

def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def cycle(t, moments):
    """A number or spot at t in a round of moments: (when, what, how it gets there). "in" speeds up,
    like a blow, "out" slows down, like what is thrown, and otherwise it does both. Give the same
    what twice to hold still, which is what makes a movement readable."""
    first = moments[0]
    moments = moments + [(1 + first[0], first[1]) + first[2:]]
    t = t if t >= first[0] else t + 1
    for a, b in zip(moments, moments[1:]):
        if a[0] <= t <= b[0]:
            u = (t - a[0]) / max(b[0] - a[0], 1e-6)
            how = b[2] if len(b) > 2 else ""
            u = u ** 2.5 if how == "in" else 1 - (1 - u) ** 2.5 if how == "out" else ease(u)
            x, y = [Vector(q[1]) if isinstance(q[1], (tuple, Vector)) else q[1] for q in (a, b)]
            return x + (y - x) * u


# --- parts and export -------------------------------------------------------------

class part:
    """What is made inside it becomes a node of its own in the game, which can move. Its shapes
    are placed as seen from its pivot, unless they are given in the model's own space. They
    become larger by size, but the pivots of parts on it don't."""

    def __init__(self, name, pivot=(0, 0, 0), turn=0.0, parent=None, own_space=True, size=1.0):
        self.name, self.pivot, self.turn, self.parent, self.own_space, self.size = name, Vector(pivot), turn, parent, own_space, size

    def __enter__(self):
        SHAPES[0] = 0
        self.before = set(bpy.data.objects)

    def __exit__(self, *_):
        self.objects = [o for o in bpy.data.objects if o not in self.before]
        PARTS.append(self)


RAYS = []
for i in range(20):                           # spread over the half sphere above a surface
    z = 1 - (i + .5) / 20 * .92
    RAYS.append((math.sqrt(1 - z * z) * math.cos(i * 2.399963), math.sqrt(1 - z * z) * math.sin(i * 2.399963), z))


MOVES = {}              # name of a movement -> (its seconds, {part: a function})


def moves(name, seconds, **parts):
    """A movement of the model being made, for things whose parts are rigid. For each part a function
    of how far through it is, which returns how far it is moved, turned and scaled: ((x, y, z),
    (x, y, z), size). A size can be a number or one for each side. A part rests the way it is at the
    beginning of the first movement that has it."""
    MOVES[name] = (seconds, parts)


def _move(made, scale):
    """Turn the MOVES into animations with the same names in the game."""
    scene.render.fps = 30
    first = {}                                # part -> how it is when the first movement that has it begins
    for seconds, parts in MOVES.values():
        for title, how in parts.items():
            first.setdefault(title, how(0))
    # The last one wins where nothing plays, and that has to be the first.
    for name, (seconds, parts) in reversed(MOVES.items()):
        count = round(seconds * 30)
        # The others wait as they are, whatever a movement before this one did to them.
        waiting = {title: lambda t, pose=pose: pose for title, pose in first.items() if title not in parts}
        for title, how in {**parts, **waiting}.items():
            o = made[title]
            at, turn, size = o.location.copy(), o.rotation_euler.copy(), o.scale.copy()
            o.animation_data_create().action = bpy.data.actions.new(name + "_" + title)
            for i in range(count + 1):
                far, turned, large = how(i / count)
                large = (large,) * 3 if isinstance(large, (int, float)) else large
                o.location, o.rotation_euler, o.scale = at + Vector(far) * scale, [a + b for a, b in zip(turn, turned)], [max(s, .001) for s in large]
                for what in ("location", "rotation_euler", "scale"):
                    o.keyframe_insert(what, frame=i)
            track = o.animation_data.nla_tracks.new()
            track.name = name
            track.strips.new(name, 0, o.animation_data.action).name = name
            track.mute = False
            o.animation_data.action = None
            o.location, o.rotation_euler, o.scale = at, turn, size
    for title, (far, turned, large) in first.items():
        o = made[title]
        o.location += Vector(far) * scale
        o.rotation_euler = [a + b for a, b in zip(o.rotation_euler, turned)]
        o.scale = [max(s, .001) for s in ((large,) * 3 if isinstance(large, (int, float)) else large)]


def _shade(verts, faces, ground):
    """How open every corner of every face is, from 0 to 1."""
    tree = BVHTree.FromPolygons(verts, faces)
    known, result = {}, []
    for f in faces:
        P = [verts[i] for i in f]
        mid = sum(P, Vector()) / len(P)
        nor = Vector()
        for i in range(len(P)):
            nor += (P[i] - mid).cross(P[(i + 1) % len(P)] - mid)
        nor = nor.normalized() if nor.length > 1e-12 else Vector((0, 0, 1))
        q = nor.to_track_quat("Z", "Y")
        dirs = [q @ Vector(r) for r in RAYS]
        for i in f:
            key = (i, round(nor.x, 1), round(nor.y, 1), round(nor.z, 1))
            if key not in known:
                p = verts[i].lerp(mid, .08) + nor * .008
                hit = 0.0
                for d in dirs:
                    dist = tree.ray_cast(p, d, .5)[3]
                    if d.z < 0 and ground is not None and p.z > ground:
                        g = (p.z - ground) / -d.z
                        dist = g if g < .5 and (dist is None or g < dist) else dist
                    if dist is not None:
                        hit += 1 - dist / .5 * .7
                known[key] = 1 - hit / len(dirs)
            result.append(known[key])
    return result


def _join(p, scale, ground):
    deps = bpy.context.evaluated_depsgraph_get()
    verts, faces, smooth, paints, spots, loose = [], [], [], [], [], []
    back = Vector() if p.own_space else -p.pivot
    for o in p.objects:
        e = o.evaluated_get(deps)
        me = e.to_mesh()
        start = len(verts)
        verts += [(e.matrix_world @ v.co + back) * scale * p.size for v in me.vertices]
        for f in me.polygons:
            faces.append([start + i for i in f.vertices])
            smooth.append(f.use_smooth)
            paints.append(me.materials[f.material_index].name)
            loose.append(o.get("loose", 0.0))
            spots += [tuple(c * scale * p.size / TILE for c in me.uv_layers["tile"].data[k].uv) for k in f.loop_indices]
        e.to_mesh_clear()
    me = bpy.data.meshes.new(p.name)
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set("use_smooth", smooth)
    shade = _shade(verts, faces, None if ground is None else ground - p.pivot.z * scale)
    colors = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    look, kind = me.uv_layers.new(name="look"), me.uv_layers.new(name="kind")
    tile = me.uv_layers.new(name="tile")
    # When it falls off, see breaks in motion.py. Only for those of which something does.
    off = me.uv_layers.new(name="loose") if any(loose) else None
    k = 0
    for f, name, when in zip(faces, paints, loose):
        which = 255 if SHOWS[name] is None else HOLE if SHOWS[name] == "hole" else 100 + MADE.index(SHOWS[name]) if SHOWS[name] in MADE else SKINS.index(SHOWS[name])
        color, light, rough, tinted, alive = MATS[name]
        for _ in f:
            open_ = 1.0 if light else .42 + .58 * min(1.0, shade[k] * 1.25)
            # Square roots, because the game keeps only eight bits of each. The shader squares them.
            colors.data[k].color = (*(math.sqrt(c * open_) for c in color), which / 255)
            look.data[k].uv = (light, 1 - rough)
            kind.data[k].uv = (float(tinted), 1 - float(alive))
            tile.data[k].uv = spots[k]
            if off: off.data[k].uv = (when, 0)
            k += 1
    me.color_attributes.active_color = colors
    return me


def export(name, scale=1.0, ground=0.0):
    """Write everything made since reset as one model. What isn't in a part is its body. With ONLY in
    the environment, skip those that it doesn't name."""
    if os.environ.get("ONLY") and name not in os.environ["ONLY"].split():
        return
    bpy.context.view_layer.update()
    in_parts = {o.name for p in PARTS for o in p.objects}
    body = part("body")
    body.objects = [o for o in bpy.data.objects if o.type == "MESH" and o.name not in in_parts]
    made, count = {}, 0
    for p in ([body] if body.objects else []) + PARTS:
        me = _join(p, scale, ground)
        count += sum(len(f.vertices) - 2 for f in me.polygons)
        o = bpy.data.objects.new("out_" + p.name, me)
        o["part"] = p.name
        made[p.name] = o
        o.location, o.rotation_euler = p.pivot * scale, (0, 0, p.turn)
        if p.parent:
            o.parent = made[p.parent]
    for o in list(bpy.data.objects):
        if "part" not in o:
            bpy.data.objects.remove(o)
    for o in made.values():
        scene.collection.objects.link(o)
        o.name = o["part"]
        del o["part"]
    _move(made, scale)
    path = os.path.abspath(os.path.join(MODELS, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_materials="NONE", export_animations=bool(MOVES), export_animation_mode="NLA_TRACKS", export_force_sampling=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True, export_yup=True)
    pack(path)
    print("MADE", name, "parts:", len(made), "triangles:", count, "KB:", os.path.getsize(path) // 1024)


def build_all(makers):
    """Make and export models, by name, or only those that ONLY in the environment names."""
    only = os.environ.get("ONLY", "").split()
    for name, make in makers.items():
        if not only or name in only:
            make()
            export(name)
