"""The sea fight: GREAT AUK, the last battleship, with everything on her that turns; BEHEMOTH, theirs; a torpedo boat and a torpedo plane.
Written to a file of their own (game/data/dread.bin.gz): blender -b --factory-startup -P tools/models.py -- dread

Metres, drawn at size 1. The ships' water lies at z = 0, midships at y = 0, the bow points forward (y). Turrets, barrels and mounts turn about 0, 0, 0
(game/flagship.gd says where they sit: BIG, FIVES, QUADS there are the same places as here)."""
import math

from shapes import (AMBER, COAL, CRIMSON, DECK, GLASS, GLOW, NAVY, OCHRE, ORANGE, RUST, SAND, SLATE, SMOKE, STEEL, WHITE, Part, bar, roundel)

PALE, MIST, BLUE, INK = (.72, .77, .82), (.55, .62, .69), (.27, .41, .58), (.10, .16, .29)
TEAK, TEAK2, IRON, BOOT, RED = (.60, .47, .33), (.52, .40, .28), (.30, .33, .38), (.09, .10, .13), (.47, .13, .12)
BIG = ((84.0, 9.4), (62.0, 14.6), (-72.0, 8.8))                                      # where the three turrets stand: y, z
FIVES = ((36.0, 8.0), (21.0, 12.2), (3.0, 8.0), (-13.0, 12.2), (-29.0, 8.0))          # the secondary guns, on both sides at x = 13.4 (low) and 10.6 (high)
QUADS = ((10.2, 48.0, 8.2), (6.4, 6.0, 16.2), (6.4, -22.0, 16.2), (9.4, -48.0, 7.9))      # light flak: x (both sides), y, z


def between(y, table):
    """Straight lines through (y, value) from the bow to the stern."""
    if y >= table[0][0]:
        return table[0][1]
    for (a, u), (b, v) in zip(table[:-1], table[1:]):
        if a >= y >= b:
            return u + (v - u) * (a - y) / (a - b)
    return table[-1][1]


def hull(p, ys, wide, water, deck, stem, rows, paint, lean=1.0, planks=(TEAK, TEAK2)):
    """Both sides of a ship as a net of small faces, so that each can have a colour of its own. stem(z): how far forward the bow reaches at this height;
    paint(y, z, s): the colour there. lean < 1 bends the sides so that the ship widens late."""
    top = [between(y, deck) for y in ys]
    grid = {}
    for s in (-1, 1):
        for i, y in enumerate(ys):
            for k, r in enumerate(rows):
                z = r if r <= 0 else top[i] * r
                f = 0 if r <= 0 else r ** lean
                w, b = between(y, water), between(y, wide)
                x = (w + (b - w) * f) * (1.0 if r >= 0 else .86)
                yy = y
                if i == 0:
                    x, yy = .16, stem(z)
                elif y > stem(z) - 4:                    # behind the stem, not in front of it
                    yy = stem(z) - 4 - .6 * i
                    x = min(x, .5 + .3 * i)
                grid[s, i, k] = p.bm.verts.new((s * x, yy, z))
        for i in range(len(ys) - 1):
            for k in range(len(rows) - 1):
                q = [grid[s, i, k], grid[s, i, k + 1], grid[s, i + 1, k + 1], grid[s, i + 1, k]]
                for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (i + k) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])):
                    c = sum((v.co for v in t), t[0].co * 0) / 3
                    p.face(t if s > 0 else t[::-1], paint(c.y, c.z, s), .75)
    n = len(ys) - 1
    for k in range(len(rows) - 1):                       # the stern
        p.face([grid[-1, n, k], grid[1, n, k], grid[1, n, k + 1], grid[-1, n, k + 1]], paint(ys[-1], (grid[1, n, k].co.z + grid[1, n, k + 1].co.z) / 2, 0), .75)
    last = len(rows) - 1
    for i in range(n):                                   # the deck, in planks of two browns
        a = [grid[-1, i, last], grid[1, i, last], grid[1, i + 1, last], grid[-1, i + 1, last]]
        p.face(a[::-1], planks[i % 2], .75)
    return top


def dazzle(y, z, s):
    """The paint of a ship that wants to be hard to aim at: stripes that run against each other. The two sides are different."""
    if z < .9:
        return RED
    if z < 1.7:
        return BOOT
    k = y * (1.0 if s > 0 else -1.0)
    if y > 104:
        return INK if (y - 104) * .55 + z * 1.2 < 14 else WHITE
    if y > 40:
        return (WHITE, BLUE, PALE, INK)[int((y + z * 3.4) / 11.0) % 4]
    if y > -30:
        return (PALE, INK, WHITE, MIST)[int((k - z * 2.6 + 90) / 13.0) % 4]
    if y > -96:
        return (BLUE, WHITE, INK, PALE)[int((y * .8 + z * 4.2 + 200) / 12.0) % 4]
    return INK if (y + 96) * -.5 + z * 1.6 > 17 else PALE


