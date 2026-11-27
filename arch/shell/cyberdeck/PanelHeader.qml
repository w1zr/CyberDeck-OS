// The top of a side panel: an accent glyph that sends out rings while `busy` (scanning), the
// title and a status line, and round buttons on the right (the children).
import QtQuick

Item {
    id: head
    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool busy: false
    default property alias tools: toolRow.data

    width: parent ? parent.width : 0
    height: 48
    z: 2                                                    // button labels over what's below

    Item {
        id: badge
        width: 44; height: 44
        anchors.verticalCenter: parent.verticalCenter
        Repeater {                                          // the rings
            model: 2
            Rectangle {
                id: ring
                required property int index
                anchors.centerIn: parent
                width: 44; height: 44; radius: Theme.r(22)
                color: "transparent"
                border.color: Theme.accent; border.width: 2
                opacity: 0
                readonly property bool go: head.busy && head.visible && Motion.on
                onGoChanged: if (go) pulse.restart(); else { pulse.stop(); opacity = 0; scale = 1; }
                Component.onCompleted: if (go) pulse.restart()
                SequentialAnimation {
                    id: pulse
                    loops: Animation.Infinite
                    PauseAnimation { duration: ring.index * 700 }
                    ParallelAnimation {
                        NumberAnimation { target: ring; property: "scale"; from: 1; to: 1.9; duration: 1400; easing.type: Easing.OutCubic }
                        NumberAnimation { target: ring; property: "opacity"; from: 0.75; to: 0; duration: 1400; easing.type: Easing.OutCubic }
                    }
                    PauseAnimation { duration: (1 - ring.index) * 700 }
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.r(22)
            color: Theme.accent
            Text {
                anchors.centerIn: parent
                text: head.glyph
                color: Theme.accentFg
                font.family: Theme.iconFont; font.pixelSize: 19
            }
        }
    }
    Column {
        anchors { left: badge.right; leftMargin: 12; right: toolRow.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Text { text: head.title; color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: head.subtitle
            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
        }
    }
    Row {
        id: toolRow
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 8
    }
}
