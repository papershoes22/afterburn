"""The three lands beyond the islands, each 16,384 m square, for world_gen.py: the desert coast in the east, the frozen north, the jungle
where both meet. Every land is made in metres of its own (0 .. 16,384 east and south of its north-west corner) and ends in the sea on all
four sides, so that they fit together and round the edge of the world.

A land hands back a dict of 2048 x 2048 pictures: h (metres), forest, rock (0 .. 1), odd (0 .. 1: ground of its own kind, which the shader
draws as salt, glacier, lake or lava), flat (where nothing of the wild may stand) and the places the missions need.
"""
from functools import lru_cache

import numpy as np
from scipy import ndimage as nd

W = 16384.0
N = 2048
ZZ, XX = np.mgrid[0:N, 0:N] * 8.0 + 4.0
EDGE = np.minimum(np.minimum(XX, W - XX), np.minimum(ZZ, W - ZZ))      # metres to the end of the land's square


# ---------------------------------------------------------------- tools

def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def perlin(cells, seed, n=N):
    r = np.random.default_rng(seed)
    a = r.uniform(0, 2 * np.pi, (cells, cells))
    gx, gy = np.cos(a), np.sin(a)
    t = np.arange(n) * cells / n
    i = t.astype(int)
    f = t - i
    u = f * f * f * (f * (f * 6 - 15) + 10)
    x0, y0 = np.meshgrid(i, i)
    fx, fy = np.meshgrid(f, f)
    ux, uy = np.meshgrid(u, u)
    x1, y1 = (x0 + 1) % cells, (y0 + 1) % cells

    def d(xi, yi, dx, dy):
        return gx[yi, xi] * dx + gy[yi, xi] * dy
    a = d(x0, y0, fx, fy) * (1 - ux) + d(x1, y0, fx - 1, fy) * ux
    b = d(x0, y1, fx, fy - 1) * (1 - ux) + d(x1, y1, fx - 1, fy - 1) * ux
    return (a * (1 - uy) + b * uy) * 1.5


@lru_cache(maxsize=12)
def fbm(cells, octaves, seed, gain=0.5):
    """Layered noise, about -1 .. 1."""
    out, amp, tot = np.zeros((N, N)), 1.0, 0.0
    for o in range(octaves):
        out += amp * perlin(cells * 2 ** o, seed + o * 17)
        tot += amp
        amp *= gain
    return out / tot


def ridges(cells, octaves, seed, gain=0.5):
    """Sharp crests: 0 .. 1."""
    out, amp, tot, last = np.zeros((N, N)), 1.0, 0.0, 1.0
    for o in range(octaves):
        r = (1 - np.minimum(np.abs(perlin(cells * 2 ** o, seed + o * 31)) * 1.9, 1)) ** 2
        out += amp * r * last
        last = np.clip(r * 1.4, 0, 1)
        tot += amp
        amp *= gain
    return out / tot


def warp(img, dx, dy):
    """dx, dy in metres."""
    return nd.map_coordinates(img, [(ZZ + dy) / 8 - .5, (XX + dx) / 8 - .5], order=1, mode='grid-wrap')


