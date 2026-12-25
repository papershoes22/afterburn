"""The city at the bay: its buildings and what is left of each, its streets, and where everything stands (game/data/city.json). Also the
huts, tents and trucks around the enemy's bases. models.py calls make_all().

Real metres. Fronts with windows are not modelled: their faces carry a special alpha and the shader (toon.gdshader) draws the windows,
lit, dark, broken or burning. FLAT = rows of small windows, RIBBON = office bands, SHEER = all glass.
"""
import json
import math
import os
from random import Random

from buildings import (ASH, BRICK, CONC, DARK, DIRT, GRAVEL, LIT, PALE, RUSTY, SOOT, TAR, TIN, Yard, chunk, dome, gable, girders, lattice, mix, mound, rubble, shell)
from mathutils import Matrix
from shapes import AMBER, CRIMSON, GLASS, OCHRE, OLIVE, SAND, SMOKE, STEEL, WHITE, Part, bar, merge

FLAT, RIBBON, SHEER = .62, .65, .68
CREAM, ROSE, TEAL, MIST, UMBER, SLATE = (.86, .80, .66), (.76, .53, .44), (.42, .60, .60), (.74, .77, .78), (.62, .49, .38), (.44, .48, .54)
ROOF, TILE = (.47, .46, .44), (.62, .31, .22)
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'data', 'city.json')
KINDS = {}                                              # name: (half width, half length, height) for the game's own sums