def house(p, y0, y1, half, z0, z1, col, top=.96, roof=None, ports=0):
    """A deckhouse with a lighter roof, doors and round windows."""
    y, ln = (y0 + y1) / 2, y0 - y1
    p.box(0, y, (z0 + z1) / 2, half * 2, ln, z1 - z0, col, .75, top)
    p.box(0, y, z1 + .1, half * 2 * top + .5, ln * top + .5, .22, roof or MIST)
    for s in (-1, 1):
        for i in range(ports):
            q = y0 - ln * (i + .5) / ports
            p.box(s * (half * (1 + top) / 2 + .03), q, z0 + (z1 - z0) * .58, .16, .62, .62, SMOKE)
            if i % 4 == 1:
                p.box(s * (half * (1 + top) / 2 + .10), q + ln / ports * .5, z0 + 1.15, .18, 1.0, 2.1, IRON)


def rail(p, pts, h=1.1, col=PALE):
    for a, b in zip(pts[:-1], pts[1:]):
        for z in (h, h * .5):
            bar(p, (a[0], a[1], a[2] + z), (b[0], b[1], b[2] + z), .045, col)
        bar(p, a, (a[0], a[1], a[2] + h), .05, col)


def tub(p, x, y, z, r=2.5, col=PALE):
    """Where a light gun stands: a round shield."""
    n = 10
    ring = [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n)) for i in range(n)]
    p.post(x, y, z - .5, z, r * .8, r, col, .75, n)
    pts = [(x + r * c, y + r * s, z) for c, s in ring] + [(x + r * c, y + r * s, z + 1.15) for c, s in ring] + [(x + r * .9 * c, y + r * .9 * s, z + 1.15) for c, s in ring] + [(x + r * .9 * c, y + r * .9 * s, z) for c, s in ring]
    p.solid(pts, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(3) for i in range(n)], col, .75)


def boat(p, x, y, z, ln=9.0):
    p.loft([(y + ln * .5, .1, .1, .3, x, z), (y + ln * .3, 1.0, .1, .9, x, z), (y - ln * .4, 1.1, .1, .9, x, z), (y - ln * .5, .8, .1, .6, x, z)], WHITE, .75, 8, cols=[ORANGE, WHITE, WHITE])
    p.box(x, y - .4, z + .14, 1.6, ln * .66, .14, ORANGE)


def flags(p, a, b, cols, w=1.35):
    """A line of signal flags from a to b."""
    n = len(cols)
    bar(p, a, b, .05, SMOKE)
    for i, c in enumerate(cols):
        t = (i + .8) / (n + .6)
        x, y, z = (a[k] + (b[k] - a[k]) * t for k in range(3))
        p.box(x, y - .75, z - .1, .10, 1.5, w, c)
        p.box(x, y - .75, z - .1, .12, .45, w * .98, WHITE if c != WHITE else NAVY)


