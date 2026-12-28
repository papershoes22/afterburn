"""What comes to hold a town in Free Fire (siege.gd): battle tanks, attack helicopters, trucks with guns, and what stands on roofs. models.py
calls make_all(). Turrets and rotors are parts of their own: the game turns them."""
import math

from buildings import DARK, SOOT, chunk, girders, mix, rubble
from shapes import AMBER, CRIMSON, GLASS, MOSS, OLIVE, SAND, SMOKE, STEEL, WHITE, Part, bar, pylon

DRAB, MUD, TRACK = (.33, .35, .24), (.42, .38, .27), (.15, .15, .16)
EYE = (2.4, .30, .12)


def tank():
    p = Part('panzer')                                   # 9 m long without its gun
    for s in (-1, 1):
        q = [(4.4, 1.35), (4.7, .95), (3.7, .10), (-3.9, .10), (-4.8, .85), (-4.6, 1.45)]
        pts = [(s * 1.25, y, z) for y, z in q] + [(s * 1.95, y, z) for y, z in q]
        n = len(q)
        p.solid(pts, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], TRACK, .75)
        for k in range(7):
            p.box(s * 1.98, -3.4 + k * 1.15, .62, .16, .82, .82, mix(DRAB, DARK, .45))
        p.box(s * 1.72, -.1, 1.52, 1.05, 8.9, .14, DRAB, 1.0)
        for k in range(4):                               # skirts
            p.box(s * 2.12, -3.2 + k * 2.1, 1.18, .10, 1.95, .72, mix(DRAB, MUD, .35 * (k % 2)), 1.0)
    p.solid([(-1.3, -4.5, .6), (1.3, -4.5, .6), (1.3, 4.0, .55), (-1.3, 4.0, .55), (-1.75, -4.6, 1.75), (1.75, -4.6, 1.75), (1.75, 2.6, 1.75), (-1.75, 2.6, 1.75), (1.6, 4.55, 1.05), (-1.6, 4.55, 1.05)],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 8, 6, 5], [2, 3, 9, 8], [3, 0, 4, 7, 9], [6, 8, 9, 7]], DRAB, 1.0)
    p.box(0, -4.66, 1.3, 2.4, .12, .55, (1.1, .5, .16), 0.0)      # its exhaust: hot
    p.box(0, -3.3, 1.80, 2.6, 1.9, .10, DARK)
    for s in (-1, 1):
        p.box(s * 1.35, 4.20, 1.30, .32, .16, .22, (1.5, 1.35, .95), 0.0)
    p = Part('panzer_turret')                            # turns about 0, 0
    p.post(0, 0, -.25, .1, 1.45, 1.45, DARK, .75, 12)
    p.solid([(-1.25, -2.3, .05), (1.25, -2.3, .05), (1.75, -.2, .05), (1.2, 1.9, .05), (-1.2, 1.9, .05), (-1.75, -.2, .05),
             (-1.05, -2.2, .92), (1.05, -2.2, .92), (1.35, -.2, 1.02), (.75, 1.45, .82), (-.75, 1.45, .82), (-1.35, -.2, 1.02)],
            [[5, 4, 3, 2, 1, 0], [6, 7, 8, 9, 10, 11]] + [[i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i] for i in range(6)], DRAB, 1.0)
    p.box(0, 1.75, .45, .95, .8, .62, mix(DRAB, DARK, .3))
    p.tube(0, .48, 2.0, 6.6, .15, .12, mix(DRAB, DARK, .3), .75, 10)
    p.tube(0, .48, 3.9, 4.5, .21, .21, mix(DRAB, DARK, .4), .75, 10)
    p.tube(0, .48, 6.5, 6.95, .18, .18, DARK, .75, 10)
    p.post(-.55, -.5, .95, 1.28, .42, .38, mix(DRAB, DARK, .25), .75, 10)
    p.box(.55, -.2, 1.15, .45, .6, .36, DARK)
    p.box(.55, .12, 1.18, .30, .06, .20, EYE, 0.0)
    p.box(0, -2.55, .5, 2.0, .6, .6, mix(MUD, DARK, .3))
    bar(p, (-.9, -1.7, .9), (-1.0, -2.2, 3.3), .025, SMOKE)
    p = Part('ruin_panzer')
    p.post(0, 0, -.6, .08, 5.6, 5.0, SOOT, .75, 12)
    for s in (-1, 1):
        p.box(s * 1.6, 0, .7, .7, 8.4, 1.1, SOOT)
    chunk(p, 0, -.2, 1.1, 2.9, 7.8, 1.0, (.03, .05, 0), mix(DRAB, SOOT, .75))
    chunk(p, 3.1, 1.4, .7, 2.6, 3.6, .9, (.35, .5, .7), mix(DRAB, SOOT, .6))
    bar(p, (3.6, 2.4, .9), (5.6, 6.4, .5), .13, SOOT)
    girders(p, 0, -1, 2.4, 5, 2.4, 'panzer', 4, SOOT)


