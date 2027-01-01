"""Makes "Empty channel", a sparse and lonely piece for the menu, and writes it to resources/music/.

    python3 art/menu_music_empty_channel.py

Glass bells with much air between them, in E minor at 56 beats a minute, and somebody far away who
calls on a channel that nobody listens to.
"""
from music_tools import *

BARS = 20
BAR, BEAT = ring(BARS, 3780000)

# E minor, C, A minor and B, and once an F that doesn't belong. One bar each.
EM, C, AM, B, G, F = ((28, [55, 59, 64, 66]), (36, [55, 59, 64, 67]), (33, [57, 60, 64, 71]),
                      (35, [54, 59, 64, 66]), (31, [55, 59, 62, 69]), (29, [57, 60, 64, 65]))
CHORDS = [EM, EM, C, C, AM, AM, B, B, EM, G, C, AM, F, F, B, B, EM, C, AM, B]

pad, deep, glass, string, far = (track() for _ in range(5))
for bar in range(BARS):
    root, notes = CHORDS[bar]
    pad_chord(pad, notes, bar * 4, BAR + 2.0, 120, 520 + 160 * np.sin(bar * .9), .042, 1.8, 1.9)
    x = np.sin(2 * np.pi * hz(root + 12) * T(BAR + 1)) * swell(BAR + 1, .5, 1.5)
    put(deep, x, bar * 4, .17)

TUNE = [(0, 71, 1), (1.5, 76, .8), (4, 74, .7), (5, 71, .6), (8, 67, 1), (9.5, 71, .7), (11, 74, .7), (16, 76, 1), (17.5, 72, .7),
        (19, 71, .6), (21, 69, .8), (24, 66, 1), (25.5, 71, .7), (28, 75, .9),
        (32, 79, 1), (33.5, 78, .7), (35, 76, .7), (36, 74, .9), (38, 71, .7), (40, 76, 1), (42, 72, .7), (44, 71, .8), (46, 69, .6),
        (48, 72, 1), (50, 77, .8), (52, 76, .9), (54, 72, .6), (56, 71, 1), (58, 66, .7), (60, 75, .8), (62, 71, .6),
        (64, 76, 1), (68, 71, .8), (70, 67, .6), (72, 69, .9), (74, 72, .6), (76, 71, .9)]
for beat, m, g in TUNE:
    put(glass, bell(m, 3.6, .6), beat + rng.uniform(0, .03), .3 * g, .5 * np.sin(beat))
    if g == 1: put(glass, bell(m - 12, 4.2, .3), beat + .02, .17, -.2)
for beat, m, l in ((34, 59, 5), (40, 64, 3), (44, 60, 3.5), (48, 57, 4), (52, 60, 3.5), (56, 59, 4), (60, 54, 4), (66, 55, 5), (72, 57, 3), (76, 59, 3.5)):
    put(string, bow(m, l * BEAT + .8, .9, 1.1), beat, .2, -.35)

for beat, count in ((13, 3), (30, 2), (54.5, 3), (78, 2)):       # the call, always the same two notes
    for i in range(count):
        t = T(.16); x = np.sin(2 * np.pi * hz(83 if i % 2 else 88) * t) * swell(.16, .01, .04)
        put(far, filt(x, 700, 1600), beat + i * .4, .05, .7)
static = filt(rng.standard_normal(track().shape[0]), 900, 2600)
far += (static * np.clip(np.sin(2 * np.pi * 4 * np.arange(len(static)) / len(static)), 0, 1) ** 2 * .006)[:, None]
put(far, filt(game("gears_2"), 60, 800), 47, .07, -.6); put(far, filt(game("piston_2"), 60, 800), 22, .08, .5)

mix = (reverb(pad, 4.5, .45) + reverb(deep, .8, .05) + reverb(echo(glass, 1.5, .45), 5.0, .6)
       + reverb(string, 4.0, .5) + reverb(far, 4.0, .5))
write("empty_channel", mix * .72 / np.percentile(abs(mix), 99.95))
