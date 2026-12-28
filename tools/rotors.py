"""Everything with rotors: COBRA (attack helicopter), HERON (transport helicopter with door guns) and OSPREY (its rotors tilt forward and it is a
plane). Real sizes in metres, the mast (OSPREY: the line its engine pods turn about) at 0, 0. Written to files of their own, game/data/rotors*:
blender -b --factory-startup -P tools/models.py -- rotors

Moving parts of their own (Craft._show_rotors): rotor = blades and hub, disc = what one sees of them when they turn fast (rotor.gdshader),
pod = an engine pod with all that hangs on it, turret and barrel = the gun under the chin."""
import math

from mathutils import Matrix, Vector

from shapes import (AMBER, CRIMSON, GLASS, ORANGE, SMOKE, STEEL, WHITE, Part, bar, canopy, lamps, merge, roundel)

BLADE, RUBBER = (.105, .110, .118), (.075, .078, .085)
GLOW = (1.3, .50, .15)


def mix(a, b, k):
    return tuple(p + (q - p) * k for p, q in zip(a, b))


def mark(p, x, y, z, r):
    """Haven's mark on a side wall: an orange disc in a white ring."""
    s = 1 if x > 0 else -1
    for rr, c, out in ((r, WHITE, .012), (r * .62, ORANGE, .024)):
        pts = [(x + s * out, y + rr * math.cos(2 * math.pi * k / 14) * s, z + rr * math.sin(2 * math.pi * k / 14)) for k in range(14)]
        p.face([p.bm.verts.new(q) for q in pts], c, .75)


def rotor(p, hub, axis, radius, blades, chord, col=BLADE, tip=ORANGE, on=0, droop=.02, twist=.16, root=.12, swept=.0, hubcol=SMOKE, hubsize=1.0, way=1):
    """Blades, hub and the blurred disc of one rotor. axis: where its top points. chord: at the root and at the tip. swept: how far the tip goes back."""
    hub, axis = Vector(hub), Vector(axis).normalized()
    side = axis.orthogonal().normalized()
    fore = axis.cross(side)
    line = (tuple(hub), tuple(hub + axis))
    at = lambda a, r, up=0.0, across=0.0: hub + (side * math.cos(a) + fore * math.sin(a)) * r + (fore * math.cos(a) - side * math.sin(a)) * across * way + axis * up
    with p.moving('hub', line, 0, way, on):
        q = Part('_')
        q.post(0, 0, -.16 * hubsize, .16 * hubsize, .30 * hubsize, .26 * hubsize, hubcol, .75, 10)
        q.post(0, 0, .14 * hubsize, .30 * hubsize, .16 * hubsize, .08 * hubsize, STEEL, .75, 8)
        q.turn(Matrix.Translation(hub) @ Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4())
        merge(p, q)
        for k in range(blades):
            a = 2 * math.pi * k / blades
            bar(p, tuple(at(a, .20 * hubsize, .02)), tuple(at(a, root * radius + .10, .05)), .075 * hubsize, hubcol)
            bar(p, tuple(at(a, .34 * hubsize, -.12, .16)), tuple(at(a, root * radius + .02, .0, .13)), .022, STEEL)      # the rod that sets its pitch
    with p.moving('rotor', line, 0, way, on):
        for k in range(blades):
            a = 2 * math.pi * k / blades
            stations = [(root, .34, .070, twist), (root + .05, 1.0, .052, twist), (.55, .97, .040, twist * .45), (.90, .92, .030, .0), (.955, .90, .026, -.02), (1.0, .62, .018, -.03)]
            rows = []
            for f, wide, thick, pitch in stations:
                c = (chord[0] + (chord[1] - chord[0]) * f) * wide
                r = f * radius
                up = -droop * radius * f * f + .05
                back = swept * chord[0] * max(f - .93, 0) / .07
                ring = []
                for x, z in ((.30, .0), (.08, .5), (-.30, .32), (-.70, .0), (-.30, -.30), (.08, -.5)):      # the leading edge first
                    x0, z0 = x * c - back, z * thick * radius * .12
                    ring.append(at(a, r, up + z0 + x0 * math.sin(pitch), x0 * math.cos(pitch)))
                rows.append((f, ring))
            for (f0, r0), (f1, r1) in zip(rows[:-1], rows[1:]):
                col_ = tip if f0 >= .90 else (hubcol if f0 < root + .01 else col)
                p.solid([tuple(v) for v in r0 + r1], [[i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i] for i in range(6)] + ([[5, 4, 3, 2, 1, 0]] if f0 == root else []) + ([[6, 7, 8, 9, 10, 11]] if f1 == 1.0 else []), col_, .75)
    with p.moving('disc', line, 0, way, on):
        p.moves[-1]['n'] = blades
        n = 30
        for r0, r1 in ((root * .5, .5), (.5, 1.0)):
            for i in range(n):
                a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
                up = lambda f: -droop * radius * f * f * .35 + .07
                p.face([p.bm.verts.new(at(t, f * radius, up(f))) for t, f in ((a, r0), (a, r1), (b, r1), (b, r0))], (.16, .17, .18), .45)