def helicopter():
    p = Part('heli')                                     # 14 m, its nose is y
    p.loft([(6.4, .12, .10, .12, 0, -.35), (5.4, .48, .42, .55, 0, -.25), (3.9, .62, .85, .75, 0, .05), (2.0, .78, 1.10, .82, 0, .20), (-.8, .85, 1.12, .80, 0, .25), (-2.6, .55, .75, .55, 0, .42), (-7.6, .20, .30, .20, 0, .75)],
           DRAB, 1.0, 12, 2.6)
    p.loft([(5.0, .36, .34, .1, 0, .12), (4.1, .50, .62, .1, 0, .38), (3.3, .52, .55, .1, 0, .55)], GLASS, .5, 10, 2.4)
    p.loft([(3.1, .46, .55, .1, 0, .80), (2.3, .56, .62, .1, 0, .92), (1.4, .50, .40, .1, 0, 1.02)], GLASS, .5, 10, 2.4)
    p.box(0, .1, 1.45, .9, 2.4, .5, mix(DRAB, DARK, .25), .75, .7)
    p.post(0, .2, 1.6, 2.35, .16, .12, STEEL, .75, 8)
    for s in (-1, 1):
        p.loft([(1.7, .30, .32, .32, s * .78, 1.02), (.9, .38, .38, .38, s * .80, 1.02), (-1.5, .34, .34, .34, s * .82, .98)], mix(DRAB, DARK, .35), .75, 10)
        p.loft([(-1.45, .28, .28, .28, s * .82, .98), (-1.62, .28, .28, .28, s * .84, .98)], (1.4, .55, .16), 0.0, 10)
        p.slab([(s * .7, .9, .05, .16), (s * 2.7, .55, -.15, .10), (s * 2.7, -.35, -.15, .10), (s * .7, -.45, .05, .14)], DRAB, 1.0)
        for x, r_ in ((1.55, .30), (2.35, .20)):          # what hangs under the stubs
            pylon(p, s * x, .15, r_ - .55, .30, .30, .10, DRAB)
            p.tube(s * x, -.55, -.75, 1.05, r_, r_, mix(MOSS, DARK, .2), .75, 10)
            p.tube(s * x, -.55, 1.05, 1.12, r_ * .8, r_ * .8, SMOKE, .75, 10)
        p.slab([(s * .15, -6.6, .8, .09), (s * 1.5, -6.9, .8, .06), (s * 1.5, -7.4, .8, .05), (s * .15, -7.4, .8, .07)], DRAB, 1.0)
        bar(p, (s * .6, 1.8, -.4), (s * .95, 2.0, -1.35), .07, DARK)
        p.box(s * 1.0, 2.0, -1.45, .22, .55, .55, SMOKE)
    p.slab([(0, -6.6, .8, .16), (0, -7.5, 2.3, .10), (0, -8.2, 2.3, .08), (0, -7.7, .7, .12)], DRAB, 1.0, (1, 0, 0))
    bar(p, (.12, -7.7, 1.85), (.34, -7.7, 1.85), .07, STEEL)
    for k in range(2):                                   # the tail rotor
        a = .6 + math.pi / 2 * k
        bar(p, (.36, -7.7 + 1.15 * math.cos(a), 1.85 + 1.15 * math.sin(a)), (.36, -7.7 - 1.15 * math.cos(a), 1.85 - 1.15 * math.sin(a)), .06, (.16, .16, .17))
    p.tube(0, -.86, 4.7, 5.9, .07, .055, SMOKE, .75, 8)
    p.box(0, 4.5, -.78, .38, .6, .3, DARK)
    p.post(0, 5.55, -.95, -.62, .24, .2, DARK, .75, 8)
    p.box(0, 5.77, -.80, .26, .05, .18, EYE, 0.0)
    p = Part('heli_rotor')                               # turns about 0, 0
    p.post(0, 0, -.12, .16, .34, .30, DARK, .75, 8)
    for k in range(4):
        a = math.pi / 2 * k
        c, s = math.cos(a), math.sin(a)
        pts = [(.3 * c - .10 * s, .3 * s + .10 * c, .05), (6.6 * c - .22 * s, 6.6 * s + .22 * c, .10), (6.6 * c + .22 * s, 6.6 * s - .22 * c, .10), (.3 * c + .10 * s, .3 * s - .10 * c, .05)]
        p.slab([(*q, .06) for q in pts], (.16, .16, .17))
    n = 24
    ring = [(6.6 * math.cos(2 * math.pi * k / n), 6.6 * math.sin(2 * math.pi * k / n), .08) for k in range(n)]
    p.face([p.bm.verts.new(q) for q in ring], (.42, .44, .42), .45)
    p.face([p.bm.verts.new(q) for q in ring[::-1]], (.42, .44, .42), .45)
    p = Part('ruin_heli')
    p.post(0, 0, -.6, .08, 5.0, 4.6, SOOT, .75, 12)
    chunk(p, 0, 1.0, .9, 1.9, 5.6, 1.7, (.1, .3, .2), mix(DRAB, SOOT, .7))
    chunk(p, 1.4, -4.6, .6, .7, 5.0, .7, (.05, .2, .5), mix(DRAB, SOOT, .6))
    for a in (.4, 2.2, 4.4):
        bar(p, (0, 0, .5), (5.4 * math.cos(a), 5.4 * math.sin(a), .4), .12, SOOT)
    girders(p, 0, 0, 2, 4, 2.2, 'heli', 4, SOOT)


