"""Compose and render Overdrive Angels' original synthwave tracks.

Everything here is written for the game: the chords, bass lines, arps and
melodies below, and the synth voices that play them (numpy + scipy, no
samples). So the music belongs to the project and needs no licence.

    python3 tools/make_synthwave.py            # writes audio/music/*.ogg

Tracks:
    menu_synth.ogg   "Afterglow Drive"  100 BPM, A minor, menus
    match_synth.ogg  "Overdrive Hearts" 120 BPM, F minor, on the table
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal

SR = 44100
RNG = np.random.default_rng(84)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "music")


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


# ---------------------------------------------------------------- oscillators
def _blep(t, dt):
    out = np.zeros_like(t)
    a = t < dt
    x = t[a] / dt[a] if np.ndim(dt) else t[a] / dt
    out[a] = x + x - x * x - 1.0
    b = t > 1.0 - dt
    x = (t[b] - 1.0) / (dt[b] if np.ndim(dt) else dt)
    out[b] = x * x + x + x + 1.0
    return out


def saw(freq, n, phase0=0.0, vib=None):
    f = np.full(n, freq, dtype=np.float64)
    if vib is not None:
        f = f * vib
    dt = f / SR
    ph = (phase0 + np.cumsum(dt)) % 1.0
    return 2.0 * ph - 1.0 - _blep(ph, dt)


def pulse(freq, n, width=0.5, phase0=0.0, vib=None):
    a = saw(freq, n, phase0, vib)
    b = saw(freq, n, (phase0 + width) % 1.0, vib)
    return 0.5 * (a - b)


def env_adsr(n, a, d, s, r, gate):
    """gate: samples the key is held; total length n (includes release)."""
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    g = gate / SR
    rel = t >= g
    if rel.any():
        lvl = e[min(gate, n - 1)]
        e[rel] = lvl * np.exp(-(t[rel] - g) / max(r, 1e-4))
    return e


def lp(x, cut, order=2):
    b, a = signal.butter(order, min(cut, SR * 0.45) / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def hp(x, cut, order=2):
    b, a = signal.butter(order, cut / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi):
    b, a = signal.butter(2, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x)


# ------------------------------------------------------------------ voices
def v_kick(n_len=0.45):
    n = int(n_len * SR)
    t = np.arange(n) / SR
    f = 46 + 110 * np.exp(-t / 0.035)
    ph = np.cumsum(f) / SR
    body = np.sin(2 * np.pi * ph) * np.exp(-t / 0.22)
    click = hp(RNG.standard_normal(n), 2500) * np.exp(-t / 0.004) * 0.25
    return np.tanh(1.6 * (body + click))


def v_snare(n_len=0.6):
    n = int(n_len * SR)
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.06) * 0.6
    noise = bp(RNG.standard_normal(n), 900, 7000) * np.exp(-t / 0.16)
    return tone + noise * 0.9


def v_hat(open_=False):
    n = int((0.32 if open_ else 0.07) * SR)
    t = np.arange(n) / SR
    x = hp(RNG.standard_normal(n), 7500)
    return x * np.exp(-t / (0.12 if open_ else 0.022)) * 0.5


def v_bass(m, dur, bright=1.0):
    n = int((dur + 0.08) * SR)
    gate = int(dur * SR)
    f = hz(m)
    x = saw(f, n) + 0.6 * saw(f * 1.004, n, 0.3) + 0.5 * pulse(f / 2, n, 0.5)
    e = env_adsr(n, 0.004, 0.12, 0.65, 0.05, gate)
    fe = np.exp(-np.arange(n) / SR / 0.09)
    dark, brt = lp(x, 260, 4), lp(x, 260 + 1900 * bright, 4)
    return (dark * (1 - fe) + brt * fe) * e * 0.55


def v_pad(notes, dur):
    n = int((dur + 1.2) * SR)
    gate = int(dur * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    for m in notes:
        for k in range(5):
            det = 1 + (k - 2) * 0.0045
            v = saw(hz(m) * det, n, RNG.random())
            pan = (k - 2) / 2.0 * 0.8
            L += v * (1 - pan) * 0.5
            R += v * (1 + pan) * 0.5
    e = env_adsr(n, 0.35, 0.6, 0.8, 0.9, gate)
    return lp(L, 2400, 2) * e * 0.06, lp(R, 2400, 2) * e * 0.06


def v_pluck(m, dur):
    n = int((dur + 0.25) * SR)
    gate = int(dur * SR)
    f = hz(m)
    x = pulse(f, n, 0.3) + 0.5 * saw(f * 1.006, n, 0.2)
    e = env_adsr(n, 0.002, 0.11, 0.25, 0.12, gate)
    fe = np.exp(-np.arange(n) / SR / 0.06)
    return (lp(x, 900, 2) * (1 - fe) + lp(x, 5200, 2) * fe) * e * 0.22


def v_lead(m, dur):
    n = int((dur + 0.35) * SR)
    gate = int(dur * SR)
    t = np.arange(n) / SR
    depth = np.clip((t - 0.25) / 0.4, 0, 1) * 0.006
    vib = 1 + depth * np.sin(2 * np.pi * 5.4 * t)
    f = hz(m)
    x = saw(f, n, 0, vib) + 0.7 * saw(f * 1.007, n, 0.4, vib) + 0.4 * pulse(f * 2, n, 0.5, 0, vib)
    e = env_adsr(n, 0.015, 0.4, 0.75, 0.25, gate)
    return lp(x, 3600, 2) * e * 0.16


# ------------------------------------------------------------------ mixing
class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * SR) + SR * 4
        self.bus = {k: np.zeros((2, self.n)) for k in ("drums", "snare", "bass", "pad", "arp", "lead")}
        self.kicks = []

    def add(self, bus, t, x, pan=0.0, gain=1.0):
        i = int(t * SR)
        if isinstance(x, tuple):
            l, r = x
        else:
            l = x * (1 - pan) * 0.5 * 2 ** 0.5
            r = x * (1 + pan) * 0.5 * 2 ** 0.5
        j = min(self.n, i + len(l))
        self.bus[bus][0, i:j] += l[: j - i] * gain
        self.bus[bus][1, i:j] += r[: j - i] * gain


def reverb_ir(seconds, seed, damp=6000):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    ir = r.standard_normal(n) * np.exp(-6.9 * t / seconds)
    ir = lp(ir, damp, 1)
    ir[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))
    return ir / np.sqrt(np.sum(ir ** 2))


def stereo_reverb(x, seconds, wet, seed=1, gate=None):
    irl, irr = reverb_ir(seconds, seed), reverb_ir(seconds, seed + 7)
    if gate:  # gated reverb: chop the tail hard, the 80s snare sound
        g = int(gate * SR)
        irl[g:] = 0
        irr[g:] = 0
        irl[:g] *= np.linspace(1.2, 0.8, g)
        irr[:g] *= np.linspace(1.2, 0.8, g)
    mono = x.mean(axis=0)
    l = signal.fftconvolve(mono, irl)[: x.shape[1]]
    r = signal.fftconvolve(mono, irr)[: x.shape[1]]
    return x + wet * np.vstack([l, r])


def ping_pong(x, delay, fb, wet):
    d = int(delay * SR)
    out = x.copy()
    tap = x.mean(axis=0) * wet
    side = 0
    while np.max(np.abs(tap)) > 1e-3 and d * (side + 1) < x.shape[1]:
        off = d * (side + 1)
        out[side % 2, off:] += tap[: x.shape[1] - off]
        tap = lp(tap * fb, 4500, 1)
        side += 1
    return out


def sidechain(n, kicks, depth=0.55, rel=0.16):
    g = np.ones(n)
    t = np.arange(int(0.6 * SR)) / SR
    curve = 1 - depth * np.exp(-t / rel)
    for k in kicks:
        i = int(k * SR)
        j = min(n, i + len(curve))
        g[i:j] = np.minimum(g[i:j], curve[: j - i])
    return g


def master(mix, seconds, out_path):
    b = mix.bus
    sc = sidechain(mix.n, mix.kicks)
    b["snare"] = stereo_reverb(b["snare"], 1.2, 0.9, seed=3, gate=0.28)
    b["arp"] = ping_pong(b["arp"], 60 / mix.bpm * 0.75, 0.45, 0.5)
    b["lead"] = ping_pong(b["lead"], 60 / mix.bpm * 0.75, 0.35, 0.35)
    for k in ("pad", "arp", "lead"):
        b[k] = stereo_reverb(b[k], 3.2, 0.55 if k != "lead" else 0.4, seed=11)
    for k in ("pad", "bass", "arp"):
        b[k] = b[k] * sc
    y = b["drums"] + b["snare"] * 0.8 + b["bass"] + b["pad"] + b["arp"] * 0.8 + b["lead"]
    # loop: fold the tail past the end back onto the start
    L = int(seconds * SR)
    tail = y[:, L:]
    y = y[:, :L].copy()
    y[:, : tail.shape[1]] += tail
    y = np.tanh(y / np.max(np.abs(y)) * 1.25)
    # sit near the other tracks (about -19 LUFS) so crossfades don't jump
    rms = np.sqrt(np.mean(y ** 2))
    y = y * min(10 ** (-21.5 / 20) / rms, 0.89 / np.max(np.abs(y)))
    pcm = (y.T * 32767).astype("<i2").tobytes()
    with tempfile.NamedTemporaryFile(suffix=".raw", delete=False) as f:
        f.write(pcm)
        raw = f.name
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2",
                    "-i", raw, "-c:a", "libvorbis", "-q:a", "4", out_path], check=True)
    os.unlink(raw)
    print("wrote", out_path, f"{seconds:.1f}s")


def drums(mix, bar, beat, sec, four_floor=True, snare=True, hats="8", open_off=False):
    t0 = bar * 4 * beat
    kick = v_kick()
    for q in range(4):
        if four_floor or q in (0, 2):
            mix.add("drums", t0 + q * beat, kick, gain=0.95)
            mix.kicks.append(t0 + q * beat)
    if snare:
        for q in (1, 3):
            mix.add("snare", t0 + q * beat, v_snare(), gain=0.4)
    step = {"8": 0.5, "16": 0.25}.get(hats)
    if step:
        k = 0
        while k * step < 4:
            pos = k * step
            off = abs(pos % 1 - 0.5) < 1e-6
            if open_off and off:
                mix.add("drums", t0 + pos * beat, v_hat(True), pan=0.2, gain=0.14)
            else:
                mix.add("drums", t0 + pos * beat, v_hat(), pan=0.25, gain=0.17 if off else 0.1)
            k += 1


# ------------------------------------------------------------------ tracks
def afterglow_drive():
    bpm = 100
    beat = 60 / bpm
    bars = 32
    sec = bars * 4 * beat
    mix = Mix(sec)
    mix.bpm = bpm
    chords = [(57, [57, 60, 64]), (53, [53, 57, 60]), (48, [55, 60, 64]), (55, [55, 59, 62])]  # Am F C G
    melody = [
        (0, 1.5, 76), (1.5, .5, 74), (2, 1, 72), (3, 1, 71),
        (4, 3, 72), (7, 1, 69),
        (8, 1, 67), (9, 1, 72), (10, 2, 76),
        (12, 3, 74), (15, 1, 71),
        (16, 1, 76), (17, 1, 79), (18, 2, 81),
        (20, 1.5, 77), (21.5, .5, 76), (22, 2, 72),
        (24, 1, 74), (25, 1, 76), (26, 2, 79),
        (28, 1, 79), (29, 1, 77), (30, 2, 74),
    ]
    for bar in range(bars):
        root, notes = chords[bar % 4]
        t0 = bar * 4 * beat
        sect = bar // 8
        mix.add("pad", t0, v_pad([n + 12 for n in notes], 4 * beat))
        # arp: chord tones up and down, 16ths
        tones = [n + 12 for n in notes] + [n + 24 for n in notes]
        order = [0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 3] if sect != 2 else [0, 2, 4, 5, 3, 1, 2, 4] * 2
        for k, o in enumerate(order):
            if sect == 0 and bar < 2 and k % 2:
                continue
            mix.add("arp", t0 + k * beat / 4, v_pluck(tones[o], beat / 4 * 0.9), pan=0.35 * ((k % 2) * 2 - 1))
        if bar >= 4:
            for k in range(8):  # driving 8th bass with an octave pop
                m = root - 12 + (12 if k in (3, 7) else 0)
                mix.add("bass", t0 + k * beat / 2, v_bass(m, beat / 2 * 0.85, 0.7 + 0.3 * (k % 2)))
        if bar >= 8:
            drums(mix, bar, beat, sec, four_floor=sect != 2, hats="16" if sect == 3 else "8", open_off=sect == 3)
        elif bar >= 6:
            drums(mix, bar, beat, sec, four_floor=False, snare=bar == 7, hats="8")
        if sect in (1, 3):
            shift = 12 if sect == 3 and bar % 8 >= 4 else 0
            for s, d, m in melody:
                if int(s // 4) == bar % 8:
                    mix.add("lead", t0 + (s % 4) * beat, v_lead(m + shift - 12 * (sect == 1), d * beat * 0.95), pan=-0.1)
    master(mix, sec, os.path.join(OUT, "menu_synth.ogg"))


def overdrive_hearts():
    bpm = 120
    beat = 60 / bpm
    bars = 40
    sec = bars * 4 * beat
    mix = Mix(sec)
    mix.bpm = bpm
    chords = [(41, [65, 68, 72]), (37, [61, 65, 68]), (44, [68, 72, 75]), (39, [63, 67, 70])]  # Fm Db Ab Eb
    melody = [
        (0, .5, 72), (.5, .5, 75), (1, 1, 77), (2, .5, 75), (2.5, 1.5, 72),
        (4, 1, 73), (5, .5, 72), (5.5, 2.5, 68),
        (8, .5, 72), (8.5, .5, 75), (9, 1, 80), (10, 1, 79), (11, 1, 75),
        (12, 2, 79), (14, 1, 77), (15, 1, 75),
        (16, 1, 84), (17, 1, 80), (18, 2, 77),
        (20, 1, 80), (21, 1, 77), (22, 2, 73),
        (24, 1, 75), (25, .5, 77), (25.5, 1.5, 80), (27, 1, 84),
        (28, 2, 82), (30, 1, 79), (31, 1, 77),
    ]
    for bar in range(bars):
        root, notes = chords[bar % 4]
        t0 = bar * 4 * beat
        sect = bar // 8  # 0 build, 1 lead, 2 lead, 3 breakdown, 4 lead high
        mix.add("pad", t0, v_pad(notes, 4 * beat), gain=0.8 if sect != 3 else 1.2)
        tones = notes + [n + 12 for n in notes]
        order = [0, 2, 1, 3, 2, 4, 3, 5] * 2
        for k, o in enumerate(order):
            mix.add("arp", t0 + k * beat / 4, v_pluck(tones[o], beat / 4 * 0.8), pan=0.4 * ((k % 2) * 2 - 1),
                    gain=0.8 if sect != 3 else 1.1)
        if sect != 3 or bar % 8 >= 6:
            for k in range(16):  # galloping 16th bass, the outrun engine
                m = root - 12 + (12 if k % 4 == 2 else 0)
                mix.add("bass", t0 + k * beat / 4, v_bass(m, beat / 4 * 0.8, 0.5 + 0.5 * (k % 4 == 0)), gain=0.8)
        if sect == 0:
            drums(mix, bar, beat, sec, snare=bar >= 4, hats="8" if bar >= 2 else None)
        elif sect == 3:
            drums(mix, bar, beat, sec, four_floor=False, snare=bar % 8 >= 4, hats="16" if bar % 8 >= 6 else None)
        else:
            drums(mix, bar, beat, sec, hats="16" if sect == 4 else "8", open_off=sect != 1)
        if sect in (1, 2, 4):
            shift = 12 if sect == 4 else 0
            for s, d, m in melody:
                if int(s // 4) == bar % 8:
                    mix.add("lead", t0 + (s % 4) * beat, v_lead(m + shift - (12 if sect == 1 else 0), d * beat * 0.95))
    master(mix, sec, os.path.join(OUT, "match_synth.ogg"))


if __name__ == "__main__":
    which = sys.argv[1:] or ["menu", "match"]
    if "menu" in which:
        afterglow_drive()
    if "match" in which:
        overdrive_hearts()
