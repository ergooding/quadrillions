"""Makes the sounds of the game out of noise and simple waves, and writes them to resources/sounds/.

    python3 art/sounds.py            # all of them
    python3 art/sounds.py gun roar   # only those

It needs Python and numpy, not Blender, and Node for guns, marches and footsteps, which are stacked
from what happens in them (art/stacker/), and for what Evan shaped (art/shaper/rounds/). These are
stand-ins, to find out how a battle should be mixed. A better sound replaces one by taking its file name. What plays when, and how loud, is in
resources/sound_data/, and the rules are in scripts/sound/CLAUDE.md.

Every sound comes out the same as long as its function does, because each has a seed of its own.
Loops are made in a ring: whatever runs over the end goes on at the beginning, so nothing clicks.
"""
import glob
import json
import os
import struct
import subprocess
import sys
import zlib

import numpy as np

RATE = 32000
FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "sounds")
LOOP_SECONDS = 7.0
VARIANTS = 3
# Blows are heard over and over, and the same one again and again is a drum.
VARIANTS_OF_BLOWS = 5
VARIANTS_OF_CRACKLE = 12
VARIANTS_OF_CHITTER = 8

rng = np.random.default_rng(0)


# --- Building blocks ---------------------------------------------------------------------------

def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def band(signal, low, high, slope=2.0):
    """Keep what lies between two frequencies. It treats the signal as a ring."""
    spectrum = np.fft.rfft(signal)
    f = np.maximum(np.fft.rfftfreq(len(signal), 1.0 / RATE), 1.0)
    gain = 1.0 / (1.0 + (low / f) ** (2 * slope)) / (1.0 + (f / high) ** (2 * slope))
    return np.fft.irfft(spectrum * gain, len(signal))


def noise(length, low, high):
    """Its loudness doesn't depend on the band."""
    result = band(rng.standard_normal(int(length * RATE)), low, high)
    return result / (np.std(result) + 1e-9)


def fade(length, attack, decay):
    """Up within attack seconds, and then down to a third in every decay seconds."""
    t = seconds(length)
    result = np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-np.maximum(t - attack, 0.0) / decay)
    tail = min(len(t), int(0.01 * RATE))
    result[-tail:] *= np.linspace(1.0, 0.0, tail)
    return result


def tone(length, start, end=None, bend=0.1, shape="sine"):
    """A note that slides from one frequency to another."""
    t = seconds(length)
    end = start if end is None else end
    phase = np.cumsum(end + (start - end) * np.exp(-t / bend)) / RATE
    if shape == "saw":
        return 2.0 * (phase % 1.0) - 1.0
    if shape == "square":
        return np.sign(np.sin(2 * np.pi * phase)) * 0.7
    return np.sin(2 * np.pi * phase)


def put(into, what, at, loudness=1.0):
    """Add a sound at a time. In a ring it goes on at the beginning."""
    first = int(at * RATE)
    np.add.at(into, (first + np.arange(len(what))) % len(into), what * loudness)


def put_once(into, what, at, loudness=1.0):
    first = int(at * RATE)
    count = min(len(what), len(into) - first)
    if count > 0:
        into[first:first + count] += what[:count] * loudness


def crush(signal, drive):
    """Loud parts flatten out, as in a cheap amplifier."""
    return np.tanh(signal * drive) / np.tanh(drive)


def level(signal, wanted):
    """Bring a loop to a loudness. Below 1 at its peaks in any case."""
    signal = signal / (np.sqrt(np.mean(signal ** 2)) + 1e-9) * wanted
    return np.tanh(signal * 0.9) / 0.9


def voice(length, pitch, end, mouth):
    """A grunt: a rough note through a mouth of a certain shape."""
    raw = tone(length, pitch, end, length * 0.6, "saw") + noise(length, 200, 3000) * 0.35
    result = sum(band(raw, f * 0.85, f * 1.18, 3.0) * g for f, g in mouth)
    return result * np.sin(np.pi * np.minimum(seconds(length) / length, 1.0)) ** 0.7


def ring_of(pitch, ratios, length, decay):
    """Struck metal. The ratios say which: even ones ring, odd ones clank."""
    return sum(tone(length, pitch * ratio) * fade(length, 0.0008, decay / ratio ** 0.5) / (i + 1)
               for i, ratio in enumerate(ratios))


def clank(pitch, length, decay, top=2200.0):
    """Struck plate: many notes that don't fit together, so that none of them can be heard as one. A
    few clean ones ring like a toy bell."""
    out = np.zeros(int(length * RATE))
    t = seconds(length)
    for _ in range(16):
        f = pitch * rng.uniform(1.0, 7.0) ** 1.15
        if f < top * 1.5:
            share = 1.0 / (1.0 + (f / top) ** 4) / (f / pitch) ** 0.5
            out += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(
                -t / (decay * (pitch / f) ** 0.6)) * share
    return out / 3.0 * fade(length, 0.0008, 10.0)


def plate(pitch, length, decay, bright=2600.0):
    """Two pieces of armor meet: a hard edge, and many notes close together that beat against each
    other and choke, as in sheet metal that somebody holds. It has no note of its own."""
    out = np.zeros(int(length * RATE))
    t = seconds(length)
    for _ in range(34):
        f = pitch * rng.uniform(1.0, 9.0)
        if f > 9000:
            continue
        share = rng.uniform(0.4, 1.0) / (1.0 + (f / bright) ** 3)
        out += np.sin(2 * np.pi * f * (t + 0.0004 * np.exp(-t / 0.01)) + rng.uniform(0, 6.28)) * np.exp(
            -t / (decay * rng.uniform(0.5, 1.2) * (pitch / f) ** 0.35)) * share
    out = out / (np.max(np.abs(out)) + 1e-9)
    out += noise(length, 700, bright * 1.3) * fade(length, 0.0004, 0.005) * 0.3
    return out * fade(length, 0.0004, 10.0)


def crumple(length, pitch, bits, bright=2200.0):
    """Metal that gives way: folds that snap at no regular time, fewer and fewer, over a groan."""
    out = np.zeros(int(length * RATE))
    for _ in range(bits):
        at = min(rng.exponential(length * 0.24), length * 0.85)
        share = np.exp(-at / (length * 0.4))
        put_once(out, plate(pitch * rng.uniform(0.7, 2.2), 0.07, rng.uniform(0.006, 0.02), bright),
                 at, rng.uniform(0.25, 0.8) * share)
    # The folding itself is rough and jerky.
    jerks = np.abs(noise(length, 15, 70))
    out += noise(length, pitch * 0.8, pitch * 4.0) * jerks * fade(length, 0.006, length * 0.25) * 0.3
    return out


def weight(length, low, high, decay):
    """What is heavy about a blow. It is noise and not a note: a low note that falls is a drum."""
    return noise(length, low, high) * fade(length, 0.0015, decay) * 0.45


def hoof(loudness=1.0):
    out = tone(0.09, rng.uniform(230, 300), 110, 0.02) * fade(0.09, 0.001, 0.018)
    return (out + noise(0.09, 500, 1800) * fade(0.09, 0.001, 0.008) * 0.5) * loudness


MOUTHS = [
    [(520, 1.0), (1050, 0.7), (2400, 0.25)],
    [(400, 1.0), (850, 0.8), (2200, 0.2)],
    [(650, 1.0), (1250, 0.8), (2700, 0.3)],
]


# --- Loops -------------------------------------------------------------------------------------

def ring():
    return np.zeros(int(LOOP_SECONDS * RATE))


def swarm():
    """Dozens: running feet, and voices that can't be told apart."""
    out = ring()
    for _ in range(1500):
        low = rng.uniform(150, 900)
        step = noise(0.05, low, low * 2.5) * fade(0.05, 0.002, 0.012)
        put(out, step, rng.uniform(0, LOOP_SECONDS), rng.uniform(0.2, 0.8))
    for _ in range(110):
        pitch = rng.uniform(130, 330)
        put(out, voice(rng.uniform(0.15, 0.5), pitch, pitch * rng.uniform(0.7, 1.15),
                       MOUTHS[rng.integers(3)]),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(0.3, 1.0))
    return level(out, 0.16)