def on_roofs():
    p = Part('roof_gun')                                 # sandbags round a mount; the game puts a turret on it
    p.box(0, 0, .15, 7.4, 7.4, .5, mix(SAND, DARK, .45))
    for k in range(10):
        a = 2 * math.pi * k / 10
        chunk(p, 3.3 * math.cos(a), 3.3 * math.sin(a), .85, 1.9, 1.0, 1.1, (0, 0, a + math.pi / 2), mix(SAND, MUD, .4 * (k % 2)))
    p.post(0, 0, .3, 1.5, .9, .7, STEEL, .75, 8)
    p.box(2.2, -1.6, .8, 1.2, .8, .7, OLIVE)
    p.box(-2.1, -1.8, .7, .8, 1.3, .6, OLIVE)
    p = Part('roof_sam')
    p.box(0, 0, .15, 7.0, 7.0, .5, mix(SAND, DARK, .45))
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        bar(p, (0, 0, 1.4), (3.0 * math.cos(a), 3.0 * math.sin(a), .4), .16, STEEL)
    p.post(0, 0, .8, 1.9, .55, .45, STEEL, .75, 8)
    p.box(2.4, 1.9, .9, 1.1, 1.1, 1.2, OLIVE)
    p.box(2.4, 2.48, 1.1, .7, .06, .5, EYE, 0.0)
    p.box(-2.3, -2.0, .75, 1.4, 2.0, .7, DRAB)
    p = Part('ruin_roof')                                # what is left of either
    p.box(0, 0, .1, 7.0, 7.0, .4, SOOT)
    rubble(p, 0, 0, 7, 7, .8, [SAND, DARK, STEEL], 'roof', 12, (.4, 1.4))
    girders(p, 0, 0, 4, 4, 2.6, 'roof', 5, SOOT)
    p = Part('gun_truck')                                # four barrels on a lorry; the game puts the turret on its bed
    p.box(0, 3.4, 1.75, 2.5, 2.3, 2.3, DRAB, 1.0, .9)
    p.box(0, 4.5, 2.25, 2.2, .3, .95, GLASS, .5)
    p.box(0, -1.3, 1.35, 2.8, 6.4, .5, mix(DRAB, DARK, .2), 1.0)
    for s in (-1, 1):
        p.box(s * 1.35, -1.3, 1.85, .12, 6.4, .6, DRAB, 1.0)
        p.box(s * .85, 4.62, 1.2, .3, .1, .22, (1.5, 1.35, .95), 0.0)
    p.box(0, -4.4, 1.85, 2.7, .12, .6, DRAB, 1.0)
    p.box(0, 0, .75, 2.3, 9.0, .5, SMOKE)
    for y in (3.2, -1.6, -3.3):
        p.box(0, y, .55, 2.9, 1.2, 1.1, SMOKE)
    p.box(0, 4.7, .9, 2.5, .2, .4, mix(STEEL, DARK, .4))
    p.box(.9, 1.9, 2.2, .5, .5, 1.1, CRIMSON)
    p.box(-.9, 1.9, 1.95, .6, .6, .7, mix(AMBER, DARK, .4))
    bar(p, (1.1, 2.6, 2.7), (1.2, 2.3, 5.0), .03, WHITE)


def make_all():
    for f in (tank, helicopter, on_roofs):
        f()
