"""Paints the game's textures: python3 art/textures.py. Needs only numpy and Pillow.

`skins.png` is for models, one tile per kind of surface, in the order of SKINS. A tile covers
two cells. It doesn't hold the color of a surface but what to multiply it with: 128 leaves it as it
is. So one tile serves every color, and from far away, where it blurs, nothing changes. Alpha is
light of its own. `ground.png` is the same for the ground, where a tile covers 16 cells.

Everything is painted in few tones with hard edges, and wraps around at all sides.
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "textures")
SKINS = ["hull", "machine", "plate", "paint", "chrome", "metal", "bone", "flesh",
         "skin", "hide", "slime", "hose", "cloth", "stone", "wood", "rust",
         "leaf", "brick", "masonry", "roof", "iron", "fabric", "planks"]
STRENGTH = 1.7          # how much stronger than painted here everything shows
GROUNDS = ["grass", "dry", "soil", "cliff"]


class Tile:
    """A square to paint on. tone is how light it is, tint its color and light its own light."""

    def __init__(self, seed, size=128):
        self.r, self.s = np.random.default_rng(seed), size
        self.tone = np.ones((size, size))
        self.tint = np.ones((size, size, 3))
        self.light = np.zeros((size, size))
        self.y, self.x = np.mgrid[0:size, 0:size]

    def noise(self, fx, fy=None, octaves=1):
        """From 0 to 1, with fx by fy bumps across the tile."""
        total, weight = np.zeros((self.s, self.s)), 0.0
        fy = fx if fy is None else fy
        for o in range(octaves):
            nx, ny, w = fx << o, fy << o, .5 ** o
            grid = self.r.random((ny, nx))
            gx, gy = (self.x + .5) * nx / self.s, (self.y + .5) * ny / self.s
            ix, iy = gx.astype(int), gy.astype(int)
            tx, ty = gx - ix, gy - iy
            tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
            at = lambda a, b: grid[(iy + b) % ny, (ix + a) % nx]
            total += w * ((at(0, 0) * (1 - tx) + at(1, 0) * tx) * (1 - ty) + (at(0, 1) * (1 - tx) + at(1, 1) * tx) * ty)
            weight += w
        return total / weight

    def cells(self, nx, ny=None, loose=.8, warp=0.0):
        """Patches around scattered spots: how far each pixel is from its edge, and a number per
        patch, and how far from its spot, the last two as x and y in pixels."""
        ny = nx if ny is None else ny
        px = self.x + warp * (self.noise(8) - .5) * 2
        py = self.y + warp * (self.noise(8) - .5) * 2
        near, second = np.full(self.x.shape, 1e9), np.full(self.x.shape, 1e9)
        which, dx, dy = (np.zeros(self.x.shape) for _ in range(3))
        for j in range(ny):
            for i in range(nx):
                cx = (i + .5 + (j % 2) * .5 + (self.r.random() - .5) * loose) * self.s / nx
                cy = (j + .5 + (self.r.random() - .5) * loose) * self.s / ny
                ax = (px - cx + self.s / 2) % self.s - self.s / 2
                ay = (py - cy + self.s / 2) % self.s - self.s / 2
                d = np.hypot(ax, ay)
                closer = d < near
                second = np.where(closer, near, np.minimum(second, d))
                near = np.where(closer, d, near)
                n = self.r.random()
                which, dx, dy = np.where(closer, n, which), np.where(closer, ax, dx), np.where(closer, ay, dy)
        return second - near, which, near, dx, dy

    def rect(self, x, y, w, h, tone=None, times=None, light=None):
        yy, xx = np.arange(y, y + h) % self.s, np.arange(x, x + w) % self.s
        at = np.ix_(yy, xx)
        if tone is not None:
            self.tone[at] = tone
        if times is not None:
            self.tone[at] *= times
        if light is not None:
            self.tint[at], self.light[at] = light, 1.0

    def dye(self, where, color):
        self.tint[where] = self.tint[where] * color

    def save_in(self, sheet, i):
        # The average stays as it was without the texture.
        lit = self.light > 0
        rgb = self.tone[..., None] * self.tint
        rgb = np.maximum(1 + STRENGTH * (rgb - 1), .08)
        rgb[~lit] /= rgb[~lit].mean() / .97
        rgb[lit] = self.tint[lit]
        s = self.s
        sheet[i * s:(i + 1) * s, :, :3] = np.clip(rgb * np.where(lit, 255, 128)[..., None] + .5, 0, 255)
        sheet[i * s:(i + 1) * s, :, 3] = np.clip(self.light * 255, 0, 255)


def steps(v, n):
    return np.floor(np.clip(v, 0, .9999) * n) / max(n - 1, 1)


def split(r, x, y, w, h, least, out):
    """Cut a rectangle into panels at least so large."""
    can_x, can_y = w >= 2 * least, h >= 2 * least
    if not (can_x or can_y) or (max(w, h) < 3 * least and r.random() < .35):
        out.append((x, y, w, h))
        return
    if can_x and (w >= h or not can_y):
        a = int(r.integers(least, w - least + 1)) // 4 * 4
        a = max(a, least)
        split(r, x, y, a, h, least, out); split(r, x + a, y, w - a, h, least, out)
    else:
        a = max(int(r.integers(least, h - least + 1)) // 4 * 4, least)
        split(r, x, y, w, a, least, out); split(r, x, y + a, w, h - a, least, out)


def panels(t, least, spread=.16, seam=.38, shine=1.32, busy=.6):
    """Plates that are bolted side by side, with vents, hatches and rivets."""
    found = []
    ox, oy = t.r.integers(0, t.s, 2)
    split(t.r, 0, 0, t.s, t.s, least, found)
    for x, y, w, h in found:
        x, y = x + ox, y + oy
        base = 1 + (t.r.random() - .5) * 2 * spread
        t.rect(x, y, w, h, base)
        t.rect(x, y, w, 1, base * shine); t.rect(x, y, 1, h, base * (1 + shine) / 2)
        t.rect(x, y + h - 2, w, 1, base * .78)
        t.rect(x, y + h - 1, w, 1, seam); t.rect(x + w - 1, y, 1, h, seam)
        kind = t.r.random()
        if w >= 14 and h >= 12 and kind < busy * .45:            # a vent
            a, b = max(3, w // 5), max(3, h // 4)
            for k in range(b, h - b, 4):
                t.rect(x + a, y + k, w - 2 * a, 2, seam * .9); t.rect(x + a, y + k + 2, w - 2 * a, 1, base * shine)
        elif w >= 16 and h >= 16 and kind < busy * .8:           # a hatch
            a = 4
            t.rect(x + a, y + a, w - 2 * a - 1, h - 2 * a - 1, base * .86)
            t.rect(x + a, y + a, w - 2 * a - 1, 1, seam); t.rect(x + a, y + a, 1, h - 2 * a - 1, seam)
            t.rect(x + a, y + h - a - 2, w - 2 * a - 1, 1, base * shine); t.rect(x + w - a - 2, y + a, 1, h - 2 * a - 1, base * shine)
            t.rect(x + w - a - 6, y + h // 2 - 2, 2, 4, seam)
        elif w >= 12 and kind < busy:                             # a stamped mark
            t.rect(x + 4, y + h // 2 - 1, w // 3, 2, base * 1.4); t.rect(x + 4 + w // 3 + 1, y + h // 2 - 1, 2, 2, base * 1.4)
        if w >= 10 and h >= 10:
            for a, b in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
                t.rect(x + a, y + b, 1, 1, base * 1.5); t.rect(x + a + 1, y + b + 1, 1, 1, seam)


def grime(t, much=.5, color=(.93, .86, .76)):
    """Dirt that has run down, and settled in patches."""
    runs = steps(t.noise(48, 5), 4) * steps(t.noise(6, 4), 3)
    t.tone *= 1 - .34 * much * runs
    t.dye(runs > .45, color)
    t.tone *= 1 - .20 * much * (t.noise(7, octaves=3) > .60)


def chips(t, tone, share=.08, fine=20):
    where = t.noise(fine, octaves=2) * .7 + t.noise(5) * .3 > np.quantile(t.noise(fine, octaves=2), 1 - share)
    edge = where & ~np.roll(where, 1, 0)
    t.tone[where] = tone
    t.tone[edge] = tone * .6


# --- what models are made of ------------------------------------------------------------------

def hull(t):
    panels(t, 16); grime(t, .8)


def machine(t):
    """Under the plates: ribs, pipes and boxes."""
    panels(t, 12, .24, .30, 1.6, .3)
    for _ in range(7):
        x, y, w = int(t.r.integers(0, 32)) * 4, int(t.r.integers(0, 32)) * 4, int(t.r.integers(5, 14)) * 4
        for k, tone in enumerate((.3, 1.0, 1.75, 1.25, .8, .3)):
            t.rect(x, y + k, w, 1, tone)
        for k in range(0, w, 12):
            t.rect(x + k, y, 3, 6, .62); t.rect(x + k, y + 1, 3, 1, 1.6)
    grime(t, .9, (.96, .82, .66))


def plate(t):
    panels(t, 28, .07, .45, 1.12, .55); chips(t, .52, .035, 24); grime(t, .7, (.95, .87, .74))


def paint(t):
    """Paint on steel, which has come off here and there."""
    panels(t, 32, .06, .55, 1.18, .25)
    chips(t, .42, .06, 18)
    scratched = (t.noise(10, 64) > .80) & (t.noise(5) > .5)
    t.tone[scratched] *= 1.28
    grime(t, .5, (.92, .84, .8))


def chrome(t):
    """Angular circuits. Slime pulses in some of the lines."""
    s = t.s
    t.tone[:] = .80 + .14 * steps(t.noise(6, octaves=2), 3)
    ways = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    taken = np.zeros((s, s), bool)
    for line in range(150):
        x, y = (int(v) * 4 for v in t.r.integers(0, s // 4, 2))
        d = int(t.r.integers(0, 4)) * 2
        lit, path = line % 10 == 0, []
        for _ in range(int(t.r.integers(2, 6))):
            for _ in range(int(t.r.integers(2, 6)) * 4):
                path.append((x % s, y % s))
                x, y = x + ways[d][0], y + ways[d][1]
            d = (d + int(t.r.choice([-1, 1]))) % 8
        if sum(taken[b, a] for a, b in path) > len(path) * .12:
            continue
        for a, b in path:
            t.tone[b, a] = 1.75
            t.tone[(b + 1) % s, a] = .40 if not taken[(b + 1) % s, a] else t.tone[(b + 1) % s, a]
            if lit:
                t.tint[b, a], t.light[b, a] = (.35, 1.0, .12), 1.0
            for k in (-2, -1, 0, 1, 2):
                taken[(b + k) % s, (a + k) % s] = taken[(b + k) % s, a] = taken[b, (a + k) % s] = True
        for a, b in (path[0], path[-1]):
            t.rect(a - 1, b - 1, 3, 3, 2.0); t.rect(a, b, 1, 1, .3)
    for _ in range(11):                                           # chips with their legs
        x, y = (int(v) * 4 for v in t.r.integers(0, s // 4, 2))
        w, h = (int(v) * 4 for v in t.r.integers(3, 7, 2))
        t.light[np.ix_(np.arange(y - 2, y + h + 2) % s, np.arange(x - 2, x + w + 2) % s)] = 0
        t.tint[np.ix_(np.arange(y - 2, y + h + 2) % s, np.arange(x - 2, x + w + 2) % s)] = 1
        for k in range(0, w, 3):
            t.rect(x + k, y - 2, 1, h + 4, 1.9)
        t.rect(x, y, w, h, .34); t.rect(x, y, w, 1, 1.1); t.rect(x, y, 1, h, .8); t.rect(x + 3, y + h - 5, 2, 2, 1.5)


def metal(t):
    """Polished: it mirrors a bright sky above a dark ground, in bands."""
    band = (t.y / t.s * 4 + .10 * np.sin(t.x / t.s * 2 * np.pi * 2)) % 1
    t.tone = np.select([band < .12, band < .40, band < .50, band < .60], [1.45, 1.12, .92, .55], .84)
    t.tone *= .93 + .14 * steps(t.noise(4, 64), 3)
    chips(t, .55, .02, 26)


def bone(t):
    grain = t.noise(26, 3, 2)
    t.tone = .84 + .30 * steps(grain * .8 + t.noise(4) * .3 - .05, 4)
    edge, *_ = t.cells(5, 3, .9, 7)
    crack = edge < .9
    t.tone[crack] = .42; t.tone[np.roll(crack, 1, 1) & ~crack] = 1.28
    _, n, near, *_ = t.cells(11, 9, .9)
    pore = (near < 1.6 + n) & (n > .55)
    t.tone[pore] = .40; t.tone[np.roll(pore, 1, 0) & ~pore] = 1.22
    t.dye(t.noise(5, octaves=2) > .58, (.97, .86, .68)); t.dye(crack | pore, (1.0, .72, .55))


def veins(t, count, wide, color, tone):
    """Branching lines that wander across the tile."""
    s, field = t.s, t.noise(5, octaves=2)
    drawn = np.zeros((s, s), bool)
    todo = [(t.r.random() * s, t.r.random() * s, t.r.random() * 6.28, int(t.r.integers(50, 110)), wide) for _ in range(count)]
    while todo:
        x, y, a, left, w = todo.pop()
        for k in range(left):
            a += (field[int(y) % s, int(x) % s] - .5) * .55 + (t.r.random() - .5) * .35
            x, y = x + np.cos(a), y + np.sin(a)
            for i in range(w):
                drawn[int(y) % s, int(x + i) % s] = True
                if i:
                    drawn[int(y + 1) % s, int(x) % s] = True
            if t.r.random() < .035 and w > 1:
                todo.append((x, y, a + t.r.choice([-1, 1]) * .9, left // 2, w - 1))
    lit = np.roll(drawn, -1, 0) & ~drawn
    t.tone[drawn], t.tint[drawn] = tone, color
    t.tone[lit] *= 1.30


def flesh(t):
    """Raw muscle: strands along a limb, white sinew between them, and veins on top."""
    bend = (t.noise(3, 3) - .5) * 26 + (t.noise(9, 5) - .5) * 6
    strand = (t.x + bend) / 9.142857                              # 14 strands around
    part, n = strand % 1, np.floor(strand).astype(int) % 14
    tones = t.r.random(14)[n]
    t.tone = .76 + .34 * tones
    t.tone = np.where(part < .16, .40, np.where(part < .34, t.tone * .82, np.where((part > .52) & (part < .70), t.tone * 1.38, t.tone)))
    fibre = t.noise(64, 10)
    t.tone *= .90 + .20 * steps(fibre, 3)
    sinew = (tones > .80) & (part > .2) & (t.noise(4, 5) > .46)
    t.tone[sinew], t.tint[sinew] = 1.75, (1.0, 1.75, 1.55)
    t.dye(t.noise(5, octaves=2) > .62, (.82, .60, 1.35))
    veins(t, 13, 2, (.42, .35, 1.4), .45)


def skin(t):
    """Stretched thin over something that wants out: folds, veins, sores."""
    t.tone = .88 + .22 * steps(t.noise(6, octaves=3) * 1.3 - .15, 4)
    t.dye(t.noise(6, octaves=2) > .60, (1.12, .82, .82)); t.dye(t.noise(5, octaves=2) > .64, (.80, .78, 1.16))
    fold = np.abs(t.noise(5, 11, 2) - .5) < .014
    t.tone[fold] = .50; t.tone[np.roll(fold, 1, 0) & ~fold] *= 1.22
    veins(t, 14, 2, (.68, .46, 1.05), .50)
    _, n, near, dx, dy = t.cells(8, 8, .8)
    r = 1.8 + 2.4 * n
    sore = (n > .70) & (near < r)
    ring = (n > .70) & (near < r + 1.4) & ~sore
    t.tone[ring], t.tint[ring] = .55, (1.15, .55, .55)
    t.tone[sore], t.tint[sore] = 1.45, (1.10, 1.12, .62)
    t.tone[(n > .70) & (near < 1.6) & (dx < 0) & (dy < 0)] = 1.95


def hide(t):
    """Thick and wrinkled, and stitched where it had to be opened."""
    edge, n, near, dx, dy = t.cells(13, 11, .85, 3)
    t.tone = .84 + .24 * steps(n, 4)
    t.tone[(dy < -near * .4) & (edge > 2.2)] *= 1.18
    t.tone[edge < 1.3] = .52
    t.tone *= .92 + .16 * steps(t.noise(5, octaves=2), 3)
    veins(t, 8, 2, (.95, .55, 1.15), .42)
    for y0, x0, long in ((30, 10, 44), (92, 70, 40)):
        for k in range(long):
            y = int(y0 + 3 * np.sin(k * .16))
            t.rect(x0 + k, y, 1, 1, .30)
            if k % 6 == 2:
                t.rect(x0 + k, y - 3, 1, 7, 1.75)


def slime(t):
    t.tone = .86 + .26 * steps(t.noise(5, octaves=2) * 1.4 - .2, 4)
    for grid, low in ((6, .45), (12, .6)):
        _, n, near, dx, dy = t.cells(grid, grid, .8)
        r = 128 / grid * (.16 + .22 * n)
        has = n > low
        t.tone[has & (near < r)] = 1.18
        t.tone[has & (np.abs(near - r) < .8)] = .55
        t.tone[has & (near < r * .75) & (dx < -r * .1) & (dy < -r * .1)] = 1.8


def hose(t):
    """Ribbed. Rings run around, eight pixels apart."""
    p = t.y % 8
    t.tone = np.select([p == 0, p == 1, p == 2, p < 5], [.42, 1.55, 1.30, 1.05], .78)
    t.tone *= .92 + .16 * steps(t.noise(9, 6, 2), 3)
    wet = t.noise(12, 12) > .74
    t.tone[wet & (p == 2)] = 2.0


def cloth(t):
    weave = (t.x // 2 + t.y // 2) % 2
    t.tone = .95 + .10 * weave
    t.tone *= .88 + .24 * steps(t.noise(7, 4, 2) * 1.2 - .1, 3)
    for y in (22, 86):                                            # hems with their stitches
        t.rect(0, y, t.s, 1, .55); t.rect(0, y + 1, t.s, 1, 1.18)
        for x in range(0, t.s, 5):
            t.rect(x, y + 4, 3, 1, 1.45)
    for x, y, w, h in ((14, 44, 20, 17), (84, 104, 16, 14)):      # patches
        t.rect(x, y, w, h, times=.80)
        for k in range(0, w, 4):
            t.rect(x + k, y - 1, 1, 3, 1.6); t.rect(x + k, y + h - 1, 1, 3, 1.6)
        for k in range(0, h, 4):
            t.rect(x - 1, y + k, 3, 1, 1.6); t.rect(x + w - 1, y + k, 3, 1, 1.6)
    grime(t, .45)


def stone(t):
    """Broken faces, with cracks and some moss."""
    edge, n, near, dx, dy = t.cells(5, 5, .95, 9)
    t.tone = .86 + .24 * steps(n, 4)
    t.tone[(edge < 3.2) & (dy > 0)] *= 1.16
    crack = edge < 1.0
    t.tone *= .90 + .20 * steps(t.noise(16, octaves=2), 4)
    t.tone[crack] = .45; t.tone[np.roll(crack, 1, 0) & ~crack] = 1.38
    _, n, near, *_ = t.cells(12, 12, .9)
    pit = (n > .72) & (near < 1.7)
    t.tone[pit] = .58
    moss = t.noise(6, octaves=3) > .66
    t.dye(moss, (.84, .96, .72)); t.tone[moss & (t.noise(40) > .55)] *= 1.22


def wood(t):
    bend = (t.noise(3, 4) - .5) * 12
    p = (t.x + bend) % 16
    t.tone = .86 + .28 * steps(t.noise(40, 5), 4)
    t.tone[p < 1.4] = .42; t.tone[(p >= 1.4) & (p < 3)] *= 1.28
    _, n, near, *_ = t.cells(4, 4, .8)
    knot = (n > .6) & (near < 6)
    t.tone[knot] = np.where(near[knot].astype(int) % 2 == 0, .58, 1.12)


def rust(t):
    v = t.noise(6, octaves=4)
    t.tone = .74 + .46 * steps(v * 1.5 - .25, 5)
    t.dye(v > .56, (1.22, 1.0, .72)); t.dye(v < .42, (.86, .82, .95))
    t.tone[t.noise(36, octaves=1) > .84] *= .55


# What grows, and what the natives make. They take care of their things: no dirt, cracks or patches.

def leaf(t):
    """Needles in tufts that hang over each other."""
    edge, n, near, dx, dy = t.cells(11, 14, .7, 3)
    t.tone = .88 + .20 * steps(n, 4)
    rib = np.abs(np.abs(dx) + dy * .8) % 4 < 1.3
    t.tone[rib] *= 1.26
    t.tone[(dy > 2) & (edge < 2.4)] = .62


def courses(t, w, h, joint, spread, round_=False):
    """Rows of blocks, every second one moved by half a block."""
    row = t.y // h
    x = (t.x + (row % 2) * w // 2) % t.s
    n = t.r.random((t.s // h, t.s // w))[row, x // w]
    px, py = x % w, t.y % h
    t.tone = 1 + spread * (steps(n, 5) - .5)
    t.tone[py == 0] *= 1.16
    t.tone[py == h - 2] *= .90
    t.tone[(py == h - 1) | (px == w - 1)] = joint
    if round_:                                                    # the lower corners of a shingle
        t.tone[(py >= h - 3) & ((px < 2) | (px > w - 4))] = joint


def brick(t):
    courses(t, 16, 8, 1.34, .26)


def masonry(t):
    courses(t, 32, 16, .70, .16)
    t.tone *= .97 + .06 * steps(t.noise(32), 3)


def roof(t):
    courses(t, 8, 8, .62, .24, True)


def iron(t):
    """Riveted plates, oiled and clean."""
    courses(t, 32, 32, .62, .10)
    for a, b in ((3, 3), (27, 3), (3, 27), (27, 27), (15, 3), (15, 27)):
        x = (t.x + (t.y // 32 % 2) * 16) % 32
        t.tone[(x == a) & (t.y % 32 == b)] = 1.35; t.tone[(x == a + 1) & (t.y % 32 == b + 1)] = .72


def fabric(t):
    t.tone = .97 + .06 * ((t.x // 2 + t.y // 2) % 2)
    fold = (t.x + (t.noise(3, 2) - .5) * 14) % 32
    t.tone[fold < 3] *= .86; t.tone[(fold >= 3) & (fold < 6)] *= 1.10
    for y in (30, 94):
        t.rect(0, y, t.s, 1, 1.24); t.rect(0, y + 3, t.s, 1, 1.24)


def planks(t):
    courses(t, 64, 16, .60, .20)
    t.tone *= .93 + .14 * steps(t.noise(5, 48), 3)


# --- the ground -------------------------------------------------------------------------------

def tufts(t, count, tall, light, dark):
    """Fans of blades, from the back to the front, each with its own shade below it."""
    s = t.s
    for y in np.sort(t.r.integers(0, s, count)):
        x, h, k = int(t.r.integers(0, s)), int(t.r.integers(*tall)), t.r.random()
        for a in range(-h // 3, h // 3 + 1):
            t.tone[int(y + 1 - abs(a) // 3) % s, (x + a) % s] = dark
        for blade in range(int(t.r.integers(4, 9))):
            lean, long = (t.r.random() - .5) * 1.7, h * (.6 + .4 * t.r.random())
            foot = x + int(t.r.integers(-2, 3))
            for i in range(int(long)):
                q = i / long
                t.tone[int(y - i) % s, int(round(foot + lean * i * q)) % s] = dark + (light - dark) * (.35 + .65 * q) * (.85 + .3 * k)


def grass(t):
    t.tone = .72 + .22 * steps(t.noise(24, octaves=3) * 1.3 - .15, 4)
    tufts(t, 3600, (5, 12), 1.50, .52)
    _, n, near, *_ = t.cells(24, 24, .95)
    flower = (n > .965) & (near < 1.6)
    t.tone[flower], t.tint[flower] = 2.6, (1.0, .85, 1.0)


def dry(t):
    t.tone = .80 + .20 * steps(t.noise(28, octaves=3) * 1.3 - .15, 4)
    tufts(t, 1500, (5, 10), 1.50, .60)
    _, n, near, dx, dy = t.cells(30, 30, .9)
    t.tone[(n > .90) & (near < 2.2)] = 1.5


def soil(t):
    """Trodden and dried out, with cracks, crumbs and pebbles."""
    t.tone = .84 + .28 * steps(t.noise(14, octaves=4) * 1.5 - .25, 5)
    edge, n, *_ = t.cells(20, 20, .95, 12)
    crack = (edge < 1.0) & (t.noise(9, octaves=2) > .46)
    t.tone[crack] = .50; t.tone[np.roll(crack, 1, 0) & ~crack] *= 1.22
    _, n, near, dx, dy = t.cells(26, 26, .95)
    r = 1.4 + 3.0 * ((n * 7.7) % 1)
    bit = (n > .72) & (near < r)
    t.tone[np.roll(bit, 1, 0) & ~bit] = .52
    t.tone[bit] = 1.15; t.tone[bit & (dy < 0)] = 1.55
    t.dye(bit, (.88, .95, 1.12))


def cliff(t):
    """Rock from the side: layers of blocks that have split and slipped, and lie on each other."""
    s, y = t.s, 0
    slip = np.round((t.noise(9, 4, 2) - .5) * 26).astype(int)
    while y < s:
        h = min(int(t.r.integers(12, 40)), s - y)
        h = s - y if s - y - h < 12 else h
        base, x, ends = .74 + .5 * t.r.random(), int(t.r.integers(0, 20)), []
        while not ends or ends[-1] < s - 18:
            ends.append((ends[-1] if ends else 0) + int(t.r.integers(16, 72)))
        ends = [e for e in ends if e < s - 12] + [s]
        a = 0
        for e in ends:
            tone = base * (.88 + .24 * t.r.random())
            t.rect(x + a, y, e - a, h, tone)
            t.rect(x + a, y, e - a, 2, tone * 1.42); t.rect(x + a, y + h - 3, e - a, 2, tone * .74)
            t.rect(x + a, y + h - 1, e - a, 1, .36); t.rect(x + e - 1, y, 1, h, .42); t.rect(x + a, y + 2, 1, h - 4, tone * 1.2)
            a = e
        y += h
    t.tone = t.tone[(t.y + slip) % s, t.x]
    t.tone *= .88 + .24 * steps(t.noise(20, 26, 2), 4)
    t.dye(t.noise(8, 5, 3) > .60, (1.12, .96, .80))


def sheet(names, size, seed, path):
    out = np.zeros((size * len(names), size, 4), np.uint8)
    for i, name in enumerate(names):
        t = Tile(seed + i, size)
        globals()[name](t)
        t.save_in(out, i)
    Image.fromarray(out).save(os.path.join(OUT, path), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet(SKINS, 128, 40, "skins.png")
    sheet(GROUNDS, 512, 90, "ground.png")
