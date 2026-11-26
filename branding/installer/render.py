#!/usr/bin/env python3
"""Render CyberDeck installer art: the welcome image and the slideshow shown while installing.
Original artwork in CyberDeck's minimal black-and-white style.

    render.py OUTDIR
"""
import math
import os
import sys

import cairo

W, H = 1600, 900          # drawing coordinates
SCALE = 0.6               # slides are saved at 960x540: Calamares shows them unscaled
TAU = math.tau

SLIDES = [
    ('Welcome to CyberDeck OS', 'Fast, dark and minimal. Built on Arch Linux,\nalways up to date with pacman.', 'prompt'),
    ('Make it yours', 'Colour themes, glass blur and your own wallpapers.\nSuper+T changes the theme, Super+W the wallpaper.', 'layers'),
    ('Tiling, made calm', 'Hyprland with gaps, rounded corners and smooth motion.\nSuper+Enter opens a terminal, Super+Space finds apps.', 'grid'),
    ('Arch underneath', "Everything comes from Arch's official repositories.\nAdd software any time with  sudo pacman -S <name>.", 'play'),
    ('Yours alone', 'No tracking and no ads. Your password protects\nyour account at every sign-in.', 'shield'),
]


def bg(c):
    g = cairo.RadialGradient(W * 0.5, H * 0.42, H * 0.1, W * 0.5, H * 0.5, W * 0.75)
    g.add_color_stop_rgb(0, 0.09, 0.094, 0.106)
    g.add_color_stop_rgb(1, 0.03, 0.03, 0.04)
    c.set_source(g)
    c.paint()
    c.set_source_rgba(1, 1, 1, 0.05)
    for x in range(48, W, 96):
        for y in range(48, H, 96):
            c.arc(x, y, 2, 0, TAU)
            c.fill()


def mark(c, cx, cy, s):
    """The CyberDeck mark: three fanned cards (a deck), the front one amber with a >_ prompt.
    s = overall height. Same shape as branding/logo-mark.svg."""
    def card(deg):
        c.save()
        c.translate(-70, 50); c.rotate(math.radians(deg)); c.translate(70, -50)
        r, x, y, w, h = 20, -70, -50, 140, 100
        c.new_sub_path()
        c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
        c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
        c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
        c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
        c.close_path()
    c.save()
    c.translate(cx, cy)
    c.scale(s / 160, s / 160)
    c.translate(-4, -10)
    for deg, a in ((16, 0.30), (6, 0.62)):
        card(deg); c.set_source_rgba(1, 1, 1, a); c.fill(); c.restore()
    card(-6)
    c.set_source_rgb(0.910, 0.690, 0.361)          # #e8b05c
    c.fill()
    ink = (0.090, 0.067, 0.039)                     # #17110a
    c.set_source_rgb(*ink)
    c.set_line_width(15)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(-42, -20); c.line_to(-18, 2); c.line_to(-42, 24)
    c.stroke()
    c.move_to(1, 22); c.line_to(27, 22)
    c.set_line_width(14)
    c.stroke()
    c.restore()                                     # card(-6)
    c.restore()


def rr(c, x, y, w, h, r):
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -TAU / 4, 0)
    c.arc(x + w - r, y + h - r, r, 0, TAU / 4)
    c.arc(x + r, y + h - r, r, TAU / 4, TAU / 2)
    c.arc(x + r, y + r, r, TAU / 2, TAU * 3 / 4)
    c.close_path()


