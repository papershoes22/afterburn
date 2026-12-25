#!/usr/bin/env python3
"""Builds the world: one 16,384 m square of sea and islands that repeats without a seam, and its clouds.

Writes game/data/world.bin.gz   2048 x 2048 half floats x 4: height (m), forest, rock, distance to the coast (m)
       game/data/clouds.pix     4096 x 4096: R = how tall the cloud is here, G = how far the nearest cloud is
       game/data/shade_DAY.pix  1024 x 1024: up to what height (2 m steps) each spot lies in the shadow of the mountains
       game/data/sites.json     the airfield, the enemy's bases, places on land and at sea for the sorties
"""
import gzip
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'data')
W = 16384.0
N = 2048
C = 4096
rng = np.random.default_rng(1723)


def perlin(n, cells, seed):
    """Gradient noise that wraps, about -1..1."""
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


def fbm(n, cells, octaves, seed, gain=0.5):
    out, amp, tot = np.zeros((n, n)), 1.0, 0.0
    for o in range(octaves):
        out += amp * perlin(n, cells * 2 ** o, seed + o * 17)
        tot += amp
        amp *= gain
    return out / tot


def warp(img, dx, dy):
    y, x = np.mgrid[0:img.shape[0], 0:img.shape[1]].astype(float)
    return nd.map_coordinates(img, [y + dy, x + dx], order=1, mode='grid-wrap')


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def wrap_dist(mask):
    """Distance in texels to the nearest True, across the seams."""
    n = mask.shape[0]
    p = n // 4
    big = np.pad(mask, p, mode='wrap')
    return nd.distance_transform_edt(~big)[p:p + n, p:p + n]


def land():
    base = fbm(N, 6, 5, 11, 0.52)
    wx, wy = fbm(N, 10, 4, 101) * 95, fbm(N, 10, 4, 202) * 95
    base = warp(base, wx, wy) + 0.10 * fbm(N, 40, 3, 303)
    lvl = np.quantile(base, 0.71)                     # 29 % land
    e = base - lvl
    e /= np.quantile(e[e > 0], 0.98)
    sea = np.maximum(-e, 0)
    up = np.maximum(e, 0)
    ridge = 1 - np.abs(warp(fbm(N, 22, 4, 404), wx * .4, wy * .4)) * 2.2
    ridge = np.clip(ridge, 0, 1) ** 2
    hills = fbm(N, 26, 4, 505) * 0.5 + 0.5
    h = 4 + 95 * up ** 0.8 * (0.35 + hills)
    mount = smooth(up, 0.34, 0.95) * (0.35 + 0.9 * ridge)
    h += 400 * mount
    h = np.where(e > 0, h * smooth(e, 0, 0.05), -70 * smooth(sea, 0, 0.55))
    return h, up


def airfield(h):
    """A flat shelf for the home airfield: the gentlest big spot on land."""
    k = 60                                            # half a kilometre
    pad = np.pad(h, k, mode='wrap')
    mean = nd.uniform_filter(pad, 2 * k + 1)[k:-k, k:-k]
    var = nd.uniform_filter(pad ** 2, 2 * k + 1)[k:-k, k:-k] - mean ** 2
    low = nd.minimum_filter(h, 2 * k + 1, mode='wrap')
    cost = np.sqrt(np.maximum(var, 0)) + np.where(low < 3, 400, 0) + np.abs(mean - 45) * .3
    m = 300
    y, x = np.unravel_index(np.argmin(cost[m:-m, m:-m]), cost[m:-m, m:-m].shape)
    y, x = y + m, x + m
    lvl = float(np.clip(mean[y, x], 16, 60))
    yy, xx = np.mgrid[0:N, 0:N]
    dx, dy = np.abs(xx - x) * 8.0, np.abs(yy - y) * 8.0
    d = np.maximum(np.maximum(dx - 170, 0), np.maximum(dy - 520, 0))
    t = smooth(d, 0, 260)
    return h * t + lvl * (1 - t), (x * 8.0, y * 8.0, lvl), t


