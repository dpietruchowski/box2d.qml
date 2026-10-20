import math
import os
import random
import struct
import wave

RATE = 44100
OUT_DIR = os.path.dirname(os.path.abspath(__file__))

random.seed(7)


def note(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


C3, G3, C4, E4, G4 = note(48), note(55), note(60), note(64), note(67)
C5, D5, E5, G5, A5 = note(72), note(74), note(76), note(79), note(81)
C6, E6, G6, C7 = note(84), note(88), note(91), note(96)


def samples(length):
    return int(length * RATE)


def mix(*tracks):
    out = [0.0] * max(len(t) for t in tracks)
    for track in tracks:
        for i, s in enumerate(track):
            out[i] += s
    return out


def concat(parts):
    out = []
    for offset, track in parts:
        start = samples(offset)
        if len(out) < start + len(track):
            out.extend([0.0] * (start + len(track) - len(out)))
        for i, s in enumerate(track):
            out[start + i] += s
    return out


def scale(track, gain):
    return [s * gain for s in track]


def attack_ramp(track, attack):
    n = min(len(track), max(1, samples(attack)))
    for i in range(n):
        track[i] *= math.sin(0.5 * math.pi * i / n) ** 2
    return track


def modes(partials, length, attack=0.001):
    n = samples(length)
    out = [0.0] * n
    for freq, amp, tau in partials:
        if freq >= RATE * 0.4:
            continue
        w = 2 * math.pi * freq / RATE
        decay = math.exp(-1.0 / (tau * RATE))
        a = amp
        for i in range(n):
            out[i] += a * math.sin(w * i)
            a *= decay
    return attack_ramp(out, attack)


def glide(f0, f1, length, tau, harmonics=((1, 1.0),), attack=0.001):
    n = samples(length)
    out = [0.0] * n
    phase = 0.0
    ratio = f1 / f0
    decay = math.exp(-1.0 / (tau * RATE))
    a = 1.0
    for i in range(n):
        f = f0 * ratio ** min(1.0, i / n * 2.5)
        phase += 2 * math.pi * f / RATE
        out[i] = a * sum(h_amp * math.sin(h * phase) for h, h_amp in harmonics)
        a *= decay
    return attack_ramp(out, attack)


def noise(length):
    return [random.random() * 2 - 1 for _ in range(samples(length))]


def lowpass(track, cutoff):
    a = 1.0 - math.exp(-2 * math.pi * cutoff / RATE)
    out = []
    prev = 0.0
    for s in track:
        prev += a * (s - prev)
        out.append(prev)
    return out


def highpass(track, cutoff):
    return [s - l for s, l in zip(track, lowpass(track, cutoff))]


def bandpass(track, center, q):
    w = 2 * math.pi * center / RATE
    alpha = math.sin(w) / (2 * q)
    b0, b2 = alpha, -alpha
    a0, a1, a2 = 1 + alpha, -2 * math.cos(w), 1 - alpha
    b0, b2, a1, a2 = b0 / a0, b2 / a0, a1 / a0, a2 / a0
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in track:
        y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return out


def shaped(track, envelope):
    n = len(track)
    return [s * envelope(i / RATE, n / RATE) for i, s in enumerate(track)]


def decay_env(tau, attack=0.002):
    return lambda t, length: min(1.0, t / attack) * math.exp(-t / tau)


def swell_env(peak_at):
    def env(t, length):
        if t < peak_at:
            return math.sin(0.5 * math.pi * t / peak_at) ** 2
        return math.cos(0.5 * math.pi * min(1.0, (t - peak_at) / (length - peak_at))) ** 2
    return env


def room(track, wet=0.25, size=1.0, tail=0.6, damp=0.4, feedback=0.76):
    n = len(track) + samples(tail)
    dry = track + [0.0] * (n - len(track))
    acc = [0.0] * n
    for base in (1116, 1188, 1277, 1356):
        delay = int(base * size)
        buf = [0.0] * delay
        idx = 0
        filt = 0.0
        for i in range(n):
            y = buf[idx]
            filt = y * (1 - damp) + filt * damp
            buf[idx] = dry[i] + filt * feedback
            idx += 1
            if idx == delay:
                idx = 0
            acc[i] += y
    for base in (556, 441):
        delay = int(base * size)
        buf = [0.0] * delay
        idx = 0
        for i in range(n):
            b = buf[idx]
            x = acc[i]
            acc[i] = b - x * 0.5
            buf[idx] = x + b * 0.5
            idx += 1
            if idx == delay:
                idx = 0
    fade = samples(min(0.3, tail))
    for i in range(fade):
        acc[n - 1 - i] *= i / fade
    return [d + wet * 0.25 * w for d, w in zip(dry, acc)]


def celesta(freq, length=1.4):
    return modes(((freq, 1.0, 0.9), (freq * 2, 0.16, 0.35), (freq * 3, 0.04, 0.18), (freq * 4.2, 0.02, 0.06)),
                 length, attack=0.003)


def felt(freq, length=1.6, bright=0.5):
    tau = 1.2 * (261.6 / freq) ** 0.35
    partials = [(freq * k * math.sqrt(1 + 0.0003 * k * k), bright ** (k - 1) / k ** 1.3, tau / (1 + 0.7 * (k - 1)))
                for k in range(1, 7)]
    return modes(partials, length, attack=0.004)


def warm_bell(freq, length, tau):
    return modes(((freq, 1.0, tau), (freq * 2.0, 0.14, tau * 0.5), (freq * 2.76, 0.08, tau * 0.3),
                  (freq * 4.07, 0.025, tau * 0.18)), length, attack=0.002)


def church_bell(freq, length):
    return modes(((freq * 0.5, 0.45, 1.4), (freq, 1.0, 0.9), (freq * 1.19, 0.3, 0.6), (freq * 1.5, 0.2, 0.5),
                  (freq * 2.0, 0.35, 0.4), (freq * 2.5, 0.08, 0.25), (freq * 3.0, 0.06, 0.18)),
                 length, attack=0.003)


def wood(freq, length, tau=0.022, click=0.25):
    body = modes(((freq, 1.0, tau), (freq * 2.38, 0.45, tau * 0.55), (freq * 3.94, 0.16, tau * 0.3)), length)
    tap = shaped(lowpass(noise(length), 2500), decay_env(0.003, 0.0005))
    return mix(body, scale(tap, click))


def metal(freq, length, tau=0.03):
    return modes(((freq, 1.0, tau), (freq * 2.69, 0.55, tau * 0.6), (freq * 4.71, 0.25, tau * 0.35)), length)


def creak(length, rate0, rate1, resonances):
    n = samples(length)
    pulses = [0.0] * n
    t = 0.0
    while t < length:
        i = samples(t)
        if i < n:
            pulses[i] = random.uniform(0.5, 1.0)
        rate = rate0 + (rate1 - rate0) * t / length
        t += random.uniform(0.8, 1.2) / rate
    body = mix(*[scale(bandpass(pulses, f, 18.0), g) for f, g in resonances])
    return shaped(body, swell_env(length * 0.3))


def arpeggio(notes, step, voice, length=1.1):
    return concat([(i * step, voice(f, length)) for i, f in enumerate(notes)])


def save(name, track, peak_db):
    peak = max(abs(s) for s in track) or 1.0
    end = max(i for i, s in enumerate(track) if abs(s) > peak * 0.001)
    track = list(track[:end + 1 + samples(0.01)])
    fade_in = samples(0.0005)
    fade_out = samples(0.008)
    for i in range(fade_in):
        track[i] *= i / fade_in
    for i in range(fade_out):
        track[-1 - i] *= i / fade_out
    peak = max(abs(s) for s in track) or 1.0
    gain = 10 ** (peak_db / 20) / peak
    data = b"".join(struct.pack("<h", int(round(s * gain * 32767))) for s in track)
    with wave.open(os.path.join(OUT_DIR, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def thock(low, high, length, tau):
    body = modes(((low, 1.0, tau), (high, 0.5, tau * 0.5)), length)
    tap = shaped(lowpass(noise(length), 1800), decay_env(0.006, 0.0005))
    return mix(body, scale(tap, 0.5))


save("flipper_up", mix(thock(140, 380, 0.09, 0.025), glide(95, 70, 0.09, 0.03)), -9)
save("flipper_down", thock(120, 320, 0.06, 0.015), -13)
save("ding", modes(((G5, 1.0, 0.07), (G5 * 2, 0.2, 0.04), (G5 * 3, 0.05, 0.025)), 0.22), -8)
save("bump", mix(glide(300, 210, 0.12, 0.04, ((1, 1.0), (2, 0.15))),
                 scale(shaped(lowpass(noise(0.12), 1200), decay_env(0.008, 0.0005)), 0.35)), -9)
save("thud", mix(glide(90, 55, 0.3, 0.08), scale(shaped(lowpass(noise(0.3), 400), decay_env(0.05, 0.001)), 0.6)), -6)
save("launch", mix(glide(110, 70, 0.25, 0.04),
                   scale(shaped(bandpass(noise(0.25), 900, 1.2), swell_env(0.06)), 1.4),
                   scale(wood(220, 0.25, 0.02), 0.4)), -6)
save("tick", wood(1300, 0.03, 0.005, 0.15), -11)

save("wood_knock", wood(520, 0.12), -6)
save("wood_creak", creak(0.5, 60, 38, ((300, 1.0), (720, 0.6), (1150, 0.3))), -5)
save("rope_creak", creak(0.45, 40, 26, ((180, 1.0), (420, 0.6), (800, 0.25))), -5)
planks = [(0.06 + i * 0.07 + random.uniform(-0.01, 0.01), wood(random.uniform(280, 420), 0.12, 0.02)) for i in range(5)]
crack = mix(shaped(bandpass(noise(0.18), 1200, 0.8), decay_env(0.03, 0.0005)), glide(150, 60, 0.25, 0.07))
save("wood_break", concat([(0.0, crack)] + planks), -5)

save("bell_small", warm_bell(A5, 0.9, 0.4), -6)
save("bell_ding", warm_bell(E6, 1.0, 0.45), -7)
save("bong", church_bell(note(57), 2.0), -4)
save("metal_ding", modes(((E5, 1.0, 0.25), (E5 * 2.0, 0.25, 0.12), (E5 * 2.92, 0.12, 0.08), (E5 * 4.1, 0.05, 0.05)), 0.5), -8)
save("clock_ring", concat([(i * 0.25, warm_bell(C5, 0.7, 0.25)) for i in range(3)]), -6)

save("chime_up", room(concat([(i * 0.12, warm_bell(f, 0.8, 0.3)) for i, f in enumerate([C5, E5, G5])]), 0.2, tail=0.5), -5)
CHIME_STEPS = (0, 2, 4, 5, 7, 9, 11, 12)
for index, step in enumerate(CHIME_STEPS, start=1):
    save(f"chime_{index}", room(warm_bell(C6 * 2 ** (step / 12), 0.6, 0.22), 0.15, tail=0.3), -6)
save("chime_chord", room(mix(*[warm_bell(f, 1.3, 0.5) for f in (C6, E6, G6, C7)], scale(felt(C5, 1.3), 0.5)),
                         0.3, tail=0.6), -4)

scratch = shaped(bandpass(noise(0.08), 2200, 0.8), lambda t, length: (0.6 + 0.4 * random.random()) * math.exp(-t / 0.03))
flare = shaped(lowpass(noise(0.35), 900), swell_env(0.08))
save("match_strike", lowpass(concat([(0.0, scratch), (0.05, scale(flare, 0.7))]), 5000), -7)
whoosh_noise = noise(0.8)
whoosh = [s * swell_env(0.3)(i / RATE, 0.8) for i, s in enumerate(lowpass(lowpass(whoosh_noise, 700), 1200))]
save("flame_whoosh", mix(whoosh, scale(shaped(lowpass(noise(0.8), 150), swell_env(0.3)), 0.8)), -6)


def whistle(length):
    n = samples(length)
    out = [0.0] * n
    phase = phase2 = 0.0
    for i in range(n):
        t = i / RATE
        f = A5 + (C6 - A5) * min(1.0, t / 0.3)
        f *= 1 + 0.004 * math.sin(2 * math.pi * 6 * t)
        phase += 2 * math.pi * f / RATE
        phase2 += 2 * math.pi * f * 1.003 / RATE
        out[i] = math.sin(phase) + 0.5 * math.sin(phase2)
    breath = scale(bandpass(noise(length), C6, 3.0), 0.8)
    return shaped(mix(out, breath), swell_env(0.4))


save("kettle_whistle", whistle(1.2), -9)


def purr(length):
    rumble = lowpass(lowpass(noise(length), 300), 300)
    def env(t, total):
        pulse = 0.5 + 0.5 * math.cos(2 * math.pi * 24 * t)
        breath = math.sin(math.pi * min(1.0, t / total)) ** 0.7
        return pulse ** 2 * breath
    return mix(shaped(rumble, env), scale(shaped(glide(52, 50, length, 10.0), env), 0.08))


save("purr", purr(1.2), -6)
squeak = glide(1300, 1600, 0.18, 0.3, ((1, 1.0), (2, 0.1)), attack=0.008)
save("squeak", shaped(squeak, lambda t, length: math.sin(math.pi * t / length)), -10)
crackles = concat([(random.uniform(0.0, 0.12), shaped(bandpass(noise(0.004), 2500, 2.0), decay_env(0.0015, 0.0003)))
                   for _ in range(16)])
save("spark", lowpass(crackles, 4500), -8)

static = shaped(bandpass(noise(1.0), 1200, 0.5), lambda t, length: (0.7 + 0.3 * math.sin(2 * math.pi * 3 * t))
                * math.sin(math.pi * t / length) ** 0.5)
pops = concat([(random.uniform(0.0, 0.95), scale(shaped(lowpass(noise(0.005), 3000), decay_env(0.0015, 0.0003)),
                                                 random.uniform(1.0, 2.5))) for _ in range(14)])
save("radio_static", mix(static, pops), -6)
beep = modes(((G5, 1.0, 10.0), (G5 * 2, 0.1, 10.0)), 0.15, attack=0.004)
save("radio_beep", shaped(beep, lambda t, length: min(1.0, (length - t) / 0.004)), -10)
page = shaped(bandpass(noise(0.25), 1800, 0.7), lambda t, length: math.sin(math.pi * t / length) * (0.6 + 0.4 * random.random()))
save("page_turn", lowpass(page, 4000), -10)
save("lock_rattle", concat([(off, metal(f, 0.06, 0.012)) for off, f in ((0.0, 1800), (0.06, 2300), (0.12, 2000), (0.2, 2600))]
                           + [(0.0, scale(wood(240, 0.1, 0.02), 0.6))]), -8)
save("flour_puff", shaped(lowpass(lowpass(noise(0.3), 600), 900), decay_env(0.08, 0.005)), -8)


def gust(length):
    raw = noise(length)
    n = len(raw)
    out = []
    x1 = x2 = y1 = y2 = 0.0
    for i, x in enumerate(raw):
        if i % 64 == 0:
            w = 2 * math.pi * (350 + 400 * math.sin(math.pi * i / n)) / RATE
            alpha = math.sin(w) / 2.4
            a0 = 1 + alpha
            b0, a1, a2 = alpha / a0, -2 * math.cos(w) / a0, (1 - alpha) / a0
        y = b0 * (x - x2) - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return shaped(out, lambda t, total: math.sin(math.pi * t / total) ** 2)


save("wind_gust", gust(1.4), -6)
save("thunder", mix(scale(shaped(lowpass(noise(0.3), 1000), decay_env(0.06, 0.004)), 0.5),
                    shaped(lowpass(lowpass(noise(2.5), 150), 120), lambda t, length: min(1.0, t / 0.08) * math.exp(-t / 0.7)),
                    glide(60, 30, 2.0, 0.6)), -4)
drops = concat([(random.uniform(0.0, 1.15), scale(modes(((random.uniform(1800, 3500), 1.0, 0.008),), 0.04),
                                                  random.uniform(0.2, 0.6))) for _ in range(140)])
bed = scale(lowpass(noise(1.2), 2000), 0.15)
save("rain_iron", lowpass(shaped(mix(drops, bed), lambda t, length: min(1.0, t / 0.1, (length - t) / 0.2)), 5000), -10)


def horn(length):
    n = samples(length)
    out = [0.0] * n
    harmonics = ((1, 1.0), (2, 0.6), (3, 0.35), (4, 0.2), (5, 0.1))
    for base, amp in ((G3, 1.0), (note(62), 0.6)):
        phase = 0.0
        for i in range(n):
            t = i / RATE
            phase += 2 * math.pi * base * (1 + 0.003 * math.sin(2 * math.pi * 4.5 * t)) / RATE
            out[i] += amp * sum(a * math.sin(h * phase) for h, a in harmonics)
    return shaped(lowpass(out, 1500), lambda t, total: min(1.0, t / 0.2) * min(1.0, (total - t) / 0.5))


save("ship_horn", horn(2.2), -5)
rub = shaped(bandpass(noise(0.6), 1100, 0.8), lambda t, length: (0.4 + 0.6 * abs(math.sin(2 * math.pi * 3 * t)))
             * math.sin(math.pi * t / length))
save("glass_wipe", mix(rub, scale(shaped(glide(1000, 1150, 0.6, 1.0), lambda t, length: math.sin(math.pi * t / length)), 0.12)), -9)
gear_hit = mix(metal(420, 0.15, 0.04), scale(shaped(lowpass(noise(0.02), 2500), decay_env(0.004, 0.0005)), 0.3))
save("gear_clank", concat([(0.0, gear_hit), (0.18, scale(metal(360, 0.15, 0.04), 0.8))]), -7)
bubbles = [(random.uniform(0.05, 0.4), scale(glide(random.uniform(300, 450), random.uniform(600, 800), 0.04, 0.02), 0.4))
           for _ in range(6)]
save("splash", concat([(0.0, shaped(lowpass(noise(0.4), 2000), decay_env(0.08, 0.002)))] + bubbles), -7)

save("reward", room(mix(arpeggio([C5, E5, G5, C6], 0.07, celesta), scale(felt(C4), 0.5)), 0.3), -5)
save("level_up", room(mix(arpeggio([C5, D5, E5, G5, C6], 0.08, celesta), scale(felt(C3), 0.5), scale(felt(G3), 0.35)), 0.3), -4)
save("item_get", room(arpeggio([G5, C6, E6], 0.07, celesta), 0.3), -5)
save("stairs_open", room(mix(arpeggio([G3, C4, E4], 0.1, felt), arpeggio([G4, C5, E5], 0.1, celesta)), 0.3), -5)
save("ball_save", room(arpeggio([E5, A5], 0.1, celesta), 0.25), -6)
save("ball_lost", room(arpeggio([G4, E4, C4], 0.2, felt), 0.3), -6)
save("game_over", room(mix(arpeggio([G5, E5, D5, C5], 0.25, celesta), concat([(0.75, felt(C3, 1.6)), (0.75, scale(felt(G3, 1.6), 0.6))])),
                       0.3), -5)
save("new_record", room(mix(arpeggio([C5, E5, G5, C6, G5, C6, E6], 0.1, celesta), scale(felt(C3), 0.5)), 0.3), -4)
glow = shaped(lowpass(noise(1.3), 500), swell_env(0.25))
pad = shaped(mix(*[modes(((f, 1.0, 5.0), (f * 2, 0.2, 3.0)), 1.3) for f in (C4, E4, G4)]), swell_env(0.3))
save("light_on", room(concat([(0.0, scale(glow, 0.5)), (0.0, scale(pad, 0.6)), (0.25, celesta(G5)), (0.33, celesta(C6))]), 0.3), -4)
