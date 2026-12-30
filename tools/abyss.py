"""The deep: EMPEROR, who goes down to the bottom of the trench, and what lives there. Called from models.py (alone with -- abyss); shapes.py has the parts.

Same axes as there: x right, y forward, z up. What swims has its nose at y = 0 and its tail at y = -L: beast.gdshader bends it along a line of points (game/beast.gd). A face's alpha: 1 skin, .5 an eye (wet, it
throws the lamp back), 0 it glows by itself.
"""
import math
import random

from mathutils import Matrix, Vector

from flock import swung
from shapes import AMBER, GLASS, ORANGE, SMOKE, STEEL, WHITE, Part, bar, canopy, fin_rudder, lamps, lid, merge, nozzle


# ---------------------------------------------------------------- how something that lives is drawn

def fine(rows, m):
    """The same body with m rings, rounded between those given. rows: (y, half width, up, down[, x, z])."""
    rows = [tuple(r) + (0,) * (6 - len(r)) for r in rows]
    out = []
    n = len(rows)
    y0, y1 = rows[0][0], rows[-1][0]
    for k in range(m):
        y = y0 + (y1 - y0) * k / (m - 1)
        i = max(j for j in range(n - 1) if rows[j][0] >= y - 1e-9)
        a, b, c, d = rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, n - 1)]
        f = (y - b[0]) / (c[0] - b[0])
        r = [y]
        for q in range(1, 6):
            s0 = (c[q] - a[q]) / (c[0] - a[0]) if c[0] != a[0] else 0
            s1 = (d[q] - b[q]) / (d[0] - b[0]) if d[0] != b[0] else 0
            h = c[0] - b[0]
            v = (2 * f**3 - 3 * f**2 + 1) * b[q] + (f**3 - 2 * f**2 + f) * h * s0 + (-2 * f**3 + 3 * f**2) * c[q] + (f**3 - f**2) * h * s1
            r.append(max(v, .02) if q < 4 else v)
        out.append(tuple(r))
    return out


def skin(p, rows, n, paint, sq=2.0, cap=True, soft=True):
    """Rings joined along y, each face in the colour paint(y, angle, x, z) gives it (angle: 0 right, pi/2 up, -pi/2 below)."""
    rings = []
    for y, w, u, d, cx, cz in rows:
        ring = []
        for i in range(n):
            t = 2 * math.pi * i / n
            c, s = math.cos(t), math.sin(t)
            ring.append(p.bm.verts.new((cx + math.copysign(abs(c) ** (2 / sq), c) * w, y, cz + math.copysign(abs(s) ** (2 / sq), s) * (u if s > 0 else d))))
        rings.append(ring)
    fs = []
    for a, b in zip(rings[:-1], rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            q = (a[i].co + a[j].co + b[i].co + b[j].co) / 4
            t = 2 * math.pi * (i + .5) / n
            t = t - 2 * math.pi if t > math.pi else t
            c = paint(q.y, t, q.x, q.z)
            f = p.face([a[i], a[j], b[j], b[i]], c[:3], c[3] if len(c) > 3 else 1.0)
            fs.append(f)
            if f and soft:                              # each corner in its own colour: patterns run into each other instead of standing there as squares
                for lp in f.loops:
                    v = lp.vert.co
                    t1 = 2 * math.pi * (i if lp.vert in (a[i], b[i]) else i + 1) / n
                    t1 = t1 - 2 * math.pi if t1 > math.pi else t1
                    k = paint(v.y, t1, v.x, v.z)
                    lp[p.col] = (*k[:3], c[3] if len(c) > 3 else 1.0)
    if cap:
        for ring, y in ((rings[0], rows[0][0]), (rings[-1], rows[-1][0])):
            c = paint(y, 1.0, 0, 0)
            fs.append(p.face(ring, c[:3], c[3] if len(c) > 3 else 1.0))
    import bmesh
    bmesh.ops.recalc_face_normals(p.bm, faces=[f for f in fs if f])
    return rings


def spots(seed, size):
    """A number 0 .. 1 for every place, in soft patches so many metres wide."""
    r = random.Random(seed)
    w = [(Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized() * r.uniform(.7, 1.5) / size * 3.0, r.uniform(0, 6.28)) for _ in range(6)]
    return lambda x, y, z: .5 + .5 * sum(math.sin(v.x * x + v.y * y + v.z * z + f) for v, f in w) / 3.2


def mix(a, b, k):
    k = min(max(k, 0), 1)
    return tuple(x + (y - x) * k for x, y in zip(a, b))


def eye(p, at, out, r, iris, pupil=(.02, .02, .03), slit=False, glow=.5):
    """A round eye that looks that way: a dark rim, the iris, the pupil."""
    q = Part('_')
    q.post(0, 0, -r * .35, r * .10, r * 1.18, r * 1.05, (.05, .045, .05), 1.0, 18)
    n = 18
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        q.solid([(r * .96 * math.cos(a0), r * .96 * math.sin(a0), r * .12), (r * .96 * math.cos(a1), r * .96 * math.sin(a1), r * .12), (r * .52 * math.cos(a1), r * .52 * math.sin(a1), r * .34), (r * .52 * math.cos(a0), r * .52 * math.sin(a0), r * .34)],
                [[0, 1, 2, 3], [3, 2, 1, 0]], iris if k % 2 else mix(iris, (0, 0, 0), .22), glow)
    if slit:
        q.solid([(-r * .13, 0, r * .37), (0, r * .74, r * .30), (r * .13, 0, r * .37), (0, -r * .74, r * .30)], [[0, 1, 2, 3], [3, 2, 1, 0]], pupil, .5)
        q.post(0, 0, r * .30, r * .35, r * .54, r * .50, iris, glow, 18)
    else:
        q.post(0, 0, r * .30, r * .40, r * .54, r * .40, pupil, .5, 18)
    q.turn(Matrix.Translation(at) @ Vector((0, 0, 1)).rotation_difference(Vector(out).normalized()).to_matrix().to_4x4())
    merge(p, q)


def tooth(p, at, tip, r, col=(.90, .87, .76)):
    a, t = Vector(at), Vector(tip)
    d = (t - a).normalized()
    s = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((1, 0, 0))).normalized()
    u = d.cross(s)
    p.solid([a + s * r, a - s * r * .5 + u * r * .87, a - s * r * .5 - u * r * .87, t], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [2, 0, 3]], col, 1.0)


def fin(p, pts, col, tip=None, up=(0, 0, 1), rays=0):
    """A thin fin: pts = (x, y, z, thickness) round its edge, its root first and last; tip = the colour of its outer half."""
    p.slab(pts, col, 1.0, up)
    if tip:
        a, b = Vector(pts[0][:3]), Vector(pts[-1][:3])
        q = []
        for x in pts:
            v = Vector(x[:3])
            root = a if (v - a).length < (v - b).length else b
            q.append((*(root + (v - root) * (1.0 if (v - root).length > .01 else 1.0)), x[3] * 1.25))
        mid = [(*((Vector(pts[0][:3]) * .45 + Vector(pts[1][:3]) * .55)), pts[0][3] * 1.15), *q[1:-1], (*((Vector(pts[-1][:3]) * .45 + Vector(pts[-2][:3]) * .55)), pts[-1][3] * 1.15)]
        p.slab(mid, tip, 1.0, up)


# ---------------------------------------------------------------- EMPEROR

def _ring(p, s, cx, cz, r, SLATEB, IVORY, INK):
    """One of EMPEROR's two screws: the arm, the ring, the hub. (The blades turn, so they are a part of their own.)"""
    p.slab([(s * .70, -5.3, .10, .34), (s * 1.30, -5.9, .08, .30), (s * 1.30, -7.6, .08, .22), (s * .60, -7.9, .12, .28)][::s], SLATEB, .8)
    n = 22
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        ring = []
        for aa in (a0, a1):
            c, d = math.cos(aa), math.sin(aa)
            ring += [(cx + c * q, y, cz + d * q) for q, y in ((r * .94, -5.72), (r * 1.13, -5.95), (r * 1.06, -7.55), (r * .96, -7.62), (r * .92, -6.3))]
        p.solid(ring, [[i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i] for i in range(5)], IVORY if k % 11 in (0, 1) else INK, .8)
    p.loft([(-5.75, .10, .10, .10, cx, cz), (-6.0, .24, .24, .24, cx, cz), (-7.3, .24, .24, .24, cx, cz), (-7.8, .06, .06, .06, cx, cz)], SLATEB, .75, 12)
    for k in range(3):
        aa = math.pi / 2 + k * 2 * math.pi / 3
        bar(p, (cx + math.cos(aa) * .2, -7.2, cz + math.sin(aa) * .2), (cx + math.cos(aa) * r * .98, -7.3, cz + math.sin(aa) * r * .98), .06, STEEL)


