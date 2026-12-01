// CyberDeck OS desktop colours and sizes. Colours come from the active CyberDeck theme
// (cyberdeck-theme writes ~/.config/cyberdeck/colors.json); transparency from Settings.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    property color bg: "#0e1014"
    property color bgAlt: "#181b22"
    property color fg: "#e8eaf0"
    property color fgDim: "#7c8494"
    property color accent: "#6ea8ff"
    property color accentFg: "#0b1020"
    property color urgent: "#f87171"

    // 0 solid .. 100 clear glass (CyberDeck Settings > Look > Transparency). Glass style (Settings >
    // Look > Glass): solid has no see-through at all; liquid is a little clearer than frosted
    // (its brighter blur and edge light keep text readable).
    readonly property bool solid: Config.glassStyle === "solid"
    readonly property bool liquid: Config.glassStyle === "liquid"
    // liquid glass is really see-through: at Transparency 60 the wallpaper shows through about
    // two thirds (its edge light and the blur behind keep text readable)
    readonly property real glass: solid ? 0.97
        : liquid ? Math.max(0.14, 0.72 - 0.62 * Config.transparency / 100)
        : Math.max(0.30, 0.94 - 0.60 * Config.transparency / 100)
    // the glass's own colour: the theme's background, tinted with the theme colour, or black
    readonly property color tint: Config.glassTint === "accent" ? Qt.tint(bg, Qt.rgba(accent.r, accent.g, accent.b, 0.16))
                                : Config.glassTint === "dark" ? "#000000" : bg
    readonly property color surface: Qt.rgba(tint.r, tint.g, tint.b, glass)
    // big popups (menu, overview, pickers): nearly solid unless blur is on behind them; liquid
    // glass stays see-through (a little denser than the bar, for the text on it)
    readonly property color panel: Qt.rgba(tint.r, tint.g, tint.b, solid ? 0.98
                                           : !Config.blurOn ? 0.92
                                           : liquid ? Math.min(0.62, glass + 0.18) : Math.max(glass, 0.82))
    readonly property color surfaceAlt: Qt.rgba(bgAlt.r, bgAlt.g, bgAlt.b, Math.min(1, glass + 0.1))
    // edge light of glass surfaces (GlassSheen.qml): 0 off .. 1 bright
    readonly property real rim: solid ? 0 : Config.glassRim === "bright" ? 1 : Config.glassRim === "soft" ? 0.5 : 0
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, 0.08)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.10)

    // Settings > Look > Desktop style
    readonly property string font: Config.shellFont === "noto" ? "Noto Sans"
                                   : Config.shellFont === "mono" ? "JetBrainsMono Nerd Font" : "Inter"
    // every corner of the bar, dock, cards and menus: its design size scaled by Corner rounding
    function r(n) { return Math.round(n * Config.shellRadius / 18); }
    // the edge of the bar, dock, cards and menus
    readonly property color edge: Config.shellOutline === "none" ? "transparent"
                                  : Config.shellOutline === "accent" ? Qt.rgba(accent.r, accent.g, accent.b, 0.45)
                                  : Config.shellOutline === "glow" ? Qt.rgba(accent.r, accent.g, accent.b, 0.8)
                                  : line
    // the CyberDeck logo in the theme's accent (cyberdeck-theme writes it); the stock one until then
    readonly property string logo: logoFile.ok
        ? "file://" + logoFile.path : "file:///usr/share/icons/hicolor/scalable/apps/cyberdeck-mark.svg"
    FileView {
        id: logoFile
        property bool ok: false
        path: Quickshell.env("HOME") + "/.config/cyberdeck/logo-" + theme.accent.toString().slice(1, 7).toLowerCase() + ".svg"
        printErrors: false
        watchChanges: true
        onPathChanged: ok = false
        onLoaded: ok = true
        onLoadFailed: ok = false
        onFileChanged: reload()
    }
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property int barHeight: Config.barSize === "compact" ? 30 : Config.barSize === "large" ? 42 : 36
    readonly property int fontSize: Config.barSize === "compact" ? 12 : Config.barSize === "large" ? 14 : 13
    readonly property int radius: r(Config.barSize === "compact" ? 10 : 13)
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
