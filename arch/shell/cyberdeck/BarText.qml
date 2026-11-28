// Text in the bar: icon (Nerd Font) or label, with optional click/scroll actions.
import QtQuick

Text {
    id: t
    property bool icon: false
    property bool dim: false
    property bool accent: false
    signal clicked(var mouse)
    signal scrolled(int delta)

    color: accent ? Theme.accent : dim ? Theme.fgDim : Theme.fg
    font.family: icon ? Theme.iconFont : Theme.font
    font.pixelSize: icon ? Theme.fontSize + 2 : Theme.fontSize
    font.weight: Font.DemiBold
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    verticalAlignment: Text.AlignVCenter

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => { Popups.fromBar(t); t.clicked(mouse); }
        onWheel: wheel => t.scrolled(wheel.angleDelta.y)
    }
}