def auk():
    p = Part('auk')
    ys = [140, 131, 124, 117, 110, 103, 96, 89, 82, 75, 68, 61, 54, 47, 40, 33, 26, 19, 12, 5, -2, -9, -16, -23, -30, -37, -44, -51, -58, -65, -72, -79, -86, -93, -100, -107, -114, -121, -127, -132, -136, -138]
    wide = [(140, .3), (124, 5.2), (110, 8.6), (96, 11.4), (80, 14.0), (60, 16.0), (30, 17.0), (-44, 17.0), (-80, 15.8), (-107, 13.4), (-127, 10.6), (-138, 7.6)]
    water = [(140, .1), (128, .3), (110, 3.4), (96, 6.6), (80, 10.4), (60, 14.2), (30, 16.6), (-44, 16.8), (-80, 15.0), (-107, 11.4), (-127, 7.4), (-138, 5.0)]
    deck = [(140, 13.6), (110, 11.0), (84, 9.2), (56, 8.0), (20, 7.4), (-40, 7.2), (-138, 7.4)]
    hull(p, ys, wide, water, deck, lambda z: 129.5 + 10.5 * (max(z, 0) / 13.6) ** 1.25, (-4.0, 0.0, .09, .20, .36, .52, .68, .84, 1.0), dazzle, 1.35)
    for s in (-1, 1):                                    # a bulwark at the bow, anchors, hawse pipes, the armour belt's upper edge
        for a, b in ((131, 117), (117, 103)):
            q = [(between(y, wide), y, between(y, deck)) for y in (a, b)]
            p.solid([(s * (x - d), y, z + h) for d in (0, .3) for (x, y, z) in q for h in (0, 1.2)], [[0, 2, 3, 1], [4, 6, 7, 5], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6]], WHITE, .75)
        p.box(s * 6.6, 116.0, 8.0, .7, 2.6, 3.0, BOOT)
        p.box(s * 6.9, 116.0, 6.8, .7, 3.4, .8, BOOT)
        bar(p, (s * 2.4, 98.0, 10.6), (s * 3.2, 122.0, 12.2), .22, IRON)              # the chains
        for y in range(-60, 60, 6):                      # portholes
            p.box(s * 17.05, y, 5.6, .12, .55, .55, SMOKE)
        rail(p, [(s * between(y, wide) * .985, y, between(y, deck)) for y in (103, 92, 81, 70, 58)])
        rail(p, [(s * between(y, wide) * .985, y, between(y, deck)) for y in (-56, -68, -80, -92, -104, -116, -128, -137)])
    p.box(0, 122.0, 12.7, 2.6, 2.0, 1.2, IRON)           # capstans, hatches, the breakwater
    p.post(-2.4, 97.0, 10.2, 11.4, .8, .7, IRON, .75, 10)
    p.post(2.4, 97.0, 10.2, 11.4, .8, .7, IRON, .75, 10)
    for s in (-1, 1):
        p.solid([(s * x, y, z) for x, y, z in ((0, 101.5, 10.3), (9.2, 95.5, 10.0), (0, 101.5, 12.3), (9.2, 95.5, 11.2), (0, 101.0, 10.3), (9.2, 95.0, 10.0), (0, 101.0, 12.3), (9.2, 95.0, 11.2))],
                [[0, 1, 3, 2], [4, 5, 7, 6], [2, 3, 7, 6], [0, 1, 5, 4], [1, 3, 7, 5], [0, 2, 6, 4]], PALE, .75)
        for y, w in ((104.0, 1.6), (-58.0, 2.2), (-90.0, 2.0)):
            p.box(s * 4.2, y, between(y, deck) + .35, w, 2.2, .8, PALE)
    # ---- the barbettes, and what stands between them
    for (y, z), r in zip(BIG, (8.4, 8.4, 8.4)):
        p.post(0, y, between(y, deck) - .6, z, r, r, PALE, .75, 20)
        p.post(0, y, z - .5, z + .02, r + .35, r + .35, INK, .75, 20)
    house(p, 54, -54, 11.2, 7.0, 11.6, PALE, .97, MIST, 18)
    house(p, 45, -46, 8.4, 11.6, 15.8, WHITE, .97, MIST, 15)
    for s in (-1, 1):                                    # platforms the high mounts stand on, out over the side
        for y, z in FIVES:
            if z > 10:
                p.box(s * 10.6, y, 11.7, 6.6, 7.4, .5, MIST)
                bar(p, (s * 13.2, y, 11.6), (s * 11.4, y, 7.4), .35, PALE)
            p.post(s * (13.4 if z < 10 else 10.6), y, z - 1.0, z + .02, 2.7, 2.6, INK, .75, 12)
        for x, y, z in QUADS:
            tub(p, s * x, y, z)
    # ---- the bridge: an armoured round tower, three decks round it, and the long neck with the director on top
    p.post(0, 43.0, 15.6, 21.4, 3.5, 3.3, INK, .75, 14)
    p.box(0, 46.2, 20.3, 4.6, .5, .5, GLASS, .5)
    house(p, 41, 25, 6.4, 15.8, 19.8, PALE, .96, MIST, 4)
    house(p, 39.6, 26, 5.6, 19.8, 23.4, WHITE, .96, INK, 3)
    p.box(0, 39.7, 22.0, 9.8, .4, 1.5, GLASS, .5)
    for s in (-1, 1):
        p.box(s * 5.62, 36.4, 22.0, .4, 5.0, 1.5, GLASS, .5)
        p.box(s * 7.6, 37.4, 20.3, 5.4, 3.2, .4, MIST)     # the bridge's wings, a lamp on each
        p.box(s * 10.1, 37.4, 21.1, .3, 3.2, 1.3, WHITE)
        p.post(s * 9.0, 37.4, 20.5, 21.7, .25, .25, IRON, .75, 8)
        p.tube(s * 9.0, 22.2, 36.9, 37.9, .62, .62, IRON, .75, 10, None)
        p.tube(s * 9.0, 22.2, 37.85, 38.0, .54, .54, GLOW, 0.0, 10)
    p.box(0, 33.0, 26.6, 7.4, 7.6, 6.2, PALE, .75, .84)
    p.box(0, 36.75, 27.6, 5.6, .4, 1.2, GLASS, .5)
    p.box(0, 33.0, 30.0, 8.2, 8.2, .4, INK)
    p.post(0, 32.6, 30.0, 40.6, 2.7, 2.0, WHITE, .75, 12)
    for z in (33.0, 36.4):
        p.box(0, 32.6, z, 6.0, 5.6, .35, MIST)
        rail(p, [(-3, 35.4, z + .1), (3, 35.4, z + .1), (3, 29.8, z + .1), (-3, 29.8, z + .1), (-3, 35.4, z + .1)], .9)
    p.box(0, 32.6, 41.0, 6.4, 6.4, .5, INK)
    p.box(0, 32.8, 42.8, 4.6, 5.2, 3.2, PALE, .75, .86)    # the director with its long arms: the rangefinder
    p.box(0, 33.6, 43.0, 13.4, 1.5, 1.4, PALE)
    for s in (-1, 1):
        p.box(s * 6.4, 34.4, 43.0, 1.0, .3, .9, GLASS, .5)
    p.post(0, 31.4, 44.4, 46.6, .45, .35, IRON, .75, 8)
    # ---- two funnels, leaning back a little, with black caps; steam pipes, sirens
    for y, z1 in ((12.0, 32.0), (-15.0, 30.6)):
        p.box(0, y, 17.4, 9.6, 12.4, 3.4, PALE, .75, .86)
        n, ring = 16, []
        for z, w, ln, off in ((18.6, 3.3, 5.2, 0), (z1 - 3.4, 3.0, 4.7, -1.4), (z1 - 3.4, 3.3, 5.0, -1.4), (z1, 3.2, 4.8, -1.8)):
            ring.append([(w * math.cos(2 * math.pi * i / n), y + off + ln * math.sin(2 * math.pi * i / n), z) for i in range(n)])
        p.solid(ring[0] + ring[1], [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n)), list(range(n, 2 * n))], WHITE, .75)
        p.solid(ring[2] + ring[3], [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n)), list(range(n, 2 * n))], INK, .75)
        p.box(0, y - .8, z1 - 5.6, 6.6, 9.2, 1.5, ORANGE)      # Haven's band
        for s in (-1, 1):
            bar(p, (s * 2.4, y + 4.4, 18.8), (s * 2.2, y + 3.4, z1 + 1.0), .24, MIST)
            p.box(s * 3.4, y + 1.0, z1 - 8.5, .5, 2.4, .35, IRON)
    # ---- the after tower with a second director, the mainmast and its flags
    p.box(0, -34.0, 19.6, 7.8, 9.0, 7.6, PALE, .75, .84)
    p.post(0, -34.0, 23.2, 29.0, 2.0, 1.7, WHITE, .75, 12)
    p.box(0, -34.0, 29.3, 5.4, 5.4, .4, INK)
    p.box(0, -34.0, 30.9, 3.8, 4.4, 2.8, PALE, .75, .86)
    p.box(0, -34.6, 31.1, 10.0, 1.2, 1.1, PALE)
    p.post(0, -25.0, 15.8, 47.5, .62, .24, INK, .75, 8)
    for s in (-1, 1):
        bar(p, (s * 3.8, -30.0, 15.8), (0, -25.2, 37.0), .24, INK)
    for z, w in ((39.5, 12.0), (44.0, 7.0)):
        p.box(0, -25.0, z, w, .3, .3, INK)
    flags(p, (5.8, -25.0, 39.4), (8.0, -20.0, 17.6), (CRIMSON, AMBER, NAVY, WHITE, ORANGE, CRIMSON, AMBER))
    flags(p, (-5.8, -25.0, 39.4), (-8.0, -20.0, 17.6), (NAVY, ORANGE, WHITE, CRIMSON, AMBER, NAVY))
    p.box(.1, -27.9, 46.2, .12, 5.4, 3.0, ORANGE)        # and the ensign: orange with a white disc
    for d in (-.02, .22):
        p.box(d, -27.9, 46.2, .04, 1.7, 1.7, WHITE)
    bar(p, (0, 33.0, 46.0), (0, -25.0, 47.0), .06, SMOKE)      # the long aerial
    for s in (-1, 1):                                    # boats and their cranes between the funnels
        for y in (-2.0, -26.5):
            boat(p, s * 6.0, y, 17.4)
        p.post(s * 3.9, -5.0, 15.8, 24.0, .34, .22, INK, .75, 8)
        bar(p, (s * 3.9, -5.0, 23.6), (s * 7.4, 3.0, 20.6), .2, INK)
        for y in (50.0, -51.0):                          # life rafts against the walls
            for k in range(3):
                p.box(s * 11.6, y - k * 2.0 * (1 if y > 0 else -1), 9.4, .5, 1.6, 2.2, ORANGE if k % 2 else OCHRE)
        p.box(s * 2.4, -95.0, 7.9, 2.4, 3.6, .9, MIST)
    # ---- the stern: a round pad for the jump jet, a crane, a gun tub on each quarter
    n = 24
    for r, c, z in ((10.6, IRON, 7.62), (9.2, WHITE, 7.70), (8.5, IRON, 7.76), (3.2, ORANGE, 7.82), (2.1, IRON, 7.88)):
        p.post(0, -113.0, 7.3, z, r, r, c, .75, n)
    p.post(0, -134.0, 7.2, 12.6, .7, .5, INK, .75, 8)
    bar(p, (0, -134.0, 12.2), (5.6, -127.0, 16.4), .3, INK)
    for s in (-1, 1):
        tub(p, s * 7.6, -130.0, 7.9, 2.3)

    # ---- a turret: long, low and broken into planes like a helmet, three ports in its face
    p = Part('auk_turret')
    side = [(-5.6, 9.6), (5.6, 9.6), (7.4, 5.2), (7.4, -6.4), (5.2, -9.4), (-5.2, -9.4), (-7.4, -6.4), (-7.4, 5.2)]
    top = [(-4.8, 6.6), (4.8, 6.6), (6.5, 3.8), (6.5, -6.2), (4.7, -8.8), (-4.7, -8.8), (-6.5, -6.2), (-6.5, 3.8)]
    k = len(side)
    p.post(0, 0, -.6, .5, 7.7, 7.5, IRON, .75, 20)
    p.solid([(x, y, .4) for x, y in side] + [(x, y, 4.9 if y > 0 else 5.3) for x, y in top], [list(range(k)), list(range(k, 2 * k))] + [[i, (i + 1) % k, k + (i + 1) % k, k + i] for i in range(k)], PALE, .75)
    p.box(0, -1.6, 5.24, 11.4, 12.6, .22, MIST)
    for s in (-1, 1):
        p.box(s * 7.6, -4.6, 3.6, 2.0, 2.4, 1.5, PALE)     # the ears of its own rangefinder
        p.box(s * 8.65, -4.6, 3.6, .16, 1.5, .8, GLASS, .5)
        p.box(s * 5.3, -7.0, 5.7, 1.4, 1.8, .9, IRON)
        p.box(s * 7.0, .6, 2.6, .5, 9.0, 1.4, BLUE)
    for x in (-3.5, 0, 3.5):
        p.box(x, 8.4, 2.5, 2.5, 2.2, 2.6, SMOKE)
    p.box(0, -9.35, 2.6, 2.0, .3, 2.6, IRON)
    roundel(p, 0, -2.2, 5.34, 3.4)

    p = Part('auk_barrel')                               # its breech lies at 0: it slides back when it fires
    p.tube(0, 0, -.6, 2.2, 1.02, .98, SMOKE, .75, 12)      # the leather sleeve
    p.tube(0, 0, 2.2, 8.0, .84, .74, MIST, .75, 12)
    p.tube(0, 0, 8.0, 17.4, .70, .50, PALE, .75, 12)
    p.tube(0, 0, 17.0, 18.0, .62, .62, INK, .75, 12)
    p.tube(0, 0, 17.92, 18.06, .36, .36, BOOT, .75, 10)

    p = Part('auk_five')
    p.post(0, 0, -.2, .5, 2.4, 2.3, IRON, .75, 14)
    p.box(0, -.5, 1.9, 4.4, 5.0, 3.0, PALE, .75, .84)
    p.box(0, -.8, 3.5, 3.0, 3.0, .3, MIST)
    p.box(-1.1, .2, 3.9, .8, .9, .7, IRON)
    for x in (-.85, .85):
        p.box(x, 1.9, 2.2, .9, 1.0, 1.5, SMOKE)
        p.tube(x, 2.2, 2.2, 7.4, .24, .17, MIST, .75, 8)

    p = Part('auk_quad')                                 # four light barrels
    p.post(0, 0, -.2, .8, .9, .7, IRON, .75, 10)
    p.box(0, -.3, 1.2, 1.9, 1.7, .9, MIST)
    for x in (-.6, -.22, .22, .6):
        p.tube(x, 1.5, .4, 3.4, .10, .07, SMOKE, .75, 6)
        p.tube(x, 1.5, 3.1, 3.5, .13, .13, SMOKE, .75, 6)
    p.box(0, .5, 1.5, 2.6, .16, 1.5, PALE)

    p = Part('auk_dish')                                 # a mattress of a radar, turning about 0, 0
    p.post(0, 0, 0, 1.0, .4, .3, IRON, .75, 8)
    for z in (1.2, 2.2, 3.2, 4.2):
        p.box(0, .2, z, 7.4, .18, .18, IRON)
    for x in range(-3, 4):
        p.box(x * 1.2, .2, 2.7, .16, .18, 3.3, IRON)
        p.box(x * 1.2, .75, 2.7, .10, .9, .10, AMBER)
    p.box(0, -.4, 2.7, 1.2, .8, 1.6, PALE)


