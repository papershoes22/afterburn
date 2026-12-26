"""What takes an island and feeds it: our landing ship and theirs, the supply ships of both, their submarine, crates that come down on parachutes, and the two flags. Called from models.py;
shapes.py has the parts.

Same axes and the same alpha rules as there. A ship's water lies at z = 0, its bow points forward (y). The two ships are made for a size of 1.6
in the game, like the destroyer.
"""
import math

from shapes import (AMBER, COAL, CRIMSON, DECK, GLASS, NAVY, OCHRE, OLIVE, ORANGE, RUST, SAND, SHIP, SKYB, SLATE, SMOKE, STEEL, WHITE, Part, bar, roundel)

HOLD = (.34, .36, .40)            # the floor trucks stand on
GREY = (.62, .65, .70)
EYE = (1.9, .22, .14)             # a robot's eye


def shell(p, secs, col, a=.75, cols=None):
    """A hull with flat sides: secs = (y, half as wide at the bottom, half as wide at the top, bottom, top), from the bow to the stern."""
    pts = []
    for y, b, t, z0, z1 in secs:
        pts += [(-b, y, z0), (b, y, z0), (t, y, z1), (-t, y, z1)]
    for k in range(len(secs) - 1):
        q = pts[k * 4:k * 4 + 8]
        fs = [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)]
        if k == 0:
            fs.append([0, 1, 2, 3])
        if k == len(secs) - 2:
            fs.append([4, 5, 6, 7])
        p.solid(q, fs, cols[k] if cols else col, a)


def wall(p, x, y0, y1, z0, z1, thick, col, top):
    """A ship's side above the deck, with a rail of another colour that shows from above."""
    p.box(x, (y0 + y1) / 2, (z0 + z1) / 2, thick, y1 - y0, z1 - z0, col)
    p.box(x, (y0 + y1) / 2, z1 + .12, thick + .5, y1 - y0, .26, top)


def cargo_truck(p, x, y, z, cab, load):
    """5.6 long: a cab, a windscreen, a covered bed."""
    p.box(x, y - .2, z + .42, 1.5, 5.4, .36, SMOKE)
    for q in (1.9, -1.2, -2.2):
        p.box(x, y + q, z + .32, 1.8, .8, .64, SMOKE)
    p.box(x, y + 1.95, z + 1.05, 1.7, 1.5, 1.2, cab, .75, .88)
    p.box(x, y + 2.55, z + 1.32, 1.5, .4, .5, GLASS, .5)
    p.box(x, y - .85, z + 1.30, 1.8, 3.7, 1.5, load, .75, .90)