def roar():
    """Hundreds: one throat."""
    out = ring()
    for _ in range(320):
        pitch = rng.uniform(75, 240)
        put(out, voice(rng.uniform(0.6, 1.8), pitch, pitch * rng.uniform(0.75, 1.2),
                       MOUTHS[rng.integers(3)]),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(0.4, 1.0))
    t = seconds(LOOP_SECONDS)
    # Whole rounds of the ring, so that it closes.
    swell = 1.0 + 0.25 * np.sin(2 * np.pi * 2 * t / LOOP_SECONDS) + 0.15 * np.sin(
        2 * np.pi * 5 * t / LOOP_SECONDS + 1.0)
    ground = noise(LOOP_SECONDS, 40, 130) * 0.5 + noise(LOOP_SECONDS, 400, 1300) * 0.7
    out = out / np.std(out) + ground
    return level(crush(out * swell * 0.5, 1.3), 0.22)


def radio():
    """The antenna: a faint hiss, and a crackle now and then. No rotors, they get on the nerves."""
    t = seconds(LOOP_SECONDS)
    out = noise(LOOP_SECONDS, 700, 3500) * (0.6 + 0.2 * np.sin(2 * np.pi * 3 * t / LOOP_SECONDS))
    for _ in range(12):
        put(out, noise(0.006, 1500, 5000) * fade(0.006, 0.0005, 0.002),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(1.0, 3.0))
    return level(out, 0.1)


def crackle():
    """One snap of a bad antenna, after a little silence that the game skips a part of. Most are a
    click, some a short tear."""
    out = np.zeros(int(0.12 * RATE))
    if rng.uniform() < 0.7:
        length = rng.uniform(0.002, 0.007)
        snap = noise(0.012, rng.uniform(500, 1500), rng.uniform(3500, 8000)) * fade(0.012, 0.0001, length / 2)
        put_once(out, snap, 0.016)
        if rng.uniform() < 0.5:
            put_once(out, snap, 0.016 + rng.uniform(0.004, 0.02), rng.uniform(0.3, 0.8))
    else:
        length = rng.uniform(0.025, 0.08)
        tear = noise(length, 900, 5500) * (np.abs(noise(length, 60, 500)) > rng.uniform(0.8, 1.5))
        put_once(out, tear * fade(length, 0.001, length / 2), 0.016)
    return out


def machine():
    """A building of the player's from inside: current, and air in the pipes. Nothing in it beats,
    because a rhythm sounds like something that happens."""
    t = seconds(LOOP_SECONDS)
    out = noise(LOOP_SECONDS, 250, 900) * 0.25
    for harmonic, loudness in [(1, 1.0), (2, 0.6), (3, 0.45), (4, 0.2), (7, 0.12)]:
        turns = round(55 * harmonic * LOOP_SECONDS)
        out += np.sin(2 * np.pi * turns * t / LOOP_SECONDS + harmonic) * loudness
    return level(out, 0.08)


# What is heard of a selected building.
OWN_SECONDS = 4.0


def own_ring():
    return np.zeros(int(OWN_SECONDS * RATE))


def beats_of(count):
    return [i * OWN_SECONDS / count for i in range(count)]


def breathe(out, count, length, low, high, loudness=0.8):
    """In and out, count times."""
    for at in beats_of(count):
        shape = np.sin(np.pi * seconds(length) / length) ** 2
        put(out, noise(length, high * 0.6, high * 1.6) * shape, at, loudness * 0.6)
        put(out, noise(length, low, high) * shape, at + OWN_SECONDS / count * 0.48, loudness)


def own_turret():
    """A turret that looks around: a motor, a stop, and shells in their belt."""
    out = own_ring()
    out += noise(OWN_SECONDS, 70, 220) * 0.18
    for at, long, pitch in [(0.1, 0.7, 190), (1.5, 0.4, 230), (2.5, 0.9, 175)]:
        whine = band(tone(long, pitch * 0.8, pitch * 1.15, 0.2, "saw"), 300, 2200)
        put(out, whine * np.sin(np.pi * seconds(long) / long) ** 0.5, at, 0.6)
        put(out, ring_of(850, [1.0, 1.51, 2.37], 0.12, 0.025), at + long, 0.9)
    for _ in range(9):
        put(out, ring_of(rng.uniform(2300, 3000), [1.0, 1.5], 0.05, 0.012),
            rng.uniform(0, OWN_SECONDS), 0.25)
    return level(out, 0.1)


def own_works():
    """A belt that runs, and sparks."""
    out = own_ring()
    out += noise(OWN_SECONDS, 70, 300) * 0.3
    for at in beats_of(20):
        put(out, noise(0.05, 300, 1100) * fade(0.05, 0.003, 0.013), at, 0.5)
    for _ in range(14):
        put(out, noise(0.03, 2000, 5000) * fade(0.03, 0.001, 0.008),
            rng.uniform(0, OWN_SECONDS), rng.uniform(0.2, 0.6))
    return level(out, 0.08)


def own_laboratory():
    """Glass, bubbles, and a machine that counts something."""
    out = own_ring()
    for _ in range(55):
        f = rng.uniform(350, 1100)
        put(out, tone(0.07, f, f * 1.7, 0.04) * fade(0.07, 0.008, 0.018),
            rng.uniform(0, OWN_SECONDS), rng.uniform(0.2, 0.7))
    for at in beats_of(4):
        put(out, tone(0.05, 1180) * fade(0.05, 0.004, 0.03), at, 0.35)
    for _ in range(5):
        put(out, ring_of(rng.uniform(2400, 3600), [1.0, 2.7], 0.3, 0.08),
            rng.uniform(0, OWN_SECONDS), 0.3)
    breathe(out, 1, 1.6, 200, 900, 0.3)
    return level(out, 0.1)


LOOPS = [swarm, roar, radio, machine, own_turret, own_works, own_laboratory]


# --- Once --------------------------------------------------------------------------------------

def bow():
    out = tone(0.25, rng.uniform(190, 240), 150, 0.03, "saw") * fade(0.25, 0.001, 0.03) * 0.8
    out += noise(0.25, 1800, 6000) * fade(0.25, 0.03, 0.04) * 0.45
    return out


def spit():
    out = noise(0.3, 500, 2600) * fade(0.3, 0.02, 0.05)
    bubbles = np.abs(np.sin(2 * np.pi * rng.uniform(28, 40) * seconds(0.3))) ** 0.6
    out = out * (0.3 + bubbles) + tone(0.3, 480, 170, 0.06) * fade(0.3, 0.01, 0.05) * 0.8
    return out


def beam():
    t = seconds(0.55)
    out = tone(0.55, 620, 540, 0.2, "saw") * 0.4 + noise(0.55, 2500, 9000) * 0.5
    return out * (0.7 + 0.3 * np.sin(2 * np.pi * 43 * t)) * fade(0.55, 0.02, 0.2)


def landing():
    out = noise(0.25, 150, 1600) * fade(0.25, 0.001, 0.035)
    out += tone(0.25, 150, 60, 0.03) * fade(0.25, 0.001, 0.05) * 1.2
    return out


def knock():
    """A blow on a building: its plates dent."""
    out = weight(0.3, 90, 500, 0.03)
    put_once(out, plate(rng.uniform(260, 420), 0.2, 0.035, 1700), 0.0, 0.8)
    put_once(out, crumple(0.22, rng.uniform(300, 450), 6, 1600), 0.01, 0.6)
    return out


def knock_heavy():
    out = np.zeros(int(0.7 * RATE))
    for _ in range(6):
        put_once(out, knock(), rng.uniform(0, 0.3), rng.uniform(0.4, 1.0))
    put_once(out, crumple(0.6, 220, 14, 1500), 0.03, 0.7)
    return crush(out, 1.2)