def approach(h, field):
    """Cuts a clear valley under the way down to both ends of the runway (a mountain stood 250 m from the south end). Far out only what
    would reach into the landing path comes off: a hilltop 4.4 km to the south did."""
    x, z, lvl = field
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    dx = (xx - x + W / 2) % W - W / 2
    dz = np.abs((yy - z + W / 2) % W - W / 2) - 470
    top = lvl + np.where(dz < 3600, np.maximum(dz - 100, 0) * .030, dz * .0612 - 50) - 6 * smooth(dz, 0, 300)
    side = np.abs(dx) - (110 + np.maximum(dz, 0) * .05)
    t = smooth(side, 0, 420)
    on = (dz > -40) & (dz < 6200) & (side < 420)
    fade = smooth(dz, 5000, 6200)
    lim = top + (t + fade * (1 - t)) * 900
    return np.where(on & (h > 0), np.minimum(h, np.maximum(lim, 5)), h)


def shelf(h, x, z, half_x, half_z, edge, high=None):
    """Levels a spot for a base. Returns the new land, its height and where it stayed as it was."""
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    dx = np.abs((xx - x + W / 2) % W - W / 2)
    dz = np.abs((yy - z + W / 2) % W - W / 2)
    inside = (dx < half_x) & (dz < half_z)
    lvl = high or float(np.clip(np.median(h[inside]), 12, 60))
    d = np.hypot(np.maximum(dx - half_x, 0), np.maximum(dz - half_z, 0))
    t = smooth(d, 0, edge)
    return h * t + lvl * (1 - t), lvl, t


def bases(h, field, land):
    """Spots for the enemy: far from Haven and from each other, needing the least digging."""
    out = {}
    for name, hx, hz, home, apart in (('airbase', 150, 460, 5000, 4200), ('depot', 210, 210, 5000, 4200), ('works', 230, 230, 5000, 4200),
                                      ('airstrip', 150, 460, 4200, 2600), ('power', 230, 230, 4200, 2600), ('command', 230, 230, 4200, 2600),
                                      ('rockets', 230, 230, 4200, 2600), ('arsenal', 230, 230, 4200, 2600)):
        best = None
        for p in land:
            x, z = p[0], p[1]
            away = [np.hypot((x - q[0] + W / 2) % W - W / 2, (z - q[1] + W / 2) % W - W / 2) for q in [field, *out.values()]]
            if away[0] < home or min(away[1:], default=9e9) < apart:
                continue
            i, j = np.arange(int((z - hz) / 8), int((z + hz) / 8)) % N, np.arange(int((x - hx) / 8), int((x + hx) / 8)) % N
            a = h[np.ix_(i, j)]
            cost = a.std() + 260 * (a < 4).mean()
            if best is None or cost < best[0]:
                best = (cost, x, z)
        out[name] = (best[1], best[2], hx, hz)
        print(name, best)
    return out


def harbour(h, field, taken):
    """A coast with the sea to the east: levels the quay, digs out the basin. Returns the new land, the place, and where nothing changed."""
    def mean(a, x0, x1, z0, z1):                          # of a box around every spot, metres from it
        box = np.zeros((N, N))
        i, j = np.arange(int(z0 / 8), int(z1 / 8)) % N, np.arange(int(x0 / 8), int(x1 / 8)) % N
        box[np.ix_(i, j)] = 1 / (len(i) * len(j))
        return np.fft.irfft2(np.fft.rfft2(a) * np.conj(np.fft.rfft2(box)), (N, N))
    cost = mean(np.abs(np.clip(h, -60, 200) - 8), -230, 30, -230, 230) + 1.5 * mean(np.maximum(h + 18, 0), 40, 520, -260, 260)
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    for k, q in enumerate([field, *taken]):
        cost += np.where(np.hypot((xx - q[0] + W / 2) % W - W / 2, (yy - q[1] + W / 2) % W - W / 2) < (4200 if k == 0 else 2600), 1e6, 0)
    iz, ix = np.unravel_index(np.argmin(cost), cost.shape)
    x, z = ix * 8.0, iz * 8.0
    print('harbor', (cost[iz, ix], x, z))
    h, lvl, t = shelf(h, x - 100, z, 130, 230, 190, 8.0)
    dx, dz = (xx - x + W / 2) % W - W / 2, np.abs((yy - z + W / 2) % W - W / 2)
    k = 1 - smooth(np.hypot(np.maximum(dx - 420, 0), np.maximum(dz - 260, 0)), 0, 200)
    h = np.where(dx >= 32, h * (1 - k) + np.minimum(h, -24) * k, h)
    return h, (x, z, lvl), np.where(dx >= 32, 1 - k, t)