def lander():
    """Ours: white sides, a navy hull, an orange rail all round, trucks in an open hold, and Haven's mark on the bridge and on the ramp."""
    p = Part('lander')
    shell(p, [(23.0, 4.3, 5.0, .7, 2.0), (18.0, 4.9, 5.5, -.7, 1.7), (-20.0, 4.9, 5.6, -1.0, 1.6), (-23.4, 4.2, 5.2, -.2, 1.6)], NAVY)
    p.box(0, 6.2, 1.66, 9.8, 32.0, .24, HOLD)
    for s in (-1, 1):
        wall(p, s * 5.25, -8.6, 19.0, 1.5, 4.0, .6, WHITE, ORANGE)
        # the bow's cheeks: they rise towards the ramp
        p.solid([(s * x, y, z) for x, y, z in ((4.7, 19.0, 1.6), (5.6, 19.0, 1.6), (5.6, 19.0, 4.0), (4.7, 19.0, 4.0), (4.5, 23.0, 1.9), (5.3, 23.0, 1.9), (5.3, 23.0, 5.8), (4.5, 23.0, 5.8))],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], WHITE, .75)
        bar(p, (s * 5.15, 19.0, 4.15), (s * 4.95, 23.0, 5.95), .28, ORANGE)
        for y in (15.0, 9.5, 4.0, -1.5, -7.0):          # ribs
            p.box(s * 5.65, y, 2.5, .28, .5, 2.6, GREY)
    # the ramp, shut: it leans outwards a little, orange with a white field
    p.solid([(x, y, z) for x, y, z in ((-4.5, 22.6, .5), (4.5, 22.6, .5), (4.5, 24.2, 6.0), (-4.5, 24.2, 6.0), (-4.5, 23.1, .4), (4.5, 23.1, .4), (4.5, 24.7, 5.9), (-4.5, 24.7, 5.9))],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], ORANGE, .75)
    for r, c, d in ((2.1, WHITE, .05), (1.25, ORANGE, .10)):
        n = 12
        ring = [(r * math.cos(2 * math.pi * k / n), 3.1 + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
        p.solid([(x, 23.1 + (z - .4) * 1.6 / 5.5 + o, z) for o in (d, -.05) for x, z in ring], [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], c, .75)
    # what it brings: trucks, a digger for the runway, crates
    cargo_truck(p, -2.7, 16.0, 1.78, OLIVE, OLIVE)
    cargo_truck(p, 2.7, 15.4, 1.78, OLIVE, SAND)
    cargo_truck(p, -2.7, 9.4, 1.78, OLIVE, SAND)
    p.box(2.7, 9.6, 2.5, 2.2, 3.4, 1.2, AMBER, .75, .92)
    p.box(2.7, 8.9, 3.6, 1.7, 1.5, 1.3, AMBER, .75, .9)
    p.box(2.7, 9.70, 3.6, 1.4, .2, .8, GLASS, .5)
    p.box(2.7, 12.0, 2.5, 3.0, .4, 1.5, STEEL)
    for s in (-1, 1):
        p.box(2.7 + s * 1.2, 9.6, 2.2, .6, 4.2, .9, SMOKE)
        bar(p, (2.7 + s * .9, 10.8, 2.4), (2.7 + s * .9, 11.9, 2.4), .16, AMBER)
    for x, y, w, ln, h, c in ((-3.2, 4.6, 2.2, 2.2, 1.7, SAND), (-.7, 4.4, 1.9, 2.0, 1.3, OLIVE), (-3.0, 1.9, 2.0, 2.2, 1.4, OCHRE), (-.8, 1.8, 1.9, 1.9, 1.9, SAND),
                              (2.8, 4.2, 2.6, 5.2, 2.2, SKYB), (2.8, -1.8, 2.6, 5.2, 2.2, WHITE), (-2.0, -2.6, 4.2, 4.6, 1.1, SAND), (-2.6, -3.0, 2.0, 2.2, 2.5, OLIVE)):
        p.box(x, y, 1.78 + h / 2, w, ln, h, c, .75, .96)
        p.box(x, y, 1.82 + h, w * .98, .24, .06, SMOKE)
    # the superstructure across the stern
    p.box(0, -14.6, 3.7, 11.0, 11.4, 4.4, WHITE, .75, .97)
    p.box(0, -14.6, 6.02, 11.3, 11.7, .30, ORANGE)
    p.box(0, -14.6, 6.20, 10.2, 10.6, .24, GREY)
    p.box(0, -13.4, 7.6, 7.4, 6.6, 2.8, WHITE, .75, .94)
    p.box(0, -10.35, 8.0, 6.7, .5, 1.1, GLASS, .5)
    for s in (-1, 1):
        p.box(s * 3.62, -12.2, 8.0, .4, 3.2, 1.0, GLASS, .5)
        p.box(s * 5.4, -11.2, 6.9, 3.4, 1.6, 1.2, WHITE, .75, .9)                   # the wings of the bridge
        p.loft([(-14.2, .08, .1, .3, s * 5.1, 6.9), (-15.2, .7, .1, .75, s * 5.1, 6.9), (-17.6, .7, .1, .75, s * 5.1, 6.9), (-18.6, .3, .1, .4, s * 5.1, 6.9)], ORANGE, .75, 8)      # boats
        p.box(s * 5.1, -16.4, 6.96, 1.0, 3.2, .12, WHITE)
        for y in (-14.8, -18.0):
            bar(p, (s * 4.3, y, 6.2), (s * 4.7, y, 8.0), .12, STEEL)
            bar(p, (s * 4.7, y, 8.0), (s * 5.5, y, 8.0), .12, STEEL)
    p.box(0, -13.4, 9.06, 7.0, 6.2, .16, NAVY)
    roundel(p, 0, -13.6, 9.16, 2.8)
    p.loft([(-17.2, 1.1, 2.4, 1.2, 0, 7.6), (-19.6, 1.0, 2.0, 1.2, 0, 7.6)], NAVY, .75, 8, 3.0)      # the funnel
    p.box(0, -18.4, 8.9, 2.24, 2.44, .7, ORANGE)
    p.box(0, -18.5, 9.9, 1.6, 1.6, .3, SMOKE)
    p.post(0, -16.6, 9.0, 14.6, .22, .10, WHITE)
    p.box(0, -16.6, 12.6, 3.4, .2, .2, WHITE)
    p.box(0, -16.4, 11.4, 2.2, .3, .6, SMOKE)
    p.box(0, -20.28, 4.9, 10.6, .16, .8, NAVY)              # a band and three doors in the wall behind
    for x, w in ((0, 2.6), (-3.4, 1.4), (3.4, 1.4)):
        p.box(x, -20.32, 3.0, w, .20, 2.2, SLATE)
    p.box(0, -22.0, 1.75, 9.4, 2.6, .3, GREY)           # the stern: a winch and its anchor
    p.box(0, -21.9, 2.4, 2.4, 1.4, 1.1, SLATE)
    for s in (-1, 1):
        p.box(s * 3.6, -22.2, 2.2, .7, .7, .7, SLATE)


def lander_x():
    """Theirs: a low, dark barge with two prongs, a wheelhouse out on one side, and rows of robots standing in the hold."""
    p = Part('lander_x')
    low = (.33, .35, .39)
    shell(p, [(16.0, 5.2, 5.8, -.6, 1.2), (-19.0, 5.2, 6.0, -.9, 1.1), (-23.0, 4.2, 5.2, -.1, 1.1)], low)
    for s in (-1, 1):                                    # the prongs, and between them the ramp
        p.solid([(s * x, y, z) for x, y, z in ((2.9, 15.6, -.6), (5.3, 15.6, -.6), (6.0, 15.6, 2.5), (2.9, 15.6, 2.5), (3.8, 23.6, .9), (4.3, 23.6, .9), (4.6, 23.6, 2.2), (3.6, 23.6, 2.2))],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], SHIP, .75)
        p.box(s * 4.1, 22.7, 2.2, 1.5, 1.8, .5, CRIMSON, .75, .8)
        wall(p, s * 5.6, -13.4, 15.6, 1.0, 2.5, .8, SHIP, RUST)
        for y in (12.0, 6.0, 0.0, -6.0, -12.0):
            p.box(s * 6.08, y, 1.5, .3, .9, 1.7, SMOKE)
    p.box(0, 1.2, 1.16, 10.4, 29.0, .22, DECK)
    p.solid([(x, y, z) for x, y, z in ((-2.9, 15.7, -.3), (2.9, 15.7, -.3), (2.9, 18.9, 3.4), (-2.9, 18.9, 3.4), (-2.9, 16.2, -.4), (2.9, 16.2, -.4), (2.9, 19.4, 3.3), (-2.9, 19.4, 3.3))],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], RUST, .75)
    for x in (-1.9, 0, 1.9):                             # its ribs
        bar(p, (x, 16.35, -.2), (x, 19.4, 3.25), .18, SMOKE)
    # who is on board: robots in rows, an eye each, and two crawlers under covers
    for i in range(4):
        for j in range(7):
            x, y = (i - 1.5) * 1.55, 13.4 - j * 1.75
            if i == 3 and j > 3:
                continue
            p.box(x, y, 2.05, .85, .70, 1.6, COAL, .75, .8)
            p.box(x, y + .05, 3.0, .52, .52, .44, SLATE)
            p.box(x, y + .33, 3.02, .36, .06, .16, EYE, 0.0)
    for x, y in ((-2.6, -3.2), (1.0, -3.6)):
        p.box(x, y, 2.0, 2.9, 4.6, 1.5, OCHRE, .75, .84)
        p.box(x, y, 2.9, 1.7, 2.6, .8, OCHRE, .75, .8)
        for s in (-1, 1):
            p.box(x + s * 1.35, y, 1.7, .7, 5.0, .9, SMOKE)
    # the wheelhouse stands out on the right, narrow and slanted
    p.solid([(x, y, z) for x, y, z in ((3.4, -5.4, 1.2), (6.3, -5.4, 1.2), (6.3, -13.6, 1.2), (3.4, -13.6, 1.2), (3.7, -7.4, 6.2), (6.0, -7.4, 6.2), (6.0, -12.8, 6.2), (3.7, -12.8, 6.2))],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], SHIP, .75)
    p.box(4.85, -6.85, 5.2, 2.0, .9, .7, (.75, .30, .12), .5)
    p.box(4.85, -10.1, 6.35, 2.7, 5.8, .34, CRIMSON)
    p.post(4.85, -10.6, 6.4, 10.4, .20, .10, SMOKE)
    p.box(4.85, -10.6, 9.0, .22, 3.2, .7, SMOKE)
    p.loft([(-14.0, .9, 1.5, 1.0, 4.6, 2.6), (-16.2, .8, 1.3, 1.0, 4.6, 2.6)], SMOKE, .75, 8, 3.0)
    # two places for guns: high over the stern, and on the left ahead of the hold
    p.box(0, -18.4, 2.0, 10.6, 8.0, 1.8, SHIP, .75, .92)
    p.box(0, -18.4, 2.98, 9.4, 7.0, .16, DECK)
    p.post(-.8, -18.4, 2.9, 4.2, 2.5, 2.2, STEEL, .75, 8)
    p.post(-.8, -18.4, 4.2, 4.34, 2.3, 2.3, RUST, .75, 8)
    p.post(-4.7, -8.6, 1.1, 3.5, 2.2, 1.9, STEEL, .75, 8)
    p.post(-4.7, -8.6, 3.5, 3.64, 2.0, 2.0, RUST, .75, 8)
    p.box(3.6, -20.4, 3.6, 2.0, 1.8, 1.1, SLATE)
    # their mark on the stern's deck: a pale diamond on dark red
    for r, c, z in ((2.1, CRIMSON, 3.10), (1.15, SAND, 3.16)):
        p.solid([(3.4 + r * a, -17.2 + r * b, z + o) for o in (0, -.1) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], c, .75)


