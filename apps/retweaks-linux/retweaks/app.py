"""ReTweaks for Linux: main window (sidebar with sections, search, page stack)."""

import importlib
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gio, GLib, Gtk  # noqa: E402

from . import theme, ui  # noqa: E402
from .util import BRAND, VERSION, settings, share_dir  # noqa: E402

# (section, [(page id, module, class)])
SECTIONS = [
    ("MONITOR", [("dashboard", "dashboard", "Dashboard"), ("hardware", "hardware", "Hardware"),
                 ("temps", "temps", "Temperatures"), ("display", "display", "Display"),
                 ("health", "health", "Health"), ("benchmark", "benchmark", "Benchmark"),
                 ("snapshots", "snapshots", "Snapshots")]),
    ("OPTIMIZE", [("tweaks", "tweaks", "Tweaks"), ("games", "games", "Games"), ("rules", "rules", "Rules"),
                  ("crosshair", "crosshair", "CrosshairPage"), ("clicker", "clicker", "Clicker"),
                  ("network", "network", "Network"), ("drivers", "drivers", "Drivers")]),
    ("TOOLS", [("storage", "storage", "Storage"), ("transfers", "transfers", "Transfers"),
               ("appearance", "appearance", "Appearance"), ("apps", "apps", "Apps"),
               ("startup", "startup", "Startup"), ("tools", "tools", "Tools"), ("daily", "daily", "Daily"),
               ("audio", "audio", "Audio"), ("planning", "planning", "Planning")]),
    ("APP", [("settings", "settings", "SettingsPage"), ("help", "help", "Help")]),
]


class Window(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="ReTweaks")
        self.app = app
        self.set_default_size(1180, 760)
        self.set_size_request(900, 560)
        try:
            self.set_icon_name("retweaks")
        except Exception:
            pass
        self.pages = {}
        self.current = None

        root = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        self.add(root)

        side = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        side.get_style_context().add_class("rt-sidebar")
        side.set_size_request(232, -1)
        root.pack_start(side, False, False, 0)

        head = Gtk.Box(spacing=10)
        head.set_margin_start(18)
        head.set_margin_top(16)
        head.set_margin_bottom(8)
        logo = share_dir() / "icons" / "retweaks.svg"
        if not logo.exists():
            logo = share_dir() / "icons" / "logo-chip.svg"
        try:
            head.pack_start(Gtk.Image.new_from_pixbuf(GdkPixbuf.Pixbuf.new_from_file_at_size(str(logo), 30, 30)),
                            False, False, 0)
        except GLib.Error:
            pass
        head.pack_start(ui.label(BRAND, "rt-brand", wrap=False), False, False, 0)
        side.pack_start(head, False, False, 0)

        self.search = Gtk.SearchEntry()
        self.search.set_placeholder_text("Search (Ctrl+K)")
        self.search.set_margin_start(12)
        self.search.set_margin_end(12)
        self.search.set_margin_bottom(4)
        self.search.connect("search-changed", self._filter)
        side.pack_start(self.search, False, False, 0)

        sw = Gtk.ScrolledWindow()
        sw.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        side.pack_start(sw, True, True, 0)
        self.nav = Gtk.ListBox()
        self.nav.set_selection_mode(Gtk.SelectionMode.SINGLE)
        self.nav.connect("row-selected", self._selected)
        self.nav.set_header_func(self._header)
        sw.add(self.nav)
        side.pack_start(ui.label(f"v{VERSION}", "rt-muted", xalign=0.5), False, False, 8)

        self.stack = Gtk.Stack()
        self.stack.set_transition_type(Gtk.StackTransitionType.CROSSFADE)
        self.stack.set_transition_duration(120)
        root.pack_start(self.stack, True, True, 0)

        self.rows = {}
        for section, pages in SECTIONS:
            for pid, mod, cls in pages:
                m = importlib.import_module(f".pages.{mod}", __package__)
                page = getattr(m, cls)(self)
                self.pages[pid] = page
                self.stack.add_named(page, pid)
                row = Gtk.ListBoxRow()
                row.pid, row.section = pid, section
                row.search_text = f"{page.title} {page.subtitle} {page.keywords}".lower()
                row.add(ui.label(page.title, wrap=False))
                self.nav.add(row)
                self.rows[pid] = row

        accel = Gtk.AccelGroup()
        self.add_accel_group(accel)
        key, mod = Gtk.accelerator_parse("<Control>k")
        accel.connect(key, mod, 0, lambda *a: (self.search.grab_focus(), True)[1])
        self.connect("delete-event", self._closing)

    def _header(self, row, before):
        if before is None or before.section != row.section:
            row.set_header(ui.label(row.section, "rt-group", wrap=False))
        else:
            row.set_header(None)

    def _filter(self, entry):
        q = entry.get_text().strip().lower()
        first = None
        for pid, row in self.rows.items():
            vis = not q or all(w in row.search_text for w in q.split())
            row.set_visible(vis)
            if vis and first is None:
                first = row
        if q and first is not None:
            self.nav.select_row(first)

    def _selected(self, lb, row):
        if row is not None:
            self.show_page(row.pid)

    def show_page(self, pid):
        page = self.pages[pid]
        if self.current and self.current is not page:
            self.current.hidden()
        page.ensure_built()
        self.stack.set_visible_child(page)
        self.current = page
        page.shown()
        if self.nav.get_selected_row() is not self.rows[pid]:
            self.nav.select_row(self.rows[pid])

    def _closing(self, *a):
        for p in self.pages.values():
            if not p._built:
                continue
            try:
                p.hidden()
                getattr(p, "quit", lambda: None)()
            except Exception:
                pass
        return False


class App(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="org.cyberdeck.ReTweaks", flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE)
        self.win = None
        self.start_page = None

    def do_command_line(self, cl):
        args = cl.get_arguments()[1:]
        if "--page" in args:
            i = args.index("--page")
            if i + 1 < len(args):
                self.start_page = args[i + 1]
        self.activate()
        return 0

    def do_activate(self):
        if self.win is None:
            s = settings()
            theme.apply(s.get("theme"), s.get("custom_themes"), s.get("accent"))
            self.win = Window(self)
            self.win.show_all()
            start = self.start_page or s.get("start_page") or "dashboard"
            self.win.show_page(start if start in self.win.pages else "dashboard")
            # Pages with background duties (F9 crosshair hotkey, program rules, volume lock) start with the app.
            bgpages = ["crosshair", "rules"]
            if s.get("volume_lock_output") is not None or s.get("volume_lock_input") is not None:
                bgpages.append("audio")
            for pid in bgpages:
                GLib.idle_add(lambda p=pid: (self.win.pages[p].ensure_built(), False)[1])
            if not s.get("welcome_done"):
                from .pages.help import welcome_tour
                GLib.idle_add(lambda: (welcome_tour(self.win), False)[1])
        else:
            if self.start_page and self.start_page in self.win.pages:
                self.win.show_page(self.start_page)
            self.win.present()
        self.start_page = None


def main(argv=None):
    argv = list(sys.argv if argv is None else argv)
    if len(argv) > 1 and argv[1] in ("--list", "--preset", "--undo-all", "--help", "-h", "--crosshair",
                                      "--version"):
        from . import cli
        return cli.main(argv[1:])
    return App().run(argv)
