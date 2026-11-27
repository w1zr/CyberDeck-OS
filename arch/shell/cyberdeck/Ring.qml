// A round gauge: value 0..1 with a label in the middle.
import QtQuick

Item {
    id: ring
    property real value: 0
    property string label: ""
    property string sub: ""
    property int size: 92
    property int thickness: 8
    width: size
    height: size

    // the arc glides to each new reading instead of jumping
    property real shown: value
    Behavior on shown { Anim { base: 600 } }
    onShownChanged: canvas.requestPaint()
    Connections { target: Theme; function onAccentChanged() { canvas.requestPaint(); } }

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const r = ring.size / 2 - ring.thickness / 2;
            c.lineWidth = ring.thickness;
            c.lineCap = "round";
            c.strokeStyle = Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10);
            c.beginPath();
            c.arc(ring.size / 2, ring.size / 2, r, 0, 2 * Math.PI);
            c.stroke();
            c.strokeStyle = ring.shown > 0.9 ? Theme.urgent : Theme.accent;
            c.beginPath();
            c.arc(ring.size / 2, ring.size / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0.001, ring.shown));
            c.stroke();
        }
    }
    Column {
        anchors.centerIn: parent
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(ring.value * 100) + "%"
            color: Theme.fg
            font.family: Theme.font; font.pixelSize: ring.size / 5; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ring.label
            color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: Math.max(10, ring.size / 9)
        }
    }
}
