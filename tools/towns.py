"""The three towns beyond the islands, and what the enemy built there: SAFRAN in the desert with its refinery, KOLDVIK in the frozen north with
the submarine pens and the silos, MOKARA in the jungle with its furnaces under the dam. Their buildings, what is left of each, their streets,
and where everything stands: game/data/safran.json, koldvik.json, mokara.json, in the same form as the city's (city.py).
models.py calls make_all(), after the city's.
"""
import json
import math
import os
from random import Random

import bpy
import city
from buildings import (ASH, BRICK, CONC, DARK, LIT, PALE, RUSTY, SOOT, TAR, TIN, Yard, chunk, dome, gable, girders, lattice, mix, mound, rubble)
from city import CREAM, FLAT, KINDS, MIST, RIBBON, ROOF, SLATE, TEAL, UMBER, body, door, kind, roof_things, wreck
from mathutils import Matrix
from shapes import AMBER, CRIMSON, GLASS, OCHRE, OLIVE, PARTS, SAND, SMOKE, STEEL, WHITE, Part, bar, merge

DATA = os.path.dirname(city.OUT)
CLAY, MUD, LIME, TILEBLUE, SANDY = (.80, .62, .42), (.70, .50, .33), (.93, .86, .74), (.20, .52, .62), (.84, .68, .46)
SNOW, ICE, BARN, FJORD, YOLK, PINE = (.93, .96, 1.0), (.70, .82, .90), (.60, .16, .13), (.22, .36, .48), (.82, .62, .24), (.33, .25, .19)
STAIN, LEAF, REDEARTH, SHEET = (.56, .57, .50), (.16, .36, .13), (.50, .29, .18), (.52, .44, .38)
HOT = (2.0, .75, .16)


def cube(p, x, y, w, ln, z0, z1, col, roof=None, rim=.7):
    """A clay house: thick walls, a flat roof one can sit on."""
    p.box(x, y, (z0 + z1) / 2, w, ln, z1 - z0, col, .75, .97)
    p.box(x, y, z1 + .05, w - 1.0, ln - 1.0, .3, roof or mix(col, WHITE, .25))
    for s in (-1, 1):
        p.box(x, y + s * (ln / 2 - .35), z1 + rim / 2, w * .97, .5, rim, col)
        p.box(x + s * (w / 2 - .35), y, z1 + rim / 2, .5, ln * .97, rim, col)


def holes(p, x, y, w, ln, rows, seed, n=3, col=SMOKE):
    """Small deep windows, one here and one there."""
    r = Random(seed)
    for z in rows:
        for side in range(4):
            for _ in range(n):
                if r.random() < .35:
                    continue
                k = r.uniform(-.36, .36)
                lit = r.random() < .30
                c, a = (LIT, 0.0) if lit else (col, .75)
                if side < 2:
                    p.box(x + k * w, y + (ln if side else -ln) / 2 * .985, z, .9, .3, 1.3, c, a)
                else:
                    p.box(x + (w if side == 2 else -w) / 2 * .985, y + k * ln, z, .3, .9, 1.3, c, a)


def fallen(name, w, ln, h, cols, seed=None, burnt=.5, top=None, sticks=0):
    """What is left of a clay, timber or steel building: a heap with bits of it on top."""
    p = Part('ruin_' + name)
    seed = seed or name
    p.box(0, 0, -1.2, w + 1, ln + 1, 2.9, mix(cols[0], SOOT, burnt))
    top = top or min(1.4 + h * .10, 6)
    mound(p, 0, 0, w * .96, ln * .96, top, mix(ASH, cols[0], .35), seed, 6)
    rubble(p, 0, 0, w * 1.2, ln * 1.2, top * .8, [*cols, DARK], seed, int(10 + min(w * ln / 55, 16)), (.8, 3.0))
    r = Random(seed)
    for _ in range(3):                                   # corners that still stand
        sx, sy = r.choice((-1, 1)), r.choice((-1, 1))
        q = r.uniform(.25, .55) * min(h, 14)
        chunk(p, sx * w * .46, sy * ln * .30, q / 2 - .4, 1.0, ln * .34, q, (0, r.uniform(-.06, .06), 0), mix(cols[0], SOOT, .35))
        chunk(p, sx * w * .30, sy * ln * .46, q * .4 - .4, w * .34, 1.0, q * .8, (r.uniform(-.06, .06), 0, 0), mix(cols[0], SOOT, .45))
    if sticks:
        girders(p, 0, 0, w * .8, ln * .8, top + sticks, seed, 8)
    return p


# ---------------------------------------------------------------- the desert

def clay():
    p = kind('d_house', 11, 12, 7)
    cube(p, 0, 0, 11, 12, -4, 5.6, CLAY)
    cube(p, 2.4, 3.0, 5.2, 5.0, 5, 8.4, mix(CLAY, LIME, .4))
    holes(p, 0, 0, 11, 12, (2.4, 4.2), 'dh', 2)
    door(p, -2, -6, 1.8, TILEBLUE)
    for k in (-3, 0, 3):
        bar(p, (k, -6.6, 5.0), (k, -5.8, 5.0), .12, PINE)
    fallen('d_house', 11, 12, 7, [CLAY, MUD])
    p = kind('d_home', 15, 14, 11)
    cube(p, -3, 0, 9, 14, -4, 8.6, LIME)
    cube(p, 4.4, -1.6, 6.4, 10.6, -4, 5.4, SANDY)
    dome(p, -3, 2.6, 8.6, 3.3, mix(LIME, WHITE, .5), .75, 12, 4)
    holes(p, -3, 0, 9, 14, (2.4, 6.2), 'dm', 3)
    p.box(4.4, -7.6, 3.4, 6.0, 1.8, .25, CRIMSON)
    door(p, 4.4, -6.9, 2.0, TILEBLUE)
    fallen('d_home', 15, 14, 11, [LIME, SANDY])
    p = kind('d_row', 30, 17, 10)                        # grown together over the centuries
    r = Random('drow')
    for i, (x, y, w, ln, h) in enumerate(((-11, 0, 8.4, 17, 6.4), (-3.4, 1.5, 7.4, 14, 9.4), (4.2, -1.0, 8.2, 15, 5.6), (11.4, .8, 7.0, 15.4, 8.0))):
        col = (CLAY, LIME, MUD, SANDY)[i]
        cube(p, x, y, w, ln, -4, h, col)
        holes(p, x, y, w, ln, (2.4,) if h < 7 else (2.4, 6.0), 'dr%d' % i, 2)
        door(p, x, y - ln / 2, 1.6, r.choice((TILEBLUE, PINE, OCHRE)))
    for x in (-7, 1, 8):                                 # washing, cloth against the sun
        p.box(x, -9.4, 4.6, 4.2, 2.4, .12, r.choice((CRIMSON, OCHRE, TEAL, WHITE)))
    fallen('d_row', 30, 17, 10, [CLAY, LIME, MUD])
    p = kind('d_wind', 13, 14, 19)                       # a house with a tower that catches the wind
    cube(p, 0, 0, 13, 14, -4, 7.6, SANDY)
    holes(p, 0, 0, 13, 14, (2.4, 5.4), 'dw', 3)
    p.box(3, 3, 12, 4.6, 4.6, 10, MUD, .75, .92)
    for s in (-1, 1):
        for k in (-1.2, 0, 1.2):
            p.box(3 + k, 3 + s * 2.2, 15, .6, .3, 4.2, SMOKE)
            p.box(3 + s * 2.2, 3 + k, 15, .3, .6, 4.2, SMOKE)
    p.box(3, 3, 17.6, 5.4, 5.4, .8, LIME)
    door(p, -2.6, -7, 2.0, PINE)
    fallen('d_wind', 13, 14, 19, [SANDY, MUD])
    p = kind('d_souk', 50, 20, 10)                       # the bazaar: a roof of small domes
    p.box(0, 0, 1, 50, 20, 10, LIME, .75, .985)
    for i in range(6):
        for j in (-1, 1):
            dome(p, -20.6 + i * 8.25, j * 4.7, 6, 3.7, mix(CLAY, LIME, .25 + .5 * ((i + j) % 2)), .75, 10, 4)
            p.box(-20.6 + i * 8.25, j * 10.05, 2.0, 4.6, .4, 3.8, SMOKE)
            p.box(-20.6 + i * 8.25, j * 11.1, 4.3, 6.4, 2.4, .2, (CRIMSON, OCHRE, TEAL, WHITE)[(i * 3 + j) % 4])
    fallen('d_souk', 50, 20, 10, [LIME, CLAY], top=3.2)
    p = kind('d_palace', 74, 52, 27)
    for s in (-1, 1):                                    # a walled court, four towers, a hall with a blue dome
        p.box(s * 35, 0, 2, 4, 52, 13, SANDY, .75, .99)
        p.box(0, s * 24, 2, 74, 4, 13, SANDY, .75, .99)
        for q in range(-32, 33, 4):
            p.box(q, s * 24, 9.1, 1.8, 4.2, 1.3, SANDY)
        for t in (-1, 1):
            p.post(s * 35, t * 24, -4, 15, 4.6, 4.0, CLAY, .75, 10)
            p.post(s * 35, t * 24, 15, 16.2, 4.7, 4.7, LIME, .75, 10)
            dome(p, s * 35, t * 24, 16, 3.3, TILEBLUE, .75, 10, 4)
    p.box(0, 0, .2, 66, 44, .9, LIME)
    p.box(0, 6, 5, 40, 22, 16, LIME, .75, .985)
    holes(p, 0, 6, 40, 22, (4, 9), 'dp', 7)
    p.post(0, 6, 13, 16.6, 9.4, 9.4, LIME, .75, 16)
    dome(p, 0, 6, 16.4, 9.0, TILEBLUE, .75, 18, 6)
    bar(p, (0, 6, 25), (0, 6, 29.4), .16, AMBER)
    p.box(0, -26.2, 4.6, 10, 2, 9.2, CLAY)
    p.box(0, -27.3, 3.2, 4.4, .3, 6.4, TILEBLUE)
    p.box(0, -12, .9, 9, 9, .4, TILEBLUE)                # water in the court
    fallen('d_palace', 74, 52, 20, [LIME, SANDY, TILEBLUE], top=4.2, sticks=3)
    p = kind('d_wall', 44, 5, 11)                        # the wall round the old town
    p.box(0, 0, 3, 44, 4, 14, MUD, .75, .96)
    for k in range(9):
        for s in (-1, 1):
            p.box(-20 + k * 5, s * 1.6, 10.6, 2.6, .8, 1.6, CLAY)
    fallen('d_wall', 44, 5, 7, [MUD, CLAY], top=2.0)
    p = kind('d_gate', 26, 14, 20)
    for s in (-1, 1):
        p.post(s * 9, 0, -4, 17, 5.2, 4.6, CLAY, .75, 10)
        p.post(s * 9, 0, 17, 18.4, 5.0, 5.0, LIME, .75, 10)
        for k in range(8):
            a = 2 * math.pi * k / 8
            p.box(s * 9 + 4.4 * math.cos(a), 4.4 * math.sin(a), 19, 1.3, 1.3, 1.4, CLAY)
    p.box(0, 0, 11.6, 14, 7, 6.4, SANDY)
    p.box(0, -3.7, 10.4, 7, .4, 1.6, TILEBLUE)
    fallen('d_gate', 26, 14, 16, [CLAY, SANDY], top=3.4)
    p = kind('d_light', 9, 9, 47)                        # the old beacon by the shore
    p.post(0, 0, -4, 4, 4.6, 4.4, CLAY, .75, 10)
    p.post(0, 0, 4, 38, 3.4, 2.4, LIME, .75, 12)
    for z in (13, 22, 31):
        p.post(0, 0, z, z + 2.2, 3.45 - z * .029, 3.4 - z * .029, TILEBLUE, .75, 12)
    p.post(0, 0, 38, 39.2, 3.8, 3.8, SANDY, .75, 12)
    p.post(0, 0, 39.2, 42.6, 1.9, 1.9, HOT, 0.0, 10)
    dome(p, 0, 0, 42.8, 2.5, TILEBLUE, .75, 10, 4)
    fallen('d_light', 9, 9, 20, [LIME, CLAY], top=3)


