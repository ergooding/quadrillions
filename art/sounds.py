"""Makes the sounds of the game out of noise and simple waves, and writes them to resources/sounds/.

    python3 art/sounds.py            # all of them
    python3 art/sounds.py gun roar   # only those

It needs Python and numpy, not Blender. These are stand-ins, to find out how a battle should be
mixed. A better sound replaces one by taking its file name. What plays when, and how loud, is in
resources/sound_data/, and the rules are in scripts/sound/CLAUDE.md.

Every sound comes out the same as long as its function does, because each has a seed of its own.
Loops are made in a ring: whatever runs over the end goes on at the beginning, so nothing clicks.
"""
import os
import struct
import sys
import zlib

import numpy as np

RATE = 32000
FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "sounds")
LOOP_SECONDS = 7.0
VARIANTS = 3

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


def hoof(loudness=1.0):
    out = tone(0.09, rng.uniform(230, 300), 110, 0.02) * fade(0.09, 0.001, 0.018)
    return (out + noise(0.09, 500, 1800) * fade(0.09, 0.001, 0.008) * 0.5) * loudness


def gallop(into, at, rounds, loudness=1.0):
    for i in range(rounds):
        for later, share in [(0.0, 0.7), (0.11, 0.8), (0.21, 1.0)]:
            put(into, hoof(share), at + i * 0.46 + later, loudness)


MOUTHS = [
    [(520, 1.0), (1050, 0.7), (2400, 0.25)],
    [(400, 1.0), (850, 0.8), (2200, 0.2)],
    [(650, 1.0), (1250, 0.8), (2700, 0.3)],
]


# --- Loops -------------------------------------------------------------------------------------

def ring():
    return np.zeros(int(LOOP_SECONDS * RATE))


def march(steps, low, high, length, loudness=1.0):
    """Many feet that don't keep time, each a short noise in a band."""
    out = ring()
    for _ in range(steps):
        f = rng.uniform(low, high)
        put(out, noise(length, f, f * 2.2) * fade(length, 0.002, length * 0.25),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(0.3, 1.0) * loudness)
    return out


def small_talk(out, count, low, high, loudness=0.35):
    for _ in range(count):
        pitch = rng.uniform(low, high)
        put(out, voice(rng.uniform(0.1, 0.22), pitch, pitch * 0.8, MOUTHS[rng.integers(3)]),
            rng.uniform(0, LOOP_SECONDS), loudness)


def march_city():
    """Sandals, bronze against bronze, and one drum for all."""
    out = march(260, 500, 1500, 0.05)
    for _ in range(46):
        put(out, ring_of(rng.uniform(1500, 2600), [1.0, 1.48, 2.1], 0.3, 0.07),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(0.1, 0.4))
    for i in range(14):
        put(out, tone(0.25, 170, 95, 0.05) * fade(0.25, 0.002, 0.07), i * LOOP_SECONDS / 14,
            1.6 if i % 2 == 0 else 0.8)
    small_talk(out, 10, 170, 300)
    return level(out, 0.13)


def march_kingdom():
    """Mail that jingles, leather, and horses among them."""
    out = march(190, 250, 800, 0.06)
    for _ in range(420):
        f = rng.uniform(3200, 6000)
        put(out, noise(0.03, f, f * 1.3) * fade(0.03, 0.001, 0.008),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(0.1, 0.45))
    for _ in range(5):
        gallop(out, rng.uniform(0, LOOP_SECONDS), 5, rng.uniform(0.5, 0.9))
    small_talk(out, 10, 130, 230)
    return level(out, 0.13)


