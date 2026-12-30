"""The voices on the radio, modelled in Blender and shot at 26 x 26 pixels: game/art/face_*.png. -- NAME ... makes only these."""
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cockpit as c  # noqa: E402  (mat, shoot, prism)

SKIN = {'haven': ('sk1', (.80, .55, .40)), 'bishop': ('sk2', (.47, .30, .21)), 'sable': ('sk3', (.92, .76, .66)), 'ferry': ('sk4', (.86, .62, .46)), 'hammer': ('sk5', (.70, .47, .34)),
        'marlow': ('sk6', (.90, .70, .58)), 'chief': ('sk7', (.74, .50, .38)), 'limpet': ('sk8', (.62, .42, .30))}


def ball(x, y, z, rx, ry, rz, m, cut=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=1, location=(x, y, z))
    o = bpy.context.object
    o.scale = (rx, ry, rz)
    o.data.materials.append(c.mat(*m))
    bpy.ops.object.shade_smooth()
    return o


def face(who, sk):
    dark = ('ink', (.06, .05, .08))
    ball(0, 11.6, 0, 6.6, 8.2, 7, sk)
    ball(0, 8.2, 1.2, 5.2, 5.0, 5.6, sk)                                       # jaw
    c.prism([(-3, -2), (3, -2), (3, 6), (-3, 6)], -4, 2, sk, 1)                # neck
    for s in (-1, 1):
        c.box(s * 2.6, 12.1, 2.1, 1.7, 6.0, 7.6, ('white', (.95, .95, .95)), 0)
        c.box(s * 2.4, 12.1, 1.1, 1.7, 7.2, 7.9, dark, 0)
    ball(0, 10.4, 6.8, .9, 1.4, 1.0, sk)


def bust(col, trim):
    c.prism([(-13, -2), (13, -2), (11, 2.6), (5, 5), (-5, 5), (-11, 2.6)], -6, 1, col, 1.6)
    c.prism([(-3.6, 5), (0, .6), (3.6, 5), (2, 5.6), (0, 3), (-2, 5.6)], 1, 2.6, trim, .3)


def back(top):
    c.prism([(-13, -1), (13, -1), (13, 25), (-13, 25)], -20, -19, top, 0)


def haven():
    c.reset()
    back(('bg1', (.20, .17, .12)))
    hair = ('hair1', (.20, .10, .07))
    ball(0, 13.6, -2.2, 8.2, 8.6, 7.6, hair)
    for s in (-1, 1):
        ball(s * 6.6, 8.6, -1.5, 2.6, 6.4, 4, hair)
    face('haven', SKIN['haven'])
    c.prism([(-6.4, 15.0), (6.4, 15.0), (5.2, 19.4), (0, 20.8), (-5.2, 19.4)], 2.5, 6.6, hair, 1.4)
    for s in (-1, 1):
        c.box(s * 2.6, 14.3, 2.7, .8, 6.8, 7.6, hair, 0)
    c.box(0, 7.0, 3.0, 1.0, 6.4, 7.4, ('lips', (.72, .24, .24)), 0)
    c.ring(7.0, 11.4, 1.0, 2.7, 2, 6, ('amber', (.98, .74, .24)), 14)           # headset
    c.prism([(6.4, 9.6), (7.4, 9.6), (4.2, 5.8), (3.2, 6.2)], 6.5, 8, c.DARK, 0)
    c.box(3.4, 6.0, 2.0, 1.6, 7, 9, c.DARK, .3)
    bust(('coat1', (.24, .28, .40)), ('amber', (.98, .74, .24)))


def bishop():
    c.reset()
    back(('bg2', (.10, .17, .26)))
    face('bishop', SKIN['bishop'])
    grey = ('grey', (.62, .62, .64))
    c.box(0, 7.6, 5.6, 1.4, 6.0, 7.2, grey, .3)                                # moustache
    c.box(0, 6.0, 2.6, .8, 6.0, 7.0, ('ink2', (.20, .08, .07)), 0)
    c.prism([(-4.4, 4.8), (4.4, 4.8), (5.8, 8.0), (4.8, 8.2), (3.4, 5.6), (-3.4, 5.6), (-4.8, 8.2), (-5.8, 8.0)], 3, 5.8, grey, .4)
    hel = ('helm2', (.26, .46, .74))
    ball(0, 14.8, -1.4, 9.0, 8.0, 8.6, hel)
    for s in (-1, 1):
        ball(s * 7.4, 10.2, -.6, 2.5, 5.0, 5.0, hel)
    c.prism([(-7.0, 14.4), (7.0, 14.4), (7.6, 17.4), (5, 19.6), (-5, 19.6), (-7.6, 17.4)], 5.6, 8.6, c.DARK, .8)     # visor, up
    c.prism([(-6.0, 17.6), (-1.0, 18.8), (-1.6, 19.2), (-5.4, 18.4)], 8.6, 9.0, ('shine', (.70, .85, .98)), 0)
    c.box(0, 21.4, 2.4, 3.0, 5.4, 8.0, ('white', (.95, .95, .95)), .3)
    bust(('coat2', (.20, .28, .24)), c.ORANGE)


