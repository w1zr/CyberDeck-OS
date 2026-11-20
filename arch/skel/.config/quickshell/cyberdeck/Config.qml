// CyberDeck Shell settings, read live from ~/.config/cyberdeck/settings.json (written by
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

    function item(name) { return items[name] === undefined ? true : items[name]; }
    function widget(name) { return widgetsOn && (widgets[name] === undefined ? true : widgets[name]); }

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
            } catch (e) { console.warn("settings.json:", e); }
        }
    }
}
