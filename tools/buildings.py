"""What stands on the ground: the enemy's buildings, what is left of each when it has been bombed, the yards they stand in, craters
and the bombs. models.py (which says how to read the axes) calls make_all().

A building called NAME has its wreck in ruin_NAME. Yards are laid out in metres east and south of the base's middle, the same numbers
game/bases.gd uses to put the buildings on them.
"""
import math
from random import Random

from mathutils import Matrix, Vector
from shapes import AMBER, CRIMSON, GLASS, MOSS, OCHRE, OLIVE, ORANGE, SAND, SMOKE, STEEL, WHITE, Part, bar, merge

CONC, DARK, TIN = (.54, .52, .48), (.30, .29, .29), (.58, .60, .60)
PALE, BRICK, ASH, SOOT = (.66, .64, .58), (.50, .34, .28), (.27, .25, .24), (.12, .11, .11)
TAR, GRAVEL, DIRT, EARTH = (.29, .29, .31), (.45, .43, .38), (.47, .40, .28), (.34, .27, .19)
LIT, UNLIT = (1.25, .82, .34), (.10, .14, .18)


def mix(a, b, k):
    return tuple(x + (y - x) * k for x, y in zip(a, b))


# ---------------------------------------------------------------- parts of buildings

def chunk(p, x, y, z, w, ln, h, turn, col, a=.75):
    """A box lying any way: turn = (about x, about y, about z)."""
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn[2], 4, 'Z') @ Matrix.Rotation(turn[0], 4, 'X') @ Matrix.Rotation(turn[1], 4, 'Y')
    pts = [m @ Vector((sx * w / 2, sy * ln / 2, sz * h / 2)) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    p.solid(pts, [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]], col, a)


def windows(p, x, y, w, ln, rows, gap=4.0, size=(2.0, 1.7), lit=.45, sides='nsew', seed=1):
    """Windows on the walls of a block w wide (x) and ln long (y), at the heights in rows."""
    r = Random(seed)
    for side in sides:
        across = w if side in 'ns' else ln
        n = max(int((across - 1.5) / gap), 1)
        for z in rows:
            for i in range(n):
                q = (i - (n - 1) / 2) * gap
                on = r.random() < lit
                col, a = (LIT, 0.0) if on else (UNLIT, .5)
                if side in 'ns':
                    p.box(x + q, y + (ln / 2 if side == 'n' else -ln / 2), z, size[0], .36, size[1], col, a)
                else:
                    p.box(x + (w / 2 if side == 'e' else -w / 2), y + q, z, .36, size[0], size[1], col, a)


def block(p, x, y, w, ln, h, col, rim=None, z0=-4.0):
    """Four walls and a flat roof with an edge round it."""
    p.box(x, y, (h + z0) / 2, w, ln, h - z0, col)
    rim = rim or mix(col, (0, 0, 0), .35)
    for s in (-1, 1):
        p.box(x, y + s * (ln / 2 - .2), h + .35, w + .5, .9, 1.1, rim)
        p.box(x + s * (w / 2 - .2), y, h + .35, .9, ln + .5, 1.1, rim)


def gable(p, x, y, w, ln, h0, h1, col, over=.8, wall=None):
    """A pitched roof, its ridge along y."""
    w, ln = w / 2 + over, ln / 2 + over
    p.solid([(x - w, y - ln, h0), (x + w, y - ln, h0), (x, y - ln, h1), (x - w, y + ln, h0), (x + w, y + ln, h0), (x, y + ln, h1)],
            [[0, 1, 2], [3, 5, 4], [0, 2, 5, 3], [1, 4, 5, 2], [0, 3, 4, 1]], col, .75)
    if wall:
        for s in (-1, 1):
            q = y + s * (ln - over + .05)
            p.solid([(x - w + over, q - .1, h0), (x + w - over, q - .1, h0), (x, q - .1, h1 - .6), (x - w + over, q + .1, h0), (x + w - over, q + .1, h0), (x, q + .1, h1 - .6)],
                    [[0, 1, 2], [3, 5, 4], [0, 2, 5, 3], [1, 4, 5, 2], [0, 3, 4, 1]], wall, .75)


def dome(p, x, y, z, r, col, a=.75, n=16, rings=6, low=0.0, cut=None):
    """A ball, or its upper part from the angle low. cut(ring, i) = True leaves that piece out."""
    vs = []
    for k in range(rings):
        t = low + (math.pi / 2 - low) * k / rings
        vs.append([p.bm.verts.new((x + r * math.cos(t) * math.cos(2 * math.pi * i / n), y + r * math.cos(t) * math.sin(2 * math.pi * i / n), z + r * math.sin(t))) for i in range(n)])
    top = p.bm.verts.new((x, y, z + r))
    for k in range(rings):
        for i in range(n):
            if cut and cut(k, i):
                continue
            j = (i + 1) % n
            c = mix(col, (0, 0, 0), .10 * ((i + k) % 2))
            p.face([vs[k][i], vs[k][j], vs[k + 1][j], vs[k + 1][i]] if k < rings - 1 else [vs[k][i], vs[k][j], top], c, a)