def sable():
    c.reset()
    back(('bg3', (.13, .07, .20)))
    face('sable', SKIN['sable'])
    hel = ('helm3', (.12, .11, .16))
    ball(0, 14.4, -1.2, 9.2, 8.4, 8.8, hel)
    for s in (-1, 1):
        ball(s * 7.4, 9.8, -.4, 2.7, 5.6, 5.4, hel)
        c.prism([(s * 1.0, 20.4), (s * 2.6, 22.6), (s * 7.2, 18.0), (s * 6.4, 16.6)], 6.2, 8.8, ('vio', (.60, .26, .92)), .4)
    c.prism([(-7.2, 10.2), (0, 8.8), (7.2, 10.2), (7.4, 14.6), (5.6, 16.0), (-5.6, 16.0), (-7.4, 14.6)], 6.8, 9.2, ('vis3', (.40, .14, .62)), .9)
    c.prism([(-5.6, 13.8), (-2.0, 14.8), (-3.0, 11.6), (-5.4, 11.4)], 9.2, 9.6, ('shine3', (.86, .66, 1.0)), 0)
    c.box(0, 6.6, 3.0, .8, 6.4, 7.4, ('lips3', (.55, .16, .24)), 0)
    bust(hel, ('vio', (.60, .26, .92)))


def ferry():
    c.reset()
    back(('bg4', (.14, .24, .22)))
    face('ferry', SKIN['ferry'])
    hair = ('hair4', (.55, .32, .14))
    for s in (-1, 1):
        ball(s * 6.2, 11.8, -1.0, 1.6, 4.0, 4, hair)
        c.box(s * 2.6, 14.2, 2.8, .8, 6.8, 7.6, hair, 0)
    c.box(0, 6.8, 3.4, 1.2, 6.2, 7.2, ('ink3', (.42, .14, .12)), 0)
    cap = ('cap', (.93, .94, .96))
    c.prism([(-9.4, 18.2), (9.4, 18.2), (8.0, 22.2), (0, 23.6), (-8.0, 22.2)], -4, 7.4, cap, 1.8)
    c.prism([(-7.0, 15.6), (7.0, 15.6), (7.4, 18.4), (-7.4, 18.4)], -3, 7.6, ('navy', (.13, .20, .36)), .5)
    c.prism([(-6.6, 14.8), (0, 13.8), (6.6, 14.8), (6.8, 16.2), (-6.8, 16.2)], 6.4, 9.6, c.DARK, .5)
    c.box(0, 17.6, 2.4, 2.4, 7.4, 8.6, ('amber', (.98, .74, .24)), .4)
    bust(('navy', (.13, .20, .36)), ('white', (.95, .95, .95)))


def hammer():
    """The gunship's fire control officer: headset, no helmet, a red lamp behind him."""
    c.reset()
    back(('bg5', (.26, .09, .07)))
    face('hammer', SKIN['hammer'])
    hair = ('hair5', (.07, .06, .06))
    ball(0, 15.2, -1.6, 7.6, 6.6, 7.2, hair)
    c.prism([(-6.0, 16.4), (6.0, 16.4), (5.4, 19.0), (0, 20.2), (-5.4, 19.0)], 2.0, 6.0, hair, 1.0)
    for s in (-1, 1):
        c.box(s * 2.6, 14.4, 2.9, 1.0, 6.8, 7.7, hair, 0)
        ball(s * 7.0, 11.4, 0, 2.2, 3.6, 3.4, ('cup', (.30, .33, .30)))
        c.box(s * 7.6, 11.4, 1.4, 1.4, 1.2, 3.2, c.ORANGE, 0)
    c.ring(0, 12.4, 8.0, 9.2, -1.2, 1.0, ('band', (.18, .20, .19)), 24)
    c.prism([(6.6, 9.8), (7.6, 9.6), (3.4, 5.4), (2.4, 5.9)], 6.5, 8, c.DARK, 0)
    c.box(2.6, 5.9, 2.2, 1.6, 7, 9, c.DARK, .3)
    c.box(0, 6.6, 3.2, .9, 6.1, 7.1, ('lips5', (.40, .17, .14)), 0)
    ball(0, 6.2, 3.4, 3.8, 2.4, 3.2, ('stubble', (.44, .30, .24)))
    bust(('coat5', (.30, .33, .25)), ('strap', (.70, .62, .40)))