def clash():
    """A blow on one of the player's units: armor on armor."""
    out = weight(0.26, 100, 600, 0.02) * 0.7
    put_once(out, plate(rng.uniform(380, 620), 0.2, rng.uniform(0.03, 0.05), 2600), 0.0, 1.0)
    put_once(out, crumple(0.18, rng.uniform(400, 600), 5, 2200), 0.012, 0.5)
    return out


def clash_heavy():
    out = np.zeros(int(0.6 * RATE))
    for _ in range(7):
        put_once(out, clash(), rng.uniform(0, 0.32), rng.uniform(0.35, 1.0))
    return crush(out, 1.2)


def death():
    pitch = rng.uniform(300, 430)
    out = np.zeros(int(0.36 * RATE))
    put_once(out, voice(0.24, pitch, pitch * 0.5, MOUTHS[rng.integers(3)]), 0.0, 2.2)
    put_once(out, noise(0.2, 250, 1500) * fade(0.2, 0.004, 0.035), 0.1, 0.5)
    return out


def death_heavy():
    """Many small ones, or one that is large."""
    out = np.zeros(int(0.9 * RATE))
    for _ in range(4):
        pitch = rng.uniform(110, 240)
        put_once(out, voice(0.5, pitch, pitch * 0.55, MOUTHS[rng.integers(3)]),
                 rng.uniform(0, 0.15), 2.0)
    put_once(out, noise(0.4, 60, 700) * fade(0.4, 0.004, 0.09), 0.4, 0.9)
    return crush(out, 1.2)


def squish():
    """A shot goes into somebody: a dull slap, and then it is wet."""
    out = weight(0.26, 120, 520, 0.016)
    out += noise(0.26, 500, 2600) * fade(0.26, 0.0006, 0.009) * 0.5
    # What squelches: the hole closes and opens again, at no regular time.
    gulps = np.abs(noise(0.26, 14, 55)) ** 1.5
    out += noise(0.26, 350, 1500) * gulps * fade(0.26, 0.014, 0.045) * 0.42
    for _ in range(rng.integers(4, 8)):
        low = rng.uniform(260, 620)
        put_once(out, tone(0.045, low, low * rng.uniform(1.7, 2.6), 0.02) * fade(0.045, 0.004, 0.011),
                 rng.uniform(0.012, 0.15), rng.uniform(0.2, 0.55))
    return crush(out, 1.3)


def squish_many():
    """Many hits in a crowd are one long splatter."""
    out = gather(squish, 9, 0.32, 0.62)
    for _ in range(14):
        put_once(out, noise(0.03, 700, 2600) * fade(0.03, 0.001, 0.006), rng.uniform(0.1, 0.55),
                 rng.uniform(0.04, 0.14))
    return out


def squish_close():
    """From right beside it: it goes deep into the body, and what flies off patters down."""
    out = np.zeros(int(0.8 * RATE))
    put_once(out, squish(), 0.0, 0.95)
    out += weight(0.8, 45, 210, 0.06) * 1.5
    out += noise(0.8, 240, 900) * np.abs(noise(0.8, 9, 40)) ** 1.5 * fade(0.8, 0.02, 0.1) * 0.4
    # The body closes behind it: slow, low and thick.
    out += noise(0.8, 80, 340) * np.abs(noise(0.8, 5, 18)) ** 1.5 * fade(0.8, 0.05, 0.13) * 0.45
    for _ in range(4):
        low = rng.uniform(110, 210)
        put_once(out, tone(0.1, low, low * rng.uniform(1.6, 2.2), 0.05) * fade(0.1, 0.012, 0.03),
                 rng.uniform(0.05, 0.32), rng.uniform(0.25, 0.5))
    for _ in range(9):
        put_once(out, noise(0.025, 600, 3200) * fade(0.025, 0.0008, 0.005), 0.14 + rng.exponential(0.12),
                 rng.uniform(0.05, 0.2))
    return crush(out, 1.4)


def squish_afar():
    """What gets through from the rest of the front: slaps, one after the other, and a deep, thick
    slosh. The air takes all that is high, so what is wet about it has to be low."""
    out = np.zeros(int(1.1 * RATE))
    for _ in range(7):
        at = rng.uniform(0, 0.5)
        put_once(out, weight(0.3, 90, 420, 0.03), at, rng.uniform(0.6, 1.2))
        for _ in range(3):
            low = rng.uniform(170, 420)
            put_once(out, tone(0.09, low, low * rng.uniform(1.7, 2.5), 0.04) * fade(0.09, 0.01, 0.024),
                     at + rng.uniform(0.02, 0.2), rng.uniform(0.2, 0.5))
    out += noise(1.1, 200, 950) * np.abs(noise(1.1, 7, 26)) ** 1.5 * fade(1.1, 0.12, 0.25) * 0.42
    return crush(out, 1.2)


def ping():
    """A shot meets armor: a hard, short clank."""
    out = weight(0.24, 200, 900, 0.008) * 0.7
    put_once(out, plate(rng.uniform(620, 980), 0.2, rng.uniform(0.018, 0.035), 3000), 0.0, 1.0)
    put_once(out, crumple(0.12, rng.uniform(600, 900), 3, 2600), 0.008, 0.35)
    return out


def ping_many():
    return gather(ping, 7, 0.3, 0.55)


def ping_close():
    out = np.zeros(int(0.45 * RATE))
    put_once(out, ping(), 0.0, 1.0)
    put_once(out, plate(rng.uniform(210, 300), 0.4, 0.05, 1500), 0.0, 0.8)
    return crush(out + weight(0.45, 55, 260, 0.035), 1.3)


def ping_afar():
    """Clanks from the rest of the front, without what is high about them."""
    out = np.zeros(int(0.9 * RATE))
    for _ in range(5):
        at = rng.uniform(0, 0.5)
        put_once(out, weight(0.3, 120, 600, 0.02), at, rng.uniform(0.5, 1.0))
        put_once(out, plate(rng.uniform(420, 700), 0.3, rng.uniform(0.03, 0.05), 1600), at,
                 rng.uniform(0.4, 0.8))
    return crush(out, 1.2)


def chip():
    """A shot meets a wall: a dry crack, and grit that runs down."""
    out = weight(0.3, 160, 760, 0.01) * 0.9
    out += noise(0.3, 900, 4200) * fade(0.3, 0.0005, 0.006) * 0.7
    for _ in range(rng.integers(7, 12)):
        put_once(out, noise(0.02, 700, 3600) * fade(0.02, 0.0005, 0.003), 0.012 + rng.exponential(0.05),
                 rng.uniform(0.08, 0.32))
    return crush(out, 1.3)


def chip_many():
    return gather(chip, 7, 0.32, 0.6)


def chip_close():
    """From right beside it: a piece breaks out, and lands."""
    out = np.zeros(int(0.8 * RATE))
    put_once(out, chip(), 0.0, 1.0)
    out += weight(0.8, 45, 220, 0.05) * 1.3
    for _ in range(4):
        put_once(out, weight(0.1, 180, 700, 0.008), rng.uniform(0.18, 0.5), rng.uniform(0.15, 0.4))
    return crush(out, 1.4)


def chip_afar():
    out = np.zeros(int(1.0 * RATE))
    for _ in range(5):
        at = rng.uniform(0, 0.5)
        put_once(out, weight(0.3, 90, 460, 0.028), at, rng.uniform(0.6, 1.1))
        put_once(out, noise(0.3, 250, 1000) * fade(0.3, 0.01, 0.06), at + 0.02, rng.uniform(0.1, 0.25))
    return crush(out, 1.2)