def icon(c, kind, cx, cy, s):
    c.save()
    c.translate(cx, cy)
    c.set_source_rgba(1, 1, 1, 0.92)
    c.set_line_width(s * 0.06)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    if kind == 'prompt':
        mark(c, 0, 0, s)
    elif kind == 'layers':
        for i, a in enumerate((0.35, 0.6, 0.95)):
            c.set_source_rgba(1, 1, 1, a)
            y = -s * 0.3 + i * s * 0.22
            c.move_to(-s * 0.45, y); c.line_to(0, y - s * 0.18); c.line_to(s * 0.45, y)
            c.line_to(0, y + s * 0.18); c.close_path(); c.stroke()
    elif kind == 'grid':
        for i in range(2):
            for j in range(2):
                c.set_source_rgba(1, 1, 1, 0.95 if (i + j) % 2 == 0 else 0.45)
                rr(c, -s * 0.42 + i * s * 0.46, -s * 0.42 + j * s * 0.46, s * 0.38, s * 0.38, s * 0.07)
                c.fill()
    elif kind == 'shield':
        c.move_to(0, -s * 0.45); c.curve_to(s * 0.3, -s * 0.35, s * 0.42, -s * 0.33, s * 0.42, -s * 0.3)
        c.curve_to(s * 0.42, s * 0.1, s * 0.25, s * 0.35, 0, s * 0.48)
        c.curve_to(-s * 0.25, s * 0.35, -s * 0.42, s * 0.1, -s * 0.42, -s * 0.3)
        c.curve_to(-s * 0.42, -s * 0.33, -s * 0.3, -s * 0.35, 0, -s * 0.45); c.stroke()
        c.move_to(-s * 0.15, 0); c.line_to(-s * 0.02, s * 0.13); c.line_to(s * 0.2, -s * 0.12); c.stroke()
    elif kind == 'play':
        c.arc(0, 0, s * 0.45, 0, TAU); c.stroke()
        c.move_to(-s * 0.12, -s * 0.2); c.line_to(s * 0.22, 0); c.line_to(-s * 0.12, s * 0.2)
        c.close_path(); c.fill()
    c.restore()


def text(c, s, x, y, size, weight, alpha, center=False):
    c.select_font_face('Inter', cairo.FONT_SLANT_NORMAL, weight)
    c.set_font_size(size)
    c.set_source_rgba(0.96, 0.96, 0.96, alpha)
    for i, line in enumerate(s.split('\n')):
        ext = c.text_extents(line)
        c.move_to(x - ext.x_advance / 2 if center else x, y + i * size * 1.45)
        c.show_text(line)


def slide(path, title, body, kind, index, count):
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, round(W * SCALE), round(H * SCALE))
    c = cairo.Context(surf)
    c.scale(SCALE, SCALE)
    bg(c)
    # glass card
    c.set_source_rgba(1, 1, 1, 0.045)
    rr(c, 120, 150, W - 240, H - 300, 36); c.fill()
    c.set_source_rgba(1, 1, 1, 0.10); c.set_line_width(2)
    rr(c, 120, 150, W - 240, H - 300, 36); c.stroke()
    icon(c, kind, 380, H / 2, 200)
    text(c, title, 600, H / 2 - 50, 64, cairo.FONT_WEIGHT_BOLD, 1.0)
    text(c, body, 602, H / 2 + 30, 30, cairo.FONT_WEIGHT_NORMAL, 0.72)
    for i in range(count):    # progress dots
        c.set_source_rgba(1, 1, 1, 0.9 if i == index else 0.25)
        rr(c, W / 2 - count * 18 + i * 36, H - 110, 24 if i == index else 12, 12, 6); c.fill()
    surf.write_to_png(path)


def welcome(path):
    w, h = 1200, 560
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    c = cairo.Context(surf)
    g = cairo.RadialGradient(w / 2, h * 0.42, 40, w / 2, h * 0.45, h * 0.5)
    g.add_color_stop_rgb(0, 0.10, 0.105, 0.12)
    g.add_color_stop_rgb(1, 0x10 / 255, 0x11 / 255, 0x14 / 255)   # fades into the installer's #101114
    c.set_source(g); c.paint()
    mark(c, w / 2, h * 0.40, 170)
    c.select_font_face('Inter', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    c.set_font_size(54)
    t = 'CyberDeck OS'
    e = c.text_extents(t)
    c.set_source_rgb(0.96, 0.96, 0.96)
    c.move_to(w / 2 - e.x_advance / 2, h * 0.78); c.show_text(t)
    surf.write_to_png(path)


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    welcome(os.path.join(out, 'welcome.png'))
    for i, (t, b, k) in enumerate(SLIDES):
        slide(os.path.join(out, f'slide{i + 1}.png'), t, b, k, i, len(SLIDES))


if __name__ == '__main__':
    main()