def curve(points, step=24.0, wild=0.0, long=700.0, seed=1):
    """A smooth line through these places, a point every `step` metres; wild: how far it wanders to the sides."""
    p = np.array(points, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        n = max(int(np.hypot(*(q[i + 1] - q[i])) / step), 2)
        t = np.arange(n)[:, None] / n
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.vstack([*out, p[-1:]])
    if wild:
        r = np.random.default_rng(seed)
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
        way = np.gradient(line, axis=0)
        way /= np.hypot(*way.T)[:, None]
        k = sum(np.sin(s / long * 2 * np.pi * f + r.uniform(0, 6.3)) * g for f, g in ((1, 1), (1.9, .45), (3.7, .18)))
        ends = smooth(s, 0, long) * (1 - smooth(s, s[-1] - long, s[-1]))
        line = line + np.c_[-way[:, 1], way[:, 0]] * (k * ends * wild)[:, None]
    return line


def along(line):
    """For every spot: metres to the line, and how far along it the nearest point lies (0 .. 1)."""
    mask = np.ones((N, N), bool)
    where = np.zeros((N, N))
    n = len(line)
    fine = np.vstack([line[:-1] + (line[1:] - line[:-1]) * k / 6 for k in range(6)])
    share = np.concatenate([(np.arange(n - 1) + k / 6) / (n - 1) for k in range(6)])
    i, j = np.clip((fine[:, 1] / 8).astype(int), 0, N - 1), np.clip((fine[:, 0] / 8).astype(int), 0, N - 1)
    mask[i, j] = False
    where[i, j] = share
    d, at = nd.distance_transform_edt(mask, return_indices=True)
    return np.maximum(d * 8.0 - 3.0, 0), nd.uniform_filter(where[at[0], at[1]], 9)


def spot(x, z):
    return np.hypot(XX - x, ZZ - z)


def box(x, z, half_x, half_z):
    """Metres to this rectangle."""
    return np.hypot(np.maximum(np.abs(XX - x) - half_x, 0), np.maximum(np.abs(ZZ - z) - half_z, 0))


def shelf(h, x, z, half_x, half_z, edge, lvl):
    t = smooth(box(x, z, half_x, half_z), 0, edge)
    return h * t + lvl * (1 - t)


def runway(h, x, z, lvl):
    """Level ground for an airfield (its strip runs north and south) and a clear way down to both ends."""
    h = shelf(h, x, z, 180, 530, 300, lvl)
    dz = np.abs(ZZ - z) - 470
    top = lvl + np.where(dz < 3600, np.maximum(dz - 100, 0) * .030, dz * .0612 - 50) - 6 * smooth(dz, 0, 300)
    side = np.abs(XX - x) - (110 + np.maximum(dz, 0) * .05)
    t = smooth(side, 0, 420)
    on = (dz > -40) & (dz < 6200) & (side < 420)
    lim = top + (t + smooth(dz, 5000, 6200) * (1 - t)) * 900
    return np.where(on & (h > 0), np.minimum(h, np.maximum(lim, 5)), h)


def ground(h, x, z, lvl):
    """Room for a runway and a camp, for later: level, but nothing on it, and its edges run out softly."""
    t = smooth(box(x, z, 250, 560) + 45 * fbm(20, 3, 6001), 0, 380)
    return h * t + (lvl + .35 * fbm(40, 2, 6002)) * (1 - t)


def not_too_steep(h, most=5.4):
    """No cliff steeper than this: the ray over the land counts on it (world_gen.cones)."""
    k = np.hypot(*np.mgrid[-4:5, -4:5]) * 8.0 * most
    low = np.minimum(h, 0)
    return np.where(h > 0, nd.grey_erosion(np.maximum(h, 0), structure=-k), low)


def islands(blobs, wx, wz, seed, rough=.62):
    """How much each spot is land, one unit for about 1,700 m, 0 at the waterline. blobs: (x, z, half its size east, south, turned by degrees)."""
    s = np.full((N, N), -9.0)
    x, z = XX + wx, ZZ + wz
    for cx, cz, rx, rz, turned in blobs:
        a = np.radians(turned)
        u, v = (x - cx) * np.cos(a) + (z - cz) * np.sin(a), -(x - cx) * np.sin(a) + (z - cz) * np.cos(a)
        r = np.hypot(u / rx, v / rz)
        s = np.maximum(s, (1 - r) * min(rx, rz) / 1700)
    s += rough * fbm(7, 5, seed) * smooth(s, -1.3, -.2)
    return np.minimum(s, (EDGE - 1500) / 1100 + .4 * fbm(9, 3, seed + 7))


def strait(s, points, half, seed=1):
    """Open water between two islands, deep enough for ships."""
    d, _ = along(curve(points, wild=60, long=1500, seed=seed))
    return np.minimum(s, (d + 60 * fbm(20, 3, seed + 50) - half) / 700)


def coast(s, high=20.0, deep=70.0):
    """Turns "how much this is land" (0 = the waterline) into gentle land and a sea floor."""
    return np.where(s > 0, high * smooth(s, 0, .55) + 3.5 * smooth(s, 0, .035), -deep * smooth(-s, 0, .55))


# ---------------------------------------------------------------- the desert coast

def desert():
    """A river of the past has cut a canyon through a high plateau. Dunes in the west, lone rocks on the plain, oil by the sea."""
    wx, wz = fbm(9, 4, 9101) * 420, fbm(9, 4, 9202) * 420
    s = islands([(9500, 6900, 3850, 4650, 0), (3950, 9500, 1700, 2900, 12), (13250, 12750, 1350, 1500, 0), (13050, 2950, 1150, 1450, 20)], wx, wz, 9303)
    s = strait(s, [(5300, 2300), (5150, 6500), (5900, 9300), (6000, 11400), (5900, 14500)], 330, 41)
    s = strait(s, [(10700, 1700), (11600, 3300), (13400, 5100), (15000, 5600)], 300, 42)
    s = strait(s, [(15000, 9800), (12500, 10900), (11600, 12600), (11300, 14800)], 330, 43)
    h = coast(s, 16.0)
    inland = smooth(s, .10, .60)
    h += inland * (7 * (fbm(14, 4, 9404) + .5))
    # ---- the plateau, in three storeys, worn at its edges
    p = 1.05 - spot(9300, 5700) / 3700 + .30 * fbm(6, 3, 9505) + .10 * fbm(24, 4, 9606) - .06 * ridges(26, 3, 9707)
    p += .5 * smooth(spot(12000, 8600), 1300, 500) - .9 * smooth(spot(7700, 2900), 1300, 700)
    high = 62 * smooth(p, .20, .235) + 74 * smooth(p, .33, .362) + 68 * smooth(p, .52, .548) + 38 * smooth(p, .80, .83)
    high += 9 * smooth(p, .24, .33) + 9 * smooth(p, .37, .52)
    # ---- the canyon: two walls with a ledge between them, side valleys, a dry river bed
    bed = curve([(8000, 11300), (8150, 10100), (8700, 9200), (7900, 8300), (8600, 7300), (9500, 6500), (8900, 5500), (9700, 4500), (10300, 3700)], wild=150, long=1300, seed=5)
    d, at = along(bed)
    d = d + 26 * fbm(60, 3, 9808)
    wide = 92 + 70 * smooth(np.abs(at - .42), .12, .02) + 60 * smooth(at, .90, 1.0) + 130 * smooth(at, .10, 0)
    wall = 78 * smooth(d, wide, wide + 44) + 12 * smooth(d, wide + 44, wide + 120) + 200 * smooth(d, wide + 120, wide + 200)
    for q, w in (([(8700, 9300), (9900, 9500), (10800, 8900)], 46), ([(7900, 8300), (6900, 8100), (6200, 7300)], 50), ([(8900, 5500), (7800, 5100), (6900, 4300)], 52), ([(9500, 6500), (10700, 6700), (11500, 6100)], 44)):
        d2, at2 = along(curve(q, wild=90, long=900, seed=w))
        d2 = d2 + 20 * fbm(60, 3, 9808)
        wall = np.minimum(wall, at2 * 60 + 90 * smooth(d2, w, w + 38) + 200 * smooth(d2, w + 90, w + 165))
    h = np.where(h > 2, np.minimum(h + high * inland, np.maximum(7 + 16 * at, 5) + wall), h)
    plateau = high * inland > 30
    # ---- lone rocks: a tower on a skirt of rubble
    r = np.random.default_rng(77)
    towers = []
    for _ in range(4000):
        x, z = r.uniform(3000, 14000), r.uniform(2500, 13800)
        i, j = int(z / 8), int(x / 8)
        if len(towers) >= 34:
            break
        if s[i, j] < .45 or plateau[max(i - 60, 0):i + 60, max(j - 60, 0):j + 60].any() or min([np.hypot(x - q[0], z - q[1]) for q in towers], default=9e9) < 430:
            continue
        if any(np.hypot(x - q[0], z - q[1]) < q[2] for q in ((4300, 10100, 1900), (10550, 10650, 1100), (8600, 10900, 800), (6950, 10300, 700), (13250, 12600, 1000), (13050, 2900, 900), (7750, 2750, 900))):
            continue
        towers.append((x, z))
        big, tall = r.uniform(34, 120), r.uniform(58, 165)
        k = spot(x, z) + 22 * fbm(90, 2, 9909)
        up = 10 + np.maximum(tall * (1 - smooth(k, big, big + tall * .33)), .30 * tall * (1 - smooth(k, big, big + tall * 1.25)))
        h = np.where(k < big + tall * 1.25, np.maximum(h, up), h)
    # ---- the dunes: long backs that rise with the wind and drop on the other side
    sea_of = smooth(spot(3900, 8300) + 900 * fbm(8, 3, 1111), 2900, 1700) + smooth(spot(12700, 6300) + 900 * fbm(8, 3, 1212), 1900, 900) + smooth(spot(13700, 13700), 900, 500)
    sea_of = np.clip(sea_of, 0, 1) * smooth(s, .25, .55) * (1 - smooth(high * inland, 6, 40)) * smooth(d, 420, 700)
    a = np.radians(24)
    u = (XX * np.cos(a) + ZZ * np.sin(a)) / 215 + 1.15 * fbm(13, 3, 1313) + .25 * fbm(45, 2, 1414)
    f = u - np.floor(u)
    back = np.where(f < .74, smooth(f, 0, .74), 1 - smooth(f, .74, 1.0))
    h += sea_of * back * (17 + 15 * fbm(17, 3, 1515)) + sea_of * 6
    # ---- the salt lake that dried up
    salt = smooth(spot(12950, 2850) * (1 + .25 * fbm(12, 3, 1616)), 930, 800) * smooth(s, .06, .2) * (high * inland < 25)
    h = h * (1 - salt) + 9 * salt
    # ---- what people made
    places = {'dune_field': (4300.0, 10700.0, 14.0), 'refinery': (8850.0, 10950.0, 9.0), 'safran': (10550.0, 10450.0, 11.0), 'derricks': (7050.0, 10250.0, 12.0)}
    x, z, lvl = places['dune_field']
    h = runway(h, x, z, lvl)
    x, z, lvl = places['refinery']
    h = shelf(h, x, z, 250, 240, 200, lvl)
    x, z, lvl = places['safran']
    h = shelf(h, x, z, 470, 400, 240, lvl)
    x, z, lvl = places['derricks']
    h = shelf(h, x, z, 360, 330, 260, lvl)
    free = {'salt pan': (12950.0, 2850.0, 9.0), 'east cape': (13250.0, 12500.0, 13.0), 'north shore': (7750.0, 2850.0, 12.0)}
    for x, z, lvl in free.values():
        h = ground(h, x, z, lvl)
    h = not_too_steep(h)
    slope = np.hypot(*np.gradient(h, 8.0))
    wide = nd.gaussian_filter(slope, 3.0)
    rock = np.clip(smooth(wide, .42, .80) + .9 * smooth(high * inland, 40, 90) * smooth(fbm(40, 3, 1717), -.25, .35), 0, 1) * (h > 3)
    rock = np.maximum(rock, .75 * smooth(at, .02, .06) * (d < 300) * smooth(wide, .30, .55))
    green = smooth(spot(10150, 9650) + 260 * fbm(20, 3, 1818), 430, 260) + smooth(d, wide_of(at), 20) * smooth(fbm(26, 3, 1919), .02, .25) * smooth(at, .03, .10)
    forest = np.clip(green, 0, 1) * .72 * (rock < .3) * (h > 6)
    sizes = {'dune_field': (240, 640), 'refinery': (310, 300), 'safran': (560, 490), 'derricks': (420, 390)}
    flat = flats(places, sizes) | flats(free, dict.fromkeys(free, (260, 600)))
    places['canyon_a'] = at_line(bed, h, .10)
    places['canyon_b'] = at_line(bed, h, .93)
    places['canyon_c'] = at_line(bed, h, .60)
    places['mesa'] = at_line(np.array([(7700.0, 6500.0)] * 2), h, 0)
    return {'h': h, 'free': free, 'forest': forest * ~flat, 'rock': np.where(flat, np.maximum(np.minimum(rock, .32), .32), rock), 'odd': salt, 'places': places,
            'line': {'canyon': bed}}


def wide_of(at):
    return 70 + 40 * smooth(at, .9, 1)


def at_line(line, h, k):
    x, z = line[int(k * (len(line) - 1))]
    return float(x), float(z), float(h[int(z / 8), int(x / 8)])


def cleared(forest, places, sizes):
    """No trees where something stands or shall stand; the wood's edge stays ragged."""
    for k, (hx, hz) in sizes.items():
        forest = forest * smooth(box(*places[k][:2], hx - 40, hz - 40) + 150 * fbm(34, 3, 6103), 30, 150)
    return forest


def flats(places, sizes):
    on = np.zeros((N, N), bool)
    for k, (hx, hz) in sizes.items():
        x, z = places[k][:2]
        on |= (np.abs(XX - x) < hx) & (np.abs(ZZ - z) < hz)
    return on


# ---------------------------------------------------------------- the frozen north

def north():
    """Mountains under snow, split by fjords; an ice cap whose glaciers reach the water; a white plain in the east."""
    wx, wz = fbm(8, 4, 2101) * 480, fbm(8, 4, 2202) * 480
    s = islands([(6300, 7000, 4350, 4700, 0), (12700, 10300, 1950, 2900, 0), (12700, 3500, 1650, 1500, 0), (3300, 13600, 1450, 1100, 0)], wx, wz, 2303)
    s = strait(s, [(10600, 1600), (10650, 5200), (10950, 8300), (10800, 11200), (11000, 14800)], 360, 51)
    s = strait(s, [(15000, 6300), (12700, 6300), (10700, 5700)], 330, 52)
    s = strait(s, [(1400, 11700), (3900, 11900), (6200, 13300), (7400, 14900)], 330, 53)
    h = coast(s, 17.0)
    inland = smooth(s, .06, .75)
    plain = np.clip(smooth(XX + 500 * fbm(7, 3, 2404), 10500, 10900) + smooth(ZZ + 500 * fbm(7, 3, 2404), 11900, 12300) + smooth(spot(9450, 10300), 1200, 750), 0, 1)
    peak = smooth(warp(fbm(6, 3, 2505), wx, wz) + 1.35 - spot(6500, 6700) / 4300, .1, 1.0) * (1 - .97 * plain)
    r = ridges(13, 5, 2606, .52)
    h += inland * peak * (105 + 560 * r)
    h += inland * (1 - peak) * (9 * (fbm(18, 4, 2707) + .6)) + inland * plain * 6
    # ---- the ice cap and its glaciers: smooth, slow slopes
    cap = smooth(spot(5600, 4700) + 500 * fbm(9, 3, 2808), 1700, 900)
    h = h * (1 - cap) + np.maximum(h * .35, 355 + 60 * fbm(5, 2, 2909)) * cap
    ice = cap.copy()
    for q, w, top in (([(5800, 5300), (6500, 6500), (7200, 7300), (7600, 8200), (7800, 8800)], 215, 350), ([(4800, 5000), (3900, 5900), (3300, 7000), (2700, 7900)], 190, 340),
                      ([(5900, 4100), (7200, 3700), (8500, 3500), (9900, 3300)], 200, 350)):
        d, at = along(curve(q, wild=70, long=1500, seed=w))
        d = d + 20 * fbm(30, 3, 3010)
        level = top * (1 - at) ** 1.15 + 16 + 5 * fbm(30, 2, 3111)
        trough = level + np.maximum(d - w, 0) * 1.25 + 26 * smooth(d, w, w + 60)
        dug = np.where(h > level - 60, np.minimum(np.maximum(h, level * (d < w + 60)), trough), np.maximum(h, level * (d < w)))
        h = np.where((h > 0) | (d < w), dug, h)
        ice = np.maximum(ice, 1 - smooth(d, w * .82, w))
    # ---- the fjords
    fjord = curve([(8500, 14400), (8600, 12700), (8050, 11500), (8500, 10400), (8150, 9500), (7850, 8900)], wild=130, long=2300, seed=9)
    d, at = along(fjord)
    d = d + 34 * fbm(28, 4, 3212)
    wide = 520 - 210 * at + 60 * smooth(at, .93, 1.0)
    out = smooth(at, .0, .2)
    h = np.minimum(h, np.where(d < wide, -52 * smooth(d, wide, wide - 130) * 1.0, (d - wide) * (1.15 + .5 * out) + 1.5))
    ice *= d > wide - 10
    walls = smooth(d, wide + 620, wide + 160) * smooth(d, wide - 30, wide + 120) * smooth(at, .18, .38)      # it runs between high walls
    h = np.where((d >= wide) & (h > 0), np.maximum(h, np.minimum((d - wide) * 1.35 + 1.5, walls * (170 + 250 * r + 60 * fbm(20, 3, 3313)))), h)
    d2, at2 = along(curve([(11000, 6400), (9800, 6300), (8900, 5700), (8100, 5900)], wild=120, long=2000, seed=11))
    d2 = d2 + 30 * fbm(28, 4, 3414)
    h = np.minimum(h, np.where(d2 < 250 - 120 * at2, -45 * smooth(d2, 250 - 120 * at2, 60), (d2 - (250 - 120 * at2)) * 1.3 + 1.5))
    ice *= d2 > 250 - 120 * at2
    # ---- what people made
    places = {'ice_field': (12350.0, 11300.0, 20.0), 'pens': (8020.0, 10080.0, 7.0), 'silos': (13250.0, 9250.0, 24.0), 'koldvik': (9500.0, 10380.0, 9.0), 'domes': (12350.0, 8700.0, 58.0)}
    x, z, lvl = places['ice_field']
    h = runway(h, x, z, lvl)
    i, j = np.unravel_index(np.argmin(np.where((at > .74) & (at < .77), d, 1e9)), d.shape)
    places['pens'] = (float(XX[i, j]) - 290.0, float(ZZ[i, j]), 7.0)              # at the foot of the west wall; the water begins 32 m east of it
    x, z, lvl = places['pens']
    h = shelf(h, x - 100, z, 130, 240, 120, lvl)                               # a quay blown out of the west wall, deep water beside it
    dx, dz = XX - x, np.abs(ZZ - z)
    k = 1 - smooth(np.hypot(np.maximum(dx - 260, 0), np.maximum(dz - 330, 0)), 0, 160)
    h = np.where(dx >= 32, h * (1 - k) + np.minimum(h, -26) * k, h)
    x, z, lvl = places['silos']
    h = shelf(h, x, z, 300, 260, 240, lvl)
    x, z, lvl = places['koldvik']
    h = shelf(h, x, z, 400, 330, 220, lvl)
    x, z, lvl = places['domes']
    h = shelf(h, x, z, 170, 170, 330, lvl)
    free = {'north cape': (12700.0, 3450.0, 16.0), 'seal island': (3300.0, 13550.0, 12.0), 'west shore': (3500.0, 10150.0, 14.0)}
    for x, z, lvl in free.values():
        h = ground(h, x, z, lvl)
        ice *= smooth(box(x, z, 250, 560), 0, 380)
    lake = np.maximum(smooth(spot(13500, 11100) * (1 + .3 * fbm(14, 3, 3515)), 420, 340), smooth(spot(5600, 10300) * (1 + .3 * fbm(14, 3, 3616)), 430, 350)) * smooth(s, .3, .5) * smooth(fbm(9, 1, 1) * 0 + h, 90, 60)
    h = h * (1 - lake) + 15 * lake
    h = not_too_steep(np.where(h > 500, 500 + (h - 500) * .55, h))
    slope = np.hypot(*np.gradient(h, 8.0))
    wide = nd.gaussian_filter(slope, 3.0)
    odd = np.clip(np.maximum(ice * (h > 2), lake), 0, 1)
    rock = np.clip(smooth(wide + .12 * fbm(50, 3, 3717), .62, .95), 0, 1) * (h > 3) * (1 - .8 * odd)
    forest = np.clip(fbm(20, 4, 3818, .55) * 1.9 + .38, 0, 1) * smooth(h, 6, 14) * (1 - smooth(h + 40 * fbm(30, 2, 3919), 120, 175)) * (1 - smooth(wide, .55, .85)) * (1 - odd)
    sizes = {'ice_field': (240, 640), 'silos': (360, 320), 'koldvik': (480, 410), 'domes': (230, 230)}
    flat = flats(places, sizes) | ((np.abs(XX - places['pens'][0] + 100) < 200) & (np.abs(ZZ - places['pens'][1]) < 300)) | flats(free, dict.fromkeys(free, (260, 600)))
    forest = cleared(cleared(forest, places, sizes), free, dict.fromkeys(free, (260, 600)))
    odd = odd * ~flat
    return {'h': h, 'forest': forest, 'rock': np.where(flat, .32, np.maximum(rock, .34 * (odd > .3))), 'odd': odd, 'free': free, 'places': places, 'line': {'fjord': fjord}}


# ---------------------------------------------------------------- the jungle

LAKE = 92.0                                             # metres above the sea: the water behind the dam


def jungle():
    """A volcano over a green land. A river comes out of the hills, stands behind a dam, and runs past a city of furnaces to the sea."""
    wx, wz = fbm(9, 4, 4101) * 450, fbm(9, 4, 4202) * 450
    s = islands([(6000, 7300, 3500, 4950, 0), (12100, 5000, 2250, 2700, 0), (11650, 11750, 2050, 2000, 0), (3050, 13500, 1250, 1300, 0)], wx, wz, 4303)
    s = strait(s, [(9400, 1500), (9700, 5000), (9350, 8300), (9200, 11000), (9000, 14900)], 330, 61)
    s = strait(s, [(15000, 8300), (12300, 8600), (9500, 8800)], 350, 62)
    s = strait(s, [(1400, 11200), (3300, 11600), (4700, 13000), (5000, 15000)], 340, 63)
    h = coast(s, 19.0)
    inland = smooth(s, .08, .6)
    hills = smooth(fbm(7, 4, 4404) + 1.15 - spot(6200, 5200) / 4300, .15, .85) * smooth(XX, 9600, 9000)
    r = ridges(17, 4, 4505)
    h += inland * hills * (40 + 230 * r) + inland * 9 * (fbm(22, 4, 4606) + .5)
    # ---- the volcano
    vx, vz = 12200.0, 4500.0
    d = spot(vx, vz)
    turn = np.arctan2(ZZ - vz, XX - vx)
    gully = np.abs(np.sin(turn * 9 + 2.2 * fbm(9, 3, 4707) * 3)) * smooth(d, 260, 900) * (1 - smooth(d, 1900, 3000))
    cone = 640 * np.exp(-np.maximum(d - 200, 0) / 1010) - 30 * gully * np.exp(-d / 1900) - 26
    cone = np.where(d < 205, np.minimum(cone, 505 + 95 * smooth(d, 120, 205)), cone)
    h = np.where((s > -.2) & (cone > 1), np.maximum(h, np.minimum(cone, 602) * smooth(s, -.2, .3)), h)
    lava = 1 - smooth(d, 128, 150)
    for q in ([(12320, 4660), (12900, 5200), (13500, 5250), (14300, 5600)], [(12100, 4330), (11700, 3600), (11900, 2900), (11700, 2100)]):
        d1, at1 = along(curve(q, wild=60, long=700, seed=int(q[1][0])))
        w = 26 + 34 * at1 + 14 * fbm(60, 2, 4808)
        lava = np.maximum(lava, (1 - smooth(d1, w, w + 14)) * (h > 1))
        h = np.where(h > 3, h + 5 * (1 - smooth(d1, w, w + 30)), h)
    # ---- the valley, the lake, the river
    up = curve([(6850, 7600), (6400, 6750), (6650, 5900), (6000, 5000), (6300, 4100)], wild=110, long=1500, seed=21)
    down = curve([(6850, 7600), (7150, 8300), (6650, 8900), (6900, 9500), (6400, 10100), (6250, 10700), (6250, 11600), (6250, 13400)], wild=100, long=1500, seed=22)
    du, au = along(up)
    dd, ad = along(down)
    du = du + 46 * fbm(26, 4, 4909)
    dd = dd + 20 * fbm(40, 3, 5010)
    lake_w = 150 + 330 * smooth(au, .05, .30) * (1 - .55 * smooth(au, .55, 1.0))
    side = smooth(au, .0, .02)
    h = np.where(du < 1500, np.maximum(h, LAKE + 7 + np.minimum((du - lake_w) * .55, 95) * (.6 + .8 * r)) * (1 - smooth(du, 1100, 1500)) + h * smooth(du, 1100, 1500), h)
    lake = (1 - smooth(du, lake_w - 10, lake_w + 6)) * side
    # below the dam: a gorge that opens on to the plain
    gorge = 1 - smooth(ad, .10, .42)
    floor = 9 + 5 * gorge
    half = 46 + 60 * smooth(ad, .02, .10) + 420 * smooth(ad, .24, .60)
    rise = floor + np.maximum(dd - half, 0) * (1.35 * gorge + .30 * (1 - gorge) + .10)
    walls = gorge * np.minimum((dd - half) * 1.3, 165) * (1 - smooth(dd, 560, 1000))
    h = np.where((dd < 1500) & (s > 0), np.minimum(np.maximum(h, walls), rise), h)
    h = np.where(lake > .5, LAKE, h)
    river = 1 - smooth(dd, 17 + 16 * ad, 27 + 16 * ad)
    river *= smooth(ad, .012, .03)
    h = h * (1 - river) + np.minimum(h, -7) * river
    # ---- towers of limestone, on the plain and out in the bay
    q = np.random.default_rng(91)
    towers = []
    for _ in range(9000):
        if len(towers) >= 120:
            break
        x, z = q.uniform(2400, 14000), q.uniform(8300, 14400)
        if spot_of(s, x, z) < -.85 or min([np.hypot(x - t[0], z - t[1]) for t in towers], default=9e9) < 150 or fbm_at(5111, x, z) < .10:
            continue
        if any(np.hypot(x - k[0], z - k[1]) < k[2] for k in ((6350, 10900, 1000), (11300, 11600, 1000), (11300, 13500, 420), (11300, 9900, 420), (11300, 9000, 420), (11300, 14300, 420), (3050, 13300, 900), (8300, 9700, 800))) or dd[int(z / 8), int(x / 8)] < 330:
            continue
        towers.append((x, z))
        big, tall = q.uniform(26, 78), q.uniform(45, 150)
        i, j = int(z / 8), int(x / 8)
        k = 30
        i0, i1, j0, j1 = max(i - k, 0), min(i + k, N), max(j - k, 0), min(j + k, N)
        m = np.hypot(XX[i0:i1, j0:j1] - x, (ZZ[i0:i1, j0:j1] - z) * q.uniform(.7, 1.3)) + 10 * NOISE_FINE()[i0:i1, j0:j1]
        h[i0:i1, j0:j1] = np.maximum(h[i0:i1, j0:j1], np.where(m < big + tall * .34, tall * (1 - smooth(m, big * .55, big + tall * .34)), -99))
    # ---- what people made
    places = {'green_field': (11300.0, 11750.0, 15.0), 'mokara': (6350.0, 10900.0, 9.0), 'volcano': (vx, vz, 505.0)}
    x, z, lvl = places['green_field']
    h = runway(h, x, z, lvl)
    x, z, lvl = places['mokara']
    h = shelf(h, x, z, 520, 430, 240, lvl)
    keep_k = 1 - smooth(np.abs(XX - 6250), 30, 42)
    h = np.where((ZZ > z - 560) & (ZZ < z + 700), h * (1 - keep_k) + np.minimum(h, -8) * keep_k, h)
    free = {'black shore': (12250.0, 6950.0, 14.0), 'south island': (3050.0, 13350.0, 11.0), 'long beach': (8300.0, 9750.0, 12.0)}
    for x, z, lvl in free.values():
        h = ground(h, x, z, lvl)
    h = not_too_steep(h)
    # the dam closes the gorge: its middle and the way it looks (down the valley)
    way = down[6] - down[0]
    dam = down[0]
    places['dam'] = (float(dam[0]), float(dam[1]), 9.0, float(np.arctan2(way[0], way[1])))
    way = way / np.hypot(*way)                                                  # the water stands right against the arch (towns.py: dam_wall)
    ahead, aside = (XX - dam[0]) * way[0] + (ZZ - dam[1]) * way[1], np.abs((XX - dam[0]) * way[1] - (ZZ - dam[1]) * way[0])
    face = -13 + 190 - np.sqrt(np.maximum(190.0 ** 2 - aside ** 2, 0))
    held = (aside < 124) & (ahead < face + 9) & (ahead > -240) & (h < LAKE + 6)
    h = np.where(held, LAKE, h)
    lake = np.maximum(lake, held)
    slope = np.hypot(*np.gradient(h, 8.0))
    wide = nd.gaussian_filter(slope, 3.0)
    odd = np.clip(np.maximum(lava, lake), 0, 1)
    ash = smooth(np.minimum(cone, 602) + 60 * fbm(30, 3, 5212), 250, 330) * (d < 2400)
    rock = np.clip(np.maximum(smooth(wide, .95, 1.5) * smooth(h, 8, 30), ash), 0, 1) * (1 - lake)
    forest = np.clip(fbm(16, 4, 5313, .55) * 1.6 + .86, 0, 1) * smooth(h, 4, 9) * (1 - smooth(wide, 1.15, 1.7)) * (1 - ash) * (1 - smooth(odd, .05, .3))
    forest *= smooth(dd, 34 + 20 * ad, 60 + 20 * ad)
    sizes = {'green_field': (240, 640), 'mokara': (610, 520)}
    flat = flats(places, sizes) | flats(free, dict.fromkeys(free, (260, 600)))
    forest = cleared(cleared(forest, {**places, 'edge': (11300, 11700)}, {**sizes, 'edge': (470, 700)}), free, dict.fromkeys(free, (260, 600)))
    return {'h': h, 'forest': forest, 'rock': np.where(flat, .32, np.maximum(rock, .34 * (odd > .2))), 'odd': odd * ~flat, 'free': free, 'places': places, 'line': {'valley': down, 'lake': up}}


_noise = {}


def NOISE_FINE():
    if 'fine' not in _noise:
        _noise['fine'] = fbm(110, 2, 5414)
    return _noise['fine']


def fbm_at(seed, x, z):
    if seed not in _noise:
        _noise[seed] = fbm(9, 3, seed) + .12
    return _noise[seed][int(z / 8), int(x / 8)]


def spot_of(a, x, z):
    return a[int(z / 8), int(x / 8)]