def freighter(name, hull, belt, house, trim, loads, theirs):
    """A supply ship, 58 long: the bridge at the stern, three holds full of crates, two cranes between them. Slow, wide and worth sinking."""
    p = Part(name)
    shell(p, [(29.5, .5, 1.7, .6, 4.6), (25.0, 2.6, 4.4, -.8, 4.0), (18.0, 4.4, 5.6, -1.2, 3.3), (-20.0, 4.6, 5.8, -1.3, 3.1), (-27.5, 3.4, 5.2, -.2, 3.5)], hull)
    shell(p, [(29.2, 1.0, 1.30, 2.9, 3.5), (25.0, 3.80, 4.12, 2.5, 3.2), (18.0, 5.34, 5.62, 2.0, 2.7), (-20.0, 5.52, 5.82, 1.9, 2.6), (-27.4, 4.72, 5.12, 2.2, 2.9)], belt)      # a band of colour all round
    p.box(0, 1.0, 3.22, 10.6, 41.0, .22, DECK)
    for s in (-1, 1):                                    # the rail, higher at the bow
        p.box(s * 5.55, -1.0, 3.75, .22, 38.0, .9, house)
        p.solid([(s * x, y, z) for x, y, z in ((5.4, 18.0, 3.2), (5.7, 18.0, 3.2), (5.7, 18.0, 4.3), (5.4, 18.0, 4.3), (1.5, 29.0, 4.4), (1.8, 29.0, 4.4), (1.8, 29.0, 5.6), (1.5, 29.0, 5.6))],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], house, .75)
    p.box(0, 22.6, 4.3, 4.4, 5.0, 1.5, house, .75, .8)    # the forecastle and its winch
    p.box(0, 23.2, 5.4, 2.0, 1.4, .9, SLATE)
    # ---- three holds, each with its own pile
    rng = __import__('random').Random(name)
    for h, y0 in enumerate((13.6, 2.4, -8.8)):
        p.box(0, y0, 3.62, 9.0, 8.6, .8, SMOKE)
        p.box(0, y0, 3.98, 8.4, 8.0, .16, STEEL)
        for i in range(3):
            for j in range(2):
                for k in range(1 + int(rng.random() < .62)):
                    col = loads[rng.randrange(len(loads))]
                    x, y, z = (i - 1) * 2.72, y0 - 1.95 + j * 3.9, 5.28 + k * 2.42
                    p.box(x, y, z, 2.52, 3.62, 2.36, col)
                    for q in (-1.2, 0, 1.2):              # ribs, so that they read as containers
                        p.box(x, y + q, z, 2.60, .16, 2.40, tuple(c * .72 for c in col))
        if theirs and h == 1:                            # a gun where the third pile would be
            p.post(0, y0, 8.0, 10.0, 1.9, 1.6, STEEL, .75, 8)
    for y in (8.0, -3.2):                                # two cranes, their arms laid down along the ship
        p.post(0, y, 3.2, 12.6, .52, .40, trim, .75, 8)
        p.box(0, y, 12.6, 1.5, 1.5, 1.1, trim, .75, .8)
        bar(p, (0, y + .4, 12.4), (1.6, y + 8.4, 9.6), .22, trim)
        bar(p, (0, y, 13.4), (1.6, y + 8.4, 9.7), .06, SMOKE)
    # ---- the bridge
    p.box(0, -20.2, 6.0, 9.8, 7.0, 5.6, house, .75, .96)
    p.box(0, -19.8, 10.2, 8.6, 5.4, 2.8, house, .75, .94)
    p.box(0, -17.0, 10.5, 8.2, .22, 1.1, GLASS, .5)
    p.box(0, -19.8, 11.8, 10.4, 6.0, .34, trim)
    for s in (-1, 1):                                    # its wings, and boats under them
        p.box(s * 5.4, -18.6, 9.0, 2.0, 2.2, .3, house)
        p.loft([(-20.0, .12, .10, .40, s * 6.1, 7.4), (-21.0, .62, .10, .80, s * 6.1, 7.4), (-23.0, .62, .10, .80, s * 6.1, 7.4), (-24.0, .12, .10, .40, s * 6.1, 7.4)], ORANGE if not theirs else RUST, .75, 8)
        for z in (5.0, 7.0):
            for k in range(3):
                p.box(s * 4.86, -18.2 - k * 1.9, z, .14, .8, .8, SMOKE)
    p.loft([(-22.4, 1.3, 2.2, 2.2, 0, 14.0), (-25.0, 1.2, 2.0, 2.2, 0, 14.0)], belt, .75, 10, 3.0)
    p.box(0, -23.7, 16.1, 2.5, 2.7, .5, SMOKE)
    p.post(0, -18.6, 12.0, 17.6, .18, .10, WHITE if not theirs else SMOKE, .75, 6)
    p.box(0, -18.6, 15.2, 3.2, .18, .5, SMOKE)
    p.box(0, -25.6, 4.4, 8.0, 3.0, .3, DECK)
    if not theirs:
        roundel(p, 0, -19.8, 12.0, 2.2)
    else:
        for r, c, z in ((2.1, CRIMSON, 12.02), (1.15, SAND, 12.10)):
            p.solid([(r * a, -19.8 + r * b, z + o) for o in (0, -.1) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], c, .75)


