"""What the player's people are made with. They are many species that serve one god, whose mark, a
round mouth that never closes, is on all of them. Each has the frame of a person, altered by
flesh and by angular chrome, which slime drives through fat hoses.

A person is a function that builds it in a Motion, like a creature in motion.py. It puts up a
`body`, then hangs legs, arms and a head on it. Limbs bend because their bones are longer than the
way to the hand: keep them so.
"""
from motion import *
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
import kit
import motion

TAU = math.tau
V = Vector

tskin = mat("tskin", (0.95, 0.85, 0.80), 0.3, tinted=True, alive=1.0)     # in the color of its type
deep = mat("deep", (0.26, 0.20, 0.30), 0.3, tinted=True, alive=1.0)      # the same skin, where it lies lower
paunch = mat("paunch", (0.78, 0.50, 0.46), 0.2, alive=1.0)                # soft bellies
hide = mat("hide", (0.62, 0.30, 0.26), 0.2, alive=1.0)
pink = mat("pink", (0.80, 0.40, 0.38), 0.15, alive=1.0)
grey = mat("greyhide", (0.36, 0.33, 0.40), 0.25, alive=1.0)
sallow = mat("sallow", (0.62, 0.58, 0.36), 0.2, alive=1.0)
lean = mat("lean", (0.27, 0.012, 0.025), 0.1, alive=1.0)                   # raw muscle beside skin that is red or orange
gum = mat("gum", (0.42, 0.05, 0.09), 0.1, alive=1.0)                      # hoses and raw muscle
sinew = mat("sinew", (0.86, 0.74, 0.62), 0.3)                             # what ties a muscle to its bone
cleft = mat("cleft", (0.10, 0.015, 0.04), 0.5, skin="hole")                            # what one sees between muscles
FLESH = {gum: "muscle", lean: "muscle"}                                   # what every type in use wears, see person
goo = mat("goo", (0.45, 1.0, 0.12), light=0.75, alive=True)
eye = mat("eye", (1.0, 0.72, 0.10), light=0.95)
pit = mat("pit", (0.02, 0.0, 0.01), 0.4)
chrome = mat("chromium", (0.36, 0.40, 0.48), 0.08)
bright = mat("bright", (0.90, 0.94, 1.0), 0.05)                           # what chrome mirrors:
night = mat("night", (0.035, 0.045, 0.075), 0.1)                          # the sky, and the ground
orange = mat("orange", (1.0, 0.45, 0.05), light=0.9)
old = mat("old", (0.50, 0.40, 0.26), 0.7)


# --- motion ------------------------------------------------------------------------------

REST = .45      # when a blow is back at rest, in the tables of key
AT_REST = .35   # the same in the game, see PoseModel.AT_REST


class Motion(Pose):
    """t: how far through a blow, which lands at 0, or through a round of work."""

    def __init__(self, gait, walk=None, t=None, work=False):
        super().__init__(gait, walk, 0)
        self.work = None
        self.walled = False
        if t is not None and work:
            self.work, t = t, None
        self.t = t if t is None else t * REST / AT_REST if t < AT_REST else REST + (t - AT_REST) * (1 - REST) / (1 - AT_REST)

    def blow(self, rest, table, lag):
        """The same table as moments of a whole act: it stays where it hit, comes to rest halfway,
        and holds still once it is drawn back, so that the next blow comes out of a stillness."""
        first = table[0][1]
        moments = [(0, first, "in"), (.07, first)]
        for t, x in table[1:]:
            if t <= REST:
                moments.append((max(.08, t * .50 / REST), x))
            elif t < .85:
                moments += [(.50 + (t - REST) * .73, x), (.90, x)]
            else:
                moments.append((.955, x))
        if moments[-1][0] <= .50:
            moments.append((.90, rest))
        return cycle((self.act - lag * .6) % 1 if self.act > lag * .6 else self.act, moments)

    def key(self, rest, table, lag=0.0, idle=None):
        """A number or spot between the moments (when, what) of a blow. Between them it should be at
        rest at REST. lag makes a part follow the one that drives it. idle is what do takes."""
        if self.act is not None:
            return self.blow(rest, table, lag)
        if self.t is None:
            return cycle(self.idle or 0.0, idle) if idle and self.stands else rest
        t = max(0.0, self.t - lag) if self.t < REST else min(.9999, max(REST, self.t - lag))
        moments = table + [(table[0][0] + 1, table[0][1])]
        for (a, x), (b, y) in zip(moments, moments[1:]):
            if a <= t <= b:
                u = ease((t - a) / (b - a))
                x, y = [V(q) if isinstance(q, (tuple, Vector)) else q for q in (x, y)]
                return x + (y - x) * u
        return rest

    def round(self, off=0.0):
        """From -1 to 1, once per round of work."""
        return 0.0 if self.work is None else math.sin((self.work + off) * TAU)

    @property
    def c(self):
        return 0.0 if self.walk is None else math.cos(self.walk * TAU)

    @property
    def s(self):
        return 0.0 if self.walk is None else math.sin(self.walk * TAU)


