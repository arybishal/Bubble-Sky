#!/usr/bin/env python3
"""Generate the original Bubble Sky world-1/menu music loop (task 2.3).

Fully procedural and original: a gentle sky-festival loop written for
this project (no samples, no copyrighted material). 8 bars at 100 BPM
in C major (C - Am - F - G, twice), soft plucked melody over a warm
pad, round bass and a whisper of shaker. Every note is rendered with
wrap-around into the loop buffer, so reverb-like tails crossing the
end continue at the start and the loop is seamless.

Usage: python3 tools/generate_music.py [out.wav]
Then:  ffmpeg -i out.wav -c:a libvorbis -q:a 5 \
           assets/audio/music/sky_festival_loop.ogg
"""
import math
import random
import struct
import sys
import wave

SR = 44100
BPM = 100.0
BARS = 8
BEAT = 60.0 / BPM
DURATION = BARS * 4 * BEAT  # 19.2 s
N = int(SR * DURATION)

# Chord roots (MIDI) per bar: C, Am, F, G, C, Am, F, G.
CHORDS = [
    (48, [60, 64, 67]),   # C
    (45, [57, 60, 64]),   # Am
    (41, [53, 57, 60]),   # F
    (43, [55, 59, 62]),   # G
] * 2

# Original pentatonic melody, (bar, beat, midi, beats). Sparse and
# friendly; rests leave room for pop sounds.
MELODY = [
    (0, 0.0, 72, 1.0), (0, 1.0, 76, 1.0), (0, 2.0, 79, 1.5),
    (0, 3.5, 76, 0.5),
    (1, 0.0, 76, 1.0), (1, 1.0, 72, 1.0), (1, 2.0, 69, 2.0),
    (2, 0.0, 72, 1.0), (2, 1.0, 77, 1.0), (2, 2.0, 76, 1.0),
    (2, 3.0, 72, 1.0),
    (3, 0.0, 74, 1.5), (3, 1.5, 71, 0.5), (3, 2.0, 67, 2.0),
    (4, 0.0, 72, 1.0), (4, 1.0, 79, 1.0), (4, 2.0, 76, 1.0),
    (4, 3.0, 79, 1.0),
    (5, 0.0, 81, 1.5), (5, 1.5, 79, 0.5), (5, 2.0, 76, 2.0),
    (6, 0.0, 77, 1.0), (6, 1.0, 72, 1.0), (6, 2.0, 69, 1.0),
    (6, 3.0, 72, 1.0),
    (7, 0.0, 74, 1.0), (7, 1.0, 71, 1.0), (7, 2.0, 72, 2.0),
]


def freq(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def add_note(buf, start_sec, midi, dur_sec, amp, kind):
    """Add one note, wrapping past the loop end for a seamless loop."""
    f = freq(midi)
    start = int(start_sec * SR)
    length = int(dur_sec * SR)
    for i in range(length):
        t = i / SR
        if kind == "pluck":
            env = math.exp(-3.2 * t) * min(1.0, t / 0.008)
            v = (math.sin(2 * math.pi * f * t)
                 + 0.45 * math.sin(4 * math.pi * f * t)
                 + 0.18 * math.sin(6 * math.pi * f * t)) / 1.63
        elif kind == "pad":
            attack = min(1.0, t / 0.4)
            release = min(1.0, max(0.0, (dur_sec - t) / 0.4))
            env = attack * release
            v = (math.sin(2 * math.pi * f * t)
                 + 0.3 * math.sin(2 * math.pi * f * 1.003 * t)) / 1.3
        else:  # bass: round sine with a soft harmonic
            env = min(1.0, t / 0.02) * math.exp(-1.1 * t)
            v = (math.sin(2 * math.pi * f * t)
                 + 0.25 * math.sin(4 * math.pi * f * t)) / 1.25
        buf[(start + i) % N] += amp * env * v


def main():
    out_path = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sky_festival_loop.wav"
    left = [0.0] * N
    right = [0.0] * N
    rng = random.Random(20261229)

    for bar, (root, chord) in enumerate(CHORDS):
        bar_start = bar * 4 * BEAT
        # Pad: whole-bar chord, slightly wider on the right.
        for j, midi in enumerate(chord):
            add_note(left, bar_start, midi, 4 * BEAT, 0.055, "pad")
            add_note(right, bar_start, midi + (12 if j == 2 else 0),
                     4 * BEAT, 0.045, "pad")
        # Bass on beats 1 and 3, fifth pickup on 4.5 of even bars.
        add_note(left, bar_start, root, 1.8 * BEAT, 0.20, "bass")
        add_note(right, bar_start, root, 1.8 * BEAT, 0.20, "bass")
        add_note(left, bar_start + 2 * BEAT, root, 1.8 * BEAT, 0.16, "bass")
        add_note(right, bar_start + 2 * BEAT, root, 1.8 * BEAT, 0.16, "bass")
        if bar % 2 == 0:
            add_note(left, bar_start + 3.5 * BEAT, root + 7, 0.5 * BEAT,
                     0.10, "bass")
            add_note(right, bar_start + 3.5 * BEAT, root + 7, 0.5 * BEAT,
                     0.10, "bass")
        # Gentle chord plucks on off-beats.
        for beat in (0.5, 1.5, 2.5, 3.5):
            midi = chord[int(beat * 2) % len(chord)] + 12
            add_note(left, bar_start + beat * BEAT, midi, 0.5 * BEAT,
                     0.045, "pluck")
            add_note(right, bar_start + beat * BEAT, midi, 0.5 * BEAT,
                     0.035, "pluck")
        # Whisper shaker on every eighth note.
        for eighth in range(8):
            start = int((bar_start + eighth * 0.5 * BEAT) * SR)
            amp = 0.020 if eighth % 2 else 0.012
            for i in range(int(0.06 * SR)):
                env = math.exp(-60.0 * i / SR)
                noise = rng.uniform(-1.0, 1.0)
                left[(start + i) % N] += amp * env * noise
                right[(start + i) % N] += amp * env * rng.uniform(-1.0, 1.0)

    for bar, beat, midi, beats in MELODY:
        start = (bar * 4 + beat) * BEAT
        add_note(left, start, midi, beats * BEAT + 0.35, 0.16, "pluck")
        add_note(right, start, midi, beats * BEAT + 0.35, 0.13, "pluck")

    peak = max(max(abs(v) for v in left), max(abs(v) for v in right))
    gain = 0.72 / peak if peak > 0 else 1.0
    frames = bytearray()
    for i in range(N):
        for buf in (left, right):
            sample = int(max(-1.0, min(1.0, buf[i] * gain)) * 32767)
            frames += struct.pack("<h", sample)
    with wave.open(out_path, "wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(bytes(frames))
    print(f"wrote {out_path}: {DURATION:.1f}s stereo {SR}Hz, peak {peak:.3f}")


if __name__ == "__main__":
    main()
