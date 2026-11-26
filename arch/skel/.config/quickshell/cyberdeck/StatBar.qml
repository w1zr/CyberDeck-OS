// A labelled usage bar (0..1) for the desktop usage card: name and percent on a line of their
// own, a slim bar under them (text never sits on the coloured fill).
import QtQuick

Item {
    id: b
    property string label: ""
    property real value: 0
    width: 260; height: 32

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        text: b.label
        color: Theme.fg
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
    }
    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: Math.round(b.value * 100) + "%"
        color: Theme.fgDim
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
    }
    Rectangle {
        id: track
        anchors.left: parent.left; anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 8
        radius: 4
        color: Theme.hover
        Rectangle {
            width: Math.max(height, track.width * Math.min(1, b.value))
            height: parent.height
            radius: 4
            color: b.value > 0.85 ? Theme.urgent : Theme.accent
            Behavior on width { Anim { base: 520 } }
        }
    }
}
