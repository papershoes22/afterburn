"""Shapes and colours for the models: used by models.py (machines) and buildings.py (what stands on the ground)."""
import math
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

PARTS = {}

COAL, SLATE, STEEL, SMOKE = (.17, .18, .22), (.31, .33, .38), (.50, .53, .58), (.10, .10, .13)
ORANGE, AMBER = (.95, .36, .09), (1.0, .72, .20)
GLASS = (.16, .55, .62)
CRIMSON, RUST, SAND, OCHRE = (.66, .11, .14), (.42, .07, .11), (.88, .74, .46), (.80, .52, .14)
OLIVE, MOSS = (.36, .38, .20), (.24, .27, .16)
VIOLET, NIGHT = (.55, .22, .86), (.11, .09, .16)
WHITE, SKYB, NAVY = (.90, .92, .95), (.32, .60, .86), (.13, .24, .44)
SHIP, DECK, HULLRED = (.44, .47, .52), (.55, .42, .30), (.46, .12, .12)
GLOW = (1.0, .62, .18)


class Part:
    def __init__(self, name):
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new('c')
        self.which = self.bm.faces.layers.int.new('mv')     # which moving part a face belongs to; 0 = the plane itself
        self.now = 0
        self.moves = []
        PARTS[name] = self

    def face(self, vs, col, a=1.0):
        try:
            f = self.bm.faces.new(vs)
        except ValueError:
            return None
        f[self.which] = self.now
        for lp in f.loops:
            lp[self.col] = (*col, a)
        return f

    @contextmanager
    def moving(self, kind, hinge, side=0, way=1, on=0):
        """Everything drawn inside turns about the line hinge = (from, to). Rotations are counted so that a positive one takes the back
        edge down (lying surfaces: the line points right) or to the right (standing ones: it points up). on: the part it is fixed to."""
        a, b = Vector(hinge[0]), Vector(hinge[1])
        d = (b - a).normalized()
        if abs(d.z) > max(abs(d.x), abs(d.y)):
            d = d if d.z > 0 else -d
        elif d.x < 0:
            d = -d
        self.moves.append({'kind': kind, 'side': side, 'way': way, 'on': on, 'at': [a.x, a.z, -a.y], 'axis': [d.x, d.z, -d.y]})
        was, self.now = self.now, len(self.moves)
        yield self.now
        self.now = was

    def hinged(self, kind, slabs, hinge=None, way=1, on=(0, 0), a=1.0):
        """A control surface on each side: slabs = [(points, colour[, up])], given for the right. It turns about its first two points,
        or about hinge. on: the two parts (right, left) it is fixed to."""
        h = hinge or (slabs[0][0][0][:3], slabs[0][0][1][:3])
        for s in (1, -1):
            with self.moving(kind, [(s * x, y, z) for x, y, z in h], s, way, on[0 if s > 0 else 1]):
                for q in slabs:
                    up = q[2] if len(q) > 2 else (0, 0, 1)
                    pts = [(s * x, y, z, t) for x, y, z, t in q[0]]
                    self.slab(pts if s > 0 else pts[::-1], q[1], a, (s * up[0], up[1], up[2]))

    def solid(self, pts, faces, col, a=1.0):
        vs = [self.bm.verts.new(p) for p in pts]
        fs = [self.face([vs[i] for i in f], col, a) for f in faces]
        bmesh.ops.recalc_face_normals(self.bm, faces=[f for f in fs if f])
        return vs

    def loft(self, secs, col, a=1.0, n=10, sq=2.0, cap=True, cols=None):
        """secs: (y, half width, up, down, x, z). Rounded rings joined along y. sq > 2 = squarer."""
        rings = []
        for s in secs:
            y, w, u, d = s[:4]
            cx, cz = (s[4] if len(s) > 4 else 0), (s[5] if len(s) > 5 else 0)
            ring = []
            for i in range(n):
                t = 2 * math.pi * (i + .5) / n
                c, si = math.cos(t), math.sin(t)
                px = math.copysign(abs(c) ** (2 / sq), c) * w
                pz = math.copysign(abs(si) ** (2 / sq), si) * (u if si > 0 else d)
                ring.append(self.bm.verts.new((cx + px, y, cz + pz)))
            rings.append(ring)
        fs = []
        for k in range(len(rings) - 1):
            cc = cols[k] if cols else col
            for i in range(n):
                j = (i + 1) % n
                fs.append(self.face([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]], cc, a))
        if cap:
            fs.append(self.face(rings[0], cols[0] if cols else col, a))
            fs.append(self.face(rings[-1], cols[-1] if cols else col, a))
        bmesh.ops.recalc_face_normals(self.bm, faces=[f for f in fs if f])

    def slab(self, pts, col, a=1.0, up=(0, 0, 1)):
        """A thin plate with a bevelled edge: pts = (x, y, z, thickness)."""
        u = Vector(up)
        c = sum((Vector(p[:3]) for p in pts), Vector()) / len(pts)
        n = len(pts)
        top = [Vector(p[:3]).lerp(c, .10) + u * p[3] / 2 for p in pts]
        bot = [Vector(p[:3]).lerp(c, .10) - u * p[3] / 2 for p in pts]
        mid = [Vector(p[:3]) for p in pts]
        v = top + mid + bot
        f = [list(range(n)), list(range(2 * n, 3 * n))]
        for i in range(n):
            j = (i + 1) % n
            f += [[i, j, n + j, n + i], [n + i, n + j, 2 * n + j, 2 * n + i]]
        self.solid(v, f, col, a)

    def pair(self, pts, col, a=1.0, up=(0, 0, 1)):
        self.slab(pts, col, a, up)
        self.slab([(-x, y, z, t) for x, y, z, t in pts][::-1], col, a, (-up[0], up[1], up[2]))

    def box(self, x, y, z, w, ln, h, col, a=.75, top=1.0):
        w, ln, h = w / 2, ln / 2, h / 2
        p = [(x + sx * w * (top if sz > 0 else 1), y + sy * ln * (top if sz > 0 else 1), z + sz * h)
             for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
        self.solid(p, [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]], col, a)

    def tube(self, x, z, y0, y1, r0, r1, col, a=.75, n=10, end=None):
        self.loft([(y0, r0, r0, r0, x, z), (y1, r1, r1, r1, x, z)], col, a, n)
        if end:                                       # a glowing disc in the back
            self.loft([(y0 - .02, r0 * .8, r0 * .8, r0 * .8, x, z), (y0 + .05, r0 * .8, r0 * .8, r0 * .8, x, z)], end, 0.0, n)

    def post(self, x, y, z0, z1, r0, r1, col, a=.75, n=8):
        ring = lambda z, r: [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n), z) for i in range(n)]
        p = ring(z0, r0) + ring(z1, r1)
        self.solid(p, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], col, a)

    def turn(self, m):
        self.bm.transform(m)