def march_industry():
    """Boots in step, and engines that chug along."""
    t = seconds(LOOP_SECONDS)
    out = ring()
    beats = 14
    for i in range(beats):
        for _ in range(9):
            put(out, noise(0.07, 160, 900) * fade(0.07, 0.002, 0.02),
                i * LOOP_SECONDS / beats + abs(rng.normal(0, 0.018)), rng.uniform(0.4, 0.9))
    chugs = 44
    for i in range(chugs):
        put(out, noise(0.12, 90, 420) * fade(0.12, 0.004, 0.03), i * LOOP_SECONDS / chugs,
            0.9 if i % 4 == 0 else 0.5)
    out += np.sin(2 * np.pi * round(62 * LOOP_SECONDS) * t / LOOP_SECONDS) * 0.12
    small_talk(out, 8, 110, 200)
    return level(out, 0.13)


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


def machine():
    """A building of the player's from inside: current, and a slow pump."""
    t = seconds(LOOP_SECONDS)
    out = ring()
    for harmonic, loudness in [(1, 1.0), (2, 0.6), (3, 0.45), (4, 0.2), (7, 0.12)]:
        turns = round(55 * harmonic * LOOP_SECONDS)
        out += np.sin(2 * np.pi * turns * t / LOOP_SECONDS + harmonic) * loudness
    beats = 5
    for i in range(beats):
        at = i * LOOP_SECONDS / beats
        put(out, tone(0.35, 95, 48, 0.08) * fade(0.35, 0.01, 0.1), at, 3.0)
        put(out, noise(0.6, 700, 3500) * fade(0.6, 0.12, 0.15), at + 0.45, 0.5)
    return level(out, 0.12)


def breath():
    """A unit of the player's: a respirator, a pulse and a joint that needs oil."""
    out = ring()
    for i in range(2):
        at = i * LOOP_SECONDS / 2
        put(out, noise(1.1, 700, 2600) * np.sin(np.pi * seconds(1.1) / 1.1) ** 2, at, 0.6)
        put(out, noise(1.4, 250, 1300) * np.sin(np.pi * seconds(1.4) / 1.4) ** 2, at + 1.4, 0.9)
        put(out, tone(0.3, 900, 1300, 0.2, "saw") * fade(0.3, 0.1, 0.08), at + 2.9, 0.12)
    beats = 8
    for i in range(beats):
        for later, loudness in [(0.0, 1.0), (0.2, 0.7)]:
            put(out, tone(0.16, 80, 45, 0.04) * fade(0.16, 0.008, 0.04),
                i * LOOP_SECONDS / beats + later, 3.0 * loudness)
    return level(out, 0.11)


def murmur():
    """A local from close by."""
    out = ring()
    at = 0.2
    while at < LOOP_SECONDS - 0.4:
        for _ in range(rng.integers(2, 6)):
            pitch = rng.uniform(150, 210)
            length = rng.uniform(0.1, 0.24)
            put(out, voice(length, pitch, pitch * rng.uniform(0.85, 1.1), MOUTHS[rng.integers(3)]),
                at, rng.uniform(0.6, 1.0))
            at += length * 0.9
        at += rng.uniform(0.4, 1.1)
    put(out, noise(LOOP_SECONDS, 300, 1500) * 0.04, 0.0)
    return level(out, 0.1)


# What is heard of the selected thing. Shorter, because there are many of them.
OWN_SECONDS = 4.0


def own_ring():
    return np.zeros(int(OWN_SECONDS * RATE))


def beats_of(count):
    return [i * OWN_SECONDS / count for i in range(count)]


def talk(out, count, low, high, loudness=0.8):
    for _ in range(count):
        pitch = rng.uniform(low, high)
        put(out, voice(rng.uniform(0.1, 0.24), pitch, pitch * rng.uniform(0.85, 1.1),
                       MOUTHS[rng.integers(3)]), rng.uniform(0, OWN_SECONDS), loudness)


def breathe(out, count, length, low, high, loudness=0.8):
    """In and out, count times."""
    for at in beats_of(count):
        shape = np.sin(np.pi * seconds(length) / length) ** 2
        put(out, noise(length, high * 0.6, high * 1.6) * shape, at, loudness * 0.6)
        put(out, noise(length, low, high) * shape, at + OWN_SECONDS / count * 0.48, loudness)