def wheel(p, x, y, z, r, wide=.24, col=RUBBER):
    q = Part('_')
    q.post(0, 0, -wide / 2, wide / 2, r, r, col, .75, 16)
    q.post(0, 0, -wide / 2 - .02, wide / 2 + .02, r * .52, r * .52, STEEL, .75, 10)
    q.turn(Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'))
    merge(p, q)


def pod_of_rockets(p, x, y, z, r=.25, long=1.75, col=(.30, .33, .26), holes=7):
    p.loft([(y + long * .5, r * .97, r * .97, r * .97, x, z), (y + long * .5 - .06, r, r, r, x, z), (y - long * .5 + .25, r, r, r, x, z), (y - long * .5, r * .7, r * .7, r * .7, x, z)], col, .75, 14)
    spots = [(0, 0)] + [(.60 * r * math.cos(k * math.pi / 3), .60 * r * math.sin(k * math.pi / 3)) for k in range(6)]
    for a, b in spots[:holes]:
        p.tube(x + a, z + b, y + long * .5 - .03, y + long * .5 + .015, r * .20, r * .20, RUBBER, .75, 8)
        p.loft([(y + long * .5 + .05, .01, .01, .01, x + a, z + b), (y + long * .5 + .012, r * .13, r * .13, r * .13, x + a, z + b)], AMBER, .75, 8)


def rack_of_missiles(p, x, y, z, col=(.24, .27, .23)):
    p.box(x, y, z + .02, .12, 1.0, .34, SMOKE)
    p.box(x, y, z, .46, .9, .07, SMOKE)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = x + sx * .17, z + sz * .15
            p.loft([(y + .98, .02, .02, .02, a, b), (y + .90, .075, .075, .075, a, b), (y + .80, .088, .088, .088, a, b), (y - .74, .088, .088, .088, a, b), (y - .80, .06, .06, .06, a, b)], col, .75, 10, cols=[GLASS, AMBER, col, SMOKE])
            for k in range(4):
                c, s = math.cos(k * math.pi / 2 + .78), math.sin(k * math.pi / 2 + .78)
                p.solid([(a + c * .07, y - .44, b + s * .07), (a + c * .17, y - .60, b + s * .17), (a + c * .17, y - .74, b + s * .17), (a + c * .07, y - .74, b + s * .07)], [[0, 1, 2, 3]], SMOKE, .75)
                p.solid([(a + c * .07, y - .44, b + s * .07), (a + c * .17, y - .60, b + s * .17), (a + c * .17, y - .74, b + s * .17), (a + c * .07, y - .74, b + s * .07)], [[3, 2, 1, 0]], SMOKE, .75)


def cobra():
    """Yours: narrow as a knife, two seats one behind the other, rockets and missiles on two stub wings, skids, two broad blades, and a turret under the
    nose with three barrels: the gunner sits in front."""
    GREEN, DARKER, PALE = (.370, .410, .285), (.225, .255, .205), (.520, .540, .410)
    p = Part('cobra')
    p.loft([(4.98, .24, .20, .22, 0, -.40), (4.55, .36, .30, .32, 0, -.36), (3.90, .43, .42, .46, 0, -.28), (2.90, .47, .56, .60, 0, -.18), (1.80, .50, .70, .72, 0, -.12), (.70, .53, .90, .76, 0, -.06), (-.80, .55, .98, .72, 0, 0),
            (-1.90, .47, .76, .60, 0, .12), (-2.90, .33, .47, .43, 0, .30), (-5.40, .22, .29, .28, 0, .50), (-7.30, .15, .20, .20, 0, .66), (-7.95, .09, .13, .13, 0, .74)],
           GREEN, 1.0, 20, 2.7, cols=[DARKER, GREEN, GREEN, GREEN, GREEN, GREEN, GREEN, DARKER, GREEN, GREEN, DARKER])
    # ---- one long roof of glass over both; its bars lie on the glass
    canopy(p, [(4.20, .10, .05, .1, 0, -.03), (3.88, .29, .28, .1, 0, .01), (3.20, .395, .60, .1, 0, .07), (2.40, .435, .80, .1, 0, .12), (1.70, .45, .98, .1, 0, .16), (1.05, .44, 1.02, .1, 0, .20), (.52, .37, .86, .1, 0, .25)],
           DARKER, (42, 138), (3.80, 2.62, 1.62, .86), None, .066, 20, 2.8, .018)
    # ---- the sight in the nose: a drum that turns, with two windows, and a small eye beside it
    p.loft([(5.42, .15, .15, .15, 0, -.30), (5.34, .21, .21, .21, 0, -.30), (4.96, .24, .23, .23, 0, -.30), (4.86, .20, .19, .19, 0, -.31)], SMOKE, .75, 16, 2.6)
    p.box(-.075, 5.425, -.28, .11, .03, .16, GLASS, .5)
    p.box(.085, 5.425, -.28, .09, .03, .11, (.62, .30, .12), .5)
    for s in (-1, 1):
        p.box(s * .27, 4.72, -.02, .05, .26, .05, DARKER)
        # ---- two engines side by side behind the mast
        x = s * .55
        p.loft([(1.02, .22, .24, .24, x, .90), (.86, .30, .31, .31, x, .90), (.10, .35, .36, .36, x, .92), (-1.30, .33, .34, .34, x, .92), (-1.95, .26, .27, .27, x, .94)], GREEN, 1.0, 16, 2.3, cols=[STEEL, GREEN, GREEN, DARKER])
        p.loft([(1.04, .165, .18, .18, x, .90), (.98, .17, .185, .185, x, .90)], RUBBER, .75, 14)
        p.loft([(-1.80, .24, .24, .24, x + s * .02, .95), (-2.30, .26, .26, .26, x + s * .15, 1.04), (-2.62, .255, .25, .25, x + s * .30, 1.14)], SMOKE, .75, 14)
        p.loft([(-2.645, .20, .195, .195, x + s * .31, 1.145), (-2.60, .21, .205, .205, x + s * .30, 1.14)], (.60, .20, .08), 0.0, 12)
        for k in range(4):
            p.box(x + s * .335, -.25 - k * .27, .95, .02, .15, .30, DARKER)
        p.box(s * .555, -.15, -.05, .02, 1.5, .60, DARKER)
        p.box(s * .54, 1.30, -.30, .025, .9, .40, DARKER)
        bar(p, (s * .50, 2.70, -.02), (s * .56, .60, .02), .015, PALE)
        # ---- the ammunition runs along the cheeks to the turret
        p.loft([(3.55, .06, .12, .14, s * .43, -.42), (3.05, .10, .17, .20, s * .47, -.42), (1.30, .10, .18, .22, s * .52, -.42), (.55, .05, .10, .12, s * .52, -.38)], DARKER, 1.0, 10, 2.8)
        # ---- the stub wings and what hangs there
        p.slab([(s * .50, .55, .04, .24), (s * 2.16, .20, -.02, .15), (s * 2.16, -.68, -.02, .11), (s * .50, -.80, .04, .19)][::s], GREEN, 1.0)
        p.box(s * 2.20, -.22, -.02, .085, .88, .18, ORANGE)
        for q, kind in ((1.10, 0), (1.80, 1)):
            p.box(s * q, -.16, -.18, .10, .74, .22, DARKER)
            if kind == 0:
                pod_of_rockets(p, s * q, -.06, -.54, .27, 1.95, (.33, .35, .25))
            else:
                rack_of_missiles(p, s * q, -.10, -.52)
        # ---- skids on two bent tubes
        for y in (1.42, -1.02):
            for a, b in zip([(.30, -.72), (.70, -.98), (.95, -1.34), (1.06, -1.70)][:-1], [(.70, -.98), (.95, -1.34), (1.06, -1.70)]):
                bar(p, (s * a[0], y, a[1]), (s * b[0], y, b[1]), .062, DARKER)
            p.box(s * 1.07, y, -1.70, .16, .24, .12, STEEL)
        for a, b in zip([(2.78, -1.36), (2.58, -1.58), (2.25, -1.74), (-1.95, -1.76), (-2.25, -1.70)][:-1], [(2.58, -1.58), (2.25, -1.74), (-1.95, -1.76), (-2.25, -1.70)]):
            bar(p, (s * 1.08, a[0], a[1]), (s * 1.08, b[0], b[1]), .060, SMOKE)
        mark(p, s * .315, -3.15, .33, .21)
        p.box(s * .24, -4.35, .78, .05, .8, .03, DARKER)
    # ---- the hump, the mast with its ring, and two short wire cutters
    p.loft([(1.00, .16, .22, .1, 0, 1.02), (.55, .34, .50, .1, 0, 1.00), (-.50, .40, .56, .1, 0, .98), (-1.70, .30, .40, .1, 0, .94), (-2.70, .10, .12, .1, 0, .80)], DARKER, 1.0, 16, 2.5)
    p.post(0, 0, 1.34, 2.30, .15, .10, STEEL, .75, 12)
    p.post(0, 0, 1.40, 1.62, .38, .24, DARKER, 1.0, 12)
    p.post(0, 0, 1.80, 1.90, .26, .26, SMOKE, .75, 12)
    for a in range(4):
        c, s = math.cos(a * 1.571 + .4), math.sin(a * 1.571 + .4)
        bar(p, (c * .23, s * .23, 1.60), (c * .20, s * .20, 2.20), .022, STEEL)
    for a, b in (((0, 1.02, 1.20), (0, .72, 1.66)), ((0, 3.55, -.86), (0, 3.80, -1.12))):
        bar(p, a, b, .022, SMOKE)
    # ---- the boom: a small tailplane halfway, the swept fin, its rotor on the right
    p.hinged('elev', [([(.16, -4.75, .56, .13), (1.42, -5.05, .56, .07), (1.42, -5.62, .56, .045), (.16, -5.55, .56, .08)], DARKER), ([(1.24, -5.00, .56, .09), (1.42, -5.05, .56, .08), (1.42, -5.62, .56, .055), (1.24, -5.61, .56, .06)], ORANGE)], ((.16, -5.1, .56), (1.42, -5.3, .56)))
    p.slab([(0, -6.55, .80, .18), (0, -8.10, 2.72, .11), (0, -8.72, 2.76, .09), (0, -8.10, .58, .15)], GREEN, 1.0, (1, 0, 0))
    p.slab([(0, -7.68, 2.20, .145), (0, -8.12, 2.76, .125), (0, -8.74, 2.80, .105), (0, -8.56, 2.20, .12)], ORANGE, 1.0, (1, 0, 0))
    bar(p, (0, -7.80, .52), (0, -8.45, -.10), .028, STEEL)
    p.box(.13, -8.06, 2.12, .22, .30, .26, SMOKE)
    rotor(p, (.36, -8.06, 2.12), (1, 0, 0), 1.48, 2, (.30, .28), droop=0, twist=.22, root=.14, hubsize=.5)
    bar(p, (0, -2.70, .82), (0, -2.84, 1.52), .016, SMOKE)
    lamps(p, 2.24, .16, .06)
    p.box(0, -8.42, 2.83, .09, .14, .07, (2.2, .25, .20), 0.0)
    # ---- the turret: a ball that turns, a cradle with three barrels that rises
    with p.moving('turret', ((0, 3.72, -1.0), (0, 3.72, 0))) as t:
        p.post(0, 3.72, -.98, -.66, .25, .31, SMOKE, .75, 16)
        p.loft([(4.00, .06, .06, .06, 0, -.98), (3.92, .19, .13, .15, 0, -.98), (3.72, .235, .16, .19, 0, -.98), (3.50, .19, .13, .15, 0, -.98), (3.42, .06, .06, .06, 0, -.98)], DARKER, .75, 14)
        with p.moving('barrel', ((-.2, 3.72, -1.02), (.2, 3.72, -1.02)), on=t):
            p.tube(0, -1.02, 3.80, 4.22, .125, .115, SMOKE, .75, 12)
            for k in range(3):
                c, d = math.cos(k * 2.094 + .5), math.sin(k * 2.094 + .5)
                bar(p, (c * .058, 4.18, -1.02 + d * .058), (c * .058, 5.38, -1.02 + d * .058), .026, STEEL)
            for y in (4.72, 5.26):
                p.tube(0, -1.02, y, y + .07, .098, .098, SMOKE, .75, 12)
    rotor(p, (0, 0, 2.28), (0, 0, 1), 7.30, 2, (.86, .84), droop=.016, twist=.13, root=.09, hubsize=1.05)


def heron():
    """Yours: the carrier. A broad cabin with open doors and a gun in each, rockets and missiles on two arms, a big wheel of blades."""
    SEA, DARKER, SANDY = (.445, .490, .430), (.285, .320, .290), (.660, .610, .460)
    p = Part('heron')
    p.loft([(4.82, .16, .13, .15, 0, -.60), (4.62, .42, .30, .30, 0, -.58), (4.10, .78, .54, .52, 0, -.50), (3.40, 1.02, .82, .68, 0, -.34), (2.50, 1.16, 1.08, .86, 0, -.12), (1.60, 1.20, 1.16, .96, 0, -.02), (-1.90, 1.20, 1.16, .96, 0, -.02),
            (-3.00, 1.00, 1.00, .78, 0, .08), (-4.10, .60, .68, .58, 0, .32), (-6.60, .36, .44, .40, 0, .54), (-8.60, .24, .30, .28, 0, .72), (-9.25, .14, .20, .18, 0, .82)],
           SEA, 1.0, 20, 3.3, cols=[SMOKE, SEA, SEA, SEA, SEA, SEA, SEA, SEA, SEA, SEA, DARKER])
    # ---- the windows of the flight deck, then the roof
    canopy(p, [(4.22, .56, .10, .1, 0, -.02), (3.96, .82, .36, .1, 0, 0), (3.42, 1.02, .70, .1, 0, .06), (2.92, 1.10, .92, .1, 0, .10), (2.30, 1.13, .98, .1, 0, .14), (1.70, 1.10, .92, .1, 0, .18)], DARKER, (20, 52, 90, 128, 160), (3.92, 2.98), (2.98, SEA), .085, 20, 3.0, .018)
    for s in (-1, 1):
        p.box(s * 1.165, 2.36, .30, .035, .62, .66, DARKER)                                    # the side doors and their windows
        p.box(s * 1.186, 2.36, .36, .02, .48, .46, GLASS, .5)
        p.slab([(s * .705, 4.20, -.64, .07), (s * .880, 3.80, -.58, .07), (s * .790, 3.80, -.84, .07), (s * .627, 4.20, -.86, .07)][::s], GLASS, .5, (1, 0, 0))      # the windows at their feet
        # ---- the cabin: an open door, dark inside, benches and a lamp, the gunner's gun
        p.box(s * 1.150, .18, .02, .12, 1.92, 1.48, RUBBER)
        p.box(s * 1.212, .18, .80, .05, 2.10, .09, DARKER)
        p.box(s * 1.212, .18, -.76, .05, 2.10, .09, DARKER)
        p.box(s * 1.212, 1.18, .02, .05, .09, 1.55, DARKER)
        p.box(s * 1.205, -.44, -.36, .035, .62, .10, (.62, .20, .12))
        p.box(s * 1.205, -.44, -.10, .035, .62, .42, (.40, .14, .09))
        p.box(s * 1.205, .10, .66, .03, .22, .05, (1.3, .55, .20), 0.0)
        p.box(s * 1.225, -1.58, .06, .06, 1.44, 1.52, SEA, 1.0)                                  # the door, slid back
        for k in range(2):
            p.box(s * 1.262, -1.24 - k * .68, .30, .02, .44, .46, GLASS, .5)
        p.box(s * 1.265, .18, .90, .05, 3.6, .05, STEEL)
        bar(p, (s * 1.20, .72, -.56), (s * 1.52, .72, -.22), .05, STEEL)
        p.box(s * 1.60, .72, -.12, .34, .22, .22, SMOKE)
        for k in range(3):
            c, d = math.cos(k * 2.094), math.sin(k * 2.094)
            bar(p, (s * 1.70, .72 + c * .055, -.12 + d * .055), (s * 2.52, .86 + c * .055, -.20 + d * .055), .026, SMOKE)
        p.box(s * 2.44, .845, -.192, .05, .17, .17, SMOKE)
        p.box(s * 1.42, .98, -.20, .30, .24, .30, (.34, .33, .20))
        # ---- engines and the hump between them
        x = s * .78
        p.loft([(1.55, .24, .24, .24, x, 1.36), (1.40, .34, .34, .32, x, 1.36), (.40, .39, .38, .36, x, 1.36), (-1.30, .37, .36, .36, x, 1.34), (-1.80, .30, .30, .30, x, 1.34)], SEA, 1.0, 16, 2.3, cols=[STEEL, SEA, SEA, DARKER])
        p.loft([(1.57, .17, .17, .17, x, 1.36), (1.50, .18, .18, .18, x, 1.36)], RUBBER, .75, 14)
        p.loft([(-1.70, .27, .27, .27, x + s * .03, 1.35), (-2.30, .30, .30, .30, x + s * .22, 1.38), (-2.62, .30, .29, .29, x + s * .40, 1.40)], SMOKE, .75, 14)
        p.loft([(-2.64, .23, .23, .23, x + s * .41, 1.40), (-2.60, .24, .24, .24, x + s * .40, 1.40)], (.55, .19, .08), 0.0, 12)
        # ---- the arms
        p.slab([(s * 1.05, .20, 1.02, .22), (s * 3.10, .06, .74, .14), (s * 3.10, -.66, .74, .12), (s * 1.05, -.86, 1.02, .20)][::s], DARKER, 1.0)
        bar(p, (s * 1.18, -.30, .10), (s * 2.10, -.30, .84), .055, DARKER)
        p.box(s * 3.13, -.30, .74, .08, .80, .18, ORANGE)
        for q, kind in ((1.98, 1), (2.76, 0)):
            z = 1.02 - (q - 1.05) * .137
            p.box(s * q, -.28, z - .22, .11, .80, .26, SMOKE)
            if kind == 0:
                pod_of_rockets(p, s * q, -.18, z - .58, .25, 1.75, (.33, .36, .30))
            else:
                rack_of_missiles(p, s * q, -.20, z - .58)
        # ---- wheels
        bar(p, (s * .92, 1.42, -.72), (s * 1.38, 2.02, -1.62), .10, DARKER)
        bar(p, (s * 1.12, 2.10, .0), (s * 1.38, 2.04, -1.40), .062, STEEL)
        wheel(p, s * 1.50, 2.04, -1.78, .40, .27)
        mark(p, s * .515, -4.75, .44, .27)
        p.box(s * .60, -7.2, .60, .9, .10, .03, DARKER)
        for k in range(4):
            p.box(s * (1.17 - .11 * k), -2.35 - k * .30, .62, .03, .16, .30, DARKER)
    p.loft([(2.35, .30, .16, .1, 0, 1.02), (1.75, .62, .52, .1, 0, 1.04), (.60, .70, .74, .1, 0, 1.06), (-1.20, .66, .68, .1, 0, 1.06), (-2.90, .44, .42, .1, 0, 1.00), (-4.20, .16, .16, .1, 0, .90)], DARKER, 1.0, 16, 2.6)
    p.post(0, 0, 1.70, 2.46, .24, .15, SMOKE, .75, 10)
    p.post(0, 0, 1.70, 2.00, .52, .32, DARKER, 1.0, 12)
    for a in range(4):
        c, s = math.cos(a * 1.571 + .4), math.sin(a * 1.571 + .4)
        bar(p, (c * .44, s * .44, 1.86), (c * .22, s * .22, 2.34), .036, STEEL)
    # ---- the tail: a tall swept fin, the rotor on its right, leaning, and one broad tailplane
    p.slab([(0, -7.90, .92, .30), (0, -9.55, 3.20, .17), (0, -10.40, 3.24, .13), (0, -9.55, .70, .24)], SEA, 1.0, (1, 0, 0))
    p.slab([(0, -9.10, 2.58, .22), (0, -9.58, 3.24, .19), (0, -10.42, 3.28, .145), (0, -10.22, 2.58, .17)], ORANGE, 1.0, (1, 0, 0))
    p.box(.18, -9.86, 2.92, .34, .40, .36, SMOKE)
    p.hinged('elev', [([(.06, -8.62, .74, .17), (2.16, -8.76, .74, .11), (2.16, -9.72, .74, .06), (.06, -9.86, .74, .09)], DARKER), ([(1.86, -8.74, .74, .13), (2.16, -8.76, .74, .12), (2.16, -9.72, .74, .075), (1.86, -9.74, .74, .085)], ORANGE)], ((.06, -9.0, .74), (2.16, -9.1, .74)))
    bar(p, (0, -6.30, .24), (0, -6.95, -1.32), .07, DARKER)
    bar(p, (0, -7.15, .34), (0, -6.95, -1.28), .045, STEEL)
    wheel(p, 0, -6.98, -1.50, .24, .17)
    rotor(p, (.52, -9.86, 2.92), (.940, 0, .342), 1.68, 4, (.27, .25), droop=0, twist=.22, root=.15, hubsize=.6)
    for x, y, z0, z1 in ((0, -5.4, .95, 1.55), (.0, 2.9, .96, 1.30)):
        bar(p, (x, y, z0), (x, y - .16, z1), .02, SMOKE)
    p.box(0, 4.30, -1.02, .30, .30, .22, SMOKE)
    p.box(0, 4.462, -1.02, .22, .03, .15, (1.5, 1.35, 1.0), 0.0)
    p.box(.35, 1.0, -1.02, .50, 1.1, .10, DARKER)
    lamps(p, 3.18, .02, .80)
    p.box(0, -10.10, 3.31, .11, .18, .09, (2.2, .25, .20), 0.0)
    for s in (-1, 1):
        p.box(s * .96, 3.52, -.55, .03, .50, .26, SANDY)
    rotor(p, (0, 0, 2.46), (0, 0, 1), 8.15, 4, (.56, .55), swept=1.0, droop=.024, hubsize=1.3)


def osprey():
    """Yours: half helicopter, half plane. Its engines sit at the ends of the wing and turn, with rotors of 11.6 metres on them."""
    BLUE, DARKER, BELLY = (.420, .480, .530), (.265, .305, .350), (.560, .605, .630)
    p = Part('osprey')
    p.loft([(6.30, .16, .14, .16, 0, -.52), (6.05, .48, .36, .38, 0, -.50), (5.45, .86, .66, .58, 0, -.42), (4.60, 1.14, .96, .84, 0, -.26), (3.60, 1.29, 1.18, 1.08, 0, -.08), (2.70, 1.34, 1.24, 1.20, 0, 0), (-4.40, 1.34, 1.24, 1.20, 0, 0),
            (-5.60, 1.30, 1.20, .98, 0, .04), (-8.30, 1.12, .98, .44, 0, .26), (-10.40, .92, .78, .20, 0, .48), (-11.05, .80, .62, .14, 0, .54)],
           BLUE, 1.0, 22, 3.6, cols=[DARKER, BLUE, BLUE, BLUE, BLUE, BLUE, BLUE, DARKER, DARKER, DARKER])
    canopy(p, [(5.66, .56, .10, .1, 0, .06), (5.36, .82, .40, .1, 0, .08), (4.78, 1.06, .78, .1, 0, .12), (4.20, 1.18, 1.00, .1, 0, .16), (3.50, 1.24, 1.06, .1, 0, .18), (2.80, 1.22, 1.02, .1, 0, .20)], DARKER, (20, 54, 90, 126, 160), (5.28, 4.12), (4.10, BLUE), .09, 22, 3.2, .018)
    p.box(0, 3.4, 1.28, 1.2, 1.1, .05, DARKER)
    for s in (-1, 1):
        p.box(s * 1.275, 3.62, .30, .04, .62, .72, DARKER)
        p.box(s * 1.298, 3.62, .38, .02, .46, .48, GLASS, .5)
        # ---- the bulges with wheels and fuel
        p.loft([(3.10, .14, .16, .20, s * 1.36, -.62), (2.40, .52, .46, .50, s * 1.52, -.64), (.80, .78, .56, .60, s * 1.66, -.64), (-3.00, .78, .56, .60, s * 1.66, -.64), (-4.80, .52, .44, .46, s * 1.50, -.60), (-6.00, .14, .18, .18, s * 1.34, -.52)], BLUE, 1.0, 16, 2.6, cols=[DARKER, BLUE, BLUE, BLUE, DARKER])
        for y in (1.9, -.9, -3.7):
            p.post(s * 1.345, y, .22, .56, .001, .001, GLASS, .5, 6)
            p.box(s * 1.352, y, .40, .02, .34, .34, DARKER)
            p.box(s * 1.366, y, .40, .02, .22, .22, GLASS, .5)
        p.box(s * 1.352, -2.4, .1, .02, .9, 1.5, DARKER)
        mark(p, s * 1.36, -5.05, .42, .34)
        for k in range(3):
            p.box(s * 2.45, .3 - k * 1.1, -.62, .03, .72, .26, DARKER)
    p.box(0, 4.9, -1.02, 1.0, .5, .10, BELLY)
    p.box(0, -1.0, -1.215, 1.9, 6.4, .05, BELLY)
    p.box(0, -7.4, -.06, 1.75, 4.0, .05, DARKER)        # the ramp, half open: a gun looks out
    bar(p, (.0, -10.9, .16), (.0, -11.75, .10), .045, SMOKE)
    p.box(0, -10.85, .18, .26, .50, .22, SMOKE)
    # ---- the hump that carries the wing, and the wing, leaning a little forward
    p.loft([(2.60, .30, .14, .1, 0, 1.14), (1.80, .86, .56, .1, 0, 1.14), (.70, 1.06, .92, .1, 0, 1.14), (-1.80, 1.06, .90, .1, 0, 1.14), (-3.60, .62, .46, .1, 0, 1.12), (-5.00, .14, .12, .1, 0, 1.10)], DARKER, 1.0, 18, 2.8)
    p.pair([(0, 1.02, 1.86, .62), (6.45, 1.60, 2.16, .52), (6.45, -.62, 2.16, .42), (0, -1.10, 1.86, .50)], BLUE)
    p.hinged('flap', [([(1.10, -1.02, 1.90, .44), (3.70, -.80, 2.02, .40), (3.70, -1.66, 2.02, .07), (1.10, -1.90, 1.90, .08)], DARKER)])
    p.hinged('flap', [([(3.80, -.80, 2.03, .40), (6.35, -.60, 2.15, .36), (6.35, -1.42, 2.15, .06), (3.80, -1.65, 2.03, .07)], DARKER)])
    for s in (-1, 1):
        roundel(p, s * 4.9, .42, 2.36, .46)
    # ---- the pods, each with its rotor
    for s in (-1, 1):
        x = s * 7.15
        with p.moving('pod', ((x - .5, 0, 2.10), (x + .5, 0, 2.10)), s) as pod:
            p.loft([(2.42, .44, .44, .44, x, 2.30), (2.05, .56, .54, .56, x, 2.28), (1.30, .68, .62, .74, x, 2.24), (-.30, .70, .64, .92, x, 2.20), (-1.50, .62, .54, .86, x, 2.16), (-2.45, .46, .40, .62, x, 2.10)], BLUE, 1.0, 18, 2.7, cols=[DARKER, BLUE, BLUE, BLUE, DARKER])
            p.loft([(-2.47, .36, .31, .50, x, 2.10), (-2.38, .37, .32, .52, x, 2.10)], (.46, .16, .07), 0.0, 14, 2.7)
            p.box(x, 1.52, 1.54, .74, .20, .34, SMOKE)
            p.box(x, 1.63, 1.54, .62, .06, .26, RUBBER)
            p.box(x + s * .69, -.2, 2.24, .04, 1.4, .42, DARKER)
            p.box(x + s * .69, 1.35, 2.28, .04, .5, .30, ORANGE)
            for k in range(3):
                p.box(x, -.3 - k * .45, 2.845 - .04 * k, .56, .20, .03, DARKER)
            p.loft([(3.55, .02, .02, .02, x, 2.31), (3.34, .20, .20, .20, x, 2.31), (3.05, .34, .34, .34, x, 2.31), (2.40, .43, .43, .43, x, 2.31)], DARKER, .75, 16)
            p.box(x + s * .72, .75, 2.52, .10, .22, .08, (.25, 1.6, .55) if s > 0 else (1.9, .22, .18), 0.0)
        rotor(p, (x, 2.86, 2.31), (0, 1, 0), 5.80, 3, (.92, .52), on=pod, droop=0, twist=.62, root=.10, hubsize=1.1, way=s)
    # ---- the tail: one long plane between two fins
    p.slab([(-2.75, -9.05, .92, .26), (2.75, -9.05, .92, .26), (2.75, -10.40, .92, .22), (-2.75, -10.40, .92, .22)], BLUE)
    p.hinged('elev', [([(.05, -10.36, .92, .22), (2.62, -10.36, .92, .22), (2.62, -11.10, .92, .05), (.05, -11.10, .92, .05)], DARKER)])
    for s in (-1, 1):
        p.slab([(s * 2.78, -8.85, .20, .20), (s * 2.78, -9.60, 3.55, .13), (s * 2.78, -10.72, 3.60, .11), (s * 2.78, -10.55, .10, .18)][::s], BLUE, 1.0, (s, 0, 0))
        p.slab([(s * 2.78, -9.46, 2.90, .155), (s * 2.78, -9.62, 3.60, .145), (s * 2.78, -10.74, 3.65, .125), (s * 2.78, -10.70, 2.90, .13)][::s], ORANGE, 1.0, (s, 0, 0))
    p.hinged('rud', [([(2.78, -10.50, .24, .17), (2.78, -10.68, 2.84, .12), (2.78, -11.30, 2.84, .04), (2.78, -11.22, .24, .05)], DARKER, (1, 0, 0))])
    # ---- the probe, the eye under the chin, the turret under the belly
    p.tube(.62, .02, 5.6, 7.35, .055, .05, STEEL, .75, 10)
    p.loft([(7.62, .03, .03, .03, .62, .02), (7.32, .085, .085, .085, .62, .02)], SMOKE, .75, 10)
    p.post(0, 5.75, -1.18, -.84, .17, .20, SMOKE, .75, 12)
    p.box(0, 5.90, -1.04, .20, .06, .16, GLASS, .5)
    p.post(0, 1.2, -1.62, -1.20, .24, .34, SMOKE, .75, 14)
    for k in range(3):
        c, d = math.cos(k * 2.094), math.sin(k * 2.094)
        bar(p, (c * .05, 1.35, -1.52 + d * .05), (c * .05, 2.25, -1.58 + d * .05), .024, STEEL)
    for y in (-3.2, -6.2):
        bar(p, (0, y, 1.2), (0, y - .15, 1.72), .02, SMOKE)
    p.box(0, 6.18, -.36, .2, .10, .2, SMOKE)
    p.box(0, 6.24, -.36, .13, .04, .13, GLASS, .5)
    lamps(p, 2.88, -10.0, 3.70)


def door_gun():
    """What a door gunner sees of the gun: six barrels in a ring, two handles, a chute full of rounds. (seats.gd hangs it before the camera.)"""
    IRON, DULL = (.150, .160, .172), (.235, .245, .255)
    p = Part('door_gun')
    z = -.37
    for k in range(6):
        c, s = math.cos(k * math.pi / 3 + .5), math.sin(k * math.pi / 3 + .5)
        bar(p, (c * .052, 1.22, z + s * .052), (c * .052, 2.62, z + s * .052), .0165, STEEL)
    for y, r in ((1.70, .080), (2.18, .076), (2.54, .074)):
        p.tube(0, z, y, y + .055, r, r, IRON, .75, 14)
    p.loft([(1.30, .072, .072, .072, 0, z), (1.24, .092, .092, .092, 0, z), (1.04, .096, .096, .096, 0, z), (1.00, .082, .082, .082, 0, z)][::-1], IRON, .8, 16)
    for k in range(3):                                  # ribs of the housing
        p.tube(0, z, 1.07 + k * .055, 1.09 + k * .055, .102, .102, DULL, .75, 16)
    p.loft([(.76, .062, .060, .070, 0, z), (.80, .078, .072, .082, 0, z), (.96, .078, .072, .082, 0, z), (1.00, .070, .066, .074, 0, z)], DULL, .85, 14, 3.4)
    p.tube(-.075, z + .075, .80, 1.06, .036, .036, IRON, .8, 12)                                     # the motor that turns them
    p.box(0, .755, z, .115, .02, .10, IRON)
    p.box(-.028, .744, z + .020, .020, .012, .020, CRIMSON, 0.0)
    p.box(.028, .744, z + .020, .020, .012, .020, (.24, .62, .30), 0.0)
    for s in (-1, 1):
        bar(p, (s * .050, .77, z - .03), (s * .120, .665, z - .03), .013, STEEL)
        bar(p, (s * .050, .77, z + .04), (s * .120, .665, z + .06), .013, STEEL)
        bar(p, (s * .122, .66, z - .075), (s * .122, .66, z + .085), .021, RUBBER)
    at = None
    for k in range(13):                                 # the chute, down to the box, one round showing in every link
        a = k / 12
        x, y, h = .085 + .43 * a, .90 - .05 * math.sin(a * 3.1), z - .02 + .10 * math.sin(a * 2.3) - .48 * a * a
        if at:
            bar(p, at, (x, y, h), .030, IRON if k % 2 else DULL)
            bar(p, (x, y - .055, h + .012), (x, y + .055, h + .012), .010, (.86, .62, .22))
        at = (x, y, h)
    p.box(.55, .86, -1.00, .26, .34, .30, (.30, .32, .22))
    p.box(.55, .86, -.845, .27, .35, .02, DULL)
    bar(p, (0, 1.02, z - .09), (0, 1.06, -1.10), .030, IRON)                                          # what it turns on
    for s in (-1, 1):
        bar(p, (s * .105, 1.12, z), (0, 1.05, z - .20), .017, DULL)
    p.box(0, 1.26, z + .104, .008, .010, .026, (.80, .52, .18), 0.0)
    for s in (-1, 1):
        p.box(s * .030, .90, z + .098, .008, .012, .040, IRON)


def door_frame():
    """The open door round the gunner, as seen from inside: it stays with the helicopter while the gunner turns. y points out of the door."""
    WALL, FRAME, EDGE = (.175, .195, .170), (.265, .290, .250), (.64, .46, .13)
    p = Part('door_frame')
    y, x = .50, 1.50                                    # (so close and so wide that it never stands before the sight: Seats.DOMES, side)
    p.box(0, y, .72, 2 * x + .5, .16, .16, FRAME, 1.0)
    bar(p, (-x - .2, y + .11, .62), (x + .2, y + .11, .62), .022, STEEL)
    p.box(0, y, -1.10, 2 * x + .5, .20, .12, FRAME, 1.0)
    for k in range(13):                                 # the edge nobody should step over
        p.box(-1.26 + k * .21, y - .085, -1.035, .10, .035, .012, EDGE)
    for s in (-1, 1):
        p.box(s * (x + .06), y, -.19, .12, .16, 1.72, FRAME, 1.0)
        p.box(s * (x + .62), y - .12, -.19, 1.02, .10, 2.00, WALL, 1.0)
        for k in range(4):
            p.box(s * (x + .45), y - .175, -.85 + k * .42, .66, .012, .020, FRAME)
        p.box(s * (x + .26), y - .185, -.19, .020, .012, 1.7, FRAME)
        for k in range(5):                              # rivets
            p.box(s * (x + .06), y - .088, -.88 + k * .34, .026, .012, .026, STEEL)
    bar(p, (-x + .03, y - .12, .28), (-x + .03, y - .12, -.12), .018, EDGE)                          # to hold on to
    for h in (.28, -.12):
        bar(p, (-x + .03, y - .12, h), (-x - .03, y - .06, h), .014, EDGE)
    p.box(x - .03, y - .10, .10, .06, .05, .16, (.42, .13, .10))
    bar(p, (x - .03, y - .12, .02), (x + .06, y - .22, -.72), .016, (.46, .16, .12))
    p.box(-x - .20, y - .20, .40, .10, .04, .05, (1.2, .62, .22), 0.0)


def make_all():
    cobra()
    heron()
    osprey()
    door_gun()
    door_frame()


def cabins(cabin):
    """The pilots' offices (models.py: cabin)."""
    cabin('cobra', wide=.46, bow=.60, top=.44, sill=-.300, thick=.034, deep=.055, inside=(.24, .27, .24), trim=(.34, .38, .33), dash=-.225, posts=((.30, 0),), rear=-.36,
          mfds=((-.215, -.375, .195, .185), (.215, -.375, .195, .185), (0, -.450, .165, .150)), dials=((-.372, -.330, .036), (.372, -.330, .036), (-.372, -.420, .036), (.372, -.420, .036)))
    cabin('heron', wide=.88, bow=.70, top=.50, sill=-.300, inside=(.27, .30, .28), trim=(.38, .42, .39), dash=-.235, flight_deck=True,
          mfds=((-.285, -.375, .205, .175), (.285, -.375, .205, .175), (0, -.375, .205, .175), (-.565, -.375, .170, .160), (.565, -.375, .170, .160)), dials=((-.735, -.345, .037), (.735, -.345, .037), (-.735, -.435, .037), (.735, -.435, .037)))
    cabin('osprey', wide=.92, bow=.70, top=.49, sill=-.280, inside=(.29, .32, .36), trim=(.40, .45, .50), dash=-.220, flight_deck=True,
          mfds=((-.300, -.365, .220, .190), (.300, -.365, .220, .190), (0, -.365, .220, .190), (-.590, -.365, .180, .170), (.590, -.365, .180, .170)), dials=((-.770, -.335, .037), (.770, -.335, .037), (-.770, -.425, .037), (.770, -.425, .037)))