def lattice(p, x, y, z0, z1, w, col=STEEL, r=.22, step=5.0):
    """A square tower of steel rods."""
    n = max(int((z1 - z0) / step), 1)
    at = [(x + sx * w / 2, y + sy * w / 2) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for q in at:
        p.box(q[0], q[1], (z0 + z1) / 2, r * 2.2, r * 2.2, z1 - z0, col)
    for k in range(n):
        a, b = z0 + (z1 - z0) * k / n, z0 + (z1 - z0) * (k + 1) / n
        for i in range(4):
            u, v = at[i], at[(i + 1) % 4]
            if (i + k) % 2:
                u, v = v, u
            bar(p, (*u, a), (*v, b), r * .7, col)
            bar(p, (*at[i], b), (*at[(i + 1) % 4], b), r * .7, col)


# ---------------------------------------------------------------- parts of ruins

def mound(p, x, y, w, ln, top, col=ASH, seed=1, n=8):
    """A heap of what used to be the building."""
    r = Random(seed)
    grid = [[None] * (n + 1) for _ in range(n + 1)]
    for i in range(n + 1):
        for j in range(n + 1):
            u, v = 2 * i / n - 1, 2 * j / n - 1
            edge = max(1 - u ** 4, 0) * max(1 - v ** 4, 0)
            grid[i][j] = (x + u * w / 2 + r.uniform(-.3, .3) * w / n, y + v * ln / 2 + r.uniform(-.3, .3) * ln / n, -1.2 + (top + 1.2) * edge ** .6 * r.uniform(.45, 1.0) if edge > 0 else -1.2)
    pts = [q for row in grid for q in row]
    m = n + 1
    fs = [[i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1] for i in range(n) for j in range(n)]
    for f in fs:                                      # each patch its own shade
        k = r.random()
        vs = [p.bm.verts.new(pts[i]) for i in f]
        a, b, c = (Vector(pts[f[0]]), Vector(pts[f[1]]), Vector(pts[f[2]]))
        if (b - a).cross(c - a).z < 0:
            vs.reverse()
        p.face(vs, mix(col, SOOT, k * .75), .75)


def rubble(p, x, y, w, ln, top, cols, seed=1, n=36, size=(.8, 3.2)):
    r = Random(seed)
    for _ in range(n):
        u, v = r.uniform(-1, 1), r.uniform(-1, 1)
        s = r.uniform(*size)
        z = top * max(1 - u * u, 0) * max(1 - v * v, 0) + .2
        chunk(p, x + u * w / 2, y + v * ln / 2, z, s * r.uniform(.8, 2.2), s, s * r.uniform(.25, .7), (r.uniform(-.6, .6), r.uniform(-.6, .6), r.uniform(0, 6.3)), mix(r.choice(cols), SOOT, r.uniform(0, .6)))


def girders(p, x, y, w, ln, h, seed=1, n=7, col=(.33, .30, .30)):
    r = Random(seed)
    for _ in range(n):
        a = (x + r.uniform(-.5, .5) * w, y + r.uniform(-.5, .5) * ln, -.5)
        b = (a[0] + r.uniform(-.35, .35) * w, a[1] + r.uniform(-.35, .35) * ln, h * r.uniform(.35, 1.0))
        bar(p, a, b, r.uniform(.16, .34), col)


def shell(p, x, y, w, ln, h, col, seed=1, step=3.4, thick=1.0, high=.85, holes=.12, open_row=None, a_code=.75):
    """What is left of four walls: broken off at any height, holes in them. a_code: .75 bare, or one of city.py's fronts with windows."""
    r = Random(seed)
    corner = [(x - w / 2, y - ln / 2), (x + w / 2, y - ln / 2), (x + w / 2, y + ln / 2), (x - w / 2, y + ln / 2)]
    tall = [r.uniform(.45, high) for _ in range(4)]
    for s in range(4):
        (x0, y0), (x1, y1) = corner[s], corner[(s + 1) % 4]
        long = math.hypot(x1 - x0, y1 - y0)
        n = max(int(long / step), 2)
        ux, uy = (x1 - x0) / long, (y1 - y0) / long
        hs, k = [], tall[s]
        for i in range(n + 1):
            goal = tall[(s + 1) % 4] if i > n * .7 else .22
            k = min(max(k + (goal - k) * .30 + r.uniform(-.17, .17), .07), high)
            hs.append(k * h)
        for i in range(n):
            if r.random() < holes and 0 < i < n - 1:
                continue
            a, b = i * long / n, (i + 1) * long / n
            z0, z1 = hs[i] * r.uniform(.86, 1.08), hs[i + 1] * r.uniform(.86, 1.08)
            pts = [(x0 + ux * q - uy * o, y0 + uy * q + ux * o, z) for q, z in ((a, -3), (b, -3), (b, z1), (a, z0)) for o in (0, thick)]
            c = mix(col, SOOT, min(.18 + .5 * r.random() * (1.2 - z0 / h), .7))
            p.solid(pts, [[0, 2, 4, 6], [1, 3, 5, 7], [0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6], [6, 7, 1, 0]], c, a_code)
            if open_row and open_row < min(z0, z1) - 1.4 and i % 2:     # an empty window
                q = (a + b) / 2
                for o in (-.06, thick + .06):
                    p.box(x0 + ux * q - uy * o, y0 + uy * q + ux * o, open_row, 1.6 if abs(ux) > .5 else .2, .2 if abs(ux) > .5 else 1.6, 1.8, SOOT)


def bowl(p, r, rim, seed, inner=SOOT, col=EARTH, n=18):
    """A bomb crater: a ring of thrown-up earth round a black hole."""
    g = Random(seed)
    rows = [(.0, .10), (.30, .14), (.47, .42), (.60, rim), (.72, rim * .8), (.88, .30), (1.0, -.5)]
    cols = [inner, inner, mix(inner, col, .5), col, mix(col, DIRT, .5), mix(col, DIRT, .7)]
    wob = [g.uniform(.82, 1.12) for _ in range(n)]
    vs = []
    for k, (q, z) in enumerate(rows):
        vs.append([(r * q * (wob[i] if k > 1 else 1) * math.cos(2 * math.pi * i / n), r * q * (wob[i] if k > 1 else 1) * math.sin(2 * math.pi * i / n),
                    z * (g.uniform(.6, 1.25) if 1 < k < 6 else 1)) for i in range(n)])
    for k in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            f = [vs[k][i], vs[k + 1][i], vs[k + 1][j], vs[k][j]] if k else [vs[0][0], vs[1][i], vs[1][j]]
            p.face([p.bm.verts.new(q) for q in f], mix(cols[k], SOOT, g.random() * .35), .75)
    for _ in range(9):                                # clods
        a, q = g.uniform(0, 6.3), g.uniform(.65, 1.25) * r
        s = g.uniform(.5, 1.5)
        chunk(p, q * math.cos(a), q * math.sin(a), .3, s, s, s * .7, (g.random(), g.random(), a), col)


# ---------------------------------------------------------------- the buildings

def tank():
    p = Part('fuel_tank')
    p.post(0, 0, -6, .5, 9.4, 9.4, CONC, .75, 18)
    p.post(0, 0, .5, 8.2, 7.0, 7.0, (.82, .82, .80), .75, 20)
    p.post(0, 0, 8.2, 9.2, 7.0, 2.0, (.70, .70, .70), .75, 20)
    p.post(0, 0, 4.4, 5.4, 7.06, 7.06, CRIMSON, .75, 20)
    p.post(0, 0, 9.2, 9.8, .7, .5, STEEL, .75, 8)
    p.box(7.1, 0, 4.4, .3, .9, 8.4, STEEL)
    p.box(9.4, 3.0, .9, 4.6, .4, .4, OCHRE)
    p.box(9.4, 3.8, .9, 4.6, .4, .4, OCHRE)
    p = Part('ruin_fuel_tank')
    r = Random('tank')
    p.post(0, 0, -6, .4, 9.8, 9.8, SOOT, .75, 18)
    for k in range(18):                               # the steel, burst open like a flower
        a, da = 2 * math.pi * k / 18, math.pi / 18
        h, out = r.uniform(1.2, 6.6), r.uniform(.2, 3.4)
        q = [(7.0 * math.cos(a - da), 7.0 * math.sin(a - da), .3), (7.0 * math.cos(a + da), 7.0 * math.sin(a + da), .3),
             ((7 + out) * math.cos(a + da), (7 + out) * math.sin(a + da), h * r.uniform(.7, 1)), ((7 + out) * math.cos(a - da), (7 + out) * math.sin(a - da), h)]
        p.solid(q + [(x * .97, y * .97, z) for x, y, z in q], [[0, 1, 2, 3], [4, 7, 6, 5], [2, 3, 7, 6], [0, 3, 7, 4], [1, 2, 6, 5]], mix((.52, .44, .40), SOOT, r.uniform(.3, .85)), .75)
    p.post(0, 0, .4, .8, 5.6, 5.0, (.05, .045, .05), .75, 14)
    rubble(p, 0, 0, 18, 18, .8, [DARK, (.5, .4, .36)], 'tank', 14, (.6, 1.8))


def works():
    p = Part('works')
    p.box(0, 0, -2, 62, 84, 6, CONC, .75, .98)
    p.box(-9, 0, 7, 40, 72, 14, (.50, .40, .36))
    for k in range(6):                                  # a saw-tooth roof with lit windows
        y = -30 + k * 12
        p.solid([(-29, y - 6, 14), (11, y - 6, 14), (11, y + 6, 14), (-29, y + 6, 14), (-29, y - 6, 20), (11, y - 6, 20)], [[0, 1, 2, 3], [4, 5, 2, 3], [0, 1, 5, 4], [0, 3, 4], [1, 2, 5]], DARK, .75)
        p.box(-9, y - 6.1, 17, 36, .3, 3.6, (1.3, .75, .25), 0.0)
    p.box(20, 14, 5.5, 18, 40, 11, (.44, .36, .33))
    p.box(20, 14, 11.4, 19, 41, .9, DARK)
    for x, y in ((17, -26), (24, -26), (17, -34)):
        p.post(x, y, 0, 34, 3.0, 2.0, (.62, .42, .36), .75, 12)
        p.post(x, y, 28, 31, 2.36, 2.24, WHITE, .75, 12)
        p.post(x, y, 34, 34.4, 1.7, 1.7, (1.6, .5, .12), 0.0, 12)
    for y in (-28, -14, 0, 14, 28):
        p.box(-29.2, y, 5, .5, 7, 5, (1.2, .7, .25), 0.0)
        p.box(-29.6, y + 7, 7, 1.0, 1.4, 14, DARK)
    for y in (4, 14, 24):
        p.post(20, y, 11, 15, 2.6, 2.6, TIN, .75, 10)
    p.box(4, -40, 3, 30, 5, 6, DARK)
    p = Part('ruin_works')
    p.box(0, 0, -2, 62, 84, 6, mix(CONC, SOOT, .5), .75, .98)
    shell(p, -9, 0, 40, 72, 15, (.50, .40, .36), 'works', open_row=5)
    shell(p, 20, 14, 18, 40, 10, (.44, .36, .33), 'works2')
    mound(p, -9, 0, 37, 68, 5.5, ASH, 'works', 9)
    mound(p, 20, 14, 16, 37, 3.4, ASH, 'works2', 6)
    rubble(p, -9, 0, 38, 70, 5.5, [(.50, .40, .36), DARK, CONC], 'works', 46)
    rubble(p, 20, 0, 24, 80, 2.0, [(.62, .42, .36), DARK], 'works2', 22)
    for k in range(6):                                  # the roof's frames, some still up
        y = -30 + k * 12
        if k != 2:
            bar(p, (-28, y, 0), (-28 + 9, y + (k % 3 - 1) * 3, 13 - k), .35, DARK)
            bar(p, (-19, y + (k % 3 - 1) * 3, 13 - k), (2, y + 2, 3), .30, DARK)
    girders(p, -9, 0, 38, 66, 13, 'works', 12)
    for x, y, h in ((17, -26, 9), (24, -26, 14), (17, -34, 5)):
        p.post(x, y, 0, h, 3.0, 2.7, mix((.62, .42, .36), SOOT, .4), .75, 12)
        p.post(x, y, h - .2, h + .1, 2.2, 2.2, SOOT, .75, 12)


def bunker():
    p = Part('bunker')
    p.box(0, 0, -1, 26, 22, 10, CONC, .75, .86)
    p.box(0, 0, 5.2, 18, 15, 3.4, (.48, .47, .43), .75, .8)
    p.box(0, 11.0, 1.6, 14, .8, 1.3, SMOKE)
    for x in (-6, 0, 6):
        p.box(x, 0, 7.4, 2.4, 2.4, 1.4, DARK, .75, .7)
    p.post(8, -7, 4, 13, .3, .12, STEEL, .75, 6)
    p = Part('ruin_bunker')
    shell(p, 0, 0, 25, 21, 5, CONC, 'bunker', 3.6, 2.6, .95, .05)
    mound(p, 0, 0, 21, 17, 1.6, ASH, 'bunker', 6)
    for x, y, a, b, c in ((-5, 2, .5, .15, .2), (6, -3, -.4, .35, .5), (2, 6, .7, -.2, 1.1)):
        chunk(p, x, y, 3.0, 12, 8, 2.2, (a, b, c), mix((.48, .47, .43), SOOT, .3))
    rubble(p, 0, 0, 30, 26, 2.0, [CONC, DARK], 'bunker', 20)
    girders(p, 0, 0, 18, 14, 7, 'bunker', 6)


def shed():
    n = 12
    ring = [(17 * math.cos(math.pi * k / (n - 1)), 13 * math.sin(math.pi * k / (n - 1))) for k in range(n)]
    p = Part('shed')
    pts = [(x, -22, z) for x, z in ring] + [(x, 22, z) for x, z in ring]
    p.solid(pts, [[k, k + 1, n + k + 1, n + k] for k in range(n - 1)] + [list(range(n)), list(range(n, 2 * n))], (.42, .44, .36), 1.0)
    p.box(0, 22.2, 5.0, 25, .6, 10, SMOKE)
    p.box(0, 22.5, 10.6, 26, .6, 1.2, CRIMSON)
    p.box(0, 0, -3, 36, 46, 6, CONC)
    for y in (-16, -5, 6, 17):
        p.box(0, y, 13.1, 5, 1.6, .8, DARK)
    p = Part('ruin_shed')                             # the ribs stand, the skin hangs in rags
    r = Random('shed')
    p.box(0, 0, -3, 36, 46, 6, mix(CONC, SOOT, .55))
    for y in (-21, -13, -4, 5, 14, 21):
        gone = r.randrange(2, 9)
        for k in range(n - 1):
            if k in (gone, gone + 1) and y not in (-21,):
                continue
            a, b = ring[k], ring[k + 1]
            bar(p, (a[0], y, a[1]), (b[0], y, b[1]), .42, (.33, .32, .30))
    for k in range(n - 1):
        for y0, y1 in ((-21, -13), (-13, -4), (-4, 5), (5, 14), (14, 21)):
            if r.random() < (.42 if k in (0, 1, 9, 10) else .84):
                continue
            a, b = ring[k], ring[k + 1]
            q = [(a[0], y0, a[1]), (b[0], y0 + 1, b[1]), (b[0] * .98, y1 - r.uniform(0, 4), b[1] - r.uniform(0, 1.2)), (a[0], y1, a[1])]
            p.solid(q + [(x * .97, y, z * .97) for x, y, z in q], [[0, 1, 2, 3], [4, 7, 6, 5]], mix((.42, .44, .36), SOOT, r.uniform(.25, .75)), .75)
    mound(p, 0, 0, 30, 40, 2.4, ASH, 'shed', 7)
    rubble(p, 0, 0, 30, 40, 2.4, [(.42, .44, .36), DARK, STEEL], 'shed', 30)


def small():
    p = Part('flak_pad')
    p.post(0, 0, -6, .8, 6.6, 6.2, CONC, .75, 10)
    for k in range(9):
        a = 2 * math.pi * k / 9
        p.box(5.2 * math.cos(a), 5.2 * math.sin(a), 1.3, 2.8, 2.8, 1.5, SAND, .75, .8)
    p.post(0, 0, .8, 1.8, 1.8, 1.5, STEEL, .75, 8)
    p = Part('ruin_flak_pad')
    p.post(0, 0, -6, .5, 6.8, 6.4, mix(CONC, SOOT, .6), .75, 10)
    r = Random('flak')
    for k in range(9):
        a = 2 * math.pi * k / 9
        if r.random() < .7:
            q = r.uniform(4.6, 7.4)
            chunk(p, q * math.cos(a), q * math.sin(a), .8, 2.6, 2.2, 1.1, (r.uniform(-.4, .4), r.uniform(-.4, .4), a), mix(SAND, SOOT, r.uniform(.2, .7)))
    chunk(p, 1.4, .8, 1.3, 2.6, 3.0, 1.5, (.5, .6, .8), DARK)
    bar(p, (1.2, .5, 1.6), (4.2, 5.0, .7), .22, SMOKE)
    bar(p, (2.0, .2, 1.6), (6.0, 2.2, 2.6), .22, SMOKE)
    rubble(p, 0, 0, 11, 11, .8, [DARK, STEEL], 'flak', 10, (.4, 1.2))
    p = Part('ruin_pad')
    p.post(0, 0, -6, .9, 15, 14, mix((.48, .46, .42), SOOT, .5), .75, 8)
    mound(p, 0, 0, 18, 18, 1.8, SOOT, 'pad', 6)
    for i in range(6):
        a = i * math.pi / 3
        chunk(p, 12.5 * math.cos(a), 12.5 * math.sin(a), 1.4, 2.6, 2.6, 1.6, (.2 * i, .3, a), mix(SAND, SOOT, .5))
    for a, b in (((-3, -3, 1.5), (4, 5, 3.5)), ((2, -4, 1.5), (5, 4, 1.8)), ((-4, 2, 1.2), (0, 8, 4.0))):
        bar(p, a, b, .5, mix(WHITE, SOOT, .5))
    rubble(p, 0, 0, 22, 22, 1.4, [OLIVE, DARK, STEEL], 'pad', 18, (.5, 1.8))
    p = Part('ruin_mast')
    shell(p, 0, 0, 9, 7, 8, (.50, .49, .46), 'mast', 2.4, .8)
    mound(p, 0, 0, 8, 6, 2.2, ASH, 'mast', 5)
    bar(p, (0, 0, 1), (7, 9, 6), 1.0, STEEL)
    dome(p, 9, 12, 1.0, 6.0, mix(WHITE, SOOT, .35), n=12, rings=3, low=.9)
    rubble(p, 2, 3, 18, 18, 1.4, [(.5, .49, .46), WHITE, CRIMSON], 'mast', 16, (.5, 1.8))
    p = Part('ruin_plane')                            # a bomber or a jet, burnt out where it stood
    r = Random('plane')
    p.post(0, 0, -.6, .12, 13, 14, SOOT, .75, 14)
    p.loft([(15, .4, .4, .3, 0, 1.2), (9, 1.7, 1.2, 1.0, 0, 1.2), (3, 1.9, .5, 1.0, 0, 1.1)], (.22, .15, .15), .75, 10)
    p.loft([(-2, 1.8, .4, 1.0, .8, 1.0), (-8, 1.4, 1.2, .8, 1.6, 1.2), (-15, .5, .8, .4, 2.6, 1.4)], (.20, .14, .14), .75, 10)
    p.slab([(2, 4, 1.0, .7), (16, -1, .4, .3), (16, -4, .4, .3), (2, -4, .9, .6)], (.24, .14, .14))
    chunk(p, -10, 1, .8, 13, 5.5, .5, (.12, .16, .5), (.22, .14, .14))
    chunk(p, 3.6, -15, 3.0, .4, 4.4, 5.0, (.2, .5, .1), (.30, .12, .14))
    rubble(p, 0, 0, 30, 28, .6, [DARK, RUSTY, STEEL], 'plane', 26, (.4, 1.6))


RUSTY = (.40, .20, .15)


def tower():
    p = Part('tower')
    block(p, 0, 0, 20, 15, 8, PALE)
    windows(p, 0, 0, 20, 15, (2.4, 5.8), 3.4, seed=2)
    p.box(0, 0, 14, 7.4, 7.4, 14, mix(PALE, CONC, .5), .75, .92)
    windows(p, 0, 0, 7.2, 7.2, (11.5, 15.5), 3.4, (1.3, 2.0), .6, seed=3)
    n = 8
    for z0, r0, z1, r1, col, a in ((20.6, 4.2, 22.0, 7.0, DARK, .75), (22.0, 6.6, 26.4, 8.2, GLASS, .5), (26.4, 9.0, 27.4, 8.2, CRIMSON, .75), (27.4, 5.0, 29.0, 3.6, DARK, .75)):
        p.post(0, 0, z0, z1, r0, r1, col, a, n)
    for k in range(n):
        t = 2 * math.pi * k / n
        bar(p, (6.7 * math.cos(t), 6.7 * math.sin(t), 22), (8.3 * math.cos(t), 8.3 * math.sin(t), 26.5), .20, DARK)
    bar(p, (0, 0, 29), (0, 0, 40), .20, STEEL)
    bar(p, (-1.6, 0, 34), (1.6, 0, 34), .10, STEEL)
    p.post(0, 0, 40, 41, .5, .5, (1.8, .25, .15), 0.0, 6)
    p.box(2.4, -1.2, 30, 3.0, .5, 1.6, WHITE)
    p.box(0, -7.8, 2.0, 5, 1.4, 4.0, DARK)
    p = Part('ruin_tower')
    shell(p, 0, 0, 20, 15, 8, PALE, 'tower', 3.0, .9, open_row=2.4)
    shell(p, 0, 0, 7.4, 7.4, 15, mix(PALE, CONC, .5), 'tower2', 2.4, .8, .8, .05)
    mound(p, 0, 0, 18, 13, 3.4, ASH, 'tower', 6)
    rubble(p, 0, 0, 26, 22, 3.0, [PALE, CONC, DARK], 'tower', 34)
    girders(p, 0, 0, 14, 11, 12, 'tower', 7)


def hq():
    wall, dark = (.60, .56, .50), (.42, .38, .36)
    p = Part('hq')
    p.box(0, 0, -.6, 78, 50, 4, CONC, .75, .97)
    block(p, 0, 0, 50, 26, 18, wall, dark)
    windows(p, 0, 0, 50, 26, (3.6, 7.8, 12.0, 16.0), 4.2, (2.2, 2.2), .5, seed=4)
    for s in (-1, 1):                                   # the wings
        block(p, s * 32, 4, 16, 36, 11.5, mix(wall, dark, .25), dark)
        windows(p, s * 32, 4, 16, 36, (3.4, 7.6), 4.0, (2.0, 2.0), .5, seed=5 + s)
    for x in range(-21, 22, 6):                         # pillars at the front
        p.box(x, -13.6, 9, 1.3, 1.3, 18, PALE)
    block(p, 0, 3, 16, 16, 30, mix(wall, PALE, .4), dark)
    windows(p, 0, 3, 16, 16, (21.6, 25.8), 4.4, (2.4, 2.4), .8, seed=9)
    p.box(0, -5.2, 24, 4.4, .5, 9.5, CRIMSON)           # a long banner with their mark
    p.box(0, -5.5, 25, 2.2, .4, 2.2, WHITE)
    p.box(0, -5.75, 25, 1.1, .4, 1.1, SMOKE)
    for s in (-1, 1):
        p.box(s * 14, -13.0, 11, 3.2, .7, 10, CRIMSON)
        p.box(s * 14, -13.4, 12, 1.5, .3, 1.5, WHITE)
        dome(p, s * 17, 5, 18.6, 3.6, WHITE, n=12, rings=4)
        lattice(p, s * 32, 14, 12, 26, 2.6, STEEL, .16, 3.5)
        p.post(s * 32, 14, 26, 27, .45, .45, (1.8, .25, .15), 0.0, 6)
        for y in (-6, 0, 6):
            p.box(s * 32, y, 12.6, 5, 3, 1.8, DARK)
        bar(p, (s * 20, -26, 1), (s * 20, -26, 15), .16, STEEL)
        p.box(s * 20 + 2.3, -26, 13, 4.4, .2, 2.8, CRIMSON)
    p.box(0, -17, 5.6, 16, 9, 1.2, dark)                # the entrance
    for s in (-1, 1):
        p.box(s * 7, -20.6, 2.5, 1, 1, 5.4, PALE)
    p.box(0, -13.4, 2.8, 8, .6, 4.6, LIT, 0.0)
    for z in range(3):
        p.box(0, -21 - z * 1.3, 1.5 - z * .35, 18 + z * 2, 1.6, .5, PALE)
    bar(p, (4, 6, 30), (4, 6, 46), .26, STEEL)
    for z in (36, 40, 44):
        bar(p, (2, 6, z), (6, 6, z), .12, STEEL)
    p.post(4, 6, 46, 47, .5, .5, (1.8, .25, .15), 0.0, 6)
    dome(p, -3.5, 5, 30.6, 3.4, WHITE, n=12, rings=4)
    p = Part('ruin_hq')
    p.box(0, 0, -.6, 78, 50, 4, mix(CONC, SOOT, .4), .75, .97)
    shell(p, 0, 0, 50, 26, 18, wall, 'hq', 3.6, 1.1, .85, .08, 3.6)
    for s in (-1, 1):
        shell(p, s * 32, 4, 16, 36, 11.5, mix(wall, dark, .25), 'hq%d' % s, 3.4, 1.0, .85, .12, 3.4)
        mound(p, s * 32, 4, 14, 33, 3.2, ASH, 'hqw%d' % s, 6)
        rubble(p, s * 32, 4, 18, 38, 3.0, [wall, dark], 'hqw%d' % s, 18)
    shell(p, 0, 3, 16, 16, 24, mix(wall, PALE, .4), 'hqt', 3.2, 1.0, .85, .05, 9)
    mound(p, 0, 0, 47, 24, 6.0, ASH, 'hq', 9)
    rubble(p, 0, -3, 54, 38, 5.5, [wall, dark, PALE, CONC], 'hq', 56, (1.0, 4.0))
    girders(p, 0, 0, 44, 22, 17, 'hq', 14)
    chunk(p, 12, -19, 2.4, 9, 6, .6, (.25, .3, .5), WHITE)
    chunk(p, -15, -22, 1.8, 3.4, 9, .4, (.1, .2, .9), mix(CRIMSON, SOOT, .4))


def barracks():
    p = Part('barracks')
    p.box(0, 0, -1.2, 13.5, 33.5, 5, CONC)
    p.box(0, 0, 3.4, 11, 31, 4.6, mix(OLIVE, PALE, .45))
    gable(p, 0, 0, 11, 31, 5.6, 9.0, mix(DARK, RUSTY, .5), .9, mix(OLIVE, PALE, .45))
    windows(p, 0, 0, 11, 31, (3.9,), 3.4, (1.5, 1.5), .5, 'ew', 11)
    for s in (-1, 1):
        p.box(0, s * 15.7, 2.9, 2.2, .4, 3.4, DARK)
    p.box(2.6, 7, 9.0, 1.2, 1.2, 2.6, BRICK)
    p.box(2.6, -8, 9.0, 1.2, 1.2, 2.6, BRICK)
    p = Part('ruin_barracks')
    p.box(0, 0, -1.2, 13.5, 33.5, 5, mix(CONC, SOOT, .5))
    shell(p, 0, 0, 11, 31, 5.4, mix(OLIVE, PALE, .4), 'barracks', 2.8, .5, .9, .22)
    mound(p, 0, 0, 10, 29, 2.8, SOOT, 'barracks', 6)
    r = Random('barracks')
    for y in range(-13, 14, 3):                         # rafters
        if r.random() < .6:
            bar(p, (-5, y, 1.8), (r.uniform(-1, 4), y + r.uniform(-2, 2), r.uniform(2.5, 6.6)), .16, SOOT)
    rubble(p, 0, 0, 16, 36, 1.6, [mix(DARK, RUSTY, .5), OLIVE, BRICK], 'barracks', 26, (.6, 2.4))


def power():
    brick, roof = (.56, .38, .31), (.34, .33, .35)
    p = Part('turbines')
    p.box(0, 0, -1.4, 92, 46, 5, CONC, .75, .98)
    block(p, 0, 0, 74, 28, 19, brick, PALE)
    p.box(0, 0, 21, 66, 14, 3.6, roof, .75, .92)
    for s in (-1, 1):                                   # tall windows, bright with work
        for i in range(9):
            x = -32 + i * 8
            p.box(x, s * 14.05, 9.6, 4.2, .5, 12, LIT, 0.0)
            p.box(x, s * 14.15, 9.6, .4, .7, 12.4, DARK)
            p.box(x, s * 14.15, 8.0, 4.6, .7, .4, DARK)
            p.box(x + 4, s * 14.4, 9, 1.4, 1.2, 19, PALE)
        p.box(0, s * 7.15, 21, 62, .3, 2.0, LIT, 0.0)
    for x in (-26, -13, 13, 26):
        p.post(x, 0, 22.6, 25, 1.9, 1.5, TIN, .75, 10)
    for x in (-24, 0, 24):                              # three chimneys behind it
        p.post(x, 21, -3, 52, 3.4, 2.3, PALE, .75, 14)
        for z in (34, 44):
            k = (z + 3) / 55
            p.post(x, 21, z, z + 5, 3.4 - 1.1 * k + .06, 3.4 - 1.1 * (k + .09) + .06, CRIMSON, .75, 14)
        p.post(x, 21, 52, 52.3, 1.8, 1.8, SOOT, .75, 12)
        p.post(x + 2.6, 21, 50, 51, .35, .35, (1.8, .25, .15), 0.0, 6)
        p.box(x, 16.5, 10, 4.4, 7, 5, roof)
    p = Part('ruin_turbines')
    p.box(0, 0, -1.4, 92, 46, 5, mix(CONC, SOOT, .45), .75, .98)
    shell(p, 0, 0, 74, 28, 19, brick, 'turbines', 4.0, 1.2, .9, .10, 7.0)
    mound(p, 0, 0, 70, 25, 6.2, ASH, 'turbines', 10)
    rubble(p, 0, 0, 80, 40, 5.4, [brick, roof, PALE], 'turbines', 70, (1.0, 3.8))
    girders(p, 0, 0, 66, 24, 19, 'turbines', 18)
    for x, h in ((-24, 17), (0, 8), (24, 27)):
        p.post(x, 21, -3, h, 3.4, 3.4 - h * .02, mix(PALE, SOOT, .35), .75, 14)
        p.post(x, 21, h - .3, h + .1, 2.7, 2.7, SOOT, .75, 14)
        for k in range(5):
            a = k * 1.3 + x
            chunk(p, x + 2.9 * math.cos(a), 21 + 2.9 * math.sin(a), h + .8, 1.8, .7, 2.4, (0, .2, a + 1.57), mix(PALE, SOOT, .4))
    p.post(-12, 0, 4, 7.4, 4.0, 4.0, (.30, .34, .36), .75, 12)      # a turbine, open to the sky
    p.post(16, -2, 3, 6.6, 4.0, 4.0, (.30, .34, .36), .75, 12)

    p = Part('cooler')                                  # a cooling tower
    prof = [(3.0, 17.5), (9, 15.6), (17, 13.4), (26, 11.9), (33, 11.6), (39, 12.1), (45, 13.0)]
    n = 24
    for i in range(n):
        a = 2 * math.pi * i / n
        b = 2 * math.pi * (i + (1 if i % 2 else -1)) / n
        bar(p, (18.4 * math.cos(a), 18.4 * math.sin(a), -2), (17.4 * math.cos(b), 17.4 * math.sin(b), 3.4), .42, CONC)
    p.post(0, 0, -3, .8, 20, 20, CONC, .75, n)
    p.post(0, 0, .8, 1.0, 17, 17, (.20, .34, .38), .5, n)
    skin(p, prof, n, lambda k, i: CRIMSON if k == 5 and i % 2 else (WHITE if k == 5 else mix(PALE, WHITE, .35 - .05 * k)))
    p = Part('ruin_cooler')
    r = Random('cooler')
    p.post(0, 0, -3, .8, 20, 20, mix(CONC, SOOT, .3), .75, n)
    tops = [1 + int(2.6 + 2.4 * math.sin(i * 2 * math.pi / n + .6) + r.uniform(-.7, .7)) for i in range(n)]
    skin(p, prof, n, lambda k, i: mix(PALE, SOOT, r.uniform(.05, .5)), lambda k, i: k >= tops[i])
    for i in range(n):
        a = 2 * math.pi * i / n
        b = 2 * math.pi * (i + (1 if i % 2 else -1)) / n
        if tops[i] > 0:
            bar(p, (18.4 * math.cos(a), 18.4 * math.sin(a), -2), (17.4 * math.cos(b), 17.4 * math.sin(b), 3.4), .42, CONC)
    mound(p, 0, 0, 28, 28, 4.6, ASH, 'cooler', 8)
    rubble(p, 0, 0, 36, 36, 4.2, [PALE, CONC, WHITE], 'cooler', 54, (1.2, 4.6))

    p = Part('grid')                                    # the transformers
    p.box(0, 0, -1.6, 44, 32, 5, GRAVEL, .75, .98)
    for x in (-14, 0, 14):
        p.box(x, -6, 3.6, 7, 5.4, 5.6, (.40, .46, .44))
        for k in range(5):
            p.box(x - 2.8 + k * 1.4, -9.2, 3.2, .5, 1.2, 4.4, STEEL)
        for k in (-2, 0, 2):
            p.post(x + k, -6, 6.4, 9.2, .5, .22, RUSTY, .75, 8)
            bar(p, (x + k, -6, 9.2), (x + k, 9, 12.6), .08, SMOKE)
    for x in (-20, 0, 20):
        lattice(p, x, 9, 0, 14, 1.4, STEEL, .14, 3.5)
    p.box(0, 9, 13.4, 41.5, 1.2, .5, STEEL)
    p = Part('ruin_grid')
    p.box(0, 0, -1.6, 44, 32, 5, mix(GRAVEL, SOOT, .6), .75, .98)
    for x, a in ((-14, .3), (0, -.5), (14, .8)):
        chunk(p, x, -5, 2.6, 7, 5.4, 4.8, (a * .5, a * .3, a), mix((.40, .46, .44), SOOT, .6))
    bar(p, (-20, 9, 1), (-6, 2, 5), .5, STEEL)
    bar(p, (20, 9, 1), (9, 14, 2), .5, STEEL)
    bar(p, (0, 9, 1), (3, 10, 9), .5, STEEL)
    rubble(p, 0, 0, 42, 28, 1.6, [STEEL, RUSTY, DARK], 'grid', 34, (.5, 2.2))
    girders(p, 0, 4, 36, 18, 7, 'grid', 9)


def skin(p, prof, n, col, gone=None):
    """A thin round wall you can see both sides of. prof: (height, radius) from the foot up."""
    for k in range(len(prof) - 1):
        (z0, r0), (z1, r1) = prof[k], prof[k + 1]
        for i in range(n):
            if gone and gone(k, i):
                continue
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            for off, back in ((0, False), (-.5, True)):
                q = [((r0 + off) * math.cos(a), (r0 + off) * math.sin(a), z0), ((r0 + off) * math.cos(b), (r0 + off) * math.sin(b), z0),
                     ((r1 + off) * math.cos(b), (r1 + off) * math.sin(b), z1), ((r1 + off) * math.cos(a), (r1 + off) * math.sin(a), z1)]
                if back:
                    q.reverse()
                p.face([p.bm.verts.new(v) for v in q], mix(col(k, i), SOOT, .55 if back else 0), .75)


def radome():
    p = Part('radome')
    block(p, 0, 0, 22, 22, 8, PALE)
    windows(p, 0, 0, 22, 22, (4.4,), 4.0, (2.0, 1.8), .6, seed=13)
    p.post(0, 0, 8, 10.4, 8.4, 7.6, CONC, .75, 16)
    dome(p, 0, 0, 17.0, 10.0, WHITE, n=18, rings=8, low=-.72)
    p.box(0, -11.6, 2.6, 4, 1.2, 4.6, DARK)
    bar(p, (9, 9, 8), (9, 9, 19), .16, STEEL)
    p.post(9, 9, 19, 19.8, .4, .4, (1.8, .25, .15), 0.0, 6)
    p = Part('ruin_radome')
    shell(p, 0, 0, 22, 22, 8, PALE, 'radome', 3.2, .9, open_row=4.2)
    mound(p, 0, 0, 20, 20, 3.6, ASH, 'radome', 7)
    r = Random('radome')
    keep = [[r.random() < .80 - k * .16 - .3 * math.cos(i / 18 * 6.28) for i in range(18)] for k in range(8)]
    dome(p, 1.5, 0, 11.5, 9.6, mix(WHITE, SOOT, .25), n=18, rings=8, low=-.5, cut=lambda k, i: not keep[k][i])
    dome(p, 1.5, 0, 11.4, 9.4, mix(WHITE, SOOT, .65), n=18, rings=8, low=-.5, cut=lambda k, i: not keep[k][i])
    for i in range(0, 18, 3):
        a = 2 * math.pi * i / 18
        bar(p, (1.5 + 9.5 * math.cos(a), 9.5 * math.sin(a), 9), (1.5 + 4 * math.cos(a), 4 * math.sin(a), 19.6 - (i % 4)), .16, DARK)
    rubble(p, 0, 0, 28, 28, 3.0, [WHITE, PALE, DARK], 'radome', 32)


def rockets():
    p = Part('gantry')                                  # the pad and its tower; the rocket stands on it by itself
    p.post(0, 0, -6, 1.4, 24, 23, CONC, .75, 8)
    p.post(0, 0, 1.4, 1.7, 9, 9, SOOT, .75, 16)
    p.box(0, -18, 1.6, 8, 22, .5, SOOT)
    for a in range(8):
        t = 2 * math.pi * a / 8 + .39
        p.box(20.5 * math.cos(t), 20.5 * math.sin(t), 2.2, 1.0, 1.0, 1.4, AMBER)
    lattice(p, 0, 9.5, 1, 40, 5.0, CRIMSON, .28, 5.5)
    for z in (12, 21, 30, 38):
        p.box(0, 5.4, z, 2.6, 5.6, .7, OCHRE)
        p.box(0, 9.5, z, 6.0, 6.0, .4, DARK)
    p.post(0, 9.5, 40, 41, .5, .5, (1.8, .25, .15), 0.0, 6)
    for s in (-1, 1):
        lattice(p, s * 17, 13, 1, 30, 2.0, STEEL, .16, 5)
        p.box(s * 17, 12.4, 30.6, 3, 1, 1.6, (1.5, 1.3, 1.0), 0.0)
        p.post(s * 15, -14, 1, 6, 2.4, 2.4, WHITE, .75, 12)
        dome(p, s * 15, -14, 6, 2.4, WHITE, n=12, rings=3)
        bar(p, (s * 15, -14, 2), (s * 4, 0, 2), .3, OCHRE)
    p = Part('big_rocket')
    p.loft([(0, 2.4, 2.4, 2.4), (4, 2.6, 2.6, 2.6), (22, 2.6, 2.6, 2.6), (23, 2.2, 2.2, 2.2), (30, 2.2, 2.2, 2.2), (35, 1.1, 1.1, 1.1), (37.5, .08, .08, .08)], WHITE, .75, 16,
           cols=[SMOKE, WHITE, DARK, WHITE, CRIMSON, CRIMSON])
    p.loft([(9, 2.66, 2.66, 2.66), (12, 2.66, 2.66, 2.66)], CRIMSON, .75, 16)
    for a in range(4):
        q = Part('_')
        q.slab([(2.4, 6, 0, .4), (5.2, 1.0, 0, .25), (5.2, -1.6, 0, .25), (2.3, 0, 0, .4)], CRIMSON, .75)
        q.turn(Matrix.Rotation(a * math.pi / 2 + .785, 4, 'Y'))
        merge(p, q)
    p.tube(0, 0, -1.4, .6, 1.9, 1.3, STEEL, .75, 14)
    p.turn(Matrix.Rotation(math.pi / 2, 4, 'X'))        # upright
    p.turn(Matrix.Translation((0, 0, 3.2)))
    p = Part('ruin_gantry')
    p.post(0, 0, -6, 1.2, 24, 23, mix(CONC, SOOT, .7), .75, 8)
    mound(p, 0, -2, 26, 26, 2.8, SOOT, 'gantry', 7)
    lattice(p, 0, 9.5, 1, 13, 5.0, mix(CRIMSON, SOOT, .5), .28, 5.5)
    for a, b in (((-2.5, 7, 12), (-13, -8, 1.6)), ((2.5, 7, 12), (-8, -11, 1.6)), ((-2.5, 12, 12), (-17, -5, 3)), ((-9, -2, 5.5), (-6, -5, 5.5)), ((-13, -7, 2), (-9, -10, 2))):
        bar(p, a, b, .3, mix(CRIMSON, SOOT, .4))
    chunk(p, 7, -6, 3.0, 5, 13, 4.6, (.1, .3, .7), mix(WHITE, SOOT, .45))
    chunk(p, -8, 3, 2.4, 4.4, 8, 3.8, (.3, .1, -.5), mix(WHITE, SOOT, .6))
    rubble(p, 0, 0, 42, 42, 2.0, [WHITE, CRIMSON, STEEL, CONC], 'gantry', 48, (.6, 3.0))


def ammo():
    p = Part('ammo')                                    # a bunker under a bank of earth, its door to the south
    n = 14
    r = Random('ammo')
    pts, fs = [], []
    for k, (y, w, h) in enumerate(((-9, 12.5, 7.6), (0, 13, 8.0), (10, 12.5, 7.2), (17, 8, 1.0), (19, 4, -2))):
        for i in range(n + 1):
            a = math.pi * i / n
            pts.append((w * math.cos(a) * (1 + .12 * math.sin(a)), y, max(h * math.sin(a) ** .8, 0) * r.uniform(.94, 1.04) - (2.5 if i in (0, n) else 0)))
        if k:
            fs += [[(k - 1) * (n + 1) + i, (k - 1) * (n + 1) + i + 1, k * (n + 1) + i + 1, k * (n + 1) + i] for i in range(n)]
    fs += [list(range(n + 1)), [4 * (n + 1) + i for i in range(n + 1)], [k * (n + 1) for k in range(5)], [k * (n + 1) + n for k in range(5)]]
    p.solid(pts, fs, (.25, .38, .15), 1.0)
    p.box(0, -9.6, 3.4, 23, 1.6, 9.6, CONC, .75, .92)
    p.box(0, -10.6, 2.8, 7.4, .6, 5.6, (.38, .42, .40))
    p.box(0, -11.0, 2.8, .3, .4, 5.6, SMOKE)
    p.box(0, -10.6, 7.0, 3.0, .5, 1.6, AMBER)
    for s in (-1, 1):
        p.solid([(s * 8.5, -10, -2), (s * 10, -10, -2), (s * 10, -18, -2), (s * 8.5, -18, -2), (s * 8.5, -10, 6), (s * 10, -10, 6), (s * 10, -18, 1.4), (s * 8.5, -18, 1.4)],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], CONC, .75)
        p.post(s * 3, 6, 6.4, 9.4, .7, .7, TIN, .75, 8)
    p = Part('ruin_ammo')                               # it went up from the inside: a hole with a rim
    bowl(p, 21, 4.6, 'ammo', SOOT, (.27, .22, .16), 20)
    r = Random('ammo2')
    for _ in range(12):
        a = r.uniform(0, 6.3)
        q = r.uniform(9, 20)
        chunk(p, q * math.cos(a), q * math.sin(a), r.uniform(.8, 3.2), r.uniform(2, 6), r.uniform(1.5, 3), 1.3, (r.uniform(-.8, .8), r.uniform(-.8, .8), a), mix(CONC, SOOT, r.uniform(.2, .6)))
    girders(p, 0, 0, 24, 20, 6, 'ammo', 6)


