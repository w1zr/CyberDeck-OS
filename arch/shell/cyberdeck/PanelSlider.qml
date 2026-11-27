// A volume slider for the side panels: drag, click or scroll. `value` is 0..1 of the track;
// `level` (0..1) draws a live meter behind the fill (what is playing right now).
import QtQuick

Item {
    id: sl
    property real value: 0
    property real level: -1                 // < 0: no meter
    property bool dim: false                // muted
    signal moved(real v)
    height: 22

    readonly property real knobX: Math.max(0, Math.min(1, value)) * (width - 16)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
        Rectangle {                                         // the live meter
            visible: sl.level >= 0
            width: Math.max(0, Math.min(1, sl.level)) * parent.width; height: parent.height; radius: 3
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
            Behavior on width { NumberAnimation { duration: 90 } }
        }
        Rectangle {                                         // the fill
            width: knob.x + knob.width / 2; height: parent.height; radius: 3
            color: sl.dim ? Theme.fgDim : Theme.accent
            Behavior on color { ColorAnimation { duration: Motion.ms(160) } }
        }
    }
    Rectangle {
        id: knob
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; radius: 8
        x: sl.knobX
        Behavior on x { enabled: !ma.pressed; Anim { base: 180 } }
        color: Theme.fg
        border.color: sl.dim ? Theme.fgDim : Theme.accent; border.width: 2
        scale: ma.pressed ? 1.15 : ma.containsMouse ? 1.08 : 1
        Behavior on scale { Anim { base: 160 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.topMargin: -6; anchors.bottomMargin: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(x) { return Math.max(0, Math.min(1, (x - 8) / Math.max(1, sl.width - 16))); }
        onPressed: mouse => sl.moved(at(mouse.x))
        onPositionChanged: mouse => { if (pressed) sl.moved(at(mouse.x)); }
        onWheel: wheel => sl.moved(Math.max(0, Math.min(1, sl.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
