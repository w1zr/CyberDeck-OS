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
    property string motionPreset: "smooth"   // smooth | snappy | lively | bouncy | calm | minimal | off
    property real motionLength: 1.0          // 0.5 (quick) .. 2 (slow)
    property string shellFont: "inter"       // inter | noto | mono
    property int shellRadius: 18             // 0 square .. 30 round (Theme.r scales every corner)
    property string shellOutline: "subtle"   // none | subtle | accent | glow
    property string glassStyle: "frosted"    // solid | frosted | liquid (Settings > Look > Glass)
    property string glassTint: "neutral"     // neutral | accent | dark (black)
    property string glassRim: "soft"         // off | soft | bright
    property bool glassSheen: true           // liquid: a soft light follows the pointer
    property string motionBounce: "style"    // style | none | little | springy | very
    property string motionCurve: "style"     // style | glide | inout | expressive | linear
    property real motionSpeedShell: 1.0      // Settings > Motion > Desktop speed (percent / 100)
    property bool motionShell: true          // bar, dock, popups and widgets animate
    property bool infiniteDesktop: false     // Settings > Windows > Infinite desktop (InfiniteDesktop.qml)
    property bool islandVolume: true         // Settings > Bar and dock > Dynamic island
    property bool islandMusic: true
    property bool dock: false
    property string dockIcons: "original"    // original | tinted | mono (black and white)
    property string dockTint: "accent"        // accent | #rrggbb
    property string dockSize: "normal"        // small | normal | large
    property string dockMagnify: "normal"     // off | subtle | normal | big
    property bool dockAutoHide: false
    property bool dockMedia: true
    property bool barMenuButton: true
    property bool barDate: true
    property bool desktop: true               // false: Waybar draws the bar (the shell keeps notifications)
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
                config.motionPreset = ["snappy", "smooth", "lively", "bouncy", "calm", "minimal", "off"].includes(s.motion) ? s.motion : "smooth";
                config.motionLength = Math.max(0.5, Math.min(2, Number(s.motion_length) || 1));
                config.shellFont = ["inter", "noto", "mono"].includes(s.shell_font) ? s.shell_font : "inter";
                config.shellRadius = Math.max(0, Math.min(30, s.shell_radius === undefined ? 18 : Number(s.shell_radius)));
                config.shellOutline = ["none", "subtle", "accent", "glow"].includes(s.shell_outline) ? s.shell_outline : "subtle";
                config.glassStyle = ["solid", "frosted", "liquid"].includes(s.glass_style) ? s.glass_style : "frosted";
                config.glassTint = ["neutral", "accent", "dark"].includes(s.glass_tint) ? s.glass_tint : "neutral";
                config.glassRim = ["off", "soft", "bright"].includes(s.glass_rim) ? s.glass_rim : "soft";
                config.glassSheen = s.glass_sheen === undefined ? true : !!s.glass_sheen;
                config.motionBounce = ["none", "little", "springy", "very"].includes(s.motion_bounce) ? s.motion_bounce : "style";
                config.motionCurve = ["glide", "inout", "expressive", "linear"].includes(s.motion_curve) ? s.motion_curve : "style";
                config.motionSpeedShell = Math.max(0.3, Math.min(3, (Number(s.motion_speed_shell) || 100) / 100));
                config.motionShell = s.motion_shell === undefined ? true : !!s.motion_shell;
                config.infiniteDesktop = !!s.infinite_desktop;
                config.islandVolume = s.island_volume === undefined ? true : !!s.island_volume;
                config.islandMusic = s.island_music === undefined ? true : !!s.island_music;
                config.dockIcons = ["tinted", "mono"].includes(s.dock_icons) ? s.dock_icons : "original";
                config.dockTint = s.dock_tint || "accent";
                config.dockSize = ["small", "normal", "large"].includes(s.dock_size) ? s.dock_size : "normal";
                config.dockMagnify = ["off", "subtle", "normal", "big"].includes(s.dock_magnify) ? s.dock_magnify : "normal";
                config.dockAutoHide = !!s.dock_autohide;
                config.dockMedia = s.dock_media === undefined ? true : !!s.dock_media;
                config.barMenuButton = s.bar_menu_button === undefined ? true : !!s.bar_menu_button;
                config.barDate = s.bar_date === undefined ? true : !!s.bar_date;
                config.workspaceCount = Number(s.workspace_count) || 0;
                config.desktop = (s.bar_engine || "cyberdeck") === "cyberdeck";
                config.dock = !!s.dock && (s.bar_engine || "cyberdeck") === "cyberdeck";
                config.pinned = s.pinned || [];
            } catch (e) { console.warn("settings.json:", e); }
        }
    }
}
