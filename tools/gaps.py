#!/usr/bin/env python3
"""Which pieces of a plane hang in the air? Reads the finished models (game/data/*.bin.gz), splits each into its separate pieces and says which of them touch nothing that hangs on the biggest one, and how
wide the gap is: tools/gaps.py [name ...] (without names: every plane of planes.gd). Needs numpy and scipy."""
import gzip
import json
import os
import re
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'data')
SMALL = .30                                                # smaller pieces (m2) nobody sees hanging
NEAR = .035                                                # closer than this (m, before a plane's own scale) counts as touching


def load(name):
    raw = gzip.open(os.path.join(DATA, name + '.bin.gz')).read()
    n = struct.unpack('<I', raw[:4])[0]
    return json.loads(raw[4:4 + n]), raw[4 + n:]


def between(p, t):
    """The distance from every point to the nearest of these triangles."""
    a, b, c = t[:, 0], t[:, 1], t[:, 2]
    ab, ac = b - a, c - a
    best = np.full(len(p), 1e9)
    n = np.cross(ab, ac)
    nn = np.maximum((n * n).sum(1), 1e-12)
    for i, q in enumerate(p):
        ap = q - a
        # inside its prism: the height above it; otherwise the nearest of its edges
        w = (np.cross(ab, ap) * n).sum(1) / nn
        v = (np.cross(ap, ac) * n).sum(1) / nn
        flat = np.where((v >= 0) & (w >= 0) & (v + w <= 1), np.abs((ap * n).sum(1)) / np.sqrt(nn), 1e9)
        for o, d in ((a, ab), (a, ac), (b, c - b)):
            k = np.clip(((q - o) * d).sum(1) / np.maximum((d * d).sum(1), 1e-12), 0, 1)
            flat = np.minimum(flat, np.linalg.norm(q - o - d * k[:, None], axis=1))
        best[i] = flat.min()
    return best


def through(s, t):
    """Does any edge of the triangles s go through one of the triangles t?"""
    e = np.concatenate([s[:, [0, 1]], s[:, [1, 2]], s[:, [2, 0]]])
    a, ab, ac = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    n = np.cross(ab, ac)
    for o, to in e:
        d = to - o
        k = -(n @ d)
        k = np.where(np.abs(k) < 1e-12, 1e-12, k)
        ao = o - a
        dao = np.cross(ao, d)
        u, v, w = (ac * dao).sum(1) / k, -(ab * dao).sum(1) / k, (ao * n).sum(1) / k
        if ((u >= -.001) & (v >= -.001) & (u + v <= 1.001) & (w >= 0) & (w <= 1)).any():
            return True
    return False


def pieces(head, blob, name):
    at, n = head[name]
    v = np.frombuffer(blob, '<f4', n * 3, at).reshape(-1, 3).astype(float)
    _, idx = np.unique(np.round(v, 3), axis=0, return_inverse=True)
    idx = idx.reshape(-1, 3)
    m = idx.max() + 1
    e = np.concatenate([idx[:, [0, 1]], idx[:, [1, 2]]])
    _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (m, m)), False)
    tri = v.reshape(-1, 3, 3)
    of = lab[idx[:, 0]]
    return [tri[of == k] for k in np.unique(of)]


def check(head, blob, name):
    return loose(pieces(head, blob, name))


def loose(all_, small=SMALL):
    """What hangs in the air among these pieces."""
    size = [np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1).sum() / 2 for t in all_]
    todo = set(range(len(all_)))
    now = [int(np.argmax(size))]
    todo -= set(now)
    held = [all_[now[0]]]
    points = {}
    for k in todo:
        t = all_[k]
        points[k] = np.unique(np.round(np.concatenate([t.reshape(-1, 3), t.mean(1), (t[:, 0] + t[:, 1]) / 2, (t[:, 1] + t[:, 2]) / 2]), 3), axis=0)[:240]
    gap = {k: 1e9 for k in todo}
    while now:
        new = np.concatenate([all_[k] for k in now])
        corners = np.unique(np.round(new.reshape(-1, 3), 3), axis=0)
        now = []
        for k in sorted(todo):
            lo, hi = all_[k].reshape(-1, 3).min(0) - 1.2, all_[k].reshape(-1, 3).max(0) + 1.2
            close = new[((new.max(1) > lo) & (new.min(1) < hi)).all(1)]
            if len(close):
                gap[k] = min(gap[k], between(points[k], close).min())
                c = corners[((corners > lo) & (corners < hi)).all(1)][:600]
                if gap[k] > NEAR and len(c):
                    gap[k] = min(gap[k], between(c, all_[k]).min())
            if gap[k] > NEAR and len(close) and (through(all_[k][:400], close) or through(close[:1500], all_[k])):      # (it sticks in there)
                gap[k] = 0
            if gap[k] <= NEAR:
                now.append(k)
        todo -= set(now)
        held += [all_[k] for k in now]
    out = []
    for k in sorted((k for k in todo if size[k] > small), key=lambda k: -size[k]):
        p = all_[k].reshape(-1, 3)
        mid = (p.min(0) + p.max(0)) / 2
        out.append('%.2f m2 at x %.1f y %.1f z %.1f, %.2f m away' % (size[k], mid[0], -mid[2], mid[1], gap[k]))
    return out


def main():
    want = sys.argv[1:] or re.findall(r'^\t\t"id": "(\w+)"', open(os.path.join(DATA, '..', 'planes.gd')).read(), re.M)
    bad = 0
    for f in ('models', 'rotors', 'flock', 'trident', 'dread'):
        head, blob = load(f)
        for name in want:
            if name in head:
                r = check(head, blob, name)
                bad += len(r)
                if r:
                    print('%s: %d pieces hang in the air\n    %s' % (name, len(r), '\n    '.join(r[:12])))
    print('%d planes, %d pieces hang in the air' % (len(want), bad))


if __name__ == '__main__':
    main()
