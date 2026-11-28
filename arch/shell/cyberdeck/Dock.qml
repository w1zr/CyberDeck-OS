// The dock (Settings > Bar > Dock): pinned apps, then other open apps. Icons grow under the
// pointer; dots under an icon show its open windows. Click opens or switches to the app,
// middle-click opens a new window, right-click closes it. Now playing sits on the right.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris

PanelWindow {
    id: dock
    required property var modelData
    screen: modelData
    visible: Config.dock

    readonly property bool atTop: Config.barPosition === "bottom"
    // Settings > Bar and dock: size, how much icons grow, auto-hide
    readonly property int base: Config.dockSize === "small" ? 36 : Config.dockSize === "large" ? 54 : 44
    readonly property int grow: ({ off: 0, subtle: 10, normal: 20, big: 34 })[Config.dockMagnify]
    // Hide the dock (Settings): it waits just below the screen edge; touching the edge slides it
    // up, and it slides away again a moment after the pointer leaves it
    property bool hold: false
    readonly property bool shown: !Config.dockAutoHide || hold || Popups.menuOpen
    property real hideT: shown ? 0 : 1                       // 0 = in place, 1 = tucked away
    // the slide follows Settings > Motion: arriving uses its curve (with its Bounce, so a
    // springy style springs the dock into place), leaving speeds up and away; Desktop speed sets
    // the length
    Behavior on hideT { Anim { base: 420; kind: dock.shown ? "enter" : "exit" } }
    Timer { id: hideTimer; interval: 650; onTriggered: dock.hold = false }
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    WlrLayershell.namespace: "cyberdeck-dock"
    WlrLayershell.layer: WlrLayer.Top
    anchors { bottom: !atTop; top: atTop }
    // (no gap to the screen edge while hiding, so the pointer can reach the reveal strip)
    margins { bottom: atTop || Config.dockAutoHide ? 0 : 8; top: atTop ? Theme.barHeight + 16 : 0 }
    exclusiveZone: Config.dockAutoHide ? 0 : base + 24
    // The window keeps one size while icons grow (resizing it on every frame made the dock
    // jitter): the resting width plus room for the grown icons.
    readonly property bool hasMedia: Config.dockMedia && player !== null && player.trackTitle !== ""
    readonly property int restWidth: {
        const items = 3 + apps.length + (hasMedia ? 2 : 0);        // menu, line, apps, (line, media), overview
        return (2 + apps.length) * base + 1 + (hasMedia ? 1 + 130 + 8 + base : 0) + 8 * (items - 1) + 24;
    }
    // hidden: the reveal strip reaches 140 px past each end of the dock, so it's easy to find
    implicitWidth: restWidth + grow * 3 + (Config.dockAutoHide ? 280 : 40)
    implicitHeight: base + grow + 30 + (Config.dockAutoHide ? 8 : 0)
    HoverHandler {
        id: dockHover
        onHoveredChanged: {
            if (hovered) { hideTimer.stop(); dock.hold = true; }
            else hideTimer.restart();
        }
    }
    color: "transparent"
    // where the pointer counts: the strip along the edge, plus (while the dock is out) everything
    // from the edge up to the top of a grown icon, so the gap under the dock and the tops of
    // grown icons never count as leaving
    mask: Region {
        item: edgeStrip
        Region { item: dock.hideT < 0.99 ? outZone : edgeStrip }
    }
    // 26 px tall: the dock comes up as soon as the pointer nears the bottom, no need to hit the
    // very edge (only this band, around the dock, catches the pointer while it's hidden)
    Item { id: edgeStrip; anchors.left: parent.left; anchors.right: parent.right; height: 26
           anchors.bottom: dock.atTop ? undefined : parent.bottom; anchors.top: dock.atTop ? parent.top : undefined }
    Item { id: outZone; anchors.horizontalCenter: parent.horizontalCenter; width: box.width + 16
           anchors.bottom: dock.atTop ? undefined : parent.bottom; anchors.top: dock.atTop ? parent.top : undefined
           height: parent.height }

    // ---- tinted icons (Settings > Bar > Dock icons): recoloured copies made by tint-icons ----
    readonly property bool tinted: Config.dockIcons === "tinted"
    // the tint: a colour you picked in Settings, or the theme's accent ("accent")
    readonly property string accentHex: (/^#[0-9a-fA-F]{6}$/.test(Config.dockTint) ? Config.dockTint
                                         : Theme.accent.toString()).slice(1, 7).toLowerCase()
    readonly property string tintDir: Quickshell.env("HOME") + "/.cache/cyberdeck/tint/" + accentHex + "/"
    property var tintReady: ({})            // icon name -> tinted file, as tint-icons reports
    function iconName(item) { return item.entry && item.entry.icon ? item.entry.icon : item.key; }
    function iconSource(item) {
        const n = iconName(item);
        if (tinted && tintReady[n]) return "file://" + tintReady[n];
        return Quickshell.iconPath(n, "application-x-executable");
    }
    property bool tintAgain: false          // asked while a run was going: run once more after it
    function makeTints() {
        if (!tinted || apps.length === 0) return;
        if (tinter.running) { tintAgain = true; return; }
        tintAgain = false;
        tinter.command = ["/usr/local/lib/cyberdeck/tint-icons", "#" + accentHex].concat(apps.map(iconName));
        tinter.running = true;
    }
    onTintedChanged: makeTints()
    onAccentHexChanged: { tintReady = {}; makeTints(); }
    onAppsChanged: makeTints()
    Process {
        id: tinter
        onExited: if (dock.tintAgain) dock.makeTints()
        stdout: StdioCollector {
            onStreamFinished: {
                const r = {};
                for (const line of text.split("\n")) {
                    const t = line.split("\t");
                    if (t.length === 2) r[t[0]] = t[1];
                }
                dock.tintReady = r;
            }
        }
    }

    // every terminal window belongs to the pinned "Terminal" (cyberdeck-terminal)
    readonly property var terminals: ["foot", "footclient", "kitty", "Alacritty", "alacritty"]
    function entryFor(id) {
        if (!id) return null;
        if (terminals.includes(id)) id = "cyberdeck-terminal";
        return DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
    }
    function windowsOf(key) {
        const out = [];
        for (const t of ToplevelManager.toplevels.values) {
            if (!t.appId) continue;
            const e = entryFor(t.appId);
            if (t.appId === key || (e && e.id === key)) out.push(t);
        }
        return out;
    }
    // [{key, entry}] pinned first, then open apps that are not pinned
    readonly property var apps: {
        DesktopEntries.applications.values.length;      // re-run once the app list has loaded
        const list = [], seen = {};
        for (const id of Config.pinned) {
            const e = entryFor(id);
            if (!e || seen[e.id]) continue;
            seen[e.id] = true;
            list.push({ key: e.id, entry: e });
        }
        for (const t of ToplevelManager.toplevels.values) {
            if (!t.appId) continue;
            const e = entryFor(t.appId);
            const key = e ? e.id : t.appId;
            if (seen[key]) continue;
            seen[key] = true;
            list.push({ key: key, entry: e });
        }
        return list;
    }

    Item {                                   // slides, scales and fades the dock as hideT changes
        id: slider
        anchors.fill: parent
        visible: dock.hideT < 0.999
        opacity: 1 - 0.55 * Math.min(1, Math.max(0, dock.hideT))
        transform: [
            Scale {
                origin.x: slider.width / 2
                origin.y: dock.atTop ? 0 : slider.height
                xScale: 1 - 0.06 * Math.min(1, Math.max(0, dock.hideT))
                yScale: xScale
            },
            Translate { y: (dock.atTop ? -1 : 1) * dock.hideT * (box.height + 24) }
        ]

    Rectangle {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: dock.atTop ? undefined : parent.bottom
        anchors.top: dock.atTop ? parent.top : undefined
        anchors.bottomMargin: Config.dockAutoHide ? 14 : 6
        anchors.topMargin: 0
        width: row.width + 24
        height: dock.base + 20                 // fixed: hovered icons grow up past the top edge
        radius: Theme.r(22)
        color: Theme.surface
        border.color: Theme.edge
        border.width: 1
        GlassSheen { }

        HoverHandler { id: hover }
        // where the dock's window is on the screen, for popups that grow out of its buttons
        Binding { target: Popups; property: "dockLeft"; value: dock.screen ? (dock.screen.width - dock.width) / 2 : 0 }
        Binding { target: Popups; property: "dockTop"
                  value: dock.atTop ? dock.margins.top : (dock.screen ? dock.screen.height - dock.margins.bottom - dock.height : 0) }
        Reveal { active: dock.visible && Popups.welcomeDone; rise: dock.atTop ? -24 : 24; from: 0.9; base: 460 }

        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            height: dock.base
            spacing: 8

            DockButton {                         // the CyberDeck Menu
                id: menuButton
                glyph: ""
                onClicked: { Popups.fromDock(menuButton); Popups.menuOpen = !Popups.menuOpen; }
            }
            Rectangle { width: 1; height: dock.base - 14; anchors.verticalCenter: parent.verticalCenter; color: Theme.line }

            Repeater {
                model: dock.apps
                Item {
                    id: cell
                    required property var modelData
                    readonly property var wins: { ToplevelManager.toplevels.values.length; return dock.windowsOf(modelData.key); }
                    readonly property bool front: wins.some(w => w.activated)
                    // grow with nearness to the pointer
                    readonly property real near: {
                        if (!hover.hovered) return 0;
                        const p = hover.point.position.x - (box.mapFromItem(cell, 0, 0).x + dock.base / 2);
                        return Math.max(0, 1 - Math.abs(p) / (dock.base * 2.2));
                    }
                    width: dock.base + dock.grow * near
                    height: dock.base
                    Behavior on width { Anim { base: 110 } }

                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2            // 40 px icon centred in its 44 px slot
                        implicitSize: parent.width - 4
                        source: dock.iconSource(cell.modelData)
                    }
                    Row {                         // open windows
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom
                        anchors.topMargin: 3
                        spacing: 3
                        Repeater {
                            model: Math.min(cell.wins.length, 3)
                            Rectangle {
                                width: cell.front ? 10 : 4; height: 4; radius: 2
                                color: cell.front ? Theme.accent : Theme.fgDim
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            const e = cell.modelData.entry;
                            if (mouse.button === Qt.RightButton) {
                                for (const w of cell.wins) w.close();
                            } else if (mouse.button === Qt.MiddleButton || cell.wins.length === 0) {
                                if (e) e.execute();
                            } else {
                                // switch to it; if it is already in front, go to its next window
                                const i = cell.wins.findIndex(w => w.activated);
                                Sys.focusWindow(cell.wins[(i + 1) % cell.wins.length]);
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: media.visible
                width: 1; height: dock.base - 14; anchors.verticalCenter: parent.verticalCenter; color: Theme.line
            }
            Row {                                // now playing
                id: media
                visible: Config.dockMedia && dock.player !== null && dock.player.trackTitle !== ""
                height: dock.base
                spacing: 8
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 130
                    Text { width: parent.width; elide: Text.ElideRight; text: dock.player ? dock.player.trackTitle : ""
                           color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold }
                    Text { width: parent.width; elide: Text.ElideRight; text: dock.player ? dock.player.trackArtist : ""
                           color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11 }
                }
                DockButton {
                    glyph: dock.player && dock.player.isPlaying ? "" : ""
                    onClicked: dock.player.togglePlaying()
                }
            }
            DockButton {                         // overview of all workspaces (Super+Tab)
                glyph: ""
                onClicked: Popups.overviewOpen = !Popups.overviewOpen
            }
        }
    }
    }
}
