#!/usr/bin/env python3
"""What stays behind in the air when a wing tip or half a wing comes off (game/wounds.gd cuts straight through)? A float whose struts went with the tip, a missile whose rail did. Reads the finished models and
the places of the cuts: tools/run.sh 280 640 400 --headless res://dev/look_wounds.tscn -- --list | grep CUT | tools/torn.py"""
import sys

import numpy as np

import gaps


def clip(tri, side, at):
    """These triangles without what lies further out than that."""
    out = []
    for t in tri:
        d = at - t[:, 0] * side
        if (d >= 0).all():
            out.append(t)
            continue
        if (d < 0).all():
            continue
        poly = []
        for i in range(3):
            a, b, da, db = t[i], t[(i + 1) % 3], d[i], d[(i + 1) % 3]
            if da >= 0:
                poly.append(a)
            if (da >= 0) != (db >= 0):
                poly.append(a + (b - a) * da / (da - db))
        for i in range(1, len(poly) - 1):
            out.append(np.array([poly[0], poly[i], poly[i + 1]]))
    return np.array(out) if out else np.zeros((0, 3, 3))


def split(tri):
    """Into pieces that hang together."""
    v = tri.reshape(-1, 3)
    _, idx = np.unique(np.round(v, 3), axis=0, return_inverse=True)
    idx = idx.reshape(-1, 3)
    m = idx.max() + 1
    e = np.concatenate([idx[:, [0, 1]], idx[:, [1, 2]]])
    _, lab = gaps.connected_components(gaps.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (m, m)), False)
    of = lab[idx[:, 0]]
    return [tri[of == k] for k in np.unique(of)]


def main():
    files = [gaps.load(f) for f in ('models', 'rotors', 'flock')]
    bad = 0
    for line in sys.stdin:
        w = line.split()
        if len(w) != 4 or w[0] != 'CUT':
            continue
        name = w[1]
        for head, blob in files:
            if name not in head:
                continue
            whole = np.concatenate(gaps.pieces(head, blob, name))
            before = len(gaps.loose(split(whole), .02))
            for what, at in (('tip', float(w[2])), ('wing', float(w[3]))):
                rest = gaps.loose(split(clip(whole, 1.0, at)), .02)
                if len(rest) > before:
                    bad += 1
                    print('%s without its %s (cut at %.2f): %s' % (name, what, at, '; '.join(rest[:5])))
    print('%d cuts leave something in the air' % bad)


if __name__ == '__main__':
    main()
