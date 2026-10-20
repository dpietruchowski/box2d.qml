import math
import os
import random
import subprocess
import sys
import time
import wave
from array import array

SR = 22050
OUT_RATE = 44100
BPM = 72
BEAT = 60.0 / BPM
BAR = 3 * BEAT
BARS = 48
N = int(round(BARS * BAR * SR))
OUT_N = N * OUT_RATE // SR
PEAK_DB = -12.0
TABLE = 8192
MASK = TABLE - 1

MUSIC_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(MUSIC_DIR))
WORK = os.path.join(ROOT, "tmp", "kestrel")
NAME = "night_watch"

CHORDS = {
    "C": (36, (55, 60, 64), (48, 55, 60, 64, 62)),
    "Am": (45, (57, 60, 64), (45, 52, 57, 60, 64)),
    "Am7": (45, (55, 60, 64), (45, 52, 57, 60, 67)),
    "F": (41, (57, 60, 65), (41, 48, 53, 57, 60)),
    "Fmaj7": (41, (57, 60, 64), (41, 48, 53, 57, 64)),
    "G": (43, (55, 59, 62), (43, 50, 55, 59, 62)),
    "Gsus4": (43, (55, 60, 62), (43, 50, 55, 60, 62)),
    "Em": (40, (55, 59, 64), (40, 47, 52, 55, 59)),
    "Em7": (40, (55, 59, 64), (40, 47, 52, 55, 62)),
    "Dm7": (38, (57, 60, 65), (38, 45, 50, 53, 60)),
}

PROGRESSION = (
    ("C", 2), ("Am7", 2), ("Fmaj7", 2), ("G", 2), ("C", 2), ("Em7", 2), ("Fmaj7", 2), ("G", 2),
    ("Am", 2), ("Em", 2), ("F", 2), ("C", 2), ("Dm7", 2), ("Am7", 2), ("F", 2), ("Gsus4", 2),
    ("C", 2), ("Am7", 2), ("Fmaj7", 2), ("Em7", 2), ("Dm7", 2), ("G", 2),
    ("Fmaj7", 2), ("Gsus4", 1), ("G", 1),
)

ARP_FIRST = ((0, 0, 0.85), (1, 1, 0.5), (2, 2, 0.6), (3, 3, 0.55), (4, 2, 0.45), (5, 1, 0.4))
ARP_SECOND = ((0, 0, 0.75), (1, 1, 0.45), (2, 4, 0.55), (4, 3, 0.45))
ARP_CODA = ((0, 0, 0.7), (2, 2, 0.4), (4, 3, 0.3))

CELESTA = (
    (3, 0, 76, 2), (3, 2, 79, 1), (4, 0, 81, 2), (4, 2, 79, 1), (5, 0, 76, 3),
    (6, 0, 72, 2), (6, 2, 74, 1), (7, 0, 74, 2), (7, 2, 76, 1), (8, 0, 74, 3),
    (9, 0, 76, 2), (9, 2, 79, 1), (10, 0, 79, 2), (10, 2, 76, 1),
    (11, 0, 74, 1), (11, 1, 76, 1), (11, 2, 79, 1), (12, 0, 71, 3),
    (13, 0, 69, 2), (13, 2, 72, 1), (14, 0, 76, 2), (14, 2, 74, 1), (15, 0, 74, 3),
    (33, 0, 76, 2), (33, 2, 79, 1), (34, 0, 81, 2), (34, 2, 79, 1), (35, 0, 76, 3),
    (36, 0, 74, 1), (36, 1, 72, 1), (36, 2, 74, 1), (37, 0, 72, 2), (37, 2, 76, 1), (38, 0, 69, 3),
    (39, 0, 71, 2), (39, 2, 74, 1), (40, 0, 79, 3), (41, 0, 77, 2), (41, 2, 76, 1), (42, 0, 74, 3),
    (43, 0, 71, 2), (43, 2, 74, 1), (44, 0, 74, 3), (45, 0, 76, 3),
)

