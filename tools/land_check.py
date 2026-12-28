#!/usr/bin/env python3
"""Is any land missing? tools/land_check.py [VIEWS] [SEED] [SHADER]: draws random views twice, with the game's shader and with a
slow, exact one (dev/look_land.gd), and counts the pixels where the game shows sea or sky, or something far behind,
although land or a cloud stands there. Pixels lost in the haze count less. A "piece" is a hole more than an edge wide
(at least 5 x 5 pixels somewhere). Worst views: build/land/worst.png. With --low: seen from the ground, as at a coast gun."""
import glob
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = os.path.join(HERE, 'build', 'land')
FOG = {'sunset': 5600, 'noon': 6800, 'dawn': 5200, 'afternoon': 6200, 'storm': 3300}
DAYS = list(FOG)


def read(i, kind):
    a = np.asarray(Image.open(f'{OUT}/{i:03d}_{kind}.png').convert('RGB')).astype(float)
    return np.rint(a[..., 0] / 85).astype(int), 2 ** (a[..., 1] / 255 * 16) - 1, a[..., 2] / 255


def main():
    low = ['--low'] if '--low' in sys.argv else []
    sys.argv = [x for x in sys.argv if x != '--low']
    views = sys.argv[1] if len(sys.argv) > 1 else '40'
    seed = sys.argv[2] if len(sys.argv) > 2 else '77'
    shader = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else os.path.join(HERE, 'game', 'terrain.gdshader')
    os.makedirs(OUT, exist_ok=True)
    for f in glob.glob(OUT + '/*.png'):
        os.remove(f)
    r = subprocess.run([HERE + '/tools/run.sh', '280', '640', '400', 'res://dev/look_land.tscn', '--', '--out', OUT, '--views', views,
                        '--seed', seed, '--shader', shader, *low], capture_output=True, text=True)
    print('\n'.join(x for x in (r.stdout + r.stderr).splitlines() if x.startswith('AB') or 'SCRIPT' in x or 'SHADER' in x or 'hader comp' in x))
    rows, holes, pieces = [], [], 0
    steps = int(re.search(r'const int STEPS = (\d+);', open(shader).read())[1])
    for i in range(int(views)):
        h, t, took = read(i, 'fastmap')
        h0, t0, _ = read(i, 'slowmap')
        seen = np.exp(-(t0 / FOG[DAYS[i // 2 % len(DAYS)]]) ** 1.7)
        solid = (h0 == 1) | (h0 == 2)
        gone = solid & (((h == 0) | (h == 3)) | (t > t0 * 1.25 + 30))
        extra = ~solid & ((h == 1) | (h == 2)) & (t < t0 * 0.8)
        out = took >= (steps - 1.5) / steps
        core = nd.binary_erosion(gone & (seen > .12), np.ones((5, 5)))
        n = nd.label(nd.binary_dilation(core, np.ones((5, 5))))[1]
        pieces += n
        holes.append((int(core.sum()), n))
        rows.append((100 * (gone * seen).mean(), 100 * (gone & (h0 == 1) & (seen > .12)).mean(), 100 * (gone & (h0 == 2) & (seen > .12)).mean(),
                     100 * extra.mean(), 100 * out.mean(), steps * took.mean(), i))
    a = np.array(rows)
    print('missing (weighed by haze) %.3f %%   land %.3f %%   cloud %.3f %%   extra %.3f %%   ran out %.2f %%   steps %.1f' % tuple(a[:, :6].mean(0)))
    print('missing pieces: %d, in %d of %s views' % (pieces, sum(n > 0 for _, n in holes), views))
    worst = sorted(rows, key=lambda x: (-holes[x[6]][0], -x[0]))[:6]
    for x in worst:
        print('view %d: pieces %d, missing %.2f, land %.2f, cloud %.2f, extra %.2f, ran out %.2f, steps %.0f' % (x[6], holes[x[6]][1], *x[:6]))
    tiles = [np.hstack([np.asarray(Image.open(f'{OUT}/{x[6]:03d}_{k}.png').convert('RGB')) for k in ('fast', 'slow')]) for x in worst]
    sheet = Image.fromarray(np.vstack(tiles))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(OUT + '/worst.png')


if __name__ == '__main__':
    main()
