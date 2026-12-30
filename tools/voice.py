#!/usr/bin/env python3
"""Speaks every radio line in game/sorties.gd with the free Kokoro voices, then puts it through a radio: tools/voice.py [line id ...]
Needs the Python package kokoro-onnx and its two files, kokoro-v1.0.onnx and voices-v1.0.bin, in the folder KOKORO_DIR."""
import json
import os
import re
import subprocess
import sys

import numpy as np
from kokoro_onnx import Kokoro

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'snd', 'voice')
K = os.path.join(os.environ.get('KOKORO_DIR', os.path.expanduser('~/.local/share/kokoro-speak')), '')
WHO = {'HAVEN': ('af_sarah', 1.10), 'BISHOP': ('am_fenrir', 1.08), 'SABLE': ('bf_isabella', .97), 'FERRY': ('am_puck', 1.14), 'HAMMER': ('am_onyx', 1.12),
       'MARLOW': ('bf_emma', 1.10), 'CHIEF': ('bm_lewis', 1.14), 'LIMPET': ('af_nova', 1.06)}


def fft_band(x, r, lo, hi):
    f = np.fft.rfft(x)
    q = np.fft.rfftfreq(len(x), 1 / r)
    g = 1 / (1 + (lo / np.maximum(q, 1)) ** 6) / (1 + (q / hi) ** 8)
    return np.fft.irfft(f * g, len(x))


def radio(x, r, who, seed):
    rng = np.random.default_rng(seed)
    a = np.abs(x) > .012                                       # trim the silence at both ends
    i = np.nonzero(a)[0]
    x = x[max(i[0] - int(.03 * r), 0):i[-1] + int(.10 * r)]
    x = np.concatenate([np.zeros(int(.05 * r)), x, np.zeros(int(.12 * r))])
    x = fft_band(x, r, 330, 3300)
    n = int(.012 * r)                                          # level it out, the way a radio does
    lv = np.sqrt(np.convolve(x * x, np.ones(n) / n, 'same')) + 1e-4
    x = x / (lv ** .55)
    x = np.tanh(x / np.abs(x).max() * (3.2 if who != 'SABLE' else 2.2))
    hiss = fft_band(rng.normal(0, 1, len(x)), r, 500, 3600)
    hiss *= .035 if who != 'SABLE' else .014
    if who == 'FERRY':
        hiss *= 1.8
    y = fft_band(x * .8 + hiss, r, 300, 3600)
    tail = int(.07 * r)                                        # the squelch as the key goes up
    y[-tail:] += fft_band(rng.normal(0, .35, tail), r, 700, 3500) * np.linspace(1, .2, tail)
    return y / np.abs(y).max() * .85


def main():
    src = open(os.path.join(HERE, '..', 'game', 'sorties.gd')).read()
    lines = re.findall(r'^\t"(\w+)": \["(\w+)", ("(?:[^"\\]|\\.)*")\]', src, re.M)
    want = sys.argv[1:]
    k = Kokoro(K + 'kokoro-v1.0.onnx', K + 'voices-v1.0.bin')
    total = 0.0
    for i, (key, who, text) in enumerate(lines):
        if want and key not in want:
            continue
        voice, speed = WHO[who]
        x, r = k.create(json.loads(text).replace('Corvane', 'Corvayn'), voice=voice, speed=speed, lang='en-gb' if voice[0] == 'b' else 'en-us')
        y = radio(np.asarray(x, float), r, who, i)
        total += len(y) / r
        pcm = (np.clip(y, -1, 1) * 32767).astype('<i2').tobytes()
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(r), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', os.path.join(OUT, key + '.ogg')], input=pcm, check=True)
    print(len(lines), 'lines,', round(total), 'seconds')


main()