def pulse(out, count, pitch, loudness):
    for at in beats_of(count):
        for later, share in [(0.0, 1.0), (0.2, 0.7)]:
            put(out, tone(0.18, pitch * 1.7, pitch, 0.04) * fade(0.18, 0.008, 0.045), at + later,
                loudness * share)


def own_city():
    """Sandals, a bronze shield that knocks against its strap, and talk."""
    out = own_ring()
    talk(out, 7, 170, 260)
    for at in beats_of(8):
        put(out, noise(0.06, 600, 1800) * fade(0.06, 0.003, 0.015), at, 0.7)
        put(out, ring_of(rng.uniform(1400, 1700), [1.0, 1.48, 2.1], 0.4, 0.1), at + 0.05, 0.22)
    return level(out, 0.1)


def own_kingdom():
    """Mail, leather and talk."""
    out = own_ring()
    talk(out, 7, 130, 200)
    for at in beats_of(7):
        for _ in range(9):
            f = rng.uniform(3000, 5500)
            put(out, noise(0.03, f, f * 1.3) * fade(0.03, 0.001, 0.008),
                at + rng.uniform(0, 0.16), rng.uniform(0.2, 0.6))
        put(out, tone(0.12, 190, 240, 0.1, "saw") * fade(0.12, 0.05, 0.03), at + 0.2, 0.12)
    return level(out, 0.1)


def own_industry():
    """Boots, a buckle, and talk through a scarf."""
    out = own_ring()
    talk(out, 7, 110, 170)
    for at in beats_of(8):
        put(out, noise(0.09, 130, 700) * fade(0.09, 0.002, 0.025), at, 1.0)
        put(out, ring_of(2900, [1.0, 1.7], 0.06, 0.01), at + 0.04, 0.25)
    return level(band(out, 90, 2600), 0.1)


def own_clockwork():
    """Gears that tick, one that is worn, and a spring."""
    out = own_ring()
    for i, at in enumerate(beats_of(32)):
        put(out, ring_of(2300 if i % 2 else 1750, [1.0, 1.7, 2.6], 0.06, 0.012), at,
            1.4 if i % 8 == 0 else 0.7)
    for at in beats_of(4):
        put(out, ring_of(420, [1.0, 1.48, 2.76], 0.5, 0.13), at, 0.8)
        put(out, tone(0.3, 300, 520, 0.2, "saw") * fade(0.3, 0.15, 0.05), at + 0.5, 0.12)
    return level(out, 0.1)


def own_horse():
    """Hooves, harness, and a snort."""
    out = own_ring()
    for at in beats_of(4):
        for i in range(4):
            put(out, hoof(1.0 if i % 2 else 0.75), at + i * 0.25, 1.4)
            put(out, ring_of(rng.uniform(2600, 3400), [1.0, 1.5], 0.08, 0.02), at + i * 0.25, 0.2)
    for at in (1.1, 3.2):
        flutter = 0.5 + 0.5 * np.sin(2 * np.pi * 24 * seconds(0.45))
        put(out, noise(0.45, 300, 1600) * flutter * fade(0.45, 0.04, 0.13), at, 0.7)
    return level(out, 0.1)


def own_ram():
    """Wheels of wood under a heavy roof, and those who push."""
    out = own_ring()
    out += noise(OWN_SECONDS, 60, 260) * 0.5
    for at in beats_of(5):
        creak = tone(0.5, rng.uniform(260, 330), rng.uniform(340, 420), 0.3, "saw")
        put(out, band(creak, 400, 1800) * fade(0.5, 0.2, 0.1), at, 0.6)
        put(out, noise(0.12, 100, 500) * fade(0.12, 0.002, 0.03), at + 0.3, 1.0)
        put(out, voice(0.35, 120, 90, MOUTHS[1]), at + 0.45, 0.7)
    return level(out, 0.1)


