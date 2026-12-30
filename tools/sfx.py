#!/usr/bin/env python3
"""Every sound effect, made from nothing but arithmetic: game/snd/*.wav (22,050 Hz, 16 bit, one channel).
sfx.py NAME ... writes only these."""
import os
import sys
import wave

import numpy as np
from scipy import signal as sg

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'snd')
R = 22050
rng = np.random.default_rng(77)


def t(s):
    return np.arange(int(s * R)) / R


def noise(s):
    return rng.uniform(-1, 1, int(s * R))


def low(x, f, o=2):
    return sg.sosfilt(sg.butter(o, min(f, R * .49), 'low', fs=R, output='sos'), x)


def high(x, f, o=2):
    return sg.sosfilt(sg.butter(o, f, 'high', fs=R, output='sos'), x)


def band(x, a, b, o=2):
    return sg.sosfilt(sg.butter(o, (a, min(b, R * .49)), 'band', fs=R, output='sos'), x)


def env(n, attack, decay, curve=1.0):
    e = np.exp(-np.arange(n) / R / decay) ** curve
    a = max(int(attack * R), 1)
    e[:a] *= np.linspace(0, 1, a)
    return e


def sweep(s, f0, f1, shape='sine', k=1.0):
    q = np.linspace(0, 1, int(s * R)) ** k
    ph = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** q) / R
    return np.sin(ph) if shape == 'sine' else (sg.square(ph) if shape == 'square' else sg.sawtooth(ph))


def moving(x, f0, f1, q=1.0, blocks=48, kind='low'):
    """A filter whose corner slides from f0 to f1."""
    out = np.zeros(len(x))
    edges = np.linspace(0, len(x), blocks + 1).astype(int)
    zi = None
    for i in range(blocks):
        f = f0 * (f1 / f0) ** ((i / (blocks - 1)) ** q)
        sos = sg.butter(2, min(f, R * .48), kind, fs=R, output='sos')
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[edges[i]:edges[i + 1]], zi = sg.sosfilt(sos, x[edges[i]:edges[i + 1]], zi=zi)
    return out


def echo(x, secs, wet, tail=.6):
    n = int(tail * R)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / R / secs)
    ir = low(ir, 3200)
    y = sg.fftconvolve(np.concatenate([x, np.zeros(n)]), ir)[:len(x) + n]
    y /= max(np.abs(y).max(), 1e-9)
    return np.concatenate([x, np.zeros(n)]) + y * wet * np.abs(x).max()


def ring(x, cross=.25):
    """Makes a sound meet its own start, so it can loop."""
    n = int(cross * R)
    f = np.sqrt(np.linspace(0, 1, n))
    body = x[n:].copy()
    body[-n:] = body[-n:] * f[::-1] + x[:n] * f
    return body


def save(name, x, peak=.9):
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        return
    x = np.asarray(x, float)
    x = x - x.mean()
    x = np.tanh(x / max(np.abs(x).max(), 1e-9) * 1.3) / np.tanh(1.3) * peak
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    print('%-10s %5.2f s' % (name, len(x) / R), end='  ')


