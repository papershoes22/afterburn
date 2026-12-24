"""The cockpit, modelled in Blender and rendered straight on at one unit = one pixel, then cut to a pixel palette.

Writes game/art/dash.png (700 x 132), stick.png, throttle.png and arch_427/480/688.png. The holes for the live
instruments are at fixed places that game/hud.gd knows too (see SPOTS there): x from the middle, y from the bottom.
"""
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', 'game', 'art')
MATS = {}


def mat(name, c, rough=.55, emit=0.0):
    if name not in MATS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*[v ** 2.2 for v in c], 1)
        b.inputs['Roughness'].default_value = rough
        if emit:
            b.inputs['Emission Color'].default_value = (*[v ** 2.2 for v in c], 1)
            b.inputs['Emission Strength'].default_value = emit
        MATS[name] = m
    return MATS[name]


COAL = ('coal', (.235, .245, .295))
DARK = ('dark', (.135, .14, .18))
SLATE = ('slate', (.36, .375, .43))
PALE = ('pale', (.66, .68, .73))
ORANGE = ('orange', (.96, .40, .10))
AMBER = ('amber', (.98, .74, .24))
HOLE = ('hole', (.03, .03, .045))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def add(verts, faces, m, bev=0.0, seg=1):
    me = bpy.data.meshes.new('m')
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new('o', me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat(*m))
    if bev:
        b = o.modifiers.new('b', 'BEVEL')
        b.width, b.segments, b.limit_method = bev, seg, 'ANGLE'
    return o


def prism(pts, z0, z1, m, bev=1.2):
    n = len(pts)
    v = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    top, bot = list(range(n, 2 * n)), list(range(n))[::-1]
    sides = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    f = [top, bot] + sides
    if area < 0:
        f = [q[::-1] for q in f]
    return add(v, f, m, bev)


def box(x, y, w, h, z0, z1, m, bev=1.0):
    return prism([(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)], z0, z1, m, bev)


def disc(x, y, r, z0, z1, m, bev=1.0, n=40, a0=0.0):
    return prism([(x + r * math.cos(a0 + 2 * math.pi * i / n), y + r * math.sin(a0 + 2 * math.pi * i / n)) for i in range(n)], z0, z1, m, bev)


def ring(x, y, r0, r1, z0, z1, m, n=48):
    """A bezel: rises from the outer edge, rolls over and falls into the hole."""
    prof = [(r1, z0), (r1, z1 - 1.5), (r1 - 1.5, z1), (r0 + 1.5, z1), (r0, z1 - 2.5), (r0, z0)]
    v = [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n), z) for i in range(n) for r, z in prof]
    k = len(prof)
    f = [[i * k + j, ((i + 1) % n) * k + j, ((i + 1) % n) * k + j + 1, i * k + j + 1] for i in range(n) for j in range(k - 1)]
    return add(v, f, m)


def rivet(x, y, z, m=PALE):
    disc(x, y, 1.0, z, z + 1.2, m, 0, 6)


def frame(x, y, w, h, t, z0, z1, m):
    for dx, dy, ww, hh in ((0, h / 2 + t / 2, w + 2 * t, t), (0, -h / 2 - t / 2, w + 2 * t, t), (-w / 2 - t / 2, 0, t, h), (w / 2 + t / 2, 0, t, h)):
        box(x + dx, y + dy, ww, hh, z0, z1, m, 1.1)


def shoot(path, w, h, x0, y0, trans=True):
    s = bpy.context.scene
    cam = bpy.data.cameras.new('c')
    cam.type = 'ORTHO'
    cam.ortho_scale = max(w, h)
    co = bpy.data.objects.new('c', cam)
    co.location = (x0 + w / 2, y0 + h / 2, 400)
    cam.clip_end = 1000
    s.collection.objects.link(co)
    s.camera = co
    sun = bpy.data.lights.new('s', 'SUN')
    sun.energy, sun.angle = 3.4, .02
    so = bpy.data.objects.new('s', sun)
    so.rotation_euler = (-.62, -.42, 0)               # from the top left
    s.collection.objects.link(so)
    wd = bpy.data.worlds.new('w')
    wd.use_nodes = True
    wd.node_tree.nodes['Background'].inputs[0].default_value = (.62, .72, .95, 1)
    wd.node_tree.nodes['Background'].inputs[1].default_value = .85
    s.world = wd
    s.render.engine = 'CYCLES'
    s.cycles.samples = 160
    s.cycles.use_denoising = False
    s.cycles.pixel_filter_type = 'BOX'
    s.cycles.filter_width = .01
    s.render.film_transparent = trans
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.resolution_percentage = 100
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


def rng(seed):
    return np.random.default_rng(seed)


