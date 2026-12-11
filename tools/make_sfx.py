"""Synthesizes the game's placeholder sound effects into audio/sfx/*.wav.
Pure maths (numpy), no samples: safe to ship, replace any file with a real
one of the same name (see docs/SOUND_LIST.md)."""
import numpy as np, wave, os
R = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'audio', 'sfx')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def t(d): return np.arange(int(R * d)) / R
def env(n, a=0.002, d=0.1, curve=6.0):
    x = np.arange(n) / R
    e = np.minimum(1.0, x / max(a, 1e-4)) * np.exp(-curve * x / max(d, 1e-4))
    return e
def noise(d): return rng.uniform(-1, 1, int(R * d))
def lp(x, a):  # one-pole low-pass, a in 0..1 (higher = brighter)
    y = np.zeros_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y
def hp(x, a): return x - lp(x, a)
def sweep(f0, f1, d, shape='sin'):
    tt = t(d); f = np.geomspace(f0, f1, len(tt)); ph = 2 * np.pi * np.cumsum(f) / R
    return np.sin(ph) if shape == 'sin' else np.sign(np.sin(ph)) * 0.6
def tone(f, d, harm=(1,), shape=None):
    tt = t(d); return sum(np.sin(2 * np.pi * f * h * tt) / (i + 1) for i, h in enumerate(harm))
def pad(x, d):
    n = int(R * d); return np.concatenate([x, np.zeros(max(0, n - len(x)))])
def mix(*xs):
    n = max(len(x) for x in xs); return sum(pad(x, n / R) for x in xs)
def save(name, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    # tiny fade-out to avoid clicks
    f = min(len(x), 200); x[-f:] *= np.linspace(1, 0, f)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

# Puck on paddle: plastic clack = noise click + two damped resonances.
d = 0.09; n = int(R * d)
clack = hp(noise(d), 0.5) * env(n, 0.0005, 0.012) + (tone(1850, d) + 0.6 * tone(3100, d)) * env(n, 0.0005, 0.03)
save('hit', clack, 0.7)
# Wall: lower, woodier thunk.
d = 0.12; n = int(R * d)
save('wall', lp(noise(d), 0.25) * env(n, 0.0005, 0.02) + tone(420, d, (1, 2.3)) * env(n, 0.001, 0.04), 0.55)
# Goal: arcade horn chord + rising chime.
d = 0.9; n = int(R * d)
horn = (sweep(220, 230, d, 'sq') + sweep(277, 290, d, 'sq') + sweep(330, 345, d, 'sq')) * env(n, 0.01, 0.6, 3)
chime = mix(*[pad(np.zeros(int(R * 0.08 * i)), 0) if False else np.concatenate([np.zeros(int(R * 0.08 * i)), tone(f, 0.4, (1, 2, 3)) * env(int(R * 0.4), 0.002, 0.25)]) for i, f in enumerate([659, 784, 988, 1319])])
save('goal', mix(lp(horn, 0.3) * 0.6, chime), 0.8)
# Goal against: descending buzzer.
d = 0.7; n = int(R * d)
save('goal_against', lp(sweep(330, 110, d, 'sq'), 0.2) * env(n, 0.01, 0.5, 2.5), 0.6)
# Power shot: noise whoosh + zap sweep.
d = 0.45; n = int(R * d)
wh = lp(noise(d), 0.15) * np.sin(np.linspace(0, np.pi, n)) ** 2
zap = sweep(2400, 300, 0.25) * env(int(R * 0.25), 0.001, 0.2, 4)
save('smash', mix(wh * 1.2, zap * 0.7), 0.85)
# Strip: sparkle arpeggio.
parts = [np.concatenate([np.zeros(int(R * 0.06 * i)), tone(f, 0.5, (1, 2)) * env(int(R * 0.5), 0.002, 0.3)]) for i, f in enumerate([880, 1109, 1319, 1760, 2217])]
save('strip', mix(*parts), 0.7)
# Warn: two-tone alert.
a = tone(880, 0.09, (1, 3)) * env(int(R * .09), .002, .2, 2); b = tone(660, 0.12, (1, 3)) * env(int(R * .12), .002, .2, 2)
save('warn', np.concatenate([a, np.zeros(int(R * .03)), b]), 0.55)
# Click.
save('click', hp(noise(0.03), 0.6) * env(int(R * .03), .0003, .004) + tone(1500, 0.03) * env(int(R * .03), .0003, .01), 0.5)
# Win / lose jingles.
parts = [np.concatenate([np.zeros(int(R * 0.12 * i)), tone(f, 0.45, (1, 2, 3)) * env(int(R * .45), .003, .35, 3)]) for i, f in enumerate([523, 659, 784, 1047])]
save('win', mix(*parts), 0.75)
parts = [np.concatenate([np.zeros(int(R * 0.16 * i)), tone(f, 0.5, (1, 2)) * env(int(R * .5), .003, .4, 3)]) for i, f in enumerate([392, 330, 262, 196])]
save('lose', mix(*parts), 0.65)
# Pull (magnet, Lux's Pull, Come Back): reversed whoosh that sucks inward.
d = 0.6; n = int(R * d)
pull = lp(noise(d), 0.08) * np.linspace(0, 1, n) ** 2 + sweep(200, 900, d) * 0.3 * np.linspace(0, 1, n) ** 3
save('pull', pull, 0.6)
# Push (Repel, Nyx's Push): burst outward.
push = lp(noise(d), 0.12) * env(n, 0.002, 0.25, 3) + sweep(700, 150, d) * 0.4 * env(n, 0.002, 0.3, 3)
save('push', push, 0.6)
# Hex: dark detuned wobble.
d = 0.8; n = int(R * d); tt = t(d)
hexs = (np.sin(2 * np.pi * 110 * tt + 3 * np.sin(2 * np.pi * 6 * tt)) + np.sin(2 * np.pi * 116 * tt)) * env(n, 0.05, 0.6, 2)
save('hex', lp(hexs, 0.2), 0.6)
# Vanish: shimmer fading up and away.
d = 0.6; n = int(R * d)
sh = sum(np.sin(2 * np.pi * f * t(d)) for f in (1800, 2400, 3150)) * np.exp(-5 * t(d)) * (0.5 + 0.5 * np.sin(2 * np.pi * 30 * t(d)))
save('vanish', sh, 0.45)
# Swerve: quick zip.
save('swerve', sweep(400, 2000, 0.18) * env(int(R * .18), .002, .15, 3), 0.5)
# Ghost puck pop (glitch blip).
g = np.sign(np.sin(2 * np.pi * 900 * t(0.08))) * env(int(R * .08), .001, .05) * (rng.uniform(size=int(R * .08)) > 0.3)
save('decoy', g, 0.4)
# Knocked back: thump.
d = 0.25; n = int(R * d)
save('knock', sweep(160, 50, d) * env(n, 0.001, 0.15, 3) + lp(noise(d), 0.1) * env(n, 0.001, 0.05), 0.75)
# Sticky catch: soft squelch blip.
save('catch', sweep(600, 300, 0.12) * env(int(R * .12), .002, .1, 3) + lp(noise(.12), .05) * env(int(R * .12), .002, .05), 0.5)
# Power ready (meter full): rising sparkle.
save('ready', sweep(500, 1500, 0.3) * env(int(R * .3), .01, .3, 2), 0.45)
print(sorted(os.listdir(OUT)))
