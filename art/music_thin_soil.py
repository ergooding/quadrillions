"""Makes "Thin soil", a fast and restless piece for runs, and writes it to resources/music/.

    python3 art/music_thin_soil.py

Picked strings and hand drums, in A minor at 112 beats a minute, counted in three, three and two.
It has the same layers as "Standing watch" (music.py), and "guitar" is what leads while it is calm.
"""
from music_tools import *

BARS = 48
BAR, BEAT = ring(BARS, 4536000)

# A minor, F, D minor, E, and the second time a G and a B flat that doesn't belong. Two bars each.
CHORDS = [(33, [57, 60, 64, 69]), (29, [57, 60, 65, 69]), (38, [57, 62, 65, 69]), (40, [56, 59, 64, 68]),
          (33, [57, 60, 64, 72]), (31, [55, 59, 62, 67]), (34, [58, 62, 65, 70]), (40, [56, 59, 64, 71])]
def chord(bar): return CHORDS[(bar // 2) % 8]

pad, picking, fiddle, bass, hands, riff, drums, iron, tune = (track() for _ in range(9))
for bar in range(0, BARS, 2):
    root, notes = chord(bar)
    pad_chord(pad, [root + 12] + notes[:3], bar * 4, 2 * BAR + 1.0, 110, 620 + 160 * np.sin(bar), .05, .9, 1.0)
    air = filt(rng.standard_normal(int(2 * BAR * R)), 500, 1700)          # wind over dry ground
    put(pad, air * np.sin(np.pi * np.arange(len(air)) / len(air)) ** 2, bar * 4, .035, .6 * np.sin(bar * 1.7))

for bar in range(BARS):                                           # picking that never quite settles
    root, n = chord(bar)
    run = [n[0], n[2], n[3], n[1], n[2], n[3], n[0] + 12, n[2]] if bar % 2 == 0 else [n[0], n[2], n[3], n[1] + 12, n[3], n[2], n[1], n[2]]
    if bar % 16 in (14, 15): run = run[:4] + [None] * 4          # it stops to listen
    for i, m in enumerate(run):
        if m is not None:
            put(picking, filt(pluck(m, .9, .75), 160, 5200), bar * 4 + i / 2 + rng.uniform(0, .02), .3 if i in (0, 3, 6) else .17, -.35 + .1 * (i % 3))
# A bowed tune over it, in long notes.
SONG = [(0, 64, 5), (5.5, 69, 2), (8, 72, 4), (12, 69, 3.5), (16, 74, 3), (19, 72, 1.5), (20.5, 69, 3), (24, 68, 4), (28, 71, 3.5),
        (32, 72, 4.5), (37, 69, 2.5), (40, 67, 3), (43, 71, 2), (45, 74, 2.5), (48, 74, 3), (51, 70, 4.5), (56, 71, 3), (59, 68, 4)]
LOW = [(0, 57, 7), (8, 60, 7), (16, 62, 4), (20, 65, 3.5), (24, 64, 7), (32, 60, 7), (40, 59, 7), (48, 58, 4), (52, 62, 3.5), (56, 56, 7)]
for start, notes, g in ((0, LOW, .2), (64, SONG, .24), (128, LOW, .2)):
    for beat, m, l in notes:
        put(fiddle, bow(m, l * BEAT + .3, .35, .5), start + beat, g, .35)

boom, slap, tick = skin(41, .2, .15), skin(53, .09, .6), skin(65, .05, .8)
piston, gears, slam, spear = (game(n) for n in ("piston_1", "gears_1", "slam_1", "spear_2"))
for bar in range(BARS):                                           # hands on skin, from the watch on
    root = chord(bar)[0]
    for b, d, g in ((0, 0, .8), (1.5, 0, .7), (3, 12, .6), (3.5, 7, .45)):
        put(bass, filt(np.tanh(pluck(root + d, .7, .35) * 1.8 + .7 * np.sin(2 * np.pi * hz(root + d) * T(.7)) * np.exp(-T(.7) / .3)), 38, 1300), bar * 4 + b, .46 * g)
    for b, s, g in ((0, boom, .5), (1, tick, .16), (1.5, boom, .36), (2.5, slap, .24), (3, slap, .32), (3.5, tick, .18)):
        put(hands, s, bar * 4 + b + rng.uniform(0, .015), g, .3 * np.sin(b * 5))
    for i in range(8): put(hands, shaker(.05 if i % 2 else .03), bar * 4 + i / 2, .1 if i % 2 else .17, .5)
    if bar % 4 == 2: put(hands, gears, bar * 4 - .16 / BEAT, .14, -.6)
    if bar % 8 == 0: put(hands, piston, bar * 4 - .2 / BEAT, .22, .4)

K, S = kick(), snare()
for bar in range(BARS):
    root = chord(bar)[0]
    for b in (0, 1.5, 3) if bar % 2 == 0 else (0, 1.5, 2.5, 3.5): put(drums, K, bar * 4 + b, .55)
    for b in (1, 3): put(drums, S, bar * 4 + b, .28)
    for i in range(16):                                           # many hands, in three, three and two
        put(drums, boom if i in (0, 6, 12) else slap if i in (3, 9, 14) else tick, bar * 4 + i / 4 + rng.uniform(0, .012),
            .36 if i in (0, 6, 12) else .26 if i in (3, 9, 14) else .1, .6 * np.sin(i * 2.1))
    if bar % 4 == 0: put(iron, slam, bar * 4 - .25 / BEAT, .36); put(drums, hat(.5), bar * 4, .28, -.3)
    if bar % 2: put(iron, spear, bar * 4 + 2.5, .14, .5)
    if bar % 8 == 7:
        for i in range(8): put(drums, tom(53 - 2 * i), bar * 4 + 2 + i / 4, .32, .6 - i * .16)
    low = root + 12 if root < 36 else root                        # strings struck fast and muted
    for i in range(8):
        hard = i in (0, 3, 6)
        for pan in (-.75, .75):
            x = sum(pluck(low + k, .34, .55 if hard else .25) for k in (0, 7)) * np.exp(-T(.34) / (.2 if hard else .06))
            put(riff, amp(x, 4.5, 95, 3200), bar * 4 + i / 2 + rng.uniform(0, .012), .17 if hard else .12, pan)
for start in (0, 64, 128):                                        # the bowed tune, picked hard and fast
    for beat, m, l in SONG if start != 64 else [(b, m, l) for b, m, l in SONG if b >= 32]:
        for i in range(max(1, int(l * 2))):
            put(tune, amp(pluck(m, .5, .8), 3, 220, 4600), start + beat + i / 2, .4 if i == 0 else .24, .1)

write_layers("thin_soil", {
    "ground": 1.25 * reverb(pad, 2.8, .35),
    "guitar": 1.35 * (reverb(echo(picking, .75, .35), 2.0, .28) + reverb(fiddle, 3.0, .45)),
    "watch": reverb(bass, .5, .06) + reverb(hands, 1.3, .2),
    "battle": reverb(drums + iron, 1.0, .15) + reverb(riff, .7, .1) + reverb(echo(tune, .75, .3), 1.7, .22)})