def oil():
    p = kind('r_column', 26, 18, 50)                     # where the oil is cooked and split
    p.box(0, 0, -.6, 26, 18, 3, CONC)
    for x, y, h, r in ((-7.4, 2, 50, 2.6), (0, 3, 40, 3.3), (7.6, 2, 31, 2.3), (4, -5, 22, 1.8)):
        p.post(x, y, 0, h - 1.4, r, r, TIN, .75, 14)
        dome(p, x, y, h - 1.4, r, STEEL, .75, 12, 3)
        for z in range(7, int(h) - 3, 8):
            p.post(x, y, z, z + .35, r + 1.1, r + 1.1, OCHRE, .75, 12)
        bar(p, (x + r + .3, y, 0), (x + r + .3, y, h - 2), .22, STEEL)
        p.post(x, y, h + r - 1.5, h + r - .8, .4, .4, (1.8, .25, .15), 0.0, 6)
    lattice(p, -3.7, -3.6, 0, 27, 6.2, STEEL, .20, 6.5)
    for z in (9, 17, 25):
        bar(p, (-7.4, 2, z), (0, 3, z + 3), .45, RUSTY)
        bar(p, (0, 3, z), (7.6, 2, z - 1), .45, TIN)
    for y in (-7, -5.6, -4.2):
        bar(p, (-13, y, 4.6), (13, y, 4.6), .42, (OCHRE, TIN, RUSTY)[int(y) % 3])
    p.box(9, -6.4, 3, 6, 4, 6, CREAM)
    q = fallen('r_column', 26, 18, 12, [TIN, CONC, RUSTY], top=2.4, sticks=9)
    chunk(q, -4, 1, 2.6, 4.6, 24, 4.4, (.10, 0, .5), mix(TIN, SOOT, .6))
    q.post(-7.4, 2, 0, 8, 2.6, 2.6, mix(TIN, SOOT, .7), .75, 12)
    p = kind('r_sphere', 40, 18, 20)                     # two balls of liquid gas on legs
    for x in (-10.4, 10.4):
        for k in range(8):
            a = 2 * math.pi * k / 8
            bar(p, (x + 7.6 * math.cos(a), 7.6 * math.sin(a), -2), (x + 7.6 * math.cos(a), 7.6 * math.sin(a), 11), .36, STEEL)
        dome(p, x, 0, 11, 8.6, WHITE, .75, 18, 6)
        dome(p, x, 0, 11, 8.6, mix(WHITE, STEEL, .25), .75, 18, 1, -1.4)
        p.post(x, 0, 10.4, 11.6, 8.75, 8.75, CRIMSON, .75, 20)
        bar(p, (x + 8.9, 0, 0), (x + 3, 0, 19.4), .25, OCHRE)
    bar(p, (-10.4, 0, 20.2), (10.4, 0, 20.2), .35, OCHRE)
    p = Part('ruin_r_sphere')
    p.box(0, 0, -.8, 42, 20, 2.6, SOOT)
    r = Random('ball')
    for x in (-10.4, 10.4):
        for k in range(14):
            a, h = 2 * math.pi * k / 14, r.uniform(1.4, 7.5)
            chunk(p, x + (7 + h * .3) * math.cos(a), (7 + h * .3) * math.sin(a), h / 2, 3.4, .5, h, (r.uniform(.2, .8), 0, a + math.pi / 2), mix(WHITE, SOOT, r.uniform(.4, .9)))
        for k in range(0, 8, 2):
            a = 2 * math.pi * k / 8
            bar(p, (x + 7.6 * math.cos(a), 7.6 * math.sin(a), -1), (x + 9 * math.cos(a + .3), 9 * math.sin(a + .3), 5), .36, SOOT)
    rubble(p, 0, 0, 44, 26, 1.0, [DARK, STEEL], 'ball', 14)
    p = kind('r_tank', 30, 30, 14)
    p.post(0, 0, -4, 11.6, 14.4, 14.4, (.86, .85, .80), .75, 26)
    p.post(0, 0, 11.6, 12.0, 14.0, 14.0, mix(TIN, DARK, .4), .75, 26)
    p.post(0, 0, 11.0, 12.6, 14.7, 14.7, STEEL, .75, 26)
    p.post(0, 0, 11.7, 12.65, 13.8, 13.8, mix(TIN, DARK, .55), .75, 26)
    p.post(0, 0, 5.0, 6.4, 14.55, 14.55, RUSTY, .75, 26)
    for k in range(9):
        a0 = .5 + k * .16
        p.box(14.9 * math.cos(a0), 14.9 * math.sin(a0), .8 + k * 1.3, 1.6, 1.6, .25, OCHRE)
    p = Part('ruin_r_tank')
    r = Random('rtank')
    p.post(0, 0, -4, .5, 15, 15, SOOT, .75, 22)
    for k in range(24):
        a, da = 2 * math.pi * k / 24, math.pi / 24
        h, out = r.uniform(1.0, 9), r.uniform(-1.5, 3.4)
        q = [(14.4 * math.cos(a - da), 14.4 * math.sin(a - da), .3), (14.4 * math.cos(a + da), 14.4 * math.sin(a + da), .3), ((14.4 + out) * math.cos(a + da), (14.4 + out) * math.sin(a + da), h * r.uniform(.7, 1)),
             ((14.4 + out) * math.cos(a - da), (14.4 + out) * math.sin(a - da), h)]
        p.solid(q + [(x * .97, y * .97, z) for x, y, z in q], [[0, 1, 2, 3], [4, 7, 6, 5], [2, 3, 7, 6], [0, 3, 7, 4], [1, 2, 6, 5]], mix((.60, .52, .46), SOOT, r.uniform(.3, .85)), .75)
    rubble(p, 0, 0, 30, 30, 1.0, [DARK, RUSTY], 'rtank', 14, (.8, 2.6))
    p = kind('r_rack', 64, 9, 9)                         # pipes, storeys of them
    for x in range(-30, 31, 10):
        for y in (-3.6, 3.6):
            p.box(x, y, 3.4, .7, .7, 9, STEEL)
        for z in (3.6, 7.6):
            p.box(x, 0, z, .6, 8.4, .6, STEEL)
    for i, y in enumerate((-3, -1.8, -.6, .6, 1.8, 3)):
        bar(p, (-32, y, 4.3), (32, y, 4.3), .42, (TIN, OCHRE, RUSTY, TIN, CRIMSON, TIN)[i])
        bar(p, (-32, y, 8.3), (32, y, 8.3), .36, (OCHRE, TIN, TIN, RUSTY, TIN, TEAL)[i])
    q = fallen('r_rack', 64, 9, 5, [RUSTY, STEEL], top=.9, sticks=4)
    for k in range(7):
        bar(q, (-30 + k * 9, -4, .6), (-22 + k * 9, 4 - k % 3 * 2, 1.4 + k % 2 * 2.4), .4, mix(TIN, SOOT, .7))
    p = kind('r_heater', 24, 17, 34)                     # ovens with stacks
    for x in (-6, 6):
        p.box(x, 0, 6, 10, 14, 14, mix(TIN, RUSTY, .3), .75, .94)
        p.box(x, -7.2, 3, 7, .3, 1.0, HOT, 0.0)
        p.box(x, 7.2, 3, 7, .3, 1.0, HOT, 0.0)
        p.post(x, 0, 12, 33, 1.9, 1.5, SHEET, .75, 12)
        p.post(x, 0, 30, 31.4, 1.7, 1.7, WHITE, .75, 12)
        p.post(x, 0, 33, 33.3, 1.2, 1.2, (1.4, .45, .10), 0.0, 10)
    bar(p, (-12, 5, 14), (12, 5, 14), .5, OCHRE)
    fallen('r_heater', 24, 17, 14, [TIN, RUSTY], top=2.6, sticks=5)
    p = kind('r_flare', 8, 8, 72)                        # the flame that never goes out
    lattice(p, 0, 0, -2, 60, 4.2, CRIMSON, .20, 6)
    p.post(0, 0, 0, 66, .7, .6, STEEL, .75, 8)
    for z in (20, 40):
        lattice(p, 0, 0, z, z + 6, 4.3, WHITE, .24, 6)
    dome(p, 0, 0, 68.2, 1.9, (2.4, 1.1, .25), 0.0, 8, 4, -1.2)
    p.post(0, 0, 69, 74.5, 1.7, .1, (2.4, .85, .16), 0.0, 8)
    q = Part('ruin_r_flare')
    lattice(q, 0, 0, -2, 8, 4.2, mix(CRIMSON, SOOT, .5), .20, 5)
    p = kind('r_derrick', 12, 12, 46)
    for z0, z1, w0, w1 in ((0, 15, 9, 6.8), (15, 30, 6.8, 4.6), (30, 43, 4.6, 2.6)):
        at0 = [(sx * w0 / 2, sy * w0 / 2, z0) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        at1 = [(sx * w1 / 2, sy * w1 / 2, z1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for k in range(4):
            bar(p, at0[k], at1[k], .30, RUSTY)
            bar(p, at0[k], at1[(k + 1) % 4], .18, RUSTY)
            bar(p, at1[k], at0[(k + 1) % 4], .18, RUSTY)
            bar(p, at1[k], at1[(k + 1) % 4], .20, RUSTY)
    p.box(0, 0, 43.8, 3.6, 3.6, 1.4, DARK)
    p.box(0, 0, 1.4, 11, 11, 2.0, mix(CONC, RUSTY, .3))
    p.box(4.2, -4.8, 3.6, 4, 3.4, 3, OCHRE)
    bar(p, (0, 0, 2), (0, 0, 43), .25, STEEL)
    q = Part('ruin_r_derrick')
    q.box(0, 0, .8, 11, 11, 1.6, mix(CONC, SOOT, .6))
    for k in range(4):
        sx, sy = ((-1, -1), (1, -1), (1, 1), (-1, 1))[k]
        bar(q, (sx * 4.5, sy * 4.5, 0), (sx * 4, sy * 3.2 + 1, 5 + k * 1.3), .30, SOOT)
    p.box(0, 0, .2, 13, 13, .6, SMOKE)
    p = kind('r_pump', 6, 15, 9)                         # a nodding donkey
    p.box(0, 0, -.2, 4.6, 15, 1.4, CONC)
    for s in (-1, 1):
        bar(p, (s * 1.4, -1.8, .4), (0, 0, 6.6), .28, OLIVE)
        bar(p, (s * 1.4, 1.8, .4), (0, 0, 6.6), .28, OLIVE)
    chunk(p, 0, 0, 7.0, .8, 12, .9, (-.16, 0, 0), OCHRE)
    chunk(p, 0, -6.2, 6.4, .9, 1.2, 3.0, (-.10, 0, 0), OCHRE)
    bar(p, (0, -6.5, .6), (0, -6.5, 5.2), .14, STEEL)
    p.box(0, 5.2, 2.0, 2.4, 3.0, 3.0, RUSTY)
    chunk(p, 0, 4.4, 4.4, 1.4, 1.2, 4.4, (.35, 0, 0), DARK)
    q = Part('ruin_r_pump')
    q.box(0, 0, -.2, 4.8, 15, 1.4, SOOT)
    chunk(q, .8, -1, 1.2, .8, 12, .9, (.12, .4, .3), mix(OCHRE, SOOT, .7))


# ---------------------------------------------------------------- the north

def snowroof(p, x, y, w, ln, h0, h1, col, wall):
    gable(p, x, y, w, ln, h0, h1, col, .8, wall)
    gable(p, x, y, w * .96, ln * .985, h0 + .5, h1 + .55, SNOW, .8)


def timber():
    for name, w, ln, wall, trim, roof in (('n_house', 10, 13, BARN, WHITE, SLATE), ('n_house2', 12, 10, FJORD, WHITE, DARK), ('n_house3', 9, 11, YOLK, WHITE, SLATE)):
        p = kind(name, w, ln, 11)
        body(p, 0, 0, w, ln, -4, 5.4, wall, FLAT, roof, False)
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.box(sx * w / 2, sy * ln / 2, 2.6, .5, .5, 5.6, trim)
        snowroof(p, 0, 0, w, ln, 5.2, 10.6, roof, wall)
        p.box(w * .22, ln * .22, 10, 1.1, 1.1, 3.2, BRICK)
        p.box(w * .22, ln * .22, 11.7, 1.3, 1.3, .4, SNOW)
        door(p, 0, -ln / 2, 1.8, trim)
        fallen(name, w, ln, 9, [wall, PINE, SNOW], top=2.0, sticks=2)
    p = kind('n_row', 46, 14, 21)
    body(p, 0, 0, 46, 14, -4, 17, mix(YOLK, CREAM, .55), FLAT, SNOW)
    p.box(0, 0, 17.5, 45, 13, 1.0, SNOW)
    for i, x in enumerate(range(-18, 19, 12)):
        p.box(x, -7.4, 8, 3.2, 1.0, 18, (BARN, FJORD, TEAL, BARN)[i])
        p.box(x, 0, 19.0, 3, 3, 3, MIST)
        p.box(x, 0, 20.7, 3.3, 3.3, .5, SNOW)
    wreck('n_row', 46, 14, 21, mix(YOLK, CREAM, .55))
    p = kind('n_block', 24, 20, 38)
    body(p, 0, 0, 24, 20, -4, 35, MIST, FLAT, SNOW)
    p.box(0, 0, 35.4, 23, 19, .9, SNOW)
    roof_things(p, 0, 0, 22, 18, 35.6, 41, 4)
    for s in (-1, 1):
        p.box(s * 12.1, 0, 16, .5, 5, 34, BARN)
    door(p, 0, -10, 4)
    wreck('n_block', 24, 20, 38, MIST)
    p = kind('n_hall', 52, 26, 15)                       # a round tin hall, for boats or for bombs
    n = 12

    def vault(x0, k0, k1, r, col):                       # a piece of the tin roof, or of the snow on it
        ring = [((13 + r) * math.cos(math.pi * k / n), (14.6 + r) * math.sin(math.pi * k / n)) for k in range(k0, k1 + 1)]
        m = len(ring)
        p.solid([(x, y, z) for x in (-x0, x0) for y, z in ring], [list(range(m)), list(range(m, 2 * m)), *[[i, (i + 1) % m, m + (i + 1) % m, m + i] for i in range(m)]], col, .75)
    vault(26, 0, n, 0, mix(TIN, FJORD, .35))
    vault(25.4, 3, n - 3, .5, SNOW)
    for s in (-1, 1):
        p.box(s * 26.2, 0, 4.4, .4, 11, 8.8, YOLK)
    p.box(0, 0, -1.6, 52, 26, 3.4, CONC)
    fallen('n_hall', 52, 26, 10, [TIN, FJORD, SNOW], top=2.4, sticks=8)
    p = kind('n_plant', 50, 34, 26)                      # it keeps the town warm
    body(p, -6, 0, 38, 34, -4, 22, (.46, .33, .30), RIBBON, SNOW)
    p.box(-6, 0, 22.5, 36, 32, 1.0, SNOW)
    p.box(18, 4, 6, 14, 24, 20, mix(TIN, FJORD, .3))
    p.box(18, 4, 16.4, 14, 24, .9, SNOW)
    for x in (12, 20):
        p.post(x, -12, -2, 54, 2.4, 1.6, WHITE, .75, 12)
        for z in (40, 47):
            p.post(x, -12, z, z + 3.4, 1.9, 1.85, CRIMSON, .75, 12)
        p.post(x, -12, 54, 54.3, 1.2, 1.2, (1.3, .4, .1), 0.0, 10)
    fallen('n_plant', 50, 34, 24, [(.46, .33, .30), CONC, SNOW], top=4.6, sticks=10)
    p = kind('n_cabin', 30, 10, 10)                      # a polar station on legs, so that the snow blows through under it
    for x in (-12, -4, 4, 12):
        for y in (-3.4, 3.4):
            bar(p, (x, y, -2), (x, y, 4), .30, STEEL)
    p.loft([(-14.5, 4.6, 3.0, 2.8, 0, 6.6), (-13, 4.9, 3.3, 3.0, 0, 6.6), (13, 4.9, 3.3, 3.0, 0, 6.6), (14.5, 4.6, 3.0, 2.8, 0, 6.6)], AMBER, .75, 12, 3.2)
    p.turn(Matrix.Rotation(math.pi / 2, 4, 'Z'))
    for x in range(-11, 12, 5):
        for s in (-1, 1):
            p.box(x, s * 4.95, 7.0, 2.2, .3, 1.5, LIT if (x + s) % 3 else GLASS, 0.0 if (x + s) % 3 else .5)
    p.box(0, 0, 10.1, 25, 5.4, .5, SNOW)
    p.box(12, -6.4, 2.4, 1.4, 3.6, .3, STEEL)
    fallen('n_cabin', 30, 10, 6, [AMBER, STEEL, SNOW], top=1.4, sticks=3)
    p = kind('n_mast', 9, 9, 82)
    lattice(p, 0, 0, -2, 62, 3.0, WHITE, .20, 5)
    for z in (12, 32, 52):
        lattice(p, 0, 0, z, z + 9, 3.1, CRIMSON, .24, 4.5)
    bar(p, (0, 0, 62), (0, 0, 81), .30, WHITE)
    p.post(0, 0, 81, 82, .6, .6, (1.8, .25, .15), 0.0, 6)
    for z, a in ((44, 0), (50, 2.1), (56, 4.2)):
        dome(p, 2.4 * math.cos(a), 2.4 * math.sin(a), z, 1.7, SNOW, .75, 8, 3)
    p.box(5, 4, 1.2, 6, 5, 4.4, BARN)
    p.box(5, 4, 3.7, 6.4, 5.4, .6, SNOW)
    q = Part('ruin_n_mast')
    lattice(q, 0, 0, -2, 7, 3.0, SOOT, .20, 4)
    rubble(q, 3, 3, 12, 12, .8, [BARN, STEEL], 'nmast', 9, (.6, 2))
    p = kind('n_breaker', 22, 92, 26)                    # an icebreaker, frozen in at the quay
    hull = [(-46, .6, 5.6, 7), (-38, 7.2, 5.2, 7), (-26, 10.4, 5.0, 7), (24, 10.6, 5.0, 7), (38, 9.6, 5.4, 7), (45, 7.6, 5.8, 6)]
    p.loft([(y, w, u, d, 0, 2) for y, w, u, d in hull], (.78, .22, .12), .75, 12, 3.0)
    p.box(0, 2, 7.0, 17, 74, .5, mix(BARN, DARK, .4))
    p.box(0, -8, 12, 15, 24, 9.6, CREAM)
    p.box(0, -10, 18.6, 13, 13, 4.0, CREAM)
    p.box(0, -16.6, 19, 12.4, .4, 1.6, GLASS, .5)
    p.box(0, 3, 19, 6, 6, 9, (.78, .22, .12), .75, .9)
    p.box(0, 3, 23.8, 5.6, 5.6, .8, DARK)
    bar(p, (0, -10, 20), (0, -10, 31), .3, STEEL)
    p.post(0, 30, 7, 7.5, 7, 7, OLIVE, .75, 16)
    for s in (-1, 1):
        bar(p, (s * 5, 14, 7), (s * 8, 22, 15), .4, AMBER)
    q = Part('ruin_n_breaker')
    for y, w, col in ((-24, 9, (.78, .22, .12)), (20, 10, (.78, .22, .12))):
        chunk(q, 0, y, -2.6, w * 2, 36, 8, (.10 if y > 0 else -.14, .22, 0), mix(col, SOOT, .55))
    chunk(q, 2, -4, 1.6, 14, 16, 6, (.1, .3, .2), mix(CREAM, SOOT, .6))


# ---------------------------------------------------------------- the jungle

def plants(p, x, y, z, w, seed, n=4):
    """What grows on every ledge there."""
    r = Random(seed)
    for _ in range(n):
        dome(p, x + r.uniform(-.5, .5) * w, y, z, r.uniform(.6, 1.3), mix(LEAF, (.30, .52, .16), r.random()), .75, 6, 2, -.6)


def furnaces():
    p = kind('j_block', 40, 13, 29)
    body(p, 0, 0, 40, 13, -4, 27, STAIN, FLAT, mix(ROOF, LEAF, .25))
    for z in range(3, 26, 5):
        p.box(0, -7.2, z, 38, 1.6, .3, mix(STAIN, WHITE, .2))
        p.box(0, -7.9, z + .7, 38, .15, 1.1, SHEET)
        plants(p, 0, -8.0, z + 1.0, 34, 'jb%d' % z, 4)
    roof_things(p, 0, 0, 38, 11, 27, 51, 5)
    plants(p, 0, 0, 27.4, 34, 'jbr', 6)
    wreck('j_block', 40, 13, 29, STAIN)
    p = kind('j_flats', 20, 20, 44)
    body(p, 0, 0, 20, 20, -4, 42, mix(STAIN, UMBER, .35), FLAT, ROOF)
    for s in (-1, 1):
        for z in range(6, 41, 7):
            p.box(s * 10.6, 0, z, 1.4, 12, 1.1, SHEET)
            plants(p, s * 11.2, 0, z + .8, 2, 'jf%d%d' % (z, s), 2)
    roof_things(p, 0, 0, 18, 18, 42, 52, 4)
    wreck('j_flats', 20, 20, 44, mix(STAIN, UMBER, .35))
    p = kind('j_shack', 9, 8, 5.4)
    p.box(0, 0, 1.0, 8, 6.6, 6, mix(SHEET, TEAL, .35))
    p.solid([(-4.8, -4.2, 4.0), (4.8, -4.2, 4.0), (4.8, 4.2, 5.4), (-4.8, 4.2, 5.4), (-4.8, -4.2, 3.7), (4.8, -4.2, 3.7), (4.8, 4.2, 5.1), (-4.8, 4.2, 5.1)], [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [2, 6, 7, 3]], RUSTY, .75)
    p.box(-1.6, -3.4, 1.6, 1.6, .3, 3.0, SMOKE)
    p.box(1.8, -3.4, 2.0, 1.6, .3, 1.1, LIT, 0.0)
    fallen('j_shack', 9, 8, 4, [SHEET, RUSTY], top=1.0, sticks=1.5)
    p = kind('j_shacks', 27, 15, 7)
    for i, (x, y, w, ln, h, col) in enumerate(((-9.6, 2, 7.6, 9, 4.2, TEAL), (-1.8, -1.6, 7.4, 10, 5.4, SHEET), (6.4, 2.4, 8.4, 8.6, 3.8, mix(OCHRE, SHEET, .4)), (10, -4.4, 6.6, 5.6, 3.4, mix(CRIMSON, SHEET, .5)), (-9, -5.2, 6.6, 4.6, 3.2, SHEET))):
        p.box(x, y, h / 2 - 1, w, ln, h + 2, mix(col, SHEET, .4))
        chunk(p, x, y, h + .3, w + 1.4, ln + 1.4, .3, (.09 * (-1) ** i, .05, 0), (RUSTY, TIN, mix(RUSTY, TIN, .5))[i % 3])
        p.box(x, y - ln / 2 - .05, 1.5, 1.4, .3, 2.8, SMOKE)
    fallen('j_shacks', 27, 15, 5, [SHEET, RUSTY, TIN], top=1.4, sticks=2)
    p = kind('j_smelter', 74, 38, 30)                    # a hall as long as a street, open where the iron glows
    p.box(0, 0, 5, 74, 36, 22, mix(SHEET, RUSTY, .4))
    for s in (-1, 1):
        p.solid([(-37, s * 18, 16), (37, s * 18, 16), (37, s * 3, 24), (-37, s * 3, 24), (-37, s * 18, 15.6), (37, s * 18, 15.6), (37, s * 3, 23.6), (-37, s * 3, 23.6)], [[0, 1, 2, 3], [7, 6, 5, 4]] if s < 0 else [[3, 2, 1, 0], [4, 5, 6, 7]], RUSTY, .75)
        for x in range(-32, 33, 8):
            p.box(x, s * 18.1, 5, 5.4, .3, 7, HOT if x % 16 else SMOKE, 0.0 if x % 16 else .75)
    p.box(0, 0, 26, 74, 7, 5.4, SHEET)
    p.box(0, 0, 29, 75, 8, .6, DARK)
    for x in range(-34, 35, 6):
        p.box(x, -3.6, 26, 4.2, .2, 2.6, HOT, 0.0)
        p.box(x, 3.6, 26, 4.2, .2, 2.6, HOT, 0.0)
    fallen('j_smelter', 74, 38, 24, [SHEET, RUSTY, DARK], top=4.0, sticks=13)
    p = kind('j_furnace', 42, 40, 62)                    # the blast furnace: it is what the town is about
    p.box(0, 0, -1, 42, 40, 5, CONC)
    p.post(0, 0, 0, 14, 8.2, 9.4, RUSTY, .75, 18)
    p.post(0, 0, 14, 38, 9.4, 5.6, mix(RUSTY, DARK, .35), .75, 18)
    p.post(0, 0, 38, 44, 5.6, 4.2, DARK, .75, 16)
    for z in (13, 24, 34):
        p.post(0, 0, z, z + .6, 11.4 - z * .10, 11.4 - z * .10, OCHRE, .75, 18)
    p.post(0, 0, 3.2, 5.4, 9.2, 9.4, HOT, 0.0, 18)
    lattice(p, 0, 0, 0, 52, 17, STEEL, .34, 9)
    p.box(0, 0, 52.6, 19, 19, .8, DARK)
    p.post(0, 0, 53, 61, 2.6, 2.0, SHEET, .75, 10)
    for k in range(3):                                   # stoves that heat the wind
        x, y = 15.5, -13 + k * 12
        p.post(x, y, 0, 33, 4.2, 4.2, mix(TIN, RUSTY, .35), .75, 14)
        dome(p, x, y, 33, 4.2, TIN, .75, 14, 4)
        bar(p, (x, y, 24), (4, y * .4, 30), .9, RUSTY)
    for s in (-1, 1):                                    # the skip that climbs to the top
        bar(p, (-21, s * 2, 0), (-5, s * 2, 52), .6, STEEL)
    for k in range(9):
        q = k / 9
        p.box(-21 + 16 * q, 0, 52 * q, .4, 4.4, .4, STEEL)
    p.box(-14.4, 0, 22.4, 3.4, 3.4, 3.0, OCHRE)
    q = fallen('j_furnace', 42, 40, 30, [RUSTY, SHEET, DARK], top=5.0, sticks=16)
    q.post(0, 0, 0, 13, 9.4, 9.0, mix(RUSTY, SOOT, .5), .75, 18)
    p = kind('j_stack', 10, 10, 88)
    p.post(0, 0, -4, 84, 4.4, 2.4, BRICK, .75, 14)
    for z in (66, 74):
        p.post(0, 0, z, z + 4, 2.95 - (z - 66) * .02, 2.85 - (z - 66) * .02, WHITE, .75, 14)
    p.post(0, 0, 84, 85.4, 2.9, 2.9, DARK, .75, 14)
    p.post(0, 0, 85.4, 85.7, 1.9, 1.9, (1.5, .5, .12), 0.0, 12)
    q = fallen('j_stack', 12, 12, 20, [BRICK, mix(BRICK, SOOT, .5)], top=3)
    q.post(0, 0, -4, 9, 4.4, 4.2, mix(BRICK, SOOT, .4), .75, 14)
    p = kind('j_belt', 66, 6, 24)                        # a conveyor on its trestle
    for k in range(6):
        x = -28 + k * 11.2
        z = 3 + k * 3.4
        for s in (-1, 1):
            bar(p, (x, s * 2.6, -1), (x, s * 1.4, z), .28, STEEL)
    p.solid([(-33, -2.2, 1), (33, -2.2, 21), (33, 2.2, 21), (-33, 2.2, 1), (-33, -2.2, 4.4), (33, -2.2, 24.4), (33, 2.2, 24.4), (-33, 2.2, 4.4)], [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]], SHEET, .75)
    p.box(33, 0, 12, 6, 7, 26, RUSTY)
    fallen('j_belt', 66, 6, 6, [SHEET, STEEL], top=1.0, sticks=6)
    p = kind('j_heap', 34, 24, 11)                       # iron ore
    mound(p, 0, 0, 34, 24, 11, REDEARTH, 'ore', 7)
    q = Part('ruin_j_heap')
    mound(q, 0, 0, 36, 26, 5, mix(REDEARTH, SOOT, .4), 'ore2', 6)


# ---------------------------------------------------------------- what the enemy built out there (bases.gd: targets)

def strongholds():
    p = Part('silo')                                     # a rocket in the ground, the lid drawn back
    p.post(0, 0, -6, 1.0, 11, 10.4, CONC, .75, 22)
    p.post(0, 0, 1.0, 1.7, 8.6, 8.6, STEEL, .75, 22)
    p.post(0, 0, 1.68, 1.74, 6.4, 6.4, SMOKE, .75, 22)
    chunk(p, 0, 12.5, 1.9, 15, 15, 1.6, (0, 0, 0), mix(CONC, STEEL, .4))
    for s in (-1, 1):
        p.box(s * 5, 6, 1.4, .7, 27, .7, DARK)
        p.box(s * 9.6, -7, 2.2, 2.6, 4, 3.4, OLIVE)
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.box(9.6 * math.cos(a), 9.6 * math.sin(a), 2.0, .7, .7, .8, (1.8, .4, .1), 0.0)
    p = Part('ruin_silo')
    p.post(0, 0, -6, .8, 11, 10.4, mix(CONC, SOOT, .5), .75, 20)
    p.post(0, 0, .8, 1.0, 8.0, 8.0, (.03, .03, .035), .75, 18)
    rubble(p, 0, 0, 30, 30, 1.6, [CONC, STEEL], 'silo', 22, (1, 3.4))
    girders(p, 0, 0, 14, 14, 6, 'silo', 8)
    p = Part('silo_rocket')                              # stands with its nose out of the ground
    p.post(0, 0, -20, 6, 2.5, 2.5, WHITE, .75, 14)
    p.post(0, 0, 6, 12, 2.5, .3, CRIMSON, .75, 14)
    p.post(0, 0, 2.4, 3.6, 2.56, 2.56, DARK, .75, 14)
    p.post(0, 0, -22, -20, 1.6, 2.2, SMOKE, .75, 12)
    # ---- the dam: it bends against the water. x along its crest, -y down the valley, z = 0 the valley's floor
    p = Part('dam')
    dam_wall(p, 26, None)
    for k in (-3, -2, 2, 3):                             # power houses at its foot
        p.box(k * 13, -26, 5, 11, 13, 14, PALE)
        p.box(k * 13, -32.6, 6, 7, .3, 4, LIT, 0.0)
        p.box(k * 13, -26, 12.3, 12, 14, .7, DARK)
    for k in (-1, 1):                                    # water that is let out
        p.box(k * 9, -24, 9, 6, 16, 5, CONC)
        chunk(p, k * 9, -36, 4.4, 4.4, 14, 3.2, (.55, 0, 0), (.86, .93, .96))
    p = Part('ruin_dam')
    dam_wall(p, 26, (7, 18))
    rubble(p, 0, -34, 90, 60, 5, [CONC, PALE], 'dam', 60, (3, 11))
    girders(p, 0, -20, 70, 30, 14, 'dam', 12)


def dam_wall(p, n, gap):
    """An arch of n pieces, 232 m along its crest and 86 m tall. gap: these pieces are gone, broken away towards the edges."""
    r = Random('wall')
    big, half = 190.0, 128.0
    top = 86.0
    at = lambda k: -half + 2 * half * k / n
    bend = lambda x: -(math.sqrt(big * big - x * x) - big) * 1.0
    for k in range(n):
        x0, x1 = at(k), at(k + 1)
        h = top
        if gap and gap[0] <= k < gap[1]:
            mid = (gap[0] + gap[1] - 1) / 2
            h = 8 + 58 * (abs(k - mid) / ((gap[1] - gap[0]) / 2)) ** 1.6 + r.uniform(-4, 5)
        pts = []
        for x in (x0, x1):
            b = -bend(x)                                 # the arch leans up the valley (+y) in its middle
            up = 13 + b
            foot, crest = 25 * (.35 + .65 * h / top), 7.0
            pts += [(x, up, -16), (x, up, h), (x, up - crest - (top - h) * .20, h), (x, up - foot - 7, -16)]
        shade = mix(CONC, PALE, .25 + .35 * (k % 2)) if not gap else mix(mix(CONC, PALE, .3), SOOT, .25 + .2 * r.random())
        p.solid(pts, [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], shade, .75)
        if not gap or not gap[0] - 1 <= k < gap[1] + 1:
            x, b = (x0 + x1) / 2, -bend((x0 + x1) / 2)
            for s in (12.6, 6.6):
                p.box(x, b + s, top + .7, x1 - x0, .5, 1.4, PALE)
            p.box(x, b + 9.6, top + .1, x1 - x0, 5.4, .2, TAR)
            if k % 4 == 1:
                p.box(x, b + 9.6, top + 4, 6.4, 6.4, 8, PALE)
                p.box(x, b + 9.6, top + 8.5, 7.6, 7.6, 1.0, SLATE)
                p.box(x, b + 6.2, top + 4.6, 3, .3, 2.4, LIT, 0.0)
    if not gap:
        for z in (24, 46, 66):                           # walkways across its face
            for k in range(2, n - 2):
                x = (at(k) + at(k + 1)) / 2
                y = -bend(x) + 13 - 7 - (top - z) * (25.0 / (top + 16))
                if abs(x) < 40 + z:
                    p.box(x, y - 1.0, z, at(1) - at(0), 1.8, .4, STEEL)


# ---------------------------------------------------------------- their grounds

def grounds():
    y = Yard('refinery')
    tar, sand = (.36, .33, .30), (.72, .58, .40)
    y.pad(-236, -226, 236, 226, sand, .42)
    y.fence(-236, -226, 236, 226, (('n', 0), ('w', 0)))
    y.road(0, -236, 0, 226, 10, tar)
    y.road(-236, 0, 236, 0, 10, tar)
    y.road(-150, -200, 150, -200, 8, tar)
    y.road(-200, 120, 200, 120, 8, tar)
    for e, s in ((-150, -140), (-96, -140), (-150, -86), (-96, -86), (110, 60), (164, 60), (110, 176), (164, 176)):
        y.ring(e, s, 21, (.30, .24, .20), .56)
        y.ring(e, s, 18, (.42, .36, .30), .62)
    for s in (-52, -48, -44):
        y.pipe(-120, s, 150, s, .5, 2.2, (OCHRE, TIN, RUSTY)[s % 3])
    y.pipe(60, -44, 60, 190, .6, 2.0, TIN)
    y.pipe(-60, -44, -60, 200, .6, 2.0, RUSTY)
    for e in (-200, -100, 100, 200):
        y.lamp(e, -8)
        y.lamp(e, 112)
    y.crates(-30, 190, 9)
    y.truck(-180, 14, 1.57, SAND)
    y.truck(-160, 14, 1.57, SAND)
    # the pier where the ships load
    for k in range(12):
        y.p.box(0, -(232 + k * 18), -1.4, 9, 18.2, 2.6, CONC)
        for e in (-3.6, 3.6):
            y.p.box(e, -(232 + k * 18), -9, 1.2, 1.2, 14, CONC)
        bar(y.p, (-3, -(223 + k * 18), 1.1), (-3, -(241 + k * 18), 1.1), .45, OCHRE)
    y.p.box(0, -440, -1.4, 74, 18, 2.8, CONC)
    y = Yard('fjord')                                    # the quay under the cliff. Its middle is the waterline, the water lies east
    y.pad(-216, -226, 30, 226, (.62, .66, .72), .5)
    y.pad(18, -226, 32, 226, CONC, 1.2)
    y.road(-24, -210, -24, 214, 9)
    y.road(-150, -60, -24, -60, 8)
    y.road(-150, 120, -24, 120, 8)
    y.fence(-216, -226, 14, 226, (('n', -24), ('s', -24)))
    y.boxes(-80, 150, 4, 6)
    y.boxes(-80, 20, 3, 4)
    for s in range(-200, 221, 60):
        y.lamp(-12, s)
        y.p.box(29, -s, 1.6, 1.0, 1.0, 1.0, AMBER)
    for e, s in ((-120, -150), (-60, -150), (-170, 60), (-120, 190)):
        y.crates(e, s, 7)
    for e, s, w in ((-190, 160, 26), (-190, -190, 24), (-100, 90, 18)):       # snow, pushed aside
        mound(y.p, e, -s, w, w * .7, 4.2, SNOW, e, 5)
    y = Yard('silos')
    y.pad(-246, -206, 246, 206, (.72, .76, .82), .42)
    y.fence(-246, -206, 246, 206, (('s', 0),))
    y.road(0, 206, 0, -150, 10)
    y.road(-180, -20, 180, -20, 9)
    y.road(-180, 110, 180, 110, 9)
    for e in (-150, -50, 50, 150):
        y.ring(e, -96, 22, CONC, .6)
        y.road(e, -96, e, -20, 7, TAR, .74, False)
    for e in (-100, 100):
        y.ring(e, 46, 22, CONC, .6)
        y.road(e, 46, e, 110, 7, TAR, .74, False)
    y.lamps(-200, -30, 200, -30, 8)
    y.truck(20, 80, .3, WHITE)
    y.truck(-26, 92, 1.4, WHITE)
    for e, s, w in ((-220, -170, 30), (210, 180, 34), (190, -180, 26), (-200, 170, 28)):
        mound(y.p, e, -s, w, w * .7, 4.6, SNOW, e, 5)
    y = Yard('domes')
    y.pad(-150, -150, 150, 150, (.72, .76, .82), .42)
    y.fence(-150, -150, 150, 150, (('s', 0),))
    y.road(0, 150, 0, -100, 8)
    for e, s in ((-70, -60), (70, -60), (0, -110)):
        y.ring(e, s, 24, CONC, .6)
    y.lamps(-120, 40, 120, 40, 5)
    y.truck(24, 70, 1.2, WHITE)
    y = Yard('gorge')                                    # the road to the foot of the dam
    for k in range(6):
        y.pad(34, 40 + k * 26, 44, 67 + k * 26, (.42, .33, .24), .8 + .2 * (k % 2))
    y.pad(-46, 34, -30, 90, CONC, .9)


class Town:
    """A town's ground, cut into tiles, and the list of what stands on it."""

    def __init__(self, name, half, tiles, ns, ew, river=None):
        self.name, self.half, self.n, self.ns, self.ew, self.river = name, half, tiles, ns, ew, river
        self.tiles, self.plots, self.r = {}, [], Random(name)

    def at(self, e, s):
        k = tuple(min(max(int((q + h) // (2 * h / n)), 0), n - 1) for q, h, n in zip((e, s), self.half, self.n))
        if k not in self.tiles:
            self.tiles[k] = Part('yard_%s_%d%d' % (self.name, *k))
        return self.tiles[k]

    def quad(self, e0, s0, e1, s1, top, col):
        p = self.at((e0 + e1) / 2, (s0 + s1) / 2)
        p.face([p.bm.verts.new(q) for q in ((e0, -s1, top), (e1, -s1, top), (e1, -s0, top), (e0, -s0, top))], col, .75)

    def carpet(self, top, cols, step=60, skip=None):
        """The whole ground, in patches of slightly different colour."""
        e, s = self.half
        for i in range(int(2 * e / step)):
            for j in range(int(2 * s / step)):
                a, b = -e + i * step, -s + j * step
                if skip and skip(a + step / 2, b + step / 2):
                    continue
                if (a < -e + step or a > e - 2 * step or b < -s + step or b > s - 2 * step) and self.r.random() < .45:      # no ruled edge
                    continue
                self.quad(a, b, min(a + step, e), min(b + step, s), top, mix(*cols, self.r.random()))

    def roads(self, wide, col, top=.52, breaks=None):
        for e in self.ns:
            for s in range(int(self.ew[0]), int(self.ew[-1]), 40):
                if not (breaks and breaks(e, s + 20)):
                    self.quad(e - wide / 2, s, e + wide / 2, min(s + 40, self.ew[-1]), top, mix(col, SMOKE, .10 * self.r.random()))
        for s in self.ew:
            for e in range(int(self.ns[0]), int(self.ns[-1]), 40):
                if not (breaks and breaks(e + 20, s)):
                    self.quad(e, s - wide / 2, min(e + 40, self.ns[-1]), s + wide / 2, top + .03, mix(col, SMOKE, .10 * self.r.random()))

    def put(self, what, e, s, turn=0):
        self.plots.append([what, round(e, 1), round(s, 1), turn])

    def blocks(self):
        for i in range(len(self.ns) - 1):
            for j in range(len(self.ew) - 1):
                yield i, j, self.ns[i], self.ew[j], self.ns[i + 1], self.ew[j + 1]

    def finish(self):
        hw = lambda k, t: KINDS[k][1 if t % 2 else 0]
        hl = lambda k, t: KINDS[k][0 if t % 2 else 1]
        out, taken = [], []
        for q in self.plots:
            a, b = hw(q[0], q[3]), hl(q[0], q[3])
            if abs(q[1]) + a > self.half[0] + 30 or abs(q[2]) + b > self.half[1] + 90 or any(abs(q[1] - c[0]) < a + c[2] - .3 and abs(q[2] - c[1]) < b + c[3] - .3 for c in taken):
                continue
            taken.append((q[1], q[2], a, b))
            out.append(q)
        with open(os.path.join(DATA, self.name + '.json'), 'w') as f:
            json.dump({'plots': out, 'ns': self.ns, 'ew': self.ew, 'river': self.river or [], 'tiles': list(self.n), 'half': list(self.half)}, f)
        print(self.name, len(out), 'buildings, left out', len(self.plots) - len(out))


def palm(p, x, y, r):
    h = r.uniform(6, 9.5)
    dx, dy = r.uniform(-1.2, 1.2), r.uniform(-1.2, 1.2)
    bar(p, (x, y, 0), (x + dx, y + dy, h), .24, (.42, .32, .20))
    for k in range(7):
        a = k * .9 + r.random()
        q = (x + dx + 3.0 * math.cos(a), y + dy + 3.0 * math.sin(a), h - .9 - .5 * (k % 2))
        chunk(p, (x + dx + q[0]) / 2, (y + dy + q[1]) / 2, (h + .5 + q[2]) / 2, 3.3, .7, .12, (0, .34, a), mix((.20, .40, .12), (.36, .52, .18), r.random()))


def safran():
    t = Town('safran', (450, 380), (3, 3), [-420, -310, -200, -90, 20, 130, 240, 350, 430], [-350, -255, -160, -65, 30, 125, 220, 315])
    r = t.r
    t.carpet(.40, ((.74, .59, .41), (.82, .67, .47)))
    t.roads(9, (.62, .49, .34))
    for i, j, e0, s0, e1, s1 in t.blocks():
        e, s = (e0 + e1) / 2, (s0 + s1) / 2
        if (i, j) == (3, 2):                             # the palace, on two blocks
            t.put('d_palace', e0 + 58, s, 0)
            continue
        if (i, j) == (4, 2):
            t.put('d_light', e + 30, s - 20)
            t.put('d_home', e + 34, s + 18, 1)
            continue
        if (i, j) in ((3, 3), (4, 3)):                   # the bazaar, and the square before the palace
            t.put('d_souk', e, s0 + 20, 0)
            t.put('d_souk', e, s1 - 20, 0)
            for k in range(7):
                palm(t.at(e, s), e - 36 + k * 12, -s + r.uniform(-4, 4), r)
            continue
        if i == 7 and j >= 4:                            # tanks by the road to the refinery
            t.put('r_tank', e, s0 + 24)
            t.put('c_tank', e - 22, s1 - 20)
            t.put('c_tank', e + 10, s1 - 20)
            continue
        if (i + 2 * j) % 11 == 4:
            t.put('c_water', e + 30, s - 20)
            t.put('c_gas', e - 24, s + 24, 0)
            t.put('d_row', e - 24, s - 22, 0)
            continue
        old = 1 <= i <= 5 and 1 <= j <= 5                # the old town stands wall to wall, the rest has room
        if old:                                          # lanes one can hardly walk through
            y = s0 + 7
            while y < s1 - 16:
                deep, x = 0.0, e0 + 7 + r.uniform(0, 3)
                while x < e1 - 15:
                    k = r.choice(('d_row', 'd_house', 'd_home', 'd_house', 'd_row', 'd_wind', 'd_home'))
                    turned = 1 if k in ('d_house', 'd_home') and r.random() < .4 else r.choice((0, 2))
                    w, hl = KINDS[k][1 if turned == 1 else 0], KINDS[k][0 if turned == 1 else 1]
                    if x + 2 * w > e1 - 6 or y + 2 * hl > s1 - 5:
                        k, turned, w, hl = 'd_house', 0, *KINDS['d_house'][:2]
                        if x + 2 * w > e1 - 6 or y + 2 * hl > s1 - 5:
                            break
                    if r.random() < .955:
                        t.put(k, x + w, y + hl + r.uniform(0, 1.4), turned)
                    else:
                        palm(t.at(x, y), x + w, -(y + hl), r)
                    deep = max(deep, 2 * hl)
                    x += 2 * w + r.uniform(.6, 2.6)
                y += (deep or 13) + r.uniform(2.6, 5.0)
            continue
        x = e0 + 12
        while x < e1 - 14:                               # two rows, back to back
            k = r.choice(('d_row', 'd_house', 'd_home', 'd_wind', 'd_house') if old else ('d_house', 'd_home', 'd_house', 'd_row'))
            w = KINDS[k][0]
            if x + 2 * w > e1 - 6:
                k, w = 'd_house', KINDS['d_house'][0]
                if x + 2 * w > e1 - 6:
                    break
            for side in (0, 1):
                if r.random() < (.95 if old else .74):
                    q = k if side else r.choice((k, 'd_house', 'd_home') if w > 7 else (k,))
                    hl = KINDS[q][1]
                    t.put(q, x + w, s0 + 7 + hl if side else s1 - 7 - hl, 2 if side else 0)
                elif r.random() < .6:
                    palm(t.at(x, s), x + w, -(s0 + 16 if side else s1 - 16), r)
            x += 2 * w + r.uniform(1.0, 2.4 if old else 9)
        if old and r.random() < .7:
            t.put(r.choice(('d_house', 'd_wind')), e + r.uniform(-30, 30), s, r.choice((0, 1, 2, 3)))
    west, east, north, south = t.ns[1] - 10, t.ns[6] + 10, t.ew[1] - 10, t.ew[6] + 10
    gates = [(t.ns[4], north), (t.ns[4], south), (west, t.ew[3]), (east, t.ew[3])]
    for a, b, fixed, turned in ((west, east, north, 0), (west, east, south, 0), (north, south, west, 1), (north, south, east, 1)):
        q = a + 22
        while q < b - 10:
            e, s = (q, fixed) if not turned else (fixed, q)
            if not any(math.hypot(e - g[0], s - g[1]) < 34 for g in gates):
                t.put('d_wall', e, s, turned)
            q += 44.4
    for e, s in gates:
        t.put('d_gate', e, s, 0 if s in (north, south) else 1)
    for e in range(-430, 431, 24):                       # along the shore road
        palm(t.at(e, 350), e + r.uniform(-3, 3), -350 + r.uniform(-4, 4), r)
    t.finish()


def koldvik():
    t = Town('koldvik', (380, 310), (3, 3), [-360, -260, -160, -60, 40, 140, 240, 350], [-290, -200, -110, -20, 70, 160, 250])
    r = t.r
    t.carpet(.40, ((.84, .89, .97), (.93, .96, 1.0)))
    t.roads(11, (.47, .49, .54))
    for i, j, e0, s0, e1, s1 in t.blocks():
        e, s = (e0 + e1) / 2, (s0 + s1) / 2
        if (i, j) == (1, 1):
            t.put('n_plant', e, s, 0)
            continue
        if (i, j) == (3, 2):
            t.put('c_church', e - 10, s, 1)
            t.put('n_house2', e + 34, s - 20, 1)
            t.put('n_house', e + 34, s + 18, 1)
            continue
        if (i, j) == (5, 1):
            t.put('n_mast', e, s)
            t.put('n_cabin', e - 24, s + 28, 0)
            t.put('n_cabin', e + 24, s - 26, 0)
            continue
        if j == 5:                                       # the harbour: halls, tanks, cranes
            if i % 3 == 0:
                t.put('n_hall', e, s - 12, 0)
                t.put('c_tank', e - 34, s + 24)
                t.put('c_tank', e - 22, s + 24)
            elif i % 3 == 1:
                t.put('c_store', e - 14, s - 14, 0)
                t.put('c_crane', e + 30, s + 14, r.choice((0, 1, 2, 3)))
            else:
                t.put('n_hall', e, s - 12, 2)
                t.put('c_drums', e + 30, s + 22)
                t.put('c_drums', e + 18, s + 22)
            continue
        if j == 4 or (i in (2, 4) and j in (1, 3)):      # flats
            t.put('n_row', e, s0 + 16, 2)
            t.put('n_row', e - 12 if i % 2 else e, s1 - 16, 0) if (i + j) % 2 else t.put('n_block', e, s1 - 20, 0)
            continue
        for a in range(5):                               # houses in every colour
            for b in range(3):
                if r.random() < .86:
                    t.put(r.choice(('n_house', 'n_house', 'n_house2', 'n_house3')), e0 + 14 + a * 18 + r.uniform(-1.5, 1.5), s0 + 16 + b * 29, r.choice((0, 0, 2, 1)))
                elif r.random() < .6:
                    q = t.at(e, s)
                    x, y0 = e0 + 14 + a * 18, -(s0 + 16 + b * 29)
                    q.post(x, y0, 0, 2, .4, .4, PINE, .75, 5)
                    q.post(x, y0, 1.6, 9.5, 2.9, .1, (.10, .24, .20), .75, 7)
                    q.post(x, y0, 5.6, 10, 1.6, .1, SNOW, .75, 7)
    t.put('n_breaker', 120, 366, 1)
    for k in range(26):
        mound(t.at(0, 0), r.uniform(-350, 350), r.uniform(-280, 280), r.uniform(8, 15), r.uniform(6, 10), r.uniform(1.4, 2.6), SNOW, k, 4)
    t.finish()


def mokara():
    river = (-134, -66)
    t = Town('mokara', (500, 410), (4, 3), [-480, -370, -260, -160, -40, 80, 200, 320, 440], [-390, -290, -190, -90, 10, 110, 210, 310, 395], [*river, 'ns'])
    r = t.r
    wet = lambda e, s: river[0] - 20 < e < river[1] + 20
    t.carpet(.40, ((.40, .30, .21), (.50, .42, .33)), 50, lambda e, s: river[0] - 25 < e < river[1] + 25)
    for a, b in ((river[0] - 16, river[0]), (river[1], river[1] + 16)):
        for s in range(-410, 410, 41):
            t.quad(a, s, b, s + 41, .40, (.40, .30, .21))
    t.roads(11, (.33, .30, .28), .52, wet)
    for e, _ in ((river[0], 1), (river[1], -1)):
        for s in range(-410, 410, 82):
            t.at(e, s).box(e, -(s + 41), -6, 2.4, 82, 15, CONC)
    for i, j, e0, s0, e1, s1 in t.blocks():
        e, s = (e0 + e1) / 2, (s0 + s1) / 2
        if i == 3:                                       # the river's own column
            continue
        if i >= 4 and 1 <= j <= 6:                       # the works, on the east bank
            what = (i * 3 + j * 2) % 6
            if (i, j) in ((5, 2), (6, 4)):
                t.put('j_furnace', e - 24, s, 0)
                t.put('j_stack', e + 28, s - 24)
                t.put('j_stack', e + 28, s + 22)
            elif what in (0, 3):
                t.put('j_smelter', e, s - 18, 0)
                t.put('j_stack', e - 40, s + 28)
                t.put('c_store', e + 20, s + 30, 0)
            elif what == 1:
                t.put('j_belt', e, s - 28, 0)
                t.put('j_heap', e - 26, s + 6)
                t.put('j_heap', e + 22, s + 6)
                t.put('c_silos', e, s + 34, 0)
            elif what == 2:
                t.put('c_factory', e - 20, s - 20, 2)
                t.put('c_tank', e + 26, s - 30)
                t.put('c_tank', e + 26, s - 14)
                t.put('c_store', e, s + 26, 0)
            elif what == 4:
                t.put('c_holder', e - 26, s - 16)
                t.put('c_silos', e + 24, s - 28, 0)
                t.put('j_smelter', e, s + 22, 0) if (i + j) % 2 else t.put('c_store', e + 14, s + 26, 0)
            else:
                t.put('c_store', e - 24, s - 24, 2)
                t.put('c_store', e + 24, s - 24, 2)
                t.put('j_shacks', e - 26, s + 24, 0)
                t.put('c_crane', e + 24, s + 22, r.choice((0, 1, 2, 3)))
        elif i <= 2 and 2 <= j <= 5:                     # where the workers live
            t.put('j_block', e, s0 + 15, 2)
            if (i + j) % 2:
                t.put('j_block', e, s1 - 15, 0)
            else:
                t.put('j_flats', e - 28, s1 - 19, 0)
                t.put('j_flats', e + 24, s1 - 19, 0)
            if r.random() < .5:
                t.put('c_shops', e, s, 0)
        else:                                            # huts, everywhere else
            for b in range(3):
                x = e0 + 12
                while x < e1 - 14:
                    k = r.choice(('j_shack', 'j_shacks', 'j_shack'))
                    w = KINDS[k][0]
                    if x + 2 * w > e1 - 8:
                        break
                    if r.random() < .84:
                        t.put(k, x + w, s0 + 17 + b * 32, r.choice((0, 2)))
                    elif r.random() < .7:
                        dome(t.at(x, s), x + w, -(s0 + 17 + b * 32), 5, r.uniform(3, 5), LEAF, .75, 7, 3, -.7)
                    x += 2 * w + r.uniform(2, 7)
    for s in (-290, -90, 110, 310):                      # bridges, where the streets meet the river
        t.put('c_bridge', (river[0] + river[1]) / 2, s, 1)
    t.finish()


def planes():
    """Three transports in a row on a strip, people and boxes between them. (models.py calls this once it has made the ferry.)"""
    p = kind('j_planes', 58, 186, 14)
    for k in range(3):
        q = Part('_')
        me = bpy.data.meshes.new('f')
        PARTS['ferry'].bm.to_mesh(me)
        q.bm.from_mesh(me)
        q.turn(Matrix.Translation((0, 62 - k * 62, 6.4)) @ Matrix.Scale(1.45, 4))
        merge(p, q)
        for x in (-3.4, 3.4):
            p.box(x, 62 - k * 62, 1.4, 1.0, 2.4, 3.4, SMOKE)
        r = Random('load%d' % k)
        for _ in range(16):
            x, y0 = r.uniform(8, 24) * r.choice((-1, 1)), 40 - k * 62 + r.uniform(-12, 10)
            p.box(x, y0, 1.1, .6, .5, 1.8, r.choice((CRIMSON, OCHRE, WHITE, TEAL, OLIVE)))
        for _ in range(5):
            x, y0, z = r.uniform(10, 24) * r.choice((-1, 1)), 42 - k * 62 + r.uniform(-10, 8), r.uniform(1.2, 2.6)
            chunk(p, x, y0, .4 + z / 2, z, z * 1.3, z, (0, 0, r.random()), r.choice((OCHRE, OLIVE, PINE)))
    q = fallen('j_planes', 40, 170, 8, [WHITE, STEEL, DARK], top=1.4, sticks=5)
    for k in range(3):
        chunk(q, 6 - k * 5, 62 - k * 62, 2.2, 6, 30, 5, (.08, .2, .3 * (k - 1)), mix(WHITE, SOOT, .6))
        chunk(q, -8 + k * 6, 56 - k * 62, 1.4, 34, 6, .8, (.05, .10, .2), mix(WHITE, SOOT, .7))


def make_all():
    for f in (clay, oil, timber, furnaces, strongholds, grounds, safran, koldvik, mokara):
        f()
    sizes()


def sizes():
    """The city's file knows how big every kind is: now these too."""
    with open(city.OUT) as f:
        d = json.load(f)
    d['kinds'] = KINDS
    with open(city.OUT, 'w') as f:
        json.dump(d, f)
