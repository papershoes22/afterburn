"""The machines that have taken the city, the enemy's trucks, and what the gunners look along. models.py calls make_all().

Legs are not separate parts: the shader swings whatever lies below the hip (walk.gdshaderinc), so a leg has to stay on its own side
(x for two legs, x and y for four) and hang under it."""
import math
from random import Random

from buildings import ASH, DARK, SOOT, chunk, girders, mix, mound, rubble
from city import truck
from shapes import AMBER, CRIMSON, GLASS, OCHRE, OLIVE, SMOKE, STEEL, WHITE, Part, bar

IRON, BONE, JOINT = (.25, .27, .32), (.70, .68, .62), (.14, .14, .17)
EYE, HEAT = (2.4, .30, .12), (1.9, .75, .20)


def limb(p, a, b, w0, w1, col, joint=True):
    """A leg or an arm: a square rod that gets thinner, with a ball at its upper end."""
    x0, y0, z0 = a
    x1, y1, z1 = b
    pts = [(x0 - w0, y0 - w0, z0), (x0 + w0, y0 - w0, z0), (x0 + w0, y0 + w0, z0), (x0 - w0, y0 + w0, z0),
           (x1 - w1, y1 - w1, z1), (x1 + w1, y1 - w1, z1), (x1 + w1, y1 + w1, z1), (x1 - w1, y1 + w1, z1)]
    p.solid(pts, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col, .75)
    if joint:
        p.post(x0, y0, z0 - w0 * .7, z0 + w0 * .7, w0 * 1.25, w0 * 1.25, JOINT, .75, 8)


def small():
    p = Part('marcher')                                  # 4.8 m, hip at 2.5
    for s in (-1, 1):
        limb(p, (s * .55, 0, 2.5), (s * .6, .25, 1.35), .26, .22, IRON)
        limb(p, (s * .6, .25, 1.35), (s * .6, -.1, .2), .22, .16, BONE)
        p.box(s * .6, .12, .14, .5, 1.0, .28, JOINT)
        limb(p, (s * 1.15, 0, 4.1), (s * 1.3, .1, 3.1), .2, .17, IRON)
        limb(p, (s * 1.3, .1, 3.1), (s * 1.25, 1.1, 2.9), .17, .14, BONE)
        p.box(s * 1.25, 1.6, 2.9, .24, 1.3, .30, JOINT)
        p.box(s * .95, -.1, 4.35, .5, .9, .4, BONE)
    p.box(0, 0, 2.6, 1.2, .8, .5, JOINT)
    p.box(0, 0, 3.6, 1.6, 1.1, 1.5, IRON, .75, .9)
    p.box(0, .55, 3.7, .9, .2, .9, BONE)
    p.box(0, -.62, 3.8, 1.0, .3, 1.1, JOINT)
    p.box(0, -.80, 3.8, .5, .06, .6, HEAT, 0.0)
    p.box(0, .12, 4.65, .6, .7, .5, BONE, .75, .8)
    p.box(0, .48, 4.68, .44, .05, .16, EYE, 0.0)
    p = Part('ruin_marcher')
    p.post(0, 0, -.6, .06, 2.4, 2.2, SOOT, .75, 9)
    chunk(p, .2, 0, .5, 1.5, 1.1, .8, (.3, .4, .5), mix(IRON, SOOT, .5))
    for k in range(4):
        a = k * 1.7
        bar(p, (0, 0, .4), (1.6 * math.cos(a), 1.6 * math.sin(a), .2 + .3 * (k % 2)), .15, mix(BONE, SOOT, .6))
    p = Part('crawler')                                  # a tank without a crew
    for s in (-1, 1):
        p.box(s * 2.0, 0, .95, 1.1, 8.6, 1.7, JOINT, .75, .92)
        for y in (-3, -1, 1, 3):
            p.post(s * 2.0, y, .5, 1.0, .5, .5, IRON, .75, 8)
        p.box(s * 2.1, 0, 1.95, 1.5, 8.8, .2, IRON)
    p.solid([(-1.6, -4.2, 1.0), (1.6, -4.2, 1.0), (1.6, 4.3, 1.4), (-1.6, 4.3, 1.4), (-1.7, -3.8, 2.6), (1.7, -3.8, 2.6), (1.7, 2.4, 2.6), (-1.7, 2.4, 2.6)],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], IRON, .75)
    p.box(0, 3.4, 2.05, 2.2, .1, .22, EYE, 0.0)
    p.box(0, -4.1, 1.9, 2.0, .2, .8, HEAT, 0.0)
    p = Part('ruin_crawler')
    p.post(0, 0, -.6, .08, 5.4, 5, SOOT, .75, 12)
    for s in (-1, 1):
        p.box(s * 2.0, 0, .8, 1.1, 8.2, 1.4, SOOT)
    chunk(p, 0, 0, 1.6, 3.4, 7, 1.0, (.1, .08, .1), mix(IRON, SOOT, .7))
    chunk(p, 3.6, -2, 1.0, 2.4, 2.6, 1.0, (.5, .4, .3), mix(IRON, SOOT, .5))
    bar(p, (3.6, -1, 1.2), (5.0, 3.4, 1.0), .2, SOOT)


