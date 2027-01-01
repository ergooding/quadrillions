"""Makes "Iron tide", a slow and heavy piece for runs, and writes it to resources/music/.

    python3 art/music_iron_tide.py

Low brass over machines, in G minor at 66 beats a minute. It has the same layers as "Standing
watch" (music.py), and "guitar" is the lead that is heard while it is calm: here a far horn.
"""
from music_tools import *

BARS = 24
BAR, BEAT = ring(BARS, 3840000)

# G minor, E flat, C minor, and an A flat that doesn't belong before the D that wants to go home.
CHORDS = [(31, [55, 58, 62]), (31, [55, 58, 65]), (39, [55, 58, 63]), (36, [55, 60, 63]),
          (31, [55, 58, 62]), (32, [56, 60, 63]), (38, [57, 62, 67]), (38, [57, 62, 66])]
def chord(bar): return CHORDS[bar % 8]

pad, lead, low, clock, drums, iron, brass = (track() for _ in range(7))
for bar in range(BARS):
    root, notes = chord(bar)
    pad_chord(pad, [root + 12] + notes, bar * 4, BAR + 1.3, 70, 480 + 140 * np.sin(bar * 1.3), .055)
    put(pad, np.sin(2 * np.pi * hz(root) * T(BAR + .6)) * swell(BAR + .6, .6, .6), bar * 4, .16)
    breath = filt(rng.standard_normal(int(BAR * R)), 200, 800)
    if bar % 2: put(pad, breath * np.sin(np.pi * np.arange(len(breath)) / len(breath)) ** 2, bar * 4, .05, .4 * np.sin(bar))

# The horn says something, says it again differently, and then leaves most of it out.
FIRST = [(0, 62, 2.8), (3, 60, .9), (4, 58, 3), (8, 63, 2.3), (10.5, 62, 1.2), (12, 60, 3.2),
         (16, 62, 1.9), (18, 67, 2), (20, 68, 2.2), (22.5, 63, 1.2), (24, 62, 1.9), (26, 67, 1.8), (28, 66, 3.2)]
AGAIN = [(1, 67, 2.6), (4, 65, 1.8), (6, 62, 1.8), (8, 63, 1.4), (9.5, 65, 1.4), (11, 67, 1), (12, 63, 3.3),
         (17, 58, 1.2), (18.5, 62, 1.4), (20, 63, 1.8), (22, 60, 1.8), (24, 57, 1.9), (26, 62, 1.8), (28, 54, 3.2)]
REST = [(2, 55, 2.5), (8, 58, 3), (14, 60, 1.8), (20, 60, 1.6), (22, 56, 1.6), (25, 57, 2.8), (28.5, 62, 2.6)]
for start, notes in ((0, FIRST), (32, AGAIN), (64, REST)):
    for beat, m, l in notes:
        put(lead, horn(m, l * BEAT + .3, .42), start + beat, .34, -.15)
for bar in range(1, BARS, 2):                                     # a string that answers, far off
    for i, m in enumerate(chord(bar)[1]):
        put(lead, filt(pluck(m + 12, 2.2, .45), 150, 3000), bar * 4 + 2 + i * .5, .13, .55)

claw, piston, gears, slam = (game(n) for n in ("claw_1", "piston_1", "gears_1", "slam_1"))
for bar in range(BARS):                                           # low strings march from the watch on
    root = chord(bar)[0]
    for i, d in enumerate((0, 0, 7, 0, 12, 0, 7, 10 if bar % 2 else 3)):
        if root in (32, 38, 39) and d in (3, 10): d = 12          # no thirds and sevenths that clash
        put(low, bow(root + 12 + d, .5 * BEAT + .06, .02, .12), bar * 4 + i / 2, .42 if i % 4 == 0 else .27, -.2)
    for b, l in ((0, 1.4), (1.5, .9), (2.5, 1.3)):
        x = np.tanh(1.5 * np.sin(2 * np.pi * hz(root + 12) * T(l * BEAT))) * swell(l * BEAT, .01, .2)
        put(low, filt(x, 40, 700), bar * 4 + b, .3)
    put(clock, piston, bar * 4 - .2 / BEAT, .26, .35)
    put(clock, gears, bar * 4 + 2 - .16 / BEAT, .18, -.5)
    for i in range(8): put(clock, hat(.02 if i % 2 else .045), bar * 4 + i / 2, .13, .4 if i % 2 else -.4)

K, S = kick(), snare()
for bar in range(BARS):                                           # a march of something very large
    root, notes = chord(bar)
    for b in (0, .75, 2, 3.25) if bar % 2 == 0 else (0, 1.5, 2, 2.75): put(drums, K, bar * 4 + b, .66)
    for b, m, g in ((0, 36, .5), (.5, 38, .24), (1.5, 36, .36), (2, 36, .45), (2.5, 41, .26), (3.5, 38, .34)):
        put(drums, tom(m), bar * 4 + b, g, .35 * np.sin(b * 3))
    for b in (1, 3): put(drums, S, bar * 4 + b, .34); put(iron, claw, bar * 4 + b - .07 / BEAT, .2, .3)
    for i in range(16): put(drums, hat(.02 if i % 4 else .05), bar * 4 + i / 4, .12 if i % 2 else .17, .3)
    if bar % 2 == 0: put(iron, slam, bar * 4 - .25 / BEAT, .46)
    if bar % 4 == 0: put(drums, hat(.7), bar * 4, .3, -.3)
    if bar % 4 == 3:
        for i in range(8): put(drums, S, bar * 4 + 3 + i / 8, .08 + .03 * i, -.1)
    for b, l in ((0, .9), (1.5, .4), (2, .8), (3.5, .4)):          # brass in blocks
        for m, pan in ((root + 12, 0), (root + 19, -.5), (notes[2], .5)):
            put(brass, horn(m, l * BEAT + .15, .75), bar * 4 + b, .2, pan)
for start, notes in ((0, FIRST), (32, AGAIN), (64, FIRST)):       # and the horn's tune, now shouted
    for beat, m, l in notes:
        put(brass, horn(m, l * BEAT + .2, .95) + .5 * horn(m + 12, l * BEAT + .2, .7), start + beat, .3, .12)

write_layers("iron_tide", {
    "ground": .75 * reverb(pad, 4.0, .4),
    "guitar": .85 * reverb(echo(lead, 1, .35), 4.2, .5),
    "watch": .62 * reverb(low, 1.0, .12) + .8 * reverb(clock, 1.8, .25),
    "battle": reverb(drums + iron, 1.6, .2) + reverb(brass, 2.2, .22)})
