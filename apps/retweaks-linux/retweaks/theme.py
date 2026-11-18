"""Theme tokens (same names and colors as RETWEAKS on Windows) turned into GTK CSS."""

import base64
import json
import re

from gi.repository import Gdk, Gtk

FULL_THEMES = {
    "Super Black": {"bg": "#000000", "sidebar": "#000000", "card": "#0a0a0a", "card_hover": "#141414",
                    "input": "#101010", "border": "#1f1f1f", "text": "#f2f2f2", "subtext": "#a3a3a3",
                    "muted": "#6b6b6b", "good": "#3fb950", "warn": "#d29922", "bad": "#f85149",
                    "accent": "#a3a3a3"},
    "Galaxy": {"bg": "#0c0a1d", "sidebar": "#100d24", "card": "#171334", "card_hover": "#1e1940",
               "input": "#1d1840", "border": "#2b2452", "text": "#eeebff", "subtext": "#aaa4d8",
               "muted": "#726c9f", "good": "#4ade80", "warn": "#fbbf24", "bad": "#f87171",
               "accent": "#8b5cf6"},
    "Ocean": {"bg": "#0a1220", "sidebar": "#0d1628", "card": "#111d33", "card_hover": "#16243d",
              "input": "#15233d", "border": "#1f3050", "text": "#e6f0ff", "subtext": "#9db2cf",
              "muted": "#647a99", "good": "#34d399", "warn": "#fbbf24", "bad": "#f87171",
              "accent": "#22d3ee"},
    "Ember": {"bg": "#120e0c", "sidebar": "#17120f", "card": "#1e1814", "card_hover": "#261f1a",
              "input": "#251d18", "border": "#352820", "text": "#f5ece6", "subtext": "#c2ad9f",
              "muted": "#857266", "good": "#4ade80", "warn": "#facc15", "bad": "#f87171",
              "accent": "#f97316"},
    "Forest": {"bg": "#0b120f", "sidebar": "#0e1713", "card": "#131e19", "card_hover": "#18261f",
               "input": "#17251f", "border": "#22342b", "text": "#e7f3ec", "subtext": "#a1b9ad",
               "muted": "#677d72", "good": "#4ade80", "warn": "#fbbf24", "bad": "#f87171",
               "accent": "#10b981"},
    "Light": {"bg": "#f4f5f7", "sidebar": "#eceef1", "card": "#ffffff", "card_hover": "#f0f2f5",
              "input": "#e9ecf0", "border": "#d6dae0", "text": "#16181c", "subtext": "#4b5260",
              "muted": "#7a8190", "good": "#15803d", "warn": "#a16207", "bad": "#b91c1c",
              "accent": "#4b5563", "light": True},
}
BASE = {"bg": "#0f1115", "sidebar": "#13161b", "card": "#171a20", "card_hover": "#1c2027", "input": "#1b1f26",
        "border": "#262b33", "text": "#e8eaed", "subtext": "#9aa0a6", "muted": "#6b717a", "good": "#3fb950",
        "warn": "#d29922", "bad": "#f85149"}
ACCENTS = {"Midnight": "#8b95a5", "Pink": "#e91e63", "Blue": "#3b82f6", "Purple": "#a855f7", "Red": "#ef4444",
           "Green": "#22c55e", "Cyan": "#06b6d4"}
THEMES = {name: {**BASE, "accent": a} for name, a in ACCENTS.items()}
THEMES.update(FULL_THEMES)

EDITABLE = [("bg", "Background"), ("sidebar", "Sidebar"), ("card", "Cards"), ("border", "Borders"),
            ("text", "Text"), ("subtext", "Secondary text"), ("accent", "Accent"),
            ("good", "Good"), ("warn", "Warning"), ("bad", "Error")]
SHARE_PREFIX = "RET1-"
OLD_PREFIXES = ("RYT1-",)
HEX = re.compile(r"^#[0-9a-fA-F]{6}$")

_provider = None
current = dict(FULL_THEMES["Super Black"])


def _mix(a, b, t):
    a, b = a.lstrip("#"), b.lstrip("#")
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(ca, cb))


def palette(name, custom=None, accent=""):
    custom = custom or {}
    if name in custom:
        p = complete(custom[name])
    else:
        p = dict(THEMES.get(name) or THEMES["Super Black"])
    if accent and HEX.match(accent):
        p["accent"] = accent.lower()
    return p


def complete(colors):
    """Fills the derived colors of a theme-maker theme from its 10 editable ones."""
    p = {k: colors[k] for k, _ in EDITABLE}
    light = int(p["bg"][1:3], 16) + int(p["bg"][3:5], 16) + int(p["bg"][5:7], 16) > 382
    p["card_hover"] = _mix(p["card"], p["text"], 0.05)
    p["input"] = _mix(p["card"], p["text"], 0.04)
    p["muted"] = _mix(p["subtext"], p["bg"], 0.35)
    p["light"] = light
    return p


def share_code(name, colors):
    raw = json.dumps({"name": name, "colors": {k: colors[k] for k, _ in EDITABLE}}).encode()
    return SHARE_PREFIX + base64.urlsafe_b64encode(raw).decode()