def merge(p, q):
    me = bpy.data.meshes.new('t')
    q.bm.to_mesh(me)
    was = len(p.bm.faces)
    p.bm.from_mesh(me)
    p.bm.faces.ensure_lookup_table()
    for f in p.bm.faces[was:]:                          # (it moves with whatever is being drawn just now)
        f[p.which] = p.now
    PARTS.pop('_', None)


def bar(p, a, b, r, col, al=.75):
    """A straight rod between two places."""
    a, b = Vector(a), Vector(b)
    q = Part('_')
    n = (b - a).length
    q.loft([(0, r, r, r), (n, r, r, r)], col, al, 8)
    q.turn(Matrix.Translation(a) @ Vector((0, 1, 0)).rotation_difference(b - a).to_matrix().to_4x4())
    merge(p, q)


def canopy(p, secs, frame, ribs=(), hoops=(), roof=None, wide=.07, n=14, sq=2.0, rise=.022):
    """Glass (a loft, see there) with its frame lying right on it, however it curves. ribs: bars from the front to the back, each as an angle in
    degrees round the glass (0 = its right edge, 90 = along the top, 180 = its left edge). hoops: bows across, at these y. roof = (y, colour): from
    there back it is metal. (Straight strips laid over the glass stuck out like a gate.)"""
    secs = [tuple(s) + (0, 0)[:6 - len(s)] if len(s) < 6 else tuple(s) for s in secs]

    def ring(y):                                        # the loft's own corners at this y
        for s, q in zip(secs[:-1], secs[1:]):
            if s[0] >= y >= q[0]:
                k = (s[0] - y) / max(s[0] - q[0], 1e-6)
                _, w, u, d, cx, cz = [a + (b - a) * k for a, b in zip(s, q)]
                break
        out = []
        for i in range(n):
            t = 2 * math.pi * (i + .5) / n
            c, si = math.cos(t), math.sin(t)
            out.append(Vector((cx + math.copysign(abs(c) ** (2 / sq), c) * w, y, cz + math.copysign(abs(si) ** (2 / sq), si) * (u if si > 0 else d))))
        return out, Vector((cx, y, cz))

    def on(y, deg, side=0.0, up=0.0):                   # a place on the glass, so far along its edge and so far above it
        pts, mid = ring(y)
        f = (math.radians(deg) / (2 * math.pi) * n - .5) % n
        i = int(f)
        a, b = pts[i], pts[(i + 1) % n]
        at = a.lerp(b, f - i)
        along = (b - a).normalized()
        out = Vector((along.z, 0, -along.x))
        if out.dot(at - mid) < 0:
            out = -out
        return at + along * side + out * up

    if roof:
        cut = roof[0]
        pts, _ = ring(cut)
        k = next(i for i in range(len(secs) - 1) if secs[i][0] >= cut >= secs[i + 1][0])
        s, q = secs[k], secs[k + 1]
        f = (s[0] - cut) / max(s[0] - q[0], 1e-6)
        mid = tuple(a + (b - a) * f for a, b in zip(s, q))
        p.loft([*secs[:k + 1], mid] if s[0] - cut > .02 else secs[:k + 1], GLASS, .5, n, sq)
        p.loft([mid, *secs[k + 1:]], roof[1], 1.0, n, sq)
    else:
        p.loft(secs, GLASS, .5, n, sq)
    end = roof[0] if roof else secs[-1][0]
    for deg in ribs:
        ys = sorted({secs[0][0] - .02, end, *[s[0] for s in secs if secs[0][0] - .02 > s[0] > end]}, reverse=True)
        for y0, y1 in zip(ys[:-1], ys[1:]):
            q = [on(y, deg, sd, up) for y in (y0, y1) for sd in (-wide / 2, wide / 2) for up in (-.03, rise)]
            p.solid(q, [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [1, 3, 7, 5], [0, 2, 6, 4]], frame, .75)
    for y in hoops:
        turn = [180 * k / 12 for k in range(13)]
        for a0, a1 in zip(turn[:-1], turn[1:]):
            q = [on(min(max(y + dy, secs[-1][0]), secs[0][0]), a, 0, up) for a in (a0, a1) for dy in (-wide / 2, wide / 2) for up in (-.03, rise)]
            p.solid(q, [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [1, 3, 7, 5], [0, 2, 6, 4]], frame, .75)


