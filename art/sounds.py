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


MOUTHS = [
    [(520, 1.0), (1050, 0.7), (2400, 0.25)],
    [(400, 1.0), (850, 0.8), (2200, 0.2)],
    [(650, 1.0), (1250, 0.8), (2700, 0.3)],
]


# --- Loops -------------------------------------------------------------------------------------

def ring():
    return np.zeros(int(LOOP_SECONDS * RATE))


def skitter():
    """A few of them: feet and small talk."""
    out = ring()
    for _ in range(90):
        at = rng.uniform(0, LOOP_SECONDS)
        gap = rng.uniform(0.045, 0.075)
        pitch = rng.uniform(1300, 4200)
        for step in range(rng.integers(3, 9)):
            click = noise(0.02, pitch * 0.7, pitch * 1.5) * fade(0.02, 0.001, 0.004)
            put(out, click, at + step * gap, rng.uniform(0.3, 1.0))
    for _ in range(9):
        pitch = rng.uniform(230, 380)
        put(out, voice(rng.uniform(0.1, 0.22), pitch, pitch * 0.8, MOUTHS[rng.integers(3)]),
            rng.uniform(0, LOOP_SECONDS), 0.35)
    return level(out, 0.11)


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
    """The antenna and the rotors, always there behind the drone's picture."""
    t = seconds(LOOP_SECONDS)
    out = noise(LOOP_SECONDS, 900, 6000) * (0.6 + 0.2 * np.sin(2 * np.pi * 3 * t / LOOP_SECONDS))
    for harmonic, loudness in [(1, 0.5), (2, 0.9), (3, 0.5), (5, 0.35)]:
        turns = round(118 * harmonic * LOOP_SECONDS)
        wobble = 1.0 + 0.3 * np.sin(2 * np.pi * round(11 * LOOP_SECONDS) * t / LOOP_SECONDS)
        out += np.sin(2 * np.pi * turns * t / LOOP_SECONDS) * loudness * wobble * 0.7
    for _ in range(25):
        put(out, noise(0.006, 1500, 7000) * fade(0.006, 0.0005, 0.002),
            rng.uniform(0, LOOP_SECONDS), rng.uniform(1.0, 4.0))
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


LOOPS = [skitter, swarm, roar, radio, machine, breath, murmur]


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


ONCE = [gun, gun_heavy, cannon, mortar, bow, spit, beam, landing, knock, knock_heavy, clash,
        clash_heavy, death, death_heavy, explosion, burst, collapse, switch]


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
