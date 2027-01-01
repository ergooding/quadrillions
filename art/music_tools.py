"""What the scripts that make the music have in common: plucked strings, brass, drums, echoes, and a
ring that a piece is laid on, so that its end runs into its beginning. Call ring first."""
import os
import subprocess
import wave

import numpy as np

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources")
SND = os.path.join(HERE, "sounds")
OUT = os.path.join(HERE, "music")
R = 44100
N = 0
BEAT = 0.0
rng = np.random.default_rng(7)

def ring(bars, samples):
    """Begin a piece of so many bars of four beats. Returns the seconds of a bar and of a beat."""
    global N, BEAT
    N = samples
    BEAT = N / R / bars / 4
    return BEAT * 4, BEAT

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

def write(name, x):
    data = (np.tanh(x) * 32767).astype("<i2").tobytes()
    os.makedirs(OUT, exist_ok=True)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(R), "-ac", "2", "-i", "-",
                    "-bitexact", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], input=data, check=True)
    print(name, "%.1f dB" % (20 * np.log10(np.sqrt((np.tanh(x) ** 2).mean()) + 1e-9)))

# Instruments of the later pieces.
def swell(l, up, down):
    """How loud a note of so many seconds is that comes in and goes."""
    t = T(l); return np.clip(t / up, 0, 1) ** 1.3 * np.clip((l - t) / down, 0, 1)
def voice(m, l, late=.35, wide=.14, pace=5.0):
    """A saw that trembles once it has been held for a while."""
    t = T(l); f = hz(m) * 2 ** (wide * np.sin(2 * np.pi * pace * t) * np.clip((t - late) / .5, 0, 1) / 12)
    return 2 * ((np.cumsum(f) / R + rng.random()) % 1) - 1
def horn(m, l, force=.5):
    """Low brass. It gets brighter as it gets louder, and force says how much."""
    x = voice(m, l) + .6 * voice(m + .05, l); e = swell(l, .09 + .12 * (1 - force), .28); f = hz(m)
    dark = filt(x, f * .6, f * 2.2); bright = filt(x, f * .8, 900 + 2600 * force)
    return np.tanh((dark * e + bright * e ** 3 * (.25 + .75 * force)) * .8)
def bow(m, l, up=.25, down=.4):
    """A bowed string, with the box that it stands on."""
    x = sum(voice(m + d, l, .3, .2, 5.4) for d in (-.04, .05))
    return (filt(x, 120, 1100) + .5 * filt(x, 1600, 2700)) * swell(l, up, down) * .6
def bell(m, l, hard=.5):
    """Glass that is struck softly."""
    t = T(l); f = hz(m)
    x = sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t / d) for k, g, d in
            ((1, 1, l / 3.2), (2.003, .35, l / 5), (3.01, .22 * hard, l / 9), (5.42, .12 * hard, .18)))
    return x * np.clip(t / .004, 0, 1) * np.clip((l - t) / .1, 0, 1) * .6
def organ(m, l, up=.5, down=.9):
    t = T(l); shake = 1 + .12 * np.sin(2 * np.pi * .9 * t + rng.uniform(0, 6))
    x = sum(g * np.sin(2 * np.pi * hz(m) * k * t + rng.uniform(0, 6)) for k, g in ((1, 1), (2, .4), (3, .18), (4, .07)))
    return x * shake * swell(l, up, down) * .5
def skin(m, d=.16, slap=.3):
    """A drum played by hand. slap: how much of the edge is heard."""
    t = T(.5); x = np.sin(2 * np.pi * np.cumsum(hz(m) * (1 + .35 * np.exp(-t / .02))) / R) * np.exp(-t / d)
    return np.tanh(1.3 * x + slap * filt(rng.standard_normal(len(t)), 900, 4200) * np.exp(-t / .018))
def shaker(d=.05): t = T(.2); return filt(rng.standard_normal(len(t)), 3500, 9000) * np.clip(t / .02, 0, 1) * np.exp(-t / d)

def pad_chord(tr, notes, beat, l, lo, hi, loud, up=1.3, down=1.2):
    for m in notes:
        for pan in (-.45, .45):
            x = sum(saw(hz(m) * 2 ** (rng.normal(0, 6) / 1200), l, rng.random()) for _ in range(2))
            put(tr, filt(x, lo, hi) * swell(l, up, down), beat, loud, pan)

def write_layers(piece, layers, level=.95):
    """Write the layers of a piece for a run, as loud as the loudest mood of it allows."""
    gain = level / np.percentile(abs(layers["ground"] * .8 + layers["watch"] + layers["battle"]), 99.95)
    for name, x in layers.items():
        write(f"{piece}_{name}", x * gain)