HARMONIUM = (
    (17, 0, 72, 2), (17, 2, 71, 1), (18, 0, 69, 3), (19, 0, 67, 2), (19, 2, 69, 1), (20, 0, 71, 3),
    (21, 0, 72, 2), (21, 2, 74, 1), (22, 0, 69, 3), (23, 0, 67, 2), (23, 2, 64, 1), (24, 0, 67, 3),
    (25, 0, 65, 2), (25, 2, 69, 1), (26, 0, 72, 3), (27, 0, 71, 2), (27, 2, 69, 1), (28, 0, 67, 3),
    (29, 0, 69, 2), (29, 2, 72, 1), (30, 0, 69, 3), (31, 0, 67, 6),
)

LEVELS = {
    "piano": (0.0, -0.12),
    "celesta": (-1.5, 0.28),
    "harmonium": (-3.5, -0.3),
    "pad": (-8.0, None),
    "drone": (-9.0, 0.0),
    "sea": (-22.0, None),
}


def section_level(bar):
    if bar <= 16:
        return 0.85
    if bar <= 32:
        return 1.0
    if bar <= 44:
        return 0.92
    return 0.78


def midi_hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def make_table(partials):
    table = [sum(a * math.sin(2 * math.pi * h * i / TABLE) for h, a in partials) for i in range(TABLE)]
    peak = max(abs(s) for s in table)
    return [s / peak for s in table]


SINE = make_table(((1, 1.0),))
PAD_TABLE = make_table(((1, 1.0), (2, 0.3), (3, 0.12), (4, 0.05)))
REED_TABLE = make_table(((1, 1.0), (2, 0.5), (3, 0.3), (4, 0.14), (5, 0.07), (6, 0.03)))
BOW_TABLE = make_table(tuple((n, math.exp(-(n - 1) / 3.0) / n) for n in range(1, 11)))


def decaying(freq, partials, length, attack):
    n = int(length * SR)
    out = [0.0] * n
    for ratio, amp, tau in partials:
        f = freq * ratio
        if f > SR * 0.2:
            continue
        inc = f * TABLE / SR
        decay = math.exp(-1.0 / (tau * SR))
        phase = 0.0
        a = amp
        for i in range(n):
            out[i] += a * SINE[int(phase) & MASK]
            phase += inc
            a *= decay
    a_n = int(attack * SR)
    for i in range(a_n):
        out[i] *= math.sin(0.5 * math.pi * i / a_n) ** 2
    r_n = int(0.3 * SR)
    for i in range(r_n):
        out[n - 1 - i] *= i / r_n
    return out


