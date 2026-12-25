"""BiSTools / dev / ringtones.py - the phone's own sounds, worked out by arithmetic (25 Dec 2026, Arn: "i dont think i heard actual riging").
Nothing is recorded or taken from anywhere. Writes Media/Phone/*.ogg (mono, needs ffmpeg):
  python dev/ringtones.py [folder]
RingHarp / RingBell / RingWood = one round of a ringtone (the kit plays it again every D.TONES.every s), Dial = what the caller hears, Chime = a job.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR = 44100
def tone(f, s): return np.arange(int(SR * s)) / SR, f
def note(name):
    n = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]] + (1 if "#" in name else 0)
    return 440.0 * 2 ** ((n + 12 * (int(name[-1]) + 1) - 69) / 12)
def put(out, at, x, v=1.0):
    i = int(at * SR); n = min(len(x), len(out) - i); out[i:i + n] += v * x[:n]
def pluck(f, s=1.0):                                     # a harp's string: overtones that die the faster the higher they are
    t, _ = tone(f, s); x = np.zeros_like(t)
    for k in range(1, 9):
        if f * k < 15000: x += np.sin(2 * np.pi * f * k * t + k) / k ** 1.3 * np.exp(-t * (2.6 + 1.7 * k))
    return x * np.minimum(1, t / 0.003)
def wood(f, s=0.5):                                      # a wooden bar: the note, its fourth and tenth
    t, _ = tone(f, s)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 9) + 0.35 * np.sin(2 * np.pi * f * 3.95 * t) * np.exp(-t * 26) + 0.12 * np.sin(2 * np.pi * f * 9.6 * t) * np.exp(-t * 60)
    return x * np.minimum(1, t / 0.002)
def strike(f, s=0.35):                                   # one stroke on a small brass bell
    t, _ = tone(f, s); x = np.zeros_like(t)
    for r, a, d in ((1, 1, 9), (2.02, .55, 13), (2.74, .5, 17), (3.76, .3, 24), (5.4, .2, 34)): x += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d)
    return x * np.minimum(1, t / 0.001)
def harp():
    out = np.zeros(int(SR * 2.3))
    for i, n in enumerate(["D5", "A5", "F#5", "A5", "D6", "A5"]): put(out, i * 0.13, pluck(note(n)), 1.0 if i in (0, 4) else 0.8)
    for i, n in enumerate(["E5", "B5", "G5", "B5", "E6", "B5"]): put(out, 0.95 + i * 0.13, pluck(note(n)), 1.0 if i in (0, 4) else 0.8)
    return out
def bell():                                              # an old telephone: a clapper between two bells, 22 strokes a second, twice
    out = np.zeros(int(SR * 2.2))
    for start in (0.0, 1.0):
        for i in range(15): put(out, start + i / 22.0, strike(1180 if i % 2 else 1480), 0.9 + 0.1 * (i % 3))
    return out
def woods():
    out = np.zeros(int(SR * 2.1))
    for at, n in ((0, "G5"), (.12, "B5"), (.24, "D6"), (.48, "B5"), (.60, "D6"), (.96, "A5"), (1.08, "C6"), (1.20, "E6"), (1.44, "D6")): put(out, at, wood(note(n)))
    return out
def dial():
    t, _ = tone(0, 1.3); x = np.sin(2 * np.pi * 425 * t) + 0.12 * np.sin(2 * np.pi * 850 * t)
    return x * np.minimum(1, np.minimum(t, t[-1] - t) / 0.03)
def chime():
    out = np.zeros(int(SR * 1.3)); put(out, 0, pluck(note("A5"))); put(out, 0.14, pluck(note("D6")), 1.1); return out
def soft_end(x, s=0.12):
    n = int(SR * s); x = x.copy(); x[-n:] *= np.linspace(1, 0, n) ** 2; return x

ALL = {"RingHarp": (harp, 0.80), "RingBell": (bell, 0.62), "RingWood": (woods, 0.80), "Dial": (dial, 0.16), "Chime": (chime, 0.62)}
if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Phone")
    for name, (make, peak) in ALL.items():
        x = soft_end(make()); x = x / np.abs(x).max() * peak
        w = os.path.join(tempfile.gettempdir(), name + ".wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype("<i2").tobytes())
        out = os.path.join(folder, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", out], check=True)
        os.remove(w)
        rms = 20 * np.log10(np.sqrt((x ** 2).mean()))
        print(f"{name:9} {len(x) / SR:.2f} s  peak {peak}  loudness {rms:.1f} dB  {os.path.getsize(out) // 1024} KB")