def own_boiler():
    """Steam: it chugs, drips and hisses."""
    out = own_ring()
    for i, at in enumerate(beats_of(16)):
        put(out, noise(0.16, 80, 500) * fade(0.16, 0.006, 0.04), at, 1.5 if i % 4 == 0 else 0.8)
    for at in beats_of(2):
        put(out, noise(0.7, 1800, 5500) * fade(0.7, 0.05, 0.2), at + 0.9, 0.35)
        put(out, ring_of(520, [1.0, 2.76], 0.2, 0.04), at + 0.4, 0.5)
    return level(out, 0.1)


def own_brutes():
    """Several that are too big for their lungs, with hydraulics in the arms."""
    out = own_ring()
    breathe(out, 3, 0.6, 120, 700, 0.7)
    for _ in range(6):
        pitch = rng.uniform(60, 95)
        put(out, voice(rng.uniform(0.25, 0.5), pitch, pitch * 0.8, MOUTHS[1]),
            rng.uniform(0, OWN_SECONDS), 1.1)
    for at in beats_of(3):
        put(out, noise(0.25, 1500, 4000) * fade(0.25, 0.02, 0.06), at + 0.7, 0.3)
        put(out, ring_of(700, [1.0, 1.51, 2.37], 0.12, 0.03), at + 0.95, 0.5)
    return level(out, 0.11)


def own_beast():
    """Quick, dry panting, and claws that can't stay still."""
    out = own_ring()
    breathe(out, 10, 0.17, 500, 1700, 0.9)
    pulse(out, 10, 60, 1.2)
    for _ in range(26):
        put(out, noise(0.018, 2200, 4500) * fade(0.018, 0.001, 0.004),
            rng.uniform(0, OWN_SECONDS), rng.uniform(0.3, 0.9))
    return level(out, 0.11)


def own_call():
    """What the locals can't resist: two notes that beat against each other, almost a voice."""
    out = own_ring()
    length = 1.7
    for at, pitch in [(0.0, 392), (2.0, 330)]:
        shape = np.sin(np.pi * seconds(length) / length) ** 1.5
        for detune, share in [(1.0, 1.0), (1.012, 0.8), (1.5, 0.4), (2.004, 0.25)]:
            put(out, tone(length, pitch * detune * 0.94, pitch * detune, 0.3) * shape, at, share)
    breathe(out, 2, 0.6, 300, 1200, 0.25)
    return level(out, 0.1)


def own_giant():
    """One breath like a cave, and a heart that can be felt."""
    out = own_ring()
    breathe(out, 1, 1.7, 60, 420, 1.0)
    pulse(out, 3, 34, 3.5)
    put(out, voice(1.4, 42, 34, [(180, 1.0), (420, 0.6), (900, 0.2)]), 2.2, 1.6)
    return level(out, 0.13)


def own_pistons():
    """Legs of steel: a hiss up, a thud down."""
    out = own_ring()
    for at in beats_of(4):
        put(out, noise(0.4, 900, 4200) * fade(0.4, 0.12, 0.07), at, 0.5)
        put(out, tone(0.3, 110, 48, 0.05) * fade(0.3, 0.002, 0.08), at + 0.5, 2.2)
        put(out, ring_of(310, [1.0, 1.51, 2.37, 3.1], 0.5, 0.12), at + 0.5, 0.7)
    return level(out, 0.12)


def own_glands():
    """Something in it is boiling."""
    out = own_ring()
    out += noise(OWN_SECONDS, 90, 380) * 0.15
    for _ in range(95):
        f = rng.uniform(140, 620)
        put(out, tone(0.09, f, f * rng.uniform(1.4, 2.2), 0.05) * fade(0.09, 0.012, 0.022),
            rng.uniform(0, OWN_SECONDS), rng.uniform(0.3, 1.0))
    breathe(out, 2, 0.8, 200, 900, 0.3)
    return level(out, 0.11)