def splinter():
    """A shot goes into a beam: a knock, and fibers that tear one after the other."""
    out = weight(0.28, 180, 820, 0.012)
    for f in rng.uniform(260, 1100, 5):
        out += tone(0.28, f, f * 0.96) * fade(0.28, 0.0008, 0.012) * 0.16
    for _ in range(rng.integers(5, 9)):
        put_once(out, noise(0.015, 900, 3800) * fade(0.015, 0.0004, 0.0025), 0.006 + rng.exponential(0.03),
                 rng.uniform(0.15, 0.5))
    return crush(out, 1.3)


def splinter_many():
    return gather(splinter, 7, 0.32, 0.6)


def splinter_close():
    out = np.zeros(int(0.6 * RATE))
    put_once(out, splinter(), 0.0, 1.0)
    out += weight(0.6, 60, 280, 0.045) * 1.3
    out += noise(0.6, 250, 1100) * np.abs(noise(0.6, 20, 70)) ** 1.5 * fade(0.6, 0.02, 0.07) * 0.35
    return crush(out, 1.4)


def splinter_afar():
    out = np.zeros(int(0.9 * RATE))
    for _ in range(5):
        at = rng.uniform(0, 0.5)
        put_once(out, weight(0.3, 130, 620, 0.018), at, rng.uniform(0.6, 1.1))
        put_once(out, weight(0.2, 260, 900, 0.01), at + rng.uniform(0.02, 0.06), rng.uniform(0.2, 0.5))
    return crush(out, 1.2)


def flap():
    """A shot goes through cloth: a dull pat, and the cloth moves."""
    out = weight(0.3, 110, 480, 0.014) * 0.8
    out += noise(0.3, 400, 2200) * fade(0.3, 0.002, 0.018) * 0.4
    out += noise(0.3, 200, 1200) * np.abs(noise(0.3, 12, 35)) * fade(0.3, 0.02, 0.06) * 0.25
    return crush(out, 1.2)


def explosion():
    out = noise(1.6, 400, 6000) * fade(1.6, 0.001, 0.07) * 0.8
    out += noise(1.6, 90, 1200) * fade(1.6, 0.004, 0.28) * 0.8
    out += tone(1.6, 110, 32, 0.12) * fade(1.6, 0.002, 0.35) * 2.0
    for _ in range(18):
        put_once(out, noise(0.04, 900, 4000) * fade(0.04, 0.001, 0.01), rng.uniform(0.2, 1.1),
                 rng.uniform(0.05, 0.3))
    return crush(out, 1.7)


def burst():
    out = noise(0.5, 250, 2200) * fade(0.5, 0.002, 0.07)
    out += tone(0.5, 330, 60, 0.05) * fade(0.5, 0.002, 0.09) * 1.5
    for _ in range(9):
        put_once(out, tone(0.04, rng.uniform(400, 1000), 250, 0.02) * fade(0.04, 0.002, 0.012),
                 rng.uniform(0.08, 0.4), 0.4)
    return crush(out, 1.3)


def collapse():
    out = np.zeros(int(1.9 * RATE))
    for i in range(38):
        at = rng.uniform(0, 1.3) ** 1.2
        put_once(out, knock(), at, rng.uniform(0.3, 1.0) * (1.0 - at / 1.8))
    out += noise(1.9, 60, 900) * fade(1.9, 0.08, 0.4) * 0.8
    out += tone(1.9, 80, 35, 0.3) * fade(1.9, 0.02, 0.4)
    return crush(out, 1.4)


def shutters():
    """The Gazer blinks: five steel shutters drop one after the other, something is wound up behind them,
    and they go back up. EyeLook moves them at these times."""
    out = np.zeros(int(1.9 * RATE))
    put_once(out, noise(0.3, 500, 2200) * fade(0.3, 0.05, 0.12), 0.0, 0.25)
    for i in range(5):
        put_once(out, plate(rng.uniform(0.95, 1.05) * (620 - 70 * i), 0.22, 0.03, 2600), 0.048 * (i + 1), 0.6 + 0.1 * i)
    put_once(out, weight(0.3, 80, 500, 0.04), 0.24, 0.8)
    at = 0.45
    while at < 1.25:                              # a ratchet that hurries
        put_once(out, plate(rng.uniform(850, 950), 0.05, 0.008, 2400), at, 0.22)
        at += 0.105 - 0.055 * at
    put_once(out, noise(0.3, 700, 2600) * fade(0.3, 0.1, 0.08), 1.33, 0.2)
    for i in range(5):
        put_once(out, plate(rng.uniform(0.95, 1.05) * (400 + 80 * i), 0.18, 0.022, 2600), 1.36 + 0.048 * i, 0.5)
    return crush(out, 1.4)


def shutters_close():
    return deepened(shutters, 70, 0.08, 0.5)


def switch():
    """The picture and the sound change over to another microphone."""
    out = noise(0.14, 1200, 7000) * fade(0.14, 0.001, 0.03)
    out[: int(0.02 * RATE)] += tone(0.02, 1500, shape="square") * 0.6
    return out


# Shots that say who fires them.

def gather(make, count, spread, length, drive=1.2):
    """Several at once as one longer sound."""
    out = np.zeros(int(length * RATE))
    for _ in range(count):
        put_once(out, make(), rng.uniform(0, spread), rng.uniform(0.5, 1.0))
    return crush(out / np.max(np.abs(out)), drive)


def sling():
    out = noise(0.3, 500, 1700) * np.sin(np.pi * seconds(0.3) / 0.3) ** 2 * 0.7
    put_once(out, noise(0.05, 700, 2500) * fade(0.05, 0.001, 0.01), 0.16, 1.0)
    return out


def heave():
    """An acid sac is torn off and thrown."""
    out = noise(0.45, 250, 1500) * fade(0.45, 0.03, 0.06) * 0.8
    out += tone(0.45, 140, 330, 0.12) * fade(0.45, 0.05, 0.07) * 1.2
    for _ in range(6):
        put_once(out, tone(0.05, 380, 760, 0.03) * fade(0.05, 0.006, 0.013),
                 rng.uniform(0.05, 0.35), 0.6)
    return out


# The same from up close, for the direct feed: a crack that hits, a chest full of bass, and the
# ground that answers. The drone's microphone could take in none of that.

def blast(length, crack, punch, boom, tail, bright=9000):
    """Crack: how sharp it begins. Punch: (loudness, pitch, decay) of the blow. Boom: the same of
    what rolls after it. Tail: (loudness, decay) of the echo."""
    snap = noise(length, 1500, bright) * fade(length, 0.0002, 0.009) * 0.5
    snap += noise(length, 400, 3500) * fade(length, 0.0004, 0.028) * 0.35
    loudness, pitch, decay = punch
    out = crush(tone(length, pitch * 4, pitch, 0.012) * fade(length, 0.0004, decay), 2.2) * loudness
    loudness, pitch, decay = boom
    # Overtones, so that small speakers have some of it too.
    low = tone(length, pitch * 1.7, pitch, 0.09)
    out += (low + 0.35 * low ** 3 + 0.2 * np.abs(low)) * fade(length, 0.012, decay) * loudness
    loudness, decay = tail
    out += noise(length, 60, 700) * fade(length, 0.03, decay) * loudness
    # On top, or the bass would flatten it.
    return crush(out - np.mean(out), 1.7) + snap * crack


def explosion_close():
    out = blast(2.6, 1.9, (2.1, rng.uniform(50, 58), 0.13), (2.0, 34, 0.42), (0.7, 0.45), 8000)
    for _ in range(26):
        at = rng.uniform(0.25, 1.7)
        put_once(out, noise(0.05, 500, 5000) * fade(0.05, 0.0005, 0.01), at,
                 rng.uniform(0.04, 0.2) * (1.0 - at / 2.2))
    return out


def burst_close():
    out = blast(1.1, 1.0, (1.8, rng.uniform(75, 88), 0.08), (1.3, 45, 0.18), (0.4, 0.14), 4500)
    for _ in range(12):
        put_once(out, tone(0.06, rng.uniform(250, 700), 150, 0.02) * fade(0.06, 0.002, 0.016),
                 rng.uniform(0.08, 0.6), 0.2)
    return out