def sub():
    """Theirs: long, black and round, with a tower, two periscopes and a stripe of rust. The periscopes are so long that they still look out of the water
    while everything else is under it (subs.gd: DEEP)."""
    BLACK, HULL, TOP = (.075, .085, .100), (.115, .130, .150), (.170, .185, .205)
    p = Part('sub')
    p.loft([(27.0, .10, .10, .10, 0, -.6), (25.5, 1.10, .90, 1.10, 0, -.6), (21.0, 2.10, 1.55, 2.10, 0, -.6), (12.0, 2.60, 1.80, 2.60, 0, -.6), (-10.0, 2.60, 1.80, 2.60, 0, -.6),
            (-19.0, 1.90, 1.40, 1.90, 0, -.5), (-25.0, .70, .60, .70, 0, -.3), (-27.5, .10, .10, .10, 0, -.2)], HULL, .75, 14, cols=[BLACK, HULL, HULL, HULL, BLACK, HULL, BLACK])
    p.box(0, 1.0, 1.16, 2.5, 38.0, .30, TOP)
    p.loft([(6.2, .15, 1.55, .2, 0, 2.4), (5.2, .95, 1.60, 1.3, 0, 2.6), (1.5, 1.10, 1.62, 1.3, 0, 2.6), (-2.0, .85, 1.55, 1.3, 0, 2.6), (-3.4, .10, 1.4, .2, 0, 2.5)], BLACK, .75, 12, 3.0)
    p.box(0, 3.2, 4.25, 1.5, 3.0, .20, TOP)
    for s in (-1, 1):
        p.slab([(s * .9, 3.6, 3.2, .16), (s * 3.6, 2.9, 3.2, .10), (s * 3.6, 1.6, 3.2, .10), (s * .9, 1.4, 3.2, .16)], HULL, .75)
        p.slab([(s * .5, -22.0, -.3, .20), (s * 3.4, -23.6, -.3, .12), (s * 3.4, -25.0, -.3, .12), (s * .5, -25.4, -.3, .20)], HULL, .75)
        p.box(s * 2.32, 2.0, -.05, .12, 26.0, .34, RUST)
        p.box(s * .8, 5.3, 3.6, .22, .12, .22, AMBER, 0.0)
    p.slab([(0, -22.0, .4, .24), (0, -23.4, 2.7, .14), (0, -25.4, 2.7, .14), (0, -25.6, .2, .24)], BLACK, .75, (1, 0, 0))
    p.post(.25, 2.6, 4.2, 9.6, .16, .13, STEEL, .75, 8)
    p.box(.25, 2.72, 9.65, .34, .40, .34, SMOKE)
    p.post(-.30, 1.5, 4.2, 8.9, .12, .10, STEEL, .75, 8)
    p.box(0, 11.0, 1.9, .7, 3.4, .9, TOP)                 # the gun before the tower
    p.tube(0, 2.0, 12.6, 16.0, .14, .11, SMOKE, .75, 8)