def person(name, build, gait, act="attack", walk=12, acts=10, stride=None, scale=1.0, idles=0, wall=None, wears=None):
    """Make the model of a type: every step, every pose of a blow or of work, and "idle". With idles,
    it plays all of the time between two blows, and idles in as many poses. See Motion.do. wall: how
    many poses it stands and strikes in while it is in a shield wall, "guard" and "jab". The pose
    is `walled` then. wears: the hide of this type, a tile for each material that
    doesn't show its usual one, such as {tskin: "scales"}."""
    only = os.environ.get("ONLY", "").split()
    if only and name not in only:
        return
    reset(.5, worn=False)
    poses = [("walk_%02d" % i, Motion(gait, walk=i / walk)) for i in range(walk)]
    poses += [("%s_%02d" % (act, i), Motion(gait, t=i / acts, work=act == "work")) for i in range(acts)]
    poses += [("idle_%02d" % i if i else "idle", Motion(gait)) for i in range(idles or 1)]
    for i in range(idles and acts):
        poses[walk + i][1].t = poses[walk + i][1].work = None
        poses[walk + i][1].act = i / acts
    for i in range(idles):
        poses[walk + acts + i][1].idle = i / idles
    for motion, count in zip(("guard", "jab"), wall or ()):
        for i in range(count):
            pose = Motion(gait)
            pose.walled = True
            setattr(pose, "idle" if motion == "guard" else "act", i / count)
            poses.append(("%s_%02d" % (motion, i), pose))
    for title, pose in poses:
        kit.RNG.seed(name)                    # the same lumps in every pose
        with part(title):
            build(pose)
        added = {o for made in pose.grafts.values() for o in made}
        kit.PARTS[-1].objects = [o for o in kit.PARTS[-1].objects if o not in added]
        for graft, made in pose.grafts.items():
            extra = part("graft%s_%s" % (graft, title))
            extra.objects = made
            kit.PARTS.append(extra)
    usual = dict(kit.SHOWS)
    kit.SHOWS.update({m.name: tile for m, tile in (wears or {}).items()})
    export(name, scale)
    kit.SHOWS.update(usual)                   # the next type wears something else
    print("MADE", name, "stride = %.3f" % ((stride or 2 * gait[0] / gait[1]) * scale))


def turned(yaw=0.0, pitch=0.0, roll=0.0):
    """yaw turns to its left, and pitch bows forward."""
    return Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(roll, 3, "Y")


class body:
    """Hips, waist and chest. While it walks, hips and chest turn against each other, and the
    weight goes over the foot that stands. turn, bow, fwd and drop are what a blow does to it."""

    def __init__(self, p, hip, spine, lean, twist=.24, bob=.03, side=.04, turn=0.0, bow=0.0, fwd=0.0, drop=0.0, at=(0, 0)):
        two = 0 if p.walk is None else math.cos(2 * p.walk * TAU)
        self.turn, self.bow = turn, bow
        self.pel = V((at[0] - side * p.s, at[1] + fwd, hip - bob * two - drop))
        self.Rp = turned(twist * .7 * p.c + turn * .35, lean * .3 + bow * .2, .07 * p.s)
        self.Rc = turned(-twist * p.c + turn, lean + bow, -.09 * p.s)
        self.mid = self.pel + turned(turn * .6, lean * .6 + bow * .5) @ V((0, 0, spine * .45))
        self.ch = self.mid + turned(turn * .8, lean + bow) @ V((0, 0, spine * .55))

    def h(self, *q):
        """A spot seen from the hips."""
        return self.pel + self.Rp @ V(q)

    def c(self, *q):
        """A spot seen from the chest."""
        return self.ch + self.Rc @ V(q)

    def way(self, *q):
        """A direction seen from the chest."""
        return self.Rc @ V(q)


# --- chrome ------------------------------------------------------------------------------

def frame(o, out, up=(0, 0, 1)):
    """A flat surface at o that faces out: its middle, across, up, out and rotation."""
    z = V(out).normalized()
    x = V(up).cross(z)
    x = (x if x.length > 1e-3 else V((1, 0, 0)).cross(z)).normalized()
    y = z.cross(x)
    return V(o), x, y, z, Matrix((x, y, z)).transposed().to_euler()


