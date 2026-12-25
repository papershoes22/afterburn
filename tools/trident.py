"""TRIDENT HEAVY: three boosters side by side, what they carry, and the platforms in the sea they start from and land on.
Written to a file of their own (game/data/trident.bin.gz), so that they can change without touching everybody else's models:
blender -b --factory-startup -P tools/models.py -- trident"""
import math

from buildings import dome, lattice
from mathutils import Matrix
from shapes import AMBER, COAL, CRIMSON, OCHRE, ORANGE, SLATE, SMOKE, STEEL, WHITE, Part, bar, merge

PALE, SOOTY, GOLD, SUNNY = (.80, .82, .86), (.42, .43, .46), (.90, .66, .22), (.10, .16, .36)
CONC, TAR = (.55, .56, .57), (.24, .25, .28)
R = 2.3                             # half as wide as a booster is
BOTTOM, TOP = -25.0, 20.0           # the middle of a booster is its zero; its nose points forward


def engines(p, x, z):
    """Nine of them: eight in a ring and one in the middle."""
    p.loft([(BOTTOM + 1.6, R, R, R, x, z), (BOTTOM, R + .12, R + .12, R + .12, x, z)], COAL, .75, 16)
    for i in range(9):
        a = i * math.pi / 4
        r = 0 if i == 8 else 1.55
        p.tube(x + r * math.cos(a), z + r * math.sin(a), BOTTOM - 1.1, BOTTOM + .1, .56, .34, STEEL, .75, 8)


def tank(p, x, z, top=TOP, used=False):
    low, mid = (SOOTY, PALE) if used else (WHITE, WHITE)
    p.loft([(BOTTOM + 1.6, R, R, R, x, z), (-13, R, R, R, x, z), (-12.2, R, R, R, x, z), (2, R, R, R, x, z), (11, R, R, R, x, z), (12.4, R, R, R, x, z), (top, R, R, R, x, z)],
           WHITE, .75, 16, cols=[low, COAL, low if used else WHITE, mid, ORANGE, WHITE])
    for s in (-1, 1):                                   # cable ducts
        p.box(x + s * .4, -2, z + R, .26, 38, .22, SLATE)


def fins(p, x, z, out):
    """Four grids that steer it on the way down: folded up against the body, or out."""
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        q = Part('_')
        if out:
            for k in range(4):
                q.box(.35 + k * .75, 0, 0, .12, .5, 2.2, SLATE)
            for k in (-1, 0, 1):
                q.box(1.5, 0, k * 1.0, 2.5, .5, .12, SLATE)
        else:
            q.box(.15, -1.1, 0, .3, 2.6, 2.0, SLATE)
        q.turn(Matrix.Translation((x + R * c, 17.2, z + R * s)) @ Matrix.Rotation(-a, 4, 'Y'))
        merge(p, q)


def nose(p, x, z):
    p.loft([(TOP, R, R, R, x, z), (21.5, 2.15, 2.15, 2.15, x, z), (23.2, 1.6, 1.6, 1.6, x, z), (24.5, .8, .8, .8, x, z), (25, .1, .1, .1, x, z)], WHITE, .75, 16, cols=[SLATE, WHITE, WHITE, WHITE])


def side(p, x, z, used=False):
    tank(p, x, z, TOP, used)
    engines(p, x, z)
    nose(p, x, z)
    fins(p, x, z, used)


def core(p):
    tank(p, 0, 0)
    engines(p, 0, 0)
    fins(p, 0, 0, False)
    p.loft([(TOP, R, R, R), (25, R, R, R)], COAL, .75, 16)                                          # between the stages
    p.loft([(25, R, R, R), (33.5, R, R, R), (35, 3.1, 3.1, 3.1), (36, 3.1, 3.1, 3.1), (43, 3.1, 3.1, 3.1), (46, 2.5, 2.5, 2.5), (48.2, 1.4, 1.4, 1.4), (49.2, .1, .1, .1)],
           WHITE, .75, 16, cols=[WHITE, WHITE, ORANGE, WHITE, WHITE, WHITE, WHITE])
    for s in (-1, 1):                                   # the seam it opens along
        p.box(0, 40, s * 3.1, .14, 9, .12, SLATE)


def struts(p):
    for s in (-1, 1):
        for y in (-21, 16.5):
            for z in (-1, 1):
                bar(p, (s * 1.6, y, z), (s * 3.4, y, z), .22, COAL)