def own_cart():
    """Wheels, a ratchet, and what is strapped on breathes."""
    out = own_ring()
    out += noise(OWN_SECONDS, 80, 340) * 0.3
    for at in beats_of(24):
        put(out, ring_of(1300, [1.0, 1.7], 0.04, 0.008), at, 0.6)
    for at in beats_of(3):
        creak = tone(0.35, 420, 560, 0.2, "saw")
        put(out, band(creak, 500, 2200) * fade(0.35, 0.12, 0.08), at + 0.3, 0.3)
    breathe(out, 2, 0.9, 250, 1100, 0.45)
    return level(out, 0.1)


def own_walker():
    """Oil and air in small legs, and a tool that swings."""
    out = own_ring()
    for i, at in enumerate(beats_of(8)):
        put(out, noise(0.14, 1300, 3800) * fade(0.14, 0.03, 0.03), at, 0.5)
        put(out, tone(0.1, 330 if i % 2 else 280, 200, 0.03) * fade(0.1, 0.002, 0.025),
            at + 0.16, 0.9)
        put(out, ring_of(1900, [1.0, 1.51], 0.05, 0.01), at + 0.18, 0.4)
    breathe(out, 2, 0.8, 300, 1300, 0.35)
    return level(out, 0.1)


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
    """A press, sparks, and a belt that runs."""
    out = own_ring()
    out += noise(OWN_SECONDS, 70, 300) * 0.3
    for at in beats_of(3):
        put(out, tone(0.35, 120, 45, 0.05) * fade(0.35, 0.002, 0.09), at, 2.4)
        put(out, ring_of(480, [1.0, 1.51, 2.37], 0.3, 0.07), at, 1.0)
        put(out, noise(0.4, 1500, 4500) * fade(0.4, 0.05, 0.1), at + 0.3, 0.4)
    for at in beats_of(20):
        put(out, noise(0.05, 300, 1100) * fade(0.05, 0.003, 0.013), at, 0.5)
    return level(out, 0.11)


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


def own_engine():
    """A fortress that walks: an engine as large as a house."""
    t = seconds(OWN_SECONDS)
    out = own_ring()
    for harmonic, loudness in [(1, 1.0), (2, 0.7), (3, 0.6), (5, 0.35)]:
        out += np.sin(2 * np.pi * round(37 * harmonic * OWN_SECONDS) * t / OWN_SECONDS
                      + harmonic) * loudness * 0.5
    for i, at in enumerate(beats_of(26)):
        put(out, noise(0.12, 70, 480) * fade(0.12, 0.004, 0.03), at, 1.2 if i % 2 else 0.8)
    for at in beats_of(2):
        put(out, tone(0.6, 75, 32, 0.08) * fade(0.6, 0.004, 0.16), at + 0.3, 3.0)
        put(out, ring_of(190, [1.0, 1.51, 2.37, 3.1], 0.7, 0.16), at + 0.3, 0.8)
    return level(out, 0.13)


LOOPS = [march_city, march_kingdom, march_industry, swarm, roar, radio, machine, breath, murmur,
         own_city, own_kingdom, own_industry, own_clockwork, own_horse, own_ram, own_boiler,
         own_brutes, own_beast, own_call, own_giant, own_pistons, own_glands, own_cart, own_walker,
         own_turret, own_works, own_laboratory, own_engine]


# --- Once --------------------------------------------------------------------------------------

def gun():
    out = noise(0.28, 700, 6500) * fade(0.28, 0.0008, 0.022) * 0.9
    out += noise(0.28, 180, 1400) * fade(0.28, 0.001, 0.05) * 0.6
    out += tone(0.28, rng.uniform(210, 260), 70, 0.025) * fade(0.28, 0.001, 0.045) * 1.6
    return crush(out, 1.8)


