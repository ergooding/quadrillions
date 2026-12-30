"""Lists what somebody wears or holds that doesn't move with the part of the body it is on:

    ONLY="warden" "$BLENDER" --background --factory-startup --python art/slips.py -- grafted

It writes no models. Shapes that keep their places to each other in all poses are one piece. For each
piece of up to 40 shapes it says how far it slips along whatever it touches, and where it is.
Joints, muscles, pistons and sacs that hang slip rightly, and so does a round eye, which looks the
same from all sides. 9.00 means that it found nothing that the piece touches: often a rod, whose
corners are only at its ends. Look for gear in the list: a box, a greeble, a hat, a blade.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import numpy as np
import bpy, kit
from collections import Counter

NEAR, SAME, SLIPS = .07, .015, .05            # touches, is one piece, and is worth a look


def corners(o):
    n = len(o.data.vertices); a = np.empty(n * 3, "f"); o.data.vertices.foreach_get("co", a)
    m = np.array(o.matrix_basis)
    return a.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]


def slip(p, q):
    """The largest change of any distance between two shapes, given as pose, corner, axis."""
    d = np.linalg.norm(p[:, :, None] - q[:, None], axis=3)
    return (d.max(0) - d.min(0)).max()


def few(a, n):
    return a[:, np.linspace(0, a.shape[1] - 1, min(n, a.shape[1])).astype(int)]


def touch(x, y):
    """Whether two shapes are close in every pose that is looked at."""
    x, y = few(x, 60), few(y, 60)
    return all(np.sqrt(((x[t][:, None] - y[t][None]) ** 2).sum(2)).min() < NEAR for t in range(0, len(x), max(1, len(x) // 4)))


def look(name, *_):
    whole = {p.name: list(p.objects) for p in kit.PARTS if p.objects and not p.name.startswith("graft")}
    own = {k: len(v) for k, v in whole.items()}
    for p in kit.PARTS:
        pose = p.name.split("_", 1)[-1]
        if p.name.startswith("graft") and pose in whole: whole[pose] += p.objects
    sign = lambda k: tuple((o.name.split(".")[0], len(o.data.vertices), o.data.materials[0].name) for o in whole[k])
    for motion in ("idle", "walk", "attack", "work", "guard", "jab"):
        poses = [k for k in whole if k.split("_")[0] == motion]
        if len(poses) < 3: continue
        shapes = Counter(map(sign, poses)).most_common(1)[0][0]      # some things only show in a few poses
        poses = [k for k in poses if sign(k) == shapes]; n = len(shapes)
        full = [np.stack([corners(whole[k][i]) for k in poses]) for i in range(n)]
        some = [few(f, 10) for f in full]; low = [f[0].min(0) - NEAR for f in full]; high = [f[0].max(0) for f in full]
        stiff = [i for i in range(n) if slip(some[i], some[i]) < SAME]
        pieces = []
        for i in stiff:
            mine = [p for p in pieces if any(slip(some[i], some[j]) < SAME for j in p)]
            pieces = [p for p in pieces if p not in mine] + [sum(mine, []) + [i]]
        for a in pieces:
            if len(a) > 40: continue
            far = [slip(some[i], some[j]) for b in pieces if b is not a for i in a for j in b
                   if (low[i] < high[j]).all() and (low[j] < high[i]).all() and touch(full[i], full[j])]
            if min(far, default=9) > SLIPS:
                print("SLIP %s %s %.2f %s at %s%s" % (name, motion, min(far, default=9), "+".join(sorted({shapes[i][0] + ":" + shapes[i][2] for i in a})[:7]), full[a[0]][0].mean(0).round(2), ", an upgrade" if max(a) >= own[poses[0]] else ""))
    print("LOOKED", name)


kit.export = look
script = sys.argv[-1]
os.chdir(os.path.dirname(os.path.abspath(__file__)))
exec(compile(open(script + ".py", encoding="utf-8").read(), script + ".py", "exec"))
