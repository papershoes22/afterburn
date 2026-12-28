#!/usr/bin/env python3
"""Builds the world: one 32,768 m square of sea and land that repeats without a seam, and its clouds. A quarter of it are the islands round
Haven, exactly as they always were (a 16,384 m square that once was the whole world and repeated by itself); the other three are the desert
coast, the frozen north and the jungle (lands.py).

Writes game/data/world.bin.zst  4096 x 4096 half floats: height (m)
       game/data/cover.pix      4096 x 4096: R = forest, G = rock, B = distance to the coast, A = ground of a kind of its own (salt, ice, lava)
       game/data/cones.pix      2048 x 2048: how steeply the land can rise from here
       game/data/tops.pix       512 x 512: the highest thing in each square of 64, 256 and 1,024 m, and whether trees or houses stand there; alone with `world_gen.py tops`
       game/data/clouds.pix     4096 x 4096 (4 m each, half the world's side): R = how tall the cloud is here, G = how far the nearest cloud is
       game/data/shade_DAY.pix  2048 x 2048: up to what height (2 m steps) each spot lies in the shadow of the mountains
       game/data/sites.json     the airfields, the enemy's bases, the towns, places on land and at sea for the sorties
"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import lands

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'data')
W = 16384.0                                             # the old islands' square
N = 2048
WW = 32768.0                                            # the world
B = 4096
LEFT, TOP = 1656, -3904                                 # the west and north edge of the old islands in it: Haven is their middle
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


def wrap_dist(mask, p=0):
    """Distance in texels to the nearest True, across the seams (looking p texels past them)."""
    n = mask.shape[0]
    p = p or n // 4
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
    h = np.maximum(h, 0).astype(np.float32)
    n = h.shape[0]
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    half = lambda a: a.reshape(n // 2, 2, n // 2, 2).mean((1, 3))
    for day, (az, el) in DAYS.items():
        a, tan = np.radians(az), np.tan(np.radians(max(el, 13)))
        dx, dz = np.float32(np.sin(a)), np.float32(-np.cos(a))
        step = lambda m, s: nd.map_coordinates(m, [yy + dz * s, xx + dx * s], order=1, mode='grid-wrap') - np.float32(s * 8 * tan)
        m, s = step(h, 1.0), 1.0
        while s * 8 * tan < h.max():
            m = np.maximum(m, step(m, s))
            s *= 2
        m = half(np.maximum(m, 0))
        Image.fromarray(np.clip(np.rint(m / 2), 0, 255).astype(np.uint8)).save(os.path.join(OUT, f'shade_{day}.pix'), 'PNG', optimize=True)
        print(day, 'in shadow %.0f %%' % (100 * (m > half(h) + 2).mean()), end='  ', flush=True)
    print()


def cones(h):
    """How steeply the land can rise from each spot, looking any way: lets the ray take the longest safe step."""
    n = h.shape[0]
    s = np.maximum(h, 0).reshape(n // 2, 2, n // 2, 2).max((1, 3)).astype(np.float32)            # 16 m a texel
    low = np.maximum(h, 0).reshape(n // 2, 2, n // 2, 2).min((1, 3)).astype(np.float32)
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
    print('steepest', c.max(), 'typical', np.median(c), 'steeper than the ray can know (6): %.5f %%' % (100 * (c > 6).mean()))
    im = np.clip(np.ceil(np.sqrt(c / 6.0) * 255), 0, 255).astype(np.uint8)
    Image.fromarray(im).save(os.path.join(OUT, 'cones.pix'), 'PNG', optimize=True)


def tops(h, cover):
    """The highest thing in each square of 64, 256 and 1,024 m (R, G, B; 2.5 m steps, rounded up), and what stands in the 64 m (A: 1 = trees, 2 = houses, 3 = both).
    What is higher crosses the square in one step, and over open ground nobody has to look for trees."""
    y, x = np.mgrid[0:B, 0:B].astype(np.float32) * 8 + 4
    q = [np.mod(a - o, WW) - WW / 2 + 260 * np.sin(b * 2 * np.pi / WW * f + 1 + k) + 120 * np.sin(b * 2 * np.pi / WW * g)                      # (which land it is: `climate` in the shader)
         for k, (a, b, o, f, g) in enumerate(((x, y, LEFT, 7, 23), (y, x, TOP, 6, 19)))]
    e, n = [np.clip((np.minimum(a, WW / 2 - a) - 900) / 1400, 0, 1) for a in q]
    e, n = e * e * (3 - 2 * e), n * n * (3 - 2 * n)
    crown = np.where((1 - e) * n > .48, 13.7, 7.5)
    crown = np.where(e * (1 - n) > .48, np.maximum(crown, 9.3), crown)
    crown = np.where(e * n > .48, 18.8, crown)
    noise = np.asarray(Image.open(os.path.join(OUT, 'noise.pix')))[..., 1].astype(np.float32) / 255
    noise = np.tile(noise, (B // 256, B // 256))
    trees = nd.maximum_filter((cover[..., 0] > 8) & (h > 4), 3, mode='wrap')
    houses = nd.maximum_filter((h > 6) & (h < 64) & (cover[..., 0] < 72) & (cover[..., 1] < 84) & (noise > .57), 7, mode='wrap')
    m = nd.maximum_filter(np.maximum(h, 0), 3, mode='wrap')
    m = m + np.maximum(np.where(trees, crown + 1.5, 0), np.where(houses, 9.7, 0))
    box = lambda a, k: a.reshape(a.shape[0] // k, k, a.shape[1] // k, k).max((1, 3))
    wide = lambda a, k: a.repeat(k, 0).repeat(k, 1)
    far = box(nd.maximum_filter(m, 17, mode='wrap'), 32)                                                          # (far off the heights are read a little blurred: 64 m round it count, too)
    fine, mid, big = box(m, 8), wide(far, 4), wide(box(far, 4), 16)
    what = box(trees, 8) * 1 + box(houses, 8) * 2
    im = np.stack([np.ceil(fine / 2.5), np.ceil(np.maximum(mid, fine) / 2.5), np.ceil(np.maximum(big, fine) / 2.5), what * 80], -1)
    assert im.max() < 256, im.max()
    Image.fromarray(im.astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'tops.pix'), 'PNG', optimize=True)
    land = fine > 0
    print('squares of 64 m: %.0f %% sea; of the others %.0f %% with trees, %.0f %% with houses, %.0f %% open' % (100 * (~land).mean(), 100 * (what[land] & 1).mean(), 100 * (what[land] > 1).mean(), 100 * (what[land] == 0).mean()))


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


def old_islands():
    """The square round Haven: (height, forest, rock, places). Its numbers must never change: every old sortie stands on them."""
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
    slope = np.hypot(*np.gradient(h, 8.0))
    wide = nd.gaussian_filter(slope, 3.5, mode='wrap')
    forest = np.clip(fbm(N, 34, 4, 606, .55) * 1.9 + 0.40, 0, 1) * smooth(h, 7, 16) * (1 - smooth(h, 170, 230))
    forest *= clear * (1 - smooth(wide, .55, .85))
    rock = smooth(h + 60 * fbm(N, 50, 3, 707), 185, 245) + smooth(wide, .62, .95) * smooth(h, 20, 50)
    rock = np.clip(rock, 0, 1)
    yy, xx = np.mgrid[0:N, 0:N] * 8.0
    for x, z, hx, hz in flat_at:                      # .32: not yet rock to look at, but no place for houses and fields either
        on = (np.abs((xx - x + W / 2) % W - W / 2) < hx) & (np.abs((yy - z + W / 2) % W - W / 2) < hz)
        rock = np.where(on, np.maximum(rock, .32), rock)
    print('islands: land', (h > 0).mean(), 'highest', h.max(), 'airfield', field)
    high = lambda got: [[float(a), float(b), float(h[int(b / 8), int(a / 8)])] for a, b in got]
    return h, forest, rock, {'field': list(field), 'land': high(land_at), 'sea': high(sea_at), **made}


# ---------------------------------------------------------------- the whole world

def join(old, new, t):
    """The islands' own square, as many copies of it as the world holds (the one that counts lies top left), and what takes over beyond."""
    return np.tile(np.roll(old, (-(TOP // 8), -(LEFT // 8)), (0, 1)), (2, 2)) * (1 - t) + new * t


def put_in(which, areas):
    """One kind of picture of all three lands, in the frame whose top left quarter are the islands."""
    out = np.zeros((B, B))
    for name, (i, j) in (('desert', (0, N)), ('north', (N, 0)), ('jungle', (N, N))):
        out[i:i + N, j:j + N] = areas[name][which]
    return out


ORIGIN = {'desert': (LEFT + W, TOP), 'north': (LEFT, TOP + W), 'jungle': (LEFT + W, TOP + W)}


def level_places(h, sites):
    """Every place where a runway and a camp have room, for a later war over islands: all of them hold a strip that runs north and south."""
    out = [['Haven', 'islands', *sites['field']], ['airbase', 'islands', *sites['airbase']], ['airstrip', 'islands', *sites['airstrip']]]
    # what the old islands offer without moving a stone: 500 m by 1,120 m that differ by little
    at = lambda x, z: (int(round(z / 8)) % B, int(round(x / 8)) % B)
    size = (141, 63)
    mean = nd.uniform_filter(h, size, mode='wrap')
    std = np.sqrt(np.maximum(nd.uniform_filter(h ** 2, size, mode='wrap') - mean ** 2, 0))
    std[nd.minimum_filter(h, size, mode='wrap') < 4] = 1e9
    order = np.argsort(std, axis=None)[:400000]
    for i in order[::7]:
        if std.flat[i] > 5.0 or len(out) >= 6:
            break
        z, x = (i // B) * 8.0, (i % B) * 8.0
        x, z = LEFT + (x - LEFT) % WW, TOP + (z - TOP) % WW
        if x > LEFT + W or z > TOP + W or any(np.hypot(x - q[2], z - q[3]) < 2600 for q in out) or any(np.hypot(x - q[0], z - q[1]) < 1300 for k, q in sites.items() if k not in ('land', 'sea')):
            continue
        out.append([f'level ground {len(out) - 2}', 'islands', x, z, float(mean.flat[i])])
    out += sites.pop('grounds')
    deep = nd.binary_erosion(np.pad(h < -22, 40, mode='wrap'), np.ones((3, 3)), iterations=12)                    # water where a ship finds 100 m to each side
    open_sea = nd.label(deep)[0]
    big = np.argmax(np.bincount(open_sea[open_sea > 0]))
    open_sea = (open_sea == big)[40:-40, 40:-40]
    far = wrap_dist(open_sea, 700) * 8.0
    rows = []
    for name, area, x, z, lvl in out:
        free = []
        for way, side in ((-1, 'north'), (1, 'south')):                    # is the way down to this end clear? (3.5 degrees, 120 m to each side)
            ok = True
            for d in range(100, 4600, 40):
                for e in range(-120, 121, 40):
                    ok &= h[at(x + e, z + way * (472 + d))] < lvl + d * .0612 - 2
            if ok:
                free.append(side)
        i, j = at(x, z)
        rows.append({'name': name, 'area': area, 'x': round(x, 1), 'z': round(z, 1), 'height': round(lvl, 2), 'heading': 0, 'length': 944, 'free': free, 'ships': int(far[i, j])})
        print('  %-16s %-8s %8.0f %8.0f  %5.1f m, free from %-14s ships as near as %d m' % (name, area, x, z, lvl, ' and '.join(free) or 'NOWHERE', far[i, j]))
    return rows


def main():
    h, forest, rock, sites = old_islands()
    areas = {}
    for name in ORIGIN:
        areas[name] = getattr(lands, name)()
        print(name, 'land %.2f' % (areas[name]['h'] > 0).mean(), 'highest %.0f' % areas[name]['h'].max(), flush=True)
    k = np.arange(B) * 8.0                                # how far outside the islands' square: they run on for 1,100 m, then the new land takes over
    k = np.where(k < W, 0, np.minimum(k - W, WW - k))
    fray = np.tile(lands.fbm(11, 4, 7001), (2, 2)) * 700                                                          # no ruled line where they meet
    t = smooth(np.hypot(k[None, :], k[:, None]) - np.abs(fray), 1100, 2300)
    h = join(h, put_in('h', areas), t)
    forest = join(forest, put_in('forest', areas), t)
    rock = join(rock, put_in('rock', areas), t)
    odd = put_in('odd', areas) * t
    here = lambda a: np.roll(a, (TOP // 8, LEFT // 8), (0, 1)).astype(np.float32)                                # ... and to where it lies in the world
    h, forest, rock, odd = here(h), here(forest), here(rock), here(odd)
    h = np.where(np.abs(h) > 24, np.rint(h * 32) / 32, np.rint(h * 128) / 128).astype(np.float32)                # finer than anybody sees, packs far better
    is_land = h > 0
    coast = np.where(is_land, wrap_dist(~is_land, 80), -wrap_dist(is_land, 80)) * 8.0
    h.astype('<f2').tofile(os.path.join(OUT, 'world.bin'))
    subprocess.run(['zstd', '-q', '-f', '--ultra', '-22', '--long=27', '--rm', os.path.join(OUT, 'world.bin'), '-o', os.path.join(OUT, 'world.bin.zst')], check=True)
    cover = np.stack([forest * 255, rock * 255, (32 - coast) / 512 * 255, odd * 255], -1)
    Image.fromarray(np.clip(np.rint(cover), 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'cover.pix'), 'PNG', optimize=True)
    print('world: land %.2f' % is_land.mean(), 'highest', h.max())
    cones(h)
    tops(h, np.clip(np.rint(cover), 0, 255).astype(np.uint8))
    shades(h)
    # ---- the places, each in the copy that lies round Haven, or in its own land
    for name, q in sites.items():
        for p in (q if name in ('land', 'sea') else [q]):
            p[0], p[1] = LEFT + (p[0] - LEFT) % W, TOP + (p[1] - TOP) % W
    sites['grounds'] = []
    sites['lines'] = {}
    for name, (x, z) in ORIGIN.items():
        for k, q in areas[name]['places'].items():
            sites[k] = [round(q[0] + x, 1), round(q[1] + z, 1), *[round(float(v), 3) for v in q[2:]]]
        for k, q in areas[name]['free'].items():
            sites['grounds'].append([k, name, q[0] + x, q[1] + z, q[2]])
        for k, q in areas[name]['line'].items():
            sites['lines'][k] = [[round(float(a) + x, 1), round(float(b) + z, 1)] for a, b in q[::4]]
        own = {'desert': 'dune_field', 'north': 'ice_field', 'jungle': 'green_field'}[name]
        sites['grounds'].append([own, name, *sites[own]])
    sites['grounds'] = level_places(h, sites)
    json.dump(sites, open(os.path.join(OUT, 'sites.json'), 'w'), indent=1)
    clouds()
    # a map to look at, Haven in the middle of its quarter
    os.makedirs(os.path.join(HERE, '..', 'build'), exist_ok=True)
    back = lambda a: np.roll(a, (-(TOP // 8), -(LEFT // 8)), (0, 1))[::2, ::2]
    h, coast, forest, rock, odd = (back(a) for a in (h, coast, forest, rock, odd))
    r = np.zeros((N, N, 3))
    r[:] = (34, 92, 170)
    r[(h <= 0) & (coast > -90)] = (60, 150, 205)
    for i, j, land_col, tree_col, stone, own in ((0, 0, (110, 190, 60), (30, 105, 55), (140, 130, 125), (0, 0, 0)), (0, 1, (222, 176, 110), (60, 120, 60), (176, 98, 62), (246, 244, 236)),
                                                (1, 0, (232, 238, 246), (44, 84, 66), (98, 100, 112), (170, 214, 236)), (1, 1, (96, 160, 66), (22, 88, 44), (120, 112, 104), (230, 90, 20))):
        q = np.s_[i * 1024:(i + 1) * 1024, j * 1024:(j + 1) * 1024]
        c = r[q]
        c[h[q] > 0] = land_col
        c[(forest[q] > .42) & (h[q] > 0)] = tree_col
        c[(rock[q] > .5) & (h[q] > 0)] = stone
        c[(odd[q] > .5) & (h[q] > 0)] = own
    r *= np.clip(1 + (np.roll(h, 1, 1) - np.roll(h, -1, 1)) / 70, .5, 1.35)[..., None]
    Image.fromarray(np.clip(r, 0, 255).astype(np.uint8)).save(os.path.join(HERE, '..', 'build', 'map.png'))


if __name__ == '__main__':
    if sys.argv[1:] == ['tops']:                                            # only this one, from the heights that are there already
        raw = subprocess.run(['zstd', '-q', '-d', '-c', '--long=27', os.path.join(OUT, 'world.bin.zst')], check=True, capture_output=True).stdout
        tops(np.frombuffer(raw, '<f2').reshape(B, B).astype(np.float32), np.asarray(Image.open(os.path.join(OUT, 'cover.pix'))))
    else:
        main()