def port():
    conc = (.50, .50, .48)
    p = Part('pens')                                    # submarine pens, their mouths to the east
    p.box(-4, 0, 5, 64, 92, 26, conc, .75, .985)
    p.box(-4, 0, 20, 66, 94, 5, mix(conc, DARK, .25))
    for y in range(-40, 41, 10):
        p.box(-4, y, 23, 62, 3.0, 1.4, mix(conc, DARK, .45))
    for k in range(4):
        y = -33 + k * 22
        p.box(28.4, y, 6.2, 1.6, 16, 13.4, (.035, .04, .05))
        p.box(29.0, y, 13.6, 1.6, 17, 1.2, CRIMSON)
        for s in (-1, 1):
            p.box(29.4, y + s * 8.6, 6, 2.0, 1.4, 14, mix(conc, PALE, .5))
        p.box(29.8, y, 12.2, .6, 5, .9, LIT, 0.0)
        if k in (0, 2):                                 # one lies half outside
            p.loft([(-13, 2.5, 2.2, 2.2, 0, 0), (9, 2.4, 2.0, 2.2, 0, 0), (17, .5, .6, .6, 0, -.3)], (.20, .22, .25), .75, 12)
            q = Part('_')
            q.loft([(26, 2.5, 2.2, 2.2, 0, 0), (44, 2.6, 2.2, 2.2, 0, 0), (56, 1.8, 1.4, 1.7, 0, 0), (62, .3, .4, .4, 0, -.2)], (.20, .22, .25), .75, 12)
            q.box(0, 40, 3.2, 1.8, 6, 3.4, (.17, .19, .22), .75, .8)
            q.turn(Matrix.Translation((0, y, -7.6)) @ Matrix.Rotation(-math.pi / 2, 4, 'Z'))
            merge(p, q)
    for s in (-1, 1):
        p.post(-22, s * 30, 22, 26, 4, 3.4, conc, .75, 8)
        p.box(-10, s * 20, 24, 6, 6, 3, DARK)
    p = Part('ruin_pens')
    p.box(-4, 0, 0, 64, 92, 16, mix(conc, SOOT, .45), .75, .985)
    shell(p, -4, 0, 64, 92, 21, conc, 'pens', 5.0, 4.0, .98, .04)
    mound(p, -4, 0, 56, 84, 12.5, ASH, 'pens', 10)
    r = Random('pens')
    for k in range(13):                                 # slabs of the roof, thick as a house
        chunk(p, -4 + r.uniform(-24, 24), r.uniform(-38, 38), r.uniform(9, 14.5), r.uniform(12, 22), r.uniform(9, 16), 4.0, (r.uniform(-.45, .45), r.uniform(-.45, .45), r.uniform(0, 3.1)), mix(conc, SOOT, r.uniform(.05, .5)))
    for k in range(4):
        p.box(28.6, -33 + k * 22, 4.6, 1.6, 15, 9, (.03, .03, .04))
    girders(p, -4, 0, 56, 80, 24, 'pens', 20)
    rubble(p, 0, 0, 72, 96, 11.0, [conc, DARK], 'pens', 46, (1.4, 4.4))

    p = Part('crane')                                   # its arm over the water, to the east
    for x in (-5, 5):
        for y in (-6, 6):
            bar(p, (x, y, .4), (x * .7, y * .7, 17), .55, OCHRE)
            p.box(x, y, .7, 1.4, 3.4, 1.5, SMOKE)
        bar(p, (x, -6, 6), (x, 6, 6), .32, OCHRE)
    for y in (-6, 6):
        bar(p, (-5, y, 6), (5, y, 6), .32, OCHRE)
    p.box(0, 0, 17.6, 9, 10, 1.4, OCHRE)
    p.box(-1.5, 0, 21, 8, 6, 5.6, mix(OCHRE, WHITE, .25))
    p.box(3.0, -1.6, 21.4, 1.4, 2.4, 2.8, GLASS, .5)
    p.box(-8.5, 0, 20.6, 6.4, 5.4, 3.4, DARK)
    for s in (-1, 1):
        bar(p, (2, s * 1.6, 23), (36, s * .5, 40), .36, OCHRE)
        bar(p, (0, s * 1.6, 31), (36, s * .4, 40.6), .12, SMOKE)
        bar(p, (-1, s * 1.8, 23), (0, s * 1.6, 31.4), .34, OCHRE)
        bar(p, (-8, s * 1.8, 22), (0, s * 1.6, 31.2), .18, OCHRE)
    for k in range(8):
        t = k / 8
        bar(p, (2 + 34 * t, -1.6 + 1.1 * t, 23 + 17 * t), (2 + 34 * (t + .125), 1.6 - 1.1 * (t + .125), 23 + 17 * (t + .125)), .14, OCHRE)
    bar(p, (36, 0, 40), (36, 0, 14), .09, SMOKE)
    p.box(36, 0, 12.6, 5.6, 2.4, 2.4, CRIMSON)
    p.post(36, 0, 40.4, 41.2, .4, .4, (1.8, .25, .15), 0.0, 6)
    p = Part('ruin_crane')
    ink = mix(OCHRE, SOOT, .4)
    for x in (-5, 5):
        for y in (-6, 6):
            bar(p, (x, y, .4), (x * .8 + (1.5 if y > 0 else 0), y * .8, 7 + (x + y) * .35), .55, ink)
    chunk(p, 4, 3, 5.0, 9, 10, 1.4, (.5, .35, .2), ink)
    chunk(p, 9, 6, 4.0, 8, 6, 5.0, (.9, .3, .6), mix(OCHRE, SOOT, .3))
    chunk(p, -3, -5, 2.2, 6, 5, 3.2, (.2, .4, .3), DARK)
    for s in (-1, 1):
        bar(p, (6, 4 + s * 1.6, 4), (40, 14 + s * .6, -3), .36, ink)
    rubble(p, 2, 2, 22, 22, 1.8, [OCHRE, DARK, STEEL], 'crane', 22, (.5, 2.2))

    p = Part('store')                                   # a warehouse
    p.box(0, 0, -1.2, 27, 47, 5, CONC)
    p.box(0, 0, 5.4, 24, 44, 8.6, mix(BRICK, PALE, .25))
    gable(p, 0, 0, 24, 44, 9.6, 15, (.40, .42, .44), .9, mix(BRICK, PALE, .25))
    for s in (-1, 1):
        for y in (-14, 0, 14):
            p.box(s * 12.1, y, 4.3, .5, 7, 6.0, mix(DARK, OLIVE, .4))
            p.box(s * 12.3, y, 7.7, .6, 7.6, .7, CRIMSON)
        windows(p, 0, 0, 24, 44, (8.4,), 4.8, (1.8, 1.0), .5, 'ew', 17)
        p.box(0, s * 22.1, 4.6, 8, .5, 6.6, mix(DARK, OLIVE, .4))
        p.box(s * 13.6, 0, .9, 2.6, 44, 1.3, PALE)
    for y in (-15, -5, 5, 15):
        p.box(0, y, 15, 3.0, 4.0, 1.0, TIN)
    p = Part('ruin_store')
    p.box(0, 0, -1.2, 27, 47, 5, mix(CONC, SOOT, .5))
    shell(p, 0, 0, 24, 44, 10, mix(BRICK, PALE, .25), 'store', 3.4, .9, .95, .14)
    mound(p, 0, 0, 22, 41, 4.0, SOOT, 'store', 7)
    for k, y in enumerate((-18, -9, 0, 9, 18)):         # roof frames
        if k != 3:
            bar(p, (-11.5, y, 8.6), (0, y + k - 2, 13.4 - k), .28, DARK)
            bar(p, (0, y + k - 2, 13.4 - k), (10, y + 2, 5.5 + (k % 2) * 3), .28, DARK)
    rubble(p, 0, 0, 30, 50, 3.4, [BRICK, (.40, .42, .44), CONC], 'store', 42)

    p = Part('pump')                                    # pumps, pipes and a small tank
    p.box(0, 0, -1.6, 26, 20, 5, CONC)
    block(p, -5, 0, 12, 12, 6.4, mix(PALE, OLIVE, .3))
    windows(p, -5, 0, 12, 12, (3.8,), 3.6, (1.7, 1.6), .6, seed=19)
    p.post(8, 3, .9, 7.4, 3.2, 3.2, WHITE, .75, 14)
    dome(p, 8, 3, 7.4, 3.2, WHITE, n=14, rings=3)
    for y in (-7, -5.4, -3.8):
        bar(p, (-1, y, 2.4), (12.6, y, 2.4), .42, OCHRE)
        bar(p, (5, y, 1), (5, y, 2.4), .3, STEEL)
    p.box(-5, 0, 7.4, 4, 4, 1.6, DARK)
    p = Part('ruin_pump')
    p.box(0, 0, -1.6, 26, 20, 5, mix(CONC, SOOT, .6))
    shell(p, -5, 0, 12, 12, 6.4, mix(PALE, OLIVE, .3), 'pump', 2.6, .8)
    mound(p, -5, 0, 11, 11, 2.2, SOOT, 'pump', 5)
    chunk(p, 8, 3, 2.0, 6, 6, 2.4, (.3, .4, .2), mix(WHITE, SOOT, .5))
    bar(p, (-1, -5, 2), (12, -8, 4.6), .4, mix(OCHRE, SOOT, .4))
    bar(p, (2, -4, 1.4), (13, -3, 1.6), .4, mix(OCHRE, SOOT, .5))
    rubble(p, 0, 0, 28, 22, 1.4, [PALE, DARK, OCHRE], 'pump', 22, (.5, 2.0))


