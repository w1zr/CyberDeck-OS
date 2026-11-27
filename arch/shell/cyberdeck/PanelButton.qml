// A rounded text button in a side panel; `busy` shows three dots taking turns.
import QtQuick

Rectangle {
    id: btn
    property string text: ""
    property bool accent: false
    property bool danger: false
    property bool busy: false
    signal clicked()
    width: Math.max(84, label.implicitWidth + 28); height: 32; radius: Theme.r(16)
    color: bm.containsMouse && !busy ? (danger ? Theme.urgent : Theme.accent)
         : accent ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : Theme.hover
    Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
    Text {
        id: label
        anchors.centerIn: parent
        opacity: btn.busy ? 0 : 1
        text: btn.text
        color: bm.containsMouse ? Theme.accentFg : btn.danger ? Theme.urgent : btn.accent ? Theme.accent : Theme.fg
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
    }
    Row {
        anchors.centerIn: parent
        spacing: 5
        visible: btn.busy
        Repeater {
            model: 3
            Rectangle {
                id: dot
                required property int index
                width: 6; height: 6; radius: 3; color: Theme.accent
                opacity: 0.3
                readonly property bool go: btn.busy && btn.visible
                onGoChanged: if (go) blink.restart(); else { blink.stop(); opacity = 0.3; }
                Component.onCompleted: if (go) blink.restart()
                SequentialAnimation {
                    id: blink
                    loops: Animation.Infinite
                    PauseAnimation { duration: dot.index * 160 }
                    NumberAnimation { target: dot; property: "opacity"; to: 1; duration: 240 }
                    NumberAnimation { target: dot; property: "opacity"; to: 0.3; duration: 240 }
                    PauseAnimation { duration: (2 - dot.index) * 160 }
                }
            }
        }
    }
    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                enabled: !btn.busy; onClicked: btn.clicked() }
}
