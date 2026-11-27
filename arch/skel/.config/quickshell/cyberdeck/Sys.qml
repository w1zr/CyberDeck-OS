// CyberDeck OS desktop system data: clock, CPU, memory, disk, weather, notifications.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: sys

    // ---------- clock ----------
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: sys.now = new Date() }
    readonly property string time: {
        const f = Config.clock24h ? (Config.clockSeconds ? "HH:mm:ss" : "HH:mm")
                                  : (Config.clockSeconds ? "h:mm:ss AP" : "h:mm AP");
        return Qt.formatTime(now, f);
    }
    readonly property string date: Qt.formatDate(now, "dddd, MMMM d")
    readonly property string shortDate: Qt.formatDate(now, "ddd MMM d")

    // ---------- CPU / memory (every 3 s) ----------
    property real cpu: 0          // 0..1
    property real mem: 0          // 0..1
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real disk: 0         // 0..1, the / filesystem
    property string diskText: ""
    property var _prevCpu: null

    FileView { id: stat; path: "/proc/stat"; blockLoading: true }
    FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            stat.reload(); meminfo.reload();
            const l = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = l[3] + (l[4] || 0), total = l.reduce((a, b) => a + b, 0);
            if (sys._prevCpu) {
                const dt = total - sys._prevCpu.total, di = idle - sys._prevCpu.idle;
                sys.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
            }
            sys._prevCpu = { total: total, idle: idle };
            const m = {};
            meminfo.text().split("\n").forEach(line => {
                const p = line.split(/:\s+/);
                if (p.length === 2) m[p[0]] = parseInt(p[1]);
            });
            if (m.MemTotal) {
                sys.memTotalGb = m.MemTotal / 1048576;
                sys.memUsedGb = (m.MemTotal - m.MemAvailable) / 1048576;
                sys.mem = (m.MemTotal - m.MemAvailable) / m.MemTotal;
            }
        }
    }
    Process {
        id: df
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                if (l.length < 2) return;
                const p = l[1].trim().split(/\s+/).map(Number);
                sys.disk = p[1] > 0 ? p[0] / p[1] : 0;
                sys.diskText = (p[0] / 1e9).toFixed(0) + " / " + (p[1] / 1e9).toFixed(0) + " GB";
            }
        }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }

    // ---------- weather (wttr.in estimates your location from your IP; every 15 min) ----------
    property string weatherIcon: ""
    property string weatherTemp: ""
    property string weatherDesc: ""
    property string weatherPlace: ""
    Process {
        id: wttr
        command: ["curl", "-sf", "--max-time", "8", "https://wttr.in/?format=%c|%t|%C|%l"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("|");
                if (p.length < 4) return;
                sys.weatherIcon = p[0].trim();
                sys.weatherTemp = p[1].replace("+", "").trim();
                sys.weatherDesc = p[2].trim();
                sys.weatherPlace = p[3].trim();
            }
        }
    }
    Timer {
        interval: 900000; repeat: true; triggeredOnStart: true
        running: Config.item("weather")
        onTriggered: wttr.running = true
    }

    // ---------- notifications (swaync keeps them; this follows the count) ----------
    // ---------- running from the live USB? (shows the Install button) ----------
    property bool live: false
    Process {
        running: true
        command: ["test", "-d", "/run/archiso"]
        onExited: code => sys.live = code === 0
    }

    property int notifications: 0
    property bool dnd: false
    Process {
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const j = JSON.parse(data);
                    sys.notifications = parseInt(j.text) || 0;
                    sys.dnd = (j.alt || "").indexOf("dnd") === 0;
                } catch (e) {}
            }
        }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }

    // Focus a window. Hyprland ignores plain "activate" requests from other programs, so go
    // through Hyprland by the window's address. w: a HyprlandToplevel or a Wayland Toplevel.
    function focusWindow(w) {
        let h = w && w.address !== undefined ? w : null;
        if (!h) for (const t of Hyprland.toplevels.values) if (t.wayland === w) { h = t; break; }
        if (!h) { if (w && w.activate) w.activate(); return; }
        let a = String(h.address);
        if (!a.startsWith("0x")) a = "0x" + a;
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + a + "\" })"]);
    }
}
