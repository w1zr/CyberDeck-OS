#!/usr/bin/env python3
"""Render CyberDeck OS wallpapers: still PNGs and seamless live-wallpaper loops.

Minimal style: near-black, white, and one cyan accent used sparingly. All artwork is
original and procedural (drawn here with cairo); nothing is copied from any game or
other OS. Every moving part completes a whole number of cycles in LOOP seconds, so the
video loops without a jump.

    render.py OUTDIR                 stills only
    render.py OUTDIR --live          stills + live loops (needs ffmpeg)
    render.py OUTDIR --only aurora   one scene
"""
import argparse
import json
import math
import os
import random
import subprocess
import sys

import cairo

LOOP = 24.0   # seconds per loop
FPS = 24
TAU = math.tau
FRAMES = int(LOOP * FPS)


def hexc(s, a=1.0):
    s = s.lstrip('#')
    return (int(s[0:2], 16) / 255, int(s[2:4], 16) / 255, int(s[4:6], 16) / 255, a)


def mix(c1, c2, f):
    return tuple(c1[i] + (c2[i] - c1[i]) * f for i in range(4))


def fill_vgrad(ctx, w, h, stops):
    g = cairo.LinearGradient(0, 0, 0, h)
    for off, col in stops:
        g.add_color_stop_rgba(off, *col)
    ctx.set_source(g)
    ctx.rectangle(0, 0, w, h)
    ctx.fill()


def vignette(ctx, w, h, a=0.45):
    g = cairo.RadialGradient(w / 2, h * 0.45, h * 0.3, w / 2, h * 0.45, w * 0.75)
    g.add_color_stop_rgba(0, 0, 0, 0, 0)
    g.add_color_stop_rgba(1, 0, 0, 0, a)
    ctx.set_source(g)
    ctx.rectangle(0, 0, w, h)
    ctx.fill()


def ph(t, k=1, p=0.0):
    """Angle that turns k whole times per loop, offset by p (0..1)."""
    return TAU * (k * t / LOOP + p)


def glow(ctx, x, y, r, col, a):
    g = cairo.RadialGradient(x, y, 0, x, y, r)
    g.add_color_stop_rgba(0, col[0], col[1], col[2], a)
    g.add_color_stop_rgba(1, col[0], col[1], col[2], 0)
    ctx.set_source(g)
    ctx.arc(x, y, r, 0, TAU)
    ctx.fill()


# palette
INK = hexc('#08080a')      # background
COAL = hexc('#16171a')     # raised background
STONE = hexc('#26282d')    # shapes
ASH = hexc('#5b5f68')      # quiet detail
SNOW = hexc('#f5f5f5')     # highlights
CYAN = hexc('#22d3ee')     # the one accent


# ---------------------------------------------------------------- scenes
class GlassWaves:
    """Layered frosted-glass ribbons."""
    name, title = 'glass-waves', 'Glass Waves'

    def __init__(s, w, h):
        s.w, s.h = w, h
        r = random.Random(7)
        s.waves = [dict(base=0.52 + 0.10 * i, amp=0.028 + 0.008 * r.random(),
                        f1=r.uniform(0.5, 1.0), f2=r.uniform(1.4, 2.2),
                        k1=r.choice([1, -1]), k2=r.choice([2, -1]), p=r.random()) for i in range(4)]

    def draw(s, ctx, t):
        w, h = s.w, s.h
        fill_vgrad(ctx, w, h, [(0, COAL), (1, INK)])
        glow(ctx, w * 0.5, h * 0.42, h * 0.55, SNOW, 0.05)
        n = 120
        for i, wv in enumerate(s.waves):
            pts = []
            for j in range(n + 1):
                u = j / n
                y = h * (wv['base']
                         + wv['amp'] * math.sin(TAU * u * wv['f1'] + ph(t, wv['k1'], wv['p']))
                         + wv['amp'] * 0.45 * math.sin(TAU * u * wv['f2'] + ph(t, wv['k2'], wv['p'] * 2)))
                pts.append((w * u, y))
            top = min(p[1] for p in pts)
            ctx.new_path()
            ctx.move_to(*pts[0])
            for p in pts[1:]:
                ctx.line_to(*p)
            ctx.line_to(w, h)
            ctx.line_to(0, h)
            ctx.close_path()
            g = cairo.LinearGradient(0, top, 0, h)
            g.add_color_stop_rgba(0, 1, 1, 1, 0.075)
            g.add_color_stop_rgba(1, 1, 1, 1, 0.01)
            ctx.set_source(g)
            ctx.fill()
            ctx.new_path()
            ctx.move_to(*pts[0])
            for p in pts[1:]:
                ctx.line_to(*p)
            edge = CYAN if i == 0 else SNOW
            ctx.set_source_rgba(edge[0], edge[1], edge[2], 0.55 if i == 0 else 0.18)
            ctx.set_line_width(max(1.0, h / 640))
            ctx.stroke()
        vignette(ctx, w, h)


