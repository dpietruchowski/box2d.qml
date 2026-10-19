import math
import os
import random
import struct
import wave

RATE = 44100
PEAK = 10 ** (-3 / 20)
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


def bell(freq, length, harmonics, decay):
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        s = sum(a * math.sin(2 * math.pi * freq * h * t) for h, a in harmonics)
        out.append(s * math.exp(-decay * t))
    return out


def swell_noise(length, smooth=0.04):
    out = []
    prev = 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        prev += smooth * ((random.random() * 2 - 1) - prev)
        out.append(prev * math.sin(math.pi * t / length) ** 2)
    return out


def purr(length):
    base = tone(110.0, length, 1.0, ((1, 1.0), (2, 0.4)))
    return [s * (0.6 + 0.4 * math.sin(2 * math.pi * 25 * i / RATE)) for i, s in enumerate(base)]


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


def save(name, samples):
    fade = int(0.005 * RATE)
    for i in range(fade):
        samples[i] *= i / fade
        samples[-1 - i] *= i / fade
    peak = max(abs(s) for s in samples) or 1.0
    scale = PEAK / peak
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
G4, A5, E6 = 392.0, 880.0, 1318.51

save("flipper_up", mix(noise_burst(0.05), sweep(160, 90, 0.06, power=3.0)))
save("flipper_down", mix(noise_burst(0.035, lowpass=0.2), sweep(110, 70, 0.04)))
save("ding", tone(1320, 0.28, 3.0, ((1, 1.0), (1.5, 0.4))))
save("bump", mix(sweep(260, 120, 0.14, power=2.0), noise_burst(0.02)))
save("thud", mix(sweep(110, 50, 0.22, power=2.0), noise_burst(0.05, lowpass=0.15)))
save("reward", arpeggio([C5, E5, G5, C6], 0.07, 0.35))
save("launch", mix(noise_burst(0.12, power=2.0, lowpass=0.5), sweep(200, 900, 0.16, power=1.5)))
save("level_up", arpeggio([C5, D5, E5, G5, C6], 0.08, 0.3))
save("ball_lost", sweep(440, 110, 0.5, power=1.5, noise=0.05))
save("game_over", arpeggio([G5, F5, D5, A4 / 2], 0.22, 0.45, power=2.0))
save("new_record", arpeggio([C5, E5, G5, C6, G5, C6, E5 * 2], 0.1, 0.4))

save("wood_knock", mix(noise_burst(0.04, power=5.0, lowpass=0.25), sweep(200, 120, 0.06, power=3.0)))
save("wood_creak", mix(sweep(260, 150, 0.5, power=1.0, noise=0.08), noise_burst(0.5, power=3.0, lowpass=0.1)))
save("bell_small", bell(880, 0.9, ((1, 1.0), (2.76, 0.4), (5.4, 0.2)), 5.0))
save("bell_ding", bell(1320, 1.2, ((1, 1.0), (1.5, 0.4), (2, 0.2)), 4.0))
save("bong", bell(220, 1.4, ((1, 1.0), (2.0, 0.35), (3.0, 0.15)), 2.5))
save("chime_up", concat([(i * 0.12, bell(f, 0.8, ((1, 1.0), (2.76, 0.3)), 4.0)) for i, f in enumerate([C5, E5, G5])]))
save("match_strike", mix(noise_burst(0.12, power=3.0, lowpass=0.8), sweep(1800, 900, 0.08, power=3.0, noise=0.5)))
save("flame_whoosh", mix(noise_burst(0.8, power=1.0, lowpass=0.1), sweep(300, 600, 0.8, power=1.0)))
save("kettle_whistle", sweep(900, 1250, 1.2, power=1.0, noise=0.03))
save("purr", purr(1.2))
save("squeak", sweep(1600, 2400, 0.25, power=1.0, noise=0.05))
save("metal_ding", bell(1900, 0.9, ((1, 1.0), (2.3, 0.5)), 6.0))
save("spark", mix(noise_burst(0.1, power=4.0, lowpass=0.9), sweep(3000, 1500, 0.05, power=3.0)))
save("tick", mix(noise_burst(0.02, power=5.0, lowpass=0.5), tone(2000, 0.02, 3.0)))
save("clock_ring", concat([(i * 0.25, bell(C6 / 2, 0.7, ((1, 1.0), (2.76, 0.3)), 5.0)) for i in range(3)]))
save("radio_static", noise_burst(1.0, power=1.0, lowpass=0.6))
save("radio_beep", tone(1000, 0.15, 1.0))
save("page_turn", noise_burst(0.25, power=2.0, lowpass=0.3))
save("lock_rattle", concat([(off, noise_burst(0.03, power=4.0, lowpass=0.5)) for off in (0.0, 0.06, 0.12, 0.2)]))
save("flour_puff", noise_burst(0.3, power=2.5, lowpass=0.12))
save("rope_creak", sweep(180, 120, 0.4, power=1.0, noise=0.15))
save("wind_gust", swell_noise(1.2))
save("thunder", mix(noise_burst(2.5, power=1.2, lowpass=0.06), sweep(60, 30, 2.0, power=1.5)))
save("rain_iron", noise_burst(1.2, power=0.8, lowpass=0.8))
save("ship_horn", tone(196.0, 2.2, 0.6, ((1, 1.0), (2, 0.5), (3, 0.25))))
save("glass_wipe", sweep(1200, 600, 0.6, power=1.0, noise=0.4))
gear_hit = mix(noise_burst(0.05, power=4.0, lowpass=0.3), sweep(500, 300, 0.08, power=3.0))
save("gear_clank", concat([(0.0, gear_hit), (0.18, gear_hit)]))
save("splash", mix(noise_burst(0.5, power=2.0, lowpass=0.6), sweep(900, 300, 0.4, power=2.0, noise=0.3)))
save("item_get", arpeggio([G5, C6, E6], 0.07, 0.25))
save("light_on", concat([(0.0, sweep(300, 900, 0.35, power=1.5)), (0.25, bell(1320, 0.6, ((1, 1.0), (2, 0.2)), 4.0))]))
save("stairs_open", arpeggio([G4, C5, E5], 0.1, 0.25))
save("ball_save", arpeggio([E5, A5], 0.1, 0.3))

CHIME_STEPS = (0, 2, 4, 5, 7, 9, 11, 12)
for index, step in enumerate(CHIME_STEPS, start=1):
    save(f"chime_{index}", bell(C6 * 2 ** (step / 12), 0.55, ((1, 1.0), (2.76, 0.3)), 4.5))
save("chime_chord", mix(*[bell(C6 * 2 ** (step / 12), 1.1, ((1, 1.0), (2.76, 0.3)), 2.5) for step in (0, 4, 7, 12)]))
plank = mix(noise_burst(0.05, power=4.0, lowpass=0.3), sweep(240, 140, 0.07, power=3.0))
save("wood_break", concat([(0.0, mix(noise_burst(0.18, power=2.0, lowpass=0.45), sweep(150, 60, 0.25, power=2.0)))]
                          + [(0.06 + i * 0.07, plank) for i in range(5)]))
