#!/usr/bin/env python3
"""Render the CyberDeck GRUB theme pictures: background.png (dark gradient with the CyberDeck
mark and name) and select_c.png (the blue selection bar). Original artwork.

    render.py OUTDIR
    render.py --syslinux FILE      640x480 splash for the live USB's BIOS menu
"""
import math
import os
import sys

import cairo

W, H = 1920, 1080


def mark(c, cx, cy, s):
    """The CyberDeck mark "Signal": two nested circuit-trace C's ending in solder pads (same shape
    as branding/logo-mark.svg). s = overall height."""
    c.save()
    c.translate(cx, cy)
    c.scale(s / 200, s / 200)
    c.translate(-131, -128)                         # the mark's centre in its 256 box
    c.set_source_rgb(0.431, 0.659, 1.0)             # #6ea8ff
    c.set_line_width(18)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for pts in (((196, 44), (92, 44), (48, 88), (48, 168), (92, 212), (196, 212)),
                ((168, 96), (118, 96), (98, 116), (98, 140), (118, 160), (168, 160))):
        c.move_to(*pts[0])
        for p in pts[1:]:
            c.line_to(*p)
        c.stroke()
    for x, y, r in ((198, 44, 16), (198, 212, 16), (170, 96, 14), (170, 160, 14)):
        c.arc(x, y, r, 0, 2 * math.pi)
        c.fill()
    c.restore()


def background(path):
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    c = cairo.Context(surf)
    g = cairo.RadialGradient(W / 2, H * 0.30, 40, W / 2, H * 0.5, W * 0.75)
    g.add_color_stop_rgb(0, 0.075, 0.086, 0.110)
    g.add_color_stop_rgb(1, 0.020, 0.024, 0.031)
    c.set_source(g)
    c.paint()
    mark(c, W / 2, H * 0.28, 150)
    c.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    c.set_font_size(40)
    t = "CyberDeck OS"
    e = c.text_extents(t)
    c.set_source_rgb(0.96, 0.96, 0.96)
    c.move_to(W / 2 - e.x_advance / 2, H * 0.28 + 140)
    c.show_text(t)
    surf.write_to_png(path)


def select_bar(path):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, 8, 8)
    c = cairo.Context(surf)
    c.set_source_rgb(0.431, 0.659, 1.0)
    c.paint()
    surf.write_to_png(path)


def terminal_box(outdir):
    # plain dark box for GRUB's command line / edit screen
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, 8, 8)
    c = cairo.Context(surf)
    c.set_source_rgba(0.051, 0.063, 0.082, 0.95)
    c.paint()
    for part in ("c", "n", "s", "e", "w", "ne", "nw", "se", "sw"):
        surf.write_to_png(os.path.join(outdir, f"terminal_{part}.png"))


def syslinux_splash(path):
    """640x480 background for the live USB's BIOS boot menu (the menu box sits in the middle)."""
    w, h = 640, 480
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    c = cairo.Context(surf)
    g = cairo.RadialGradient(w / 2, h * 0.2, 10, w / 2, h * 0.5, w * 0.8)
    g.add_color_stop_rgb(0, 0.075, 0.086, 0.110)
    g.add_color_stop_rgb(1, 0.020, 0.024, 0.031)
    c.set_source(g)
    c.paint()
    mark(c, w / 2, 62, 64)
    surf.write_to_png(path)


def main():
    if sys.argv[1:2] == ["--syslinux"]:
        syslinux_splash(sys.argv[2])
        return
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    background(os.path.join(out, "background.png"))
    select_bar(os.path.join(out, "select_c.png"))
    terminal_box(out)


if __name__ == "__main__":
    main()