def strider():
    p = Part('strider')                                  # 27 m, hips at 19: four legs, a gun under the chin
    for sx in (-1, 1):
        for sy in (-1, 1):
            limb(p, (sx * 3.6, sy * 4.2, 19), (sx * 9.0, sy * 10.0, 21.5), 1.1, .9, IRON)
            limb(p, (sx * 9.0, sy * 10.0, 21.5), (sx * 10.2, sy * 11.6, 8), 1.0, .7, BONE)
            limb(p, (sx * 10.2, sy * 11.6, 8), (sx * 10.8, sy * 12.4, .6), .75, .35, IRON)
            p.post(sx * 10.8, sy * 12.4, 0, .7, 1.7, .9, JOINT, .75, 8)
            p.box(sx * 9.0, sy * 10.0, 21.6, 2.6, 2.6, 2.4, JOINT, .75, .8)
    p.loft([(9.0, 1.2, .9, .9, 0, 20.4), (7.0, 3.2, 2.4, 2.0, 0, 20.4), (2, 4.6, 3.6, 2.6, 0, 20.6), (-4, 4.2, 3.4, 2.4, 0, 20.8), (-8.0, 1.8, 1.6, 1.4, 0, 21)], IRON, .75, 12, 2.6, cols=[BONE, BONE, IRON, IRON])
    p.box(0, 8.7, 20.6, 3.4, .5, .8, EYE, 0.0)
    p.box(0, 4.6, 23.4, 3.6, 4.0, 1.0, BONE, .75, .8)
    for s in (-1, 1):
        p.box(s * 2.4, -6.4, 21.6, .9, 2.2, 1.6, HEAT, 0.0)
        p.tube(s * 1.0, 17.6, 4.0, 12.0, .42, .34, JOINT, .75, 8)
    p.box(0, 4.2, 17.8, 3.2, 3.0, 1.6, JOINT)
    bar(p, (-1.4, -4, 24), (-1.4, -4.6, 29), .14, STEEL)
    p.post(-1.4, -4.6, 29, 29.6, .3, .3, EYE, 0.0, 6)
    p = Part('ruin_strider')
    p.post(0, 0, -1, .1, 13, 12, SOOT, .75, 14)
    chunk(p, 0, 0, 2.6, 8, 15, 5, (.2, .35, .3), mix(IRON, SOOT, .5))
    r = Random('strider')
    for k in range(4):
        a = k * math.pi / 2 + .6
        m = (9 * math.cos(a), 9 * math.sin(a), r.uniform(2, 7))
        bar(p, (3 * math.cos(a), 3 * math.sin(a), 3), m, .8, mix(IRON, SOOT, .5))
        bar(p, m, (17 * math.cos(a + .3), 17 * math.sin(a + .3), .6), .6, mix(BONE, SOOT, .5))
    rubble(p, 0, 0, 22, 22, 1.2, [IRON, BONE], 'strider', 14)


