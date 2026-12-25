#!/usr/bin/env python3
"""Cuts every building into rooms, so that it can break where it is hit. Reads the finished models (game/data/models.bin.gz), writes
game/data/rooms.json. models.sh runs it after Blender; it can also run alone.

For each building: lo = the corner where its rooms start, cell = how big one is (model metres: east, up, south), n = how many each way,
full = one bit for each room, 1 = there is building here (x runs fastest, then z, then y), hall = 1 for one big space with walls round it,
span = how many rooms a floor can reach out sideways without anything under it (as far as the whole building needs it, and two more).
"""
import base64
import gzip
import json
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, '..', 'game', 'data')
ACROSS, UP = 2.7, 3.0                                   # about so many metres (as it stands in the game)

# name: (its size in the game, 'rooms' = floors with rooms, 'hall' = one space inside, 'mass' = the same stuff all through)
WHAT = {
    'c_flats': (1, 'rooms'), 'c_flats2': (1, 'rooms'), 'c_flats3': (1, 'rooms'), 'c_row': (1, 'rooms'), 'c_house': (1, 'rooms'), 'c_house2': (1, 'rooms'),
    'c_office': (1, 'rooms'), 'c_office2': (1, 'rooms'), 'c_tower': (1, 'rooms'), 'c_tower2': (1, 'rooms'), 'c_tower3': (1, 'rooms'),
    'c_shops': (1, 'rooms'), 'c_garage': (1, 'box'), 'c_market': (1, 'hall'), 'c_church': (1, 'hall'), 'c_hall': (1, 'rooms'), 'c_station': (1, 'rooms'),
    'c_store': (1, 'hall'), 'c_factory': (1, 'hall'), 'c_silos': (1, 'mass'), 'c_hut': (1, 'rooms'), 'c_tv': (1, 'mass'),
    # the desert, the north, the jungle (towns.py). All or nothing: steel frames, tanks, spheres, belts, heaps, the ship, the furnace
    'd_house': (1, 'rooms'), 'd_home': (1, 'rooms'), 'd_row': (1, 'rooms'), 'd_wind': (1, 'rooms'), 'd_souk': (1, 'hall'), 'd_palace': (1, 'rooms'),
    'd_wall': (1, 'mass'), 'd_gate': (1, 'mass'), 'd_light': (1, 'mass'),
    'n_house': (1, 'rooms'), 'n_house2': (1, 'rooms'), 'n_house3': (1, 'rooms'), 'n_row': (1, 'rooms'), 'n_block': (1, 'rooms'), 'n_hall': (1, 'hall'),
    'n_plant': (1, 'hall'), 'n_cabin': (1, 'rooms'),
    'j_block': (1, 'rooms'), 'j_flats': (1, 'rooms'), 'j_shack': (1, 'rooms'), 'j_shacks': (1, 'rooms'), 'j_smelter': (1, 'hall'), 'j_stack': (1, 'mass'),
    # the enemy's bases: Foe.TYPES[...].part and .size
    'shed': (1.6, 'hall'), 'tower': (1.5, 'rooms'), 'hq': (1.4, 'rooms'), 'barracks': (1.5, 'rooms'), 'turbines': (1.4, 'hall'), 'cooler': (1.25, 'hall'),
    'works': (1.6, 'hall'), 'store': (1.3, 'hall'), 'pump': (1.3, 'rooms'), 'bunker': (1.6, 'mass'), 'pens': (1.2, 'hall'), 'radome': (1.4, 'hall'),
}


def load():
    b = gzip.decompress(open(os.path.join(DATA, 'models.bin.gz'), 'rb').read())
    hl = struct.unpack('<I', b[:4])[0]
    head = json.loads(b[4:4 + hl])
    out = {}
    for name in WHAT:
        at, n = head[name]
        v = np.frombuffer(b, '<f4', n * 3, 4 + hl + at).reshape(-1, 3, 3).astype(np.float64)
        out[name] = v
    return out


def between(tri, pts, ax):
    """Which points lie inside a closed shape, asked along one axis: whoever goes that way comes out through a wall, both ways."""
    o, w = [q for q in (0, 1, 2) if q != ax]
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    n = -np.cross(b - a, c - a)[:, ax]                  # (Godot's faces turn clockwise)
    fwd, back = np.zeros(len(pts)), np.zeros(len(pts))
    for i in np.nonzero(np.abs(n) > 1e-9)[0]:
        lo, hi = np.minimum(np.minimum(a[i], b[i]), c[i]), np.maximum(np.maximum(a[i], b[i]), c[i])
        q = np.nonzero((pts[:, o] >= lo[o]) & (pts[:, o] <= hi[o]) & (pts[:, w] >= lo[w]) & (pts[:, w] <= hi[w]))[0]
        if not len(q):
            continue
        p = pts[q]
        e, f = b[i] - a[i], c[i] - a[i]
        d = e[o] * f[w] - f[o] * e[w]
        u = ((p[:, o] - a[i, o]) * f[w] - f[o] * (p[:, w] - a[i, w])) / d
        v = (e[o] * (p[:, w] - a[i, w]) - (p[:, o] - a[i, o]) * e[w]) / d
        on = (u >= 0) & (v >= 0) & (u + v <= 1)
        y = a[i, ax] + u * e[ax] + v * f[ax]
        s = np.sign(n[i])
        fwd[q] += np.where(on & (y > p[:, ax]), s, 0)
        back[q] -= np.where(on & (y <= p[:, ax]), s, 0)
    return (fwd > .5) & (back > .5)


