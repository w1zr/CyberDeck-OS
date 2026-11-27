// A round icon button like the CyberDeck Menu's (MenuButton) whose glyph can spin; its label
// shows below it, since the side panels sit under the bar.
import QtQuick

Rectangle {
    id: ib
    property string glyph: ""
    property string tip: ""
    property bool spinning: false
    signal clicked()
    width: 40; height: 40; radius: Theme.r(14)
    color: im.containsMouse ? Theme.accent : Theme.hover
    Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
    Glyph {                                     // spins about its visible centre
        id: ig
        anchors.fill: parent
        text: ib.glyph; size: 15
        color: im.containsMouse ? Theme.accentFg : Theme.fg
    }
    RotationAnimation {
        id: spin
        target: ig; property: "rotation"
        from: 0; to: 360; duration: 1000; loops: Animation.Infinite
    }
    readonly property bool go: spinning && Motion.on && visible
    onGoChanged: if (go) spin.restart(); else { spin.stop(); ig.rotation = 0; }
    Rectangle {
        visible: im.containsMouse && ib.tip !== ""
        anchors.top: parent.bottom; anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: tipText.implicitWidth + 14; height: 22; radius: Theme.r(8)
        color: Theme.bgAlt
        border.color: Theme.line
        z: 10
        Text { id: tipText; anchors.centerIn: parent; text: ib.tip; color: Theme.fg
               font.family: Theme.font; font.pixelSize: 11 }
    }
    MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
}