CITY = (5920.0, 6992.0, 9.0)                          # its middle and its height; buildings.py lays its streets out from there


def city(h):
    """Level ground at the bay for a whole city, 1,240 m by 1,100 m, the harbour to the east and a river through it from the west.
    Returns the new land and where it stayed as it was."""
    x, z, lvl = CITY
    h, _, t = shelf(h, x, z, 620, 550, 260, lvl)
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    dx, dz = (xx - x + W / 2) % W - W / 2, (yy - z + W / 2) % W - W / 2
    k = 1 - smooth(np.hypot(np.maximum(dx - 1050, 0), np.maximum(np.abs(dz) - 560, 0)), 0, 260)
    h = np.where(dx >= 604, h * (1 - k) + np.minimum(h, -26) * k, h)
    side = np.abs(dz - 90)                            # the river: 64 m wide, from 540 m west of the middle to the sea
    k = (1 - smooth(side, 28, 40)) * smooth(dx, -556, -536) * (dx < 640)
    return h * (1 - k) + np.minimum(h, -9) * k, np.where(dx >= 604, np.minimum(t, .5), t)


DAYS = {'dawn': (95, 13), 'noon': (150, 56), 'afternoon': (235, 33), 'sunset': (265, 9), 'storm': (200, 48), 'night': (130, 38)}      # world.gd