def crate():
    """2.4 wide, 2.2 high, standing on z = 0. The ring for its parachute is at z = 3.0."""
    p = Part('crate')
    p.box(0, 0, .14, 2.5, 2.5, .28, (.62, .44, .25))
    p.box(0, 0, 1.22, 2.3, 2.3, 1.9, (1.0, .88, .62))
    for s in (-1, 1):                                    # corner posts and straps
        for q in (-1, 1):
            p.box(s * 1.14, q * 1.14, 1.22, .22, .22, 1.96, (.62, .44, .25))
        p.box(s * .55, 0, 1.22, .24, 2.40, 1.98, ORANGE)
    p.box(0, 0, 1.22, 2.40, .24, 1.98, WHITE)
    for s in (-1, 1):
        for q in (-1, 1):
            bar(p, (s * .95, q * .95, 2.2), (0, 0, 2.95), .035, SMOKE, .75)
    p.post(0, 0, 2.88, 3.04, .16, .16, STEEL, .75, 6)


def banner(name, picture):
    """A pole 16 high and a flag of 9 x 6 in the wind, made of cells like a small picture. It hangs a little to one side, so that it shows
    from above as well. picture(u, v): the colour at u (0 = the pole, 1 = the far end) and v (0 = the lower edge, 1 = the upper one)."""
    p = Part(name)
    p.post(0, 0, 0, .5, .9, .7, (.52, .51, .48), .75, 8)
    p.post(0, 0, .5, 16.0, .20, .13, WHITE, .75, 8)
    p.post(0, 0, 16.0, 16.5, .34, .05, AMBER, .75, 8)
    n, m = 24, 16
    wide, high = 9.0, 6.0

    def spot(i, j, off):
        u, v = i / n, j / m
        wave = math.sin(u * 7.4 + v * .8) * .62 * u ** .6
        lean = (1 - v) * (.18 + .82 * u) * 3.6           # the lower edge is blown out sideways
        return (wave + lean + off, .16 + wide * u - .25 * math.sin(u * 7.4) ** 2 * u, 9.7 + high * v * (1 - .10 * u) - 1.1 * u ** 2)

    for off, turned in ((.05, False), (-.05, True)):
        vs = [[p.bm.verts.new(spot(i, j, off)) for j in range(m + 1)] for i in range(n + 1)]
        for i in range(n):
            for j in range(m):
                q = [vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]]
                p.face(q[::-1] if turned else q, picture((i + .5) / n, (j + .5) / m), .75)


def ours(u, v):
    """Haven's orange disc in a white ring, on blue."""
    d = math.hypot((u - .5) * 9.0, (v - .5) * 6.0)
    if d < 1.45:
        return ORANGE
    if d < 2.35:
        return WHITE
    return SKYB if abs(v - .5) < .33 else WHITE


def theirs(u, v):
    """A pale diamond on dark red, black above and below."""
    d = abs(u - .5) * 9.0 / 1.35 + abs(v - .5) * 6.0
    if d < 1.1:
        return CRIMSON
    if d < 2.3:
        return SAND
    return CRIMSON if abs(v - .5) < .31 else SMOKE


def make_all():
    lander()
    lander_x()
    freighter('freighter', NAVY, ORANGE, WHITE, AMBER, ((.86, .47, .16), (.30, .50, .66), (.88, .86, .78), (.36, .52, .36)), False)
    freighter('freighter_x', (.21, .22, .25), CRIMSON, (.44, .44, .46), RUST, ((.42, .16, .15), (.34, .34, .30), (.52, .42, .22), (.27, .29, .33)), True)
    sub()
    crate()
    banner('flag', ours)
    banner('flag_x', theirs)