def _foot(p, s, FOOT):
    p.slab([(s * .50, -6.6, -.70, .26), (s * 1.10, -7.7, -1.75, .16), (s * 1.42, -9.2, -2.05, .10), (s * .92, -9.35, -1.70, .10), (s * .40, -8.6, -.58, .22)], FOOT, .8, (.86, 0, .52 * s))
    for k in range(2):                              # toes
        p.slab([(s * (1.06 + k * .14), -8.0 - k * .1, -1.72 - k * .10, .20), (s * (1.22 + k * .16), -9.72, -1.96 - k * .12, .07), (s * (1.10 + k * .16), -9.72, -1.86 - k * .12, .07)], FOOT, .8, (.86, 0, .52 * s))


def emperor():
    """The bird that dives deepest of all. A barrel that nothing can crush: black back, white belly, gold behind the cheeks, a thin bent bill, flippers for wings, two screws in rings, and orange feet for a rudder.
    Clumsy in the air. Under water nobody catches it."""
    INK, SLATEB, IVORY, GOLD, LEMON, FOOT = (.060, .072, .105), (.130, .155, .205), (.930, .915, .850), (1.0, .600, .080), (.990, .840, .380), (.900, .420, .120)
    p = Part('emperor')
    rows = fine([(9.30, .10, .10, .10, 0, -.05), (8.90, .72, .66, .66, 0, -.03), (7.80, 1.24, 1.18, 1.22), (5.60, 1.66, 1.70, 1.74), (2.40, 1.90, 1.92, 2.00), (-1.60, 1.84, 1.80, 1.92), (-5.20, 1.44, 1.36, 1.40, 0, .06), (-8.20, .92, .90, .86, 0, .12), (-9.70, .64, .62, .60, 0, .12)], 34)

    def coat(y, a, x, z):
        low = math.sin(-a)
        if y > 7.7:
            return (*(INK if low < .72 else SLATEB), .8)
        ear = ((y - 6.35) / 1.25) ** 2 + ((low - .02) / .42) ** 2
        if ear < 1.0:
            return (*(GOLD if ear < .62 else LEMON), .8)
        edge = .10 + .20 * math.sin((y + 3) * .28)
        if low > edge and y > -7.4:
            return (*(LEMON if 3.6 < y < 7.7 and low < .80 - (7.7 - y) * .10 else IVORY), .8)
        if low > edge - .16 and y > -7.4:
            return (*SLATEB, .8)
        return (*INK, .8)
    skin(p, rows, 28, coat, 2.1)
    for y in (3.9, -.5, -4.4):                          # the rings that hold the pressure
        w = [r for r in rows if r[0] <= y][0]
        p.loft([(y + .11, w[1] * 1.018, w[2] * 1.018, w[3] * 1.018, 0, w[5]), (y - .11, w[1] * 1.018, w[2] * 1.018, w[3] * 1.018, 0, w[5])], SLATEB, .75, 28, 2.1)
    # ---- the bill, thin and bent, with the orange stripe along its side
    bill = [(9.15, .34, .26, .22, 0, .02), (9.9, .20, .16, .15, 0, .02), (10.9, .11, .10, .09, 0, -.06), (11.8, .05, .05, .05, 0, -.22), (12.1, .02, .02, .02, 0, -.30)]
    p.loft(bill, INK, .8, 12)
    for s in (-1, 1):
        p.slab([(s * .27, 9.35, -.03, .10), (s * .125, 10.9, -.10, .08), (s * .055, 11.7, -.22, .05), (s * .10, 10.9, -.17, .08), (s * .24, 9.35, -.16, .10)], FOOT, .75, (1, 0, 0))
    # ---- where he sits: thick glass in heavy rings
    canopy(p, [(7.75, .42, .10, .1, 0, 1.02), (7.1, .80, .60, .1, 0, 1.18), (6.0, .92, .96, .1, 0, 1.36), (4.6, .88, .96, .1, 0, 1.52), (3.4, .62, .62, .1, 0, 1.66), (2.6, .24, .18, .1, 0, 1.76)], SLATEB, (45, 90, 135), (6.6, 5.2, 3.8), None, .13, 18)
    p.loft([(3.5, .52, .56, .2, 0, 1.62), (.8, .56, .56, .2, 0, 1.70), (-4.6, .26, .34, .2, 0, 1.24)], INK, .8, 14)
    # ---- four lamps round its breast, and the ear it hears with under its chin
    for s in (-1, 1):
        for x, z, r in ((1.18, .30, .30), (.96, -.72, .30)):
            q = Part('_')
            q.post(0, 0, -.40, .06, r * 1.25, r * 1.32, SLATEB, .75, 18)
            q.post(0, 0, .04, .10, r, r, (1.75, 1.75, 1.55), 0.0, 16)
            q.turn(Matrix.Translation((s * x, 7.62 if z > 0 else 7.80, z)) @ Vector((0, 0, 1)).rotation_difference(Vector((s * .42, .90, -.05 if z > 0 else -.22)).normalized()).to_matrix().to_4x4())
            merge(p, q)
    p.loft([(7.4, .12, .10, .16, 0, -1.22), (6.8, .52, .10, .42, 0, -1.40), (5.6, .62, .10, .50, 0, -1.58), (4.4, .44, .10, .34, 0, -1.74), (3.8, .12, .10, .10, 0, -1.84)], (.10, .30, .32), .8, 16)
    # ---- the needle gun: two long barrels under the bill; and six tubes in its breast
    for s in (-1, 1):
        p.tube(s * .34, -.66, 8.1, 9.9, .085, .075, STEEL, .75, 10)
        p.tube(s * .34, -.66, 9.86, 9.93, .050, .050, SMOKE, .75, 10)
        for k in range(3):
            x, z = s * (.66 + .34 * k), -1.34 + .34 * k
            y = 6.35 - .42 * k
            p.tube(x, z, y - 1.2, y, .185, .185, STEEL, .75, 14)
            p.tube(x, z, y - .02, y + .02, .145, .145, SMOKE, .75, 14)
        # ---- shoulders: the mouths it breathes with
        p.loft([(2.30, .34, .32, .36, s * 1.24, 1.30), (1.70, .42, .42, .42, s * 1.24, 1.28), (-1.8, .38, .36, .42, s * 1.10, 1.10), (-4.2, .16, .16, .22, s * .82, .86)], INK, .8, 14, 2.6, cols=[SLATEB, INK, INK])
        p.loft([(2.33, .27, .25, .29, s * 1.24, 1.30), (2.27, .27, .25, .29, s * 1.24, 1.30)], SMOKE, .75, 14, 2.6)
        # ---- roots of the flippers
        p.solid([(s * 1.55, 2.6, -.42), (s * 2.10, 1.7, -.36), (s * 2.10, -1.6, -.36), (s * 1.50, -2.8, -.38), (s * 1.55, 2.6, .30), (s * 2.10, 1.7, .22), (s * 2.10, -1.6, .18), (s * 1.50, -2.8, .22)],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], SLATEB, .8)
    for s in (-1, 1):
        with p.moving('sweep', ((s * 2.0, .3, -.5), (s * 2.0, .3, .5)), s):
            p.slab([(s * 1.60, 1.60, -.06, .46), (s * 3.60, 1.30, -.08, .40), (s * 6.20, -.10, -.12, .24), (s * 7.30, -1.70, -.14, .12), (s * 7.10, -2.40, -.14, .08), (s * 5.80, -2.35, -.12, .12), (s * 1.60, -1.55, -.06, .34)][::s], INK, .8)
            p.slab([(s * 2.30, -.95, -.07, .43), (s * 5.90, -1.80, -.12, .20), (s * 7.12, -2.05, -.14, .14), (s * 7.12, -2.42, -.14, .10), (s * 5.80, -2.38, -.12, .14), (s * 2.30, -1.62, -.07, .37)][::s], IVORY, .8)
            for k in range(2):
                x = 5.15 + k * .75
                p.slab([(s * x, .55 - k * .40, -.10, .33 - k * .05), (s * (x + .24), .42 - k * .42, -.10, .32 - k * .05), (s * (x + .24), -2.05, -.12, .22), (s * x, -1.95, -.12, .24)][::s], GOLD, .8)
    # ---- two screws in rings, on arms. In the air they lie folded up against its back (craft.gd: fold), in the water they swing out
    for s in (-1, 1):
        cx, cz, r = s * 2.02, .06, 1.06
        with p.moving('fold', ((s * .92, -5.2, .30), (s * .92, -8.0, .30)), s) as arm:
            _ring(p, s, cx, cz, r, SLATEB, IVORY, INK)
        with p.moving('prop', ((cx, -7.4, cz), (cx, -5.4, cz)), 0, 1, arm):
            for k in range(6):
                aa = 2 * math.pi * k / 6
                c, d = math.cos(aa), math.sin(aa)
                p.solid([(cx + c * .22 - d * .13, -6.42, cz + d * .22 + c * .13), (cx + c * .22 + d * .13, -6.70, cz + d * .22 - c * .13), (cx + c * r * .88 + d * .22, -6.78, cz + d * r * .88 - c * .22), (cx + c * r * .88 - d * .22, -6.34, cz + d * r * .88 + c * .22)],
                        [[0, 1, 2, 3], [3, 2, 1, 0]], (.86, .62, .22), .75)
    # ---- the tail: short and stiff; below it the feet
    p.slab([(0, -4.6, 1.16, .34), (0, -7.4, 3.05, .18), (0, -8.9, 3.15, .14), (0, -8.9, .70, .28)], INK, .8, (1, 0, 0))
    p.slab([(0, -7.0, 2.66, .24), (0, -7.4, 3.10, .21), (0, -8.92, 3.20, .17), (0, -8.92, 2.70, .20)], GOLD, .8, (1, 0, 0))
    fin_rudder(p, [(0, -8.92, .85, .26), (0, -8.90, 2.72, .15), (0, -9.75, 2.72, .05), (0, -9.90, .90, .08)], SLATEB)
    p.hinged('elev', [([(.72, -7.6, .22, .24), (2.90, -8.6, .30, .14), (3.05, -9.8, .30, .06), (.76, -9.5, .22, .14)], INK), ([(2.50, -8.38, .29, .19), (2.94, -8.62, .30, .17), (3.09, -9.82, .30, .09), (2.60, -9.74, .29, .12)], IVORY)], ((.72, -8.5, .22), (2.95, -9.2, .30)))
    for s in (-1, 1):                                   # (they spread as well)
        with p.moving('fold', ((s * .45, -6.4, -.62), (s * .45, -9.3, -.55)), -s):
            _foot(p, s, FOOT)
    nozzle(p, 0, .12, -10.5, .52, SMOKE)
    # ---- the ring under its belly that somebody else's hatch fits to
    p.post(0, -1.2, -2.24, -1.70, .78, .86, STEEL, .75, 20)
    p.post(0, -1.2, -2.27, -2.23, .60, .60, SMOKE, .75, 20)
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.box(.80 * math.cos(a), -1.2 + .80 * math.sin(a), -2.20, .16, .16, .12, GOLD)
    lid(p, -1.2, -3.0, .40, 1.86, 1.70, INK)
    lamps(p, 2.2, .3, .28)