def inside(tri, pts):
    pts = pts + [.0137, .0091, .0113]                   # (never exactly along an edge)
    return between(tri, pts, 0) | between(tri, pts, 1) | between(tri, pts, 2)


def skin(tri, lo, cell, n):
    """The rooms that a wall or a roof runs through."""
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    nn = np.cross(b - a, c - a)
    size = np.linalg.norm(nn, axis=1)
    out = np.zeros(n[0] * n[1] * n[2], np.int32)
    r = np.random.default_rng(1)
    for i in range(len(a)):
        k = int(size[i] * .5 / .25) + 1
        if size[i] < 1e-9:
            continue
        u, v = r.random(k), r.random(k)
        f = u + v > 1
        u[f], v[f] = 1 - u[f], 1 - v[f]
        p = a[i] + u[:, None] * (b[i] - a[i]) + v[:, None] * (c[i] - a[i]) + nn[i] / size[i] * .30     # (their fronts turn inwards here)
        q = np.floor((p - lo) / cell).astype(int)
        ok = np.all((q >= 0) & (q < n), axis=1)
        q = q[ok]
        np.add.at(out, q[:, 0] + n[0] * (q[:, 2] + n[2] * q[:, 1]), 1)
    return out


def grow(q):
    out = q.copy()
    out[1:] |= q[:-1]
    out[:-1] |= q[1:]
    out[:, 1:] |= q[:, :-1]
    out[:, :-1] |= q[:, 1:]
    return out


def under(q):
    """Every room with something below it, or below one of its eight neighbours."""
    out = q.copy()
    out[1:] |= q[:-1]
    out[:-1] |= q[1:]
    more = out.copy()
    more[:, 1:] |= out[:, :-1]
    more[:, :-1] |= out[:, 1:]
    return more


def reach(full, lean):
    """How far sideways the parts are from something that stands on the ground, in rooms. lean: walls may lean over by one room a floor."""
    ny, nz, nx = full.shape
    most = 0
    below = np.ones((nz, nx), bool)
    for y in range(ny):
        on = full[y] & (under(below) if lean else below)
        d = 0
        while True:
            grown = grow(on) & full[y]
            if (grown == on).all():
                break
            on = grown
            d += 1
        full[y] &= on                                   # nothing hangs in the air
        most = max(most, d)
        below = full[y]
    return most


def main():
    models = load()
    sizes = json.load(open(os.path.join(DATA, 'city.json')))['kinds']
    out = {}
    for name, (size, how) in WHAT.items():
        tri = models[name]
        lo, hi = tri.reshape(-1, 3).min(0), tri.reshape(-1, 3).max(0)
        if name in sizes:                               # without balconies, chimneys and aerials
            w, ln, h = sizes[name]
            lo, hi = np.array([-w, 0, -ln]), np.array([w, {'c_tower': 86, 'c_tv': 118, 'c_church': 32, 'c_hall': 26, 'n_plant': 54}.get(name, h), ln])
        lo[1] = 0.0
        n = np.maximum(np.round((hi - lo) * size / [ACROSS, UP, ACROSS]).astype(int), [2, 1, 2])
        n = np.minimum(n, [40, 44, 40])
        cell = (hi - lo) / n
        g = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing='ij'), -1).reshape(-1, 3)
        g = g[np.lexsort((g[:, 0], g[:, 2], g[:, 1]))]
        share = np.zeros(len(g))
        for o in ((.5, .5, .5), (.2, .5, .2), (.8, .5, .2), (.2, .5, .8), (.8, .5, .8)):
            share += inside(tri, lo + (g + o) * cell)
        full = share >= 2
        walls = skin(tri, lo, cell, n)
        many = np.prod(cell) ** (2 / 3) / .25 * (.25 if how == 'rooms' and name != 'c_station' else .12)     # a wall counts when it fills about so much of the room's side
        full |= walls > many
        if how == 'box':
            full[:] = True
        full = full.reshape(n[1], n[2], n[0])
        if how == 'hall':                               # hollow: only what lies at the outside stays
            core = full.copy()
            core[:-1] &= full[1:]
            core[-1] = False
            core[:, 1:] &= full[:, :-1]
            core[:, 0] = False
            core[:, :-1] &= full[:, 1:]
            core[:, -1] = False
            core[:, :, 1:] &= full[:, :, :-1]
            core[:, :, 0] = False
            core[:, :, :-1] &= full[:, :, 1:]
            core[:, :, -1] = False
            full &= ~core
        far = reach(full, how == 'hall')
        bits = np.packbits(full.reshape(-1), bitorder='little').tobytes()
        out[name] = {'lo': [round(float(q), 4) for q in lo], 'cell': [round(float(q), 4) for q in cell], 'n': [int(q) for q in n], 'span': int(far + 2),
                     'hall': 0 if how in ('rooms', 'box') else 1, 'full': base64.b64encode(bits).decode()}
        print('%-10s %2d x %2d x %2d  %5d rooms, %3d %% there, reach %d  %s' % (name, n[0], n[1], n[2], full.size, 100 * full.mean(), far, ' '.join('%d' % (100 * q.mean()) for q in full)))
    text = json.dumps(out)
    p = os.path.join(DATA, 'rooms.json')
    with open(p + '.new', 'w') as f:
        f.write(text)
    os.replace(p + '.new', p)
    print('rooms.json', len(text), 'bytes')


main()
