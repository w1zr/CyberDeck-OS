// Workspaces 1-4 always, more when used. Settings > Bar > Workspaces:
//   dots    - the active one is a short accent pill, used ones bright dots, empty ones faint
//   numbers - numbered buttons, the active one filled with the accent
import QtQuick
import Quickshell
import Quickshell.Hyprland

Row {
    id: ws
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property int count: {
        if (Config.workspaceCount > 0) return Config.workspaceCount;    // Settings: always this many
        let n = 4;
        for (const w of Hyprland.workspaces.values) if (w.id > n && w.id < 11) n = w.id;
        return n;
    }
    function occupied(id) {
        for (const w of Hyprland.workspaces.values) if (w.id === id && w.toplevels.values.length > 0) return true;
        return false;
    }

    readonly property bool dots: Config.workspaceStyle === "dots"
    spacing: dots ? 6 : 4

    Repeater {
        model: ws.count
        Item {
            id: cell
            required property int index
            readonly property int wid: index + 1
            readonly property bool active: wid === ws.activeId
            readonly property bool used: ws.occupied(wid)
            width: ws.dots ? (active ? 22 : 8) : (active ? 28 : 18)
            height: Theme.barHeight - 14
            Behavior on width { Anim { base: 240; kind: "enter" } }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: ws.dots ? 8 : parent.height
                radius: height / 2
                color: cell.active ? Theme.accent
                     : ws.dots ? (mouse.containsMouse ? Theme.fg : cell.used ? Theme.fgDim : Theme.hover)
                     : mouse.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Motion.ms(160) } }
            }
            Text {
                visible: !ws.dots
                anchors.centerIn: parent
                text: cell.wid
                color: cell.active ? Theme.accentFg : cell.used ? Theme.fg : Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.weight: cell.active ? Font.Bold : Font.Medium
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                anchors.margins: -3
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Sys.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + cell.wid + " })'")
            }
        }
    }
}