def landing_close():
    return blast(0.8, 0.9, (1.8, rng.uniform(66, 75), 0.07), (1.0, 44, 0.13), (0.4, 0.12), 3500)


def collapse_close():
    out = np.zeros(int(2.8 * RATE))
    for i in range(6):
        at = rng.uniform(0, 1.2)
        put_once(out, landing_close(), at, 1.0 - at * 0.5)
    put_once(out, collapse(), 0.05, 0.7)
    put_once(out, tone(2.2, 60, 29, 0.4) * fade(2.2, 0.05, 0.5), 0.1, 1.2)
    return crush(out, 1.3)


# Blows by hand: what somebody strikes with. What it hits is heard as well. The hit comes at the very
# beginning, because the sound starts when the blow lands.

def claw():
    """A hydraulic claw closes on armor, and goes on closing."""
    out = np.zeros(int(0.5 * RATE))
    put_once(out, plate(rng.uniform(300, 420), 0.24, 0.045, 2400), 0.0, 0.9)
    put_once(out, weight(0.2, 90, 550, 0.03), 0.0, 0.9)
    put_once(out, crumple(0.42, rng.uniform(300, 420), 15, 2200), 0.02, 1.1)
    return crush(out, 1.5)


def claw_many():
    return gather(claw, 5, 0.4, 0.9)


def slash():
    """Long claws are dragged across plate."""
    out = np.zeros(int(0.32 * RATE))
    put_once(out, plate(rng.uniform(550, 800), 0.14, 0.025, 2600), 0.0, 0.8)
    put_once(out, weight(0.12, 120, 700, 0.015), 0.0, 0.6)
    length = rng.uniform(0.14, 0.2)
    scrape = sum(noise(length, f, f * 1.12) for f in rng.uniform(900, 2500, 4)) * 0.3
    stutter = np.abs(noise(length, 40, 160))
    put_once(out, scrape * stutter * fade(length, 0.01, 0.06), 0.012, 0.7)
    return crush(out, 1.3)


def slash_many():
    return gather(slash, 6, 0.4, 0.75)


def maul():
    """A weight on a pole meets armor, which folds around it."""
    out = np.zeros(int(0.8 * RATE))
    put_once(out, plate(rng.uniform(190, 270), 0.5, 0.09, 2300), 0.0, 1.1)
    put_once(out, weight(0.4, 55, 420, 0.06), 0.0, 1.3)
    put_once(out, crumple(0.55, rng.uniform(230, 330), 18, 2000), 0.02, 1.2)
    return crush(out, 1.7)


def maul_many():
    return gather(maul, 4, 0.45, 1.1)


def shield():
    """A wall of plate is pushed into somebody, and scrapes along."""
    out = np.zeros(int(0.55 * RATE))
    put_once(out, plate(rng.uniform(170, 230), 0.4, 0.07, 1900), 0.0, 1.1)
    put_once(out, weight(0.3, 70, 450, 0.045), 0.0, 1.0)
    put_once(out, crumple(0.45, rng.uniform(240, 340), 10, 1800), 0.03, 0.9)
    return crush(out, 1.5)


def slam():
    """A limb as large as a tree flattens whatever stood there."""
    out = np.zeros(int(1.3 * RATE))
    put_once(out, weight(0.9, 40, 300, 0.14), 0.0, 2.2)
    for _ in range(7):
        put_once(out, plate(rng.uniform(170, 420), 0.35, 0.06, 1900), rng.uniform(0, 0.16),
                 rng.uniform(0.4, 0.9))
    put_once(out, crumple(0.95, 200, 34, 1800), 0.02, 1.5)
    return crush(out, 1.7)


def piston():
    """A steel fist as large as a cart goes through something."""
    out = np.zeros(int(1.1 * RATE))
    put_once(out, plate(rng.uniform(140, 190), 0.8, 0.14, 2100), 0.0, 1.4)
    put_once(out, weight(0.6, 45, 350, 0.09), 0.0, 1.8)
    put_once(out, crumple(0.8, 210, 26, 2000), 0.02, 1.4)
    return crush(out, 1.7)


def spear():
    """A bronze point goes through a plate."""
    out = weight(0.24, 130, 700, 0.014) * 0.6
    put_once(out, plate(rng.uniform(600, 850), 0.16, 0.03, 2700), 0.0, 1.0)
    put_once(out, crumple(0.14, rng.uniform(600, 900), 4, 2400), 0.015, 0.5)
    return crush(out, 1.2)


def spear_many():
    return gather(spear, 6, 0.4, 0.65)


def sword():
    """A blade bites into armor and grates on the way out."""
    out = np.zeros(int(0.3 * RATE))
    put_once(out, plate(rng.uniform(520, 760), 0.24, 0.05, 3000), 0.0, 1.0)
    put_once(out, weight(0.12, 120, 650, 0.016), 0.0, 0.6)
    length = rng.uniform(0.09, 0.14)
    grate = sum(noise(length, f, f * 1.15) for f in rng.uniform(1100, 2700, 3)) * 0.3
    put_once(out, grate * np.abs(noise(length, 50, 200)) * fade(length, 0.015, 0.04), 0.03, 0.5)
    return crush(out, 1.2)


def sword_many():
    return gather(sword, 6, 0.42, 0.75)


def butt():
    """The wrong end of a rifle, or a wrench, on a helmet."""
    out = weight(0.22, 120, 650, 0.016) * 0.8
    put_once(out, plate(rng.uniform(420, 620), 0.18, 0.03, 2100), 0.0, 1.0)
    put_once(out, crumple(0.12, 500, 3, 1800), 0.015, 0.4)
    return crush(out, 1.2)


def butt_many():
    return gather(butt, 6, 0.4, 0.65)


def gears():
    """A clockwork arm hits, grinds, and winds up again."""
    out = np.zeros(int(0.8 * RATE))
    put_once(out, plate(rng.uniform(210, 290), 0.45, 0.08, 2300), 0.0, 1.1)
    put_once(out, weight(0.3, 70, 450, 0.045), 0.0, 1.1)
    put_once(out, crumple(0.5, 300, 15, 2200), 0.02, 1.0)
    at = 0.35
    for _ in range(5):
        put_once(out, plate(800, 0.05, 0.008, 2200), at, 0.3)
        at += rng.uniform(0.03, 0.07)
    return crush(out, 1.6)


def gears_many():
    return gather(gears, 4, 0.4, 1.1)


def lance():
    """Wood splinters on armor, and the hooves go on."""
    out = np.zeros(int(0.8 * RATE))
    for at, loudness in [(0.3, 0.5), (0.41, 0.4), (0.51, 0.3)]:
        put_once(out, band(hoof(), 60, 1100), at, loudness)
    put_once(out, plate(rng.uniform(280, 380), 0.4, 0.06, 2500), 0.0, 1.1)
    put_once(out, weight(0.3, 70, 450, 0.05), 0.0, 1.1)
    put_once(out, crumple(0.45, 320, 12, 2200), 0.02, 0.9)
    for _ in range(9):
        f = rng.uniform(500, 1500)
        put_once(out, noise(0.04, f, f * 1.8) * fade(0.04, 0.0008, 0.009),
                 rng.exponential(0.07), rng.uniform(0.2, 0.45))
    return crush(out, 1.4)


def ram():
    """An iron head on a tree trunk goes into a gate, and the gate gives."""
    out = weight(1.0, 45, 330, 0.1) * 2.0
    put_once(out, plate(rng.uniform(150, 200), 0.7, 0.11, 1600), 0.0, 1.2)
    put_once(out, crumple(0.85, 190, 22, 1600), 0.03, 1.3)
    for _ in range(8):
        f = rng.uniform(250, 900)
        put_once(out, noise(0.06, f, f * 1.8) * fade(0.06, 0.001, 0.014),
                 min(rng.exponential(0.15), 0.8), rng.uniform(0.2, 0.45))
    return crush(out, 1.7)