def sustained(table, freq, length, attack, release, cents=0.0, vib=(0.0, 0.0), trem=(0.0, 0.0)):
    n = int(length * SR)
    inc = freq * 2 ** (cents / 1200) * TABLE / SR
    vib_inc = vib[0] * TABLE / SR
    vib_depth = vib[1]
    sig = [0.0] * n
    phase = random.random() * TABLE
    for i in range(n):
        sig[i] = table[int(phase) & MASK]
        phase += inc * (1.0 + vib_depth * SINE[int(i * vib_inc) & MASK])
    a_n = min(int(attack * SR), n // 2)
    r_n = min(int(release * SR), n - a_n)
    hold = n - a_n - r_n
    env = ([math.sin(0.5 * math.pi * i / a_n) ** 2 for i in range(a_n)] + [1.0] * hold
           + [math.cos(0.5 * math.pi * i / r_n) ** 2 for i in range(r_n)])
    trem_inc = trem[0] * TABLE / SR
    trem_depth = trem[1]
    return [s * e * (1.0 + trem_depth * SINE[int(i * trem_inc) & MASK]) for i, (s, e) in enumerate(zip(sig, env))]


def felt_piano(midi, bright):
    f = midi_hz(midi)
    tau = 2.4 * (261.6 / f) ** 0.35
    partials = [(k * math.sqrt(1 + 0.0003 * k * k), bright ** (k - 1) / k ** 1.3, tau / (1 + 0.7 * (k - 1)))
                for k in range(1, 8)]
    out = decaying(f, partials, 3.6, 0.006)
    prev = 0.0
    thump = int(0.03 * SR)
    for i in range(thump):
        prev += 0.15 * ((random.random() * 2 - 1) - prev)
        out[i] += 0.05 * bright * prev * (1 - i / thump)
    return out


def celesta(midi):
    partials = ((1, 1.0, 1.8), (2, 0.16, 0.7), (3, 0.04, 0.35), (4.2, 0.02, 0.12))
    return decaying(midi_hz(midi), partials, 3.0, 0.005)


def silent():
    return array("d", bytes(8 * N))


def add(buf, start, sig, gain):
    pos = start % N
    k = 0
    while k < len(sig):
        take = min(len(sig) - k, N - pos)
        buf[pos:pos + take] = array("d", [b + gain * s for b, s in zip(buf[pos:pos + take], sig[k:k + take])])
        k += take
        pos = 0


def at(bar, beat):
    return int(round(((bar - 1) * BAR + beat * BEAT) * SR))


def chord_slots():
    bar = 1
    slots = []
    for name, bars in PROGRESSION:
        slots.append((bar, bars, CHORDS[name]))
        bar += bars
    if bar != BARS + 1:
        raise SystemExit(f"progression covers {bar - 1} bars, expected {BARS}")
    return slots


def render_piano(rng):
    buf = silent()
    cache = {}
    for first, bars, (_, _, tones) in chord_slots():
        for offset in range(bars):
            bar = first + offset
            if bar > 46:
                pattern = ARP_CODA
            elif offset == 0:
                pattern = ARP_FIRST
            else:
                pattern = ARP_SECOND
            for eighth, tone, vel in pattern:
                vel *= section_level(bar) * rng.uniform(0.92, 1.05)
                bright = 0.45 if vel < 0.6 else 0.6
                key = (tones[tone], bright)
                if key not in cache:
                    cache[key] = felt_piano(*key)
                start = at(bar, eighth * 0.5) + int(rng.uniform(-0.008, 0.008) * SR)
                add(buf, start, cache[key], vel)
    return buf


def render_celesta(rng):
    buf = silent()
    cache = {}
    for bar, beat, midi, _ in CELESTA:
        if midi not in cache:
            cache[midi] = celesta(midi)
        start = at(bar, beat) + int(rng.uniform(0.0, 0.02) * SR)
        add(buf, start, cache[midi], 0.8 * rng.uniform(0.9, 1.05))
    return buf


def render_harmonium(rng):
    buf = silent()
    for bar, beat, midi, beats in HARMONIUM:
        length = beats * BEAT + 0.3
        f = midi_hz(midi)
        for cents in (-3.0, 3.0):
            note = sustained(REED_TABLE, f, length, 0.14, 0.35, cents, (4.5, 0.0012), (5.2, 0.05))
            add(buf, at(bar, beat), note, 0.5)
    return buf


def render_pad(rng):
    left, right = silent(), silent()
    cache = {}
    for first, bars, (_, pad, _) in chord_slots():
        length = bars * BAR + 1.8
        for midi in pad:
            for buf, cents in ((left, -6.0), (right, 6.0)):
                key = (midi, cents, length)
                if key not in cache:
                    cache[key] = sustained(PAD_TABLE, midi_hz(midi), length, 1.6, 2.0, cents, (0.23, 0.0015))
                add(buf, at(first, 0), cache[key], section_level(first))
    return left, right


def render_drone(rng):
    buf = silent()
    for first, bars, (root, _, _) in chord_slots():
        length = bars * BAR + 1.2
        note = sustained(BOW_TABLE, midi_hz(root), length, 0.9, 1.4, 0.0, (4.8, 0.0015), (0.4, 0.08))
        add(buf, at(first, 0), note, section_level(first))
    return buf


def periodic_lowpass(signal, cutoff, rate):
    a = 1.0 - math.exp(-2 * math.pi * cutoff / rate)
    prev = 0.0
    for s in signal:
        prev += a * (s - prev)
    out = [0.0] * len(signal)
    for i, s in enumerate(signal):
        prev += a * (s - prev)
        out[i] = prev
    return out


def render_sea_channel(rng):
    factor = 5
    rate = SR // factor
    n = N // factor
    white = [rng.uniform(-1, 1) for _ in range(n)]
    low = periodic_lowpass(periodic_lowpass(white, 900, rate), 900, rate)
    rumble = periodic_lowpass(periodic_lowpass(white, 150, rate), 150, rate)
    gusts = [rng.uniform(-1, 1) for _ in range(n)]
    wind_high = periodic_lowpass(gusts, 1700, rate)
    wind_low = periodic_lowpass(gusts, 450, rate)
    period = n / rate
    shift = rng.uniform(0, 2 * math.pi)
    sea = []
    for i in range(n):
        t = i / rate
        wave_env = 0.3 + 0.7 * (0.5 - 0.5 * math.cos(2 * math.pi * t * 16 / period + shift)) ** 2
        swell = 0.75 + 0.25 * math.sin(2 * math.pi * t * 3 / period + shift)
        wind_env = 0.5 + 0.5 * math.sin(2 * math.pi * t * 5 / period + 2 * shift) ** 2
        sea.append((low[i] - rumble[i]) * wave_env * swell + 0.35 * (wind_high[i] - wind_low[i]) * wind_env)
    out = array("d", bytes(8 * N))
    for i in range(n):
        a = sea[i]
        b = sea[(i + 1) % n]
        for j in range(factor):
            out[i * factor + j] = a + (b - a) * j / factor
    return out


def active_rms(buf):
    peak = max(abs(x) for x in buf) or 1.0
    threshold = peak * 0.01
    squares = [x * x for x in buf if abs(x) > threshold]
    return math.sqrt(sum(squares) / max(1, len(squares)))


def pan_gains(pan):
    angle = (pan + 1) * math.pi / 4
    return math.cos(angle) * math.sqrt(2), math.sin(angle) * math.sqrt(2)


def mix_into(master, buf, gain):
    return array("d", [m + gain * s for m, s in zip(master, buf)])


def to_frames(left, right, scale):
    frames = array("h", bytes(4 * len(left)))
    frames[0::2] = array("h", [max(-32767, min(32767, int(round(x * scale)))) for x in left])
    frames[1::2] = array("h", [max(-32767, min(32767, int(round(x * scale)))) for x in right])
    return frames


def save_wav(path, rate, frames, repeat=1):
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(rate)
        data = frames.tobytes()
        for _ in range(repeat):
            f.writeframes(data)


def impulse_response(path, rng):
    length = int(3.0 * OUT_RATE)
    rt60 = 2.4
    channels = []
    early = ((0.009, 0.22, 0.10), (0.013, 0.12, 0.20), (0.019, 0.15, 0.09),
             (0.027, 0.08, 0.14), (0.031, 0.10, 0.06), (0.041, 0.05, 0.08))
    for index in range(2):
        ir = [0.0] * length
        prev = 0.0
        start = int(0.025 * OUT_RATE)
        ramp = int(0.03 * OUT_RATE)
        for i in range(start, length):
            t = (i - start) / OUT_RATE
            a = 0.08 + 0.5 * math.exp(-t / 1.0)
            prev += a * (rng.uniform(-1, 1) - prev)
            ir[i] = prev * math.exp(-6.91 * t / rt60) * min(1.0, (i - start) / ramp)
        energy = sum(x * x for x in ir)
        scale = math.sqrt(0.4 / energy)
        ir = [x * scale for x in ir]
        ir[0] = 1.0
        for delay, gl, gr in early:
            ir[int(delay * OUT_RATE)] += gl if index == 0 else gr
        channels.append(ir)
    peak = max(abs(x) for ch in channels for x in ch)
    frames = array("h", bytes(4 * length))
    frames[0::2] = array("h", [int(round(x / peak * 32767)) for x in channels[0]])
    frames[1::2] = array("h", [int(round(x / peak * 32767)) for x in channels[1]])
    save_wav(path, OUT_RATE, frames)


def main():
    os.makedirs(WORK, exist_ok=True)
    random.seed(23)
    started = time.monotonic()
    timings = []

    def mark(label):
        timings.append((label, time.monotonic() - started))
        print(f"{timings[-1][1]:7.1f} s  {label}", flush=True)

    left, right = silent(), silent()
    stems = (
        ("piano", lambda: render_piano(random.Random(1))),
        ("celesta", lambda: render_celesta(random.Random(2))),
        ("harmonium", lambda: render_harmonium(random.Random(3))),
        ("drone", lambda: render_drone(random.Random(4))),
        ("pad", lambda: render_pad(random.Random(5))),
        ("sea", lambda: (render_sea_channel(random.Random(6)), render_sea_channel(random.Random(7)))),
    )
    reference = None
    for name, render in stems:
        result = render()
        level_db, pan = LEVELS[name]
        if isinstance(result, tuple):
            stem_l, stem_r = result
        else:
            gl, gr = pan_gains(pan)
            stem_l, stem_r = result, None
        rms = active_rms(stem_l)
        if reference is None:
            reference = rms
        gain = reference / rms * 10 ** (level_db / 20)
        if stem_r is None:
            left = mix_into(left, stem_l, gain * gl)
            right = mix_into(right, stem_l, gain * gr)
        else:
            left = mix_into(left, stem_l, gain)
            right = mix_into(right, stem_r, gain)
        mark(f"{name} (gain {gain:.3f})")

    peak = max(max(abs(x) for x in left), max(abs(x) for x in right))
    dry = os.path.join(WORK, f"{NAME}_dry.wav")
    save_wav(dry, SR, to_frames(left, right, 0.5 * 32767 / peak), repeat=3)
    del left, right
    ir_path = os.path.join(WORK, f"{NAME}_ir.wav")
    impulse_response(ir_path, random.Random(8))
    mark("dry mix and impulse response written")

    raw = os.path.join(WORK, f"{NAME}_wet.raw")
    graph = (f"[0:a]aresample={OUT_RATE}:filter_size=64:cutoff=0.97[a];"
             f"[a][1:a]afir=gtype=none:irfmt=input:maxir=4[r];"
             f"[r]highpass=f=70,lowpass=f=4200,atrim=start_sample={OUT_N}:end_sample={2 * OUT_N}[o]")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", dry, "-i", ir_path, "-filter_complex", graph,
                    "-map", "[o]", "-f", "f32le", "-c:a", "pcm_f32le", raw], check=True)
    mark("reverb and filters (ffmpeg)")

    wet = array("f")
    with open(raw, "rb") as f:
        wet.frombytes(f.read())
    if len(wet) != 2 * OUT_N:
        raise SystemExit(f"wet length {len(wet)} != {2 * OUT_N}")
    peak = max(abs(x) for x in wet)
    scale = 10 ** (PEAK_DB / 20) * 32767 / peak
    frames = array("h", [int(round(x * scale)) for x in wet])
    final = os.path.join(WORK, f"{NAME}.wav")
    save_wav(final, OUT_RATE, frames)
    os.remove(raw)
    mark("final wav")

    ogg = os.path.join(MUSIC_DIR, f"{NAME}.ogg")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", final, "-c:a", "libvorbis", "-q:a", "3", ogg], check=True)
    mark("ogg")
    print(f"{ogg}: {os.path.getsize(ogg)} bytes, {OUT_N / OUT_RATE:.1f} s")


if __name__ == "__main__":
    sys.exit(main())