def from_code(code):
    code = code.strip()
    for pre in (SHARE_PREFIX,) + OLD_PREFIXES:
        if code.startswith(pre):
            body = code[len(pre):]
            break
    else:
        raise ValueError("A theme code starts with RET1-.")
    try:
        data = json.loads(base64.urlsafe_b64decode(body + "=" * (-len(body) % 4)))
        name = " ".join(str(data["name"]).split())[:30]
        colors = {k: str(data["colors"][k]).lower() for k, _ in EDITABLE}
    except Exception:
        raise ValueError("That theme code couldn't be read.")
    if not name or not all(HEX.match(v) for v in colors.values()):
        raise ValueError("That theme code has invalid colors.")
    return name, colors


def css(p):
    return f"""
    window, .rt-bg {{ background-color: {p['bg']}; color: {p['text']}; }}
    .rt-sidebar {{ background-color: {p['sidebar']}; border-right: 1px solid {p['border']}; }}
    .rt-sidebar row {{ border-radius: 8px; margin: 1px 8px; padding: 6px 10px; color: {p['subtext']}; }}
    .rt-sidebar row:hover {{ background-color: {p['card_hover']}; color: {p['text']}; }}
    .rt-sidebar row:selected {{ background-color: {p['card']}; color: {p['text']};
        box-shadow: inset 3px 0 0 {p['accent']}; }}
    .rt-group {{ color: {p['muted']}; font-size: 8pt; font-weight: bold; margin: 12px 18px 4px 18px; }}
    .rt-brand {{ font-size: 15pt; font-weight: bold; color: {p['text']}; }}
    .rt-title {{ font-size: 18pt; font-weight: bold; color: {p['text']}; }}
    .rt-sub {{ color: {p['subtext']}; }}
    .rt-muted {{ color: {p['muted']}; font-size: 9pt; }}
    .rt-card {{ background-color: {p['card']}; border: 1px solid {p['border']}; border-radius: 12px; padding: 14px; }}
    .rt-card-title {{ font-weight: bold; font-size: 11pt; color: {p['text']}; }}
    .rt-big {{ font-size: 20pt; font-weight: bold; color: {p['text']}; }}
    .rt-good {{ color: {p['good']}; }} .rt-warn {{ color: {p['warn']}; }} .rt-bad {{ color: {p['bad']}; }}
    .rt-accent {{ color: {p['accent']}; }}
    button {{ background-image: none; background-color: {p['input']}; color: {p['text']};
        border: 1px solid {p['border']}; border-radius: 8px; padding: 5px 12px; box-shadow: none; text-shadow: none; }}
    button:hover {{ background-color: {p['card_hover']}; border-color: {p['accent']}; }}
    button:active {{ background-color: {p['border']}; }}
    button:disabled {{ color: {p['muted']}; }}
    button.rt-primary {{ background-color: {p['accent']}; color: {p['bg'] if not p.get('light') else '#ffffff'};
        border-color: {p['accent']}; font-weight: bold; }}
    button.rt-danger {{ color: {p['bad']}; }}
    entry, spinbutton, combobox button, textview text, textview {{ background-color: {p['input']}; color: {p['text']};
        border-color: {p['border']}; border-radius: 6px; }}
    entry {{ border: 1px solid {p['border']}; padding: 4px 8px; background-image: none; }}
    entry:focus {{ border-color: {p['accent']}; }}
    progressbar trough {{ background-color: {p['input']}; border: none; border-radius: 4px; min-height: 6px; }}
    progressbar progress {{ background-color: {p['accent']}; border: none; border-radius: 4px; min-height: 6px; }}
    scale trough {{ background-color: {p['input']}; }} scale highlight {{ background-color: {p['accent']}; }}
    switch {{ background-color: {p['input']}; border-color: {p['border']}; }}
    switch:checked {{ background-color: {p['accent']}; }}
    treeview, treeview.view {{ background-color: {p['card']}; color: {p['text']}; }}
    treeview:selected {{ background-color: {p['card_hover']}; color: {p['text']}; }}
    treeview header button {{ background-color: {p['card']}; color: {p['subtext']}; border-radius: 0; }}
    scrolledwindow, viewport {{ background-color: transparent; border: none; }}
    list, row {{ background-color: transparent; }}
    .rt-topbar {{ border-bottom: 1px solid {p['border']}; }}
    .rt-status {{ color: {p['subtext']}; font-size: 9pt; }}
    tooltip {{ background-color: {p['card']}; color: {p['text']}; border: 1px solid {p['border']}; }}
    """


def apply(name, custom=None, accent=""):
    global _provider, current
    current = palette(name, custom, accent)
    screen = Gdk.Screen.get_default()
    if _provider is not None:
        Gtk.StyleContext.remove_provider_for_screen(screen, _provider)
    _provider = Gtk.CssProvider()
    _provider.load_from_data(css(current).encode())
    Gtk.StyleContext.add_provider_for_screen(screen, _provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 1)
    Gtk.Settings.get_default().set_property("gtk-application-prefer-dark-theme", not current.get("light"))


def rgb(hexcolor, alpha=1.0):
    h = hexcolor.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, alpha)
