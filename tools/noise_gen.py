#!/usr/bin/env python3
"""game/data/noise.pix (a PNG; the odd name keeps Godot from converting it): 256 x 256 wrapping noise. R, G = smooth, B = fine, A = pure random."""
import os

import numpy as np
from PIL import Image

import world_gen as w

n = 256
eq = lambda a: np.argsort(np.argsort(a.ravel())).reshape(a.shape) / a.size * 255
im = np.stack([eq(w.fbm(n, 6, 4, 1)), eq(w.fbm(n, 9, 4, 2)), eq(w.fbm(n, 32, 3, 3)),
               np.random.default_rng(5).uniform(0, 255, (n, n))], -1).astype(np.uint8)
Image.fromarray(im, 'RGBA').save(os.path.join(w.OUT, 'noise.pix'), 'PNG')