# ---------------------------------------------------------------- near the surface

def whale():
    """A humpback, thirty metres: long white arms, knobs on its head, furrows from its chin to its navel."""
    BACK, SIDE, PALE, FURROW = (.125, .150, .195), (.175, .205, .255), (.80, .81, .78), (.34, .37, .41)
    p = Part('whale')
    rows = fine([(0, .50, .25, .45, 0, -.10), (-1.0, 1.35, .70, 1.05, 0, -.12), (-3.6, 2.10, 1.25, 2.10), (-7.6, 2.62, 1.95, 2.85), (-12.0, 2.62, 2.20, 2.55), (-17.0, 2.00, 1.80, 1.70), (-21.5, 1.20, 1.22, 1.02), (-25.5, .58, .72, .56), (-28.6, .34, .36, .30)], 40)
    sp = spots(5, 1.6)

    def coat(y, a, x, z):
        low = math.sin(-a)
        if low > .18 and y > -16.5 + 3 * abs(x):
            k = int((a + math.pi) * 28 / (2 * math.pi) * 1.0)
            return PALE if k % 2 else FURROW
        if low > .05 and sp(x, y, z) > .62:
            return PALE
        return BACK if low < -.35 else SIDE
    skin(p, rows, 28, coat, 2.1)
    r = random.Random(3)
    for _ in range(34):                                 # the knobs on its head
        y, s = r.uniform(-4.2, -.5), r.choice((-1, 1))
        w = [q for q in rows if q[0] <= y][0]
        a = r.uniform(.12, 1.25)
        q = (s * w[1] * math.cos(a), y, w[2] * math.sin(a) + w[5])
        p.box(*q, .20, .22, .20, SIDE, 1.0, .5)
    for s in (-1, 1):
        # its arm: a third as long as itself, white below, knobs along the edge
        line = [(2.1, -6.6, -1.25, .80), (4.2, -8.2, -1.70, .62), (6.6, -10.4, -2.05, .46), (8.9, -12.9, -2.25, .30), (10.3, -15.0, -2.30, .16)]
        for (x0, y0, z0, t0), (x1, y1, z1, t1), w0, w1 in zip(line[:-1], line[1:], (2.3, 2.15, 1.8, 1.25), (2.15, 1.8, 1.25, .45)):
            p.slab([(s * x0, y0 + w0 * .5, z0, t0), (s * x1, y1 + w1 * .5, z1, t1), (s * x1, y1 - w1 * .8, z1, t1 * .5), (s * x0, y0 - w0 * .8, z0, t0 * .5)][::s], PALE, 1.0)
            p.slab([(s * x0, y0 + w0 * .45, z0 + t0 * .30, t0 * .8), (s * x1, y1 + w1 * .45, z1 + t1 * .30, t1 * .8), (s * x1, y1 - w1 * .2, z1 + t1 * .26, t1 * .6), (s * x0, y0 - w0 * .2, z0 + t0 * .26, t0 * .6)][::s], BACK, 1.0)
            for k in range(3):
                f = (k + .5) / 3
                p.box(s * (x0 + (x1 - x0) * f), y0 + (y1 - y0) * f + (w0 + (w1 - w0) * f) * .50, z0 + (z1 - z0) * f, .34, .34, .30, PALE, 1.0, .6)
        # the fluke
        fin(p, [(s * .20, -26.4, .02, .42), (s * 2.4, -27.9, .06, .30), (s * 4.9, -30.2, .12, .12), (s * 5.2, -31.2, .12, .08), (s * 2.6, -30.3, .06, .16), (s * .15, -29.7, .02, .24)][::s], BACK)
        fin(p, [(s * 2.8, -28.6, .05, .32), (s * 4.95, -30.3, .11, .15), (s * 5.24, -31.25, .11, .10), (s * 3.2, -30.55, .06, .18)][::s], PALE)
        eye(p, (s * 2.12, -4.0, -.62), (s, .2, -.1), .20, (.22, .15, .10))
        bar(p, (s * 1.0, -.6, -.52), (s * 2.10, -3.6, -.74), .05, (.05, .05, .06), 1.0)
    fin(p, [(0, -17.4, 1.70, .5), (0, -19.4, 2.75, .20), (0, -20.2, 2.62, .12), (0, -20.6, 1.15, .4)], BACK, None, (1, 0, 0))