# ---------------------------------------------------------------- runways and holes in the ground

def strips():
    slab = (.33, .32, .31)
    p = Part('runway')                                  # a fifth of a runway: 172 m of it
    p.box(0, 0, 0, 40, 172, 1.2, slab)
    for y in range(-2, 3):
        p.box(0, y * 34.4, .66, 1.6, 17, .1, WHITE)
    for s in (-1, 1):
        p.box(s * 19, 0, .66, .8, 172, .1, CRIMSON)
        for y in range(-75, 76, 30):
            p.box(s * 21.2, y, .9, 1.4, 1.4, 1.2, (1.6, .5, .3), 0.0)
    for y in range(-80, 81, 16):                        # the joints between the slabs, and the dirt of many wheels
        p.box(0, y, .635, 38, .35, .06, mix(slab, SOOT, .5))
    for x in (-5, 5):
        p.box(x, 0, .64, 2.6, 172, .05, mix(slab, SOOT, .35))
    p = Part('ruin_runway')
    r = Random('runway')
    holes = [(-6, 38, 17), (7, -8, 19), (-3, -56, 16)]
    p.box(0, 0, -.6, 40, 172, 1.0, mix(EARTH, SOOT, .4))
    for i in range(5):
        for j in range(22):
            x, y = -16 + i * 8, -84 + j * 8 + .0
            near = min(math.hypot(x - a, y - b) / c for a, b, c in holes)
            if near < .62:
                continue
            k = max(1.25 - near, 0) * .55
            chunk(p, x + r.uniform(-1, 1) * k * 3, y + r.uniform(-1, 1) * k * 3, .1 + k * 2.6, 7.8 - k * 3, 7.8 - k * 3, 1.0,
                  (r.uniform(-1, 1) * k, r.uniform(-1, 1) * k, r.uniform(-1, 1) * k), mix(slab, SOOT, min(k * 1.2, .6)))
    for a, b, c in holes:
        q = Part('_')
        bowl(q, c * .82, 1.5, (a, b).__repr__(), SOOT, EARTH, 14)
        q.turn(Matrix.Translation((a, b, -.05)))
        merge(p, q)
    p = Part('crater')
    bowl(p, 15, 1.5, 'crater')
    p = Part('crater_small')
    bowl(p, 6.5, .9, 'small', n=12)
    p = Part('crater_big')
    bowl(p, 44, 4.8, 'big', SOOT, EARTH, 26)
    p = Part('scorch')                                  # where fire bombs burnt
    r = Random('scorch')
    for n_, rad, z, col in ((15, 17, .30, (.17, .15, .11)), (13, 12, .36, (.09, .08, .08))):
        pts = [(rad * r.uniform(.72, 1.1) * math.cos(2 * math.pi * i / n_), rad * r.uniform(.72, 1.1) * math.sin(2 * math.pi * i / n_)) for i in range(n_)]
        p.solid([(x, y, z) for x, y in pts] + [(x * 1.03, y * 1.03, -1) for x, y in pts], [list(range(n_)), list(range(n_, 2 * n_))] + [[i, (i + 1) % n_, n_ + (i + 1) % n_, n_ + i] for i in range(n_)], col, .75)