def gun_heavy():
    """Several at once are one longer, lower sound, and not the same one several times."""
    out = np.zeros(int(0.7 * RATE))
    for _ in range(7):
        put_once(out, gun(), rng.uniform(0, 0.09), rng.uniform(0.5, 1.0))
    out += noise(0.7, 60, 700) * fade(0.7, 0.004, 0.13) * 0.9
    out += tone(0.7, 130, 42, 0.06) * fade(0.7, 0.002, 0.14) * 1.8
    return crush(out, 1.3)


def cannon():
    out = noise(0.8, 300, 4500) * fade(0.8, 0.001, 0.05) * 0.8
    out += noise(0.8, 50, 600) * fade(0.8, 0.003, 0.16) * 0.8
    out += tone(0.8, 170, 40, 0.05) * fade(0.8, 0.001, 0.15) * 2.0
    return crush(out, 1.6)


def mortar():
    out = tone(0.5, 260, 75, 0.06) * fade(0.5, 0.002, 0.09) * 2.0
    out += noise(0.5, 200, 1800) * fade(0.5, 0.004, 0.06) * 0.7
    return crush(out, 1.4)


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
    """A blow on a building."""
    pitch = rng.uniform(140, 200)
    out = tone(0.22, pitch, pitch * 0.7, 0.05) * fade(0.22, 0.001, 0.04) * 1.2
    out += tone(0.22, pitch * 2.76) * fade(0.22, 0.001, 0.02) * 0.4
    out += noise(0.22, 600, 3200) * fade(0.22, 0.001, 0.012) * 0.8
    return out


def knock_heavy():
    out = np.zeros(int(0.5 * RATE))
    for _ in range(6):
        put_once(out, knock(), rng.uniform(0, 0.12), rng.uniform(0.5, 1.0))
    out += noise(0.5, 70, 500) * fade(0.5, 0.01, 0.1) * 0.6
    return crush(out, 1.2)


def clash():
    """A blow on one of the player's units: plate over meat."""
    out = noise(0.2, 250, 1300) * fade(0.2, 0.001, 0.03) * 0.8
    for ratio in [1.0, 1.51, 2.37]:
        out += tone(0.2, rng.uniform(850, 950) * ratio) * fade(0.2, 0.0008, 0.035) * 0.3
    return out


def clash_heavy():
    out = np.zeros(int(0.45 * RATE))
    for _ in range(6):
        put_once(out, clash(), rng.uniform(0, 0.13), rng.uniform(0.5, 1.0))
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


def scatter():
    """A wide mouth full of pellets, and the pump after it."""
    out = noise(0.5, 250, 3200) * fade(0.5, 0.001, 0.06) * 1.2
    out += tone(0.5, 150, 55, 0.03) * fade(0.5, 0.001, 0.07) * 1.4
    out = crush(out, 1.8)
    for at in (0.26, 0.36):
        put_once(out, noise(0.05, 1200, 4000) * fade(0.05, 0.002, 0.012), at, 0.35)
    return out


def rifle():
    """A dry crack that whips away."""
    out = noise(0.4, 1600, 9000) * fade(0.4, 0.0004, 0.012) * 1.3
    out += noise(0.4, 500, 2500) * fade(0.4, 0.002, 0.07) * 0.35
    out += tone(0.4, 900, 180, 0.012) * fade(0.4, 0.0005, 0.02)
    return crush(out, 1.6)


def rifle_many():
    return gather(rifle, 8, 0.28, 0.7)


def rail():
    """A spike as long as a man leaves its rail."""
    out = ring_of(rng.uniform(210, 230), [1.0, 1.51, 2.37, 3.6], 0.7, 0.16) * 0.8
    out += noise(0.7, 900, 5000) * fade(0.7, 0.001, 0.03)
    out += tone(0.7, 1500, 300, 0.05, "saw") * fade(0.7, 0.002, 0.05) * 0.4
    return crush(out, 1.4)


