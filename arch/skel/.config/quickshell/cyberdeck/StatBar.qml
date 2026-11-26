// A labelled usage bar (0..1) for the desktop stats card.
import QtQuick

Item {
    id: b
    property string label: ""
    property real value: 0
    width: 260; height: 26
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.hover
    }
    Rectangle {
        width: Math.max(height, parent.width * Math.min(1, b.value))
        height: parent.height
        radius: height / 2
        color: b.value > 0.85 ? Theme.urgent : Theme.accent
        opacity: 0.85
        Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }
    Text {
        anchors.left: parent.left; anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: b.label
        color: b.value > 0.12 ? Theme.accentFg : Theme.fg
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(b.value * 100) + "%"
        color: b.value > 0.92 ? Theme.accentFg : Theme.fgDim
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
    }
}
