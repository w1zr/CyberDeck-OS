"""cdstyle: the shared look of CyberDeck's own GTK 4 apps (Text, Photos, Player, Monitor).

    import sys; sys.path.insert(0, "/usr/local/lib/cyberdeck"); import cdstyle
    cdstyle.setup(APP_CSS)            # in Adw.Application.do_startup: dark, base CSS, theme accent
    cdstyle.crumb("cyberdeck://text/~/notes.md")    # the mono path line
    cdstyle.glyph_button(cdstyle.G["save"], "Save (Ctrl+S)", callback)

Same look as CyberDeck Settings: dark, JetBrainsMono Nerd Font symbols, cut corners
(6px 18px 6px 18px), accent edges, mono "// HEADINGS". The accent comes from the theme's
~/.config/cyberdeck/colors.css and follows theme changes while the app is open.
"""
import os

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, Gtk, Pango, PangoCairo  # noqa: E402

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
STATE = os.path.join(CFG, "cyberdeck")
COLORS = os.path.join(STATE, "colors.css")
MONO = "JetBrainsMono Nerd Font"

# the theme's colours as (r, g, b) 0..1, for Cairo drawing; setup() and theme changes update them
ACCENT_RGB = (0.43, 0.66, 1.0)
COLORS_HEX = {"bg": "#0e1014", "bg-alt": "#181b22", "fg": "#e8eaf0", "fg-dim": "#7c8494",
              "accent": "#6ea8ff", "accent-fg": "#0b1020", "urgent": "#ff5c7a"}
_listeners = []

# Nerd Font symbols shared by the apps (Font Awesome range of JetBrainsMono Nerd Font)
G = {
    "open": "", "save": "", "new": "", "close": "", "search": "",
    "replace": "", "undo": "", "redo": "", "menu": "", "wrap": "",
    "zoom_in": "", "zoom_out": "", "fit": "", "unfit": "",
    "rotate_l": "", "rotate_r": "", "prev": "", "next": "",
    "fullscreen": "", "wallpaper": "", "image": "", "trash": "",
    "play": "", "pause": "", "stop": "", "back": "", "forward": "",
    "skip_back": "", "skip_fwd": "", "volume": "", "volume_low": "",
    "mute": "", "list": "", "film": "", "music": "", "cc": "",
    "repeat": "", "shuffle": "", "cpu": "", "memory": "\U000f035b",
    "disk": "", "network": "", "gpu": "", "process": "", "kill": "",
    "file": "", "code": "", "folder": "", "info": "", "warn": "",
    "clock": "", "up": "", "down": "", "check": "", "slides": "",
}