# ---- loops
s = 3.25
n = noise(s)
e = low(n, 420, 3) * 1.5 + band(n, 700, 1500) * .5 + band(noise(s), 2600, 3400, 1) * .16
wh = sum(np.sin(2 * np.pi * f * t(s) + np.sin(2 * np.pi * 5.1 * t(s)) * .7) * a for f, a in ((1480, .06), (2217, .035), (740, .05)))
e = e / np.abs(e).max() + wh + np.sin(2 * np.pi * 74 * t(s)) * .22 + np.sin(2 * np.pi * 111 * t(s)) * .12
save('engine', ring(e), .8)
b = low(noise(s), 240, 3) * 2.6 + band(noise(s), 300, 900) * .7
crackle = low((rng.random(int(s * R)) > .9965) * rng.uniform(-1, 1, int(s * R)) * 14, 1800)
save('burner', ring(b / np.abs(b).max() + crackle * .22), .9)
wi = band(noise(4.25), 300, 1100, 1) * (1 + .4 * np.sin(2 * np.pi * .75 * t(4.25)))
save('wind', ring(wi), .7)
ra = high(noise(3.25), 1800) * .5
ra += band((rng.random(int(3.25 * R)) > .997) * rng.uniform(-1, 1, int(3.25 * R)) * 9, 900, 4200)
save('rain', ring(ra), .6)
q = t(.24)
save('warn', np.concatenate([np.sign(np.sin(2 * np.pi * 1175 * q[:len(q) // 2])) * .5, np.sign(np.sin(2 * np.pi * 880 * q[:len(q) // 2])) * .5]), .5)
q = t(.9)
save('alarm', low(sg.sawtooth(2 * np.pi * 440 * q) * (q < .42), 2400), .5)
q = t(.32)
save('seek', np.sin(2 * np.pi * 760 * q) * (q < .10), .5)

# ---- guns and bangs
def shot(s_, body, bright, crack):
    n_ = int(s_ * R)
    x = low(noise(s_), bright) * env(n_, .0006, .022) + sweep(s_, body * 2.6, body * .7) * env(n_, .0005, .034) * 1.1
    return x + high(noise(s_), 2500) * env(n_, .0004, .006) * crack


save('gun', shot(.16, 130, 3600, .8), .8)
save('gun2', echo(shot(.16, 190, 2600, .5), .10, .5, .25), .7)
save('flak', echo(shot(.26, 74, 1500, .4), .16, .7, .4), .85)
for i, (len_, f, big) in enumerate(((1.7, 58, 1.0), (2.2, 46, 1.2), (2.9, 36, 1.5))):
    n_ = int(len_ * R)
    x = moving(noise(len_), 5200, 90, .45) * env(n_, .002, .34 * big) * 1.6
    x += sweep(len_, f * 3.4, f * .55, k=.4) * env(n_, .002, .40 * big) * 1.2
    x += low((rng.random(n_) > .9990) * rng.uniform(-1, 1, n_) * 16, 1400) * env(n_, .06, .55 * big)
    save('boom%d' % (i + 1), echo(np.tanh(x * 1.5), .5 * big, .35, .9))
for i in (1, 2):
    len_ = 3.4
    n_ = int(len_ * R)
    x = moving(noise(len_), 2600 if i == 1 else 900, 60, .5) * (env(n_, .004, .5) + .6 * np.roll(env(n_, .1, .7), int(.4 * R)))
    save('thunder%d' % i, echo(x, 1.1, .8, 1.6))
n_ = int(1.5 * R)
x = moving(noise(1.5), 700, 3600, .3, kind='low') * env(n_, .015, .42) + band(noise(1.5), 900, 2600) * env(n_, .01, .30) * .8
save('missile', echo(x, .3, .3))
x = sweep(.5, 92, 40) * env(int(.5 * R), .001, .10) * 1.2 + low(noise(.5), 2400) * env(int(.5 * R), .001, .05)
save('hurt', x + band(noise(.5), 1500, 3400) * env(int(.5 * R), .001, .09) * .5)
x = low(noise(1.1), 1500) * env(int(1.1 * R), .002, .22) + sum(np.sin(2 * np.pi * f * t(1.1)) * env(int(1.1 * R), .001, d) * .35 for f, d in ((214, .3), (341, .2), (587, .12)))
save('crash', echo(x, .3, .3))
x = band(noise(.12), 700, 3400) * env(int(.12 * R), .0005, .014)
save('hit', x + sweep(.12, 520, 190) * env(int(.12 * R), .0005, .02) * .7, .8)
save('tink', sum(np.sin(2 * np.pi * f * t(.3)) * env(int(.3 * R), .0004, d) for f, d in ((2890, .05), (4310, .03), (6120, .02))), .5)
x = moving(noise(.22), 6500, 900, 1.0, kind='low') * np.sin(np.linspace(0, np.pi, int(.22 * R))) ** 2
save('zip', high(x, 900), .7)
x = moving(noise(1.1), 500, 3800, 1.0, 40) * np.sin(np.linspace(0, np.pi, int(1.1 * R))) ** 2.4
save('whoosh', x, .8)
x = moving(noise(.72), 420, 2600, .8, 30) * np.sin(np.linspace(0, np.pi, int(.72 * R))) ** 1.6 * (1 + .6 * np.sin(2 * np.pi * 7 * t(.72)))
save('roll', x, .8)
x = low(noise(1.3), 1300) * env(int(1.3 * R), .02, .3) * (1 + .3 * np.sin(2 * np.pi * 9 * t(1.3)))
save('splash', x + high(noise(1.3), 2200) * env(int(1.3 * R), .05, .28) * .5, .85)
x = np.concatenate([shot(.12, 90, 3000, 1.0) * 1.2, moving(noise(1.3), 5000, 700, .7) * env(int(1.3 * R), .01, .5)])
save('eject', echo(x, .3, .25))
x = low(noise(.9), 900) * env(int(.9 * R), .004, .09) * 1.5 + band(noise(.9), 200, 900) * env(int(.9 * R), .1, .3) * (1 + .8 * np.sin(2 * np.pi * 13 * t(.9)))
save('chute', x)
x = sum(np.sin(2 * np.pi * f * t(.5)) * env(int(.5 * R), .0006, d) for f, d in ((180, .09), (420, .05), (910, .03)))
save('clunk', x + low(noise(.5), 1800) * env(int(.5 * R), .0005, .02) + np.roll(x, int(.09 * R)) * .6)

# ---- small ones
beep = lambda f, s_, d, sh='sine': (np.sin(2 * np.pi * f * t(s_)) if sh == 'sine' else np.sign(np.sin(2 * np.pi * f * t(s_))) * .5) * env(int(s_ * R), .002, d)
save('locked', np.concatenate([beep(1320, .07, .2, 'sq'), beep(1760, .20, .10, 'sq')]), .5)
save('tick', beep(980, .06, .02, 'sq'), .5)
save('move', beep(540, .06, .02) + beep(1080, .06, .01) * .4, .6)
save('accept', np.concatenate([beep(520, .06, .06), beep(784, .18, .07)]), .6)
save('empty', beep(150, .12, .03, 'sq') + low(noise(.12), 900) * env(int(.12 * R), .001, .015), .6)
save('jam', np.concatenate([low(noise(.05), 2000) * .8, np.zeros(400), low(noise(.09), 1200) * env(int(.09 * R), .001, .02)]) + 0, .7)
x = band(noise(.11), 900, 3000) * env(int(.11 * R), .001, .03)
save('click', x + beep(1900, .11, .012) * .4, .5)

# ---- the second round: Mach 1, wheels, bombs
len_ = 3.2
n_ = int(len_ * R)
one = moving(noise(len_), 5200, 60, .35) * env(n_, .0008, .13) * 1.7 + sweep(len_, 120, 24, k=.35) * env(n_, .001, .30) * 1.7
x = one + np.roll(one, int(.13 * R)) * .85 + low(noise(len_), 160) * env(n_, .05, .8) * 1.6
x[:int(.13 * R)] = one[:int(.13 * R)]
save('sonic', echo(np.tanh(x * 1.6), .9, .45, 1.3), .98)
n_ = int(.95 * R)
q = t(.95)
squeal = sum(np.sin(2 * np.pi * f * q * (1 - .10 * q)) for f in (1180, 1735, 2390)) * env(n_, .004, .11) * .30
save('touch', low(noise(.95), 420) * env(n_, .002, .10) * 2.2 + squeal + band(noise(.95), 900, 3000) * env(n_, .01, .16) * .7 + np.roll(low(noise(.95), 300) * env(n_, .002, .07) * 1.2, int(.16 * R)), .85)
q = t(1.7)
n_ = len(q)
whine = np.sin(2 * np.pi * np.cumsum(260 + 130 * np.minimum(q / .5, 1)) / R) * .28 + sg.sawtooth(2 * np.pi * np.cumsum(130 + 65 * np.minimum(q / .5, 1)) / R) * .13
x = (whine + band(noise(1.7), 300, 1500) * .45) * np.minimum(q / .08, 1) * (q < 1.36)
thud = low(noise(.34), 700) * env(int(.34 * R), .001, .06) * 1.8 + sweep(.34, 150, 60) * env(int(.34 * R), .001, .07)
x[int(1.34 * R):int(1.34 * R) + len(thud)] += thud
save('gear', low(x, 3000), .8)
x = sum(np.sin(2 * np.pi * f * t(.55)) * env(int(.55 * R), .0006, d) for f, d in ((140, .07), (330, .04), (1240, .015))) + low(noise(.55), 1400) * env(int(.55 * R), .001, .03)
save('release', x + moving(noise(.55), 2600, 500, .8, 24) * env(int(.55 * R), .05, .14) * .6, .8)
q = t(.56)
save('pull', np.sin(2 * np.pi * np.cumsum(520 + 640 * (q / .40)) / R) * (q < .40) * np.minimum(q / .01, 1), .55)
s = 2.6
q = t(s)
breath = band(noise(s), 500, 2300) * (np.clip(np.sin(2 * np.pi * q / 1.3), 0, 1) ** 1.6 + .55 * np.clip(-np.sin(2 * np.pi * q / 1.3), 0, 1) ** 2.2)
save('breath', breath, .6)
s = 2.25
x = low(noise(s), 210, 3) * 2.2 + band(noise(s), 500, 1100) * .22 + low((rng.random(int(s * R)) > .9985) * rng.uniform(-1, 1, int(s * R)) * 30, 260)
save('tyres', ring(x), .8)

# ---- the third round: what falls, burns and comes down
s = 2.25
q = t(s)
f = 940 * (1 + .010 * np.sin(2 * np.pi * 6.5 * q))        # the whistle of a falling bomb; the game slides its pitch down
x = np.sin(2 * np.pi * np.cumsum(f) / R) * .5 + np.sin(2 * np.pi * np.cumsum(f * 2.01) / R) * .12 + band(noise(s), 700, 1500) * .35
save('whistle', ring(x), .5)
len_ = 2.4
n_ = int(len_ * R)
x = moving(noise(len_), 260, 2400, .35, kind='low') * np.minimum(t(len_) / .10, 1) * np.exp(-t(len_) / .75) * 1.6 + low(noise(len_), 130) * env(n_, .03, .6) * 2.2
save('whoomp', x + low((rng.random(n_) > .9975) * rng.uniform(-1, 1, n_) * 12, 2200) * env(n_, .25, .9) * .8)
len_ = 3.6
n_ = int(len_ * R)
grind = moving(noise(len_), 1500, 220, .8) * (.45 + .55 * low(rng.uniform(0, 1, n_), 9) / .5) * np.sin(np.linspace(0, np.pi, n_)) ** .8
blocks = np.zeros(n_)
for _ in range(34):                                       # masonry, piece by piece
    a = int(rng.uniform(.15, 2.7) * R)
    b = low(noise(.35), rng.uniform(250, 1100)) * env(int(.35 * R), .002, rng.uniform(.03, .09)) * rng.uniform(.5, 1.6)
    blocks[a:a + len(b)] += b[:max(n_ - a, 0)]
save('collapse', echo(grind * 1.1 + blocks + low(noise(len_), 90) * 1.4 * env(n_, .4, 1.4), .5, .25, .5))
len_ = 6.5
n_ = int(len_ * R)
x = moving(noise(len_), 6500, 45, .28) * env(n_, .002, 1.1) * 2.0 + sweep(len_, 95, 17, k=.4) * env(n_, .003, 1.5) * 1.8
x += low(noise(len_), 70, 3) * env(n_, .5, 2.2) * 3.0 + np.roll(moving(noise(len_), 900, 70, .5) * env(n_, .15, .9), int(.7 * R)) * .9
save('giant', echo(np.tanh(x * 1.4), 1.4, .5, 1.6), .98)

# ---- the fourth round: levers, and what gives way
save('detent', sweep(.10, 900, 320) * env(int(.10 * R), .0004, .012) + low(noise(.10), 3200) * env(int(.10 * R), .0004, .008) * .8, .6)
q = t(1.5)                                                # the flaps' motor: runs up, runs, stops
n_ = len(q)
f = 210 + 190 * np.minimum(q / .18, 1) - 60 * np.clip((q - 1.15) / .25, 0, 1)
x = (sg.sawtooth(2 * np.pi * np.cumsum(f) / R) * .16 + np.sin(2 * np.pi * np.cumsum(f * 2) / R) * .20 + band(noise(1.5), 900, 2600) * .16) * np.minimum(q / .05, 1) * np.clip((1.38 - q) / .10, 0, 1)
thud = low(noise(.12), 900) * env(int(.12 * R), .001, .03)
x[int(1.34 * R):int(1.34 * R) + len(thud)] += thud * 1.1
save('flaps', low(x, 3600), .55)
n_ = int(1.3 * R)                                         # the afterburner catches
save('light', echo(np.tanh((low(noise(1.3), 170) * env(n_, .012, .22) * 3.2 + moving(noise(1.3), 380, 1700, .5, kind='low') * env(n_, .05, .34) * .8) * 1.2), .3, .25), .85)
n_ = int(.62 * R)                                         # metal under too much load
x = np.zeros(n_)
for f, d in ((118, .20), (187, .16), (309, .11), (472, .07)):
    x += sg.sawtooth(2 * np.pi * np.cumsum(f * (1 + .22 * low(rng.uniform(-1, 1, n_), 24) * 3)) / R) * env(n_, .02, d) * (118 / f) ** .4
save('creak', band(x, 90, 1900) + (rng.random(n_) > .9965) * rng.uniform(-1, 1, n_) * env(n_, .05, .22) * 1.1, .7)
n_ = int(1.6 * R)                                         # and when it goes
x = moving(noise(1.6), 5200, 300, .4) * env(n_, .001, .24) * 1.7 + low(noise(1.6), 420) * env(n_, .001, .13) * 2.4
for _ in range(16):
    a = int(rng.uniform(.0, .7) * R)
    b = band(noise(.16), 700, 4200) * env(int(.16 * R), .0005, .022) * rng.uniform(.6, 1.6)
    x[a:a + len(b)] += b[:max(n_ - a, 0)]
save('rip', echo(np.tanh(x * 1.3), .35, .3), .95)

# ---- the fifth round: the gunship, and what it is there for
save('gun25', echo(shot(.13, 150, 3000, .55), .05, .25, .12), .75)
x = shot(.5, 82, 2100, .5) * 1.1 + sweep(.5, 190, 48) * env(int(.5 * R), .001, .085) * 1.4
save('gun40', echo(x, .16, .4, .35), .9)
n_ = int(1.6 * R)                                         # the big one: the whole plane rings with it
x = moving(noise(1.6), 4200, 70, .35) * env(n_, .0008, .16) * 1.8 + sweep(1.6, 150, 26, k=.4) * env(n_, .001, .24) * 2.0
for f, d in ((96, .42), (233, .26), (412, .15), (688, .08)):
    x += np.sin(2 * np.pi * f * t(1.6)) * env(n_, .002, d) * .26
save('gun105', echo(np.tanh(x * 1.5), .45, .4, .8), .97)
x = np.zeros(int(.72 * R))                                # a shell goes in, the breech shuts
for at, f, g in ((.0, 340, .5), (.16, 210, .8), (.40, 128, 1.4)):
    k = shot(.2, f * .6, 1700, .3) * g + np.sin(2 * np.pi * f * 3.1 * t(.2)) * env(int(.2 * R), .0005, .05) * .4 * g
    a = int(at * R)
    x[a:a + len(k)] += k[:max(len(x) - a, 0)]
save('loaded', x, .7)
s = 2.25                                                  # four propellers
q = t(s)
beat = .62 + .38 * sg.sawtooth(2 * np.pi * 17 * q, .3)
x = (sum(np.sin(2 * np.pi * f * q + p_) * a for f, a, p_ in ((68, 1.0, 0), (69.3, .8, 1.1), (136, .55, .4), (138.6, .4, 2.0), (204, .25, .2), (340, .10, 1.7))) * beat + low(noise(s), 520) * .9 * beat + band(noise(s), 900, 1900) * .14)
save('props', ring(low(x, 2600)), .8)
x = np.zeros(int(1.3 * R))                                # a robot's foot, or a hive's door
for at, f in ((0, 96), (.09, 173), (.23, 121), (.42, 88)):
    k = sum(np.sin(2 * np.pi * f * m * t(.6)) * env(int(.6 * R), .0008, d) for m, d in ((1, .16), (2.76, .09), (5.4, .05))) + low(noise(.6), 1500) * env(int(.6 * R), .001, .03)
    a = int(at * R)
    x[a:a + len(k)] += k[:max(len(x) - a, 0)]
save('clank', echo(x, .5, .4, .6), .8)
n_ = int(1.9 * R)
x = sweep(1.9, 74, 21, k=.4) * env(n_, .004, .30) * 2.2 + low(noise(1.9), 150) * env(n_, .003, .24) * 3.0 + moving(noise(1.9), 1800, 140, .4) * env(n_, .02, .35) * .7
x += np.sin(2 * np.pi * 61 * t(1.9)) * env(n_, .01, .5) * .4
save('stomp', echo(np.tanh(x * 1.3), .5, .3, .7), .95)
q = t(1.5)                                                # its eye fills up
n_ = len(q)
f = 60 * (22 ** (q / 1.5))
x = (sg.sawtooth(2 * np.pi * np.cumsum(f) / R) * .35 + np.sin(2 * np.pi * np.cumsum(f * 2.01) / R) * .5) * (q / 1.5) ** 1.3 * (1 + .4 * np.sin(2 * np.pi * (6 + 22 * q) * q))
save('charge', x + band(noise(1.5), 800, 4200) * (q / 1.5) ** 2.5 * .5, .85)
q = t(2.7)                                                # and lets go
n_ = len(q)
x = sum(sg.sawtooth(2 * np.pi * f * (1 + .012 * np.sin(2 * np.pi * 31 * q)) * q) * a for f, a in ((92, .8), (138.5, .5), (277, .35), (555, .2)))
x = x * (.7 + .3 * low(rng.uniform(-1, 1, n_), 40) * 4) + low(noise(2.7), 300) * 2.4 + high(noise(2.7), 3000) * .22
save('beam', echo(np.tanh(x * 1.1) * np.minimum(q / .02, 1) * np.clip((2.5 - q) / .18, 0, 1), .6, .3, .7), .95)
print()

# ---- the sixth round: who comes to hold the city, and what is left of its walls
s = 2.0                                                   # a helicopter: the slap of every blade
q = t(s)
x = np.zeros(int(s * R))
for k in range(36):
    a = int(k / 18 * R)
    m = min(int(.055 * R), len(x) - a)
    slap = (low(noise(.055), 900) * 1.6 + np.sin(2 * np.pi * 62 * t(.055)) * 1.2)[:m] * env(m, .004, .016)
    x[a:a + m] += slap * (1.0 if k % 4 else 1.25)
x += low(noise(s), 420) * .22 + sum(np.sin(2 * np.pi * f * q) * a for f, a in ((36, .20), (412, .045), (824, .02)))
save('rotor', ring(x), .85)
x = np.zeros(int(.8 * R))                                 # a round that glances off
n_ = len(x)
for f0, f1, g in ((3400, 900, .6), (5100, 1500, .35)):
    x += sweep(.8, f0, f1, k=.6) * env(n_, .001, .20) * g * (.6 + .4 * np.sin(2 * np.pi * 31 * t(.8)))
x += high(noise(.8), 2500) * env(n_, .0005, .012) * 1.2
save('ricochet', echo(x, .2, .35, .4), .6)
n_ = int(1.5 * R)                                         # a piece of a building breaks off
x = moving(noise(1.5), 2600, 160, .5) * env(n_, .003, .20) * 1.5 + low(noise(1.5), 130) * env(n_, .01, .38) * 2.6
for _ in range(26):
    a = int(rng.uniform(.05, 1.15) * R)
    b = band(noise(.09), 300, rng.uniform(1400, 3600)) * env(int(.09 * R), .0005, .018) * rng.uniform(.4, 1.5)
    x[a:a + len(b)] += b[:max(n_ - a, 0)]
save('wall', echo(np.tanh(x * 1.2), .3, .3, .5), .9)

# ---- helicopters of our own (hands.gd: blades). Whole numbers of blades in every loop, also where its end meets its start
def slaps(secs, each, deep, crack, long, uneven):
    """Blade after blade: a thump that pushes, and the crack of its tip in the air."""
    x_ = np.zeros(int(secs * R))
    k_ = 0
    while k_ / each < secs:
        a_ = int(k_ / each * R)
        m_ = min(int(long * R), len(x_) - a_)
        push = np.sin(2 * np.pi * deep * t(long) * (1 - .25 * t(long) / long)) * env(int(long * R), .006, long * .30) * .8
        tip = band(noise(long), 420, 2300) * env(int(long * R), .0012, .016) * crack
        body = band(noise(long), 90, 420) * env(int(long * R), .003, long * .30) * 2.6      # (what a small speaker can still play)
        x_[a_:a_ + m_] += ((push + tip + body) * (1.0 if k_ % 2 else 1 + uneven))[:m_]
        k_ += 1
    return x_


q = t(2.4)                                                # the COBRA: two broad blades, ten beats a second, felt in the stomach
x = slaps(2.4, 10, 43, 1.9, .095, .14) + low(noise(2.4), 500) * .10
save('blades_two', ring(np.tanh(x * .9), .2), .95)
q = t(2.0 + 4 / 18)                                       # four blades, or two times three
x = slaps(len(q) / R, 18, 58, 1.1, .052, .10) + low(noise(len(q) / R), 620)[:len(q)] * .16 + np.sin(2 * np.pi * 36 * q) * .06
save('blades', ring(np.tanh(x * .9), 4 / 18), .9)
q = t(2.75)                                               # the turbines behind them
x = sum(np.sin(2 * np.pi * f * q + 1.6 * np.sin(2 * np.pi * w * q)) * a for f, a, w in ((1180, .50, 2.0), (1192, .30, 4.0), (2360, .22, 2.0), (3540, .10, 4.0), (590, .18, 2.0)))
x = x * (.86 + .14 * np.sin(2 * np.pi * 8 * q)) + band(noise(2.75), 1500, 5200) * .42 + low(noise(2.75), 380) * .7
save('turbine', ring(x, .5), .7)

# ---- the last battleship
s = 3.6                                                   # sixteen inches: a crack, a blow in the stomach, and then the whole sea answers
n_ = int(s * R)
x = moving(noise(s), 5200, 48, .30) * env(n_, .0008, .15) * 2.0 + sweep(s, 120, 19, k=.32) * env(n_, .001, .42) * 2.6
x += low(noise(s), 95) * env(n_, .03, .75) * 3.2 + band(noise(s), 60, 260) * env(n_, .12, .9) * .9
for f, d in ((58, .8), (87, .5), (141, .3), (236, .16)):
    x += np.sin(2 * np.pi * f * t(s)) * env(n_, .002, d) * .30
save('gun16', echo(np.tanh(x * 1.7), 1.1, .55, 1.6), .98)


def horn(s, notes, rough=.35, beat=1.3):
    """Steam through a bell: a few low notes, a little out of tune, slow to speak."""
    q = t(s)
    y = sum(low(sg.sawtooth(2 * np.pi * f * q + .4 * np.sin(2 * np.pi * beat * q)), f * 7) * a for f, a in notes)
    y += low(noise(s), 900) * rough
    return y * np.minimum(q / .16, 1) * np.clip((s - q) / .30, 0, 1)


save('horn', echo(horn(1.7, ((147, .8), (185, .6), (220, .4))), .9, .45, 1.4), .85)
save('horn2', echo(horn(2.9, ((62, 1.0), (93, .8), (124, .5), (156, .25)), .5, .8), 1.4, .5, 1.9), .95)
x = np.zeros(int(1.3 * R))                                # the engine telegraph: two strokes on a brass bell
for a in (0, int(.19 * R)):
    m = len(x) - a
    x[a:] += sum(np.sin(2 * np.pi * f * t(1.3)[:m]) * env(m, .0006, d) * g for f, d, g in ((1318, .34, .6), (2790, .20, .35), (4120, .10, .25), (659, .42, .25)))
save('bell', x, .6)
q = t(1.5)
save('sonar', echo(np.sin(2 * np.pi * (1180 - 20 * q) * q) * env(len(q), .004, .22), .7, .5, .9), .55)
s = 2.6                                                   # a siren in the wind: something falls out of the sky on purpose
q = t(s)
f = 420 * (2.6 ** (q / s))
x = np.sin(2 * np.pi * np.cumsum(f) / R + 1.6 * np.sin(2 * np.pi * np.cumsum(f * .5) / R)) * .8 + band(noise(s), 500, 2600) * (.2 + .5 * q / s)
save('whistle_dive', x * np.minimum(q / .5, 1) * np.clip((s - q) / .25, 0, 1), .8)
q = t(1.1)                                                # everybody to his station
x = low(sg.square(2 * np.pi * (330 + 120 * np.minimum((q % .55) / .30, 1)) * q), 2600) * ((q % .55) < .46)
save('klaxon', x, .5)
q = t(2.0)                                                # KITE's sirens, one on each leg, a little out of tune with each other (the game turns the pitch up with the speed)
x = np.zeros(len(q))
for f, a in ((548, .55), (557, .50)):
    for m, g in ((1, 1.0), (2, .55), (3, .40), (4, .20), (5, .14), (7, .06)):
        x += np.sin(2 * np.pi * f * m * q + .5 * np.sin(2 * np.pi * 3 * q + m)) * a * g
x = np.tanh(x * 1.2) * (.90 + .10 * np.sin(2 * np.pi * 9 * q)) + ring(band(noise(2.25), 600, 3200)) * .30
save('siren', x, .8)
s = 3.4                                                   # water along a boat's hull: a rush that comes and goes, and slaps
q = t(s)
x = band(noise(s), 260, 1500, 1) * (.75 + .25 * np.sin(2 * np.pi * 1.18 * q)) + high(noise(s), 1900) * .22 * (.6 + .4 * np.sin(2 * np.pi * 2.35 * q + 1))
for a in np.arange(.15, s - .3, .47):
    i, m = int((a + rng.uniform(-.08, .08)) * R), int(.22 * R)
    x[i:i + m] += low(noise(.22), 700)[:m] * env(m, .004, .05) * rng.uniform(1.2, 2.4)
save('wash', ring(x), .7)
s = 3.2                                                   # a hull through the water: a low roar, and the bow wave falling back again and again
x = band(noise(s), 160, 700, 1) * (1 + .35 * np.sin(2 * np.pi * .625 * t(s))) + band(noise(s), 900, 3200, 1) * .45 * (1 + .6 * np.sin(2 * np.pi * 1.25 * t(s) + 1))
save('hullwash', ring(x), .7)

# ---- POTOO (at the end, so that every other sound keeps its own noise): two fans in rings, and three guns with sleeves on them
s = 3.4
q = t(s)
x = band(noise(s), 170, 620) * 1.0 + band(noise(s), 800, 2300) * .20 * (1 + .25 * np.sin(2 * np.pi * 1.25 * q))
x = x * (1 + .10 * np.sin(2 * np.pi * 15 * q)) / np.abs(x).max()
x += np.sin(2 * np.pi * 205 * q + .5 * np.sin(2 * np.pi * .625 * q)) * .035 + np.sin(2 * np.pi * 412.5 * q) * .015
save('hush', ring(x, .2), .55)
n_ = int(.12 * R)
x = band(noise(.12), 260, 1100) * env(n_, .0012, .016) * 1.6 + sweep(.12, 340, 120) * env(n_, .001, .022) * .7 + band(noise(.12), 2100, 3600) * env(n_, .0004, .004) * .22
save('hush25', x, .5)
n_ = int(.42 * R)
x = band(noise(.42), 150, 820) * env(n_, .002, .035) * 1.8 + sweep(.42, 210, 60) * env(n_, .0015, .07) * 1.2 + band(noise(.42), 1500, 2600) * env(n_, .0005, .006) * .25
save('hush40', echo(x, .10, .22, .2), .7)
n_ = int(1.2 * R)
x = moving(noise(1.2), 1500, 80, .4) * env(n_, .003, .13) * 1.5 + sweep(1.2, 130, 34, k=.45) * env(n_, .002, .22) * 1.8
save('hush105', echo(np.tanh(x * 1.2), .35, .35, .5), .9)

# ---- STARLING's flock: hundreds of small wing beats and a little chatter; a swoop when they go; a peck
s = 3.6
n_ = int(s * R)
x = np.zeros(n_)
for _ in range(620):
    a = int(rng.uniform(0, s - .07) * R)
    m_ = int(rng.uniform(.018, .045) * R)
    b = band(noise(.05), rng.uniform(320, 900), rng.uniform(1300, 3000))[:m_] * np.hanning(m_)
    x[a:a + m_] += b * rng.uniform(.3, 1.0)
for _ in range(34):                                       # chatter
    a = int(rng.uniform(0, s - .12) * R)
    d = rng.uniform(.03, .09)
    y = sweep(d, rng.uniform(1900, 3400), rng.uniform(2300, 4300)) * np.hanning(int(d * R)) * rng.uniform(.10, .30)
    x[a:a + len(y)] += y
save('flock', ring(x + band(noise(s), 220, 900) * .12, .3), .6)
n_ = int(1.1 * R)
e = np.sin(np.linspace(0, np.pi, n_)) ** 1.4
x = moving(noise(1.1), 500, 2600, .8, kind='low') * e * 1.2 + high(noise(1.1), 1800) * e ** 3 * .25
for _ in range(60):
    a = int(rng.uniform(.05, .95) * R)
    m_ = int(.03 * R)
    x[a:a + m_] += band(noise(.03), 600, 2600)[:m_] * np.hanning(m_) * .7
save('swoop', x, .8)
n_ = int(.14 * R)
x = band(noise(.14), 900, 4200) * env(n_, .0004, .010) * 1.4 + sweep(.14, 900, 260) * env(n_, .0005, .020) * .7 + low(noise(.14), 500) * env(n_, .001, .03) * .8
save('peck', x, .75)

# ---- DIPPER under water: the sea's own hum with bubbles in it, the screw, and the ping of somebody who listens
s = 5.2
q = t(s)
x = low(noise(s), 130, 3) * 2.2 * (1 + .3 * np.sin(2 * np.pi * .3846 * q)) + band(noise(s), 160, 420) * .28
for _ in range(70):
    a = int(rng.uniform(0, s - .2) * R)
    d = rng.uniform(.03, .11)
    f = rng.uniform(240, 780)
    y = sweep(d, f, f * rng.uniform(1.3, 2.2)) * np.hanning(int(d * R)) * rng.uniform(.10, .45)
    x[a:a + len(y)] += y
save('deep', ring(x, .4), .7)
s = 2.0
q = t(s)
x = (low(noise(s), 520) * 1.3 + band(noise(s), 200, 700) * .5) * (.45 + .55 * np.maximum(np.sin(2 * np.pi * 11 * q), 0) ** 1.5) + np.sin(2 * np.pi * 88 * q) * .16 + np.sin(2 * np.pi * 176 * q) * .08
save('screw', ring(x, 2 / 11), .7)
n_ = int(1.5 * R)
q = t(1.5)
x = (np.sin(2 * np.pi * 760 * q) + .3 * np.sin(2 * np.pi * 1520 * q)) * env(n_, .004, .30)
save('ping', echo(x, .5, .45, .9), .6)
print()

# ---- the trench: who sings, who roars, who bites, and what lies at the bottom. (All of it with something above 100 Hz in it: a Steam Deck's speakers know nothing below that.)
s = 6.5
q = t(s)
f = 210 + 90 * np.sin(2 * np.pi * .21 * q + .6) + 55 * np.sin(2 * np.pi * .47 * q) + 130 * np.exp(-((q - 3.4) / .7) ** 2)
ph = 2 * np.pi * np.cumsum(f) / R
v = np.clip(np.sin(2 * np.pi * .29 * q) * 1.6 + .5, 0, 1)
x = (np.sin(ph) + .45 * np.sin(2 * ph + .4) + .22 * np.sin(3 * ph) + .10 * np.sin(5 * ph)) * v
x += np.sin(2 * np.pi * np.cumsum(620 + 240 * np.sin(2 * np.pi * .8 * q)) / R) * np.exp(-((q - 5.2) / .5) ** 2) * .5
save('whale', echo(low(x, 1800) * np.minimum(q / .6, 1) * np.clip((s - q) / .8, 0, 1), 1.8, .6, 2.4), .8)
s = 2.6
q = t(s)
f = 150 * np.exp(-q * .55) + 40 + 9 * np.sin(2 * np.pi * 23 * q)
ph = 2 * np.pi * np.cumsum(f) / R
x = np.tanh((sg.sawtooth(ph) + .8 * sg.sawtooth(ph * 1.503) + .7 * band(noise(s), 180, 1400) * (1 + np.sin(2 * np.pi * 31 * q))) * 1.4)
save('roar', echo(low(x, 1500) * env(len(q), .10, .85), 1.6, .55, 2.0), .95)
n_ = int(.8 * R)
q = t(.8)
x = low(noise(.8), 700) * env(n_, .001, .05) * 2.4 + band(noise(.8), 700, 3600) * env(n_, .001, .022) * 1.3 + np.sin(2 * np.pi * 95 * np.exp(-q * 4) * q) * env(n_, .001, .16) * 1.6
x += np.roll(band(noise(.8), 500, 2600) * env(n_, .001, .03), int(.075 * R)) * .9
save('chomp', echo(np.tanh(x * 1.5), .5, .35, .7), .95)
s = 1.0
q = t(s)
x = np.sign(np.sin(2 * np.pi * 60 * q)) * band(noise(s), 900, 6500) * (rng.random(len(q)) > .35) * env(len(q), .001, .22) * 1.4 + sg.sawtooth(2 * np.pi * 120 * q) * env(len(q), .001, .18) * .5
save('zap', echo(np.tanh(x * 1.6), .6, .4, .8), .9)
n_ = int(.16 * R)
x = band(noise(.16), 700, 3400) * env(n_, .0005, .014) * 1.2 + sweep(.16, 1500, 420) * env(n_, .0005, .018) * .8 + low(noise(.16), 380) * env(n_, .001, .035) * .9
save('needle', low(x, 4200), .7)
s = 1.1
q = t(s)
beat = lambda a, g: np.where(q >= a, np.sin(2 * np.pi * (66 * np.exp(-np.maximum(q - a, 0) * 7) + 48) * np.maximum(q - a, 0)) * np.exp(-np.maximum(q - a, 0) / .09), 0) * g
x = beat(.0, 1.6) + beat(.26, 1.1)
x = np.tanh(x * 2.2) + .30 * low(noise(s), 420) * (np.exp(-q / .05) + np.where(q > .26, np.exp(-np.maximum(q - .26, 0) / .05), 0))
save('heart', echo(x, .4, .3, .6), .9)
s = 5.5
q = t(s)
f = 58 + 26 * np.sin(2 * np.pi * .13 * q) + 5 * np.sin(2 * np.pi * 7 * q)
ph = 2 * np.pi * np.cumsum(f) / R
x = np.tanh((sg.sawtooth(ph) + .9 * sg.sawtooth(ph * 2.01) + .7 * sg.sawtooth(ph * 3.02) + 1.6 * low(noise(s), 260)) * 1.3)
x = low(x, 900) + band(noise(s), 120, 480) * .5 * (1 + np.sin(2 * np.pi * 1.7 * q))
save('deepone', echo(x * np.minimum(q / .9, 1) * np.clip((s - q) / 1.8, 0, 1), 2.2, .6, 2.6), .95)
