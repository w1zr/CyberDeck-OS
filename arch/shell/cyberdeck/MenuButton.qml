// A round icon button with a tooltip-style label, used in the CyberDeck Menu.
import QtQuick

Rectangle {
    id: b
    property string glyph: ""
    property string tip: ""
    property bool danger: false
    signal clicked()
    width: 42; height: 42; radius: Theme.r(14)
    color: m.containsMouse ? (danger ? Theme.urgent : Theme.accent) : Theme.hover
    Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
    Text {
        anchors.centerIn: parent
        text: b.glyph
        color: m.containsMouse ? Theme.accentFg : Theme.fg
        font.family: Theme.iconFont; font.pixelSize: 15
    }
    Rectangle {                                   // label above on hover
        visible: m.containsMouse && b.tip !== ""
        anchors.bottom: parent.top; anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: tipText.implicitWidth + 14; height: 22; radius: Theme.r(8)
        color: Theme.bgAlt
        border.color: Theme.line
        Text { id: tipText; anchors.centerIn: parent; text: b.tip; color: Theme.fg
               font.family: Theme.font; font.pixelSize: 11 }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
