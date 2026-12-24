"""Shapes and colours for the models: used by models.py (machines) and buildings.py (what stands on the ground)."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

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
        PARTS[name] = self

    def face(self, vs, col, a=1.0):
        try:
            f = self.bm.faces.new(vs)
        except ValueError:
            return None
        for lp in f.loops:
            lp[self.col] = (*col, a)
        return f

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
    p.bm.from_mesh(me)
    PARTS.pop('_', None)


def bar(p, a, b, r, col, al=.75):
    """A straight rod between two places."""
    a, b = Vector(a), Vector(b)
    q = Part('_')
    n = (b - a).length
    q.loft([(0, r, r, r), (n, r, r, r)], col, al, 8)
    q.turn(Matrix.Translation(a) @ Vector((0, 1, 0)).rotation_difference(b - a).to_matrix().to_4x4())
    merge(p, q)