def body(p, x, y, w, ln, z0, z1, col, a=FLAT, roof=ROOF, rim=True):
    """A block with windowed walls and a flat roof."""
    w2, l2 = w / 2, ln / 2
    q = [(x + sx * w2, y + sy * l2, z) for z in (z0, z1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    p.solid(q, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col, a)
    p.solid([(a_, b, z1) for a_, b, _ in q[4:]] + [(a_, b, z1 - .4) for a_, b, _ in q[4:]], [[0, 1, 2, 3], [4, 5, 6, 7]], roof, .75)
    if rim:
        edge = mix(col, (0, 0, 0), .30)
        for s in (-1, 1):
            p.box(x, y + s * l2, z1 + .3, w + .5, .5, 1.0, edge)
            p.box(x + s * w2, y, z1 + .3, .5, ln + .5, 1.0, edge)


def roof_things(p, x, y, w, ln, z, seed, n=4):
    r = Random(seed)
    for _ in range(n):
        a, b = r.uniform(-.36, .36) * w, r.uniform(-.36, .36) * ln
        k = r.random()
        if k < .55:
            p.box(x + a, y + b, z + .9, r.uniform(2, 4), r.uniform(2, 3.4), 1.8, mix(TIN, DARK, r.random() * .6))
        elif k < .8:
            p.post(x + a, y + b, z, z + 3.2, 1.5, 1.5, UMBER, .75, 8)
            p.post(x + a, y + b, z + 3.2, z + 4.4, 1.6, .2, DARK, .75, 8)
        else:
            bar(p, (x + a, y + b, z), (x + a, y + b, z + 6), .12, STEEL)


def door(p, x, y, w=5.0, col=DARK, side=-1):
    p.box(x, y + side * .15, 1.9, w, .5, 3.8, col)
    p.box(x, y + side * .9, 4.1, w + 1.4, 2.0, .4, mix(col, WHITE, .2))


def wreck(name, w, ln, h, col, a=FLAT, keep=.55, high=20.0, more=()):
    """The ruin of a block: broken walls that still have their empty windows, and a heap inside."""
    p = Part('ruin_' + name)
    tall = min(h * keep, high)
    p.box(0, 0, -1.4, w + 1, ln + 1, 3.2, mix(CONC, SOOT, .55))
    step = max(min(w, ln) / 5, 4.2)
    shell(p, 0, 0, w, ln, max(tall / .8, 4), col, name, step, .9, .92, .10, None, a)
    mound(p, 0, 0, w * .94, ln * .94, min(2.2 + h * .055, 7.5), ASH, name, 6)
    n = int(12 + min(w * ln / 60, 14))
    rubble(p, 0, 0, w * 1.25, ln * 1.25, min(2.0 + h * .045, 6), [col, CONC, DARK, mix(col, DARK, .5)], name, n, (1.0, 3.6))
    if h > 24:
        girders(p, 0, 0, w * .8, ln * .8, tall * 1.1, name, 6)
    for x, y, ww, ll, hh in more:
        shell(p, x, y, ww, ll, hh, col, name + 'x', step, .8, .8, .1, None, a)
    return p


def kind(name, w, ln, h):
    KINDS[name] = [round(w / 2, 2), round(ln / 2, 2), round(h, 2)]
    return Part(name)


# ---------------------------------------------------------------- homes and offices

def homes():
    for name, w, ln, h, col, seed in (('c_flats', 40, 14, 21, CREAM, 1), ('c_flats2', 26, 16, 30.4, MIST, 2), ('c_flats3', 22, 22, 46.4, ROSE, 3)):
        p = kind(name, w, ln, h)
        body(p, 0, 0, w, ln, -4, h, col)
        roof_things(p, 0, 0, w, ln, h, seed, 5)
        for s in (-1, 1):
            for x in range(-int(w / 2) + 6, int(w / 2) - 4, 12):     # stacks of balconies
                for z in range(4, int(h) - 2, 6 if h < 40 else 7):
                    p.box(x, s * (ln / 2 + .7), z, 5.0, 1.4, 1.1, mix(col, WHITE, .35))
        door(p, 0, -ln / 2)
        wreck(name, w, ln, h, col)
    p = kind('c_row', 30, 11, 13.5)                      # old houses, wall to wall
    for i, col in enumerate((ROSE, CREAM, UMBER)):
        body(p, -10 + i * 10, 0, 9.9, 11, -4, 9.2 + (i % 2), col, FLAT, TILE, False)
        q = Part('_')
        gable(q, 0, 0, 11, 9.9, 0, 4.2, TILE, .5, col)
        q.turn(Matrix.Translation((-10 + i * 10, 0, 9.2 + (i % 2))) @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
        merge(p, q)
        p.box(-10 + i * 10 + 3, 2, 12.6, 1.3, 1.3, 3.4, BRICK)
        door(p, -10 + i * 10, -5.5, 1.8)
    wreck('c_row', 30, 11, 13.5, ROSE, high=9)
    for name, w, ln, wall, roof in (('c_house', 10, 13, CREAM, TILE), ('c_house2', 12, 10, WHITE, SLATE)):
        p = kind(name, w, ln, 9.4)
        body(p, 0, 0, w, ln, -4, 5.6, mix(wall, PALE, .4), FLAT, roof, False)
        gable(p, 0, 0, w, ln, 5.4, 9.2, roof, .9, mix(wall, PALE, .4))
        p.box(w * .25, ln * .2, 9, 1.2, 1.2, 2.6, BRICK)
        door(p, 0, -ln / 2, 2.0)
        wreck(name, w, ln, 9.4, mix(wall, PALE, .4), high=5)


def offices():
    p = kind('c_office', 36, 24, 32)
    body(p, 0, 0, 36, 24, -4, 32, MIST, RIBBON)
    body(p, 0, 0, 22, 12, 32, 36, SLATE, RIBBON)
    roof_things(p, 0, 0, 36, 22, 32, 11, 3)
    p.box(0, -12.6, 2.6, 16, 2.4, .6, WHITE)
    door(p, 0, -12, 8)
    wreck('c_office', 36, 24, 32, MIST, RIBBON)
    p = kind('c_office2', 30, 30, 44)
    body(p, 0, 0, 30, 30, -4, 12, UMBER, RIBBON)
    body(p, 0, 2, 26, 22, 12, 44, UMBER, RIBBON)
    roof_things(p, 0, 2, 24, 20, 44, 12, 5)
    for x in (-9, -3, 3, 9):
        p.box(x, -9.2, 28, 1.0, .8, 32, CREAM)
    door(p, 0, -15, 9)
    wreck('c_office2', 30, 30, 44, UMBER, RIBBON, .42)
    # ---- the towers
    p = kind('c_tower', 28, 28, 92)
    body(p, 0, 0, 28, 28, -4, 46, CREAM, FLAT)
    body(p, 0, 0, 22, 22, 46, 72, CREAM, FLAT)
    body(p, 0, 0, 15, 15, 72, 86, CREAM, FLAT)
    p.post(0, 0, 86, 92, 6, 1.5, TEAL, .75, 8)
    bar(p, (0, 0, 92), (0, 0, 106), .35, STEEL)
    p.post(0, 0, 106, 107, .6, .6, (1.8, .25, .15), 0.0, 6)
    for s in (-1, 1):
        for x in (-10, 0, 10):                          # pillars up the front
            p.box(x, s * 14.2, 23, 1.6, .9, 47, WHITE)
            p.box(s * 14.2, x, 23, .9, 1.6, 47, WHITE)
    door(p, 0, -14, 10)
    wreck('c_tower', 28, 28, 92, CREAM, FLAT, .30, 30)
    p = kind('c_tower2', 26, 26, 112)
    w = 13
    q = [(-w, -w, -4), (w, -w, -4), (w, w, -4), (-w, w, -4), (-w, -w, 98), (w, -w, 98), (w, w, 112), (-w, w, 112)]
    p.solid(q, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], (.30, .44, .52), SHEER)
    p.solid(q[4:] + [(x, y, z - .5) for x, y, z in q[4:]], [[0, 1, 2, 3], [7, 6, 5, 4]], SLATE, .75)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box(sx * w, sy * w, 47 + (7 if sy > 0 else 0), 1.4, 1.4, 102 + (14 if sy > 0 else 0), STEEL)
    p.box(0, 0, 3, 34, 34, 7, SLATE)
    door(p, 0, -17, 12, (.10, .16, .20))
    wreck('c_tower2', 26, 26, 112, (.30, .40, .46), SHEER, .26, 30)
    p = kind('c_tower3', 30, 30, 72)
    n = 16
    ring = [(14.6 * math.cos(2 * math.pi * i / n), 14.6 * math.sin(2 * math.pi * i / n)) for i in range(n)]
    p.solid([(x, y, -4) for x, y in ring] + [(x, y, 68) for x, y in ring], [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], ROSE, RIBBON)
    p.post(0, 0, 67, 68.4, 15.2, 15.2, WHITE, .75, n)
    p.post(0, 0, 68.4, 72, 9, 8, SLATE, .75, n)
    for z in range(8, 66, 12):
        p.post(0, 0, z, z + .8, 15.3, 15.3, WHITE, .75, n)
    door(p, 0, -14.6, 9)
    wreck('c_tower3', 27, 27, 72, ROSE, RIBBON, .32, 24)


# ---------------------------------------------------------------- what a city has only one or a few of

def sights():
    p = kind('c_shops', 34, 16, 8)
    body(p, 0, 0, 34, 16, -4, 7.6, CREAM, RIBBON)
    for i, col in enumerate((CRIMSON, OCHRE, TEAL, WHITE)):
        p.box(-12.6 + i * 8.4, -8.8, 3.6, 7.4, 2.0, .3, col)
        p.box(-12.6 + i * 8.4, -8.3, 5.6, 6.0, .3, 1.4, mix(col, LIT, .4), .75)
    roof_things(p, 0, 0, 34, 14, 7.6, 21, 4)
    wreck('c_shops', 34, 16, 8, CREAM, RIBBON, high=6)
    p = kind('c_garage', 40, 28, 16)
    for z in range(5):
        p.box(0, 0, z * 3.6 + .3, 40, 28, .7, CONC)
        for s in (-1, 1):
            p.box(0, s * 13.8, z * 3.6 + 1.2, 40, .4, 1.2, PALE)
            p.box(s * 19.8, 0, z * 3.6 + 1.2, .4, 28, 1.2, PALE)
    for x in (-19, -9.5, 0, 9.5, 19):
        for y in (-13, 0, 13):
            p.box(x, y, 7.5, .9, .9, 15, CONC)
    r = Random('garage')
    for _ in range(16):
        p.box(r.uniform(-16, 16), r.choice((-8, 8)), 15.8, 1.9, 4.2, 1.3, r.choice((CRIMSON, WHITE, SLATE, TEAL, OCHRE)))
    wreck('c_garage', 40, 28, 16, PALE, .75, high=8)
    p = kind('c_market', 58, 38, 17)                     # the market hall: an arched glass roof
    p.box(0, 0, 2.4, 58, 38, 9, BRICK)
    n = 10
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        y0, z0, y1, z1 = 18 * math.cos(a0), 6.8 + 10 * math.sin(a0), 18 * math.cos(a1), 6.8 + 10 * math.sin(a1)
        p.solid([(-28, y0, z0), (28, y0, z0), (28, y1, z1), (-28, y1, z1)], [[0, 1, 2, 3]], GLASS if k % 2 else mix(GLASS, WHITE, .3), .5)
    for x in range(-28, 29, 14):
        for k in range(n):
            a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
            bar(p, (x, 18 * math.cos(a0), 6.8 + 10 * math.sin(a0)), (x, 18 * math.cos(a1), 6.8 + 10 * math.sin(a1)), .32, DARK)
    for s in (-1, 1):
        p.solid([(s * 28.2, 18 * math.cos(math.pi * k / n), 6.8 + 10 * math.sin(math.pi * k / n)) for k in range(n + 1)], [list(range(n + 1))], PALE, FLAT)
        p.box(s * 29.2, 0, 3, .5, 9, 6, DARK)
    wreck('c_market', 58, 38, 17, BRICK, .75, high=8)
    p = kind('c_church', 20, 46, 24)
    stone = (.60, .58, .52)
    p.box(0, 4, 5, 17, 36, 18, stone)
    gable(p, 0, 4, 17, 36, 14, 23, SLATE, .8, stone)
    for s in (-1, 1):
        for y in (-8, 0, 8, 16):
            p.box(s * 8.6, y, 7, .4, 2.0, 6.5, (.9, .5, .2), 0.0)
            p.box(s * 9.4, y + 4, 5, 1.6, 1.2, 12, stone)
    p.box(0, -17, 14, 10, 10, 36, stone, .75, .94)
    for s in (-1, 1):
        p.box(s * 4.9, -17, 27, .3, 2.6, 5, SMOKE)
        p.box(0, -17 + s * 4.9, 27, 2.6, .3, 5, SMOKE)
    p.post(0, -17, 32, 56, 6.4, .2, SLATE, .75, 4)
    bar(p, (0, -17, 55), (0, -17, 59), .2, AMBER)
    bar(p, (-1.1, -17, 57.6), (1.1, -17, 57.6), .2, AMBER)
    p.box(0, -22.2, 3, 4, .4, 6, UMBER)
    wreck('c_church', 18, 44, 24, stone, .75, high=11, more=((0, -17, 10, 10, 20),))
    p = kind('c_hall', 54, 28, 24)
    stone = (.66, .60, .48)
    body(p, 0, 0, 54, 26, -4, 20, stone, FLAT, SLATE)
    for s in (-1, 1):
        body(p, s * 23, 0, 10, 29, -4, 25, stone, FLAT, SLATE)
        p.post(s * 23, 0, 25, 31, 7, .6, TEAL, .75, 4)
    for x in range(-15, 16, 5):
        p.box(x, -14.4, 8, 1.3, 1.3, 16, PALE)
    p.box(0, -14.6, 16.6, 34, 3, 1.2, PALE)
    p.box(0, -4, 34, 9, 9, 30, stone, .75, .96)          # the clock tower
    for s in (-1, 1):
        for c in ((s * 4.6, -4, .4, 5.0), (0, -4 + s * 4.6, 5.0, .4)):
            p.box(c[0], c[1], 44, c[2], c[3], 5.0, (1.2, 1.1, .85), 0.0)
    p.post(0, -4, 49, 58, 6.6, .3, TEAL, .75, 4)
    door(p, 0, -13, 6)
    wreck('c_hall', 54, 28, 24, stone, FLAT, high=14, more=((0, -4, 9, 9, 22),))
    p = kind('c_station', 92, 46, 22)
    p.box(0, 12, 6, 92, 22, 20, BRICK)
    for k in range(9):
        p.box(-40 + k * 10, .8, 7, 5.6, .5, 9, LIT, 0.0)
    for s in (-1, 1):
        body(p, s * 38, 14, 16, 26, -4, 24, BRICK, FLAT, SLATE)
    n = 8
    for x0 in (-30, 0, 30):                              # sheds over the tracks
        for k in range(n):
            a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
            q = [(x0 + 14 * math.cos(a0), -22, 8 + 11 * math.sin(a0)), (x0 + 14 * math.cos(a0), 1, 8 + 11 * math.sin(a0)), (x0 + 14 * math.cos(a1), 1, 8 + 11 * math.sin(a1)), (x0 + 14 * math.cos(a1), -22, 8 + 11 * math.sin(a1))]
            p.solid(q, [[0, 1, 2, 3]], mix(TIN, GLASS, .5) if k % 2 else DARK, .75)
    for x in (-44, -15, 15, 44):
        for y in (-21, -10, 0):
            p.box(x, y, 4, .8, .8, 9, DARK)
    p.box(0, .6, 19, 9, .5, 5, (1.2, 1.1, .85), 0.0)
    wreck('c_station', 92, 44, 22, BRICK, .75, high=10)


# ---------------------------------------------------------------- work

def trades():
    p = kind('c_store', 40, 24, 12)
    p.box(0, 0, 3, 40, 24, 14, mix(TIN, SLATE, .4))
    for s in (-1, 1):
        gable(p, s * 10, 0, 20, 24, 10, 13.4, mix(RUSTY, DARK, .4), .3, TIN)
        for y in (-7, 7):
            p.box(s * 20.1, y, 3.2, .4, 6, 6, DARK)
    p.box(0, -12.2, 3.4, 9, .4, 6.6, OCHRE)
    wreck('c_store', 40, 24, 12, mix(TIN, RUSTY, .3), .75, high=8)
    p = kind('c_factory', 52, 34, 18)
    p.box(0, 0, 4, 52, 34, 16, BRICK)
    for k in range(4):
        x = -19.5 + k * 13
        p.solid([(x - 6.5, -17, 12), (x - 6.5, 17, 12), (x + 6.5, 17, 12), (x + 6.5, -17, 12), (x - 6.5, -17, 18), (x - 6.5, 17, 18)], [[4, 5, 2, 3], [0, 1, 5, 4], [1, 2, 5], [0, 4, 3]], DARK, .75)
        p.box(x - 6.6, 0, 15, .3, 30, 3.8, LIT, 0.0)
    for s in (-1, 1):
        for x in range(-22, 23, 9):
            p.box(x, s * 17.1, 6, 4.4, .3, 4.4, LIT, 0.0)
    p.post(20, 12, 10, 44, 2.6, 1.7, BRICK, .75, 10)
    p.post(20, 12, 38, 41, 2.0, 1.9, WHITE, .75, 10)
    wreck('c_factory', 52, 34, 18, BRICK, .75, high=11)
    p = kind('c_holder', 36, 36, 27)                     # a gasholder in its frame
    p.post(0, 0, -4, 22, 15.4, 15.4, (.46, .52, .46), .75, 20)
    p.post(0, 0, 22, 25, 15.4, 5, (.42, .48, .42), .75, 20)
    for z in (6, 14):
        p.post(0, 0, z, z + .8, 15.8, 15.8, DARK, .75, 20)
    for k in range(12):
        a = 2 * math.pi * k / 12
        b = 2 * math.pi * (k + 1) / 12
        p.box(17.2 * math.cos(a), 17.2 * math.sin(a), 12, .8, .8, 32, STEEL)
        for z in (12, 27):
            bar(p, (17.2 * math.cos(a), 17.2 * math.sin(a), z), (17.2 * math.cos(b), 17.2 * math.sin(b), z), .3, STEEL)
    p.box(0, 0, 23, 8, 8, .4, AMBER)
    p = Part('ruin_c_holder')
    p.post(0, 0, -3, .4, 18, 18, SOOT, .75, 18)
    r = Random('holder')
    for k in range(18):
        a = 2 * math.pi * k / 18
        h, out = r.uniform(1.5, 13), r.uniform(.5, 6)
        chunk(p, (15.4 + out / 2) * math.cos(a), (15.4 + out / 2) * math.sin(a), h / 2, 5, .5, h, (r.uniform(.1, .5), 0, a + math.pi / 2), mix((.46, .52, .46), SOOT, r.uniform(.4, .85)))
    girders(p, 0, 0, 36, 36, 26, 'holder', 10, STEEL)
    rubble(p, 0, 0, 40, 40, 1.4, [DARK, STEEL], 'holder', 18)
    p = kind('c_silos', 36, 12, 32)
    for k in range(4):
        p.post(-13.5 + k * 9, 0, -4, 27, 4.4, 4.4, PALE, .75, 14)
    p.box(0, 0, 29, 36, 6, 4, CONC)
    p.box(19.5, 0, 16, 5, 7, 40, CONC, .75, .95)
    wreck('c_silos', 36, 11, 30, PALE, .75, high=15)
    p = kind('c_gas', 22, 16, 6.5)
    p.box(0, -2, 5.8, 20, 10, .9, WHITE)
    p.box(0, -7.1, 5.8, 20.4, .3, 1.3, CRIMSON)
    for x in (-8, 0, 8):
        p.box(x, -2, 2.6, .7, .7, 6, STEEL)
        p.box(x + 1.6, -2, 1.2, 1.0, 1.8, 2.2, CRIMSON)
    p.box(2, 5.4, 2, 15, 5, 5, CREAM)
    p.box(2, 2.8, 2.2, 12, .3, 2.6, LIT, 0.0)
    bar(p, (-10, -7, 0), (-10, -7, 9), .3, STEEL)
    p.box(-10, -7, 10.4, .8, 4, 3, CRIMSON)
    wreck('c_gas', 20, 14, 6.5, mix(WHITE, SOOT, .5), .75, high=3)
    p = kind('c_crane', 7, 7, 58)                        # a building crane: goes over
    lattice(p, 0, 0, 0, 50, 3.4, AMBER, .24, 5)
    p.box(0, 0, .6, 8, 8, 2.4, CONC)
    lattice_bar(p, (0, 0, 51), (38, 0, 51), 2.2, AMBER)
    lattice_bar(p, (0, 0, 51), (-14, 0, 51), 2.2, AMBER)
    p.box(-13, 0, 49, 4, 3, 3.4, CONC)
    p.box(1.8, -1.8, 49, 2.2, 2.4, 2.6, WHITE)
    bar(p, (0, 0, 57), (30, 0, 52), .14, STEEL)
    bar(p, (0, 0, 57), (-13, 0, 52), .14, STEEL)
    bar(p, (0, 0, 50), (0, 0, 57), .5, AMBER)
    bar(p, (27, 0, 50), (27, 0, 22), .10, SMOKE)
    p.box(27, 0, 21, 3, 3, 2, UMBER)
    p = Part('ruin_c_crane')
    lattice(p, 0, 0, 0, 7, 3.4, mix(AMBER, SOOT, .5), .24, 3.5)
    p.box(0, 0, .6, 8, 8, 2.4, mix(CONC, SOOT, .4))
    p = kind('c_tv', 16, 16, 150)                        # the television tower: a needle with a ball on it
    p.post(0, 0, -4, 6, 9, 7, CONC, .75, 12)
    p.post(0, 0, 6, 104, 4.4, 2.7, PALE, .75, 12)
    p.post(0, 0, 92, 97, 4, 9.5, SLATE, .75, 16)
    p.post(0, 0, 97, 101, 9.8, 9.8, GLASS, .5, 16)
    p.post(0, 0, 101, 106, 9.8, 4, WHITE, .75, 16)
    p.post(0, 0, 106, 118, 1.8, 1.4, CRIMSON, .75, 8)
    p.post(0, 0, 118, 134, 1.2, .8, WHITE, .75, 8)
    p.post(0, 0, 134, 149, .6, .3, CRIMSON, .75, 8)
    p.post(0, 0, 149, 150.4, .8, .8, (1.8, .25, .15), 0.0, 6)
    p = Part('ruin_c_tv')
    p.post(0, 0, -4, 6, 9, 7, mix(CONC, SOOT, .4), .75, 12)
    p.post(0, 0, 6, 17, 4.4, 4.0, mix(PALE, SOOT, .4), .75, 12)
    p.post(0, 0, 16.8, 17.2, 3.0, 3.0, SOOT, .75, 12)
    rubble(p, 0, 0, 30, 30, 2.4, [PALE, CONC], 'tv', 26, (1, 4))
    girders(p, 0, 0, 7, 7, 22, 'tv', 7)
    p = kind('c_water', 12, 12, 33)
    for k in range(6):
        a = 2 * math.pi * k / 6
        bar(p, (6 * math.cos(a), 6 * math.sin(a), -1), (4 * math.cos(a), 4 * math.sin(a), 22), .4, STEEL)
    p.post(0, 0, 0, 22, .8, .8, STEEL, .75, 8)
    p.post(0, 0, 21, 24, 3, 6.4, TEAL, .75, 14)
    p.post(0, 0, 24, 30, 6.4, 6.4, TEAL, .75, 14)
    p.post(0, 0, 30, 33, 6.6, .6, SLATE, .75, 14)
    p = Part('ruin_c_water')
    for k in range(6):
        a = 2 * math.pi * k / 6
        bar(p, (6 * math.cos(a), 6 * math.sin(a), -1), (6.5 * math.cos(a + .3), 6.5 * math.sin(a + .3), 3 + k % 3 * 2), .4, STEEL)
    chunk(p, 6, 3, 3, 12, 11, 5, (.5, .3, .4), mix(TEAL, SOOT, .4))
    rubble(p, 0, 0, 18, 18, 1.4, [TEAL, STEEL], 'water', 12)
    p = kind('c_stadium', 150, 116, 22)                  # the shelter
    n = 28
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        ring = lambda a, w, d, z: (w * math.cos(a), d * math.sin(a), z)
        q = [ring(a0, 48, 32, 1), ring(a1, 48, 32, 1), ring(a1, 72, 55, 20), ring(a0, 72, 55, 20)]
        p.solid(q, [[0, 1, 2, 3]], (.52, .56, .62) if k % 2 else (.44, .48, .55), .75)
        q = [ring(a0, 74, 57, -3), ring(a1, 74, 57, -3), ring(a1, 72, 55, 20.4), ring(a0, 72, 55, 20.4)]
        p.solid(q, [[0, 1, 2, 3]], PALE, RIBBON)
        q = [ring(a0, 74, 57, 21), ring(a1, 74, 57, 21), ring(a1, 60, 44, 23.4), ring(a0, 60, 44, 23.4)]
        p.solid(q + [(x, y, z - .5) for x, y, z in q], [[0, 1, 2, 3], [4, 5, 6, 7]], WHITE, .75)
        if k % 7 == 3:
            m = ring((a0 + a1) / 2, 77, 60, 0)
            bar(p, m, (m[0] * .92, m[1] * .92, 38), .8, STEEL)
            p.box(m[0] * .91, m[1] * .91, 39, 7, 7, 4, (1.7, 1.6, 1.3), 0.0)
    p.box(0, 0, .6, 78, 48, 1.4, (.20, .42, .18))
    p.box(0, 0, 1.4, 46, 3.6, .1, WHITE)                 # a big red cross on white, for whoever looks from above
    p.box(0, 0, 1.36, 26, 26, .1, WHITE)
    p.box(0, 0, 1.5, 20, 6, .1, (.85, .10, .10))
    p.box(0, 0, 1.52, 6, 20, .1, (.85, .10, .10))
    wreck('c_stadium', 140, 108, 22, PALE, .75, high=14)
    p = kind('c_bridge', 20, 84, 9)                      # over the river, the long way is y
    p.box(0, 0, 1.1, 20, 86, 1.8, CONC)
    p.box(0, 0, 2.06, 13, 86, .12, TAR)
    for y in range(-38, 39, 9):
        p.box(0, y, 2.14, .4, 4, .06, SAND)
    for s in (-1, 1):
        p.box(s * 9.6, 0, 2.7, .6, 86, 1.6, PALE)
        for k in range(12):
            a0, a1 = math.pi * k / 12, math.pi * (k + 1) / 12
            bar(p, (s * 9.2, 36 * math.cos(a0), 2 + 11 * math.sin(a0)), (s * 9.2, 36 * math.cos(a1), 2 + 11 * math.sin(a1)), .7, (.40, .46, .42))
            if k:
                bar(p, (s * 9.2, 36 * math.cos(a0), 2 + 11 * math.sin(a0)), (s * 9.2, 36 * math.cos(a0), 2), .18, STEEL)
    for y in (-18, 18):
        p.box(0, y, -5, 17, 5, 11, CONC)
    p = Part('ruin_c_bridge')
    for s in (-1, 1):
        chunk(p, 0, s * 35, 0, 20, 18, 1.8, (s * .16, 0, 0), mix(CONC, SOOT, .35))
        p.box(0, s * 18, -6, 17, 5, 9, mix(CONC, SOOT, .3))
        for k in range(3):
            bar(p, (s * 9.2, 36 - k * 7, 1 + k * 3), (s * 9.2, 30 - k * 6, 3 + k * 3), .7, mix(DARK, RUSTY, .4))
    chunk(p, 2, 8, -5.6, 18, 16, 1.6, (.35, .1, .1), mix(CONC, SOOT, .3))
    chunk(p, -3, -9, -6.0, 18, 14, 1.6, (-.30, -.15, -.1), mix(CONC, SOOT, .3))
    p = kind('c_trees', 20, 20, 9)
    r = Random('trees')
    for _ in range(9):
        x, y, s = r.uniform(-8, 8), r.uniform(-8, 8), r.uniform(2.4, 3.8)
        p.post(x, y, 0, s, .35, .25, UMBER, .75, 5)
        dome(p, x, y, s * 1.35, s, mix((.10, .30, .12), (.22, .44, .16), r.random()), .75, 7, 3, -.7)
    p = Part('ruin_c_trees')
    for k in range(9):
        x, y = r.uniform(-8, 8), r.uniform(-8, 8)
        bar(p, (x, y, 0), (x + r.uniform(-1, 1), y + r.uniform(-1, 1), r.uniform(1.4, 5)), .28, SOOT)


def lattice_bar(p, a, b, w, col):
    """A crane's arm."""
    n = max(int(abs(b[0] - a[0]) / 4), 1)
    for z in (0, w):
        bar(p, (a[0], a[1] - w * .4 * (z == 0), a[2] + z), (b[0], b[1] - w * .4 * (z == 0), b[2] + z), .2, col)
    bar(p, (a[0], a[1] + w * .4, a[2]), (b[0], b[1] + w * .4, b[2]), .2, col)
    for k in range(n):
        x0, x1 = a[0] + (b[0] - a[0]) * k / n, a[0] + (b[0] - a[0]) * (k + 1) / n
        bar(p, (x0, a[1], a[2]), (x1, a[1], a[2] + w), .13, col)


# ---------------------------------------------------------------- around the enemy's bases

def camp():
    p = kind('c_hut', 9, 6, 4.4)
    p.box(0, 0, .6, 9, 6, 5, mix(OLIVE, UMBER, .4))
    q = Part('_')
    gable(q, 0, 0, 6, 9, 0, 1.7, DARK, .5, mix(OLIVE, UMBER, .4))
    q.turn(Matrix.Translation((0, 0, 3.0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
    merge(p, q)
    p.box(1.8, -3.05, 1.3, 1.6, .2, 2.6, SMOKE)
    p.box(-2, -3.05, 1.7, 1.8, .2, 1.2, LIT, 0.0)
    wreck('c_hut', 9, 6, 4.4, mix(OLIVE, UMBER, .4), .75, high=2.6)
    p = kind('c_tent', 12, 7, 4.2)
    p.solid([(-6, -3.5, 0), (6, -3.5, 0), (6, 3.5, 0), (-6, 3.5, 0), (-6, 0, 4.2), (6, 0, 4.2)], [[0, 1, 5, 4], [2, 3, 4, 5], [1, 2, 5], [3, 0, 4]], mix(OLIVE, SAND, .25), 1.0)
    p.box(6.05, 0, 1.2, .1, 1.8, 2.4, SMOKE)
    p = Part('ruin_c_tent')
    mound(p, 0, 0, 12, 7, .6, SOOT, 'tent', 4)
    for k in range(4):
        bar(p, (-5 + k * 3.4, -2, 0), (-4 + k * 3, 1.5, 1.8), .1, SOOT)
    p = kind('c_drums', 9, 7, 3)
    p.box(0, 0, .3, 9.5, 7.5, .8, DIRT)
    for i in range(5):
        for j in range(4):
            p.post(-3.6 + i * 1.8, -2.6 + j * 1.75, .6, 2.6, .78, .78, (CRIMSON, OCHRE, OLIVE)[(i * j) % 3], .75, 8)
    p = Part('ruin_c_drums')
    p.post(0, 0, -1, .3, 7, 7, SOOT, .75, 12)
    rubble(p, 0, 0, 12, 12, .8, [CRIMSON, DARK], 'drums', 14, (.5, 1.4))
    p = kind('c_lorry', 3, 9.4, 3.6)
    truck(p, 0, 0, OLIVE)
    p = Part('ruin_c_lorry')
    p.box(0, 0, .8, 2.5, 9, .6, SOOT)
    chunk(p, 0, 3.4, 1.5, 2.5, 2.2, 1.4, (.2, .1, 0), mix(OLIVE, SOOT, .8))
    girders(p, 0, -1.4, 2.4, 5.4, 2.6, 'lorry', 5, SOOT)
    p = kind('c_guard', 5, 5, 14)
    lattice(p, 0, 0, -1, 9.4, 3.4, (.40, .36, .28), .2, 5)
    p.box(0, 0, 10.8, 4.8, 4.8, 2.8, mix(OLIVE, DIRT, .4))
    p.box(0, 0, 13.4, 5.8, 5.8, .5, DARK)
    p.box(0, -2.5, 12.4, 1.2, .3, 1.0, (1.8, 1.6, 1.2), 0.0)
    p = Part('ruin_c_guard')
    lattice(p, 0, 0, -1, 2.6, 3.4, SOOT, .2, 3)
    rubble(p, 0, 0, 10, 10, .8, [OLIVE, DARK], 'guard', 8, (.6, 2))
    p = kind('c_tank', 9, 9, 8)
    p.post(0, 0, -3, 7, 4.2, 4.2, TIN, .75, 14)
    p.post(0, 0, 7, 8, 4.2, 1, STEEL, .75, 14)
    p.post(0, 0, 3.6, 4.4, 4.26, 4.26, CRIMSON, .75, 14)
    wreck('c_tank', 8.4, 8.4, 8, mix(TIN, SOOT, .4), .75, high=3)
    p = kind('c_radar', 7, 7, 13)
    p.box(0, 0, 1.6, 6, 7, 4, OLIVE)
    p.post(0, 0, 3.6, 7, .6, .5, STEEL, .75, 8)
    chunk(p, 0, .5, 10, 9, 1, 5.5, (-.25, 0, 0), mix(STEEL, DARK, .3))
    for k in range(-3, 4):
        chunk(p, k * 1.25, .0, 10, .18, .4, 5.5, (-.25, 0, 0), WHITE)
    wreck('c_radar', 6, 7, 6, OLIVE, .75, high=3)


def truck(p, x, y, col, back=None, top=0.0):
    back = back or mix(col, SAND, .35)
    p.box(x, y + 3.4, top + 1.7, 2.5, 2.4, 2.3, col, .75, .9)
    p.box(x, y + 4.5, top + 2.2, 2.2, .3, 1.0, GLASS, .5)
    p.box(x, y - 1.3, top + 2.1, 2.7, 6.2, 2.9, back, .75, .92)
    p.box(x, y, top + .75, 2.5, 9.0, .5, SMOKE)
    for q in (3.2, -1.6, -3.4):
        p.box(x, y + q, top + .55, 2.9, 1.2, 1.1, SMOKE)


# ---------------------------------------------------------------- the streets, and where everything stands

NS = [(-590, 14), (-460, 16), (-330, 16), (-200, 16), (-70, 26), (70, 16), (200, 16), (330, 16), (460, 16), (588, 18)]      # streets that run north and south: (metres east, how wide)
EW = [(-536, 14), (-432, 14), (-328, 16), (-224, 16), (-120, 24), (-30, 14), (46, 14), (134, 14), (232, 16), (336, 16), (440, 14), (536, 14)]
RIVER = (58, 122)
PLOTS = []                                              # [kind, east, south, turned]


class Streets(Yard):
    """The whole city's ground, cut into tiles so that only what is in view is drawn."""

    def __init__(self):
        self.tiles = {}
        self.r = Random('city')

    def at(self, e, s):
        k = (min(max(int((e + 630) // 316), 0), 3), min(max(int((s + 560) // 374), 0), 2))
        if k not in self.tiles:
            self.tiles[k] = Part('yard_city_%d%d' % k)
        return self.tiles[k]

    def quad(self, e0, s0, e1, s1, top, col):
        p = self.at((e0 + e1) / 2, (s0 + s1) / 2)
        p.face([p.bm.verts.new(q) for q in ((e0, -s1, top), (e1, -s1, top), (e1, -s0, top), (e0, -s0, top))], col, .75)

    def slab(self, e0, s0, e1, s1, top, col, low=-1.0):
        self.at((e0 + e1) / 2, (s0 + s1) / 2).box((e0 + e1) / 2, -(s0 + s1) / 2, (top + low) / 2, abs(e1 - e0), abs(s1 - s0), top - low, col)


def streets():
    y = Streets()
    r = y.r
    for e0 in range(-620, 620, 124):                     # the tar, in squares
        for s0, s1 in ((-552, -400), (-400, -250), (-250, -100), (-100, RIVER[0]), (RIVER[1], 270), (270, 410), (410, 552)):
            y.quad(e0, s0, min(e0 + 124, 606), s1, .5, mix(TAR, SMOKE, .12 * r.random()))
    walk = (.58, .57, .54)
    es, ss = NS, EW
    blocks = []
    for i in range(len(es) - 1):
        for j in range(len(ss) - 1):
            e0, e1 = es[i][0] + es[i][1] / 2, es[i + 1][0] - es[i + 1][1] / 2
            s0, s1 = ss[j][0] + ss[j][1] / 2, ss[j + 1][0] - ss[j + 1][1] / 2
            if ss[j][0] == 46:                           # the river
                continue
            blocks.append((i, j, e0, s0, e1, s1))
    for i, j, e0, s0, e1, s1 in blocks:                  # kerbs and pavements, and what lies inside
        y.slab(e0, s0, e1, s1, .78, walk, .2)
        yard = (.31, .43, .20) if j in (0, 10) or i == 0 or (r.random() < .55 and not (1 <= j <= 4 and 3 <= i <= 6)) else (.56, .54, .50)
        y.quad(e0 + 4, s0 + 4, e1 - 4, s1 - 4, .80, mix(yard, walk, .35 * r.random()))
    # ---- lines, crossings, lamps, trees, cars
    paint = (.74, .72, .62)
    for e, w in NS:
        for s in range(-528, 530, 12):
            if any(abs(s - q[0]) < q[1] / 2 + 5 for q in EW) or RIVER[0] - 6 < s < RIVER[1] + 6:
                continue
            y.quad(e - .22, s - 2.2, e + .22, s + 2.2, .54, paint)
            if w > 20:
                y.quad(e - 6.6, s - 2.2, e - 6.2, s + 2.2, .54, paint)
                y.quad(e + 6.2, s - 2.2, e + 6.6, s + 2.2, .54, paint)
            if s % 36 == 0:
                for k in (-1, 1):
                    lamp(y, e + k * (w / 2 + 1.2), s)
            elif s % 24 == 0 and r.random() < .6:
                tree(y, e + r.choice((-1, 1)) * (w / 2 + 2.0), s, r)
            if r.random() < .34:
                k = r.choice((-1, 1))
                car(y, e + k * (w / 2 - 1.4), s + r.uniform(-2, 2), 0, r)
    for s, w in EW:
        for e in range(-582, 584, 12):
            if any(abs(e - q[0]) < q[1] / 2 + 5 for q in NS):
                continue
            y.quad(e - 2.2, s - .22, e + 2.2, s + .22, .54, paint)
            if e % 36 == 6:
                for k in (-1, 1):
                    lamp(y, e, s + k * (w / 2 + 1.2))
            elif r.random() < .22:
                tree(y, e, s + r.choice((-1, 1)) * (w / 2 + 2.0), r)
            if r.random() < .30:
                k = r.choice((-1, 1))
                car(y, e + r.uniform(-2, 2), s + k * (w / 2 - 1.4), 1, r)
    for e, we in NS:
        for s, ws in EW:
            for k in (-1, 1):
                for q in range(-2, 3):
                    y.quad(e + q * we / 6 - .7, s + k * (ws / 2 + 2.4) - 1.5, e + q * we / 6 + .7, s + k * (ws / 2 + 2.4) + 1.5, .535, paint)
    # ---- the river's walls, the quay, the rails
    for s, way in ((RIVER[0], 1), (RIVER[1], -1)):
        for e0 in range(-552, 606, 90):
            y.slab(e0, s - 1.4, min(e0 + 90, 606), s + 1.4, 1.5, CONC, -14)
    y.slab(-556, RIVER[0], -552, RIVER[1], 1.5, CONC, -14)
    for s0, s1 in ((-552, RIVER[0]), (RIVER[1], 552)):
        for q in range(int(s0), int(s1), 122):
            y.slab(603, q, 608, min(q + 122, s1), 1.3, CONC, -20)
    for s in (-544, 544):
        for e0 in range(-620, 606, 124):
            y.slab(e0, s - 8, min(e0 + 124, 606), s + 8, .46, GRAVEL, -2)
    for s in (462, 470, 478, 486):
        for q in (-.8, .8):
            y.slab(-618, s + q - .12, -72, s + q + .12, .98, STEEL, .7)
    fill(blocks, r)
    json.dump({'kinds': KINDS, 'plots': PLOTS, 'ns': [q[0] for q in NS], 'ew': [q[0] for q in EW], 'river': RIVER}, open(OUT, 'w'))
    print('city:', len(PLOTS), 'buildings,', len(KINDS), 'kinds')


def lamp(y, e, s):
    p = y.at(e, s)
    p.box(e, -s, 4.6, .28, .28, 8.4, STEEL)
    p.box(e, -s, 8.9, 2.0, .8, .4, (1.6, 1.25, .75), 0.0)


def tree(y, e, s, r):
    p = y.at(e, s)
    k = r.uniform(1.9, 2.8)
    p.post(e, -s, .6, 3.0, .25, .2, UMBER, .75, 4)
    dome(p, e, -s, 4.4, k, mix((.12, .30, .13), (.24, .42, .16), r.random()), .75, 6, 2, -.6)


def car(y, e, s, turn, r):
    col = r.choice((CRIMSON, WHITE, SLATE, TEAL, OCHRE, DARK, MIST, UMBER))
    w, ln = (1.9, 4.5) if not turn else (4.5, 1.9)
    p = y.at(e, s)
    p.box(e, -s, 1.0, w, ln, .9, col)
    p.box(e, -s, 1.75, w * (.86 if not turn else .55), ln * (.55 if not turn else .86), .7, SMOKE, .75, .8)


def put(what, e, s, turn=0):
    PLOTS.append([what, round(e, 1), round(s, 1), turn])


def fill(blocks, r):
    """Every block gets what belongs to its part of town. A house's front looks south (turn 0), east (1), north (2) or west (3)."""
    hw = lambda k, t: KINDS[k][1 if t % 2 else 0]
    hl = lambda k, t: KINDS[k][0 if t % 2 else 1]

    def edge(e0, s0, e1, s1, mix_, sides='nsew', gap=3.0):
        """Buildings side by side along the block's edges, fronts to the street."""
        for side in sides:
            t = {'s': 0, 'e': 1, 'n': 2, 'w': 3}[side]
            along0, along1 = (e0 + 2, e1 - 2) if side in 'ns' else (s0 + 22, s1 - 22)
            at = along0
            while True:
                k = r.choice(mix_)
                need = 2 * (hw(k, t) if side in 'ns' else hl(k, t))
                if at + need > along1:
                    k = min(mix_, key=lambda q: hw(q, t) if side in 'ns' else hl(q, t))
                    need = 2 * (hw(k, t) if side in 'ns' else hl(k, t))
                    if at + need > along1:
                        break
                c = at + need / 2
                if side == 's':
                    put(k, c, s1 - 3 - hl(k, t), t)
                elif side == 'n':
                    put(k, c, s0 + 3 + hl(k, t), t)
                elif side == 'e':
                    put(k, e1 - 3 - hw(k, t), c, t)
                else:
                    put(k, e0 + 3 + hw(k, t), c, t)
                at += need + r.uniform(gap, gap * 2.6)

    only = {(4, 3): 'hall', (3, 5): 'church', (2, 4): 'market', (5, 2): 'park', (1, 8): 'stadium', (3, 10): 'station', (4, 9): 'tv', (6, 9): 'holders'}
    for i, j, e0, s0, e1, s1 in blocks:
        w, ln, e, s = e1 - e0, s1 - s0, (e0 + e1) / 2, (s0 + s1) / 2
        what = only.get((i, j))
        if (i, j) in ((0, 8), (1, 9), (0, 9)):           # the stadium takes four blocks
            what = 'none'
        if j == 5 and ln < 70 and what is None:          # the narrow strip along the river
            edge(e0, s0, e1, s1, ['c_row', 'c_shops', 'c_house2'] if i < 4 else ['c_office', 'c_shops', 'c_flats2'], 's')
            continue
        if what == 'none':
            continue
        if what == 'hall':
            put('c_hall', e, s0 + 22, 0)
            for q in (-1, 1):
                put('c_trees', e + q * 36, s1 - 18)
                put('c_trees', e + q * 12, s1 - 16)
        elif what == 'church':
            put('c_church', e, s, 1)
            put('c_trees', e - 38, s)
            put('c_house', e + 40, s0 + 14, 2)
            put('c_row', e + 36, s1 - 10, 0)
        elif what == 'market':
            put('c_market', e, s - 4, 0)
            edge(e0, s0, e1, s1, ['c_shops', 'c_row'], 's')
        elif what == 'park':
            for a in range(-2, 3):
                for b in (-1, 0, 1):
                    if (a, b) != (0, 0):
                        put('c_trees', e + a * 21, s + b * 26)
            put('c_water', e, s)
        elif what == 'stadium':
            put('c_stadium', -460, 336, 0)
            for q in (-1, 1):
                put('c_trees', -460 + q * 92, 262)
                put('c_trees', -460 + q * 92, 410)
        elif what == 'station':
            put('c_station', e, s + 4, 0)
            put('c_store', e - 0, s0 - 0 + 16, 2)
        elif what == 'tv':
            put('c_tv', e, s, 0)
            for a, b in ((-40, -24), (40, -24), (-40, 24), (40, 24)):
                put('c_shops', e + a * .9, s + b * 1.25, 0 if b > 0 else 2)
        elif what == 'holders':
            put('c_holder', e - 32, s - 20)
            put('c_holder', e + 14, s - 20)
            put('c_silos', e - 10, s + 30, 0)
            put('c_gas', e + 42, s + 30, 0)
        elif j <= 4 and 3 <= i <= 6 and j >= 1:          # downtown
            pick = (i * 7 + j * 5) % 4
            tall = ['c_tower', 'c_tower2', 'c_tower3']
            if pick == 0:
                put(tall[(i + j) % 3], e - 30, s + 18, 0)
                put(tall[(i + j + 1) % 3], e + 30, s - 18, 2)
                put('c_shops', e + 28, s1 - 11, 0)
                put('c_office', e - 30, s0 + 15, 2)
            elif pick == 1:
                put('c_office2', e - 36, s - 20, 2)
                put('c_office2', e + 4, s - 20, 2)
                put(tall[(i + j) % 3], e + 40, s + 14, 1)
                put('c_garage', e - 26, s + 24, 0)
            elif pick == 2:
                put('c_office', e - 34, s0 + 15, 2)
                put('c_office', e + 12, s0 + 15, 2)
                put('c_tower2', e, s1 - 22, 0)
                put('c_flats2', e + 42, s1 - 14, 0)
                put('c_flats3', e - 40, s1 - 18, 0)
            else:
                put(tall[i % 3], e, s, 0)
                put('c_shops', e - 38, s1 - 11, 0)
                put('c_shops', e + 38, s1 - 11, 0)
                put('c_office', e - 36, s0 + 15, 2)
                put('c_office', e + 36, s0 + 15, 2)
                put('c_crane', e + 24, s + 6, r.choice((0, 1, 2, 3)))
        elif i >= 7 and j >= 6:                          # the harbour's side, south of the river
            put('c_store', e - 32, s0 + 16, 2)
            put('c_store', e + 24, s0 + 16, 2)
            if (i + j) % 2:
                put('c_factory', e - 20, s1 - 22, 0)
                put('c_silos', e + 38, s1 - 16, 0)
            else:
                put('c_store', e - 34, s1 - 16, 0)
                put('c_store', e + 16, s1 - 16, 0)
                put('c_tank', e + 50, s1 - 14)
                put('c_tank', e + 50, s1 - 28)
        elif i >= 7:                                     # and north of it
            edge(e0, s0, e1, s1, ['c_office', 'c_flats', 'c_store', 'c_flats2'], 'ns')
            if (i + j) % 3 == 0:
                put('c_garage', e, s, 0)
        elif i in (4, 5, 6) and j >= 6:
            if (i + j) % 3 == 0:
                put('c_factory', e - 22, s - 14, 2)
                put('c_store', e + 32, s - 18, 2)
                edge(e0, s0, e1, s1, ['c_flats', 'c_row', 'c_shops'], 's')
            else:
                edge(e0, s0, e1, s1, ['c_flats', 'c_flats2', 'c_row'], 'ns')
                put('c_flats3', e + r.choice((-26, 0, 26)), s)
        elif j in (0, 10) or i == 0:                     # the outskirts: houses with gardens
            for a in range(5):
                for b in range(2 if ln < 80 else 3):
                    k = r.choice(('c_house', 'c_house2'))
                    if r.random() < .88:
                        put(k, e0 + 14 + a * (w - 28) / 4 + r.uniform(-2, 2), s0 + 13 + b * (ln - 26) / (1 if ln < 80 else 2), r.choice((0, 0, 2, 1)))
                    else:
                        put('c_trees', e0 + 14 + a * (w - 28) / 4, s0 + 13 + b * (ln - 26) / (1 if ln < 80 else 2))
        elif i <= 2 and j in (3, 4):                     # the old town
            edge(e0, s0, e1, s1, ['c_row'], 'ns')
            put('c_row', e0 + 10, s, 3)
            put('c_row', e1 - 10, s, 1)
            put('c_trees', e, s)
        else:                                            # flats
            edge(e0, s0, e1, s1, ['c_flats', 'c_flats', 'c_flats2', 'c_flats3'], 'ns')
            if r.random() < .5:
                put('c_trees', e - 20, s)
                put('c_trees', e + 20, s)
            else:
                put('c_garage' if r.random() < .3 else 'c_shops', e, s, 0)
            if (i * j) % 7 == 3:
                put('c_gas', e1 - 16, s, 1)
    for e, _ in NS[1:9:2]:                               # bridges carry on where the streets stop
        put('c_bridge', e, (RIVER[0] + RIVER[1]) / 2, 0)
    # nothing may stand in something else
    out, taken = [], []
    for q in PLOTS:
        a, b = hw(q[0], q[3]), hl(q[0], q[3])
        if any(abs(q[1] - c[0]) < a + c[2] - .4 and abs(q[2] - c[1]) < b + c[3] - .4 for c in taken):
            continue
        taken.append((q[1], q[2], a, b))
        out.append(q)
    print('left out', len(PLOTS) - len(out))
    PLOTS[:] = out


def heap():
    """What lies at the foot of a building that has lost a part."""
    p = Part('heap')
    mound(p, 0, 0, 15, 13, 3.4, ASH, 'heap', 6)
    rubble(p, 0, 0, 17, 15, 3.0, [CONC, PALE, DARK, BRICK], 'heap', 34, (.7, 2.6))
    girders(p, 0, 0, 11, 9, 5.5, 'heap', 7)


def make_all():
    for f in (heap, homes, offices, sights, trades, camp, streets):
        f()