# ---- what every plane has: stores under the wings, marks, engines, lamps, air brakes, rudders
def pylon(p, x, y, z, fore, aft, wide=.08, col=SLATE):
    """What something hangs on: from (x, y, z), its back, up to whatever of the plane is above it there. Without one it floats under the wing (tools/gaps.py finds such things)."""
    hit = BVHTree.FromBMesh(p.bm).ray_cast(Vector((x, y, z)), Vector((0, 0, 1)), 1.2)
    if hit[0] is None:
        return
    top = hit[0].z + .03
    p.slab([(x, y + fore, z - .03, wide), (x, y - aft, z - .03, wide), (x, y - aft * .9, top, wide * .9), (x, y + fore * .6, top, wide * .9)], col, .75, (1, 0, 0))


def stores(p, spots, col=WHITE, tip=ORANGE):
    for x, y, z in spots:
        for s in (-1, 1):
            pylon(p, s * x, y - .1, z + .13, .55, .60)
            p.loft([(y + 1.5, .03, .03, .03, s * x, z), (y + 1.1, .13, .13, .13, s * x, z), (y - 1.2, .13, .13, .13, s * x, z)],
                   col, .75, 6, cols=[tip, col])


def roundel(p, x, y, z, r, up=1):
    """Haven's mark: an orange disc in a white ring."""
    for rr, c, dz in ((r, WHITE, .035), (r * .62, ORANGE, .06)):
        n = 12
        pts = [(x + rr * math.cos(2 * math.pi * k / n), y + rr * math.sin(2 * math.pi * k / n), z + dz * up) for k in range(n)]
        p.face([p.bm.verts.new(q) for q in (pts if up > 0 else pts[::-1])], c, .75)       # (its front has to point outwards, and a lone face can't be asked)


def nozzle(p, x, z, y0, r, glow=GLOW):
    """An engine's end: petals round a glowing throat."""
    p.tube(x, z, y0 - .1, y0 + 1.5, r * .86, r, STEEL, .75, 14, glow)
    for k in range(14):
        a = 2 * math.pi * k / 14
        c, s = math.cos(a), math.sin(a)
        p.solid([(x + c * r * 1.03 - s * r * .17, y0 + 1.1, z + s * r * 1.03 + c * r * .17), (x + c * r * 1.03 + s * r * .17, y0 + 1.1, z + s * r * 1.03 - c * r * .17),
                 (x + c * r * .90 + s * r * .13, y0 - .28, z + s * r * .90 - c * r * .13), (x + c * r * .90 - s * r * .13, y0 - .28, z + s * r * .90 + c * r * .13)], [[0, 1, 2, 3]], SMOKE, .75)


def lamps(p, x, y, z):
    p.box(x, y, z, .14, .34, .10, (.25, 1.6, .55), 0.0)
    p.box(-x, y, z, .14, .34, .10, (1.9, .22, .18), 0.0)


def lid(p, y0, y1, wide, z0, z1, col, way=-1):
    """The air brake: a plate on the back (way -1) or under the belly (way 1) that opens at its rear end."""
    with p.moving('brake', ((-wide, y0, z0), (wide, y0, z0)), 0, way):
        p.slab([(-wide, y0, z0, .07), (wide, y0, z0, .07), (wide, y1, z1, .06), (-wide, y1, z1, .06)], col, .75)


def fin_rudder(p, pts, col):
    """The rudder of a single fin: it stands in the middle and turns about its first two points."""
    with p.moving('rud', (pts[0][:3], pts[1][:3])):
        p.slab(pts, col, 1.0, (1, 0, 0))


def lamps_one(p, s, x, y, z):
    p.box(s * x, y, z, .14, .34, .10, (.25, 1.6, .55) if s > 0 else (1.9, .22, .18), 0.0)