def great_gun():
    """The largest guns: first the blow, then the valley answers."""
    out = noise(1.8, 200, 3500) * fade(1.8, 0.001, 0.06)
    out += noise(1.8, 40, 420) * fade(1.8, 0.004, 0.35)
    out += tone(1.8, 120, 27, 0.09) * fade(1.8, 0.001, 0.32) * 2.4
    put_once(out, noise(0.9, 80, 900) * fade(0.9, 0.08, 0.2), 0.45, 0.35)
    return crush(out, 1.8)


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


# Blows by hand: what somebody strikes with. What it hits is heard as well.

def claw():
    """A hydraulic claw snaps shut."""
    out = noise(0.32, 1300, 4200) * fade(0.32, 0.03, 0.025) * 0.5
    put_once(out, ring_of(rng.uniform(520, 640), [1.0, 1.51, 2.37], 0.2, 0.04), 0.07, 1.2)
    put_once(out, noise(0.18, 180, 1300) * fade(0.18, 0.001, 0.035), 0.075, 1.1)
    return crush(out, 1.4)


def claw_many():
    return gather(claw, 5, 0.16, 0.5)


def slash():
    out = noise(0.2, 1800, 5200) * np.sin(np.pi * seconds(0.2) / 0.2) ** 3 * 0.7
    put_once(out, noise(0.1, 400, 2200) * fade(0.1, 0.001, 0.02), 0.1, 0.9)
    return out


def slash_many():
    return gather(slash, 5, 0.16, 0.4)


def maul():
    """A weight on a pole meets armor."""
    out = tone(0.6, 130, 48, 0.04) * fade(0.6, 0.001, 0.1) * 2.0
    out += ring_of(rng.uniform(280, 330), [1.0, 1.51, 2.76, 3.9], 0.6, 0.15) * 0.8
    out += noise(0.6, 300, 2600) * fade(0.6, 0.001, 0.025)
    return crush(out, 1.5)


def shield():
    """A wall of plate is pushed into somebody."""
    out = ring_of(rng.uniform(170, 200), [1.0, 1.7, 2.4, 3.3, 4.6], 0.45, 0.1)
    out += noise(0.45, 150, 1100) * fade(0.45, 0.002, 0.04) * 0.9
    return crush(out, 1.4)


def slam():
    """A limb as large as a tree comes round and lands."""
    out = np.zeros(int(1.1 * RATE))
    put_once(out, noise(0.4, 120, 700) * np.sin(np.pi * seconds(0.4) / 0.4) ** 2, 0.0, 0.5)
    put_once(out, tone(0.8, 95, 30, 0.08) * fade(0.8, 0.002, 0.2), 0.25, 2.4)
    put_once(out, noise(0.8, 70, 900) * fade(0.8, 0.002, 0.13), 0.25, 1.0)
    return crush(out, 1.6)


def piston():
    """The same of steel."""
    out = np.zeros(int(1.0 * RATE))
    put_once(out, noise(0.3, 1200, 4500) * fade(0.3, 0.1, 0.05), 0.0, 0.4)
    put_once(out, ring_of(230, [1.0, 1.51, 2.37, 3.1], 0.7, 0.17), 0.2, 1.1)
    put_once(out, tone(0.7, 120, 38, 0.05) * fade(0.7, 0.002, 0.13), 0.2, 2.0)
    return crush(out, 1.5)


def spear():
    """Bronze on whatever is in the way."""
    out = ring_of(rng.uniform(1300, 1700), [1.0, 1.48, 2.1], 0.25, 0.05) * 0.7
    return out + noise(0.25, 700, 3200) * fade(0.25, 0.001, 0.014)


def spear_many():
    return gather(spear, 6, 0.16, 0.45)