# ---------------------------------------------------------------- the yards

class Yard:
    """The ground a base stands on: slabs, roads, fences, lamps and what lies about. e = metres east, s = metres south."""

    def __init__(self, name):
        self.p = Part('yard_' + name)
        self.r = Random(name)

    def pad(self, e0, s0, e1, s1, col=GRAVEL, top=.5):
        self.p.box((e0 + e1) / 2, -(s0 + s1) / 2, (top - 1.4) / 2, abs(e1 - e0), abs(s1 - s0), top + 1.4, col)

    def road(self, e0, s0, e1, s1, w=9, col=TAR, top=.72, line=True):
        if abs(e1 - e0) > abs(s1 - s0):
            self.pad(min(e0, e1) - w / 2, s0 - w / 2, max(e0, e1) + w / 2, s0 + w / 2, col, top)
        else:
            self.pad(e0 - w / 2, min(s0, s1) - w / 2, e0 + w / 2, max(s0, s1) + w / 2, col, top + .05)
        if line:
            n = int(max(abs(e1 - e0), abs(s1 - s0)) / 12)
            for i in range(n):
                k = (i + .5) / n
                e, s = e0 + (e1 - e0) * k, s0 + (s1 - s0) * k
                self.p.box(e, -s, top + .10, 4.5 if e0 != e1 else .5, .5 if e0 != e1 else 4.5, .06, SAND)

    def fence(self, e0, s0, e1, s1, gates=()):
        """Round the outside. gates: (side n/s/e/w, where along it)."""
        for side, a0, a1, at in (('n', e0, e1, s0), ('s', e0, e1, s1), ('w', s0, s1, e0), ('e', s0, s1, e1)):
            n = int((a1 - a0) / 12)
            for i in range(n):
                a, b = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
                if any(g[0] == side and abs((a + b) / 2 - g[1]) < 10 for g in gates):
                    continue
                m = (a + b) / 2
                x, y = (m, -at) if side in 'ns' else (at, -m)
                self.p.box(x, y, 1.6, b - a if side in 'ns' else .14, .14 if side in 'ns' else b - a, 2.4, (.34, .36, .33))
                x, y = (a, -at) if side in 'ns' else (at, -a)
                self.p.box(x, y, 1.6, .5, .5, 4.4, STEEL)
        for e, s in ((e0, s0), (e1, s0), (e0, s1), (e1, s1)):     # a lookout at each corner
            lattice(self.p, e, -s, -1, 9, 3.2, (.40, .36, .28), .2, 5)
            self.p.box(e, -s, 10.4, 4.6, 4.6, 2.6, mix(OLIVE, DIRT, .4))
            self.p.box(e, -s, 12.8, 5.6, 5.6, .5, DARK)

    def lamp(self, e, s):
        self.p.post(e, -s, 0, 9, .22, .14, STEEL, .75, 6)
        self.p.box(e, -s, 9.1, 2.4, .9, .5, (1.6, 1.25, .75), 0.0)

    def lamps(self, e0, s0, e1, s1, n):
        for i in range(n):
            k = i / max(n - 1, 1)
            self.lamp(e0 + (e1 - e0) * k, s0 + (s1 - s0) * k)

    def truck(self, e, s, turn=0.0, col=OLIVE, top=.8):
        m = Matrix.Translation((e, -s, top)) @ Matrix.Rotation(turn, 4, 'Z')
        q = Part('_')
        q.box(0, 3.4, 1.7, 2.5, 2.4, 2.3, col, .75, .9)
        q.box(0, 4.5, 2.2, 2.2, .3, 1.0, GLASS, .5)
        q.box(0, -1.3, 2.1, 2.7, 6.2, 2.9, mix(col, SAND, .35), .75, .92)
        q.box(0, 0, .75, 2.5, 9.0, .5, SMOKE)
        for y in (3.2, -1.6, -3.4):
            q.box(0, y, .55, 2.9, 1.2, 1.1, SMOKE)
        q.turn(m)
        merge(self.p, q)

    def crates(self, e, s, n=8, top=.6):
        for _ in range(n):
            z = self.r.uniform(1.4, 2.8)
            chunk(self.p, e + self.r.uniform(-6, 6), -s + self.r.uniform(-6, 6), top + z / 2, z, z * self.r.uniform(.8, 1.6), z, (0, 0, self.r.choice((0, .1, 1.5, -.2))), self.r.choice((OCHRE, (.50, .38, .24), OLIVE, (.45, .33, .22))))

    def boxes(self, e, s, rows, cols, top=.6):
        """Shipping containers in stacks."""
        for i in range(cols):
            for j in range(rows):
                for k in range(self.r.randrange(0, 3)):
                    self.p.box(e + i * 3.2, -(s + j * 8), top + 1.4 + k * 2.7, 2.8, 7.2, 2.6, self.r.choice((CRIMSON, OCHRE, (.24, .38, .46), (.36, .42, .30), TIN, RUSTY)))

    def pipe(self, e0, s0, e1, s1, r=.7, z=1.7, col=OCHRE):
        bar(self.p, (e0, -s0, z), (e1, -s1, z), r, col)
        n = max(int(math.hypot(e1 - e0, s1 - s0) / 14), 1)
        for i in range(n + 1):
            k = i / n
            self.p.box(e0 + (e1 - e0) * k, -(s0 + (s1 - s0) * k), z / 2, 1.6, 1.6, z, CONC)

    def ring(self, e, s, r, col=GRAVEL, top=.6):
        self.p.post(e, -s, -1, top, r, r, col, .75, 20)