def rockets():
    p = Part('trident')                                 # the whole thing, for the hangar
    core(p)
    side(p, -5.0, 0)
    side(p, 5.0, 0)
    struts(p)
    p = Part('trident_core')
    core(p)
    side(Part('trident_side'), 0, 0)
    side(Part('trident_back'), 0, 0, True)              # ... as it comes home: sooty, its grids out
    p = Part('trident_leg')                             # folded: it lies along the body; its hinge is its zero
    p.slab([(-1.1, 0, .25, .5), (1.1, 0, .25, .5), (.5, 13.4, .25, .3), (-.5, 13.4, .25, .3)], COAL, .75)
    p.box(0, 13.6, .3, 2.0, 1.0, .7, SLATE)
    p = Part('trident_top')                             # the second stage alone, with what it carries
    p.loft([(-9, R, R, R), (-1, R, R, R), (0, 1.5, 1.5, 1.5)], WHITE, .75, 16, cols=[WHITE, SLATE])
    p.loft([(-9.1, R, R, R), (-9.3, 1.2, 1.2, 1.2)], COAL, .75, 16)
    p.tube(0, 0, -13, -9.3, 1.6, .5, STEEL, .75, 14)
    p.box(0, 3.2, 0, 2.6, 5.6, 2.6, GOLD)
    p.box(0, 3.2, 0, 2.7, .3, 2.7, SLATE)
    p.post(0, 7.2, -.1, .1, .3, .3, WHITE, .75, 8)
    p.loft([(6, .3, .3, .3), (6.6, .3, .3, .3), (7.4, 1.5, 1.5, 1.5)], WHITE, .75, 14)
    p = Part('trident_shell')                           # half of what covered it
    pts, fs = [], []
    ring = ((-1.6, R), (0, 3.1), (8, 3.1), (11, 2.5), (13.2, 1.4), (14.2, .1))
    for y, r in ring:
        for i in range(9):
            a = math.pi * i / 8 - math.pi / 2
            for q in (r, max(r - .18, .02)):
                pts.append((q * math.cos(a), y, q * math.sin(a)))
    for k in range(len(ring) - 1):
        for i in range(8):
            a, b = (k * 9 + i) * 2, ((k + 1) * 9 + i) * 2
            fs += [[a, a + 2, b + 2, b], [a + 1, b + 1, b + 3, a + 3]]
    for i in range(0, 9, 8):
        for k in range(len(ring) - 1):
            a, b = (k * 9 + i) * 2, ((k + 1) * 9 + i) * 2
            fs.append([a, b, b + 1, a + 1])
    p.solid(pts, fs, WHITE, .75)
    p = Part('trident_wing')                            # one wing of sun cells, from its hinge outwards
    p.box(6.4, 0, 0, 11.6, 2.6, .10, SUNNY)
    for k in range(5):
        p.box(1.0 + k * 2.7, 0, 0, .12, 2.7, .16, PALE)
    bar(p, (0, 0, 0), (1, 0, 0), .10, STEEL)


def legs(p, r, deck):
    for i in range(6):
        a = i * math.pi / 3 + .3
        x, y = r * .72 * math.cos(a), r * .72 * math.sin(a)
        p.post(x, y, -9, deck - 2, 2.4, 2.4, STEEL, .75, 10)
        p.post(x, y, -.6, 1.6, 2.6, 2.6, ORANGE, .75, 10)
        b = a + math.pi / 3
        bar(p, (x, y, 1.5), (r * .72 * math.cos(b), r * .72 * math.sin(b), deck - 2.5), .4, SLATE)


def deck(p, r, z, n=24):
    """Flat, but in rings, so that the light on it has corners enough."""
    p.post(0, 0, z - 2.4, z - .1, r - 1, r, SLATE, .75, n)
    p.post(0, 0, z - .1, z, r, r, CONC, .75, n)


def platforms():
    p = Part('trident_pad')                             # where a booster lands: a ring and a cross to aim at
    legs(p, 36, 14)
    deck(p, 36, 14)
    for r, col, up in ((29, WHITE, .22), (25.5, TAR, .44), (12, ORANGE, .66), (9, TAR, .88)):
        p.post(0, 0, 13.9, 14 + up, r, r, col, .75, 28)
    for a in (math.pi / 4, -math.pi / 4):
        q = Part('_')
        q.box(0, 0, 14.95, 12, 2.0, .3, WHITE)
        q.turn(Matrix.Rotation(a, 4, 'Z'))
        merge(p, q)
    for i in range(12):
        a = i * math.pi / 6
        p.box(34.4 * math.cos(a), 34.4 * math.sin(a), 14.5, 1.0, 1.0, 1.0, (1.6, .75, .2), 0.0)
    p = Part('trident_base')                            # where all three start: the hole for the fire, clamps, tanks
    legs(p, 58, 14)
    deck(p, 58, 14, 28)
    p.post(0, 0, 13.9, 14.3, 17, 17, SMOKE, .75, 20)
    p.box(0, -30, 14.2, 15, 46, .6, SMOKE)
    for x in (-5, 0, 5):
        for s in (-1, 1):
            p.box(x, s * 3.4, 15.4, 1.4, 1.6, 2.8, OCHRE)
    for i in range(14):
        a = i * math.pi / 7
        p.box(56 * math.cos(a), 56 * math.sin(a), 14.6, 1.1, 1.1, 1.2, AMBER)
    p = Part('trident_tower')
    lattice(p, 0, 17, 14, 98, 8.0, CRIMSON, .34, 7)
    for z in (30, 48, 64, 82):                          # its arms reach over to the rocket
        p.box(0, 9.2, z, 2.4, 9.0, .9, OCHRE)
        p.box(0, 17, z, 9.4, 9.4, .5, SLATE)
    p.post(0, 17, 98, 112, .35, .12, WHITE, .75, 6)
    p.post(0, 17, 98.2, 99.4, .8, .8, (1.8, .25, .15), 0.0, 8)
    for s in (-1, 1):
        p.post(s * 38, 22, 14, 25, 5, 5, WHITE, .75, 16)
        dome(p, s * 38, 22, 25, 5, WHITE, n=16, rings=4)
        bar(p, (s * 38, 17, 15.2), (s * 7, 2, 15.2), .45, OCHRE)
        lattice(p, s * 44, -14, 14, 60, 2.6, STEEL, .18, 6)
        p.box(s * 43, -13, 61, 3.4, 3.4, 2.2, (1.5, 1.35, 1.05), 0.0)


def make_all():
    rockets()
    platforms()