def sword():
    """Steel: brighter, and it scrapes."""
    out = ring_of(rng.uniform(2300, 2900), [1.0, 1.34, 1.93], 0.3, 0.06) * 0.7
    return out + noise(0.3, 2500, 6500) * fade(0.3, 0.02, 0.035) * 0.5


def sword_many():
    return gather(sword, 6, 0.18, 0.5)


def butt():
    """The wrong end of a rifle, or a wrench."""
    out = tone(0.18, rng.uniform(230, 290), 130, 0.03) * fade(0.18, 0.001, 0.03) * 1.3
    return out + noise(0.18, 400, 1700) * fade(0.18, 0.001, 0.016)


def butt_many():
    return gather(butt, 6, 0.16, 0.4)


def gears():
    """A clockwork arm: it winds, and lets go."""
    out = np.zeros(int(0.7 * RATE))
    for i in range(5):
        put_once(out, ring_of(2000, [1.0, 1.7], 0.03, 0.007), i * 0.028, 0.5)
    put_once(out, ring_of(rng.uniform(380, 430), [1.0, 1.48, 2.1, 2.76], 0.5, 0.14), 0.16, 1.2)
    put_once(out, tone(0.3, 160, 70, 0.04) * fade(0.3, 0.001, 0.07), 0.16, 1.2)
    return crush(out, 1.3)


def lance():
    """Hooves, and wood that splinters."""
    out = np.zeros(int(0.7 * RATE))
    for at, loudness in [(0.0, 0.5), (0.08, 0.6), (0.15, 0.8)]:
        put_once(out, hoof(), at, loudness)
    for _ in range(8):
        put_once(out, noise(0.04, 900, 3500) * fade(0.04, 0.0008, 0.009),
                 0.2 + rng.uniform(0, 0.09), rng.uniform(0.4, 1.0))
    put_once(out, tone(0.25, 180, 70, 0.04) * fade(0.25, 0.001, 0.05), 0.2, 1.3)
    return out


def ram():
    """A tree trunk against a gate."""
    out = tone(0.9, 105, 44, 0.06) * fade(0.9, 0.002, 0.16) * 2.2
    out += noise(0.9, 90, 900) * fade(0.9, 0.002, 0.06)
    out += tone(0.9, 270, 230, 0.1) * fade(0.9, 0.001, 0.05) * 0.8
    return crush(out, 1.6)


def steam():
    """A blow out of a boiler."""
    out = tone(0.7, 140, 55, 0.05) * fade(0.7, 0.001, 0.09) * 1.8
    out += ring_of(330, [1.0, 1.51, 2.76], 0.7, 0.09) * 0.7
    put_once(out, noise(0.5, 1600, 6000) * fade(0.5, 0.03, 0.12), 0.08, 0.5)
    return crush(out, 1.3)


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


ONCE = [gun, gun_heavy, cannon, mortar, bow, spit, beam, landing, knock, knock_heavy, clash,
        clash_heavy, death, death_heavy, explosion, burst, collapse, switch, scatter, rifle,
        rifle_many, rail, great_gun, sling, heave, claw, claw_many, slash, slash_many, maul, shield, slam, piston,
        spear, spear_many, sword, sword_many, butt, butt_many, gears, lance, ram, steam, death_city,
        death_kingdom, death_industry, death_clockwork, death_horse, death_timber, death_boiler]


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
    wanted = sys.argv[1:]
    os.makedirs(FOLDER, exist_ok=True)
    for make in LOOPS + ONCE + ALERTS:
        name = make.__name__
        if wanted and name not in wanted:
            continue
        variants = VARIANTS if make in ONCE and make is not switch else 1
        for i in range(variants):
            rng = np.random.default_rng(zlib.crc32(name.encode()) + i)
            signal = make()
            if make not in LOOPS:
                signal = signal / np.max(np.abs(signal)) * 0.9
            write(name + (f"_{i + 1}" if variants > 1 else ""), signal, make in LOOPS)
        print(name)


main()