def chip(m, f, u, v, h0, w, d, h, top=1.0):
    """A block on a surface, h0 above it."""
    o, x, y, z, r = f
    q = o + x * u + y * v + z * h0
    box(m, *q, w, d, h, 0, r, top=top)


def greeble(o, out, w, d, h=.05, seed=1, n=9, up=(0, 0, 1), top=.86, tinted=True):
    """A block of chrome crowded with panels, ribs and pipes, like an old model of a spaceship."""
    r, f = random.Random(seed), frame(o, out, up)
    chip(chrome, f, 0, 0, -h, w, d, h * 2, top)
    a, b, s = w * top * .46, d * top * .46, min(w, d)
    chip(night, f, 0, -b * .12, h, w * top * .94, d * top * .10, .006); chip(bright, f, 0, b * .10, h, w * top * .94, d * top * .09, .006)
    for i in range(n):
        ww, dd = s * r.uniform(.12, .32), s * r.uniform(.12, .40)
        if r.random() < .5:
            ww, dd = dd, ww
        chip(r.choice([hull, night, chrome, bright, hull, chrome, night]), f, r.uniform(-a + ww / 2, a - ww / 2), r.uniform(-b + dd / 2, b - dd / 2),
             h * .9, ww, dd, s * r.uniform(.05, .17), r.choice([1, 1, .7]))
    q = r.choice([-1, 1]) * a * .55
    chip(dark, f, q, 0, h, s * .07, b * 1.7, s * .07)
    chip(r.choice([red, amber]), f, r.uniform(-a, a) * .8, r.uniform(-b, b) * .8, h, s * .07, s * .07, s * .16)
    if tinted:
        chip(tint, f, -q, b * .55, h, a * .75, b * .42, s * .06)


def armor(o, out, w, d, h=.05, up=(0, 0, 1), tinted=True):
    """A plate bolted down at its corners, over what must not be hit. Or what hits, on a hammer."""
    f = frame(o, out, up)
    chip(chrome, f, 0, 0, -h, w, d, h * 2, .86)
    if tinted:
        chip(tint, f, 0, 0, h * .9, w * .78, d * .22, h * .30)
    for x in (-1, 1):
        for y in (-1, 1):
            bead(bright, f[0] + f[1] * x * w * .33 + f[2] * y * d * .33 + f[3] * h * 1.05, min(w, d) * .10, 5)


def vent(o, out, w, d, h=.05, up=(0, 0, 1), n=3):
    """Slats over a dark hole, where the heat of an engine or a gun gets out."""
    f = frame(o, out, up)
    chip(chrome, f, 0, 0, -h, w, d, h * 2, .92); chip(hole, f, 0, 0, h, w * .80, d * .80, .008)
    for i in range(n):
        chip(bright, f, 0, ((i + .5) / n - .5) * d * .76, h, w * .80, d * .30 / n, h * .7, .8)


def pump(o, out, w, d, h=.06, up=(0, 0, 1)):
    """What drives the hoses: two cylinders in a block, under a valve in its color with a wheel on it."""
    f = frame(o, out, up); at = lambda x, y, z: f[0] + f[1] * x + f[2] * y + f[3] * z
    chip(chrome, f, 0, 0, -h, w, d, h * 2, .92)
    for x in (-1, 1):
        rod(night, at(x * w * .25, -d * .42, h), at(x * w * .25, d * .10, h), w * .17, n=7); rod(bright, at(x * w * .25, d * .08, h), at(x * w * .25, d * .34, h), w * .08, n=5)
    chip(tint, f, 0, d * .34, h * .6, w * .74, d * .20, h * 1.1); rod(red, at(0, d * .34, h * 1.6), at(0, d * .34, h * 2.1), min(w, d) * .13, n=8)


def collar(c, way, r, w=.05):
    c, way = V(c), V(way).normalized()
    rod(chrome, c - way * w / 2, c + way * w / 2, r, n=7)


def hinge(c, axis, r, w):
    """A joint of chrome through the flesh, with a bolt on each side."""
    c, axis = V(c), V(axis).normalized()
    rod(chrome, c - axis * w / 2, c + axis * w / 2, r, n=7)
    for t in (-1, 1):
        rod(night, c + axis * t * w * .5, c + axis * t * w * .57, r * .6, n=5)


def piston(a, c, r):
    """A dark cylinder that pushes a bright rod."""
    a, c = V(a), V(c)
    rod(night, a, mix(a, c, .60), r, n=6); rod(bright, mix(a, c, .55), c, r * .55, n=5)


def rams(sh, e, w, wrist, ax, r=.04, far=.15):
    """Two pistons that work an arm, behind its two bones. e, w and ax are what arm returns."""
    o = ax.cross((e - sh).normalized()).normalized(); o = o if o.y > 0 else -o
    q = ax.cross(w).normalized(); q = q if q.y > 0 else -q
    piston(sh + o * far, e + o * far * .55, r); piston(e + w * .05 + q * far * .9, wrist + q * far * .45, r * .9)


