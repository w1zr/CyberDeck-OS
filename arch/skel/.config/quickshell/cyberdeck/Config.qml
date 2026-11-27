// CyberDeck OS desktop settings, read live from ~/.config/cyberdeck/settings.json (written by
// CyberDeck Settings / cyberdeck-apply). Changes apply instantly, no restart.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: config

    property string barStyle: "island"     // island | islands | pills | flat | notch
    property string barPosition: "top"     // top | bottom
    property string barSize: "normal"      // compact | normal | large
    property bool autoHide: false
    property int transparency: 40
    property bool clock24h: false
    property bool clockSeconds: false
    property bool clockDate: false
    property var items: ({})
    property var widgets: ({ clock: true, weather: true, stats: true, music: true })
    property bool widgetsOn: false
    property bool widgetsAutoHide: true      // hide the widgets while windows are open on the workspace
    property string workspaceStyle: "dots"   // dots | numbers
    property string clockStyle: "split"      // split (two-tone "19 45") | stacked | classic
    property string statsStyle: "bars"       // bars | rings
    property bool animations: true
    property bool blurOn: true               // blur really on behind the shell (effects.json)
    property bool lightEffects: false
    property string motionPreset: "smooth"   // snappy | smooth | bouncy | calm | off
    property real motionLength: 1.0          // 0.5 (quick) .. 2 (slow)
    property bool motionShell: true          // bar, dock, popups and widgets animate
    property bool dock: false
    property string dockIcons: "original"    // original | tinted
    property string dockTint: "accent"        // accent | #rrggbb
    property string dockSize: "normal"        // small | normal | large
    property string dockMagnify: "normal"     // off | subtle | normal | big
    property bool dockAutoHide: false
    property bool dockMedia: true
    property bool barMenuButton: true
    property bool barDate: true
    property int workspaceCount: 0            // 0 = 1-4 plus any in use
    property var pinned: []

    function item(name) { return items[name] === undefined ? true : items[name]; }
    function widget(name) { return widgetsOn && (widgets[name] === undefined ? true : widgets[name]); }

    FileView {                               // written by cyberdeck-apply
        path: Quickshell.env("HOME") + "/.config/cyberdeck/effects.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const e = JSON.parse(text());
                config.blurOn = !!e.blur;
                config.lightEffects = !!e.light;
            } catch (err) {}
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/cyberdeck/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text());
                const style = s.bar_style || "island";
                config.barStyle = style === "panel" ? "flat" : style;
                config.barPosition = (s.bar_position === "bottom") ? "bottom" : "top";
                config.barSize = s.bar_size || "normal";
                config.autoHide = !!s.bar_autohide;
                config.transparency = s.transparency === undefined ? 40 : s.transparency;
                config.clock24h = !!s.clock_24h;
                config.clockSeconds = !!s.clock_seconds;
                config.clockDate = !!s.clock_date;
                config.items = s.items || {};
                config.widgets = s.widgets || config.widgets;
                config.widgetsOn = !!s.desktop_widgets;
                config.widgetsAutoHide = s.widgets_autohide === undefined ? true : !!s.widgets_autohide;
                config.workspaceStyle = s.workspace_style === "numbers" ? "numbers" : "dots";
                config.clockStyle = ["split", "stacked", "classic"].includes(s.clock_style) ? s.clock_style : "split";
                config.statsStyle = s.stats_style === "rings" ? "rings" : "bars";
                config.animations = s.animations === undefined ? true : !!s.animations;
                config.motionPreset = ["snappy", "smooth", "bouncy", "calm", "off"].includes(s.motion) ? s.motion : "smooth";
                config.motionLength = Math.max(0.5, Math.min(2, Number(s.motion_length) || 1));
                config.motionShell = s.motion_shell === undefined ? true : !!s.motion_shell;
                config.dockIcons = s.dock_icons === "tinted" ? "tinted" : "original";
                config.dockTint = s.dock_tint || "accent";
                config.dockSize = ["small", "normal", "large"].includes(s.dock_size) ? s.dock_size : "normal";
                config.dockMagnify = ["off", "subtle", "normal", "big"].includes(s.dock_magnify) ? s.dock_magnify : "normal";
                config.dockAutoHide = !!s.dock_autohide;
                config.dockMedia = s.dock_media === undefined ? true : !!s.dock_media;
                config.barMenuButton = s.bar_menu_button === undefined ? true : !!s.bar_menu_button;
                config.barDate = s.bar_date === undefined ? true : !!s.bar_date;
                config.workspaceCount = Number(s.workspace_count) || 0;
                config.dock = !!s.dock && (s.bar_engine || "cyberdeck") === "cyberdeck";
                config.pinned = s.pinned || [];
            } catch (e) { console.warn("settings.json:", e); }
        }
    }
}
