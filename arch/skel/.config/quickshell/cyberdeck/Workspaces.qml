// Workspaces 1-4 always, more when used. Active one is an accent pill; occupied ones a dot.
import QtQuick
import Quickshell
import Quickshell.Hyprland

Row {
    id: ws
    spacing: 4
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property int count: {
        let n = 4;
        for (const w of Hyprland.workspaces.values) if (w.id > n && w.id < 11) n = w.id;
        return n;
    }
    function occupied(id) {
        for (const w of Hyprland.workspaces.values) if (w.id === id && w.toplevels.values.length > 0) return true;
        return false;
    }

    Repeater {
        model: ws.count
        Rectangle {
            required property int index
            readonly property int wid: index + 1
            readonly property bool active: wid === ws.activeId
            width: active ? 28 : 18
            height: Theme.barHeight - 14
            radius: height / 2
            color: active ? Theme.accent : mouse.containsMouse ? Theme.hover : "transparent"
            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Text {
                anchors.centerIn: parent
                text: parent.wid
                color: parent.active ? Theme.accentFg : ws.occupied(parent.wid) ? Theme.fg : Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.weight: parent.active ? Font.Bold : Font.Medium
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Sys.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + parent.wid + " })'")
            }
        }
    }
}