BASE_CSS = f"""
/* cdstyle: shared by CyberDeck Text, Photos, Player and Monitor */
.cd-brand {{ font-family: "{MONO}"; font-size: 7pt; font-weight: 800; letter-spacing: 2px;
             color: @accent_color; }}
.cd-crumb {{ font-family: "{MONO}"; font-size: 8.5pt; font-weight: 600; color: @accent_color;
             opacity: 0.85; }}
.cd-title {{ font-size: 19pt; font-weight: 800; }}
.cd-title-glyph {{ font-family: "{MONO}"; font-size: 17pt; color: @accent_color; }}
.cd-sub {{ opacity: 0.6; font-size: 9pt; }}
.cd-rule {{ min-height: 2px; margin-top: 6px;
            background: linear-gradient(90deg, @accent_bg_color 0px, @accent_bg_color 56px,
                                        alpha(@window_fg_color, 0.08) 56px); }}
.cd-g {{ font-family: "{MONO}"; font-size: 11pt; color: @accent_color; }}
.cd-mono {{ font-family: "{MONO}"; font-size: 8.5pt; }}
.cd-dim {{ opacity: 0.6; }}
.cd-gbtn {{ font-family: "{MONO}"; font-size: 11pt; min-width: 32px; min-height: 30px; padding: 0 4px;
            border-radius: 4px 10px 4px 10px; }}
.cd-gbtn.cd-on {{ background: alpha(@accent_bg_color, 0.22); color: @accent_color; }}
.cd-gbtn.cd-big {{ font-size: 15pt; min-width: 44px; min-height: 40px; border-radius: 6px 16px 6px 16px; }}
.cd-gbtn.cd-accent {{ background: @accent_bg_color; color: @accent_fg_color; }}
.cd-card {{ border-radius: 6px 18px 6px 18px; border: 1px solid alpha(@accent_bg_color, 0.16);
            background-color: alpha(@window_fg_color, 0.035); }}
.cd-card-head {{ font-family: "{MONO}"; font-size: 8pt; font-weight: 700; letter-spacing: 1px;
                 color: @accent_color; }}
.cd-chip {{ font-family: "{MONO}"; font-size: 8pt; background: alpha(@window_fg_color, 0.07);
            border-radius: 3px 9px 3px 9px; padding: 2px 9px; }}
.cd-status {{ font-family: "{MONO}"; font-size: 8pt; padding: 3px 10px;
              background: alpha(@window_fg_color, 0.035);
              border-top: 1px solid alpha(@accent_bg_color, 0.18); }}
.cd-status label {{ font-family: "{MONO}"; font-size: 8pt; }}
.cd-bar {{ padding: 4px 8px; }}
.cd-entry {{ border-radius: 4px 12px 4px 12px; }}
.cd-panel {{ border-radius: 6px 18px 6px 18px; border: 1px solid alpha(@accent_bg_color, 0.30);
             background: alpha(@window_bg_color, 0.92); padding: 6px 8px; }}
.cd-osd {{ border-radius: 6px 18px 6px 18px; border: 1px solid alpha(@accent_bg_color, 0.30);
           background: alpha(black, 0.72); color: white; padding: 6px 10px; }}
.cd-osd .cd-gbtn {{ color: white; }}
.cd-scale trough {{ min-height: 4px; border-radius: 2px; background: alpha(@window_fg_color, 0.12); }}
.cd-scale highlight {{ background: @accent_bg_color; border-radius: 2px; }}
.cd-scale slider {{ min-width: 12px; min-height: 12px; margin: -5px; background: @accent_bg_color;
                    border-radius: 3px 6px 3px 6px; box-shadow: none; border: none; }}
.cd-list > row {{ border-radius: 3px 10px 3px 10px; margin: 1px 4px; }}
.cd-list > row:selected {{ background: alpha(@accent_bg_color, 0.20); color: @accent_color;
                          box-shadow: inset 3px 0 0 @accent_bg_color; }}
tabbar .box {{ background: transparent; }}
tabbar tab {{ border-radius: 4px 12px 4px 12px; }}
tabbar tab:selected {{ background: alpha(@accent_bg_color, 0.16); color: @accent_color; }}
.cd-dialog .boxed-list, .cd-page .boxed-list {{ border-radius: 6px 18px 6px 18px;
            border: 1px solid alpha(@accent_bg_color, 0.16);
            background-color: alpha(@window_fg_color, 0.035); box-shadow: none; }}
.cd-dialog preferencesgroup label.heading, .cd-page preferencesgroup label.heading {{
            font-family: "{MONO}"; font-size: 8.5pt; letter-spacing: 1px; color: @accent_color; }}
.cd-empty-glyph {{ font-family: "{MONO}"; font-size: 40pt; color: @accent_color; opacity: 0.5; }}
"""

_accent_provider = None
_monitor = None


def read_colors():
    """The theme's colours from ~/.config/cyberdeck/colors.css (@define-color name #hex;)."""
    colors = dict(COLORS_HEX)
    try:
        with open(COLORS, encoding="utf-8") as f:
            for line in f:
                parts = line.strip().rstrip(";").split()
                if len(parts) == 3 and parts[0] == "@define-color":
                    colors[parts[1]] = parts[2]
    except OSError:
        pass
    return colors


