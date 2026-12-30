#!/usr/bin/env python3
"""The soundtrack: a small synthesizer and seven pieces written for it. game/snd/music/*.ogg and two stings."""
import math
import os
import subprocess
import sys

import numpy as np
from scipy import signal as sg

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'snd')
R = 32000
rng = np.random.default_rng(3)
NOTE = {n: i for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}
NOTE.update({'Db': 1, 'Eb': 3, 'Gb': 6, 'Ab': 8, 'Bb': 10})


def midi(s):
    return NOTE[s[:-1]] + 12 * (int(s[-1]) + 1) if isinstance(s, str) else s


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def filt(x, f, kind='low', o=2):
    return sg.sosfilt(sg.butter(o, np.minimum(f, R * .49), kind, fs=R, output='sos'), x)


def saw(f, n, ph=0.0):
    p = (np.arange(n) * f / R + ph) % 1.0
    d = f / R
    y = 2 * p - 1
    a, b = p < d, p > 1 - d                                   # soften the jump: less harshness
    q = p[a] / d
    y[a] -= 2 * q - q * q - 1
    q = (p[b] - 1) / d
    y[b] -= q * q + 2 * q + 1
    return y


def pulse(f, n, w=.5, ph=0.0):
    return (saw(f, n, ph) - saw(f, n, ph + w)) * .7


def adsr(n, a, d, s, r):
    a, d, r = (max(int(v * R), 1) for v in (a, d, r))
    e = np.full(n, float(s))
    e[:a] = np.linspace(0, 1, a)[:n]
    if n > a:
        k = np.arange(n - a)
        e[a:] = s + (1 - s) * np.exp(-k / d * 3)
    r = min(r, n)
    e[-r:] *= np.linspace(1, 0, r)
    return e


