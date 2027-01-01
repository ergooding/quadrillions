"""A few poses of a unit in twenty seconds, to look at before the slow export. Run it from art/:

    python3 ../.claude/skills/add-unit/quick.py grafted.warden /tmp/warden.glb idle:0 attack:.5 guard:0+1,3b

Each pose is a movement, how far it is in it from 0 to 1, and which grafts it wears. They become
the nodes p00, p01 and on. look.tscn beside this file takes a picture of them. Needs bpy."""
import os
import sys

sys.path.insert(0, ".")
sys.dont_write_bytecode = True
import cult
import kit

which, out, *poses = sys.argv[1:]
os.environ["ONLY"] = which.split(".")[1].split("_")[-1] + " " + os.path.basename(out).removesuffix(".glb")      # no buildings
script, name = which.split(".")


def person(unit, build, gait, act="attack", walk=12, acts=10, stride=None, scale=1.0, idles=0, wall=None, wears=None):
    if unit != name:
        return
    kit.reset(.5, worn=False)
    for i, pose in enumerate(poses):
        moment, _, grafts = pose.partition("+")
        motion, _, at = moment.partition(":")
        at = float(at or 0)
        p = cult.Motion(gait, walk=at) if motion == "walk" else cult.Motion(gait)
        if motion in ("attack", "work", "jab"):
            p.t = p.work = None
            p.act = at
        if motion in ("idle", "guard"):
            p.idle = at
        p.walled = motion in ("guard", "jab")
        kit.RNG.seed(unit)
        with kit.part("p%02d" % i):
            build(p)
        off = {o for graft, made in p.grafts.items() for o in made if graft not in grafts.split(",")}
        kit.PARTS[-1].objects = [o for o in kit.PARTS[-1].objects if o not in off]
        for o in off:
            kit.bpy.data.objects.remove(o)
    kit.SHOWS.update({m.name: tile for m, tile in (wears or {}).items()})
    kit.MODELS = os.path.dirname(os.path.abspath(out))
    kit.export(os.path.basename(out).removesuffix(".glb"), scale)


def creature(unit, build, gait, detail=.5, act="attack"):
    """The same for a local, such as city.city_giant. What falls off as it is hurt stays on."""
    if unit != name:
        return
    import motion
    kit.reset(detail, worn=False)
    for i, pose in enumerate(poses):
        what, _, at = pose.partition(":")
        at = float(at or 0)
        p = motion.Pose(gait, walk=at) if what == "walk" else motion.Pose(gait, hit=motion.cycle(at, motion.BLOW)) if what == "attack" else motion.Pose(gait)
        p.act = at if what == "attack" else None
        p.idle = at if what == "idle" else None
        kit.RNG.seed(unit)
        with kit.part("p%02d" % i):
            build(p)
    kit.MODELS = os.path.dirname(os.path.abspath(out))
    kit.export(os.path.basename(out).removesuffix(".glb"))


# The script takes it from there, in place of the one that makes every pose.
cult.person = person
import motion
motion.creature = creature
exec(compile(open(script + ".py").read(), script + ".py", "exec"), {})   # names of its own, because it may have a "name" too
