"""Synthesizes every sound effect and the looping music. No dependencies.

python tools/build_sounds.py <project dir>
"""
import math
import os
import random
import struct
import sys
import wave

OUT = os.path.join(sys.argv[1], "assets", "sounds")
RATE = 44100
MUSIC_RATE = 22050


def save(name, samples, rate=RATE, peak=0.8):
    top = max(abs(s) for s in samples) or 1.0
    data = struct.pack("<%dh" % len(samples), *(int(s / top * peak * 32767) for s in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes(data)


def sweep(start, end, seconds, decay=6.0, harmonic=0.25, wobble=0.0):
    """A tone gliding from one pitch to another."""
    out, phase, count = [], 0.0, int(RATE * seconds)
    for i in range(count):
        t = i / count
        freq = start * (end / start) ** t * (1 + wobble * math.sin(t * 40))
        phase += math.tau * freq / RATE
        envelope = min(1.0, i / 200) * math.exp(-decay * t) * min(1.0, (count - i) / 400)
        out.append((math.sin(phase) + harmonic * math.sin(phase * 2)) * envelope)
    return out


def note(freq, seconds, decay=5.0, rate=RATE, harmonics=((1, 1.0), (2, 0.3), (4, 0.12))):
    """A mallet-like plucked note."""
    count, sin = int(rate * seconds), math.sin
    steps = [(math.tau * freq * h / rate, a) for h, a in harmonics if freq * h < rate / 2]
    return [sum(sin(i * step) * a for step, a in steps) * math.exp(-decay * i / rate)
            * min(1.0, i / 60) * min(1.0, (count - i) / 300) for i in range(count)]


def noise(seconds, decay, smooth, seed):
    rng, out, last, count = random.Random(seed), [], 0.0, int(RATE * seconds)
    for i in range(count):
        last += (rng.uniform(-1, 1) - last) * smooth
        out.append(last * math.exp(-decay * i / count) * min(1.0, (count - i) / 200))
    return out


def mix(length, parts, rate=RATE, loop=False):
    out = [0.0] * int(length * rate)
    for start, samples, volume in parts:
        offset = int(start * rate)
        for i, s in enumerate(samples):
            position = offset + i
            if loop:
                position %= len(out)
            elif position >= len(out):
                break
            out[position] += s * volume
    return out


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def music():
    beat = 60 / 104
    chords = [(48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69)),
              (48, (60, 64, 67)), (43, (59, 62, 67)), (41, (60, 65, 69)), (43, (59, 62, 67))] * 2
    melody = [
        (0, 76), (1.5, 79), (2, 76), (3, 74), (4, 74), (5.5, 71), (6, 74), (8, 72), (9.5, 76), (10, 72), (11, 69),
        (12, 69), (14, 72), (16, 76), (17.5, 79), (18, 84), (19, 79), (20, 79), (22, 74), (24, 77), (25.5, 76),
        (26, 72), (27, 69), (28, 71), (30, 74),
        (32, 84), (33, 83), (34, 79), (36, 79), (37.5, 74), (38, 71), (40, 72), (41, 76), (42, 81), (44, 81),
        (45.5, 79), (46, 77), (48, 76), (49.5, 79), (50, 76), (51, 72), (52, 74), (54, 71), (56, 69), (57, 72),
        (58, 77), (60, 74), (61, 71), (62, 67),
    ]
    parts = []
    for bar, (bass, tones) in enumerate(chords):
        start = bar * 4 * beat
        for step in (0, 2.5):
            parts.append((start + step * beat, note(midi(bass), 0.9, 3.5, MUSIC_RATE, ((1, 1.0), (2, 0.35))), 0.55))
        pattern = (0, 1, 2, 1, 0, 2, 1, 2)
        for i, tone in enumerate(pattern):
            parts.append((start + i * beat / 2, note(midi(tones[tone]), 0.5, 9.0, MUSIC_RATE), 0.20))
    for position, pitch in melody:
        parts.append((position * beat, note(midi(pitch), 0.9, 4.5, MUSIC_RATE), 0.42))
    return mix(len(chords) * 4 * beat, parts, MUSIC_RATE, loop=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    save("jump", sweep(300, 640, 0.18, decay=3.5), peak=0.55)
    save("coin", mix(0.42, [(0, note(987.8, 0.10, 8), 0.8), (0.07, note(1318.5, 0.35, 9), 1.0)]), peak=0.6)
    save("land", mix(0.14, [(0, noise(0.12, 6, 0.12, 1), 1.0), (0, sweep(130, 60, 0.12, 5, 0.0), 0.5)]), peak=0.5)
    save("step", noise(0.05, 6, 0.25, 2), peak=0.22)
    save("bounce", sweep(170, 820, 0.34, decay=2.6, wobble=0.10), peak=0.65)
    save("fall", sweep(520, 110, 0.5, decay=2.0), peak=0.5)
    save("checkpoint", mix(0.8, [(i * 0.09, note(midi(n), 0.5, 6), 1.0) for i, n in enumerate((72, 76, 79))]), peak=0.6)
    fanfare = [(0.0, 67), (0.12, 72), (0.24, 76), (0.36, 79), (0.60, 76), (0.72, 79), (0.72, 84), (0.72, 72)]
    save("win", mix(2.2, [(t, note(midi(n), 1.4, 3), 1.0) for t, n in fanfare]), peak=0.75)
    save("music", music(), MUSIC_RATE, peak=0.6)
    print("SOUNDS_OK", len(os.listdir(OUT)))


main()