class Song:
    def __init__(self, bpm, bars):
        self.b = 60.0 / bpm
        self.n = int(round(bars * 4 * self.b * R))
        self.tracks = {}
        self.kicks = []

    def put(self, to, beat, x, gain=1.0, pan=0.0):
        t = self.tracks.setdefault(to, np.zeros((2, self.n)))
        i = int(beat * self.b * R)
        for ch, g in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            idx = np.arange(i, i + len(x)) % self.n           # what runs over the end comes in at the start: a clean loop
            np.add.at(t[ch], idx, x * g * gain * 1.41)

    def len(self, beats):
        return max(int(beats * self.b * R), 8)

    # ---- instruments
    def bass(self, beat, note, beats, gain=1.0, bright=700, grit=1.6):
        n = self.len(beats * .96)
        f = hz(midi(note))
        x = saw(f, n) * .6 + pulse(f, n, .32) * .5 + np.sin(2 * np.pi * f * np.arange(n) / R) * .8
        e = adsr(n, .003, .16, .55, .03)
        x = filt(x, bright) * .55 + filt(x, bright * 3) * .45 * adsr(n, .001, .07, 0, .02)
        self.put('bass', beat, np.tanh(x * e * grit) * .5, gain)

    def pad(self, beat, notes, beats, gain=1.0, bright=1300, attack=.5):
        n = self.len(beats + .5)
        e = adsr(n, attack, .8, .85, .6)
        for i, nt in enumerate(notes):
            f = hz(midi(nt))
            for d, pan in ((-.10, -.7), (.0, 0), (.09, .7)):
                x = saw(f * 2 ** (d / 12), n, rng.random())
                self.put('pad', beat, filt(x, bright) * e * .10, gain, pan)

    def pluck(self, beat, note, beats, gain=1.0, pan=0.0, bright=3000, w=.25):
        n = self.len(max(beats, .5) + .3)
        x = pulse(hz(midi(note)), n, w)
        x = filt(x, bright) * adsr(n, .002, .13, .0, .04)
        self.put('arp', beat, x * .30, gain, pan)

    def lead(self, beat, note, beats, gain=1.0, last=None, bright=3600, kind='lead'):
        n = self.len(beats * .97)
        m = midi(note)
        f = np.full(n, hz(m))
        if last is not None:                                  # slide in from the note before
            g = min(int(.045 * R), n)
            f[:g] = hz(midi(last)) * (hz(m) / hz(midi(last))) ** np.linspace(0, 1, g)
        tt = np.arange(n) / R
        f *= 2 ** (.17 / 12 * np.sin(2 * np.pi * 5.4 * tt) * np.clip((tt - .18) * 4, 0, 1))
        x = np.zeros(n)
        for d, a in ((0, 1.0), (.07, .7), (-.08, .7)):
            p = np.cumsum(f * 2 ** (d / 12)) / R + rng.random()
            x += (2 * (p % 1.0) - 1) * a
        x += np.sin(2 * np.pi * np.cumsum(f) / R) * .9
        x = filt(x, bright) * adsr(n, .012, .3, .72, .06)
        self.put(kind, beat, x * .20, gain)

    def brass(self, beat, notes, beats, gain=1.0):
        n = self.len(beats * .95)
        for nt in notes:
            f = hz(midi(nt))
            for d, pan in ((-.06, -.5), (.06, .5)):
                x = saw(f * 2 ** (d / 12), n, rng.random())
                e = adsr(n, .03, .25, .7, .08)
                y = filt(x, 900) * .6 + filt(x, 2600) * .5 * adsr(n, .05, .2, .35, .05)
                self.put('brass', beat, y * e * .17, gain, pan)

    def kick(self, beat, gain=1.0):
        n = int(.34 * R)
        tt = np.arange(n) / R
        x = np.sin(2 * np.pi * (46 * tt + 7.5 * (1 - np.exp(-tt * 34)))) * np.exp(-tt * 9.5)
        x[:60] += rng.uniform(-1, 1, 60) * .5
        self.put('drum', beat, np.tanh(x * 1.6) * .75, gain)
        self.kicks.append(beat)

    def snare(self, beat, gain=1.0):
        n = int(.30 * R)
        tt = np.arange(n) / R
        x = np.sin(2 * np.pi * 188 * tt) * np.exp(-tt * 26) * .7 + filt(rng.uniform(-1, 1, n), 1500, 'high') * np.exp(-tt * 15) * .8
        self.put('snare', beat, x * .52, gain)

    def hat(self, beat, gain=1.0, long=False):
        n = int((.22 if long else .06) * R)
        x = filt(rng.uniform(-1, 1, n), 7000, 'high') * np.exp(-np.arange(n) / R * (15 if long else 70))
        self.put('hat', beat, x * .30, gain, .25)

    def tom(self, beat, f=110, gain=1.0, pan=0.0):
        n = int(.4 * R)
        tt = np.arange(n) / R
        x = np.sin(2 * np.pi * (f * tt + 3 * (1 - np.exp(-tt * 25)))) * np.exp(-tt * 9) + filt(rng.uniform(-1, 1, n), 1200) * np.exp(-tt * 40) * .3
        self.put('snare', beat, x * .6, gain, pan)

    def crash(self, beat, gain=1.0):
        n = int(2.2 * R)
        x = filt(rng.uniform(-1, 1, n), 4200, 'high') * np.exp(-np.arange(n) / R * 2.2)
        self.put('hat', beat, x * .34, gain, -.2)

    def rise(self, beat, beats, gain=1.0):
        n = self.len(beats)
        x = rng.uniform(-1, 1, n)
        y = np.zeros(n)
        cut = np.linspace(0, n, 25).astype(int)
        for i in range(24):
            y[cut[i]:cut[i + 1]] = filt(x[max(cut[i] - 200, 0):cut[i + 1]], 400 * 14 ** (i / 23), 'high')[-(cut[i + 1] - cut[i]):]
        self.put('hat', beat, y * np.linspace(0, 1, n) ** 2 * .25, gain)

    # ---- the desk
    def mix(self, level, wet=.22):
        duck = np.ones(self.n)                                # everything breathes with the kick
        n = int(.26 * R)
        dip = 1 - .55 * np.exp(-np.arange(n) / R * 13)
        for k in self.kicks:
            i = int(k * self.b * R)
            idx = np.arange(i, i + n) % self.n
            duck[idx] = np.minimum(duck[idx], dip)
        out, send = np.zeros((2, self.n)), np.zeros((2, self.n))
        for name, t in self.tracks.items():
            g = level.get(name, 1.0)
            x = t * g
            if name in ('pad', 'bass', 'arp', 'brass'):
                x = x * (duck if name != 'brass' else duck ** .5)
            if name in ('arp', 'lead'):                       # echoes on the dotted eighth, side to side
                d = int(.75 * self.b * R)
                e = x * .34
                for k in range(1, 4):
                    e2 = np.roll(e, d * k, 1) * .52 ** (k - 1)
                    x = x + (e2[::-1] if k % 2 else e2)
            out += x
            send += x * {'lead': 1.0, 'pad': .9, 'arp': .7, 'snare': .5, 'brass': .9, 'hat': .2}.get(name, 0)
        n = int(1.8 * R)
        for ch in range(2):
            ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / R * 3.4)
            ir = filt(filt(ir, 5200), 260, 'high')
            ir /= np.sqrt((ir ** 2).sum())
            out[ch] += np.fft.irfft(np.fft.rfft(send[ch]) * np.fft.rfft(ir, self.n), self.n) * wet
        out = np.stack([filt(np.concatenate([o[-4000:], o]), 32, 'high')[4000:] for o in out])
        out /= np.sqrt((out ** 2).mean()) * 5.2
        return np.tanh(out * 1.05) * .92