def yards():
    y = Yard('strip')                                   # beside a runway (both airfields); the runway itself is made of targets
    y.pad(43, -330, 150, 330, (.40, .38, .35), .62)
    y.pad(58, -330, 80, 330, TAR, .70)
    for s in (-344, -172, 0, 172, 344):
        y.pad(20, s - 11, 58, s + 11, TAR, .66)
        for k in range(5):
            y.p.box(24 + k * 8, -s, .70, 4.4, .6, .06, AMBER)
    for k in range(-10, 11):
        y.p.box(69, k * 32, .74, .7, 14, .06, AMBER)
    for s in range(-300, 301, 75):                      # stands with their numbers' frames
        y.p.box(104, -s, .66, 40, .6, .06, WHITE)
    y.pad(-146, -230, -46, 250, GRAVEL, .55)
    y.road(-52, -230, -52, 250, 9)
    y.pad(-56, -5, -20, 5, TAR, .66)
    y.fence(-150, -452, 158, 452, (('w', 0), ('w', 24)))
    y.lamps(153, -300, 153, 300, 9)
    y.lamps(-45, -210, -45, 230, 7)
    for s in (-250, 0, 250):
        y.truck(88, s, .3)
        y.truck(94, s + 9, .1, mix(OCHRE, OLIVE, .3))
    y.crates(-120, -218)
    y.crates(100, 282, 12)
    y.boxes(-128, 208, 4, 5)

    y = Yard('depot')
    y.pad(-186, -128, 186, 98, GRAVEL)
    y.road(-186, 20, 200, 20)
    y.road(0, -128, 0, 110)
    for e, s in ((-150, -90), (-88, -96), (88, -84), (150, -90), (-150, 66), (-88, 60), (92, 72), (154, 66)):
        y.ring(e, s, 17, mix(DIRT, SOOT, .25), .66)
        for k in range(18):                             # an earth bank round each tank
            a = 2 * math.pi * k / 18
            y.p.box(e + 17 * math.cos(a), -s + 17 * math.sin(a), 1.2, 6.2, 6.2, 2.4, mix(DIRT, MOSS, .45), .75, .6)
        y.pipe(e, s + (18 if s < 0 else -18), e, 8 if s < 0 else 32)
    y.pipe(-160, 8, 164, 8)
    y.pipe(-160, 32, 164, 32)
    y.pipe(-160, 11, 164, 11, .5, 1.4, WHITE)
    y.fence(-205, -205, 205, 205, (('e', 20), ('w', 20)))
    y.lamps(-120, 26, 120, 26, 6)
    y.lamps(8, -120, 8, 100, 4)
    for e in (22, 34, 46):
        y.truck(e, 48, 1.57, mix(WHITE, STEEL, .4))
    y.pad(-64, 110, 140, 190, (.42, .41, .38), .55)
    y.crates(-14, 122, 9)
    y.boxes(36, 128, 5, 7)

    y = Yard('works')
    y.pad(-186, -124, 208, 106, (.40, .39, .36))
    y.road(-222, 84, 222, 84)
    y.road(66, -210, 66, 222)
    y.road(-66, -124, -66, 84)
    y.pad(-52, -196, 34, -132, GRAVEL)
    for s in (-104, -98):                               # rails into the works
        y.p.box(-20, -s, .62, 330, .5, .4, STEEL)
    for k in range(40):
        y.p.box(-180 + k * 8, 101, .56, 1.2, 9, .16, (.34, .26, .20))
    for k in range(6):
        y.p.box(-160 + k * 19, 101, 2.4, 16, 5, 2.6, (RUSTY, DARK, MOSS)[k % 3])
        y.p.box(-160 + k * 19, 101, .9, 14, 4, .9, SMOKE)
    for e, s in ((86, -60), (100, -60), (86, -44), (100, -44)):
        y.p.post(e, -s, 0, 11, 5.2, 5.2, TIN, .75, 14)
        y.p.post(e, -s, 11, 13, 5.2, 1.4, STEEL, .75, 14)
    y.pipe(80, -52, 46, -20, .8, 6)
    y.p.box(104, 4, 4, 34, 22, 8, mix(BRICK, DARK, .3))
    gable(y.p, 104, 4, 34, 22, 8, 12, DARK)
    windows(y.p, 104, 4, 34, 22, (4.6,), 4.4, lit=.7, seed=31)
    mound(y.p, -104, 36, 34, 44, 8, (.13, .12, .13), 'coal', 7)
    y.crates(100, 60, 14)
    y.boxes(-120, 44, 3, 10)
    y.fence(-224, -224, 224, 224, (('e', 84), ('w', 84), ('n', 66), ('s', 66)))
    y.lamps(-200, 92, 200, 92, 9)
    y.lamps(74, -190, 74, 190, 7)
    for e, s, t in ((80, 34, 0), (80, 18, 0), (-70, 98, 1.57), (20, 98, 1.57)):
        y.truck(e, s, t)

    y = Yard('power')
    y.pad(-180, -170, 150, 150, (.41, .40, .37))
    y.road(-222, 76, 222, 76)
    y.road(66, -200, 66, 220)
    for e, s in ((-104, -118), (-104, -58), (-50, -130)):
        y.ring(e, s, 25, (.36, .36, .35), .66)
        y.pipe(e + 14, s + 12, -30, -40, 1.3, 2.4, mix(STEEL, WHITE, .3))
    y.pipe(66, 40, 30, 10, .5, 2, WHITE)
    mound(y.p, 124, 0, 40, 60, 11, (.13, .12, .13), 'coal', 8)       # the coal, and the belt that carries it in
    bar(y.p, (112, -10, 2), (46, 12, 21), 1.6, mix(STEEL, OCHRE, .3))
    for k in (.25, .5, .75):
        e = 112 - 66 * k
        y.p.box(e, -10 + 22 * k, 1 + 9.5 * k, 1, 1, 19 * k + 2, STEEL)
    for e in (-190, -120, 130, 200):                    # the lines out
        lattice(y.p, e, -206, 0, 26, 3.6, STEEL, .22, 6)
        y.p.box(e, -206, 22, 15, .8, .7, STEEL)
        y.p.box(e, -206, 17, 19, .8, .7, STEEL)
    for a, b in ((-190, -120), (-120, 130), (130, 200)):
        for o, z in ((-7, 21.6), (7, 21.6), (-9, 16.6), (9, 16.6)):
            bar(y.p, (a + o, -206, z), (b + o, -206, z), .10, SMOKE)
    y.fence(-224, -224, 224, 224, (('e', 76), ('w', 76), ('n', 66), ('s', 66)))
    y.lamps(-200, 84, 200, 84, 9)
    y.lamps(74, -190, 74, 200, 8)
    y.crates(40, 110, 10)
    for e in (-90, -76, 90):
        y.truck(e, 92, 1.57)

    y = Yard('command')
    y.pad(-64, 26, 64, 140, PALE, .56)                  # the parade ground
    for k in range(7):
        y.p.box(-48 + k * 16, -84, .60, .7, 96, .06, WHITE)
    y.ring(0, 84, 17, CRIMSON, .66)
    y.ring(0, 84, 13.5, WHITE, .72)
    y.ring(0, 84, 7, SMOKE, .78)
    y.pad(-60, -44, 60, 40, (.43, .42, .39), .58)
    y.road(-84, -190, -84, 200)
    y.road(84, -190, 84, 200)
    y.road(-222, 154, 222, 154)
    y.road(-84, -60, 84, -60)
    y.pad(-156, -130, -92, 146, GRAVEL)
    y.pad(92, -140, 166, 146, GRAVEL)
    for s in (-1, 1):
        for k in range(7):
            y.lamp(s * 58, 40 + k * 16)
        for k in range(5):                              # hedges
            y.p.box(s * 70, -(34 + k * 24), 1.4, 3, 18, 2.0, (.16, .32, .12), 1.0)
        for k in range(4):
            y.truck(s * 74, -20 + k * 12, 0, SMOKE if k % 2 else OLIVE)
    y.fence(-224, -224, 224, 224, (('e', 154), ('w', 154)))
    y.lamps(-200, 162, 200, 162, 9)
    y.crates(138, 116, 10)
    y.pad(-36, -184, 36, -120, GRAVEL)

    y = Yard('rockets')
    for e, s in ((-112, -70), (0, -136), (112, -70)):
        y.ring(e, s, 36, (.44, .43, .40), .56)
        y.ring(e, s, 27, (.36, .35, .34), .64)
    y.road(-112, -70, -112, 60, 12)
    y.road(112, -70, 112, 60, 12)
    y.road(0, -136, 0, 60, 12)
    y.road(-222, 60, 222, 60, 12)
    y.pad(-150, 78, 150, 190, GRAVEL)
    y.pipe(112, 40, 112, -40, .8, 1.8, WHITE)
    y.pipe(150, 48, -128, 48, .8, 1.8, WHITE)
    y.pipe(-128, 48, -128, -50, .8, 1.8, WHITE)
    y.pipe(16, 48, 16, -110, .8, 1.8, WHITE)
    for k in range(3):                                  # rockets lying on their wagons
        e = 12 + k * 22
        y.p.loft([(-120, .1, .1, .1, e, 4.4), (-126, 1.9, 1.9, 1.9, e, 4.4), (-150, 1.9, 1.9, 1.9, e, 4.4)], WHITE, .75, 12, cols=[CRIMSON, WHITE])
        for s in (128, 136, 146):
            y.p.box(e, -s, 1.6, 4.4, 2.6, 2.2, DARK)
    y.fence(-224, -224, 224, 224, (('e', 60), ('w', 60)))
    y.lamps(-200, 70, 200, 70, 9)
    y.crates(146, 100, 12)
    y.truck(-90, 44, 1.57)
    y.truck(-70, 44, 1.57)
    y.truck(86, 76, 1.57)

    y = Yard('arsenal')
    y.pad(-180, 76, 180, 190, GRAVEL)
    for s in (-88, -8, 66):
        y.road(-190, s, 190, s, 8)
    y.road(-194, -160, -194, 80, 8)
    y.road(194, -160, 194, 80, 8)
    y.road(0, 66, 0, 222, 8)
    for e in (-132, -44, 44, 132):
        for s in (-122, -42, 36):
            y.pad(e - 9, s + 10, e + 9, s + 34, (.42, .41, .38), .58)
            y.crates(e + 24, s + 18, 3, .4)
            for k in (-1, 1):                           # banks between them, meant to stop one taking the next with it
                y.p.box(e + k * 22, -(s - 2), 1.4, 6, 32, 3.8, mix(DIRT, MOSS, .5), .75, .6)
    for s in (98, 104):
        y.p.box(0, -s, .62, 380, .5, .4, STEEL)
    for k in range(7):
        y.p.box(-150 + k * 19, -101, 2.6, 16, 5, 3.2, (MOSS, RUSTY, DARK)[k % 3])
    y.fence(-224, -224, 224, 224, (('s', 0),))
    y.lamps(-170, 74, 170, 74, 8)
    for e in (-20, 20, 34):
        y.truck(e, 82, 1.57)
    y.boxes(60, 164, 3, 14)

    y = Yard('harbor')
    y.pad(-160, -228, 34, 228, (.43, .42, .40), .55)
    y.p.box(35, 0, -8, 5, 460, 17.6, CONC)               # the quay's wall, down into the water
    for k in range(-22, 23):
        y.p.box(38.0, k * 10, -2.2, 1.2, 1.6, 4.4, SMOKE)
        if k % 2:
            y.p.post(33, k * 10, .8, 2.0, .7, .9, SMOKE, .75, 8)
    for e in (17, 27):                                  # the cranes' rails
        y.p.box(e, -55, .62, .5, 330, .4, STEEL)
    y.road(-6, -70, -6, 222, 10)
    y.road(-160, -70, -6, -70, 10)
    y.road(-96, -220, -96, 222, 9)
    y.boxes(4, 26, 8, 3)
    y.boxes(4, 128, 9, 3)
    y.boxes(-20, 176, 5, 4)
    y.crates(-22, -44, 14)
    y.crates(-120, 160, 12)
    y.lamps(12, -60, 12, 220, 9)
    y.lamps(-104, -210, -104, 210, 9)
    y.p.box(72, -234, -7, 78, 9, 16.6, CONC)             # the mole, with a light at its end
    y.p.post(106, -234, 1, 13, 2.6, 1.9, WHITE, .75, 12)
    y.p.post(106, -234, 5, 8, 2.4, 2.2, CRIMSON, .75, 12)
    y.p.post(106, -234, 13, 15.4, 1.6, 1.6, (1.7, 1.3, .6), 0.0, 10)
    y.p.post(106, -234, 15.4, 17, 2.4, .3, CRIMSON, .75, 12)
    for s, t in ((60, 0), (74, 0), (-20, 0)):
        y.truck(-14, s, t)