def shark():
    """Megalodon: nobody has seen one for three million years. Twenty-six metres, and most of the front is mouth. (Its lower jaw is a part of its own.)"""
    BACK, SIDE, BELLY, SCAR, GUM = (.235, .250, .270), (.330, .345, .355), (.820, .800, .735), (.62, .60, .58), (.42, .07, .09)
    p = Part('shark')
    rows = fine([(0, .30, .35, .20, 0, .35), (-1.0, 1.10, .85, .55, 0, .28), (-3.2, 2.00, 1.55, 1.05, 0, .12), (-5.4, 2.42, 2.20, 1.95), (-9.0, 2.62, 2.75, 2.40), (-13.0, 2.15, 2.35, 2.00), (-17.6, 1.28, 1.48, 1.24, 0, .10), (-21.6, .60, .74, .62, 0, .20), (-23.6, .42, .60, .44, 0, .30)], 36)
    sp, fi = spots(11, 1.5), spots(12, .5)

    def coat(y, a, x, z):
        low = math.sin(-a)
        if low > .55 and y > -4.6:
            return GUM
        if low > .06 + (sp(x, y, z) - .5) * .5:
            return BELLY
        if fi(x, y * .35, z) > .80:
            return SCAR
        return BACK if low < -.45 else SIDE
    skin(p, rows, 26, coat, 2.05)
    p.loft([(-1.6, .90, .14, .20, 0, -.40), (-3.0, 1.62, .20, .30, 0, -.80), (-4.8, 1.86, .30, .60, 0, -1.15), (-5.4, 1.2, .20, .40, 0, -1.3)], (.16, .025, .035), 1.0, 18)       # its throat
    for row, (r0, big, back) in enumerate(((1.0, 1.0, 0), (.86, .8, .35))):
        for k in range(17):
            a = math.pi * (k + .5) / 17
            x, y = 1.92 * r0 * math.cos(a), -4.1 + 3.35 * r0 * math.sin(a) - back
            z = -.30 - .62 * (1 - math.sin(a))
            tooth(p, (x, y, z), (x * .97, y - .06, z - (.78 if k % 2 else .62) * big), .24 * big)
    for s in (-1, 1):
        eye(p, (s * 1.86, -3.1, .78), (s, .25, .12), .27, (.10, .09, .10), (.01, .01, .012))
        for k in range(5):                              # gills
            y = -6.0 - k * .52
            p.box(s * 2.52, y, -.1, .14, .12, 2.5 - .16 * k, (.07, .05, .06), 1.0)
        fin(p, [(s * 2.0, -7.4, -1.25, .55), (s * 5.2, -10.3, -2.20, .28), (s * 7.4, -13.2, -2.75, .10), (s * 7.1, -13.7, -2.70, .08), (s * 4.0, -12.0, -1.95, .18), (s * 2.0, -10.8, -1.25, .40)][::s], SIDE, BACK)
        fin(p, [(s * .9, -16.2, -.95, .28), (s * 2.3, -18.1, -1.45, .08), (s * 1.9, -18.3, -1.35, .06), (s * .8, -17.6, -.9, .2)][::s], SIDE)
    fin(p, [(0, -7.8, 2.45, .60), (0, -10.6, 5.6, .26), (0, -12.4, 7.0, .09), (0, -12.7, 6.6, .08), (0, -12.0, 3.9, .20), (0, -12.5, 2.15, .42)], SIDE, BACK, (1, 0, 0))
    fin(p, [(0, -18.4, 1.45, .24), (0, -19.7, 2.35, .06), (0, -19.9, 1.15, .14)], SIDE, None, (1, 0, 0))
    fin(p, [(0, -22.0, .60, .46), (0, -24.6, 3.9, .26), (0, -27.4, 6.6, .08), (0, -27.7, 6.3, .07), (0, -25.8, 3.0, .16), (0, -25.2, .55, .22), (0, -25.6, -1.4, .14), (0, -26.7, -3.3, .06), (0, -26.3, -3.6, .07), (0, -24.0, -1.9, .20), (0, -22.0, -.10, .42)], SIDE, None, (1, 0, 0))
    fin(p, [(0, -24.9, 3.6, .30), (0, -27.45, 6.64, .11), (0, -27.75, 6.3, .10), (0, -26.4, 3.9, .18)], BACK, None, (1, 0, 0))
    j = Part('shark_jaw')                               # it turns about (0, 0, 0), its corner
    n = 16
    top, low = [], []
    for k in range(n + 1):
        a = math.pi * k / n
        top.append((1.80 * math.cos(a), .4 + 2.95 * math.sin(a), .05))
        low.append((1.25 * math.cos(a), .1 + 2.25 * math.sin(a), -.95))
    pts = top + low + [(x * .74, y * .80, z - .05) for x, y, z in top]
    m = n + 1
    j.solid(pts, [[k, k + 1, m + k + 1, m + k] for k in range(n)], BELLY)
    j.solid(pts, [[k, k + 1, 2 * m + k + 1, 2 * m + k] for k in range(n)], GUM)
    j.solid([*low, (0, -.6, -.9)], [[k, k + 1, m] for k in range(n)], BELLY)
    j.solid([*pts[2 * m:], (0, .8, -.25)], [[k, k + 1, m] for k in range(n)], (.30, .04, .06))
    for k in range(15):
        a = math.pi * (k + .5) / 15
        x, y = 1.62 * math.cos(a), .4 + 2.70 * math.sin(a)
        tooth(j, (x, y, .02), (x * .94, y - .05, .74 if k % 2 else .58), .20)


def manta():
    """A blanket that flies: seven metres across, black on top, two horns to shovel with."""
    TOP, MARK, LOW = (.085, .100, .135), (.78, .80, .80), (.86, .87, .85)
    p = Part('manta')
    p.loft([(0, .70, .12, .12), (-1.2, 1.15, .34, .30), (-2.8, 1.10, .36, .30), (-4.4, .45, .20, .16), (-5.4, .10, .07, .07)], TOP, 1.0, 14, cols=[TOP, TOP, TOP, TOP])
    p.loft([(-.3, .66, .02, .16), (-1.2, 1.08, .02, .335), (-2.8, 1.02, .02, .335), (-4.2, .42, .02, .19)], LOW, 1.0, 14)
    for s in (-1, 1):
        xs = [(.7, .2, -4.1, .34), (2.0, -.4, -3.9, .26), (3.5, -1.4, -3.7, .17), (5.0, -2.5, -3.9, .09), (6.4, -3.7, -4.35, .04)]
        for (x0, f0, b0, t0), (x1, f1, b1, t1) in zip(xs[:-1], xs[1:]):
            p.slab([(s * x0, f0, .06, t0), (s * x1, f1, .06, t1), (s * x1, b1, .06, t1 * .6), (s * x0, b0, .06, t0 * .6)][::s], TOP)
            p.slab([(s * x0, f0 - .1, -.03, t0), (s * x1, f1 - .1, -.03, t1), (s * x1, b1 + .1, -.03, t1 * .6), (s * x0, b0 + .1, -.03, t0 * .6)][::s], LOW)
        p.slab([(s * .8, -.6, .17, .30), (s * 2.1, -1.1, .13, .20), (s * 1.7, -1.9, .15, .22), (s * .7, -1.6, .20, .30)][::s], MARK)
        p.slab([(s * .45, .0, .0, .16), (s * .85, 1.0, -.02, .12), (s * .72, 1.15, -.02, .10), (s * .20, .2, .0, .16)][::s], TOP)
        eye(p, (s * .92, -.35, .06), (s, .3, .1), .10, (.10, .09, .08))
    bar(p, (0, -5.2, .02), (0, -9.5, .02), .035, TOP, 1.0)


def fish():
    """One of a shoal: as few faces as it takes."""
    p = Part('fish')
    B, S, W = (.20, .36, .50), (.70, .78, .84), (.93, .95, .96)
    p.solid([(0, 0, 0), (.07, -.30, .02), (0, -.34, .17), (-.07, -.30, .02), (0, -.34, -.15), (0, -.86, .01)], [[0, 1, 2], [0, 2, 3], [1, 5, 2], [2, 5, 3]], B)
    p.solid([(0, 0, 0), (.075, -.30, .02), (0, -.34, .10), (-.075, -.30, .02), (0, -.34, -.16), (0, -.86, .01)], [[0, 1, 4], [0, 4, 3], [1, 5, 4], [4, 5, 3]], S)
    p.solid([(0, -.80, .0), (0, -1.05, .17), (0, -.96, .0), (0, -1.05, -.16)], [[0, 1, 2], [0, 2, 3], [2, 1, 0], [3, 2, 0]], B)
    p.solid([(.040, -.14, .05), (.055, -.19, .05), (.050, -.165, .085)], [[0, 1, 2]], (.02, .02, .02), .5)
    p.solid([(-.040, -.14, .05), (-.055, -.19, .05), (-.050, -.165, .085)], [[0, 1, 2]], (.02, .02, .02), .5)
    p.solid([(.05, -.42, -.03), (.10, -.55, -.09), (.045, -.56, -.05)], [[0, 1, 2], [2, 1, 0]], W)


# ---------------------------------------------------------------- where the daylight ends

def jelly():
    """A lamp jelly: a bell with a rim of lights, a burning heart, and long threads. It swims with its bell in front."""
    BELL, HEART, RIM, THREAD = (.36, .30, .62), (1.00, .42, .62), (.45, .85, 1.25), (.40, .36, .70)
    p = Part('jelly')
    prof = [(0, .05), (-.12, .90), (-.55, 1.75), (-1.25, 2.40), (-2.10, 2.70), (-2.75, 2.62)]
    n = 20
    rings = [[p.bm.verts.new((r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n))) for i in range(n)] for y, r in prof]
    fs = []
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            c, a = (RIM, 0.0) if k == len(rings) - 2 and i % 2 == 0 else (mix(BELL, (.62, .52, .88), k / 5), 1.0)
            if k == 2 and i % 5 == 0:
                c, a = HEART, 0.0
            fs.append(p.face([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]], c, a))
    import bmesh
    bmesh.ops.recalc_face_normals(p.bm, faces=[f for f in fs if f])
    inner = [[p.bm.verts.new((r * .93 * math.cos(2 * math.pi * i / n), y - .08, r * .93 * math.sin(2 * math.pi * i / n))) for i in range(n)] for y, r in prof[1:]]
    for k in range(len(inner) - 1):
        for i in range(n):
            j = (i + 1) % n
            p.face([inner[k][j], inner[k][i], inner[k + 1][i], inner[k + 1][j]], (.24, .16, .46), 1.0)
    p.loft([(-.8, .28, .28, .28), (-1.4, .62, .62, .62), (-2.3, .50, .50, .50), (-3.2, .16, .16, .16)], HEART, 0.0, 10)
    r = random.Random(8)
    for k in range(14):                                 # threads: ribbons one sees from both sides
        a = 2 * math.pi * k / 14
        rr, ln, w = 2.45, r.uniform(9, 15), .07
        inside = k % 3 == 0
        if inside:
            rr, ln, w = .6, r.uniform(6, 8), .26
        pts, m = [], 9
        for i in range(m + 1):
            f = i / m
            sway = .5 * math.sin(f * 5 + k)
            q = rr * (1 - .35 * f)
            for sd in (-1, 1):
                pts.append((q * math.cos(a) + sd * w * (1 - f * .7) * -math.sin(a) + sway * f * math.cos(a), -2.6 - ln * f, q * math.sin(a) + sd * w * (1 - f * .7) * math.cos(a) + sway * f * math.sin(a)))
        quads = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(m)]
        for i, q in enumerate(quads):
            lit = not inside and i % 3 == 1
            vs = [p.bm.verts.new(pts[x]) for x in q]
            p.face(vs, RIM if lit else (HEART if inside and i % 2 else THREAD), 0.0 if lit or inside and i % 2 else 1.0)
            vs = [p.bm.verts.new(pts[x]) for x in q[::-1]]
            p.face(vs, RIM if lit else THREAD, 0.0 if lit else 1.0)