# ---------------------------------------------------------------- theirs

GUN, DUSK, ASH, BLOOD, EMBER = (.21, .22, .27), (.14, .14, .18), (.33, .33, .38), (.52, .08, .10), (1.9, .30, .14)
BEH = ((98.0, 11.6), (72.0, 17.6), (-66.0, 17.0), (-94.0, 11.0))      # her four turrets: y, z


def behemoth():
    """Darker, longer and uglier: a ram for a bow, sides that lean in, a tower like a pile of knives."""
    p = Part('behemoth')
    ys = [146, 138, 130, 121, 112, 102, 92, 82, 72, 60, 48, 36, 24, 12, 0, -12, -24, -36, -48, -60, -72, -84, -96, -108, -120, -130, -138, -144]
    wide = [(146, .3), (121, 6.0), (92, 11.6), (60, 15.4), (12, 17.0), (-60, 16.6), (-108, 13.4), (-144, 8.0)]
    water = [(146, .6), (138, 2.6), (112, 9.2), (82, 15.4), (48, 19.8), (0, 21.0), (-60, 20.0), (-108, 15.6), (-144, 9.4)]
    deck = [(146, 9.4), (112, 10.8), (60, 10.6), (0, 9.8), (-144, 9.4)]

    def paint(y, z, s):
        if z < .8:
            return BLOOD
        if z < 1.6:
            return BOOT
        if y > 124:
            return DUSK
        return (GUN, ASH, GUN, DUSK)[int((y * .5 + z * 5.0 + 200) / 15.0) % 4]
    hull(p, ys, wide, water, deck, lambda z: 146 - .55 * max(z, 0), (-4.0, 0.0, .10, .22, .42, .62, .82, 1.0), paint, .9, ((.17, .17, .20), (.20, .20, .24)))
    for s in (-1, 1):
        for k in range(16):                              # a row of red lights along her side
            y = 84 - k * 11
            p.box(s * (between(y, wide) * .62 + between(y, water) * .38 + .15), y, 6.6, .3, 2.6, .5, EMBER if k % 3 else BLOOD, 0.0 if k % 3 else .75)
        p.box(s * 5.4, 124.0, 7.4, .8, 3.0, 3.4, BOOT)
        for y in (30.0, 8.0, -14.0, -36.0):              # her secondary guns are part of her
            p.box(s * 14.4, y, 11.0, 5.0, 7.0, 3.4, ASH, .75, .7)
            for o in (-.8, .8):
                p.tube(s * 14.4 + o, 11.4, y + 2.4, y + 9.0, .3, .22, SMOKE, .75, 8)
    for y, z in BEH:
        p.post(0, y, between(y, deck) - .6, z, 8.8, 8.8, ASH, .75, 12)
        p.post(0, y, z - .5, z + .02, 9.2, 9.2, BLOOD, .75, 12)
    house(p, 56, -50, 11.4, 9.6, 15.4, GUN, .86, ASH, 0)
    house(p, 48, -40, 8.4, 15.4, 20.8, ASH, .86, DUSK, 0)
    # the tower: each storey a little smaller and turned against the one below
    z, w = 20.8, 7.6
    for k in range(6):
        h, y = 5.0 - k * .3, 34.0 - k * .9
        p.solid([(s * w * a, y + b, z + (h if t else 0)) for t in (0, 1) for s, a, b in ((-1, 1 - .16 * t, -6.4 + k * .5), (1, 1 - .16 * t, -6.4 + k * .5), (1, .72 - .16 * t, 5.6 - k * .45), (0, 0, 8.6 - k * .7 - 1.0 * t), (-1, .72 - .16 * t, 5.6 - k * .45))],
                [[4, 3, 2, 1, 0], [5, 6, 7, 8, 9]] + [[i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i] for i in range(5)], (GUN, ASH)[k % 2], .75)
        for s in (-1, 1):
            p.box(s * w * .44, y + 6.4 - k * .55, z + h * .62, w * .62, .5, .8, EMBER if k in (1, 3, 5) else BOOT, 0.0 if k in (1, 3, 5) else .75)
            bar(p, (s * w * .8, y - 3.0, z + h), (s * (w + 3.0 - k * .3), y - 3.0, z + h + 1.6), .3, DUSK)
        z += h
        w *= .86
    p.box(0, 29.0, z + 1.6, 12.6, 2.0, 2.0, BLOOD)
    p.post(0, 27.0, z, z + 16.0, .7, .2, DUSK, .75, 8)
    for q, ln in ((z + 6.0, 9.0), (z + 10.5, 6.0)):
        p.box(0, 27.0, q, ln, .4, .4, DUSK)
        for s in (-1, 1):
            p.box(s * ln * .45, 27.0, q + 1.0, .3, .3, 2.2, DUSK)
    for y, h in ((8.0, 35.0), (-12.0, 33.0)):            # two raked funnels, glowing inside
        p.solid([(s * a, y + b, c) for s, a, b, c in ((-1, 3.8, 6.4, 20.0), (1, 3.8, 6.4, 20.0), (1, 3.8, -6.4, 20.0), (-1, 3.8, -6.4, 20.0), (-1, 3.0, 1.0, h), (1, 3.0, 1.0, h), (1, 3.0, -8.4, h), (-1, 3.0, -8.4, h))],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], GUN, .75)
        p.box(0, y - 3.7, h - .2, 4.6, 7.4, .5, BLOOD)
        p.box(0, y - 3.7, h + .1, 3.4, 6.0, .16, EMBER, 0.0)
    p.box(0, -34.0, 24.4, 8.8, 10.0, 7.4, ASH, .75, .8)
    p.post(0, -34.0, 28.0, 40.0, 1.4, .5, DUSK, .75, 8)
    p.box(0, -34.0, 34.0, 10.0, 1.0, 3.0, DUSK)
    for s in (-1, 1):                                    # flak in armoured cups, pipes, launchers with their mouths open, plates like scales
        for y, x, z in ((44.0, 9.8, 15.8), (22.0, 9.8, 15.8), (0.0, 9.8, 15.8), (-22.0, 9.8, 15.8), (-44.0, 9.0, 15.8), (84.0, 9.4, 11.0), (-80.0, 11.0, 10.2)):
            tub(p, s * x, y, z, 2.3, ASH)
            for o in (-.5, .5):
                bar(p, (s * x + o, y, z + .8), (s * (x + 2.6) + o, y + 1.2, z + 2.6), .13, SMOKE)
        for k in range(7):
            p.solid([(s * x, y - k * 14.0, z) for x, y, z in ((11.2, 50.0, 9.9), (13.6, 48.0, 9.9), (13.6, 40.0, 9.9), (11.2, 38.0, 9.9), (10.0, 49.0, 14.8), (11.2, 47.0, 14.6), (11.2, 41.0, 14.6), (10.0, 39.0, 14.8))],
                    [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], (GUN, ASH)[k % 2], .75)
        bar(p, (s * 6.0, 26.0, 21.2), (s * 5.4, -26.0, 21.2), .5, DUSK)
        bar(p, (s * 7.2, 26.0, 21.0), (s * 6.8, -26.0, 21.0), .3, BLOOD)
        for y in (112.0, 118.0):
            p.box(s * 3.4, y, 11.3, 1.6, 1.6, 1.0, ASH)
    p.solid([(x, y, z) for x, y, z in ((-7.0, 107.0, 10.7), (7.0, 107.0, 10.7), (0, 116.0, 10.9), (-7.0, 107.0, 12.6), (7.0, 107.0, 12.6), (0, 116.0, 13.0))], [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], GUN, .75)
    for x in (-3.0, -1.0, 1.0, 3.0):                     # a rack of rockets between the funnels
        p.tube(x, 23.4, -4.0, 4.0, .8, .8, DUSK, .75, 8, EMBER)
    for r, c, zz in ((5.6, BLOOD, 10.0), (3.2, SAND, 10.08)):      # their mark on the stern
        p.solid([(r * a, -124.0 + r * b, zz + o) for o in (0, -.4) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], c, .75)

    p = Part('beh_turret')
    side = [(-3.6, 11.0), (3.6, 11.0), (8.4, 2.0), (6.8, -9.6), (-6.8, -9.6), (-8.4, 2.0)]
    k = len(side)
    p.post(0, 0, -.6, .5, 8.2, 8.0, DUSK, .75, 12)
    p.solid([(x, y, .4) for x, y in side] + [(x * .66, y * .66 - .8, 6.0) for x, y in side], [list(range(k)), list(range(k, 2 * k))] + [[i, (i + 1) % k, k + (i + 1) % k, k + i] for i in range(k)], GUN, .75)
    p.box(0, -2.4, 6.1, 6.4, 8.0, .3, BLOOD)
    for s in (-1, 1):
        p.box(s * 5.4, 4.2, 4.4, .5, 1.8, .5, EMBER, 0.0)
        p.tube(s * 2.4, 2.8, 6.0, 9.6, 1.5, 1.3, DUSK, .75, 10)
        p.tube(s * 2.4, 2.8, 9.6, 27.0, 1.0, .72, ASH, .75, 12)
        p.tube(s * 2.4, 2.8, 26.4, 28.0, .92, .92, BOOT, .75, 12)


