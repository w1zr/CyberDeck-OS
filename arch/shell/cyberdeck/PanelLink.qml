// The last row of a side panel: a quiet link, e.g. "Advanced…" to the full settings app.
import QtQuick

Rectangle {
    id: link
    property string text: ""
    signal clicked()
    width: parent ? parent.width : 0
    height: 40; radius: Theme.r(12)
    color: lm.containsMouse ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
    Text {
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        text: link.text
        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
    }
    Text {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        text: String.fromCodePoint(0xF054); color: Theme.fgDim
        font.family: Theme.iconFont; font.pixelSize: 11
    }
    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: link.clicked() }
}