def string():
    """A string of lights: one animal, or a thousand that hold on to each other. A hundred and thirty metres. Harmless, if nobody touches it."""
    p = Part('string')
    L, r = 130.0, random.Random(4)
    A, B, C = (.35, .80, 1.30), (1.30, .42, .22), (1.10, .95, .45)
    skin(p, [(-L * k / 129, .16, .16, .16, 0, 0) for k in range(130)], 5, lambda y, a, x, z: (.55, .42, .50))
    for k in range(96):
        y = -L * (k + .3) / 97
        a = k * 2.4
        big = 1.15 - .6 * (k / 96)
        for d in (0, math.pi):
            c, s = math.cos(a + d), math.sin(a + d)
            q = Part('_')
            col = C if k % 12 == 0 else (A if k % 2 else B)
            q.post(0, 0, .1, .75 * big, .10, .34 * big, (.50, .46, .62), 1.0, 7)
            q.post(0, 0, .72 * big, 1.00 * big, .32 * big, .12, col, 0.0, 7)
            q.turn(Matrix.Translation((0, y, 0)) @ Vector((0, 0, 1)).rotation_difference(Vector((c, -.35, s)).normalized()).to_matrix().to_4x4())
            merge(p, q)
        if k % 2 == 0:                                  # what it fishes with
            ln = r.uniform(2.5, 6.0) * big
            c, s = math.cos(a + 1.2), math.sin(a + 1.2)
            e = (c * ln * .5, y - ln * .5, s * ln * .5 - ln * .55)
            bar(p, (0, y, 0), e, .028, (.62, .50, .60), 1.0)
            p.box(*e, .20, .20, .20, B if k % 4 else A, 0.0)
    p.loft([(1.6, .10, .10, .10), (1.2, .55, .55, .55), (.4, .62, .62, .62), (-.4, .20, .20, .20)], C, 0.0, 12)


# ---------------------------------------------------------------- where there is none

def angler():
    """Lantern jaw: a mouth with a fish behind it. Forty people could stand in it. Nobody sees it before it wants to be seen: only its light. (The lower jaw and the rod with the lamp are parts of their own.)"""
    HIDE, DARK, PALE, GUM = (.150, .105, .095), (.075, .055, .060), (.36, .27, .22), (.36, .06, .07)
    p = Part('angler')
    rows = fine([(0, 2.35, .70, .55, 0, 1.15), (-1.4, 3.35, 1.65, 1.05, 0, 1.00), (-4.0, 4.20, 2.85, 2.35, 0, .60), (-7.4, 4.35, 3.35, 3.60, 0, .20), (-11.4, 3.30, 2.80, 2.95), (-15.6, 1.70, 1.70, 1.60, 0, .10), (-19.0, .70, 1.00, .90, 0, .20), (-20.6, .40, .90, .80, 0, .25)], 34)
    sp, fi = spots(21, 1.7), spots(22, .55)

    def coat(y, a, x, z):
        low = math.sin(-a)
        if low > .45 and y > -4.4:
            return GUM
        k = sp(x, y, z)
        return PALE if fi(x, y, z) > .78 else (HIDE if k > .42 else DARK)
    rings = skin(p, rows, 26, coat, 2.3)
    r = random.Random(9)
    for ring in rings:                                  # nothing about it is smooth
        for v in ring:
            v.co += Vector((r.uniform(-1, 1), r.uniform(-.6, .6), r.uniform(-1, 1))) * .13
    p.loft([(-.6, 2.3, .20, .30, 0, .45), (-2.6, 3.2, .30, .60, 0, -.30), (-5.2, 3.3, .60, 1.4, 0, -1.00), (-6.6, 1.8, .4, .7, 0, -1.2)], (.13, .02, .03), 1.0, 20)
    for k in range(19):                                 # needles
        a = math.pi * (k + .5) / 19
        x, y = 3.02 * math.cos(a), -3.9 + 3.75 * math.sin(a)
        z = .62 - .85 * (1 - math.sin(a))
        ln = (1.0, 2.2, 1.4, 2.7, 1.2)[k % 5]
        tooth(p, (x, y, z), (x * .90, y + .25 - .1 * ln, z - ln), .17, (.80, .84, .74))
    for s in (-1, 1):
        eye(p, (s * 2.95, -2.0, 2.05), (s * .75, .55, .45), .42, (.75, .95, .70), (.02, .03, .02))
        for k in range(8):                              # small lamps along its side
            y = -8.2 - k * 1.35
            w = [q for q in rows if q[0] <= y][0]
            p.box(s * (w[1] * 1.0), y, w[5] - .25, .24, .30, .24, (.55, 1.10, .60), 0.0)
        fin(p, [(s * 3.5, -9.6, -1.0, .35), (s * 5.9, -11.4, -1.6, .14), (s * 6.3, -13.0, -1.7, .07), (s * 5.2, -13.4, -1.5, .08), (s * 3.0, -12.2, -.9, .25)][::s], DARK, HIDE)
    for k in range(6):                                  # spines down its back, skin between them
        y = -10.6 - k * 1.25
        w = [q for q in rows if q[0] <= y][0]
        z = w[5] + w[2]
        h = 2.6 - abs(k - 2) * .45
        bar(p, (0, y, z - .3), (0, y - 1.3, z + h), .09, PALE, 1.0)
        fin(p, [(0, y, z - .3, .12), (0, y - 1.2, z + h * .85, .05), (0, y - 2.2, z + h * .45, .05), (0, y - 1.25, z - .5, .12)], DARK, None, (1, 0, 0))
    for k in range(7):                                  # the tail: a torn fan
        a = (k - 3) * .30
        e = (0, -20.4 - 3.6 * math.cos(a), .25 + 4.2 * math.sin(a))
        bar(p, (0, -20.2, .25 + .5 * math.sin(a)), e, .09, PALE, 1.0)
        if k < 6:
            b = (k - 2) * .30
            fin(p, [(0, -20.2, .25 + .5 * math.sin(a), .12), (0, -20.4 - 3.3 * math.cos(a), .25 + 3.9 * math.sin(a), .04), (0, -20.4 - 2.7 * math.cos((a + b) / 2), .25 + 3.2 * math.sin((a + b) / 2), .04), (0, -20.4 - 3.3 * math.cos(b), .25 + 3.9 * math.sin(b), .04), (0, -20.2, .25 + .5 * math.sin(b), .12)], DARK, None, (1, 0, 0))
    j = Part('angler_jaw')
    n = 18
    top, low = [], []
    for k in range(n + 1):
        a = math.pi * k / n
        top.append((3.35 * math.cos(a), .3 + 4.75 * math.sin(a), .25 * math.sin(a)))
        low.append((2.65 * math.cos(a), -.2 + 3.70 * math.sin(a), -1.75))
    pts = top + low + [(x * .80, y * .84, z - .10) for x, y, z in top]
    m = n + 1
    j.solid(pts, [[k, k + 1, m + k + 1, m + k] for k in range(n)], HIDE)
    j.solid(pts, [[k, k + 1, 2 * m + k + 1, 2 * m + k] for k in range(n)], GUM)
    j.solid([*low, (0, -1.4, -1.9)], [[k, k + 1, m] for k in range(n)], DARK)
    j.solid([*pts[2 * m:], (0, .8, -1.0)], [[k, k + 1, m] for k in range(n)], (.24, .03, .05))
    for k in range(21):
        a = math.pi * (k + .5) / 21
        x, y = 3.0 * math.cos(a), .3 + 4.35 * math.sin(a)
        ln = (1.6, 3.4, 1.2, 2.4, 3.0, 1.4)[k % 6]
        tooth(j, (x, y, .1), (x * .86, y - .10 * ln + .3, .1 + ln), .18, (.80, .84, .74))
    for k in range(7):                                  # a beard of threads
        a = math.pi * (k + 1) / 8
        x, y = 2.3 * math.cos(a), .2 + 3.2 * math.sin(a)
        bar(j, (x, y, -1.7), (x * 1.1, y - .5, -2.7 - .5 * (k % 3)), .06, PALE, 1.0)
        j.box(x * 1.1, y - .5, -2.75 - .5 * (k % 3), .20, .20, .20, (.55, 1.10, .60), 0.0)
    q = Part('angler_rod')                              # its light: from its forehead (y = 0) to the end
    L = 15.0
    skin(q, [(-L * k / 23, .20 - .13 * k / 23, .20 - .13 * k / 23, .20 - .13 * k / 23, 0, 0) for k in range(24)], 6, lambda y, a, x, z: HIDE)
    q.loft([(-L + .7, .10, .10, .10), (-L + .3, .52, .52, .52), (-L - .4, .62, .62, .62), (-L - 1.0, .40, .40, .40), (-L - 1.3, .08, .08, .08)], (1.10, 1.70, 1.35), 0.0, 14)
    for k in range(5):
        a = 2 * math.pi * k / 5
        bar(q, (.4 * math.cos(a), -L - .6, .4 * math.sin(a)), (.95 * math.cos(a), -L - 2.2, .95 * math.sin(a)), .035, (.55, 1.00, .75), 0.0)