def grip(wrist, h, ax, closed, k=1.0):
    """A hydraulic claw as large as a head, that points along h. closed goes from 0 to 1."""
    h = V(h).normalized()
    o = wrist + h * .18 * k
    f = frame(o, h, ax)
    hinge(wrist, ax, .07 * k, .20 * k)
    chip(chrome, f, 0, 0, -.12 * k, .27 * k, .27 * k, .23 * k, .95)
    for m, at, wide in ((night, -.09, .28), (bright, -.04, .28), (tint, .03, .285)):
        chip(m, f, 0, 0, at * k, wide * k, wide * k, (.05 if m is tint else .03) * k)
    for x, y in ((.09, .11), (0, .12), (-.09, .11), (0, -.12)):
        q = (f[1] * x + f[2] * y).normalized()
        a = o + (f[1] * x + f[2] * y) * k + h * .09 * k
        j = a + (h + q * (.8 - closed * .6)).normalized() * .13 * k
        t = j + (h - q * (.1 + closed * .7)).normalized() * .17 * k
        rod(chrome, a, j, .040 * k, .036 * k, n=5); rod(night, j - ax * .03 * k, j + ax * .03 * k, .044 * k, n=5); rod(chrome, j, t, .038 * k, .005, n=5)


# --- slime ---------------------------------------------------------------------------------

def slop(p, q, r=.035, sag=.12, drop=True, m=None):
    """A fat hose that hangs, and bulges with what is pumped through it."""
    p, q = V(p), V(q)
    d = V((0, 0, -sag))
    pts = [p, p.lerp(q, .28) + d * .8, p.lerp(q, .55) + d, p.lerp(q, .8) + d * .6, q]
    tube(m or gum, pts, [r * .8, r * 1.35, r * .85, r * 1.25, r * .8], 7)
    collar(p, pts[1] - p, r * 1.25, r * 1.1); collar(q, q - pts[3], r * 1.25, r * 1.1)
    if drop:
        drip(p.lerp(q, .55) + d - V((0, 0, r * .8)), r * 2.6, r * .42)


def port(at, out, r):
    """A socket that stands on a surface at `at` and faces out, for a hose as thick as r. A wide flange
    says that something starts or ends here."""
    at, out = V(at), V(out).normalized()
    rod(chrome, at - out * r * .9, at + out * r * .55, r * 2.1, r * 1.9, n=7); rod(bright, at + out * r * .5, at + out * r * 1.5, r * 1.5, n=7)


def feed(a, b, r=.035, sag=.06, m=None):
    """A hose that connects two things. a and b are the spots on their surfaces and the ways these
    face, as sac, land and cuff return them. It comes straight out of one socket and goes straight
    into the other, so that one sees where it starts and ends."""
    (p, u), (q, w) = [(V(at), V(out).normalized()) for at, out in (a, b)]
    port(p, u, r); port(q, w, r)
    long = max(r * 4, min((q - p).length * .55, .26))
    p0, q0 = p + u * r, q + w * r; p1, q1 = p0 + u * long, q0 + w * long
    at = lambda t: p0 * (1 - t) ** 3 + p1 * 3 * t * (1 - t) ** 2 + q1 * 3 * t * t * (1 - t) + q0 * t ** 3 - V((0, 0, sag * 4 * t * (1 - t)))
    ts = (0, .2, .5, .8, 1)
    tube(m or gum, [at(t) for t in ts], [r * k for k in (.95, 1.2, 1.1, 1.2, .95)], 7)


def land(o, way):
    """Where the outside of the shape o is, seen from its middle, and the way: an end for feed. way has to
    turn with the part that o is on, such as B.way(...)."""
    way = V(way).normalized()
    mid = o.matrix_basis.translation
    tree = BVHTree.FromPolygons([o.matrix_basis @ v.co for v in o.data.vertices], [tuple(f.vertices) for f in o.data.polygons])
    hit = tree.ray_cast(mid + way * 3, -way)[0]
    return hit or mid, way


def cuff(a, c, t, r, out, w=.08):
    """A band of chrome around the limb from a to c, with a spot for a hose on the side out."""
    a, c = V(a), V(c)
    o = across(c - a, out)
    collar(mix(a, c, t), c - a, r, w)
    return mix(a, c, t) + o * r * .95, o


