// CyberDeck Shell colours and sizes. Colours come from the active CyberDeck theme
// (cyberdeck-theme writes ~/.config/cyberdeck/colors.json); transparency from Settings.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    property color bg: "#0d1015"
    property color bgAlt: "#171c24"
    property color fg: "#e6edf3"
    property color fgDim: "#7d8794"
    property color accent: "#22d3ee"
    property color accentFg: "#0d1015"
    property color urgent: "#f87171"

    // 0 solid .. 100 clear glass (CyberDeck Settings > Look > Transparency)
    readonly property real glass: Math.max(0.30, 0.94 - 0.60 * Config.transparency / 100)
    readonly property color surface: Qt.rgba(bg.r, bg.g, bg.b, glass)
    readonly property color surfaceAlt: Qt.rgba(bgAlt.r, bgAlt.g, bgAlt.b, Math.min(1, glass + 0.1))
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, 0.08)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.10)

    readonly property string font: "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property int barHeight: Config.barSize === "compact" ? 30 : Config.barSize === "large" ? 42 : 36
    readonly property int fontSize: Config.barSize === "compact" ? 12 : Config.barSize === "large" ? 14 : 13
    readonly property int radius: Config.barSize === "compact" ? 10 : 13
    readonly property int gap: 8

    FileView {
        path: Quickshell.env("HOME") + "/.config/cyberdeck/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text());
                if (c.bg) theme.bg = c.bg;
                if (c.bg_alt) theme.bgAlt = c.bg_alt;
                if (c.fg) theme.fg = c.fg;
                if (c.fg_dim) theme.fgDim = c.fg_dim;
                if (c.accent) theme.accent = c.accent;
                if (c.accent_fg) theme.accentFg = c.accent_fg;
                if (c.urgent) theme.urgent = c.urgent;
            } catch (e) { console.warn("colors.json:", e); }
        }
    }
}
