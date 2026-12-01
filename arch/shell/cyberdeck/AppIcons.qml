// App icons in the dock and the menu, in the style picked in Settings > Bar and dock > Dock icons:
//   original  the icon theme's own colours
//   tinted    shades of one colour (the theme's accent or one you picked)
//   mono      black and white
// Tinted and black-and-white icons are recoloured copies made on the CPU by tint-icons (no
// shaders, so every PC and VM shows them) and cached, so each icon is made once per style.
// Use: source: AppIcons.source(iconName)
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: icons
    readonly property string mode: Config.dockIcons
    // tint-icons' colour argument: "mono", or the tint as #rrggbb
    readonly property string tint: mode === "mono" ? "mono"
        : "#" + (/^#[0-9a-fA-F]{6}$/.test(Config.dockTint) ? Config.dockTint : Theme.accent.toString()).slice(1, 7).toLowerCase()
    property var ready: ({})                // icon name -> recoloured file, as tint-icons reports
    property var wanted: ({})               // every icon name asked for so far
    property bool again: false

    function source(name) {
        const n = name || "application-x-executable";
        if (mode === "tinted" || mode === "mono") {
            if (ready[n]) return "file://" + ready[n];
            request(n);
        }
        return Quickshell.iconPath(n, "application-x-executable");
    }
    function request(n) {
        if (wanted[n]) return;
        wanted[n] = true;
        batch.restart();                     // gather the names asked for in this frame
    }
    function run() {
        if (mode !== "tinted" && mode !== "mono") return;
        const names = Object.keys(wanted);
        if (names.length === 0) return;
        if (proc.running) { again = true; return; }
        again = false;
        proc.command = ["/usr/local/lib/cyberdeck/tint-icons", tint].concat(names);
        proc.running = true;
    }
    onTintChanged: { ready = {}; run(); }
    onModeChanged: { ready = {}; run(); }

    Timer { id: batch; interval: 60; onTriggered: icons.run() }
    Process {
        id: proc
        onExited: if (icons.again) icons.run()
        stdout: StdioCollector {
            onStreamFinished: {
                const r = Object.assign({}, icons.ready);
                for (const line of text.split("\n")) {
                    const t = line.split("\t");
                    if (t.length === 2) r[t[0]] = t[1];
                }
                icons.ready = r;
            }
        }
    }
}
