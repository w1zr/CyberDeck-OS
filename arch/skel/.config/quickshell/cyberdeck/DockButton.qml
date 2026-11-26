// A round glyph button in the dock.
import QtQuick

Rectangle {
    id: b
    property string glyph: ""
    signal clicked()
    width: 36; height: 36; radius: 18
    anchors.bottom: parent ? parent.bottom : undefined
    anchors.bottomMargin: 4
    color: m.containsMouse ? Theme.hover : Theme.surfaceAlt
    Text {
        anchors.centerIn: parent
        text: b.glyph
        color: Theme.fg
        font.family: Theme.iconFont; font.pixelSize: 15
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