def stinger():
    """A torpedo boat: 26 m, half of it out of the water, two tubes and an engine far too big for it."""
    p = Part('stinger')
    p.loft([(13.5, .1, .15, .3, 0, 2.6), (9.0, 1.7, .2, 1.8, 0, 2.1), (1.0, 2.9, .2, 2.0, 0, 1.6), (-11.0, 2.8, .2, 1.7, 0, 1.3), (-12.5, 2.5, .2, 1.2, 0, 1.3)], GUN, .75, 8, 3.0)
    p.loft([(12.2, .1, .08, .1, 0, 2.8), (8.6, 1.3, .08, .1, 0, 2.35), (1.0, 2.4, .08, .1, 0, 1.85), (-11.4, 2.3, .08, .1, 0, 1.55)], ASH, .75, 8, 3.0)
    p.solid([(s * a, y, z) for s, a, y, z in ((-1, 1.7, 4.6, 1.8), (1, 1.7, 4.6, 1.8), (1, 1.9, -2.6, 1.7), (-1, 1.9, -2.6, 1.7), (-1, 1.2, 1.2, 4.0), (1, 1.2, 1.2, 4.0), (1, 1.3, -2.2, 4.0), (-1, 1.3, -2.2, 4.0))],
            [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], DUSK, .75)
    p.box(0, 2.6, 3.3, 2.3, .5, .6, EMBER, 0.0)
    p.box(0, -1.4, 4.2, 2.0, 2.6, .3, BLOOD)
    p.post(0, -1.6, 4.2, 7.2, .14, .08, SMOKE)
    p.box(0, -1.6, 6.2, 1.8, .2, .3, SMOKE)
    for s in (-1, 1):
        p.loft([(5.4, .1, .1, .1, s * 2.2, 2.5), (4.8, .5, .5, .5, s * 2.2, 2.5), (-3.6, .5, .5, .5, s * 2.2, 2.4)], ASH, .75, 8, cols=[CRIMSON, ASH])
        p.tube(s * 1.2, 1.7, -13.2, -9.0, .5, .55, SMOKE, .75, 8, GLOW)
    p.box(0, -7.0, 2.4, 3.0, 5.0, 1.3, IRON, .75, .8)