def dash():
    reset()
    H = 132
    # the shelf behind and the coaming (glare shield) on top: my outline, y from the bottom
    top = [(-352, 98), (-262, 98), (-248, 106), (-104, 106), (-84, 118), (-34, 124), (34, 124), (84, 118), (104, 106), (248, 106), (262, 98), (352, 98)]
    prism([(-352, 0)] + [(352, 0)] + top[::-1], 0, 10, COAL, 1.5)
    low = [(x, y - 13) for x, y in top]
    prism(top + low[::-1], 8, 24, DARK, 3.0)
    for (xa, ya), (xb, yb) in zip(top[:-1], top[1:]):                          # an orange lip along it, broken up
        if xb - xa > 60:
            for k in range(int((xb - xa) // 46)):
                cx = xa + 28 + k * 46
                t = (cx - xa) / (xb - xa)
                box(cx, ya + (yb - ya) * t - 6.4, 20, 1.8, 22, 25, ORANGE, .4)
                for d in (-15, 15):
                    rivet(cx + d, ya + (yb - ya) * t - 6.4, 24, SLATE)
    # middle panel
    prism([(-84, 30), (84, 30), (84, 92), (76, 100), (-76, 100), (-84, 92)], 8, 14, SLATE, 1.6)
    for x in (-79, 79):
        for y in (35, 62, 90):
            rivet(x, y, 14)
    ring(0, 62, 24, 32, 12, 23, PALE)
    disc(0, 62, 24, 10, 11, HOLE, 0)
    for a in range(0, 360, 30):
        rivet(28 * math.cos(math.radians(a)), 62 + 28 * math.sin(math.radians(a)), 23, DARK)
    box(0, 99.5, 66, 9, 12, 19, DARK, 1.0)                                      # five lamps
    for i in range(5):
        box(-26 + 13 * i, 99.5, 10.6, 5.4, 17, 20, HOLE, .3)
    for s in (-1, 1):
        for y in (80, 44):
            ring(s * 58, y, 12, 15.5, 12, 19, PALE)
            disc(s * 58, y, 12, 10, 11, HOLE, 0)
        for i in range(2):
            for j in range(2):
                box(s * 58 - 5 + 10 * i, 60 + 5 * j - .5, 8, 3.8, 13, 17, (ORANGE, SLATE, SLATE, AMBER)[(i + 2 * j + (s > 0)) % 4], .7)
        # the two big screens
        box(s * 139, 63, 102, 72, 8, 13, DARK, 2.0)
        frame(s * 139, 67, 82, 52, 4, 11, 19, SLATE)
        box(s * 139, 67, 82, 52, 9, 10, HOLE, 0)
        for i in range(6):
            box(s * 139 - 32.5 + 13 * i, 33.5, 9, 4, 12, 17, PALE if i % 3 else ORANGE, .8)
        for dx in (-47, 47):
            for y in (31, 95):
                rivet(s * 139 + dx, y, 13)
        # outer wings of the panel
        prism([(s * 194, 28), (s * 250, 28), (s * 250, 90), (s * 194, 98)], 8, 13, COAL, 1.6)
        for i in range(4):
            for j in range(5):
                c = rng(int(90 + s * 7 + i * 5 + j)).integers(0, 9)
                box(s * (203 + 12.5 * i), 38 + 10.5 * j, 9.6, 7.4, 12, 17, ORANGE if c == 0 else (AMBER if c == 1 else (PALE if c < 4 else SLATE)), .9)
        prism([(s * 254, 20), (s * 346, 20), (s * 346, 90), (s * 254, 90)], 8, 13, COAL, 1.6)
        ring(s * 282, 60, 17, 21.5, 12, 20, PALE)
        disc(s * 282, 60, 17, 10, 11, DARK, 0)
        for a in range(-140, 141, 28):
            t = math.radians(90 + a)
            box(282 * s + 13.5 * math.cos(t), 60 + 13.5 * math.sin(t), 1.6, 1.6, 11, 12, PALE, 0)
        for j in range(4):
            box(s * 322, 36 + 13 * j, 32, 8.6, 12, 16, DARK, .8)
            box(s * (322 - 9 + 6 * (j % 3)), 36 + 13 * j, 6, 6.2, 15, 21, ORANGE if j == 1 else PALE, .8)
    # the console under it
    prism([(-352, -4), (352, -4), (352, 22), (240, 25), (-240, 25), (-352, 22)], 12, 30, DARK, 2.4)
    for x in range(-330, 331, 44):
        if abs(x) > 40:
            rivet(x, 21, 30, SLATE)
    for i in range(3):                                                         # left: block of keys
        for j in range(2):
            box(-206 + 13 * i, 6 + 9 * j, 11, 7, 28, 33, (ORANGE, SLATE, AMBER, SLATE, ORANGE, SLATE)[i + 3 * j], .9)
    box(-136, 10, 58, 18, 28, 32, HOLE, 1.0)                                    # the throttle's slot
    for i in range(7):
        box(-160 + 8 * i, 2.8, 1.2, 2.4, 31, 33, PALE, 0)
    for i in range(4):                                                         # right: four toggles
        x = 104 + 14 * i
        disc(x, 9, 4.2, 28, 31, SLATE, .8, 12)
        dy = 6 if i % 2 else -5
        prism([(x - 1.1, 9), (x + 1.1, 9), (x + 1.7, 9 + dy), (x - 1.7, 9 + dy)], 31, 38, PALE, .4)
    disc(172, 11, 8.6, 28, 32, SLATE, 1.0, 24)
    disc(172, 11, 6.2, 31, 38, ORANGE, 2.0, 24)
    for i in range(3):
        for j in range(2):
            box(194 + 13 * i, 6 + 9 * j, 11, 7, 28, 33, (AMBER, SLATE, ORANGE, SLATE, SLATE, AMBER)[i + 3 * j], .9)
    r = rng(4)                                                                 # wear: scratches
    for _ in range(46):
        x, y = r.uniform(-340, 340), r.uniform(26, 96)
        a, ln = r.uniform(-.9, .1), r.uniform(1.5, 4)
        z = 14.2 if abs(x) < 84 else 13.2
        dx, dy = math.cos(a) * ln, math.sin(a) * ln
        if math.hypot(x, y - 62) > 34:
            prism([(x - dx, y - dy - .35), (x + dx, y + dy - .35), (x + dx, y + dy + .35), (x - dx, y - dy + .35)], z, z + .2, DARK, 0)
    shoot(os.path.join(ART, 'dash.png'), 700, H, -350, 0)

    reset()                                                                    # the stick
    prism([(-15, -4), (15, -4), (11, 8), (-11, 8)], 0, 10, DARK, 2.5)
    for i in range(4):
        box(0, 8 + 4.2 * i, 17 - 1.6 * i, 3.6, 4, 14 + i, SLATE if i % 2 else DARK, 1.2)
    prism([(-5, 22), (5, 22), (6.5, 40), (-6.5, 40)], 10, 24, COAL, 2.6)
    prism([(-13, 39), (11, 39), (14, 45), (12, 54), (-10, 55), (-15, 47)], 14, 32, SLATE, 3.0)
    disc(6, 47.5, 4.4, 30, 37, ORANGE, 1.4, 20)
    disc(-6, 48, 3.8, 30, 33, DARK, .8, 16)
    box(-6, 48, 1.6, 5.4, 32, 35, PALE, .3)
    box(-6, 48, 5.4, 1.6, 32, 35, PALE, .3)
    shoot(os.path.join(ART, 'stick.png'), 36, 60, -18, -2)

    reset()                                                                    # the throttle's handle
    prism([(-3, 0), (3, 0), (3, 12), (-3, 12)], 0, 8, PALE, 1.0)
    prism([(-15, 10), (15, 10), (15, 19), (-15, 19)], 4, 20, ORANGE, 3.0)
    box(0, 14.5, 18, 1.6, 19, 21, DARK, 0)
    shoot(os.path.join(ART, 'throttle.png'), 36, 22, -18, -1)


def arch(w, h):
    """The canopy bow: half an ellipse of jointed frame."""
    reset()
    a, b = w / 2 - 3, h - 9
    n = 92
    segs = 13
    for k in range(segs):
        t0, t1 = math.pi * (k + .035) / segs, math.pi * (k + .965) / segs
        o = k in (3, 9)
        pts = [t0 + (t1 - t0) * i / (n // segs) for i in range(n // segs + 1)]
        for r0, r1, z, m in ((0, 12, 12, ORANGE if o else SLATE), (-2.2, 0, 8, DARK), (12, 15, 9, DARK)):
            inner = [((a + r0) * math.cos(t), (b + r0) * math.sin(t)) for t in pts]
            outer = [((a + r1) * math.cos(t), (b + r1) * math.sin(t)) for t in pts]
            prism(inner + outer[::-1], 0, z, m, 1.3)
        for t in (pts[0] + .012, pts[-1] - .012):
            rivet((a + 6) * math.cos(t), (b + 6) * math.sin(t), 12, PALE if not o else DARK)
    q = [math.pi * i / 80 for i in range(81)]
    prism([((a - 1) * math.cos(t), (b - 1) * math.sin(t)) for t in q] + [((a + 14) * math.cos(t), (b + 14) * math.sin(t)) for t in q[::-1]], -2, 4, DARK, 0)
    t = [math.pi * i / 80 for i in range(81)]                                  # everything outside it: the cabin's dark skin
    ins = [((a + 14) * math.cos(q), (b + 14) * math.sin(q)) for q in t]
    prism(ins + [(-w, 0), (-w, h * 2), (w, h * 2), (w, 0)], -6, 0, DARK, 0)
    for s in (-1, 1):                                                          # padded ribs
        for i in range(3):
            q = math.radians(28 + 11 * i)
            x, y = (a + 26 + 5 * i) * math.cos(q), (b + 26 + 5 * i) * math.sin(q)
            disc(s * x, y, 7, -1, 3, COAL, 2.0, 16)
    prism([(-26, h + 8), (26, h + 8), (19, h - 11), (-19, h - 11)], 6, 20, COAL, 2.4)      # the mirror's mount
    box(0, h - 4.5, 24, 5, 18, 23, ORANGE, 1.2)
    for s in (-1, 1):
        rivet(s * 17, h - 5, 20)
    shoot(os.path.join(ART, 'arch_%d.png' % w), w, h, -w // 2, 0)


if __name__ == '__main__':
    dash()
    for w, h in ((428, 176), (480, 178), (690, 190)):
        arch(w, h)
    sys.exit(0)