def hive():
    p = Part('hive')                                     # dropped from above, dug in; it builds marchers out of what it finds
    n = 7
    for k in range(n):
        a = 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        limb(p, (7 * c, 7 * s, 12), (17 * c, 17 * s, 7), 1.6, 1.3, IRON)
        limb(p, (17 * c, 17 * s, 7), (22 * c, 22 * s, -1), 1.3, .8, BONE)
        p.box(8.7 * c, 8.7 * s, 15, 1.8, 1.8, 12, JOINT, .75, .7)
        p.box(9.0 * math.cos(a + .45), 9.0 * math.sin(a + .45), 9, 1.5, 1.5, 6, HEAT, 0.0)
    for z0, r0, z1, r1, col in ((-3, 11, 5, 11.5, JOINT), (5, 11.5, 13, 8.4, IRON), (13, 8.4, 20, 9.4, BONE), (20, 9.4, 27, 5.2, IRON), (27, 5.2, 36, 1.4, BONE)):
        p.post(0, 0, z0, z1, r0, r1, col, .75, 14)
    for z, r_ in ((13, 8.8), (20, 9.8), (27, 5.6)):
        p.post(0, 0, z - .35, z + .35, r_, r_, EYE, 0.0, 14)
    p.post(0, 0, 36, 44, .5, .2, STEEL, .75, 6)
    p.post(0, 0, 44, 45.4, .9, .9, EYE, 0.0, 8)
    p.box(0, 11.4, 3, 6, 1.2, 6.5, EYE, 0.0)             # its mouth
    p.box(0, 11.2, 6.8, 8, 2.0, 1.4, BONE)
    p = Part('ruin_hive')
    p.post(0, 0, -3, .4, 24, 22, SOOT, .75, 18)
    r = Random('hive')
    for k in range(14):
        a = 2 * math.pi * k / 14
        h = r.uniform(3, 13)
        chunk(p, 10.5 * math.cos(a), 10.5 * math.sin(a), h / 2, 4.6, 1.4, h, (r.uniform(-.1, .4), 0, a + math.pi / 2), mix(IRON, SOOT, r.uniform(.3, .7)))
    mound(p, 0, 0, 20, 20, 4, ASH, 'hive', 6)
    chunk(p, 8, -13, 3, 9, 14, 7, (.4, .5, .3), mix(BONE, SOOT, .5))
    rubble(p, 0, 0, 40, 40, 2, [IRON, BONE, DARK], 'hive', 26)
    girders(p, 0, 0, 18, 18, 18, 'hive', 9)


def colossus():
    p = Part('colossus')                                 # 78 m, hips at 34
    for s in (-1, 1):
        limb(p, (s * 7.5, 0, 34), (s * 8.5, 3.0, 18), 4.0, 3.4, IRON)
        limb(p, (s * 8.5, 3.0, 18), (s * 8.5, -1.5, 4), 3.8, 2.8, BONE)
        p.box(s * 8.5, 4.6, 19, 5.2, 3.6, 6.0, BONE, .75, .8)
        p.box(s * 8.5, 1.6, 2.4, 9.5, 17, 4.8, JOINT, .75, .8)
        p.box(s * 8.5, 9.2, 1.4, 7.4, 3.0, 2.8, IRON)
        p.box(s * 8.5, -3.4, 12, 3.4, 1.0, 9, HEAT, 0.0)
        limb(p, (s * 18.0, 0, 58), (s * 20.0, 1.0, 43), 3.0, 2.6, IRON)     # arms
        limb(p, (s * 20.0, 1.0, 43), (s * 20.0, 6.0, 27), 3.2, 2.6, BONE)
        p.box(s * 20.0, 7.0, 24, 6.0, 7.0, 6.0, JOINT, .75, .8)
        for k in (-1.6, 0, 1.6):
            p.box(s * 20.0 + k, 9.6, 20.6, 1.1, 1.6, 4.0, IRON)
        p.box(s * 17.5, 0, 61, 9.5, 11, 7.5, BONE, .75, .75)
        p.box(s * 17.5, 0, 65.6, 5.0, 6.0, 1.6, JOINT)
    p.box(0, 0, 35, 13, 9.5, 6.5, JOINT)
    p.box(0, 0, 41, 14, 10, 7, IRON, .75, 1.15)
    p.box(0, 0, 54, 25, 15, 19, IRON, .75, .9)
    p.box(0, 7.2, 57, 17, 3.0, 11, BONE, .75, .85)
    p.box(0, 8.9, 56, 6, .6, 6, HEAT, 0.0)
    for k in range(3):
        p.box(0, 5.4, 40 + k * 2.6, 10, .8, 1.1, HEAT, 0.0)
    for s in (-1, 1):
        p.post(s * 6, -8.6, 50, 70, 2.4, 1.8, JOINT, .75, 10)
        p.post(s * 6, -8.6, 70, 70.6, 1.5, 1.5, HEAT, 0.0, 10)
    p.box(0, -8.2, 54, 8, 2.4, 12, JOINT)
    p.box(0, -9.5, 54, 4.4, .4, 8, HEAT, 0.0)
    p.box(0, 1, 65.4, 6, 6, 4, JOINT)
    p.box(0, 1.6, 71, 9.5, 10, 8, BONE, .75, .72)
    p.box(0, 6.4, 71.0, 8.0, .8, 1.8, EYE, 0.0)
    p.box(0, 5.8, 68.2, 5.0, 1.0, 1.8, JOINT)
    for s in (-1, 1):
        bar(p, (s * 3.6, 0, 74), (s * 5.4, -2.4, 82), .4, STEEL)
    p = Part('ruin_colossus')
    p.post(0, 0, -2, .3, 38, 34, SOOT, .75, 20)
    chunk(p, 0, 4, 7, 24, 34, 13, (.10, .18, .2), mix(IRON, SOOT, .5))
    chunk(p, 6, 27, 5, 10, 11, 8, (.3, .5, .4), mix(BONE, SOOT, .4))
    for s, y, a in ((-1, -14, .5), (1, -20, -.4)):
        chunk(p, s * 17, y, 5, 8, 30, 7, (.14, .1 * s, a), mix(BONE, SOOT, .5))
        chunk(p, s * 25, y + 26, 4, 7, 24, 6, (-.1, 0, -a), mix(IRON, SOOT, .5))
    rubble(p, 0, 0, 70, 70, 3, [IRON, BONE, DARK], 'colossus', 40, (1.4, 5))
    girders(p, 0, 4, 22, 30, 24, 'colossus', 12)


