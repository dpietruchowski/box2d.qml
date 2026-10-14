import math
import os
import random
import struct
import wave

RATE = 44100
OUT_DIR = os.path.dirname(os.path.abspath(__file__))

random.seed(7)


def envelope(t, length, attack=0.003, power=3.0):
    if t < attack:
        return t / attack
    return max(0.0, 1.0 - (t - attack) / (length - attack)) ** power


def tone(freq, length, power=3.0, harmonics=((1, 1.0),)):
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        s = sum(a * math.sin(2 * math.pi * freq * h * t) for h, a in harmonics)
        out.append(s * envelope(t, length, power=power))
    return out


def sweep(f0, f1, length, power=2.0, noise=0.0):
    out = []
    phase = 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        f = f0 + (f1 - f0) * (t / length)
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase) + noise * (random.random() * 2 - 1)
        out.append(s * envelope(t, length, power=power))
    return out


def noise_burst(length, power=4.0, lowpass=0.35):
    out = []
    prev = 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        prev += lowpass * ((random.random() * 2 - 1) - prev)
        out.append(prev * envelope(t, length, attack=0.001, power=power))
    return out


def mix(*tracks):
    size = max(len(t) for t in tracks)
    out = [0.0] * size
    for track in tracks:
        for i, s in enumerate(track):
            out[i] += s
    return out


def concat(parts):
    out = []
    for offset, track in parts:
        start = int(offset * RATE)
        if len(out) < start + len(track):
            out.extend([0.0] * (start + len(track) - len(out)))
        for i, s in enumerate(track):
            out[start + i] += s
    return out


def save(name, samples, gain=0.8):
    peak = max(abs(s) for s in samples) or 1.0
    scale = gain / peak
    data = b"".join(struct.pack("<h", int(s * scale * 32767)) for s in samples)
    with wave.open(os.path.join(OUT_DIR, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def arpeggio(notes, step, length, power=3.0):
    return concat([(i * step, tone(f, length, power, ((1, 1.0), (2, 0.3)))) for i, f in enumerate(notes)])


C5, E5, G5, C6 = 523.25, 659.25, 783.99, 1046.5
A4, D5, F5 = 440.0, 587.33, 698.46

save("flipper_up", mix(noise_burst(0.05), sweep(160, 90, 0.06, power=3.0)), gain=0.7)
save("flipper_down", mix(noise_burst(0.035, lowpass=0.2), sweep(110, 70, 0.04)), gain=0.45)
save("ding", tone(1320, 0.28, 3.0, ((1, 1.0), (1.5, 0.4))), gain=0.6)
save("bump", mix(sweep(260, 120, 0.14, power=2.0), noise_burst(0.02)), gain=0.85)
save("thud", mix(sweep(110, 50, 0.22, power=2.0), noise_burst(0.05, lowpass=0.15)), gain=0.9)
save("reward", arpeggio([C5, E5, G5, C6], 0.07, 0.35), gain=0.7)
save("launch", mix(noise_burst(0.12, power=2.0, lowpass=0.5), sweep(200, 900, 0.16, power=1.5)), gain=0.8)
save("level_up", arpeggio([C5, D5, E5, G5, C6], 0.08, 0.3), gain=0.75)
save("ball_lost", sweep(440, 110, 0.5, power=1.5, noise=0.05), gain=0.7)
save("game_over", arpeggio([G5, F5, D5, A4 / 2], 0.22, 0.45, power=2.0), gain=0.75)
save("new_record", arpeggio([C5, E5, G5, C6, G5, C6, E5 * 2], 0.1, 0.4), gain=0.8)