def kraken():
    """The giant squid of all giant squids. Thirty metres of body, eyes as big as cartwheels, eight arms and two that are longer. (An arm and a club are parts of their own.)"""
    RED, DARK, PALE, WINE = (.520, .110, .090), (.270, .055, .065), (.86, .60, .50), (.40, .07, .10)
    p = Part('kraken')
    rows = fine([(1.2, 1.20, 1.20, 1.20), (0, 2.05, 1.95, 1.95), (-2.6, 2.60, 2.45, 2.45), (-4.6, 2.20, 2.10, 2.10), (-5.6, 3.05, 2.95, 2.95), (-9.5, 3.55, 3.40, 3.40), (-15.5, 3.25, 3.15, 3.15), (-22.0, 2.20, 2.15, 2.15), (-28.0, .95, .95, .95), (-31.5, .12, .12, .12)], 40)
    sp, fi = spots(31, 2.2), spots(32, .8)

    def coat(y, a, x, z):
        low = math.sin(-a)
        k = sp(x, y, z) * .65 + fi(x, y, z) * .35
        if low > .45 + (k - .5) * .6:
            return PALE
        return RED if k > .46 else (DARK if k < .34 else WINE)
    skin(p, rows, 24, coat)
    p.loft([(2.2, .10, .10, .10), (1.7, .55, .60, .45), (1.0, .80, .80, .80)], (.05, .04, .05), 1.0, 10)          # its beak
    for s in (-1, 1):
        eye(p, (s * 2.45, -2.5, .35), (s, .18, .10), 1.32, (1.05, .72, .20), (.01, .01, .02), False, .5)
        for (x0, y0, w0), (x1, y1, w1) in zip(((1.6, -21.0, 3.0), (3.6, -22.6, 4.8), (5.8, -24.6, 4.6)), ((3.6, -22.6, 4.8), (5.8, -24.6, 4.6), (7.4, -26.8, 1.2))):
            p.slab([(s * x0, y0 + w0 * .4, 0, .42), (s * x1, y1 + w1 * .4, 0, .20), (s * x1, y1 - w1 * .6, 0, .12), (s * x0, y0 - w0 * .6, 0, .30)][::s], RED)
        for k in range(9):                              # lights along its body: it talks with them
            y = -7.0 - k * 2.3
            w = [q for q in rows if q[0] <= y][0]
            a = .55 + .2 * math.sin(k * 2.0)
            p.box(s * w[1] * math.cos(a) * 1.0, y, w[2] * math.sin(a), .34, .44, .34, (.50, .95, 1.30), 0.0)
    p.loft([(-5.0, 2.9, .6, 1.2, 0, -1.9), (-4.4, 1.0, .5, .6, 0, -2.4), (-3.4, .7, .45, .5, 0, -2.6)], PALE, 1.0, 12)

    def arm(name, L, r0, club):
        q = Part(name)
        m = 34
        rr = []
        for k in range(m):
            f = k / (m - 1)
            r = r0 * (1 - f) ** .85 + .07
            if club:
                r = r0 * (.42 - .12 * f) + (.95 * math.exp(-((f - .90) / .055) ** 2) if f > .7 else 0)
            rr.append((-L * f, r, r * .92, r * .85, 0, 0))
        skin(q, rr, 9, lambda y, a, x, z: PALE if math.sin(-a) > .40 else (RED if fi(x + y * .1, y, z) > .42 else DARK), 2.2)
        n = 44 if not club else 26
        for k in range(n):                              # suckers in two rows underneath
            f = (k + .6) / (n + 1) if not club else .80 + .19 * (k + .5) / n
            i = min(int(f * (m - 1)), m - 2)
            r = rr[i][1] + (rr[i + 1][1] - rr[i][1]) * (f * (m - 1) - i)
            if r < .16:
                continue
            for s in (-1, 1):
                o = Part('_')
                o.post(0, 0, 0, r * .22, r * .24, r * .32, PALE, 1.0, 8)
                o.post(0, 0, r * .20, r * .235, r * .19, r * .19, (.42, .14, .16), 1.0, 8)
                o.turn(Matrix.Translation((s * r * .42, -L * f + (s * .2 * r), -r * .74)) @ Matrix.Rotation(math.pi, 4, 'X'))
                merge(q, o)
    arm('kraken_arm', 38.0, 1.05, False)
    arm('kraken_club', 62.0, .95, True)


def serpent():
    """The silver serpent: two hundred and sixty metres. A band of silver with a red mane, and a head like a horse that has never seen the sun. What sailors have been telling each other for three thousand years."""
    SILVER, BLUE, BELLY, MANE, INKY = (.62, .67, .72), (.30, .38, .50), (.80, .80, .78), (.86, .12, .10), (.10, .12, .17)
    L = 260.0
    p = Part('serpent')
    rows = fine([(0, .65, .50, .35, 0, .35), (-1.6, 1.05, .85, .55, 0, .32), (-4.6, 1.75, 1.60, 1.00, 0, .20), (-8.0, 2.05, 2.35, 1.70), (-12.0, 1.90, 2.30, 2.00), (-20.0, 2.30, 3.20, 3.00), (-45.0, 2.90, 4.20, 4.00), (-95.0, 3.00, 4.50, 4.30), (-150.0, 2.60, 3.90, 3.70), (-205.0, 1.70, 2.60, 2.40), (-245.0, .75, 1.20, 1.10), (-L, .12, .20, .20)], 200)
    sp = spots(41, 5.0)

    def coat(y, a, x, z):
        low = math.sin(-a)
        band = math.sin(y * .52 + 1.6 * math.sin(y * .09)) > .62
        if y > -9:
            band = low < -.55
        if low < -.62:
            return INKY if band else BLUE
        if band and low < .35:
            return INKY
        return BELLY if low > .72 else (SILVER if sp(x, y * .5, z) > .36 else mix(SILVER, BLUE, .45))
    skin(p, rows, 14, coat, 2.15)
    at = lambda y: [q for q in rows if q[0] <= y][0]
    n = 128
    for k in range(n):                                  # the mane: high behind the head, then a fringe to the end
        y0, y1 = -5.4 - (L - 14) * k / n, -5.4 - (L - 14) * (k + 1.0) / n
        h = lambda y: (5.2 * math.exp(-((y + 13) / 7.0) ** 2) + 2.0) * (1 - (-y / L) ** 3) * (.80 + .20 * math.sin(y * 1.9))
        a, b = at(y0), at(y1)
        z0, z1 = a[5] + a[2] - .25, b[5] + b[2] - .25
        p.slab([(0, y0, z0, .30), (0, y0 - .9, z0 + h(y0), .07), (0, y1 - .9, z1 + h(y1), .07), (0, y1, z1, .30)], MANE if k % 2 else mix(MANE, (.35, .02, .05), .45), 1.0, (1, 0, 0))
    for s in (-1, 1):
        eye(p, (s * 1.52, -4.3, 1.02), (s, .30, .25), .46, (.95, 1.15, 1.20), (.02, .02, .04), True, 0.0)
        for k in range(70):                             # a row of lamps along its side
            y = -13 - k * 3.4
            w = at(y)
            p.box(s * w[1] * 1.0, y, w[5] + .1, .20, .85, .30, (.35, .85, 1.20), 0.0)
        for k in range(3):                              # gill feathers
            fin(p, [(s * 1.75, -9.2 - k * 1.1, .2, .16), (s * 3.3, -11.4 - k * 1.1, .9, .05), (s * 3.1, -12.0 - k * 1.1, -.1, .05), (s * 1.75, -10.2 - k * 1.1, -.6, .16)][::s], MANE)
        for k in range(9):
            tooth(p, (s * (.55 + .13 * k), -.5 - .46 * k, .05), (s * (.52 + .13 * k), -.6 - .46 * k, -.55 - .12 * (k % 3)), .10)
        bar(p, (s * .45, -.2, .15), (s * 2.6, 1.3, -.9), .05, MANE, 1.0)                                      # whiskers
    j = Part('serpent_jaw')
    j.loft([(5.3, .42, .10, .20, 0, -.02), (3.6, .80, .12, .42, 0, -.10), (1.2, 1.30, .14, .66, 0, -.12), (-.6, 1.45, .16, .80, 0, -.05)], BELLY, 1.0, 14, cols=[SILVER, SILVER, BELLY])
    j.loft([(5.1, .34, .12, .04, 0, .02), (3.6, .66, .14, .04, 0, .0), (0, 1.12, .16, .04, 0, -.02)], (.45, .08, .10), 1.0, 12)
    for s in (-1, 1):
        for k in range(8):
            tooth(j, (s * (.40 + .13 * k), 4.9 - .55 * k, .05), (s * (.38 + .13 * k), 4.8 - .55 * k, .62 + .14 * (k % 3)), .10)


