// Workspace overview (Super+Tab, or the grid button in the dock): workspaces 1-10 with their
// windows, and a search box - type part of a window's name or app, Enter goes to the first match.
// Click a workspace to go there, a window to focus it; Escape or a click outside closes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: ov
    visible: Popups.overviewOpen
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"

    property string query: ""
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    function close() { Popups.overviewOpen = false; }
    function windowsOn(id) {
        const out = [];
        for (const t of Hyprland.toplevels.values)
            if (t.workspace && t.workspace.id === id) out.push(t);
        return out;
    }
    function appOf(t) {
        const w = t.wayland;
        return w && w.appId ? w.appId : "";
    }
    function matches(t) {
        if (query === "") return true;
        const q = query.toLowerCase();
        return (t.title || "").toLowerCase().includes(q) || appOf(t).toLowerCase().includes(q);
    }
    readonly property var found: {
        if (query === "") return [];
        const r = [];
        for (const t of Hyprland.toplevels.values) if (matches(t)) r.push(t);
        return r;
    }
    function focusWindow(t) {
        Sys.focusWindow(t);
        close();
    }
    function goTo(id) {
        Sys.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + id + " })'");
        close();
    }
    onVisibleChanged: if (visible) { query = ""; search.text = ""; search.forceActiveFocus(); }

    Rectangle {                                    // dim the desktop
        anchors.fill: parent
        color: Config.blurOn ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.92)
        MouseArea { anchors.fill: parent; onClicked: ov.close() }
    }

    Column {
        id: panel
        anchors.centerIn: parent
        spacing: 22
        Reveal { active: ov.visible; rise: 16; from: 0.96 }

        Rectangle {                                // search
            anchors.horizontalCenter: parent.horizontalCenter
            width: 420; height: 44; radius: Theme.r(22)
            color: Theme.panel; border.color: Theme.edge
            GlassSheen { pointerLight: false }
            Row {
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                spacing: 10
                Text { anchors.verticalCenter: parent.verticalCenter; text: ""; color: Theme.fgDim
                       font.family: Theme.iconFont; font.pixelSize: 14 }
                TextInput {
                    id: search
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 15
                    clip: true
                    onTextChanged: ov.query = text
                    Keys.onEscapePressed: ov.close()
                    onAccepted: if (ov.found.length > 0) ov.focusWindow(ov.found[0])
                    Keys.onPressed: event => {
                        // 1-9 and 0 jump straight to a workspace while the search is empty
                        if (text === "" && event.text >= "0" && event.text <= "9" && event.text !== "") {
                            ov.goTo(event.text === "0" ? 10 : Number(event.text));
                            event.accepted = true;
                        }
                    }
                    Text {
                        visible: search.text === ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Type to find a window, or press 1-9"
                        color: Theme.fgDim
                        font.family: Theme.font; font.pixelSize: 15
                    }
                }
            }
        }

        Grid {                                     // workspaces 1-10
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 5
            spacing: 14
            Repeater {
                model: 10
                Rectangle {
                    id: tile
                    required property int index
                    readonly property int wid: index + 1
                    readonly property var wins: { Hyprland.toplevels.values.length; return ov.windowsOn(wid); }
                    readonly property bool hit: ov.query !== "" && wins.some(w => ov.matches(w))
                    width: 220; height: 130; radius: Theme.r(18)
                    color: wid === ov.activeId ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                               : Theme.surface
                    border.width: wid === ov.activeId || hit ? 2 : 1
                    border.color: wid === ov.activeId || hit ? Theme.accent : Theme.line
                    opacity: ov.query === "" || hit ? 1 : 0.4
                    scale: tm.containsMouse ? 1.03 : 1
                    Behavior on scale { Anim { base: 160 } }
                    Behavior on opacity { Anim { base: 160 } }

                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: ov.goTo(tile.wid) }

                    Text {
                        anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 12
                        text: tile.wid
                        color: tile.wid === ov.activeId ? Theme.accent : Theme.fgDim
                        font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold
                    }
                    Text {
                        visible: tile.wins.length === 0
                        anchors.centerIn: parent
                        text: "Empty"
                        color: Theme.fgDim
                        font.family: Theme.font; font.pixelSize: 12
                    }
                    Flow {                          // its windows: click one to focus it
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        anchors.margins: 12
                        spacing: 8
                        Repeater {
                            model: tile.wins
                            Rectangle {
                                id: chip
                                required property var modelData
                                width: 44; height: 44; radius: Theme.r(12)
                                color: cm.containsMouse ? Theme.hover : "transparent"
                                border.color: ov.query !== "" && ov.matches(modelData) ? Theme.accent : "transparent"
                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 32
                                    source: Quickshell.iconPath(
                                        (DesktopEntries.heuristicLookup(ov.appOf(chip.modelData)) || {}).icon || ov.appOf(chip.modelData),
                                        "application-x-executable")
                                }
                                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true
                                            onClicked: ov.focusWindow(chip.modelData) }
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Enter  go to the first match     Click  go there     Esc  close"
            color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: 12
        }
    }
}