def sac(p, r, m=goo, scale=(1, 1, 1.15)):
    """What is digested, in a sagging bladder under a chrome cap. Returns the end for a hose on that."""
    p = V(p)
    ball(m, *p, r, scale, lump=.16, seg=11)
    cyl(chrome, p.x, p.y, p.z + r * scale[2] * .72, r * .62, r * .34, n=7, bevel=0); cyl(night, p.x, p.y, p.z + r * scale[2] * .72 + r * .34, r * .4, r * .16, n=6, bevel=0)
    return p + V((0, 0, r * (scale[2] * .72 + .36))), V((0, 0, 1))


# --- flesh ---------------------------------------------------------------------------------

def blob(m, c, r, scale, R, lump=.1, seg=16):
    """A lumpy ball that is turned with the part of the body it is on."""
    return ball(m, *c, r, scale, R.to_euler(), lump, seg)


def muscle(m, a, c, r0, fat, r1, at=.38):
    """One part of a limb: thin at its joints and fat between them."""
    a, c = V(a), V(c)
    tube(m, [a, a.lerp(c, at), a.lerp(c, .78), c], [r0 * 1.06, fat * 1.13, (fat + r1) * .50, r1 * 1.08], 9)


def strand(m, a, c, r, out, flat=.72, arch=.25, at=.45, end=.25, n=6, rings=5):
    """One muscle from a to c: thick at `at`, thin where it is tied down, and flat against what lies
    below it. out is where it bulges to. Two of them side by side leave a groove."""
    a, c = V(a), V(c)
    d = (c - a).normalized()
    o = V(out); o = (o - d * o.dot(d)).normalized(); s = d.cross(o)
    warp, long = math.log(.5) / math.log(at), (c - a).length
    v, f, wrap = [], [], []
    for i in range(rings):
        t = i / (rings - 1)
        k = math.sin(math.pi * t ** warp) ** .85 if 0 < i < rings - 1 else 0.0
        q = r * (end + (1 - end) * k)
        mid = a.lerp(c, t) + o * r * arch * k
        for j in range(n):
            g = j * TAU / n
            v.append(mid + (s * math.cos(g) + o * math.sin(g) * flat) * q)
            wrap.append((abs(j / n - .5) * TAU * r, t * long))
    f = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(rings - 1) for j in range(n)]
    f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return mesh("strand", v, f, m, smooth=True, wrap=wrap)


def across(way, to):
    """What of to is at a right angle to way."""
    way, to = V(way).normalized(), V(to)
    return (to - way * to.dot(way)).normalized()


def brawn(m, sh, wrist, l1, l2, way, r, out, under=None, cap=None, fore=None, steel=True, few=False):
    """An arm like arm, but of muscles one can count: a shoulder of three, one that bends the elbow and
    two that stretch it, and a forearm of four that end in sinews. The one that works is the thick
    one. out is where the shoulder points, away from the body. under is what the muscles are of that
    stretch the arm, which lie lower, and fore what the forearm is of.
    few: for small ones, with fewer and thicker muscles."""
    sh, wrist = V(sh), V(wrist)
    e = bend(sh, wrist, l1, l2, way)
    u, w = (e - sh).normalized(), (wrist - e).normalized()
    ax = u.cross(w)
    ax = ax.normalized() if ax.length > 1e-3 else V((1, 0, 0))
    inn, lat = across(u, w), ax if ax.dot(V(out)) > 0 else -ax
    bent = (1 - u.dot(w)) / 2
    rod(cleft, sh, e, r * .62, r * .50, n=5); rod(cleft, e, wrist, r * .60, r * .36, n=5)
    strand(m, sh + u * l1 * .22 + inn * r * .45, e + inn * r * .15 - u * r * .1, r * (.62 + .55 * bent), inn, .95, .35, .50)
    for t in (0,) if few else (-1, 1):
        strand(under or m, sh + u * l1 * .12 - inn * r * .45 + lat * t * r * .4, e - inn * r * .35 + lat * t * r * .15, r * (.72 - .20 * bent), -inn + lat * t * .7, .85, .25, .42)
    top = across(u, V(out) + V((0, 0, .5)))
    side = u.cross(top)
    for t in (0,) if few else (-1, 1, 0):
        strand(cap or m, sh - u * r * .75 + side * t * r * .85, sh + u * l1 * .56 + top * r * .45, r * (1.25 if few else .86 if t == 0 else .74), top + side * t * 1.1, .85, .55 if t == 0 else .40, .40, .30, n=7)
    a, b = across(w, -u), w.cross(across(w, -u))
    n = 3 if few else 4
    for i in range(n):
        g = i * TAU / n + .5
        o = a * math.cos(g) + b * math.sin(g)
        strand(fore or m, e + o * r * .40 - w * r * .10, e + w * l2 * .92 + o * r * .24, r * .70, o, .85, .25, .38, .30, rings=5)
        rod(sinew, e + w * l2 * .74 + o * r * .40, wrist + o * r * .34, r * .13, r * .09, n=4)
    if steel:
        hinge(e, ax, r * .60, r * 1.9)
    else:
        ball(sinew, *(e - inn * r * .25), r * .50, seg=8)
    return e, w, ax