def hex_rgb(h, fallback=(0.43, 0.66, 1.0)):
    try:
        h = h.lstrip("#")
        return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    except (ValueError, AttributeError):
        return fallback


def load_theme_colors():
    """Use the CyberDeck theme's accent instead of libadwaita's blue."""
    global _accent_provider, ACCENT_RGB, COLORS_HEX
    COLORS_HEX = read_colors()
    a, afg = COLORS_HEX["accent"], COLORS_HEX.get("accent-fg", "#000000")
    ACCENT_RGB = hex_rgb(a)
    css = (f"@define-color accent_bg_color {a}; @define-color accent_color {a}; "
           f"@define-color accent_fg_color {afg}; "
           f":root {{ --accent-bg-color: {a}; --accent-color: {a}; --accent-fg-color: {afg}; }}")
    display = Gdk.Display.get_default()
    if _accent_provider is not None:
        Gtk.StyleContext.remove_provider_for_display(display, _accent_provider)
    _accent_provider = Gtk.CssProvider()
    _accent_provider.load_from_string(css)
    Gtk.StyleContext.add_provider_for_display(display, _accent_provider,
                                              Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 1)
    for fn in list(_listeners):
        fn()


def on_theme_change(fn):
    """Call fn() after the accent changes (e.g. to redraw Cairo graphs)."""
    _listeners.append(fn)


def setup(app_css=""):
    """Dark style, the shared CSS plus the app's own, and the theme accent (followed live)."""
    global _monitor
    Adw.StyleManager.get_default().set_color_scheme(Adw.ColorScheme.FORCE_DARK)
    css = Gtk.CssProvider()
    css.load_from_string(BASE_CSS + app_css)
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), css,
                                              Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    load_theme_colors()
    try:
        _monitor = Gio.File.new_for_path(COLORS).monitor_file(Gio.FileMonitorFlags.NONE, None)
        _monitor.connect("changed", lambda *_a: load_theme_colors())
    except Exception:  # noqa: BLE001  (no colors.css folder: keep the default accent)
        _monitor = None


def label(text, css=None, xalign=None, **kw):
    w = Gtk.Label(label=text, **kw)
    if xalign is not None:
        w.set_xalign(xalign)
    for c in (css or "").split():
        w.add_css_class(c)
    return w


def glyph(g, css="cd-g"):
    return label(g, css)


class GlyphIcon(Gtk.DrawingArea):
    """A Nerd Font symbol drawn optically centred. Each symbol sits off-centre in its own text box
    (side bearings, baseline), so a centred Gtk.Label looks pushed left, right, up or down inside a
    round or tiled button. This centres the symbol's visible (ink) shape. Colour comes from CSS
    (`color:`), so :hover, .cd-on etc. still work. Change the symbol with set_text()."""

    def __init__(self, text, px=15, box=None, css=None):
        box = box or px + 9
        super().__init__(content_width=box, content_height=box, valign=Gtk.Align.CENTER,
                         halign=Gtk.Align.CENTER, can_target=False)
        self.text, self.px = text, px
        if css:
            for c in css.split():
                self.add_css_class(c)
        self.set_draw_func(self._draw)

    def set_text(self, text):
        if text != self.text:
            self.text = text
            self.queue_draw()

    def _draw(self, _area, cr, w, h):
        layout = self.create_pango_layout(self.text)
        layout.set_font_description(Pango.FontDescription.from_string(f"{MONO} {self.px}px"))
        ink, _logical = layout.get_pixel_extents()
        c = self.get_color()
        cr.set_source_rgba(c.red, c.green, c.blue, c.alpha)
        cr.move_to(round((w - ink.width) / 2 - ink.x), round((h - ink.height) / 2 - ink.y))
        PangoCairo.show_layout(cr, layout)


def glyph_icon(g, px=15, box=None, css=None):
    return GlyphIcon(g, px, box, css)


