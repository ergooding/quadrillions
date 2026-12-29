"""Makes the music of the game out of simple waves, plucked strings and the game's own sounds, and
writes it to resources/music/. Run art/sounds.py first.

    python3 art/music.py

It needs Python, numpy and ffmpeg. The music is original. Its mood lies between the sounds of the
game and the western guitars of old science fiction strategy games, and nothing is taken from one.
The layers are as long as each other and close without a gap, because BattleMusic runs all of them
at once and picks which are heard. See scripts/sound/CLAUDE.md.
"""
import os
import subprocess
import sys
import wave

import numpy as np

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources")
SND = os.path.join(HERE, "sounds")
OUT = os.path.join(HERE, "music")
NAME = "standing_watch"
R = 44100
BARS = 32
# About 92 beats a minute, and a length that is quick to work with.
N = 3686400
BAR = N / R / BARS
BEAT = BAR / 4
rng = np.random.default_rng(7)

def T(l): return np.arange(int(l * R)) / R
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def filt(x, lo, hi, s=2):
    n = len(x); k = 2 ** int(np.ceil(np.log2(n + 4096))); X = np.fft.rfft(x, k); f = np.maximum(np.fft.rfftfreq(k, 1 / R), 1)
    return np.fft.irfft(X / (1 + (lo / f) ** (2 * s)) / (1 + (f / hi) ** (2 * s)), k)[:n]
def track(): return np.zeros((N, 2))
def put(tr, x, beat, g=1.0, pan=0.0):
    """Add a sound at a beat. The piece is a ring, so what runs over the end goes on at the start."""
    at = (int(beat * BEAT * R) + np.arange(len(x))) % N
    a = (pan + 1) * np.pi / 4
    tr[at, 0] += x * g * np.cos(a); tr[at, 1] += x * g * np.sin(a)
def saw(f, l, ph=0.0): return 2 * ((T(l) * f + ph) % 1) - 1
def game(name):
    w = wave.open(f"{SND}/{name}.wav"); d = np.frombuffer(w.readframes(-1), "<i2") / 32768
    t = np.arange(int(len(d) * R / w.getframerate())) * w.getframerate() / R
    return np.interp(t, np.arange(len(d)), d)
def reverb(x, length, wet, lo=250, hi=4500):
    n = int(length * R); out = x.copy()
    for c in (0, 1):
        ir = filt(rng.standard_normal(n), lo, hi) * np.exp(-np.arange(n) / R * 6.9 / length)
        ir /= np.sqrt((ir ** 2).sum())
        out[:, c] += wet * np.fft.irfft(np.fft.rfft(x[:, c]) * np.fft.rfft(ir, N), N)
    return out
def echo(x, beats, back, times=5):
    out = x.copy(); d = int(beats * BEAT * R)
    for k in range(1, times):
        s = np.roll(x, d * k, axis=0) * back ** k
        out += s[:, ::-1] if k % 2 else s
    return out

def pluck(m, l, bright=0.5, bend=0.0):
    """A steel string. bend: semitones it is pulled up to, as with a slide."""
    p = int(R / hz(m)); buf = filt(rng.uniform(-1, 1, max(p, 8)), 60, 1500 + 7000 * bright)
    n = int(l * 1.3 * R); out = np.empty(n + p); cur = buf - buf.mean()
    for i in range(0, n, p):
        out[i:i + p] = cur[:len(out[i:i + p])]
        cur = 0.996 * (0.5 * cur + 0.5 * np.roll(cur, 1)) if bright < 0.4 else 0.997 * (0.72 * cur + 0.28 * np.roll(cur, 1))
    out = out[:n]; t = T(l)
    ratio = 2 ** ((bend * np.clip((t - 0.05) / 0.16, 0, 1) + 0.12 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t - 0.4, 0, 1)) / 12)
    x = np.interp(np.cumsum(ratio), np.arange(n), out)
    x[-600:] *= np.linspace(1, 0, 600)
    return x / (abs(x).max() + 1e-9)
