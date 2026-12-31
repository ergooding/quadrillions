"""What everything that moves is made with: joints, steps and poses.

A creature is a function that builds it in a Pose. Its motions are a mesh per pose, which the
game flips through: "walk_00" and on for one stride, "attack_00" and on from one blow to the
next, and "idle". What an upgrade adds is in meshes of its own, "graft1_walk_00" and on.
"""
from kit import *
import kit
import bpy, contextlib

WALK = 8


def mix(a, b, t):
    return Vector(a).lerp(Vector(b), t)


def bend(a, c, l1, l2, way):
    """The joint between two parts of fixed length that go from a to c, bent towards way."""
    a, c, way = Vector(a), Vector(c), Vector(way)
    d = c - a
    n = max(min(d.length, (l1 + l2) * .999), abs(l1 - l2) * 1.001)
    d.normalize()
    x = (l1 * l1 - l2 * l2 + n * n) / (2 * n)
    side = (way - d * way.dot(d)).normalized()
    return a + d * x + side * math.sqrt(max(0.0, l1 * l1 - x * x))


def step(phase, reach, duty, height):
    """How far back and up a foot is. It is on the ground for the share duty of a stride."""
    p = phase % 1
    if p < duty:
        return -reach + 2 * reach * p / duty, 0.0
    q = (p - duty) / (1 - duty)
    return reach - 2 * reach * ease(q), height * math.sin(math.pi * q)


class Pose:
    """walk: how far through a stride, or None. hit: 1 as a blow lands, below 0 as it is drawn back."""

    def __init__(self, gait, walk=None, hit=0.0):
        self.gait, self.walk, self.hit = gait, walk, hit
        self.grafts = {}                      # name of an upgrade -> what it adds
        self.stands = walk is None
        self.head = None                      # where it is and how it is turned, see person in peoples.py
        self.act = self.idle = None           # how far through a whole blow or work, or a round of idling

    def do(self, rest, act=None, idle=None):
        """What a part does: rest while it walks, else what the moments of its act or idling say.
        See cycle in kit.py."""
        if self.act is not None:
            return cycle(self.act, act) if act else rest
        return cycle(self.idle or 0.0, idle) if idle and self.stands else rest

    @contextlib.contextmanager
    def graft(self, name):
        """What is made inside it only shows once that upgrade was made: "1", "2" and so on."""
        before = set(bpy.data.objects)
        yield
        self.grafts[name] = [o for o in bpy.data.objects if o not in before]

    @contextlib.contextmanager
    def on(self, c, turn):
        """What is made inside it, as if the part of the body at c looked straight ahead, turns with
        that part. For what is worn or carried on it. turn is the rotation of that part."""
        before = set(bpy.data.objects)
        yield
        about = Matrix.Translation(c) @ turn.to_4x4() @ Matrix.Translation(-Vector(c))
        for o in bpy.data.objects:
            if o not in before:
                o.matrix_basis = about @ o.matrix_basis
                if self.head and c is self.head[0]:
                    o["loose"] = 1.0          # the head comes off with all that is on it

    @contextlib.contextmanager
    def breaks(self, share):
        """What is made inside it falls off once that share of the health is lost, from 0 to 1. 1 is
        for what only the dead lose. The game throws it as one piece, or up to three if it has many
        shapes. Below 0 it only shows from then on: what was behind the rest."""
        before = set(bpy.data.objects)
        yield
        for o in bpy.data.objects:
            if o not in before and "loose" not in o:
                o["loose"] = float(share)

    def foot(self, off=0.0):
        return (0.0, 0.0) if self.walk is None else step(self.walk + off, *self.gait)

    def sway(self, off=0.0, times=1):
        """From -1 to 1, as many times per stride."""
        return 0.0 if self.walk is None else math.sin((self.walk + off) * times * math.tau)

    def reach(self, back, rest, forth):
        """Where a limb is that strikes."""
        return mix(rest, forth, self.hit) if self.hit >= 0 else mix(rest, back, -self.hit)

    def aim(self, rest, forth):
        """The same for where something points."""
        return mix(rest, forth, max(0.0, self.hit)).normalized()


# From one blow to the next: it stays where it hit, comes to rest, is drawn back and holds still
BLOW = [(0, 1, "in"), (.08, 1), (.38, 0), (.55, 0), (.72, -1), (.92, -1)]
ACTS, IDLES = 12, 8


def creature(name, build, gait, detail=.5, act="attack"):
    """gait: how far a foot reaches to each side, the share of a stride it is down, and its height.
    act: what it does besides walking, "attack" or "work"."""
    reset(detail, worn=False)
    poses = [("walk_%02d" % i, Pose(gait, walk=i / WALK)) for i in range(WALK)]
    if act:
        for i in range(ACTS):
            poses.append((act + "_%02d" % i, Pose(gait, hit=cycle(i / ACTS, BLOW))))
            poses[-1][1].act = i / ACTS
    for i in range(IDLES):
        poses.append(("idle_%02d" % i if i else "idle", Pose(gait)))
        poses[-1][1].idle = i / IDLES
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
    export(name)
    print("MADE", name, "stride = %.3f" % (2 * gait[0] / gait[1]))


def limb(m, a, c, l1, l2, way, r, end=None, n=7):
    """An arm or leg of two parts, thinner towards its end. Returns its joint."""
    j = bend(a, c, l1, l2, way)
    tube(m, [a, j, c], [r, r * .78, r * .5 if end is None else end], n)
    return j


def spike(m, a, b, r, n=6):
    """A straight horn or claw."""
    a, b = Vector(a), Vector(b)
    cyl(m, *a, r, (b - a).length, .002, n=5, bevel=0, rot=(b - a).to_track_quat("Z", "Y").to_euler(), smooth=True)


def horn(m, pts, r, n=7):
    tube(m, pts, [r * (1 - i / (len(pts) - 1)) + .003 for i in range(len(pts))], n, steps=2)