def steam():
    """An iron arm on a boiler hits, and lets off pressure."""
    out = np.zeros(int(0.8 * RATE))
    put_once(out, plate(rng.uniform(180, 260), 0.5, 0.08, 2000), 0.0, 1.1)
    put_once(out, weight(0.35, 65, 420, 0.05), 0.0, 1.2)
    put_once(out, crumple(0.5, 270, 15, 1900), 0.02, 1.1)
    put_once(out, noise(0.4, 400, 1700) * fade(0.4, 0.04, 0.09), 0.06, 0.12)
    return crush(out, 1.5)


def steam_many():
    return gather(steam, 4, 0.4, 1.1)


# The same for the direct feed of whoever strikes: what the drone's microphone can't take in.

def depth(length, low, decay):
    """The deep end of a blow. Several low notes that don't fit together and don't fall, because a low
    note that falls is a drum."""
    t = seconds(length)
    out = sum(np.sin(2 * np.pi * low * ratio * rng.uniform(0.92, 1.08) * t + rng.uniform(-0.5, 0.5))
              * share for ratio, share in [(1.0, 1.0), (1.37, 0.8), (1.83, 0.6), (2.6, 0.4)])
    out += noise(length, low, low * 4.0) * 0.5
    return out * fade(length, 0.002, decay) / 2.0


def deepened(make, low, decay, loudness):
    top = make()
    out = np.zeros(max(len(top), int(decay * 5.0 * RATE)))
    put_once(out, top / np.max(np.abs(top)), 0.0, 1.0)
    put_once(out, depth(len(out) / RATE, low * rng.uniform(0.88, 1.12), decay), 0.0, loudness)
    return crush(out, 1.4)


def claw_close():
    return deepened(claw, 62, 0.1, 1.5)


def slash_close():
    return deepened(slash, 80, 0.05, 1.1)


def maul_close():
    return deepened(maul, 46, 0.17, 1.9)


def shield_close():
    return deepened(shield, 54, 0.13, 1.7)


def slam_close():
    return deepened(slam, 34, 0.3, 2.4)


def piston_close():
    return deepened(piston, 38, 0.24, 2.2)


def spear_close():
    return deepened(spear, 82, 0.05, 1.1)


def sword_close():
    return deepened(sword, 74, 0.06, 1.2)


def butt_close():
    return deepened(butt, 72, 0.06, 1.3)


def gears_close():
    return deepened(gears, 50, 0.14, 1.7)


def lance_close():
    return deepened(lance, 54, 0.13, 1.7)


def ram_close():
    return deepened(ram, 38, 0.24, 2.2)


def steam_close():
    return deepened(steam, 48, 0.15, 1.8)


# Steps. Those of the giants are always heard, the others only of whoever is selected.

def servo_step(size=1.0):
    """A geared motor hums as the leg swings, and a heavy metal foot comes down. The motor is low and
    soft: a high one squeaks."""
    swing = 0.24 * size ** 0.4
    t = seconds(swing)
    bend = 1.0 + 0.3 * np.sin(np.pi * t / swing)
    phase = np.cumsum(rng.uniform(125, 135) / size ** 0.4 * bend) / RATE
    hum = np.sin(2 * np.pi * phase) + 0.6 * np.sin(2 * np.pi * phase * 2) + 0.35 * np.sin(
        2 * np.pi * phase * 3 + 0.8 * np.sin(2 * np.pi * phase))
    # The teeth of the gears, more of a rattle than a note.
    hum *= 0.75 + 0.25 * np.sin(2 * np.pi * phase / 3)
    hum = band(hum + noise(swing, 200, 700) * 0.12, 90, 800) * np.sin(np.pi * t / swing)
    foot = metal_foot(size)
    out = np.zeros(int((swing + 0.01) * RATE) + len(foot))
    put_once(out, hum, 0.0, 0.5)
    put_once(out, foot, swing - 0.02)
    return out


def metal_foot(size=1.0):
    out = ring_of(rng.uniform(170, 195) / size ** 0.7, [1.0, 1.51, 2.37], 0.5, 0.06) * 0.9
    out += tone(0.5, 115 / size ** 0.4, 40, 0.045) * fade(0.5, 0.001, 0.06 * size ** 0.5) * 0.9
    out += noise(0.5, 120, 900) * fade(0.5, 0.001, 0.025) * 0.9
    return crush(out, 1.3)


def servo_step_large():
    return servo_step(1.5)


def servo_step_huge():
    return servo_step(2.2)


def giant_foot():
    """One of several giants: only the foot."""
    return metal_foot(1.6)


def step_claws():
    """Three claws, one after the other, and the pad behind them."""
    out = np.zeros(int(0.14 * RATE))
    for i in range(3):
        f = rng.uniform(520, 950)
        put_once(out, noise(0.025, f, f * 1.4) * fade(0.025, 0.001, 0.006),
                 i * rng.uniform(0.009, 0.015), rng.uniform(0.5, 0.9))
    put_once(out, tone(0.09, 165, 85, 0.02) * fade(0.09, 0.002, 0.02), 0.028, 1.0)
    return band(out, 40, 1400, 3.0)


def step_claws_many():
    return gather(step_claws, 6, 0.12, 0.27)


def step_wet():
    """A bare foot that sticks a little."""
    out = noise(0.18, 130, 620) * fade(0.18, 0.004, 0.024) * 0.7
    out += tone(0.18, 140, 75, 0.03) * fade(0.18, 0.002, 0.03)
    pitch = rng.uniform(170, 250)
    put_once(out, tone(0.07, pitch, pitch * 1.9, 0.035) * fade(0.07, 0.014, 0.016), 0.06, 0.6)
    return band(out, 40, 850, 3.0)


def step_wet_many():
    return gather(step_wet, 6, 0.14, 0.33)


def step_walker():
    """A metal leg with a small motor, on soft ground."""
    out = np.zeros(int(0.19 * RATE))
    t = seconds(0.08)
    phase = np.cumsum(rng.uniform(190, 220) * (1.0 + 3.0 * t)) / RATE
    zip_up = np.sin(2 * np.pi * phase) + 0.4 * np.sin(2 * np.pi * phase * 2)
    put_once(out, zip_up * np.sin(np.pi * t / 0.08), 0.0, 0.25)
    put_once(out, clank(rng.uniform(250, 300), 0.1, 0.018, 750), 0.07, 0.6)
    put_once(out, tone(0.11, 190, 90, 0.022) * fade(0.11, 0.002, 0.025), 0.07, 1.0)
    return band(out, 40, 950, 3.0)


def step_walker_many():
    return gather(step_walker, 5, 0.12, 0.3)


def step_wheel():
    """A turn of an axle: a rumble, and a tooth of the ratchet."""
    length = 0.42
    shape = np.sin(np.pi * seconds(length) / length)
    out = noise(length, 70, 260) * shape * 0.6
    for i in range(3):
        put_once(out, clank(rng.uniform(260, 330), 0.06, 0.01, 750),
                 0.05 + i * 0.12, rng.uniform(0.4, 0.7))
    pitch = rng.uniform(150, 200)
    out += band(tone(length, pitch, pitch * 1.2, 0.2, "saw"), 150, 550) * shape ** 2 * 0.12
    return band(out, 40, 850, 3.0)


def step_wheel_many():
    return gather(step_wheel, 4, 0.15, 0.6)


# What one walks through. In water it is heard instead of the step.

def bubble(low, high, length):
    """Air that comes up: a small note that rises. The tighter the fluid, the slower."""
    return tone(length, low, high, length * 0.7) * fade(length, length * 0.25, length * 0.28)