# ---------------------------------------------------------------- the bottom

def isopod():
    """A louse as long as a bus. It cleans up down there."""
    SHELL, DARK, LEG = (.56, .50, .52), (.34, .30, .35), (.66, .54, .50)
    p = Part('isopod')
    for k in range(9):
        y = -.4 - k * .92
        w = 1.75 * math.sin(math.pi * (k + 1.6) / 11.5) + .35
        h = .95 * math.sin(math.pi * (k + 1.8) / 12) + .15
        p.loft([(y + .55, w * .90, h * .86, .12), (y + .20, w * .99, h, .14), (y - .50, w * 1.04, h * 1.04, .16), (y - .62, w * .92, h * .92, .12)], SHELL, 1.0, 16, 2.4, cols=[DARK, SHELL if k % 2 else mix(SHELL, DARK, .25), DARK])
        if 0 < k < 8:
            for s in (-1, 1):
                bar(p, (s * w * .7, y, .02), (s * (w + .85), y + .25, -.10), .10, LEG, 1.0)
                bar(p, (s * (w + .85), y + .25, -.10), (s * (w + 1.25), y + .05, -.95), .07, LEG, 1.0)
    p.slab([(-1.1, -8.4, .10, .35), (1.1, -8.4, .10, .35), (.8, -9.9, .0, .08), (0, -10.3, .0, .06), (-.8, -9.9, .0, .08)], SHELL)
    for s in (-1, 1):
        p.slab([(s * .5, .25, .42, .16), (s * 1.05, .0, .40, .16), (s * 1.10, -.45, .46, .16), (s * .6, -.30, .52, .16)][::s], (1.10, 1.05, .75), .5)
        bar(p, (s * .4, .2, .2), (s * 1.6, 2.4, .5), .05, LEG, 1.0)
        bar(p, (s * 1.6, 2.4, .5), (s * 3.2, 3.9, .1), .035, LEG, 1.0)


def bones():
    """What is left of a whale that has sunk all the way: a skull, a spine, ribs like a ship's."""
    BONE, OLD = (.80, .78, .68), (.56, .56, .48)
    p = Part('bones')
    p.loft([(0, .30, .12, .20, 0, .5), (-2.8, .95, .40, .50, 0, .8), (-4.6, 1.75, 1.00, .80, 0, 1.0), (-6.0, 1.30, .90, .70, 0, 1.1), (-6.5, .5, .4, .3, 0, 1.2)], BONE, 1.0, 14, 2.3)
    for s in (-1, 1):
        p.post(s * 1.25, -4.4, 1.05, 1.30, .34, .30, (.10, .10, .10), 1.0, 10)
        prev = None
        for k in range(8):                              # jaw bones: two bows beside the skull
            f = k / 7
            q = (s * (.35 + 1.85 * math.sin(f * 2.2)), .6 - 6.4 * f, .12 + .25 * f)
            if prev:
                bar(p, prev, q, .17, OLD, 1.0)
            prev = q
    for k in range(26):
        y = -7.0 - k * .86
        z = 1.25 + .35 * math.sin(k * .22) - .035 * k
        big = 1 - k / 34
        p.box(0, y, z, .62 * big, .52, .56 * big, BONE if k % 3 else OLD, 1.0, .8)
        p.box(0, y - .05, z + .62 * big, .12, .30, .85 * big, OLD, 1.0, .6)
        if 1 <= k <= 11 and k not in (4, 9):
            for s in (-1, 1):
                r = 2.5 * math.sin(math.pi * (k + 2) / 16)
                prev = (s * .25, y, z)
                for i in range(1, 7):
                    a = i / 6 * 2.1
                    q = (s * (.25 + r * math.sin(a) * 1.0), y - .22 * i, z - .2 - r * .75 * (1 - math.cos(a)) + .15)
                    if q[2] < -.6 or k == 7 and i > 4:
                        break
                    bar(p, prev, q, .15 - .012 * i, BONE, 1.0)
                    prev = q


def vent():
    """A black smoker: the chimney of the Earth."""
    ROCK, RUSTY, HOT = (.17, .15, .16), (.42, .26, .14), (1.70, .62, .16)
    p = Part('vent')
    r = random.Random(17)
    for cx, cy, h, w in ((0, 0, 21, 2.6), (3.4, 1.0, 13, 1.7), (-2.6, 2.2, 9, 1.5), (1.0, -3.0, 7, 1.4)):
        n, m = 11, 12
        rings = []
        for k in range(m):
            f = k / (m - 1)
            q = w * (1.25 - .78 * f) * (1 + .22 * math.sin(k * 1.9 + cx))
            ring = []
            for i in range(n):
                a = 2 * math.pi * i / n
                rr = q * r.uniform(.82, 1.18)
                ring.append(p.bm.verts.new((cx + rr * math.cos(a) + .5 * f * math.sin(cx + f * 4), cy + rr * math.sin(a), h * f - .8)))
            rings.append(ring)
        for k in range(m - 1):
            for i in range(n):
                j = (i + 1) % n
                p.face([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]], RUSTY if r.random() < .16 + .3 * (k / m) else mix(ROCK, (.09, .08, .10), r.random()))
        p.face(rings[-1], HOT, 0.0)
        for i in range(0, n, 2):                        # cracks that glow
            v = rings[-3][i].co
            p.box(v.x * 1.0, v.y * 1.0, v.z, .22, .22, .9, HOT, 0.0)


def worms():
    """Tube worms: white tubes, red feathers. They live on what the vents breathe out."""
    p = Part('worms')
    r = random.Random(23)
    for _ in range(26):
        a, d = r.uniform(0, 6.28), r.uniform(0, 1.9)
        x, y, h, k = d * math.cos(a), d * math.sin(a), r.uniform(1.2, 3.6), r.uniform(.09, .15)
        e = (x * 1.35, y * 1.35, h)
        bar(p, (x, y, -.3), e, k, (.84, .84, .78), 1.0)
        for i in range(5):
            b = i * 1.256
            bar(p, e, (e[0] + .22 * math.cos(b), e[1] + .22 * math.sin(b), h + .62), .055, (.92, .13, .10), 1.0)


def kelp():
    """A strand of kelp, fourteen metres, from the ground (y = 0) up (y = -14: it is drawn standing, by the game)."""
    STEM, LEAF, SUNNY = (.22, .24, .08), (.30, .36, .09), (.52, .52, .14)
    p = Part('kelp')
    L, r = 14.0, random.Random(2)
    p.loft([(-L * k / 12, .07 - .003 * k, .07 - .003 * k, .07 - .003 * k) for k in range(13)], STEM, 1.0, 4)
    for k in range(17):
        y, a = -.8 - k * .78, k * 2.5
        c, s = math.cos(a), math.sin(a)
        ln, w = r.uniform(1.3, 2.1), .20
        col = mix(LEAF, SUNNY, k / 17)
        a0, a1, a2 = Vector((0, y, 0)), Vector((c * ln * .5, y - .45, s * ln * .5)), Vector((c * ln, y - .35, s * ln))
        u = Vector((0, w, 0))
        for q in ([a0, a1 + u, a2, a1 - u], [a1 - u, a2, a1 + u, a0]):
            p.face([p.bm.verts.new(x) for x in q], col, 1.0)
        p.box(c * .14, y, s * .14, .12, .22, .12, SUNNY, 1.0)