def shades(h):
    """The shadow each mountain throws: for every spot the height below which the sun is hidden."""
    h = np.maximum(h, 0)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    for day, (az, el) in DAYS.items():
        a, tan = np.radians(az), np.tan(np.radians(max(el, 13)))
        dx, dz = np.sin(a), -np.cos(a)
        step = lambda m, s: nd.map_coordinates(m, [yy + dz * s, xx + dx * s], order=1, mode='grid-wrap') - s * 8 * tan
        m, s = step(h, 1.0), 1.0
        while s * 8 * tan < h.max():
            m = np.maximum(m, step(m, s))
            s *= 2
        m = np.maximum(m, 0).reshape(N // 2, 2, N // 2, 2).mean((1, 3))
        Image.fromarray(np.clip(np.rint(m / 2), 0, 255).astype(np.uint8)).save(os.path.join(OUT, f'shade_{day}.pix'), 'PNG', optimize=True)
        print(day, 'in shadow %.0f %%' % (100 * (m > h.reshape(N // 2, 2, N // 2, 2).mean((1, 3)) + 2).mean()), end='  ')
    print()


def cones(h):
    """How steeply the land can rise from each spot, looking any way: lets the ray take the longest safe step."""
    s = np.maximum(h, 0).reshape(N // 2, 2, N // 2, 2).max((1, 3))            # 16 m a texel
    low = np.maximum(h, 0).reshape(N // 2, 2, N // 2, 2).min((1, 3))
    c = np.zeros_like(s)
    r0 = 1.0
    while r0 < 400:
        r1 = r0 * 1.35
        k = int(np.ceil(r1)) + 1
        yy, xx = np.mgrid[-k:k + 1, -k:k + 1]
        if k <= 6:
            top = nd.maximum_filter(s, footprint=np.hypot(xx, yy) <= r1 + .7, mode='wrap')
        else:                                                                 # (a disc from three turned squares)
            a = nd.maximum_filter(s, size=2 * int(np.ceil(r1 * .72)) + 1, mode='wrap')
            b = nd.maximum_filter(s, size=(2 * int(np.ceil(r1)) + 1, 2 * int(np.ceil(r1 * .4)) + 1), mode='wrap')
            d = nd.maximum_filter(s, size=(2 * int(np.ceil(r1 * .4)) + 1, 2 * int(np.ceil(r1)) + 1), mode='wrap')
            top = np.maximum(np.maximum(a, b), d)
        c = np.maximum(c, (top - low) / (max(r0 - .7, .6) * 16.0))
        r0 = r1
    c = nd.maximum_filter(c, 3, mode='wrap')
    print('steepest', c.max(), 'typical', np.median(c))
    im = np.clip(np.ceil(np.sqrt(c / 6.0) * 255), 0, 255).astype(np.uint8)
    Image.fromarray(im).save(os.path.join(OUT, 'cones.pix'), 'PNG', optimize=True)


def clouds():
    """Strings of puffs lying along the wind; the height is a pile of domes."""
    top = np.zeros((C, C), np.float32)
    thick = fbm(256, 5, 3, 909)
    wind = np.array([0.35, 1.0]) / np.hypot(0.35, 1.0)
    count = 0
    for _ in range(9000):
        cx, cy = rng.uniform(0, C, 2)
        d = thick[int(cy / C * 256), int(cx / C * 256)]
        if rng.random() > 0.42 + 1.3 * d:
            continue
        count += 1
        big = rng.random() ** 3
        n = int(3 + rng.integers(0, 4) + 5 * big)
        for i in range(n):
            s = (i - (n - 1) / 2) * rng.uniform(4, 8) * (1 + 1.2 * big)
            px = cx + wind[0] * s + rng.normal(0, 2.2 + 5 * big)
            py = cy + wind[1] * s + rng.normal(0, 2.2 + 5 * big)
            mid = 1 - abs(i - (n - 1) / 2) / (n / 2 + .5)
            r = rng.uniform(3.0, 5.4) * (0.55 + 0.75 * mid) * (1 + 1.7 * big)
            k = int(r) + 2
            ix, iy = int(px), int(py)
            ys, xs = np.arange(iy - k, iy + k + 1), np.arange(ix - k, ix + k + 1)
            gx, gy = np.meshgrid(xs - px, ys - py)
            dome = np.sqrt(np.maximum(r * r - gx * gx - gy * gy, 0)) * 4.0
            sel = np.ix_(ys % C, xs % C)
            top[sel] = np.maximum(top[sel], dome)
    far = np.zeros((C, C), np.float32)
    small = top.reshape(C // 2, 2, C // 2, 2).max((1, 3)) > 0
    dist = np.maximum(wrap_dist(small) * 8.0 - 12.0, 0)
    far = np.kron(dist, np.ones((2, 2), np.float32))
    print('clouds', count, 'tallest', top.max(), 'cover', (top > 0).mean(), 'farthest', far.max())
    im = np.zeros((C, C, 3), np.uint8)
    im[..., 0] = np.clip(np.ceil(top * 2), 0, 255)            # half metres
    im[..., 1] = np.clip(far / 2, 0, 255)                     # two metres
    Image.fromarray(im).save(os.path.join(OUT, 'clouds.pix'), 'PNG', optimize=True)


def main():
    h, up = land()
    h, field, clear = airfield(h)
    first = h                                         # the sorties' places were picked on this land: keep them where they are
    is_land = h > 0
    coast0 = np.where(is_land, wrap_dist(~is_land), -wrap_dist(is_land)) * 8.0
    slope0 = np.hypot(*np.gradient(h, 8.0))

    def pick(mask, n, gap):
        ys, xs = np.nonzero(mask)
        got = []
        for i in rng.permutation(len(ys)):
            p = (xs[i] * 8.0, ys[i] * 8.0)
            if all(np.hypot(*[(a - b + W / 2) % W - W / 2 for a, b in zip(p, q)]) > gap for q in got):
                got.append(p)
                if len(got) == n:
                    break
        return got
    away = np.hypot((np.arange(N) * 8 - field[0] + W / 2) % W - W / 2,
                    ((np.arange(N) * 8 - field[1] + W / 2) % W - W / 2)[:, None])
    flat = nd.maximum_filter(slope0, 9, mode='wrap') < .30
    land_at = pick(flat & (first > 10) & (first < 150) & (away > 1300), 40, 900)
    sea_at = pick((coast0 < -420) & (away > 1200), 40, 1100)
    spots = bases(h, field, land_at)
    made, flat_at = {}, [[field[0], field[1], 210, 640]]
    for name, (x, z, hx, hz) in spots.items():
        h, lvl, t = shelf(h, x, z, hx, hz, 190)
        clear = np.minimum(clear, t)
        made[name] = [x, z, lvl]
        flat_at.append([x, z, hx + 60, hz + 60])
    h, at, t = harbour(h, field, [q[:2] for q in spots.values()])
    clear = np.minimum(clear, t)
    made['harbor'] = list(at)
    flat_at.append([at[0] - 100, at[1], 190, 290])
    h, t = city(h)
    clear = np.minimum(clear, t)
    made['city'] = list(CITY)
    flat_at.append([CITY[0], CITY[1], 690, 620])
    h = approach(h, field)
    is_land = h > 0
    coast = np.where(is_land, wrap_dist(~is_land), -wrap_dist(is_land)) * 8.0
    slope = np.hypot(*np.gradient(h, 8.0))
    wide = nd.gaussian_filter(slope, 3.5, mode='wrap')
    cones(h)
    forest = np.clip(fbm(N, 34, 4, 606, .55) * 1.9 + 0.40, 0, 1) * smooth(h, 7, 16) * (1 - smooth(h, 170, 230))
    forest *= clear * (1 - smooth(wide, .55, .85))
    rock = smooth(h + 60 * fbm(N, 50, 3, 707), 185, 245) + smooth(wide, .62, .95) * smooth(h, 20, 50)
    rock = np.clip(rock, 0, 1)
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    for x, z, hx, hz in flat_at:                      # .32: not yet rock to look at, but no place for houses and fields either
        on = (np.abs((xx - x + W / 2) % W - W / 2) < hx) & (np.abs((yy - z + W / 2) % W - W / 2) < hz)
        rock = np.where(on, np.maximum(rock, .32), rock)
    data = np.stack([h, forest, rock, np.clip(coast, -2000, 2000)], -1).astype('<f2')
    with gzip.open(os.path.join(OUT, 'world.bin.gz'), 'wb', 6) as f:
        f.write(data.tobytes())
    print('land', is_land.mean(), 'highest', h.max(), 'airfield', field)

    high = lambda got: [[float(a), float(b), float(h[int(b / 8), int(a / 8)])] for a, b in got]
    sites = {'field': field, 'land': high(land_at), 'sea': high(sea_at), **made}
    shades(h)
    json.dump(sites, open(os.path.join(OUT, 'sites.json'), 'w'), indent=1)
    print({k: len(v) for k, v in sites.items()})
    clouds()
    # a map to look at
    os.makedirs(os.path.join(HERE, '..', 'build'), exist_ok=True)
    r = np.zeros((N, N, 3))
    r[:] = (34, 92, 170)
    r[(~is_land) & (coast > -90)] = (60, 150, 205)
    r[is_land] = (110, 190, 60)
    r[(forest > .5)] = (30, 105, 55)
    r[(rock > .5)] = (140, 130, 125)
    r[(h > 330)] = (245, 245, 250)
    r *= np.clip(1 + (np.roll(h, 1, 1) - np.roll(h, -1, 1)) / 40, .6, 1.3)[..., None]
    Image.fromarray(np.clip(r, 0, 255).astype(np.uint8)).resize((1024, 1024)).save(os.path.join(HERE, '..', 'build', 'map.png'))


if __name__ == '__main__':
    main()