def trucks():
    p = Part('lorry')
    truck(p, 0, 0, OLIVE)
    p = Part('tanker')
    p.box(0, 3.6, 1.7, 2.6, 2.4, 2.3, CRIMSON, .75, .9)
    p.box(0, 4.7, 2.2, 2.3, .3, 1.0, GLASS, .5)
    p.loft([(2.0, 1.0, 1.0, 1.0, 0, 2.5), (1.8, 1.35, 1.35, 1.35, 0, 2.5), (-4.6, 1.35, 1.35, 1.35, 0, 2.5), (-4.9, 1.0, 1.0, 1.0, 0, 2.5)], WHITE, .75, 12, cols=[STEEL, WHITE, STEEL])
    p.loft([(-1.0, 1.37, 1.37, 1.37, 0, 2.5), (-1.8, 1.37, 1.37, 1.37, 0, 2.5)], CRIMSON, .75, 12)
    p.box(0, -.4, .8, 2.5, 9.8, .5, SMOKE)
    for y in (3.4, -2.0, -3.6):
        p.box(0, y, .55, 2.9, 1.2, 1.1, SMOKE)
    p = Part('ruin_truck')
    p.post(0, 0, -.6, .08, 4.6, 4.2, SOOT, .75, 10)
    p.box(0, 0, .8, 2.4, 9, .6, SOOT)
    chunk(p, .3, 3.4, 1.5, 2.4, 2.2, 1.4, (.2, .2, .1), mix(OLIVE, SOOT, .8))
    girders(p, 0, -1.4, 2.6, 5.6, 2.8, 'truck', 6, SOOT)


def views():
    """What a gunner sees of his own guns. The eye is at 0, 0, 0 and looks along y."""
    p = Part('tail_guns')
    for s in (-1, 1):
        for z in (0, -.13):
            p.tube(s * .34, -.36 + z, .55, 1.55, .050, .046, (.20, .21, .24), .75, 10)
            p.tube(s * .34, -.36 + z, 1.55, 2.25, .026, .022, SMOKE, .75, 8)
            for k in range(6):
                p.tube(s * .34, -.36 + z, .75 + k * .13, .80 + k * .13, .056, .056, SMOKE, .75, 10)
        p.box(s * .34, .50, -.43, .20, .5, .34, DARK)
        p.box(s * .34, .72, -.27, .10, .3, .04, mix(OCHRE, DARK, .6))
    p.box(0, .50, -.50, .74, .24, .10, DARK)
    bar(p, (0, .62, -.48), (0, .62, -.20), .014, STEEL)
    n = 20
    for r_ in (.105, .055):
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            bar(p, (r_ * math.cos(a), .62, r_ * math.sin(a) - .10 + .10), (r_ * math.cos(b), .62, r_ * math.sin(b)), .0035, SMOKE)
    for s in (-1, 1):                                    # the window he looks through
        bar(p, (s * .95, .9, -.8), (s * .75, .8, .75), .045, DARK)
        bar(p, (s * .95, .9, -.8), (s * .62, .95, -.62), .04, DARK)
    bar(p, (-.75, .8, .75), (.75, .8, .75), .045, DARK)
    p.box(0, .80, -.86, 2.2, .30, .22, DARK)
    p.box(0, .66, -.76, .5, .04, .10, mix(DARK, AMBER, .2))


def make_all():
    for f in (small, strider, hive, colossus, trucks, views):
        f()