def bundle(m, a, c, r, n=3, up=(0, 0, 1), at=.42, mid=None):
    """A limb from a to c of n muscles around it, the first of which is on the side up. mid is what that
    one is of."""
    a, c = V(a), V(c)
    d = (c - a).normalized(); o = across(d, up); x = d.cross(o)
    rod(cleft, a, c, r * .72, r * .5, n=5)
    for i in range(n):
        q = o * math.cos(i * TAU / n) + x * math.sin(i * TAU / n)
        strand(mid if mid and i == 0 else m, a + q * r * .38, c + q * r * .22, r * .84, q, .85, .30, at, .3)


def thorax(B, m, raw, k=1.0, few=False, spine=True):
    """Chest and back of muscles that fan out from the spine to the shoulders, which are .40 * k from the
    middle. m: the chest and the sides, raw: neck and shoulder blades. few: for small ones."""
    blob(cleft, B.c(0, .02 * k, -.02 * k), .25 * k, (1.30, .84, .95), B.Rc, 0, 12)
    rows = [(raw, (.05, .06, .30), (.40, .04, .16), .115, (.1, .1, 1)), (raw, (.04, .20, .20), (.40, .13, .09), .115, (.1, 1, .8)),   # neck and shoulder blades
            (raw, (.04, .27, .03), (.38, .18, -.03), .105, (.1, 1, .2)), (m, (.07, .20, -.30), (.37, .10, -.08), .14, (.7, 1, 0)),   # down its back
            (m, (.02, -.21, .06), (.38, -.10, .08), .155, (0, -1, .5))]                                                                # chest
    for s in (-1, 1):
        for of, a, c, thick, o in (rows[0], rows[2], rows[4]) if few else rows:
            strand(of, B.c(s * a[0] * k, a[1] * k, a[2] * k), B.c(s * c[0] * k, c[1] * k, c[2] * k), thick * k * (1.3 if few else 1), B.way(s * o[0], *o[1:]), .75, .30, .56, .22, 6, 5 if few else 6)
    for i in range(4 if spine else 0):        # what they are tied to
        q = V((0, (.12, .22, .27, .26)[i], (.27, .18, .05, -.08)[i])) * k; e = V((0, -.02, .06)) * k
        strand(bone, B.c(*(q + e)), B.c(*(q - e)), .055 * k, B.way(0, 1, .4), 1, .2, .5, .4, 6, 4)


def thews(m, hip, k, ankle, r, s, calf=None, shin=False):
    """The muscles of a leg on side s: two before the thigh and one behind it, and a calf that ends
    in one thick sinew. calf is what that is of. shin: has one
    of chrome instead."""
    hip, k, ankle = V(hip), V(k), V(ankle)
    u, w = (k - hip).normalized(), (ankle - k).normalized()
    ahead, back = across(u, (0, -1, .2)), across(w, (0, 1, .1))
    x = u.cross(ahead); x = x if x.x * s > 0 else -x
    rod(cleft, hip, k, r * .75, r * .50, n=5)
    for o, far, thick, at in ((ahead + x * 1.3, .94, .80, .48), (ahead - x * 1.2, .98, .72, .66), (-ahead, .95, .85, .42)):
        o = o.normalized()
        strand(m, hip + o * r * .30, hip.lerp(k, far) + o * r * .28, r * thick, o, .85, .35, at, .3)
    if shin:
        return
    rod(cleft, k, ankle, r * .50, r * .36, n=5)
    y = w.cross(back)
    for t in (-1, 1):
        strand(calf or m, k + (back * .3 + y * t * .35) * r, k.lerp(ankle, .72) + back * r * .25, r * .60, back + y * t * .8, .9, .35, .34, .2, 6)
    rod(sinew, k.lerp(ankle, .60) + back * r * .42, ankle + back * r * .35, r * .17, r * .20, n=5)


def bead(m, p, r, n=6):
    """A small ball, for a third of the triangles."""
    p = V(p); v = [p + V((0, 0, r))]
    for z, k in ((.5, .87), (-.5, .87)):
        v += [p + V((math.cos(i * TAU / n) * k, math.sin(i * TAU / n) * k, z)) * r for i in range(n)]
    v.append(p - V((0, 0, r)))
    f = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + i, 1 + n + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n) for i in range(n)] + [(1 + n + i, 1 + 2 * n, 1 + n + (i + 1) % n) for i in range(n)]
    return mesh("bead", v, f, m, smooth=True)