def _glyph_px(css):
    return 20 if "cd-big" in css.split() else 15


def glyph_button(g, tooltip, callback=None, css=""):
    """A flat button with one optically centred Nerd Font symbol, cut corners and a tooltip.
    Change its symbol with set_glyph(button, g), not set_label()."""
    b = Gtk.Button(tooltip_text=tooltip)
    b._glyph = GlyphIcon(g, _glyph_px(css))
    b.set_child(b._glyph)
    b.add_css_class("flat")
    b.add_css_class("cd-gbtn")
    for c in css.split():
        b.add_css_class(c)
    if callback is not None:
        b.connect("clicked", lambda *_a: callback())
    return b


def glyph_toggle(g, tooltip, active=False, callback=None, css=""):
    b = Gtk.ToggleButton(tooltip_text=tooltip, active=active)
    b._glyph = GlyphIcon(g, _glyph_px(css))
    b.set_child(b._glyph)
    b.add_css_class("flat")
    b.add_css_class("cd-gbtn")
    for c in css.split():
        b.add_css_class(c)
    if callback is not None:
        b.connect("toggled", lambda btn: callback(btn.get_active()))
    return b


def glyph_menu_button(g, tooltip, popover=None, menu_model=None, css=""):
    """A Gtk.MenuButton with a centred symbol (popover or menu model)."""
    b = Gtk.MenuButton(tooltip_text=tooltip)
    b._glyph = GlyphIcon(g, _glyph_px(css))
    b.set_child(b._glyph)
    if popover is not None:
        b.set_popover(popover)
    if menu_model is not None:
        b.set_menu_model(menu_model)
    b.add_css_class("flat")
    b.add_css_class("cd-gbtn")
    for c in css.split():
        b.add_css_class(c)
    return b


def set_glyph(button, g):
    """Change the symbol of a glyph_button / glyph_toggle / glyph_menu_button."""
    icon = getattr(button, "_glyph", None)
    if icon is not None:
        icon.set_text(g)
    else:
        button.set_label(g)


def crumb(path=""):
    """The mono cyberdeck:// path line; update it with set_label()."""
    return label(path, "cd-crumb", xalign=0, ellipsize=3)   # Pango.EllipsizeMode.END


def pretty_path(path):
    """/home/me/x -> ~/x for the path line."""
    if path and path.startswith(HOME + os.sep):
        return "~" + path[len(HOME):]
    return path or ""


def brand():
    return label("CYBERDECK", "cd-brand")


def heading(g, title, sub="", path=""):
    """A cyberdeck:// path, a symbol and a big title, a subtitle, an accent rule."""
    box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
    if path:
        box.append(crumb(path))
    line = Gtk.Box(spacing=10)
    line.append(label(g, "cd-title-glyph"))
    line.append(label(title, "cd-title", xalign=0))
    box.append(line)
    if sub:
        box.append(label(sub, "cd-sub", xalign=0, wrap=True))
    rule = Gtk.Box()
    rule.add_css_class("cd-rule")
    box.append(rule)
    return box


def human_size(n):
    n = float(n)
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if abs(n) < 1024 or unit == "TB":
            return f"{n:.0f} {unit}" if unit == "B" else f"{n:.1f} {unit}"
        n /= 1024
    return f"{n:.1f} TB"


def confirm(parent, heading_text, body, action_label, callback, destructive=True):
    """An Adw.AlertDialog: Cancel / action. callback() runs only when the action is chosen."""
    d = Adw.AlertDialog(heading=heading_text, body=body)
    d.add_response("cancel", "Cancel")
    d.add_response("ok", action_label)
    d.set_response_appearance("ok", Adw.ResponseAppearance.DESTRUCTIVE if destructive
                              else Adw.ResponseAppearance.SUGGESTED)
    d.set_default_response("cancel")
    d.set_close_response("cancel")
    d.connect("response", lambda _d, r: callback() if r == "ok" else None)
    d.present(parent)
    return d