def skimmer():
    """A torpedo plane: straight thick wings, two propellers, a torpedo as long as its body. Slow, low and stubborn."""
    p = Part('skimmer')
    p.loft([(6.6, .15, .15, .15, 0, .1), (6.0, .62, .55, .60, 0, .1), (3.4, .86, .85, .80, 0, .1), (0, .86, .85, .75, 0, .1), (-4.6, .48, .55, .45, 0, .25), (-7.2, .14, .25, .15, 0, .4)], ASH, 1.0, 10, 2.4)
    p.loft([(3.7, .1, .1, .1, 0, .85), (3.0, .50, .52, .2, 0, .85), (.4, .50, .50, .2, 0, .85), (-.8, .16, .16, .2, 0, .85)], (.75, .30, .12), .5, 10)
    p.pair([(.6, 2.2, .1, .34), (8.6, 1.1, .75, .16), (8.6, -.9, .75, .14), (.6, -1.5, .1, .30)], GUN)
    p.pair([(8.2, 1.2, .72, .18), (9.6, .7, .86, .12), (9.6, -.6, .86, .12), (8.2, -.95, .72, .15)], BLOOD)
    p.pair([(.2, -5.2, .45, .16), (3.4, -5.9, .60, .10), (3.4, -7.2, .60, .10), (.2, -7.3, .45, .12)], GUN)
    p.slab([(0, -4.6, .6, .18), (0, -6.6, 2.7, .10), (0, -7.7, 2.7, .10), (0, -7.4, .5, .14)], BLOOD, 1.0, (1, 0, 0))
    for s in (-1, 1):
        p.loft([(4.0, .16, .16, .16, s * 3.1, .3), (3.5, .56, .56, .56, s * 3.1, .3), (.4, .58, .56, .62, s * 3.1, .3), (-2.4, .16, .2, .2, s * 3.1, .3)], DUSK, .75, 10)
        p.box(s * .5, 3.0, 1.2, .1, .1, .1, SMOKE)
    p.loft([(4.6, .08, .08, .08, 0, -.98), (4.1, .30, .30, .30, 0, -.98), (-2.6, .30, .30, .30, 0, -.98), (-3.4, .1, .1, .1, 0, -.98)], STEEL, .75, 8, cols=[CRIMSON, STEEL, SLATE])


    p = Part('skimmer_prop')                             # what one sees of two propellers
    for s in (-1, 1):
        p.loft([(4.12, 2.1, 2.1, 2.1, s * 3.1, .3), (4.02, 2.1, 2.1, 2.1, s * 3.1, .3)], (.30, .30, .34), .45, 16)


def torpedo():
    p = Part('fish')
    p.loft([(4.0, .08, .08, .08), (3.5, .34, .34, .34), (-2.8, .34, .34, .34), (-3.6, .1, .1, .1)], STEEL, .75, 8, cols=[CRIMSON, STEEL, SLATE])


def make_all():
    auk()
    behemoth()
    stinger()
    skimmer()
    torpedo()