def limpet():
    """The research boat that didn't come back: a yellow ball with a window, two hands, a rack of lamps, and room for three."""
    YEL, WHT, DRK = (.96, .74, .10), (.92, .92, .88), (.16, .18, .22)
    p = Part('limpet')
    p.loft([(2.35, .10, .10, .10), (2.1, .95, .95, .95), (1.2, 1.55, 1.55, 1.55), (0, 1.75, 1.75, 1.75), (-1.2, 1.55, 1.50, 1.55), (-2.4, 1.10, 1.05, 1.10), (-3.6, .60, .55, .60), (-4.2, .30, .30, .30)], YEL, .8, 20, cols=[YEL, YEL, YEL, WHT, YEL, YEL, DRK])
    p.loft([(2.42, .10, .10, .10), (2.25, .78, .78, .78), (1.75, 1.18, 1.18, 1.18)], GLASS, .5, 18)
    p.loft([(1.78, 1.24, 1.24, 1.24), (1.62, 1.32, 1.32, 1.32)], DRK, .75, 20)
    p.post(0, -.6, 1.55, 2.25, .52, .52, WHT, .75, 14)
    p.post(0, -.6, 2.25, 2.35, .60, .60, DRK, .75, 14)
    for s in (-1, 1):
        bar(p, (s * 1.2, 1.6, -1.95), (s * 1.2, -2.6, -1.95), .13, DRK)
        for y in (1.0, -1.6):
            bar(p, (s * 1.2, y, -1.95), (s * .9, y, -1.1), .08, STEEL)
        p.box(s * .85, 1.5, 1.55, .40, .34, .30, DRK)
        p.box(s * .85, 1.70, 1.55, .30, .06, .22, (1.55, 1.50, 1.15), 0.0)
        bar(p, (s * .9, 1.6, -1.3), (s * 1.3, 3.1, -1.5), .09, STEEL)
        bar(p, (s * 1.3, 3.1, -1.5), (s * .8, 4.0, -1.2), .07, STEEL)
        p.box(s * .74, 4.1, -1.2, .22, .34, .12, ORANGE)
        swung(p, lambda q: (q.loft([(.35, .55, .55, .55), (-.35, .50, .50, .50)], DRK, .75, 14, 2, False), q.box(0, 0, 0, .95, .08, .12, STEEL), q.box(0, 0, 0, .12, .08, .95, STEEL)), Matrix.Translation((s * 1.75, -2.3, .3)))
    p.box(0, -3.6, 1.0, .12, 1.3, 1.3, WHT)
    p.box(0, .4, 1.90, .12, .12, .5, AMBER, 0.0)


def buoy():
    """What marks the trench from above."""
    p = Part('buoy')
    p.post(0, 0, -.8, .9, 1.9, 1.9, (.92, .20, .12), .75, 16)
    p.post(0, 0, .9, 1.1, 1.9, 1.3, WHITE, .75, 16)
    for k in range(3):
        a = 2 * math.pi * k / 3
        bar(p, (1.3 * math.cos(a), 1.3 * math.sin(a), 1.0), (.3 * math.cos(a), .3 * math.sin(a), 6.2), .11, WHITE)
    p.post(0, 0, 6.1, 6.3, .7, .7, STEEL, .75, 12)
    p.post(0, 0, 6.3, 7.2, .42, .42, (1.7, 1.15, .30), 0.0, 12)
    p.box(0, 0, 3.6, 1.6, .12, 1.5, (1.0, .78, .12), .75)


def the_eye():
    """What lies at the bottom of the world with its lid shut. Forty-six metres across: the ball, two lids of stone, and the folds around it. It looks up (z)."""
    p = Part('eye_ball')
    R = 23.0
    n, m = 48, 22
    rings = []
    for k in range(m + 1):
        t = math.radians(82) * k / m
        rings.append([p.bm.verts.new((R * math.sin(t) * math.cos(2 * math.pi * i / n), R * math.sin(t) * math.sin(2 * math.pi * i / n), R * math.cos(t) - R * .45)) for i in range(n)])
    r = random.Random(5)
    ray = [r.random() for _ in range(n)]
    for k in range(m):
        t = math.radians(82) * (k + .5) / m
        for i in range(n):
            j = (i + 1) % n
            a = 2 * math.pi * (i + .5) / n
            x, y = math.sin(t) * math.cos(a), math.sin(t) * math.sin(a)
            slit = abs(x) < .105 * max(1 - (y / .60) ** 2, 0) ** .6
            d = math.degrees(t)
            if slit:
                c, al = (.004, .003, .006), .5
            elif d < 41:
                f = d / 41
                base = mix((1.55, 1.05, .22), (1.15, .34, .05), f)
                c, al = mix(base, (.35, .10, .02), .75 * (ray[i] > .62) * f), 0.0
            elif d < 47:
                c, al = (.05, .02, .02), .5
            else:
                c, al = (mix((.60, .44, .36), (.52, .08, .07), .9 * (ray[(i * 7) % n] > .55))), .5
            fs = [rings[k][i], rings[k + 1][i], rings[k + 1][j], rings[k][j]] if k else [rings[1][i], rings[1][j], rings[0][0]]
            p.face(fs, c, al)
    for name, sd in (('eye_lid', 1),):                  # one lid, the other is the same turned round: a shell of stone hinged along x at y = 0
        q = Part(name)
        sp = spots(61, 7.0)
        n1, m1 = 34, 12
        grid = []
        for k in range(m1 + 1):
            b = math.radians(-6) + math.radians(96) * k / m1 * 1.0
            row = []
            for i in range(n1 + 1):
                a = math.pi * i / n1
                rr = R * 1.10 + 1.6 * sp(20 * math.cos(a), 20 * b, 3.0) + r.uniform(-.35, .35)
                row.append(q.bm.verts.new((rr * math.cos(a), sd * rr * math.sin(a) * math.sin(b), rr * math.sin(a) * math.cos(b) - R * .45)))
            grid.append(row)
        for k in range(m1):
            for i in range(n1):
                f = sp(i * 1.3, k * 2.0, 1.0)
                edge = k == 0
                q.face([grid[k][i], grid[k][i + 1], grid[k + 1][i + 1], grid[k + 1][i]], (.60, .24, .20) if edge else mix((.20, .16, .17), (.34, .27, .25), f))
        for i in range(2, n1 - 1, 2):                   # lashes
            v = grid[0][i].co
            bar(q, v, v + Vector((v.x * .06, -sd * 2.6, 2.6)), .28, (.12, .09, .10), 1.0)
    f = Part('eye_folds')
    sp = spots(62, 9.0)
    n2 = 56
    prof = [(24.0, 1.2), (27.5, 5.0), (32.0, 3.0), (36.5, 5.6), (42.0, 2.6), (50.0, 2.2), (60.0, -1.8)]
    rows = [[f.bm.verts.new((q * math.cos(2 * math.pi * i / n2) * (1 + .05 * math.sin(i * .9 + k)), q * math.sin(2 * math.pi * i / n2) * (1 + .05 * math.sin(i * 1.3 + k)), z + 2.2 * (sp(q * math.cos(i * .112), q * math.sin(i * .112), k * 3.0) - .5))) for i in range(n2)] for k, (q, z) in enumerate(prof)]
    for k in range(len(rows) - 1):
        for i in range(n2):
            j = (i + 1) % n2
            crack = k in (1, 3) and r.random() < .18
            f.face([rows[k][i], rows[k + 1][i], rows[k + 1][j], rows[k][j]], (1.20, .36, .08) if crack else mix((.17, .14, .15), (.33, .26, .24), r.random() * .6 + (k % 2) * .3), 0.0 if crack else 1.0)


def make_all():
    for make in (emperor, whale, shark, manta, fish, jelly, string, angler, kraken, serpent, isopod, bones, vent, worms, kelp, limpet, buoy, the_eye):
        make()


def cabins(cabin):
    """EMPEROR's office (models.py: cabin)."""
    cabin('emperor', wide=.62, bow=.62, top=.46, sill=-.245, thick=.050, deep=.085, inside=(.10, .12, .16), trim=(1.0, .62, .12), dash=-.200, posts=((.30, 0),), flight_deck=True,
          mfds=((-.250, -.345, .205, .180), (.250, -.345, .205, .180), (0, -.345, .205, .180)), dials=((-.450, -.310, .040), (.450, -.310, .040), (-.450, -.405, .040), (.450, -.405, .040)))
