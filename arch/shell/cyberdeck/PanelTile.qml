// A switch tile in a side panel: glyph, label, state and a sliding switch.
import QtQuick

Rectangle {
    id: tile
    property string glyph: ""
    property string label: ""
    property string sub: ""
    property bool on: false
    signal toggled()
    height: 60; radius: Theme.r(16)
    color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
       : tm.containsMouse ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05)
    border.color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : "transparent"
    opacity: enabled ? 1 : 0.5
    Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
    Text {
        id: tg
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        width: 20; horizontalAlignment: Text.AlignHCenter
        text: tile.glyph; color: tile.on ? Theme.accent : Theme.fgDim
        font.family: Theme.iconFont; font.pixelSize: 16
        Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
    }
    Column {
        anchors { left: tg.right; leftMargin: 10; right: sw.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Text { width: parent.width; elide: Text.ElideRight; text: tile.label; color: Theme.fg
               font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
        Text { width: parent.width; elide: Text.ElideRight; text: tile.sub; color: Theme.fgDim
               font.family: Theme.font; font.pixelSize: 11 }
    }
    Rectangle {                                             // the switch
        id: sw
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 38; height: 22; radius: 11
        color: tile.on ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.18)
        Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
        Rectangle {
            width: 16; height: 16; radius: 8
            anchors.verticalCenter: parent.verticalCenter
            x: tile.on ? parent.width - width - 3 : 3
            Behavior on x { Anim { base: 280; kind: "enter" } }
            color: tile.on ? Theme.accentFg : Theme.fg
        }
    }
    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                enabled: tile.enabled; onClicked: tile.toggled() }
}