def ring(m, o, x, y, r, thick, n=12, k=5):
    """A closed ring around o, in the plane of x and y."""
    z = x.cross(y); v = []
    for i in range(n):
        d = x * math.cos(i * TAU / n) + y * math.sin(i * TAU / n)
        v += [o + d * (r + thick * math.cos(j * TAU / k)) + z * thick * math.sin(j * TAU / k) for j in range(k)]
    f = [(i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)]
    return mesh("ring", v, f, m, smooth=True)


def maw(c, out, r, teeth=9, wide=1.0, m=bone, inner=goo, up=(0, 0, 1)):
    """The mark of their god: a round mouth. wide goes from 0, as good as closed, to 1.2."""
    o, x, y, z, _ = frame(c, out, up)
    ring(gum, o, x, y, r, r * .24)
    rod(hole, o - z * r * .25, o + z * r * .02, r * .95, n=10); rod(inner, o + z * r * .02, o + z * r * .05, r * .42, n=8)
    for i in range(teeth):
        a = i * TAU / teeth
        d = x * math.cos(a) + y * math.sin(a)
        spike(m, o + d * r * 1.02 + z * r * .12, o + d * r * (.98 - .52 * wide) + z * r * .34, r * .15)


def eyes(spots, r, m=eye):
    for q in spots:
        ball(m, *q, r, seg=6)


def finger(m, root, way, down, size, thick, curl=.5, tip=bone):
    """Two bones and a claw, bent at every joint."""
    way, down = V(way).normalized(), V(down).normalized()
    a = V(root)
    k = a + (way + down * curl * .25).normalized() * size * .48
    q = k + (way + down * curl * 1.2).normalized() * size * .36
    tube(m, [a, k, q], [thick * 1.15, thick * 1.32, thick * 1.12], 7)
    spike(tip, q, q + (way * .4 + down * curl * 1.5).normalized() * size * .40, thick * .8)


def arm(m, sh, wrist, l1, l2, way, r, fore=None, cap=None, steel=True):
    """An arm from its shoulder to a wrist, with an elbow towards way. fore and cap are what the
    forearm and the shoulder are of. Returns the elbow, the way of the forearm and the elbow's axis."""
    sh, wrist = V(sh), V(wrist)
    e = bend(sh, wrist, l1, l2, way)
    u, w = (e - sh).normalized(), (wrist - e).normalized()
    ax = u.cross(w)
    ax = ax.normalized() if ax.length > 1e-3 else V((1, 0, 0))
    ball(cap or m, *(sh + u * r * .25), r * 1.50, lump=.08, seg=13)
    muscle(m, sh + u * r * .6, e - u * r * .35, r * .82, r * 1.18, r * .60); muscle(fore or m, e + w * r * .35, wrist, r * .62, r * 1.12, r * .50, .30)
    if steel:
        hinge(e, ax, r * .60, r * 1.9)
    else:
        ball(m, *e, r * .78, seg=8)
    return e, w, ax


def hand(m, wrist, w, ax, size, n=3, curl=.6, flex=0.0, thumb=True, tip=bone, long=1.0):
    """A palm that hangs from its wrist by flex, with fingers that all have joints."""
    w, ax = V(w).normalized(), V(ax).normalized()
    inn = ax.cross(w).normalized()
    if inn.y > 0:
        inn = -inn
    way = (w + inn * flex).normalized()
    collar(wrist, w, size * .40, size * .20)
    c = V(wrist) + way * size * .50
    ball(m, *c, size * .50, lump=.08, seg=10)
    down = inn if curl >= 0 else -inn
    for i in range(n):
        o = i - (n - 1) / 2
        finger(m, c + ax * o * size * .34 + way * size * .24, way + ax * o * .28, down, size * 1.05 * long, size * .17, abs(curl), tip)
    if thumb:
        finger(m, c + ax * size * .36 - way * size * .05, way * .5 + ax * 1.1, down, size * .80 * long, size * .17, abs(curl), tip)


def hang(p, s, sh, out, fwd, down, much):
    """Where the hand of an arm that swings against its leg is, higher as it comes forward."""
    g = p.c * (1 if s < 0 else -1)
    return V(sh) + V((s * out, -fwd + g * much, -down + abs(p.c) * much * .22 - g * much * .25))