class BlockWorld:
    """Original blocky voxel-style landscape at night, in greys with a teal edge."""
    name, title = 'block-world', 'Block World'

    def __init__(s, w, h):
        s.w, s.h = w, h
        s.B = B = max(8, round(h / 30))
        r = random.Random(11)
        cols, rows = w // B + 2, h // B + 2

        def heights(base, amp, n):
            seeds = [(1 / (i + 1), r.uniform(0.8, 1.6) * (i + 1), r.random() * TAU) for i in range(n)]
            return [int(base + amp * sum(a * math.sin(TAU * f * x / cols + p) for a, f, p in seeds))
                    for x in range(cols)]

        def block(c, x, y, col, k):
            c.set_source_rgba(col[0] * k, col[1] * k, col[2] * k, 1)
            c.rectangle(x * B, y * B, B, B)
            c.fill()

        s.back = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.back)
        fill_vgrad(c, w, h, [(0, INK), (0.75, hexc('#15171c'))])
        mx, my = int(w * 0.76) // B * B, int(h * 0.14) // B * B
        for i in range(4):
            for j in range(4):
                c.set_source_rgba(*SNOW[:3], 0.92)
                c.rectangle(mx + i * B, my + j * B, B, B)
                c.fill()
        glow(c, mx + 2 * B, my + 2 * B, B * 7, SNOW, 0.06)
        s.stars = [(r.randrange(cols) * B + B // 3, r.randrange(int(rows * 0.45)) * B + B // 3,
                    r.randint(1, 3), r.random()) for _ in range(45)]

        s.front = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.front)
        for x, top in enumerate(heights(rows * 0.58, rows * 0.07, 3)):
            for y in range(top, rows):
                block(c, x, y, hexc('#1b1d22'), 0.95 + 0.05 * r.random())
        for x, top in enumerate(heights(rows * 0.68, rows * 0.06, 3)):
            for y in range(top, rows):
                block(c, x, y, hexc('#34373e') if y == top else hexc('#141519'), 0.93 + 0.07 * r.random())
        front = heights(rows * 0.80, rows * 0.045, 4)
        for x in range(2, cols - 2):
            if r.random() < 0.06:
                top, th = front[x], r.randint(3, 5)
                for y in range(top - th, top):
                    block(c, x, y, hexc('#2a2c31'), 1)
                for dx in range(-2, 3):
                    for dy in range(-2, 1):
                        if abs(dx) == 2 and dy == -2:
                            continue
                        block(c, x + dx, top - th + dy, hexc('#1f3b3a'), 0.85 + 0.15 * r.random())
        s.ores = []
        for x, top in enumerate(front):
            for y in range(top, rows):
                d = y - top
                col = hexc('#2dd4bf') if d == 0 else hexc('#202227') if d < 3 else hexc('#111215')
                k = (0.5 + 0.08 * r.random()) if d == 0 else (0.88 + 0.12 * r.random())
                block(c, x, y, col, k)
                c.set_source_rgba(0, 0, 0, 0.25)
                c.set_line_width(1)
                c.rectangle(x * B + 0.5, y * B + 0.5, B - 1, B - 1)
                c.stroke()
                if d >= 3 and r.random() < 0.025:
                    s.ores.append((x * B, y * B, CYAN if r.random() < 0.4 else SNOW, r.randint(1, 3), r.random()))
        s.L = (w // 2) // B * B
        s.clouds = []
        for _ in range(4):
            cx, cy = r.randrange(s.L // B) * B, r.randrange(2, int(rows * 0.35)) * B
            for i in range(r.randint(4, 8)):
                for j in range(r.randint(1, 2)):
                    s.clouds.append((cx + i * B, cy + j * B))
        s.flies = [(r.uniform(0, w), r.uniform(h * 0.55, h * 0.85), r.uniform(20, 80) * h / 1080,
                    r.randint(1, 2), r.randint(1, 3), r.random(), r.random()) for _ in range(16)]

    def draw(s, ctx, t):
        B, w = s.B, s.w
        ctx.set_source_surface(s.back)
        ctx.paint()
        for x, y, k, p in s.stars:
            ctx.set_source_rgba(1, 1, 1, 0.25 + 0.3 * math.sin(ph(t, k, p)))
            ctx.rectangle(x, y, B // 3, B // 3)
            ctx.fill()
        off = (t / LOOP) * s.L
        ctx.set_source_rgba(1, 1, 1, 0.06)
        for x0, y in s.clouds:
            x = (x0 + off) % s.L - s.L
            while x < w:
                ctx.rectangle(x, y, B, B)
                x += s.L
        ctx.fill()
        ctx.set_source_surface(s.front)
        ctx.paint()
        for x, y, col, k, p in s.ores:
            a = 0.2 + 0.4 * (0.5 + 0.5 * math.sin(ph(t, k, p)))
            ctx.set_source_rgba(col[0], col[1], col[2], a)
            ctx.rectangle(x + B * 0.3, y + B * 0.3, B * 0.4, B * 0.4)
            ctx.fill()
        for x0, y0, amp, kx, ky, p, q in s.flies:
            x = x0 + amp * math.sin(ph(t, kx, p))
            y = y0 + amp * 0.6 * math.sin(ph(t, ky, q))
            a = 0.35 + 0.35 * math.sin(ph(t, 2, p + q))
            glow(ctx, x, y, B * 0.7, CYAN, a * 0.35)
            ctx.set_source_rgba(0.9, 1, 1, a)
            ctx.rectangle(x - B / 8, y - B / 8, B / 4, B / 4)
            ctx.fill()


class NightCity:
    """Quiet skyline silhouette, a few lit windows, light rain."""
    name, title = 'night-city', 'Night City'

    def __init__(s, w, h):
        s.w, s.h = w, h
        r = random.Random(29)
        s.static = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.static)
        fill_vgrad(c, w, h, [(0, INK), (0.68, hexc('#17191e')), (1, hexc('#0c0d10'))])
        glow(c, w * 0.5, h * 0.70, w * 0.45, SNOW, 0.05)
        s.flicker = []
        layers = [(hexc('#1a1c21'), 0.70, 0.10, 0.26, 0.012),
                  (hexc('#0e0f12'), 0.80, 0.14, 0.40, 0.07)]
        for li, (col, base, hmin, hmax, lit) in enumerate(layers):
            x = -r.uniform(0, 80)
            while x < w:
                bw = r.uniform(0.045, 0.10) * w
                bh = r.uniform(hmin, hmax) * h
                top = h * base - bh
                c.set_source_rgba(*col)
                c.rectangle(x, top, bw, h - top)
                c.fill()
                if li == 1 and r.random() < 0.25:      # rooftop antenna
                    c.rectangle(x + bw * 0.5, top - h * 0.03, max(2, w / 960), h * 0.03)
                    c.fill()
                win = max(4.0, h / 140)
                gap = win * 2.4
                yy = top + gap * 1.5
                while yy < h * 0.98:
                    xx = x + gap
                    while xx + win < x + bw - gap / 2:
                        roll = r.random()
                        if roll < lit * 0.25:
                            s.flicker.append((xx, yy, win, r.randint(1, 3), r.random()))
                        elif roll < lit:
                            warm = r.random() < 0.8
                            wc = hexc('#e9e4d8') if warm else CYAN
                            c.set_source_rgba(wc[0], wc[1], wc[2], 0.55 if li else 0.3)
                            c.rectangle(xx, yy, win, win * 1.3)
                            c.fill()
                        xx += gap
                    yy += gap * 1.3
                x += bw + r.uniform(0, 10)
        s.rain = [(r.uniform(0, w * 1.15), r.uniform(0, h), r.randint(5, 8), r.uniform(0.06, 0.16))
                  for _ in range(170)]

    def draw(s, ctx, t):
        w, h = s.w, s.h
        ctx.set_source_surface(s.static)
        ctx.paint()
        for x, y, win, k, p in s.flicker:
            if math.sin(ph(t, k, p)) > 0:
                ctx.set_source_rgba(0.91, 0.89, 0.85, 0.55)
                ctx.rectangle(x, y, win, win * 1.3)
                ctx.fill()
        ln = h * 0.025
        ctx.set_line_width(max(1.0, h / 1000))
        for x0, y0, n, a in s.rain:
            y = (y0 + (t / LOOP) * n * (h + ln)) % (h + ln) - ln
            x = x0 - y * 0.12
            ctx.set_source_rgba(1, 1, 1, a)
            ctx.move_to(x, y)
            ctx.line_to(x - ln * 0.12, y + ln)
            ctx.stroke()
        vignette(ctx, w, h, 0.4)


class DataRain:
    """Sparse falling characters, white with cyan heads."""
    name, title = 'data-rain', 'Data Rain'
    GLYPHS = '0123456789ABCDEF<>/{}[]#$%&*+=:;'

    def __init__(s, w, h):
        s.w, s.h = w, h
        r = random.Random(5)
        s.cell = cell = max(10, round(h / 40))
        s.cols = [dict(x=i * cell * 1.5, n=r.randint(1, 3), p=r.random(), tail=r.randint(8, 22))
                  for i in range(int(w // (cell * 1.5)) + 1) if r.random() < 0.55]
        s.rows = h // cell + 1
        s.seed = r.randrange(1 << 30)

    def draw(s, ctx, t):
        w, h, cell = s.w, s.h, s.cell
        fill_vgrad(ctx, w, h, [(0, INK), (1, hexc('#0d0e11'))])
        ctx.select_font_face('DejaVu Sans Mono', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
        ctx.set_font_size(cell * 0.82)
        tick = (int(round(t * FPS)) % FRAMES) // 4
        span = s.rows + 30
        for ci, c in enumerate(s.cols):
            hr = int(((t / LOOP) * c['n'] + c['p']) * span) % span
            for k in range(c['tail']):
                row = hr - k
                if row < 0 or row >= s.rows:
                    continue
                hv = (ci * 73856093) ^ (row * 19349663) ^ ((tick + ci * 5) // 3 * 83492791) ^ s.seed
                hv = (hv * 2654435761) & 0xFFFFFFFF
                if k == 0:
                    ctx.set_source_rgba(*CYAN[:3], 0.95)
                else:
                    ctx.set_source_rgba(1, 1, 1, 0.06 + 0.6 * (1 - k / c['tail']))
                ctx.move_to(c['x'], (row + 1) * cell)
                ctx.show_text(s.GLYPHS[(hv >> 8) % len(s.GLYPHS)])
        vignette(ctx, w, h, 0.5)


class Aurora:
    """Soft cyan-white aurora over grey mountains."""
    name, title = 'aurora', 'Aurora'

    def __init__(s, w, h):
        s.w, s.h = w, h
        r = random.Random(3)
        s.back = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.back)
        fill_vgrad(c, w, h, [(0, INK), (0.75, hexc('#121418')), (1, hexc('#16181c'))])
        for _ in range(380):
            c.set_source_rgba(1, 1, 1, r.random() ** 2 * 0.7)
            c.arc(r.uniform(0, w), r.uniform(0, h * 0.75), r.uniform(0.5, 1.4) * h / 1080, 0, TAU)
            c.fill()
        s.twinkle = [(r.uniform(0, w), r.uniform(0, h * 0.6), r.randint(1, 4), r.random()) for _ in range(30)]
        s.ribbons = [dict(base=r.uniform(0.22, 0.36), amp=r.uniform(0.04, 0.07), f=r.uniform(0.7, 1.4),
                          k=r.choice([1, -1]), p=r.random(), hgt=r.uniform(0.18, 0.28),
                          col=mix(CYAN, SNOW, r.uniform(0, 0.5)))
                     for _ in range(3)]
        s.front = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.front)
        for layer, (base, col) in enumerate([(0.76, '#1a1c21'), (0.86, '#0d0e11')]):
            c.move_to(0, h)
            x = 0
            while x < w:
                c.line_to(x, h * (base - r.uniform(0, 0.12 - layer * 0.04)))
                x += r.uniform(0.05, 0.10) * w
            c.line_to(w, h * (base - r.uniform(0, 0.12 - layer * 0.04)))
            c.line_to(w, h)
            c.close_path()
            c.set_source_rgba(*hexc(col))
            c.fill()

    def draw(s, ctx, t):
        w, h = s.w, s.h
        ctx.set_source_surface(s.back)
        ctx.paint()
        for x, y, k, p in s.twinkle:
            ctx.set_source_rgba(1, 1, 1, 0.25 + 0.55 * (0.5 + 0.5 * math.sin(ph(t, k, p))))
            ctx.arc(x, y, 1.6 * h / 1080, 0, TAU)
            ctx.fill()
        step = max(3, w // 320)
        ctx.save()
        ctx.set_antialias(cairo.ANTIALIAS_NONE)   # strips must not overlap, or seams show
        for rb in s.ribbons:
            col = rb['col']
            for x in range(0, w, step):
                u = x / w
                y = h * (rb['base'] + rb['amp'] * math.sin(TAU * u * rb['f'] + ph(t, rb['k'], rb['p']))
                         + rb['amp'] * 0.4 * math.sin(TAU * u * rb['f'] * 2.3 + ph(t, -2 * rb['k'], rb['p'])))
                a = 0.07 + 0.05 * math.sin(TAU * u * 3 + ph(t, 2, rb['p']))
                hh = h * rb['hgt']
                g = cairo.LinearGradient(0, y - hh, 0, y)
                g.add_color_stop_rgba(0, col[0], col[1], col[2], 0)
                g.add_color_stop_rgba(0.85, col[0], col[1], col[2], a)
                g.add_color_stop_rgba(1, col[0], col[1], col[2], 0)
                ctx.set_source(g)
                ctx.rectangle(x, int(y - hh), step, int(hh))
                ctx.fill()
        ctx.restore()
        ctx.set_source_surface(s.front)
        ctx.paint()


class Circuit:
    """A few clean traces with pulses of light running along them."""
    name, title = 'circuit', 'Circuit'

    def __init__(s, w, h):
        s.w, s.h = w, h
        r = random.Random(17)
        G = s.G = max(12, round(h / 22))
        s.static = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        c = cairo.Context(s.static)
        fill_vgrad(c, w, h, [(0, COAL), (1, INK)])
        s.traces = []
        dirs = [(1, 0), (0, 1), (1, 1), (1, -1)]
        for _ in range(26):
            x, y = r.randrange(w // G) * G, r.randrange(h // G) * G
            pts = [(x, y)]
            d = r.choice(dirs)
            for _ in range(r.randint(3, 7)):
                if r.random() < 0.5:
                    d = r.choice(dirs)
                n = r.randint(2, 6)
                x, y = x + d[0] * G * n, y + d[1] * G * n
                pts.append((x, y))
            segs, total = [], 0.0
            for a, b in zip(pts, pts[1:]):
                L = math.dist(a, b)
                segs.append((a, b, L))
                total += L
            s.traces.append(dict(segs=segs, total=total, col=CYAN if r.random() < 0.25 else SNOW,
                                 k=r.randint(1, 2), p=r.random()))
            c.set_source_rgba(1, 1, 1, 0.07)
            c.set_line_width(max(1.5, G / 10))
            c.set_line_join(cairo.LINE_JOIN_ROUND)
            c.move_to(*pts[0])
            for p in pts[1:]:
                c.line_to(*p)
            c.stroke()
            for p in (pts[0], pts[-1]):
                c.set_source_rgba(1, 1, 1, 0.22)
                c.arc(p[0], p[1], G / 6, 0, TAU)
                c.fill()
        s.vig = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        vignette(cairo.Context(s.vig), w, h, 0.55)

    def point_at(s, tr, d):
        for a, b, L in tr['segs']:
            if d <= L and L > 0:
                f = d / L
                return a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f
            d -= L
        return tr['segs'][-1][1]

    def draw(s, ctx, t):
        ctx.set_source_surface(s.static)
        ctx.paint()
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for tr in s.traces:
            pos = (((t / LOOP) * tr['k'] + tr['p']) % 1.0) * tr['total']
            col = tr['col']
            trail = s.G * 3
            prev = s.point_at(tr, max(0.0, pos - trail))
            steps = 10
            for i in range(1, steps + 1):
                d = max(0.0, pos - trail + trail * i / steps)
                cur = s.point_at(tr, d)
                ctx.set_source_rgba(col[0], col[1], col[2], 0.8 * i / steps)
                ctx.set_line_width(max(2.0, s.G / 7))
                ctx.move_to(*prev)
                ctx.line_to(*cur)
                ctx.stroke()
                prev = cur
            glow(ctx, prev[0], prev[1], s.G * 0.8, col, 0.3)
        ctx.set_source_surface(s.vig)
        ctx.paint()


SCENES = [GlassWaves, BlockWorld, NightCity, DataRain, Aurora, Circuit]
STILL_T = {'glass-waves': 3.0, 'block-world': 5.0, 'night-city': 2.0,
           'data-rain': 7.0, 'aurora': 6.0, 'circuit': 4.0}


def render_still(scene_cls, path, w, h):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    scene_cls(w, h).draw(cairo.Context(surf), STILL_T.get(scene_cls.name, 0.0))
    surf.write_to_png(path)


def render_live(scene_cls, path, w, h):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    scene = scene_cls(w, h)
    ff = subprocess.Popen(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgra',
                           '-s', f'{w}x{h}', '-r', str(FPS), '-i', '-',
                           '-c:v', 'libx264', '-preset', 'slow', '-crf', '24', '-tune', 'animation',
                           '-pix_fmt', 'yuv420p', '-movflags', '+faststart', path],
                          stdin=subprocess.PIPE)
    for f in range(FRAMES):
        ctx.save()
        ctx.set_operator(cairo.OPERATOR_SOURCE)
        ctx.set_source_rgba(0, 0, 0, 1)
        ctx.paint()
        ctx.restore()
        scene.draw(ctx, f / FPS)
        surf.flush()
        ff.stdin.write(bytes(surf.get_data()))
    ff.stdin.close()
    if ff.wait() != 0:
        sys.exit(f'ffmpeg failed for {scene_cls.name}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('outdir')
    ap.add_argument('--live', action='store_true')
    ap.add_argument('--only')
    ap.add_argument('--still-size', default='2560x1440')
    ap.add_argument('--live-size', default='1920x1080')
    a = ap.parse_args()
    sw, sh = map(int, a.still_size.split('x'))
    lw, lh = map(int, a.live_size.split('x'))
    os.makedirs(a.outdir, exist_ok=True)
    index = []
    for sc in SCENES:
        if a.only and sc.name != a.only:
            continue
        print(f'still {sc.name}', flush=True)
        render_still(sc, os.path.join(a.outdir, f'{sc.name}.png'), sw, sh)
        entry = {'id': sc.name, 'title': sc.title, 'still': f'{sc.name}.png'}
        if a.live:
            print(f'live  {sc.name}', flush=True)
            render_live(sc, os.path.join(a.outdir, f'{sc.name}.mp4'), lw, lh)
            entry['live'] = f'{sc.name}.mp4'
        index.append(entry)
    with open(os.path.join(a.outdir, 'wallpapers.json'), 'w') as fh:
        json.dump(index, fh, indent=1)


if __name__ == '__main__':
    main()