def write(name, x):
    p = os.path.join(OUT, name + '.ogg')
    pcm = (np.clip(x.T, -1, 1) * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(R), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', p], input=pcm, check=True)
    print('%-14s %5.1f s  peak %.2f  loudness %.3f' % (name, x.shape[1] / R, np.abs(x).max(), np.sqrt((x ** 2).mean())))


CH = {'Dm': 'D3 F3 A3', 'Bb': 'Bb2 D3 F3', 'F': 'C3 F3 A3', 'C': 'C3 E3 G3', 'Gm': 'Bb2 D3 G3', 'A': 'A2 C#3 E3', 'Am': 'A2 C3 E3', 'Em': 'B2 E3 G3',
      'G': 'B2 D3 G3', 'D': 'A2 D3 F#3', 'Eb': 'Bb2 Eb3 G3', 'Cm': 'C3 Eb3 G3', 'Fm': 'C3 F3 Ab3', 'Ab': 'C3 Eb3 Ab3', 'E': 'B2 E3 G#3', 'Bm': 'B2 D3 F#3',
      'Fsm': 'A2 C#3 F#3', 'Db': 'Db3 F3 Ab3'}
ROOT = {'Dm': 'D2', 'Bb': 'Bb1', 'F': 'F1', 'C': 'C2', 'Gm': 'G1', 'A': 'A1', 'Am': 'A1', 'Em': 'E2', 'G': 'G1', 'D': 'D2', 'Eb': 'Eb2', 'Cm': 'C2', 'Fm': 'F1',
        'Ab': 'Ab1', 'E': 'E2', 'Bm': 'B1', 'Fsm': 'F#1', 'Db': 'Db2'}

# the Afterburn theme: (note, beats)
THEME_A = [('D5', 1.5), ('E5', .5), ('F5', 1), ('A5', 1), ('G5', 1.5), ('F5', .5), ('D5', 2), ('C5', 1.5), ('D5', .5), ('F5', 1), ('A5', 1), ('G5', 3), ('E5', 1),
           ('F5', 1.5), ('G5', .5), ('A5', 1), ('D6', 1), ('C6', 1.5), ('Bb5', .5), ('G5', 2), ('Bb5', 1), ('A5', 1), ('G5', 1), ('F5', 1), ('E5', 2), ('C#5', 2)]
CHORDS_A = ['Dm', 'Bb', 'F', 'C', 'Dm', 'Gm', 'Bb', 'A']
THEME_B = [('D6', 2), ('C6', 1), ('Bb5', 1), ('C6', 2), ('G5', 2), ('A5', 1.5), ('F5', .5), ('D5', 2), ('A5', 3), ('C6', 1),
           ('D6', 1.5), ('E6', .5), ('F6', 1), ('D6', 1), ('E6', 2), ('C6', 2), ('C#6', 1.5), ('B5', .5), ('A5', 2), ('A5', 4)]
CHORDS_B = ['Bb', 'C', 'Dm', 'F', 'Bb', 'C', 'A', 'A']


def sing(s, at, tune, gain=1.0, shift=0, bright=3600, stretch=1.0, kind='lead'):
    last = None
    for n, d in tune:
        if n:
            m = midi(n) + shift
            s.lead(at, m, d * stretch, gain, last, bright, kind)
            last = m
        else:
            last = None
        at += d * stretch


def up(ch, k):
    """The chord's notes, climbing: k = which step."""
    t = [midi(x) for x in CH[ch].split()]
    return t[k % 3] + 12 * (k // 3 + 1)


def arps(s, at, ch, pat, step=.5, gain=1.0, bright=3000, w=.25):
    for i in range(int(4 / step)):
        k = pat[i % len(pat)]
        if k is not None:
            s.pluck(at + i * step, up(ch, k), step, gain * (1.1 if i % 4 == 0 else .85), .55 * (-1) ** i, bright, w)


def drums(s, bar, style, fill=False, g=1.0):
    at = bar * 4
    if style == 'soft':
        for b in (0, 2):
            s.kick(at + b, .8 * g)
        s.snare(at + 1, .55 * g)
        s.snare(at + 3, .55 * g)
        for i in range(8):
            s.hat(at + i * .5, .6 if i % 2 else .35)
    elif style == 'four':
        for b in range(4):
            s.kick(at + b, g)
            s.hat(at + b + .5, .9, True)
        s.snare(at + 1, .9 * g)
        s.snare(at + 3, .9 * g)
        for i in range(16):
            s.hat(at + i * .25, .35 + .2 * (i % 4 == 2))
    elif style == 'break':
        for b in (0, .75, 2.5):
            s.kick(at + b, g)
        for b in (1, 3):
            s.snare(at + b, g)
        s.snare(at + 2.25, .3 * g)
        s.snare(at + 3.75, .35 * g)
        for i in range(16):
            s.hat(at + i * .25, .5 if i % 2 == 0 else .28)
    elif style == 'war':
        for i, v in enumerate((1, 0, .5, .6, 0, .8, .5, 0, 1, 0, .5, .6, .8, 0, .7, .8)):
            if v:
                s.tom(at + i * .25, 78 if i % 4 else 62, v * .8 * g, (-.4, .4)[i % 2])
        s.kick(at, g)
        s.kick(at + 2, g)
        s.snare(at + 3, .8 * g)
    if fill:
        for i in range(6):
            s.tom(at + 2.5 + i * .25, 190 - i * 20, .7 * g, -.6 + i * .24)


def title():
    s = Song(92, 32)
    for bar in range(32):
        ch = (CHORDS_A if bar // 8 != 2 else CHORDS_B)[bar % 8]
        at = bar * 4
        s.pad(at, CH[ch].split(), 4, 1.1, 1100 + 500 * (bar >= 16))
        arps(s, at, ch, (0, 1, 2, 3, 4, 3, 2, 1), .5, .8, 2200)
        if bar >= 4:
            for i in range(8):
                s.bass(at + i * .5, midi(ROOT[ch]) + (12 if i % 4 == 3 else 0), .5, .7, 480, 1.1)
        if bar >= 8:
            drums(s, bar, 'soft', bar % 8 == 7)
    sing(s, 32, THEME_A, .85, 0, 2600)
    sing(s, 64, THEME_B, .95, 0, 3000)
    sing(s, 96, THEME_A, .8, -12, 2200)
    s.crash(32, .6)
    s.crash(64, .8)
    write('music/title', s.mix({'lead': .9, 'pad': 1.0, 'arp': .8, 'bass': .9, 'drum': .8, 'hat': .6}, .34))


def day():
    s = Song(126, 40)
    form = ['A', 'A', 'B', 'A', 'C']
    C = ['Gm', 'Dm', 'Bb', 'F', 'Gm', 'Dm', 'C', 'A']
    for bar in range(40):
        sec = form[bar // 8]
        ch = {'A': CHORDS_A, 'B': CHORDS_B, 'C': C}[sec][bar % 8]
        at = bar * 4
        for i in range(16):
            s.bass(at + i * .25, midi(ROOT[ch]) + (12 if i % 4 == 2 else 0), .25, .75 if i % 4 else 1.0, 800)
        s.pad(at, CH[ch].split(), 4, .75, 1500)
        arps(s, at, ch, (0, 2, 4, 5, 4, 2, 3, 1), .25 if sec != 'C' else .5, .62, 3400)
        drums(s, bar, 'four' if sec != 'C' else 'break', bar % 8 == 7)
        if sec in 'AB' and bar % 2 == 0 and bar >= 16:
            s.brass(at, [midi(x) + 12 for x in CH[ch].split()], 1.5, .7)
    sing(s, 32, THEME_A, 1.0)
    sing(s, 64, THEME_B, 1.05)
    sing(s, 96, THEME_A, 1.0)
    sing(s, 96, THEME_A, .5, -5 + 0 - 7, 2400)
    for b in (0, 32, 64, 96, 128):
        s.crash(b)
    s.rise(156, 4)
    write('music/day', s.mix({'lead': 1.0, 'pad': .8, 'arp': .7, 'bass': 1.0, 'drum': 1.0}, .24))


def chase():
    s = Song(142, 40)
    A = ['Em', 'Em', 'C', 'D', 'Em', 'Em', 'Am', 'Bm']
    B = ['C', 'D', 'Em', 'G', 'C', 'D', 'Bm', 'Bm']
    riff = [('E4', .5), ('E4', .25), ('G4', .75), ('E4', .5), ('A4', .5), ('G4', .5), ('F#4', .5), ('D4', .5)]
    hook = [('B5', 1), ('G5', .5), ('E5', 1.5), ('F#5', 1), ('G5', 2), (None, 1), ('D5', 1), ('E5', 1), ('G5', .5), ('C6', 1.5), ('B5', 1), ('A5', 3), ('F#5', 1),
            ('B5', 1), ('G5', .5), ('E5', 1.5), ('F#5', 1), ('G5', 1), ('A5', 1), ('B5', 2), ('C6', 1.5), ('B5', .5), ('A5', 1), ('E5', 1), ('F#5', 4)]
    high_ = [('E6', 2), ('D6', 1), ('C6', 1), ('D6', 2), ('A5', 2), ('B5', 1.5), ('G5', .5), ('E5', 2), ('D6', 3), ('B5', 1), ('E6', 1.5), ('F#6', .5), ('G6', 2), ('F#6', 2), ('D6', 2), ('D6', 4), ('B5', 4)]
    for bar in range(40):
        sec = 'IABAC'[bar // 8]
        ch = (B if sec == 'B' else A)[bar % 8]
        at = bar * 4
        for i in range(16):
            if (i % 4) != 3 or sec == 'B':
                s.bass(at + i * .25, midi(ROOT[ch]) + (12 if i in (6, 14) else 0), .25, 1.0 if i % 4 == 0 else .75, 950, 2.0)
        s.pad(at, CH[ch].split(), 4, .6, 1300)
        if sec != 'I' or bar >= 4:
            arps(s, at, ch, (3, 0, 4, 1, 5, 2, 4, 1), .25, .5, 3000, .18)
        drums(s, bar, 'four' if sec in 'AB' else 'break', bar % 8 == 7)
        if sec in 'IC':
            x = at
            for n, d in riff:
                s.brass(x, [midi(n) - 12, midi(n)], d, .8)
                x += d
    sing(s, 32, hook)
    sing(s, 64, high_, 1.0, -0)
    sing(s, 96, hook, 1.0)
    for b in (0, 32, 64, 96, 128):
        s.crash(b)
    s.rise(28, 4)
    s.rise(124, 4)
    write('music/chase', s.mix({'lead': .95, 'pad': .7, 'arp': .65, 'bass': 1.05, 'drum': 1.05, 'brass': .8}, .22))


def ace():
    s = Song(148, 32)
    A = ['Am', 'Am', 'Bb', 'Am', 'F', 'Dm', 'E', 'E']
    tune = [('A5', 1.5), ('Bb5', .5), ('A5', 1), ('E5', 1), ('F5', 1), ('E5', 1), ('C5', 2), ('D5', 1.5), ('F5', .5), ('Bb5', 1), ('A5', 1), ('E5', 4),
            ('C6', 1.5), ('A5', .5), ('F5', 1), ('C6', 1), ('D6', 1), ('C6', 1), ('A5', 1), ('F5', 1), ('G#5', 1.5), ('B5', .5), ('E6', 2), ('D6', 1), ('B5', 1), ('G#5', 2)]
    for bar in range(32):
        ch = A[bar % 8]
        at = bar * 4
        sec = bar // 8
        for i in range(8):
            s.bass(at + i * .5, midi(ROOT[ch]) + (1 if i == 7 and bar % 2 else 0), .5 if i % 2 == 0 else .25, 1.0, 1100, 2.4)
            s.bass(at + i * .5 + .25, midi(ROOT[ch]) + 12, .2, .5, 900)
        s.pad(at, CH[ch].split(), 4, .7, 1000)
        arps(s, at, ch, (5, 4, 3, 2, 1, 0, 1, 2), .25, .55, 3600, .12)
        drums(s, bar, 'break' if sec % 2 == 0 else 'four', bar % 8 == 7)
        if bar % 4 == 0:
            s.brass(at, [midi(x) + 12 for x in CH[ch].split()], 3, .8)
    sing(s, 32, tune, 1.0, 0, 4200)
    sing(s, 96, tune, 1.0, 0, 4200)
    for b in (0, 32, 64, 96):
        s.crash(b)
    write('music/ace', s.mix({'lead': 1.0, 'pad': .8, 'arp': .7, 'bass': 1.1, 'drum': 1.05, 'brass': .7}, .24))


def storm():
    s = Song(118, 32)
    A = ['Cm', 'Cm', 'Ab', 'Fm', 'Cm', 'Eb', 'Db', 'G']
    tune = [('G5', 3), ('Eb5', 1), ('F5', 2), ('D5', 2), ('Eb5', 3), ('C5', 1), ('Ab5', 4), ('G5', 2), ('C6', 2), ('Bb5', 3), ('G5', 1), ('Ab5', 2), ('F5', 2), ('G5', 4)]
    for bar in range(32):
        ch = A[bar % 8]
        at = bar * 4
        s.pad(at, CH[ch].split(), 4, 1.2, 800, .9)
        for i, v in enumerate((1, 0, 1, 1, 0, 1, 1, 0)):
            if v:
                s.bass(at + i * .5, ROOT[ch], .5, 1.0, 520, 2.2)
        arps(s, at, ch, (0, None, 3, None, 5, 4, None, 2), .5, .7, 1800, .4)
        drums(s, bar, 'war' if bar // 8 % 2 == 0 else 'break', bar % 8 == 7)
        if bar % 8 in (6, 7):
            s.brass(at, [midi(x) for x in CH[ch].split()], 4, 1.0)
    sing(s, 32, tune, .9, 0, 2400)
    sing(s, 96, tune, 1.0, 0, 3000)
    s.crash(32)
    s.crash(96)
    write('music/storm', s.mix({'lead': .85, 'pad': 1.1, 'arp': .6, 'bass': 1.0, 'drum': 1.0, 'hat': .7}, .36))


def night():
    s = Song(108, 32)
    A = ['Fsm', 'D', 'A', 'E', 'Fsm', 'D', 'Bm', 'Db']
    tune = [('C#6', 1.5), ('B5', .5), ('A5', 2), ('F#5', 3), ('A5', 1), ('E5', 2), ('A5', 1), ('C#6', 1), ('B5', 4), ('C#6', 1.5), ('E6', .5), ('C#6', 2), ('D6', 1), ('C#6', 1), ('A5', 2),
            ('B5', 1.5), ('A5', .5), ('F#5', 2), ('F5', 4)]
    for bar in range(32):
        ch = A[bar % 8]
        at = bar * 4
        s.pad(at, CH[ch].split(), 4, 1.0, 1000, .7)
        for i in range(8):
            s.bass(at + i * .5, midi(ROOT[ch]) + (12 if i in (3, 6) else 0), .4, .95, 600, 1.5)
        arps(s, at, ch, (0, 3, 1, 4, 2, 5, 1, 3), .25, .55, 2300, .3)
        if bar >= 4:
            drums(s, bar, 'break' if bar >= 8 else 'soft', bar % 8 == 7, .9)
    sing(s, 32, tune, .8, 0, 2500)
    sing(s, 96, tune, .9, 0, 3000)
    s.crash(32, .6)
    s.crash(96, .6)
    write('music/night', s.mix({'lead': .9, 'pad': 1.0, 'arp': .75, 'bass': 1.0, 'drum': .95, 'hat': .7}, .36))


def deep():
    """The trench: the theme, very slow and far away, over chords that hardly move. No drums, only now and then something low, like a heart."""
    s = Song(66, 32)
    A = ['Dm', 'Dm', 'Bb', 'Bb', 'Gm', 'Gm', 'A', 'A', 'Dm', 'Dm', 'F', 'F', 'Eb', 'Eb', 'A', 'A']
    for bar in range(0, 32, 2):
        ch = A[(bar // 2) % 16]
        at = bar * 4
        s.pad(at, CH[ch].split(), 8, 1.1, 620 + 260 * math.sin(bar * .4), 2.2)
        s.pad(at + 4, [midi(CH[ch].split()[0]) + 24], 4, .5, 1500, 1.6)
        s.bass(at, ROOT[ch], 6, .75, 260, 1.1)
        for i, k in enumerate((0, 2, 4, 3)):
            if (bar // 2 + i) % 3:
                s.pluck(at + i * 2 + .5, up(ch, k) + 12, 1.5, .55, .6 * (-1) ** i, 2100, .3)
        if bar % 4 == 0:
            s.tom(at, 58, .55)
            s.tom(at + .5, 52, .40)
    sing(s, 32, THEME_A[:12], .42, -12, 1300, 2.0)
    sing(s, 80, THEME_B[:7], .36, -12, 1500, 2.0)
    write('music/deep', s.mix({'lead': .8, 'pad': 1.0, 'arp': .8, 'bass': .8, 'snare': .7}, .62))


def boss():
    s = Song(152, 48)
    A = ['Dm', 'Dm', 'Eb', 'Dm', 'Bb', 'Gm', 'A', 'A']
    low_ = [('D3', .5), ('D3', .25), ('D3', .25), ('F3', .5), ('D3', .5), ('Ab3', .5), ('G3', .5), ('F3', .5), ('E3', .5)]
    for bar in range(48):
        sec = 'IATATB'[bar // 8]
        ch = (CHORDS_A if sec == 'T' else (CHORDS_B if sec == 'B' else A))[bar % 8]
        at = bar * 4
        for i in range(16):
            s.bass(at + i * .25, midi(ROOT[ch]) + (12 if i % 8 == 6 else 0), .25, 1.0 if i % 4 == 0 else .7, 1000, 2.4)
        s.pad(at, CH[ch].split(), 4, .8, 1300)
        drums(s, bar, 'war' if sec == 'I' else 'four', bar % 8 == 7)
        if sec in 'IA':
            x = at
            for n, d in low_:
                s.brass(x, [midi(n) + midi(ROOT[ch]) - 38, midi(n) + midi(ROOT[ch]) - 26], d, 1.0)
                x += d
        else:
            s.brass(at, [midi(x) + 12 for x in CH[ch].split()], 2.5, .8)
            arps(s, at, ch, (0, 2, 4, 5, 4, 2, 3, 1), .25, .5, 3400)
    sing(s, 64, THEME_A, 1.0)
    sing(s, 128, THEME_A, 1.0, 0)
    sing(s, 128, THEME_A, .6, 12, 5000)
    sing(s, 160, THEME_B, 1.1)
    sing(s, 96, [('A5', 2), ('F5', 1), ('D5', 1), ('Bb5', 3), ('A5', 1), ('G5', 2), ('Bb5', 2), ('A5', 4), ('D6', 2), ('Bb5', 2), ('G5', 3), ('Bb5', 1), ('A5', 2), ('C#6', 2), ('E6', 4)], .9)
    for b in range(0, 192, 32):
        s.crash(b)
    s.rise(28, 4)
    s.rise(188, 4)
    write('music/boss', s.mix({'lead': .95, 'pad': .8, 'arp': .6, 'bass': 1.1, 'drum': 1.1, 'brass': .95}, .26))


def stings():
    s = Song(126, 4)
    for i, (n, d) in enumerate([('D5', .5), ('F5', .5), ('A5', .5), ('D6', 1.5), ('C6', .5), ('E6', .5), ('F#6', 4)]):
        s.lead(sum(x[1] for x in [('D5', .5), ('F5', .5), ('A5', .5), ('D6', 1.5), ('C6', .5), ('E6', .5), ('F#6', 4)][:i]), n, d, 1.0)
    for at, ch, d in ((0, 'Dm', 1.5), (1.5, 'Bb', 1.5), (3, 'C', 1), (4, 'D', 6)):
        s.brass(at, [midi(x) + 12 for x in CH[ch].split()], d, 1.0)
        s.bass(at, ROOT[ch], d, 1.0)
        s.kick(at)
    s.crash(4)
    for i in range(4):
        s.tom(3 + i * .25, 170 - i * 22, .8)
    x = s.mix({'lead': 1.0, 'brass': .9}, .4)
    n = x.shape[1]
    x[:, -int(1.2 * R):] *= np.linspace(1, 0, int(1.2 * R))
    write('sting_win', x[:, :n])
    s = Song(84, 3)
    at = 0
    for n_, d in [('A4', 1), ('G4', 1), ('F4', 1), ('C#4', 1), ('D4', 4)]:
        s.lead(at, n_, d, .9, None, 1800)
        at += d
    for a, ch, d in ((0, 'Dm', 2), (2, 'Gm', 1), (3, 'A', 1), (4, 'Dm', 5)):
        s.pad(a, CH[ch].split(), d, 1.3, 900, .1)
        s.bass(a, ROOT[ch], d, .9, 400)
    s.kick(0)
    s.kick(4)
    x = s.mix({}, .45)
    x[:, -int(1.5 * R):] *= np.linspace(1, 0, int(1.5 * R))
    write('sting_lose', x)


ALL = {'title': title, 'day': day, 'chase': chase, 'ace': ace, 'storm': storm, 'night': night, 'deep': deep, 'boss': boss, 'stings': stings}
for name in sys.argv[1:] or ALL:
    ALL[name]()
