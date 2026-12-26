"""What a player builds on his islands in the island war: the coast gun and the generator, whole and in ruins. (Flak, launchers, radar masts, tanks
and depots stand on the enemy's bases already.) Written to a file of their own, game/data/forts.bin.gz:
blender -b --factory-startup -P tools/models.py -- forts"""
import math
from random import Random

from buildings import CONC, DARK, SOOT, chunk, girders, mix, rubble
from shapes import AMBER, MOSS, OCHRE, OLIVE, SAND, SLATE, SMOKE, STEEL, WHITE, Part, bar

GREEN, PALE = (.34, .38, .27), (.62, .60, .54)


def coast_gun():
    p = Part('coast_pad')                                # a round pit of concrete, open towards the sea; it stands 6 m deep for sloping ground
    p.post(0, 0, -6, .9, 10.4, 9.8, CONC, .75, 14)
    for k in range(14):
        a = 2 * math.pi * (k + .5) / 14
        p.box(8.7 * math.cos(a), 8.7 * math.sin(a), 1.7, 3.6, 3.6, 2.0, mix(CONC, PALE, .5 if k % 2 else .15), .75, .82)
    for k in range(9):                                   # sandbags on top of it
        a = math.pi * (1.0 + k / 8)
        chunk(p, 8.6 * math.cos(a), 8.6 * math.sin(a), 3.0, 2.6, 1.3, .8, (0, 0, a + math.pi / 2), SAND)
    p.post(0, 0, .9, 1.5, 3.4, 3.2, STEEL, .75, 14)
    p.box(-6.0, -7.8, 1.6, 5.4, 5.0, 3.6, mix(CONC, DARK, .15))      # where its shells lie, with a lamp over the door
    p.box(-6.0, -5.2, 1.5, 1.6, .3, 2.2, DARK)
    p.box(-6.0, -5.1, 3.0, .5, .25, .3, AMBER, 0.0)
    for k in range(4):
        p.tube(5.4 + k * .75, 1.7, -6.6, -4.4, .30, .12, OCHRE, .75, 8)
    p = Part('coast_gun')                                # turns about 0, 0: the shield, and one long barrel
    p.post(0, 0, -.9, .3, 2.6, 2.4, DARK, .75, 12)
    p.solid([(-2.5, -3.0, .2), (2.5, -3.0, .2), (3.0, .6, .2), (1.7, 3.0, .2), (-1.7, 3.0, .2), (-3.0, .6, .2),
             (-2.1, -2.8, 2.7), (2.1, -2.8, 2.7), (2.3, .4, 3.0), (1.0, 2.2, 2.4), (-1.0, 2.2, 2.4), (-2.3, .4, 3.0)],
            [[5, 4, 3, 2, 1, 0], [6, 7, 8, 9, 10, 11]] + [[i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i] for i in range(6)], GREEN, 1.0)
    p.box(0, 2.7, 1.45, 1.7, 1.5, 1.4, mix(GREEN, DARK, .35))
    p.tube(0, 1.45, 3.0, 7.4, .52, .44, mix(GREEN, DARK, .25), .75, 12)
    p.tube(0, 1.45, 7.4, 13.2, .36, .28, mix(GREEN, DARK, .35), .75, 12)
    p.tube(0, 1.45, 13.0, 14.0, .44, .44, DARK, .75, 12)
    p.box(-1.3, .9, 3.2, .8, 1.2, .5, DARK)
    p.box(-1.3, 1.52, 3.2, .5, .06, .26, (2.4, .30, .12), 0.0)
    p.box(0, -3.3, 1.4, 3.2, .9, 1.4, mix(OLIVE, DARK, .3))
    p = Part('ruin_coast_pad')
    p.post(0, 0, -6, .7, 10.4, 9.8, mix(CONC, SOOT, .6), .75, 14)
    r = Random('coast')
    for k in range(14):
        a = 2 * math.pi * (k + .5) / 14
        if r.random() < .66:
            q = r.uniform(7.6, 11.0)
            chunk(p, q * math.cos(a), q * math.sin(a), 1.1, 3.4, 3.0, 1.7, (r.uniform(-.5, .5), r.uniform(-.5, .5), a), mix(CONC, SOOT, r.uniform(.3, .8)))
    chunk(p, .8, -.6, 1.9, 4.6, 5.2, 2.2, (.35, .4, .7), mix(GREEN, SOOT, .75))
    p.solid([(2.0, 1.4, 1.7), (2.7, .9, 1.7), (9.8, 8.2, 1.0), (9.3, 8.7, 1.0), (2.0, 1.4, 2.4), (2.7, .9, 2.4), (9.8, 8.2, 1.5), (9.3, 8.7, 1.5)],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], SMOKE)
    rubble(p, 0, 0, 17, 17, 1.2, [CONC, DARK, STEEL], 'coast', 16, (.5, 1.7))