# ---------------------------------------------------------------- the bombs

def bombs():
    green = (.36, .40, .30)

    def fins(p, y0, r, wide, col, n=4, long=.5):
        for a in range(n):
            q = Part('_')
            q.slab([(r * .5, y0 + long, 0, .06), (wide, y0 + long * .3, 0, .05), (wide, y0 - long * .5, 0, .05), (r * .5, y0 - long * .4, 0, .06)], col, .75)
            q.turn(Matrix.Rotation(a * 2 * math.pi / n + .78, 4, 'Y'))
            merge(p, q)
    p = Part('bomb')
    p.loft([(1.9, .02, .02, .02), (1.6, .18, .18, .18), (1.0, .34, .34, .34), (-.3, .36, .36, .36), (-1.4, .16, .16, .16), (-1.8, .12, .12, .12)], green, .75, 12, cols=[AMBER, AMBER, green, green, (.30, .33, .25)])
    fins(p, -1.5, .2, .46, (.30, .33, .25))
    p = Part('bomb_cluster')
    p.loft([(1.7, .06, .06, .06), (1.35, .30, .30, .30), (1.1, .40, .40, .40), (-1.0, .40, .40, .40), (-1.6, .22, .22, .22)], WHITE, .75, 12, cols=[CRIMSON, CRIMSON, WHITE, STEEL])
    p.loft([(.3, .41, .41, .41), (.1, .41, .41, .41)], AMBER, .75, 12)
    fins(p, -1.5, .3, .62, STEEL, 6)
    p = Part('bomblet')
    p.loft([(.5, .05, .05, .05), (.3, .22, .22, .22), (-.3, .22, .22, .22), (-.5, .10, .10, .10)], AMBER, .75, 8)
    fins(p, -.5, .2, .36, SMOKE, 4, .3)
    p = Part('bomb_fire')
    p.loft([(2.0, .10, .10, .10), (1.5, .36, .36, .36), (.6, .46, .46, .46), (-.8, .46, .46, .46), (-1.6, .34, .34, .34), (-2.0, .12, .12, .12)], TIN, .75, 12, cols=[ORANGE, TIN, TIN, TIN, ORANGE])
    p.loft([(.2, .475, .475, .475), (-.2, .475, .475, .475)], ORANGE, .75, 12)
    p = Part('bomb_deep')
    p.loft([(3.0, .02, .02, .02), (2.3, .20, .20, .20), (1.6, .27, .27, .27), (-1.6, .27, .27, .27), (-2.4, .18, .18, .18)], (.24, .25, .28), .75, 12, cols=[STEEL, STEEL, (.24, .25, .28), SMOKE])
    p.loft([(.9, .285, .285, .285), (.6, .285, .285, .285)], AMBER, .75, 12)
    fins(p, -2.1, .26, .60, SMOKE)
    p = Part('bomb_smart')
    p.loft([(2.1, .12, .12, .12), (1.9, .20, .20, .20), (1.5, .20, .20, .20), (1.2, .34, .34, .34), (-1.0, .34, .34, .34), (-1.7, .22, .22, .22)], (.72, .74, .76), .75, 12, cols=[(1.6, .2, .15), DARK, (.72, .74, .76), (.72, .74, .76), STEEL])
    fins(p, 1.5, .2, .56, ORANGE, 4, .3)
    fins(p, -1.5, .3, .86, SMOKE, 4, .7)
    p = Part('bomb_giant')
    p.loft([(3.6, .1, .1, .1), (3.0, .62, .62, .62), (1.8, 1.02, 1.02, 1.02), (-1.6, 1.02, 1.02, 1.02), (-3.0, .55, .55, .55), (-3.6, .5, .5, .5)], (.42, .42, .36), .75, 18, cols=[CRIMSON, CRIMSON, (.42, .42, .36), (.42, .42, .36), SMOKE])
    for y in (1.2, -1.0):
        p.loft([(y, 1.05, 1.05, 1.05), (y - .24, 1.05, 1.05, 1.05)], AMBER, .75, 18)
    fins(p, -3.2, .8, 1.4, SMOKE, 4, 1.1)


def make_all():
    for f in (tank, works, bunker, shed, small, tower, hq, barracks, power, radome, rockets, ammo, port, strips, yards, bombs):
        f()
