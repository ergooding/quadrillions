"""Makes the music of the menu, "Far from home", and writes it to resources/music/.

    python3 art/menu_music.py

It shares its key, its chords and the shape of its melody with the music of the battle (music.py),
but nothing is urgent: a slide guitar, slow picking under it, and the ship around them.
"""
import numpy as np

from music_tools import *

BARS = 24
# About 66 beats a minute.
BAR, BEAT = ring(BARS, 3840000)

# D minor, B flat, F, C, and then the E flat and the A of the battle.
D, B, F, C, E, A = ((38, [57, 62, 65, 69]), (34, [58, 62, 65, 70]), (41, [57, 60, 65, 69]),
                    (36, [55, 60, 64, 67]), (39, [55, 58, 63, 67]), (33, [57, 61, 64, 67]))
CHORDS = [D, D, B, B, F, C, E, A]

pad, bass, picking, guitar, answer, far = (track() for _ in range(6))
for bar in range(BARS):
    root, notes = CHORDS[bar % 8]
    long = BAR + 1.6
    t = T(long)
    env = np.clip(t / 1.4, 0, 1) * np.clip((long - t) / 1.6, 0, 1)
    for m in [root + 12] + notes:
        for pan in (-.45, .45):
            x = sum(saw(hz(m) * 2 ** (rng.normal(0, 5) / 1200), long, rng.random()) for _ in range(2))
            put(pad, filt(x, 90, 600 + 200 * np.sin(bar)) * env, bar * 4, .045, pan)
    x = np.sin(2 * np.pi * hz(root) * t) + .3 * np.sin(4 * np.pi * hz(root) * t)
    put(bass, x * np.clip(t / .08, 0, 1) * np.exp(-t / 1.9), bar * 4, .2)
    if bar >= 6:                                                  # picking, up and down the chord
        order = [root + 12, notes[1], notes[2], notes[3], notes[2] + (12 if bar % 2 else 0), notes[3], notes[2], notes[1]]
        for i, m in enumerate(order):
            put(picking, filt(pluck(m, 1.6, .5), 100, 3500), bar * 4 + i / 2 + rng.uniform(0, .02),
                (.20 if i % 4 == 0 else .13) * (1 if bar < 22 else .6), .35 * np.sin(i))
    if bar >= 8 and bar < 22:                                     # a slow heart
        put(far, tom(33), bar * 4, .3)
        put(far, tom(33), bar * 4 + 2.5, .17)

# The melody of the battle, with all the time in the world. A second guitar answers.
THEME = [(0, 69, 2.5, 0), (3, 72, 1.5, 2), (5, 70, 1, 0), (6, 69, 2, 0), (8, 67, 2.5, 0), (11, 65, 1, 0), (12, 62, 4, 0),
         (16, 65, 1.5, 0), (18, 69, 2, 0), (20, 67, 1.5, 1), (22, 64, 2, 0), (24, 63, 2, 2), (27, 67, 1, 0), (28, 64, 3.5, 0)]
SECOND = [(1, 74, 2, 0), (3.5, 72, 1, 0), (5, 69, 3, 0), (9, 70, 1.5, 2), (11, 74, 1, 0), (12, 70, 3, 0),
          (16, 72, 2, 0), (18.5, 69, 1.5, 0), (20, 76, 2.5, 0), (23, 72, 1, 0), (24, 75, 2, -1), (26.5, 70, 1.5, 0), (28, 73, 4, 0)]
for start, notes in ((0, THEME), (32, THEME), (64, SECOND)):
    for beat, m, long, bend in notes:
        put(guitar, amp(pluck(m, long * BEAT + 2.0, .55, bend), 1.5), start + beat, .36, -.2)
for beat, m, long in ((39, 57, 2), (47, 62, 1), (55, 64, 1), (62, 61, 2), (70, 57, 2), (78, 65, 2), (87, 60, 1), (93, 57, 3)):
    put(answer, amp(pluck(m, long * BEAT + 1.6, .4), 1.3), beat, .2, .5)

# The ship: air in the pipes, a plate that settles far away, gears behind a wall.
air = filt(rng.standard_normal(track().shape[0]), 180, 700)
swell = 1 + .5 * np.sin(2 * np.pi * 5 * np.arange(len(air)) / len(air))
far += (air * swell * .012)[:, None]
for beat, name, loud, pan in ((14, "piston_1", .10, .7), (37, "gears_2", .07, -.7), (58, "piston_2", .09, -.5), (81, "gears_1", .07, .6)):
    put(far, filt(game(name), 60, 900), beat, loud, pan)

mix = (reverb(pad, 3.6, .4) + reverb(bass, .6, .05) + reverb(picking, 2.4, .35)
       + reverb(echo(guitar, .75, .4), 3.2, .4) + reverb(echo(answer, .5, .4), 3.4, .5) + reverb(far, 4.0, .5))
write("far_from_home", mix * .8 / np.percentile(abs(mix), 99.95))
for part in range(0, BARS, 4):
    print(part, "%.1f dB" % (20 * np.log10(mix[int(part * BAR * R):int((part + 4) * BAR * R)].std() + 1e-9)))
