"""Shared parts for the game's models, and their export. See CLAUDE.md.

One unit is one cell of the game. The front faces -Y, which is towards the player in the game.
"""
import bpy, math, os, random
from mathutils import Vector, noise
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
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)


# --- materials ----------------------------------------------------------------

def mat(name, color, rough=0.6, light=0.0, tinted=False, alive=False, edge=None):
    """light: how much it shines by itself. tinted: takes the color of the building type.
    alive: breathes, or pulses if it shines. Edges are drawn lighter, like worn paint."""
    m = bpy.data.materials.new(name)
    MATS[name] = (color, light, rough, tinted, alive)
    if light or alive:
        m["edge"] = ""
        return m
    k = 1.9 if edge is None else edge
    e = bpy.data.materials.new(name + "_edge")
    MATS[e.name] = (tuple(min(1.0, c * k + 0.015) for c in color), 0.0, rough * .8, tinted, False)
    m["edge"] = e.name
    return m


hull = mat("hull", (0.20, 0.22, 0.25), 0.5)
hull2 = mat("hull2", (0.085, 0.093, 0.112), 0.5)
pale = mat("pale", (0.50, 0.49, 0.45), 0.6, edge=1.4)
paint = mat("paint", (0.80, 0.42, 0.03), 0.5, edge=1.5)
tint = mat("tint", (1.0, 1.0, 1.0), 0.5, tinted=True, edge=1.4)
black = mat("black", (0.02, 0.02, 0.025))
rust = mat("rust", (0.22, 0.09, 0.04), 0.85)
gold = mat("gold", (0.85, 0.50, 0.07), 0.35, edge=1.3)
violet = mat("violet", (0.24, 0.05, 0.27), 0.85)
glass = mat("glass", (0.9, 0.42, 0.06), 0.1)
bone = mat("bone", (0.66, 0.55, 0.38), 0.65)
flesh = mat("flesh", (0.50, 0.11, 0.11), 0.3, alive=True)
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
hose = mat("hose", (0.03, 0.03, 0.035), 0.5)


# --- shapes ---------------------------------------------------------------------

def mesh(name, verts, faces, m, bevel=0.0, loc=(0, 0, 0), rot=(0, 0, 0), smooth=False):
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
    o = mesh("cyl", v, f, m, bevel, (x, y, z), rot)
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
    v, f = [], []
    for i in range(rings + 1):
        t = end * i / rings
        for j in range(seg):
            a = j * math.tau / seg
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            k = r * (1 + lump * noise.noise(d * 2.2 + off))
            v.append((d.x * k * scale[0], d.y * k * scale[1], d.z * k * scale[2]))
    for i in range(rings):
        for j in range(seg):
            f.append((i * seg + j, (i + 1) * seg + j, (i + 1) * seg + (j + 1) % seg, i * seg + (j + 1) % seg))
    o = mesh("ball", v, f, m, 0, (x, y, z), rot, True)
    o.modifiers.new("w", "WELD").merge_threshold = 0.0005
    return o


def tube(m, pts, radii, n=12, knob=0.0):
    """A smooth tube through pts, with a radius for each; knob adds knuckles along it."""
    P = [Vector(p) for p in pts]
    n = max(5, round(n * .75 * DETAIL))
    steps = max(3, round((8 if knob else 5) * DETAIL))
    cen, rad = [], []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for s in range(steps + (i == len(P) - 2)):
            t = s / steps
            cen.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
            r = radii[i] * (1 - t) + radii[i + 1] * t
            rad.append(r * (1 + knob * max(0.0, math.cos(math.tau * (i + t))) ** 3))
    v, f = [], []
    up = Vector((0.31, 0.17, 0.93))
    for i, c in enumerate(cen):
        d = (cen[min(i + 1, len(cen) - 1)] - cen[max(i - 1, 0)]).normalized()
        s = d.cross(up).normalized()
        u = s.cross(d)
        for j in range(n):
            a = j * math.tau / n
            v.append(tuple(c + (s * math.cos(a) + u * math.sin(a)) * rad[i]))
    for i in range(len(cen) - 1):
        for j in range(n):
            f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return mesh("tube", v, f, m, 0, smooth=True)


def rod(m, p, q, r, r2=None, n=12, bevel=0.0):
    """A straight round bar from p to q."""
    p, q = Vector(p), Vector(q)
    return cyl(m, *p, r, (q - p).length, r2, n=n, bevel=bevel, rot=(q - p).to_track_quat("Z", "Y").to_euler())


def at(r, a, z):
    return r * math.cos(a), r * math.sin(a), z


# --- parts and export -------------------------------------------------------------

class part:
    """What is made inside it becomes a node of its own in the game, which can move. Its shapes
    are placed as seen from its pivot, unless they are given in the model's own space. They
    become larger by size, but the pivots of parts on it don't."""

    def __init__(self, name, pivot=(0, 0, 0), turn=0.0, parent=None, own_space=True, size=1.0):
        self.name, self.pivot, self.turn, self.parent, self.own_space, self.size = name, Vector(pivot), turn, parent, own_space, size

    def __enter__(self):
        self.before = set(bpy.data.objects)

    def __exit__(self, *_):
        self.objects = [o for o in bpy.data.objects if o not in self.before]
        PARTS.append(self)


RAYS = []
for i in range(20):                           # spread over the half sphere above a surface
    z = 1 - (i + .5) / 20 * .92
    RAYS.append((math.sqrt(1 - z * z) * math.cos(i * 2.399963), math.sqrt(1 - z * z) * math.sin(i * 2.399963), z))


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
    verts, faces, smooth, paints = [], [], [], []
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
        e.to_mesh_clear()
    me = bpy.data.meshes.new(p.name)
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set("use_smooth", smooth)
    shade = _shade(verts, faces, None if ground is None else ground - p.pivot.z * scale)
    colors = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    look, kind = me.uv_layers.new(name="look"), me.uv_layers.new(name="kind")
    k = 0
    for f, name in zip(faces, paints):
        color, light, rough, tinted, alive = MATS[name]
        for _ in f:
            open_ = 1.0 if light else .42 + .58 * min(1.0, shade[k] * 1.25)
            # Square roots, because the game keeps only eight bits of each. The shader squares them.
            colors.data[k].color = (*(math.sqrt(c * open_) for c in color), 1.0)
            look.data[k].uv = (light, 1 - rough)
            kind.data[k].uv = (float(tinted), 1 - float(alive))
            k += 1
    me.color_attributes.active_color = colors
    return me


def export(name, scale=1.0, ground=0.0):
    """Write everything made since reset as one model. What isn't in a part is its body."""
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
    path = os.path.abspath(os.path.join(MODELS, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True, export_yup=True)
    print("MADE", name, "parts:", len(made), "triangles:", count, "KB:", os.path.getsize(path) // 1024)