def slosh(size=1.0):
    """A leg pushes through water: it swells, folds over behind the leg, and drips."""
    length = 0.62 * size ** 0.35
    t = seconds(length)
    push = np.sin(np.pi * np.minimum(t / (length * 0.72), 1.0)) ** 1.6
    lapping = 0.35 + np.abs(noise(length, 5, 22)) ** 1.3
    out = noise(length, 190 / size ** 0.5, 1250 / size ** 0.4) * push * lapping * 0.5
    # The lighter part of it comes later, where the water folds over.
    late = np.exp(-((t - length * 0.42) / (length * 0.16)) ** 2)
    out += noise(length, 900, 2600) * late * np.abs(noise(length, 12, 60)) * 0.32
    out += noise(length, 60, 240 / size ** 0.4) * push * 0.28 * size ** 0.5
    for _ in range(rng.integers(5, 9)):
        low = rng.uniform(260, 620) / size ** 0.4
        put_once(out, bubble(low, low * rng.uniform(1.4, 2.1), rng.uniform(0.035, 0.07)),
                 length * rng.uniform(0.25, 0.85), rng.uniform(0.12, 0.38))
    return crush(out, 1.1)


def slosh_many():
    """Several at once, or one who is large."""
    out = gather(lambda: slosh(1.5), 4, 0.28, 1.05)
    return out + weight(1.05, 50, 230, 0.12) * 0.9


def goo(size=1.0):
    """A foot goes into something thick and comes out again: a slap, a slow squelch, and a suck that
    lets go. No spray, and hardly anything high."""
    length = 0.66 * size ** 0.35
    out = noise(length, 90 / size ** 0.4, 460 / size ** 0.4) * fade(length, 0.006, 0.03) * 0.55
    # It closes around the foot in slow gulps.
    gulps = np.abs(noise(length, 4, 17)) ** 1.8
    out += noise(length, 150 / size ** 0.4, 820 / size ** 0.3) * gulps * fade(length, 0.07, 0.17) * 0.5
    # Sticky: small films tear, close together.
    pull = length * 0.5
    for _ in range(rng.integers(12, 20)):
        put_once(out, noise(0.014, 500, 1900) * fade(0.014, 0.001, 0.003),
                 pull * rng.uniform(0.4, 1.15), rng.uniform(0.05, 0.16))
    for _ in range(3):
        low = rng.uniform(95, 190) / size ** 0.4
        put_once(out, bubble(low, low * rng.uniform(1.8, 2.8), rng.uniform(0.09, 0.15)),
                 length * rng.uniform(0.12, 0.45), rng.uniform(0.3, 0.55))
    # And it lets go.
    low = rng.uniform(130, 180) / size ** 0.4
    put_once(out, bubble(low, low * 3.2, 0.13), pull, 0.8)
    put_once(out, noise(0.05, 250, 1100) * fade(0.05, 0.002, 0.012), pull + 0.055, 0.4)
    return crush(out, 1.4)


def goo_many():
    out = gather(lambda: goo(1.5), 4, 0.3, 1.1)
    return out + weight(1.1, 45, 200, 0.12) * 0.9


# Deaths: what is left of somebody falls down.

def death_city():
    """A bronze shield rolls away."""
    out = np.zeros(int(0.75 * RATE))
    put_once(out, death(), 0.0, 1.0)
    pitch = rng.uniform(1050, 1350)
    for i, at in enumerate([0.14, 0.27, 0.37, 0.44, 0.49]):
        put_once(out, ring_of(pitch, [1.0, 1.48, 2.1], 0.2, 0.05), at, 0.5 * 0.75 ** i)
    return out


def death_kingdom():
    """Mail falls in a heap."""
    out = np.zeros(int(0.6 * RATE))
    put_once(out, death(), 0.0, 1.0)
    for _ in range(30):
        f = rng.uniform(2800, 5500)
        put_once(out, noise(0.03, f, f * 1.3) * fade(0.03, 0.001, 0.008),
                 0.12 + abs(rng.normal(0, 0.08)), rng.uniform(0.1, 0.4))
    return out


def death_industry():
    """Boots, and a rifle on the ground."""
    out = np.zeros(int(0.55 * RATE))
    put_once(out, death(), 0.0, 1.0)
    for at, loudness in [(0.2, 0.9), (0.29, 0.5)]:
        put_once(out, butt(), at, loudness * 0.6)
    return out


def death_clockwork():
    """A spring that nothing holds any more, and gears in all directions."""
    out = np.zeros(int(1.3 * RATE))
    put_once(out, noise(0.4, 80, 900) * fade(0.4, 0.002, 0.08), 0.0, 1.0)
    whirr = tone(0.8, 1500, 260, 0.3, "saw") * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * seconds(0.8)))
    put_once(out, band(whirr, 300, 3500) * fade(0.8, 0.01, 0.25), 0.05, 0.8)
    for _ in range(14):
        put_once(out, ring_of(rng.uniform(900, 2800), [1.0, 1.7, 2.6], 0.15, 0.03),
                 rng.uniform(0.1, 1.0), rng.uniform(0.2, 0.7))
    return crush(out, 1.2)


def death_horse():
    """It cries out, and goes down with everything on it."""
    out = np.zeros(int(1.1 * RATE))
    shake = 1.0 + 0.13 * np.sin(2 * np.pi * 13 * seconds(0.6))
    slide = np.linspace(1050, 520, len(shake)) * shake
    cry = 2.0 * (np.cumsum(slide) / RATE % 1.0) - 1.0
    cry = band(cry + noise(0.6, 900, 3000) * 0.3, 700, 3200)
    put_once(out, cry * np.sin(np.pi * seconds(0.6) / 0.6) ** 0.6, 0.0, 0.9)
    put_once(out, noise(0.4, 60, 600) * fade(0.4, 0.003, 0.09), 0.5, 1.2)
    for _ in range(9):
        put_once(out, ring_of(rng.uniform(1500, 3000), [1.0, 1.5], 0.1, 0.025),
                 rng.uniform(0.5, 0.8), 0.35)
    return crush(out, 1.2)


def death_timber():
    """Beams break under a roof."""
    out = np.zeros(int(1.4 * RATE))
    for _ in range(22):
        at = rng.uniform(0, 0.9)
        put_once(out, noise(0.06, 500, 2600) * fade(0.06, 0.0008, 0.012), at,
                 rng.uniform(0.4, 1.0) * (1.0 - at * 0.6))
    put_once(out, noise(1.0, 60, 500) * fade(1.0, 0.01, 0.2), 0.25, 1.1)
    return crush(out, 1.3)


def death_boiler():
    """The pressure finds a way out."""
    out = noise(1.5, 1400, 7000) * fade(1.5, 0.02, 0.35) * 0.6
    out += tone(1.5, 1900, 700, 0.6) * fade(1.5, 0.02, 0.3) * 0.25
    put_once(out, tone(0.6, 130, 42, 0.07) * fade(0.6, 0.001, 0.14), 0.0, 1.8)
    put_once(out, ring_of(260, [1.0, 1.51, 2.76, 3.9], 0.8, 0.18), 0.0, 0.9)
    return crush(out, 1.3)


ONCE = [squish, squish_many, squish_close, squish_afar, ping, ping_many, ping_close, ping_afar,
        chip, chip_many, chip_close, chip_afar, splinter, splinter_many, splinter_close, splinter_afar, flap,
        crackle, bow, spit, beam, landing, knock, knock_heavy, clash, clash_heavy, death,
        death_heavy, explosion, burst, collapse, shutters, shutters_close, switch, sling, heave, claw, claw_many, slash,
        slash_many, maul, maul_many, shield, slam, piston, spear, spear_many, sword, sword_many,
        butt, butt_many, gears, gears_many, lance, ram, steam, steam_many, servo_step,
        servo_step_large, servo_step_huge, giant_foot, step_claws, step_claws_many, step_wet,
        step_wet_many, slosh, slosh_many, goo, goo_many, step_walker, step_walker_many, step_wheel, step_wheel_many, death_city,
        death_kingdom, death_industry, death_clockwork, death_horse, death_timber, death_boiler,
        explosion_close, burst_close, landing_close, collapse_close, claw_close, slash_close,
        maul_close, shield_close, slam_close, piston_close, spear_close, sword_close, butt_close,
        gears_close, lance_close, ram_close, steam_close]


