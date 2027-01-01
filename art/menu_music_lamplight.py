"""Makes "Lamplight", a warm piece for the menu, and writes it to resources/music/.

    python3 art/menu_music_lamplight.py

A picked guitar, a small organ and a cello, in F at 80 beats a minute: the one room of the
settlement that is heated.
"""
from music_tools import *

BARS = 28
BAR, BEAT = ring(BARS, 3704400)

F, AM, BB, C, DM, GM = ((41, [57, 60, 65, 69]), (45, [57, 60, 64, 69]), (34, [58, 62, 65, 70]),
                        (36, [55, 60, 64, 67]), (38, [57, 62, 65, 69]), (43, [55, 58, 62, 67]))
VERSE, BRIDGE = [F, AM, BB, C], [DM, BB, GM, C]
CHORDS = VERSE + VERSE + BRIDGE + VERSE + [DM, AM, BB, F] + [GM, BB, C, C] + [F, DM, BB, C]

room, bass, picking, cello, top, far = (track() for _ in range(6))
for bar, (root, n) in enumerate(CHORDS):
    for m in n[:3]:
        put(room, organ(m, BAR + .9), bar * 4, .11, .4 * np.sin(m))
    for b, d, l in ((0, 0, 2.4), (2.5, 7, 1.3)):
        x = pluck(root + d, l * BEAT, .3) * .6 + np.sin(2 * np.pi * hz(root + d) * T(l * BEAT)) * np.exp(-T(l * BEAT) / .9)
        put(bass, filt(x * swell(l * BEAT, .01, .2), 35, 900), bar * 4 + b, .24)
    run = [n[0], n[2], n[1], n[3], n[2], n[1], n[3], n[2]] if bar % 2 == 0 else [n[0], n[1], n[2], n[3], n[1], n[3], n[2], n[1]]
    for i, m in enumerate(run):
        put(picking, filt(pluck(m, 1.5, .42), 100, 3000), bar * 4 + i / 2 + rng.uniform(0, .03), .3 if i == 0 else .19 if i % 2 == 0 else .14, -.3 + .15 * np.sin(i))

# The cello sings from the second verse on, and the last bars lead back to the start.
SONG = [(16, 60, 3), (19, 62, 1), (20, 64, 3.5), (24, 62, 2), (26, 65, 2), (28, 64, 3.5),
        (32, 65, 3), (35, 64, 1), (36, 62, 3.5), (40, 58, 2), (42, 62, 2), (44, 60, 3.5),
        (64, 69, 3), (67, 65, 1), (68, 64, 3.5), (72, 62, 2), (74, 65, 2), (76, 65, 3.5),
        (80, 67, 3), (83, 65, 1), (84, 62, 3.5), (88, 64, 2), (90, 62, 2), (92, 60, 3.5), (96, 57, 4), (100, 62, 3.5), (104, 58, 3.5), (108, 60, 3.5)]
for beat, m, l in SONG:
    put(cello, bow(m, l * BEAT + .35, .22, .45), beat, .25, .2)
for beat, m in ((0, 72), (3, 69), (4, 72), (6.5, 76), (8, 74), (11, 70), (12, 72), (14, 67),
                (48, 77), (50, 76), (51.5, 72), (52, 76), (54, 72), (56, 74), (58, 77), (59.5, 74), (60, 76), (62, 79),
                (97, 77), (101, 74), (105, 70), (109, 72)):
    put(top, filt(pluck(m, 2.2, .5), 200, 3600), beat, .24, .4); put(top, bell(m, 2.0, .2), beat, .06, .4)

fire = np.zeros(track().shape[0])                                 # the stove
for at in rng.integers(0, len(fire) - 400, 260):
    fire[at:at + 300] += filt(rng.standard_normal(300), 900, 5000) * np.exp(-np.arange(300) / 50) * rng.uniform(.02, .1)
far += fire[:, None] * .6
put(far, filt(game("piston_2"), 60, 700), 47, .07, -.6)

mix = (reverb(room, 2.4, .3) + reverb(bass, .5, .05) + reverb(picking, 1.8, .25) + reverb(cello, 2.8, .38)
       + reverb(echo(top, .75, .3), 2.6, .35) + reverb(far, 1.2, .2))
write("lamplight", mix * .72 / np.percentile(abs(mix), 99.95))