def generator():
    p = Part('gen')                                      # two diesels under one roof, their tank, and the mast the lines leave from
    p.box(0, 0, -2.4, 17, 13, 6.0, CONC)
    for s in (-1, 1):
        p.box(s * 3.8, 1.2, 2.5, 6.2, 7.6, 3.6, MOSS if s < 0 else GREEN)
        p.box(s * 3.8, 1.2, 4.45, 5.4, 6.8, .4, DARK)
        for k in range(4):                               # the grilles they breathe through
            p.box(s * 3.8, 5.08, 1.5 + k * .62, 4.6, .16, .3, SLATE)
        p.post(s * 3.8 - 1.4, -1.0, 4.4, 8.6, .42, .42, SMOKE, .75, 8)
        p.post(s * 3.8 - 1.4, -1.0, 8.6, 9.2, .60, .60, DARK, .75, 8)
        p.box(s * 3.8 + 1.6, 5.1, 3.6, .5, .2, .3, (.35, 1.9, .5), 0.0)
    p.tube(0, 2.0, -6.0, -3.4, 1.5, 1.5, WHITE, .75, 14)
    p.tube(5.4, 1.8, -6.1, -3.2, 1.2, 1.2, OCHRE, .75, 12)
    for x in (-6.8, -5.0):
        p.post(x, -4.8, .6, 9.6, .22, .16, STEEL, .75, 6)
    p.box(-5.9, -4.8, 9.0, 3.4, .3, .3, STEEL)
    p.box(-5.9, -4.8, 6.6, 2.8, 1.6, 1.7, SLATE)
    for k in range(3):
        p.post(-7.2 + k * 1.3, -4.8, 9.1, 10.1, .20, .14, (.55, .30, .20), .75, 6)
    bar(p, (-5.9, -4.4, 6.2), (-3.8, -2.4, 3.4), .14, DARK)
    p = Part('ruin_gen')
    p.box(0, 0, -2.5, 17, 13, 6.0, mix(CONC, SOOT, .65))
    chunk(p, -3.6, 1.0, 1.7, 5.8, 7.0, 2.4, (.10, .16, .1), mix(MOSS, SOOT, .7))
    chunk(p, 4.6, .4, 1.4, 5.6, 6.6, 1.7, (-.14, .22, -.2), mix(GREEN, SOOT, .8))
    girders(p, 0, 0, 13, 10, 7, 'gen', 9, SOOT)
    rubble(p, 0, 0, 17, 13, 1.4, [MOSS, DARK, STEEL, CONC], 'gen', 26, (.5, 1.9))


def rings():
    """What a gun that has been made better stands behind (Foe.improve): sandbags at level 2, concrete and steel outside of them at level 3."""
    p = Part('ring_2')
    r = Random('bags')
    for k in range(20):
        if k in (4, 5):                                  # the way in, on its south side
            continue
        a = 2 * math.pi * (k + .5) / 20
        for z, off in ((.55, 0), (1.45, .5)):
            b = a + off * 2 * math.pi / 40
            chunk(p, 11.5 * math.cos(b), 11.5 * math.sin(b), z, 3.4, 1.7, 1.05, (0, r.uniform(-.05, .05), b + math.pi / 2), mix(SAND, OCHRE, r.uniform(0, .35)))
    p = Part('ring_3')
    for k in range(4):
        a = math.pi * (k + .5) / 2
        c, s = math.cos(a), math.sin(a)
        chunk(p, 15.2 * c, 15.2 * s, 1.2, 7.0, 3.6, 3.4, (0, 0, a + math.pi / 2), mix(CONC, PALE, .3))      # shelters for its shells
        chunk(p, 15.2 * c, 15.2 * s, 3.1, 7.6, 4.2, .5, (0, 0, a + math.pi / 2), mix(CONC, DARK, .25))
        chunk(p, 13.3 * c, 13.3 * s, 1.2, 2.0, .3, 2.2, (0, 0, a + math.pi / 2), DARK)
        chunk(p, 13.25 * c, 13.25 * s, 2.65, .7, .3, .3, (0, 0, a + math.pi / 2), AMBER, 0.0)
        b = a + math.pi / 4
        chunk(p, 13.6 * math.cos(b), 13.6 * math.sin(b), 1.3, 5.0, .5, 2.8, (-.25, 0, b + math.pi / 2), STEEL)    # and plates between them


def make_all():
    coast_gun()
    generator()
    rings()