def marlow():
    """She ran the museum: grey hair pinned up, round glasses, a brass-buttoned coat out of one of her own glass cases."""
    c.reset()
    back(('bg6', (.12, .19, .30)))
    grey = ('hair6', (.74, .74, .78))
    ball(0, 14.6, -1.8, 8.0, 7.6, 7.4, grey)
    ball(0, 22.0, -2.2, 3.6, 3.0, 3.6, grey)
    face('marlow', SKIN['marlow'])
    c.prism([(-6.2, 15.2), (-1.0, 17.8), (1.0, 17.8), (6.2, 15.2), (5.0, 19.8), (0, 21.0), (-5.0, 19.8)], 2.5, 6.4, grey, 1.2)
    for s in (-1, 1):
        c.ring(s * 2.7, 12.0, 2.15, 2.6, 7.6, 8.2, ('rim', (.34, .24, .20)), 20)
        c.box(s * 5.9, 12.4, 1.4, .4, 4.0, 7.8, ('rim', (.34, .24, .20)), 0)
        c.box(s * 2.6, 15.0, 2.4, .7, 6.8, 7.6, ('brow6', (.52, .52, .56)), 0)
    c.box(0, 12.2, 1.0, .5, 7.8, 8.2, ('rim', (.34, .24, .20)), 0)
    c.box(0, 6.9, 3.2, .9, 6.3, 7.3, ('lips6', (.66, .28, .28)), 0)
    bust(('navy6', (.10, .16, .30)), ('brass', (.86, .66, .26)))
    for s in (-1, 1):
        c.box(s * 6.0, -.6, 1.6, 1.6, .6, 1.8, ('brass', (.86, .66, .26)), 0)


def chief():
    """The engine room: a cap that was white once, ginger beard, soot, and the furnace behind him."""
    c.reset()
    back(('bg7', (.34, .15, .06)))
    face('chief', SKIN['chief'])
    red = ('beard', (.62, .28, .10))
    ball(0, 7.0, 1.6, 5.9, 4.6, 5.6, red)
    c.box(0, 8.6, 6.4, 1.6, 5.4, 7.4, red, .3)
    c.box(0, 7.0, 2.6, .8, 6.4, 7.5, ('ink7', (.22, .08, .06)), 0)
    for s in (-1, 1):
        ball(s * 6.2, 11.0, -.6, 1.8, 4.4, 3.8, red)
        c.box(s * 2.6, 14.4, 2.9, 1.1, 6.8, 7.7, red, 0)
    cap = ('cap7', (.80, .78, .72))
    c.prism([(-8.2, 16.4), (8.2, 16.4), (8.6, 20.0), (4.0, 22.0), (-5.0, 21.4), (-8.6, 19.0)], -4, 6.8, cap, 1.6)
    c.prism([(-6.6, 14.8), (0, 14.0), (6.6, 14.8), (6.8, 16.6), (-6.8, 16.6)], 6.0, 9.4, c.DARK, .5)
    c.box(3.4, 9.8, 1.8, 1.0, 7.2, 7.9, ('soot', (.30, .20, .17)), 0)
    bust(('coat7', (.26, .30, .36)), ('rag', (.72, .20, .14)))


def limpet():
    """The boat at the bottom: a scientist in an orange wool hat, curls everywhere, a lamp behind them, and hardly any battery left."""
    c.reset()
    back(('bg8', (.05, .16, .22)))
    c.ring(4.6, 18.0, 5.2, 6.8, -6.6, -5.4, ('port', (.62, .50, .22)), 24)
    curls = ('hair8', (.13, .08, .06))
    for x, y, r in ((-6.6, 12.0, 3.0), (6.6, 12.0, 3.0), (-7.0, 8.0, 2.8), (7.0, 8.0, 2.8), (-6.0, 15.0, 2.8), (6.0, 15.0, 2.8), (-6.2, 4.6, 2.3), (6.2, 4.6, 2.3)):
        ball(x, y, -1.2, r, r, r, curls)
    face('limpet', SKIN['limpet'])
    for s in (-1, 1):
        c.box(s * 2.6, 14.4, 2.5, .8, 6.8, 7.6, curls, 0)
    wool = ('wool', (.95, .42, .12))
    ball(0, 16.8, -.8, 7.9, 6.0, 7.4, wool)
    c.prism([(-7.8, 15.0), (7.8, 15.0), (8.0, 18.0), (-8.0, 18.0)], -4, 7.4, ('wool2', (.78, .30, .08)), .9)
    ball(0, 23.6, -.8, 1.9, 1.7, 1.9, ('bob', (.95, .92, .84)))
    c.box(0, 6.8, 3.4, 1.0, 6.2, 7.3, ('lips8', (.44, .16, .16)), 0)
    bust(('coat8', (.94, .74, .14)), ('white', (.95, .95, .95)))


want = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
for f in (haven, bishop, sable, ferry, hammer, marlow, chief, limpet):
    if want and f.__name__ not in want:
        continue
    f()
    c.shoot(os.path.join(c.ART, 'face_%s.png' % f.__name__), 26, 26, -13, -1)
sys.exit(0)
