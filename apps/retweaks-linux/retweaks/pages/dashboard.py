import psutil
from gi.repository import GLib, Gtk

from .. import ui
from ..core import games_data, system, tweaks
from ..util import fmt_temp, human_bytes, settings


class Dashboard(ui.Page):
    title = "Dashboard"
    subtitle = "Live readings from this PC. Anything Linux can't report shows Unavailable."
    keywords = "home cpu ram gpu network disk live game mode"

    def build(self):
        self.live = system.Live()
        self.timer = None
        self.summary = ui.label("", "rt-sub", selectable=True)
        self.body.pack_start(self.summary, False, False, 0)
        ui.bg(self._summary, lambda t: self.summary.set_text(t))

        banner = self.card("CPU threads, live")
        self.bars = ui.Bars()
        banner.add(self.bars)

        grid = Gtk.Grid(column_spacing=14, row_spacing=14, column_homogeneous=True)
        self.body.pack_start(grid, False, False, 0)
        self.tiles = {}
        for i, (key, name, mx) in enumerate([("cpu", "CPU", 100), ("ram", "Memory", 100), ("gpu", "GPU", 100),
                                             ("disk", "Disk (/)", 100), ("net", "Network", 0),
                                             ("io", "Disk activity", 0)]):
            c = ui.Card(name)
            big = ui.label("…", "rt-big", wrap=False)
            small = ui.label("", "rt-sub")
            g = ui.Graph(maximum=mx)
            c.add(big)
            c.add(small)
            c.add(g)
            grid.attach(c, i % 3, i // 3, 1, 1)
            self.tiles[key] = (big, small, g)

        act = self.card("Quick actions")
        self.gm_label = ui.label("", "rt-sub")
        act.add(self.gm_label)
        act.add(ui.hbox(
            ui.button("Toggle Game Mode", self._game_mode, "rt-primary",
                      "CPU governor to performance while on; back to the previous governor when off."),
            ui.button("Presets", lambda: self.app.show_page("tweaks")),
            ui.button("Drivers", lambda: self.app.show_page("drivers")),
            ui.button("App Starter", lambda: self.app.show_page("apps")),
            ui.button("Health Check", lambda: self.app.show_page("health"))))
        self.reco = ui.label("", "rt-sub")
        act.add(self.reco)
        ui.bg(tweaks.recommend, lambda r: self.reco.set_text(
            f"Recommended preset: {tweaks.PRESETS[r[0]][0]} - {r[1]}" if isinstance(r, tuple) and r[0] != "error"
            else ""))
        self.games = ui.label("", "rt-sub")
        act.add(self.games)
        self._gm_state()

    def _summary(self):
        b, c, m = system.board_info(), system.cpu_info(), system.memory_info()
        g = system.gpus()
        parts = [" ".join(x for x in (b["vendor"], b["product"]) if x) or "Unknown system", c["model"] or "CPU",
                 ", ".join(x["renderer"] or x["name"] for x in g) or "GPU unavailable",
                 f"{human_bytes(m['total'])} RAM"]
        return "  ·  ".join(parts)

    def shown(self):
        if self.timer is None:
            interval = int(settings().get("interval", 1) or 1)
            self.timer = GLib.timeout_add_seconds(interval, self._tick)
            self._tick()

    def hidden(self):
        if self.timer is not None:
            GLib.source_remove(self.timer)
            self.timer = None

    def _tick(self):
        ui.bg(self.live.sample, self._show)
        return True

    def _show(self, s):
        if isinstance(s, tuple):
            return
        self.bars.set(s["per_cpu"])
        b, sm, g = self.tiles["cpu"]
        b.set_text(f"{s['cpu']:.0f} %")
        sm.set_text(f"{s['cpu_mhz'] or 'Unavailable'} MHz · {fmt_temp(s['cpu_temp'])} · load {s['load'][0]:.2f}")
        g.push(s["cpu"])
        b, sm, g = self.tiles["ram"]
        pct = 100 * s["ram_used"] / s["ram_total"]
        b.set_text(f"{pct:.0f} %")
        sm.set_text(f"{human_bytes(s['ram_used'])} of {human_bytes(s['ram_total'])} · swap {human_bytes(s['swap_used'])}")
        g.push(pct)
        b, sm, g = self.tiles["gpu"]
        gpu = s["gpu"]
        if gpu:
            b.set_text(f"{gpu['load']} %")
            vr = (f"VRAM {human_bytes(gpu['vram_used'])} of {human_bytes(gpu['vram_total'])}"
                  if gpu.get("vram_used") else "")
            sm.set_text(f"{vr} · {gpu['source']}")
            g.push(gpu["load"])
        else:
            b.set_text("Unavailable")
            sm.set_text("This GPU driver doesn't report load (Intel, virtual GPUs). AMD and NVIDIA do.")
            g.push(None)
        b, sm, g = self.tiles["disk"]
        pct = 100 * s["root_used"] / s["root_total"]
        b.set_text(f"{pct:.0f} %")
        sm.set_text(f"{human_bytes(s['root_used'])} used of {human_bytes(s['root_total'])}")
        g.push(pct)
        b, sm, g = self.tiles["net"]
        b.set_text(f"↓ {human_bytes(s['net_down'])}/s")
        sm.set_text(f"↑ {human_bytes(s['net_up'])}/s")
        g.push(s["net_down"])
        b, sm, g = self.tiles["io"]
        if s["disk_read"] is None:
            b.set_text("Unavailable")
        else:
            b.set_text(f"R {human_bytes(s['disk_read'])}/s")
            sm.set_text(f"W {human_bytes(s['disk_write'])}/s")
            g.push(s["disk_read"] + s["disk_write"])
        self.games.set_text(self._running_games())

    def _running_games(self):
        found = []
        try:
            names = []
            for p in psutil.process_iter(["name", "cmdline"]):
                names.append(((p.info["name"] or "") + " " + " ".join(p.info["cmdline"] or [])).lower())
            for game, d in games_data.GAMES.items():
                exe = d["exe"].lower().replace(".exe", "")
                if game.startswith("Minecraft"):
                    if any("minecraft" in n and "java" in n for n in names):
                        found.append(game)
                elif any(exe in n for n in names):
                    found.append(game)
        except Exception:
            pass
        return ("Game running: " + ", ".join(found)) if found else "No supported game is running."

    # ---- game mode: CPU governor performance, restored when turned off
    def _gm_state(self):
        cur = system.cpu_info()["governor"]
        on = settings().get("game_mode_prev_governor") is not None
        if cur is None:
            self.gm_label.set_text("Game Mode: unavailable here (no CPU frequency control, common in virtual "
                                   "machines).")
        else:
            self.gm_label.set_text(f"Game Mode: {'ON' if on else 'off'} · CPU governor now: {cur}")

    def _game_mode(self):
        from ..util import root
        s = settings()
        prev = s.get("game_mode_prev_governor")
        cur = system.cpu_info()["governor"]
        if cur is None:
            self.say("Game Mode needs CPU frequency control, which this machine doesn't have.", False)
            return

        def work():
            if prev is None:
                ok, msg = root("governor", "performance", "runtime")
                if ok:
                    s.set("game_mode_prev_governor", cur)
                return ok, "Game Mode on. " + msg
            ok, msg = root("governor", prev, "runtime")
            if ok:
                s.set("game_mode_prev_governor", None)
            return ok, "Game Mode off. " + msg
        self.run_root(work, then=lambda ok, m: self._gm_state())