def leg(p, s, hip, x, y, l1, l2, r, m, size=.24, shin=False, high=False, boot=True, raised=0.0, cut=None):
    """Thigh, knee, shin and ankle, down to toes at x and y. The heel rises before the foot leaves
    the ground, and the foot lands on its heel. shin: of chrome, with a piston behind it.
    high: walks on its toes, on one more bone. boot: has feet of chrome. cut: of muscles
    that one can count, with the calf of this. Returns knee and ankle."""
    off = 0 if s < 0 else .5
    back, up = p.foot(off)
    up += raised
    lift, down = 0.0, p.gait[1]
    if p.walk is not None:
        q = (p.walk + off) % 1
        if q < down:
            g = q / down
            lift = -.35 * (1 - ease(g / .2)) if g < .2 else .75 * ease((g - .55) / .45)
        else:
            lift = .75 - 1.10 * ease((q - down) / (1 - down) * 1.1)
    long = size * .62
    tiptoe = long * math.sin(max(0.0, -lift))
    toe = V((s * x, y + back - long * .4, up + .03 + tiptoe))
    if high:
        h = size * 1.25
        ankle = toe + V((0, h * math.sin(.45 - lift * .35), h * math.cos(.45 - lift * .35)))
    else:
        ankle = toe + V((0, long * math.cos(lift), long * math.sin(max(lift, 0)) + .05 - tiptoe))
    k = bend(hip, ankle, l1, l2, (s * .22, -1, .1))
    u, w, ax = (k - V(hip)).normalized(), (ankle - k).normalized(), V((1, 0, 0))
    if cut:
        thews(m, hip, k, ankle, r, s, cut, shin)
    else:
        muscle(m, hip, k - u * r * .2, r * 1.05, r * 1.22, r * .72)
    if shin:
        b = V((0, r * .75, 0))
        rod(chrome, k, ankle, r * .52, r * .34, n=6); piston(k + b * .7 + w * l2 * .12, ankle + b * .35, r * .30)
    elif not cut:
        muscle(m, k, ankle, r * .66, r * .92, r * .46, .32)
    hinge(k, ax, r * .62, r * 1.75)
    if high:
        rod(chrome, ankle, toe, r * .42, r * .34, n=6); hinge(ankle, ax, r * .40, r * 1.2)
    elif boot:
        mid, pitch = (ankle + toe) / 2, math.asin(max(-1, min(1, (ankle.z - .05 - toe.z) / long)))
        box(chrome, mid.x, mid.y, mid.z - .055, size * .62, size * 1.05, .085, 0, (pitch, 0, 0), top=.8); hinge(ankle, ax, r * .50, r * 1.3)
    else:
        muscle(m, ankle + V((0, .02, 0)), toe + V((0, -.02, .02)), r * .55, r * .85, r * .80, .6)
    for i in (-1, 0, 1):
        spike(night if boot else bone, toe + V((i * size * .2, .01, .015)), toe + V((i * size * .28, -size * .42, -.02)), size * .13)
    return k, ankle


# --- what carries those without legs ------------------------------------------------------

LUGS = 6
TREAD = .34                                   # radius of a wheel
ROLL = 2 * TAU / LUGS                         # how far wheels turn in one stride


def wheel(x, y, z, r, wide, turn):
    """A wheel across, with lugs that show how it turns."""
    out = 1 if x > 0 else -1
    rod(night, (x - wide / 2, y, z), (x + wide / 2, y, z), r * .90, n=12); rod(chrome, (x + out * wide * .5, y, z), (x + out * wide * .62, y, z), r * .55, n=9)
    rod(tint, (x + out * wide * .62, y, z), (x + out * wide * .72, y, z), r * .20, n=7)
    for i in range(LUGS):
        t = turn + i * TAU / LUGS
        box(chrome, x, y + math.cos(t) * r * .90, z + math.sin(t) * r * .90 - r * .11, wide * 1.04, r * .22, r * .22, 0, (t, 0, 0))


def wagon(p, length=1.70):
    """A bed of chrome on four wheels. Returns how high it is."""
    b = .012 * p.sway(0, 3)
    turn = (p.walk or 0) * ROLL
    for s in (-1, 1):
        for y in (-length * .31, length * .31):
            wheel(s * .70, y, TREAD, TREAD, .26, turn); piston((s * .52, y * .55, .60 + b), (s * .56, y, TREAD + .04), .05)
        greeble((s * .44, 0, .50 + b), (s, 0, .15), length, .17, .06, 50 + s, 9, tinted=False)
    box(night, 0, 0, .46 + b, .80, length * .94, .14, 0)
    greeble((0, -length * .47, .49 + b), (0, -1, .15), 1.10, .26, .06, 53, 9)
    maw((0, -length * .47 - .09, .49 + b), (0, -1, .15), .10, 8)
    for s in (-1, 1):
        ball(eye, s * .40, -length * .52, .50 + b, .045, seg=7)
        slop((s * .30, length * .47, .50 + b), (s * .54, length * .18, .62 + b), .04, .08, False)
    return .60 + b