BLOWS = [squish, squish_many, squish_close, squish_afar, ping, ping_many, ping_close, ping_afar,
         chip, chip_many, chip_close, chip_afar, splinter, splinter_many, splinter_close, splinter_afar, flap,
         knock, knock_heavy, clash, clash_heavy, claw, claw_many, slash, slash_many, maul,
         maul_many, shield, slam, piston, spear, spear_many, sword, sword_many, butt, butt_many,
         gears, gears_many, lance, ram, steam, steam_many, claw_close, slash_close, maul_close,
         shield_close, slam_close, piston_close, spear_close, sword_close, butt_close, gears_close,
         lance_close, ram_close, steam_close, slosh, slosh_many, goo, goo_many]


# --- Alerts ------------------------------------------------------------------------------------
# Notes with a rhythm, because nothing in a fight has one. Each differs from the others in both.

def melody(notes, shape="square", length=None):
    total = length or max(at + long for at, long, _, _ in notes) + 0.12
    out = np.zeros(int(total * RATE))
    for at, long, start, end in notes:
        note = band(tone(long, start, end, long * 0.5, shape), 250, 5000)
        note += tone(long, start, end, long * 0.5) * 0.6
        put_once(out, note * np.minimum(fade(long, 0.004, long * 1.5), 1.0), at)
    return out


def alert_attack():
    """Two quick knocks, twice."""
    return melody([(t, 0.07, 1320, 1320) for t in (0.0, 0.11, 0.36, 0.47)])


def alert_home():
    """The same, more of it and higher: the Town Hall."""
    return melody([(i * 0.1, 0.07, 1320 if i % 2 else 1760, None) for i in range(10)])


def alert_breach():
    """Falls three times."""
    return melody([(i * 0.28, 0.24, 1250, 560) for i in range(3)], "saw")


def alert_lost():
    """A pulse that stops."""
    return melody([(0.0, 0.07, 990, 990), (0.22, 0.07, 990, 990), (0.44, 0.6, 660, 640)])


def alert_wave():
    """A horn, far off, that rises."""
    return melody([(0.0, 0.7, 330, 392), (0.75, 1.3, 392, 523)], "saw")


def alert_fire():
    return melody([(i * 0.09, 0.09, 880 if i % 2 else 1100, None) for i in range(8)], "sine")


ALERTS = [alert_attack, alert_home, alert_breach, alert_lost, alert_wave, alert_fire]


# --- Whoever talks to the player ---------------------------------------------------------------

def comms_open():
    """The quartermaster picks up the receiver: a soft click, a breath through the line, and two low
    reeds that lean into each other. Nothing in it is sudden, because it is no alarm."""
    out = np.zeros(int(0.62 * RATE))
    put_once(out, noise(0.02, 300, 1800) * fade(0.02, 0.002, 0.005), 0.0, 0.10)
    put_once(out, noise(0.4, 400, 1500) * np.sin(np.pi * seconds(0.4) / 0.4) ** 2, 0.02, 0.05)
    for at, pitch, loudness in ((0.05, 294.0, 0.5), (0.19, 392.0, 0.6)):
        t = seconds(0.42)
        reed = sum(np.sin(2 * np.pi * pitch * n * t + 0.25 * np.sin(2 * np.pi * 5.0 * t)) / n ** 1.8
                   for n in range(1, 6))
        put_once(out, reed * fade(0.42, 0.035, 0.12), at, loudness)
    return band(out, 180, 2400)


def chitter():
    """A syllable of the quartermaster: small jaws that click so fast that it nearly has a pitch, in
    a mouth that opens or closes."""
    length = rng.uniform(0.055, 0.075)
    t = seconds(length)
    out = np.zeros(len(t))
    pitch = rng.uniform(150, 235)
    slide = rng.uniform(-0.25, 0.3)
    at = 0.0
    while at < length - 0.004:
        click = noise(0.005, 700, 4200) * fade(0.005, 0.0004, 0.0011)
        put_once(out, click, at, rng.uniform(0.7, 1.0))
        at += 1.0 / (pitch * (1.0 + slide * at / length)) * rng.uniform(0.93, 1.07)
    start, end = rng.uniform(550, 1000), rng.uniform(550, 1000)
    move = t / length
    opened = band(out, start * 0.7, start * 1.4) * (1 - move) + band(out, end * 0.7, end * 1.4) * move
    second = rng.uniform(1500, 2500)
    mix = opened + band(out, second * 0.85, second * 1.15) * 0.55 + band(out, 2800, 4200) * 0.08
    shape = np.minimum(t / 0.006, 1.0) * np.minimum((length - t) / 0.018, 1.0)
    return band(mix * shape, 250, 4000)


COMMS = [comms_open, chitter]


# --- Files -------------------------------------------------------------------------------------

def write(name, signal, is_loop=False):
    data = (np.clip(signal, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16)
    chunks += b"data" + struct.pack("<I", len(data)) + data
    if is_loop:
        # Tells Godot, which detects it when it imports the file, that all of it repeats.
        chunks += b"smpl" + struct.pack(
            "<I15I", 60, 0, 0, 1000000000 // RATE, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(signal) - 1, 0, 0)
    with open(os.path.join(FOLDER, name + ".wav"), "wb") as file:
        file.write(b"RIFF" + struct.pack("<I", len(chunks) + 4) + b"WAVE" + chunks)


def main():
    global rng
    wanted = with_kin(sys.argv[1:])
    os.makedirs(FOLDER, exist_ok=True)
    for make in LOOPS + ONCE + ALERTS + COMMS:
        name = make.__name__
        if wanted and name not in wanted:
            continue
        variants = VARIANTS if make in ONCE and make is not switch else 1
        if make in BLOWS:
            variants = VARIANTS_OF_BLOWS
        elif make is crackle:
            variants = VARIANTS_OF_CRACKLE
        elif make is chitter:
            variants = VARIANTS_OF_CHITTER
        for i in range(variants):
            rng = np.random.default_rng(zlib.crc32(name.encode()) + i)
            signal = make()
            if make not in LOOPS:
                signal = signal / np.max(np.abs(signal)) * 0.9
            write(name + (f"_{i + 1}" if variants > 1 else ""), signal, make in LOOPS)
        print(name)
    stack_them(wanted)
    shape_them(wanted)


STACKER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "stacker")
SHAPER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "shaper")


def shapes():
    """All (name, shape) of all rounds."""
    found = []
    for path in sorted(glob.glob(os.path.join(SHAPER, "rounds", "*.json"))):
        with open(path) as file:
            found += json.load(file).items()
    return found


def with_kin(names):
    """Shaped sounds can be made from each other, so those are made anew together."""
    names = set(names)
    while names:
        more = set(names)
        for name, shape in shapes():
            kin = {name, shape.get("base", name), shape["settings"].get("other") or name}
            if kin & more:
                more |= kin
        if more == names:
            break
        names = more
    return sorted(names)


def stack_them(names):
    """Guns, marches and footsteps, built from the several things that happen in them."""
    with open(os.path.join(STACKER, "game_sounds.json")) as file:
        known = set(json.load(file))
    names = sorted(known & set(names or known))
    if names:
        subprocess.run(["node", os.path.join(STACKER, "make.js"), *names], check=True)


def shape_them(names):
    """What Evan changed on the page of art/shaper goes on top."""
    known = {name for name, _ in shapes()}
    names = sorted(known & set(names or known))
    if names:
        subprocess.run(["node", os.path.join(SHAPER, "apply.js"), *names], check=True)


main()