def amp(x, drive, lo=110, hi=3800): return filt(np.tanh(filt(x, 80, 5000) * drive), lo, hi, 3)
def kick():
    t = T(.45); return np.tanh(np.sin(2 * np.pi * np.cumsum(46 + 110 * np.exp(-t / .028)) / R) * np.exp(-t / .13) * 2)
def snare():
    t = T(.35); return np.tanh((filt(rng.standard_normal(len(t)), 900, 8000) * np.exp(-t / .07) + np.sin(2 * np.pi * 185 * t) * np.exp(-t / .05)) * 1.6)
def hat(d=.025): t = T(.2); return filt(rng.standard_normal(len(t)), 6500, 14000) * np.exp(-t / d)
def tom(m):
    t = T(.7); return np.sin(2 * np.pi * np.cumsum(hz(m) * (1 + .6 * np.exp(-t / .04))) / R) * np.exp(-t / .2)

# D minor, with an E flat that doesn't belong and an A that wants to go home. Two bars each.
CHORDS = [(38, [57, 62, 65, 69, 76]), (34, [58, 62, 65, 69, 74]), (39, [55, 58, 63, 67, 74]), (33, [57, 61, 64, 67, 70])]
def chord(bar): return CHORDS[(bar // 2) % 4]

pad, guitar, bass, tick, riff, lead, drums, iron, clock = (track() for _ in range(9))
for bar in range(0, BARS, 2):                                    # a wide, dark pad all along
    root, notes = chord(bar); l = 2 * BAR + 1.2; t = T(l)
    env = np.clip(t / 1.3, 0, 1) * np.clip((l - t) / 1.2, 0, 1)
    for m in [root + 12] + notes:
        for pan in (-.45, .45):
            x = sum(saw(hz(m) * 2 ** (rng.normal(0, 6) / 1200), l, rng.random()) for _ in range(2))
            put(pad, filt(x, 90, 750 + 250 * np.sin(bar)) * env, bar * 4, .05, pan)
    air = filt(rng.standard_normal(len(t)), 300, 1100) * np.sin(np.pi * np.clip(t / (2 * BAR), 0, 1)) ** 2
    put(pad, air, bar * 4, .06, .3 * np.sin(bar))                 # something large breathes
for bar in range(BARS):                    # a lonely slide guitar
    phrase = {0: [(0, 62, 2, 0), (2.5, 67, 1.5, 2)], 1: [(1, 65, 2.5, 0)], 2: [(0.5, 69, 2, 1), (3, 65, 1.5, 0)],
              4: [(0, 67, 1.5, 0), (1.5, 70, 2.5, 0)], 5: [(2, 63, 2, 0)], 6: [(0.5, 64, 3, 1)], 7: [(1.5, 61, 2.5, 0)]}.get(bar % 8, [])
    if bar // 8 == 2 and bar % 2 == 0: phrase = []                # and rests now and then
    for b, m, l, bend in phrase:
        put(guitar, amp(pluck(m, l * BEAT + 1.4, .55, bend), 1.6), bar * 4 + b, .34, -.25)
for bar in range(BARS):                                         # the bass walks from the watch on
    r = chord(bar)[0]
    for b, d, l, g in [(0, 0, .7, 1), (.75, 0, .25, .7), (1.5, 12, .4, .8), (2, 0, .5, .9), (2.75, 10, .25, .7), (3, 7, .45, .85), (3.5, 5 if bar % 2 else 10, .4, .8)]:
        x = pluck(r + d, l * BEAT + .1, .35); x += .7 * np.sin(2 * np.pi * hz(r + d) * T(l * BEAT + .1))[:len(x)] * np.exp(-T(l * BEAT + .1) / .4)
        put(bass, filt(np.tanh(x * 1.6), 35, 1400), bar * 4 + b, .4 * g)
claw, piston, gears, slam, spear = (game(n) for n in ("claw_1", "piston_1", "gears_1", "slam_1", "spear_2"))
for bar in range(BARS):                                         # gears keep time
    for i in range(16):
        put(tick, hat(.012 if i % 4 else .03), bar * 4 + i / 4, (.12 if i % 2 else .2) , .4 if i % 2 else -.4)
    put(tick, spear, bar * 4 + 2.5, .10, .6); put(clock, gears, bar * 4 + 1 - .16 / BEAT, .16, -.5)
    if bar % 2 == 0: put(clock, piston, bar * 4 - .2 / BEAT, .30, .2)
K, S = kick(), snare()
for bar in range(BARS):
    for b in (0, .75, 2, 2.75) if bar % 2 == 0 else (0, 1.5, 2, 3.5): put(drums, K, bar * 4 + b, .62)
    for b in (1, 3): put(drums, S, bar * 4 + b, .34); put(iron, claw, bar * 4 + b - .07 / BEAT, .22, .3)
    for i in range(8): put(drums, hat(.07 if i % 2 else .025), bar * 4 + i / 2, .15, .35)
    if bar % 4 == 0: put(iron, slam, bar * 4 - .25 / BEAT, .5); put(drums, hat(.6), bar * 4, .35, -.3)
    if bar % 4 == 3:
        for i, m in enumerate((50, 50, 45, 45, 41, 38)): put(drums, tom(m), bar * 4 + 2.5 + i / 4, .4, .6 - i * .24)
    r = chord(bar)[0] + 12                                        # power chords, low and muted
    for b, d, l, mute in [(0, 0, .9, 0), (1, 0, .2, 1), (1.25, 0, .2, 1), (1.5, 3 if bar % 8 < 2 else 0, .45, 0), (2, 0, .2, 1), (2.5, 0, .2, 1), (2.75, 0, .2, 1), (3, 5, .45, 0), (3.5, 3 if bar % 8 < 2 else 5, .45, 0)]:
        for pan in (-.75, .75):
            x = sum(pluck(r + d + k, l * BEAT + .12, .25 if mute else .6) for k in (0, 7, 12))
            if mute: x *= np.exp(-T(l * BEAT + .12) / .06)
            put(riff, amp(x, 5, 90, 3200), bar * 4 + b + rng.uniform(0, .012), .17, pan)
for start in (2, 6, 10, 18, 22, 26):                                       # and a melody over it
    for b, m, l, bend in {18: [(0, 69, 1.5, 0), (1.5, 72, 1, 2), (3, 70, 1, 0), (4, 67, 2.5, 0), (7, 65, 1, 0)],
                          22: [(0, 73, 1.5, 1), (1.5, 76, 2, 0), (4, 74, 1, 0), (5, 70, 1, 0), (6, 69, 2, 0)],
                          26: [(0, 74, 1.5, 2), (2, 72, 1, 0), (3, 69, 1, 0), (4, 67, 1.5, 0), (5.5, 70, .5, 0), (6, 69, 2, 0)]}[{2: 18, 6: 26, 10: 18}.get(start, start)]:
        x = sum(pluck(m, l * BEAT + .5, .7, bend) for _ in range(2)); put(lead, amp(x, 4, 250, 4200), start * 4 + b, .44, .1)

# The two that are heard alone are louder than a mix of all four would have them.
layers = {"ground": 1.25 * reverb(pad, 3.2, .35),
          "guitar": 1.7 * reverb(echo(guitar, .75, .45), 2.8, .35),
          "watch": reverb(bass, .5, .06) + reverb(tick + clock, 1.6, .22),
          "battle": reverb(drums + iron, 1.1, .16) + reverb(riff, .7, .1) + reverb(echo(lead, .75, .35), 1.8, .22)}
gain = .95 / np.percentile(abs(layers["ground"] * .8 + layers["watch"] + layers["battle"]), 99.95)
os.makedirs(OUT, exist_ok=True)
for name, x in layers.items():
    data = (np.tanh(x * gain) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(R), "-ac", "2", "-i", "-",
                    "-bitexact", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{NAME}_{name}.ogg"], input=data, check=True)
    print(name, "%.1f dB" % (20 * np.log10(np.sqrt((x * gain) ** 2).mean() + 1e-9)))
